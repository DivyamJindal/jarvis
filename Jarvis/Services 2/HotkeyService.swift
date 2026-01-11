import AppKit
import Carbon

class HotkeyService {
    private var eventHandler: EventHandlerRef?
    private var hotKeyRef: EventHotKeyRef?
    private let onActivate: () -> Void

    // Hotkey: Cmd+Shift+J
    private let keyCode: UInt32 = 38 // 'J' key
    private let modifiers: UInt32 = UInt32(cmdKey | shiftKey)

    init(onActivate: @escaping () -> Void) {
        self.onActivate = onActivate
    }

    deinit {
        unregister()
    }

    func register() {
        // Store callback in a static way for C function pointer
        HotkeyService.sharedCallback = onActivate

        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        // Install event handler
        let status = InstallEventHandler(
            GetApplicationEventTarget(),
            { (_, event, _) -> OSStatus in
                HotkeyService.sharedCallback?()
                return noErr
            },
            1,
            &eventType,
            nil,
            &eventHandler
        )

        guard status == noErr else {
            print("Failed to install event handler: \(status)")
            return
        }

        // Register the hotkey
        var hotKeyID = EventHotKeyID(
            signature: OSType(0x4A525653), // 'JRVS'
            id: 1
        )

        let registerStatus = RegisterEventHotKey(
            keyCode,
            modifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )

        if registerStatus != noErr {
            print("Failed to register hotkey: \(registerStatus)")
        } else {
            print("Hotkey registered: Cmd+Shift+J")
        }
    }

    func unregister() {
        if let hotKeyRef = hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
            self.hotKeyRef = nil
        }

        if let eventHandler = eventHandler {
            RemoveEventHandler(eventHandler)
            self.eventHandler = nil
        }
    }

    // Static callback storage for C interop
    private static var sharedCallback: (() -> Void)?
}

// Alternative using NSEvent for simpler cases (requires accessibility permissions)
class NSEventHotkeyService {
    private var monitor: Any?
    private let onActivate: () -> Void

    init(onActivate: @escaping () -> Void) {
        self.onActivate = onActivate
    }

    deinit {
        stop()
    }

    func start() {
        monitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            // Check for Cmd+Shift+J
            let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
            let isCommand = flags.contains(.command)
            let isShift = flags.contains(.shift)
            let isJ = event.keyCode == 38

            if isCommand && isShift && isJ {
                DispatchQueue.main.async {
                    self?.onActivate()
                }
            }
        }
    }

    func stop() {
        if let monitor = monitor {
            NSEvent.removeMonitor(monitor)
            self.monitor = nil
        }
    }
}
