//
//  VisualizationView.swift
//  FabricFlow AR
//
//  AR visualization interface
//

import SwiftUI
import RealityKit
import ARKit

struct VisualizationView: View {
    @EnvironmentObject var arManager: ARManager
    @EnvironmentObject var fabricLibrary: FabricLibrary
    @State private var selectedGarment: GarmentModel?
    @State private var showingGarmentPicker = false
    @State private var showingFabricPicker = false
    @State private var currentAnimation: AnimationType = .idle

    var body: some View {
        NavigationView {
            ZStack {
                // AR View
                ARViewContainer(arManager: arManager)
                    .ignoresSafeArea()

                VStack {
                    Spacer()

                    // Controls overlay
                    controlsOverlay
                }
            }
            .navigationTitle("Visualize")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button(action: { showingGarmentPicker = true }) {
                            Label("Select Garment", systemImage: "tshirt")
                        }
                        Button(action: { showingFabricPicker = true }) {
                            Label("Select Fabric", systemImage: "square.on.square")
                        }
                        Button(action: captureSnapshot) {
                            Label("Take Photo", systemImage: "camera")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .sheet(isPresented: $showingGarmentPicker) {
                GarmentPickerView(selectedGarment: $selectedGarment)
            }
            .sheet(isPresented: $showingFabricPicker) {
                FabricPickerView()
            }
            .onChange(of: selectedGarment) { garment in
                if let garment = garment {
                    arManager.placeGarmentAtCameraPosition(garment)
                }
            }
        }
    }

    // MARK: - Controls Overlay
    private var controlsOverlay: some View {
        VStack(spacing: 20) {
            // Animation controls
            if arManager.currentGarment != nil {
                animationControls
            }

            // Action buttons
            HStack(spacing: 20) {
                if arManager.currentGarment == nil {
                    Button(action: { showingGarmentPicker = true }) {
                        VStack {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 32))
                            Text("Add Garment")
                                .font(.caption)
                        }
                        .foregroundColor(.white)
                        .padding()
                        .background(.ultraThinMaterial)
                        .cornerRadius(16)
                    }
                } else {
                    Button(action: { showingFabricPicker = true }) {
                        VStack {
                            Image(systemName: "paintbrush.fill")
                                .font(.system(size: 24))
                            Text("Change Fabric")
                                .font(.caption)
                        }
                        .foregroundColor(.white)
                        .padding()
                        .background(.ultraThinMaterial)
                        .cornerRadius(12)
                    }

                    Button(action: removeGarment) {
                        VStack {
                            Image(systemName: "trash.fill")
                                .font(.system(size: 24))
                            Text("Remove")
                                .font(.caption)
                        }
                        .foregroundColor(.white)
                        .padding()
                        .background(.ultraThinMaterial)
                        .cornerRadius(12)
                    }
                }
            }
        }
        .padding(.bottom, 40)
        .padding(.horizontal)
    }

    // MARK: - Animation Controls
    private var animationControls: some View {
        HStack(spacing: 16) {
            AnimationButton(
                icon: "figure.stand",
                title: "Idle",
                isSelected: currentAnimation == .idle
            ) {
                currentAnimation = .idle
                arManager.playAnimation(.idle)
            }

            AnimationButton(
                icon: "figure.walk",
                title: "Walk",
                isSelected: currentAnimation == .walk
            ) {
                currentAnimation = .walk
                arManager.playAnimation(.walk)
            }

            AnimationButton(
                icon: "wind",
                title: "Wind",
                isSelected: currentAnimation == .wind
            ) {
                currentAnimation = .wind
                arManager.playAnimation(.wind)
            }

            AnimationButton(
                icon: "hand.raised.fill",
                title: "Pose",
                isSelected: currentAnimation == .pose
            ) {
                currentAnimation = .pose
                arManager.playAnimation(.pose)
            }
        }
        .padding()
        .background(.ultraThinMaterial)
        .cornerRadius(16)
    }

    // MARK: - Actions
    private func removeGarment() {
        arManager.currentGarment = nil
        arManager.garmentAnchor = nil
        selectedGarment = nil
    }

    private func captureSnapshot() {
        // TODO: Capture AR view snapshot
        print("Capture snapshot")
    }
}

// MARK: - Animation Button
struct AnimationButton: View {
    let icon: String
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 20))
                Text(title)
                    .font(.caption2)
            }
            .frame(width: 70, height: 60)
            .foregroundColor(isSelected ? .white : .primary)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isSelected ? Color.blue : Color.clear)
            )
        }
    }
}

// MARK: - AR View Container
struct ARViewContainer: UIViewRepresentable {
    let arManager: ARManager

    func makeUIView(context: Context) -> ARView {
        return arManager.setupARView()
    }

    func updateUIView(_ uiView: ARView, context: Context) {
        // Update view if needed
    }
}

// MARK: - Garment Picker View
struct GarmentPickerView: View {
    @Binding var selectedGarment: GarmentModel?
    @Environment(\.dismiss) var dismiss

    // Mock garments for prototype
    private let mockGarments: [GarmentModel] = [
        GarmentModel(
            id: UUID(),
            name: "T-Shirt",
            type: .tshirt,
            meshData: Data(),
            uvMapping: UVMapping(coordinates: [], scale: 1.0, offset: .zero),
            skeleton: nil,
            animations: [],
            thumbnail: UIImage(systemName: "tshirt")!.pngData()!
        ),
        GarmentModel(
            id: UUID(),
            name: "Dress",
            type: .dress,
            meshData: Data(),
            uvMapping: UVMapping(coordinates: [], scale: 1.0, offset: .zero),
            skeleton: nil,
            animations: [],
            thumbnail: UIImage(systemName: "tshirt")!.pngData()!
        ),
        GarmentModel(
            id: UUID(),
            name: "Pants",
            type: .pants,
            meshData: Data(),
            uvMapping: UVMapping(coordinates: [], scale: 1.0, offset: .zero),
            skeleton: nil,
            animations: [],
            thumbnail: UIImage(systemName: "tshirt")!.pngData()!
        ),
    ]

    var body: some View {
        NavigationView {
            ScrollView {
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 16) {
                    ForEach(mockGarments) { garment in
                        GarmentCard(garment: garment) {
                            selectedGarment = garment
                            dismiss()
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Select Garment")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Garment Card
struct GarmentCard: View {
    let garment: GarmentModel
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack {
                Image(systemName: "tshirt.fill")
                    .font(.system(size: 60))
                    .foregroundColor(.blue)
                    .frame(height: 120)

                Text(garment.name)
                    .font(.headline)

                Text(garment.type.rawValue)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(12)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Fabric Picker View
struct FabricPickerView: View {
    @EnvironmentObject var fabricLibrary: FabricLibrary
    @EnvironmentObject var arManager: ARManager
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationView {
            ScrollView {
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 16) {
                    ForEach(fabricLibrary.fabrics) { fabric in
                        FabricCard(fabric: fabric) {
                            if let garment = arManager.currentGarment {
                                arManager.applyFabric(fabric, to: garment)
                            }
                            dismiss()
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Select Fabric")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Fabric Card
struct FabricCard: View {
    let fabric: FabricScan
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                if let image = fabric.texture.albedoImage {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(height: 120)
                        .clipped()
                        .cornerRadius(8)
                }

                Text(fabric.metadata.name ?? "Unnamed")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .lineLimit(1)

                Text(fabric.properties.type.rawValue.capitalized)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(8)
            .background(Color(.systemGray6))
            .cornerRadius(12)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    VisualizationView()
        .environmentObject(ARManager())
        .environmentObject(FabricLibrary())
}
