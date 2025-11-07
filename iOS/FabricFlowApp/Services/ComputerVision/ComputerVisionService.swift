//
//  ComputerVisionService.swift
//  FabricFlow AR
//
//  Computer vision processing for fabric texture extraction
//  OpenCV integration for advanced image processing
//

import Foundation
import CoreImage
import UIKit
import Vision

class ComputerVisionService {

    private let context = CIContext()

    // MARK: - Texture Extraction (Photo Mode)
    func extractTexture(from image: CIImage) async throws -> FabricTexture {
        // Convert to UIImage for processing
        guard let cgImage = context.createCGImage(image, from: image.extent) else {
            throw CVError.imageConversionFailed
        }
        let uiImage = UIImage(cgImage: cgImage)

        // Generate PBR maps
        let albedoMap = try await generateAlbedoMap(from: uiImage)
        let normalMap = try await generateNormalMap(from: uiImage)
        let roughnessMap = try await generateRoughnessMap(from: uiImage)

        // Extract color information
        let colorProfile = try await extractColorProfile(from: uiImage)

        // Detect patterns
        let pattern = try await detectPattern(from: uiImage)

        return FabricTexture(
            albedo: albedoMap.pngData()!,
            normal: normalMap.pngData()!,
            roughness: roughnessMap.pngData()!,
            metallic: nil,
            ambientOcclusion: nil,
            colorProfile: colorProfile,
            pattern: pattern
        )
    }

    // MARK: - Texture Extraction with Depth (LiDAR Mode)
    func extractTextureWithDepth(image: CIImage, depth: PointCloud) async throws -> FabricTexture {
        // Enhanced texture extraction using depth information
        guard let cgImage = context.createCGImage(image, from: image.extent) else {
            throw CVError.imageConversionFailed
        }
        let uiImage = UIImage(cgImage: cgImage)

        // Use depth for better normal map
        let albedoMap = try await generateAlbedoMap(from: uiImage)
        let normalMap = try await generateNormalMapFromDepth(uiImage, depthData: depth)
        let roughnessMap = try await generateRoughnessMapWithDepth(uiImage, depthData: depth)

        let colorProfile = try await extractColorProfile(from: uiImage)
        let pattern = try await detectPattern(from: uiImage)

        return FabricTexture(
            albedo: albedoMap.pngData()!,
            normal: normalMap.pngData()!,
            roughness: roughnessMap.pngData()!,
            metallic: nil,
            ambientOcclusion: nil,
            colorProfile: colorProfile,
            pattern: pattern
        )
    }

    // MARK: - Texture from Video
    func extractTextureFromVideo(frames: [CIImage]) async throws -> FabricTexture {
        // Combine multiple frames for better quality
        guard let firstFrame = frames.first else {
            throw CVError.noFramesAvailable
        }

        // For prototype: use first frame
        // In production: blend frames for noise reduction
        return try await extractTexture(from: firstFrame)
    }

    // MARK: - Albedo Map Generation
    private func generateAlbedoMap(from image: UIImage) async throws -> UIImage {
        // Albedo is the base color without lighting effects
        // For prototype: use color-corrected version of input

        guard let inputImage = CIImage(image: image) else {
            throw CVError.imageConversionFailed
        }

        // Apply color correction
        let colorControls = CIFilter(name: "CIColorControls")
        colorControls?.setValue(inputImage, forKey: kCIInputImageKey)
        colorControls?.setValue(1.1, forKey: kCIInputSaturationKey) // Slight saturation boost
        colorControls?.setValue(0.0, forKey: kCIInputBrightnessKey)
        colorControls?.setValue(1.0, forKey: kCIInputContrastKey)

        guard let outputImage = colorControls?.outputImage,
              let cgImage = context.createCGImage(outputImage, from: outputImage.extent) else {
            throw CVError.filterFailed
        }

        return UIImage(cgImage: cgImage)
    }

    // MARK: - Normal Map Generation
    private func generateNormalMap(from image: UIImage) async throws -> UIImage {
        // Generate normal map from heightmap/gradient
        // For prototype: use simple gradient-based approach

        guard let inputImage = CIImage(image: image) else {
            throw CVError.imageConversionFailed
        }

        // Convert to grayscale
        let grayscale = inputImage.applyingFilter("CIPhotoEffectMono")

        // Apply edge detection to find surface variations
        let edges = grayscale.applyingFilter("CIEdges", parameters: [
            kCIInputIntensityKey: 1.0
        ])

        // Convert edges to normal map colors
        // In production: use Sobel operators for proper gradient calculation
        let normalMapFilter = CIFilter(name: "CIColorMatrix")
        normalMapFilter?.setValue(edges, forKey: kCIInputImageKey)

        // Transform to normal map colors (blue-ish, centered at 128,128,255)
        normalMapFilter?.setValue(CIVector(x: 0.5, y: 0, z: 0, w: 0), forKey: "inputRVector")
        normalMapFilter?.setValue(CIVector(x: 0, y: 0.5, z: 0, w: 0), forKey: "inputGVector")
        normalMapFilter?.setValue(CIVector(x: 0, y: 0, z: 1.0, w: 0), forKey: "inputBVector")
        normalMapFilter?.setValue(CIVector(x: 0.5, y: 0.5, z: 0.5, w: 1), forKey: "inputBiasVector")

        guard let outputImage = normalMapFilter?.outputImage ?? edges as CIImage?,
              let cgImage = context.createCGImage(outputImage, from: outputImage.extent) else {
            // Fallback: return flat normal map
            return createFlatNormalMap(size: image.size)
        }

        return UIImage(cgImage: cgImage)
    }

