//
//  InputCardView.swift
//  ShuttleCalc
//
//  TUTORIAL: SwiftUI Layout and Styling
//  =====================================
//  This file demonstrates SwiftUI layout containers and styling.
//
//  Key concepts covered:
//  - VStack/HStack for layout
//  - Alignment and spacing
//  - Background modifiers
//  - SF Symbols integration
//

import SwiftUI

// MARK: - InputCardView

/// A card that displays the user's input with type indicator.
///
/// TUTORIAL: Simple Display Components
/// -----------------------------------
/// Not all components need state management.
/// "Display components" just render data they receive.
/// They're simple, predictable, and easy to test.
///
struct InputCardView: View {
    // MARK: - Properties

    /// The user's input text to display.
    let text: String

    /// Optional label for the source (e.g., "2:02 PM" for time).
    let sourceLabel: String?

    /// The type of result (determines icon and label).
    let kind: ResultKind

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // TUTORIAL: Type indicator row
            // Using HStack for horizontal layout
            typeIndicator

            // Main input text
            inputText

            // Source label badge (if present)
            sourceBadge
        }
        .padding(16)
        // TUTORIAL: Frame Modifier
        // -----------------------
        // maxWidth: .infinity makes view expand horizontally
        // alignment: .leading aligns content to the left
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            // TUTORIAL: Liquid Glass Effect
            // Keeping consistency with ResultCardView
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(.ultraThinMaterial)

                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                .white.opacity(0.5),
                                .white.opacity(0.2),
                                .white.opacity(0.05),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing,
                        ),
                        lineWidth: 1,
                    )
            }
            .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: 5)
        }
    }

    // MARK: - Subviews

    /// Type indicator with icon and label.
    private var typeIndicator: some View {
        HStack {
            // TUTORIAL: SF Symbols
            // -------------------
            // Image(systemName:) loads SF Symbol icons.
            // They automatically adapt to:
            // - Font size
            // - Font weight
            // - Color
            // - Dark/light mode
            //
            Image(systemName: kind.iconName)
                .font(.caption)

            Text(kind.displayName)
                .font(.caption.weight(.medium))
        }
        .foregroundStyle(.secondary)
    }

    /// The main input text display.
    private var inputText: some View {
        Text(text)
            .font(.title3.weight(.medium))
            .foregroundStyle(.primary)
            // TUTORIAL: Frame with Alignment
            // -----------------------------
            // Even with VStack alignment: .leading,
            // Text might not fill width. Frame ensures it does.
            .frame(maxWidth: .infinity, alignment: .leading)
            // TUTORIAL: Line Limit
            // -------------------
            // Limits text to N lines, truncating with "..." if longer.
            // Prevents very long input from breaking layout.
            .lineLimit(2)
    }

    /// Source label badge.
    ///
    /// TUTORIAL: @ViewBuilder
    /// ---------------------
    /// @ViewBuilder allows computed properties to return
    /// different view types based on conditions.
    /// Without it, `if let` wouldn't compile.
    ///
    @ViewBuilder
    private var sourceBadge: some View {
        if let sourceLabel, !sourceLabel.isEmpty {
            Text(sourceLabel)
                .font(.subheadline)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background {
                    // TUTORIAL: Capsule for Badges
                    // ---------------------------
                    // Capsule shape is perfect for tags/badges.
                    // .quaternary is a very light gray.
                    //
                    Capsule()
                        .fill(.quaternary)
                }
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Preview

#Preview("Input Card Examples") {
    VStack(spacing: 16) {
        // Timezone input
        InputCardView(
            text: "now to UTC",
            sourceLabel: "2:02 PM",
            kind: .timezone,
        )

        // Math input (no source label)
        InputCardView(
            text: "(1+2)*3",
            sourceLabel: nil,
            kind: .math,
        )

        // Currency input
        InputCardView(
            text: "$100 to CNY",
            sourceLabel: "USD",
            kind: .currency,
        )

        // Long input (tests truncation)
        InputCardView(
            text: "This is a very long input that should be truncated after two lines to prevent layout issues",
            sourceLabel: nil,
            kind: .unknown,
        )
    }
    .padding()
    .background(Color(.systemGroupedBackground))
}

// MARK: - Layout Tutorial

/*
 TUTORIAL: SwiftUI Layout System
 ==============================

 SwiftUI uses a 3-step layout process:

 1. PARENT PROPOSES SIZE
    Parent tells child "you have this much space"

 2. CHILD CHOOSES SIZE
    Child decides its own size (within constraints)

 3. PARENT POSITIONS CHILD
    Parent places child in its coordinate space

 Layout Containers:
 -----------------

 VStack - Vertical stack
 ┌─────────┐
 │  View1  │
 │  View2  │
 │  View3  │
 └─────────┘

 HStack - Horizontal stack
 ┌───────────────────┐
 │ View1 View2 View3 │
 └───────────────────┘

 ZStack - Overlapping stack
 ┌─────────┐
 │ View3   │  (View3 on top)
 │ View2   │  (View2 in middle)
 │ View1   │  (View1 at bottom)
 └─────────┘

 Alignment Options:
 -----------------
 VStack(alignment: .leading)   // Left-align
 VStack(alignment: .center)    // Center (default)
 VStack(alignment: .trailing)  // Right-align

 HStack(alignment: .top)       // Top-align
 HStack(alignment: .center)    // Center (default)
 HStack(alignment: .bottom)    // Bottom-align

 Spacing:
 --------
 VStack(spacing: 16)           // 16 points between items
 VStack(spacing: 0)            // No space
 VStack()                      // Default spacing (~8)

 Spacer:
 -------
 Spacer() pushes views apart:

 HStack {
     Text("Left")
     Spacer()      // Fills available space
     Text("Right")
 }
 // Result: "Left" on left, "Right" on right
 */
