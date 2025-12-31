//
//  ResultKind.swift
//  ShuttleCalc
//
//  TUTORIAL: Swift Enumerations
//  ============================
//  This file demonstrates Swift enums - a powerful feature for defining
//  a type with a finite set of related values.
//
//  Key concepts covered:
//  - Enum definition with raw values
//  - Computed properties on enums
//  - Switch statements with exhaustive matching
//  - Conforming to protocols (Equatable)
//

import Foundation

// MARK: - ResultKind Enum

/// Represents the type of calculation result.
///
/// TUTORIAL: Enums with Raw Values
/// -------------------------------
/// `enum ResultKind: String` means each case has an associated String value.
/// By default, the raw value equals the case name (e.g., .math → "math").
/// This is useful for serialization, debugging, and display.
///
/// TUTORIAL: Protocol Conformance
/// -----------------------------
/// `Equatable` allows comparing enum values with `==`.
/// Swift automatically synthesizes Equatable for enums without associated values.
///
enum ResultKind: String, Equatable {
    // MARK: - Cases

    /// Mathematical calculation (e.g., "1+2", "2^10")
    case math

    /// Timezone conversion (e.g., "now to UTC")
    case timezone

    /// Currency exchange (e.g., "$100 to CNY")
    case currency

    /// Date query (e.g., "today", "next month", "next year")
    case date

    /// Unit conversion (e.g., "10ft in m", "5kg to lbs")
    case unit

    /// Unknown or unrecognized input
    case unknown

    // MARK: - Computed Properties

    /// Human-readable display name for the result type.
    ///
    /// TUTORIAL: Computed Properties
    /// ----------------------------
    /// Computed properties don't store values - they calculate them on demand.
    /// Use `var` (not `let`) and provide a getter with `{ }`.
    /// This is more maintainable than storing redundant data.
    ///
    var displayName: String {
        // TUTORIAL: Switch Statement
        // -------------------------
        // Swift's switch must be exhaustive - cover all cases.
        // No need for `break` - Swift doesn't fall through by default.
        // Use `default` only when you can't enumerate all cases.
        switch self {
        case .math:
            "Calculate"
        case .timezone:
            "Timezone"
        case .currency:
            "Currency"
        case .date:
            "Date"
        case .unit:
            "Unit"
        case .unknown:
            "Unknown"
        }
    }

    /// SF Symbol icon name for the result type.
    ///
    /// TUTORIAL: SF Symbols
    /// -------------------
    /// Apple provides 4000+ free icons called SF Symbols.
    /// Use them with `Image(systemName: "icon.name")` in SwiftUI.
    /// Browse at: https://developer.apple.com/sf-symbols/
    ///
    var iconName: String {
        switch self {
        case .math:
            "function" // ƒ mathematical function symbol
        case .timezone:
            "clock" // Clock icon
        case .currency:
            "dollarsign.circle" // Dollar sign in circle
        case .date:
            "calendar" // Calendar icon
        case .unit:
            "ruler" // Ruler icon
        case .unknown:
            "questionmark.circle" // Question mark
        }
    }
}

// MARK: - Usage Examples (in comments)

/*
 TUTORIAL: Using Enums
 ====================

 // Creating enum values:
 let kind = ResultKind.math
 let kind2: ResultKind = .timezone  // Type can be inferred

 // Accessing raw value:
 print(kind.rawValue)  // "math"

 // Creating from raw value (returns optional):
 if let kind = ResultKind(rawValue: "math") {
     print("Valid kind: \(kind)")
 }

 // Using computed properties:
 print(kind.displayName)  // "Calculate"
 print(kind.iconName)     // "function"

 // Comparing enums:
 if kind == .math {
     print("It's a math calculation")
 }

 // Pattern matching with switch:
 switch kind {
 case .math:
     print("Math!")
 case .timezone:
     print("Time!")
 case .currency:
     print("Money!")
 case .unknown:
     print("???")
 }
 */
