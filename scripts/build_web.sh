#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/.."

FLAVOR="${1:-}"
if [ "$FLAVOR" != "dev" ] && [ "$FLAVOR" != "prod" ]; then
  echo "❌ Error: Invalid or missing variant argument."
  echo "Usage: ./scripts/build_web.sh [dev|prod] [extra flutter flags...]"
  exit 1
fi
shift 1

TARGET="lib/main_${FLAVOR}.dart"
FLAVOR_UPPER=$(echo "$FLAVOR" | tr '[:lower:]' '[:upper:]')

source ./scripts/setup_drift_web.sh

echo "🚀 Building Luna POS Web ($FLAVOR_UPPER)..."
flutter build web \
  --target "$TARGET" \
  --release \
  "$@"

echo "✅ Web build ($FLAVOR_UPPER) completed → build/web/"
