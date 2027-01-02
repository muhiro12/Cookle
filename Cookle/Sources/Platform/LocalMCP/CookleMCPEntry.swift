#if os(macOS)
import Foundation
import SwiftUI

@main
enum CookleMCPEntry {
    @MainActor
    static func main() {
        let arguments = CommandLine.arguments.dropFirst()
        guard !arguments.contains("--cookle-local-mcp-probe") else {
            exit(EXIT_FAILURE)
        }
        if arguments.first == "--mcp" {
            CookleMCPSocket.relay()
        }
        CookleApp.main()
    }
}
#endif
