//
//  HolidayProviding.swift
//  ExportSchedule
//
//  祝日データ取得の抽象化。実装を差し替えられるようにする。
//

import Foundation

protocol HolidayProviding: Sendable {
    /// 指定した年・国の祝日一覧を取得する。
    func publicHolidays(year: Int, countryCode: String) async throws -> [HolidayDate]
}

extension HolidayProviding {
    /// 指定期間（両端含む）が跨る年すべての祝日を取得し、指定カレンダーでの `Date`（0時）集合にまとめる。
    func publicHolidays(from rangeStart: Date, to rangeEnd: Date, calendar: Calendar, countryCode: String) async throws -> Set<Date> {
        let startYear = calendar.component(.year, from: rangeStart)
        let endYear = calendar.component(.year, from: rangeEnd)
        guard startYear <= endYear else { return [] }

        var holidays: Set<Date> = []
        for year in startYear...endYear {
            let entries = try await publicHolidays(year: year, countryCode: countryCode)
            for entry in entries {
                if let date = entry.date(calendar: calendar) {
                    holidays.insert(date)
                }
            }
        }
        return holidays
    }
}
