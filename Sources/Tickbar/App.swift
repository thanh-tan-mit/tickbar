import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var engine: Engine?
    private var controller: StatusController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let engine = Engine()
        self.engine = engine
        controller = StatusController(engine: engine)
        engine.start()
    }
}

@MainActor
@main
struct TickbarApp {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.run()
    }
}
