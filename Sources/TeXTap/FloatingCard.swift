import AppKit
import UniformTypeIdentifiers

/// A non-activating card that shows a rendered formula next to the pointer.
/// It never takes focus, so the app the user selected text in stays active.
@MainActor
final class FloatingCard: NSPanel {
    var onClose: (() -> Void)?
    var onWillSave: (() -> Void)?
    /// Where Copy writes; tests substitute a private pasteboard.
    var pasteboard = NSPasteboard.general

    private let renderer = Renderer()
    private var renderTask: Task<Void, Never>?
    private(set) var png: Data?
    private var pointer: CGPoint = .zero
    private var previousApp: NSRunningApplication?
    private var monitors: [Any] = []
    private var observers: [NSObjectProtocol] = []
    private var isSaving = false
    private(set) var isDismissed = false

    private let effect = NSVisualEffectView()
    private let plate = NSView()
    let imageView = NSImageView()
    private let spinner = NSProgressIndicator()
    let message = NSTextField(wrappingLabelWithString: "")
    let copyButton: NSButton = CardButton(title: "Copy", target: nil, action: nil)
    let saveButton: NSButton = CardButton(title: "Save…", target: nil, action: nil)
    let closeButton: NSButton = CardButton()

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    init() {
        super.init(contentRect: .zero, styleMask: [.nonactivatingPanel, .borderless], backing: .buffered, defer: true)
        isFloatingPanel = true
        level = .floating
        collectionBehavior = [.fullScreenAuxiliary, .moveToActiveSpace, .transient, .ignoresCycle]
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        backgroundColor = .clear
        isOpaque = false
        hasShadow = true
        animationBehavior = .utilityWindow
        title = "TeXTap"

        effect.material = .popover
        effect.state = .active
        effect.blendingMode = .behindWindow
        effect.wantsLayer = true
        effect.layer?.cornerRadius = 12
        effect.layer?.masksToBounds = true
        contentView = effect

        // The exported PNG is black ink, so the math always sits on white.
        plate.wantsLayer = true
        plate.layer?.backgroundColor = NSColor.white.cgColor
        plate.layer?.cornerRadius = 8
        plate.appearance = NSAppearance(named: .aqua)
        effect.addSubview(plate)

        imageView.imageScaling = .scaleProportionallyDown
        imageView.setAccessibilityLabel("Rendered formula")
        spinner.style = .spinning
        spinner.controlSize = .small
        message.textColor = NSColor(white: 0.15, alpha: 1)
        message.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        for view in [imageView, spinner, message] as [NSView] { plate.addSubview(view) }

        for button in [copyButton, saveButton] {
            button.controlSize = .small
            button.bezelStyle = .rounded
            button.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
            button.target = self
            effect.addSubview(button)
        }
        copyButton.action = #selector(copyPNG)
        saveButton.action = #selector(savePNG)
        closeButton.image = NSImage(systemSymbolName: "xmark.circle.fill", accessibilityDescription: "Close")
        closeButton.isBordered = false
        closeButton.contentTintColor = .secondaryLabelColor
        closeButton.target = self
        closeButton.action = #selector(closeCard)
        effect.addSubview(closeButton)
    }

    // MARK: Presenting

    func present(source: String, pointer: CGPoint, previousApp: NSRunningApplication?) {
        self.pointer = pointer
        self.previousApp = previousApp
        showLoading()
        orderFrontRegardless()
        installDismissalTriggers()
        renderTask = Task { [weak self] in
            guard let self else { return }
            do {
                let data = try await self.renderer.render(source)
                guard !Task.isCancelled, !self.isDismissed else { return }
                self.showImage(data)
            } catch {
                guard !Task.isCancelled, !self.isDismissed else { return }
                self.showError((error as? FormulaError)?.localizedDescription ?? FormulaError.render.localizedDescription)
            }
        }
    }

    private func showLoading() {
        png = nil
        imageView.isHidden = true; message.isHidden = true; spinner.isHidden = false
        spinner.startAnimation(nil)
        setButtons(enabled: false)
        layout(content: CGSize(width: CardLayout.minimumWidth - 2 * (CardLayout.margin + CardLayout.platePadding), height: 32))
        spinner.frame = NSRect(x: (plate.bounds.width - 16) / 2, y: (plate.bounds.height - 16) / 2, width: 16, height: 16)
    }

    private func showImage(_ data: Data) {
        guard let image = NSImage(data: data), let rep = image.representations.first else {
            showError(FormulaError.render.localizedDescription); return
        }
        let size = CardLayout.imageSize(pixels: CGSize(width: rep.pixelsWide, height: rep.pixelsHigh))
        image.size = size
        png = data
        imageView.image = image
        spinner.stopAnimation(nil); spinner.isHidden = true; message.isHidden = true; imageView.isHidden = false
        setButtons(enabled: true)
        layout(content: size)
        imageView.frame = NSRect(x: CardLayout.platePadding, y: CardLayout.platePadding, width: size.width, height: size.height)
        // Center a narrow image when the card is held at its minimum width.
        imageView.frame.origin.x = (plate.bounds.width - size.width) / 2
    }

