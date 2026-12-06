# Daily Readings → Prayer Prompts → Journal (macOS)

Each morning, when you open the **Daily Readings** applet (or on a schedule, if you prefer), this workflow:

1. Opens today's USCCB Daily Readings in **Safari** (`bible.usccb.org/bible/readings/MMDDYY.cfm`).
2. Pulls out the day's title, lectionary number, and each reading (citation and text).
3. Writes **prayer and meditation prompts** and lays out the entry in this order:
   - **Title:** the liturgical day (for example "First Sunday of Advent"), then the date and lectionary number
   - Opening Prayer
   - Each reading's full text, followed by its **Reflect** questions (none for the Alleluia)
   - Lectio Divina, right after the Gospel
   - Today's Resolution, Evening Examen, and Closing Prayer
   - **iPad-ready drawing boxes** (blank) after each reading's Reflect questions, after Lectio Divina, after Today's Resolution, and after the Evening Examen. Tap one on the iPad to write or draw with the Pencil. Turn them off with `addDrawingBoxes` in the script's settings.
   - If an Anthropic API key is stored in your Keychain, Claude (Opus 5.5) writes prompts for that day's specific readings and liturgical season. The reply comes back in a fixed JSON shape; if anything goes wrong (network, refusal, no key), the built-in template is used instead.
   - Without a key, a built-in template fills in the day's citations and Psalm response.
4. Saves a copy to `~/Documents/Daily Readings/YYYY-MM-DD.txt`.
5. Adds the entry to **Journal**.

`sample-2026-11-27.txt` shows the kind of prompts it writes (Nov 27, 2026). It predates the current layout, where each reading is followed by its own questions.

## Files

| File | Purpose |
|---|---|
| `DailyReadingsToJournal.applescript` | The workflow. Settings are at the top. |
| `com.dailyreadings.journal.plist` | LaunchAgent that runs it daily (6:00 AM by default). |
| `build-applet.sh` | Builds **Daily Readings.app** (a small launcher in `~/Applications`) and installs the workflow it runs to `~/Library/Application Support/Daily Readings/`. |
| `install.sh` | Optional: runs it on a daily schedule instead, and can store your API key. |
| `sample-2026-11-27.txt` | Example output. |

## Two apps: Notes or Journal

`build-applet.sh` builds two apps in `~/Applications` that share one workflow (the same readings and the same Claude-written prompts):

| App | Puts the entry in | Notes |
|---|---|---|
| **Daily Readings Notes** | Apple Notes, iCloud folder **Journal** (`notesFolderName`) | Recommended for handwriting. Creates the note directly, with no clicks or key presses, in about 30 seconds, so you can keep using the Mac. Leaves blank space (`notesWritingLines`) after each prompt section for writing with Apple Pencil on the iPad. Needs only one-time Allow prompts. |
| **Daily Readings** | Apple Journal | Pastes into Journal with simulated clicks and key presses and adds drawing boxes. Needs the System & App Protection Override permission and about 2 minutes without anyone typing. |

Each app asks before adding a second entry on the same day; they track that separately.

## Setup (about 10 minutes)

### 1. Let Safari accept scripts (one time)
Safari → Settings → Advanced → check **Show features for web developers**.
Then **Develop** menu → check **Allow JavaScript from Apple Events**.

### 2. Let the script use Journal (one time)
- **Turn off Journal's lock** (Journal → Settings). A locked Journal asks for Touch ID, which a scheduled run can't answer.
- **Accessibility:** System Settings → Privacy & Security → Accessibility. Turn on whatever runs the script (Terminal, Script Editor, `osascript`, or your Automator app). See "How the Journal step works" below.

### 3. Build the applet (recommended)
```bash
cd daily-readings-journal
./build-applet.sh
```
This creates **Daily Readings.app** in `~/Applications`. Drag it to your Dock if you like.

### 4. First run
Open **Daily Readings** and click **Allow** on each prompt (Safari, Journal, System Events). Then add it to System Settings → Privacy & Security → **System & App Protection Override** (called **Accessibility** on older macOS): click **+** and choose **Daily Readings** from your Applications folder.

After that, open it each morning as you begin your prayer. It takes about 1½ minutes with the drawing boxes; don't type or use the mouse until it finishes. If today's entry was already added, it asks before adding another.

After changing the script, run `./build-applet.sh` again. It updates only the workflow file, so the app keeps its permission. Only `./build-applet.sh --rebuild-app` replaces the app; then remove it from that list with **−** and add it again.

