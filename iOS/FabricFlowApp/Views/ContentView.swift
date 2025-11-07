//
//  ContentView.swift
//  FabricFlow AR
//
//  Main navigation view
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        TabView(selection: $appState.currentTab) {
            CaptureView()
                .tabItem {
                    Label("Capture", systemImage: "camera.fill")
                }
                .tag(AppState.Tab.capture)

            VisualizationView()
                .tabItem {
                    Label("Visualize", systemImage: "eye.fill")
                }
                .tag(AppState.Tab.visualize)

            LibraryView()
                .tabItem {
                    Label("Library", systemImage: "folder.fill")
                }
                .tag(AppState.Tab.library)

            ExportView()
                .tabItem {
                    Label("Export", systemImage: "square.and.arrow.up.fill")
                }
                .tag(AppState.Tab.export)
        }
        .accentColor(Color("AccentColor"))
        .overlay(
            Group {
                if appState.isLoading {
                    LoadingOverlay()
                }
            }
        )
        .alert(item: Binding(
            get: { appState.errorMessage.map { ErrorWrapper(message: $0) } },
            set: { appState.errorMessage = $0?.message }
        )) { error in
            Alert(
                title: Text("Error"),
                message: Text(error.message),
                dismissButton: .default(Text("OK"))
            )
        }
    }
}

// MARK: - Loading Overlay
struct LoadingOverlay: View {
    var body: some View {
        ZStack {
            Color.black.opacity(0.4)
                .ignoresSafeArea()

            VStack(spacing: 16) {
                ProgressView()
                    .scaleEffect(1.5)
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))

                Text("Processing...")
                    .font(.headline)
                    .foregroundColor(.white)
            }
            .padding(32)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.black.opacity(0.8))
            )
        }
    }
}

// MARK: - Error Wrapper
struct ErrorWrapper: Identifiable {
    let id = UUID()
    let message: String
}

#Preview {
    ContentView()
        .environmentObject(AppState())
        .environmentObject(ARManager())
        .environmentObject(FabricLibrary())
        .environmentObject(CaptureService())
}
