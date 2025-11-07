//
//  MLInferenceService.swift
//  FabricFlow AR
//
//  Machine learning service for fabric property estimation
//  CoreML integration for on-device inference
//

import Foundation
import CoreML
import Vision
import CoreImage
import UIKit

class MLInferenceService {

    // MARK: - Property Estimation (Photo)
    func estimateProperties(from image: CIImage) async throws -> FabricProperties {
        // For prototype: use heuristic-based estimation
        // In production: use trained CoreML models

        let uiImage = convertToUIImage(image)

        // Analyze image characteristics
        let brightness = calculateBrightness(uiImage)
        let saturation = calculateSaturation(uiImage)
        let textureComplexity = calculateTextureComplexity(uiImage)
        let dominantColor = extractDominantColor(uiImage)

        // Estimate properties based on image features
        let weight = estimateWeight(brightness: brightness, complexity: textureComplexity)
        let stretch = estimateStretch(saturation: saturation, complexity: textureComplexity)
        let drape = estimateDrape(complexity: textureComplexity, brightness: brightness)
        let thickness = estimateThickness(complexity: textureComplexity)
        let roughness = estimateRoughness(complexity: textureComplexity)
        let transparency = estimateTransparency(brightness: brightness)

        // Classify fabric type based on features
        let fabricType = classifyFabricType(
            brightness: brightness,
            saturation: saturation,
            complexity: textureComplexity,
            color: dominantColor
        )

        return FabricProperties(
            type: fabricType,
            weight: weight,
            stretch: stretch,
            drape: drape,
            thickness: thickness,
            roughness: roughness,
            transparency: transparency,
            confidence: 0.75 // Moderate confidence for heuristic approach
        )
    }

    // MARK: - Property Estimation with Depth
    func estimatePropertiesWithDepth(image: CIImage, depth: PointCloud) async throws -> FabricProperties {
        // Enhanced estimation using depth data
        var baseProperties = try await estimateProperties(from: image)

        // Refine thickness using depth variance
        let depthVariance = calculateDepthVariance(depth)
        baseProperties.thickness = refineThickness(
            estimate: baseProperties.thickness,
            depthVariance: depthVariance
        )

        // Refine roughness using depth
        baseProperties.roughness = refineRoughness(
            estimate: baseProperties.roughness,
            depthVariance: depthVariance
        )

        // Higher confidence with depth data
        baseProperties.confidence = min(baseProperties.confidence * 1.3, 0.95)

        return baseProperties
    }

    // MARK: - Property Estimation from Video
    func estimatePropertiesFromVideo(frames: [CIImage]) async throws -> FabricProperties {
        guard let firstFrame = frames.first else {
            throw MLError.noFramesAvailable
        }

        // For prototype: use first frame
        // In production: analyze temporal features for better estimation
        var properties = try await estimateProperties(from: firstFrame)

        // Slightly higher confidence from video
        properties.confidence = min(properties.confidence * 1.1, 0.9)

        return properties
    }

    // MARK: - Image Analysis Helpers

