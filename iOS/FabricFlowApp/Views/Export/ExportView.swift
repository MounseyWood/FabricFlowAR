//
//  ExportView.swift
//  FabricFlow AR
//
//  Export interface for CLO3D and other formats
//

import SwiftUI

struct ExportView: View {
    @EnvironmentObject var fabricLibrary: FabricLibrary
    @State private var selectedFabrics: Set<UUID> = []
    @State private var exportFormat: ExportFormat = .clo3d
    @State private var isExporting = false
    @State private var exportCompleted = false
    @State private var exportError: String?

    enum ExportFormat: String, CaseIterable {
        case clo3d = "CLO3D (.zfab)"
        case usd = "USD (Universal)"
        case images = "Images (PNG)"
        case json = "JSON Data"
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                if fabricLibrary.fabrics.isEmpty {
                    emptyState
                } else {
                    // Fabric selection
                    fabricSelectionList

                    Divider()

                    // Export options
                    exportOptions

                    // Export button
                    exportButton
                }
            }
            .navigationTitle("Export")
            .navigationBarTitleDisplayMode(.large)
            .alert("Export Complete", isPresented: $exportCompleted) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("Your fabrics have been exported successfully.")
            }
            .alert("Export Error", isPresented: .init(
                get: { exportError != nil },
                set: { if !$0 { exportError = nil } }
            )) {
                Button("OK", role: .cancel) { exportError = nil }
            } message: {
                Text(exportError ?? "Unknown error")
            }
        }
    }

    // MARK: - Empty State
    private var emptyState: some View {
        VStack(spacing: 20) {
            Image(systemName: "square.and.arrow.up.trianglebadge.exclamationmark")
                .font(.system(size: 60))
                .foregroundColor(.gray)

            Text("No Fabrics to Export")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Capture fabrics to export them to CLO3D")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }

    // MARK: - Fabric Selection List
    private var fabricSelectionList: some View {
        ScrollView {
            VStack(spacing: 0) {
                // Select all button
                HStack {
                    Button(action: toggleSelectAll) {
                        Text(selectedFabrics.count == fabricLibrary.fabrics.count ? "Deselect All" : "Select All")
                            .font(.subheadline)
                            .foregroundColor(.blue)
                    }
                    Spacer()
                    Text("\(selectedFabrics.count) selected")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding()

                // Fabric list
                ForEach(fabricLibrary.fabrics) { fabric in
                    ExportFabricRow(
                        fabric: fabric,
                        isSelected: selectedFabrics.contains(fabric.id)
                    ) {
                        toggleSelection(fabric.id)
                    }
                }
            }
        }
    }

    // MARK: - Export Options
    private var exportOptions: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Export Format")
                .font(.headline)
                .padding(.horizontal)

            ForEach(ExportFormat.allCases, id: \.self) { format in
                Button(action: { exportFormat = format }) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(format.rawValue)
                                .font(.body)
                                .foregroundColor(.primary)

                            Text(formatDescription(format))
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }

                        Spacer()

                        if exportFormat == format {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.blue)
                        } else {
                            Image(systemName: "circle")
                                .foregroundColor(.gray)
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                }
                .buttonStyle(.plain)
                .padding(.horizontal)
            }
        }
        .padding(.vertical)
    }

    // MARK: - Export Button
    private var exportButton: some View {
        Button(action: performExport) {
            HStack {
                if isExporting {
                    ProgressView()
                        .tint(.white)
                } else {
                    Image(systemName: "square.and.arrow.up")
                }
                Text(isExporting ? "Exporting..." : "Export \(selectedFabrics.count) Fabric\(selectedFabrics.count == 1 ? "" : "s")")
            }
            .font(.headline)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding()
            .background(selectedFabrics.isEmpty || isExporting ? Color.gray : Color.blue)
            .cornerRadius(12)
        }
        .disabled(selectedFabrics.isEmpty || isExporting)
        .padding()
    }

    // MARK: - Helper Methods
    private func toggleSelectAll() {
        if selectedFabrics.count == fabricLibrary.fabrics.count {
            selectedFabrics.removeAll()
        } else {
            selectedFabrics = Set(fabricLibrary.fabrics.map { $0.id })
        }
    }

    private func toggleSelection(_ id: UUID) {
        if selectedFabrics.contains(id) {
            selectedFabrics.remove(id)
        } else {
            selectedFabrics.insert(id)
        }
    }

    private func formatDescription(_ format: ExportFormat) -> String {
        switch format {
        case .clo3d:
            return "For use in CLO3D with full material properties"
        case .usd:
            return "Universal format for Unreal Engine and other 3D apps"
        case .images:
            return "Export texture maps as individual PNG files"
        case .json:
            return "Export fabric data as JSON for custom workflows"
        }
    }

    private func performExport() {
        guard !selectedFabrics.isEmpty else { return }

        isExporting = true

        Task {
            do {
                let fabricsToExport = fabricLibrary.fabrics.filter { selectedFabrics.contains($0.id) }
                let exporter = CLO3DExporter()

                // Get export URL
                let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                let exportURL = documentsURL.appendingPathComponent("FabricFlowExports")

                // Create export directory
                try? FileManager.default.createDirectory(at: exportURL, withIntermediateDirectories: true)

                switch exportFormat {
                case .clo3d:
                    for fabric in fabricsToExport {
                        let fabricURL = exportURL.appendingPathComponent("\(fabric.metadata.name ?? fabric.id.uuidString).zfab")
                        try await exporter.exportFabric(fabric, to: fabricURL)
                    }

                case .usd:
                    // TODO: Implement USD export
                    break

                case .images:
                    for fabric in fabricsToExport {
                        let fabricDir = exportURL.appendingPathComponent(fabric.metadata.name ?? fabric.id.uuidString)
                        try? FileManager.default.createDirectory(at: fabricDir, withIntermediateDirectories: true)

                        try fabric.texture.albedo.write(to: fabricDir.appendingPathComponent("albedo.png"))
                        try fabric.texture.normal.write(to: fabricDir.appendingPathComponent("normal.png"))
                        try fabric.texture.roughness.write(to: fabricDir.appendingPathComponent("roughness.png"))
                    }

                case .json:
                    for fabric in fabricsToExport {
                        let jsonURL = exportURL.appendingPathComponent("\(fabric.metadata.name ?? fabric.id.uuidString).json")
                        let encoder = JSONEncoder()
                        encoder.outputFormatting = .prettyPrinted
                        let data = try encoder.encode(fabric)
                        try data.write(to: jsonURL)
                    }
                }

                await MainActor.run {
                    isExporting = false
                    exportCompleted = true
                    selectedFabrics.removeAll()
                }

            } catch {
                await MainActor.run {
                    isExporting = false
                    exportError = error.localizedDescription
                }
            }
        }
    }
}

// MARK: - Export Fabric Row
struct ExportFabricRow: View {
    let fabric: FabricScan
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                // Selection indicator
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(isSelected ? .blue : .gray)
                    .font(.title3)

                // Fabric thumbnail
                if let image = fabric.texture.albedoImage {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 60, height: 60)
                        .clipped()
                        .cornerRadius(8)
                }

                // Fabric info
                VStack(alignment: .leading, spacing: 4) {
                    Text(fabric.metadata.name ?? "Unnamed Fabric")
                        .font(.body)
                        .fontWeight(.medium)

                    HStack {
                        Text(fabric.properties.type.rawValue.capitalized)
                            .font(.caption)
                            .foregroundColor(.secondary)

                        Text("•")
                            .foregroundColor(.secondary)

                        Text("\(Int(fabric.properties.weight))g/m²")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                Spacer()
            }
            .padding()
            .background(isSelected ? Color.blue.opacity(0.1) : Color.clear)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    ExportView()
        .environmentObject(FabricLibrary())
}
