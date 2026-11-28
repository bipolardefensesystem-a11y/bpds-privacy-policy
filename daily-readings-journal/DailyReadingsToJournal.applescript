-- DailyReadingsToJournal.applescript
-- Opens today's USCCB Daily Readings in Safari, extracts the readings,
-- writes prayer & meditation prompts, saves a copy to disk, and adds the
-- entry to Apple Journal.
--
-- Runs from: Script Editor, Automator ("Run AppleScript" action),
-- osascript, or launchd (see com.dailyreadings.journal.plist).
--
-- One-time requirement: Safari > Settings > Advanced > "Show features for
-- web developers", then Develop menu > "Allow JavaScript from Apple Events".

use AppleScript version "2.7"
use framework "Foundation"
use scripting additions

-- ===================== Settings =====================
property journalShortcutName : "Daily Readings to Journal" -- Shortcut that creates the Journal entry (optional)
property useClaude : true -- false = always use the built-in offline prompt template
property claudeModel : "claude-sonnet-5-5"
property keychainService : "anthropic-api-key" -- Keychain item holding your Anthropic API key
property archiveSubfolder : "Documents/Daily Readings" -- relative to your home folder
property includeReadingText : true -- append the full reading text below the prompts
property quitSafariIfItWasClosed : true
-- ====================================================

on run
	try
		return my mainWorkflow()
	on error errMsg number errNum
		my logLine("FAILED (" & errNum & "): " & errMsg)
		if errNum is not -128 then
			set alertMsg to errMsg & return & return & "Details: ~/Library/Logs/DailyReadingsToJournal.log"
			display alert "Daily Readings stopped" message alertMsg as warning
		end if
		error errMsg number errNum
	end try
end run

on mainWorkflow()
	my logLine("---- Start")
	set theDate to current date
	set readingURL to my readingsURLForDate(theDate)
	set isoDate to my isoDateString(theDate)

	-- 1. Read the page in Safari
	my logLine("Opening " & readingURL)
	set info to my parseJSON(my fetchReadingsWithSafari(readingURL))
	my logLine("Parsed " & (count of (|readings| of info)) & " readings")

	set dayTitle to my textOr(|title| of info, "Daily Readings")
	set lectionary to my textOr(|lectionary| of info, "")
	set readingsList to |readings| of info

	set readingsText to ""
	set citationLines to ""
	repeat with r in readingsList
		set h to my textOr(|heading| of r, "Reading")
		set c to my textOr(|cite| of r, "")
		set readingsText to readingsText & h & " — " & c & linefeed & (|passage| of r) & linefeed & linefeed
		set citationLines to citationLines & "• " & h & ": " & c & linefeed
	end repeat

	-- 2. Write the prompts (Claude if a key is available, otherwise the offline template)
	set promptsText to missing value
	set promptSource to "offline template"
	if useClaude then
		set apiKey to my keychainSecret(keychainService)
		if apiKey is not "" then
			try
				set promptsText to my promptsFromClaude(apiKey, dayTitle, theDate, readingsText)
				set promptSource to "Claude"
			on error errMsg
				display notification "Using offline template instead. " & errMsg with title "Daily Readings" subtitle "Claude request failed"
			end try
		end if
	end if
	if promptsText is missing value then set promptsText to my offlinePrompts(readingsList)
	my logLine("Prompts written (" & promptSource & ")")

	-- 3. Assemble the entry
	set headerLine to dayTitle
	set subLine to (date string of theDate)
	if lectionary is not "" then set subLine to subLine & " · Lectionary " & lectionary
	set entryText to headerLine & linefeed & subLine & linefeed & linefeed & ¬
		"Today's readings" & linefeed & citationLines & linefeed & ¬
		promptsText & linefeed & linefeed
	if includeReadingText then set entryText to entryText & "— The Readings —" & linefeed & linefeed & readingsText
	set entryText to entryText & "Source: " & readingURL & linefeed

	-- 4. Save a copy, then send to Journal
	set filePath to my saveEntry(entryText, isoDate)
	my logLine("Saved " & filePath)
	set method to my sendToJournal(entryText, filePath)
	my logLine("Sent to Journal via " & method)

	display notification dayTitle & " — added via " & method & " (prompts: " & promptSource & ")" with title "Daily Readings"
	return filePath
end mainWorkflow

-- ===================== USCCB / Safari =====================

on readingsURLForDate(d)
	set mm to my pad2((month of d) as integer)
	set dd to my pad2(day of d)
	set yy to text -2 thru -1 of ((year of d) as string)
	return "https://bible.usccb.org/bible/readings/" & mm & dd & yy & ".cfm"
