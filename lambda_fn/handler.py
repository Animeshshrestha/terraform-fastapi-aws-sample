import io
import logging
import os
import re
import urllib.parse
from datetime import datetime, timezone

import boto3
from PIL import Image

logger = logging.getLogger()
logger.setLevel(logging.INFO)

# Config — all injected by Terraform via env vars
BUCKET_NAME        = os.environ["BUCKET_NAME"]
TABLE_NAME         = os.environ["DYNAMODB_TABLE_NAME"]
THUMBNAIL_PREFIX   = os.environ.get("THUMBNAIL_PREFIX", "thumbnails/")
THUMBNAIL_MAX_SIZE = int(os.environ.get("THUMBNAIL_MAX_SIZE", "256"))

s3    = boto3.client("s3")
table = boto3.resource("dynamodb").Table(TABLE_NAME)


# Only process keys that look like raw/{uuid}.{ext}.
# Anything else (e.g. thumbnails/, manual junk) is ignored.
RAW_KEY_RE = re.compile(
    r"^raw/(?P<image_id>[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-"
    r"[0-9a-f]{4}-[0-9a-f]{12})(?:\.[a-zA-Z0-9]+)?$"
)

def handler(event, context):
    """Lambda entry point. One event may contain multiple S3 records."""
    records = event.get("Records", [])
    logger.info("Received event with %d record(s)", len(records))
    for record in records:
        _process_record(record)


def _process_record(record):
    bucket = record["s3"]["bucket"]["name"]
    # S3 URL-encodes keys with spaces / special chars; decode before use
    key = urllib.parse.unquote_plus(record["s3"]["object"]["key"])

    if bucket != BUCKET_NAME:
        logger.warning("Event from unexpected bucket %s — skipping", bucket)
        return

    match = RAW_KEY_RE.match(key)
    if not match:
        logger.info("Key %s doesn't match raw/{uuid} — skipping", key)
        return

    image_id = match.group("image_id")
    logger.info("Processing image_id=%s key=%s", image_id, key)

    try:
        width, height, thumbnail_key = _generate_thumbnail(bucket, key, image_id)
        _mark_processed(image_id, width, height, thumbnail_key)
        logger.info("Done image_id=%s -> %s", image_id, thumbnail_key)
    except Exception as exc:
        logger.exception("Failed image_id=%s", image_id)
        # Best-effort: record the failure in DynamoDB so the API surface knows.
        # If THIS fails too, we still re-raise the original so Lambda retries.
        try:
            _mark_failed(image_id, str(exc))
        except Exception:
            logger.exception("Also failed to write failure status")
        raise


def _generate_thumbnail(bucket: str, key: str, image_id: str):
    response = s3.get_object(Bucket=bucket, Key=key)
    image_bytes = response["Body"].read()

    image = Image.open(io.BytesIO(image_bytes))
    # JPEG doesn't support alpha — convert anything else (PNG, WebP w/ alpha) to RGB
    if image.mode != "RGB":
        image = image.convert("RGB")

    original_width, original_height = image.size

    # In-place, preserves aspect ratio, never upscales
    image.thumbnail((THUMBNAIL_MAX_SIZE, THUMBNAIL_MAX_SIZE))

    buf = io.BytesIO()
    image.save(buf, format="JPEG", quality=85, optimize=True)
    buf.seek(0)

    thumbnail_key = f"{THUMBNAIL_PREFIX}{image_id}.jpg"
    s3.put_object(
        Bucket=bucket,
        Key=thumbnail_key,
        Body=buf,
        ContentType="image/jpeg",
    )
    return original_width, original_height, thumbnail_key


def _mark_processed(image_id: str, width: int, height: int, thumbnail_key: str):
    now = datetime.now(timezone.utc).isoformat()
    # `status` and `error` are reserved words in DynamoDB — escape them with #names.
    table.update_item(
        Key={"image_id": image_id},
        UpdateExpression=(
            "SET #status = :status, "
            "    width = :width, "
            "    height = :height, "
            "    thumbnail_s3_key = :tk, "
            "    processed_at = :ts "
            "REMOVE #error"
        ),
        ExpressionAttributeNames={"#status": "status", "#error": "error"},
        ExpressionAttributeValues={
            ":status": "processed",
            ":width": width,
            ":height": height,
            ":tk": thumbnail_key,
            ":ts": now,
        },
    )


def _mark_failed(image_id: str, error_message: str):
    now = datetime.now(timezone.utc).isoformat()
    table.update_item(
        Key={"image_id": image_id},
        UpdateExpression="SET #status = :status, #error = :err, processed_at = :ts",
        ExpressionAttributeNames={"#status": "status", "#error": "error"},
        ExpressionAttributeValues={
            ":status": "failed",
            ":err": error_message[:500],  # cap so a stack trace doesn't bloat the row
            ":ts": now,
        },
    )