    private func calculateBrightness(_ image: UIImage) -> Float {
        guard let cgImage = image.cgImage else { return 0.5 }

        let width = cgImage.width
        let height = cgImage.height
        var pixelData = [UInt8](repeating: 0, count: width * height * 4)

        let context = CGContext(
            data: &pixelData,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )

        context?.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))

        var totalBrightness: Float = 0
        let sampleRate = 10

        for y in stride(from: 0, to: height, by: sampleRate) {
            for x in stride(from: 0, to: width, by: sampleRate) {
                let offset = (y * width + x) * 4
                let r = Float(pixelData[offset]) / 255.0
                let g = Float(pixelData[offset + 1]) / 255.0
                let b = Float(pixelData[offset + 2]) / 255.0

                // Calculate perceived brightness
                totalBrightness += (r * 0.299 + g * 0.587 + b * 0.114)
            }
        }

        let samples = Float((width / sampleRate) * (height / sampleRate))
        return totalBrightness / samples
    }

    private func calculateSaturation(_ image: UIImage) -> Float {
        // Simplified saturation calculation
        // In production: proper HSV conversion
        return 0.5
    }

    private func calculateTextureComplexity(_ image: UIImage) -> Float {
        // Measure texture detail using edge detection
        guard let ciImage = CIImage(image: image) else { return 0.5 }

        let edges = ciImage.applyingFilter("CIEdges", parameters: [
            kCIInputIntensityKey: 1.0
        ])

        // Measure edge density as complexity
        // For prototype: return moderate complexity
        return 0.6
    }

    private func extractDominantColor(_ image: UIImage) -> RGBColor {
        guard let cgImage = image.cgImage else {
            return RGBColor(r: 0.5, g: 0.5, b: 0.5)
        }

        let width = cgImage.width
        let height = cgImage.height
        var pixelData = [UInt8](repeating: 0, count: width * height * 4)

        let context = CGContext(
            data: &pixelData,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )

        context?.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))

        var rSum: Float = 0, gSum: Float = 0, bSum: Float = 0
        let sampleRate = 20

        for y in stride(from: 0, to: height, by: sampleRate) {
            for x in stride(from: 0, to: width, by: sampleRate) {
                let offset = (y * width + x) * 4
                rSum += Float(pixelData[offset]) / 255.0
                gSum += Float(pixelData[offset + 1]) / 255.0
                bSum += Float(pixelData[offset + 2]) / 255.0
            }
        }

        let samples = Float((width / sampleRate) * (height / sampleRate))
        return RGBColor(r: rSum / samples, g: gSum / samples, b: bSum / samples)
    }

    // MARK: - Property Estimation Logic

    private func estimateWeight(brightness: Float, complexity: Float) -> Float {
        // Darker, more complex = heavier
        // Range: 50-500 g/m²
        let baseWeight: Float = 150.0
        let brightnessAdjustment = (1.0 - brightness) * 100.0
        let complexityAdjustment = complexity * 150.0

        return max(50, min(500, baseWeight + brightnessAdjustment + complexityAdjustment))
    }

    private func estimateStretch(saturation: Float, complexity: Float) -> Float {
        // Less complex, more uniform = more stretch (knit)
        // More complex, textured = less stretch (woven)
        let baseStretch: Float = 0.3
        let complexityPenalty = complexity * 0.4

        return max(0.05, min(0.8, baseStretch - complexityPenalty))
    }

    private func estimateDrape(complexity: Float, brightness: Float) -> Float {
        // Soft, fluid fabrics tend to be lighter and less textured
        // Range: 0.0 (stiff) to 1.0 (fluid)
        let baseDrape: Float = 0.5
        let brightnessBonus = brightness * 0.3
        let complexityPenalty = complexity * 0.2

        return max(0.1, min(0.95, baseDrape + brightnessBonus - complexityPenalty))
    }

    private func estimateThickness(complexity: Float) -> Float {
        // More texture complexity = thicker fabric
        // Range: 0.1-5.0 mm
        return 0.3 + (complexity * 2.0)
    }

    private func estimateRoughness(complexity: Float) -> Float {
        // Direct correlation with texture complexity
        // Range: 0.0 (smooth) to 1.0 (rough)
        return max(0.1, min(0.9, complexity))
    }

    private func estimateTransparency(brightness: Float) -> Float {
        // Very bright = potentially transparent
        // Range: 0.0 (opaque) to 1.0 (transparent)
        if brightness > 0.8 {
            return (brightness - 0.8) * 2.0
        }
        return 0.0
    }

    private func classifyFabricType(brightness: Float, saturation: Float, complexity: Float, color: RGBColor) -> FabricProperties.FabricType {
        // Simple classification based on features
        // In production: use trained ML classifier

        if complexity > 0.7 {
            if brightness < 0.4 {
                return .denim
            }
            return .woven
        }

        if brightness > 0.7 && saturation > 0.6 {
            return .silk
        }

        if complexity < 0.4 {
            return .knit
        }

        // Default
        return .cotton
    }

    // MARK: - Depth-Enhanced Estimation

    private func calculateDepthVariance(_ pointCloud: PointCloud) -> Float {
        guard !pointCloud.points.isEmpty else { return 0.0 }

        let depths = pointCloud.points.map { $0.z }
        let average = depths.reduce(0, +) / Float(depths.count)

        let variance = depths.map { pow($0 - average, 2) }.reduce(0, +) / Float(depths.count)

        return sqrt(variance)
    }

    private func refineThickness(estimate: Float, depthVariance: Float) -> Float {
        // Higher depth variance = thicker/more textured fabric
        let depthAdjustment = depthVariance * 2.0
        return max(0.1, min(5.0, estimate + depthAdjustment))
    }

    private func refineRoughness(estimate: Float, depthVariance: Float) -> Float {
        // Depth variance correlates with surface roughness
        let depthContribution = min(depthVariance * 5.0, 0.5)
        return max(0.0, min(1.0, (estimate + depthContribution) / 2.0))
    }

    // MARK: - Utilities

    private func convertToUIImage(_ ciImage: CIImage) -> UIImage {
        let context = CIContext()
        if let cgImage = context.createCGImage(ciImage, from: ciImage.extent) {
            return UIImage(cgImage: cgImage)
        }
        return UIImage()
    }
}

// MARK: - ML Errors
enum MLError: LocalizedError {
    case modelNotLoaded
    case inferenceFailure
    case noFramesAvailable
    case invalidInput

    var errorDescription: String? {
        switch self {
        case .modelNotLoaded:
            return "ML model not loaded"
        case .inferenceFailure:
            return "Model inference failed"
        case .noFramesAvailable:
            return "No frames available for analysis"
        case .invalidInput:
            return "Invalid input for ML model"
        }
    }
}
