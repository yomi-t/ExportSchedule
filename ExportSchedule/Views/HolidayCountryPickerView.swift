//
//  HolidayCountryPickerView.swift
//  ExportSchedule
//
//  祝日を判定する国を検索して選ぶ画面。
//

import SwiftUI

struct HolidayCountryPickerView: View {
    @Binding var selection: String
    @Environment(\.dismiss) private var dismiss

    @State private var searchText = ""

    /// ISO 3166-1 alpha-2 コードのうち、現地語の国名が引けるものだけを表示名でソートした一覧。
    private var countries: [(code: String, name: String)] {
        Locale.Region.isoRegions.compactMap { region -> (code: String, name: String)? in
            guard let name = Locale.current.localizedString(forRegionCode: region.identifier) else { return nil }
            return (region.identifier, name)
        }
        .sorted { $0.name < $1.name }
    }

    private var filteredCountries: [(code: String, name: String)] {
        guard !searchText.isEmpty else { return countries }
        return countries.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        List(filteredCountries, id: \.code) { country in
            Button {
                selection = country.code
                dismiss()
            } label: {
                HStack {
                    Text(country.name)
                        .foregroundStyle(.primary)
                    Spacer()
                    if country.code == selection {
                        Image(systemName: "checkmark")
                            .foregroundStyle(.appBlue)
                    }
                }
            }
        }
        .searchable(text: $searchText)
        .navigationTitle("settings.holidayCountry.title")
    }
}

#Preview {
    NavigationStack {
        HolidayCountryPickerView(selection: .constant("JP"))
    }
}
