//
//  MockRoomDependencies.swift
//  ExportScheduleTests
//
//  ルーム機能の依存のテスト用ダブル。
//

import Foundation
@testable import ExportSchedule

@MainActor
final class MockRoomProviding: RoomProviding {
    var tokenResult: Result<RoomCredential, Error> = .success(RoomCredential(token: "token", recoveryCode: "code"))
    private(set) var challengeCallCount = 0
    private(set) var attestations: [DeviceAttestation] = []

    func requestChallenge() async throws -> String {
        challengeCallCount += 1
        return "challenge-\(challengeCallCount)"
    }

    func issueToken(attestation: DeviceAttestation) async throws -> RoomCredential {
        attestations.append(attestation)
        await Task.yield()
        return try tokenResult.get()
    }
}

@MainActor
final class MockAppAttestProviding: AppAttestProviding {
    var isSupported = true
    var attestError: AppAttestError?
    private(set) var generatedKeyCount = 0

    func generateKey() async throws -> String {
        generatedKeyCount += 1
        return "key-\(generatedKeyCount)"
    }

    func attestKey(_ keyId: String, clientDataHash: Data) async throws -> Data {
        if let attestError { throw attestError }
        return Data("object".utf8)
    }
}

@MainActor
final class InMemoryCredentialStore: CredentialStoring {
    var credential: RoomCredential?
    var loadError: Error?
    var saveError: Error?

    func load() throws -> RoomCredential? {
        if let loadError { throw loadError }
        return credential
    }

    func save(_ credential: RoomCredential) throws {
        if let saveError { throw saveError }
        self.credential = credential
    }

    func delete() throws {
        credential = nil
    }
}
