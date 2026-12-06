import SwiftUI

struct ShareLinkSheet: View {
    @Binding var text: String
    var onOpen: (URL) -> Void
    var onCancel: () -> Void

    @State private var errorMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Open Grok Share Link")
                .font(.headline)

            Text("Paste a Grok conversation share URL, then Open.")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            TextField("https://grok.com/share/…", text: $text)
                .textFieldStyle(.roundedBorder)
                .onSubmit(submit)

            if let errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            HStack {
                Spacer()
                Button("Cancel", action: onCancel)
                    .keyboardShortcut(.cancelAction)
                Button("Open", action: submit)
                    .keyboardShortcut(.defaultAction)
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(20)
        .frame(width: 460)
    }

    private func submit() {
        guard let url = GrokShareURL.parse(text) else {
            errorMessage = "Enter a valid Grok share link (grok.com/share/…, grok.x.ai/share/…, or share.x.ai/…)."
            return
        }
        errorMessage = nil
        onOpen(url)
    }
}
