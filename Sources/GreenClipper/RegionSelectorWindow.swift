import AppKit

final class RegionSelectorWindow: NSWindow {
    private var startPointWindow: NSPoint = .zero
    private var selectionRectWindow: CGRect = .zero
    private var selectionView: SelectionView?
    private var completion: ((CGRect?) -> Void)?

    static func show(completion: @escaping (CGRect?) -> Void) {
        guard let screen = NSScreen.main else {
            completion(nil)
            return
        }

        let window = RegionSelectorWindow(screen: screen, completion: completion)
        window.makeKeyAndOrderFront(nil)
    }

    private init(screen: NSScreen, completion: @escaping (CGRect?) -> Void) {
        self.completion = completion

        super.init(
            contentRect: screen.frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        self.isOpaque = false
        self.backgroundColor = NSColor.clear
        self.level = .screenSaver
        self.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        self.hasShadow = false
        self.ignoresMouseEvents = false
        self.acceptsMouseMovedEvents = true

        let view = SelectionView(frame: NSRect(origin: .zero, size: screen.frame.size))
        view.autoresizingMask = [.width, .height]
        self.contentView = view
        self.selectionView = view
    }

    override func mouseDown(with event: NSEvent) {
        startPointWindow = event.locationInWindow
        selectionRectWindow = CGRect(origin: startPointWindow, size: .zero)
        selectionView?.selectionRect = selectionRectWindow
    }

    override func mouseDragged(with event: NSEvent) {
        let pointWindow = event.locationInWindow
        let origin = CGPoint(x: min(startPointWindow.x, pointWindow.x), y: min(startPointWindow.y, pointWindow.y))
        let size = CGSize(width: abs(pointWindow.x - startPointWindow.x), height: abs(pointWindow.y - startPointWindow.y))
        selectionRectWindow = CGRect(origin: origin, size: size)
        selectionView?.selectionRect = selectionRectWindow
    }

    override func mouseUp(with event: NSEvent) {
        closeAndReturn(selectionRectWindow.isEmpty ? nil : selectionRectWindow)
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 { // Escape
            closeAndReturn(nil)
        } else {
            super.keyDown(with: event)
        }
    }

    /// Convert a window-coordinate rect to a screen-coordinate rect using
    /// AppKit's own conversion, so we don't have to guess the window's
    /// coordinate orientation.
    private func screenRect(fromWindow rect: CGRect) -> CGRect {
        let originScreen = convertPoint(toScreen: rect.origin)
        let oppositeScreen = convertPoint(toScreen: CGPoint(x: rect.maxX, y: rect.maxY))
        return CGRect(
            x: min(originScreen.x, oppositeScreen.x),
            y: min(originScreen.y, oppositeScreen.y),
            width: abs(oppositeScreen.x - originScreen.x),
            height: abs(oppositeScreen.y - originScreen.y)
        )
    }

    private func closeAndReturn(_ rect: CGRect?) {
        // Hide the overlay and run the capture synchronously while the window
        // is still valid. Closing during the mouseUp event can hang/crash, so
        // we defer the close a little and let capture happen immediately after
        // the overlay is removed from the screen.
        let screenRect = rect.map(screenRect(fromWindow:))
        let completionHandler = completion
        completion = nil
        orderOut(nil)
        completionHandler?(screenRect)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            self?.close()
        }
    }
}

final class SelectionView: NSView {
    var selectionRect: CGRect = .zero {
        didSet { needsDisplay = true }
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        // Dim the rest of the screen
        let path = NSBezierPath(rect: bounds)
        NSColor.black.withAlphaComponent(0.25).setFill()
        path.fill()

        // Clear the selected area so it appears normal brightness
        if !selectionRect.isEmpty {
            let clearPath = NSBezierPath(rect: selectionRect)
            NSColor.clear.setFill()
            clearPath.fill()

            // Draw a border around the selection
            NSColor.white.setStroke()
            let borderPath = NSBezierPath(rect: selectionRect.insetBy(dx: 0.5, dy: 0.5))
            borderPath.lineWidth = 1.0
            borderPath.stroke()

            // Draw size label
            let sizeText = "\(Int(selectionRect.width)) × \(Int(selectionRect.height))"
            let attributes: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 12),
                .foregroundColor: NSColor.white,
                .backgroundColor: NSColor.black.withAlphaComponent(0.5)
            ]
            let textPoint = NSPoint(
                x: selectionRect.minX + 4,
                y: selectionRect.minY + 4
            )
            sizeText.draw(at: textPoint, withAttributes: attributes)
        }
    }
}
