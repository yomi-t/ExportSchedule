//
//  RoomCredentialProvider.swift
//  ExportSchedule
//
//  資格情報の取得。保存済みならそれを使い、なければ発行して保存する。
//

import CryptoKit
import Foundation

final class RoomCredentialProvider {
    /// 同時に 2 つのトークンを発行しないように、アプリ内で共有する。
    static let shared = RoomCredentialProvider()

    private let api: RoomProviding
    private let store: CredentialStoring
    private let appAttest: AppAttestProviding
    private let developmentSecret: String?

    private var issueTask: Task<RoomCredential, Error>?
    /// Apple のサーバーに接続できなかった鍵。次の試行で使い直す。
    private var pendingKeyId: String?
    /// 発行できたが、保存に失敗した資格情報。
    private var unsavedCredential: RoomCredential?

    init(api: RoomProviding = URLSessionRoomService(),
         store: CredentialStoring = KeychainCredentialStore(),
         appAttest: AppAttestProviding = DeviceCheckAppAttestService(),
         developmentSecret: String? = RoomConfiguration.developmentAttestationSecret) {
        self.api = api
        self.store = store
        self.appAttest = appAttest
        self.developmentSecret = developmentSecret
    }

    /// 保存済みの資格情報。発行はしない。
    func storedCredential() throws -> RoomCredential? {
        try store.load()
    }

    /// 資格情報を返す。なければ発行する。
    /// キーチェーンを読み出せない場合は、新しく発行せずに例外を投げる。
    func credential() async throws -> RoomCredential {
        if let stored = try store.load() { return stored }
        if let unsaved = unsavedCredential {
            try store.save(unsaved)
            unsavedCredential = nil
            return unsaved
        }
        if let issueTask { return try await issueTask.value }

        let task = Task { try await issue() }
        issueTask = task
        defer { issueTask = nil }
        return try await task.value
    }

    /// 保存した資格情報を削除する(開発用)。
    func reset() throws {
        try store.delete()
        unsavedCredential = nil
        pendingKeyId = nil
    }

    private func issue() async throws -> RoomCredential {
        let credential = try await api.issueToken(attestation: attestation())
        do {
            try store.save(credential)
        } catch {
            unsavedCredential = credential
            throw error
        }
        return credential
    }

    private func attestation() async throws -> DeviceAttestation {
        guard appAttest.isSupported else {
            guard let developmentSecret else { throw AppAttestError.unsupported }
            return .development(secret: developmentSecret)
        }

        let challenge = try await api.requestChallenge()
        let keyId: String
        if let pendingKeyId {
            keyId = pendingKeyId
        } else {
            keyId = try await appAttest.generateKey()
        }
        pendingKeyId = nil
        do {
            let object = try await appAttest.attestKey(
                keyId, clientDataHash: Data(SHA256.hash(data: Data(challenge.utf8)))
            )
            return .appAttest(keyId: keyId, challenge: challenge,
                              attestationObject: object.base64EncodedString())
        } catch AppAttestError.serverUnavailable {
            pendingKeyId = keyId
            throw AppAttestError.serverUnavailable
        }
    }
}