end readingsURLForDate

on fetchReadingsWithSafari(theURL)
	set js to my extractionJS()
	set wasRunning to application "Safari" is running
	set jsonText to missing value
	set lastErr to ""
	tell application "Safari"
		activate
		make new document with properties {URL:theURL}
		delay 1
		-- Track the window by its id: a document reference by name breaks once the page title loads.
		set winID to id of front window
		my logLine("Safari window " & winID & " opened")
		repeat 60 times
			delay 1
			try
				set ready to do JavaScript "(document.readyState === 'complete' && document.querySelectorAll('.b-verse').length > 0) ? 'yes' : (document.readyState === 'complete' ? 'empty' : 'no')" in current tab of window id winID
				if ready is "yes" then exit repeat
				if ready is "empty" then
					delay 3 -- give late content a moment, then fall back to whatever is there
					exit repeat
				end if
			on error e
				set lastErr to e
				if e contains "Allow JavaScript" or e contains "Apple Events" then exit repeat
			end try
		end repeat
		my logLine("Page wait finished; last error: " & lastErr)
		try
			set jsonText to do JavaScript js in current tab of window id winID
		on error e
			set lastErr to e
		end try
		try
			close window id winID
		end try
	end tell
	if quitSafariIfItWasClosed and not wasRunning then tell application "Safari" to quit
	if jsonText is missing value then
		error "Safari could not read the page. In Safari turn on Develop > Allow JavaScript from Apple Events, then run again." & return & return & "Safari said: " & lastErr
	end if
	return jsonText
end fetchReadingsWithSafari

-- Runs inside the USCCB page. Uses only single quotes and no backslashes so it
-- can live inside this AppleScript string unchanged.
on extractionJS()
	return "(function(){
var NL=String.fromCharCode(10);
function clean(s){return (s||'').split(NL).map(function(l){return l.trim();}).filter(function(l){return l.length>0;}).join(NL);}
var out={title:'',lectionary:'',readings:[]};
var t=document.querySelector('.b-lectionary h2')||document.querySelector('.wr-block h2')||document.querySelector('main h2')||document.querySelector('h2');
if(t){out.title=clean(t.innerText);}
var m=(document.body.innerText||'').match(/Lectionary:[ ]*([0-9]+)/);
if(m){out.lectionary=m[1];}
var blocks=document.querySelectorAll('.b-verse');
for(var i=0;i<blocks.length;i++){
var b=blocks[i];
var h=b.querySelector('.content-header .name')||b.querySelector('h3');
var c=b.querySelector('.content-header .address')||b.querySelector('.address');
var p=b.querySelector('.content-body');
if(!p){continue;}
out.readings.push({heading:h?clean(h.innerText):'Reading',cite:c?clean(c.innerText):'',passage:clean(p.innerText)});
}
if(out.readings.length===0){
var main=document.querySelector('main')||document.body;
out.readings.push({heading:'Readings',cite:'(page layout not recognized)',passage:clean(main.innerText).slice(0,12000)});
}
return JSON.stringify(out);
})();"
end extractionJS

-- ===================== Prompt generation =====================

