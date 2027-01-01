#if os(macOS)
import AppKit
import MCP
import MHPlatform
import Observation
import SwiftData
import SwiftUI

/// Every connection uses the open app's services. Only one tool may run at a time.
@MainActor
@Observable
final class CookleLocalMCPAccess {
    enum Prompt {
        case client(CookleMCPClient)
    }

    enum Decision {
        case deny
        case allow
        case allowFor24Hours
    }

    #if DEBUG
    static let serverName = "cookle-debug"
    #else
    static let serverName = "cookle"
    #endif

    static let clientWarning = LocalizedStringResource(
        """
        MCP clients can read your recipes and diaries, create recipes and diaries, edit recipe text, \
        and add recipes to today's diary without asking again. \
        Depending on its settings, the client may send your data to external services, including AI providers.
        """
    )
    static let shared = CookleLocalMCPAccess()
    private(set) var failed = false
    private(set) var permissions: CookleMCPPermissions

    private let file: URL
    private let now: () -> Date
    private let ask: @MainActor (Prompt) async -> Decision
    private var assembly: CookleAppAssembly?
    private var listener: DispatchSourceRead?
    private var sessions = [Int32: CookleMCPClient]()
    private var declined = Set<Int32>()
    private var operation: Task<String, Error>?
    private var activeSocket: Int32?
    private var resultWindow: NSWindow?

    var enabled: Bool {
        listener != nil
    }

    init(
        file: URL = CookleMCPPermissions.file,
        now: @escaping () -> Date = { .now },
        ask: @escaping @MainActor (Prompt) async -> Decision = requestApproval
    ) {
        self.file = file
        self.now = now
        self.ask = ask
        permissions = .load(from: file)
    }

    func configureLiveAssembly(_ assembly: CookleAppAssembly) {
        #if DEBUG
        guard !CookleCaptureConfiguration.isEnabled else {
            return
        }
        #endif
        configure(assembly)
    }

    func configure(_ assembly: CookleAppAssembly) {
        self.assembly = assembly
        if permissions.enabled {
            enable()
        }
    }

    func enable() {
        guard !enabled, assembly != nil else {
            return
        }
        do {
            let socket = try CookleMCPSocket.listenForClients()
            let source = DispatchSource.makeReadSource(fileDescriptor: socket, queue: .main)
            source.setEventHandler { [weak self] in
                self?.acceptClient(socket)
            }
            source.setCancelHandler {
                close(socket)
            }
            listener = source
            source.activate()
            var updated = permissions
            updated.enabled = true
            try update(updated)
        } catch {
            listener?.cancel()
            listener = nil
            failed = true
        }
    }

    func disable() {
        listener?.cancel()
        listener = nil
        for socket in Array(sessions.keys) {
            disconnect(socket)
        }
        reducePermissions(to: .init())
    }

    func revoke(_ client: CookleMCPClient) {
        for (socket, connected) in sessions where connected == client {
            disconnect(socket)
        }
        var updated = permissions
        updated.grants.removeAll { $0.client == client }
        reducePermissions(to: updated)
    }

    private func reducePermissions(to updated: CookleMCPPermissions) {
        permissions = updated
        do {
            try updated.save(to: file)
            failed = false
        } catch {
            // If an atomic replacement failed, discard the stale grants when possible.
            unlink(file.path)
            failed = true
        }
    }

    private func update(_ updated: CookleMCPPermissions) throws {
        try updated.save(to: file)
        permissions = updated
        failed = false
    }

    private func disconnect(_ socket: Int32) {
        sessions[socket] = nil
        if activeSocket == socket {
            operation?.cancel()
        }
        shutdown(socket, SHUT_RDWR)
    }

    private func acceptClient(_ listenerSocket: Int32) {
        let socket = accept(listenerSocket, nil, nil)
        guard socket >= 0 else {
            return
        }
        guard enabled, let client = CookleMCPClient.identify(socket) else {
            close(socket)
            return
        }
        sessions[socket] = client
        Task {
            await serve(socket)
        }
    }

