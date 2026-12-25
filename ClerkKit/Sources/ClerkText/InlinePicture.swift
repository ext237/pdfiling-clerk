import Foundation

/// A picture inside an email, which the message shows with `cid:` and its content ID. CLERK-015-R06.
public struct InlinePicture: Equatable, Sendable {
    /// The Content-ID, without `<` and `>`.
    public let contentID: String
    /// The type, in lowercase, such as `image/png`.
    public let mimeType: String
    /// The decoded bytes of the picture.
    public let data: Data

    /// Makes a picture.
    public init(contentID: String, mimeType: String, data: Data) {
        self.contentID = contentID
        self.mimeType = mimeType
        self.data = data
    }
}
