# FabricFlow AR - Quick Start Guide

This guide will get you up and running with FabricFlow AR in minutes.

## 🚀 Quick Setup (5 minutes)

### Step 1: Repository Overview

You now have a complete FabricFlow AR prototype with:

```
FabricFlowAR/
├── iOS/FabricFlowApp/          ✅ Complete iOS app
│   ├── App/                     ✅ App entry point
│   ├── Views/                   ✅ All 4 tab views
│   ├── Models/                  ✅ Data models
│   └── Services/                ✅ Core services
│
├── Backend/API/                 ✅ FastAPI server
│   ├── main.py                  ✅ REST API
│   ├── models/                  ✅ Pydantic models
│   └── services/                ✅ Business logic
│
├── README.md                    ✅ Full documentation
└── QUICKSTART.md               ✅ This file
```

### Step 2: What Works Now (Prototype)

#### ✅ Implemented Features
- **Fabric Capture** - Photo/LiDAR/Video modes (simulated)
- **Computer Vision** - PBR texture generation
- **ML Inference** - Heuristic property estimation
- **AR Visualization** - RealityKit integration
- **Cloth Physics** - Position-Based Dynamics simulator
- **CLO3D Export** - .zfab format generator
- **Fabric Library** - Persistence and management
- **Backend API** - REST endpoints

#### ⚠️ Prototype Limitations
- Camera capture is simulated (returns mock images)
- ML models are heuristic-based (no trained models yet)
- Cloth physics runs but doesn't update mesh visuals
- OpenCV is Swift-based (C++ wrapper not compiled)
- Metal shaders not implemented

## 📱 Running the iOS App

### Requirements
- macOS with Xcode 15+
- iPhone 12 Pro+ with iOS 16+ (for full features)
- Or iPhone simulator (limited features)

### Steps

1. **Open Xcode**
```bash
cd iOS/FabricFlowApp
open FabricFlowApp.xcodeproj
# Or create an Xcode project with these files
```

2. **Configure Project**
   - Set your Development Team
   - Update Bundle Identifier
   - Enable Required Capabilities:
     - Camera Usage
     - ARKit
     - Photo Library

3. **Add Info.plist Entries**
```xml
<key>NSCameraUsageDescription</key>
<string>FabricFlow AR needs camera access to scan fabrics</string>

<key>NSPhotoLibraryUsageDescription</key>
<string>FabricFlow AR needs photo library access to save captures</string>

<key>UIRequiredDeviceCapabilities</key>
<array>
    <string>arkit</string>
</array>
```

4. **Build & Run** (⌘R)
   - Select your device/simulator
   - Wait for build
   - App launches with 4 tabs

### Testing the App

#### Tab 1: Capture
1. Tap "Capture" tab
2. Select capture mode (Photo/LiDAR/Video)
3. Tap capture button
4. Review detected properties
5. Save to library

#### Tab 2: Visualize
1. Tap "Visualize" tab
2. Tap "Add Garment"
3. Select a garment (T-Shirt, Dress, Pants)
4. Tap "Change Fabric"
5. Select fabric from library
6. Use gestures:
   - Pinch to scale
   - Two-finger rotate
   - Tap to place

#### Tab 3: Library
1. Tap "Library" tab
2. See mock fabrics (Blue Denim, Cotton Jersey, etc.)
3. Tap fabric for details
4. Use filters (All, Woven, Knit, Recent)
5. Search fabrics

#### Tab 4: Export
1. Tap "Export" tab
2. Select fabrics to export
3. Choose format (CLO3D .zfab)
4. Tap "Export"
5. Files saved to Documents directory

## 🔧 Backend API

### Setup
```bash
cd Backend

# Create virtual environment
python3 -m venv venv
source venv/bin/activate

# Install dependencies
pip install -r requirements.txt
```

### Run Server
```bash
cd API
python main.py
```

Server starts at: `http://localhost:8000`

### Test API
```bash
# Health check
curl http://localhost:8000/health

# API docs (interactive)
open http://localhost:8000/docs
```

### Available Endpoints

```
GET  /                              # Health check
GET  /health                        # Detailed status
POST /api/v1/fabric/upload          # Upload fabric image
POST /api/v1/fabric/{id}/export/clo3d  # Export to CLO3D
GET  /api/v1/garments               # List garments
POST /api/v1/ml/classify            # Classify fabric
POST /api/v1/ml/properties          # Estimate properties
```

## 🎯 What to Build Next

### Priority 1: Make It Real
1. **Connect Real Camera**
   - Replace mock image generation
   - Use AVCaptureSession
   - Capture actual photos

2. **Train ML Models**
   - Collect fabric dataset
   - Train CoreML classifier
   - Train property estimator

