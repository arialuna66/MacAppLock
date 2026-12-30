#!/bin/zsh

set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="MacAppLock"
DIST_DIR="$PROJECT_ROOT/dist"
APP_DIR="$DIST_DIR/$APP_NAME.app"
build_args=(-c release)
case "${1:-}" in
    --universal) build_args+=(--arch arm64 --arch x86_64) ;;
    "") ;;
    *) echo "Usage: $0 [--universal]" >&2; exit 2 ;;
esac

swift build "${build_args[@]}"
BUILD_BIN_DIR="$(swift build "${build_args[@]}" --show-bin-path)"

mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources"
cp "$BUILD_BIN_DIR/$APP_NAME" "$APP_DIR/Contents/MacOS/$APP_NAME"
if [[ "${1:-}" == --universal ]]; then
    archs="$(lipo -archs "$APP_DIR/Contents/MacOS/$APP_NAME")"
    if [[ " $archs " != *" arm64 "* || " $archs " != *" x86_64 "* ]]; then
        echo "Expected arm64 and x86_64, found $archs" >&2
        exit 1
    fi
    echo "Verified architectures: $archs"
fi
cp "$PROJECT_ROOT/Resources/MacAppLock-Info.plist" "$APP_DIR/Contents/Info.plist"

ICON_WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$ICON_WORK_DIR"' EXIT
qlmanage -t -s 512 -o "$ICON_WORK_DIR" "$PROJECT_ROOT/Resources/AppIcon.svg" >/dev/null
mv "$ICON_WORK_DIR/AppIcon.svg.png" "$ICON_WORK_DIR/AppIcon.png"
ICONSET_DIR="$ICON_WORK_DIR/AppIcon.iconset"
mkdir -p "$ICONSET_DIR"
for size in 16 32 128 256 512; do
    sips -z "$size" "$size" "$ICON_WORK_DIR/AppIcon.png" --out "$ICONSET_DIR/icon_${size}x${size}.png" >/dev/null
    double_size=$((size * 2))
    sips -z "$double_size" "$double_size" "$ICON_WORK_DIR/AppIcon.png" --out "$ICONSET_DIR/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil --convert icns "$ICONSET_DIR" --output "$APP_DIR/Contents/Resources/AppIcon.icns"

# Ad-hoc signing lets the locally built app launch as a normal application.
/usr/bin/codesign --force --deep --sign - "$APP_DIR"

/usr/bin/codesign --verify --deep --strict "$APP_DIR"
echo "Created $APP_DIR"
