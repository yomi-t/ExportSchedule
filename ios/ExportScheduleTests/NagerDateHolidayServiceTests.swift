//
//  NagerDateHolidayServiceTests.swift
//  ExportScheduleTests
//
//  Nager.Date レスポンスの変換ロジック（ネットワーク非依存）の単体テスト。
//

import Testing
import Foundation
@testable import ExportSchedule

struct NagerDateHolidayServiceTests {

    // 実際の https://nagerholidays.com/api/v3/publicholidays/2026/JP レスポンスの一部を模したフィクスチャ。
    // Observance タイプ（"Public" を含まない）が Public のみへのフィルタで除外されることも検証する。
    private let sampleJSON = """
    [
      {"date":"2026-01-01","localName":"元日","name":"New Year's Day","countryCode":"JP","fixed":false,"global":true,"counties":null,"launchYear":null,"types":["Public"]},
      {"date":"2026-02-14","localName":"バレンタインデー","name":"Valentine's Day","countryCode":"JP","fixed":true,"global":true,"counties":null,"launchYear":null,"types":["Observance"]},
      {"date":"2026-03-20","localName":"春分の日","name":"Vernal Equinox Day","countryCode":"JP","fixed":false,"global":true,"counties":null,"launchYear":null,"types":["Public"]}
    ]
    """

    @Test func parseHolidaysKeepsOnlyPublicTypeEntries() throws {
        let data = Data(sampleJSON.utf8)
        let result = try NagerDateHolidayService.parseHolidays(from: data)
        #expect(result == [
            HolidayDate(year: 2026, month: 1, day: 1),
            HolidayDate(year: 2026, month: 3, day: 20),
        ])
    }

    @Test func parseHolidaysReturnsEmptyForEmptyArray() throws {
        let result = try NagerDateHolidayService.parseHolidays(from: Data("[]".utf8))
        #expect(result.isEmpty)
    }
}
