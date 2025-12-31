//
//  ResultViewState.swift
//  ShuttleCalc
//
//  TUTORIAL: Swift Structs and Data Models
//  =======================================
//  This file demonstrates how to create data models in Swift using structs.
//
//  Key concepts covered:
//  - Struct definition and properties
//  - Equatable protocol for value comparison
//  - Static properties for common instances
//  - Factory methods using static functions
//  - Optional properties with nil defaults
//

import Foundation

// MARK: - ResultViewState

/// Represents the complete state needed to render a result view.
///
/// TUTORIAL: Struct vs Class
/// -------------------------
/// Swift has two main reference types: struct (value type) and class (reference type).
///
/// Use STRUCT when:
/// - Data is simple and self-contained
/// - You want value semantics (copies are independent)
/// - No inheritance needed
/// - Thread safety matters (value types are inherently thread-safe)
///
/// Use CLASS when:
/// - You need inheritance
/// - You need reference semantics (shared mutable state)
/// - You need deinitializers
///
/// In SwiftUI, prefer structs for data models - they work better with
/// SwiftUI's state management system.
///
struct ResultViewState: Equatable {
    // MARK: - Properties

    /// The type of result (math, timezone, currency, unknown).
    var kind: ResultKind

    /// Main display text (the calculation result).
    /// Example: "9", "06:02", "¥726.50"
    var title: String

    /// Secondary information text.
    /// Example: "(1+2)*3", "CST → UTC", "1 USD = 7.265 CNY"
    ///
    /// TUTORIAL: Optional Properties
    /// ----------------------------
    /// `String?` means this can be nil (no value).
    /// Use optionals when a value might not exist.
    var subtitle: String?

    /// Label for the source (e.g., source timezone, source currency).
    /// Example: "2:02 PM", "USD"
    var sourceLabel: String?

    /// Label for the target (e.g., target timezone, target currency).
    /// Example: "GMT", "CNY"
    var targetLabel: String?

    /// Confidence score from 0.0 to 1.0.
    /// Used when multiple engines compete to parse input.
    /// Higher confidence wins.
    var confidence: Double

    /// Whether the result is still being calculated.
    /// UI shows a loading indicator when true.
    var isLoading: Bool

    /// Whether the result came from cache (for currency).
    /// UI shows a cache indicator when true.
    var isFromCache: Bool

    /// The text to copy to clipboard.
    /// May differ from title (e.g., without currency symbols).
    var copyPayload: String?

    /// When the data was last updated (for cached data like currency rates).
    /// UI can display "Updated X hours ago" when this is set.
    var lastUpdated: Date?

    // MARK: - Static Properties

    /// Empty state - used when there's no input yet.
    ///
    /// TUTORIAL: Static Properties
    /// --------------------------
    /// `static` means this belongs to the type itself, not instances.
    /// Access with `ResultViewState.empty` (no instance needed).
    /// Great for common/default values that don't change.
    ///
    static let empty = ResultViewState(
        kind: .unknown,
        title: "",
        subtitle: nil,
        sourceLabel: nil,
        targetLabel: nil,
        confidence: 0,
        isLoading: false,
        isFromCache: false,
        copyPayload: nil,
        lastUpdated: nil,
    )

    /// Placeholder state - shown when input is empty.
    /// Provides hint text to guide users.
    static let placeholder = ResultViewState(
        kind: .unknown,
        title: "Enter something to calculate",
        subtitle: "Examples: (1+2)*3 / now to UTC / $100 to CNY",
        sourceLabel: nil,
        targetLabel: nil,
        confidence: 0,
        isLoading: false,
        isFromCache: false,
        copyPayload: nil,
        lastUpdated: nil,
    )

    /// Unrecognized state - shown when input can't be parsed.
    static let unrecognized = ResultViewState(
        kind: .unknown,
        title: "Unrecognized input",
        subtitle: "Try: 2^10 / 14:02 to JST / $100 to CNY",
        sourceLabel: nil,
        targetLabel: nil,
        confidence: 0,
        isLoading: false,
        isFromCache: false,
        copyPayload: nil,
        lastUpdated: nil,
    )

    // MARK: - Factory Methods

    /// Creates a loading state for a specific result kind.
    ///
    /// TUTORIAL: Static Factory Methods
    /// --------------------------------
    /// Factory methods create instances with specific configurations.
    /// They're more readable than complex initializers:
    ///   `ResultViewState.loading(kind: .currency)` vs
    ///   `ResultViewState(kind: .currency, title: "...", ...)`
    ///
    /// - Parameter kind: The type of result being calculated.
    /// - Returns: A new ResultViewState configured for loading.
    ///
    static func loading(kind: ResultKind) -> ResultViewState {
        ResultViewState(
            kind: kind,
            title: "Calculating...",
            subtitle: nil,
            sourceLabel: nil,
            targetLabel: nil,
            confidence: 0,
            isLoading: true,
            isFromCache: false,
            copyPayload: nil,
            lastUpdated: nil,
        )
    }
}

// MARK: - Equatable Conformance

/*
 TUTORIAL: Equatable Protocol
 ===========================

 By adding `: Equatable` to the struct, Swift automatically generates
 the `==` operator that compares all properties.

 This enables:
 - `state1 == state2` comparisons
 - SwiftUI to detect when state changes (for re-rendering)
 - Using the type in Sets or as Dictionary keys (with Hashable)

 If you need custom equality logic, implement:

 static func == (lhs: ResultViewState, rhs: ResultViewState) -> Bool {
     // Custom comparison logic
 }
 */
