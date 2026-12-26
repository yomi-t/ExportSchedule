//
//  AppAttestProviding.swift
//  ExportSchedule
//
//  App Attest の抽象化。
//

import Foundation

protocol AppAttestProviding {
    /// この端末で App Attest が使えるか(シミュレーターでは使えない)。
    var isSupported: Bool { get }
    /// 端末内に鍵を作り、鍵の ID を返す。
    func generateKey() async throws -> String
    /// 鍵が正規のアプリのものであることの証明を、Apple から受け取る。
    func attestKey(_ keyId: String, clientDataHash: Data) async throws -> Data
}

enum AppAttestError: LocalizedError, Equatable {
    /// Apple のサーバーに接続できない。同じ鍵で、あとでやり直せる。
    case serverUnavailable
    /// それ以外の失敗。鍵を作り直す。
    case failed
    /// App Attest が使えない端末。
    case unsupported

    var errorDescription: String? {
        switch self {
        case .serverUnavailable: String(localized: "error.room.attestUnavailable")
        case .failed: String(localized: "error.room.attestationFailed")
        case .unsupported: String(localized: "error.room.unsupportedDevice")
        }
    }
}
