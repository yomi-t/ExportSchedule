//
//  DateRangePicker.swift
//  ExportSchedule
//
//  開始日・終了日を編集する2つの DatePicker（日付のみ）。
//

import SwiftUI

struct DateRangePicker: View {
    @Binding var start: Date
    @Binding var end: Date
    let startLabel: LocalizedStringResource
    let endLabel: LocalizedStringResource

    var body: some View {
        // ラベルはあらかじめ現在の表示言語で解決した String を渡す（DatePickerのString版initはLocalizedStringKeyとして
        // 再解決されないため、直後の .environment(\.locale:) が日付書式にのみ作用しラベルには影響しない）。
        DatePicker(String(localized: startLabel), selection: $start, displayedComponents: .date)
            .environment(\.locale, Locale(identifier: "ja_JP"))
        DatePicker(String(localized: endLabel), selection: $end, displayedComponents: .date)
            .environment(\.locale, Locale(identifier: "ja_JP"))
    }
}
