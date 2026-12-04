import Foundation

struct Preset: Codable, Hashable {
    let code: String
    let name: String
    let short: String
    var kind: String? = nil
}

struct Quote {
    var price: Double
    var bid: Double?
    var ask: Double?
    var prev: Double?
    var timestamp: Date
}

struct Position: Codable, Hashable {
    var symbol: String
    var side: String
    var lots: Double
    var entry: Double
    var contract: Double?
}

struct Config: Codable, Equatable {
    var selected: [String] = ["swissquote:XAU/USD"]
    var custom: [String] = []
    var positions: [Position] = []
    var language: String = Language.en.rawValue

    init() {}

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        selected = try container.decodeIfPresent([String].self, forKey: .selected) ?? ["swissquote:XAU/USD"]
        custom = try container.decodeIfPresent([String].self, forKey: .custom) ?? []
        positions = try container.decodeIfPresent([Position].self, forKey: .positions) ?? []
        language = try container.decodeIfPresent(String.self, forKey: .language) ?? Language.en.rawValue
    }
}

enum SymbolID {
    static func make(provider: String, code: String) -> String { "\(provider):\(code)" }

    static func split(_ id: String) -> (provider: String, code: String) {
        guard let index = id.firstIndex(of: ":") else { return (id, "") }
        return (String(id[..<index]), String(id[id.index(after: index)...]))
    }
}

enum Fmt {
    private static let grouped: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = true
        return formatter
    }()

    static func price(_ value: Double, digits: Int? = nil) -> String {
        let digits = digits ?? (abs(value) >= 10 ? 2 : 4)
        grouped.minimumFractionDigits = digits
        grouped.maximumFractionDigits = digits
        return grouped.string(from: NSNumber(value: value)) ?? String(value)
    }

    // Decimals follow the magnitude of the quoted price (scale), so gold moves read +9.26 and EUR/USD moves +0.0012.
    static func signed(_ value: Double, scale: Double? = nil) -> String {
        (value >= 0 ? "+" : "-") + price(abs(value), digits: abs(scale ?? value) >= 10 ? 2 : 4)
    }

    static func money(_ value: Double) -> String {
        (value >= 0 ? "+" : "-") + price(abs(value), digits: 2)
    }

    static func percent(_ value: Double) -> String {
        String(format: "%.2f%%", abs(value))
    }

    static func signedPercent(_ value: Double) -> String {
        String(format: "%+.2f%%", value)
    }
}
