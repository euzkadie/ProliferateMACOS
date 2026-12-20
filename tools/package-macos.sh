#!/bin/bash
# Build a local self-contained Proliferate for Apple Silicon.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
[[ "$(uname -s)/$(uname -m)" == Darwin/arm64 ]] || { echo "Run on an Apple Silicon Mac." >&2; exit 1; }
jdk="${JAVA_HOME:-}"
if [[ -z "$jdk" && -f "$root/dist/.build-macos/java-home.txt" ]]; then jdk="$(cat "$root/dist/.build-macos/java-home.txt")"; fi
if [[ -z "$jdk" ]]; then jdk="$(/usr/libexec/java_home -v 17 -a arm64 2>/dev/null || true)"; fi
[[ -x "$jdk/bin/jpackage" ]] || { echo "Set JAVA_HOME to a JDK 17 for Apple Silicon." >&2; exit 1; }
"$jdk/bin/java" -XshowSettings:properties -version 2>&1 | grep -E 'os.arch = (aarch64|arm64)$' >/dev/null
version="$(tr -d '[:space:]' < "$root/version.txt")"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Expected x.y.z in version.txt" >&2; exit 1; }
# The macOS build number cannot begin with zero, while the display version can.
build_version="$version"
if [[ "$version" == 0.* ]]; then build_version="1.${version#0.}"; fi
out="${1:-$root/dist/macos-arm64}"
mkdir -p "$out"; out="$(cd "$out" && pwd)"
[[ ! -e "$out/Proliferate.app" ]] || { echo "Bundle already exists in $out. Use a fresh output folder." >&2; exit 1; }
forge="$(find "$root/engine/forge/forge-gui-desktop/target" -maxdepth 1 -name '*-jar-with-dependencies.jar' -print -quit)"
res="$root/engine/forge/forge-run/res"
[[ -f "$forge" && -f "$res/cardsfolder/cardsfolder.zip" ]] || { echo "Run Launcher.java setup first." >&2; exit 1; }
stage="$(mktemp -d "${TMPDIR:-/tmp}/proliferate-package.XXXXXX")"
trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/lib" "$stage/classes" "$stage/image" "$stage/Proliferate.iconset"
find "$root/bridge/src" -name '*.java' -print0 | xargs -0 "$jdk/bin/javac" \
    -d "$stage/classes" -cp "$forge" -encoding UTF-8 -nowarn
cp "$root/version.txt" "$stage/classes/mtgar/bridge/"
# The Windows updater cannot replace a macOS bundle; no app update feed is configured.
printf 'repo=OWNER/proliferate\nchannel=stable\nonline=off\nstore=off\n' > "$stage/classes/mtgar/bridge/release.properties"
"$jdk/bin/jar" --create --file "$stage/lib/bridge.jar" -C "$stage/classes" .
cp "$forge" "$stage/lib/forge.jar"
"$jdk/bin/jlink" --add-modules java.se,jdk.unsupported,jdk.crypto.ec,jdk.zipfs,jdk.httpserver,jdk.net,jdk.localedata,jdk.management \
    --strip-debug --no-header-files --no-man-pages --output "$stage/runtime"
icon="$root/tools/assets/brand/proliferate-bloom-256.png"
for size in 16 32 128 256 512; do
    sips -z "$size" "$size" "$icon" --out "$stage/Proliferate.iconset/icon_${size}x${size}.png" >/dev/null
    sips -z "$((size * 2))" "$((size * 2))" "$icon" --out "$stage/Proliferate.iconset/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$stage/Proliferate.iconset" -o "$stage/Proliferate.icns"
"$jdk/bin/jpackage" --type app-image --name Proliferate --app-version "$build_version" \
    --vendor 'Proliferate (fan project)' --mac-package-identifier net.proliferate.community.macos \
    --input "$stage/lib" --main-jar bridge.jar --main-class mtgar.bridge.ProliferateMain \
    --runtime-image "$stage/runtime" --java-options '-Xmx512m' --icon "$stage/Proliferate.icns" --dest "$stage/image"
app="$stage/image/Proliferate.app"
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $version" "$app/Contents/Info.plist"
home="$app/Contents/Resources/home"
mkdir -p "$home/forge-run/res" "$home/web" "$home/decks-seed"
rsync -a --exclude='fixtures/' --exclude='standalone.html' --exclude='preview.html' "$root/bridge/web/" "$home/web/"
rsync -a --exclude='cardnames-*.txt' --exclude='cardsync-check.json' --exclude='_cardsync/' \
    --exclude='/music/' --exclude='/skins/' "$res/" "$home/forge-run/res/"
cp "$root/my-decks/example-mutant-menace.txt" "$home/decks-seed/"
cp "$root/LICENSE" "$root/NOTICE.md" "$root/tools/release/THIRD-PARTY-NOTICES.txt" "$app/Contents/Resources/"
cat > "$app/Contents/Resources/Source.txt" <<TXT
Original Proliferate by Smiles. macOS Apple Silicon build, $version.
Proliferate macOS source: https://github.com/euzkadie/ProliferateMACOS/tree/macos-arm64
Forge source: https://github.com/Card-Forge/forge at $(cat "$root/engine/FORGE_COMMIT").
TXT
codesign --force --sign - "$app"
codesign --verify --deep --strict "$app"
file "$app/Contents/MacOS/Proliferate" | grep arm64
ditto "$app" "$out/Proliferate.app"
printf 'Bundled app: %s\n' "$out/Proliferate.app"
