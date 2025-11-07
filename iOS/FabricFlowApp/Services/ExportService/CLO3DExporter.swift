//
//  CLO3DExporter.swift
//  FabricFlow AR
//
//  CLO3D .zfab format export service
//

import Foundation
import UIKit

class CLO3DExporter {

    // MARK: - Export Fabric to .zfab
    func exportFabric(_ fabric: FabricScan, to url: URL) async throws {
        // Create temporary directory for packaging
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)

        try FileManager.default.createDirectory(
            at: tempDir,
            withIntermediateDirectories: true
        )

        defer {
            try? FileManager.default.removeItem(at: tempDir)
        }

        // 1. Export textures
        try await exportTextures(fabric.texture, to: tempDir)

        // 2. Generate fabric JSON
        let fabricJSON = generateFabricJSON(fabric: fabric)
        let jsonPath = tempDir.appendingPathComponent("fabric.jfab")
        try fabricJSON.write(to: jsonPath, atomically: true, encoding: .utf8)

        // 3. Create .zfab (ZIP archive)
        try await createZipArchive(from: tempDir, to: url)
    }

    // MARK: - Export Multiple Fabrics
    func exportFabrics(_ fabrics: [FabricScan], to url: URL) async throws {
        for (index, fabric) in fabrics.enumerated() {
            let fabricURL = url.deletingLastPathComponent()
                .appendingPathComponent("\(fabric.metadata.name ?? "Fabric_\(index)")").appendingPathExtension("zfab")

            try await exportFabric(fabric, to: fabricURL)
        }
    }

    // MARK: - Export to CLO3D Project
    func exportToCLO3DProject(
        fabrics: [FabricScan],
        garment: GarmentModel?,
        to url: URL
    ) async throws {
        // Create complete CLO3D project file (.zprj)
        // This would include patterns, fabrics, and configuration

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)

        try FileManager.default.createDirectory(
            at: tempDir,
            withIntermediateDirectories: true
        )

        defer {
            try? FileManager.default.removeItem(at: tempDir)
        }

        // Export all fabrics
        let fabricsDir = tempDir.appendingPathComponent("Fabrics")
        try FileManager.default.createDirectory(at: fabricsDir, withIntermediateDirectories: true)

        for fabric in fabrics {
            let fabricPath = fabricsDir.appendingPathComponent("\(fabric.id.uuidString).zfab")
            try await exportFabric(fabric, to: fabricPath)
        }

        // Generate project file
        let projectJSON = generateProjectJSON(fabrics: fabrics, garment: garment)
        let projectPath = tempDir.appendingPathComponent("project.json")
        try projectJSON.write(to: projectPath, atomically: true, encoding: .utf8)

        // Create .zprj archive
        try await createZipArchive(from: tempDir, to: url)
    }

    // MARK: - Texture Export
    private func exportTextures(_ texture: FabricTexture, to directory: URL) async throws {
        let texturesDir = directory.appendingPathComponent("Textures")
        try FileManager.default.createDirectory(
            at: texturesDir,
            withIntermediateDirectories: true
        )

        // Export albedo
        let albedoPath = texturesDir.appendingPathComponent("albedo.png")
        try texture.albedo.write(to: albedoPath)

        // Export normal
        let normalPath = texturesDir.appendingPathComponent("normal.png")
        try texture.normal.write(to: normalPath)

        // Export roughness
        let roughnessPath = texturesDir.appendingPathComponent("roughness.png")
        try texture.roughness.write(to: roughnessPath)

        // Export metallic if available
        if let metallic = texture.metallic {
            let metallicPath = texturesDir.appendingPathComponent("metallic.png")
            try metallic.write(to: metallicPath)
        }

        // Export AO if available
        if let ao = texture.ambientOcclusion {
            let aoPath = texturesDir.appendingPathComponent("ao.png")
            try ao.write(to: aoPath)
        }
    }

    // MARK: - Generate Fabric JSON
    private func generateFabricJSON(fabric: FabricScan) -> String {
        let props = fabric.properties

        let json: [String: Any] = [
            "version": "7.0",
            "format": "CLO3D Fabric",
            "metadata": [
                "name": fabric.metadata.name ?? "Fabric \(fabric.id.uuidString.prefix(8))",
                "source": "FabricFlow AR",
                "capture_date": ISO8601DateFormatter().string(from: fabric.captureDate),
                "capture_mode": fabric.captureMode.rawValue,
                "confidence": props.confidence,
                "supplier": fabric.metadata.supplier ?? "",
                "composition": fabric.metadata.composition ?? "",
                "tags": fabric.metadata.tags
            ],
            "type": props.type.rawValue,
            "physical_properties": [
                "weight": props.weight,
                "thickness": props.thickness,
                "density": props.density,
                "stretch_weft": props.stretchWeft,
                "stretch_warp": props.stretchWarp,
                "shear_weft": props.shearWeft,
                "shear_warp": props.shearWarp,
                "bending_weft": props.bendingWeft,
                "bending_warp": props.bendingWarp,
                "friction": props.friction,
                "air_drag": 0.01,
                "compression": 0.1
            ],
            "appearance": [
                "base_color": [
                    "type": "texture",
                    "path": "Textures/albedo.png",
                    "tiling": [
                        "u": 1.0,
                        "v": 1.0
                    ]
                ],
                "normal": [
                    "type": "texture",
                    "path": "Textures/normal.png",
                    "intensity": 1.0,
                    "flip_y": false
                ],
                "roughness": [
                    "type": "texture",
                    "path": "Textures/roughness.png",
                    "value": props.roughness
                ],
                "metalness": [
                    "type": "constant",
                    "value": 0.0
                ],
                "opacity": [
                    "type": "constant",
                    "value": 1.0 - props.transparency
                ],
                "specular": [
                    "type": "constant",
                    "value": 0.5
                ]
            ],
            "uv_mapping": [
                "scale": [
                    100.0, // mm per texture tile
                    100.0
                ],
                "offset": [0.0, 0.0],
                "rotation": 0.0
            ],
            "rendering": [
                "two_sided": true,
                "cast_shadows": true,
                "receive_shadows": true
            ]
        ]

        let jsonData = try! JSONSerialization.data(
            withJSONObject: json,
            options: [.prettyPrinted, .sortedKeys]
        )

        return String(data: jsonData, encoding: .utf8)!
    }

    // MARK: - Generate Project JSON
    private func generateProjectJSON(
        fabrics: [FabricScan],
        garment: GarmentModel?
    ) -> String {
        let json: [String: Any] = [
            "version": "1.0",
            "application": "FabricFlow AR",
            "created_date": ISO8601DateFormatter().string(from: Date()),
            "fabrics": fabrics.map { fabric in
                [
                    "id": fabric.id.uuidString,
                    "name": fabric.metadata.name ?? "Unnamed",
                    "file": "Fabrics/\(fabric.id.uuidString).zfab"
                ]
            },
            "garment": garment.map { g in
                [
                    "name": g.name,
                    "type": g.type.rawValue
                ]
            } ?? NSNull()
        ]

        let jsonData = try! JSONSerialization.data(
            withJSONObject: json,
            options: [.prettyPrinted, .sortedKeys]
        )

        return String(data: jsonData, encoding: .utf8)!
    }

    // MARK: - ZIP Creation
    private func createZipArchive(from sourceDir: URL, to destinationURL: URL) async throws {
        // For prototype: simplified zip creation
        // In production: use proper ZIP library (e.g., ZIPFoundation)

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/zip")
        process.arguments = [
            "-r",
            destinationURL.path,
            "."
        ]
        process.currentDirectoryURL = sourceDir

        try process.run()
        process.waitUntilExit()

        guard process.terminationStatus == 0 else {
            throw ExportError.zipCreationFailed
        }
    }

    // MARK: - Quick Export (Image + JSON)
    func quickExport(_ fabric: FabricScan) async throws -> (image: Data, json: Data) {
        // Export just the essentials for quick sharing
        let jsonString = generateFabricJSON(fabric: fabric)
        let jsonData = jsonString.data(using: .utf8)!

        return (image: fabric.texture.albedo, json: jsonData)
    }

    // MARK: - Export Validation
    func validateExport(at url: URL) throws -> Bool {
        // Validate that the exported file is properly formatted
        // Check file exists
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw ExportError.fileNotFound
        }

        // Check file size
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        guard let fileSize = attributes[.size] as? Int, fileSize > 0 else {
            throw ExportError.invalidFileSize
        }

        return true
    }
}

// MARK: - Export Errors
enum ExportError: LocalizedError {
    case textureExportFailed
    case jsonGenerationFailed
    case zipCreationFailed
    case fileNotFound
    case invalidFileSize
    case exportFailed(String)

    var errorDescription: String? {
        switch self {
        case .textureExportFailed:
            return "Failed to export texture files"
        case .jsonGenerationFailed:
            return "Failed to generate fabric JSON"
        case .zipCreationFailed:
            return "Failed to create ZIP archive"
        case .fileNotFound:
            return "Export file not found"
        case .invalidFileSize:
            return "Export file has invalid size"
        case .exportFailed(let message):
            return "Export failed: \(message)"
        }
    }
}
