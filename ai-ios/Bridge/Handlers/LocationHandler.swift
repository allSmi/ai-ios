import Foundation
import CoreLocation
import MapKit

class LocationHandler: BridgeHandler, NSObject {
    static let shared = LocationHandler()
    
    private let locationManager = CLLocationManager()
    private var currentLocationCompletion: ((BridgeResponse) -> Void)?
    private var currentLocation: CLLocation?
    
    private override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
    }
    
    func handle(method: String, params: [String: Any]) async -> BridgeResponse {
        switch method {
        case "getCurrentLocation":
            return await withCheckedContinuation { continuation in
                getCurrentLocation(params) { response in
                    continuation.resume(returning: response)
                }
            }
        case "startWatching":
            return startWatching()
        case "stopWatching":
            return stopWatching()
        case "checkPermission":
            return checkPermission()
        case "requestPermission":
            return await requestPermission()
        case "geocode":
            return await geocode(params)
        case "reverseGeocode":
            return await reverseGeocode(params)
        default:
            return BridgeResponse(success: false, error: "Unknown method: \(method)")
        }
    }
    
    private func getCurrentLocation(_ params: [String: Any], completion: @escaping (BridgeResponse) -> Void) {
        let permissionStatus = locationManager.authorizationStatus
        
        guard permissionStatus == .authorizedWhenInUse || permissionStatus == .authorizedAlways else {
            completion(BridgeResponse(success: false, error: "Location permission not granted"))
            return
        }
        
        currentLocationCompletion = completion
        locationManager.requestLocation()
    }
    
    private func startWatching() -> BridgeResponse {
        let permissionStatus = locationManager.authorizationStatus
        
        guard permissionStatus == .authorizedWhenInUse || permissionStatus == .authorizedAlways else {
            return BridgeResponse(success: false, error: "Location permission not granted")
        }
        
        locationManager.startUpdatingLocation()
        
        return BridgeResponse(success: true, data: ["watching": true])
    }
    
    private func stopWatching() -> BridgeResponse {
        locationManager.stopUpdatingLocation()
        
        return BridgeResponse(success: true, data: ["watching": false])
    }
    
    private func checkPermission() -> BridgeResponse {
        let status = locationManager.authorizationStatus
        return BridgeResponse(success: true, data: [
            "status": permissionStatusToString(status)
        ])
    }
    
    private func requestPermission() async -> BridgeResponse {
        await withCheckedContinuation { continuation in
            locationManager.requestWhenInUseAuthorization()
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                let status = self.locationManager.authorizationStatus
                continuation.resume(returning: BridgeResponse(success: true, data: [
                    "status": self.permissionStatusToString(status)
                ]))
            }
        }
    }
    
    private func geocode(_ params: [String: Any]) async -> BridgeResponse {
        guard let address = params["address"] as? String else {
            return BridgeResponse(success: false, error: "Missing address parameter")
        }
        
        let geocoder = CLGeocoder()
        
        do {
            let placemarks = try await geocoder.geocodeAddressString(address)
            
            guard let placemark = placemarks.first else {
                return BridgeResponse(success: false, error: "Location not found")
            }
            
            guard let location = placemark.location else {
                return BridgeResponse(success: false, error: "No location data")
            }
            
            return BridgeResponse(success: true, data: [
                "latitude": location.coordinate.latitude,
                "longitude": location.coordinate.longitude,
                "address": placemark.name ?? ""
            ])
        } catch {
            return BridgeResponse(success: false, error: error.localizedDescription)
        }
    }
    
    private func reverseGeocode(_ params: [String: Any]) async -> BridgeResponse {
        guard let latitude = params["latitude"] as? Double,
              let longitude = params["longitude"] as? Double else {
            return BridgeResponse(success: false, error: "Missing latitude or longitude parameter")
        }
        
        let location = CLLocation(latitude: latitude, longitude: longitude)
        let geocoder = CLGeocoder()
        
        do {
            let placemarks = try await geocoder.reverseGeocodeLocation(location)
            
            guard let placemark = placemarks.first else {
                return BridgeResponse(success: false, error: "Address not found")
            }
            
            var data: [String: Any] = [:]
            data["name"] = placemark.name ?? ""
            data["street"] = placemark.thoroughfare ?? ""
            data["city"] = placemark.locality ?? ""
            data["state"] = placemark.administrativeArea ?? ""
            data["country"] = placemark.country ?? ""
            data["postalCode"] = placemark.postalCode ?? ""
            data["isoCountryCode"] = placemark.isoCountryCode ?? ""
            
            return BridgeResponse(success: true, data: data)
        } catch {
            return BridgeResponse(success: false, error: error.localizedDescription)
        }
    }
    
    private func permissionStatusToString(_ status: CLAuthorizationStatus) -> String {
        switch status {
        case .notDetermined:
            return "notDetermined"
        case .restricted:
            return "restricted"
        case .denied:
            return "denied"
        case .authorizedAlways:
            return "authorizedAlways"
        case .authorizedWhenInUse:
            return "authorizedWhenInUse"
        @unknown default:
            return "unknown"
        }
    }
}

extension LocationHandler: CLLocationManagerDelegate {
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        
        currentLocation = location
        
        let data: [String: Any] = [
            "latitude": location.coordinate.latitude,
            "longitude": location.coordinate.longitude,
            "accuracy": location.horizontalAccuracy,
            "altitude": location.altitude,
            "speed": location.speed,
            "timestamp": location.timestamp.timeIntervalSince1970
        ]
        
        WebViewBridge.shared.emitEvent("locationUpdate", data)
        
        if let completion = currentLocationCompletion {
            completion(BridgeResponse(success: true, data: data))
            currentLocationCompletion = nil
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Logger.shared.error("Location error: \(error.localizedDescription)")
        
        if let completion = currentLocationCompletion {
            completion(BridgeResponse(success: false, error: error.localizedDescription))
            currentLocationCompletion = nil
        }
    }
    
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        let statusString = permissionStatusToString(status)
        
        WebViewBridge.shared.emitEvent("locationPermissionChange", [
            "status": statusString
        ])
    }
}
