import Foundation

struct ImportError: Error { let message: String }

enum ProviderIssue {
    case metaFailed(file: String)
    case duplicate(file: String, name: String)
}

@MainActor
final class Engine {
    static let supportDirectory = FileManager.default
        .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("Tickbar")
    let configURL = Engine.supportDirectory.appendingPathComponent("config.json")
    let providersDirectory = Engine.supportDirectory.appendingPathComponent("providers")
    private let historyURL = Engine.supportDirectory.appendingPathComponent("history.json")

    private(set) var config = Config()
    private(set) var providers: [Provider] = []
    private(set) var providerErrors: [ProviderIssue] = []
    private(set) var quotes: [String: Quote] = [:]
    var onChange: (() -> Void)?

    private var history: [String: [[Double]]] = [:]
    private var lastHistorySave = Date.distantPast
    private var loops: [Task<Void, Never>] = []
    private var flushScheduled = false
    private static let flushDelay: UInt64 = 250_000_000

    private static let historyWindow: TimeInterval = 24 * 3600
    private static let historyMinGap: TimeInterval = 30
    private static let historySaveGap: TimeInterval = 30
    private static let templateText = """
    #!/usr/bin/env python3
    # Template data source for Tickbar. Rename it to something.py, run chmod +x, then import it from the menu.
    # Only import files you trust: the file runs as a program on your Mac.
    import json, sys

    META = {"name": "myprovider", "title": "My source", "interval": 1,
            "presets": [{"code": "VNM", "name": "Vinamilk", "short": "VNM", "kind": "stock"}]}

    def fetch(codes):
        # Return {code: {"price": float, "bid": float?, "ask": float?, "prev": float?}}
        # Skip a code you cannot price instead of returning a made-up value.
        return {}

    if __name__ == "__main__":
        if sys.argv[1:2] == ["meta"]:
            print(json.dumps(META))
        elif sys.argv[1:2] == ["fetch"]:
            print(json.dumps(fetch(sys.argv[2:])))
    """

    private static func migrateLegacyDirectory() {
        let manager = FileManager.default
        let legacy = supportDirectory.deletingLastPathComponent().appendingPathComponent("MarketTicker")
        if manager.fileExists(atPath: legacy.path), !manager.fileExists(atPath: supportDirectory.path) {
            try? manager.moveItem(at: legacy, to: supportDirectory)
        }
    }

    init() {
        Engine.migrateLegacyDirectory()
        try? FileManager.default.createDirectory(at: providersDirectory, withIntermediateDirectories: true)
        let templateURL = providersDirectory.appendingPathComponent("TEMPLATE.py.txt")
        if !FileManager.default.fileExists(atPath: templateURL.path) {
            try? Engine.templateText.write(to: templateURL, atomically: true, encoding: .utf8)
        }
        if let data = try? Data(contentsOf: configURL), let loaded = try? JSONDecoder().decode(Config.self, from: data) {
            config = loaded
        } else {
            saveConfig()
        }
        if let data = try? Data(contentsOf: historyURL),
           let loaded = try? JSONDecoder().decode([String: [[Double]]].self, from: data) {
            history = loaded
        }
        L10n.current = Language(rawValue: config.language) ?? .en
        loadProviders()
    }

    // MARK: Data sources

    func loadProviders() {
        var loaded: [Provider] = [SwissquoteProvider(), BinanceStreamProvider.spot(), BinanceStreamProvider.futures(), YahooProvider()]
        var errors: [ProviderIssue] = []
        let files = (try? FileManager.default.contentsOfDirectory(at: providersDirectory, includingPropertiesForKeys: nil)) ?? []
        for file in files.sorted(by: { $0.lastPathComponent < $1.lastPathComponent })
        where !file.lastPathComponent.hasPrefix(".") && file.lastPathComponent != "TEMPLATE.py.txt" {
            guard let provider = ExternalProvider(url: file) else {
                errors.append(.metaFailed(file: file.lastPathComponent))
                continue
            }
            if loaded.contains(where: { $0.name == provider.name }) {
                errors.append(.duplicate(file: file.lastPathComponent, name: provider.name))
                continue
            }
            loaded.append(provider)
        }
        providers = loaded
        providerErrors = errors
    }

    func provider(named name: String) -> Provider? {
        providers.first { $0.name == name }
    }

