# Handoff: Daily Readings → Prayer Prompts → Journal

A summary of the previous Claude Code session (cloud), written so a new session on the iMac can pick up where it left off.

**To start the next session:** open the Claude desktop app → **Code** tab → new session on the **local iMac** (not cloud), in the cloned `bpds-privacy-policy` folder. Then say:
> Read `daily-readings-journal/HANDOFF.md` and continue from "Next steps".

---

## Goal (the user's request)

A daily scheduled task on macOS that:
1. Opens the USCCB Daily Readings page in **Safari** (e.g. `https://bible.usccb.org/bible/readings/112726.cfm`, format `MMDDYY.cfm`).
2. Writes **daily prayer and meditation prompts** from that day's readings.
3. Adds the result to Apple **Journal**.
4. Uses **AppleScript / Automator**, scheduled to run daily.

## What has been built

Everything is in `daily-readings-journal/` on branch **`claude/eloquent-cerf-6n0bh1`** of `bipolardefensesystem-a11y/bpds-privacy-policy` (the only repo the session could reach).

| File | What it does |
|---|---|
| `DailyReadingsToJournal.applescript` | The main workflow (AppleScript + AppleScriptObjC). Settings are at the top. |
| `com.dailyreadings.journal.plist` | LaunchAgent template, daily at 6:00 AM. |
| `install.sh` | Compiles to `~/Library/Scripts/DailyReadingsToJournal.scpt`, installs and loads the LaunchAgent, and optionally stores an Anthropic API key in Keychain (`anthropic-api-key`). `./install.sh 7 30` = 7:30 AM. |
| `README.md` | Setup guide, the Automator options (Application or Calendar Alarm), and troubleshooting. |
| `sample-2026-11-27.txt` | Sample prompts for Fri. of the 34th Week in Ordinary Time (Lect. 507: Rv 20:1-4, 11—21:2; Ps 84; Lk 21:29-33). Written from the lectionary calendar because the cloud session couldn't reach usccb.org. Check against the page. |

### How the script works
1. Builds today's USCCB URL, opens it in Safari, and **tracks the window by its id**.
2. Runs JavaScript in the page (`do JavaScript`) to pull the title, the lectionary number, and each `.b-verse` block (`.content-header .name`, `.address`, `.content-body`). If those aren't found, it falls back to the whole page text. This JS was tested against a mock page.
3. Writes the prompts:
   - **With an API key in Keychain:** calls the Claude Messages API with curl (model `claude-sonnet-5-5`; the key goes in a 600-permission header file, not on the command line).
   - **Otherwise:** fills in an offline template.
   - **Sections:** Theme, Opening Prayer, Lectio Divina, questions for each reading, Resolution, Evening Examen, Closing Prayer.
4. Saves the entry to `~/Documents/Daily Readings/YYYY-MM-DD.txt`.
5. Adds it to Journal:
   - **If a Shortcut named "Daily Readings to Journal" exists:** runs it.
   - **Otherwise (the user's case):** puts the entry on the clipboard, opens Journal, clicks **File → New…** (or ⌘N), then **Edit → Paste** (or ⌘V).
6. Logs each step to `~/Library/Logs/DailyReadingsToJournal.log`. On failure it shows an alert dialog.

## Decisions and findings so far
- **Journal has no "Create Journal Entry" Shortcuts action** on the user's Mac, so Journal is driven by GUI scripting. This needs **Accessibility** permission for whatever runs the script, and an **unlocked screen**.
- Scheduling uses **launchd** (`install.sh`). Automator (Application or Calendar Alarm) is documented as an alternative.
- The user may have made an **Automator app** ("Running the app…"). If so, its Run AppleScript action holds an older copy and must be re-pasted.

## Problem being worked on
**Symptom:** "Running the app opened the webpage, but that was all."

**Likely cause, now fixed (commit `3b1f79c`):** the script referred to the Safari document by its starting name. That reference broke once the page title loaded, and every later step failed quietly. The error then appeared only as a notification.

**Fix:** the script now tracks the window by id, stops at once if "Allow JavaScript from Apple Events" is off, shows an alert on any error, and writes the log.

**Not yet verified on the Mac.** The AppleScript has never been compiled or run on macOS. The cloud session had no Mac.

## Next steps (for the iMac session)
1. **Update the files:**
   - `cd` into the cloned `bpds-privacy-policy`.
   - `git checkout claude/eloquent-cerf-6n0bh1 && git pull`.
   - If not cloned yet: `git clone -b claude/eloquent-cerf-6n0bh1 https://github.com/bipolardefensesystem-a11y/bpds-privacy-policy.git`.
2. **Compile check:** `osacompile -o /tmp/drj.scpt daily-readings-journal/DailyReadingsToJournal.applescript`. Fix any syntax errors; this has never been compiled.
3. **Safari:** confirm Develop → **Allow JavaScript from Apple Events** is checked. Settings → Advanced → "Show features for web developers" makes the Develop menu appear.
4. **Accessibility:** System Settings → Privacy & Security → Accessibility. Turn on Terminal, Script Editor, and the Claude app if that's what runs the script.
5. **Test run:** `osascript daily-readings-journal/DailyReadingsToJournal.applescript`.
   - The user clicks Allow on each permission prompt.
   - Then check `tail -30 ~/Library/Logs/DailyReadingsToJournal.log`, `~/Documents/Daily Readings/`, and Journal.
6. **If the extraction fails:** look at the live USCCB page and update the selectors in `extractionJS()` to match the real layout.
7. **If the Journal paste misfires:** check Journal's real **File** and **Edit** menu item names, for example with System Events: `name of menu items of menu 1 of menu bar item "File" of menu bar 1` of process "Journal". Then adjust `sendToJournal()`.
8. **Install the schedule:** `cd daily-readings-journal && ./install.sh`, at a time the user is usually at the Mac (the screen must be unlocked). The user decides on the API key.
9. **If the user uses an Automator app:** re-paste the updated script into its Run AppleScript action.
10. **Commit and push** any fixes to `claude/eloquent-cerf-6n0bh1`, and update this file.

## Settings quick reference (top of the script)
`journalShortcutName`, `useClaude` (true), `claudeModel` (`claude-sonnet-5-5`), `keychainService` (`anthropic-api-key`), `archiveSubfolder` (`Documents/Daily Readings`), `includeReadingText` (true), `quitSafariIfItWasClosed` (true).

## Things only the user can do
- Approve macOS permission prompts (Automation, Accessibility, Touch ID or password).
- Enter an Anthropic API key, if wanted. `install.sh` prompts for it securely; never paste it into chat.
- Keep the iMac logged in and unlocked at the scheduled time.
