#if !os(macOS)
import XCTest
@testable import LCEssentials

private nonisolated func readVersionFromPlainNonisolatedFunction() -> String? {
    LCEssentials.appVersionNonisolated
}

final class AppVersionNonisolatedTests: XCTestCase {

    private let versionKey = "CFBundleShortVersionString"

    func testAppVersionNonisolatedHappyPathCallableFromPlainNonisolatedFunction() {
        let expected = Bundle.main.object(forInfoDictionaryKey: versionKey) as? String

        let result = readVersionFromPlainNonisolatedFunction()

        XCTAssertEqual(result, expected)
    }

    func testAppVersionNonisolatedHappyPathCallableFromDetachedTask() async {
        let expected = Bundle.main.object(forInfoDictionaryKey: versionKey) as? String

        let result = await Task.detached { LCEssentials.appVersionNonisolated }.value

        XCTAssertEqual(result, expected)
    }

    func testAppVersionNonisolatedHappyPathReturnsBundleMainShortVersion() {
        let expected = Bundle.main.object(forInfoDictionaryKey: versionKey) as? String

        XCTAssertEqual(LCEssentials.appVersionNonisolated, expected)
    }

    func testAppVersionNonisolatedBoundaryNilSemanticsMatchBundleMain() {
        let direct = Bundle.main.object(forInfoDictionaryKey: versionKey) as? String

        XCTAssertEqual(LCEssentials.appVersionNonisolated == nil, direct == nil)
    }

    func testAppVersionNonisolatedHappyPathMainActorAppVersionEqualsNonisolatedReader() async {
        let mainActorValue = await MainActor.run { LCEssentials.appVersion }

        XCTAssertEqual(mainActorValue, LCEssentials.appVersionNonisolated)
    }

    func testAppVersionNonisolatedHappyPathUIApplicationVersionEqualsNonisolatedReader() async {
        let uiApplicationValue = await MainActor.run { UIApplication.version }

        XCTAssertEqual(uiApplicationValue, LCEssentials.appVersionNonisolated)
    }
}
#endif
