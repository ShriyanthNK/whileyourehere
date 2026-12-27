import MessageUI
import SwiftUI

/// Apple's message sheet with the words filled in. The person picks who it goes to.
struct MessageComposer: UIViewControllerRepresentable {
    let text: String
    let done: (_ sent: Bool) -> Void

    static var canSend: Bool { MFMessageComposeViewController.canSendText() }

    func makeUIViewController(context: Context) -> MFMessageComposeViewController {
        let controller = MFMessageComposeViewController()
        controller.body = text
        controller.messageComposeDelegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: MFMessageComposeViewController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(done: done) }

    final class Coordinator: NSObject, MFMessageComposeViewControllerDelegate {
        let done: (Bool) -> Void
        init(done: @escaping (Bool) -> Void) { self.done = done }
        func messageComposeViewController(_ controller: MFMessageComposeViewController,
                                          didFinishWith result: MessageComposeResult) {
            done(result == .sent)
        }
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    var finished: () -> Void = {}
    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
        controller.completionWithItemsHandler = { _, completed, _, _ in if completed { finished() } }
        return controller
    }
    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

/// Opens Messages if the device can text, the share sheet if it can't.
struct TextingSheet: ViewModifier {
    @Binding var message: String?
    var sent: () -> Void = {}

    func body(content: Content) -> some View {
        content.sheet(isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
            if let text = message {
                if MessageComposer.canSend {
                    MessageComposer(text: text) { wasSent in
                        message = nil
                        if wasSent { sent() }
                    }
                    .ignoresSafeArea()
                } else {
                    ShareSheet(items: [text]) {
                        message = nil
                        sent()
                    }.presentationDetents([.medium, .large])
                }
            }
        }
    }
}

extension View {
    func texting(_ message: Binding<String?>, sent: @escaping () -> Void = {}) -> some View {
        modifier(TextingSheet(message: message, sent: sent))
    }
}
