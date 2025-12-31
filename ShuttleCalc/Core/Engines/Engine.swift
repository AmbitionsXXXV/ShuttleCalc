//
//  Engine.swift
//  ShuttleCalc
//
//  TUTORIAL: Swift Protocols
//  =========================
//  This file demonstrates Swift protocols - a fundamental concept for
//  defining contracts that types must fulfill.
//
//  Key concepts covered:
//  - Protocol definition
//  - Protocol requirements (properties and methods)
//  - Async/await in protocols
//  - Protocol-oriented programming
//

import Foundation

// MARK: - Engine Protocol

/// A protocol that defines the interface for calculation engines.
///
/// TUTORIAL: What is a Protocol?
/// ----------------------------
/// A protocol is like a contract or blueprint. It declares:
/// - What properties a type must have
/// - What methods a type must implement
///
/// Any type (struct, class, enum) can conform to a protocol
/// by implementing all its requirements.
///
/// TUTORIAL: Why Use Protocols?
/// ---------------------------
/// 1. **Abstraction**: Work with any engine without knowing its type
/// 2. **Testability**: Create mock engines for testing
/// 3. **Flexibility**: Add new engines without changing existing code
/// 4. **Dependency Injection**: Pass engines as dependencies
///
/// Example:
/// ```swift
/// let engines: [any Engine] = [MathEngine(), TimeZoneEngine()]
/// for engine in engines {
///     let result = await engine.evaluate("1+2")
/// }
/// ```
///
protocol Engine {
    // MARK: - Requirements

    /// The type of results this engine produces.
    ///
    /// TUTORIAL: Protocol Property Requirements
    /// ----------------------------------------
    /// Protocols can require properties with:
    /// - `{ get }` - read-only property
    /// - `{ get set }` - read-write property
    ///
    /// The conforming type decides whether to implement as:
    /// - Stored property: `let kind: ResultKind = .math`
    /// - Computed property: `var kind: ResultKind { .math }`
    ///
    var kind: ResultKind { get }

    /// Evaluates user input and returns a result if this engine can handle it.
    ///
    /// TUTORIAL: Async Method in Protocol
    /// ----------------------------------
    /// `async` marks this as an asynchronous method.
    /// Conforming types must also mark their implementation as `async`.
    ///
    /// Why async? Some engines (like CurrencyEngine) need to:
    /// - Fetch data from the network
    /// - Perform expensive calculations
    /// - Wait for other async operations
    ///
    /// TUTORIAL: Optional Return Type
    /// -----------------------------
    /// Returns `CandidateResult?` (optional) because:
    /// - Returns `nil` if input doesn't match this engine's pattern
    /// - Returns `CandidateResult` if it can process the input
    ///
    /// This allows the InputParser to try all engines and collect
    /// only the ones that could handle the input.
    ///
    /// - Parameter input: User input text (already trimmed).
    /// - Returns: A candidate result if this engine can handle the input,
    ///            or nil if it can't.
    ///
    func evaluate(_ input: String) async -> CandidateResult?
}

// MARK: - Protocol Extension (Optional Default Implementations)

/*
 TUTORIAL: Protocol Extensions
 ============================

 You can provide default implementations for protocol methods
 using extensions. This is optional but powerful.

 Example:

 extension Engine {
     // Default implementation - can be overridden
     func canHandle(_ input: String) -> Bool {
         // Default: try to evaluate and check if result is non-nil
         return false  // Simplified for example
     }
 }

 Conforming types can:
 1. Use the default implementation (do nothing)
 2. Override with their own implementation

 This enables "protocol-oriented programming" - a Swift paradigm
 that favors protocols + extensions over class inheritance.
 */

// MARK: - Usage Example (in comments)

/*
 TUTORIAL: Implementing a Protocol
 =================================

 To conform to the Engine protocol, a type must:
 1. Declare conformance: `struct MathEngine: Engine`
 2. Implement all requirements

 Example:

 struct MathEngine: Engine {
     // Satisfy the `kind` requirement
     let kind: ResultKind = .math

     // Satisfy the `evaluate` requirement
     func evaluate(_ input: String) async -> CandidateResult? {
         // Parse and calculate...
         return .math(result: "42")
     }
 }

 TUTORIAL: Using Protocol Types
 =============================

 // Store any Engine in an array using `any Engine`
 let engines: [any Engine] = [
     MathEngine(),
     TimeZoneEngine(),
     CurrencyEngine()
 ]

 // Call methods through the protocol interface
 for engine in engines {
     if let result = await engine.evaluate("1+2") {
         print("Engine \(engine.kind) returned: \(result)")
     }
 }
 */
