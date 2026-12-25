//
//  RoomCredentialProviderTests.swift
//  ExportScheduleTests
//

import Testing
import Foundation
@testable import ExportSchedule

@MainActor
struct RoomCredentialProviderTests {
    private let api = MockRoomProviding()
    private let store = InMemoryCredentialStore()
    private let appAttest = MockAppAttestProviding()

    private func makeProvider(developmentSecret: String? = nil) -> RoomCredentialProvider {
        RoomCredentialProvider(api: api, store: store, appAttest: appAttest,
                               developmentSecret: developmentSecret)
    }

    @Test func issuesWithAppAttestAndStoresTheCredential() async throws {
        let credential = try await makeProvider().credential()

        #expect(store.credential == credential)
        #expect(api.attestations == [.appAttest(keyId: "key-1", challenge: "challenge-1",
                                                attestationObject: Data("object".utf8).base64EncodedString())])
    }

    @Test func reusesTheStoredCredential() async throws {
        store.credential = RoomCredential(token: "saved", recoveryCode: "saved-code")

        let credential = try await makeProvider().credential()

        #expect(credential.token == "saved")
        #expect(api.attestations.isEmpty)
    }

    @Test func issuesOnlyOnceForConcurrentCalls() async throws {
        let provider = makeProvider()

        async let first = provider.credential()
        async let second = provider.credential()
        _ = try await (first, second)

        #expect(api.attestations.count == 1)
    }

    @Test func doesNotIssueWhenTheStoreCannotBeRead() async {
        store.loadError = RoomAPIError.network

        await #expect(throws: RoomAPIError.network) { try await makeProvider().credential() }
        #expect(api.attestations.isEmpty)
    }

    @Test func savesTheSameCredentialAfterAFailedSave() async throws {
        let provider = makeProvider()
        store.saveError = RoomAPIError.network
        await #expect(throws: RoomAPIError.network) { try await provider.credential() }

        store.saveError = nil
        _ = try await provider.credential()

        #expect(api.attestations.count == 1)
        #expect(store.credential?.token == "token")
    }

    @Test func reusesTheKeyWhenAppleIsUnavailable() async throws {
        let provider = makeProvider()
        appAttest.attestError = .serverUnavailable
        await #expect(throws: AppAttestError.serverUnavailable) { try await provider.credential() }

        appAttest.attestError = nil
        _ = try await provider.credential()

        #expect(appAttest.generatedKeyCount == 1)
    }

    @Test func createsANewKeyAfterOtherFailures() async throws {
        let provider = makeProvider()
        appAttest.attestError = .failed
        await #expect(throws: AppAttestError.failed) { try await provider.credential() }

        appAttest.attestError = nil
        _ = try await provider.credential()

        #expect(appAttest.generatedKeyCount == 2)
    }

    @Test func usesTheDevelopmentSecretWhenAppAttestIsUnavailable() async throws {
        appAttest.isSupported = false

        _ = try await makeProvider(developmentSecret: "secret").credential()

        #expect(api.attestations == [.development(secret: "secret")])
        #expect(api.challengeCallCount == 0)
    }

    @Test func failsOnUnsupportedDevicesWithoutASecret() async {
        appAttest.isSupported = false

        await #expect(throws: AppAttestError.unsupported) { try await makeProvider().credential() }
    }
}

@MainActor
struct RoomSettingsViewModelTests {
    private func makeDefaults() -> UserDefaults {
        let name = "RoomSettingsViewModelTests-\(UUID().uuidString)"
        return UserDefaults(suiteName: name)!
    }

    @Test func persistsTheDisplayNameWithinTheLimit() {
        let defaults = makeDefaults()
        let provider = RoomCredentialProvider(api: MockRoomProviding(), store: InMemoryCredentialStore(),
                                              appAttest: MockAppAttestProviding(), developmentSecret: nil)
        let viewModel = RoomSettingsViewModel(userDefaults: defaults, credentialProvider: provider)

        viewModel.defaultDisplayName = String(repeating: "あ", count: 30)

        #expect(viewModel.defaultDisplayName.count == 20)
        #expect(defaults.string(forKey: RoomSettingsViewModel.displayNameDefaultsKey)?.count == 20)
    }

    @Test func loadsTheRecoveryCodeWithoutIssuing() {
        let api = MockRoomProviding()
        let store = InMemoryCredentialStore()
        let provider = RoomCredentialProvider(api: api, store: store,
                                              appAttest: MockAppAttestProviding(), developmentSecret: nil)
        let viewModel = RoomSettingsViewModel(userDefaults: makeDefaults(), credentialProvider: provider)

        viewModel.load()
        #expect(viewModel.recoveryCode == nil)

        store.credential = RoomCredential(token: "token", recoveryCode: "code")
        viewModel.load()
        #expect(viewModel.recoveryCode == "code")
        #expect(api.attestations.isEmpty)
    }
}
