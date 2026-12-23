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
