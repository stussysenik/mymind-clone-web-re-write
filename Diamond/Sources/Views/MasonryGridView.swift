import SwiftUI

// MARK: - Masonry Grid View

struct MasonryGridView: View {
    let entries: [HomeViewModel.Entry]
    let totalHeight: CGFloat

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(entries) { entry in
                NavigationLink {
                    CardDetailView(card: entry.card)
                } label: {
                    CardTileView(card: entry.card, layout: entry.layout)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("card-\(entry.card.id.uuidString)")
                    .frame(
                        width: entry.layout.frame.width,
                        height: entry.layout.frame.height,
                        alignment: .topLeading
                    )
                    .offset(x: entry.layout.frame.minX, y: entry.layout.frame.minY)
            }
        }
        .frame(maxWidth: .infinity, minHeight: totalHeight, maxHeight: totalHeight, alignment: .topLeading)
    }
}
