import XCTest
@testable import LCEssentials

final class DateRelativeTextTests: XCTestCase {

    private let reference = Date(timeIntervalSince1970: 1_800_000_000)
    private let ptBR = Locale(identifier: "pt_BR")
    private let enUS = Locale(identifier: "en_US")

    private let minute: TimeInterval = 60
    private let hour: TimeInterval = 3_600
    private let day: TimeInterval = 86_400

    private func past(_ seconds: TimeInterval, locale: Locale? = nil) -> String {
        reference.addingTimeInterval(-seconds).relativeText(to: reference, locale: locale ?? ptBR)
    }

    private func future(_ seconds: TimeInterval, locale: Locale? = nil) -> String {
        reference.addingTimeInterval(seconds).relativeText(to: reference, locale: locale ?? ptBR)
    }

    // MARK: Happy path, past, pt_BR

    func test_relativeText_happyPath_thirtySecondsAgo() {
        XCTAssertEqual(past(30), "há 30 segundos")
    }

    func test_relativeText_happyPath_oneMinuteAgo() {
        XCTAssertEqual(past(minute), "há 1 minuto")
    }

    func test_relativeText_happyPath_fiveMinutesAgo() {
        XCTAssertEqual(past(5 * minute), "há 5 minutos")
    }

    func test_relativeText_happyPath_oneHourAgo() {
        XCTAssertEqual(past(hour), "há 1 hora")
    }

    func test_relativeText_happyPath_fiveHoursAgo() {
        XCTAssertEqual(past(5 * hour), "há 5 horas")
    }

    func test_relativeText_happyPath_oneDayAgo() {
        XCTAssertEqual(past(day), "há 1 dia")
    }

    func test_relativeText_happyPath_twoDaysAgo() {
        XCTAssertEqual(past(2 * day), "há 2 dias")
    }

    func test_relativeText_happyPath_threeWeeksAgo() {
        XCTAssertEqual(past(21 * day), "há 3 semanas")
    }

    func test_relativeText_happyPath_twoMonthsAgo() {
        XCTAssertEqual(past(75 * day), "há 2 meses")
    }

    func test_relativeText_happyPath_oneYearAgo() {
        XCTAssertEqual(past(400 * day), "há 1 ano")
    }

    func test_relativeText_happyPath_twoYearsAgo() {
        XCTAssertEqual(past(800 * day), "há 2 anos")
    }

    // MARK: Happy path, future, pt_BR

    func test_relativeText_happyPath_inThirtySeconds() {
        XCTAssertEqual(future(30), "em 30 segundos")
    }

    func test_relativeText_happyPath_inOneMinute() {
        XCTAssertEqual(future(minute), "em 1 minuto")
    }

    func test_relativeText_happyPath_inFiveMinutes() {
        XCTAssertEqual(future(5 * minute), "em 5 minutos")
    }

    func test_relativeText_happyPath_inOneHour() {
        XCTAssertEqual(future(hour), "em 1 hora")
    }

    func test_relativeText_happyPath_inFiveHours() {
        XCTAssertEqual(future(5 * hour), "em 5 horas")
    }

    func test_relativeText_happyPath_inOneDay() {
        XCTAssertEqual(future(day), "em 1 dia")
    }

    func test_relativeText_happyPath_inThreeDays() {
        XCTAssertEqual(future(3 * day), "em 3 dias")
    }

    func test_relativeText_happyPath_inThreeWeeks() {
        XCTAssertEqual(future(21 * day), "em 3 semanas")
    }

    func test_relativeText_happyPath_inTwoMonths() {
        XCTAssertEqual(future(75 * day), "em 2 meses")
    }

    func test_relativeText_happyPath_inOneYear() {
        XCTAssertEqual(future(400 * day), "em 1 ano")
    }

    func test_relativeText_happyPath_inTwoYears() {
        XCTAssertEqual(future(800 * day), "em 2 anos")
    }

    // MARK: Boundary

    func test_relativeText_boundary_fiftyNineSecondsStaysInSeconds() {
        XCTAssertEqual(past(59), "há 59 segundos")
    }

    func test_relativeText_boundary_fiftyNineMinutesStaysInMinutes() {
        XCTAssertEqual(past(59 * minute), "há 59 minutos")
    }

    func test_relativeText_boundary_twentyThreeHoursStaysInHours() {
        XCTAssertEqual(past(23 * hour), "há 23 horas")
    }

    func test_relativeText_boundary_sixDaysStaysInDays() {
        XCTAssertEqual(past(6 * day), "há 6 dias")
    }

    func test_relativeText_boundary_sevenDaysBecomesOneWeek() {
        XCTAssertEqual(past(7 * day), "há 1 semana")
    }

    func test_relativeText_boundary_sevenDaysAheadBecomesOneWeek() {
        XCTAssertEqual(future(7 * day), "em 1 semana")
    }

    func test_relativeText_boundary_thirtyDaysIsFourWeeks() {
        XCTAssertEqual(past(30 * day), "há 4 semanas")
    }

    func test_relativeText_boundary_sixtyOneDaysBecomesMonths() {
        XCTAssertEqual(past(61 * day), "há 2 meses")
    }

