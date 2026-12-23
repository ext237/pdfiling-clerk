# Changelog

## Unreleased

- Add `ClerkKit`, a Swift package with the profile name rules, the profile model, the settings store, and the text sample.
- Refuse a profile that shares an ingest folder or an archive root with another profile, or takes PDFs from the archive root of another profile.
- Add the filing log: one writer at a time, one flushed JSON line per record, and account numbers and amounts removed from reasons.
- Add found folders: a new top-level folder of the archive root becomes a checked category, and a scan keeps the unchecked and removed states. A folder with an unsafe or reserved name is skipped.
- Wait at most 120 seconds for the model.
