import Foundation
import Network
import SystemConfiguration

class NetworkHandler: BridgeHandler {
    static let shared = NetworkHandler()
    
    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "NetworkMonitor")
    private var currentStatus: NWPath.Status = .unsatisfied
    
    private init() {
        startMonitoring()
    }
    
    func handle(method: String, params: [String: Any]) async -> BridgeResponse {
        switch method {
        case "getStatus":
            return getStatus()
        case "getNetworkType":
            return getNetworkType()
        case "addEventListener":
            if let event = params["event"] as? String {
                addEventListener(event)
                return BridgeResponse(success: true, data: ["event": event])
            }
            return BridgeResponse(success: false, error: "Missing event parameter")
        default:
            return BridgeResponse(success: false, error: "Unknown method: \(method)")
        }
    }
    
    private func startMonitoring() {
        monitor.pathUpdateHandler = { [weak self] path in
            self?.currentStatus = path.status
            
            let status = self?.statusToString(path.status) ?? "unknown"
            let type = self?.connectionTypeToString(path) ?? "none"
            
            Logger.shared.info("Network status changed: \(status), type: \(type)")
            
            WebViewBridge.shared.emitEvent("networkChange", [
                "status": status,
                "type": type
            ])
        }
        monitor.start(queue: queue)
    }
    
    private func getStatus() -> BridgeResponse {
        let isConnected = currentStatus == .satisfied
        let status = statusToString(currentStatus)
        
        return BridgeResponse(success: true, data: [
            "isConnected": isConnected,
            "status": status
        ])
    }
    
    private func getNetworkType() -> BridgeResponse {
        var type = "none"
        
        monitor.currentPath.expensive
        
        if monitor.currentPath.status == .satisfied {
            if monitor.currentPath.usesInterfaceType(.wifi) {
                type = "wifi"
            } else if monitor.currentPath.usesInterfaceType(.cellular) {
                type = "cellular"
            } else if monitor.currentPath.usesInterfaceType(.wiredEthernet) {
                type = "ethernet"
            } else if monitor.currentPath.usesInterfaceType(.other) {
                type = "other"
            }
        }
        
        return BridgeResponse(success: true, data: [
            "type": type,
            "isExpensive": monitor.currentPath.isExpensive,
            "isConstrained": monitor.currentPath.isConstrained
        ])
    }
    
    private func addEventListener(_ event: String) {
        if event == "networkChange" {
            Logger.shared.info("Added listener for network change events")
        }
    }
    
    private func statusToString(_ status: NWPath.Status) -> String {
        switch status {
        case .satisfied:
            return "connected"
        case .unsatisfied:
            return "disconnected"
        case .requiresConnection:
            return "requires_connection"
        @unknown default:
            return "unknown"
        }
    }
    
    private func connectionTypeToString(_ path: NWPath) -> String {
        if path.usesInterfaceType(.wifi) {
            return "wifi"
        } else if path.usesInterfaceType(.cellular) {
            return "cellular"
        } else if path.usesInterfaceType(.wiredEthernet) {
            return "ethernet"
        } else if path.usesInterfaceType(.other) {
            return "other"
        }
        return "none"
    }
}
