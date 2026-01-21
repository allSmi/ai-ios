import Foundation

class StorageHandler: BridgeHandler {
    static let shared = StorageHandler()
    
    private let userDefaults = UserDefaults.standard
    private let fileManager = FileManager.default
    
    private init() {}
    
    func handle(method: String, params: [String: Any]) async -> BridgeResponse {
        switch method {
        case "setItem":
            return setItem(params)
        case "getItem":
            return getItem(params)
        case "removeItem":
            return removeItem(params)
        case "clear":
            return clear()
        case "getAllKeys":
            return getAllKeys()
        case "getFileSize":
            return getFileSize()
        case "clearCache":
            return clearCache()
        default:
            return BridgeResponse(success: false, error: "Unknown method: \(method)")
        }
    }
    
    private func setItem(_ params: [String: Any]) -> BridgeResponse {
        guard let key = params["key"] as? String else {
            return BridgeResponse(success: false, error: "Missing key parameter")
        }
        
        let value = params["value"]
        
        let prefixedKey = Constants.Storage.userDefaultsPrefix + key
        
        if let stringValue = value as? String {
            userDefaults.set(stringValue, forKey: prefixedKey)
        } else if let intValue = value as? Int {
            userDefaults.set(intValue, forKey: prefixedKey)
        } else if let doubleValue = value as? Double {
            userDefaults.set(doubleValue, forKey: prefixedKey)
        } else if let boolValue = value as? Bool {
            userDefaults.set(boolValue, forKey: prefixedKey)
        } else if let dictValue = value as? [String: Any] {
            userDefaults.set(dictValue, forKey: prefixedKey)
        } else if let arrayValue = value as? [Any] {
            userDefaults.set(arrayValue, forKey: prefixedKey)
        } else {
            return BridgeResponse(success: false, error: "Unsupported value type")
        }
        
        return BridgeResponse(success: true, data: ["key": key])
    }
    
    private func getItem(_ params: [String: Any]) -> BridgeResponse {
        guard let key = params["key"] as? String else {
            return BridgeResponse(success: false, error: "Missing key parameter")
        }
        
        let prefixedKey = Constants.Storage.userDefaultsPrefix + key
        let value = userDefaults.object(forKey: prefixedKey)
        
        return BridgeResponse(success: true, data: [
            "key": key,
            "value": value ?? NSNull()
        ])
    }
    
    private func removeItem(_ params: [String: Any]) -> BridgeResponse {
        guard let key = params["key"] as? String else {
            return BridgeResponse(success: false, error: "Missing key parameter")
        }
        
        let prefixedKey = Constants.Storage.userDefaultsPrefix + key
        userDefaults.removeObject(forKey: prefixedKey)
        
        return BridgeResponse(success: true, data: ["key": key])
    }
    
    private func clear() -> BridgeResponse {
        let dictionary = userDefaults.dictionaryRepresentation()
        
        for key in dictionary.keys {
            if key.hasPrefix(Constants.Storage.userDefaultsPrefix) {
                userDefaults.removeObject(forKey: key)
            }
        }
        
        return BridgeResponse(success: true)
    }
    
    private func getAllKeys() -> BridgeResponse {
        let dictionary = userDefaults.dictionaryRepresentation()
        let keys = dictionary.keys
            .filter { $0.hasPrefix(Constants.Storage.userDefaultsPrefix) }
            .map { String($0.dropFirst(Constants.Storage.userDefaultsPrefix.count)) }
        
        return BridgeResponse(success: true, data: ["keys": keys])
    }
    
    private func getFileSize() -> BridgeResponse {
        var totalSize: Int64 = 0
        
        if let cachesURL = fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first {
            if let enumerator = fileManager.enumerator(at: cachesURL, includingPropertiesForKeys: [.fileSizeKey], options: [.skipsHiddenFiles]) {
                for case let fileURL as URL in enumerator {
                    if let resourceValues = try? fileURL.resourceValues(forKeys: [.fileSizeKey]),
                       let fileSize = resourceValues.fileSize {
                        totalSize += Int64(fileSize)
                    }
                }
            }
        }
        
        return BridgeResponse(success: true, data: [
            "size": totalSize,
            "sizeInMB": Double(totalSize) / (1024 * 1024)
        ])
    }
    
    private func clearCache() -> BridgeResponse {
        do {
            if let cachesURL = fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first {
                let contents = try fileManager.contentsOfDirectory(at: cachesURL, includingPropertiesForKeys: nil, options: [])
                for fileURL in contents {
                    try fileManager.removeItem(at: fileURL)
                }
            }
            
            URLCache.shared.removeAllCachedResponses()
            
            return BridgeResponse(success: true)
        } catch {
            return BridgeResponse(success: false, error: error.localizedDescription)
        }
    }
}
