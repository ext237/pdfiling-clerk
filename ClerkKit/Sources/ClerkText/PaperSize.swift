import CoreGraphics
import Foundation

/// The paper of converted pages. CLERK-015 decision: US Letter where the Mac uses US measurements, otherwise A4.
public enum PaperSize {
    /// US Letter, portrait, in points.
    public static let letter = CGSize(width: 612, height: 792)
    /// A4, portrait, in points.
    public static let a4 = CGSize(width: 595, height: 842)

    /// The paper for `locale`.
    public static func paper(for locale: Locale = .current) -> CGSize {
        locale.measurementSystem == .us ? letter : a4
    }
}
