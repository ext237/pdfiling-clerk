#!/bin/sh
# Copies the bundled qpdf (Vendor/qpdf) into Contents/Helpers and signs it with the app's identity.
# It runs in the app's sandbox (com.apple.security.inherit). CLERK-014-T01.
set -eu
VENDOR="$SRCROOT/../Vendor/qpdf"
HELPERS="$TARGET_BUILD_DIR/$CONTENTS_FOLDER_PATH/Helpers"
RESOURCES="$TARGET_BUILD_DIR/$UNLOCALIZED_RESOURCES_FOLDER_PATH"
mkdir -p "$HELPERS" "$RESOURCES/Licenses"
cp -f "$VENDOR/qpdf" "$VENDOR/libqpdf.30.dylib" "$HELPERS/"
# The notices that the licenses of qpdf and the libraries built into it ask for. The About window shows Credits.html.
cp -f "$VENDOR/Credits.html" "$RESOURCES/Credits.html"
cp -f "$VENDOR/LICENSE.txt" "$RESOURCES/Licenses/qpdf-LICENSE.txt"
cp -f "$VENDOR/NOTICE.md" "$RESOURCES/Licenses/qpdf-NOTICE.md"
cp -f "$VENDOR/LICENSE-libjpeg-turbo.md" "$RESOURCES/Licenses/libjpeg-turbo-LICENSE.md"
IDENTITY="${EXPANDED_CODE_SIGN_IDENTITY:--}"
[ -n "$IDENTITY" ] || IDENTITY="-"
RUNTIME=""
[ "${ENABLE_HARDENED_RUNTIME:-NO}" = "YES" ] && RUNTIME="--options runtime"
codesign -f -s "$IDENTITY" $RUNTIME --timestamp=none "$HELPERS/libqpdf.30.dylib"
codesign -f -s "$IDENTITY" $RUNTIME --timestamp=none \
    --entitlements "$SRCROOT/PDFilingClerk/qpdf.entitlements" "$HELPERS/qpdf"
