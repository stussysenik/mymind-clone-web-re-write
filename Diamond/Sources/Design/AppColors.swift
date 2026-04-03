/// AppColors.swift
///
/// App-wide color definitions. The accent orange matches the source web app's
/// `--accent-primary: #FF6B4A`. Surface colors follow Apple HIG with
/// semantic system colors for automatic dark mode support.
///
/// TEACHES: Why semantic colors (Color.primary, Color(.systemBackground))
///          are preferred over hardcoded hex values for adaptable UI.

import SwiftUI

// MARK: - App Color Palette

extension Color {
    /// The app's primary accent color — riso orange/red from the source design.
    /// Used for: FAB button, active states, primary CTAs.
    /// Ported from: `--accent-primary: #FF6B4A` in source index.css
    static let accentOrange = Color(hex: 0xFF6B4A)

    /// Hover/pressed state of accent — slightly darker.
    /// Ported from: `--accent-hover: #E35332`
    static let accentOrangePressed = Color(hex: 0xE35332)
}
