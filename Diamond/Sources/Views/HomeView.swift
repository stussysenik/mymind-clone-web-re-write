/// HomeView.swift
///
/// The main view displaying the cognitive masonry grid of saved cards.
/// Cards are sorted by cognitive salience (not chronological) and clustered
/// by semantic similarity for gestalt proximity.
///
/// TEACHES: SwiftUI @Query with sort descriptors, NavigationStack,
///          and how to bridge SwiftData observation to a Metal rendering layer.
///
/// REFERENCES:
/// - Ebbinghaus forgetting curve (salience recency decay)
/// - Gestalt law of proximity (semantic clustering)
/// - Miller's law (7 plus/minus 2 items in working memory)

import SwiftUI
import SwiftData

// MARK: - Home View — the cognitive masonry grid

struct HomeView: View {

    // MARK: - SwiftData Query — fetches non-deleted, non-archived cards
    // WHY-NOT-JUST sort by createdAt descending?
    // Chronological sort treats all cards as equally important.
    // The human brain doesn't work that way — frequently accessed and
    // recently relevant cards are more cognitively salient. We sort by
    // createdAt here as a baseline, then re-rank by CognitiveSalienceEngine
    // before passing to the layout engine. SwiftData @Query gives us the
    // raw data; salience scoring transforms it into a brain-like order.
    @Query(
        filter: #Predicate<Card> { card in
            card.deletedAt == nil && card.archivedAt == nil
        },
        sort: \Card.createdAt,
        order: .reverse
    )
    private var cards: [Card]

    @State private var searchText = ""
    @State private var viewModel = HomeViewModel()

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                ScrollView {
                    if cards.isEmpty {
                        VStack(spacing: 20) {
                            Image(systemName: "brain.head.profile")
                                .font(.system(size: 64))
                                .foregroundStyle(.secondary)
                            Text("Your diamond is uncut")
                                .font(.title3)
                            Text("Tap Add Card to save your first link or note.")
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .padding(.top, 100)
                        .frame(maxWidth: .infinity)
                    } else if viewModel.entries.isEmpty {
                        VStack(spacing: 16) {
                            if searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                ProgressView()
                                Text("Rebuilding your cognitive grid…")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            } else {
                                Image(systemName: "magnifyingglass")
                                    .font(.system(size: 42))
                                    .foregroundStyle(.secondary)
                                Text("No cards match \"\(searchText)\"")
                                    .font(.headline)
                                Text("Try a title, tag, platform, or broader keyword.")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                            }
                        }
                        .padding(.top, 100)
                        .frame(maxWidth: .infinity)
                    } else {
                        MasonryGridView(entries: viewModel.entries, totalHeight: viewModel.totalHeight)
                            .padding(.bottom, 120)
                    }
                }
                .task(id: refreshToken(for: proxy.size.width)) {
                    await viewModel.refresh(
                        cards: cards,
                        availableWidth: proxy.size.width,
                        searchText: searchText
                    )
                }
            }
            .navigationTitle("Diamond")
            .searchable(text: $searchText, prompt: "Search your diamond...")
            .onSubmit(of: .search) {
                viewModel.commitSearch(searchText)
            }
        }
    }

    private func refreshToken(for width: CGFloat) -> String {
        let cardFingerprint = cards
            .map { "\($0.id.uuidString):\($0.updatedAt.timeIntervalSinceReferenceDate):\($0.accessCount)" }
            .joined(separator: "|")

        return "\(Int(width.rounded()))::\(searchText)::\(cardFingerprint)"
    }
}
