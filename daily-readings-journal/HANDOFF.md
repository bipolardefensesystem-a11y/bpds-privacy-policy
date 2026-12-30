# Handoff: Daily Readings → Prayer Prompts → Journal

Status notes for whoever picks this up next. Last updated Nov 29, 2026, after the first working session on the iMac.

## Goal
A daily scheduled task on macOS that:
1. Opens the USCCB Daily Readings page in **Safari** (`https://bible.usccb.org/bible/readings/MMDDYY.cfm`).
2. Writes **prayer and meditation prompts** from that day's readings.
3. Adds the result to Apple **Journal** as one entry.

## Status: working end to end (verified Nov 29, 2026)
A run with no help put a correct entry in Journal:
- **Title:** the liturgical day ("First Sunday of Advent")
- **Body:** the date and lectionary line; the Opening Prayer; each reading's text followed by its **Reflect** questions and a drawing box; **Lectio Divina** (moved after the Gospel, Nov 29) and a box; Today's Resolution and a box; the Evening Examen and a box; the Closing Prayer; the source link.

Prompts: with an API key in Keychain (`anthropic-api-key`), Claude writes them for each day's readings. The request uses model `claude-opus-5-5`, `anthropic-version: 2026-10-21`, `output_config` effort `high` plus a `json_schema` format (`opening`, `reflections[]`, `closing`), and server-side fallbacks (`fallbacks: "default"` with beta `server-side-fallback-2026-07-01`). A refusal or a reply cut off at `max_tokens` raises an error, and the script falls back to the template. Verified live on Nov 29 at 1:44 PM: claude-opus-5-5 answered in about 20 seconds, with prompts tailored to the First Sunday of Advent readings. (The key first stored in Keychain was invalid, and the Console account then needed credit; both were fixed by the user.)

## Notes version (added Nov 29, 2026; the user's main app now)
Journal's inline drawing boxes turned out too limited for handwriting, so the user moved to Apple Notes. **Daily Readings Notes.app** (`com.dailyreadings.notes`) is a second launcher that runs the same workflow with `run script … with parameters {"notes"}`. The workflow's `on run argv` sets `outputTarget` to "notes", and `sendToNotes()` builds simple HTML (`notesHTML()`: an `<h1>` title, bold all-capitals headings and "Reflect", `notesWritingLines` (3) empty lines wherever `{{DRAW}}` is, and a linked source URL). It then runs `make new note at folder notesFolderName of default account` (iCloud, folder **Journal**, chosen by the user). No GUI scripting and no Accessibility permission. Its marker file is `.YYYY-MM-DD.notes.added`. Verified Nov 29 at 2:39 PM: the note was created with the formatting checked in Notes.

## Parish homily context (added Nov 29, 2026)
The user wants their parish's Advent homilies to guide the prompts. The notes live in `~/Library/Application Support/Daily Readings/homily-context.md` (personal; **not** in this public repo). The user adds a section at the top each Sunday. `homilyContext()` reads it as UTF-8; if it's non-empty, `claudeRequestBody()` appends it to the user message between `=== Parish homily context (supplementary) ===` markers and adds a paragraph to the system prompt: readings and liturgical day remain primary, use the homily lightly and only where it fits, newest week weighted most, at most one or two prompts a day, never forced, faithful to Church teaching. Escaping is handled by `NSJSONSerialization`. Missing or empty file = request unchanged. The template fallback is unchanged. The log records `Homily context included (N characters)` or `not included`, and Claude failures are now logged too.

**Dry run:** `run script … with parameters {"dryrun"}` (command in README) skips the marker check, writes `~/Documents/Daily Readings/test-YYYY-MM-DD.txt`, and sends nothing. Verified Nov 29 at 6:41 PM: Claude (claude-opus-5-5) answered with homily context included; the homily showed up in the Gospel reflection ("live this Advent awake instead of just getting through it"), the Resolution (a ten-second prayer before picking up the phone) and the Examen ("the work entrusted to me"), while the rest followed the readings.

## Psalm and Alleluia layout (added Dec 1, 2026)
In the Responsorial Psalm and the Alleluia / Verse before the Gospel / Gospel Acclamation (`isResponseSection()` matches the heading), `setApartResponses()` puts one blank line before and after every line starting with `R.`. There's no blank line at the start or end of the section, and never two in a row. Line breaks were already preserved: Safari's `innerText` turns `<br>` into newlines, `clean()` keeps every non-empty line, and `notesHTML()` writes one `<div>` per line. So nothing was collapsing; stanzas just had no space between them. This runs in the shared entry assembly, so Notes, Journal and the saved .txt all get it. Readings I and II and the Gospel are unchanged, and there's no new styling. Checked offline on Nov 29 (Ps 80, Alleluia Ps 85:8) and Dec 1 (Ps 72, Alleluia) by loading the compiled script and running the real pages through `notesHTML()`, then a Dec 1 dry run. Headings with no citation (e.g. the Alleluia on some days, like Dec 1) are now just the name, such as "ALLELUIA", with no " — " (in the entry and in the readings text sent to Claude). Checked on Nov 29 ("ALLELUIA — Psalm 85:8") and Dec 1 ("ALLELUIA").

