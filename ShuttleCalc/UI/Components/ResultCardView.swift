//
//  ResultCardView.swift
//  ShuttleCalc
//
//  TUTORIAL: SwiftUI View Components
//  ==================================
//  This file demonstrates how to create a reusable SwiftUI view component.
//  Key concepts covered:
//  - View composition and layout with VStack/HStack
//  - Conditional rendering with `if let` and `if` statements
//  - State management with @State for local UI state
//  - Animation and transitions
//  - Material backgrounds and modern iOS styling
//

import SwiftUI

// MARK: - ResultCardView

/// A card view that displays calculation results with copy functionality.
///
/// TUTORIAL: View Protocol
/// -----------------------
/// In SwiftUI, every view must conform to the `View` protocol.
/// The protocol requires a `body` property that returns `some View`.
/// `some View` is an "opaque return type" - it tells Swift that we're
/// returning a specific type that conforms to View, but we don't need
/// to specify exactly what type.
///
struct ResultCardView: View {
    // MARK: - Properties

    /// The state object containing all display data.
    /// TUTORIAL: This is a "let" property because we receive it from parent
    /// and don't modify it. SwiftUI will re-render when parent passes new state.
    let state: ResultViewState

    /// Callback closure that gets called when user taps the copy button.
    /// TUTORIAL: Closures as properties enable parent-child communication.
    /// The parent provides the implementation, child just calls it.
    let onCopy: () -> Void

    // MARK: - Local State

    /// Controls whether to show "Copied!" feedback.
    /// TUTORIAL: @State Property Wrapper
    /// ---------------------------------
    /// @State is used for simple value types that are owned by this view.
    /// When @State changes, SwiftUI automatically re-renders the view.
    /// Use `private` because state should only be modified by this view.
    @State private var showCopiedFeedback = false

    // MARK: - Body

    /// The view's content and layout.
    /// TUTORIAL: ViewBuilder
    /// --------------------
    /// `body` uses @ViewBuilder, allowing you to write multiple views
    /// that get combined into a single view hierarchy.
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // TUTORIAL: Header Section
            // Using HStack for horizontal layout
            headerSection

            // TUTORIAL: Main Result
            // Large, prominent text for the calculation result
            mainResultSection

            // TUTORIAL: Subtitle (Optional)
            // Additional context about the result
            subtitleSection

            // TUTORIAL: Target Label (Optional)
            // Shows target currency/timezone badge
            targetLabelSection
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            // TUTORIAL: Liquid Glass Effect
            // ----------------------------
            // To achieve a "liquid glass" look:
            // 1. Use .ultraThinMaterial for maximum transparency/blur
            // 2. Add a gradient stroke to simulate edge lighting/reflection
            // 3. Add a soft shadow for depth and separation
            //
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

    // MARK: - View Components

