/// Space.swift
///
/// Smart collections that filter cards by tag queries.
/// A Space is a saved search — not a folder. Cards can appear in
/// multiple Spaces simultaneously based on their tags.
///
/// TEACHES: SwiftData @Model with simple relationships,
///          and why saved searches beat folders for knowledge management.

import Foundation
import SwiftData

// MARK: - Space Model — saved search / smart collection

@Model
final class Space {
    var id: UUID
    var name: String
    var query: String?   // Tag-based filter query (normalized, lowercase)
    var isSmart: Bool    // Smart spaces auto-populate from tag matching
    var createdAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        query: String? = nil,
        isSmart: Bool = false,
        createdAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.query = query
        self.isSmart = isSmart
        self.createdAt = createdAt
    }
}
