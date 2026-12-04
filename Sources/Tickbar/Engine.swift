import Foundation

struct ImportError: Error { let message: String }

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
    private(set) var providerErrors: [String] = []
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
    # Mẫu nguồn dữ liệu cho Tickbar. Đổi tên thành xxx.py, chmod +x, rồi nhập qua menu.
    # Chỉ nhập file bạn tin tưởng: file được chạy như chương trình trên máy bạn.
    import json, sys

    META = {"name": "myprovider", "title": "Nguồn của tôi", "interval": 1,
            "presets": [{"code": "VNM", "name": "Vinamilk", "short": "VNM"}]}

    def fetch(codes):
        # Trả về {mã: {"price": float, "bid": float?, "ask": float?, "prev": float?}}
        # Mã nào lỗi thì bỏ qua, không trả giá giả.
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
        loadProviders()
    }

    // MARK: Nguồn dữ liệu

    func loadProviders() {
        var loaded: [Provider] = [SwissquoteProvider(), BinanceStreamProvider.spot(), BinanceStreamProvider.futures(), YahooProvider()]
        var errors: [String] = []
        let files = (try? FileManager.default.contentsOfDirectory(at: providersDirectory, includingPropertiesForKeys: nil)) ?? []
        for file in files.sorted(by: { $0.lastPathComponent < $1.lastPathComponent })
        where !file.lastPathComponent.hasPrefix(".") && file.lastPathComponent != "TEMPLATE.py.txt" {
            guard let provider = ExternalProvider(url: file) else {
                errors.append("\(file.lastPathComponent): không chạy được `meta`")
                continue
            }
            if loaded.contains(where: { $0.name == provider.name }) {
                errors.append("\(file.lastPathComponent): tên '\(provider.name)' bị trùng")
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
            throw ImportError(message: "File không hợp lệ: chạy `meta` phải in ra JSON có trường name.")
        }
        if ["swissquote", "binance", "binancefut", "yahoo"].contains(candidate.name) {
            throw ImportError(message: "Tên '\(candidate.name)' trùng với nguồn có sẵn.")
        }
        let destination = providersDirectory.appendingPathComponent(source.lastPathComponent)
        try? FileManager.default.removeItem(at: destination)
        try FileManager.default.copyItem(at: source, to: destination)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: destination.path)
        loadProviders()
        startLoops()
    }

    // MARK: Vòng lấy giá (mỗi nguồn một vòng riêng)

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

    // Gộp các tick dồn dập thành tối đa ~4 lần cập nhật giao diện mỗi giây
    private func scheduleChangeNotification() {
        guard !flushScheduled else { return }
        flushScheduled = true
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: Engine.flushDelay)
            self?.flushScheduled = false
            self?.onChange?()
        }
    }

    // MARK: Lịch sử và thay đổi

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
            case "yahoo": reference = "Đóng cửa trước"
            case "binance", "binancefut": reference = "Mốc 24 giờ"
            default: reference = "Mốc do nguồn cung cấp"
            }
        } else if let first = history[id]?.first, Date().timeIntervalSince1970 - first[0] >= 60 {
            base = first[1]
            let start = Date(timeIntervalSince1970: first[0])
            let formatter = DateFormatter()
            formatter.dateFormat = Calendar.current.isDateInToday(start) ? "HH:mm" : "HH:mm dd/MM"
            reference = "Mốc ghi nhận lúc \(formatter.string(from: start))"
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
        if let preset = provider(named: parts.provider)?.presets.first(where: { $0.code == parts.code }) {
            return (preset.short, preset.name)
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

    // MARK: Cấu hình

    func saveConfig() {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? encoder.encode(config) { try? data.write(to: configURL, options: .atomic) }
    }

    func reloadConfigFromDisk() {
        guard let data = try? Data(contentsOf: configURL),
              let loaded = try? JSONDecoder().decode(Config.self, from: data), loaded != config else { return }
        config = loaded
        startLoops()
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