on promptsFromClaude(apiKey, dayTitle, theDate, readingsText)
	set systemPrompt to "You are a warm, theologically careful Catholic spiritual director. From the day's Mass readings you write a short guided prayer time for a personal journal. Stay faithful to Catholic teaching and the Church's reading of Scripture; do not invent details that are not in the readings. Quote only brief phrases from the readings. Write plain text only: no Markdown symbols such as #, *, or **. Use the section headings exactly as given, each on its own line, followed by a blank line."
	set userPrompt to "Liturgical day: " & dayTitle & linefeed & "Date: " & (date string of theDate) & linefeed & linefeed & ¬
		"Write today's prayer and meditation prompts with these sections:" & linefeed & ¬
		"THEME — one sentence naming the thread that ties the readings together." & linefeed & ¬
		"OPENING PRAYER — 3 to 4 sentences addressed to God, drawing on today's readings." & linefeed & ¬
		"LECTIO DIVINA — Read: name one Gospel word or phrase to linger on. Meditate: two questions. Pray: a one-line prayer to speak in your own words. Rest: one sentence inviting silent contemplation." & linefeed & ¬
		"REFLECTING ON EACH READING — for every reading, its name and citation, a one-sentence summary, and two personal journaling questions." & linefeed & ¬
		"TODAY'S RESOLUTION — one small, concrete action for today." & linefeed & ¬
		"EVENING EXAMEN — two questions to review the day in light of the readings." & linefeed & ¬
		"CLOSING PRAYER — 2 to 3 sentences, ending with Amen." & linefeed & linefeed & ¬
		"Today's readings:" & linefeed & linefeed & readingsText

	set ca to current application
	set body to {|model|:claudeModel, |max_tokens|:2000, |system|:systemPrompt, |messages|:{{|role|:"user", |content|:userPrompt}}}
	set jsonData to ca's NSJSONSerialization's dataWithJSONObject:body options:0 |error|:(missing value)

	set tmpDir to POSIX path of (path to temporary items from user domain)
	set reqPath to tmpDir & "daily-readings-request.json"
	set hdrPath to tmpDir & "daily-readings-headers.txt"
	jsonData's writeToFile:reqPath atomically:true
	-- The key goes into a private header file, not onto the command line.
	set hdr to ca's NSString's stringWithString:("x-api-key: " & apiKey & linefeed & "anthropic-version: 2023-06-01" & linefeed & "content-type: application/json" & linefeed)
	hdr's writeToFile:hdrPath atomically:true encoding:(ca's NSUTF8StringEncoding) |error|:(missing value)
	do shell script "chmod 600 " & quoted form of hdrPath

	try
		set responseText to do shell script "/usr/bin/curl -sS --max-time 180 -H @" & quoted form of hdrPath & " --data-binary @" & quoted form of reqPath & " https://api.anthropic.com/v1/messages" without altering line endings
	on error e
		do shell script "rm -f " & quoted form of hdrPath & " " & quoted form of reqPath
		error "Network error: " & e
	end try
	do shell script "rm -f " & quoted form of hdrPath & " " & quoted form of reqPath

	set resp to my parseJSON(responseText)
	set apiMessage to missing value
	try
		set apiMessage to |message| of (|error| of resp)
	end try
	if apiMessage is not missing value then error "API error: " & apiMessage
	set outText to ""
	repeat with block in (|content| of resp)
		try
			if (|type| of block) is "text" then set outText to outText & (|text| of block)
		end try
	end repeat
	if outText is "" then error "Empty response from Claude"
	return outText
end promptsFromClaude

-- Works with no network beyond USCCB and no API key.
on offlinePrompts(readingsList)
	set gospelCite to ""
	set psalmCite to ""
	set firstCite to ""
	set psalmResponse to ""
	repeat with r in readingsList
		set h to my textOr(|heading| of r, "")
		set c to my textOr(|cite| of r, "")
		if h contains "Gospel" and gospelCite is "" then set gospelCite to c
		if h contains "Psalm" and psalmCite is "" then
			set psalmCite to c
			try
				set psalmResponse to paragraph 1 of (|passage| of r)
			end try
		end if
		if (h contains "Reading 1" or h contains "Reading I") and firstCite is "" then set firstCite to c
	end repeat

	set t to "OPENING PRAYER" & linefeed & linefeed & ¬
		"Come, Holy Spirit. Quiet my heart and open my ears, so that the Word I read today may take root in me and bear fruit. Through Christ our Lord. Amen." & linefeed & linefeed
	set t to t & "LECTIO DIVINA" & linefeed & linefeed & ¬
		"Read: Read the Gospel (" & gospelCite & ") slowly, twice. Underline the word or phrase that catches you." & linefeed & ¬
		"Meditate: Why might God have drawn my attention to that phrase today? Where in my life does it touch something real?" & linefeed & ¬
		"Pray: Speak to Jesus honestly about what stirred in you: gratitude, resistance, longing, or need." & linefeed & ¬
		"Rest: Sit in silence for two or three minutes, simply letting yourself be with him." & linefeed & linefeed
	set t to t & "REFLECTING ON EACH READING" & linefeed & linefeed
	if firstCite is not "" then set t to t & "First Reading (" & firstCite & ")" & linefeed & ¬
		"• What does this passage reveal about who God is?" & linefeed & ¬
		"• Which person or moment in it do I most identify with, and why?" & linefeed & linefeed
	if psalmCite is not "" then
		set t to t & "Responsorial Psalm (" & psalmCite & ")" & linefeed
		if psalmResponse is not "" then set t to t & "Response: " & psalmResponse & linefeed
		set t to t & "• Pray the response slowly several times today. What does it ask of me?" & linefeed & ¬
			"• When have I lived this psalm's prayer myself?" & linefeed & linefeed
	end if
	if gospelCite is not "" then set t to t & "Gospel (" & gospelCite & ")" & linefeed & ¬
		"• What is Jesus inviting me to believe, change, or do?" & linefeed & ¬
		"• If I had been there, what would I have said to him afterward?" & linefeed & linefeed
	set t to t & "TODAY'S RESOLUTION" & linefeed & linefeed & ¬
		"Choose one concrete way to live today's Gospel before evening, and write it here: ______" & linefeed & linefeed
	set t to t & "EVENING EXAMEN" & linefeed & linefeed & ¬
		"• Where did I notice God's presence today?" & linefeed & ¬
		"• Where did I live today's Word, and where did I resist it?" & linefeed & linefeed
	set t to t & "CLOSING PRAYER" & linefeed & linefeed & ¬
		"Lord, your word is a lamp for my feet. Help me carry what I received today into every encounter, and bring me back to you tomorrow. Amen."
	return t
