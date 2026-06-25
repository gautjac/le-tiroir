import Foundation
import os

/// One unified logger for the app, mirroring the rest of the Atelier native stack.
enum Log {
    static let app = Logger(subsystem: "app.atelier.le-tiroir", category: "app")
    static let ai = Logger(subsystem: "app.atelier.le-tiroir", category: "ai")
    static let store = Logger(subsystem: "app.atelier.le-tiroir", category: "store")
}
