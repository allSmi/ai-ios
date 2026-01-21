import Foundation
import UserNotifications

class NotificationHandler: BridgeHandler {
    static let shared = NotificationHandler()
    
    private let center = UNUserNotificationCenter.current()
    
    private init() {}
    
    func handle(method: String, params: [String: Any]) async -> BridgeResponse {
        switch method {
        case "checkPermission":
            return await checkPermission()
        case "requestPermission":
            return await requestPermission()
        case "schedule":
            return await schedule(params)
        case "cancel":
            return cancel(params)
        case "cancelAll":
            return cancelAll()
        case "getPending":
            return await getPending()
        case "getDelivered":
            return await getDelivered()
        case "removeDelivered":
            return removeDelivered(params)
        case "removeAllDelivered":
            return removeAllDelivered()
        default:
            return BridgeResponse(success: false, error: "Unknown method: \(method)")
        }
    }
    
    private func checkPermission() async -> BridgeResponse {
        let settings = await center.notificationSettings()
        
        var data: [String: Any] = [:]
        data["authorizationStatus"] = authorizationStatusToString(settings.authorizationStatus)
        data["soundSetting"] = notificationSettingToString(settings.soundSetting)
        data["badgeSetting"] = notificationSettingToString(settings.badgeSetting)
        data["alertSetting"] = notificationSettingToString(settings.alertSetting)
        data["notificationCenterSetting"] = notificationSettingToString(settings.notificationCenterSetting)
        data["lockScreenSetting"] = notificationSettingToString(settings.lockScreenSetting)
        data["carPlaySetting"] = notificationSettingToString(settings.carPlaySetting)
        data["alertStyle"] = alertStyleToString(settings.alertStyle)
        
        return BridgeResponse(success: true, data: data)
    }
    
    private func requestPermission() async -> BridgeResponse {
        let options: UNAuthorizationOptions = [.alert, .sound, .badge]
        
        do {
            let granted = try await center.requestAuthorization(options: options)
            let settings = await center.notificationSettings()
            
            return BridgeResponse(success: true, data: [
                "granted": granted,
                "authorizationStatus": authorizationStatusToString(settings.authorizationStatus)
            ])
        } catch {
            return BridgeResponse(success: false, error: error.localizedDescription)
        }
    }
    
    private func schedule(_ params: [String: Any]) async -> BridgeResponse {
        guard let title = params["title"] as? String else {
            return BridgeResponse(success: false, error: "Missing title parameter")
        }
        
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = params["body"] as? String ?? ""
        
        if let subtitle = params["subtitle"] as? String {
            content.subtitle = subtitle
        }
        
        if let badge = params["badge"] as? Int {
            content.badge = NSNumber(value: badge)
        }
        
        if let sound = params["sound"] as? String, sound != "none" {
            if sound == "default" {
                content.sound = .default
            } else {
                content.sound = UNNotificationSound(named: UNNotificationSoundName(sound))
            }
        }
        
        if let userInfo = params["userInfo"] as? [String: Any] {
            content.userInfo = userInfo
        }
        
        var trigger: UNNotificationTrigger?
        
        if let fireDate = params["fireDate"] as? Double {
            let date = Date(timeIntervalSince1970: fireDate)
            trigger = UNCalendarNotificationTrigger(dateMatching: Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date), repeats: false)
        } else if let timeInterval = params["timeInterval"] as? Double {
            let repeats = params["repeats"] as? Bool ?? false
            trigger = UNTimeIntervalNotificationTrigger(timeInterval: timeInterval, repeats: repeats)
        }
        
        let identifier = params["identifier"] as? String ?? UUID().uuidString
        
        do {
            let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
            try await center.add(request)
            
            return BridgeResponse(success: true, data: ["identifier": identifier])
        } catch {
            return BridgeResponse(success: false, error: error.localizedDescription)
        }
    }
    
    private func cancel(_ params: [String: Any]) -> BridgeResponse {
        guard let identifier = params["identifier"] as? String else {
            return BridgeResponse(success: false, error: "Missing identifier parameter")
        }
        
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        
        return BridgeResponse(success: true, data: ["identifier": identifier])
    }
    
    private func cancelAll() -> BridgeResponse {
        center.removeAllPendingNotificationRequests()
        
        return BridgeResponse(success: true)
    }
    
    private func getPending() async -> BridgeResponse {
        let requests = await center.pendingNotificationRequests()
        
        let notifications = requests.map { request -> [String: Any] in
            var data: [String: Any] = [:]
            data["identifier"] = request.identifier
            data["title"] = request.content.title
            data["body"] = request.content.body
            
            if let trigger = request.trigger as? UNTimeIntervalNotificationTrigger {
                data["timeInterval"] = trigger.timeInterval
                data["repeats"] = trigger.repeats
            } else if let trigger = request.trigger as? UNCalendarNotificationTrigger {
                data["dateComponents"] = trigger.dateComponents.description
                data["repeats"] = trigger.repeats
            }
            
            return data
        }
        
        return BridgeResponse(success: true, data: ["notifications": notifications])
    }
    
    private func getDelivered() async -> BridgeResponse {
        let notifications = await center.deliveredNotifications()
        
        let delivered = notifications.map { notification -> [String: Any] in
            var data: [String: Any] = [:]
            data["identifier"] = notification.request.identifier
            data["title"] = notification.request.content.title
            data["body"] = notification.request.content.body
            data["date"] = notification.date.timeIntervalSince1970
            
            return data
        }
        
        return BridgeResponse(success: true, data: ["notifications": delivered])
    }
    
    private func removeDelivered(_ params: [String: Any]) -> BridgeResponse {
        guard let identifier = params["identifier"] as? String else {
            return BridgeResponse(success: false, error: "Missing identifier parameter")
        }
        
        center.removeDeliveredNotifications(withIdentifiers: [identifier])
        
        return BridgeResponse(success: true, data: ["identifier": identifier])
    }
    
    private func removeAllDelivered() -> BridgeResponse {
        center.removeAllDeliveredNotifications()
        
        return BridgeResponse(success: true)
    }
    
    private func authorizationStatusToString(_ status: UNAuthorizationStatus) -> String {
        switch status {
        case .notDetermined:
            return "notDetermined"
        case .denied:
            return "denied"
        case .authorized:
            return "authorized"
        case .provisional:
            return "provisional"
        case .ephemeral:
            return "ephemeral"
        @unknown default:
            return "unknown"
        }
    }
    
    private func notificationSettingToString(_ setting: UNNotificationSetting) -> String {
        switch setting {
        case .notSupported:
            return "notSupported"
        case .disabled:
            return "disabled"
        case .enabled:
            return "enabled"
        @unknown default:
            return "unknown"
        }
    }
    
    private func alertStyleToString(_ style: UNAlertStyle) -> String {
        switch style {
        case .none:
            return "none"
        case .banner:
            return "banner"
        case .alert:
            return "alert"
        @unknown default:
            return "unknown"
        }
    }
}
