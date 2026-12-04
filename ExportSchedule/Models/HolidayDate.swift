//
//  HolidayDate.swift
//  ExportSchedule
//
//  タイムゾーン非依存の祝日の暦日（年月日）。
//

import Foundation

/// 祝日1件分の年月日。時刻・タイムゾーンを持たない暦日として扱う。
struct HolidayDate: Codable, Sendable, Hashable {
    var year: Int
    var month: Int
    var day: Int

    /// 指定カレンダーでの `Date`（0時）に変換する。
    func date(calendar: Calendar) -> Date? {
        calendar.date(from: DateComponents(year: year, month: month, day: day))
    }
}
