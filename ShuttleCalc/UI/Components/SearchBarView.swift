//
//  SearchBarView.swift
//  ShuttleCalc
//
//  TUTORIAL: SwiftUI Custom Components
//  ===================================
//  This file demonstrates how to create reusable, customizable components.
//
//  Key concepts covered:
//  - @Binding for two-way data flow
//  - @FocusState for keyboard focus
//  - Custom view modifiers
//  - Animation and transitions
//

import SwiftUI

// MARK: - SearchBarView

/// A customizable search bar component.
///
/// TUTORIAL: Component Design
/// -------------------------
/// Good components are:
/// 1. Reusable - work in different contexts
/// 2. Customizable - accept parameters for behavior
/// 3. Self-contained - handle their own state when possible
/// 4. Composable - can be combined with other views
///
struct SearchBarView: View {
    // MARK: - Properties

    /// The search text (two-way binding).
    ///
    /// TUTORIAL: @Binding
    /// -----------------
    /// `@Binding` creates a two-way connection to parent's state.
    /// - Parent owns the state (e.g., @State var text = "")
    /// - Child receives binding ($text)
    /// - Changes in child update parent's state
    ///
    /// Use @Binding when:
    /// - Child needs to read AND write parent's state
    /// - State is owned by parent, not child
    ///
    @Binding var text: String

    /// Whether the search bar is active/focused.
    @Binding var isEditing: Bool

    /// Placeholder text shown when empty.
    let placeholder: String

    /// Called when text changes.
    ///
    /// TUTORIAL: Callback Closures
    /// --------------------------
    /// Closures let parent handle events without tight coupling.
    /// Child doesn't know what parent does - just calls the closure.
    ///
    let onTextChanged: (String) -> Void

    /// Called when clear button is tapped.
    let onClear: () -> Void

    // MARK: - Focus State

    /// Controls keyboard focus.
    ///
    /// TUTORIAL: @FocusState
    /// --------------------
    /// @FocusState tracks which view has keyboard focus.
    /// - Set to `true` to show keyboard
    /// - Set to `false` to dismiss keyboard
    /// - Use with `.focused($isFocused)` modifier
    ///
    /// Must be private - only this view controls its focus.
    ///
    @FocusState private var isFocused: Bool

    // MARK: - Body

    var body: some View {
        HStack(spacing: 12) {
            // Search icon
            Image(systemName: "magnifyingglass")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(.secondary)

            // Text field
            // TUTORIAL: TextField
            // ------------------
            // TextField is SwiftUI's text input component.
            // First parameter is placeholder, second is text binding.
            //
            TextField(placeholder, text: $text)
                .textInputAutocapitalization(.never) // No auto-caps
                .autocorrectionDisabled() // No autocorrect
                .focused($isFocused) // Connect to FocusState
                .onChange(of: text) { _, newValue in
                    // TUTORIAL: onChange Modifier
                    // --------------------------
                    // Runs closure when value changes.
                    // Parameters: (oldValue, newValue)
                    // Use _ to ignore values you don't need.
                    //
                    onTextChanged(newValue)
                }

            // Clear button (only shown when there's text)
            if !text.isEmpty {
                Button {
                    onClear()
                    isFocused = false // Dismiss keyboard
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 18))
                        .foregroundStyle(.secondary)
                }
                // TUTORIAL: Transitions
                // --------------------
                // .transition() defines how view appears/disappears.
                // .scale - grows/shrinks
                // .opacity - fades in/out
                // .combined(with:) - combines multiple transitions
                //
                .transition(.scale.combined(with: .opacity))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background {
            // TUTORIAL: Liquid Glass Effect
            // Consistent style with other components
            ZStack {
                Capsule()
                    .fill(.ultraThinMaterial)

                // Glass border effect
                Capsule()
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

                // Active state focus ring
                if isEditing {
                    Capsule()
                        .stroke(Color.accentColor.opacity(0.5), lineWidth: 2)
                }
            }
            .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: 5)
        }
        // TUTORIAL: Animation Modifier
        // ---------------------------
        // `.animation(_:value:)` animates changes when value changes.
        // Only animates properties that actually changed.
        //
        .animation(.easeInOut(duration: 0.2), value: text.isEmpty)
        .animation(.easeInOut(duration: 0.2), value: isEditing)
        // Sync focus state with isEditing binding
        .onChange(of: isFocused) { _, newValue in
            isEditing = newValue
        }
        // Make entire area tappable to focus
        .onTapGesture {
            isFocused = true
        }
    }
}

// MARK: - Preview

#Preview("Search Bar States") {
    VStack(spacing: 20) {
        // Empty state
        SearchBarView(
            text: .constant(""),
            isEditing: .constant(false),
            placeholder: "Enter calculation, timezone, or currency...",
            onTextChanged: { _ in },
            onClear: {},
        )

        // With text
        SearchBarView(
            text: .constant("100 + 50"),
            isEditing: .constant(true),
            placeholder: "Enter calculation...",
            onTextChanged: { _ in },
            onClear: {},
        )
    }
    .padding()
    .background(Color(.systemGroupedBackground))
}

// MARK: - Binding Tutorial (Extended)

/*
 TUTORIAL: Understanding @Binding
 ================================

 @Binding creates a two-way connection between views.

 WITHOUT Binding (one-way):
 ```
 Parent                     Child
 ┌─────────────┐           ┌─────────────┐
 │ @State      │──────────▶│ let text    │
 │ var text    │  (copy)   │             │
 └─────────────┘           └─────────────┘

 Child gets a COPY. Changes don't affect parent.
 ```

 WITH Binding (two-way):
 ```
 Parent                     Child
 ┌─────────────┐           ┌─────────────┐
 │ @State      │◀─────────▶│ @Binding    │
 │ var text    │ (shared)  │ var text    │
 └─────────────┘           └─────────────┘

 Child gets a REFERENCE. Changes update parent.
 ```

 Creating Bindings:
 - From @State: Use $ prefix → $text
 - From @Binding: Already a binding, pass directly
 - Constant (testing): .constant("value")

 Example:
 ```swift
 struct Parent: View {
     @State private var text = ""

     var body: some View {
         // Pass binding with $
         Child(text: $text)
     }
 }

 struct Child: View {
     @Binding var text: String

     var body: some View {
         TextField("Enter", text: $text)
         // Changes here update Parent's text!
     }
 }
 ```
 */
