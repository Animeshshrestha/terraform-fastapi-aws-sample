import uuid
from pathlib import PurePosixPath
from typing import Annotated

from fastapi import APIRouter, Depends, File, HTTPException, UploadFile, status

from app.deps import get_images_table, get_s3_client
from app.schemas.image import ImageDetail, ImageList, ImageUploadResponse, ImageStatus
from app.services.dynamo_service import DynamoService
from app.services.s3_service import S3Service

router = APIRouter(prefix="/images", tags=["images"])


def get_s3_service(client=Depends(get_s3_client)) -> S3Service:
    return S3Service(client)


def get_dynamo_service(table=Depends(get_images_table)) -> DynamoService:
    return DynamoService(table)


S3Dep = Annotated[S3Service, Depends(get_s3_service)]
DynamoDep = Annotated[DynamoService, Depends(get_dynamo_service)]


@router.post(
    "",
    response_model=ImageUploadResponse,
    status_code=status.HTTP_202_ACCEPTED,
)
async def upload_image(
    s3: S3Dep,
    dynamo: DynamoDep,
    file: UploadFile = File(...),
):
    image_id = str(uuid.uuid4())
    ext = PurePosixPath(file.filename or "").suffix.lower() or ".bin"
    raw_key = f"raw/{image_id}{ext}"

    s3.upload_fileobj(
        file.file,
        raw_key,
        file.content_type or "application/octet-stream",
    )

    dynamo.put_uploaded(
        image_id=image_id,
        original_filename=file.filename or "unknown",
        content_type=file.content_type or "application/octet-stream",
        size_bytes=file.size or 0,
        raw_s3_key=raw_key,
    )

    return ImageUploadResponse(
        image_id=image_id,
        status=ImageStatus.UPLOADED,
        message="Image queued for processing",
    )


@router.get("", response_model=ImageList)
async def list_images(
    dynamo: DynamoDep,
    limit: int = 20,
    next_token: str | None = None,
):
    items, last = dynamo.list(limit=limit, next_token=next_token)
    return ImageList(items=items, next_token=last)


@router.get("/{image_id}", response_model=ImageDetail)
async def get_image(image_id: str, dynamo: DynamoDep, s3: S3Dep):
    item = dynamo.get(image_id)
    if not item:
        raise HTTPException(status_code=404, detail="Image not found")

    item["raw_url"] = s3.presigned_get_url(item["raw_s3_key"])
    if item.get("thumbnail_s3_key"):
        item["thumbnail_url"] = s3.presigned_get_url(item["thumbnail_s3_key"])
    return item


@router.delete("/{image_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_image(image_id: str, dynamo: DynamoDep, s3: S3Dep):
    item = dynamo.get(image_id)
    if not item:
        raise HTTPException(status_code=404, detail="Image not found")

    s3.delete(item["raw_s3_key"])
    if item.get("thumbnail_s3_key"):
        s3.delete(item["thumbnail_s3_key"])
    dynamo.delete(image_id)