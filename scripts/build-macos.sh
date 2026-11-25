#!/usr/bin/env bash
set -euo pipefail

# Resolve and switch to the project root
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_ROOT"

# Define output directories
BUILD_DIR="$PROJECT_ROOT/build/macos/Build/Products/Release"
DIST_DIR="$PROJECT_ROOT/dist/macos"

# Clean and restore dependencies
flutter clean
flutter pub get

# Build macOS release
flutter build macos --release

# Prepare output directory
rm -rf "$DIST_DIR"
mkdir -p "$DIST_DIR"

# Copy application bundles, preserving macOS metadata
for app in "$BUILD_DIR"/*.app; do
    ditto "$app" "$DIST_DIR/$(basename "$app")"
done

# Display output location
echo "Build completed: $DIST_DIR"

# Open output directory
open "$DIST_DIR"