    /// Header section with loading state and copy button.
    /// TUTORIAL: Computed Properties for View Extraction
    /// ------------------------------------------------
    /// Breaking complex views into computed properties improves:
    /// 1. Readability - each section is clearly named
    /// 2. Maintainability - easier to find and modify specific parts
    /// 3. Compilation - smaller body = faster Swift compilation
    @ViewBuilder
    private var headerSection: some View {
        HStack {
            // Loading or cache indicator with update time
            if state.isLoading {
                ProgressView()
                    .scaleEffect(0.8)
                Text("Calculating...")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else if state.isFromCache {
                Image(systemName: "clock.arrow.circlepath")
                    .font(.caption)
                if let lastUpdated = state.lastUpdated {
                    Text("Updated \(formatRelativeTime(lastUpdated))")
                        .font(.caption)
                } else {
                    Text("Cached")
                        .font(.caption)
                }
            } else if let lastUpdated = state.lastUpdated {
                // Show update time even for non-cached (fresh) data
                Text("Updated \(formatRelativeTime(lastUpdated))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            // Copy button
            // TUTORIAL: Conditional View Rendering
            // Only show copy button when not loading and has content to copy
            if !state.isLoading, state.copyPayload != nil {
                copyButton
            }
        }
        .foregroundStyle(.secondary)
    }

    /// Format a date as relative time (e.g., "3 hours ago", "just now")
    private func formatRelativeTime(_ date: Date) -> String {
        let now = Date()
        let interval = now.timeIntervalSince(date)

        if interval < 60 {
            return "just now"
        } else if interval < 3600 {
            let minutes = Int(interval / 60)
            return "\(minutes) min\(minutes == 1 ? "" : "s") ago"
        } else if interval < 86400 {
            let hours = Int(interval / 3600)
            return "\(hours) hour\(hours == 1 ? "" : "s") ago"
        } else {
            let days = Int(interval / 86400)
            return "\(days) day\(days == 1 ? "" : "s") ago"
        }
    }

    /// Copy button with animated feedback.
    /// TUTORIAL: Button with Custom Label
    /// ----------------------------------
    /// Button's label parameter accepts any View, enabling rich button designs.
    private var copyButton: some View {
        Button {
            // TUTORIAL: Action Closure
            // This code runs when button is tapped
            onCopy()

            // TUTORIAL: Animation
            // withAnimation wraps state changes to animate them
            withAnimation(.easeInOut(duration: 0.2)) {
                showCopiedFeedback = true
            }

            // TUTORIAL: Delayed Execution
            // Reset feedback after 1.5 seconds
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                withAnimation(.easeInOut(duration: 0.2)) {
                    showCopiedFeedback = false
                }
            }
        } label: {
            HStack(spacing: 4) {
                // TUTORIAL: SF Symbols
                // Apple provides thousands of free icons via SF Symbols
                Image(systemName: showCopiedFeedback ? "checkmark" : "doc.on.doc")
                    .font(.caption)
                if showCopiedFeedback {
                    Text("Copied")
                        .font(.caption)
                }
            }
            // TUTORIAL: Conditional Styling
            // Change color based on state
            .foregroundColor(showCopiedFeedback ? .green : .secondary)
        }
        .buttonStyle(.plain)
    }

    /// Main result text display.
    private var mainResultSection: some View {
        Text(state.title)
            // TUTORIAL: Custom Font
            // .system() allows specifying size, weight, and design
            // .rounded gives a friendly, modern appearance
            .font(.system(size: 32, weight: .bold, design: .rounded))
            .foregroundStyle(.primary)
            // TUTORIAL: Frame Modifier
            // maxWidth: .infinity makes it expand to fill available width
            .frame(maxWidth: .infinity, alignment: .leading)
            .lineLimit(2)
            // TUTORIAL: Minimum Scale Factor
            // Allows text to shrink (to 50%) if it doesn't fit
            .minimumScaleFactor(0.5)
            // TUTORIAL: Text Selection
            // Enables long-press to select and copy text
            .textSelection(.enabled)
    }

    /// Subtitle section for additional context.
    /// TUTORIAL: @ViewBuilder Attribute
    /// --------------------------------
    /// @ViewBuilder allows returning different view types from conditionals.
    /// Without it, `if let` wouldn't compile because branches return different types.
    @ViewBuilder
    private var subtitleSection: some View {
        if let subtitle = state.subtitle, !subtitle.isEmpty {
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
    }

    /// Target label badge (e.g., "CNY", "UTC").
    @ViewBuilder
    private var targetLabelSection: some View {
        if let targetLabel = state.targetLabel, !targetLabel.isEmpty {
            HStack {
                Spacer()
                Text(targetLabel)
                    .font(.subheadline.weight(.medium))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background {
                        Capsule()
                            // TUTORIAL: Color with Opacity
                            // Using accent color at 15% opacity for subtle background
                            .fill(Color.accentColor.opacity(0.15))
                    }
                    // TUTORIAL: foregroundColor vs foregroundStyle
                    // Use foregroundColor for explicit Color values
                    // Use foregroundStyle for semantic styles like .primary, .secondary
                    .foregroundColor(.accentColor)
            }
        }
    }
}

// MARK: - Preview

/// TUTORIAL: SwiftUI Previews
/// -------------------------
/// #Preview macro creates live previews in Xcode's canvas.
/// You can create multiple previews to test different states.
#Preview("Result Card States") {
    VStack(spacing: 16) {
        // Timezone result
        ResultCardView(
            state: ResultViewState(
                kind: .timezone,
                title: "06:02",
                subtitle: "CST → UTC",
                sourceLabel: nil,
                targetLabel: "GMT",
                confidence: 1.0,
                isLoading: false,
                isFromCache: false,
                copyPayload: "06:02",
            ),
            onCopy: {},
        )

        // Math result
        ResultCardView(
            state: ResultViewState(
                kind: .math,
                title: "9",
                subtitle: "(1+2)*3",
                sourceLabel: nil,
                targetLabel: nil,
                confidence: 1.0,
                isLoading: false,
                isFromCache: false,
                copyPayload: "9",
            ),
            onCopy: {},
        )

        // Currency result with cache indicator
        ResultCardView(
            state: ResultViewState(
                kind: .currency,
                title: "¥726.50",
                subtitle: "1 USD = 7.265 CNY",
                sourceLabel: nil,
                targetLabel: "CNY",
                confidence: 1.0,
                isLoading: false,
                isFromCache: true,
                copyPayload: "726.50",
            ),
            onCopy: {},
        )
    }
    .padding()
    .background(Color(.systemGroupedBackground))
}
