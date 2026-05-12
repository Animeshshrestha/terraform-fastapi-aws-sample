from functools import lru_cache
from typing import Annotated

import boto3
from fastapi import Depends

from app.config import settings

@lru_cache
def _session():
    return boto3.session.Session(
        profile_name=settings.aws_profile,
        region_name=settings.aws_region,
    )

@lru_cache
def get_s3_client():
    return _session().client("s3", endpoint_url=settings.aws_endpoint_url)

@lru_cache
def get_dynamodb_resource():
    return _session().resource("dynamodb", endpoint_url=settings.aws_endpoint_url)

@lru_cache
def get_images_table():
    return get_dynamodb_resource().Table(settings.dynamodb_table_name)


# Type aliases for cleaner route signatures
S3Client = Annotated[object, Depends(get_s3_client)]
ImagesTable = Annotated[object, Depends(get_images_table)]