#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/.."

FLAVOR="${1:-}"
if [ "$FLAVOR" != "dev" ] && [ "$FLAVOR" != "prod" ]; then
  echo "❌ Error: Invalid or missing variant argument."
  echo "Usage: ./scripts/build_android.sh [dev|prod] [apk|appbundle] [extra flutter flags...]"
  exit 1
fi
shift 1

FORMAT="apk"
if [ $# -gt 0 ]; then
  case "$1" in
    apk)
      FORMAT="apk"
      shift 1
      ;;
    appbundle|aab)
      FORMAT="appbundle"
      shift 1
      ;;
    -*)
      # Treat leading flag as extra flutter build argument
      ;;
    *)
      echo "❌ Error: Invalid Android build format: '$1'"
      echo "Usage: ./scripts/build_android.sh [dev|prod] [apk|appbundle] [extra flutter flags...]"
      exit 1
      ;;
  esac
fi

TARGET="lib/main_${FLAVOR}.dart"
FLAVOR_UPPER=$(echo "$FLAVOR" | tr '[:lower:]' '[:upper:]')

echo "🚀 Building Luna POS Android $FORMAT ($FLAVOR_UPPER)..."
flutter build "$FORMAT" \
  --flavor "$FLAVOR" \
  --target "$TARGET" \
  --release \
  "$@"

if [ "$FORMAT" = "apk" ]; then
  echo "✅ Android APK build ($FLAVOR_UPPER) completed → build/app/outputs/flutter-apk/app-${FLAVOR}-release.apk"
else
  echo "✅ Android AppBundle build ($FLAVOR_UPPER) completed → build/app/outputs/bundle/${FLAVOR}Release/app-${FLAVOR}-release.aab"
fi
