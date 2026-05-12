from typing import BinaryIO

from app.config import settings


class S3Service:
    def __init__(self, client):
        self.client = client
        self.bucket = settings.s3_bucket_name

    def upload_fileobj(self, fileobj: BinaryIO, key: str, content_type: str) -> None:
        self.client.upload_fileobj(
            fileobj,
            self.bucket,
            key,
            ExtraArgs={"ContentType": content_type},
        )

    def presigned_get_url(self, key: str) -> str:
        return self.client.generate_presigned_url(
            "get_object",
            Params={"Bucket": self.bucket, "Key": key},
            ExpiresIn=settings.presigned_url_ttl_seconds,
        )

    def delete(self, key: str) -> None:
        self.client.delete_object(Bucket=self.bucket, Key=key)