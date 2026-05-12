#!/usr/bin/env bash
#
# Build a Lambda deployment directory for handler.py with its dependencies
# compiled for the Lambda runtime (Linux x86_64, Python 3.12).
#
# Terraform's archive_file data source zips lambda_fn/build/ on apply.
#
# Usage: ./scripts/package_lambda.sh

set -euo pipefail

# --- Paths ---------------------------------------------------------------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
LAMBDA_DIR="$PROJECT_ROOT/lambda_fn"
BUILD_DIR="$LAMBDA_DIR/build"
REQ_FILE="$LAMBDA_DIR/requirements.txt"
HANDLER_FILE="$LAMBDA_DIR/handler.py"

# --- Lambda runtime target ----------------------------------------------
# These MUST match the runtime and architecture you'll set in lambda.tf.
PYTHON_VERSION="3.12"
PLATFORM="manylinux2014_x86_64"
# For arm64 Lambda, swap to: PLATFORM="manylinux2014_aarch64"

# --- Sanity checks -------------------------------------------------------
[[ -f "$REQ_FILE"     ]] || { echo "Missing: $REQ_FILE"     >&2; exit 1; }
[[ -f "$HANDLER_FILE" ]] || { echo "Missing: $HANDLER_FILE" >&2; exit 1; }
command -v python3 >/dev/null || { echo "python3 not on PATH" >&2; exit 1; }

# --- Build ---------------------------------------------------------------
echo "→ Cleaning $BUILD_DIR"
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"

echo "→ Installing deps for Lambda runtime (py$PYTHON_VERSION, $PLATFORM)"
python3 -m pip install \
    --quiet \
    --target "$BUILD_DIR" \
    --platform "$PLATFORM" \
    --python-version "$PYTHON_VERSION" \
    --only-binary=:all: \
    --implementation cp \
    --upgrade \
    -r "$REQ_FILE"

echo "→ Copying handler"
cp "$HANDLER_FILE" "$BUILD_DIR/"

echo "→ Stripping bytecode caches"
find "$BUILD_DIR" -type d -name "__pycache__" -exec rm -rf {} + 2>/dev/null || true
find "$BUILD_DIR" -type f -name "*.pyc" -delete 2>/dev/null || true

# --- Summary -------------------------------------------------------------
SIZE=$(du -sh "$BUILD_DIR" | awk '{print $1}')
FILES=$(find "$BUILD_DIR" -type f | wc -l | tr -d ' ')
echo ""
echo "✓ Build ready"
echo "  Path:  $BUILD_DIR"
echo "  Size:  $SIZE"
echo "  Files: $FILES"