FROM python:3.13-slim

# Install uv from the official image
COPY --from=ghcr.io/astral-sh/uv:latest /uv /uvx /bin/

# Set working directory
WORKDIR /code

# Copy dependencies definitions
COPY pyproject.toml uv.lock ./

# Install dependencies (this creates a virtualenv by default in .venv)
RUN uv sync --frozen --no-cache

# Copy application source
COPY app ./app

# Expose port 8000
EXPOSE 8000

# Run FastAPI using uv run
CMD ["uv", "run", "fastapi", "run", "app/main.py", "--host", "0.0.0.0", "--port", "8000"]
