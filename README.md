<div align="center">

# Tickbar

**Live gold, silver, crypto and stock prices in your Mac menu bar. Streamed, not refreshed.**

![Platform](https://img.shields.io/badge/platform-macOS%2013%2B-lightgrey)
![Swift](https://img.shields.io/badge/swift-5.9%2B-orange)
![License](https://img.shields.io/badge/license-MIT-blue)

[Quick start](#quick-start) · [Data sources](#where-the-prices-come-from) · [Add your own source](#add-your-own-data-source) · [Tiếng Việt](README.vi.md)

<img src="docs/dropdown.png" alt="Tickbar showing gold, silver and Bitcoin in the macOS menu bar" width="420">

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

<div align="center">
<img src="docs/pick-symbols.png" alt="Choosing symbols from Swissquote, Binance and Yahoo Finance" width="640">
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

Open **Sửa cấu hình** in the menu (or edit `~/Library/Application Support/Tickbar/config.json`) and add positions:

```json
{
  "selected": ["swissquote:XAU/USD"],
  "positions": [
    { "symbol": "swissquote:XAU/USD", "side": "buy", "lots": 0.01, "entry": 3650.0, "contract": 100 }
  ]
}
```

Profit is `(price − entry) × lots × contract` for a buy (reversed for a sell), using bid or ask where the source provides them. The result is an estimate from public prices and will not match your broker to the cent.

## Add your own data source

A data source is any executable that answers two commands. Use **Nhập nguồn dữ liệu…** in the menu to import one, or drop it into `~/Library/Application Support/Tickbar/providers/`. A starter template is created there on first launch.

```bash
./mysource meta            # prints {"name": "mysource", "title": "My source", "interval": 1,
                           #         "presets": [{"code": "VNM", "name": "Vinamilk", "short": "VNM"}]}
./mysource fetch VNM FPT   # prints {"VNM": {"price": 61.2, "bid": 61.1, "ask": 61.3, "prev": 60.8}}
```

`bid`, `ask` and `prev` are optional. Skip symbols you cannot price instead of returning made-up values.

**An imported source runs as a normal program on your Mac.** Only import files you trust.

## How Tickbar compares

Similar free menu bar tickers exist, and some are more complete (StockDock and PriceBar have price alerts, for example). Tickbar's angle is **spot gold, silver and forex with bid/ask next to streamed crypto, in one bar, with data sources you can plug in yourself**. It does not have alerts or charts yet. See the [competitor research](docs/COMPETITORS.md) for the full comparison and the roadmap it suggests.

## Requirements and status

- macOS 13 or later. Built and tested on macOS 26 with Apple silicon; Intel Macs and macOS 13–15 are untested.
- The interface is currently in Vietnamese. Translations are welcome.
- "Mở cùng máy" (launch at login) is wired to `SMAppService` but has not been tested on a clean install.

## FAQ

**Why is it not on the App Store?**
The App Store requires the app sandbox, which blocks the custom data source feature, and a paid developer account. Building from source is free and keeps the feature.

**Why do I see `?` after a price?**
The last update for that symbol is more than 15 seconds old, so the number may be stale.

**Where are my settings?**
`~/Library/Application Support/Tickbar/config.json`. A short price history used for the change indicator is stored next to it.

## Contributing

Issues and pull requests are welcome. Please open an issue first for anything larger than a small fix. Build with `swift build` and test by running the app.

## License

[MIT](LICENSE)
