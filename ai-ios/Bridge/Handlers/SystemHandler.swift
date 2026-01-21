import Foundation
import UIKit
import AVFoundation

class SystemHandler: BridgeHandler {
    static let shared = SystemHandler()
    
    private init() {}
    
    func handle(method: String, params: [String: Any]) async -> BridgeResponse {
        switch method {
        case "openSettings":
            return openSettings()
        case "setClipboard":
            return setClipboard(params)
        case "getClipboard":
            return getClipboard()
        case "vibrate":
            return vibrate(params)
        case "getAppVersion":
            return getAppVersion()
        case "getSystemVersion":
            return getSystemVersion()
        case "openURL":
            return openURL(params)
        case "canOpenURL":
            return canOpenURL(params)
        case "setStatusBarStyle":
            return setStatusBarStyle(params)
        case "setStatusBarHidden":
            return setStatusBarHidden(params)
        case "getSafeAreaInsets":
            return getSafeAreaInsets()
        default:
            return BridgeResponse(success: false, error: "Unknown method: \(method)")
        }
    }
    
    private func openSettings() -> BridgeResponse {
        guard let settingsURL = URL(string: UIApplication.openSettingsURLString) else {
            return BridgeResponse(success: false, error: "Unable to open settings")
        }
        
        DispatchQueue.main.async {
            UIApplication.shared.open(settingsURL)
        }
        
        return BridgeResponse(success: true)
    }
    
    private func setClipboard(_ params: [String: Any]) -> BridgeResponse {
        guard let text = params["text"] as? String else {
            return BridgeResponse(success: false, error: "Missing text parameter")
        }
        
        UIPasteboard.general.string = text
        
        return BridgeResponse(success: true, data: ["text": text])
    }
    
    private func getClipboard() -> BridgeResponse {
        let text = UIPasteboard.general.string ?? ""
        
        return BridgeResponse(success: true, data: ["text": text])
    }
    
    private func vibrate(_ params: [String: Any]) -> BridgeResponse {
        let style = params["style"] as? String ?? "light"
        
        DispatchQueue.main.async {
            switch style {
            case "light":
                let generator = UIImpactFeedbackGenerator(style: .light)
                generator.impactOccurred()
            case "medium":
                let generator = UIImpactFeedbackGenerator(style: .medium)
                generator.impactOccurred()
            case "heavy":
                let generator = UIImpactFeedbackGenerator(style: .heavy)
                generator.impactOccurred()
            case "success":
                let generator = UINotificationFeedbackGenerator()
                generator.notificationOccurred(.success)
            case "warning":
                let generator = UINotificationFeedbackGenerator()
                generator.notificationOccurred(.warning)
            case "error":
                let generator = UINotificationFeedbackGenerator()
                generator.notificationOccurred(.error)
            default:
                AudioServicesPlaySystemSound(SystemSoundID(kSystemSoundID_Vibrate))
            }
        }
        
        return BridgeResponse(success: true)
    }
    
    private func getAppVersion() -> BridgeResponse {
        var data: [String: Any] = [:]
        
        if let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String {
            data["version"] = version
        }
        
        if let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String {
            data["build"] = build
        }
        
        if let bundleId = Bundle.main.bundleIdentifier {
            data["bundleId"] = bundleId
        }
        
        return BridgeResponse(success: true, data: data)
    }
    
    private func getSystemVersion() -> BridgeResponse {
        let device = UIDevice.current
        
        var data: [String: Any] = [:]
        data["systemName"] = device.systemName
        data["systemVersion"] = device.systemVersion
        data["model"] = device.model
        
        return BridgeResponse(success: true, data: data)
    }
    
    private func openURL(_ params: [String: Any]) -> BridgeResponse {
        guard let urlString = params["url"] as? String,
              let url = URL(string: urlString) else {
            return BridgeResponse(success: false, error: "Missing or invalid url parameter")
        }
        
        DispatchQueue.main.async {
            UIApplication.shared.open(url)
        }
        
        return BridgeResponse(success: true, data: ["url": urlString])
    }
    
    private func canOpenURL(_ params: [String: Any]) -> BridgeResponse {
        guard let urlString = params["url"] as? String,
              let url = URL(string: urlString) else {
            return BridgeResponse(success: false, error: "Missing or invalid url parameter")
        }
        
        let canOpen = UIApplication.shared.canOpenURL(url)
        
        return BridgeResponse(success: true, data: ["canOpen": canOpen])
    }
    
    private func setStatusBarStyle(_ params: [String: Any]) -> BridgeResponse {
        guard let styleString = params["style"] as? String else {
            return BridgeResponse(success: false, error: "Missing style parameter")
        }
        
        let style: UIStatusBarStyle
        
        switch styleString {
        case "light":
            style = .lightContent
        case "dark":
            style = .darkContent
        default:
            style = .default
        }
        
        DispatchQueue.main.async {
            if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
               let window = windowScene.windows.first {
                window.overrideUserInterfaceStyle = style == .lightContent ? .light : .dark
            }
        }
        
        return BridgeResponse(success: true, data: ["style": styleString])
    }
    
    private func setStatusBarHidden(_ params: [String: Any]) -> BridgeResponse {
        guard let hidden = params["hidden"] as? Bool else {
            return BridgeResponse(success: false, error: "Missing hidden parameter")
        }
        
        DispatchQueue.main.async {
            UIApplication.shared.isStatusBarHidden = hidden
        }
        
        return BridgeResponse(success: true, data: ["hidden": hidden])
    }
    
    private func getSafeAreaInsets() -> BridgeResponse {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first else {
            return BridgeResponse(success: false, error: "Unable to get window")
        }
        
        let safeAreaInsets = window.safeAreaInsets
        
        var data: [String: Any] = [:]
        data["top"] = safeAreaInsets.top
        data["bottom"] = safeAreaInsets.bottom
        data["left"] = safeAreaInsets.left
        data["right"] = safeAreaInsets.right
        
        return BridgeResponse(success: true, data: data)
    }
}
