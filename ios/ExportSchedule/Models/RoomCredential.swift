//
//  RoomCredential.swift
//  ExportSchedule
//

import Foundation

/// ルーム機能の資格情報。ユーザー(端末)ごとに 1 つ。
struct RoomCredential: Codable, Sendable, Hashable {
    /// API の認証に使うトークン。
    let token: String
    /// 復旧用コード。
    let recoveryCode: String
}
