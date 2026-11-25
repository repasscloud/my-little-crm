#!/usr/bin/env bash
set -euo pipefail

# Resolve and switch to project root
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_ROOT"

# Configuration
BUILD_DIR="$PROJECT_ROOT/build/macos/Build/Products/Release"
DIST_DIR="$PROJECT_ROOT/dist/macos"
TEAM_ID="S4B6L5VAFG"
NOTARY_PROFILE="repasscloud-notary"

# Clean and restore dependencies
flutter clean
flutter pub get

# Build signed macOS release
flutter config --enable-macos-arm64-only
flutter build macos --release

# Prepare output directory
rm -rf "$DIST_DIR"
mkdir -p "$DIST_DIR"

# Process application bundles
for app in "$BUILD_DIR"/*.app; do
    APP_NAME="$(basename "$app")"
    APP_PATH="$DIST_DIR/$APP_NAME"
    ZIP_PATH="$DIST_DIR/${APP_NAME%.app}.zip"

    echo "Processing $APP_NAME"

    # Copy application, preserving macOS metadata
    ditto "$app" "$APP_PATH"

    # Verify code signature
    codesign --verify --deep --strict --verbose=2 "$APP_PATH"

    # Verify Developer ID signing and hardened runtime
    SIGNATURE="$(codesign -dv --verbose=4 "$APP_PATH" 2>&1)"

    if ! grep -q "Authority=Developer ID Application:" <<< "$SIGNATURE" ||
       ! grep -q "TeamIdentifier=$TEAM_ID" <<< "$SIGNATURE" ||
       ! grep -q "flags=.*runtime" <<< "$SIGNATURE"; then
        echo "ERROR: Incorrect signing identity or missing hardened runtime."
        exit 1
    fi

    # Apple silicon only (flutter config --enable-macos-arm64-only)
    ARCHS="$(lipo -archs "$APP_PATH/Contents/MacOS/${APP_NAME%.app}")"
    if [[ "$ARCHS" != "arm64" ]]; then
        echo "ERROR: Expected an arm64-only app, got: $ARCHS"
        exit 1
    fi

    # Create ZIP for notarisation
    ditto -c -k --keepParent "$APP_PATH" "$ZIP_PATH"

    # Submit to Apple and wait for completion
    xcrun notarytool submit "$ZIP_PATH" \
        --keychain-profile "$NOTARY_PROFILE" \
        --wait

    # Staple notarisation ticket
    xcrun stapler staple "$APP_PATH"

    # Validate notarisation ticket
    xcrun stapler validate "$APP_PATH"

    # Verify Gatekeeper acceptance
    spctl --assess --type execute --verbose=4 "$APP_PATH"

    # Recreate ZIP containing the stapled application
    rm -f "$ZIP_PATH"
    ditto -c -k --keepParent "$APP_PATH" "$ZIP_PATH"

    echo "Successfully published: $APP_PATH"
    echo "Distribution archive: $ZIP_PATH"
done

echo "Build completed: $DIST_DIR"

# Open output directory
open "$DIST_DIR"
