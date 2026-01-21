import SwiftUI
import WebKit
import Combine

struct WebViewContainer: UIViewRepresentable {
    let url: URL
    let htmlContent: String?
    
    @StateObject private var coordinator = WebViewCoordinator()
    
    init(url: URL, htmlContent: String? = nil) {
        self.url = url
        self.htmlContent = htmlContent
    }
    
    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView(frame: .zero, configuration: WebViewConfig.createConfiguration())
        webView.navigationDelegate = coordinator
        webView.uiDelegate = coordinator
        
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.bounces = true
        
        if let htmlContent = htmlContent {
            webView.loadHTMLString(htmlContent, baseURL: url)
        } else {
            webView.load(URLRequest(url: url))
        }
        
        coordinator.webView = webView
        coordinator.setupBridge()
        
        return webView
    }
    
    func updateUIView(_ webView: WKWebView, context: Context) {
    }
    
    func makeCoordinator() -> WebViewCoordinator {
        coordinator
    }
}

class WebViewCoordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
    weak var webView: WKWebView?
    private var cancellables = Set<AnyCancellable>()
    
    @Published var isLoading = false
    @Published var estimatedProgress: Double = 0.0
    @Published var canGoBack = false
    @Published var canGoForward = false
    @Published var currentTitle = ""
    
    override init() {
        super.init()
    }
    
    func setupBridge() {
        guard let webView = webView else { return }
        
        webView.configuration.userContentController.add(self, name: Constants.Bridge.messageHandlerName)
        
        webView.publisher(for: \.estimatedProgress)
            .receive(on: RunLoop.main)
            .assign(to: &$estimatedProgress)
        
        webView.publisher(for: \.isLoading)
            .receive(on: RunLoop.main)
            .assign(to: &$isLoading)
        
        webView.publisher(for: \.canGoBack)
            .receive(on: RunLoop.main)
            .assign(to: &$canGoBack)
        
        webView.publisher(for: \.canGoForward)
            .receive(on: RunLoop.main)
            .assign(to: &$canGoForward)
        
        webView.publisher(for: \.title)
            .receive(on: RunLoop.main)
            .assign(to: &$currentTitle)
    }
    
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any],
              let id = body["id"] as? Int,
              let method = body["method"] as? String,
              let params = body["params"] as? [String: Any] else {
            Logger.shared.error("Invalid bridge message format")
            return
        }
        
        Task { @MainActor in
            await handleBridgeMessage(id: id, method: method, params: params)
        }
    }
    
    private func handleBridgeMessage(id: Int, method: String, params: [String: Any]) async {
        Logger.shared.debug("Bridge call: \(method) with params: \(params)")
        
        let components = method.split(separator: ".", maxSplits: 1)
        let moduleName = String(components[0])
        let methodName = components.count > 1 ? String(components[1]) : ""
        
        let result: BridgeResponse
        
        switch moduleName {
        case "device":
            result = await DeviceHandler.shared.handle(method: methodName, params: params)
        case "network":
            result = await NetworkHandler.shared.handle(method: methodName, params: params)
        case "storage":
            result = await StorageHandler.shared.handle(method: methodName, params: params)
        case "camera":
            result = await CameraHandler.shared.handle(method: methodName, params: params)
        case "location":
            result = await LocationHandler.shared.handle(method: methodName, params: params)
        case "notification":
            result = await NotificationHandler.shared.handle(method: methodName, params: params)
        case "share":
            result = await ShareHandler.shared.handle(method: methodName, params: params)
        case "system":
            result = await SystemHandler.shared.handle(method: methodName, params: params)
        default:
            result = BridgeResponse(id: id, success: false, error: "Unknown module: \(moduleName)")
        }
        
        let response = BridgeResponse(id: id, success: result.success, data: result.data, error: result.error)
        let script = "window.WebViewBridge.invokeCallback(\(id), \(response.toJSONString()));"
        
        webView?.evaluateJavaScript(script) { _, error in
            if let error = error {
                Logger.shared.error("Failed to invoke callback: \(error.localizedDescription)")
            }
        }
    }
    
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        Logger.shared.info("Navigation finished: \(webView.url?.absoluteString ?? "unknown")")
    }
    
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        Logger.shared.error("Navigation failed: \(error.localizedDescription)")
    }
    
    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        Logger.shared.debug("Navigation started")
    }
    
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        if navigationAction.navigationType == .linkActivated {
            if let url = navigationAction.request.url {
                if url.scheme == "http" || url.scheme == "https" {
                    decisionHandler(.allow)
                } else if url.scheme == "tel" || url.scheme == "mailto" {
                    UIApplication.shared.open(url)
                    decisionHandler(.cancel)
                } else {
                    decisionHandler(.allow)
                }
                return
            }
        }
        decisionHandler(.allow)
    }
    
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if navigationAction.targetFrame == nil {
            if let url = navigationAction.request.url {
                webView.load(URLRequest(url: url))
            }
        }
        return nil
    }
    
    func goBack() {
        webView?.goBack()
    }
    
    func goForward() {
        webView?.goForward()
    }
    
    func reload() {
        webView?.reload()
    }
    
    func stopLoading() {
        webView?.stopLoading()
    }
    
    func loadURL(_ url: URL) {
        webView?.load(URLRequest(url: url))
    }
    
    func loadHTML(_ html: String, baseURL: URL? = nil) {
        webView?.loadHTMLString(html, baseURL: baseURL)
    }
}
