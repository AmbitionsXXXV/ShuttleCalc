//
//  CandidateResult.swift
//  ShuttleCalc
//
//  TUTORIAL: Factory Pattern and Builder Methods
//  ==============================================
//  This file demonstrates how to create convenient factory methods
//  for constructing complex objects with sensible defaults.
//
//  Key concepts covered:
//  - Static factory methods
//  - Default parameter values
//  - Method chaining patterns
//  - Domain-specific constructors
//

import Foundation

// MARK: - CandidateResult

/// Represents a calculation result from an engine.
///
/// TUTORIAL: Why CandidateResult?
/// -----------------------------
/// When user types input, multiple engines try to parse it:
/// - MathEngine tries to evaluate as math
/// - TimeZoneEngine tries to parse as time conversion
/// - CurrencyEngine tries to parse as currency exchange
///
/// Each engine returns a CandidateResult with a confidence score.
/// The InputParser picks the highest-confidence result to display.
///
/// This pattern allows:
/// 1. Parallel processing of input
/// 2. Graceful handling of ambiguous input
/// 3. Easy addition of new engines
///
struct CandidateResult: Equatable {
    // MARK: - Properties

    /// The type of calculation this result represents.
    var kind: ResultKind

    /// How confident the engine is about this result (0.0 to 1.0).
    ///
    /// TUTORIAL: Confidence Scoring
    /// ---------------------------
    /// Confidence helps resolve ambiguity. For example:
    /// - "100" could be math (100) or incomplete currency
    /// - Math engine returns 0.9 confidence
    /// - Currency engine returns 0.3 (incomplete pattern)
    /// - Math wins because 0.9 > 0.3
    ///
    var confidence: Double

    /// The view state to display if this candidate wins.
    var viewState: ResultViewState

    // MARK: - Factory Methods

    /// Creates a math calculation result.
    ///
    /// TUTORIAL: Factory Method Pattern
    /// --------------------------------
    /// Factory methods provide named constructors that:
    /// 1. Are more readable than long initializer calls
    /// 2. Can have domain-specific parameter names
    /// 3. Can set sensible defaults
    /// 4. Can perform validation or transformation
    ///
    /// - Parameters:
    ///   - result: The calculated value as a string (e.g., "9", "1024").
    ///   - expression: The original expression (optional, for subtitle).
    ///   - confidence: How confident we are (default: 1.0).
    /// - Returns: A configured CandidateResult for math.
    ///
    static func math(
        result: String,
        expression: String? = nil,
        confidence: Double = 1.0,
    ) -> CandidateResult {
        CandidateResult(
            kind: .math,
            confidence: confidence,
            viewState: ResultViewState(
                kind: .math,
                title: result,
                subtitle: expression,
                sourceLabel: nil,
                targetLabel: nil,
                confidence: confidence,
                isLoading: false,
                isFromCache: false,
                copyPayload: result,
                lastUpdated: nil,
            ),
        )
    }

    /// Creates a timezone conversion result.
    ///
    /// - Parameters:
    ///   - result: The converted time (e.g., "06:02").
    ///   - sourceTime: Original time string (e.g., "2:02 PM").
    ///   - sourceZone: Source timezone name (e.g., "CST").
    ///   - targetZone: Target timezone name (e.g., "UTC").
    ///   - dateInfo: Date string if crossing day boundary.
    ///   - confidence: Confidence score (default: 1.0).
    /// - Returns: A configured CandidateResult for timezone.
    ///
    static func timezone(
        result: String,
        sourceTime: String,
        sourceZone: String,
        targetZone: String,
        dateInfo: String? = nil,
        confidence: Double = 1.0,
    ) -> CandidateResult {
        // Build subtitle with arrow notation
        var subtitle = "\(sourceZone) → \(targetZone)"
        if let dateInfo {
            subtitle += " (\(dateInfo))"
        }

        return CandidateResult(
            kind: .timezone,
            confidence: confidence,
            viewState: ResultViewState(
                kind: .timezone,
                title: result,
                subtitle: subtitle,
                sourceLabel: sourceTime,
                targetLabel: targetZone,
                confidence: confidence,
                isLoading: false,
                isFromCache: false,
                copyPayload: result,
                lastUpdated: nil,
            ),
        )
    }

