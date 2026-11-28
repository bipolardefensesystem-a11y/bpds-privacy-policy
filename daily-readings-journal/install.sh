#!/bin/bash
# Installs the Daily Readings -> Journal workflow for the current macOS user.
# Usage:  ./install.sh            (schedule at 6:00 AM)
#         ./install.sh 5 30       (schedule at 5:30 AM)
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
HOUR="${1:-6}"
MINUTE="${2:-0}"
LABEL="com.dailyreadings.journal"
SCRIPT_DEST="$HOME/Library/Scripts/DailyReadingsToJournal.scpt"
PLIST_DEST="$HOME/Library/LaunchAgents/$LABEL.plist"

mkdir -p "$HOME/Library/Scripts" "$HOME/Library/LaunchAgents" "$HOME/Library/Logs"

echo "Compiling AppleScript -> $SCRIPT_DEST"
osacompile -o "$SCRIPT_DEST" "$HERE/DailyReadingsToJournal.applescript"

echo "Installing LaunchAgent for ${HOUR}:$(printf %02d "$MINUTE") daily"
sed -e "s#__HOME__#$HOME#g" "$HERE/$LABEL.plist" > "$PLIST_DEST"
/usr/libexec/PlistBuddy -c "Set :StartCalendarInterval:Hour $HOUR" "$PLIST_DEST"
/usr/libexec/PlistBuddy -c "Set :StartCalendarInterval:Minute $MINUTE" "$PLIST_DEST"
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$PLIST_DEST"

if ! security find-generic-password -s anthropic-api-key >/dev/null 2>&1; then
  echo
  read -r -p "Store an Anthropic API key in Keychain for richer, reading-specific prompts? [y/N] " yn
  if [[ "$yn" =~ ^[Yy]$ ]]; then
    # -w with no value makes `security` prompt for the key, so it never appears on screen or in history.
    security add-generic-password -a "$USER" -s anthropic-api-key -w
  else
    echo "Skipped. The offline prompt template will be used."
  fi
fi

echo
echo "Done. Run it once now so macOS can ask for permissions:"
echo "  osascript \"$SCRIPT_DEST\""
echo "Run on demand any time:  launchctl kickstart gui/$(id -u)/$LABEL"
echo "Log: ~/Library/Logs/DailyReadingsToJournal.log"
