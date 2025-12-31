//
//  ShuttleResultView.swift
//  ShuttleCalc
//
//  TUTORIAL: View Composition
//  ==========================
//  This file demonstrates how to compose multiple views into one.
//
//  Key concepts covered:
//  - Composing child views
//  - Private helper views
//  - Clean separation of concerns
//

import SwiftUI

// MARK: - ShuttleResultView

/// Container view that shows input and result in a "shuttle" layout.
///
/// TUTORIAL: Composition Over Complexity
/// ------------------------------------
/// Instead of one huge view, we compose smaller views:
/// - InputCardView: Shows user input
/// - ArrowIndicator: Visual connector
/// - ResultCardView: Shows result
///
/// Benefits:
/// 1. Each component is simple and focused
/// 2. Components can be reused elsewhere
/// 3. Easier to test individual pieces
/// 4. Easier to modify one part without affecting others
///
struct ShuttleResultView: View {
    // MARK: - Properties

    /// The original user input to display.
    let input: String

    /// The calculation result state.
    let result: ResultViewState

    /// Called when user wants to copy the result.
    let onCopy: () -> Void

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            // Input card (top)
            InputCardView(
                text: input,
                sourceLabel: result.sourceLabel,
                kind: result.kind,
            )

            // Arrow indicator (middle)
            ArrowIndicator()
                .padding(.vertical, 8)

            // Result card (bottom)
            ResultCardView(
                state: result,
                onCopy: onCopy,
            )
        }
        .padding(.horizontal, 16)
    }
}

// MARK: - ArrowIndicator

/// A simple arrow indicator between input and result.
///
/// TUTORIAL: Private Helper Views
/// -----------------------------
/// `private struct` creates a view only usable in this file.
/// Use for small helper views that don't need to be reused elsewhere.
///
/// Naming convention: Keep it descriptive but concise.
///
private struct ArrowIndicator: View {
    var body: some View {
        VStack(spacing: 2) {
            // Vertical line
            Rectangle()
                .fill(.secondary.opacity(0.3))
                .frame(width: 2, height: 12)

            // Arrow icon
            Image(systemName: "arrow.down")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Preview

#Preview("Shuttle Result View") {
    ScrollView {
        VStack(spacing: 24) {
            // Timezone conversion
            ShuttleResultView(
                input: "now to UTC",
                result: ResultViewState(
                    kind: .timezone,
                    title: "06:02",
                    subtitle: "CST → UTC",
                    sourceLabel: "2:02 PM",
                    targetLabel: "GMT",
                    confidence: 1.0,
                    isLoading: false,
                    isFromCache: false,
                    copyPayload: "06:02",
                ),
                onCopy: {},
            )

            // Math calculation
            ShuttleResultView(
                input: "(1+2)*3",
                result: ResultViewState(
                    kind: .math,
                    title: "9",
                    subtitle: nil,
                    sourceLabel: nil,
                    targetLabel: nil,
                    confidence: 1.0,
                    isLoading: false,
                    isFromCache: false,
                    copyPayload: "9",
                ),
                onCopy: {},
            )

            // Currency exchange
            ShuttleResultView(
                input: "$100 to CNY",
                result: ResultViewState(
                    kind: .currency,
                    title: "¥726.50",
                    subtitle: "1 USD = 7.2650 CNY",
                    sourceLabel: "USD",
                    targetLabel: "CNY",
                    confidence: 1.0,
                    isLoading: false,
                    isFromCache: true,
                    copyPayload: "726.50",
                ),
                onCopy: {},
            )
        }
        .padding(.vertical)
    }
    .background(Color(.systemGroupedBackground))
}

// MARK: - Composition Tutorial

/*
 TUTORIAL: View Composition Patterns
 ==================================

 SwiftUI encourages composing small views into larger ones.

 Pattern 1: Container + Content
 -----------------------------
 ```swift
 struct Card<Content: View>: View {
     let content: Content

     var body: some View {
         content
             .padding()
             .background(RoundedRectangle(...))
     }
 }

 // Usage:
 Card {
     Text("Hello")
 }
 ```

 Pattern 2: Specialized Components
 --------------------------------
 Create specific components for your domain:
 - InputCardView for showing input
 - ResultCardView for showing results
 - SearchBarView for search input

 Pattern 3: Private Helpers
 -------------------------
 Use `private struct` for small, file-local views:
 ```swift
 private struct Divider: View { ... }
 private struct Badge: View { ... }
 ```

 Pattern 4: View Extraction
 -------------------------
 Extract complex parts into computed properties:
 ```swift
 var body: some View {
     VStack {
         headerSection
         contentSection
         footerSection
     }
 }

 private var headerSection: some View { ... }
 private var contentSection: some View { ... }
 private var footerSection: some View { ... }
 ```

 Benefits of Composition:
 -----------------------
 1. Readability - smaller pieces are easier to understand
 2. Reusability - components can be used in multiple places
 3. Testability - can preview/test individual components
 4. Maintainability - changes are localized
 5. Performance - SwiftUI can optimize smaller views
 */
