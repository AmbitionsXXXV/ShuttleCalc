//
//  ShuttleCalcApp.swift
//  ShuttleCalc
//
//  TUTORIAL: SwiftUI App Entry Point
//  =================================
//  This file is the entry point for a SwiftUI application.
//
//  Key concepts covered:
//  - @main attribute
//  - App protocol
//  - Scene and WindowGroup
//

import SwiftUI

// MARK: - App Entry Point

/// The main entry point for ShuttleCalc.
///
/// TUTORIAL: @main Attribute
/// ------------------------
/// `@main` marks this as the app's entry point.
/// Swift looks for this attribute to know where to start.
/// Only ONE type in your app can have @main.
///
/// Before SwiftUI (UIKit):
/// - Used AppDelegate and @UIApplicationMain
/// - More boilerplate code required
///
/// TUTORIAL: App Protocol
/// ---------------------
/// The App protocol requires a `body` property that returns a Scene.
/// A Scene represents a portion of your app's UI.
///
/// Common Scene types:
/// - WindowGroup: Standard window (most common)
/// - DocumentGroup: Document-based apps
/// - Settings: macOS settings window
///
@main
struct ShuttleCalcApp: App {
    // MARK: - Body

    /// The app's scene hierarchy.
    ///
    /// TUTORIAL: WindowGroup
    /// --------------------
    /// WindowGroup creates a standard app window.
    /// On iOS, this is the full screen.
    /// On macOS/iPadOS, users can create multiple windows.
    ///
    /// The view inside WindowGroup is your root view.
    /// All other views are children of this root.
    ///
    var body: some Scene {
        WindowGroup {
            MainView()
        }
    }
}

// MARK: - App Lifecycle Tutorial

/*
 TUTORIAL: SwiftUI App Lifecycle
 ==============================

 SwiftUI manages the app lifecycle automatically.
 You rarely need to handle lifecycle events manually.

 If you DO need lifecycle handling:

 1. Scene Phase (recommended):
 ```swift
 @main
 struct MyApp: App {
     @Environment(\.scenePhase) var scenePhase

     var body: some Scene {
         WindowGroup {
             ContentView()
         }
         .onChange(of: scenePhase) { oldPhase, newPhase in
             switch newPhase {
             case .active:
                 print("App is active")
             case .inactive:
                 print("App is inactive")
             case .background:
                 print("App is in background")
             @unknown default:
                 break
             }
         }
     }
 }
 ```

 2. App Delegate (for advanced needs):
 ```swift
 @main
 struct MyApp: App {
     @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

     var body: some Scene {
         WindowGroup {
             ContentView()
         }
     }
 }

 class AppDelegate: NSObject, UIApplicationDelegate {
     func application(_ application: UIApplication,
                      didFinishLaunchingWithOptions...) -> Bool {
         // Setup code
         return true
     }
 }
 ```

 TUTORIAL: App Structure
 ======================

 ShuttleCalc/
 ├── ShuttleCalcApp.swift    ← You are here (entry point)
 ├── UI/
 │   ├── Screens/
 │   │   ├── MainView.swift      ← Root view
 │   │   └── MainViewModel.swift ← State management
 │   └── Components/
 │       ├── SearchBarView.swift
 │       ├── InputCardView.swift
 │       ├── ResultCardView.swift
 │       └── ShuttleResultView.swift
 ├── Core/
 │   ├── Models/              ← Data structures
 │   ├── Engines/             ← Calculation logic
 │   └── Parsing/             ← Input parsing
 ├── Services/                ← External services (API, cache)
 └── Utilities/               ← Helper functions

 This structure follows common iOS conventions:
 - UI code is separate from business logic
 - Features are grouped by type (screens, components)
 - Core logic is independent of UI framework
 */
