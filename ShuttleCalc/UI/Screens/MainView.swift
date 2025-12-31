//
//  MainView.swift
//  ShuttleCalc
//
//  TUTORIAL: SwiftUI App Architecture
//  ==================================
//  This file demonstrates how to structure a SwiftUI app's main view.
//
//  Key concepts covered:
//  - @State for view-owned state
//  - View initialization and dependency setup
//  - GeometryReader for adaptive layouts
//  - ZStack for layered UI
//  - Conditional rendering with transitions
//

import SwiftUI

// MARK: - MainView

/// The main screen of the app.
///
/// TUTORIAL: View Structure
/// -----------------------
/// A typical SwiftUI view has:
/// 1. State properties (@State, @Observable)
/// 2. Initializer (optional, for setup)
/// 3. Body (required, defines UI)
/// 4. Helper views/methods (for organization)
///
struct MainView: View {
    // MARK: - State

    /// The view model managing this screen's state.
    ///
    /// TUTORIAL: @State with @Observable
    /// ---------------------------------
    /// With iOS 17's @Observable, we use @State for class instances.
    /// SwiftUI tracks changes to @Observable properties automatically.
    ///
    /// Before iOS 17, you'd use:
    /// - @StateObject for creation
    /// - @ObservedObject for injection
    ///
    @State private var vm: MainViewModel

    // MARK: - Initialization

    /// Creates the main view with all dependencies.
    ///
    /// TUTORIAL: Dependency Setup in init()
    /// ------------------------------------
    /// The initializer is a good place to:
    /// 1. Create dependencies (engines, services)
    /// 2. Configure the view model
    /// 3. Set up initial state
    ///
    /// Note: Use `_vm = State(initialValue:)` to initialize @State.
    /// The underscore accesses the underlying State wrapper.
    ///
    init() {
        // Create calculation engines
        let engines: [any Engine] = [
            MathEngine(),
            TimeZoneEngine(),
            CurrencyEngine(),
            DateEngine(),
            UnitEngine(),
        ]

        // Create parser with engines
        let parser = InputParser(engines: engines)

        // Initialize view model
        _vm = State(initialValue: MainViewModel(parser: parser))
    }

    // MARK: - Body

