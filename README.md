<div align="center">

<img src="docs/icon.png" alt="Tickbar app icon" width="96">

# Tickbar

**Live gold, silver, crypto and stock prices in your Mac menu bar. Streamed, not refreshed.**

![Platform](https://img.shields.io/badge/platform-macOS%2013%2B-lightgrey)
![Swift](https://img.shields.io/badge/swift-5.9%2B-orange)
![License](https://img.shields.io/badge/license-MIT-blue)

[Quick start](#quick-start) · [Data sources](#where-the-prices-come-from) · [Add your own source](#add-your-own-data-source) · [Languages](#languages) · [Tiếng Việt](README.vi.md)

<img src="docs/menubar.png" alt="Tickbar title in the macOS menu bar" width="266">
<br>
<img src="docs/dropdown.png" alt="Tickbar dropdown with gold, silver and Bitcoin" width="390">

</div>

## The problem

You want to know what gold or Bitcoin is doing *right now*. So you open a browser tab, wait for a page full of ads, read a number that is already stale, and lose your train of thought.

Menu bar price apps exist, but most of them refresh every 30–60 seconds, lock you into a single data vendor, or want an account and an API key before showing a single digit.

## The solution

Tickbar puts the prices you care about in the menu bar and keeps them live.

- **Streaming where it is possible.** Binance prices arrive over WebSocket, tick by tick. Sources that only offer HTTP are polled every second.
- **Zero setup.** No account, no API key, nothing to sign up for. Free and open source.
- **You choose the symbols.** Tick a symbol in the menu and it appears in the bar. Type any code to add more.
- **Not tied to one vendor.** Prices come from independent providers, and you can plug in your own with a small script.
- **Native and light.** A plain Swift menu bar app: no Electron, no dock icon.

- **Stays compact.** The bar shows as many symbols as fit in about 260 pt and folds the rest into `+N`, so it never pushes your other menu bar icons out.

<div align="center">
<img src="docs/pick-symbols.png" alt="Choosing symbols from Swissquote, Binance and Yahoo Finance" width="560">
</div>

### Numbers you can trust

A price with no context is easy to misread, so every row says what it is:

- **What the percentage is measured against.** Open a row and it names the reference: `Previous close`, `24-hour reference` or `Recorded at 13:28` (the first price Tickbar recorded, used when a source gives no reference). A change is hidden until a reference exists.
- **What kind of instrument it is.** Rows are labelled `Spot`, `Perpetual`, `Futures`, `Index` or `Stock`, so `XAU` and `XAU-F` never get confused.
- **Whether the price is mid or last.** `Mid of bid/ask` is the midpoint of the quote, `Last trade price` is the last trade.
- **Whether the price is stale.** A `!` appears next to the price and the row says `Stale · 48 s` when updates stop.

<div align="center">
<img src="docs/row-detail.png" alt="A row opened to show bid/ask, change, reference and source" width="640">
</div>

## Quick start

Tickbar is built on your own Mac, so there is no Apple Developer account involved and no Gatekeeper warning.

```bash
curl -fsSL https://raw.githubusercontent.com/thanh-tan-mit/tickbar/main/install.sh | bash
```

You need git and the Swift toolchain (`xcode-select --install` installs both). Prefer to read the script first? It only clones this repository, runs `build_app.sh` and opens the app.

Or do it by hand:

```bash
git clone https://github.com/thanh-tan-mit/tickbar.git
cd tickbar
./build_app.sh        # builds and installs ~/Applications/Tickbar.app
open ~/Applications/Tickbar.app
```

To uninstall, delete `~/Applications/Tickbar.app` and `~/Library/Application Support/Tickbar`.

## Where the prices come from

| Source | Symbols | How it updates |
| --- | --- | --- |
| Binance Spot | BTC, ETH, SOL, or any spot pair | WebSocket (every tick) |
| Binance Futures | Gold and silver perpetuals, BTC, ETH | WebSocket (every tick) |
| Swissquote | Spot gold, silver, platinum, major forex pairs | HTTP, every 1 s |
| Yahoo Finance | Stocks, indices, commodity futures | HTTP, every 5 s |

Things worth knowing before you rely on the numbers:

- **Spot gold is polled, not streamed.** I did not find a free WebSocket feed for spot XAU/USD. The streamed gold on Binance Futures is a perpetual contract, and it can differ from spot by several dollars. The bar labels it `XAU-F` so the two are never confused.
- **These are public endpoints, not licensed market data.** They can change, rate-limit you or disappear without notice. Read each provider's terms before using them for anything beyond personal use.
- **Prices are indicative.** Tickbar is a ticker, not a trading terminal, and nothing here is financial advice.

## Track a position

Open **Edit settings** in the menu (or edit `~/Library/Application Support/Tickbar/config.json`) and add positions:

```json
{
  "language": "en",
  "selected": ["swissquote:XAU/USD"],
  "positions": [
    { "symbol": "swissquote:XAU/USD", "side": "buy", "lots": 0.01, "entry": 3650.0, "contract": 100 }
  ]
}
```

Profit is `(price − entry) × lots × contract` for a buy (reversed for a sell), using bid or ask where the source provides them. The result is an estimate from public prices and will not match your broker to the cent.

## Add your own data source

A data source is any executable that answers two commands. Use **Import data source…** in the menu to import one, or drop it into `~/Library/Application Support/Tickbar/providers/`. A starter template is created there on first launch.

```bash
./mysource meta            # prints {"name": "mysource", "title": "My source", "interval": 1,
                           #         "presets": [{"code": "VNM", "name": "Vinamilk", "short": "VNM"}]}
./mysource fetch VNM FPT   # prints {"VNM": {"price": 61.2, "bid": 61.1, "ask": 61.3, "prev": 60.8}}
```

`bid`, `ask` and `prev` are optional. Skip symbols you cannot price instead of returning made-up values.

**An imported source runs as a normal program on your Mac.** Only import files you trust.

## How Tickbar compares

Similar free menu bar tickers exist, and some are more complete (StockDock and PriceBar have price alerts, for example). Tickbar's angle is **spot gold, silver and forex with bid/ask next to streamed crypto, in one bar, with data sources you can plug in yourself**. It does not have alerts or charts yet. See the [competitor research](docs/COMPETITORS.md) for the full comparison and the roadmap it suggests.

## Languages

The interface is in English by default. Open the menu and choose **Language** to switch between English, Tiếng Việt, 简体中文, 日本語 and 한국어. The choice is remembered, and built-in instrument names, labels, dialogs and VoiceOver descriptions all follow it.

<div align="center">
<img src="docs/lang/zh.png" alt="Tickbar in Chinese" width="240">
<img src="docs/lang/ja.png" alt="Tickbar in Japanese" width="240">
<img src="docs/lang/ko.png" alt="Tickbar in Korean" width="240">
</div>

To add a language, add a column to the tables in [`Sources/Tickbar/L10n.swift`](Sources/Tickbar/L10n.swift) and run `Tools/run_checks.sh`, which fails if a string is missing or a placeholder does not match.

## Requirements and status

- macOS 13 or later. Built and tested on macOS 26 with Apple silicon; Intel Macs and macOS 13–15 are untested.
- "Launch at login" is wired to `SMAppService` but has not been tested on a clean install.
- Translations were written for this project and have not been reviewed by native speakers. Corrections are welcome.

## FAQ

**Why is it not on the App Store?**
The App Store requires the app sandbox, which blocks the custom data source feature, and a paid developer account. Building from source is free and keeps the feature.

**Why do I see `!` after a price?**
No update has arrived for longer than 15 seconds (or three polling intervals, whichever is longer), so the number may be stale. The row shows how old it is.

**Where are my settings?**
`~/Library/Application Support/Tickbar/config.json`. A short price history used for the change indicator is stored next to it.

## Contributing

Issues and pull requests are welcome. Please open an issue first for anything larger than a small fix. Build with `swift build` and test by running the app.

## License

[MIT](LICENSE)
