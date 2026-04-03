import SwiftUI

// MARK: - Settings View

struct SettingsView: View {
    @AppStorage(LocalModelBackend.preferenceKey) private var selectedBackendRawValue = LocalModelBackend.storedPreference.rawValue

    private let modelCatalog = OnDeviceModelCatalog()

    private var selectedBackend: LocalModelBackend {
        LocalModelBackend(rawValue: selectedBackendRawValue) ?? .coreMLPreferred
    }

    private var resolvedBackend: OnDeviceModelCatalog.ResolvedBackend {
        modelCatalog.resolve(preferredBackend: selectedBackend)
    }

    var body: some View {
        NavigationStack {
            List {
                Section("On-Device Intelligence") {
                    Picker("Preferred Backend", selection: $selectedBackendRawValue) {
                        ForEach(LocalModelBackend.allCases, id: \.rawValue) { backend in
                            Text(backend.displayName).tag(backend.rawValue)
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Active Runtime")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Text(resolvedBackend.activeLabel)
                            .font(.body.weight(.medium))
                    }
                    .padding(.vertical, 4)

                    if let assetURL = resolvedBackend.assetURL {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Detected Model Asset")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Text(assetURL.path)
                                .font(.caption.monospaced())
                                .textSelection(.enabled)
                        }
                        .padding(.vertical, 4)
                    } else {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("No custom model asset found.")
                                .font(.subheadline.weight(.medium))
                            Text("Diamond is using Apple Natural Language today. Drop a converted `.mlmodelc`, `.mlpackage`, or `.mlmodel` into `Application Support/Diamond/Models` or bundle resources to activate a Core ML or Gemma runtime automatically.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section("Current Status") {
                    Label("Queued cards are scraped, tagged, summarized, and embedded locally.", systemImage: "checkmark.circle")
                    Label("Gemma 4 is model-ready, but needs a local converted asset and tokenizer/runtime loop to replace the Apple fallback.", systemImage: "cpu")
                }
            }
            .navigationTitle("Settings")
        }
    }
}
