//
//  InputParser.swift
//  ShuttleCalc
//
//  TUTORIAL: Swift Concurrency and Task Groups
//  ============================================
//  This file demonstrates modern Swift concurrency features.
//
//  Key concepts covered:
//  - Sendable protocol for thread safety
//  - Task groups for parallel execution
//  - async/await syntax
//  - Actor isolation and thread safety
//

import Foundation

// MARK: - InputParser

/// Orchestrates multiple engines to parse user input.
///
/// TUTORIAL: The Parser Pattern
/// ---------------------------
/// InputParser coordinates multiple engines:
/// 1. Receives user input
/// 2. Sends input to all engines in parallel
/// 3. Collects results
/// 4. Picks the best result (highest confidence)
///
/// This pattern is called "Strategy" or "Chain of Responsibility"
/// depending on how you look at it.
///
/// TUTORIAL: Sendable Protocol
/// --------------------------
/// `Sendable` tells Swift this type is safe to share across threads.
/// Required for types used in concurrent code (async/await, actors).
///
/// A class is Sendable if:
/// - It's `final` (can't be subclassed)
/// - All properties are immutable (`let`) or also Sendable
///
final class InputParser: Sendable {
    // MARK: - Properties

    /// The engines to use for parsing.
    ///
    /// TUTORIAL: Existential Types
    /// --------------------------
    /// `[any Engine]` is an array of "any type conforming to Engine".
    /// This is called an "existential type" in Swift.
    ///
    /// The `any` keyword makes it explicit that we're using type erasure -
    /// we don't know the concrete type, just that it conforms to Engine.
    ///
    private let engines: [any Engine]

    // MARK: - Initialization

    /// Creates a parser with the given engines.
    ///
    /// TUTORIAL: Dependency Injection
    /// -----------------------------
    /// Instead of creating engines internally, we receive them as parameters.
    /// This is "dependency injection" - it enables:
    /// 1. Testing with mock engines
    /// 2. Configuring different engine sets
    /// 3. Loose coupling between components
    ///
    /// - Parameter engines: Array of engines to use for parsing.
    ///
    init(engines: [any Engine]) {
        self.engines = engines
    }

    // MARK: - Public Methods

    /// Parses input and returns the best result.
    ///
    /// TUTORIAL: Async Functions
    /// ------------------------
    /// `async` marks this as an asynchronous function.
    /// Callers must use `await` to call it:
    ///
    /// ```swift
    /// let result = await parser.parse("1+2")
    /// ```
    ///
    /// Async functions can:
    /// - Suspend execution without blocking threads
    /// - Wait for other async operations
    /// - Run concurrently with other code
    ///
    /// - Parameter input: Raw user input text.
    /// - Returns: The best result state for UI display.
    ///
    func parse(_ input: String) async -> ResultViewState {
        // Clean up input
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)

        // Empty input returns placeholder
        guard !trimmed.isEmpty else {
            return .placeholder
        }

        // TUTORIAL: Task Groups
        // --------------------
        // `withTaskGroup` creates a group of concurrent tasks.
        // All tasks run in parallel and we collect their results.
        //
        // Type parameter `CandidateResult?.self` specifies what each task returns.
        //
        let candidates = await withTaskGroup(of: CandidateResult?.self) { group in
            // TUTORIAL: Adding Tasks
            // ---------------------
            // `group.addTask` schedules a new concurrent task.
            // Tasks start immediately and run in parallel.
            //
            for engine in engines {
                group.addTask {
                    // Each engine evaluates the input independently
                    await engine.evaluate(trimmed)
                }
            }

            // TUTORIAL: Collecting Results
            // ---------------------------
            // `for await` iterates over task results as they complete.
            // Order is non-deterministic (fastest task first).
            //
            var results: [CandidateResult] = []
            for await item in group {
                if let item {
                    results.append(item)
                }
            }
            return results
        }

        // TUTORIAL: Finding Maximum
        // ------------------------
        // `max(by:)` finds the element with highest value.
        // We compare by confidence score.
        //
        if let best = candidates.max(by: { $0.confidence < $1.confidence }) {
            return best.viewState
        }

        // No engine could handle the input
        return .unrecognized
    }
}

// MARK: - Concurrency Concepts (Tutorial)

/*
 TUTORIAL: Swift Concurrency Overview
 ===================================

 Swift's concurrency model includes:

 1. ASYNC/AWAIT
    - `async` marks functions that can suspend
    - `await` calls async functions and waits for results
    - No callbacks or completion handlers needed!

 2. TASKS
    - `Task { }` creates a new concurrent unit of work
    - Tasks can be cancelled with `task.cancel()`
    - Check `Task.isCancelled` to handle cancellation

 3. TASK GROUPS
    - `withTaskGroup` runs multiple tasks in parallel
    - Collects results as tasks complete
    - Automatically waits for all tasks

 4. ACTORS
    - `actor` keyword creates thread-safe types
    - Only one task can access actor state at a time
    - Prevents data races

 5. SENDABLE
    - Types safe to share across threads
    - Compiler checks for thread safety

 Example Flow:

 User types "1+2"
     ↓
 MainViewModel.onInputChanged("1+2")
     ↓ (debounce 300ms)
 parser.parse("1+2")
     ↓
 withTaskGroup:
     ├─ MathEngine.evaluate("1+2") → CandidateResult(confidence: 0.9)
     ├─ TimeZoneEngine.evaluate("1+2") → nil
     └─ CurrencyEngine.evaluate("1+2") → nil
     ↓
 Pick highest confidence: MathEngine's result
     ↓
 Return ResultViewState(title: "3", ...)
 */
