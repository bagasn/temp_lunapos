#!/bin/bash
set -euo pipefail

if [ "$(uname -s)" != "Darwin" ]; then
  echo "❌ Error: iOS builds can only be run on macOS."
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/.."

FLAVOR="${1:-}"
if [ "$FLAVOR" != "dev" ] && [ "$FLAVOR" != "prod" ]; then
  echo "❌ Error: Invalid or missing variant argument."
  echo "Usage: ./scripts/build_ios.sh [dev|prod] [ipa|ios] [extra flutter flags...]"
  exit 1
fi
shift 1

FORMAT="ipa"
if [ $# -gt 0 ]; then
  case "$1" in
    ipa|ios)
      FORMAT="$1"
      shift 1
      ;;
    -*)
      # Treat leading flag as extra flutter build argument
      ;;
    *)
      echo "❌ Error: Invalid iOS build format: '$1'"
      echo "Usage: ./scripts/build_ios.sh [dev|prod] [ipa|ios] [extra flutter flags...]"
      exit 1
      ;;
  esac
fi

TARGET="lib/main_${FLAVOR}.dart"
FLAVOR_UPPER=$(echo "$FLAVOR" | tr '[:lower:]' '[:upper:]')

echo "🚀 Building Luna POS iOS $FORMAT ($FLAVOR_UPPER)..."
flutter build "$FORMAT" \
  --flavor "$FLAVOR" \
  --target "$TARGET" \
  --release \
  "$@"

if [ "$FORMAT" = "ipa" ]; then
  echo "✅ iOS IPA build ($FLAVOR_UPPER) completed → build/ios/ipa/"
else
  echo "✅ iOS build ($FLAVOR_UPPER) completed → build/ios/iphoneos/Runner.app"
fi
