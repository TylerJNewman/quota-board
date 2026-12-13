import AppKit
import WebKit

final class Panel: NSWindow {
    override var canBecomeKey: Bool { true }
    override func sendEvent(_ event: NSEvent) {
        if event.type == .keyDown {
            if event.keyCode == 53 || (event.modifierFlags.contains(.command) && ["w","q"].contains(event.charactersIgnoringModifiers ?? "")) {
                NSApp.terminate(nil)
                return
            }
            if event.modifierFlags.contains(.command), event.charactersIgnoringModifiers == "r" {
                (NSApp.delegate as? Board)?.refresh()
                return
            }
        }
        super.sendEvent(event)
    }
}

@MainActor final class Board: NSObject, NSApplicationDelegate, WKNavigationDelegate, WKScriptMessageHandler {
    var panel: Panel!
    var view: WKWebView!
    var inflight = false
    var ready = false
    var timer: Timer?
    let demo = CommandLine.arguments.contains("--demo")

    func applicationDidFinishLaunching(_ notification: Notification) {
        #if !VERIFY
        let screen = NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main!
        #endif
        #if VERIFY
        let rect = NSRect(x: 0, y: 0, width: 1512, height: 949)
        #else
        let rect = screen.visibleFrame
        #endif
        panel = Panel(contentRect: rect, styleMask: [.borderless], backing: .buffered, defer: false)
        panel.backgroundColor = NSColor(white: 0.06, alpha: 1)
        panel.isReleasedWhenClosed = false
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        if let skin = UserDefaults.standard.string(forKey: "skin"), ["modern","corsa","rams","rams-black"].contains(skin) {
            let script = WKUserScript(source: "window.initialSkin = '\(skin)'", injectionTime: .atDocumentStart, forMainFrameOnly: true)
            config.userContentController.addUserScript(script)
        }
        config.userContentController.add(self, name: "action")
        view = WKWebView(frame: NSRect(origin: .zero, size: rect.size), configuration: config)
        view.underPageBackgroundColor = panel.backgroundColor
        view.navigationDelegate = self
        panel.contentView = view
        panel.makeFirstResponder(view)
        #if VERIFY
        let path = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent(".build/Quota Board.app/Contents/Resources")
        #else
        let path = Bundle.main.resourceURL!
        #endif
        view.loadFileURL(path.appendingPathComponent("index.html"), allowingReadAccessTo: path)
        #if !VERIFY
        panel.makeKeyAndOrderFront(nil)
        NSApp.activate()
        #endif
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(refresh),
            name: NSWorkspace.didWakeNotification, object: nil)
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        ready = true
        refresh()
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.frameInfo.isMainFrame else { return }
        switch message.body as? String {
        case "close": NSApp.terminate(nil)
        case "refresh": refresh()
        case "modern", "corsa", "rams", "rams-black": UserDefaults.standard.set(message.body, forKey: "skin")
        default: return
        }
    }

    @objc func refresh() {
        guard ready, !inflight else { return }
        inflight = true
        timer?.invalidate()
        view.evaluateJavaScript("loading()")
        Task {
            var rows: [Account] = []
            var message = ""
            do {
                rows = demo ? CodexBar.demo() : try await CodexBar.fetch()
            } catch {
                message = (error as? FetchError ?? .invalid).rawValue
            }
            do {
                _ = try await view.callAsyncJavaScript("receive(rows, message, demo)",
                    arguments: ["rows": rows.map(\.payload), "message": message, "demo": demo],
                    in: nil, contentWorld: .page)
                #if VERIFY
                try await verify()
                #endif
            } catch {
                #if VERIFY
                print(error)
                exit(1)
                #else
                _ = try? await view.evaluateJavaScript("receive([], 'Display failed. Refresh to try again.', false)")
                #endif
            }
            inflight = false
            if !demo { schedule(300) }
        }
    }

    func schedule(_ seconds: TimeInterval) {
        timer = Timer.scheduledTimer(timeInterval: seconds, target: self, selector: #selector(refresh), userInfo: nil, repeats: false)
    }
}

let app = NSApplication.shared
let board = Board()
app.delegate = board
app.setActivationPolicy(.regular)
app.run()
