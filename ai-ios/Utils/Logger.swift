import Foundation
import os.log

class Logger {
    static let shared = Logger()
    
    private let logger = Logger(subsystem: "com.aiios.app", category: "WebViewApp")
    
    private init() {}
    
    func debug(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        logger.debug("\(message)")
    }
    
    func info(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        logger.info("\(message)")
    }
    
    func error(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        logger.error("\(message)")
    }
    
    func warning(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        logger.warning("\(message)")
    }
}
