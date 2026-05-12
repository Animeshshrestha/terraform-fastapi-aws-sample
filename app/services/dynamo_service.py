from datetime import datetime, timezone

from app.schemas.image import ImageStatus


class DynamoService:
    def __init__(self, table):
        self.table = table

    def put_uploaded(
        self,
        *,
        image_id: str,
        original_filename: str,
        content_type: str,
        size_bytes: int,
        raw_s3_key: str,
    ) -> None:
        self.table.put_item(
            Item={
                "image_id": image_id,
                "original_filename": original_filename,
                "content_type": content_type,
                "size_bytes": size_bytes,
                "raw_s3_key": raw_s3_key,
                "status": ImageStatus.UPLOADED.value,
                "uploaded_at": datetime.now(timezone.utc).isoformat(),
            }
        )

    def get(self, image_id: str) -> dict | None:
        resp = self.table.get_item(Key={"image_id": image_id})
        return resp.get("Item")

    def list(self, limit: int = 20, next_token: str | None = None):
        kwargs: dict = {"Limit": limit}
        if next_token:
            kwargs["ExclusiveStartKey"] = {"image_id": next_token}
        resp = self.table.scan(**kwargs)
        items = resp.get("Items", [])
        last_key = resp.get("LastEvaluatedKey")
        next_t = last_key.get("image_id") if last_key else None
        return items, next_t

    def delete(self, image_id: str) -> None:
        self.table.delete_item(Key={"image_id": image_id})