#!/bin/bash
# Builds "Daily Readings.app", an applet you open each morning to add the
# day's readings and prayer prompts to Journal.
# Usage:  ./build-applet.sh            (installs to ~/Applications)
#         ./build-applet.sh /Applications
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
DEST_DIR="${1:-$HOME/Applications}"
APP="$DEST_DIR/Daily Readings.app"

mkdir -p "$DEST_DIR"
rm -rf "$APP"
osacompile -o "$APP" "$HERE/DailyReadingsToJournal.applescript"

PLIST="$APP/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier com.dailyreadings.applet" "$PLIST" 2>/dev/null \
  || /usr/libexec/PlistBuddy -c "Add :CFBundleIdentifier string com.dailyreadings.applet" "$PLIST"
/usr/libexec/PlistBuddy -c "Add :NSAppleEventsUsageDescription string 'Daily Readings opens the USCCB readings in Safari and adds them to Journal.'" "$PLIST" 2>/dev/null || true

# Re-sign after editing Info.plist (ad hoc), so macOS accepts the bundle.
codesign --force --deep --sign - "$APP"

echo "Built: $APP"
echo
echo "First run: open it once and click Allow on each prompt (Safari, Journal,"
echo "System Events). Then add it in System Settings > Privacy & Security >"
echo "System & App Protection Override (Accessibility on older macOS). Rebuilding means adding it again."
