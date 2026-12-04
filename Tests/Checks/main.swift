import Foundation

// Dependency-free checks for the localization tables and number formatting.
// Run with Tools/run_checks.sh (needs only the Swift compiler, no XCTest).

var failures = 0
var checks = 0

func check(_ condition: @autoclosure () -> Bool, _ message: @autoclosure () -> String) {
    checks += 1
    if !condition() {
        failures += 1
        print("FAIL: \(message())")
    }
}

/// Sorted list of format conversions (`@` or `d`), ignoring positions and word order.
func placeholders(in text: String) -> [Character] {
    var result: [Character] = []
    var iterator = text.makeIterator()
    while let character = iterator.next() {
        guard character == "%" else { continue }
        while let next = iterator.next() {
            if next == "@" || next == "d" { result.append(next); break }
            if next == "%" { break }
        }
    }
    return result.sorted()
}

// 1. Every key has a non-empty translation for every language, and the placeholders agree.
for key in S.allCases {
    guard let row = S.table[key] else { check(false, "no translations for \(key)"); continue }
    check(row.count == Language.allCases.count, "\(key) has \(row.count) translations, expected \(Language.allCases.count)")
    let expected = placeholders(in: row.first ?? "")
    for (index, text) in row.enumerated() {
        let language = Language.allCases[min(index, Language.allCases.count - 1)]
        check(!text.trimmingCharacters(in: .whitespaces).isEmpty, "\(key) is empty for \(language)")
        check(placeholders(in: text) == expected, "\(key): \(language) has different placeholders than English")
    }
}

// 2. Built-in instrument names cover every language and every built-in preset is covered.
for (id, names) in PresetNames.table {
    check(names.count == Language.allCases.count, "\(id) has \(names.count) names")
    check(!names.contains { $0.trimmingCharacters(in: .whitespaces).isEmpty }, "\(id) has an empty name")
}
let providers: [Provider] = [SwissquoteProvider(), BinanceStreamProvider.spot(), BinanceStreamProvider.futures(), YahooProvider()]
for provider in providers {
    for preset in provider.presets {
        check(PresetNames.table["\(provider.name):\(preset.code)"] != nil, "missing localized name for \(provider.name):\(preset.code)")
    }
}

// 3. English is the default, and an older config without a language still loads.
check(Language.allCases.first == .en, "English must be the first language")
check(Config().language == Language.en.rawValue, "default config language must be English")
let legacy = Data(#"{"selected":["swissquote:XAU/USD"],"custom":[],"positions":[]}"#.utf8)
if let config = try? JSONDecoder().decode(Config.self, from: legacy) {
    check(config.language == "en", "a config without a language must decode as English")
} else {
    check(false, "an older config must still decode")
}

// 4. Decimals follow the magnitude of the price.
check(Fmt.price(3647.5) == "3,647.50", "price(3647.5) = \(Fmt.price(3647.5))")
check(Fmt.price(1.1652) == "1.1652", "price(1.1652) = \(Fmt.price(1.1652))")
check(Fmt.signed(-9.26, scale: 3647.5) == "-9.26", "signed gold move = \(Fmt.signed(-9.26, scale: 3647.5))")
check(Fmt.signed(0.0012, scale: 1.1652) == "+0.0012", "signed EUR/USD move = \(Fmt.signed(0.0012, scale: 1.1652))")
check(Fmt.money(3.5) == "+3.50", "money(3.5) = \(Fmt.money(3.5))")

print("\(checks) checks, \(failures) failed")
exit(failures == 0 ? 0 : 1)
