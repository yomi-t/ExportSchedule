//
//  WeekdayToggleRow.swift
//  ExportSchedule
//
//  曜日ごとに判定対象のON/OFFを切り替えるトグルボタン行。
//

import SwiftUI

struct WeekdayToggleRow: View {
    @Binding var weeklyWorkingHours: WeeklyWorkingHours

    /// 曜日表示用（weekday 1...7 = 日〜土）。
    private var weekdayLabels: [String] {
        [
            String(localized: "weekday.sunday"),
            String(localized: "weekday.monday"),
            String(localized: "weekday.tuesday"),
            String(localized: "weekday.wednesday"),
            String(localized: "weekday.thursday"),
            String(localized: "weekday.friday"),
            String(localized: "weekday.saturday"),
        ]
    }

    var body: some View {
        HStack {
            ForEach(1...7, id: \.self) { weekday in
                weekdayToggle(weekday)
            }
        }
    }

    private func weekdayToggle(_ weekday: Int) -> some View {
        let isOn = weeklyWorkingHours.hoursByWeekday[weekday] != nil
        return Button {
            toggleWeekday(weekday)
        } label: {
            Text(weekdayLabels[weekday - 1])
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .foregroundStyle(isOn ? Color.white : Color.primary)
                .glassEffect(.regular.tint(isOn ? .appBlue : .clear), in: .rect(cornerRadius: 8))
        }
        .buttonStyle(.plain)
    }

    private func toggleWeekday(_ weekday: Int) {
        if weeklyWorkingHours.hoursByWeekday[weekday] != nil {
            weeklyWorkingHours.hoursByWeekday[weekday] = nil
        } else {
            weeklyWorkingHours.hoursByWeekday[weekday] = weeklyWorkingHours.representativeHours ?? .defaultHours
        }
    }
}
