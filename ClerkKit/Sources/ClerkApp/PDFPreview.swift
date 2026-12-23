import PDFKit
import SwiftUI

/// A PDF, shown at `page` (from 1). CLERK-010-R11.
struct PDFPreview: NSViewRepresentable {
    let url: URL
    let page: Int

    func makeNSView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.setAccessibilityLabel("Preview of \(url.lastPathComponent)")
        return view
    }

    func updateNSView(_ view: PDFView, context: Context) {
        if view.document?.documentURL != url {
            view.document = PDFDocument(url: url)
        }
        if let document = view.document, let target = document.page(at: max(page - 1, 0)) {
            view.go(to: target)
        }
    }
}
