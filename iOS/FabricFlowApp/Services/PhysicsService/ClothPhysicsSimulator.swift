//
//  ClothPhysicsSimulator.swift
//  FabricFlow AR
//
//  Position-Based Dynamics cloth simulation
//

import Foundation
import simd
import MetalKit

class ClothPhysicsSimulator {
    private var particles: [ClothParticle] = []
    private var constraints: [DistanceConstraint] = []
    private var metalDevice: MTLDevice?
    private var computePipeline: MTLComputePipelineState?
    private var simulationTimer: Timer?

    private let gravity = SIMD3<Float>(0, -9.81, 0)
    private let deltaTime: Float = 1.0 / 60.0
    private let numIterations = 5
    private var windForce = SIMD3<Float>.zero
    private var isSimulating = false

    init() {
        setupMetal()
    }

    // MARK: - Metal Setup
    private func setupMetal() {
        metalDevice = MTLCreateSystemDefaultDevice()

        // Note: Metal shader compilation would be done here
        // For prototype: using CPU-based simulation
    }

    // MARK: - Cloth Initialization
    func initializeCloth(mesh: ClothMesh, properties: FabricProperties) {
        particles.removeAll()
        constraints.removeAll()

        // Create particles from mesh vertices
        for vertex in mesh.vertices {
            let particle = ClothParticle(
                position: vertex.position,
                previousPosition: vertex.position,
                mass: properties.weight / Float(mesh.vertices.count) * 0.001, // Convert g/m² to kg
                pinned: vertex.isPinned
            )
            particles.append(particle)
        }

        // Create distance constraints from edges
        for edge in mesh.edges {
            let p1 = mesh.vertices[edge.v1].position
            let p2 = mesh.vertices[edge.v2].position
            let restLength = distance(p1, p2)

            let stiffness = calculateStiffness(from: properties)

            let constraint = DistanceConstraint(
                particleA: edge.v1,
                particleB: edge.v2,
                restLength: restLength,
                stiffness: stiffness
            )
            constraints.append(constraint)
        }

        // Add bending constraints for drape
        createBendingConstraints(mesh: mesh, properties: properties)
    }

    func initializeDefaultCloth(properties: FabricProperties) {
        // Create simple cloth mesh for prototype
        let gridSize = 10
        let spacing: Float = 0.05

        particles.removeAll()
        constraints.removeAll()

        // Create grid of particles
        for y in 0..<gridSize {
            for x in 0..<gridSize {
                let position = SIMD3<Float>(
                    Float(x) * spacing - Float(gridSize) * spacing / 2,
                    Float(y) * spacing,
                    0
                )

                let isPinned = (y == gridSize - 1) // Pin top row

                let particle = ClothParticle(
                    position: position,
                    previousPosition: position,
                    mass: properties.weight * spacing * spacing * 0.001,
                    pinned: isPinned
                )

                particles.append(particle)
            }
        }

        // Create structural constraints (horizontal and vertical)
        let stiffness = calculateStiffness(from: properties)

        for y in 0..<gridSize {
            for x in 0..<gridSize {
                let index = y * gridSize + x

                // Horizontal constraint
                if x < gridSize - 1 {
                    let constraint = DistanceConstraint(
                        particleA: index,
                        particleB: index + 1,
                        restLength: spacing,
                        stiffness: stiffness
                    )
                    constraints.append(constraint)
                }

                // Vertical constraint
                if y < gridSize - 1 {
                    let constraint = DistanceConstraint(
                        particleA: index,
                        particleB: index + gridSize,
                        restLength: spacing,
                        stiffness: stiffness
                    )
                    constraints.append(constraint)
                }

                // Diagonal constraints (shear resistance)
                if x < gridSize - 1 && y < gridSize - 1 {
                    let diagonalLength = spacing * sqrt(2.0)

                    constraints.append(DistanceConstraint(
                        particleA: index,
                        particleB: index + gridSize + 1,
                        restLength: diagonalLength,
                        stiffness: stiffness * 0.7
                    ))

                    constraints.append(DistanceConstraint(
                        particleA: index + 1,
                        particleB: index + gridSize,
                        restLength: diagonalLength,
                        stiffness: stiffness * 0.7
                    ))
                }
            }
        }

        // Add bending constraints (skip-one connections)
        let bendStiffness = stiffness * (1.0 - properties.drape) * 0.5

        for y in 0..<gridSize {
            for x in 0..<gridSize {
                let index = y * gridSize + x

                if x < gridSize - 2 {
                    constraints.append(DistanceConstraint(
                        particleA: index,
                        particleB: index + 2,
                        restLength: spacing * 2,
                        stiffness: bendStiffness
                    ))
                }

                if y < gridSize - 2 {
                    constraints.append(DistanceConstraint(
                        particleA: index,
                        particleB: index + gridSize * 2,
                        restLength: spacing * 2,
                        stiffness: bendStiffness
                    ))
                }
            }
        }
    }