**Bold responses (Notes only, Dec 2):** `notesHTML()` remembers whether the last heading was a psalm or Alleluia section (`isResponseSection()`), and inside one it writes each `R.` line as `<div><b>…</b></div>`, the same markup headings use. "Reflect" or the next heading ends the section. Journal and the .txt copy stay plain, with no asterisks. Checked offline on Nov 29 and Dec 1: every R. line in those sections is bold, and nothing else changed. A Dec 2 dry run left today's real note marker (7:49 AM) alone.

## Slow page loads (fixed Dec 29, 2026)
On Dec 29 both runs made an entry titled "Daily Readings" with "READINGS — (page layout not recognized)" and no Scripture. The page format hadn't changed. A new Safari tab reports `readyState` "complete" while it's still blank, so when the site was slow to answer, the script gave up about 4 seconds in and read an empty page. Now `fetchReadingsWithSafari()` waits up to about 60 seconds for the reading headings themselves. If they never appear, the run stops with an alert, and no file, note or marker is made. The "layout not recognized" fallback is used only when the page has real text with a Lectionary number. Checked with a local copy of the page served 8 seconds late (old script: same broken entry; new script: all 4 readings), a page with no readings (stops, nothing saved), and a live Dec 29 dry run.

## Morning page failures (Dec 30, 2026)
At 7:32 AM on Dec 30 the run waited the full 60 seconds and found no readings in Safari's tab (no JavaScript error), so nothing was added. The live page was fine when checked from a cloud session the same morning, and the extraction code pulled all 4 readings from it. Dec 29's morning failures look the same; afternoon runs worked. The likeliest cause is that Safari's page didn't load early in the morning (for example, the network still reconnecting after the Mac woke). Not confirmed.

Changes:
- **Readiness check:** no longer waits for `readyState` "complete", which also waits for the page's analytics and ad scripts. It now accepts the page once the readings' headings are present and the HTML is fully parsed (`interactive`). Offline test: with today's page and one resource that never finished loading, the old check stayed "no" and the new one said "yes".
- **Retries:** up to 3 tries of 45 seconds each. Between tries it waits 5 seconds and reloads the URL.
- **Log detail:** when the page isn't ready, the log records Safari's `readyState`, the heading count, the URL, the page title and the length of the body text, so the next failure shows what Safari actually had (blank page, offline page, a "verify you are human" check, or a different page).

## iPad Shortcut launch (started Dec 6, 2026)
The user wants to start Daily Readings Notes from their iPad: an iPadOS Shortcut with **Run Script over SSH** running `open -a "Daily Readings Notes"` on the iMac (setup steps in README). Mac-side findings on Dec 6:
- Remote Login was **off** (nothing listening on port 22). Turning it on needs admin rights, so the user does it in System Settings → General → Sharing → Remote Login, with access limited to their own account. Their account is already in the `com.apple.access_ssh` group.
- Host: the `.local` Bonjour name from `scutil --get LocalHostName`, with the LAN IP (Wi-Fi, en1) as a fallback. Username: the short name from `whoami`. Use the `.local` name, or reserve the IP in the router.
- The app is `~/Applications/Daily Readings Notes.app` (`com.dailyreadings.notes`). LaunchServices finds it, so `open -a "Daily Readings Notes"` resolves.
- Power: system sleep is 1 minute (often held off by running apps), display sleep 180 minutes, Wake for network access (`womp`) is on, Power Nap is on, and the macOS firewall is off. No power settings were changed.
- Home network only: no port forwarding and no firewall changes. No passwords go in the repo.
- Still to do: the user turns on Remote Login and builds the Shortcut, then a first SSH test from the iPad.

## How it's run now
The user starts it each morning with **Daily Readings.app** (`~/Applications`), built by `build-applet.sh`. The 6:00 AM LaunchAgent was **removed** at the user's request; `install.sh` can bring it back. The applet writes a marker file (`~/Documents/Daily Readings/.YYYY-MM-DD.added`) and asks before adding a second entry on the same day.

