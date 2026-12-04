import AppKit
import ServiceManagement

private extension NSColor {
    convenience init(hex: UInt32) {
        self.init(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }

    static func dynamic(light: UInt32, dark: UInt32) -> NSColor {
        NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? NSColor(hex: dark) : NSColor(hex: light)
        }
    }
}

private enum Palette {
    static let up = NSColor.dynamic(light: 0x075834, dark: 0x83E7AB)
    static let down = NSColor.dynamic(light: 0x8D1927, dark: 0xFFADB5)
    static let neutral = NSColor.dynamic(light: 0x394755, dark: 0xBDC7D4)
    static let stale = NSColor.dynamic(light: 0x754307, dark: 0xFFD28A)
}

@MainActor
final class StatusController: NSObject, NSMenuDelegate {
    private let engine: Engine
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let menu = NSMenu()
    private var lastTitle = ""
    private var staleTimer: Timer?
    private var rowTitles: [(item: NSMenuItem, normal: NSAttributedString, highlighted: NSAttributedString)] = []

    private static let titleWidthBudget: CGFloat = 260
    private static let priceTabStop: CGFloat = 226
    private static let changeTabStop: CGFloat = 296

    init(engine: Engine) {
        self.engine = engine
        super.init()
        menu.delegate = self
        statusItem.menu = menu
        statusItem.button?.image = Self.makeMarkImage()
        statusItem.button?.imagePosition = .imageLeft
        engine.onChange = { [weak self] in self?.refreshTitle() }
        refreshTitle()
        staleTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refreshTitle() }
        }
    }

    // MARK: Menu bar

    // Monochrome mark (template image): the system tints it for light, dark and selected states.
    private static func makeMarkImage() -> NSImage {
        let image = NSImage(size: NSSize(width: 14, height: 14), flipped: true) { rect in
            let scale = rect.width / 16
            let line = NSBezierPath()
            line.move(to: NSPoint(x: 3.7 * scale, y: 9 * scale))
            line.line(to: NSPoint(x: 6 * scale, y: 6.7 * scale))
            line.line(to: NSPoint(x: 8 * scale, y: 8.2 * scale))
            line.line(to: NSPoint(x: 12.3 * scale, y: 4.6 * scale))
            line.lineWidth = 1.7 * scale
            line.lineCapStyle = .round
            line.lineJoinStyle = .round
            NSColor.black.setStroke()
            line.stroke()
            let bar = NSBezierPath(roundedRect: NSRect(x: 4 * scale, y: 10.4 * scale, width: 8 * scale, height: 1.7 * scale),
                                   xRadius: 0.85 * scale, yRadius: 0.85 * scale)
            NSColor.black.setFill()
            bar.fill()
            return true
        }
        image.isTemplate = true
        return image
    }

    private func refreshTitle() {
        let font = NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .medium)
        func text(_ string: String, color: NSColor? = nil) -> NSAttributedString {
            var attributes: [NSAttributedString.Key: Any] = [.font: font]
            if let color { attributes[.foregroundColor] = color }
            return NSAttributedString(string: string, attributes: attributes)
        }

        let selected = engine.config.selected
        let title = NSMutableAttributedString()
        var spoken: [String] = []

        if selected.isEmpty {
            title.append(text(L10n.tr(.chooseSymbols)))
            spoken = [L10n.tr(.noSymbolsSelected)]
        } else {
            let budget = Self.titleWidthBudget - 18
            var visible = 0
            for id in selected {
                let part = NSMutableAttributedString()
                let short = engine.label(for: id).short
                if let quote = engine.quotes[id] {
                    part.append(text("\(short) \(Fmt.price(quote.price))"))
                    if let change = engine.change(for: id), abs(change.percent) >= 0.005 {
                        part.append(text(change.diff >= 0 ? "▲" : "▼", color: change.diff >= 0 ? .systemGreen : .systemRed))
                    }
                    if engine.isStale(id) { part.append(text("!", color: .systemOrange)) }
                } else {
                    part.append(text("\(short) …"))
                }
                let candidate = NSMutableAttributedString(attributedString: title)
                if visible > 0 { candidate.append(text(" · ")) }
                candidate.append(part)
                let reserve: CGFloat = visible + 1 < selected.count ? 30 : 0
                if visible > 0 && candidate.size().width + reserve > budget { break }
                title.setAttributedString(candidate)
                visible += 1
            }
            if visible < selected.count { title.append(text(" +\(selected.count - visible)")) }

            let profits = engine.config.positions.compactMap { engine.profit(of: $0) }
            if !profits.isEmpty {
                let total = profits.reduce(0, +)
                title.append(text(" · P/L \(Fmt.money(total))", color: total >= 0 ? .systemGreen : .systemRed))
            }
            spoken = selected.map { spokenDescription(for: $0) }
        }

        guard title.string != lastTitle else { return }
        lastTitle = title.string
        statusItem.button?.attributedTitle = title
        statusItem.button?.setAccessibilityLabel("Tickbar. " + spoken.joined(separator: ". "))
    }

    // MARK: Dropdown

    func menuNeedsUpdate(_ menu: NSMenu) {
        engine.reloadConfigFromDisk()
        rebuildMenu()
    }

    func menu(_ menu: NSMenu, willHighlight item: NSMenuItem?) {
        for row in rowTitles {
            row.item.attributedTitle = row.item === item ? row.highlighted : row.normal
        }
    }

    private func rebuildMenu() {
        menu.removeAllItems()
        rowTitles = []
        let selected = engine.config.selected

        menu.addItem(caption(L10n.tr(.indicativePrices)))
        if selected.isEmpty { menu.addItem(disabled(L10n.tr(.noSymbolsSelected))) }
        for id in selected { menu.addItem(quoteItem(id)) }

        let positionItems = engine.config.positions.compactMap { position -> NSMenuItem? in
            guard let profit = engine.profit(of: position) else { return nil }
            let text = "\(position.side.uppercased()) \(position.lots) \(engine.label(for: position.symbol).short) @ \(Fmt.price(position.entry))   \(Fmt.money(profit))"
            let item = NSMenuItem()
            item.attributedTitle = NSAttributedString(string: text, attributes: [
                .foregroundColor: profit >= 0 ? Palette.up : Palette.down,
                .font: NSFont.menuFont(ofSize: 0),
            ])
            return item
        }
        if !positionItems.isEmpty {
            menu.addItem(.separator())
            menu.addItem(caption(L10n.tr(.positionsHeader)))
            positionItems.forEach(menu.addItem)
        }

        menu.addItem(.separator())
        let pickItem = NSMenuItem(title: L10n.tr(.chooseSymbols), action: nil, keyEquivalent: "")
        pickItem.submenu = symbolPickerMenu()
        menu.addItem(pickItem)
        menu.addItem(action(L10n.tr(.addSymbol), #selector(addSymbol)))
        menu.addItem(action(L10n.tr(.importSource), #selector(importProvider)))
        menu.addItem(.separator())
        engine.providerErrors.forEach { menu.addItem(disabled(L10n.tr(.providerError, issueText($0)))) }
        menu.addItem(action(L10n.tr(.openSourceFolder), #selector(openProvidersFolder)))
        menu.addItem(action(L10n.tr(.editSettings), #selector(openConfig)))
        let languageItem = NSMenuItem(title: L10n.tr(.language), action: nil, keyEquivalent: "")
        languageItem.submenu = languageMenu()
        menu.addItem(languageItem)
        let launchItem = action(L10n.tr(.launchAtLogin), #selector(toggleLaunchAtLogin))
        launchItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(launchItem)
        menu.addItem(.separator())
        menu.addItem(action(L10n.tr(.quit), #selector(quit), key: "q"))
    }

    private func ageText(_ seconds: TimeInterval) -> String {
        seconds < 60 ? L10n.tr(.seconds, Int(seconds)) : L10n.tr(.minutes, Int(seconds / 60))
    }

    private func spokenDescription(for id: String) -> String {
        let labels = engine.label(for: id)
        guard let quote = engine.quotes[id] else { return L10n.tr(.speechFetching, labels.name) }
        var pieces = [labels.name, SymbolID.split(id).code]
        if let kind = engine.kind(for: id) { pieces.append(L10n.kind(kind)) }
        pieces.append(Fmt.price(quote.price))
        if let change = engine.change(for: id) {
            pieces.append(L10n.tr(change.diff >= 0 ? .speechUp : .speechDown, Fmt.percent(change.percent), change.reference))
        }
        if engine.isStale(id), let age = engine.age(of: id) { pieces.append(L10n.tr(.speechStale, ageText(age))) }
        return pieces.joined(separator: ", ")
    }

    private func quoteItem(_ id: String) -> NSMenuItem {
        let item = NSMenuItem()
        let titles = rowAttributedTitles(for: id)
        item.attributedTitle = titles.normal
        item.setAccessibilityLabel(spokenDescription(for: id))
        rowTitles.append((item, titles.normal, titles.highlighted))

        let submenu = NSMenu()
        let labels = engine.label(for: id)
        if let quote = engine.quotes[id] {
            let isMid = quote.bid != nil && quote.ask != nil
            submenu.addItem(disabled(L10n.tr(isMid ? .midPrice : .lastTrade)))
            if let bid = quote.bid, let ask = quote.ask {
                submenu.addItem(disabled("Bid \(Fmt.price(bid)) · Ask \(Fmt.price(ask))"))
            }
            if let change = engine.change(for: id) {
                submenu.addItem(disabled(L10n.tr(.change, Fmt.signed(change.diff, scale: quote.price), Fmt.signedPercent(change.percent))))
                submenu.addItem(disabled(L10n.tr(.versus, change.reference)))
            } else {
                submenu.addItem(disabled(L10n.tr(.noReference)))
            }
            let time = DateFormatter()
            time.dateFormat = "HH:mm:ss"
            submenu.addItem(disabled(L10n.tr(.sourceLine, SymbolID.split(id).provider, time.string(from: quote.timestamp))))
            submenu.addItem(.separator())
        } else {
            submenu.addItem(disabled(L10n.tr(.fetchingNamed, labels.name)))
            submenu.addItem(.separator())
        }
        let remove = action(L10n.tr(.removeSymbol), #selector(toggleSymbol(_:)))
        remove.representedObject = id
        submenu.addItem(remove)
        item.submenu = submenu
        return item
    }

    // Two-line row with right-aligned price and change columns (tab stops), so digits line up.
    private func rowAttributedTitles(for id: String) -> (normal: NSAttributedString, highlighted: NSAttributedString) {
        let labels = engine.label(for: id)
        let quote = engine.quotes[id]
        let priceText = quote.map { Fmt.price($0.price) } ?? "—"
        var changeText = "—"
        var changeColor = Palette.neutral
        if let change = engine.change(for: id) {
            if abs(change.percent) < 0.005 {
                changeText = "0.00%"
            } else {
                changeText = Fmt.signedPercent(change.percent)
                changeColor = change.diff >= 0 ? Palette.up : Palette.down
            }
        }
        let subtitle = [SymbolID.split(id).code, engine.kind(for: id).map { L10n.kind($0) }].compactMap { $0 }.joined(separator: " · ")
        var health: String?
        if quote == nil {
            health = L10n.tr(.fetching)
        } else if engine.isStale(id), let age = engine.age(of: id) {
            health = L10n.tr(.stale, ageText(age))
        }

        let style = NSMutableParagraphStyle()
        style.tabStops = [
            NSTextTab(textAlignment: .right, location: Self.priceTabStop, options: [:]),
            NSTextTab(textAlignment: .right, location: Self.changeTabStop, options: [:]),
        ]
        style.lineSpacing = 1

        func build(highlighted: Bool) -> NSAttributedString {
            let primary: NSColor = highlighted ? .selectedMenuItemTextColor : .labelColor
            let secondary: NSColor = highlighted ? .selectedMenuItemTextColor : .secondaryLabelColor
            let result = NSMutableAttributedString()
            func add(_ string: String, _ font: NSFont, _ color: NSColor) {
                result.append(NSAttributedString(string: string, attributes: [.font: font, .foregroundColor: color]))
            }
            add(labels.name, .systemFont(ofSize: 13, weight: .medium), primary)
            add("\t" + priceText, .monospacedDigitSystemFont(ofSize: 13, weight: .semibold), primary)
            add("\t" + changeText, .monospacedDigitSystemFont(ofSize: 12, weight: .medium), highlighted ? primary : changeColor)
            add("\n" + subtitle, .systemFont(ofSize: 11), secondary)
            if let health {
                add("\t" + health, .systemFont(ofSize: 11, weight: .medium), highlighted ? primary : Palette.stale)
            }
            result.addAttribute(.paragraphStyle, value: style, range: NSRange(location: 0, length: result.length))
            return result
        }
        return (build(highlighted: false), build(highlighted: true))
    }

    private func symbolPickerMenu() -> NSMenu {
        let submenu = NSMenu()
        for provider in engine.providers {
            if submenu.items.count > 0 { submenu.addItem(.separator()) }
            submenu.addItem(disabled(L10n.providerTitle(provider)))
            var codes = provider.presets.map { ($0.code, L10n.presetName(providerName: provider.name, preset: $0)) }
            for id in engine.config.custom {
                let parts = SymbolID.split(id)
                if parts.provider == provider.name, !codes.contains(where: { $0.0 == parts.code }) {
                    codes.append((parts.code, parts.code))
                }
            }
            for (code, name) in codes {
                let id = SymbolID.make(provider: provider.name, code: code)
                let item = action("\(name) (\(code))", #selector(toggleSymbol(_:)))
                item.representedObject = id
                item.state = engine.config.selected.contains(id) ? .on : .off
                submenu.addItem(item)
            }
        }
        return submenu
    }

    private func caption(_ title: String) -> NSMenuItem {
        let item = NSMenuItem()
        item.attributedTitle = NSAttributedString(string: title, attributes: [
            .font: NSFont.systemFont(ofSize: 11, weight: .medium),
            .foregroundColor: NSColor.secondaryLabelColor,
        ])
        item.isEnabled = false
        return item
    }

    private func disabled(_ title: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }

    private func action(_ title: String, _ selector: Selector, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: selector, keyEquivalent: key)
        item.target = self
        return item
    }

    private func issueText(_ issue: ProviderIssue) -> String {
        switch issue {
        case .metaFailed(let file): return L10n.tr(.issueMetaFailed, file)
        case .duplicate(let file, let name): return L10n.tr(.issueDuplicate, file, name)
        }
    }

    private func languageMenu() -> NSMenu {
        let submenu = NSMenu()
        for language in Language.allCases {
            let item = action(language.nativeName, #selector(selectLanguage(_:)))
            item.representedObject = language.rawValue
            item.state = L10n.current == language ? .on : .off
            submenu.addItem(item)
        }
        return submenu
    }

    // MARK: Actions

    @objc private func selectLanguage(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let language = Language(rawValue: raw) else { return }
        engine.setLanguage(language)
        lastTitle = ""
        refreshTitle()
    }

    @objc private func toggleSymbol(_ sender: NSMenuItem) {
        if let id = sender.representedObject as? String { engine.toggle(id) }
    }

    @objc private func addSymbol() {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = L10n.tr(.addTitle)
        alert.informativeText = L10n.tr(.addInfo)
        let popup = NSPopUpButton(frame: NSRect(x: 0, y: 34, width: 300, height: 26))
        popup.addItems(withTitles: engine.providers.map { L10n.providerTitle($0) })
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 300, height: 24))
        field.placeholderString = L10n.tr(.addPlaceholder)
        let box = NSView(frame: NSRect(x: 0, y: 0, width: 300, height: 62))
        box.addSubview(popup)
        box.addSubview(field)
        alert.accessoryView = box
        alert.addButton(withTitle: L10n.tr(.addButton))
        alert.addButton(withTitle: L10n.tr(.cancelButton))
        alert.window.initialFirstResponder = field
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        let code = field.stringValue.trimmingCharacters(in: .whitespaces)
        guard !code.isEmpty, popup.indexOfSelectedItem >= 0 else { return }
        let provider = engine.providers[popup.indexOfSelectedItem]
        Task {
            let result = await provider.fetch(codes: [code])
            guard let canonical = result.keys.first(where: { $0.caseInsensitiveCompare(code) == .orderedSame }) ?? result.keys.first else {
                showMessage(L10n.tr(.addFailed, code, L10n.providerTitle(provider)))
                return
            }
            engine.addCustom(SymbolID.make(provider: provider.name, code: canonical))
        }
    }

    @objc private func importProvider() {
        NSApp.activate(ignoringOtherApps: true)
        let panel = NSOpenPanel()
        panel.message = L10n.tr(.importPanel)
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let confirm = NSAlert()
        confirm.alertStyle = .warning
        confirm.messageText = L10n.tr(.importConfirmTitle)
        confirm.informativeText = L10n.tr(.importConfirmBody)
        confirm.addButton(withTitle: L10n.tr(.cancelButton))
        confirm.addButton(withTitle: L10n.tr(.importButton))
        guard confirm.runModal() == .alertSecondButtonReturn else { return }
        do {
            try engine.importProvider(from: url)
            showMessage(L10n.tr(.importDone))
        } catch let error as ImportError {
            showMessage(error.message)
        } catch {
            showMessage(L10n.tr(.importFailed, error.localizedDescription))
        }
    }

    @objc private func openProvidersFolder() {
        NSWorkspace.shared.open(engine.providersDirectory)
    }

    @objc private func openConfig() {
        let textEdit = URL(fileURLWithPath: "/System/Applications/TextEdit.app")
        NSWorkspace.shared.open([engine.configURL], withApplicationAt: textEdit, configuration: NSWorkspace.OpenConfiguration())
    }

    @objc private func toggleLaunchAtLogin() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            showMessage(L10n.tr(.launchAtLoginError, error.localizedDescription))
        }
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }

    private func showMessage(_ text: String) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "Tickbar"
        alert.informativeText = text
        alert.runModal()
    }
}
