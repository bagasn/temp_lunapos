#!/bin/bash
set -euo pipefail

case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*)
    ;;
  *)
    echo "❌ Error: Windows builds must be run on Windows (Git Bash / MSYS2 / PowerShell)."
    exit 1
    ;;
esac

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/.."

FLAVOR="${1:-}"
if [ "$FLAVOR" != "dev" ] && [ "$FLAVOR" != "prod" ]; then
  echo "❌ Error: Invalid or missing variant argument."
  echo "Usage: ./scripts/build_windows.sh [dev|prod] [extra flutter flags...]"
  exit 1
fi
shift 1

TARGET="lib/main_${FLAVOR}.dart"
FLAVOR_UPPER=$(echo "$FLAVOR" | tr '[:lower:]' '[:upper:]')

echo "🚀 Building Luna POS Windows ($FLAVOR_UPPER)..."
flutter build windows \
  --target "$TARGET" \
  --dart-define="APP_FLAVOR=${FLAVOR}" \
  --release \
  "$@"

echo "✅ Windows build ($FLAVOR_UPPER) completed → build/windows/x64/runner/Release/"
