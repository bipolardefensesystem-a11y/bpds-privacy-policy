# Daily Readings → Prayer Prompts → Journal (macOS)

Every morning this workflow:

1. Opens today's USCCB Daily Readings in **Safari** (`bible.usccb.org/bible/readings/MMDDYY.cfm`).
2. Pulls out the day's title, lectionary number, and each reading (citation and text).
3. Writes **prayer and meditation prompts**: theme, opening prayer, Lectio Divina, questions for each reading, a resolution, an evening examen, and a closing prayer.
   - If an Anthropic API key is stored in your Keychain, Claude writes prompts for that day's specific readings.
   - Without a key, a built-in template fills in the day's citations and Psalm response.
4. Saves a copy to `~/Documents/Daily Readings/YYYY-MM-DD.txt`.
5. Adds the entry to **Journal**.

`sample-2026-11-27.txt` shows the kind of entry it produces, using the readings for Nov 27, 2026.

## Files

| File | Purpose |
|---|---|
| `DailyReadingsToJournal.applescript` | The workflow. Settings are at the top. |
| `com.dailyreadings.journal.plist` | LaunchAgent that runs it daily (6:00 AM by default). |
| `install.sh` | Compiles the script, installs the schedule, and can store your API key. |
| `sample-2026-11-27.txt` | Example output. |

## Setup (about 10 minutes)

### 1. Let Safari accept scripts (one time)
Safari → Settings → Advanced → check **Show features for web developers**.
Then **Develop** menu → check **Allow JavaScript from Apple Events**.

### 2. (Optional) Journal Shortcut — skip if your Mac has no "Create Journal Entry" action
1. Open **Shortcuts**, then click **+** to make a new shortcut. Name it exactly **Daily Readings to Journal**.
2. In the shortcut's details, turn on **Receive input** and set it to **Files** and **Text**.
3. Add **Get Text from Input**.
4. Search actions for **Journal** and add **Create Journal Entry** (the name may differ slightly by macOS version). Set its text to the output of *Get Text from Input*.

If your Mac's Journal doesn't offer a Shortcuts action, skip this step. The script then opens Journal, presses ⌘N, and pastes the entry. That needs **System Settings → Privacy & Security → Accessibility** for whatever runs the script (Terminal, `osascript`, or your Automator app).

### 3. Install
```bash
cd daily-readings-journal
chmod +x install.sh
./install.sh          # or: ./install.sh 5 30   for 5:30 AM
```
The installer offers to store an Anthropic API key (from console.anthropic.com) in Keychain under the name `anthropic-api-key`. It's optional.

### 4. Run it once by hand
```bash
osascript ~/Library/Scripts/DailyReadingsToJournal.scpt
```
Approve each macOS permission prompt (control Safari, System Events, Shortcuts). After that, the scheduled runs work unattended.

## Using Automator instead of (or alongside) launchd

**Automator app you can double-click:**
1. Automator → New Document → **Application**.
2. Add **Run AppleScript**, then replace its contents with all of `DailyReadingsToJournal.applescript`.
3. Save it as `Daily Readings.app`.

**Scheduled with Automator:** choose **Calendar Alarm** instead of Application in step 1. Saving it creates a Calendar event. Set that event to repeat daily at the time you want. If you use this, skip `install.sh`'s schedule, or remove it with:
```bash
launchctl bootout gui/$(id -u)/com.dailyreadings.journal
```

## Settings (top of the script)

| Property | Default | Meaning |
|---|---|---|
| `journalShortcutName` | `Daily Readings to Journal` | Shortcut used to create the entry |
| `useClaude` | `true` | Use Claude when a key is in Keychain |
| `claudeModel` | `claude-sonnet-5-5` | Model for the prompts |
| `includeReadingText` | `true` | Add the full readings below the prompts |
| `archiveSubfolder` | `Documents/Daily Readings` | Where the copies are saved |
| `quitSafariIfItWasClosed` | `true` | Quit Safari afterward if it wasn't already open |

## Troubleshooting

- **"Safari could not run the extraction script"**: step 1 isn't turned on.
- **Nothing happened at 6:00**: the Mac must be logged in. If it was asleep, the job runs when it wakes. Check `~/Library/Logs/DailyReadingsToJournal.log`.
- **Readings show "(page layout not recognized)"**: USCCB changed its page layout. The whole page text is still captured and used, so the prompts still work. Update the selectors in `extractionJS()`.
- **Test without waiting for the schedule**: `launchctl kickstart gui/$(id -u)/com.dailyreadings.journal`

The full readings text belongs to USCCB/NABRE. This workflow copies it only into your personal journal.

## Journal without Shortcuts

If you don't have the Shortcut, the script drives Journal directly: it opens Journal, clicks **File → New…**, then **Edit → Paste**. It needs:
- **Accessibility** permission (System Settings → Privacy & Security → Accessibility) for Script Editor, Terminal, or your Automator app.
- An **unlocked screen**. macOS won't let scripts type into apps while the screen is locked, so schedule it for a time you're usually at the Mac. If the paste fails, the entry is still saved in `~/Documents/Daily Readings/` and left on the clipboard.
