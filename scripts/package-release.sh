#!/bin/bash
# Usage: scripts/package-release.sh [TaskMgr.app] [vX.Y.Z]
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
app="${1:-$root/build/Build/Products/Release/TaskMgr.app}"
tag="${2:-}"
version="$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")"
if [[ ! $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || [[ -n $tag && $tag != "v$version" ]]; then
    echo "Expected a version in X.Y.Z form and a matching tag. Got '$version' and '$tag'." >&2
    exit 1
fi

for arch in arm64 x86_64; do
    lipo -verify_arch "$arch" "$app/Contents/MacOS/TaskMgr"
done
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
bundle="$stage/TaskMgr.app"
ditto --norsrc --noextattr "$app" "$bundle"
cp "$root/LICENSE" "$stage/LICENSE.txt"
codesign --force --sign - --timestamp=none --options runtime \
    --entitlements "$root/TaskMgr/TaskMgr.entitlements" "$bundle"
codesign --verify --deep --strict --all-architectures "$bundle"

out="$root/build/release"
base="TaskMgr-$version-Universal"
mkdir -p "$out"
# Archive the app and license before adding the Finder installation shortcut.
ditto -c -k "$stage" "$out/$base.zip"
ln -s /Applications "$stage/Applications"
hdiutil create -volname "TaskMgr $version" -srcfolder "$stage" \
    -ov -format UDZO "$out/$base.dmg"
hdiutil verify "$out/$base.dmg"
(
    cd "$out"
    for file in "$base.dmg" "$base.zip"; do
        shasum -a 256 "$file" > "$file.sha256"
    done
)
