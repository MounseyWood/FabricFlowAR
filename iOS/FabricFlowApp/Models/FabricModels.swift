//
//  FabricModels.swift
//  FabricFlow AR
//
//  Core data models for fabric representation
//

import Foundation
import UIKit
import simd

// MARK: - Fabric Scan
struct FabricScan: Identifiable, Codable {
    let id: UUID
    let captureDate: Date
    let captureMode: CaptureMode
    var texture: FabricTexture
    var properties: FabricProperties
    var depthData: PointCloud?
    var metadata: FabricMetadata

    enum CaptureMode: String, Codable {
        case photo = "photo"
        case lidar = "lidar"
        case video = "video"
    }
}

// MARK: - Fabric Texture
struct FabricTexture: Codable {
    var albedo: Data // PNG data
    var normal: Data // PNG data
    var roughness: Data // PNG data
    var metallic: Data? // Optional PNG data
    var ambientOcclusion: Data? // Optional PNG data
    var colorProfile: ColorProfile
    var pattern: PatternInfo?

    // Helper to convert Data to UIImage
    var albedoImage: UIImage? {
        UIImage(data: albedo)
    }

    var normalImage: UIImage? {
        UIImage(data: normal)
    }

    var roughnessImage: UIImage? {
        UIImage(data: roughness)
    }
}

// MARK: - Color Profile
struct ColorProfile: Codable {
    var histogram: [Float] // Color distribution
    var dominantColors: [RGBColor]
    var averageColor: RGBColor
    var saturation: Float
    var brightness: Float
}

struct RGBColor: Codable {
    var r: Float
    var g: Float
    var b: Float

    var uiColor: UIColor {
        UIColor(red: CGFloat(r), green: CGFloat(g), blue: CGFloat(b), alpha: 1.0)
    }
}

// MARK: - Pattern Info
struct PatternInfo: Codable {
    var type: PatternType
    var scale: Float // mm
    var repeat: (x: Float, y: Float)
    var confidence: Float

    enum PatternType: String, Codable {
        case solid
        case stripe
        case check
        case floral
        case geometric
        case abstract
        case print
    }
}

// MARK: - Fabric Properties
struct FabricProperties: Codable, Equatable {
    var type: FabricType
    var weight: Float // g/m²
    var stretch: Float // 0-1 (percentage as decimal)
    var drape: Float // 0-1 (0=stiff, 1=fluid)
    var thickness: Float // mm
    var roughness: Float // 0-1 (PBR roughness)
    var transparency: Float // 0-1
    var confidence: Float // ML confidence 0-1

    // CLO3D specific properties
    var stretchWeft: Float { stretch }
    var stretchWarp: Float { stretch * 0.9 }
    var shearWeft: Float { (1.0 - drape) * 200.0 } // N/m
    var shearWarp: Float { shearWeft * 0.9 }
    var bendingWeft: Float { pow(thickness, 3) * (1.0 - drape) * 10.0 } // N⋅mm²/m
    var bendingWarp: Float { bendingWeft * 1.1 }
    var density: Float { weight * 0.001 } // g/cm³
    var friction: Float { 0.3 }

    enum FabricType: String, Codable {
        case woven = "woven"
        case knit = "knit"
        case denim = "denim"
        case silk = "silk"
        case leather = "leather"
        case cotton = "cotton"
        case wool = "wool"
        case synthetic = "synthetic"
        case linen = "linen"
        case velvet = "velvet"
    }
}

// MARK: - Fabric Metadata
struct FabricMetadata: Codable {
    var name: String?
    var supplier: String?
    var price: Float?
    var composition: String?
    var notes: String?
    var tags: [String]
    var captureLocation: String?
    var environmentalImpact: Float? // 0-1 sustainability score

    init(name: String? = nil,
         supplier: String? = nil,
         price: Float? = nil,
         composition: String? = nil,
         notes: String? = nil,
         tags: [String] = [],
         captureLocation: String? = nil,
         environmentalImpact: Float? = nil) {
        self.name = name
        self.supplier = supplier
        self.price = price
        self.composition = composition
        self.notes = notes
        self.tags = tags
        self.captureLocation = captureLocation
        self.environmentalImpact = environmentalImpact
    }
}

