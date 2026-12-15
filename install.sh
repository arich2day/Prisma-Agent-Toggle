#!/bin/zsh
set -euo pipefail

SCRIPT_DIR="${0:A:h}"
INSTALL_DIR="$HOME/scripts"
INSTALL_SCRIPT="$INSTALL_DIR/toggle-pacli.sh"
APP_PATH="$HOME/Desktop/Toggle Prisma Access.app"
PRISMA_ICON="/Applications/Prisma Access Agent.app/Contents/Resources/AppIcon.icns"

if [[ "${1:-}" == "--uninstall" ]]; then
  rm -f "$INSTALL_SCRIPT"
  rm -rf "$APP_PATH"
  echo "Uninstalled $INSTALL_SCRIPT and $APP_PATH."
  exit 0
fi

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  echo "Usage: $(basename "$0") [--uninstall]"
  echo "Installs toggle-pacli.sh to ~/scripts and creates a Desktop app icon (no admin privileges required)."
  exit 0
fi

# 1. Install CLI toggle script
mkdir -p "$INSTALL_DIR"
cp "$SCRIPT_DIR/toggle-pacli.sh" "$INSTALL_SCRIPT"
chmod 755 "$INSTALL_SCRIPT"

# 2. Build double-clickable Desktop app bundle
rm -rf "$APP_PATH"
/usr/bin/osacompile -o "$APP_PATH" -e "try
    set resultMsg to do shell script \"\\\"$INSTALL_SCRIPT\\\"\"
    display notification resultMsg with title \"Prisma Access Agent\"
on error errMsg
    display alert \"Prisma Access Toggle Error\" message errMsg as critical
end try"

# 3. Apply Prisma Access Agent icon if available
if [[ -f "$PRISMA_ICON" ]]; then
  cp "$PRISMA_ICON" "$APP_PATH/Contents/Resources/applet.icns"
  rm -f "$APP_PATH/Contents/Resources/Assets.car"
  /usr/libexec/PlistBuddy -c "Delete :CFBundleIconName" "$APP_PATH/Contents/Info.plist" 2>/dev/null || true
fi

# 4. Run silently in background (no Dock icon / Terminal window)
/usr/libexec/PlistBuddy -c "Add :LSUIElement bool true" "$APP_PATH/Contents/Info.plist" 2>/dev/null || \
  /usr/libexec/PlistBuddy -c "Set :LSUIElement true" "$APP_PATH/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Add :CFBundleIdentifier string com.local.toggle-prisma-access" "$APP_PATH/Contents/Info.plist" 2>/dev/null || \
  /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier com.local.toggle-prisma-access" "$APP_PATH/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleName Toggle Prisma Access" "$APP_PATH/Contents/Info.plist" 2>/dev/null || true

# 5. Ad-hoc sign and register with LaunchServices
/usr/bin/codesign --force --deep --sign - "$APP_PATH"
touch "$APP_PATH"
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$APP_PATH" 2>/dev/null || true

echo "Installed:"
echo "  Script:      $INSTALL_SCRIPT"
echo "  Desktop App: $APP_PATH"