3. **Visual Cloth Simulation**
   - Update RealityKit mesh from physics
   - Add vertex buffers
   - Render in real-time

### Priority 2: Polish
4. **UI/UX Improvements**
   - Better animations
   - Loading states
   - Error handling

5. **Real Garment Models**
   - Import OBJ/FBX files
   - Create basic garment library
   - Add more animations

6. **Testing**
   - Write unit tests
   - Integration tests
   - Device testing

### Priority 3: Advanced Features
7. **Pattern Tools**
   - Drawing interface
   - Pattern library
   - Tile and repeat

8. **Cloud Sync**
   - User authentication
   - Cloud storage
   - Multi-device sync

## 🐛 Troubleshooting

### iOS Build Errors

**Issue**: "Cannot find type 'ARView' in scope"
- **Fix**: Import RealityKit in affected files

**Issue**: "Camera permission denied"
- **Fix**: Add Info.plist entries (see above)

**Issue**: "ARKit not available"
- **Fix**: Use iPhone 12 Pro+ or enable simulator support

### Runtime Issues

**Issue**: App crashes on capture
- **Fix**: Prototype uses mock data - this is expected

**Issue**: Garment doesn't appear in AR
- **Fix**: Ensure proper AR session setup
- Tap screen to place garment

**Issue**: Fabric library empty
- **Fix**: Mock fabrics load on first launch
- Check console for errors

### Backend Issues

**Issue**: Module not found
- **Fix**: `pip install -r requirements.txt`

**Issue**: Port 8000 already in use
- **Fix**: Change port in main.py or kill existing process

## 📚 Key Files to Understand

### iOS App

1. **FabricFlowApp.swift** (`iOS/FabricFlowApp/App/`)
   - App entry point
   - Environment setup

2. **FabricModels.swift** (`iOS/FabricFlowApp/Models/`)
   - Core data structures
   - FabricScan, Properties, Textures

3. **CaptureService.swift** (`iOS/FabricFlowApp/Services/CaptureService/`)
   - Fabric capture logic
   - ARKit integration

4. **ARManager.swift** (`iOS/FabricFlowApp/Services/ARService/`)
   - AR visualization
   - Garment placement

5. **ClothPhysicsSimulator.swift** (`iOS/FabricFlowApp/Services/PhysicsService/`)
   - Position-Based Dynamics
   - Real-time simulation

6. **CLO3DExporter.swift** (`iOS/FabricFlowApp/Services/ExportService/`)
   - .zfab generation
   - CLO3D format

### Backend

1. **main.py** (`Backend/API/`)
   - FastAPI server
   - All REST endpoints

2. **fabric.py** (`Backend/API/models/`)
   - Pydantic data models
   - API schemas

3. **ml_service.py** (`Backend/API/services/`)
   - ML inference
   - Property estimation

## 🎓 Learning Resources

### ARKit & RealityKit
- [Apple ARKit Documentation](https://developer.apple.com/augmented-reality/)
- [RealityKit Documentation](https://developer.apple.com/documentation/realitykit)

### Cloth Simulation
- [Position-Based Dynamics Paper](https://matthias-research.github.io/pages/publications/posBasedDyn.pdf)
- [Real-Time Cloth Simulation](https://graphics.stanford.edu/~mdfisher/cloth.html)

### CLO3D
- [CLO3D Developer Portal](https://support.clo3d.com/)
- [Fabric File Format](https://support.clo3d.com/hc/en-us/articles/115004677273)

## 💡 Tips & Tricks

### Development Workflow
1. **Use Simulator First** - Faster iteration
2. **Test on Device Later** - For AR/Camera features
3. **Check Console Logs** - Debugging info printed
4. **Use Breakpoints** - Xcode debugger is powerful

### Code Organization
- Each service is independent
- Models are codable for persistence
- Views use @EnvironmentObject for state

### Performance
- Physics runs at 60 FPS (configurable)
- Images are 512x512 by default
- Mock fabrics are lightweight

## ✅ Verification Checklist

After setup, verify:

- [ ] iOS app builds without errors
- [ ] App launches and shows 4 tabs
- [ ] Can capture fabric (mock)
- [ ] Can view fabric in library
- [ ] Can place garment in AR
- [ ] Can export to CLO3D
- [ ] Backend server starts
- [ ] API docs accessible at /docs
- [ ] Health endpoint returns "healthy"

## 🚀 Next Steps

1. **Explore the Code** - Read through key files
2. **Make Changes** - Try modifying something small
3. **Test Features** - Walk through all workflows
4. **Plan Enhancements** - Pick a feature to implement
5. **Build It** - Start coding!

---

**You're ready to build! 🎉**

Questions? Check the main [README.md](README.md) or explore the code.
