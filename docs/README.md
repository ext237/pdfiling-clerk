# Project documents

The index of the project documents: each feature, its status, and where each document is.

**Project code:** CLERK

The project spec is [project/PROJECT.md](project/PROJECT.md): goals, non-goals, constraints, and the feature map.

The architecture is [project/architecture.md](project/architecture.md): the components, the allowed dependencies, and the storage. The decision records are in [project/decisions/](project/decisions/).

The owner's source of requirements is [../app-documentation/PDFiling_Clerk_Spec.md](../app-documentation/PDFiling_Clerk_Spec.md).

Feature documents are in `features/<ID>-<description>/`. Read the feature spec file first.

## Features

| Feature | Name | Status |
| --- | --- | --- |
| [CLERK-001](features/CLERK-001-filing-profiles/) | Filing profiles and folder access | Approved |
| [CLERK-002](features/CLERK-002-text-extraction/) | Text extraction and OCR | Approved |
| [CLERK-003](features/CLERK-003-classification/) | Classification modes and model providers | Approved |
| [CLERK-004](features/CLERK-004-filing-engine/) | Filing engine, log, and crash recovery | Approved |
| [CLERK-005](features/CLERK-005-archive-index/) | Archive index, tags, and duplicate check | Approved |
| [CLERK-006](features/CLERK-006-processing-control/) | Processing control and Recent Activity | Approved |
| [CLERK-007](features/CLERK-007-filing-categories/) | Filing categories | Approved |
| [CLERK-008](features/CLERK-008-learned-rules/) | Learned rules and Local Rules mode | Approved |
| [CLERK-009](features/CLERK-009-review-and-undo/) | Filing Log, review, and undo | Approved |
| [CLERK-010](features/CLERK-010-archive-search/) | Archive search | Approved |
| [CLERK-011](features/CLERK-011-cli-and-background/) | Command-line tool and background watching | Approved |
| [CLERK-012](features/CLERK-012-settings-backup/) | Settings backup and restore | Approved |
