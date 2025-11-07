"""
Fabric data models for API
"""

from pydantic import BaseModel, Field
from typing import List, Optional
from datetime import datetime
from enum import Enum


class FabricType(str, Enum):
    WOVEN = "woven"
    KNIT = "knit"
    DENIM = "denim"
    SILK = "silk"
    LEATHER = "leather"
    COTTON = "cotton"
    WOOL = "wool"
    SYNTHETIC = "synthetic"
    LINEN = "linen"
    VELVET = "velvet"


class CaptureMode(str, Enum):
    PHOTO = "photo"
    LIDAR = "lidar"
    VIDEO = "video"


class FabricProperties(BaseModel):
    """Physical properties of fabric"""
    type: FabricType
    weight: float = Field(description="Weight in g/m²", ge=0)
    stretch: float = Field(description="Stretch factor 0-1", ge=0, le=1)
    drape: float = Field(description="Drape coefficient 0-1", ge=0, le=1)
    thickness: float = Field(description="Thickness in mm", ge=0)
    roughness: float = Field(description="Surface roughness 0-1", ge=0, le=1)
    transparency: float = Field(description="Transparency 0-1", ge=0, le=1)
    confidence: float = Field(description="ML confidence 0-1", ge=0, le=1)

    # CLO3D specific properties
    @property
    def stretch_weft(self) -> float:
        return self.stretch

    @property
    def stretch_warp(self) -> float:
        return self.stretch * 0.9

    @property
    def shear_weft(self) -> float:
        return (1.0 - self.drape) * 200.0

    @property
    def shear_warp(self) -> float:
        return self.shear_weft * 0.9

    @property
    def bending_weft(self) -> float:
        return (self.thickness ** 3) * (1.0 - self.drape) * 10.0

    @property
    def bending_warp(self) -> float:
        return self.bending_weft * 1.1

    @property
    def density(self) -> float:
        return self.weight * 0.001


class ColorProfile(BaseModel):
    """Color analysis of fabric"""
    dominant_colors: List[List[float]]  # RGB values
    average_color: List[float]
    saturation: float
    brightness: float


class FabricTexture(BaseModel):
    """Texture maps for fabric"""
    albedo_url: str
    normal_url: str
    roughness_url: str
    metallic_url: Optional[str] = None
    ao_url: Optional[str] = None


class FabricMetadata(BaseModel):
    """Metadata about fabric"""
    name: Optional[str] = None
    supplier: Optional[str] = None
    price: Optional[float] = None
    composition: Optional[str] = None
    notes: Optional[str] = None
    tags: List[str] = []
    capture_location: Optional[str] = None
    environmental_impact: Optional[float] = None


class Fabric(BaseModel):
    """Complete fabric model"""
    id: str
    capture_date: datetime
    capture_mode: CaptureMode
    texture: FabricTexture
    properties: FabricProperties
    metadata: FabricMetadata
    color_profile: Optional[ColorProfile] = None


class FabricCreate(BaseModel):
    """Model for creating new fabric"""
    capture_mode: CaptureMode
    metadata: FabricMetadata


class FabricResponse(BaseModel):
    """API response model"""
    success: bool
    fabric: Optional[Fabric] = None
    error: Optional[str] = None
