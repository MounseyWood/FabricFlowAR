//
//  ARManager.swift
//  FabricFlow AR
//
//  AR visualization and garment management
//

import Foundation
import ARKit
import RealityKit
import Combine
import SwiftUI

class ARManager: NSObject, ObservableObject {
    @Published var arView: ARView?
    @Published var currentGarment: GarmentEntity?
    @Published var isPlacingGarment = false
    @Published var selectedFabric: FabricScan?

    private var garmentAnchor: AnchorEntity?
    private var physicsSimulator: ClothPhysicsSimulator
    private var cancellables = Set<AnyCancellable>()

    override init() {
        self.physicsSimulator = ClothPhysicsSimulator()
        super.init()
    }

    // MARK: - AR View Setup
    func setupARView() -> ARView {
        let arView = ARView(frame: .zero)

        // Configure AR session
        let config = ARWorldTrackingConfiguration()
        config.planeDetection = [.horizontal, .vertical]
        config.environmentTexturing = .automatic

        if ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh) {
            config.sceneReconstruction = .mesh
        }

        arView.session.run(config)
        arView.session.delegate = self

        // Add gesture recognizers
        addGestureRecognizers(to: arView)

        // Set up lighting
        setupLighting(in: arView)

        self.arView = arView
        return arView
    }

    // MARK: - Garment Placement
    func placeGarment(_ garment: GarmentModel, at position: SIMD3<Float>) {
        guard let arView = arView else { return }

        // Remove existing garment if any
        if let existingAnchor = garmentAnchor {
            arView.scene.removeAnchor(existingAnchor)
        }

        // Create entity from garment model
        let entity = createGarmentEntity(from: garment)

        // Create anchor at position
        let anchor = AnchorEntity(world: position)
        anchor.addChild(entity)

        arView.scene.addAnchor(anchor)

        self.garmentAnchor = anchor
        self.currentGarment = entity

        // Apply fabric if one is selected
        if let fabric = selectedFabric {
            applyFabric(fabric, to: entity)
        }

        // Start physics simulation
        physicsSimulator.startSimulation(for: entity)

        isPlacingGarment = false
    }

    func placeGarmentAtCameraPosition(_ garment: GarmentModel) {
        guard let arView = arView,
              let camera = arView.session.currentFrame?.camera else { return }

        // Place 1.5 meters in front of camera
        let cameraTransform = camera.transform
        let position = cameraTransform.columns.3
        let forward = -cameraTransform.columns.2

        let placementPosition = SIMD3<Float>(
            position.x + forward.x * 1.5,
            position.y + forward.y * 1.5,
            position.z + forward.z * 1.5
        )

        placeGarment(garment, at: placementPosition)
    }

    // MARK: - Fabric Application
    func applyFabric(_ fabric: FabricScan, to garment: GarmentEntity) {
        selectedFabric = fabric

        // Create PBR material from fabric
        var material = PhysicallyBasedMaterial()

        // Load textures
        if let albedoImage = fabric.texture.albedoImage,
           let albedoTexture = try? TextureResource.generate(
            from: albedoImage.cgImage!,
            options: .init(semantic: .color)
           ) {
            material.baseColor = PhysicallyBasedMaterial.BaseColor(texture: .init(albedoTexture))
        }

        if let normalImage = fabric.texture.normalImage,
           let normalTexture = try? TextureResource.generate(
            from: normalImage.cgImage!,
            options: .init(semantic: .normal)
           ) {
            material.normal = PhysicallyBasedMaterial.Normal(texture: .init(normalTexture))
        }

        if let roughnessImage = fabric.texture.roughnessImage,
           let roughnessTexture = try? TextureResource.generate(
            from: roughnessImage.cgImage!,
            options: .init(semantic: .raw)
           ) {
            material.roughness = PhysicallyBasedMaterial.Roughness(texture: .init(roughnessTexture))
        }

        // Set material properties
        material.faceCulling = .none // Show both sides of cloth

        // Apply to garment
        garment.model?.materials = [material]

        // Update physics properties
        garment.fabricProperties = fabric.properties
        physicsSimulator.updateFabricProperties(fabric.properties, for: garment)
    }

    // MARK: - Animation Control
    func playAnimation(_ animation: AnimationType) {
        guard let entity = currentGarment else { return }

        switch animation {
        case .walk:
            playWalkAnimation(for: entity)
        case .idle:
            playIdleAnimation(for: entity)
        case .wind:
            playWindAnimation(for: entity)
        case .pose:
            playPoseAnimation(for: entity)
        }
    }

    private func playWalkAnimation(for entity: GarmentEntity) {
        // Simple walk cycle animation
        // In production: use skeletal animation
        let duration: TimeInterval = 2.0

        var transform = entity.transform
        let startPosition = transform.translation

        // Create walking motion (back and forth)
        entity.move(
            to: Transform(
                scale: transform.scale,
                rotation: transform.rotation,
                translation: startPosition + SIMD3<Float>(0, 0, 0.3)
            ),
            relativeTo: entity.parent,
            duration: duration / 2,
            timingFunction: .easeInOut
        )

        DispatchQueue.main.asyncAfter(deadline: .now() + duration / 2) { [weak self] in
            entity.move(
                to: Transform(
                    scale: transform.scale,
                    rotation: transform.rotation,
                    translation: startPosition
                ),
                relativeTo: entity.parent,
                duration: duration / 2,
                timingFunction: .easeInOut
            )
        }
    }

    private func playIdleAnimation(for entity: GarmentEntity) {
        // Subtle idle motion
        let duration: TimeInterval = 3.0
        var transform = entity.transform

        // Gentle swaying
        entity.move(
            to: Transform(
                scale: transform.scale,
                rotation: simd_quatf(angle: 0.05, axis: SIMD3<Float>(0, 1, 0)),
                translation: transform.translation
            ),
            relativeTo: entity.parent,
            duration: duration,
            timingFunction: .easeInOut
        )
    }

    private func playWindAnimation(for entity: GarmentEntity) {
        // Apply wind force to physics simulation
        physicsSimulator.applyWind(strength: 5.0, direction: SIMD3<Float>(1, 0, 0))

        // Stop wind after 3 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) { [weak self] in
            self?.physicsSimulator.applyWind(strength: 0.0, direction: .zero)
        }
    }

    private func playPoseAnimation(for entity: GarmentEntity) {
        // Static pose - stop all animations
        physicsSimulator.pauseSimulation()
    }

    // MARK: - Lighting Setup
    private func setupLighting(in arView: ARView) {
        // Use automatic environment lighting
        arView.environment.lighting.resource = nil

        // Add directional light for better fabric appearance
        let directionalLight = DirectionalLight()
        directionalLight.light.intensity = 1000
        directionalLight.light.color = .white
        directionalLight.shadow = DirectionalLightComponent.Shadow()

        let lightAnchor = AnchorEntity()
        lightAnchor.addChild(directionalLight)
        lightAnchor.look(at: [0, 0, 0], from: [2, 3, 2], relativeTo: nil)

        arView.scene.addAnchor(lightAnchor)
    }

    // MARK: - Gesture Recognizers
    private func addGestureRecognizers(to arView: ARView) {
        // Tap to select/place
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleTap))
        arView.addGestureRecognizer(tapGesture)

        // Pinch to scale
        let pinchGesture = UIPinchGestureRecognizer(target: self, action: #selector(handlePinch))
        arView.addGestureRecognizer(pinchGesture)

        // Rotation
        let rotationGesture = UIRotationGestureRecognizer(target: self, action: #selector(handleRotation))
        arView.addGestureRecognizer(rotationGesture)
    }

    @objc private func handleTap(_ gesture: UITapGestureRecognizer) {
        guard let arView = arView else { return }

        let location = gesture.location(in: arView)

        // Perform raycast to find placement location
        if let result = arView.raycast(from: location, allowing: .estimatedPlane, alignment: .any).first {
            let position = SIMD3<Float>(
                result.worldTransform.columns.3.x,
                result.worldTransform.columns.3.y,
                result.worldTransform.columns.3.z
            )

            // If in placement mode and garment selected, place it
            if isPlacingGarment {
                // Notify via published property - view will handle garment placement
                objectWillChange.send()
            }
        }
    }

    @objc private func handlePinch(_ gesture: UIPinchGestureRecognizer) {
        guard let entity = currentGarment else { return }

        if gesture.state == .changed {
            let scale = Float(gesture.scale)
            entity.scale *= SIMD3<Float>(repeating: scale)
            gesture.scale = 1.0
        }
    }

    @objc private func handleRotation(_ gesture: UIRotationGestureRecognizer) {
        guard let entity = currentGarment else { return }

        if gesture.state == .changed {
            let rotation = Float(gesture.rotation)
            entity.transform.rotation *= simd_quatf(angle: rotation, axis: [0, 1, 0])
            gesture.rotation = 0
        }
    }

    // MARK: - Garment Entity Creation
    private func createGarmentEntity(from model: GarmentModel) -> GarmentEntity {
        let entity = GarmentEntity()

        // For prototype: create simple mesh
        // In production: load from model.meshData
        let mesh = MeshResource.generateBox(size: [0.3, 0.5, 0.1])

        let material = SimpleMaterial(color: .white, isMetallic: false)

        entity.components[ModelComponent.self] = ModelComponent(
            mesh: mesh,
            materials: [material]
        )

        // Add collision for gesture interaction
        entity.components[CollisionComponent.self] = CollisionComponent(
            shapes: [.generateBox(size: [0.3, 0.5, 0.1])]
        )

        return entity
    }
}

// MARK: - ARSession Delegate
extension ARManager: ARSessionDelegate {
    func session(_ session: ARSession, didUpdate frame: ARFrame) {
        // Update physics simulation with frame data
        // In production: use for advanced features like occlusion
    }

    func session(_ session: ARSession, didAdd anchors: [ARAnchor]) {
        // Handle anchor additions
    }
}

// MARK: - Garment Entity
class GarmentEntity: Entity, HasModel, HasCollision {
    var fabricProperties: FabricProperties?
    var clothMesh: ClothMesh?

    required init() {
        super.init()
    }
}

// MARK: - Animation Type
enum AnimationType {
    case idle
    case walk
    case wind
    case pose
}

// MARK: - Cloth Mesh (Placeholder)
struct ClothMesh {
    var vertices: [ClothVertex]
    var edges: [ClothEdge]
}

struct ClothVertex {
    var position: SIMD3<Float>
    var normal: SIMD3<Float>
    var uv: SIMD2<Float>
    var isPinned: Bool
}

struct ClothEdge {
    var v1: Int
    var v2: Int
}
