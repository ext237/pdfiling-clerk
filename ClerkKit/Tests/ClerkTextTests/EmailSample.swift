import Foundation

/// Saved emails for CLERK-015 tests.
enum EmailSample {
    /// A 1 by 1 PNG, in base64.
    static let pixel = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGP4z8AAAAMBAQDJ/pLvAAAAAElFTkSuQmCC"

    static let plain = """
    From: Ann Lee <ann@example.com>\r
    To: Bob <bob@example.com>\r
    Date: Tue, 3 Mar 2026 09:15:00 -0600\r
    Subject: =?utf-8?Q?Your_bill_for_March_=E2=80=93_Citizens?=\r
    Content-Type: text/plain; charset=utf-8\r
    \r
    Hello Bob,\r
    Your bill is ready.\r
    """

    static let rich = """
    From: billing@example.com\r
    To: bob@example.com\r
    Cc: ann@example.com\r
    Date: Wed, 4 Mar 2026 10:00:00 +0000\r
    Subject: Receipt 42\r
    Content-Type: multipart/mixed; boundary="mix"\r
    \r
    --mix\r
    Content-Type: multipart/related; boundary="rel"\r
    \r
    --rel\r
    Content-Type: multipart/alternative; boundary="alt"\r
    \r
    --alt\r
    Content-Type: text/plain; charset=utf-8\r
    \r
    Thanks for your order. Total 12.\r
    --alt\r
    Content-Type: text/html; charset=iso-8859-1\r
    Content-Transfer-Encoding: quoted-printable\r
    \r
    <p>Thanks for your order at the Caf=E9. Total 12.</p><img src=3D"cid:logo@shop"><img src=3D"https://x.example/open.gif">\r
    --alt--\r
    --rel\r
    Content-Type: image/png\r
    Content-ID: <logo@shop>\r
    Content-Transfer-Encoding: base64\r
    \r
    \(pixel)\r
    --rel--\r
    --mix\r
    Content-Type: application/pdf; name="=?utf-8?B?UmVjZWlwdCA0Mi5wZGY=?="\r
    Content-Disposition: attachment\r
    Content-Transfer-Encoding: base64\r
    \r
    JVBERi0xLjQ=\r
    --mix\r
    Content-Type: text/csv\r
    Content-Disposition: attachment; filename="items.csv"\r
    \r
    a,b\r
    --mix--\r
    """
}
