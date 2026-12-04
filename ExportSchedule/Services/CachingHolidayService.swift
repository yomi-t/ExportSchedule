//
//  CachingHolidayService.swift
//  ExportSchedule
//
//  祝日取得結果を UserDefaults にキャッシュし、2回目以降はオフラインでも使えるようにするデコレータ。
//  祝日は年が確定すれば実質不変という前提で、キャッシュに無期限の有効期間を持たせる。
//

import Foundation

final class CachingHolidayService: HolidayProviding, Sendable {
    private let wrapped: any HolidayProviding
    private let userDefaults: UserDefaults

    init(wrapping wrapped: any HolidayProviding = NagerDateHolidayService(),
         userDefaults: UserDefaults = .standard) {
        self.wrapped = wrapped
        self.userDefaults = userDefaults
    }

    func publicHolidays(year: Int, countryCode: String) async throws -> [HolidayDate] {
        let key = Self.cacheKey(year: year, countryCode: countryCode)
        if let cachedData = userDefaults.data(forKey: key),
           let cached = try? JSONDecoder().decode([HolidayDate].self, from: cachedData) {
            return cached
        }

        let fetched = try await wrapped.publicHolidays(year: year, countryCode: countryCode)
        if let encoded = try? JSONEncoder().encode(fetched) {
            userDefaults.set(encoded, forKey: key)
        }
        return fetched
    }

    private static func cacheKey(year: Int, countryCode: String) -> String {
        "holidayCache.\(countryCode).\(year)"
    }
}
