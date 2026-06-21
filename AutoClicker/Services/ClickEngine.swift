import CoreGraphics
import Foundation

enum ClickStopReason: Equatable, Sendable {
    case manual
    case completed
    case accessibilityPermissionLost
    case invalidFixedPosition
    case eventCreationFailed
}

struct QuartzMouseEventPoster: Sendable {
    func postClick(button: ClickButton, at point: CGPoint) -> Bool {
        let source = CGEventSource(stateID: .hidSystemState)
        let mouseButton: CGMouseButton = button == .left ? .left : .right
        let downType: CGEventType = button == .left ? .leftMouseDown : .rightMouseDown
        let upType: CGEventType = button == .left ? .leftMouseUp : .rightMouseUp

        guard let down = CGEvent(
            mouseEventSource: source,
            mouseType: downType,
            mouseCursorPosition: point,
            mouseButton: mouseButton
        ), let up = CGEvent(
            mouseEventSource: source,
            mouseType: upType,
            mouseCursorPosition: point,
            mouseButton: mouseButton
        ) else {
            return false
        }

        down.post(tap: .cghidEventTap)
        up.post(tap: .cghidEventTap)
        return true
    }
}

final class ClickEngine: @unchecked Sendable {
    typealias PostClick = @Sendable (ClickButton, CGPoint) -> Bool
    typealias PermissionCheck = @Sendable () -> Bool
    typealias PointProvider = @Sendable () -> CGPoint?
    typealias PointValidator = @Sendable (CGPoint) -> Bool

    private let queue = DispatchQueue(
        label: "local.AutoClicker.ClickEngine",
        qos: .userInteractive
    )
    private let postClick: PostClick
    private let permissionCheck: PermissionCheck
    private let pointerLocation: PointProvider
    private let pointValidator: PointValidator

    private var timer: DispatchSourceTimer?
    private var clickCount = 0
    private var lastPermissionCheck = DispatchTime.now()
    private var onClick: (@Sendable (Int) -> Void)?
    private var onStop: (@Sendable (ClickStopReason) -> Void)?

    init(
        postClick: @escaping PostClick = { button, point in
            QuartzMouseEventPoster().postClick(button: button, at: point)
        },
        permissionCheck: @escaping PermissionCheck = {
            AccessibilityService().isTrusted()
        },
        pointerLocation: @escaping PointProvider = {
            CGEvent(source: nil)?.location
        },
        pointValidator: @escaping PointValidator = {
            DisplayGeometry.contains($0)
        }
    ) {
        self.postClick = postClick
        self.permissionCheck = permissionCheck
        self.pointerLocation = pointerLocation
        self.pointValidator = pointValidator
    }

    func start(
        configuration: ClickConfiguration,
        onClick: @escaping @Sendable (Int) -> Void,
        onStop: @escaping @Sendable (ClickStopReason) -> Void
    ) {
        queue.async { [weak self] in
            guard let self else { return }
            self.stopOnQueue(reason: .manual, notify: false)

            self.clickCount = 0
            self.lastPermissionCheck = .now()
            self.onClick = onClick
            self.onStop = onStop

            let timer = DispatchSource.makeTimerSource(flags: .strict, queue: self.queue)
            let nanoseconds = max(
                1_000_000,
                Int(configuration.intervalMilliseconds * 1_000_000)
            )
            timer.schedule(
                deadline: .now(),
                repeating: .nanoseconds(nanoseconds),
                leeway: .nanoseconds(min(nanoseconds / 10, 1_000_000))
            )
            timer.setEventHandler { [weak self] in
                self?.performClick(configuration: configuration)
            }
            self.timer = timer
            timer.activate()
        }
    }

    func stop(reason: ClickStopReason = .manual) {
        queue.async { [weak self] in
            self?.stopOnQueue(reason: reason, notify: true)
        }
    }

    private func performClick(configuration: ClickConfiguration) {
        let now = DispatchTime.now()
        if now.uptimeNanoseconds - lastPermissionCheck.uptimeNanoseconds >= 1_000_000_000 {
            lastPermissionCheck = now
            guard permissionCheck() else {
                stopOnQueue(reason: .accessibilityPermissionLost, notify: true)
                return
            }
        }

        let point: CGPoint
        switch configuration.targetMode {
        case .currentPointer:
            guard let currentPoint = pointerLocation() else {
                stopOnQueue(reason: .eventCreationFailed, notify: true)
                return
            }
            point = currentPoint
        case .fixedPosition:
            guard let fixedPoint = configuration.fixedPoint?.cgPoint,
                  pointValidator(fixedPoint) else {
                stopOnQueue(reason: .invalidFixedPosition, notify: true)
                return
            }
            point = fixedPoint
        }

        guard postClick(configuration.button, point) else {
            stopOnQueue(reason: .eventCreationFailed, notify: true)
            return
        }

        clickCount += 1
        onClick?(clickCount)

        if case let .fixed(limit) = configuration.runLimit, clickCount >= limit {
            stopOnQueue(reason: .completed, notify: true)
        }
    }

    private func stopOnQueue(reason: ClickStopReason, notify: Bool) {
        guard timer != nil else { return }
        timer?.setEventHandler {}
        timer?.cancel()
        timer = nil

        let stopCallback = onStop
        onClick = nil
        onStop = nil

        if notify {
            stopCallback?(reason)
        }
    }
}
