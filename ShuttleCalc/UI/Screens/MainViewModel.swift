//
//  MainViewModel.swift
//  ShuttleCalc
//
//  TUTORIAL: SwiftUI State Management with @Observable
//  ===================================================
//  This file demonstrates modern SwiftUI state management patterns.
//
//  Key concepts covered:
//  - @Observable macro (iOS 17+)
//  - @MainActor for UI thread safety
//  - Debouncing with Task
//  - ViewModel pattern in SwiftUI
//

import Foundation
import Observation
import UIKit

// MARK: - MainViewModel

/// ViewModel for the main screen.
///
/// TUTORIAL: The ViewModel Pattern
/// -------------------------------
/// ViewModel separates business logic from UI code:
/// - View: Declares what to show (SwiftUI)
/// - ViewModel: Manages state and logic
/// - Model: Data structures (ResultViewState, etc.)
///
/// Benefits:
/// 1. Testable - test logic without UI
/// 2. Reusable - same ViewModel, different views
/// 3. Maintainable - clear separation of concerns
///
/// TUTORIAL: @Observable Macro
/// --------------------------
/// `@Observable` (iOS 17+) automatically tracks property changes.
/// When properties change, SwiftUI views using them re-render.
///
/// Before @Observable (iOS 16 and earlier):
/// ```swift
/// class ViewModel: ObservableObject {
///     @Published var inputText = ""
/// }
/// ```
///
/// With @Observable:
/// ```swift
/// @Observable
/// class ViewModel {
///     var inputText = ""  // Automatically tracked!
/// }
/// ```
///
/// TUTORIAL: @MainActor
/// -------------------
/// `@MainActor` ensures all code runs on the main thread.
/// Required for UI updates - UIKit/SwiftUI must update on main thread.
///
/// Without @MainActor, you'd need:
/// ```swift
/// await MainActor.run {
///     self.result = newResult
/// }
/// ```
///
@Observable
@MainActor
final class MainViewModel {
    // MARK: - Published State

    /// The text user is typing.
    /// TUTORIAL: This property is automatically tracked by @Observable.
    /// When it changes, any SwiftUI view reading it will re-render.
    var inputText: String = ""

    /// Whether the search bar is focused.
    var isEditing: Bool = false

    /// The current calculation result.
    var result: ResultViewState = .empty

    // MARK: - Computed Properties

    /// Whether to show the result card.
    ///
    /// TUTORIAL: Computed Properties in ViewModels
    /// ------------------------------------------
    /// Computed properties derive values from state.
    /// They're recalculated whenever dependencies change.
    /// Great for conditional UI logic.
    ///
    var showResult: Bool {
        !inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && result.kind != .unknown
    }

    // MARK: - Private Properties

    /// The parser that processes input.
    private let parser: InputParser

    /// Current parsing task (for cancellation).
    ///
    /// TUTORIAL: Task Management
    /// ------------------------
    /// Storing the Task allows us to cancel it later.
    /// Important for debouncing - cancel old task before starting new one.
    ///
    private var parseTask: Task<Void, Never>?

    // MARK: - Initialization

    /// Creates the ViewModel with a parser.
    ///
    /// TUTORIAL: Dependency Injection
    /// -----------------------------
    /// Receiving parser as parameter enables:
    /// - Testing with mock parsers
    /// - Different configurations
    /// - Loose coupling
    ///
    init(parser: InputParser) {
        self.parser = parser
    }

    // MARK: - Public Methods

    /// Called when input text changes.
    ///
    /// TUTORIAL: Debouncing
    /// -------------------
    /// Debouncing delays execution until input stops changing.
    /// Without it, we'd parse on every keystroke (wasteful).
    ///
    /// Flow:
    /// 1. User types 'h' → start 300ms timer
    /// 2. User types 'e' → cancel timer, start new 300ms timer
    /// 3. User types 'l' → cancel timer, start new 300ms timer
    /// 4. User stops → 300ms passes → parse "hel"
    ///
    /// - Parameter newValue: The new input text.
    ///
    func onInputChanged(_ newValue: String) {
        // Cancel any pending parse task
        parseTask?.cancel()

        let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)

        // Empty input - clear result immediately (no debounce)
        if trimmed.isEmpty {
            result = .empty
            return
        }

        // TUTORIAL: Creating Tasks
        // -----------------------
        // `Task { }` creates a new concurrent task.
        // `[weak self]` prevents retain cycles (memory leaks).
        //
        parseTask = Task { [weak self] in
            // TUTORIAL: Task.sleep for Debounce
            // --------------------------------
            // Sleep for 300ms (300_000_000 nanoseconds).
            // `try?` ignores cancellation errors.
            //
            try? await Task.sleep(nanoseconds: 300_000_000)

            // TUTORIAL: Cancellation Check
            // ---------------------------
            // After sleeping, check if task was cancelled.
            // Also check `self` still exists (weak reference).
            //
            guard let self, !Task.isCancelled else { return }

            // Parse the input
            let viewState = await parser.parse(newValue)

            // Check cancellation again after async work
            guard !Task.isCancelled else { return }

            // Update result (triggers UI update via @Observable)
            result = viewState
        }
    }

    /// Copies the result to clipboard.
    ///
    /// TUTORIAL: UIPasteboard
    /// ---------------------
    /// UIPasteboard.general is the system clipboard.
    /// Setting .string copies text that user can paste elsewhere.
    ///
    func copyResult() {
        guard let payload = result.copyPayload ?? (result.title.isEmpty ? nil : result.title) else {
            return
        }
        UIPasteboard.general.string = payload
    }

    /// Clears all input and results.
    func clear() {
        parseTask?.cancel()
        inputText = ""
        result = .empty
        isEditing = false
    }

    /// Called when search bar gains focus.
    func startEditing() {
        isEditing = true
    }

    /// Called when search bar loses focus.
    func endEditing() {
        isEditing = false
    }
}

// MARK: - State Management Patterns (Tutorial)

/*
 TUTORIAL: SwiftUI State Management Evolution
 ============================================

 iOS 13-16: ObservableObject + @Published
 ----------------------------------------
 class ViewModel: ObservableObject {
     @Published var text = ""  // Must mark each property
 }

 struct MyView: View {
     @StateObject var vm = ViewModel()  // For creation
     // or
     @ObservedObject var vm: ViewModel  // For injection
 }

 iOS 17+: @Observable
 --------------------
 @Observable
 class ViewModel {
     var text = ""  // Automatically tracked!
 }

 struct MyView: View {
     @State var vm = ViewModel()  // Simple @State works now
 }

 Key Differences:
 1. No need for @Published on each property
 2. More efficient - only re-renders views that read changed properties
 3. Works with @State (simpler than @StateObject)
 4. Requires iOS 17+

 TUTORIAL: When to Use What
 ==========================

 @State
 - Simple value types (String, Int, Bool)
 - Local to one view
 - Example: @State private var isExpanded = false

 @Observable class
 - Complex state with multiple properties
 - Business logic
 - Shared across views
 - Example: ViewModel, data managers

 @Environment
 - App-wide settings
 - Injected dependencies
 - Example: colorScheme, locale
 */
