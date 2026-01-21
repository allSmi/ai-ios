import Foundation
import UIKit

class ShareHandler: BridgeHandler {
    static let shared = ShareHandler()
    
    private var currentCompletion: ((BridgeResponse) -> Void)?
    
    private init() {}
    
    func handle(method: String, params: [String: Any]) async -> BridgeResponse {
        switch method {
        case "share":
            return await withCheckedContinuation { continuation in
                share(params) { response in
                    continuation.resume(returning: response)
                }
            }
        case "shareText":
            return await withCheckedContinuation { continuation in
                shareText(params) { response in
                    continuation.resume(returning: response)
                }
            }
        case "shareURL":
            return await withCheckedContinuation { continuation in
                shareURL(params) { response in
                    continuation.resume(returning: response)
                }
            }
        case "shareImage":
            return await withCheckedContinuation { continuation in
                shareImage(params) { response in
                    continuation.resume(returning: response)
                }
            }
        default:
            return BridgeResponse(success: false, error: "Unknown method: \(method)")
        }
    }
    
    private func share(_ params: [String: Any], completion: @escaping (BridgeResponse) -> Void) {
        var itemsToShare: [Any] = []
        
        if let text = params["text"] as? String {
            itemsToShare.append(text)
        }
        
        if let urlString = params["url"] as? String,
           let url = URL(string: urlString) {
            itemsToShare.append(url)
        }
        
        if let imageData = params["image"] as? String,
           let data = Data(base64Encoded: imageData),
           let image = UIImage(data: data) {
            itemsToShare.append(image)
        }
        
        guard !itemsToShare.isEmpty else {
            completion(BridgeResponse(success: false, error: "No content to share"))
            return
        }
        
        DispatchQueue.main.async {
            self.currentCompletion = completion
            self.presentShareSheet(items: itemsToShare)
        }
    }
    
    private func shareText(_ params: [String: Any], completion: @escaping (BridgeResponse) -> Void) {
        guard let text = params["text"] as? String else {
            completion(BridgeResponse(success: false, error: "Missing text parameter"))
            return
        }
        
        DispatchQueue.main.async {
            self.currentCompletion = completion
            self.presentShareSheet(items: [text])
        }
    }
    
    private func shareURL(_ params: [String: Any], completion: @escaping (BridgeResponse) -> Void) {
        guard let urlString = params["url"] as? String,
              let url = URL(string: urlString) else {
            completion(BridgeResponse(success: false, error: "Missing or invalid url parameter"))
            return
        }
        
        DispatchQueue.main.async {
            self.currentCompletion = completion
            self.presentShareSheet(items: [url])
        }
    }
    
    private func shareImage(_ params: [String: Any], completion: @escaping (BridgeResponse) -> Void) {
        guard let imageData = params["image"] as? String,
              let data = Data(base64Encoded: imageData),
              let image = UIImage(data: data) else {
            completion(BridgeResponse(success: false, error: "Missing or invalid image parameter"))
            return
        }
        
        DispatchQueue.main.async {
            self.currentCompletion = completion
            self.presentShareSheet(items: [image])
        }
    }
    
    private func presentShareSheet(items: [Any]) {
        guard let topController = getTopViewController() else {
            currentCompletion?(BridgeResponse(success: false, error: "No view controller available"))
            currentCompletion = nil
            return
        }
        
        let activityViewController = UIActivityViewController(activityItems: items, applicationActivities: nil)
        
        if let popoverController = activityViewController.popoverPresentationController {
            popoverController.sourceView = topController.view
            popoverController.sourceRect = CGRect(x: topController.view.bounds.midX, y: topController.view.bounds.midY, width: 0, height: 0)
            popoverController.permittedArrowDirections = []
        }
        
        activityViewController.completionWithItemsHandler = { [weak self] activityType, completed, returnedItems, error in
            if let error = error {
                self?.currentCompletion?(BridgeResponse(success: false, error: error.localizedDescription))
            } else {
                var data: [String: Any] = ["completed": completed]
                if let activityType = activityType {
                    data["activityType"] = activityType.rawValue
                }
                self?.currentCompletion?(BridgeResponse(success: true, data: data))
            }
            self?.currentCompletion = nil
        }
        
        topController.present(activityViewController, animated: true)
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
}
