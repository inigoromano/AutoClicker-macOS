import AppKit
import Combine
import Foundation

@MainActor
final class AppModel: ObservableObject {
    @Published var configuration: ClickConfiguration {
        didSet {
            persist()
            if oldValue.hotKey != configuration.hotKey {
                registerHotKey()
            }
        }
    }

    @Published var speedUnit: SpeedUnit {
        didSet {
            guard oldValue != speedUnit else { return }
            speedInput = speedUnit == .milliseconds
                ? configuration.intervalMilliseconds
                : configuration.clicksPerSecond
            persist()
        }
    }

    @Published var speedInput: Double
    @Published private(set) var isRunning = false
    @Published private(set) var clicksCompleted = 0
    @Published private(set) var accessibilityTrusted = false
    @Published private(set) var statusMessage = "Ready"
    @Published private(set) var hotKeyError: String?
    @Published private(set) var isChoosingPosition = false

    private let store: ConfigurationStore
    private let clickEngine: ClickEngine
    private let accessibility = AccessibilityService()
    private let hotKeyService = GlobalHotKeyService()
    private let positionPicker = FixedPositionPicker()
    private var notificationTokens: [NSObjectProtocol] = []
    private var permissionRefreshTask: Task<Void, Never>?
    private var isActive = false

    init(
        store: ConfigurationStore = ConfigurationStore(),
        clickEngine: ClickEngine = ClickEngine()
    ) {
        self.store = store
        self.clickEngine = clickEngine
        let saved = store.load()
        configuration = saved.configuration
        speedUnit = saved.speedUnit
        speedInput = saved.speedUnit == .milliseconds
            ? saved.configuration.intervalMilliseconds
            : saved.configuration.clicksPerSecond
    }

    var speedValidationMessage: String? {
        guard speedInput.isFinite else {
            return "Enter a finite speed value."
        }
        switch speedUnit {
        case .milliseconds:
            guard (1...60_000).contains(speedInput) else {
                return "Use an interval from 1 to 60,000 ms."
            }
        case .clicksPerSecond:
            guard ((1.0 / 60)...1_000).contains(speedInput) else {
                return "Use a rate from 0.0167 to 1,000 clicks per second."
            }
        }
        return nil
    }

    var validationErrors: [String] {
        var errors = configuration.validationErrors()
        if let speedValidationMessage {
            errors.removeAll { $0.contains("interval") }
            errors.insert(speedValidationMessage, at: 0)
        }
        return errors
    }

    var canStart: Bool {
        !isRunning && validationErrors.isEmpty
    }

    var fixedPointDescription: String {
        guard let point = configuration.fixedPoint else { return "Not selected" }
        return "X \(point.x.formatted(.number.precision(.fractionLength(0))))  ·  "
            + "Y \(point.y.formatted(.number.precision(.fractionLength(0))))"
    }

    func activate() {
        guard !isActive else { return }
        isActive = true
        refreshAccessibilityStatus()
        registerHotKey()
        installLifecycleObservers()
        startPermissionRefresh()
    }

    func setSpeedInput(_ value: Double) {
        speedInput = value
        guard speedValidationMessage == nil else { return }
        configuration.intervalMilliseconds = speedUnit == .milliseconds
            ? value
            : 1_000 / value
    }

    func setRunUnlimited(_ isUnlimited: Bool) {
        configuration.runLimit = isUnlimited
            ? .unlimited
            : .fixed(configuration.runLimit.fixedCount)
    }

    func setFixedClickCount(_ count: Int) {
        configuration.runLimit = .fixed(count)
    }

    func setHotKeyModifier(_ modifier: HotKeyModifiers, enabled: Bool) {
        if enabled {
            configuration.hotKey.modifiers.insert(modifier)
        } else {
            configuration.hotKey.modifiers.remove(modifier)
        }
    }

    func requestAccessibilityPermission() {
        accessibilityTrusted = accessibility.requestPermission()
        statusMessage = accessibilityTrusted
            ? "Accessibility access granted"
            : "Enable AutoClicker in Accessibility settings. This screen updates automatically."
    }

