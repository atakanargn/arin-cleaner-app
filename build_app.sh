#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="Arin"
DISPLAY_NAME="Arın"
VERSION="${VERSION:-1.1.0}"
BUILD_NUMBER="${BUILD_NUMBER:-1}"
CODESIGN_IDENTITY="${CODESIGN_IDENTITY:-}"
UNIVERSAL=0
ADHOC=0
INSTALL=0

for arg in "$@"; do
    case "$arg" in
        --universal) UNIVERSAL=1 ;;
        --adhoc) ADHOC=1 ;;      # anonymous signature, used for public releases
        --install) INSTALL=1 ;;  # copy the result to /Applications
        *) echo "Unknown option: $arg" >&2; exit 1 ;;
    esac
done

# macOS ties permissions such as Full Disk Access to the signature. An ad-hoc signature changes with
# every build, so the permission is asked again; a certificate keeps it. Use one when available.
if [[ "${ADHOC}" -eq 1 ]]; then
    CODESIGN_IDENTITY="-"
elif [[ -z "${CODESIGN_IDENTITY}" ]]; then
    CODESIGN_IDENTITY="$(security find-identity -v -p codesigning 2>/dev/null | awk '/Developer ID Application|Apple Development/ {print $2; exit}')"
    CODESIGN_IDENTITY="${CODESIGN_IDENTITY:--}"
fi

APP_BUNDLE="${ROOT_DIR}/${APP_NAME}.app"
CONTENTS_DIR="${APP_BUNDLE}/Contents"
MACOS_DIR="${CONTENTS_DIR}/MacOS"
RESOURCES_DIR="${CONTENTS_DIR}/Resources"
ICONSET_DIR="${ROOT_DIR}/.build/Arin.iconset"

cd "${ROOT_DIR}"

SWIFT_FLAGS=(-c release -Xswiftc -Osize -Xswiftc -whole-module-optimization -Xlinker -dead_strip)

if [[ "${UNIVERSAL}" -eq 1 ]]; then
    echo "==> Building ${DISPLAY_NAME} v${VERSION} (Universal: arm64 + x86_64)..."
    swift build "${SWIFT_FLAGS[@]}" --arch arm64 --arch x86_64
    BIN_PATH="$(swift build "${SWIFT_FLAGS[@]}" --arch arm64 --arch x86_64 --show-bin-path)/${APP_NAME}"
else
    echo "==> Building ${DISPLAY_NAME} v${VERSION} (native release, WMO)..."
    swift build "${SWIFT_FLAGS[@]}"
    BIN_PATH="$(swift build "${SWIFT_FLAGS[@]}" --show-bin-path)/${APP_NAME}"
fi

if [[ ! -f "${BIN_PATH}" ]]; then
    echo "ERROR: Built binary not found at ${BIN_PATH}" >&2
    exit 1
fi

echo "==> Generating Arın AppIcon.icns & logo..."
mkdir -p "${ROOT_DIR}/.build"
swift "${ROOT_DIR}/scripts/generate_icon.swift" "${ICONSET_DIR}" "${ROOT_DIR}/assets/arin-logo.png"
iconutil -c icns "${ICONSET_DIR}" -o "${ROOT_DIR}/.build/AppIcon.icns"

echo "==> Assembling ${APP_BUNDLE}..."
rm -rf "${APP_BUNDLE}"
mkdir -p "${MACOS_DIR}" "${RESOURCES_DIR}"

cp "${BIN_PATH}" "${MACOS_DIR}/${APP_NAME}"
chmod +x "${MACOS_DIR}/${APP_NAME}"
strip -u -r "${MACOS_DIR}/${APP_NAME}" 2>/dev/null || true
cp "${ROOT_DIR}/.build/AppIcon.icns" "${RESOURCES_DIR}/AppIcon.icns"

cat > "${CONTENTS_DIR}/Info.plist" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>tr</string>
    <key>CFBundleDisplayName</key>
    <string>${DISPLAY_NAME}</string>
    <key>CFBundleExecutable</key>
    <string>${APP_NAME}</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.arin.diskstudio</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>${DISPLAY_NAME}</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>${VERSION}</string>
    <key>CFBundleVersion</key>
    <string>${BUILD_NUMBER}</string>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.utilities</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSHumanReadableCopyright</key>
    <string>Copyright © 2026 Atakan Argın. MIT License.</string>
</dict>
</plist>
EOF

if [[ "${CODESIGN_IDENTITY}" == "-" ]]; then
    echo "==> Code signing ad hoc (macOS will ask for permissions again after each build)..."
else
    echo "==> Code signing with a certificate (permissions survive rebuilds)..."
fi
codesign --force --deep --sign "${CODESIGN_IDENTITY}" "${APP_BUNDLE}"
codesign --verify --deep --strict "${APP_BUNDLE}"

BIN_SIZE="$(du -h "${MACOS_DIR}/${APP_NAME}" | awk '{print $1}')"
APP_SIZE="$(du -sh "${APP_BUNDLE}" | awk '{print $1}')"
echo "==> Done: ${APP_BUNDLE} (binary: ${BIN_SIZE}, bundle: ${APP_SIZE})"

if [[ "${INSTALL}" -eq 1 ]]; then
    rm -rf "/Applications/${APP_NAME}.app"
    ditto "${APP_BUNDLE}" "/Applications/${APP_NAME}.app"
    echo "==> Installed: /Applications/${APP_NAME}.app"
fi