    func importProvider(from source: URL) throws {
        guard let candidate = ExternalProvider(url: source) else {
            throw ImportError(message: L10n.tr(.invalidProviderFile))
        }
        if ["swissquote", "binance", "binancefut", "yahoo"].contains(candidate.name) {
            throw ImportError(message: L10n.tr(.providerNameConflict, candidate.name))
        }
        let destination = providersDirectory.appendingPathComponent(source.lastPathComponent)
        try? FileManager.default.removeItem(at: destination)
        try FileManager.default.copyItem(at: source, to: destination)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: destination.path)
        loadProviders()
        startLoops()
    }

    // MARK: Price loops (one per source)

    func start() {
        startLoops()
    }

    func startLoops() {
        loops.forEach { $0.cancel() }
        loops = providers.map { provider -> Task<Void, Never> in
            if let streaming = provider as? StreamingProvider {
                return Task { [weak self] in
                    guard let self else { return }
                    let codes = self.selectedCodes(for: provider.name)
                    guard !codes.isEmpty else { return }
                    self.apply(provider: provider.name, result: await provider.fetch(codes: codes))
                    for await (code, quote) in streaming.stream(codes: codes) {
                        self.apply(provider: provider.name, result: [code: quote])
                    }
                }
            }
            return Task { [weak self] in
                while !Task.isCancelled {
                    guard let self else { return }
                    let codes = self.selectedCodes(for: provider.name)
                    if !codes.isEmpty {
                        let result = await provider.fetch(codes: codes)
                        self.apply(provider: provider.name, result: result)
                    }
                    try? await Task.sleep(nanoseconds: UInt64(provider.interval * 1_000_000_000))
                }
            }
        }
    }

    private func selectedCodes(for providerName: String) -> [String] {
        config.selected.compactMap { id in
            let parts = SymbolID.split(id)
            return parts.provider == providerName ? parts.code : nil
        }
    }

    private func apply(provider: String, result: [String: Quote]) {
        guard !result.isEmpty else { return }
        for (code, quote) in result {
            let id = SymbolID.make(provider: provider, code: code)
            quotes[id] = quote
            recordHistory(id: id, price: quote.price)
        }
        saveHistoryIfDue()
        scheduleChangeNotification()
    }

    // Coalesces bursts of ticks into at most ~4 interface updates per second
    private func scheduleChangeNotification() {
        guard !flushScheduled else { return }
        flushScheduled = true
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: Engine.flushDelay)
            self?.flushScheduled = false
            self?.onChange?()
        }
    }

    // MARK: History and change

    private func recordHistory(id: String, price: Double) {
        let now = Date().timeIntervalSince1970
        guard let last = history[id]?.last, now - last[0] < Engine.historyMinGap else {
            var points = (history[id] ?? []).filter { now - $0[0] <= Engine.historyWindow }
            points.append([now, price])
            history[id] = points
            return
        }
    }

    private func saveHistoryIfDue() {
        guard Date().timeIntervalSince(lastHistorySave) >= Engine.historySaveGap else { return }
        lastHistorySave = Date()
        if let data = try? JSONEncoder().encode(history) { try? data.write(to: historyURL, options: .atomic) }
    }

    struct Change {
        let diff: Double
        let percent: Double
        let reference: String
    }

    func change(for id: String) -> Change? {
        guard let quote = quotes[id] else { return nil }
        var base: Double?
        var reference = ""
        if let previous = quote.prev, previous > 0 {
            base = previous
            switch SymbolID.split(id).provider {
            case "yahoo": reference = L10n.tr(.refPreviousClose)
            case "binance", "binancefut": reference = L10n.tr(.ref24h)
            default: reference = L10n.tr(.refSource)
            }
        } else if let first = history[id]?.first, Date().timeIntervalSince1970 - first[0] >= 60 {
            base = first[1]
            let start = Date(timeIntervalSince1970: first[0])
            let formatter = DateFormatter()
            formatter.dateFormat = Calendar.current.isDateInToday(start) ? "HH:mm" : "HH:mm dd/MM"
            reference = L10n.tr(.refRecorded, formatter.string(from: start))
        }
        guard let base, base > 0 else { return nil }
        return Change(diff: quote.price - base, percent: (quote.price - base) / base * 100, reference: reference)
    }

    func kind(for id: String) -> String? {
        let parts = SymbolID.split(id)
        return provider(named: parts.provider)?.presets.first(where: { $0.code == parts.code })?.kind
    }

    func age(of id: String) -> TimeInterval? {
        quotes[id].map { Date().timeIntervalSince($0.timestamp) }
    }

    func isStale(_ id: String) -> Bool {
        guard let age = age(of: id) else { return false }
        let interval = provider(named: SymbolID.split(id).provider)?.interval ?? 1
        return age > max(15, 3 * interval)
    }

    func label(for id: String) -> (short: String, name: String) {
        let parts = SymbolID.split(id)
        if let provider = provider(named: parts.provider),
           let preset = provider.presets.first(where: { $0.code == parts.code }) {
            return (preset.short, L10n.presetName(providerName: provider.name, preset: preset))
        }
        return (parts.code, parts.code)
    }

    func profit(of position: Position) -> Double? {
        guard let quote = quotes[position.symbol] else { return nil }
        let isBuy = position.side.lowercased() == "buy"
        let close = (isBuy ? quote.bid : quote.ask) ?? quote.price
        let move = isBuy ? close - position.entry : position.entry - close
        return move * position.lots * (position.contract ?? 1)
    }

    // MARK: Settings

    func saveConfig() {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? encoder.encode(config) { try? data.write(to: configURL, options: .atomic) }
    }

    func reloadConfigFromDisk() {
        guard let data = try? Data(contentsOf: configURL),
              let loaded = try? JSONDecoder().decode(Config.self, from: data), loaded != config else { return }
        config = loaded
        L10n.current = Language(rawValue: loaded.language) ?? .en
        startLoops()
        onChange?()
    }

    func setLanguage(_ language: Language) {
        config.language = language.rawValue
        L10n.current = language
        saveConfig()
        onChange?()
    }

    func toggle(_ id: String) {
        if let index = config.selected.firstIndex(of: id) {
            config.selected.remove(at: index)
        } else {
            config.selected.append(id)
        }
        saveConfig()
        startLoops()
        onChange?()
    }

    func addCustom(_ id: String) {
        if !config.custom.contains(id) { config.custom.append(id) }
        if !config.selected.contains(id) { config.selected.append(id) }
        saveConfig()
        startLoops()
        onChange?()
    }
}