    /// Creates a currency exchange result.
    ///
    /// - Parameters:
    ///   - result: Formatted amount (e.g., "¥726.50").
    ///   - rate: Exchange rate used.
    ///   - sourceCurrency: Source currency code (e.g., "USD").
    ///   - targetCurrency: Target currency code (e.g., "CNY").
    ///   - isFromCache: Whether rate came from cache.
    ///   - fetchedAt: When the exchange rate was fetched.
    ///   - confidence: Confidence score (default: 1.0).
    /// - Returns: A configured CandidateResult for currency.
    ///
    static func currency(
        result: String,
        rate: Double,
        sourceCurrency: String,
        targetCurrency: String,
        isFromCache: Bool = false,
        fetchedAt: Date = Date(),
        confidence: Double = 1.0,
    ) -> CandidateResult {
        // Format rate string: "1 USD = 7.2650 CNY"
        let rateStr = String(format: "1 %@ = %.4f %@", sourceCurrency, rate, targetCurrency)

        return CandidateResult(
            kind: .currency,
            confidence: confidence,
            viewState: ResultViewState(
                kind: .currency,
                title: result,
                subtitle: rateStr,
                sourceLabel: sourceCurrency,
                targetLabel: targetCurrency,
                confidence: confidence,
                isLoading: false,
                isFromCache: isFromCache,
                copyPayload: result,
                lastUpdated: fetchedAt,
            ),
        )
    }

    /// Creates a date query result.
    ///
    /// - Parameters:
    ///   - result: The formatted result (e.g., "2026", "January 2026").
    ///   - dateDescription: Description of the query (e.g., "next year", "tomorrow").
    ///   - fullDate: Full formatted date string (e.g., "Thursday, 1 January, 2026").
    ///   - confidence: Confidence score (default: 0.9).
    /// - Returns: A configured CandidateResult for date.
    ///
    static func date(
        result: String,
        dateDescription _: String,
        fullDate: String,
        confidence: Double = 0.9,
    ) -> CandidateResult {
        CandidateResult(
            kind: .date,
            confidence: confidence,
            viewState: ResultViewState(
                kind: .date,
                title: result,
                subtitle: nil,
                sourceLabel: fullDate,
                targetLabel: "Answer",
                confidence: confidence,
                isLoading: false,
                isFromCache: false,
                copyPayload: result,
                lastUpdated: nil,
            ),
        )
    }

    /// Creates a unit conversion result.
    ///
    /// - Parameters:
    ///   - result: The converted value with unit (e.g., "3.048 m").
    ///   - sourceValue: Original value (e.g., "10 ft").
    ///   - sourceUnit: Source unit display name.
    ///   - targetUnit: Target unit display name.
    ///   - confidence: Confidence score (default: 0.95).
    /// - Returns: A configured CandidateResult for unit conversion.
    ///
    static func unit(
        result: String,
        sourceValue: String,
        sourceUnit: String,
        targetUnit: String,
        confidence: Double = 0.95,
    ) -> CandidateResult {
        CandidateResult(
            kind: .unit,
            confidence: confidence,
            viewState: ResultViewState(
                kind: .unit,
                title: result,
                subtitle: "\(sourceUnit) → \(targetUnit)",
                sourceLabel: sourceValue,
                targetLabel: targetUnit,
                confidence: confidence,
                isLoading: false,
                isFromCache: false,
                copyPayload: result,
                lastUpdated: nil,
            ),
        )
    }

    /// Creates an error result.
    ///
    /// TUTORIAL: Error Handling Pattern
    /// --------------------------------
    /// Instead of throwing errors, engines return error results.
    /// This allows the UI to display helpful error messages
    /// while keeping the app responsive.
    ///
    /// - Parameters:
    ///   - kind: The type of operation that failed.
    ///   - message: User-facing error message.
    ///   - suggestion: Helpful suggestion for the user.
    /// - Returns: A low-confidence error result.
    ///
    static func error(
        kind: ResultKind,
        message: String,
        suggestion: String? = nil,
    ) -> CandidateResult {
        CandidateResult(
            kind: kind,
            confidence: 0.1, // Low confidence so valid results win
            viewState: ResultViewState(
                kind: kind,
                title: message,
                subtitle: suggestion,
                sourceLabel: nil,
                targetLabel: nil,
                confidence: 0.1,
                isLoading: false,
                isFromCache: false,
                copyPayload: nil,
                lastUpdated: nil,
            ),
        )
    }
}
