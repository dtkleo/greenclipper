import AppKit
import SwiftUI
import KeyboardShortcuts

class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var settingsWindow: NSWindow?
    private var aboutWindow: NSWindow?
    private let captureManager = CaptureManager()
    private let soundManager = SoundManager()

    func applicationDidFinishLaunching(_ notification: Notification) {
        applyDockIconPolicy()

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.title = "✂"
        }

        registerKeyboardShortcuts()
        buildMenu()
    }

    private func registerKeyboardShortcuts() {
        KeyboardShortcuts.onKeyUp(for: .captureFullScreen) { [weak self] in
            self?.captureFullScreen()
        }
        KeyboardShortcuts.onKeyUp(for: .captureRegion) { [weak self] in
            self?.captureRegion()
        }
        KeyboardShortcuts.onKeyUp(for: .captureLastRegion) { [weak self] in
            self?.captureLastRegion()
        }
        KeyboardShortcuts.onKeyUp(for: .startTimeLapse) { [weak self] in
            self?.startTimeLapse()
        }
        KeyboardShortcuts.onKeyUp(for: .stopTimeLapse) { [weak self] in
            self?.stopTimeLapse()
        }
    }

    private func buildMenu() {
        let menu = NSMenu()

        let fullScreenItem = NSMenuItem(title: "Capture Full Screen", action: #selector(captureFullScreen), keyEquivalent: "")
        fullScreenItem.setShortcut(for: .captureFullScreen)
        let regionItem = NSMenuItem(title: "Capture Region", action: #selector(captureRegion), keyEquivalent: "")
        regionItem.setShortcut(for: .captureRegion)
        let lastRegionItem = NSMenuItem(title: "Capture Last Region", action: #selector(captureLastRegion), keyEquivalent: "")
        lastRegionItem.setShortcut(for: .captureLastRegion)
        let startTimeLapseItem = NSMenuItem(title: "Start Time-Lapse", action: #selector(startTimeLapse), keyEquivalent: "")
        startTimeLapseItem.setShortcut(for: .startTimeLapse)
        let stopTimeLapseItem = NSMenuItem(title: "Stop Time-Lapse", action: #selector(stopTimeLapse), keyEquivalent: "")
        stopTimeLapseItem.setShortcut(for: .stopTimeLapse)
        let aboutItem = NSMenuItem(title: "About GreenClipper", action: #selector(showAbout), keyEquivalent: "")
        let settingsItem = NSMenuItem(title: "Settings…", action: #selector(showSettings), keyEquivalent: ",")
        let quitItem = NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")

        for item in [fullScreenItem, regionItem, lastRegionItem, startTimeLapseItem, stopTimeLapseItem, aboutItem, settingsItem] {
            item.target = self
        }
        quitItem.target = NSApp

        menu.addItem(fullScreenItem)
        menu.addItem(regionItem)
        menu.addItem(lastRegionItem)
        menu.addItem(NSMenuItem.separator())
        menu.addItem(startTimeLapseItem)
        menu.addItem(stopTimeLapseItem)
        menu.addItem(NSMenuItem.separator())
        menu.addItem(settingsItem)
        menu.addItem(NSMenuItem.separator())
        menu.addItem(aboutItem)
        menu.addItem(NSMenuItem.separator())
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    @objc private func captureFullScreen() {
        captureManager.captureFullScreen { [weak self] result in
            self?.handleCaptureResult(result)
        }
    }

    @objc private func captureRegion() {
        RegionSelectorWindow.show { [weak self] rect in
            guard let rect = rect else { return }
            self?.captureManager.captureRegion(rect) { result in
                self?.handleCaptureResult(result)
            }
        }
    }

    @objc private func captureLastRegion() {
        captureManager.captureLastRegion { [weak self] result in
            self?.handleCaptureResult(result)
        }
    }

    @objc private func showSettings() {
        if settingsWindow == nil {
            let contentView = SettingsView()
                .frame(minWidth: 550, maxWidth: 750, minHeight: 500)

            settingsWindow = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 650, height: 710),
                styleMask: [.titled, .closable],
                backing: .buffered,
                defer: false
            )
            settingsWindow?.title = "GreenClipper Settings"
            settingsWindow?.contentView = NSHostingView(rootView: contentView)
            settingsWindow?.isReleasedWhenClosed = false
            settingsWindow?.center()
        }

        settingsWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func startTimeLapse() {
        TimeLapseController.shared.start()
    }

    @objc private func stopTimeLapse() {
        TimeLapseController.shared.stop()
    }

    @objc private func showAbout() {
        if aboutWindow == nil {
            let contentView = AboutView { [weak self] isExpanded in
                self?.resizeAboutWindow(expanded: isExpanded)
            }

            aboutWindow = NSWindow(
                contentRect: centeredAboutFrame(expanded: false),
                styleMask: [.titled, .closable, .resizable],
                backing: .buffered,
                defer: false
            )
            aboutWindow?.title = "About GreenClipper"
            aboutWindow?.contentView = NSHostingView(rootView: contentView)
            aboutWindow?.isReleasedWhenClosed = false
        }

        aboutWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func centeredAboutFrame(expanded: Bool) -> NSRect {
        let size = NSSize(width: 600, height: expanded ? 580 : 240)
        guard let screen = NSScreen.main else {
            return NSRect(origin: .zero, size: size)
        }
        let visibleFrame = screen.visibleFrame
        let x = visibleFrame.midX - size.width / 2
        let y = visibleFrame.midY - size.height / 2
        return NSRect(x: x, y: y, width: size.width, height: size.height)
    }

    private func resizeAboutWindow(expanded: Bool) {
        aboutWindow?.setFrame(centeredAboutFrame(expanded: expanded), display: true, animate: true)
    }

    private func handleCaptureResult(_ result: CaptureResult) {
        DispatchQueue.main.async { [weak self] in
            switch result {
            case .success(let capture):
                Settings.shared.lastCaptureRect = capture.rect
                self?.export(image: capture.image)
                self?.soundManager.playCaptureSound()
            case .failure(let error):
                self?.showError(error)
            }
        }
    }

    private func export(image: NSImage) {
        let settings = Settings.shared

        if settings.copyToClipboard {
            ClipboardExporter.copy(image: image)
        }

        do {
            try FileSaver.save(image: image, settings: settings)
        } catch {
            showError(error)
        }
    }

    private func showError(_ error: Error) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "GreenClipper"
        alert.informativeText = error.localizedDescription
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }

    /// Adjust whether the app appears in the Dock based on user settings.
    func applyDockIconPolicy() {
        let policy: NSApplication.ActivationPolicy = Settings.shared.showDockIcon ? .regular : .accessory
        NSApp.setActivationPolicy(policy)
    }
}
