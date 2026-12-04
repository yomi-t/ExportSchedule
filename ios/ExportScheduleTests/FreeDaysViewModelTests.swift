//
//  FreeDaysViewModelTests.swift
//  ExportScheduleTests
//
//  祝日除外設定に関する FreeDaysViewModel の単体テスト。
//

import Testing
import Foundation
@testable import ExportSchedule

@MainActor
struct FreeDaysViewModelTests {

    /// テスト間で状態が混ざらないよう、テストごとに独立した `UserDefaults` を生成する。
    private func makeIsolatedUserDefaults() -> UserDefaults {
        let suiteName = "FreeDaysViewModelTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        return defaults
    }

    @Test func generateExcludesHolidayDaysWhenExcludeHolidaysIsEnabled() async {
        let serviceMock = MockCalendarEventProviding(authorizationStatus: .fullAccess)
        let holidayMock = MockHolidayProviding()
        let day = TestSupport.date(2026, 6, 15)
        holidayMock.stubPublicHolidaysResult = .success([HolidayDate(year: 2026, month: 6, day: 15)])

        let viewModel = FreeDaysViewModel(service: serviceMock, holidayService: holidayMock,
                                          userDefaults: makeIsolatedUserDefaults(), referenceDate: day)
        // 端末のタイムゾーン(CI は UTC)に依存しないよう、日付の生成元と揃える。
        viewModel.settings.timeZoneIdentifier = TestSupport.tokyoCalendar.timeZone.identifier
        viewModel.settings.rangeStart = day
        viewModel.settings.rangeEnd = day
        viewModel.settings.excludeHolidays = true

        await viewModel.generate()

        #expect(holidayMock.publicHolidaysCallCount == 1)
        #expect(viewModel.selectedFreeDays.isEmpty)
        #expect(viewModel.errorMessage == nil)
    }

    @Test func generateDoesNotCallHolidayServiceWhenExcludeHolidaysIsDisabled() async {
        let serviceMock = MockCalendarEventProviding(authorizationStatus: .fullAccess)
        let holidayMock = MockHolidayProviding()
        let day = TestSupport.date(2026, 6, 15)

        let viewModel = FreeDaysViewModel(service: serviceMock, holidayService: holidayMock,
                                          userDefaults: makeIsolatedUserDefaults(), referenceDate: day)
        // 端末のタイムゾーン(CI は UTC)に依存しないよう、日付の生成元と揃える。
        viewModel.settings.timeZoneIdentifier = TestSupport.tokyoCalendar.timeZone.identifier
        viewModel.settings.rangeStart = day
        viewModel.settings.rangeEnd = day

        await viewModel.generate()

        #expect(holidayMock.publicHolidaysCallCount == 0)
        #expect(viewModel.selectedFreeDays.isEmpty == false)
    }
}
