import SwiftUI
import SwiftData

// MARK: - Add Sheet

struct AddSheetView: View {

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var draft = ""
    @State private var errorMessage: String?
    @State private var isSaving = false

    private var parsedCapture: CaptureInputParser.ParsedCapture? {
        CaptureInputParser.parse(draft)
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                Text("Capture a link or thought")
                    .font(.title2.weight(.semibold))

                Text("Paste one URL, multiple URLs on separate lines, or write a note. Diamond will save it locally first, then enrich links on-device.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                TextField(
                    "https://example.com\nhttps://another-link.dev\nor write a note...",
                    text: $draft,
                    axis: .vertical
                )
                .textFieldStyle(.roundedBorder)
                .lineLimit(6...)
#if os(iOS)
                .textInputAutocapitalization(.sentences)
#endif

                if let parsedCapture {
                    Label(summary(for: parsedCapture), systemImage: icon(for: parsedCapture))
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(.thinMaterial, in: Capsule())
                }

                Spacer(minLength: 0)
            }
            .padding(20)
            .navigationTitle("Add to Diamond")
#if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
#endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: dismissSheet)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", systemImage: "arrow.down.circle.fill", action: saveCapture)
                        .disabled(parsedCapture == nil || isSaving)
                }
            }
            .alert(
                "Couldn't save capture",
                isPresented: Binding(
                    get: { errorMessage != nil },
                    set: { if !$0 { errorMessage = nil } }
                )
            ) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "Unknown error")
            }
        }
    }

    private func dismissSheet() {
        dismiss()
    }

    private func saveCapture() {
        guard let parsedCapture else { return }
        isSaving = true

        do {
            let cards = CaptureInputParser.makeCards(from: parsedCapture)
            for card in cards {
                modelContext.insert(card)
            }
            try modelContext.save()
            fireSuccessHaptics()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }

        isSaving = false
    }

    private func summary(for parsedCapture: CaptureInputParser.ParsedCapture) -> String {
        switch parsedCapture {
        case .singleURL:
            return "Detected a single link"
        case let .batchURLs(urls):
            return "Detected \(urls.count) links"
        case .note:
            return "Detected a note"
        }
    }

    private func icon(for parsedCapture: CaptureInputParser.ParsedCapture) -> String {
        switch parsedCapture {
        case .singleURL:
            return "link"
        case .batchURLs:
            return "square.stack.3d.up"
        case .note:
            return "note.text"
        }
    }

    private func fireSuccessHaptics() {
        #if os(iOS)
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
        #endif
    }
}
