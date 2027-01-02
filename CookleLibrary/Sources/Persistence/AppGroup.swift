import Foundation

enum AppGroup {
    #if DEBUG
    static let id = "group.com.muhiro12.Cookle.Debug"
    #else
    static let id = "group.com.muhiro12.Cookle"
    #endif
}
