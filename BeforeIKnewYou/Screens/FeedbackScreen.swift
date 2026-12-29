import MessageUI
import SwiftUI
import UIKit

/// Anything that opens the feedback screen. It carries its own sheet, so it works on any page.
struct FeedbackLink<Label: View>: View {
    @ViewBuilder var label: Label
    @State private var open = false

    var body: some View {
        Button { open = true } label: { label }
            .buttonStyle(.plain)
            .sheet(isPresented: $open) { FeedbackSheet() }
    }
}

/// Offered next to anything that failed.
struct TellUsLink: View {
    var color: Color = .ink

    var body: some View {
        FeedbackLink {
            Text("Tell us what happened").font(.body(16, heavy: true)).underline()
                .foregroundStyle(color)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(.rect)
        }
        .accessibilityIdentifier("Tell us what happened")
    }
}

/// One box to type in. It goes by email, and only when they send it.
struct FeedbackSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var message = ""
    @State private var mailing = false
    @State private var copied = false
    private let canMail = MFMailComposeViewController.canSendMail()

    private var empty: Bool { message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    private var note: String {
        AppInfo.feedbackBody(message, appVersion: "\(AppInfo.version) (\(AppInfo.build))",
                             iosVersion: UIDevice.current.systemVersion)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                HStack {
                    Color.clear.frame(width: 46, height: 46)
                    Heading(text: "Send feedback", size: 28, centered: true)
                    CircleButton(kind: .close, label: "Close", fill: Color(hex: 0xE4F4F1)) { dismiss() }
                }
                BodyText(text: "What should we fix or add?", size: 18, heavy: true, centered: true)
                TextEditor(text: $message)
                    .font(.body(18))
                    .scrollContentBackground(.hidden)
                    .padding(10)
                    .frame(height: 160)
                    .background(Color(hex: 0xE4F4F1), in: .rect(cornerRadius: 18))
                    .accessibilityLabel("What should we fix or add?")
                if canMail {
                    button("Send") { mailing = true }
                } else {
                    BodyText(text: "Mail isn’t set up on this iPhone. Copy your note and send it from any email app to:",
                             centered: true)
                    Text(AppInfo.feedbackEmail).font(.body(17, heavy: true)).textSelection(.enabled)
                    button(copied ? "Copied" : "Copy message") {
                        UIPasteboard.general.string = note
                        copied = true
                    }
                    LinkButton(title: "Copy address") { UIPasteboard.general.string = AppInfo.feedbackEmail }
                }
                BodyText(text: "Your app and iOS versions go with it. Your cards, answers and names don’t.",
                         size: 14, centered: true)
            }
            .padding(20)
        }
        .scrollBounceBehavior(.basedOnSize)
        .font(.body())
        .foregroundStyle(Color.ink)
        .presentationBackground(.white)
        .presentationCornerRadius(32)
        .onChange(of: message) { copied = false }
        .sheet(isPresented: $mailing) {
            MailComposer(text: note) { sent in
                mailing = false
                if sent { dismiss() }
            }
            .ignoresSafeArea()
        }
    }

    private func button(_ title: String, action: @escaping () -> Void) -> some View {
        BigButton(title: title, height: 56, action: action)
            .disabled(empty)
            .opacity(empty ? 0.4 : 1)
    }
}

/// Apple's mail sheet with the note filled in.
private struct MailComposer: UIViewControllerRepresentable {
    let text: String
    let done: (_ sent: Bool) -> Void

    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let controller = MFMailComposeViewController()
        controller.setToRecipients([AppInfo.feedbackEmail])
        controller.setSubject(AppInfo.feedbackSubject)
        controller.setMessageBody(text, isHTML: false)
        controller.mailComposeDelegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: MFMailComposeViewController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(done: done) }

    final class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        let done: (Bool) -> Void
        init(done: @escaping (Bool) -> Void) { self.done = done }
        func mailComposeController(_ controller: MFMailComposeViewController,
                                   didFinishWith result: MFMailComposeResult, error: Error?) {
            done(result == .sent)
        }
    }
}
