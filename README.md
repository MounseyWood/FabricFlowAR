# FabricFlow AR

> Transform fabric shopping into an immersive design experience

FabricFlow AR is a revolutionary iPhone app that bridges physical fabric shopping with digital 3D garment design. Capture any fabric with your iPhone, see it instantly on animated 3D garments in AR, and export directly to CLO3D for production.

![Version](https://img.shields.io/badge/version-0.1.0--alpha-blue)
![Platform](https://img.shields.io/badge/platform-iOS%2016.0%2B-lightgrey)
![License](https://img.shields.io/badge/license-Proprietary-red)

## 🎯 What It Does

1. **📱 Capture** - Scan any fabric with iPhone camera or LiDAR
2. **🤖 Analyze** - AI estimates physical properties (weight, drape, stretch, texture)
3. **👁️ Visualize** - See fabric on animated 3D garments in AR with real-time cloth simulation
4. **🎨 Create** - Draw patterns, adjust colors, explore print placements
5. **📤 Export** - Send to CLO3D with all material properties preserved

## ✨ Key Features

### Phase 1 (Current - MVP)
- ✅ iPhone fabric capture (camera + LiDAR + video)
- ✅ AI-powered property estimation
- ✅ AR visualization with RealityKit
- ✅ Real-time cloth physics simulation (Position-Based Dynamics)
- ✅ CLO3D .zfab export
- ✅ Fabric library management
- ✅ Multiple garment models

### Phase 2 (Planned)
- Advanced cloth simulation with Metal acceleration
- Pattern creation tools
- Cloud sync and collaboration
- Animation system (walk, run, pose, wind)
- Lighting simulation

### Phase 3 (Future)
- Unreal Engine 5 integration
- AI-powered features (style transfer, recommendations)
- Supplier integration
- Marketplace for garments/fabrics
- AR try-on for consumers

## 🏗️ Architecture

### iOS App (Swift)
```
iOS/FabricFlowApp/
├── App/                    # App lifecycle
├── Views/                  # SwiftUI views
│   ├── Capture/           # Fabric scanning
│   ├── Visualization/     # AR preview
│   ├── Library/           # Fabric collection
│   └── Export/            # CLO3D export
├── Services/              # Business logic
│   ├── CaptureService/    # ARKit + Camera
│   ├── ComputerVision/    # OpenCV processing
│   ├── ARService/         # AR management
│   ├── PhysicsService/    # Cloth simulation
│   └── ExportService/     # CLO3D export
└── Models/                # Data models
```

### Backend API (Python + FastAPI)
```
Backend/API/
├── main.py                # FastAPI server
├── models/                # Pydantic models
├── services/              # Business logic
│   ├── fabric_processor   # Texture extraction
│   ├── ml_service        # ML inference
│   └── clo_integration   # CLO3D export
└── ML/                    # ML models & training
```

## 🚀 Getting Started

### Prerequisites

#### iOS Development
- macOS 13.0+ (Ventura or later)
- Xcode 15.0+
- iPhone 12 Pro or later (for LiDAR)
- iOS 16.0+

#### Backend Development
- Python 3.11+
- pip or conda
- (Optional) GPU with CUDA for ML training

### Installation

#### 1. Clone Repository
```bash
git clone https://github.com/yourusername/FabricFlowAR.git
cd FabricFlowAR
```

#### 2. iOS App Setup
```bash
cd iOS/FabricFlowApp

# Install dependencies (if using CocoaPods)
# pod install

# Or using Swift Package Manager (SPM)
# Dependencies are managed in Xcode

# Open project
open FabricFlowApp.xcodeproj
```

**Build & Run:**
1. Open project in Xcode
2. Select your iPhone as target device
3. Enable Developer Mode on iPhone (Settings > Privacy & Security)
4. Build and run (⌘R)

#### 3. Backend Setup
```bash
cd Backend

# Create virtual environment
python -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate

# Install dependencies
pip install -r requirements.txt

# Run server
cd API
python main.py
```

Server runs at `http://localhost:8000`

API documentation at `http://localhost:8000/docs`

## 📱 Usage

### Capturing Fabric

1. **Open App** → Navigate to **Capture** tab
2. **Select Mode:**
   - **Photo** - Quick capture for simple fabrics
   - **LiDAR** - High-fidelity for textured fabrics
   - **Video** - Multiple frames for complex surfaces
3. **Scan Fabric** - Tap capture button
4. **Review Properties** - Check AI-estimated properties
5. **Save to Library**

### Visualizing in AR

1. **Navigate to Visualize** tab
2. **Add Garment** - Select from garment library
3. **Apply Fabric** - Choose fabric from library
4. **Interact:**
   - Pinch to scale
   - Rotate with two fingers
   - Tap to reposition
5. **Play Animations** - Idle, Walk, Wind, Pose

### Exporting to CLO3D

1. **Navigate to Export** tab
2. **Select Fabrics** - Choose one or multiple
3. **Choose Format** - CLO3D (.zfab)
4. **Export** - Files saved to Documents

## 🛠️ Technology Stack

### iOS
| Technology | Purpose |
|------------|---------|
| Swift 5.9+ | Primary language |
| SwiftUI | UI framework |
| ARKit | AR experiences |
| RealityKit | 3D rendering & physics |
| Metal | GPU acceleration |
| CoreML | On-device ML |
| Vision | Computer vision |
| AVFoundation | Camera capture |

### Backend
| Technology | Purpose |
|------------|---------|
| Python 3.11+ | Primary language |
| FastAPI | REST API |
| PyTorch | ML inference |
| OpenCV | Image processing |
| NumPy/SciPy | Scientific computing |

### Integrations
- **CLO3D** - Fashion design software
- **Unreal Engine 5** - High-fidelity rendering (future)

## 📐 Core Algorithms

### 1. Fabric Property Estimation
Heuristic-based estimation analyzing:
- Image brightness → Weight estimation
- Texture complexity → Roughness, thickness
- Color saturation → Fabric type classification

**Future:** Replace with trained CoreML models

### 2. Cloth Physics Simulation
**Position-Based Dynamics (PBD)**
- Verlet integration for particle motion
- Distance constraints for structural integrity
- Bending constraints for drape behavior
- 60 FPS real-time simulation on iPhone

### 3. PBR Texture Generation
- **Albedo Map** - Color-corrected base texture
- **Normal Map** - Generated from gradients/depth
- **Roughness Map** - Based on texture variance

### 4. CLO3D Export
Generates `.zfab` (ZIP archive) containing:
- `fabric.jfab` - JSON with physical properties
- `Textures/` - PNG textures (albedo, normal, roughness)

## 📊 Project Status

### Completed ✅
- [x] Project structure setup
- [x] iOS app foundation (MVVM architecture)
- [x] Data models (Fabric, Garment, Properties)
- [x] Capture service (Photo, LiDAR, Video modes)
- [x] Computer vision service (PBR map generation)
- [x] ML inference service (property estimation)
- [x] AR visualization with RealityKit
- [x] Cloth physics simulator (PBD)
- [x] CLO3D exporter (.zfab generator)
- [x] Fabric library management
- [x] Backend API structure
- [x] FastAPI server with endpoints

### In Progress 🚧
- [ ] OpenCV C++ integration
- [ ] Metal compute shaders for physics
- [ ] CoreML model training
- [ ] UI/UX polish
- [ ] Testing & bug fixes

### Planned 📋
- [ ] Pattern creation tools
- [ ] Cloud synchronization
- [ ] User authentication
- [ ] Supplier API integration
- [ ] UE5 plugin
- [ ] Marketplace

## 🧪 Testing

### iOS Unit Tests
```bash
# In Xcode
⌘U to run tests
```

### Backend Tests
```bash
cd Backend
pytest
```

## 📖 Documentation

- [Architecture Overview](Docs/Architecture/README.md)
- [API Documentation](Docs/API/README.md)
- [User Guide](Docs/UserGuide/README.md)

## 🤝 Contributing

This is currently a proprietary project. Contribution guidelines will be added if the project becomes open source.

## 📄 License

Copyright © 2025 FabricFlow AR. All rights reserved.

This is proprietary software. Unauthorized copying, distribution, or modification is strictly prohibited.

## 🙏 Acknowledgments

### Inspiration
- **Canvastique3D** - Phygital design approach
- **Vizoo CAST** - Professional fabric visualization
- **CLO3D** - Industry-standard garment design software

### Technologies
- Apple ARKit & RealityKit
- OpenCV computer vision library
- Position-Based Dynamics (PBD) paper by Müller et al.

## 📞 Contact

- **Project**: FabricFlow AR
- **Repository**: https://github.com/MounseyWood/FabricFlowAR

---

**Built with ❤️ for fashion designers and pattern makers**

*Transform how you work with fabrics. Design anywhere, anytime.*