    // MARK: - Simulation Control
    func startSimulation(for entity: GarmentEntity) {
        guard !isSimulating else { return }

        // Initialize with default cloth or from entity's mesh
        if let mesh = entity.clothMesh, let properties = entity.fabricProperties {
            initializeCloth(mesh: mesh, properties: properties)
        } else if let properties = entity.fabricProperties {
            initializeDefaultCloth(properties: properties)
        } else {
            // Use default properties
            initializeDefaultCloth(properties: .mock())
        }

        isSimulating = true

        // Start simulation loop
        simulationTimer = Timer.scheduledTimer(
            withTimeInterval: TimeInterval(deltaTime),
            repeats: true
        ) { [weak self] _ in
            self?.updateSimulation()
        }
    }

    func pauseSimulation() {
        isSimulating = false
        simulationTimer?.invalidate()
        simulationTimer = nil
    }

    func stopSimulation() {
        pauseSimulation()
        particles.removeAll()
        constraints.removeAll()
    }

    // MARK: - Simulation Update
    private func updateSimulation() {
        guard isSimulating else { return }

        // Step 1: Apply forces (Verlet integration)
        for i in 0..<particles.count {
            if particles[i].pinned { continue }

            let velocity = particles[i].position - particles[i].previousPosition

            // Apply damping
            let dampedVelocity = velocity * 0.99

            particles[i].previousPosition = particles[i].position

            // Apply gravity and wind
            let acceleration = gravity + windForce / particles[i].mass

            particles[i].position += dampedVelocity + acceleration * deltaTime * deltaTime
        }

        // Step 2: Solve constraints
        for _ in 0..<numIterations {
            for constraint in constraints {
                solveConstraint(constraint)
            }

            // Simple sphere collision (ground plane)
            for i in 0..<particles.count {
                if particles[i].position.y < -1.0 {
                    particles[i].position.y = -1.0
                }
            }
        }

        // Step 3: Update entity mesh
        // In production: update RealityKit mesh vertices
        // For prototype: simulation runs but doesn't update visual
    }

    private func solveConstraint(_ constraint: DistanceConstraint) {
        let i = constraint.particleA
        let j = constraint.particleB

        guard i < particles.count && j < particles.count else { return }

        if particles[i].pinned && particles[j].pinned { return }

        let delta = particles[j].position - particles[i].position
        let currentLength = length(delta)

        guard currentLength > 0.0001 else { return }

        let diff = (currentLength - constraint.restLength) / currentLength
        let correction = delta * diff * constraint.stiffness * 0.5

        if !particles[i].pinned {
            particles[i].position += correction
        }

        if !particles[j].pinned {
            particles[j].position -= correction
        }
    }

    // MARK: - Wind Control
    func applyWind(strength: Float, direction: SIMD3<Float>) {
        let normalizedDirection = length(direction) > 0 ? normalize(direction) : SIMD3<Float>(1, 0, 0)
        windForce = normalizedDirection * strength
    }

    // MARK: - Property Updates
    func updateFabricProperties(_ properties: FabricProperties, for entity: GarmentEntity) {
        // Update constraint stiffness
        let newStiffness = calculateStiffness(from: properties)

        for i in 0..<constraints.count {
            constraints[i].stiffness = newStiffness
        }

        // Update particle masses
        let massPerParticle = properties.weight * 0.001 / Float(particles.count)
        for i in 0..<particles.count {
            if !particles[i].pinned {
                particles[i].mass = massPerParticle
            }
        }

        // Reinitialize if major changes
        if let mesh = entity.clothMesh {
            initializeCloth(mesh: mesh, properties: properties)
        }
    }

    // MARK: - Helper Methods
    private func calculateStiffness(from properties: FabricProperties) -> Float {
        // Map fabric properties to physics stiffness
        // Range: 0.3 (very elastic) to 1.0 (rigid)

        let baseStiffness: Float = 0.7
        let stretchFactor = 1.0 - properties.stretch * 0.5 // Less stretch = more stiff
        let drapeFactor = 1.0 - properties.drape * 0.3 // Less drape = more stiff

        return baseStiffness * stretchFactor * drapeFactor
    }

    private func createBendingConstraints(mesh: ClothMesh, properties: FabricProperties) {
        // Add bending resistance based on fabric drape
        // Bending constraints connect vertices that are two edges apart

        let bendStiffness = calculateStiffness(from: properties) * (1.0 - properties.drape)

        // In production: analyze mesh topology to find proper bending pairs
        // For prototype: simplified approach
    }

    // MARK: - Mesh Export
    func getCurrentMesh() -> [SIMD3<Float>] {
        return particles.map { $0.position }
    }
}

// MARK: - Cloth Particle
struct ClothParticle {
    var position: SIMD3<Float>
    var previousPosition: SIMD3<Float>
    var mass: Float
    var pinned: Bool
}

// MARK: - Distance Constraint
struct DistanceConstraint {
    var particleA: Int
    var particleB: Int
    var restLength: Float
    var stiffness: Float
}
