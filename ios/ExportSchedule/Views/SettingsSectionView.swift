//
//  SettingsSectionView.swift
//  ExportSchedule
//
//  期間・時間帯・最小スロットを編集する設定セクション。
//

import SwiftUI

struct SettingsSectionView: View {
    @Bindable var viewModel: ScheduleViewModel

#if DEBUG
    /// 期間セクションのタイトル連続タップ回数（5回でDebug画面を開く）。
    @State private var dateRangeTitleTapCount = 0
    @State private var showsDebugSettings = false
#endif

    /// アプリの表示言語が日本語かどうか（日付・時刻の「漢字スタイル」を選択肢に含めるかの判定に使う）。
    private var isJapaneseLocale: Bool {
        Bundle.main.preferredLocalizations.first == "ja"
    }

    /// 日本語ロケールのときだけ「漢字スタイル」を選択肢に含める。
    private var availableDateStyles: [DateOutputStyle] {
        isJapaneseLocale ? DateOutputStyle.allCases : DateOutputStyle.allCases.filter { $0 != .kanji }
    }

    /// 日本語ロケールのときだけ「漢字スタイル」を選択肢に含める。
    private var availableTimeStyles: [TimeOutputStyle] {
        isJapaneseLocale ? TimeOutputStyle.allCases : TimeOutputStyle.allCases.filter { $0 != .kanji }
    }

    var body: some View {
        AppSection(header: {
            Text("settings.dateRange.title")
#if DEBUG
                .contentShape(.rect)
                .onTapGesture {
                    dateRangeTitleTapCount += 1
                    if dateRangeTitleTapCount >= 5 {
                        dateRangeTitleTapCount = 0
                        showsDebugSettings = true
                    }
                }
#endif
        }) {
            DateRangePicker(start: $viewModel.settings.rangeStart,
                            end: $viewModel.settings.rangeEnd,
                            startLabel: "settings.dateRange.start",
                            endLabel: "settings.dateRange.end")
        }
#if DEBUG
        .sheet(isPresented: $showsDebugSettings) {
            DebugSettingsView(viewModel: viewModel)
        }
#endif
        AppSection("settings.weekdays.title") {
            WeekdayToggleRow(weeklyWorkingHours: $viewModel.settings.weeklyWorkingHours)
            Toggle("settings.weekdays.excludeHolidays", isOn: $viewModel.settings.excludeHolidays)
        }

        AppSection("settings.timeRange.title") {
            WeeklyTimeRangePicker(weeklyWorkingHours: $viewModel.settings.weeklyWorkingHours,
                                  calendar: viewModel.settings.calendar,
                                  startLabel: "settings.timeRange.start",
                                  endLabel: "settings.timeRange.end")
        }

        AppSection("settings.minimumSlot.title") {
            Stepper(value: $viewModel.settings.minimumSlotMinutes, in: 5...480, step: 5) {
                Text(String(format: String(localized: "settings.minimumSlot.label"), viewModel.settings.minimumSlotMinutes))
            }
        }

        AppSection("settings.buffer.title") {
            Stepper(value: $viewModel.settings.bufferMinutes, in: 0...240, step: 5) {
                Text(bufferLabel)
            }
        } footer: {
            Text("settings.buffer.footer")
        }

        AppSection("settings.outputFormat.title") {
            HStack {
                Text("settings.outputFormat.dateLabel")
                Spacer()
                Picker("settings.outputFormat.dateLabel", selection: $viewModel.outputFormat.dateStyle) {
                    ForEach(availableDateStyles, id: \.self) { style in
                        Text(style.label).tag(style)
                    }
                }
                .pickerStyle(.automatic)
                .tint(.primary)
                .backgroundStyle(.gray)
                .clipShape(.capsule)
            }
            HStack {
                Text("settings.outputFormat.timeLabel")
                Spacer()
                Picker("settings.outputFormat.timeLabel", selection: $viewModel.outputFormat.timeStyle) {
                    ForEach(availableTimeStyles, id: \.self) { style in
                        Text(style.label).tag(style)
                    }
                }
                .pickerStyle(.menu)
                .tint(.primary)
            }

            Toggle("settings.outputFormat.zeroPadded", isOn: $viewModel.outputFormat.zeroPadded)
        } footer: {
            Text(String(format: String(localized: "settings.outputFormat.exampleLabel"), previewSample))
        }
        
        
    }
    
    /// 例: "前後 30 分" / "前後 1 時間 30 分" / "0 分（なし）"。
    private var bufferLabel: String {
        let minutes = viewModel.settings.bufferMinutes
        if minutes == 0 {
            return String(localized: "settings.buffer.none")
        }
        let hours = minutes / 60
        let mins = minutes % 60
        switch (hours > 0, mins > 0) {
        case (true, true):
            return String(format: String(localized: "settings.buffer.hoursAndMinutes"), hours, mins)
        case (true, false):
            return String(format: String(localized: "settings.buffer.hoursOnly"), hours)
        default:
            return String(format: String(localized: "settings.buffer.minutesOnly"), mins)
        }
    }
    
    /// 出力形式のプレビュー（固定のサンプル日時：7月6日9時5分〜18時0分）。
    private var previewSample: String {
        let formatter = ScheduleTextFormatter()
        let calendar = viewModel.settings.calendar
        let sampleDate = calendar.date(bySettingHour: 9, minute: 5, second: 0, of: calendar.date(bySettingHour: 0, minute: 0, second: 0, of: calendar.date(from: DateComponents(year: 2024, month: 7, day: 6)) ?? Date()) ?? Date()) ?? Date()
        let sampleEndDate = calendar.date(bySettingHour: 18, minute: 0, second: 0, of: calendar.date(bySettingHour: 0, minute: 0, second: 0, of: calendar.date(from: DateComponents(year: 2024, month: 7, day: 6)) ?? Date()) ?? Date()) ?? Date()
        let dateStr = formatter.dateText(for: sampleDate, calendar: calendar, outputFormat: viewModel.outputFormat)
        let timeStartStr = formatter.timeText(for: sampleDate, calendar: calendar, outputFormat: viewModel.outputFormat)
        let timeEndStr = formatter.timeText(for: sampleEndDate, calendar: calendar, outputFormat: viewModel.outputFormat)
        return "\(dateStr) \(timeStartStr)〜\(timeEndStr)"
    }
    
}

#Preview {
    ContentView()
}
