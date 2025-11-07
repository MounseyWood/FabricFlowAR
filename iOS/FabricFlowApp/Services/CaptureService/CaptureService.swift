//
//  CaptureService.swift
//  FabricFlow AR
//
//  Core fabric capture service with ARKit integration
//

import Foundation
import ARKit
import AVFoundation
import UIKit
import Combine

// MARK: - Capture Service Protocol
protocol CaptureServiceProtocol {
    func capturePhoto() async throws -> FabricScan
    func captureLiDARScan() async throws -> FabricScan
    func captureVideoScan() async throws -> FabricScan
}

// MARK: - Capture Service
class CaptureService: NSObject, ObservableObject, CaptureServiceProtocol {
    @Published var isCapturing = false
    @Published var captureProgress: Float = 0.0

    private var arSession: ARSession?
    private let cvService: ComputerVisionService
    private let mlService: MLInferenceService

    override init() {
        self.cvService = ComputerVisionService()
        self.mlService = MLInferenceService()
        super.init()
        setupARSession()
    }

    // MARK: - AR Session Setup
    private func setupARSession() {
        guard ARWorldTrackingConfiguration.isSupported else {
            print("ARKit not supported on this device")
            return
        }

        let session = ARSession()
        let configuration = ARWorldTrackingConfiguration()

        // Enable LiDAR if available
        if ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh) {
            configuration.sceneReconstruction = .mesh
        }

        // Enable depth data
        if ARWorldTrackingConfiguration.supportsFrameSemantics(.sceneDepth) {
            configuration.frameSemantics = [.sceneDepth, .smoothedSceneDepth]
        }

