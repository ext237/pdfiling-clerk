# pdfiling-clerk

<p align="center">
  <img src="Resources/Branding/readme-hero.png" alt="PDFiling Clerk, a macOS app for PDF sorting with local or hosted AI" width="100%">
</p>

A macOS filing clerk for your paperless office. PDFiling Clerk reads, renames, and sorts PDFs into folders using a local or hosted language model, with a plain-text log of every filing decision.

## Overview

The project is at an early stage. The shared Swift package `ClerkKit` holds the first parts: the profile model, the settings store, and text sampling. No app window and no command-line tool exist yet.

## Requirements

- macOS with Xcode 27.3 or later.
- Swift 6.4.

## Getting started

Run the tests from the `ClerkKit` folder:

```
cd ClerkKit
swift test
```

## Documentation

- [docs/README.md](docs/README.md) lists the features and where each document is.
- [docs/project/PROJECT.md](docs/project/PROJECT.md) is the project spec.
- [docs/project/architecture.md](docs/project/architecture.md) describes the structure of the code.

## License

See [LICENSE](LICENSE).
