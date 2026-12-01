#!/usr/bin/env bash
set -euo pipefail
MODE="${1:-run}"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
export CLANG_MODULE_CACHE_PATH="${TMPDIR:-/tmp}/naberius-clang"
export SWIFTPM_MODULECACHE_OVERRIDE="${TMPDIR:-/tmp}/naberius-swift"
BUILD_DIR="${NABERIUS_BUILD_DIR:-$ROOT_DIR/.build}"
CONFIGURATION="${NABERIUS_CONFIGURATION:-release}"
STAGE_DIR="$(mktemp -d "${TMPDIR:-/tmp}/NaberiusBuild.XXXXXX")"
trap 'rm -rf "$STAGE_DIR"' EXIT
APP="$STAGE_DIR/Naberius.app"
if [[ "$MODE" != "--build-only" ]] && pgrep -x Naberius >/dev/null; then
    echo "Cierra Naberius para conservar su recuperación antes de actualizar. Usa --build-only para preparar sin cerrar." >&2
    exit 1
fi
python3 script/prepare_engine.py
swift build -c "$CONFIGURATION" --scratch-path "$BUILD_DIR" --disable-sandbox
BIN_DIR="$(swift build -c "$CONFIGURATION" --scratch-path "$BUILD_DIR" --show-bin-path --disable-sandbox)"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/Naberius" "$APP/Contents/MacOS/Naberius"
mkdir -p "$APP/Contents/Resources/Engine"
cp .vendor/tectonic/tectonic "$APP/Contents/Resources/Engine/tectonic"
codesign --force --sign - "$APP/Contents/Resources/Engine/tectonic"
python3 - "$APP" <<'PYENGINE'
from pathlib import Path
import sys,json,hashlib
folder=Path(sys.argv[1])/'Contents/Resources/Engine'
source=json.loads(Path('Resources/tectonic-release.json').read_text())
source['sha256']=hashlib.sha256((folder/'tectonic').read_bytes()).hexdigest()
(folder/'manifest.json').write_text(json.dumps(source,indent=2)+'\n')
PYENGINE
for resource in "$BIN_DIR"/*.bundle; do
    [[ -d "$resource" ]] && cp -R "$resource" "$APP/Contents/Resources/"
done
if [[ ! -f Resources/AppIcon.icns ]]; then
    xcrun swift script/make_brand.swift
    python3 script/make_icns.py
fi
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp -R Sources/NaberiusCore/Localization/es.lproj "$APP/Contents/Resources/"
mkdir -p "$APP/Contents/Resources/Licenses"
cp LICENSE COPYRIGHT THIRD_PARTY_NOTICES.md "$APP/Contents/Resources/Licenses/"
cp -R docs/licenses/* "$APP/Contents/Resources/Licenses/"
printf '%s\n' 'Corresponding source: https://github.com/AD0441/NABERIUS' > "$APP/Contents/Resources/Licenses/SOURCE.txt"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Naberius</string>
<key>CFBundleIdentifier</key><string>cl.sebastianpasten.Naberius</string>
<key>CFBundleName</key><string>Naberius</string>
<key>CFBundleDisplayName</key><string>Naberius</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.13.0</string>
<key>CFBundleVersion</key><string>18</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>NSPrincipalClass</key><string>NSApplication</string>
<key>NSHighResolutionCapable</key><true/>
<key>CFBundleDevelopmentRegion</key><string>es</string>
<key>CFBundleLocalizations</key><array><string>es</string></array>
<key>NSHumanReadableCopyright</key><string>Creado por Sebastián Pastén F.</string>
<key>CFBundleDocumentTypes</key><array><dict><key>CFBundleTypeName</key><string>Documento Naberius</string><key>CFBundleTypeRole</key><string>Editor</string><key>LSItemContentTypes</key><array><string>cl.sebastianpasten.nab-document</string></array></dict></array>
<key>UTExportedTypeDeclarations</key><array><dict><key>UTTypeIdentifier</key><string>cl.sebastianpasten.nab-document</string><key>UTTypeDescription</key><string>Documento Naberius</string><key>UTTypeConformsTo</key><array><string>public.data</string></array><key>UTTypeTagSpecification</key><dict><key>public.filename-extension</key><array><string>nab</string></array></dict></dict></array>
</dict></plist>
PLIST
chmod -R u+w "$APP"
xattr -cr "$APP"
codesign --force --sign - "$APP"
codesign --verify --deep --strict "$APP"
mkdir -p "$ROOT_DIR/dist"
# A clean archive preserves the signed bundle when the source folder is synchronized.
ditto -c -k --norsrc --noextattr --keepParent "$APP" "$ROOT_DIR/dist/Naberius.zip"
if [[ "$MODE" != "--build-only" ]]; then
    RUNTIME_DIR="${NABERIUS_APP_DIR:-/Applications}"
    RUNTIME_APP="$RUNTIME_DIR/Naberius.app"
    python3 script/install_app.py "$APP" "$RUNTIME_APP"
    APP="$RUNTIME_APP"
fi
case "$MODE" in
--build-only) echo "$ROOT_DIR/dist/Naberius.zip" ;;
--debug) lldb -- "$APP/Contents/MacOS/Naberius" --project-root "$ROOT_DIR" ;;
--verify) open -n "$APP" --args --project-root "$ROOT_DIR"; sleep 2; pgrep -x Naberius ;;
--demo) open -n "$APP" --args --demo --project-root "$ROOT_DIR" ;;
--logs|--telemetry) open -n "$APP" --args --project-root "$ROOT_DIR"; /usr/bin/log stream --info --style compact --predicate 'subsystem == "cl.sebastianpasten.Naberius"' ;;
*) open -n "$APP" --args --project-root "$ROOT_DIR" ;;
esac
