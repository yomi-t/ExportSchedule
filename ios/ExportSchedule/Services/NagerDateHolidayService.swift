//
//  NagerDateHolidayService.swift
//  ExportSchedule
//
//  Nager.Date（https://nagerholidays.com）の無料公開APIを用いた HolidayProviding の具象実装。
//

import Foundation

final class NagerDateHolidayService: HolidayProviding, Sendable {

    private struct Entry: Decodable {
        let date: String
        let types: [String]
    }

    func publicHolidays(year: Int, countryCode: String) async throws -> [HolidayDate] {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "nagerholidays.com"
        components.path = "/api/v3/publicholidays/\(year)/\(countryCode)"
        guard let url = components.url else {
            throw HolidayServiceError.requestFailed
        }

        let (data, response) = try await URLSession.shared.data(from: url)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw HolidayServiceError.requestFailed
        }
        // 未対応の国コードは 404 になるが、エラー扱いにはせず「祝日なし」として返す。
        if httpResponse.statusCode == 404 {
            return []
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            throw HolidayServiceError.requestFailed
        }
        return try Self.parseHolidays(from: data)
    }

    /// レスポンスJSONから公的祝日（`types` に "Public" を含むもの）だけを `HolidayDate` へ変換する。
    /// ネットワークに依存しない純粋な変換ロジックのためテスト対象とする。
    static func parseHolidays(from data: Data) throws -> [HolidayDate] {
        let entries = try JSONDecoder().decode([Entry].self, from: data)
        return entries
            .filter { $0.types.contains("Public") }
            .compactMap { entry -> HolidayDate? in
                let parts = entry.date.split(separator: "-")
                guard parts.count == 3,
                      let year = Int(parts[0]), let month = Int(parts[1]), let day = Int(parts[2]) else {
                    return nil
                }
                return HolidayDate(year: year, month: month, day: day)
            }
    }
}

enum HolidayServiceError: LocalizedError {
    case requestFailed

    var errorDescription: String? {
        switch self {
        case .requestFailed:
            String(localized: "error.holiday.requestFailed")
        }
    }
}
