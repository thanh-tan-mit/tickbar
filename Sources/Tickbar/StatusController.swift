import AppKit
import ServiceManagement

@MainActor
final class StatusController: NSObject, NSMenuDelegate {
    private let engine: Engine
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let menu = NSMenu()
    private var lastTitle = ""
    private var staleTimer: Timer?
    private static let staleAfter: TimeInterval = 15

    init(engine: Engine) {
        self.engine = engine
        super.init()
        menu.delegate = self
        statusItem.menu = menu
        engine.onChange = { [weak self] in self?.refreshTitle() }
        refreshTitle()
        staleTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refreshTitle() }
        }
    }

    // MARK: Tiêu đề trên menu bar

    private func refreshTitle() {
        let font = NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .medium)
        let title = NSMutableAttributedString()
        func append(_ text: String, color: NSColor? = nil) {
            var attributes: [NSAttributedString.Key: Any] = [.font: font]
            if let color { attributes[.foregroundColor] = color }
            title.append(NSAttributedString(string: text, attributes: attributes))
        }

        let selected = engine.config.selected
        if selected.isEmpty {
            append("📈 Chọn mã")
        } else {
            append(selected[0].contains("XAU") ? "🥇 " : "📈 ")
            for (index, id) in selected.enumerated() {
                if index > 0 { append(" · ") }
                let short = engine.label(for: id).short
                guard let quote = engine.quotes[id] else { append("\(short) …"); continue }
                append("\(short) \(Fmt.price(quote.price))")
                if let change = engine.change(for: id) {
                    append(change.diff >= 0 ? "▲" : "▼", color: change.diff >= 0 ? .systemGreen : .systemRed)
                }
                if Date().timeIntervalSince(quote.timestamp) > Self.staleAfter { append("?") }
            }
            let profits = engine.config.positions.compactMap { engine.profit(of: $0) }
            if !profits.isEmpty {
                let total = profits.reduce(0, +)
                append(" · P/L \(Fmt.signed(total))", color: total >= 0 ? .systemGreen : .systemRed)
            }
        }
        guard title.string != lastTitle else { return }
        lastTitle = title.string
        statusItem.button?.attributedTitle = title
    }

    // MARK: Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        engine.reloadConfigFromDisk()
        rebuildMenu()
    }

    private func colored(_ text: String, _ color: NSColor) -> NSAttributedString {
        NSAttributedString(string: text, attributes: [.foregroundColor: color, .font: NSFont.menuFont(ofSize: 0)])
    }

    private func rebuildMenu() {
        menu.removeAllItems()
        let selected = engine.config.selected
        if selected.isEmpty {
            menu.addItem(disabled("Chưa chọn mã nào"))
        }
        for id in selected { menu.addItem(symbolItem(id)) }

        let positionItems = engine.config.positions.compactMap { position -> NSMenuItem? in
            guard let profit = engine.profit(of: position) else { return nil }
            let text = "\(position.side.uppercased()) \(position.lots) \(engine.label(for: position.symbol).short) @ \(Fmt.price(position.entry))  →  \(Fmt.signed(profit))"
            let item = NSMenuItem()
            item.attributedTitle = colored(text, profit >= 0 ? .systemGreen : .systemRed)
            return item
        }
        if !positionItems.isEmpty {
            menu.addItem(.separator())
            menu.addItem(disabled("Vị thế"))
            positionItems.forEach(menu.addItem)
        }

        menu.addItem(.separator())
        let pickItem = NSMenuItem(title: "Chọn mã", action: nil, keyEquivalent: "")
        pickItem.submenu = symbolPickerMenu()
        menu.addItem(pickItem)
        menu.addItem(action("Thêm mã…", #selector(addSymbol)))
        menu.addItem(action("Nhập nguồn dữ liệu…", #selector(importProvider)))
        menu.addItem(.separator())
        engine.providerErrors.forEach { menu.addItem(disabled("Nguồn lỗi: \($0)")) }
        menu.addItem(action("Mở thư mục nguồn dữ liệu", #selector(openProvidersFolder)))
        menu.addItem(action("Sửa cấu hình (vị thế, mã)", #selector(openConfig)))
        let launchItem = action("Mở cùng máy", #selector(toggleLaunchAtLogin))
        launchItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(launchItem)
        menu.addItem(.separator())
        menu.addItem(action("Thoát", #selector(quit), key: "q"))
    }

    private func symbolItem(_ id: String) -> NSMenuItem {
        let labels = engine.label(for: id)
        let item = NSMenuItem()
        let submenu = NSMenu()
        guard let quote = engine.quotes[id] else {
            item.title = "\(labels.name) (\(labels.short)): đang lấy giá…"
            return item
        }
        var text = "\(labels.name) (\(labels.short))   \(Fmt.price(quote.price))"
        var color = NSColor.labelColor
        if let change = engine.change(for: id) {
            color = change.diff >= 0 ? .systemGreen : .systemRed
            text += "   \(change.diff >= 0 ? "▲" : "▼")\(Fmt.percent(change.percent))"
            submenu.addItem(disabled("Thay đổi \(Fmt.signed(change.diff)) (\(Fmt.percent(change.percent)))"))
        }
        item.attributedTitle = colored(text, color)
        if let bid = quote.bid, let ask = quote.ask {
            submenu.insertItem(disabled("Bid \(Fmt.price(bid)) · Ask \(Fmt.price(ask))"), at: 0)
        }
        let time = DateFormatter()
        time.dateFormat = "HH:mm:ss"
        submenu.addItem(disabled("Nguồn \(SymbolID.split(id).provider) · \(time.string(from: quote.timestamp))"))
        submenu.addItem(.separator())
        let remove = action("Bỏ mã này", #selector(toggleSymbol(_:)))
        remove.representedObject = id
        submenu.addItem(remove)
        item.submenu = submenu
        return item
    }

    private func symbolPickerMenu() -> NSMenu {
        let submenu = NSMenu()
        for provider in engine.providers {
            if submenu.items.count > 0 { submenu.addItem(.separator()) }
            submenu.addItem(disabled(provider.title))
            var codes = provider.presets.map { ($0.code, $0.name) }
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

    // MARK: Hành động

    @objc private func toggleSymbol(_ sender: NSMenuItem) {
        if let id = sender.representedObject as? String { engine.toggle(id) }
    }

    @objc private func addSymbol() {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "Thêm mã"
        alert.informativeText = "Chọn nguồn và nhập mã (ví dụ AAPL, ETHUSDT, XAU/USD)."
        let popup = NSPopUpButton(frame: NSRect(x: 0, y: 34, width: 300, height: 26))
        popup.addItems(withTitles: engine.providers.map { $0.title })
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 300, height: 24))
        field.placeholderString = "Mã"
        let box = NSView(frame: NSRect(x: 0, y: 0, width: 300, height: 62))
        box.addSubview(popup)
        box.addSubview(field)
        alert.accessoryView = box
        alert.addButton(withTitle: "Thêm")
        alert.addButton(withTitle: "Huỷ")
        alert.window.initialFirstResponder = field
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        let code = field.stringValue.trimmingCharacters(in: .whitespaces)
        guard !code.isEmpty, popup.indexOfSelectedItem >= 0 else { return }
        let provider = engine.providers[popup.indexOfSelectedItem]
        Task {
            let result = await provider.fetch(codes: [code])
            guard let canonical = result.keys.first(where: { $0.caseInsensitiveCompare(code) == .orderedSame }) ?? result.keys.first else {
                showMessage("Không lấy được giá cho '\(code)' từ \(provider.title). Kiểm tra lại mã hoặc nguồn.")
                return
            }
            engine.addCustom(SymbolID.make(provider: provider.name, code: canonical))
        }
    }

    @objc private func importProvider() {
        NSApp.activate(ignoringOtherApps: true)
        let panel = NSOpenPanel()
        panel.message = "Chọn file nguồn dữ liệu (chương trình hỗ trợ `meta` và `fetch`)"
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let confirm = NSAlert()
        confirm.alertStyle = .warning
        confirm.messageText = "Nhập nguồn dữ liệu?"
        confirm.informativeText = "File này sẽ được chạy như một chương trình trên máy bạn. Chỉ nhập file bạn tin tưởng."
        confirm.addButton(withTitle: "Huỷ")
        confirm.addButton(withTitle: "Nhập")
        guard confirm.runModal() == .alertSecondButtonReturn else { return }
        do {
            try engine.importProvider(from: url)
            showMessage("Đã nhập nguồn dữ liệu. Vào Chọn mã để bật các mã của nguồn này.")
        } catch let error as ImportError {
            showMessage(error.message)
        } catch {
            showMessage("Không nhập được: \(error.localizedDescription)")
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
            showMessage("Không đổi được chế độ mở cùng máy: \(error.localizedDescription)")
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
