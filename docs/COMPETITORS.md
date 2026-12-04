# Competitive landscape

Last checked: 2026-12-04. Star counts, features and release status change quickly, so treat this as a snapshot.

## Method and limits

- Searched GitHub for menu bar price tickers (`menubar stock`, `menubar crypto`, `menubar gold`, `menu-bar ticker` in Swift, `swiftbar stock`) and sorted by stars.
- Read each project's README and repository metadata (stars, license, last push). I did **not** read their source code, run them, or measure their latency, so "not mentioned" means "the README does not say", not "the app cannot do it".
- GitHub only. Closed-source and paid apps, and anything on the Mac App Store without a public repository, are not covered.
- I found no Vietnamese-language menu bar ticker with this search. The search was narrow, so treat that as "none found", not "none exist".

## Who competes with Tickbar

| Project | Stars | License | Covers | How prices arrive (per README) | Notable features | Install |
| --- | ---: | --- | --- | --- | --- | --- |
| [StockDock](https://github.com/simonsruggi/StockDock) | 57 | MIT | Stocks, ETFs, indices, crypto, forex (Yahoo symbols), portfolio P&L | WebSocket ticks plus REST refresh | Alerts with Discord/Slack webhooks, multi-currency portfolios, desktop window, universal binary, MCP server for AI assistants | Homebrew, macOS 14+ |
| [TickerBar](https://github.com/TerrifiedBug/tickerbar) | 21 | MIT | Stocks (Yahoo) | Timed refresh | Sparklines and intraday charts, alerts, portfolio, compact two-line bar, pre/after-hours prices | Signed and notarized, Homebrew cask, auto-update, macOS 14+ |
| [StockBar](https://github.com/fhl43211/StockBar) | 32 | MIT | Stocks, currency pairs, crypto (Yahoo) | Refreshes every minute (per README) | Watchlist for stocks, currency pairs and crypto | Not checked |
| [CoinTicker](https://github.com/alecananian/osx-coin-ticker) | 86 | MIT | Crypto only | README says it pulls prices from exchanges (Binance, Coinbase and others) | Choice of exchange, long-running project | Mac App Store |
| [PriceBar](https://github.com/jovix0101/PriceBar) | 0 (created Nov 2026) | MIT | Crypto, gold, silver, US stocks | WebSocket and REST from Binance, Gate, OKX or Bybit | 24-hour chart per row, price alerts, English and Chinese UI, USD or CNY | `.dmg`, not notarized, macOS 14+ |
| [GoldSense Menubar](https://github.com/Electricaz/GoldSense-Menubar) | 0 | none | Gold and silver spot | Every 60 seconds | 30-day chart, gold/silver ratio | Mac App Store (per README) |
| [CryptoTrackerMenuBar](https://github.com/alfianlosari/CryptoTrackerMenuBar) | 53 | none | Crypto | WebSocket (coincap.io) | Tutorial project, last pushed 2022 | Build with Xcode |
| [Fishing Funds](https://github.com/1zilc/fishing-funds) | 1,169 | GPL-3.0 | Chinese funds, indices, stocks, crypto | Not checked | Largest by stars, aimed at the Chinese market | Not checked |
| SwiftBar / xbar plugins (for example [Swift-Bar-Stock-Ticker](https://github.com/greenjacketcoder/Swift-Bar-Stock-Ticker)) | 0–1 | varies | Whatever the script fetches | Polled on a timer | Tiny scripts you can edit | Needs SwiftBar or xbar installed |

The closest rivals are **PriceBar** (same idea: gold, silver and crypto streamed over WebSocket) and **StockDock** (the most complete free app, with alerts, portfolios and WebSocket ticks).

## Tickbar's selling points

Ranked by how much they set Tickbar apart, with the honest caveat for each.

1. **Spot gold and silver with bid/ask, next to streamed crypto, in one bar.** Swissquote provides XAU/USD, XAG/USD, platinum and major forex pairs; Binance provides streamed prices. PriceBar's README says its gold and silver are exchange perpetuals only, GoldSense polls every 60 seconds, and the Yahoo-based apps are stock-focused. *Caveat:* spot gold in Tickbar is polled every second, not streamed.
2. **Bring your own data source.** Any executable that answers `meta` and `fetch` can be imported, with no rebuild. None of the READMEs above mention a comparable extension point. *Caveat:* it is a power-user feature and it means running code, so it is clearly warned about in the app.
3. **Built for lot-based traders.** Positions use `lots × contract size`, the way a gold or forex CFD account reports them, while the stock-oriented rivals model share holdings. *Caveat:* P/L is an estimate from public prices and will not match a broker to the cent.
4. **Five interface languages, including Vietnamese, Japanese and Korean.** PriceBar offers English and Chinese; I found no other menu bar ticker with Vietnamese, Japanese or Korean. *Caveat:* the translations are not reviewed by native speakers.
5. **No account, no API key, no telemetry, free and MIT.** Useful, but StockDock, TickerBar and PriceBar all say the same, so this is table stakes rather than a differentiator.

## Where Tickbar is behind

- **No price alerts.** StockDock, TickerBar and PriceBar all have them. This is the biggest gap.
- **No charts or sparklines.** TickerBar, PriceBar and GoldSense show history; Tickbar shows only a number and a change.
- **No signed, notarized or auto-updating release.** TickerBar is notarized with Homebrew and auto-update; StockDock ships through Homebrew. Tickbar is built from source. A notarized build needs a paid Apple Developer account.
- **Narrow testing.** Built and tested only on macOS 26 with Apple silicon. StockDock ships a universal binary for macOS 14+.
- **No multi-currency portfolio.**

## What to build next, by competitive impact

1. **Price alerts** (native notification, one-shot then re-arm). Closes the biggest gap and uses the existing WebSocket ticks.
2. **A tiny sparkline per row.** The history Tickbar already stores is enough for a rough day line, and it helps the gold-watcher use case.
3. **Native-speaker review of the translations**, now that the interface supports English, Vietnamese, Chinese, Japanese and Korean.
4. **Domestic Vietnamese gold prices** (for example SJC or DOJI), if a reachable, permitted source exists. This is a real gap for the Vietnamese audience, but I could not reach FireAnt or Investing.com from the test machine, so it is unverified.
5. **Universal binary and a Homebrew tap that builds from source**, to remove the install friction without a paid developer account.

## Positioning in one sentence

> The menu bar ticker for people who watch spot gold, forex and crypto together, and want to plug in their own data source.
