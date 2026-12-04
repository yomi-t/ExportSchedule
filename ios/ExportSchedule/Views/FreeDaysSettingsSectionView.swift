//
//  FreeDaysSettingsSectionView.swift
//  ExportSchedule
//
//  「空いてる日」モードの期間・曜日・時間帯・出力形式を編集する設定セクション。
//

import SwiftUI

struct FreeDaysSettingsSectionView: View {
    @Bindable var viewModel: FreeDaysViewModel

    /// アプリの表示言語が日本語かどうか（日付の「漢字スタイル」を選択肢に含めるかの判定に使う）。
    private var isJapaneseLocale: Bool {
        Bundle.main.preferredLocalizations.first == "ja"
    }

    /// 日本語ロケールのときだけ「漢字スタイル」を選択肢に含める。
    private var availableDateStyles: [DateOutputStyle] {
        isJapaneseLocale ? DateOutputStyle.allCases : DateOutputStyle.allCases.filter { $0 != .kanji }
    }

    var body: some View {
        AppSection("freeDays.settings.dateRange.title") {
            DateRangePicker(start: $viewModel.settings.rangeStart,
                            end: $viewModel.settings.rangeEnd,
                            startLabel: "freeDays.settings.dateRange.start",
                            endLabel: "freeDays.settings.dateRange.end")
        }

        AppSection("freeDays.settings.weekdays.title") {
            WeekdayToggleRow(weeklyWorkingHours: $viewModel.settings.weeklyWorkingHours)
            Toggle("freeDays.settings.weekdays.excludeHolidays", isOn: $viewModel.settings.excludeHolidays)
        }

        AppSection("freeDays.settings.timeWindow.title") {
            WeeklyTimeRangePicker(weeklyWorkingHours: $viewModel.settings.weeklyWorkingHours,
                                  calendar: viewModel.settings.calendar,
                                  startLabel: "freeDays.settings.timeWindow.start",
                                  endLabel: "freeDays.settings.timeWindow.end")
        }

        AppSection("freeDays.settings.outputFormat.title") {
            HStack {
                Text("freeDays.settings.outputFormat.dateLabel")
                Spacer()
                Picker("freeDays.settings.outputFormat.dateLabel", selection: $viewModel.outputFormat.dateStyle) {
                    ForEach(availableDateStyles, id: \.self) { style in
                        Text(style.label).tag(style)
                    }
                }
                .pickerStyle(.menu)
                .tint(.primary)
            }

            Toggle("freeDays.settings.outputFormat.zeroPadded", isOn: $viewModel.outputFormat.zeroPadded)
        }
    }
}

#Preview {
    FreeDaysExportView()
}
