import Foundation
import WebKit

class WebViewBridge: NSObject {
    static let shared = WebViewBridge()
    
    private weak var webView: WKWebView?
    private var eventListeners: [String: [(Any) -> Void]] = [:]
    
    private override init() {
        super.init()
    }
    
    func setup(with webView: WKWebView) {
        self.webView = webView
    }
    
    func registerEventListener(_ event: String, callback: @escaping (Any) -> Void) {
        if eventListeners[event] == nil {
            eventListeners[event] = []
        }
        eventListeners[event]?.append(callback)
    }
    
    func unregisterEventListener(_ event: String) {
        eventListeners.removeValue(forKey: event)
    }
    
    func emitEvent(_ event: String, data: Any) {
        guard let listeners = eventListeners[event] else { return }
        
        for listener in listeners {
            listener(data)
        }
        
        if let jsonData = try? JSONSerialization.data(withJSONObject: ["event": event, "data": data]),
           let jsonString = String(data: jsonData, encoding: .utf8) {
            let script = "if (window.WebViewBridge && window.WebViewBridge.eventListeners) { window.WebViewBridge.eventListeners['\(event)'] && window.WebViewBridge.eventListeners['\(event)'](JSON.parse('\(jsonString)')); }"
            webView?.evaluateJavaScript(script)
        }
    }
    
    func evaluateJavaScript(_ script: String, completion: ((Any?, Error?) -> Void)? = nil) {
        webView?.evaluateJavaScript(script, completionHandler: completion)
    }
}