    func refreshAccessibilityStatus() {
        let wasTrusted = accessibilityTrusted
        accessibilityTrusted = accessibility.isTrusted()
        if accessibilityTrusted && !wasTrusted {
            statusMessage = "Accessibility access granted"
        }
    }

    func openAccessibilitySettings() {
        guard let url = URL(
            string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
        ) else {
            return
        }
        NSWorkspace.shared.open(url)
    }

    func chooseFixedPosition() {
        guard !isChoosingPosition else { return }
        isChoosingPosition = true
        positionPicker.begin { [weak self] point in
            guard let self else { return }
            self.isChoosingPosition = false
            if let point {
                self.configuration.fixedPoint = CodablePoint(point)
                self.configuration.targetMode = .fixedPosition
                self.statusMessage = "Fixed position selected"
            }
        }
    }

    func toggleClicking() {
        isRunning ? stopClicking() : startClicking()
    }

    func startClicking() {
        refreshAccessibilityStatus()
        guard accessibilityTrusted else {
            requestAccessibilityPermission()
            return
        }
        guard validationErrors.isEmpty else {
            statusMessage = validationErrors.first ?? "Check the configuration."
            return
        }

        let snapshot = configuration
        clicksCompleted = 0
        isRunning = true
        statusMessage = "Clicking"

        clickEngine.start(
            configuration: snapshot,
            onClick: { [weak self] count in
                Task { @MainActor in
                    self?.clicksCompleted = count
                }
            },
            onStop: { [weak self] reason in
                Task { @MainActor in
                    self?.handleStop(reason)
                }
            }
        )
    }

    func stopClicking() {
        guard isRunning else { return }
        isRunning = false
        statusMessage = "Stopped"
        clickEngine.stop(reason: .manual)
    }

    func quit() {
        permissionRefreshTask?.cancel()
        clickEngine.stop(reason: .manual)
        NSApplication.shared.terminate(nil)
    }

    private func handleStop(_ reason: ClickStopReason) {
        isRunning = false
        switch reason {
        case .manual:
            statusMessage = "Stopped"
        case .completed:
            statusMessage = "Completed \(clicksCompleted.formatted()) clicks"
        case .accessibilityPermissionLost:
            accessibilityTrusted = false
            statusMessage = "Stopped because Accessibility access was lost"
        case .invalidFixedPosition:
            statusMessage = "Stopped because the fixed display is unavailable"
        case .eventCreationFailed:
            statusMessage = "Stopped because macOS could not create a mouse event"
        }
    }

    private func registerHotKey() {
        hotKeyError = nil
        guard !configuration.hotKey.modifiers.isEmpty else {
            hotKeyService.unregister()
            hotKeyError = "Choose at least one shortcut modifier."
            return
        }

        do {
            try hotKeyService.register(configuration: configuration.hotKey) {
                [weak self] in
                self?.toggleClicking()
            }
        } catch {
            hotKeyError = error.localizedDescription
        }
    }

    private func persist() {
        store.save(
            StoredPreferences(
                configuration: configuration,
                speedUnit: speedUnit
            )
        )
    }

    private func installLifecycleObservers() {
        let workspaceCenter = NSWorkspace.shared.notificationCenter
        let appCenter = NotificationCenter.default

        notificationTokens.append(
            workspaceCenter.addObserver(
                forName: NSWorkspace.willSleepNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor in self?.stopClicking() }
            }
        )
        notificationTokens.append(
            workspaceCenter.addObserver(
                forName: NSWorkspace.sessionDidResignActiveNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor in self?.stopClicking() }
            }
        )
        notificationTokens.append(
            workspaceCenter.addObserver(
                forName: NSWorkspace.willPowerOffNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor in self?.stopClicking() }
            }
        )
        notificationTokens.append(
            appCenter.addObserver(
                forName: NSApplication.willTerminateNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor in self?.stopClicking() }
            }
        )
    }

    private func startPermissionRefresh() {
        permissionRefreshTask?.cancel()
        permissionRefreshTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled else { return }
                self?.refreshAccessibilityStatus()
            }
        }
    }
}
