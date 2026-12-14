#!/bin/bash
set -euo pipefail

if [ "$(uname -s)" != "Darwin" ]; then
  echo "❌ Error: macOS builds can only be run on macOS."
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/.."

FLAVOR="${1:-}"
if [ "$FLAVOR" != "dev" ] && [ "$FLAVOR" != "prod" ]; then
  echo "❌ Error: Invalid or missing variant argument."
  echo "Usage: ./scripts/build_macos.sh [dev|prod] [extra flutter flags...]"
  exit 1
fi
shift 1

TARGET="lib/main_${FLAVOR}.dart"
FLAVOR_UPPER=$(echo "$FLAVOR" | tr '[:lower:]' '[:upper:]')

echo "🚀 Building Luna POS macOS ($FLAVOR_UPPER)..."
flutter build macos \
  --flavor "$FLAVOR" \
  --target "$TARGET" \
  --release \
  "$@"

echo "✅ macOS build ($FLAVOR_UPPER) completed → build/macos/Build/Products/Release-${FLAVOR}/"
