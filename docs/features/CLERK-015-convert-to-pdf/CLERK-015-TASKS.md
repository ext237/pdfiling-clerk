# CLERK-015-TASKS: Convert other files to PDF

| Task | Title | Result | Covers | Depends on | Status |
| --- | --- | --- | --- | --- | --- |
| CLERK-015-T01 | Settings model | `ConversionSettings`, `ConvertibleKind`, the profile field, the scan extensions, the pipeline field, the paper size. | R01, R03 | — | Done (supervisor) |
| CLERK-015-T02 | Image to PDF | `ImagePDF.make`: one page per image, upright, fitted to the paper. | R04 | — | Ready |
| CLERK-015-T03 | HTML cleaner | `HTMLCleaner.clean`: nothing left that loads from outside. | R07 | — | Split |
| CLERK-015-T03-SUB1 | Elements and pictures | `removeElements`, `removePictures`. | R07 | — | Ready |
| CLERK-015-T03-SUB2 | Attributes | `removeAttributes`. | R07 | — | Ready |
| CLERK-015-T03-SUB3 | Styles | `cleanStyles`. | R07 | — | Ready |
| CLERK-015-T04 | Text on pages | `AttributedPDF.render`: styled text and pictures on pages with margins. | R05, R06 | — | Ready |
| CLERK-015-T05 | Document reader | `DocumentText.read`: Word, RTF, ODT, text and cleaned HTML as styled text. | R05, R07 | T03 | Planned |
| CLERK-015-T06-SUB1 | Email decoding | base64, quoted-printable, character sets. | R06 | — | Ready |
| CLERK-015-T06-SUB2 | Email headers | Fields, folded lines, parameters, encoded words. | R06 | SUB1 | Ready |
| CLERK-015-T06-SUB3 | Email parts | The tree of parts, multipart boundaries. | R06 | SUB2 | Ready |
| CLERK-015-T06-SUB4 | Email message | From, To, Cc, Date, Subject, HTML and text bodies, inline pictures, attachment names. | R06 | SUB3 | Planned |
| CLERK-015-T07 | Email text | `EmailText.attributed`: header block, body with inline pictures, attachments list. | R06, R07 | T03, SUB4 | Planned |
| CLERK-015-T08 | Conversion | `FileConversion.convert`: the kind, the size limit, the PDF file. | R04–R06, R09 | T02, T04, T05, T07 | Planned |
| CLERK-015-T09 | Filing step | The converted PDF filed as a replacement of the original; name, reason, original file. | R08, R09 | T08 | Planned |
| CLERK-015-T10 | Settings page | Convert to PDF section, page name, original-file title. | R02 | T01 | Planned |
