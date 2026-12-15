import AppKit

@main
struct TeXTap {
    @MainActor static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.regular)
        withExtendedLifetime(delegate) { app.run() }
    }
}
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var card: FloatingCard?
    private var hasShownCard = false
    private var lastOtherApp: NSRunningApplication?
    private var returnFocusTo: NSRunningApplication?
    private var returnFocusDeadline = Date.distantPast
    func applicationWillFinishLaunching(_ notification: Notification) {
        // When a service launches TeXTap, the app the user was in is still frontmost here.
        let frontmost = NSWorkspace.shared.frontmostApplication
        if frontmost?.processIdentifier != ProcessInfo.processInfo.processIdentifier { lastOtherApp = frontmost }
    }
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.servicesProvider = self
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] note in
            guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                  app.processIdentifier != ProcessInfo.processInfo.processIdentifier else { return }
            Task { @MainActor in self?.lastOtherApp = app }
        }
        NSUpdateDynamicServices()
        let menu = NSMenu()
        let item = NSMenuItem(); menu.addItem(item)
        let appMenu = NSMenu(); item.submenu = appMenu
        appMenu.addItem(withTitle: "How to Use TeXTap", action: #selector(showHelp), keyEquivalent: "").target = self
        let servicesMenu = NSMenu(title: "Services")
        let servicesItem = NSMenuItem(title: "Services", action: nil, keyEquivalent: "")
        servicesItem.submenu = servicesMenu; appMenu.addItem(servicesItem)
        NSApp.servicesMenu = servicesMenu
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Quit TeXTap", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        NSApp.mainMenu = menu
        if !UserDefaults.standard.bool(forKey: "introduced") {
            UserDefaults.standard.set(true, forKey: "introduced")
            // Defer so a launch triggered by Services can first deliver its selection.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in
                if self?.hasShownCard == false { self?.showHelp() }
            }
        }
    }
    /// macOS activates a service provider when its service runs. TeXTap hands focus straight
    /// back so the user stays in the app (often a browser) they selected the formula in.
    func applicationDidBecomeActive(_ notification: Notification) {
        guard let app = returnFocusTo, Date() < returnFocusDeadline else { return }
        returnFocusTo = nil
        FloatingCard.reactivate(app)
    }
    @objc private func showHelp() {
        let alert = NSAlert()
        alert.messageText = "Render selected LaTeX with TeXTap"
        alert.informativeText = "Move TeXTap to Applications and launch it once. Enable Render LaTeX in System Settings → Keyboard → Keyboard Shortcuts → Services → Text. Select a math fragment in a compatible app, then right-click → Services → Render LaTeX. You can also use the app’s Services menu. Some apps do not expose selected text to Services. Rendering stays offline."
        alert.runModal()
    }
    @objc func renderLaTeX(_ pasteboard: NSPasteboard, userData: String?, error: AutoreleasingUnsafeMutablePointer<NSString?>) {
        guard let source = pasteboard.string(forType: .string) else {
            error.pointee = "Select text in an app that supports macOS Services."; return
        }
        // Capture where the user is before anything changes: the pointer is next to the
        // selection when the service is chosen from a context menu.
        let pointer = NSEvent.mouseLocation
        let frontmost = NSWorkspace.shared.frontmostApplication
        let previous = frontmost?.processIdentifier == ProcessInfo.processInfo.processIdentifier ? lastOtherApp : frontmost
        // The activation may already have happened (cold launch) or may still be on its way.
        returnFocusTo = previous
        returnFocusDeadline = Date().addingTimeInterval(1.5)
        if NSApp.isActive { FloatingCard.reactivate(previous) }
        card?.dismiss()
        let newCard = FloatingCard()
        card = newCard
        hasShownCard = true
        newCard.onWillSave = { [weak self] in self?.returnFocusTo = nil }
        newCard.onClose = { [weak self, weak newCard] in
            if let self, self.card === newCard { self.card = nil }
        }
        newCard.present(source: source, pointer: pointer, previousApp: previous)
    }
}
