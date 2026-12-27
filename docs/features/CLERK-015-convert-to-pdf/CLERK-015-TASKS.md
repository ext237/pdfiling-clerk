# CLERK-015-TASKS: Convert other files to PDF

| Task | Title | Result | Covers | Depends on | Status |
| --- | --- | --- | --- | --- | --- |
| CLERK-015-T01 | Settings model | `ConversionSettings`, `ConvertibleKind`, the profile field, the scan extensions, the pipeline field, the paper size. | R01, R03 | — | Done (supervisor) |
| CLERK-015-T02 | Image to PDF | `ImagePDF.make`: one page per image, upright, fitted to the paper. | R04 | — | Done |
| CLERK-015-T03 | HTML cleaner | `HTMLCleaner.clean`: nothing left that loads from outside. | R07 | — | Split |
| CLERK-015-T03-SUB1 | Elements and pictures | `removeElements`, `removePictures`. | R07 | — | Done |
| CLERK-015-T03-SUB2 | Attributes | `removeAttributes`. | R07 | — | Done |
| CLERK-015-T03-SUB3 | Styles | `cleanStyles`. | R07 | — | Done |
| CLERK-015-T04 | Text on pages | `AttributedPDF.render`: styled text and pictures on pages with margins. | R05, R06 | — | Done |
| CLERK-015-T05 | Document reader | `DocumentText.read`: Word, RTF, ODT, text and cleaned HTML as styled text. | R05, R07 | T03 | Done |
| CLERK-015-T06-SUB1 | Email decoding | base64, quoted-printable, character sets. | R06 | — | Done |
| CLERK-015-T06-SUB2 | Email headers | Fields, folded lines, parameters, encoded words. | R06 | SUB1 | Done |
| CLERK-015-T06-SUB3 | Email parts | The tree of parts, multipart boundaries. | R06 | SUB2 | Done |
| CLERK-015-T06-SUB4 | Email message | From, To, Cc, Date, Subject, HTML and text bodies, inline pictures, attachment names. | R06 | SUB3 | Done |
| CLERK-015-T07 | Email text | `EmailText.attributed`: header block, body with inline pictures, attachments list. | R06, R07 | T03, SUB4 | Done |
| CLERK-015-T08 | Conversion | `FileConversion.convert`: the kind, the size limit, the PDF file. | R04–R06, R09 | T02, T04, T05, T07 | Done |
| CLERK-015-T09 | Filing step | The converted PDF filed as a replacement of the original; name, reason, original file. | R08, R09 | T08 | Done |
| CLERK-015-T10 | Settings page | Convert to PDF section, page name, original-file title. | R02 | T01 | Done |
| CLERK-015-T11 | Supervisor wiring | Extensions, `FileSize.bytes`, `DocumentText` for rtfd and webarchive, stubs and tests. | R10, R11 | — | Done |
| CLERK-015-T12-SUB1 | Web archive reader | `WebArchive.read`: the page, its address and its saved pictures. | R10 | T11 | Done |
| CLERK-015-T12-SUB2 | Web archive pictures | `WebArchive.inlined`: saved pictures as `data:` addresses. | R10 | SUB1 | Done |
| CLERK-015-T13 | Package fingerprint | `FileSteps.sha256` of a folder document. | R11 | T11 | Done |
| CLERK-015-T14 | Package intake | `IntakeScan` queues `.rtfd` folders. | R11 | T11 | Done |
| CLERK-015-T15 | Kept files in the Filing Log | A file left in the ingest folder has a history line with the reason. | R09 | — | Done |
| CLERK-015-T16 | Conversion off the main actor | Files read and PDFs written off the main actor; only AppKit text steps on it. | R04–R06 | — | Done |
| CLERK-015-T17-SUB1 | Outside addresses | Any attribute with an outside address is removed, except a link's; `input`, `image`, `bgsound` removed. | R07, R10 | — | Ready |
| CLERK-015-T17-SUB2 | Style escapes | Style escapes written out before cleaning; image sets removed. | R07, R10 | SUB1 | Ready |
| CLERK-015-T18 | Pixel limits | Pictures drawn at most 10,000 pixels long; pages at most 200 million pixels. | R04 | — | Ready |
