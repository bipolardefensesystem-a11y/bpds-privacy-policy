#!/bin/bash
# Builds the two apps you open each morning:
#   "Daily Readings.app"        adds the day's readings and prayer prompts to Journal
#   "Daily Readings Notes.app"  adds them as a new note in Apple Notes
#
# Both apps are small launchers that never change. They load the shared workflow from
#   ~/Library/Application Support/Daily Readings/DailyReadingsToJournal.scpt
# so updating the workflow doesn't change the apps, and macOS keeps the
# permissions you gave them.
#
# Usage:  ./build-applet.sh                 update the workflow (and build any app that's missing)
#         ./build-applet.sh --rebuild-app   also rebuild both launcher apps (you must re-grant their permissions)
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
SUPPORT="$HOME/Library/Application Support/Daily Readings"
WORKFLOW="$SUPPORT/DailyReadingsToJournal.scpt"
REBUILD="${1:-}"

mkdir -p "$SUPPORT" "$HOME/Applications"
osacompile -o "$WORKFLOW" "$HERE/DailyReadingsToJournal.applescript"
echo "Workflow updated: $WORKFLOW"

# build_launcher <app name> <bundle id> <AppleScript "run script" suffix> <usage text>
build_launcher() {
  local app="$HOME/Applications/$1.app" bundle_id="$2" params="$3" usage="$4"
  if [[ -d "$app" && "$REBUILD" != "--rebuild-app" ]]; then
    echo "Launcher app left unchanged: $app"
    return
  fi
  local src
  src="$(mktemp -t daily-readings-launcher).applescript"
  cat > "$src" <<EOF
-- $1 launcher. Runs the shared workflow in this app's own process,
-- so the permissions granted to this app cover everything it does.
on run
	set workflowPath to (POSIX path of (path to application support folder from user domain)) & "Daily Readings/DailyReadingsToJournal.scpt"
	try
		set workflowFile to (POSIX file workflowPath) as alias
	on error
		display alert "$1 isn't set up" message "Missing " & workflowPath & return & return & "Run build-applet.sh again." as warning
		return
	end try
	run script workflowFile$params
end run
EOF
  rm -rf "$app"
  osacompile -o "$app" "$src"
  rm -f "$src"
  local plist="$app/Contents/Info.plist"
  /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $bundle_id" "$plist" 2>/dev/null \
    || /usr/libexec/PlistBuddy -c "Add :CFBundleIdentifier string $bundle_id" "$plist"
  /usr/libexec/PlistBuddy -c "Add :NSAppleEventsUsageDescription string '$usage'" "$plist" 2>/dev/null || true
  # Re-sign after editing Info.plist (ad hoc), so macOS accepts the bundle.
  codesign --force --deep --sign - "$app" 2>/dev/null
  echo "Launcher app built: $app"
}

build_launcher "Daily Readings" "com.dailyreadings.applet" "" \
  "Daily Readings opens the USCCB readings in Safari and adds them to Journal."
build_launcher "Daily Readings Notes" "com.dailyreadings.notes" ' with parameters {"notes"}' \
  "Daily Readings Notes opens the USCCB readings in Safari and adds them to Apple Notes."

echo
echo "First run of each app: click Allow on each prompt (Safari, Journal or Notes, System Events)."
echo "Daily Readings (Journal) also needs to be added in System Settings > Privacy & Security >"
echo "System & App Protection Override (Accessibility on older macOS). The Notes app doesn't."
echo "Only --rebuild-app means granting those permissions again."
