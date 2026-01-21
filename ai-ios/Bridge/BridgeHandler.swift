import Foundation
import WebKit

protocol BridgeHandler {
    func handle(method: String, params: [String: Any]) async -> BridgeResponse
}
