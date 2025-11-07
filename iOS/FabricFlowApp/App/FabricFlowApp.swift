//
//  FabricFlowApp.swift
//  FabricFlow AR
//
//  Main application entry point
//  Created: 2025-11-07
//

import SwiftUI

@main
struct FabricFlowApp: App {
    @StateObject private var appState = AppState()
    @StateObject private var arManager = ARManager()
    @StateObject private var fabricLibrary = FabricLibrary()
    @StateObject private var captureService = CaptureService()

    init() {
        // Configure app-wide settings
        configureAppearance()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .environmentObject(arManager)
                .environmentObject(fabricLibrary)
                .environmentObject(captureService)
                .preferredColorScheme(.light)
        }
    }

    private func configureAppearance() {
        // Configure UI appearance
        UINavigationBar.appearance().largeTitleTextAttributes = [
            .foregroundColor: UIColor(named: "PrimaryColor") ?? .systemBlue
        ]
    }
}

// MARK: - App State
class AppState: ObservableObject {
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var currentTab: Tab = .capture

    enum Tab {
        case capture
        case visualize
        case library
        case export
    }
}
