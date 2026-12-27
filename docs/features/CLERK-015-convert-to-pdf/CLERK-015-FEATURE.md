# CLERK-015-FEATURE: Convert other files to PDF

When an image, a text document or a saved email lands in the ingest folder, the app can turn it into a PDF on the Mac and sort that PDF like any other.

**Status:** Built, waiting for the owner's hand test
**Approved by:** ext237, 2026-12-25 (decisions in the conversation of that day)
**Sources:** Owner, 2026-12-25: "should we consider settings that allow a user to drag other types of files (docs, docx) and they be converted into PDFs and sorted?" "I don't want this small app to start trying to control other apps with scripts, so I'm happy to keep it limited to the type of files that can be done natively within the app (through mac os)." Email: "I think one pdf. and if a pdf has an image that is rendered or encoded in the email, I think that's fine to render as well. I agree, no outside links or resources need to be included."
**Goals:** CLERK-G01

## Goal

A photo of a receipt, a Word letter or a saved email is filed in the right folder as a PDF, with no other app and nothing sent off the Mac.

## Digest and open items

**Digest:**
- Three kinds, each one checkbox of the profile, all off by default: images, text documents, emails.
- Images: JPEG, PNG, HEIC, HEIF, TIFF, GIF, BMP, WebP. Text documents: Word (.doc, .docx), RTF, RTF with pictures (.rtfd), OpenDocument text (.odt), plain text, HTML, Safari web archives (.webarchive). Emails: .eml.
- macOS does the reading and the drawing. No other app is opened or scripted.
- An email becomes one PDF: a header block (From, To, Cc, Date, Subject), the message, the pictures inside the message, and the names of its attachments.
- Nothing is loaded from the internet: remote pictures, style sheets and scripts are removed before a document or email is drawn.
- The PDF is sorted as usual, and the original file follows the same choice as compression: Trash, Original Copies, or Delete.

**Decisions made while writing (owner to confirm):**
- All three checkboxes start off, so files that the app did not touch before are not moved without the owner's choice.
- The settings are on the Compression page, renamed **Convert & Compress**. The original-file choice is titled "After PDF Conversion or Compression".
- Pages are US Letter where the Mac uses US measurements, otherwise A4, with 1-inch margins for documents and emails.
- A file over 50 MB is not converted; it stays in the ingest folder with a reason.

## Scope

**Included:**

- The three kinds above, from any folder that the profile scans (CLERK-004).
- The checkboxes in Settings.
- The Filing Log reason "Converted to PDF from a <kind> file."

**Not included:**

- Pages, Numbers, Keynote, Excel, PowerPoint and Outlook .msg files. Reason: macOS cannot read them without their apps, and the owner does not want the app to control other apps.
- Attachments of an email as separate documents. Reason: owner, "I think one pdf."
- Files already in the archive.

## Requirements

**CLERK-015-R01** Each profile must have three settings, all off by default, in its own settings: **Images**, **Text documents**, **Emails**. A linked profile uses the settings of its source (CLERK-001-R12).

**CLERK-015-R02** Settings must show the R01 checkboxes in a **Convert to PDF** section at the top of the **Convert & Compress** page (the Compression page of CLERK-014), each with one line that lists its file types.

- The original-file choice of CLERK-014-R02 is titled "After PDF Conversion or Compression" and is on while any R01 setting or any CLERK-014 setting that changes files is on.

**CLERK-015-R03** When a kind is on, the scan of CLERK-004 must also queue files with its extensions, ignoring case. Files of a kind that is off, and files of other types, stay in the ingest folder untouched, as before.

**CLERK-015-R04** The engine must turn an image into a PDF with one page for each image of the file (each page of a TIFF; the first frame of other types). The picture is turned upright as its orientation says, and the page has the picture's shape, fitted inside the paper size.

- A JPEG that needs no turning is put into the PDF as it is. Other JPEG and HEIC pictures are stored as 90% JPEG. PNG, GIF, BMP, TIFF and WebP pictures are stored without loss.

**CLERK-015-R05** The engine must turn a text document into a PDF with the text, styles, tables and pictures that macOS reads from it, on pages of the paper size with 1-inch margins.

**CLERK-015-R06** The engine must turn an email into one PDF: a header block with From, To, Cc (when present), Date and Subject; then the message; then "Attachments:" with the name of each attachment.

- The HTML part of the message is used when there is one, otherwise the plain-text part.
- Pictures inside the message (parts referenced with `cid:`) are drawn where the message places them.
- Header words and parts in other character sets, base64 and quoted-printable are decoded.

**CLERK-015-R07** [security] Before the engine draws HTML (an HTML file or an email), it must remove everything that could load from outside the file: scripts, frames, objects, embeds, media, style sheet links, `base` and `meta` elements, event attributes, `srcset`, `background` and `poster` attributes, pictures whose source is not `data:`, and `url(...)` in styles that is not `data:`.
**Why:** Owner: "no outside links or resources need to be included." A remote picture in an email can report that the message was opened, and CLERK-003 keeps every request on the Mac.

**CLERK-015-R08** The converted PDF must be filed as a PDF from the ingest folder is (CLERK-004), with the name rules of CLERK-004 and the `.pdf` extension, and with the CLERK-014 steps when they are on.

- The original file is handled as the Original file setting of CLERK-014-R11 says, after the PDF is filed or put in a reserved folder.
- The Filing Log shows the original file name, and the reason ends with "Converted to PDF from a <kind> file.", where kind is image, text document or email.

**CLERK-015-R10** [security] A web archive (.webarchive) must be drawn from its own saved page and pictures only. The page is read from the archive, each picture whose address (resolved against the page's address) is saved in the archive is put in as a `data:` address, and the page is then cleaned as R07 says. The archive is never opened by a web view.
**Why:** a web view would load whatever the archive does not hold from the internet. Owner, 2026-12-25: "if they are safe to convert, we can add them."

**CLERK-015-R11** A `.rtfd` document, which macOS keeps as a folder shown as one file, must be queued, converted, fingerprinted and handled as the original like a single file. The 50 MB limit of R09 counts all the files inside it. No other folder is queued.

**CLERK-015-R09** [data loss] When a file cannot be converted, or is over 50 MB, the engine must leave it in place and the Filing Log must say why, such as "The file could not be turned into a PDF."

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-25 | First version. | Owner request. |
| 2026-12-25 | Built: T01 and T10 by the supervisor, T02–T09 by the local coder (T03 split in three). | Build. |
| 2026-12-25 | R10, R11: web archives and RTFD documents are text documents. | Owner: "yes... if they are safe to convert, we can add them." |
| 2026-12-27 | Code review: a file left in place now has a Filing Log line (T15); conversion reads and writes off the main actor (T16). | Codex review. |
| 2026-12-27 | Security review: the HTML cleaner removes every outside address and style escape (T17); pictures and pages have pixel limits (T18). A probe showed that macOS 27 reads HTML without fetching outside pictures, so the cleaner is a second guard. | Security review. |

## Related

| Document | Type | Relation |
| --- | --- | --- |
| [CLERK-004-FEATURE](../CLERK-004-filing-engine/CLERK-004-FEATURE.md) | Depends on | The scan, the staged move and the names. |
| [CLERK-014-FEATURE](../CLERK-014-pdf-compression/CLERK-014-FEATURE.md) | Depends on | The Original file setting, the replacement file and the Settings page. |
| [CLERK-003-FEATURE](../CLERK-003-classification/CLERK-003-FEATURE.md) | Related | Nothing leaves the Mac. |