    private func showError(_ text: String) {
        spinner.stopAnimation(nil); spinner.isHidden = true; imageView.isHidden = true; message.isHidden = false
        message.stringValue = text
        setButtons(enabled: false)
        let width: CGFloat = 300
        let height = ceil(message.cell!.cellSize(forBounds: NSRect(x: 0, y: 0, width: width, height: .greatestFiniteMagnitude)).height)
        layout(content: CGSize(width: width, height: height))
        message.frame = NSRect(x: CardLayout.platePadding, y: CardLayout.platePadding, width: width, height: height)
    }

    /// Sizes the card around content of `size` and places it next to the pointer.
    private func layout(content size: CGSize) {
        let card = CardLayout.cardSize(content: size)
        let screen = NSScreen.screens.first { NSMouseInRect(pointer, $0.frame, false) } ?? NSScreen.main
        let frame = CardLayout.frame(cardSize: card, pointer: pointer, visibleFrame: screen?.visibleFrame ?? NSRect(origin: .zero, size: card))
        setFrame(frame, display: true)
        effect.frame = NSRect(origin: .zero, size: card)

        let m = CardLayout.margin, row = CardLayout.buttonRowHeight
        let plateY = m + row + CardLayout.spacing
        plate.frame = NSRect(x: m, y: plateY, width: card.width - 2 * m, height: card.height - plateY - m)

        layoutButtons()
        closeButton.frame = NSRect(x: card.width - m - 20, y: m + (row - 20) / 2, width: 20, height: 20)
        invalidateShadow()
    }

    private func layoutButtons() {
        let m = CardLayout.margin, row = CardLayout.buttonRowHeight
        copyButton.sizeToFit(); saveButton.sizeToFit()
        copyButton.frame.origin = NSPoint(x: m, y: m + (row - copyButton.frame.height) / 2)
        saveButton.frame.origin = NSPoint(x: copyButton.frame.maxX + 6, y: m + (row - saveButton.frame.height) / 2)
    }

    private func setButtons(enabled: Bool) {
        copyButton.isEnabled = enabled
        saveButton.isEnabled = enabled
    }

    // MARK: Actions

    @objc private func copyPNG() {
        guard let png else { return }
        pasteboard.clearContents()
        pasteboard.setData(png, forType: .png)
        copyButton.title = "Copied"
        layoutButtons()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            guard let self, !self.isDismissed else { return }
            self.copyButton.title = "Copy"
            self.layoutButtons()
        }
    }

    @objc private func savePNG() {
        guard let png else { return }
        // A save panel needs a key window, so TeXTap activates only for this.
        isSaving = true
        onWillSave?()
        level = .normal
        NSApp.activate(ignoringOtherApps: true)
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        panel.nameFieldStringValue = "formula.png"
        panel.begin { [weak self] response in
            guard let self else { return }
            if response == .OK, let url = panel.url {
                do { try png.write(to: url, options: .atomic) }
                catch {
                    let alert = NSAlert()
                    alert.messageText = "Could not save PNG"
                    alert.informativeText = "Choose a writable folder and try again."
                    alert.runModal()
                }
            }
            self.isSaving = false
            let previous = self.previousApp
            self.dismiss()
            Self.reactivate(previous)
        }
    }

    @objc private func closeCard() { dismiss() }

    /// Returns focus to the app the user was in before saving.
    static func reactivate(_ app: NSRunningApplication?) {
        guard let app, app.processIdentifier != ProcessInfo.processInfo.processIdentifier, !app.isTerminated else { return }
        if #available(macOS 14.0, *) {
            NSApp.yieldActivation(to: app)
            app.activate()
        } else {
            app.activate(options: [.activateIgnoringOtherApps])
        }
    }

    // MARK: Dismissal

    private func installDismissalTriggers() {
        let clicks: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        // Clicks in other apps. Global mouse monitors need no Accessibility permission.
        if let global = NSEvent.addGlobalMonitorForEvents(matching: clicks, handler: { [weak self] _ in
            Task { @MainActor in self?.dismissUnlessSaving() }
        }) { monitors.append(global) }
        // Clicks in TeXTap's other windows; clicks inside the card pass through.
        if let local = NSEvent.addLocalMonitorForEvents(matching: clicks, handler: { [weak self] event in
            if let self, event.window !== self { self.dismissUnlessSaving() }
            return event
        }) { monitors.append(local) }

        let center = NSWorkspace.shared.notificationCenter
        observers.append(center.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            Task { @MainActor in
                // TeXTap itself and the app the formula came from do not count as moving on.
                guard let self, let pid = app?.processIdentifier,
                      pid != ProcessInfo.processInfo.processIdentifier,
                      pid != self.previousApp?.processIdentifier else { return }
                self.dismissUnlessSaving()
            }
        })
        observers.append(center.addObserver(forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.dismissUnlessSaving() }
        })
    }

    private func dismissUnlessSaving() {
        if !isSaving { dismiss() }
    }

    func dismiss() {
        guard !isDismissed else { return }
        isDismissed = true
        renderTask?.cancel()
        monitors.forEach(NSEvent.removeMonitor)
        monitors.removeAll()
        observers.forEach(NSWorkspace.shared.notificationCenter.removeObserver)
        observers.removeAll()
        orderOut(nil)
        close()
        onClose?()
    }
}

/// The card never becomes key, so every click is a "first mouse" click into an inactive
/// window. Buttons must accept it or they would ignore clicks entirely.
private final class CardButton: NSButton {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
