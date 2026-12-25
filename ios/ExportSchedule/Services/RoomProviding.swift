//
//  RoomProviding.swift
//  ExportSchedule
//
//  ルーム API の抽象化。
//

import Foundation

protocol RoomProviding {
    /// App Attest に使う、1 回限りのチャレンジを受け取る。
    func requestChallenge() async throws -> String
    /// トークンと復旧用コードを発行する。
    func issueToken(attestation: DeviceAttestation) async throws -> RoomCredential
}

/// ルーム API のエラー。
enum RoomAPIError: LocalizedError, Equatable {
    case notConfigured
    case network
    case unauthorized
    case attestationFailed
    case rateLimited
    case server(status: Int, code: String)

    var errorDescription: String? {
        switch self {
        case .notConfigured: String(localized: "error.room.notConfigured")
        case .network: String(localized: "error.room.network")
        case .unauthorized: String(localized: "error.room.unauthorized")
        case .attestationFailed: String(localized: "error.room.attestationFailed")
        case .rateLimited: String(localized: "error.room.rateLimited")
        case .server: String(localized: "error.room.server")
        }
    }
}
