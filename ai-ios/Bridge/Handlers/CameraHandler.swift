import Foundation
import UIKit
import PhotosUI

class CameraHandler: BridgeHandler, NSObject {
    static let shared = CameraHandler()
    
    private var currentCompletion: ((BridgeResponse) -> Void)?
    private var imagePickerController: UIImagePickerController?
    
    private override init() {
        super.init()
    }
    
    func handle(method: String, params: [String: Any]) async -> BridgeResponse {
        switch method {
        case "takePhoto":
            return await withCheckedContinuation { continuation in
                takePhoto(params) { response in
                    continuation.resume(returning: response)
                }
            }
        case "pickImage":
            return await withCheckedContinuation { continuation in
                pickImage(params) { response in
                    continuation.resume(returning: response)
                }
            }
        case "checkPermission":
            return checkPermission()
        case "requestPermission":
            return await requestPermission()
        default:
            return BridgeResponse(success: false, error: "Unknown method: \(method)")
        }
    }
    
    private func takePhoto(_ params: [String: Any], completion: @escaping (BridgeResponse) -> Void) {
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
            completion(BridgeResponse(success: false, error: "Camera not available"))
            return
        }
        
        let permissionStatus = checkCameraPermission()
        guard permissionStatus == .authorized else {
            completion(BridgeResponse(success: false, error: "Camera permission not granted"))
            return
        }
        
        DispatchQueue.main.async {
            self.currentCompletion = completion
            self.imagePickerController = UIImagePickerController()
            self.imagePickerController?.sourceType = .camera
            self.imagePickerController?.delegate = self
            self.imagePickerController?.allowsEditing = params["allowsEditing"] as? Bool ?? false
            
            if let topController = self.getTopViewController() {
                topController.present(self.imagePickerController!, animated: true)
            } else {
                completion(BridgeResponse(success: false, error: "No view controller available"))
            }
        }
    }
    
    private func pickImage(_ params: [String: Any], completion: @escaping (BridgeResponse) -> Void) {
        DispatchQueue.main.async {
            self.currentCompletion = completion
            
            var configuration = PHPickerConfiguration(photoLibrary: .shared())
            configuration.selectionLimit = 1
            configuration.filter = .images
            
            let picker = PHPickerViewController(configuration: configuration)
            picker.delegate = self
            
            if let topController = self.getTopViewController() {
                topController.present(picker, animated: true)
            } else {
                completion(BridgeResponse(success: false, error: "No view controller available"))
            }
        }
    }
    
    private func checkPermission() -> BridgeResponse {
        let cameraStatus = checkCameraPermission()
        let photoStatus = checkPhotoPermission()
        
        return BridgeResponse(success: true, data: [
            "camera": permissionStatusToString(cameraStatus),
            "photoLibrary": permissionStatusToString(photoStatus)
        ])
    }
    
    private func requestPermission() async -> BridgeResponse {
        let cameraStatus = await requestCameraPermission()
        let photoStatus = await requestPhotoPermission()
        
        return BridgeResponse(success: true, data: [
            "camera": permissionStatusToString(cameraStatus),
            "photoLibrary": permissionStatusToString(photoStatus)
        ])
    }
    
    private func checkCameraPermission() -> AVFoundation.AVAuthorizationStatus {
        AVCaptureDevice.authorizationStatus(for: .video)
    }
    
    private func checkPhotoPermission() -> PHAuthorizationStatus {
        PHPhotoLibrary.authorizationStatus()
    }
    
    private func requestCameraPermission() async -> AVFoundation.AVAuthorizationStatus {
        await withCheckedContinuation { continuation in
            AVCaptureDevice.requestAccess(for: .video) { granted in
                continuation.resume(returning: granted ? .authorized : .denied)
            }
        }
    }
    
    private func requestPhotoPermission() async -> PHAuthorizationStatus {
        await withCheckedContinuation { continuation in
            PHPhotoLibrary.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
    }
    
    private func permissionStatusToString<T>(_ status: T) -> String where T: RawRepresentable, T.RawValue == Int {
        switch status.rawValue {
        case 0:
            return "notDetermined"
        case 1:
            return "restricted"
        case 2:
            return "denied"
        case 3:
            return "authorized"
        default:
            return "unknown"
        }
    }
    
    private func getTopViewController() -> UIViewController? {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first else {
            return nil
        }
        
        var topController = window.rootViewController
        while let presentedController = topController?.presentedViewController {
            topController = presentedController
        }
        
        return topController
    }
    
    private func processImage(_ image: UIImage, params: [String: Any]) -> [String: Any] {
        var data: [String: Any] = [:]
        
        let quality = params["quality"] as? CGFloat ?? 0.8
        let maxWidth = params["maxWidth"] as? CGFloat
        let maxHeight = params["maxHeight"] as? CGFloat
        
        var processedImage = image
        
        if let maxWidth = maxWidth, let maxHeight = maxHeight {
            let size = image.size
            let ratio = min(maxWidth / size.width, maxHeight / size.height)
            if ratio < 1 {
                let newSize = CGSize(width: size.width * ratio, height: size.height * ratio)
                UIGraphicsBeginImageContextWithOptions(newSize, false, image.scale)
                image.draw(in: CGRect(origin: .zero, size: newSize))
                processedImage = UIGraphicsGetImageFromCurrentImageContext() ?? image
                UIGraphicsEndImageContext()
            }
        }
        
        if let jpegData = processedImage.jpegData(compressionQuality: quality) {
            let base64String = jpegData.base64EncodedString()
            data["data"] = base64String
            data["width"] = Int(processedImage.size.width)
            data["height"] = Int(processedImage.size.height)
            data["size"] = jpegData.count
            data["mimeType"] = "image/jpeg"
        }
        
        return data
    }
}

extension CameraHandler: UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
        picker.dismiss(animated: true)
        
        guard let image = info[.editedImage] as? UIImage ?? info[.originalImage] as? UIImage else {
            currentCompletion?(BridgeResponse(success: false, error: "Failed to get image"))
            currentCompletion = nil
            return
        }
        
        let imageData = processImage(image, params: [:])
        currentCompletion?(BridgeResponse(success: true, data: imageData))
        currentCompletion = nil
    }
    
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
        currentCompletion?(BridgeResponse(success: false, error: "User cancelled"))
        currentCompletion = nil
    }
}

extension CameraHandler: PHPickerViewControllerDelegate {
    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        
        guard let result = results.first else {
            currentCompletion?(BridgeResponse(success: false, error: "No image selected"))
            currentCompletion = nil
            return
        }
        
        if result.itemProvider.canLoadObjectRepresentation(ofType: UIImage.self) {
            result.itemProvider.loadObject(ofClass: UIImage.self) { [weak self] object, error in
                DispatchQueue.main.async {
                    if let image = object as? UIImage {
                        let imageData = self?.processImage(image, params: [:]) ?? [:]
                        self?.currentCompletion?(BridgeResponse(success: true, data: imageData))
                    } else {
                        self?.currentCompletion?(BridgeResponse(success: false, error: error?.localizedDescription ?? "Failed to load image"))
                    }
                    self?.currentCompletion = nil
                }
            }
        }
    }
}