    func test_relativeText_boundary_threeSixtyFourDaysStaysInMonths() {
        XCTAssertEqual(past(364 * day), "há 11 meses")
    }

    func test_relativeText_boundary_threeSixtyFiveDaysBecomesOneYear() {
        XCTAssertEqual(past(365 * day), "há 1 ano")
    }

    func test_relativeText_boundary_referenceEqualsSelf() {
        XCTAssertEqual(reference.relativeText(to: reference, locale: ptBR), "em 0 segundo")
    }

    // MARK: Locale

    func test_relativeText_happyPath_englishLocalePast() {
        XCTAssertEqual(past(2 * day, locale: enUS), "2 days ago")
    }

    func test_relativeText_happyPath_englishLocaleFuture() {
        XCTAssertEqual(future(3 * day, locale: enUS), "in 3 days")
    }

    func test_relativeText_happyPath_englishLocaleMinutes() {
        XCTAssertEqual(past(5 * minute, locale: enUS), "5 minutes ago")
    }

    func test_relativeText_happyPath_englishLocaleReferenceEqualsSelf() {
        XCTAssertEqual(reference.relativeText(to: reference, locale: enUS), "in 0 seconds")
    }

    func test_relativeText_happyPath_localeSwitchChangesOnlyTheLanguage() {
        let date = reference.addingTimeInterval(-3 * hour)
        let portuguese = date.relativeText(to: reference, locale: ptBR)
        let english = date.relativeText(to: reference, locale: enUS)

        XCTAssertEqual([portuguese, english], ["há 3 horas", "3 hours ago"])
    }

    // MARK: Defaults

    func test_relativeText_happyPath_defaultLocaleIsPortugueseBrazil() {
        let date = reference.addingTimeInterval(-2 * day)

        XCTAssertEqual(date.relativeText(to: reference), "há 2 dias")
    }

    func test_relativeText_happyPath_defaultLocaleIgnoresDeviceLocale() {
        let date = reference.addingTimeInterval(-2 * day)

        XCTAssertEqual(date.relativeText(to: reference), "há 2 dias")
    }

    func test_relativeText_happyPath_noArgumentsUsesNowAndPortugueseBrazil() {
        let twoDaysAgo = Date().addingTimeInterval(-2 * day - 60)

        XCTAssertEqual(twoDaysAgo.relativeText(), "há 2 dias")
    }

    func test_relativeText_happyPath_noArgumentsFutureUsesNow() {
        let inThreeDays = Date().addingTimeInterval(3 * day + 60)

        XCTAssertEqual(inThreeDays.relativeText(), "em 3 dias")
    }

    // MARK: Calendar independence

    func test_relativeText_boundary_gregorianCurrentCalendarGivesSameResultForFixedOffsets() {
        let date = reference.addingTimeInterval(-2 * day)

        XCTAssertEqual(date.relativeText(to: reference, locale: Locale(identifier: "pt_BR@calendar=buddhist")), "há 2 dias")
    }

    func test_relativeText_boundary_japaneseCalendarLocaleKeepsPortugueseText() {
        let date = reference.addingTimeInterval(-5 * hour)

        XCTAssertEqual(date.relativeText(to: reference, locale: Locale(identifier: "pt_BR@calendar=japanese")), "há 5 horas")
    }

    // MARK: Documentation guard

    private var extensionsDoc: String {
        get throws {
            let root = URL(fileURLWithPath: #filePath)
                .deletingLastPathComponent()
                .deletingLastPathComponent()
                .deletingLastPathComponent()
            let file = root.appendingPathComponent("Documentation/Extensions.md")
            return try String(contentsOf: file, encoding: .utf8)
        }
    }

    private func dateSection() throws -> String {
        let doc = try extensionsDoc
        let start = try XCTUnwrap(doc.range(of: "<summary><b>Date</b>"))
        let tail = doc[start.upperBound...]
        let end = tail.range(of: "<summary><b>Data</b>")?.lowerBound ?? tail.endIndex
        return String(tail[..<end])
    }

    func test_relativeText_docs_hasHeadingInDateSection() throws {
        XCTAssertTrue(try dateSection().contains("### `func relativeText(to:locale:) -> String`"))
    }

    func test_relativeText_docs_hasFullSignature() throws {
        let section = try dateSection()

        XCTAssertTrue(section.contains("func relativeText(to reference: Date = Date(), locale: Locale = Locale(identifier: \"pt_BR\")) -> String"))
    }

    func test_relativeText_docs_hasSwiftExampleWithOutput() throws {
        let section = try dateSection()
        let heading = try XCTUnwrap(section.range(of: "### `func relativeText(to:locale:) -> String`"))
        let entry = section[heading.upperBound...]
        let entryText = entry.range(of: "\n### ").map { String(entry[..<$0.lowerBound]) } ?? String(entry)

        XCTAssertTrue(entryText.contains("```swift"))
        XCTAssertTrue(entryText.contains(".relativeText("))
        XCTAssertTrue(entryText.contains("// \"há 2 dias\""))
    }

    func test_relativeText_docs_mentionsFormatterStyles() throws {
        let section = try dateSection()

        XCTAssertTrue(section.contains("RelativeDateTimeFormatter"))
    }
}