### Optional: run on a schedule instead
```bash
./install.sh          # 6:00 AM daily, or: ./install.sh 5 30
```
The Mac must be awake, unlocked, and idle at that time. To turn the schedule off again:
```bash
launchctl bootout gui/$(id -u)/com.dailyreadings.journal; rm ~/Library/LaunchAgents/com.dailyreadings.journal.plist
```
The installer also offers to store an Anthropic API key (from console.anthropic.com) in Keychain under the name `anthropic-api-key`. It's optional.

### Optional: parish homily notes
If `~/Library/Application Support/Daily Readings/homily-context.md` exists and isn't empty, its text is sent to Claude with each day's readings, labeled "Parish homily context (supplementary)". The readings and the liturgical day stay the main source; Claude is told to use the homily themes lightly (one or two prompts a day at most, only where they fit), giving the most weight to the newest week at the top of the file. Delete or empty the file to stop using it. It isn't part of this repository, because the notes are personal. The log says whether it was included.

### Optional: start it from an iPad or iPhone (home Wi-Fi only)
You can start **Daily Readings Notes** from an iPad with a Shortcut that SSHes into the Mac:
1. On the Mac: System Settings → General → Sharing → turn on **Remote Login**. Click the ⓘ next to it and set "Allow access for" to **Only these users**, with just your own account.
2. On the iPad: make a Shortcut with the **Run Script over SSH** action:
   - Host: the Mac's local name, e.g. `Your-iMac.local` (from `scutil --get LocalHostName`), or its LAN IP
   - Port: 22
   - User: your short macOS username (`whoami`)
   - Authentication: Password, or better, the SSH key the Shortcuts action generates (add its public key to `~/.ssh/authorized_keys` on the Mac)
   - Script: `open -a "Daily Readings Notes"`
3. Add the Shortcut to the Home Screen.

Limits: the Mac must be on, awake, logged in to your account, and on the same Wi-Fi as the iPad. It won't work away from home, and nothing here opens the Mac to the internet (no port forwarding). The `.local` name keeps working if the Mac's IP changes; if you use the IP instead, reserve it in your router. The app still asks before adding a second note on the same day, so a tap after the note is made will show that question on the Mac's screen. Never put a password in this repository.

### Testing without adding an entry
```bash
osascript -e 'run script (POSIX file ((POSIX path of (path to application support folder from user domain)) & "Daily Readings/DailyReadingsToJournal.scpt")) with parameters {"dryrun"}'
```
This fetches the readings and writes the prompts to `~/Documents/Daily Readings/test-YYYY-MM-DD.txt` only: no note, no Journal entry, no marker file.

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
| `journalShortcutName` | `""` (off) | Only set this to a Shortcut that itself creates the Journal entry. Otherwise the script pastes into Journal. |
| `useClaude` | `true` | Use Claude when a key is in Keychain |
| `claudeModel` | `claude-opus-5-5` | Model for the prompts |
| `includeReadingText` | `true` | Add the full readings below the prompts |
| `archiveSubfolder` | `Documents/Daily Readings` | Where the copies are saved |
| `quitSafariIfItWasClosed` | `true` | Quit Safari afterward if it wasn't already open |
| `addDrawingBoxes` | `true` | Add a drawing box after each prompt section |
| `drawingLabel` | `" "` (a space) | Invisible text box in each drawing, so Journal keeps it (it discards empty drawings). Set a visible label if you like. |

## Troubleshooting

- **"Safari could not run the extraction script"**: step 1 isn't turned on.
- **Nothing happened at 6:00**: the Mac must be logged in. If it was asleep, the job runs when it wakes. Check `~/Library/Logs/DailyReadingsToJournal.log`.
- **Readings show "(page layout not recognized)"**: USCCB changed its page layout. The whole page text is still captured and used, so the prompts still work. Update the selectors in `extractionJS()`.
- **Test without waiting for the schedule**: `launchctl kickstart gui/$(id -u)/com.dailyreadings.journal`

The full readings text belongs to USCCB/NABRE. This workflow copies it only into your personal journal.

## How the Journal step works

Journal has no Shortcuts action for creating an entry on this Mac, and it ignores the usual scripted key presses. So the script:
1. Opens Journal and clicks **File → New Entry**.
2. Pastes the first line (the liturgical day) into **Title** with a ⌘V sent at the hardware level, the way a real keyboard sends it.
3. Presses Return to move into the body ("Start writing…") and pastes the rest.

Things that don't work, so you don't retry them:
- Pasting everything at once puts it all in the one-line Title field and flattens it.
- Setting the text through Accessibility crashes Journal once an entry is longer than about 1,500 characters (a macOS bug).

What it needs:
- Journal's lock off, and the Mac **awake, logged in, and unlocked** at the scheduled time.
- **Nobody typing** during the half minute it runs. The key presses go to whichever app is in front, so the script checks that Journal is in front first and stops if it isn't.
- If anything fails, the entry is still saved in `~/Documents/Daily Readings/`.