## Files (`daily-readings-journal/` on branch `claude/eloquent-cerf-6n0bh1`)
| File | Purpose |
|---|---|
| `DailyReadingsToJournal.applescript` | The workflow. Settings are at the top. |
| `com.dailyreadings.journal.plist` | LaunchAgent template, daily at 6:00 AM. |
| `build-applet.sh` | Compiles the workflow to `~/Library/Application Support/Daily Readings/DailyReadingsToJournal.scpt`. With `--rebuild-app` (or when it's missing), also builds the fixed launcher `~/Applications/Daily Readings.app`, which `run script`s that file in its own process. |
| `install.sh` | Compiles to `~/Library/Scripts/DailyReadingsToJournal.scpt` and loads the LaunchAgent. It offers to store an API key in Keychain (`anthropic-api-key`). |
| `README.md` | Setup and troubleshooting. |

## What was found and fixed on the iMac
1. **Safari reference:** the script now tracks the Safari window by id; it used to refer to the document by name.
2. **Reading extraction:** the USCCB page has no `.content-body`. Each reading is `.b-verse .content-header` (`.name`, `.address`), followed by sibling `<p>` elements. `extractionJS()` now walks those siblings and gets all 5 readings.
3. **The "Daily Readings to Journal" Shortcut does nothing.** It only passes its input back out, because Journal has no "Create Journal Entry" action on this Mac. `journalShortcutName` is now `""`, so the script skips it.
4. **Journal input.** What doesn't work:
   - System Events `keystroke` and Edit → Paste: ignored.
   - Setting `value` through Accessibility: Journal **crashes** once the text is past about 1,500 characters (EXC_GUARD in AXPTranslator, a macOS bug). Setting `AXSelectedText` to append: silently ignored.

   **What works:** a ⌘V posted with `CGEventPost` at the HID level (JXA, in `hardwareKey()`). It must run in-process (`run script … in "JavaScript"`). A child `osascript` doesn't inherit the applet's permission, so its key presses are silently dropped.
5. **Title and body.** The entry has a one-line Title field above the body. The script HID-clicks into Title (window position + 300, 73), pastes line 1, HID-clicks into the body (+300, 105), then pastes the rest as plain text. Pasting everything into Title flattens it. When launched from the applet, the cursor wasn't in Title, so a bare ⌘V only beeped; that's why it clicks first. Verified from Daily Readings.app on Nov 29 at 12:59 PM.
6. **Journal lock.** The user turned off Journal's lock, because Touch ID can't be answered by a scheduled run.
8. **Drawing boxes (iPad).** Entry → Add Drawing inserts an inline drawing at the cursor, but Journal **discards empty drawings** on Done, so the script pastes `drawingLabel` into each one; it becomes a text box inside the drawing. The default is a single space: invisible, nothing to delete before writing, and still enough for Journal to keep the box (verified Nov 29). Escape doesn't leave drawing mode. The working sequence is: Done (toolbar button via System Events), then Entry → Edit Entry, an HID scroll to the top, an HID click on the first body line (window + 300, 105), Cmd-Down, then paste the next section. Sections are separated by a `{{DRAW}}` marker in `entryText`, which is removed from the saved .txt. Verified with 7 boxes on Nov 29 at 1:06 PM; the run takes about 1½ minutes.
7. **Layout.** The "Today's readings" list was removed. Each reading is now followed by its reflection, and Resolution, Examen, and Closing Prayer come after the readings.

## Requirements at run time
- Safari: Develop → **Allow JavaScript from Apple Events** must be on (it is).
- **Daily Readings.app** listed under Privacy & Security → **System & App Protection Override** (this macOS's name for the old Accessibility list; the page now called "Accessibility" only lists assistive tools). Only a launcher rebuild needs it removed and re-added, because the ad hoc signature changes; workflow updates don't.
- Mac awake, logged in, and unlocked. Nobody typing during the run (about 30 seconds), because HID key presses go to the frontmost app. The script checks that Journal is in front before pasting and stops if it isn't.

## Next steps
- Confirm the applet's first run: the permission prompts, then the Accessibility grant. Check `~/Library/Logs/DailyReadingsToJournal.log` and Journal.
- Optional: add an API key with `security add-generic-password -a "$USER" -s anthropic-api-key -w`, then test the Claude path. It expects JSON (`opening`, `reflections[]`, `closing`) and falls back to the template on any error.
- Pushing from the iMac: the `origin` remote is HTTPS and has no stored credentials, but the SSH key `~/.ssh/id_ed25519_github` works. Push with `git push git@github.com:bipolardefensesystem-a11y/bpds-privacy-policy.git claude/eloquent-cerf-6n0bh1` (or switch `origin` to the SSH URL).
- Optional: replace `sample-2026-11-27.txt` with an example in the current layout.
