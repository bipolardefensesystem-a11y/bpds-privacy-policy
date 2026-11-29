#!/bin/bash
# Builds "Daily Readings.app", an applet you open each morning to add the
# day's readings and prayer prompts to Journal.
#
# The app is a small launcher that never changes. It loads the workflow from
#   ~/Library/Application Support/Daily Readings/DailyReadingsToJournal.scpt
# so updating the workflow doesn't change the app, and macOS keeps the
# permission you gave it.
#
# Usage:  ./build-applet.sh                 update the workflow (and build the app if missing)
#         ./build-applet.sh --rebuild-app   also rebuild the launcher app (you must re-add its permission)
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
APP="$HOME/Applications/Daily Readings.app"
SUPPORT="$HOME/Library/Application Support/Daily Readings"
WORKFLOW="$SUPPORT/DailyReadingsToJournal.scpt"

mkdir -p "$SUPPORT" "$HOME/Applications"
osacompile -o "$WORKFLOW" "$HERE/DailyReadingsToJournal.applescript"
echo "Workflow updated: $WORKFLOW"

if [[ -d "$APP" && "${1:-}" != "--rebuild-app" ]]; then
  echo "Launcher app left unchanged: $APP"
  exit 0
fi

LAUNCHER_SRC="$(mktemp -t daily-readings-launcher).applescript"
cat > "$LAUNCHER_SRC" <<'EOF'
-- Daily Readings launcher. Runs the workflow in this app's own process,
-- so the permission granted to this app covers everything it does.
on run
	set workflowPath to (POSIX path of (path to application support folder from user domain)) & "Daily Readings/DailyReadingsToJournal.scpt"
	try
		set workflowFile to (POSIX file workflowPath) as alias
	on error
		display alert "Daily Readings isn't set up" message "Missing " & workflowPath & return & return & "Run build-applet.sh again." as warning
		return
	end try
	run script workflowFile
end run
EOF

rm -rf "$APP"
osacompile -o "$APP" "$LAUNCHER_SRC"
rm -f "$LAUNCHER_SRC"

PLIST="$APP/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier com.dailyreadings.applet" "$PLIST" 2>/dev/null \
  || /usr/libexec/PlistBuddy -c "Add :CFBundleIdentifier string com.dailyreadings.applet" "$PLIST"
/usr/libexec/PlistBuddy -c "Add :NSAppleEventsUsageDescription string 'Daily Readings opens the USCCB readings in Safari and adds them to Journal.'" "$PLIST" 2>/dev/null || true

# Re-sign after editing Info.plist (ad hoc), so macOS accepts the bundle.
codesign --force --deep --sign - "$APP" 2>/dev/null

echo "Launcher app built: $APP"
echo
echo "First run: open it once and click Allow on each prompt (Safari, Journal,"
echo "System Events). Then add it in System Settings > Privacy & Security >"
echo "System & App Protection Override (Accessibility on older macOS)."
echo "Only a launcher rebuild (--rebuild-app) means adding it again."
