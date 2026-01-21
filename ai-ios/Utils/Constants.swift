import Foundation

struct Constants {
    struct Bridge {
        static let messageHandlerName = "WebViewBridge"
        static let bridgeScript = """
        window.WebViewBridge = {
            callbacks: {},
            callbackId: 0,
            
            call: function(method, params, callback) {
                const id = ++this.callbackId;
                this.callbacks[id] = callback;
                const message = {
                    id: id,
                    method: method,
                    params: params || {}
                };
                window.webkit.messageHandlers.WebViewBridge.postMessage(message);
            },
            
            on: function(event, callback) {
                this.call('addEventListener', { event: event }, callback);
            },
            
            invokeCallback: function(id, result) {
                const callback = this.callbacks[id];
                if (callback) {
                    callback(result);
                    delete this.callbacks[id];
                }
            }
        };
        """
    }
    
    struct Storage {
        static let userDefaultsPrefix = "WebViewApp_"
    }
    
    struct WebView {
        static let defaultUserAgent = "WebViewApp/1.0"
    }
}
