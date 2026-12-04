//
//  CachingHolidayServiceTests.swift
//  ExportScheduleTests
//
//  CachingHolidayService のキャッシュ挙動に関する単体テスト。
//

import Testing
import Foundation
@testable import ExportSchedule

struct CachingHolidayServiceTests {

    /// テスト間で状態が混ざらないよう、テストごとに独立した `UserDefaults` を生成する。
    private func makeIsolatedUserDefaults() -> UserDefaults {
        let suiteName = "CachingHolidayServiceTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        return defaults
    }

    @Test func firstCallFetchesFromWrappedServiceAndCachesResult() async throws {
        let mock = MockHolidayProviding()
        mock.stubPublicHolidaysResult = .success([HolidayDate(year: 2026, month: 1, day: 1)])
        let service = CachingHolidayService(wrapping: mock, userDefaults: makeIsolatedUserDefaults())

        let result = try await service.publicHolidays(year: 2026, countryCode: "JP")

        #expect(result == [HolidayDate(year: 2026, month: 1, day: 1)])
        #expect(mock.publicHolidaysCallCount == 1)
    }

    @Test func secondCallForSameYearAndCountryUsesCacheWithoutCallingWrappedService() async throws {
        let mock = MockHolidayProviding()
        mock.stubPublicHolidaysResult = .success([HolidayDate(year: 2026, month: 1, day: 1)])
        let userDefaults = makeIsolatedUserDefaults()
        let service = CachingHolidayService(wrapping: mock, userDefaults: userDefaults)

        _ = try await service.publicHolidays(year: 2026, countryCode: "JP")
        let secondResult = try await service.publicHolidays(year: 2026, countryCode: "JP")

        #expect(secondResult == [HolidayDate(year: 2026, month: 1, day: 1)])
        #expect(mock.publicHolidaysCallCount == 1)
    }

    @Test func differentCountryOrYearBypassesCache() async throws {
        let mock = MockHolidayProviding()
        mock.stubPublicHolidaysResult = .success([HolidayDate(year: 2026, month: 1, day: 1)])
        let service = CachingHolidayService(wrapping: mock, userDefaults: makeIsolatedUserDefaults())

        _ = try await service.publicHolidays(year: 2026, countryCode: "JP")
        _ = try await service.publicHolidays(year: 2027, countryCode: "JP")
        _ = try await service.publicHolidays(year: 2026, countryCode: "US")

        #expect(mock.publicHolidaysCallCount == 3)
    }
}
