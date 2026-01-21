import Foundation

struct BridgeMessage: Codable {
    let id: Int
    let method: String
    let params: [String: Any]
    
    enum CodingKeys: String, CodingKey {
        case id
        case method
        case params
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int.self, forKey: .id)
        method = try container.decode(String.self, forKey: .method)
        
        let paramsData = try container.decode([String: Any].self, forKey: .params)
        params = paramsData
    }
    
    init(id: Int, method: String, params: [String: Any]) {
        self.id = id
        self.method = method
        self.params = params
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(method, forKey: .method)
        
        let paramsData = try JSONSerialization.data(withJSONObject: params)
        let paramsJSON = try JSONSerialization.jsonObject(with: paramsData)
        try container.encode(paramsJSON, forKey: .params)
    }
}

struct BridgeResponse: Codable {
    let id: Int
    let success: Bool
    let data: [String: Any]?
    let error: String?
    
    enum CodingKeys: String, CodingKey {
        case id
        case success
        case data
        case error
    }
    
    init(id: Int, success: Bool, data: [String: Any]? = nil, error: String? = nil) {
        self.id = id
        self.success = success
        self.data = data
        self.error = error
    }
    
    func toJSONString() -> String {
        var dict: [String: Any] = [
            "id": id,
            "success": success
        ]
        
        if let data = data {
            dict["data"] = data
        }
        
        if let error = error {
            dict["error"] = error
        }
        
        if let jsonData = try? JSONSerialization.data(withJSONObject: dict),
           let jsonString = String(data: jsonData, encoding: .utf8) {
            return jsonString
        }
        
        return "{}"
    }
}

extension KeyedDecodingContainer {
    func decode(_ type: [String: Any].self, forKey key: K) throws -> [String: Any] {
        let container = try self.nestedContainer(keyedBy: JSONCodingKeys.self, forKey: key)
        return try container.decode(type)
    }
}

extension KeyedEncodingContainer {
    func encode(_ value: [String: Any], forKey key: K) throws {
        try self.encode(AnyCodable(value), forKey: key)
    }
}

struct JSONCodingKeys: CodingKey {
    var stringValue: String
    
    init?(stringValue: String) {
        self.stringValue = stringValue
    }
    
    var intValue: Int? {
        return nil
    }
    
    init?(intValue: Int) {
        return nil
    }
}

struct AnyCodable: Codable {
    let value: Any
    
    init(_ value: Any) {
        self.value = value
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        
        if let intValue = try? container.decode(Int.self) {
            value = intValue
        } else if let doubleValue = try? container.decode(Double.self) {
            value = doubleValue
        } else if let stringValue = try? container.decode(String.self) {
            value = stringValue
        } else if let boolValue = try? container.decode(Bool.self) {
            value = boolValue
        } else if let arrayValue = try? container.decode([AnyCodable].self) {
            value = arrayValue.map { $0.value }
        } else if let dictValue = try? container.decode([String: AnyCodable].self) {
            value = dictValue.mapValues { $0.value }
        } else {
            value = NSNull()
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        
        switch value {
        case let intValue as Int:
            try container.encode(intValue)
        case let doubleValue as Double:
            try container.encode(doubleValue)
        case let stringValue as String:
            try container.encode(stringValue)
        case let boolValue as Bool:
            try container.encode(boolValue)
        case let arrayValue as [Any]:
            try container.encode(arrayValue.map { AnyCodable($0) })
        case let dictValue as [String: Any]:
            try container.encode(dictValue.mapValues { AnyCodable($0) })
        default:
            try container.encodeNil()
        }
    }
}
