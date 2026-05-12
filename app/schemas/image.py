from datetime import datetime
from enum import Enum

from pydantic import BaseModel


class ImageStatus(str, Enum):
    UPLOADED = "uploaded"
    PROCESSED = "processed"
    FAILED = "failed"


class ImageSummary(BaseModel):
    image_id: str
    original_filename: str
    content_type: str
    size_bytes: int
    status: ImageStatus
    uploaded_at: datetime


class ImageDetail(ImageSummary):
    raw_s3_key: str
    thumbnail_s3_key: str | None = None
    width: int | None = None
    height: int | None = None
    processed_at: datetime | None = None
    error: str | None = None
    raw_url: str | None = None
    thumbnail_url: str | None = None


class ImageUploadResponse(BaseModel):
    image_id: str
    status: ImageStatus
    message: str


class ImageList(BaseModel):
    items: list[ImageDetail]
    next_token: str | None = None