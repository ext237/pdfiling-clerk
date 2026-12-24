# Changelog

## Unreleased

- Add `ClerkKit`, a Swift package with the profile name rules, the profile model, the settings store, and the text sample.
- Refuse a profile that shares an ingest folder or an archive root with another profile, or takes PDFs from the archive root of another profile.
- Add the filing log: one writer at a time, one flushed JSON line per record, and account numbers and amounts removed from reasons.
- Add found folders: a new top-level folder of the archive root becomes a checked category, and a scan keeps the unchecked and removed states. A folder with an unsafe or reserved name is skipped.
- Wait at most 120 seconds for the model.
- Add the Mac app: a main window with Start, the current file, the counts, the new folders, the files that need attention, and a banner for each stop cause.
- Add Settings: create, rename, enable, disable, link and remove profiles; choose folders with the folder picker or by drag and drop; choose the Ollama model.
- Save folders found in an archive root, and new categories, in the settings.
- Refuse HTTP redirects from Ollama, so no request leaves the computer.
- Add the Folders page in Settings: check, add, rename and remove folder names. The list mirrors the folders of the archive root, also changes made in Finder, and a running Start sees them before each PDF.
- Start stays on and watches the ingest folders until it is turned off. Opening Settings turns Start off.
- Start loads the model before the first PDF and shows it; Start off and quitting release the model.
- The model writes the document type and the reason before it picks the folder, and unchecked folders are named as unavailable.
- Add the archive index: each PDF in the category folders of each archive, also PDFs put there in Finder, in a database in the app's container. It follows moved, changed and deleted PDFs, and rebuilds itself from the PDFs when the database is lost.
- A PDF that is already in the archive of its profile goes to `Possible Duplicates`, before any text reading or model request. The log names the archived match.
- Write the model's tags into the keywords of each filed PDF, with the app's filing data. Signed and locked PDFs, and PDFs that do not take the change, are filed unchanged.
- When no PDF waits, read the text of archived PDFs that have none, one at a time, for search.
- Add Rename files to each profile (Settings > Profile), on by default. With it off, filed PDFs keep their names. A duplicate gets the name of the archived PDF it matches.
- A PDF headed for needs-review is read once more: the first 2 and last 2 pages go through text recognition, also pages with embedded text, so handwriting such as a date is found, and the model is asked again.
- Settings > Model has an Ollama address field and a status line: whether Ollama answers, how many models it has, and what to do when it is not running or the chosen model is missing.
- Remove the duplicate check. A PDF that is already archived is filed normally; a taken name gets ` (2)`. The index refreshes while nothing is filing, not before each PDF.
- Add the Filing Log window (toolbar button in the main window): each moved PDF with its old name and its new folder and name, newest first, loaded 100 at a time, with a search and a profile filter, and Show in Finder. The history is a database in the app's container.
- The move log of each profile is now in the app's container, at `logs/<profile id>.jsonl`, not in the ingest folder.
- The index and the history wait for another connection that is writing, and are made new only when the file is damaged.
- Add the Search Archive window (⇧⌘F, or Search Archive in the main window): search the names, tags and text of archived PDFs by words or "quoted phrases", narrow by profile and folder, see the matching pages, preview the PDF at the page, and show it in Finder.
- Add Backup in Settings: export the profiles and their settings to a file with no folder access in it, and restore them from one. A restore asks first, waits while a run is filing, and asks for each folder again.
- Add Watch this folder in the background to each profile (Settings > Profile). The first checked profile installs a background check that runs about once a minute while you're logged in; the last one removes it. The check skips when the app is open and Start is off, when another run is filing, or when no PDF waits.
- The commands run in the app's own program: `PDFiling Clerk.app/Contents/Resources/clerk` with `run`, `run --profile <name>`, `status` and `check-connection`. Exit codes: 0 success, 1 wrong use, 2 run lock held, 3 model not available, 4 folder or log failed.
- Add learned sorting rules. Each PDF that the model files teaches a rule: the issuer, the document type and other words found in the text, the folder, and where the date is. Rules hold no dates, long numbers or amounts. Settings > Model > Sort with: Learned rules only files PDFs with the rules and no model; a PDF that no rule matches, or that two rules disagree on, goes to needs-review.
- Add Settings > Sorting Rules: search the rules, turn them off or on, delete them, and give a rule whose folder was removed a new folder. A backup now holds the rules too.
- The model names the subject of a PDF before it looks for a listed folder, and the folder list comes after the document text. With only one folder in the archive, every PDF went into it.
- The starter folders are now 20, with Checks, Loans, Education, Donations and Travel added. An archive root with no folder gets them again, also after every folder was deleted.
- New folder names from the model are in Title Case.
- The Filing Log has a Filed by column: the model name, or "Rule:" and the sorting rule that filed the PDF.