    var body: some View {
        // TUTORIAL: GeometryReader
        // -----------------------
        // GeometryReader provides the available size.
        // Useful for adaptive layouts, but use sparingly
        // as it can affect performance.
        //
        GeometryReader { _ in
            // TUTORIAL: ZStack
            // ----------------
            // ZStack layers views on top of each other.
            // First view is at the bottom, last is on top.
            // alignment: .bottom puts content at the bottom.
            //
            ZStack(alignment: .bottom) {
                // Background color
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()

                // Main content
                mainContent

                // Bottom search bar (floating)
                bottomSearchBar
            }
        }
        // TUTORIAL: Animation Modifier
        // ---------------------------
        // Animates any changes to showResult.
        // .spring() creates a bouncy, natural animation.
        //
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: vm.showResult)
        .animation(.easeInOut(duration: 0.2), value: vm.inputText.isEmpty)
        .preferredColorScheme(ThemeManager.shared.currentTheme.colorScheme)
    }

    // MARK: - Main Content

    /// The main scrollable content area.
    private var mainContent: some View {
        VStack(spacing: 0) {
            // Header
            headerView

            // Scrollable result area
            ScrollView {
                VStack(spacing: 16) {
                    if vm.showResult {
                        // Show result card
                        ShuttleResultView(
                            input: vm.inputText,
                            result: vm.result,
                            onCopy: { vm.copyResult() },
                        )
                        // TUTORIAL: Transitions
                        // --------------------
                        // .transition() defines enter/exit animations.
                        // .asymmetric() uses different animations for
                        // insertion (appear) and removal (disappear).
                        //
                        .transition(.asymmetric(
                            insertion: .move(edge: .top).combined(with: .opacity),
                            removal: .opacity,
                        ))
                    } else if !vm.inputText.isEmpty {
                        // Show placeholder/error
                        placeholderView
                            .transition(.opacity)
                    } else {
                        // Show empty state
                        emptyStateView
                            .transition(.opacity)
                    }
                }
                .padding(.top, 20)
                .padding(.bottom, 100) // Space for search bar
            }
            // TUTORIAL: Keyboard Dismissal
            // ---------------------------
            // .interactively dismisses keyboard when scrolling.
            // Other options: .immediately, .never
            //
            .scrollDismissesKeyboard(.interactively)
        }
    }

    // MARK: - Bottom Search Bar

    /// The floating search bar at the bottom.
    private var bottomSearchBar: some View {
        VStack(spacing: 0) {
            // Gradient fade effect
            // TUTORIAL: LinearGradient
            // -----------------------
            // Creates a smooth transition from transparent
            // to solid, making content appear to fade under
            // the search bar.
            //
            LinearGradient(
                colors: [
                    Color(.systemGroupedBackground).opacity(0),
                    Color(.systemGroupedBackground),
                ],
                startPoint: .top,
                endPoint: .bottom,
            )
            .frame(height: 20)

            // Search bar
            SearchBarView(
                text: $vm.inputText,
                isEditing: $vm.isEditing,
                placeholder: "Enter calculation, timezone, or currency...",
                onTextChanged: { vm.onInputChanged($0) },
                onClear: { vm.clear() },
            )
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
            .background(Color(.systemGroupedBackground))
        }
    }

    // MARK: - Header View

    /// The app title and subtitle.
    private var headerView: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("ShuttleCalc")
                    .font(.largeTitle.bold())

                Text("Calculate · Timezone · Currency")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()

            // Theme toggle button
            themeToggleButton
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 8)
    }

    // MARK: - Theme Toggle Button

    /// Menu to select between light/dark/system themes with liquid glass effect.
    private var themeToggleButton: some View {
        Menu {
            ForEach(AppTheme.allCases, id: \.self) { theme in
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        ThemeManager.shared.setTheme(theme)
                    }
                } label: {
                    Label {
                        Text(theme.displayName)
                    } icon: {
                        Image(systemName: theme.iconName)
                    }
                    if ThemeManager.shared.currentTheme == theme {
                        Image(systemName: "checkmark")
                    }
                }
            }
        } label: {
            Image(systemName: ThemeManager.shared.currentTheme.iconName)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(.primary)
                .frame(width: 40, height: 40)
                .clipShape(Circle())
                .glassEffect(.regular.interactive(), in: .circle)
                .contentTransition(.symbolEffect(.replace))
        }
        .accessibilityLabel("Select theme")
        .accessibilityHint("Current theme: \(ThemeManager.shared.currentTheme.displayName)")
    }

    // MARK: - Empty State

    /// Shown when there's no input.
    private var emptyStateView: some View {
        VStack(spacing: 24) {
            Spacer()
                .frame(height: 60)

            // Icon
            Image(systemName: "arrow.left.arrow.right")
                .font(.system(size: 48, weight: .light))
                .foregroundStyle(.secondary.opacity(0.5))

            // Instructions
            VStack(spacing: 8) {
                Text("Enter something to calculate")
                    .font(.headline)
                    .foregroundStyle(.secondary)

                Text("Supports math, timezone, and currency conversion")
                    .font(.subheadline)
                    .foregroundStyle(.tertiary)
            }

            // Examples
            VStack(alignment: .leading, spacing: 12) {
                ExampleRow(icon: "function", text: "(1+2)*3, 2^10, 100+10%")
                ExampleRow(icon: "clock", text: "now to UTC, 14:02 to JST")
                ExampleRow(icon: "dollarsign.circle", text: "$100 to CNY, 100 EUR to JPY")
            }
            .padding(.horizontal, 32)
            .padding(.top, 8)

            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Placeholder View

    /// Shown when input doesn't match any pattern.
    private var placeholderView: some View {
        VStack(spacing: 16) {
            Image(systemName: "questionmark.circle")
                .font(.system(size: 36, weight: .light))
                .foregroundStyle(.secondary)

            Text(vm.result.title.isEmpty ? "Recognizing..." : vm.result.title)
                .font(.headline)
                .foregroundStyle(.secondary)

            if let subtitle = vm.result.subtitle {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.tertiary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.top, 60)
        .frame(maxWidth: .infinity)
    }
}

// MARK: - ExampleRow

/// A row showing an example input.
private struct ExampleRow: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundStyle(.secondary)
                .frame(width: 20)

            Text(text)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Preview

#Preview("Main View") {
    MainView()
}

// MARK: - Architecture Tutorial

/*
 TUTORIAL: SwiftUI App Architecture
 =================================

 This app follows the MVVM pattern:

 ┌─────────────────────────────────────────┐
 │                  VIEW                   │
 │  (MainView, ResultCardView, etc.)       │
 │  - Declares UI structure                │
 │  - Binds to ViewModel state             │
 │  - Sends user actions to ViewModel      │
 └────────────────┬────────────────────────┘
                  │
                  ▼
 ┌─────────────────────────────────────────┐
 │              VIEW MODEL                 │
 │  (MainViewModel)                        │
 │  - Holds UI state                       │
 │  - Contains business logic              │
 │  - Coordinates with services            │
 └────────────────┬────────────────────────┘
                  │
                  ▼
 ┌─────────────────────────────────────────┐
 │                MODEL                    │
 │  (ResultViewState, CandidateResult)     │
 │  - Data structures                      │
 │  - No behavior (mostly)                 │
 └─────────────────────────────────────────┘

 Data Flow:
 ----------
 1. User types in SearchBarView
 2. SearchBarView updates vm.inputText via @Binding
 3. MainViewModel.onInputChanged() is called
 4. After debounce, InputParser.parse() runs
 5. Engines evaluate input in parallel
 6. Best result updates vm.result
 7. SwiftUI detects change, re-renders views

 Key Principles:
 --------------
 1. SINGLE SOURCE OF TRUTH
    State lives in one place (ViewModel)

 2. UNIDIRECTIONAL DATA FLOW
    Data flows down (state → views)
    Actions flow up (user events → ViewModel)

 3. DECLARATIVE UI
    Describe what to show, not how to show it

 4. COMPOSITION
    Build complex UIs from simple components
 */
