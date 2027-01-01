import SwiftUI
#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

#if os(iOS)
typealias ShareViewControllerBase = UIViewController
#elseif os(macOS)
typealias ShareViewControllerBase = NSViewController
#endif

@MainActor
final class ShareViewController: ShareViewControllerBase {
    #if os(macOS)
    private static let preferredWidth: CGFloat = 540
    private static let preferredHeight: CGFloat = 640
    #endif

    #if os(macOS)
    override func loadView() {
        view = NSView(frame: .init(x: 0, y: 0, width: Self.preferredWidth, height: Self.preferredHeight))
        preferredContentSize = .init(width: Self.preferredWidth, height: Self.preferredHeight)
    }
    #endif

    override func viewDidLoad() {
        super.viewDidLoad()
        let items = extensionContext?.inputItems as? [NSExtensionItem] ?? []
        let item = items.count == 1 ? items.first : nil
        let attachments = item?.attachments ?? []
        let provider = attachments.count == 1 ? attachments.first : nil
        let attributedText = attachments.isEmpty ? item?.attributedContentText?.string : nil
        let root = ShareRecipeView(
            provider: provider,
            attributedText: attributedText,
            cancel: { [weak self] in
                self?.extensionContext?.cancelRequest(withError: CocoaError(.userCancelled))
            },
            complete: { [weak self] in
                self?.extensionContext?.completeRequest(returningItems: nil)
            }
        )
        #if os(iOS)
        let host = UIHostingController(rootView: root)
        #elseif os(macOS)
        let host = NSHostingController(rootView: root)
        #endif
        addChild(host)
        host.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(host.view)
        NSLayoutConstraint.activate([
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            host.view.topAnchor.constraint(equalTo: view.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        #if os(iOS)
        host.didMove(toParent: self)
        #endif
    }
}
