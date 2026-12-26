//
//  RoomConfiguration.swift
//  ExportSchedule
//
//  ビルド設定(Secrets.xcconfig)から Info.plist に埋め込んだ、ルーム機能の設定値。
//

import Foundation

enum RoomConfiguration {
    /// API のベース URL。未設定なら `nil`。
    static var apiBaseURL: URL? {
        guard let value = value(for: "RoomAPIBaseURL"),
              let url = URL(string: value), url.scheme == "https" || url.scheme == "http" else {
            return nil
        }
        return url
    }

    /// 開発用の合言葉。App Attest が使えない Debug ビルドのシミュレーターでだけ返す。
    static var developmentAttestationSecret: String? {
#if DEBUG && targetEnvironment(simulator)
        value(for: "RoomDevAttestationSecret")
#else
        nil
#endif
    }

    private static func value(for key: String) -> String? {
        guard let value = Bundle.main.object(forInfoDictionaryKey: key) as? String, !value.isEmpty else {
            return nil
        }
        return value
    }
}
