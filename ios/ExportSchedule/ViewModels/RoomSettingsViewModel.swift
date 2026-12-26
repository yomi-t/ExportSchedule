//
//  RoomSettingsViewModel.swift
//  ExportSchedule
//
//  設定タブの、ルーム機能に関する項目。
//

import Foundation
import Observation

@MainActor
@Observable
final class RoomSettingsViewModel {
    static let displayNameDefaultsKey = "roomDefaultDisplayName"
    static let displayNameMaxLength = 20

    /// ルームで使う表示名の初期値。変更するたびに永続化する。
    var defaultDisplayName: String {
        didSet {
            if defaultDisplayName.count > Self.displayNameMaxLength {
                defaultDisplayName = String(defaultDisplayName.prefix(Self.displayNameMaxLength))
            }
            userDefaults.set(defaultDisplayName, forKey: Self.displayNameDefaultsKey)
        }
    }

    /// 復旧用コード。トークンを発行するまでは `nil`。
    private(set) var recoveryCode: String?
    private(set) var errorMessage: String?

    private let userDefaults: UserDefaults
    private let credentialProvider: RoomCredentialProvider

    init(userDefaults: UserDefaults = .standard,
         credentialProvider: RoomCredentialProvider = .shared) {
        self.userDefaults = userDefaults
        self.credentialProvider = credentialProvider
        self.defaultDisplayName = userDefaults.string(forKey: Self.displayNameDefaultsKey) ?? ""
    }

    /// 保存済みの復旧用コードを読み込む。
    func load() {
        do {
            recoveryCode = try credentialProvider.storedCredential()?.recoveryCode
            errorMessage = nil
        } catch {
            recoveryCode = nil
            errorMessage = error.localizedDescription
        }
    }
}