    private func serve(_ socket: Int32) async {
        defer {
            declined.remove(socket)
            sessions[socket] = nil
            close(socket)
        }
        let server = Server(name: Self.serverName, version: "0.1.0")
        for action in CookleMCPAction.catalog {
            await server.addTool(action.tool) { [weak self] arguments, _ in
                guard let self else {
                    throw CancellationError()
                }
                return try await call(action, arguments: arguments, socket: socket)
            }
        }
        do {
            let transport = StdioTransport(input: .init(rawValue: socket), output: .init(rawValue: socket))
            try await server.start(transport: transport)
            try await server.waitUntilFinished()
            await server.stop()
        } catch {
            await server.stop()
        }
    }

    private func authorize(_ socket: Int32) async throws {
        guard !declined.contains(socket), let client = sessions[socket],
              client == CookleMCPClient.identify(socket) else {
            throw CancellationError()
        }
        let requestDate = now()
        guard !permissions.grants.contains(where: { $0.client == client && $0.isActive(at: requestDate) }) else {
            return
        }
        let decision = await ask(.client(client))
        guard decision != .deny else {
            declined.insert(socket)
            throw CancellationError()
        }
        guard sessions[socket] == client, CookleMCPClient.identify(socket) == client else {
            throw CancellationError()
        }
        try Task.checkCancellation()
        var updated = permissions
        let day: TimeInterval = 86_400
        let expiresAt = decision == .allowFor24Hours ? now().addingTimeInterval(day) : nil
        updated.grants.removeAll { $0.client == client }
        updated.grants.append(.init(client: client, expiresAt: expiresAt))
        do {
            try update(updated)
        } catch {
            failed = true
            throw error
        }
    }

    private func call(
        _ action: CookleMCPAction,
        arguments: [String: MCP.Value],
        socket: Int32
    ) async throws -> CallTool.Result {
        try Task.checkCancellation()
        guard let assembly, sessions[socket] != nil else {
            throw MCPError.invalidRequest("Connection closed.")
        }
        guard operation == nil else {
            throw MCPError.invalidRequest("Wait for the current request to finish.")
        }
        let task = Task {
            try Task.checkCancellation()
            try await authorize(socket)
            let input = try CookleMCPInput(
                assembly: assembly,
                access: self,
                fields: action.fields,
                arguments: arguments
            )
            let result = try await action.execute(input)
            try Task.checkCancellation()
            return try CookleMCPOutput.encode(result)
        }
        activeSocket = socket
        operation = task
        defer {
            operation = nil
            activeSocket = nil
        }
        do {
            return try await withTaskCancellationHandler {
                try await .text(task.value)
            } onCancel: {
                task.cancel()
            }
        } catch let error as MCPError {
            throw error
        } catch is CancellationError {
            throw MCPError.invalidRequest("Access expired or the request was declined.")
        } catch {
            throw MCPError.internalError("Cookle could not complete the operation. Check before retrying.")
        }
    }
}

private extension CookleLocalMCPAccess {
    static func requestApproval(_ prompt: Prompt) -> Decision {
        NSApp.activate()
        let alert = NSAlert()
        switch prompt {
        case .client(let client):
            let warning = String(localized: clientWarning)
            let team = String(localized: "Team ID")
            alert.messageText = String(localized: "Allow this MCP client?")
            alert.informativeText = "\(client.identifier)\n\(team)  \(client.team)\n\n\(warning)"
            alert.addButton(withTitle: String(localized: "Don’t Allow"))
            alert.addButton(withTitle: String(localized: "Allow for 24 Hours"))
            alert.addButton(withTitle: String(localized: "Always Allow"))
            switch alert.runModal() {
            case .alertSecondButtonReturn:
                return .allowFor24Hours
            case .alertThirdButtonReturn:
                return .allow
            default:
                return .deny
            }
        }
    }
}

extension CookleLocalMCPAccess {
    func show(_ result: CookleMCPResultView.Result) throws {
        try Task.checkCancellation()
        guard let assembly else {
            throw CancellationError()
        }
        let content = CookleMCPResultView(result: result)
            .environment(CookleRouteNavigator.disabled)
            .modelContainer(assembly.modelContainer)
        let controller = NSHostingController(rootView: content)
        let window: NSWindow
        if let resultWindow {
            window = resultWindow
            window.contentViewController = controller
        } else {
            window = NSWindow(contentViewController: controller)
            window.isReleasedWhenClosed = false
            window.title = "MCP"
        }
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
        resultWindow = window
    }
}

#endif
