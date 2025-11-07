//
//  FabricLibrary.swift
//  FabricFlow AR
//
//  Fabric collection management and persistence
//

import Foundation
import Combine

class FabricLibrary: ObservableObject {
    @Published var fabrics: [FabricScan] = []

    private let fileManager = FileManager.default
    private let libraryDirectory: URL

    init() {
        // Set up library directory
        let documentsURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        libraryDirectory = documentsURL.appendingPathComponent("FabricLibrary")

        // Create directory if needed
        try? fileManager.createDirectory(at: libraryDirectory, withIntermediateDirectories: true)

        // Load existing fabrics
        loadFabrics()

        // Add mock fabrics for prototype
        if fabrics.isEmpty {
            loadMockFabrics()
        }
    }

    // MARK: - Library Management

    func addFabric(_ fabric: FabricScan) {
        fabrics.append(fabric)
        saveFabric(fabric)
    }

    func removeFabric(_ fabric: FabricScan) {
        fabrics.removeAll { $0.id == fabric.id }
        deleteFabric(fabric)
    }

    func updateFabric(_ fabric: FabricScan) {
        if let index = fabrics.firstIndex(where: { $0.id == fabric.id }) {
            fabrics[index] = fabric
            saveFabric(fabric)
        }
    }

    func getFabric(id: UUID) -> FabricScan? {
        fabrics.first { $0.id == id }
    }

    func clearLibrary() {
        fabrics.removeAll()
        try? fileManager.removeItem(at: libraryDirectory)
        try? fileManager.createDirectory(at: libraryDirectory, withIntermediateDirectories: true)
    }

    // MARK: - Persistence

    private func saveFabric(_ fabric: FabricScan) {
        let fabricURL = libraryDirectory.appendingPathComponent("\(fabric.id.uuidString).json")

        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = .prettyPrinted
            let data = try encoder.encode(fabric)
            try data.write(to: fabricURL)
        } catch {
            print("Error saving fabric: \(error)")
        }
    }

    private func loadFabrics() {
        do {
            let fileURLs = try fileManager.contentsOfDirectory(
                at: libraryDirectory,
                includingPropertiesForKeys: nil
            )

            let decoder = JSONDecoder()

            for fileURL in fileURLs where fileURL.pathExtension == "json" {
                if let data = try? Data(contentsOf: fileURL),
                   let fabric = try? decoder.decode(FabricScan.self, from: data) {
                    fabrics.append(fabric)
                }
            }

            // Sort by capture date (newest first)
            fabrics.sort { $0.captureDate > $1.captureDate }

        } catch {
            print("Error loading fabrics: \(error)")
        }
    }

    private func deleteFabric(_ fabric: FabricScan) {
        let fabricURL = libraryDirectory.appendingPathComponent("\(fabric.id.uuidString).json")
        try? fileManager.removeItem(at: fabricURL)
    }

    // MARK: - Search & Filter

    func searchFabrics(query: String) -> [FabricScan] {
        guard !query.isEmpty else { return fabrics }

        return fabrics.filter { fabric in
            (fabric.metadata.name?.localizedCaseInsensitiveContains(query) ?? false) ||
            fabric.properties.type.rawValue.localizedCaseInsensitiveContains(query) ||
            fabric.metadata.tags.contains { $0.localizedCaseInsensitiveContains(query) }
        }
    }

    func filterFabrics(by type: FabricProperties.FabricType) -> [FabricScan] {
        fabrics.filter { $0.properties.type == type }
    }

    func getRecentFabrics(count: Int = 10) -> [FabricScan] {
        Array(fabrics.prefix(count))
    }

    // MARK: - Statistics

    var totalFabrics: Int {
        fabrics.count
    }

    var fabricTypes: [FabricProperties.FabricType: Int] {
        var types: [FabricProperties.FabricType: Int] = [:]
        for fabric in fabrics {
            types[fabric.properties.type, default: 0] += 1
        }
        return types
    }

    var totalStorageSize: Int64 {
        var size: Int64 = 0
        do {
            let fileURLs = try fileManager.contentsOfDirectory(
                at: libraryDirectory,
                includingPropertiesForKeys: [.fileSizeKey]
            )

            for fileURL in fileURLs {
                let resources = try fileURL.resourceValues(forKeys: [.fileSizeKey])
                size += Int64(resources.fileSize ?? 0)
            }
        } catch {
            print("Error calculating storage size: \(error)")
        }
        return size
    }

    // MARK: - Mock Data

    private func loadMockFabrics() {
        // Create some mock fabrics for prototype demonstration
        let mockFabrics = [
            createMockFabric(
                name: "Blue Denim",
                type: .denim,
                color: UIColor.blue,
                weight: 320
            ),
            createMockFabric(
                name: "Cotton Jersey",
                type: .knit,
                color: UIColor.white,
                weight: 180
            ),
            createMockFabric(
                name: "Silk Charmeuse",
                type: .silk,
                color: UIColor.systemPink,
                weight: 95
            ),
            createMockFabric(
                name: "Wool Tweed",
                type: .wool,
                color: UIColor.brown,
                weight: 280
            ),
            createMockFabric(
                name: "Linen Canvas",
                type: .linen,
                color: UIColor(red: 0.95, green: 0.95, blue: 0.9, alpha: 1.0),
                weight: 240
            ),
        ]

        for fabric in mockFabrics {
            addFabric(fabric)
        }
    }

    private func createMockFabric(
        name: String,
        type: FabricProperties.FabricType,
        color: UIColor,
        weight: Float
    ) -> FabricScan {
        // Create solid color texture
        let size = CGSize(width: 512, height: 512)
        let albedo = UIImage.solidColor(color: color, size: size)!.pngData()!
        let normal = UIImage.solidColor(
            color: UIColor(red: 0.5, green: 0.5, blue: 1.0, alpha: 1.0),
            size: size
        )!.pngData()!
        let roughness = UIImage.solidColor(color: .gray, size: size)!.pngData()!

        let texture = FabricTexture(
            albedo: albedo,
            normal: normal,
            roughness: roughness,
            metallic: nil,
            ambientOcclusion: nil,
            colorProfile: ColorProfile(
                histogram: Array(repeating: 0.1, count: 256),
                dominantColors: [extractRGB(from: color)],
                averageColor: extractRGB(from: color),
                saturation: 0.7,
                brightness: 0.5
            ),
            pattern: nil
        )

        let properties = FabricProperties(
            type: type,
            weight: weight,
            stretch: type == .knit ? 0.6 : 0.2,
            drape: type == .silk ? 0.9 : (type == .denim ? 0.3 : 0.6),
            thickness: weight / 200.0,
            roughness: type == .silk ? 0.1 : (type == .denim ? 0.7 : 0.5),
            transparency: type == .silk ? 0.2 : 0.0,
            confidence: 0.85
        )

        return FabricScan(
            id: UUID(),
            captureDate: Date().addingTimeInterval(-Double.random(in: 0...864000)), // Random within 10 days
            captureMode: .photo,
            texture: texture,
            properties: properties,
            depthData: nil,
            metadata: FabricMetadata(
                name: name,
                supplier: nil,
                price: nil,
                composition: nil,
                notes: "Sample fabric for demonstration",
                tags: [type.rawValue, "\(Int(weight))g"],
                captureLocation: nil,
                environmentalImpact: nil
            )
        )
    }

    private func extractRGB(from color: UIColor) -> RGBColor {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        color.getRed(&r, green: &g, blue: &b, alpha: &a)
        return RGBColor(r: Float(r), g: Float(g), b: Float(b))
    }
}
