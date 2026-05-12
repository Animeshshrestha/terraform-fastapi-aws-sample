from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    aws_region: str = "ap-south-1"
    s3_bucket_name: str
    dynamodb_table_name: str
    aws_profile: str | None = None

    # presigned URL lifetime
    presigned_url_ttl_seconds: int = 3600

    # Optional: lets us point at LocalStack later without code changes
    aws_endpoint_url: str | None = None


settings = Settings()  # type: ignore[call-arg]