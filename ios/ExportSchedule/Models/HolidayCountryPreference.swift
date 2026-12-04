//
//  HolidayCountryPreference.swift
//  ExportSchedule
//
//  祝日を判定する国コード（ISO 3166-1 alpha-2）の永続化キーとデフォルト解決。
//

import Foundation

enum HolidayCountryPreference {
    static let defaultsKey = "holidayCountryCode"

    /// 保存済みの国コード。未保存なら端末の地域設定、それも取得できなければ "JP"。
    static func resolve(userDefaults: UserDefaults = .standard) -> String {
        userDefaults.string(forKey: defaultsKey) ?? Locale.current.region?.identifier ?? "JP"
    }
}
