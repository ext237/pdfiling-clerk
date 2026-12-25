#!/bin/sh
# Puts qpdf in Vendor/qpdf: one universal qpdf and its library, from qpdf's own macOS builds.
# CLERK-014-T01. To update, change VERSION and the three checksums from the release's .sha256 file.
set -eu
VERSION=12.4.4
ARM_SHA=135c637c7219a18d246360b31c4fde0d6bafb618efab39a19e9fa205bdfad1eb
X86_SHA=4f0619fcb8acf8554034b1d7bfc9fd569cdca89d93beb393f257d88fba0e8472
SRC_SHA=a01a144904e591f075ffb9e9e559efb52996279badd88ac46d662d3bbc5e36ef
HERE="$(cd "$(dirname "$0")" && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
BASE="https://github.com/qpdf/qpdf/releases/download/v$VERSION"

fetch() { # name checksum
    curl -sSfL -m 300 -o "$WORK/$1" "$BASE/$1"
    echo "$2  $WORK/$1" | shasum -a 256 -c - >/dev/null || { echo "Checksum of $1 does not match." >&2; exit 1; }
}
fetch "qpdf-$VERSION-bin-macos-arm64.zip" "$ARM_SHA"
fetch "qpdf-$VERSION-bin-macos-x86_64.zip" "$X86_SHA"
fetch "qpdf-$VERSION.tar.gz" "$SRC_SHA"

unzip -q "$WORK/qpdf-$VERSION-bin-macos-arm64.zip" -d "$WORK/arm"
unzip -q "$WORK/qpdf-$VERSION-bin-macos-x86_64.zip" -d "$WORK/x86"
LIB="$(basename "$(ls "$WORK"/arm/lib/libqpdf.*.*.*.dylib)")"
lipo -create "$WORK/arm/bin/qpdf" "$WORK/x86/bin/qpdf" -output "$HERE/qpdf"
lipo -create "$WORK/arm/lib/$LIB" "$WORK/x86/lib/$LIB" -output "$HERE/libqpdf.30.dylib"
# The library sits next to qpdf in the app's Helpers folder.
install_name_tool -add_rpath @loader_path "$HERE/qpdf" 2>/dev/null
# Smaller library; then a local signature so qpdf runs here and in tests. The app build signs both again.
strip -x "$HERE/libqpdf.30.dylib"
codesign -f -s - "$HERE/libqpdf.30.dylib" "$HERE/qpdf"
chmod 755 "$HERE/qpdf"

tar -xzf "$WORK/qpdf-$VERSION.tar.gz" -C "$WORK" "qpdf-$VERSION/LICENSE.txt" "qpdf-$VERSION/NOTICE.md"
cp "$WORK/qpdf-$VERSION/LICENSE.txt" "$HERE/LICENSE.txt"
cp "$WORK/qpdf-$VERSION/NOTICE.md" "$HERE/NOTICE.md"
echo "$VERSION" > "$HERE/VERSION"
# Credits.html and LICENSE-libjpeg-turbo.md are kept by hand: check them when the built-in libraries change
# (strings libqpdf.30.dylib | grep -i "libjpeg-turbo version").
echo "qpdf $VERSION is in $HERE."