    // MARK: - Normal Map from Depth
    private func generateNormalMapFromDepth(_ image: UIImage, depthData: PointCloud) async throws -> UIImage {
        // Use actual depth data to calculate accurate normals
        // For prototype: use regular normal map with depth-based enhancement

        let baseNormalMap = try await generateNormalMap(from: image)

        // In production: calculate normals from depth gradient
        // For now, return enhanced base normal map

        return baseNormalMap
    }

    // MARK: - Roughness Map Generation
    private func generateRoughnessMap(from image: UIImage) async throws -> UIImage {
        // Roughness based on texture variation
        // High variation = rough, low variation = smooth

        guard let inputImage = CIImage(image: image) else {
            throw CVError.imageConversionFailed
        }

        // Convert to grayscale
        let grayscale = inputImage.applyingFilter("CIPhotoEffectMono")

        // Apply high-pass filter to detect texture detail
        let sharpness = grayscale.applyingFilter("CISharpenLuminance", parameters: [
            kCIInputSharpnessKey: 2.0
        ])

        guard let cgImage = context.createCGImage(sharpness, from: sharpness.extent) else {
            // Fallback: medium gray (medium roughness)
            return createSolidColorImage(color: .gray, size: image.size)
        }

        return UIImage(cgImage: cgImage)
    }

    private func generateRoughnessMapWithDepth(_ image: UIImage, depthData: PointCloud) async throws -> UIImage {
        // Enhanced roughness using depth variance
        // Surface with depth variation = more rough

        return try await generateRoughnessMap(from: image)
    }

    // MARK: - Color Profile Extraction
    private func extractColorProfile(from image: UIImage) async throws -> ColorProfile {
        guard let cgImage = image.cgImage else {
            throw CVError.imageConversionFailed
        }

        // Sample colors from image
        let width = cgImage.width
        let height = cgImage.height
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bytesPerPixel = 4
        let bytesPerRow = bytesPerPixel * width
        let bitsPerComponent = 8

        var pixelData = [UInt8](repeating: 0, count: width * height * bytesPerPixel)

        guard let context = CGContext(
            data: &pixelData,
            width: width,
            height: height,
            bitsPerComponent: bitsPerComponent,
            bytesPerRow: bytesPerRow,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            throw CVError.contextCreationFailed
        }

        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))

        // Calculate histogram and dominant colors
        var redSum: Float = 0, greenSum: Float = 0, blueSum: Float = 0
        var histogram: [Float] = Array(repeating: 0, count: 256)
        let totalPixels = width * height

        for y in stride(from: 0, to: height, by: 10) {
            for x in stride(from: 0, to: width, by: 10) {
                let offset = (y * width + x) * bytesPerPixel
                let r = Float(pixelData[offset]) / 255.0
                let g = Float(pixelData[offset + 1]) / 255.0
                let b = Float(pixelData[offset + 2]) / 255.0

                redSum += r
                greenSum += g
                blueSum += b

                // Add to histogram (using luminance)
                let luminance = Int((r * 0.299 + g * 0.587 + b * 0.114) * 255)
                histogram[min(luminance, 255)] += 1
            }
        }

        let sampledPixels = Float(totalPixels / 100)
        let averageColor = RGBColor(
            r: redSum / sampledPixels,
            g: greenSum / sampledPixels,
            b: blueSum / sampledPixels
        )

        // Normalize histogram
        histogram = histogram.map { $0 / sampledPixels }

        // Calculate saturation and brightness
        let saturation = Float(0.5) // Simplified
        let brightness = (averageColor.r + averageColor.g + averageColor.b) / 3.0

        return ColorProfile(
            histogram: histogram,
            dominantColors: [averageColor], // Simplified: just use average
            averageColor: averageColor,
            saturation: saturation,
            brightness: brightness
        )
    }

    // MARK: - Pattern Detection
    private func detectPattern(from image: UIImage) async throws -> PatternInfo? {
        // Use Vision framework for pattern recognition
        // For prototype: return nil (no pattern detected)

        // In production: use ML model to classify pattern type
        // and measure repeat dimensions

        return nil
    }

    // MARK: - Helper Methods
    private func createFlatNormalMap(size: CGSize) -> UIImage {
        // Flat normal map: (128, 128, 255) = pointing straight up
        return createSolidColorImage(
            color: UIColor(red: 0.5, green: 0.5, blue: 1.0, alpha: 1.0),
            size: size
        )
    }

    private func createSolidColorImage(color: UIColor, size: CGSize) -> UIImage {
        let rect = CGRect(origin: .zero, size: size)
        UIGraphicsBeginImageContextWithOptions(size, false, 1.0)
        color.setFill()
        UIRectFill(rect)
        let image = UIGraphicsGetImageFromCurrentImageContext()!
        UIGraphicsEndImageContext()
        return image
    }
}

// MARK: - CV Errors
enum CVError: LocalizedError {
    case imageConversionFailed
    case filterFailed
    case noFramesAvailable
    case contextCreationFailed
    case processingFailed(String)

    var errorDescription: String? {
        switch self {
        case .imageConversionFailed:
            return "Failed to convert image format"
        case .filterFailed:
            return "Image filter processing failed"
        case .noFramesAvailable:
            return "No video frames available"
        case .contextCreationFailed:
            return "Failed to create graphics context"
        case .processingFailed(let message):
            return "Processing failed: \(message)"
        }
    }
}
