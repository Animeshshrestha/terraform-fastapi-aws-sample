from fastapi import FastAPI

from app.api.routes import images

app = FastAPI(title="FastAPI AWS Demo", version="0.1.0")

app.include_router(images.router)


@app.get("/health", tags=["meta"])
async def health():
    return {"status": "ok"}