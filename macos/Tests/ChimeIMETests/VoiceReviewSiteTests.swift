import Foundation
import XCTest
@testable import ChimeIME

final class VoiceReviewSiteTests: XCTestCase {
    // Synthetic preedit. NSString/IMK ranges use UTF-16, not Swift Character count.
    private let text = "测🧪试"
    private let mark = NSRange(location: 7, length: 4)
    private let end = NSRange(location: 11, length: 0)
    private let absent = NSRange(location: NSNotFound, length: 0)

    func testOwnCompositionIsTrustedWithoutReadingItBack() {
        // Chromium reports a stale range and string right after `setMarkedText`.
        let stale = NSRange(location: 7, length: 2)
        for range in [mark, stale] {
            let site = VoiceReviewSite.probe(text: text, start: 7, marked: range, selected: end) { _ in
                XCTFail("must not verify a live composition by content"); return "其他文本"
            }
            XCTAssertEqual(site, .marked(range))
            XCTAssertTrue(site.replaceable)
        }
        XCTAssertEqual(VoiceReviewSite.probe(text: text, start: 3, marked: mark, selected: end) { _ in nil }, .copyOnly)
    }

    func testHostCommittedOriginalBeforeHUD() {
        XCTAssertEqual(VoiceReviewSite.probe(text: text, start: 7, marked: absent, selected: end) { range in
            XCTAssertEqual(range, mark); return self.text
        }, .committed(mark))
        // Chromium rich editors ignore `replacementRange` and append, so committed text only copies.
        XCTAssertFalse(VoiceReviewSite.committed(mark).replaceable)
    }

    func testOpaqueMovedAndEditedFieldsOfferCopyNotReplacement() {
        XCTAssertEqual(VoiceReviewSite.probe(text: text, start: nil, marked: absent, selected: absent) { _ in nil }, .copyOnly)
        XCTAssertEqual(VoiceReviewSite.probe(text: text, start: 7, marked: absent, selected: end) { _ in "其他文本" }, .copyOnly)
        XCTAssertEqual(VoiceReviewSite.probe(text: text, start: 6, marked: absent, selected: end) { _ in self.text }, .copyOnly)
        XCTAssertEqual(VoiceReviewSite.probe(text: text, start: 7, marked: absent, selected: mark) { _ in self.text }, .copyOnly)
    }
}
