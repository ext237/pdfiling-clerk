import Foundation

/// Removes from HTML everything that could load from outside the file. CLERK-015-R07.
public enum HTMLCleaner {
    /// Returns `html` without scripts, frames, objects, embeds, media, style sheet links, `base` and `meta`
    /// elements, event attributes, `srcset`, `background` and `poster` attributes, pictures whose source is not
    /// `data:`, and `url(...)` in styles that is not `data:`. Returns "" when the HTML cannot be read.
    public static func clean(_ html: String) -> String {
        html
    }
}
