//
//  CaptureView.swift
//  FabricFlow AR
//
//  Fabric capture interface
//

import SwiftUI
import AVFoundation

struct CaptureView: View {
    @EnvironmentObject var captureService: CaptureService
    @EnvironmentObject var appState: AppState
    @State private var captureMode: CaptureMode = .photo
    @State private var showingCapturePreview = false
    @State private var capturedFabric: FabricScan?

    enum CaptureMode {
        case photo
        case lidar
        case video
    }

    var body: some View {
        NavigationView {
            ZStack {
                // Camera preview (simulated for now)
                CameraPreviewView()
                    .ignoresSafeArea()

                VStack {
                    Spacer()

                    // Capture mode selector
                    captureModeSelector

                    // Capture button
                    captureButton
                        .padding(.bottom, 40)
                }
            }
            .navigationTitle("Capture Fabric")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        // TODO: Show settings
                    }) {
                        Image(systemName: "gear")
                    }
                }
            }
            .sheet(isPresented: $showingCapturePreview) {
                if let fabric = capturedFabric {
                    CapturePreviewView(fabric: fabric)
                }
            }
        }
    }

    // MARK: - Capture Mode Selector
    private var captureModeSelector: some View {
        HStack(spacing: 20) {
            CaptureModeButton(
                icon: "camera.fill",
                title: "Photo",
                isSelected: captureMode == .photo
            ) {
                captureMode = .photo
            }

            CaptureModeButton(
                icon: "laser.burst",
                title: "LiDAR",
                isSelected: captureMode == .lidar
            ) {
                captureMode = .lidar
            }

            CaptureModeButton(
                icon: "video.fill",
                title: "Video",
                isSelected: captureMode == .video
            ) {
                captureMode = .video
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.ultraThinMaterial)
        )
        .padding(.horizontal)
        .padding(.bottom, 20)
    }

    // MARK: - Capture Button
    private var captureButton: some View {
        Button(action: performCapture) {
            ZStack {
                Circle()
                    .fill(.white)
                    .frame(width: 80, height: 80)

                Circle()
                    .stroke(.white, lineWidth: 4)
                    .frame(width: 90, height: 90)

                if captureService.isCapturing {
                    ProgressView()
                        .scaleEffect(1.5)
                        .tint(.blue)
                }
            }
        }
        .disabled(captureService.isCapturing)
    }

    // MARK: - Capture Action
    private func performCapture() {
        Task {
            do {
                appState.isLoading = true
                let fabric: FabricScan

                switch captureMode {
                case .photo:
                    fabric = try await captureService.capturePhoto()
                case .lidar:
                    fabric = try await captureService.captureLiDARScan()
                case .video:
                    fabric = try await captureService.captureVideoScan()
                }

                appState.isLoading = false
                capturedFabric = fabric
                showingCapturePreview = true

            } catch {
                appState.isLoading = false
                appState.errorMessage = "Capture failed: \(error.localizedDescription)"
            }
        }
    }
}

// MARK: - Capture Mode Button
struct CaptureModeButton: View {
    let icon: String
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 24))
                Text(title)
                    .font(.caption)
                    .fontWeight(.medium)
            }
            .frame(width: 80, height: 70)
            .foregroundColor(isSelected ? .white : .primary)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? Color.blue : Color.clear)
            )
        }
    }
}

// MARK: - Camera Preview (Placeholder)
struct CameraPreviewView: View {
    var body: some View {
        Rectangle()
            .fill(
                LinearGradient(
                    colors: [.gray.opacity(0.3), .gray.opacity(0.6)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .overlay(
                VStack {
                    Image(systemName: "camera.metering.spot")
                        .font(.system(size: 100))
                        .foregroundColor(.white.opacity(0.5))
                    Text("Camera Preview")
                        .font(.headline)
                        .foregroundColor(.white.opacity(0.7))
                }
            )
    }
}

// MARK: - Capture Preview View
struct CapturePreviewView: View {
    let fabric: FabricScan
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Fabric texture preview
                    if let albedoImage = fabric.texture.albedoImage {
                        Image(uiImage: albedoImage)
                            .resizable()
                            .scaledToFit()
                            .frame(height: 300)
                            .cornerRadius(12)
                    }

                    // Properties section
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Detected Properties")
                            .font(.title2)
                            .fontWeight(.bold)

                        PropertyRow(label: "Type", value: fabric.properties.type.rawValue.capitalized)
                        PropertyRow(label: "Weight", value: "\(Int(fabric.properties.weight)) g/m²")
                        PropertyRow(label: "Stretch", value: "\(Int(fabric.properties.stretch * 100))%")
                        PropertyRow(label: "Drape", value: "\(Int(fabric.properties.drape * 100))%")
                        PropertyRow(label: "Thickness", value: "\(String(format: "%.2f", fabric.properties.thickness)) mm")
                        PropertyRow(label: "Confidence", value: "\(Int(fabric.properties.confidence * 100))%")
                    }
                    .padding(.horizontal)

                    // Action buttons
                    VStack(spacing: 12) {
                        Button(action: {
                            // TODO: Save to library
                            dismiss()
                        }) {
                            Text("Save to Library")
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.blue)
                                .cornerRadius(12)
                        }

                        Button(action: {
                            // TODO: Visualize in AR
                            dismiss()
                        }) {
                            Text("Visualize in AR")
                                .font(.headline)
                                .foregroundColor(.blue)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.blue.opacity(0.1))
                                .cornerRadius(12)
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical)
            }
            .navigationTitle("Captured Fabric")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Property Row
struct PropertyRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.medium)
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    CaptureView()
        .environmentObject(CaptureService())
        .environmentObject(AppState())
}
