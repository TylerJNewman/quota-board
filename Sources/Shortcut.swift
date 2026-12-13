import AppKit
import Carbon

@MainActor final class Shortcut {
    let path = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Applications/Quota Board.app")
    var key: EventHotKeyRef?
    var pressed = false
    var launching = false

    func toggle() {
        guard !launching else { return }
        let app = NSRunningApplication.runningApplications(withBundleIdentifier: "io.github.quotaboard.app")
            .first { $0.bundleURL?.standardizedFileURL.path == path.standardizedFileURL.path && !$0.isTerminated }
        if let app, app.isActive, !app.isHidden {
            app.hide()
            return
        }
        launching = true
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        NSWorkspace.shared.openApplication(at: path, configuration: configuration) { _, error in
            Task { @MainActor in
                self.launching = false
                if error != nil { NSLog("Could not open Quota Board") }
            }
        }
    }

    func start() {
        let target = GetApplicationEventTarget()
        let events = [kEventHotKeyPressed, kEventHotKeyReleased].map {
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32($0))
        }
        let installed = InstallEventHandler(target, { _, event, _ in
            guard let event else { return OSStatus(eventNotHandledErr) }
            let down = GetEventKind(event) == UInt32(kEventHotKeyPressed)
            MainActor.assumeIsolated {
                if down && !shortcut.pressed { shortcut.toggle() }
                shortcut.pressed = down
            }
            return noErr
        }, events.count, events, nil, nil)
        guard installed == noErr else { exit(1) }
        let status = RegisterEventHotKey(UInt32(kVK_ANSI_Q), UInt32(controlKey | optionKey),
                                         EventHotKeyID(signature: 0x51424F44, id: 1),
                                         target, UInt32(kEventHotKeyExclusive), &key)
        if status != noErr {
            NSLog("Control-Option-Q unavailable (%d)", status)
            exit(1)
        }
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.prohibited)
let shortcut = Shortcut()
shortcut.start()
app.run()
