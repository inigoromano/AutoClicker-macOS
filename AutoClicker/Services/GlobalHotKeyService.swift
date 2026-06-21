import Carbon.HIToolbox
import Foundation

enum GlobalHotKeyError: LocalizedError, Equatable {
    case registrationFailed(OSStatus)

    var errorDescription: String? {
        switch self {
        case let .registrationFailed(status):
            if status == OSStatus(eventHotKeyExistsErr) {
                return "That shortcut is already registered by another app."
            }
            return "The global shortcut could not be registered (error \(status))."
        }
    }
}

private let autoClickerHotKeyHandler: EventHandlerUPP = { _, _, userData in
    guard let userData else { return noErr }
    let service = Unmanaged<GlobalHotKeyService>.fromOpaque(userData)
        .takeUnretainedValue()
    service.invokeAction()
    return noErr
}

final class GlobalHotKeyService: @unchecked Sendable {
    private var eventHandler: EventHandlerRef?
    private var hotKey: EventHotKeyRef?
    private let signature: OSType = 0x4154434B // ATCK
    private let identifier: UInt32 = 1
    private var action: (@MainActor @Sendable () -> Void)?

    func register(
        configuration: HotKeyConfiguration,
        action: @escaping @MainActor @Sendable () -> Void
    ) throws {
        unregister()
        self.action = action

        if eventHandler == nil {
            var eventType = EventTypeSpec(
                eventClass: OSType(kEventClassKeyboard),
                eventKind: UInt32(kEventHotKeyPressed)
            )
            let status = InstallEventHandler(
                GetApplicationEventTarget(),
                autoClickerHotKeyHandler,
                1,
                &eventType,
                Unmanaged.passUnretained(self).toOpaque(),
                &eventHandler
            )
            guard status == noErr else {
                throw GlobalHotKeyError.registrationFailed(status)
            }
        }

        let hotKeyID = EventHotKeyID(signature: signature, id: identifier)
        let status = RegisterEventHotKey(
            configuration.key.keyCode,
            configuration.modifiers.carbonValue,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKey
        )
        guard status == noErr else {
            self.action = nil
            throw GlobalHotKeyError.registrationFailed(status)
        }
    }

    func unregister() {
        if let hotKey {
            UnregisterEventHotKey(hotKey)
            self.hotKey = nil
        }
    }

    fileprivate func invokeAction() {
        let action = action
        Task { @MainActor in
            action?()
        }
    }

    deinit {
        unregister()
        if let eventHandler {
            RemoveEventHandler(eventHandler)
        }
    }
}
