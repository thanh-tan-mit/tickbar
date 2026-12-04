import Foundation

protocol Provider: AnyObject {
    var name: String { get }
    var title: String { get }
    var interval: TimeInterval { get }
    var presets: [Preset] { get }
    func fetch(codes: [String]) async -> [String: Quote]
}

enum Http {
    static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 3
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        return URLSession(configuration: configuration)
    }()

    static func json(_ url: URL) async throws -> Any {
        var request = URLRequest(url: url)
        request.setValue("Mozilla/5.0 Tickbar", forHTTPHeaderField: "User-Agent")
        let (data, _) = try await session.data(for: request)
        return try JSONSerialization.jsonObject(with: data)
    }
}

private func number(_ value: Any?) -> Double? {
    if let number = value as? NSNumber { return number.doubleValue }
    if let text = value as? String { return Double(text) }
    return nil
}

// MARK: - Swissquote (kim loại quý, forex)

final class SwissquoteProvider: Provider {
    let name = "swissquote"
    let title = "Swissquote (kim loại, forex)"
    let interval: TimeInterval = 1
    let presets = [
        Preset(code: "XAU/USD", name: "Vàng", short: "XAU", kind: "Giao ngay"),
        Preset(code: "XAG/USD", name: "Bạc", short: "XAG", kind: "Giao ngay"),
        Preset(code: "XPT/USD", name: "Bạch kim", short: "XPT", kind: "Giao ngay"),
        Preset(code: "EUR/USD", name: "Euro/USD", short: "EUR", kind: "Giao ngay"),
        Preset(code: "GBP/USD", name: "Bảng Anh/USD", short: "GBP", kind: "Giao ngay"),
        Preset(code: "USD/JPY", name: "USD/Yên", short: "JPY", kind: "Giao ngay"),
    ]

    func fetch(codes: [String]) async -> [String: Quote] {
        await withTaskGroup(of: (String, Quote?).self) { group in
            for code in codes {
                group.addTask { (code, try? await Self.fetchOne(code)) }
            }
            var result: [String: Quote] = [:]
            for await (code, quote) in group {
                if let quote { result[code] = quote }
            }
            return result
        }
    }

    private static func fetchOne(_ code: String) async throws -> Quote {
        guard let url = URL(string: "https://forex-data-feed.swissquote.com/public-quotes/bboquotes/instrument/\(code)") else {
            throw URLError(.badURL)
        }
        guard let rows = try await Http.json(url) as? [[String: Any]],
              let profiles = rows.first?["spreadProfilePrices"] as? [[String: Any]],
              let profile = profiles.first(where: { ($0["spreadProfile"] as? String) == "prime" }) ?? profiles.first,
              let bid = number(profile["bid"]), let ask = number(profile["ask"])
        else { throw URLError(.cannotParseResponse) }
        return Quote(price: (bid + ask) / 2, bid: bid, ask: ask, prev: nil, timestamp: Date())
    }
}

// MARK: - Binance (stream WebSocket)

protocol StreamingProvider: Provider {
    func stream(codes: [String]) -> AsyncStream<(String, Quote)>
}

final class BinanceStreamProvider: StreamingProvider, @unchecked Sendable {
    let name: String
    let title: String
    let interval: TimeInterval = 1
    let presets: [Preset]
    private let webSocketBase: String
    private let restBases: [String]

