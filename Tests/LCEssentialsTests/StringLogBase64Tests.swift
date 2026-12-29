import XCTest
@testable import LCEssentials

final class StringLogBase64Tests: XCTestCase {

    private let width = Base64LogTruncation.lineWidth
    private let placeholder = Base64LogTruncation.placeholder

    func testLongDataURIKeepsFirstLinePlaceholderAndLastLine() {
        let prefix = "data:image/png;base64,"
        let payload = String(repeating: "A", count: width * 10) + "TAIL"
        let json = "{\n  \"image\" : \"\(prefix)\(payload)\"\n}"

        let result = json.truncatedBase64ForLog

        let lines = result.components(separatedBy: "\n")
        XCTAssertEqual(lines.count, 5)
        XCTAssertEqual(lines[1], "  \"image\" : \"\(String((prefix + payload).prefix(width)))")
        XCTAssertEqual(lines[2], placeholder)
        XCTAssertEqual(lines[3], "\(String((prefix + payload).suffix(width)))\"")
        XCTAssertTrue(lines[3].hasSuffix("TAIL\""))
    }

    func testLongRawBase64WithEscapedSlashesIsTruncated() {
        let payload = String(repeating: "ab\\/", count: width)
        let json = "{\"file\":\"\(payload)\"}"

        let result = json.truncatedBase64ForLog

        XCTAssertTrue(result.contains(placeholder))
        XCTAssertLessThan(result.count, json.count)
    }

    func testDataUriWithEscapedMimeSlashIsTruncated() {
        let payload = String(repeating: "A", count: width * 5)
        let json = "{\n  \"image\" : \"data:image\\/jpeg;base64,\\/9j\\/\(payload)\"\n}"

        let result = json.truncatedBase64ForLog

        XCTAssertTrue(result.contains(placeholder))
        XCTAssertLessThan(result.count, json.count)
    }

    func testShortBase64IsUntouched() {
        let json = "{\"image\":\"data:image/png;base64,\(String(repeating: "A", count: width))\"}"
        XCTAssertEqual(json.truncatedBase64ForLog, json)
    }

    func testRegularTextIsUntouched() {
        let text = String(repeating: "texto normal com espaços. ", count: 40)
        let json = "{\"msg\":\"\(text)\"}"
        XCTAssertEqual(json.truncatedBase64ForLog, json)
    }

    func testOnlyBase64ValueIsReplacedInMixedPayload() {
        let payload = String(repeating: "Q", count: width * 5)
        let json = "{\"id\":\"42\",\"photo\":\"\(payload)\",\"name\":\"loverde\"}"

        let result = json.truncatedBase64ForLog

        XCTAssertTrue(result.contains("\"id\":\"42\""))
        XCTAssertTrue(result.contains("\"name\":\"loverde\""))
        XCTAssertTrue(result.contains(placeholder))
    }
}
