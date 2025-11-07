//
//  LibraryView.swift
//  FabricFlow AR
//
//  Fabric library management interface
//

import SwiftUI

struct LibraryView: View {
    @EnvironmentObject var fabricLibrary: FabricLibrary
    @State private var searchText = ""
    @State private var selectedFilter: FilterType = .all
    @State private var showingDetail: FabricScan?

    enum FilterType: String, CaseIterable {
        case all = "All"
        case woven = "Woven"
        case knit = "Knit"
        case recent = "Recent"
    }

    var filteredFabrics: [FabricScan] {
        var fabrics = fabricLibrary.fabrics

        // Apply filter
        switch selectedFilter {
        case .all:
            break
        case .woven:
            fabrics = fabrics.filter { $0.properties.type == .woven }
        case .knit:
            fabrics = fabrics.filter { $0.properties.type == .knit }
        case .recent:
            fabrics = fabrics.sorted { $0.captureDate > $1.captureDate }
        }

        // Apply search
        if !searchText.isEmpty {
            fabrics = fabrics.filter { fabric in
                (fabric.metadata.name?.localizedCaseInsensitiveContains(searchText) ?? false) ||
                fabric.properties.type.rawValue.localizedCaseInsensitiveContains(searchText) ||
                fabric.metadata.tags.contains { $0.localizedCaseInsensitiveContains(searchText) }
            }
        }

        return fabrics
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Filters
                filterBar

                // Fabric grid
                if filteredFabrics.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        LazyVGrid(columns: [
                            GridItem(.flexible(), spacing: 16),
                            GridItem(.flexible(), spacing: 16)
                        ], spacing: 16) {
                            ForEach(filteredFabrics) { fabric in
                                FabricLibraryCard(fabric: fabric) {
                                    showingDetail = fabric
                                }
                            }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("Library")
            .navigationBarTitleDisplayMode(.large)
            .searchable(text: $searchText, prompt: "Search fabrics")
            .sheet(item: $showingDetail) { fabric in
                FabricDetailView(fabric: fabric)
            }
        }
    }

    // MARK: - Filter Bar
    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(FilterType.allCases, id: \.self) { filter in
                    FilterChip(
                        title: filter.rawValue,
                        isSelected: selectedFilter == filter
                    ) {
                        selectedFilter = filter
                    }
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 12)
        }
        .background(Color(.systemBackground))
    }

    // MARK: - Empty State
    private var emptyState: some View {
        VStack(spacing: 20) {
            Image(systemName: "square.stack.3d.up.slash")
                .font(.system(size: 60))
                .foregroundColor(.gray)

            Text("No Fabrics Yet")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Capture your first fabric to get started")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }
}

// MARK: - Filter Chip
struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline)
                .fontWeight(.medium)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(
                    Capsule()
                        .fill(isSelected ? Color.blue : Color(.systemGray5))
                )
                .foregroundColor(isSelected ? .white : .primary)
        }
    }
}

// MARK: - Fabric Library Card
struct FabricLibraryCard: View {
    let fabric: FabricScan
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                // Fabric image
                if let image = fabric.texture.albedoImage {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(height: 150)
                        .clipped()
                        .cornerRadius(12)
                } else {
                    Rectangle()
                        .fill(Color.gray.opacity(0.3))
                        .frame(height: 150)
                        .cornerRadius(12)
                        .overlay(
                            Image(systemName: "photo")
                                .font(.largeTitle)
                                .foregroundColor(.gray)
                        )
                }

                // Fabric info
                VStack(alignment: .leading, spacing: 4) {
                    Text(fabric.metadata.name ?? "Unnamed Fabric")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .lineLimit(1)

                    HStack {
                        Label(fabric.properties.type.rawValue.capitalized, systemImage: "tag")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        Spacer()

                        Text("\(Int(fabric.properties.weight))g")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .padding(.horizontal, 4)
            }
            .padding(8)
            .background(Color(.systemGray6))
            .cornerRadius(16)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Fabric Detail View
struct FabricDetailView: View {
    let fabric: FabricScan
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var arManager: ARManager

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // Fabric image
                    if let image = fabric.texture.albedoImage {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .cornerRadius(12)
                    }

                    // Properties
                    propertiesSection

                    // Textures
                    texturesSection

                    // Metadata
                    metadataSection

                    // Actions
                    actionsSection
                }
                .padding()
            }
            .navigationTitle(fabric.metadata.name ?? "Fabric Details")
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

    private var propertiesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Properties")
                .font(.headline)

            VStack(spacing: 8) {
                DetailRow(label: "Type", value: fabric.properties.type.rawValue.capitalized)
                DetailRow(label: "Weight", value: "\(Int(fabric.properties.weight)) g/m²")
                DetailRow(label: "Stretch", value: "\(Int(fabric.properties.stretch * 100))%")
                DetailRow(label: "Drape", value: "\(Int(fabric.properties.drape * 100))%")
                DetailRow(label: "Thickness", value: String(format: "%.2f mm", fabric.properties.thickness))
                DetailRow(label: "Roughness", value: String(format: "%.2f", fabric.properties.roughness))
            }
        }
    }

    private var texturesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Textures")
                .font(.headline)

            HStack(spacing: 12) {
                TexturePreview(title: "Albedo", image: fabric.texture.albedoImage)
                TexturePreview(title: "Normal", image: fabric.texture.normalImage)
                TexturePreview(title: "Roughness", image: fabric.texture.roughnessImage)
            }
        }
    }

    private var metadataSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Metadata")
                .font(.headline)

            VStack(spacing: 8) {
                DetailRow(label: "Captured", value: fabric.captureDate.formatted(date: .abbreviated, time: .shortened))
                DetailRow(label: "Mode", value: fabric.captureMode.rawValue.capitalized)
                DetailRow(label: "Confidence", value: "\(Int(fabric.properties.confidence * 100))%")

                if !fabric.metadata.tags.isEmpty {
                    HStack {
                        Text("Tags")
                            .foregroundColor(.secondary)
                        Spacer()
                        HStack {
                            ForEach(fabric.metadata.tags, id: \.self) { tag in
                                Text(tag)
                                    .font(.caption)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.blue.opacity(0.1))
                                    .foregroundColor(.blue)
                                    .cornerRadius(8)
                            }
                        }
                    }
                }
            }
        }
    }

    private var actionsSection: some View {
        VStack(spacing: 12) {
            Button(action: {
                // Apply to AR
                dismiss()
                // Switch to visualize tab and apply fabric
            }) {
                Label("Visualize in AR", systemImage: "arkit")
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .cornerRadius(12)
            }

            Button(action: {
                // Export to CLO3D
                Task {
                    // TODO: Implement export
                }
            }) {
                Label("Export to CLO3D", systemImage: "square.and.arrow.up")
                    .font(.headline)
                    .foregroundColor(.blue)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(12)
            }
        }
    }
}

// MARK: - Detail Row
struct DetailRow: View {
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
    }
}

// MARK: - Texture Preview
struct TexturePreview: View {
    let title: String
    let image: UIImage?

    var body: some View {
        VStack(spacing: 4) {
            if let image = image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 80, height: 80)
                    .clipped()
                    .cornerRadius(8)
            } else {
                Rectangle()
                    .fill(Color.gray.opacity(0.3))
                    .frame(width: 80, height: 80)
                    .cornerRadius(8)
            }

            Text(title)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
    }
}

#Preview {
    LibraryView()
        .environmentObject(FabricLibrary())
}