        session.run(configuration)
        self.arSession = session
    }

    // MARK: - Photo Capture
    func capturePhoto() async throws -> FabricScan {
        isCapturing = true
        defer { isCapturing = false }

        // Simulate capture for prototype
        try await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds

        // Get frame from AR session (or simulate)
        let image = try await captureImageFromCamera()

        // Process with computer vision
        captureProgress = 0.3
        let texture = try await cvService.extractTexture(from: image)

        // Estimate properties with ML
        captureProgress = 0.7
        let properties = try await mlService.estimateProperties(from: image)

        // Create fabric scan
        captureProgress = 1.0
        return FabricScan(
            id: UUID(),
            captureDate: Date(),
            captureMode: .photo,
            texture: texture,
            properties: properties,
            depthData: nil,
            metadata: FabricMetadata(
                name: "Fabric \(Date().formatted(date: .abbreviated, time: .shortened))",
                tags: [properties.type.rawValue]
            )
        )
    }

    // MARK: - LiDAR Capture
    func captureLiDARScan() async throws -> FabricScan {
        isCapturing = true
        defer { isCapturing = false }

        guard let session = arSession else {
            throw CaptureError.arSessionNotAvailable
        }

        // Check for LiDAR support
        guard ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh) else {
            throw CaptureError.lidarNotSupported
        }

        // Simulate LiDAR capture
        try await Task.sleep(nanoseconds: 1_000_000_000) // 1 second

        // Get current frame with depth
        guard let frame = session.currentFrame else {
            throw CaptureError.noFrameAvailable
        }

        let image = CIImage(cvPixelBuffer: frame.capturedImage)

        // Extract depth data
        captureProgress = 0.2
        let depthData = try extractDepthData(from: frame)

        // Process with enhanced depth analysis
        captureProgress = 0.5
        let texture = try await cvService.extractTextureWithDepth(
            image: image,
            depth: depthData
        )

        // Estimate properties with depth enhancement
        captureProgress = 0.8
        let properties = try await mlService.estimatePropertiesWithDepth(
            image: image,
            depth: depthData
        )

        captureProgress = 1.0
        return FabricScan(
            id: UUID(),
            captureDate: Date(),
            captureMode: .lidar,
            texture: texture,
            properties: properties,
            depthData: depthData,
            metadata: FabricMetadata(
                name: "LiDAR Fabric \(Date().formatted(date: .abbreviated, time: .shortened))",
                tags: [properties.type.rawValue, "lidar"]
            )
        )
    }

    // MARK: - Video Capture
    func captureVideoScan() async throws -> FabricScan {
        isCapturing = true
        defer { isCapturing = false }

        // Simulate video capture (multiple frames)
        var frames: [CIImage] = []

        for i in 1...10 {
            try await Task.sleep(nanoseconds: 100_000_000) // 0.1 seconds per frame
            captureProgress = Float(i) / 10.0 * 0.5

            let frame = try await captureImageFromCamera()
            frames.append(frame)
        }

        // Process frames
        captureProgress = 0.6
        let texture = try await cvService.extractTextureFromVideo(frames: frames)

        captureProgress = 0.9
        let properties = try await mlService.estimatePropertiesFromVideo(frames: frames)

        captureProgress = 1.0
        return FabricScan(
            id: UUID(),
            captureDate: Date(),
            captureMode: .video,
            texture: texture,
            properties: properties,
            depthData: nil,
            metadata: FabricMetadata(
                name: "Video Fabric \(Date().formatted(date: .abbreviated, time: .shortened))",
                tags: [properties.type.rawValue, "video"]
            )
        )
    }

    // MARK: - Helper Methods
    private func captureImageFromCamera() async throws -> CIImage {
        // For prototype: generate synthetic image or use mock
        // In production: capture from ARSession or AVCaptureSession

        if let frame = arSession?.currentFrame {
            return CIImage(cvPixelBuffer: frame.capturedImage)
        }

        // Return mock image for testing
        return createMockFabricImage()
    }

    private func extractDepthData(from frame: ARFrame) throws -> PointCloud {
        guard let sceneDepth = frame.sceneDepth else {
            throw CaptureError.noDepthData
        }

        let depthMap = sceneDepth.depthMap
        let width = CVPixelBufferGetWidth(depthMap)
        let height = CVPixelBufferGetHeight(depthMap)

        CVPixelBufferLockBaseAddress(depthMap, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(depthMap, .readOnly) }

        guard let baseAddress = CVPixelBufferGetBaseAddress(depthMap) else {
            throw CaptureError.depthDataProcessingFailed
        }

        let floatBuffer = baseAddress.assumingMemoryBound(to: Float32.self)

        // Sample points (every 10th pixel for performance)
        var points: [SIMD3<Float>] = []
        var normals: [SIMD3<Float>] = []

        let stride = 10
        for y in stride(from: 0, to: height, by: stride) {
            for x in stride(from: 0, to: width, by: stride) {
                let index = y * width + x
                let depth = floatBuffer[index]

                if depth > 0 && depth < 5.0 { // Valid depth range
                    let point = SIMD3<Float>(
                        Float(x) / Float(width) * 2.0 - 1.0,
                        Float(y) / Float(height) * 2.0 - 1.0,
                        depth
                    )
                    points.append(point)

                    // Calculate simple normal (placeholder)
                    let normal = SIMD3<Float>(0, 0, 1)
                    normals.append(normal)
                }
            }
        }

        return PointCloud(points: points, normals: normals, colors: nil)
    }

    private func createMockFabricImage() -> CIImage {
        // Create a simple gradient texture for testing
        let size = CGSize(width: 512, height: 512)
        UIGraphicsBeginImageContext(size)

        let context = UIGraphicsGetCurrentContext()!
        let colors = [UIColor.blue.cgColor, UIColor.cyan.cgColor]
        let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                  colors: colors as CFArray,
                                  locations: [0, 1])!

        context.drawLinearGradient(gradient,
                                   start: .zero,
                                   end: CGPoint(x: size.width, y: size.height),
                                   options: [])

        let image = UIGraphicsGetImageFromCurrentImageContext()!
        UIGraphicsEndImageContext()

        return CIImage(image: image)!
    }
}

// MARK: - Capture Errors
enum CaptureError: LocalizedError {
    case arSessionNotAvailable
    case lidarNotSupported
    case noFrameAvailable
    case noDepthData
    case depthDataProcessingFailed
    case processingFailed(String)

    var errorDescription: String? {
        switch self {
        case .arSessionNotAvailable:
            return "AR session not available. Please check camera permissions."
        case .lidarNotSupported:
            return "LiDAR is not supported on this device. iPhone 12 Pro or later required."
        case .noFrameAvailable:
            return "No camera frame available."
        case .noDepthData:
            return "No depth data available."
        case .depthDataProcessingFailed:
            return "Failed to process depth data."
        case .processingFailed(let message):
            return "Processing failed: \(message)"
        }
    }
}
