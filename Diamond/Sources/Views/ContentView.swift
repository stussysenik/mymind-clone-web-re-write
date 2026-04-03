/// ContentView.swift
///
/// Root view with tab navigation. The tab bar uses SF Symbols and provides
/// access to: Home (masonry grid), Spaces, Serendipity, Graph, and Settings.
/// A floating action button overlays all tabs for quick card capture.
///
/// TEACHES: SwiftUI TabView with custom styling, overlay views, and
///          @Environment for ModelContext access.

import SwiftUI
import SwiftData

// MARK: - Root Tab Navigation — the app's primary navigation structure

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext

    @Query(
        filter: #Predicate<Card> { card in
            card.processing == true
        },
        sort: \Card.createdAt,
        order: .reverse
    )
    private var processingCards: [Card]

    @State private var selectedTab: Tab = .home
    @State private var showAddSheet = false
    @State private var enrichmentCoordinator = EnrichmentCoordinator()

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selectedTab) {
                // MARK: - Tab Pages — each tab is a separate view hierarchy
                ForEach(Tab.allCases) { tab in
                    tab.view
                        .tabItem {
                            Label(tab.title, systemImage: tab.icon)
                        }
                        .tag(tab)
                }
            }

            // MARK: - Floating Action Button — always visible for quick capture
            // WHY-NOT-JUST use a toolbar button?
            // The FAB is a conscious design choice matching the source app.
            // It's always visible regardless of scroll position, providing a
            // constant affordance for the most important action: saving content.
            Button("Add Card", systemImage: "plus", action: presentAddSheet)
                .labelStyle(.iconOnly)
                .font(.title2.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 56, height: 56)
                .background(Color.accentOrange)
                .clipShape(Circle())
                .shadow(color: .black.opacity(0.15), radius: 8, y: 4)
                .accessibilityLabel("Add Card")
                .accessibilityHint("Capture a URL or note into Diamond")
            .padding(.bottom, 60) // Clear the tab bar
            .sheet(isPresented: $showAddSheet) {
                #if os(iOS)
                AddSheetView()
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
                #else
                AddSheetView()
                    .frame(minWidth: 480, minHeight: 360)
                #endif
            }
        }
        .task {
            try? DevelopmentSeedService.installIfNeeded(modelContext: modelContext)
        }
        .task(id: processingFingerprint) {
            await enrichmentCoordinator.processQueuedCards(processingCards, modelContext: modelContext)
        }
    }

    private func presentAddSheet() {
        #if os(iOS)
        let impact = UIImpactFeedbackGenerator(style: .medium)
        impact.impactOccurred()
        #endif
        showAddSheet = true
    }

    private var processingFingerprint: String {
        processingCards
            .map { "\($0.id.uuidString):\($0.enrichmentStage):\($0.updatedAt.timeIntervalSinceReferenceDate)" }
            .joined(separator: "|")
    }
}

// MARK: - Tab Enum — defines all navigation tabs with icons and views

enum Tab: String, CaseIterable, Identifiable {
    case home, spaces, serendipity, graph, settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: "Home"
        case .spaces: "Spaces"
        case .serendipity: "Discover"
        case .graph: "Graph"
        case .settings: "Settings"
        }
    }

    var icon: String {
        switch self {
        case .home: "square.grid.2x2"
        case .spaces: "folder"
        case .serendipity: "sparkles"
        case .graph: "point.3.connected.trianglepath.dotted"
        case .settings: "gearshape"
        }
    }

    @MainActor @ViewBuilder
    var view: some View {
        switch self {
        case .home:
            HomeView()
        case .spaces:
            PlaceholderView(title: "Spaces", icon: icon)
        case .serendipity:
            PlaceholderView(title: "Discover", icon: icon)
        case .graph:
            PlaceholderView(title: "Graph", icon: icon)
        case .settings:
            SettingsView()
        }
    }
}

// MARK: - Placeholder View — temporary stand-in for unbuilt tabs

struct PlaceholderView: View {
    let title: String
    let icon: String

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Image(systemName: icon)
                    .font(.system(size: 48))
                    .foregroundStyle(.secondary)
                Text(title)
                    .font(.title2)
            }
            .navigationTitle(title)
        }
    }
}
