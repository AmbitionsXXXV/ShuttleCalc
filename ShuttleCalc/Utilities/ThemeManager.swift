//
//  ThemeManager.swift
//  ShuttleCalc
//
//  Manages the app's theme (light/dark/system)
//

import SwiftUI

// MARK: - AppTheme

/// The available theme options for the app.
enum AppTheme: String, CaseIterable {
    case system
    case light
    case dark

    /// The SF Symbol icon name for this theme.
    var iconName: String {
        switch self {
        case .system: "circle.lefthalf.filled"
        case .light: "sun.max.fill"
        case .dark: "moon.fill"
        }
    }

    /// The display name for this theme.
    var displayName: String {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    /// The corresponding UIUserInterfaceStyle.
    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }

    /// Cycles to the next theme.
    func next() -> AppTheme {
        switch self {
        case .system: .light
        case .light: .dark
        case .dark: .system
        }
    }
}

// MARK: - ThemeManager

/// A singleton manager for handling app theme preferences.
@Observable
final class ThemeManager {
    // MARK: - Singleton

    static let shared = ThemeManager()

    // MARK: - Properties

    /// The current theme setting.
    var currentTheme: AppTheme {
        didSet {
            saveTheme()
        }
    }

    // MARK: - Private

    private let userDefaultsKey = "app_theme"

    // MARK: - Initialization

    private init() {
        // Load saved theme from UserDefaults
        if let savedTheme = UserDefaults.standard.string(forKey: userDefaultsKey),
           let theme = AppTheme(rawValue: savedTheme)
        {
            currentTheme = theme
        } else {
            currentTheme = .system
        }
    }

    // MARK: - Methods

    /// Toggles to the next theme in the cycle.
    func toggleTheme() {
        currentTheme = currentTheme.next()
    }

    /// Sets a specific theme.
    func setTheme(_ theme: AppTheme) {
        currentTheme = theme
    }

    // MARK: - Private Methods

    private func saveTheme() {
        UserDefaults.standard.set(currentTheme.rawValue, forKey: userDefaultsKey)
    }
}
