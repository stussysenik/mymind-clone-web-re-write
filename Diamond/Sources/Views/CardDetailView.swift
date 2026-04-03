import SwiftUI
import SwiftData
#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

// MARK: - Card Detail View

struct CardDetailView: View {
    @Environment(\.modelContext) private var modelContext

    @Query(
        filter: #Predicate<Card> { card in
            card.deletedAt == nil && card.archivedAt == nil
        },
        sort: \Card.updatedAt,
        order: .reverse
    )
    private var activeCards: [Card]

    let card: Card

    @State private var draftTitle: String
    @State private var draftTagsText: String
    @State private var hasTrackedOpen = false

    init(card: Card) {
        self.card = card
        _draftTitle = State(initialValue: card.title ?? "")
        _draftTagsText = State(initialValue: card.tags.joined(separator: ", "))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                heroCard
                editorCard

                if let bodyText = detailBodyText {
                    detailSection(title: "Notes", systemImage: "text.alignleft") {
                        Text(bodyText)
                            .font(.body)
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                sourceCard
                statusCard

                if !relatedCards.isEmpty {
                    relatedCardSection
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 28)
        }
        .navigationTitle(navigationTitle)
        .detailNavigationChrome()
        .task {
            trackOpenIfNeeded()
        }
        .onDisappear {
            persistDraftsIfNeeded()
        }
    }

    private var navigationTitle: String {
        let trimmedDraft = draftTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmedDraft.isEmpty ? (card.title ?? card.platform.displayName) : trimmedDraft
    }

    private var detailBodyText: String? {
        if let content = card.content?.trimmingCharacters(in: .whitespacesAndNewlines), !content.isEmpty {
            return content
        }

        if let summary = card.metadata.summary?.trimmingCharacters(in: .whitespacesAndNewlines), !summary.isEmpty {
            return summary
        }

        return nil
    }

    private var parsedDraftTags: [String] {
        let rawTags = draftTagsText
            .components(separatedBy: CharacterSet(charactersIn: ",\n"))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        return TagSanitizer.normalizeList(rawTags)
    }

    private var hasDraftChanges: Bool {
        normalizedDraftTitle != card.title || parsedDraftTags != card.tags
    }

    private var normalizedDraftTitle: String? {
        let trimmed = draftTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private var relatedCards: [RelatedCardMatch] {
        RelatedCardsEngine.relatedCards(for: card, in: activeCards)
    }

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Label(card.platform.displayName, systemImage: card.platform.icon)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.white.opacity(0.18), in: Capsule())

                if card.processing {
                    Label(card.stage.rawValue.capitalized, systemImage: "sparkles")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.white.opacity(0.18), in: Capsule())
                }

                Spacer()

                Text(card.cardType.rawValue.capitalized)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.white.opacity(0.85))
            }

            VStack(alignment: .leading, spacing: 10) {
                Text(card.title ?? card.platform.displayName)
                    .font(.system(.title2, design: .rounded, weight: .bold))
                    .foregroundStyle(.white)

                if let summary = card.metadata.summary, !summary.isEmpty {
                    Text(summary)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.9))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            HStack(spacing: 12) {
                if let url = card.url {
                    Link(destination: url) {
                        Label("Open Source", systemImage: "arrow.up.right.square")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.white.opacity(0.18))
                    .foregroundStyle(.white)
                }

                Button {
                    queueReenrichment()
                } label: {
                    Label(card.processing ? "Analyzing" : "Re-Enrich", systemImage: "sparkles")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(.white.opacity(0.55))
                .foregroundStyle(.white)
                .disabled(card.processing || card.url == nil)
            }

            HStack(spacing: 18) {
                metricValue(title: "Opened", value: "\(card.accessCount)x")
                metricValue(title: "Updated", value: relativeDate(card.updatedAt))
                metricValue(title: "Saved", value: relativeDate(card.createdAt))
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [
                    card.platformColor.opacity(0.95),
                    card.platformColor.opacity(0.62),
                    Color.black.opacity(0.72)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.white.opacity(0.10), lineWidth: 1)
        }
    }

    private var editorCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Edit Card", systemImage: "slider.horizontal.3")
                    .font(.headline)
                Spacer()

                if hasDraftChanges {
                    Button("Save") {
                        persistDraftsIfNeeded()
                    }
                    .buttonStyle(.borderedProminent)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Title")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                TextField("Name this card", text: $draftTitle)
                    .textFieldStyle(.roundedBorder)
                    .accessibilityIdentifier("detail-title-field")
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Tags")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                TextField("swiftui, offline, retrieval", text: $draftTagsText, axis: .vertical)
                    .textFieldStyle(.roundedBorder)
                    .accessibilityIdentifier("detail-tags-field")

                if !parsedDraftTags.isEmpty {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 8)], alignment: .leading, spacing: 8) {
                        ForEach(parsedDraftTags, id: \.self) { tag in
                            let tagColor = TagColors.color(for: tag)

                            Text(tag)
                                .font(.caption.weight(.medium))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(tagColor.background.opacity(0.45), in: Capsule())
                                .foregroundStyle(tagColor.text)
                        }
                    }
                }
            }
        }
        .padding(18)
        .cardSectionBackground()
    }

    private var sourceCard: some View {
        detailSection(title: "Source", systemImage: "link") {
            VStack(alignment: .leading, spacing: 10) {
                if let url = card.url {
                    Text(url.absoluteString)
                        .font(.footnote.monospaced())
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                } else {
                    Text("This card was captured as a note.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                if !card.tags.isEmpty {
                    Text(card.tags.joined(separator: " · "))
                        .font(.subheadline)
                        .foregroundStyle(.primary)
                }
            }
        }
    }

    private var statusCard: some View {
        detailSection(title: "Intelligence", systemImage: "brain.head.profile") {
            VStack(alignment: .leading, spacing: 10) {
                LabeledContent("Backend", value: card.metadata.enrichmentSource ?? "Unknown")
                LabeledContent("Embedding", value: card.metadata.embeddingProvider ?? "Unavailable")
                LabeledContent("Stage", value: card.stage.rawValue.capitalized)

                if let summarySource = card.metadata.summarySource {
                    LabeledContent("Summary Source", value: summarySource)
                }

                if let error = card.metadata.enrichmentError {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .font(.subheadline)
        }
    }

    private var relatedCardSection: some View {
        detailSection(title: "Related Cards", systemImage: "point.3.connected.trianglepath.dotted") {
            VStack(spacing: 10) {
                ForEach(relatedCards) { match in
                    NavigationLink {
                        CardDetailView(card: match.card)
                    } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(alignment: .top) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(match.card.title ?? match.card.platform.displayName)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                        .multilineTextAlignment(.leading)

                                    Text(match.card.platform.displayName)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }

                                Spacer()

                                Text("\(Int((match.score * 100).rounded()))%")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }

                            if let summary = match.card.metadata.summary ?? match.card.content {
                                Text(TextUtils.truncate(summary, maxLength: 120))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.leading)
                            }
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func detailSection<Content: View>(
        title: String,
        systemImage: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(title, systemImage: systemImage)
                .font(.headline)

            content()
        }
        .padding(18)
        .cardSectionBackground()
    }

    private func metricValue(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.white.opacity(0.72))
            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
        }
    }

    private func relativeDate(_ date: Date) -> String {
        date.formatted(.relative(presentation: .named))
    }

    private func queueReenrichment() {
        guard card.url != nil else { return }

        card.processing = true
        card.stage = .queued
        card.metadata.enrichmentError = nil
        card.metadata.enrichmentFailedAt = nil
        card.updatedAt = .now
        try? modelContext.save()
    }

    private func trackOpenIfNeeded() {
        guard !hasTrackedOpen else { return }

        hasTrackedOpen = true
        card.accessCount += 1
        card.lastAccessedAt = .now
        card.updatedAt = .now
        try? modelContext.save()
    }

    private func persistDraftsIfNeeded() {
        guard hasDraftChanges else { return }

        card.title = normalizedDraftTitle
        card.tags = parsedDraftTags
        card.updatedAt = .now
        try? modelContext.save()
    }
}

private extension View {
    func cardSectionBackground() -> some View {
        background(detailSectionBackgroundColor, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(Color.black.opacity(0.06), lineWidth: 1)
            }
    }

    @ViewBuilder
    func detailNavigationChrome() -> some View {
        #if os(iOS)
        navigationBarTitleDisplayMode(.inline)
        #else
        self
        #endif
    }

    var detailSectionBackgroundColor: Color {
        #if os(iOS)
        Color(uiColor: .secondarySystemBackground)
        #elseif os(macOS)
        Color(nsColor: .windowBackgroundColor)
        #else
        Color.secondary.opacity(0.08)
        #endif
    }
}
