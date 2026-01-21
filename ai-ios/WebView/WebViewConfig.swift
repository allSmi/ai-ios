import Foundation
import WebKit

class WebViewConfig {
    static func createConfiguration() -> WKWebViewConfiguration {
        let configuration = WKWebViewConfiguration()
        
        configuration.preferences.javaScriptEnabled = true
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = true
        
        configuration.allowsInlineMediaPlayback = true
        configuration.allowsPictureInPictureMediaPlayback = true
        
        configuration.dataDetectorTypes = [.all]
        
        configuration.userContentController = WKUserContentController()
        
        let bridgeScript = WKUserScript(
            source: Constants.Bridge.bridgeScript,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true
        )
        configuration.userContentController.addUserScript(bridgeScript)
        
        if let userAgent = configuration.applicationNameForUserAgent {
            configuration.applicationNameForUserAgent = "\(Constants.WebView.defaultUserAgent) \(userAgent)"
        } else {
            configuration.applicationNameForUserAgent = Constants.WebView.defaultUserAgent
        }
        
        return configuration
    }
}