// MARK: - Point Cloud
struct PointCloud: Codable {
    var points: [SIMD3<Float>]
    var normals: [SIMD3<Float>]?
    var colors: [SIMD3<Float>]?

    var pointCount: Int {
        points.count
    }
}

// MARK: - Garment Model
struct GarmentModel: Identifiable, Codable {
    let id: UUID
    var name: String
    var type: GarmentType
    var meshData: Data // OBJ or custom format
    var uvMapping: UVMapping
    var skeleton: Skeleton?
    var animations: [Animation]
    var thumbnail: Data // PNG data

    enum GarmentType: String, Codable {
        case tshirt = "T-Shirt"
        case dress = "Dress"
        case pants = "Pants"
        case jacket = "Jacket"
        case skirt = "Skirt"
        case shirt = "Shirt"
        case shorts = "Shorts"
        case sweater = "Sweater"
    }
}

// MARK: - UV Mapping
struct UVMapping: Codable {
    var coordinates: [SIMD2<Float>]
    var scale: Float
    var offset: SIMD2<Float>
}

// MARK: - Skeleton & Animation
struct Skeleton: Codable {
    var joints: [Joint]
    var hierarchy: [Int: [Int]] // Parent: [Children]
}

struct Joint: Codable {
    let id: Int
    var name: String
    var position: SIMD3<Float>
    var rotation: simd_quatf
}

struct Animation: Identifiable, Codable {
    let id: UUID
    var name: String
    var type: AnimationType
    var duration: Float // seconds
    var keyframes: [Keyframe]

    enum AnimationType: String, Codable {
        case idle = "idle"
        case walk = "walk"
        case run = "run"
        case pose = "pose"
        case wind = "wind"
    }
}

struct Keyframe: Codable {
    var time: Float // seconds
    var jointTransforms: [Int: Transform] // JointID: Transform
}

struct Transform: Codable {
    var position: SIMD3<Float>
    var rotation: simd_quatf
    var scale: SIMD3<Float>
}

// MARK: - Mock Data for Testing
extension FabricScan {
    static func mock() -> FabricScan {
        FabricScan(
            id: UUID(),
            captureDate: Date(),
            captureMode: .photo,
            texture: .mock(),
            properties: .mock(),
            depthData: nil,
            metadata: FabricMetadata(name: "Sample Fabric", tags: ["cotton", "blue"])
        )
    }
}

extension FabricTexture {
    static func mock() -> FabricTexture {
        // Create simple 1x1 colored images for testing
        let albedo = UIImage.solidColor(color: .blue, size: CGSize(width: 512, height: 512))!.pngData()!
        let normal = UIImage.solidColor(color: .init(red: 0.5, green: 0.5, blue: 1.0, alpha: 1.0), size: CGSize(width: 512, height: 512))!.pngData()!
        let roughness = UIImage.solidColor(color: .gray, size: CGSize(width: 512, height: 512))!.pngData()!

        return FabricTexture(
            albedo: albedo,
            normal: normal,
            roughness: roughness,
            metallic: nil,
            ambientOcclusion: nil,
            colorProfile: ColorProfile(
                histogram: Array(repeating: 0.1, count: 256),
                dominantColors: [RGBColor(r: 0.2, g: 0.3, b: 0.8)],
                averageColor: RGBColor(r: 0.2, g: 0.3, b: 0.8),
                saturation: 0.7,
                brightness: 0.5
            ),
            pattern: nil
        )
    }
}

extension FabricProperties {
    static func mock() -> FabricProperties {
        FabricProperties(
            type: .cotton,
            weight: 150.0,
            stretch: 0.3,
            drape: 0.6,
            thickness: 0.5,
            roughness: 0.5,
            transparency: 0.0,
            confidence: 0.85
        )
    }
}

// MARK: - UIImage Helper
extension UIImage {
    static func solidColor(color: UIColor, size: CGSize) -> UIImage? {
        let rect = CGRect(origin: .zero, size: size)
        UIGraphicsBeginImageContextWithOptions(size, false, 0)
        color.setFill()
        UIRectFill(rect)
        let image = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return image
    }
}
