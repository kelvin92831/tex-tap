import AppKit
import UniformTypeIdentifiers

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
    private var previews: [PreviewController] = []
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.servicesProvider = self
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
                if self?.previews.isEmpty == true { self?.showHelp() }
            }
        }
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
        let preview = PreviewController()
        previews.append(preview)
        preview.onClose = { [weak self, weak preview] in self?.previews.removeAll { $0 === preview } }
        preview.show(source)
    }
}
@MainActor
final class PreviewController: NSObject, NSWindowDelegate {
    private let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 640, height: 400), styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
    private let imageView = NSImageView()
    private let status = NSTextField(wrappingLabelWithString: "Rendering…")
    private let copy = NSButton(title: "Copy PNG", target: nil, action: nil)
    private let save = NSButton(title: "Save PNG…", target: nil, action: nil)
    private let renderer = Renderer()
    private var png: Data?
    var onClose: (() -> Void)?
    override init() {
        super.init()
        window.title = "TeXTap Preview"; window.delegate = self; window.isReleasedWhenClosed = false
        window.minSize = NSSize(width: 420, height: 260)
        imageView.imageScaling = .scaleProportionallyDown
        imageView.wantsLayer = true; imageView.layer?.backgroundColor = NSColor.white.cgColor
        copy.target = self; copy.action = #selector(copyPNG)
        save.target = self; save.action = #selector(savePNG)
        copy.isEnabled = false; save.isEnabled = false
        let close = NSButton(title: "Close", target: self, action: #selector(closePreview)); close.keyEquivalent = "\u{1b}"
        let buttons = NSStackView(views: [copy, save, close]); buttons.spacing = 12
        let stack = NSStackView(views: [imageView, status, buttons]); stack.orientation = .vertical; stack.spacing = 16
        // Let the image area absorb extra space instead of leaving a gap below the buttons.
        stack.distribution = .fill
        imageView.setContentHuggingPriority(.init(1), for: .vertical)
        // A wide formula shrinks to fit rather than widening the window.
        imageView.setContentCompressionResistancePriority(.init(1), for: .horizontal)
        imageView.setContentCompressionResistancePriority(.init(1), for: .vertical)
        for view in [status, buttons] as [NSView] { view.setContentHuggingPriority(.required, for: .vertical) }
        stack.translatesAutoresizingMaskIntoConstraints = false
        let content = window.contentView!; content.addSubview(stack)
        NSLayoutConstraint.activate([stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20), stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20), stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 20), stack.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -20), imageView.widthAnchor.constraint(equalTo: stack.widthAnchor), imageView.heightAnchor.constraint(greaterThanOrEqualToConstant: 120)])
    }
    func show(_ source: String) {
        window.center(); window.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps: true)
        Task {
            do {
                let data = try await renderer.render(source)
                png = data; imageView.image = NSImage(data: data)
                status.stringValue = "Transparent PNG · black math · 2× resolution"
                copy.isEnabled = true; save.isEnabled = true
            } catch {
                status.stringValue = (error as? FormulaError)?.localizedDescription ?? FormulaError.render.localizedDescription
            }
        }
    }
    @objc private func copyPNG() {
        guard let png else { return }
        NSPasteboard.general.clearContents(); NSPasteboard.general.setData(png, forType: .png)
    }
    @objc private func savePNG() {
        guard let png else { return }
        let panel = NSSavePanel(); panel.allowedContentTypes = [.png]; panel.nameFieldStringValue = "formula.png"
        panel.beginSheetModal(for: window) { response in
            guard response == .OK, let url = panel.url else { return }
            do { try png.write(to: url, options: .atomic) }
            catch { let alert = NSAlert(); alert.messageText = "Could not save PNG"; alert.informativeText = "Choose a writable folder and try again."; alert.beginSheetModal(for: self.window) }
        }
    }
    @objc private func closePreview() { window.close() }
    func windowWillClose(_ notification: Notification) { onClose?() }
}
