import AppKit
import ClerkIndex
import SwiftUI

/// One result: the filed name, the folder, the date, the profile, and up to 3 matching pages. CLERK-010-R09, R10.
struct ResultRow: View {
    let hit: SearchHit
    let profileName: String

    private var folder: String {
        hit.entry.archivePath.split(separator: "/").dropLast().joined(separator: "/")
    }

    private var details: String {
        [folder, hit.entry.filingData?.documentDate, profileName]
            .compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text((hit.entry.archivePath as NSString).lastPathComponent)
                .lineLimit(1)
            Text(details)
                .font(.caption)
                .foregroundStyle(.secondary)
            ForEach(hit.pages.prefix(3), id: \.page) { match in
                Text("Page \(match.page): \(match.excerpt)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}