end offlinePrompts

-- ===================== Output =====================

on saveEntry(entryText, isoDate)
	set ca to current application
	set folderPath to (POSIX path of (path to home folder)) & archiveSubfolder
	ca's NSFileManager's defaultManager()'s createDirectoryAtPath:folderPath withIntermediateDirectories:true attributes:(missing value) |error|:(missing value)
	set filePath to folderPath & "/" & isoDate & ".txt"
	set s to ca's NSString's stringWithString:entryText
	s's writeToFile:filePath atomically:true encoding:(ca's NSUTF8StringEncoding) |error|:(missing value)
	return filePath
end saveEntry

on sendToJournal(entryText, filePath)
	-- Preferred: a Shortcut that uses Journal's "Create Journal Entry" action.
	try
		set shortcutNames to paragraphs of (do shell script "/usr/bin/shortcuts list")
		if shortcutNames contains journalShortcutName then
			do shell script "/usr/bin/shortcuts run " & quoted form of journalShortcutName & " --input-path " & quoted form of filePath
			return "Shortcut"
		end if
	end try

	-- Fallback: drive Journal's own menus. Needs Accessibility permission for
	-- whatever runs this script (Script Editor, Terminal/osascript, or your app).
	set the clipboard to entryText
	do shell script "open -a Journal"
	tell application "System Events"
		repeat 20 times
			if exists process "Journal" then exit repeat
			delay 0.5
		end repeat
		if not (exists process "Journal") then error "Journal did not open."
		tell process "Journal"
			set frontmost to true
			delay 2 -- let the window and any Touch ID unlock finish
			-- Prefer File > New Entry (whatever Journal names it); fall back to Cmd-N.
			set madeNew to false
			try
				repeat with mi in (menu items of menu 1 of menu bar item "File" of menu bar 1)
					set itemName to name of mi
					if itemName is not missing value and itemName starts with "New" and (enabled of mi) then
						click mi
						set madeNew to true
						exit repeat
					end if
				end repeat
			end try
			if not madeNew then keystroke "n" using command down
			delay 2
			-- Paste via Edit > Paste if present, otherwise Cmd-V.
			try
				click menu item "Paste" of menu 1 of menu bar item "Edit" of menu bar 1
			on error
				keystroke "v" using command down
			end try
		end tell
	end tell
	return "Journal (pasted)"
end sendToJournal

-- ===================== Helpers =====================

on parseJSON(jsonText)
	set ca to current application
	set theData to (ca's NSString's stringWithString:jsonText)'s dataUsingEncoding:(ca's NSUTF8StringEncoding)
	set obj to ca's NSJSONSerialization's JSONObjectWithData:theData options:0 |error|:(missing value)
	if obj is missing value then error "Could not parse JSON: " & (text 1 thru (min(200, length of jsonText)) of jsonText)
	return item 1 of ((ca's NSArray's arrayWithObject:obj) as list)
end parseJSON

on logLine(msg)
	try
		set logPath to (POSIX path of (path to home folder)) & "Library/Logs/DailyReadingsToJournal.log"
		set stamp to do shell script "date '+%Y-%m-%d %H:%M:%S'"
		do shell script "echo " & quoted form of (stamp & "  " & msg) & " >> " & quoted form of logPath
	end try
end logLine

on keychainSecret(serviceName)
	try
		return do shell script "/usr/bin/security find-generic-password -s " & quoted form of serviceName & " -w"
	on error
		return ""
	end try
end keychainSecret

on textOr(v, fallback)
	try
		if v is missing value then return fallback
		set s to v as text
		if s is "" then return fallback
		return s
	on error
		return fallback
	end try
end textOr

on min(a, b)
	if a < b then return a
	return b
end min

on pad2(n)
	return text -2 thru -1 of ("0" & n)
end pad2

on isoDateString(d)
	return ((year of d) as string) & "-" & my pad2((month of d) as integer) & "-" & my pad2(day of d)
end isoDateString
