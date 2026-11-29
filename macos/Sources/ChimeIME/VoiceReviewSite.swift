import Foundation

/// How a review can safely act on this utterance.
///
/// Only a live composition is ever replaced, and only with a plain commit (`insertText` with no
/// replacement range), which every IMK client implements. Text that is already committed is
/// never rewritten backwards: Chromium rich editors (Electron apps, web composers) accept the
/// call but ignore `replacementRange` and append, duplicating the sentence. Such sites copy.
enum VoiceReviewSite: Equatable {
    case marked(NSRange)
    case committed(NSRange)
    case copyOnly

    /// `read` is consulted only for committed text. Chromium updates `markedRange` and its text
    /// cache asynchronously after `setMarkedText`, so reading our own composition back right away
    /// returns a stale range or string; the host still holds the composition and commits it
    /// correctly, so a present mark at the utterance start is trusted.
    static func probe(text: String, start: Int?, marked: NSRange, selected: NSRange,
                      read: (NSRange) -> String?) -> Self {
        let length = text.utf16.count
        guard length > 0 else { return .copyOnly }
        if marked.location != NSNotFound, marked.length > 0 {
            return start == nil || start == marked.location ? .marked(marked) : .copyOnly
        }
        if let start, start >= 0, start < NSNotFound - length, selected.length == 0,
           selected.location == start + length {
            let range = NSRange(location: start, length: length)
            if read(range) == text { return .committed(range) }
        }
        return .copyOnly
    }

    /// Confirmation can commit the alternative in place of the original.
    var replaceable: Bool {
        if case .marked = self { return true }
        return false
    }
}