    private static let socketSession: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 60
        return URLSession(configuration: configuration)
    }()

    init(name: String, title: String, webSocketBase: String, restBases: [String], presets: [Preset]) {
        self.name = name
        self.title = title
        self.webSocketBase = webSocketBase
        self.restBases = restBases
        self.presets = presets
    }

    static func spot() -> BinanceStreamProvider {
        BinanceStreamProvider(
            name: "binance", title: "Binance Spot (stream)",
            webSocketBase: "wss://stream.binance.com:9443",
            restBases: ["https://api.binance.com/api/v3", "https://data-api.binance.vision/api/v3"],
            presets: [
                Preset(code: "BTCUSDT", name: "Bitcoin", short: "BTC", kind: "Giao ngay"),
                Preset(code: "ETHUSDT", name: "Ethereum", short: "ETH", kind: "Giao ngay"),
                Preset(code: "SOLUSDT", name: "Solana", short: "SOL", kind: "Giao ngay"),
            ])
    }

    static func futures() -> BinanceStreamProvider {
        BinanceStreamProvider(
            name: "binancefut", title: "Binance Futures (stream)",
            webSocketBase: "wss://fstream.binance.com",
            restBases: ["https://fapi.binance.com/fapi/v1"],
            presets: [
                Preset(code: "XAUUSDT", name: "Vàng (hợp đồng vĩnh cửu)", short: "XAU-F", kind: "Vĩnh cửu"),
                Preset(code: "XAGUSDT", name: "Bạc (hợp đồng vĩnh cửu)", short: "XAG-F", kind: "Vĩnh cửu"),
                Preset(code: "BTCUSDT", name: "Bitcoin (futures)", short: "BTC-F", kind: "Vĩnh cửu"),
                Preset(code: "ETHUSDT", name: "Ethereum (futures)", short: "ETH-F", kind: "Vĩnh cửu"),
            ])
    }

    // Ảnh chụp giá ban đầu qua REST (cũng dùng để kiểm tra mã khi thêm)
    func fetch(codes: [String]) async -> [String: Quote] {
        await withTaskGroup(of: (String, Quote?).self) { group in
            for code in codes {
                group.addTask { (code.uppercased(), await self.fetchOne(code.uppercased())) }
            }
            var result: [String: Quote] = [:]
            for await (code, quote) in group {
                if let quote { result[code] = quote }
            }
            return result
        }
    }

    private func fetchOne(_ code: String) async -> Quote? {
        for base in restBases {
            guard let url = URL(string: "\(base)/ticker/24hr?symbol=\(code)"),
                  let row = try? await Http.json(url) as? [String: Any],
                  let last = number(row["lastPrice"]) else { continue }
            return Quote(price: last, bid: nil, ask: nil, prev: number(row["openPrice"]), timestamp: Date())
        }
        return nil
    }

    func stream(codes: [String]) -> AsyncStream<(String, Quote)> {
        AsyncStream { continuation in
            let task = Task {
                var delay: UInt64 = 1
                while !Task.isCancelled {
                    let received = await self.runSocket(codes: codes.map { $0.uppercased() }, continuation: continuation)
                    if Task.isCancelled { break }
                    delay = received ? 1 : min(delay * 2, 15)
                    try? await Task.sleep(nanoseconds: delay * 1_000_000_000)
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    // Trả về true nếu nhận được ít nhất một tick trước khi kết nối đóng
    private func runSocket(codes: [String], continuation: AsyncStream<(String, Quote)>.Continuation) async -> Bool {
        let previous = await fetch(codes: codes).mapValues { $0.prev }
        let streams = codes.map { "\($0.lowercased())@bookTicker" }.joined(separator: "/")
        guard let url = URL(string: "\(webSocketBase)/stream?streams=\(streams)") else { return false }
        let socket = Self.socketSession.webSocketTask(with: url)
        socket.resume()
        let pinger = Task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 15_000_000_000)
                socket.sendPing { error in
                    if error != nil { socket.cancel(with: .goingAway, reason: nil) }
                }
            }
        }
        defer {
            pinger.cancel()
            socket.cancel(with: .goingAway, reason: nil)
        }
        var received = false
        while !Task.isCancelled {
            guard let message = try? await socket.receive() else { break }
            guard case .string(let text) = message,
                  let data = text.data(using: .utf8),
                  let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let body = root["data"] as? [String: Any],
                  let symbol = body["s"] as? String,
                  let bid = number(body["b"]), let ask = number(body["a"]) else { continue }
            received = true
            let quote = Quote(price: (bid + ask) / 2, bid: bid, ask: ask, prev: previous[symbol] ?? nil, timestamp: Date())
            continuation.yield((symbol, quote))
        }
        return received
    }
}

// MARK: - Yahoo Finance (cổ phiếu, hàng hoá)

