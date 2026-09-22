import AppKit
import WebKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.setActivationPolicy(.regular)
app.delegate = delegate

let frame = NSRect(x: 0, y: 0, width: 1280, height: 860)
let style: NSWindow.StyleMask = [.titled, .closable, .miniaturizable, .resizable]

let window = NSWindow(
    contentRect: frame,
    styleMask: style,
    backing: .buffered,
    defer: false
)
window.title = "Windows App"
window.center()

let configuration = WKWebViewConfiguration()
configuration.defaultWebpagePreferences.allowsContentJavaScript = true

let webView = WKWebView(frame: frame, configuration: configuration)
webView.autoresizingMask = [.width, .height]
window.contentView = webView

if let url = URL(string: "https://windows.cloud.microsoft/") {
    webView.load(URLRequest(url: url))
}

window.makeKeyAndOrderFront(nil)
app.activate(ignoringOtherApps: true)
app.run()
