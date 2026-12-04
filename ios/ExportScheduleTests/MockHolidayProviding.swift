//
//  MockHolidayProviding.swift
//  ExportScheduleTests
//
//  HolidayProviding のテスト用ダブル。
//

import Foundation
@testable import ExportSchedule

final class MockHolidayProviding: HolidayProviding, @unchecked Sendable {
    var stubPublicHolidaysResult: Result<[HolidayDate], Error> = .success([])

    private(set) var publicHolidaysCallCount = 0
    private(set) var lastYear: Int?
    private(set) var lastCountryCode: String?

    func publicHolidays(year: Int, countryCode: String) async throws -> [HolidayDate] {
        publicHolidaysCallCount += 1
        lastYear = year
        lastCountryCode = countryCode
        return try stubPublicHolidaysResult.get()
    }
}