final class YahooProvider: Provider {
    let name = "yahoo"
    let title = "Yahoo Finance (cổ phiếu, hàng hoá)"
    let interval: TimeInterval = 5
    let presets = [
        Preset(code: "GC=F", name: "Vàng COMEX", short: "GC", kind: "Hợp đồng tương lai"),
        Preset(code: "CL=F", name: "Dầu WTI", short: "WTI", kind: "Hợp đồng tương lai"),
        Preset(code: "^GSPC", name: "S&P 500", short: "SPX", kind: "Chỉ số"),
        Preset(code: "AAPL", name: "Apple", short: "AAPL", kind: "Cổ phiếu"),
        Preset(code: "NVDA", name: "Nvidia", short: "NVDA", kind: "Cổ phiếu"),
    ]

    func fetch(codes: [String]) async -> [String: Quote] {
        await withTaskGroup(of: (String, Quote?).self) { group in
            for code in codes {
                group.addTask { (code, try? await Self.fetchOne(code)) }
            }
            var result: [String: Quote] = [:]
            for await (code, quote) in group {
                if let quote { result[code] = quote }
            }
            return result
        }
    }

    private static func fetchOne(_ code: String) async throws -> Quote {
        let encoded = code.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? code
        guard let url = URL(string: "https://query1.finance.yahoo.com/v8/finance/chart/\(encoded)?interval=1m&range=1d") else {
            throw URLError(.badURL)
        }
        guard let root = try await Http.json(url) as? [String: Any],
              let chart = root["chart"] as? [String: Any],
              let results = chart["result"] as? [[String: Any]],
              let meta = results.first?["meta"] as? [String: Any],
              let price = number(meta["regularMarketPrice"])
        else { throw URLError(.cannotParseResponse) }
        return Quote(price: price, bid: nil, ask: nil, prev: number(meta["chartPreviousClose"]), timestamp: Date())
    }
}

// MARK: - Nguồn nhập thêm (file chạy được: `meta` và `fetch CODE...`)

enum ProcessRunner {
    static func run(_ url: URL, arguments: [String], timeout: TimeInterval) -> Data? {
        let process = Process()
        process.executableURL = url
        process.arguments = arguments
        var environment = ProcessInfo.processInfo.environment
        environment["PATH"] = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin"
        process.environment = environment
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        do { try process.run() } catch { return nil }
        let killer = DispatchWorkItem { if process.isRunning { process.terminate() } }
        DispatchQueue.global().asyncAfter(deadline: .now() + timeout, execute: killer)
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        killer.cancel()
        return process.terminationStatus == 0 ? data : nil
    }
}

final class ExternalProvider: Provider {
    let url: URL
    let name: String
    let title: String
    let interval: TimeInterval
    let presets: [Preset]

    init?(url: URL) {
        guard let data = ProcessRunner.run(url, arguments: ["meta"], timeout: 5),
              let meta = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let name = meta["name"] as? String, !name.isEmpty, !name.contains(":")
        else { return nil }
        self.url = url
        self.name = name
        self.title = (meta["title"] as? String) ?? name
        self.interval = max(0.5, number(meta["interval"]) ?? 1)
        let rawPresets = (meta["presets"] as? [[String: Any]]) ?? []
        self.presets = rawPresets.compactMap { item in
            guard let code = item["code"] as? String else { return nil }
            let displayName = (item["name"] as? String) ?? code
            return Preset(code: code, name: displayName, short: (item["short"] as? String) ?? code, kind: item["kind"] as? String)
        }
    }

    func fetch(codes: [String]) async -> [String: Quote] {
        let url = self.url
        let data = await Task.detached { ProcessRunner.run(url, arguments: ["fetch"] + codes, timeout: 5) }.value
        guard let data, let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return [:] }
        var result: [String: Quote] = [:]
        for (code, value) in object {
            guard let item = value as? [String: Any], let price = number(item["price"]), price > 0 else { continue }
            result[code] = Quote(price: price, bid: number(item["bid"]), ask: number(item["ask"]),
                                 prev: number(item["prev"]), timestamp: Date())
        }
        return result
    }
}
