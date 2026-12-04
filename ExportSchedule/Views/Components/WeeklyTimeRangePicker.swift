//
//  WeeklyTimeRangePicker.swift
//  ExportSchedule
//
//  有効な曜日すべてに共通の開始/終了時刻を編集する2つの DatePicker（時刻のみ）。
//

import SwiftUI

struct WeeklyTimeRangePicker: View {
    @Binding var weeklyWorkingHours: WeeklyWorkingHours
    let calendar: Calendar
    let startLabel: LocalizedStringKey
    let endLabel: LocalizedStringKey

    var body: some View {
        DatePicker(startLabel, selection: startBinding, displayedComponents: .hourAndMinute)
        DatePicker(endLabel, selection: endBinding, displayedComponents: .hourAndMinute)
    }

    private var startBinding: Binding<Date> { timeBinding(keyPath: \.start) }
    private var endBinding: Binding<Date> { timeBinding(keyPath: \.end) }

    /// すべての有効曜日に共通の開始/終了時刻を読み書きするバインディング。
    private func timeBinding(keyPath: WritableKeyPath<WorkingHours, TimeOfDay>) -> Binding<Date> {
        Binding<Date>(
            get: {
                let hours = weeklyWorkingHours.representativeHours ?? .defaultHours
                return dateFrom(time: hours[keyPath: keyPath])
            },
            set: { newDate in
                let comps = calendar.dateComponents([.hour, .minute], from: newDate)
                let newTime = TimeOfDay(hour: comps.hour ?? 0, minute: comps.minute ?? 0)
                for key in weeklyWorkingHours.hoursByWeekday.keys {
                    weeklyWorkingHours.hoursByWeekday[key]?[keyPath: keyPath] = newTime
                }
            }
        )
    }

    /// TimeOfDay を本日基準の Date へ変換（DatePicker 表示用）。
    private func dateFrom(time: TimeOfDay) -> Date {
        calendar.date(bySettingHour: time.hour, minute: time.minute, second: 0, of: Date()) ?? Date()
    }
}
