import Foundation
import UIKit

class DeviceHandler: BridgeHandler {
    static let shared = DeviceHandler()
    
    private init() {}
    
    func handle(method: String, params: [String: Any]) async -> BridgeResponse {
        switch method {
        case "getInfo":
            return getInfo()
        case "getScreenInfo":
            return getScreenInfo()
        case "getAppInfo":
            return getAppInfo()
        case "getBatteryInfo":
            return getBatteryInfo()
        default:
            return BridgeResponse(success: false, error: "Unknown method: \(method)")
        }
    }
    
    private func getInfo() -> BridgeResponse {
        let device = UIDevice.current
        
        var data: [String: Any] = [:]
        
        data["name"] = device.name
        data["model"] = device.model
        data["systemName"] = device.systemName
        data["systemVersion"] = device.systemVersion
        data["localizedModel"] = device.localizedModel
        data["identifierForVendor"] = device.identifierForVendor?.uuidString ?? ""
        
        let screen = UIScreen.main
        data["screenScale"] = screen.scale
        data["screenBounds"] = [
            "width": screen.bounds.width,
            "height": screen.bounds.height
        ]
        
        #if targetEnvironment(simulator)
        data["isSimulator"] = true
        #else
        data["isSimulator"] = false
        #endif
        
        return BridgeResponse(success: true, data: data)
    }
    
    private func getScreenInfo() -> BridgeResponse {
        let screen = UIScreen.main
        let bounds = screen.bounds
        let scale = screen.scale
        
        var data: [String: Any] = [:]
        data["width"] = bounds.width
        data["height"] = bounds.height
        data["scale"] = scale
        data["nativeWidth"] = bounds.width * scale
        data["nativeHeight"] = bounds.height * scale
        
        let orientation = UIDevice.current.orientation
        data["orientation"] = orientation.isPortrait ? "portrait" : "landscape"
        
        return BridgeResponse(success: true, data: data)
    }
    
    private func getAppInfo() -> BridgeResponse {
        var data: [String: Any] = [:]
        
        if let bundle = Bundle.main.bundleIdentifier {
            data["bundleId"] = bundle
        }
        
        if let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String {
            data["version"] = version
        }
        
        if let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String {
            data["build"] = build
        }
        
        if let displayName = Bundle.main.infoDictionary?["CFBundleDisplayName"] as? String {
            data["displayName"] = displayName
        }
        
        return BridgeResponse(success: true, data: data)
    }
    
    private func getBatteryInfo() -> BridgeResponse {
        UIDevice.current.isBatteryMonitoringEnabled = true
        
        var data: [String: Any] = [:]
        data["level"] = UIDevice.current.batteryLevel
        data["state"] = batteryStateToString(UIDevice.current.batteryState)
        
        return BridgeResponse(success: true, data: data)
    }
    
    private func batteryStateToString(_ state: UIDevice.BatteryState) -> String {
        switch state {
        case .charging:
            return "charging"
        case .full:
            return "full"
        case .unplugged:
            return "unplugged"
        case .unknown:
            return "unknown"
        @unknown default:
            return "unknown"
        }
    }
}
