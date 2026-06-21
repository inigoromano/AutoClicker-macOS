import AppKit
import CoreGraphics

@MainActor
final class FixedPositionPicker {
    private var windows: [NSWindow] = []
    private var escapeMonitor: Any?
    private var completion: ((CGPoint?) -> Void)?

    func begin(completion: @escaping (CGPoint?) -> Void) {
        cancel()
        self.completion = completion

        windows = NSScreen.screens.map { screen in
            let window = CaptureWindow(
                contentRect: screen.frame,
                styleMask: .borderless,
                backing: .buffered,
                defer: false,
                screen: screen
            )
            window.level = .screenSaver
            window.backgroundColor = .clear
            window.isOpaque = false
            window.hasShadow = false
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
            window.acceptsMouseMovedEvents = true
            window.contentView = PositionCaptureView(
                frame: NSRect(origin: .zero, size: screen.frame.size),
                onPick: { [weak self] point in
                    self?.finish(with: point)
                }
            )
            window.orderFrontRegardless()
            return window
        }

        windows.first?.makeKey()
        NSCursor.crosshair.push()

        escapeMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) {
            [weak self] event in
            if event.keyCode == 53 {
                self?.finish(with: nil)
                return nil
            }
            return event
        }
    }

    func cancel() {
        guard !windows.isEmpty || completion != nil else { return }
        finish(with: nil)
    }

    private func finish(with point: CGPoint?) {
        windows.forEach { $0.orderOut(nil) }
        windows.removeAll()

        if let escapeMonitor {
            NSEvent.removeMonitor(escapeMonitor)
            self.escapeMonitor = nil
        }

        NSCursor.pop()
        let completion = completion
        self.completion = nil
        completion?(point)
    }
}

private final class CaptureWindow: NSWindow {
    override var canBecomeKey: Bool { true }
}

private final class PositionCaptureView: NSView {
    private let onPick: (CGPoint) -> Void
    private var pointer = CGPoint.zero
    private var trackingAreaReference: NSTrackingArea?

    init(frame frameRect: NSRect, onPick: @escaping (CGPoint) -> Void) {
        self.onPick = onPick
        super.init(frame: frameRect)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var acceptsFirstResponder: Bool { true }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let trackingAreaReference {
            removeTrackingArea(trackingAreaReference)
        }
        let area = NSTrackingArea(
            rect: bounds,
            options: [.activeAlways, .mouseMoved, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        trackingAreaReference = area
    }

    override func mouseMoved(with event: NSEvent) {
        pointer = convert(event.locationInWindow, from: nil)
        needsDisplay = true
    }

    override func mouseDown(with event: NSEvent) {
        guard let point = CGEvent(source: nil)?.location else { return }
        onPick(point)
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.black.withAlphaComponent(0.32).setFill()
        dirtyRect.fill()

        let path = NSBezierPath()
        path.move(to: CGPoint(x: pointer.x - 22, y: pointer.y))
        path.line(to: CGPoint(x: pointer.x + 22, y: pointer.y))
        path.move(to: CGPoint(x: pointer.x, y: pointer.y - 22))
        path.line(to: CGPoint(x: pointer.x, y: pointer.y + 22))
        path.lineWidth = 2
        NSColor.systemYellow.setStroke()
        path.stroke()

        let text = "Click to choose a position  •  Esc to cancel"
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 18, weight: .semibold),
            .foregroundColor: NSColor.white,
            .backgroundColor: NSColor.black.withAlphaComponent(0.65)
        ]
        let size = text.size(withAttributes: attributes)
        let rect = CGRect(
            x: (bounds.width - size.width) / 2,
            y: bounds.height - size.height - 48,
            width: size.width,
            height: size.height
        )
        text.draw(in: rect, withAttributes: attributes)
    }
}
