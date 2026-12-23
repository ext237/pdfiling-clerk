#!/bin/sh
# Adds the background job (CLERK-011-R04) and the clerk command to the app bundle.
set -eu
AGENTS="$TARGET_BUILD_DIR/$CONTENTS_FOLDER_PATH/Library/LaunchAgents"
RESOURCES="$TARGET_BUILD_DIR/$UNLOCALIZED_RESOURCES_FOLDER_PATH"
mkdir -p "$AGENTS" "$RESOURCES"
cat > "$AGENTS/app.pdfilingclerk.check.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>Label</key>
	<string>app.pdfilingclerk.check</string>
	<key>BundleProgram</key>
	<string>Contents/MacOS/$EXECUTABLE_NAME</string>
	<key>ProgramArguments</key>
	<array>
		<string>$EXECUTABLE_NAME</string>
		<string>scheduled-check</string>
	</array>
	<key>StartInterval</key>
	<integer>60</integer>
	<key>ProcessType</key>
	<string>Background</string>
	<key>AssociatedBundleIdentifiers</key>
	<array>
		<string>$PRODUCT_BUNDLE_IDENTIFIER</string>
	</array>
</dict>
</plist>
PLIST
cat > "$RESOURCES/clerk" <<SHIM
#!/bin/sh
# The PDFiling Clerk commands. To use it from any folder:
#   ln -s "/Applications/PDFiling Clerk.app/Contents/Resources/clerk" /usr/local/bin/clerk
APP="\$(cd "\$(dirname "\$(readlink -f "\$0")")/../.." && pwd)"
[ \$# -eq 0 ] && set -- --help
exec "\$APP/Contents/MacOS/$EXECUTABLE_NAME" "\$@"
SHIM
chmod +x "$RESOURCES/clerk"
