//
//  FreeDaySettings.swift
//  ExportSchedule
//
//  「空いてる日」判定のためのユーザー設定。
//

import Foundation

/// 「空いてる日」を判定する際のユーザー設定。`Codable` で UserDefaults などに永続化可能。
struct FreeDaySettings: Codable, Sendable, Hashable {
    /// 期間の開始日（この日を含む）。
    var rangeStart: Date
    /// 期間の終了日（この日を含む）。
    var rangeEnd: Date
    /// 「空いている」と判定する曜日ごとの時間帯。キーが無い曜日は判定対象外（出力に含めない）。
    var weeklyWorkingHours: WeeklyWorkingHours
    /// 計算に用いるタイムゾーンの識別子（例: "Asia/Tokyo"）。
    var timeZoneIdentifier: String
    /// 祝日を判定対象から除外するかどうか。
    var excludeHolidays: Bool

    init(rangeStart: Date,
         rangeEnd: Date,
         weeklyWorkingHours: WeeklyWorkingHours,
         timeZoneIdentifier: String,
         excludeHolidays: Bool = false) {
        self.rangeStart = rangeStart
        self.rangeEnd = rangeEnd
        self.weeklyWorkingHours = weeklyWorkingHours
        self.timeZoneIdentifier = timeZoneIdentifier
        self.excludeHolidays = excludeHolidays
    }

    /// 設定から構成した `Calendar`（グレゴリオ暦 + 指定タイムゾーン）。
    var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: timeZoneIdentifier) ?? .current
        return calendar
    }

    /// 標準的な初期設定：本日から2週間、全曜日 時間帯10:00〜18:00、現在のタイムゾーン。
    static func makeDefault(referenceDate: Date, calendar: Calendar = .current) -> FreeDaySettings {
        let start = calendar.startOfDay(for: referenceDate)
        let end = calendar.date(byAdding: .day, value: 14, to: start) ?? start
        let window = WorkingHours(start: TimeOfDay(hour: 10, minute: 0),
                                  end: TimeOfDay(hour: 18, minute: 0))
        return FreeDaySettings(
            rangeStart: start,
            rangeEnd: end,
            weeklyWorkingHours: .everyDay(window),
            timeZoneIdentifier: calendar.timeZone.identifier,
            excludeHolidays: false
        )
    }
}
