//
//  KeychainCredentialStore.swift
//  ExportSchedule
//
//  Security を import する唯一のファイル。iCloud 同期ありでキーチェーンに保存する(要件 6.1)。
//

import Foundation
import Security

struct KeychainError: LocalizedError, Equatable {
    let status: OSStatus

    var errorDescription: String? {
        String(format: String(localized: "error.room.keychain"), Int(status))
    }
}

final class KeychainCredentialStore: CredentialStoring {
    private let service: String

    init(service: String = "room.credential") {
        self.service = service
    }

    /// 同期の有無を問わず、この項目を指す条件。
    private var baseQuery: [CFString: Any] {
        [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrSynchronizable: kSecAttrSynchronizableAny,
        ]
    }

    func load() throws -> RoomCredential? {
        var query = baseQuery
        query[kSecReturnData] = true
        query[kSecMatchLimit] = kSecMatchLimitOne

        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = result as? Data else {
            throw KeychainError(status: status)
        }
        return try JSONDecoder().decode(RoomCredential.self, from: data)
    }

    func save(_ credential: RoomCredential) throws {
        let data = try JSONEncoder().encode(credential)
        var attributes = baseQuery
        attributes[kSecAttrSynchronizable] = true
        // バックグラウンド更新でも読めるように、初回のロック解除後は読み出せる設定にする。
        attributes[kSecAttrAccessible] = kSecAttrAccessibleAfterFirstUnlock
        attributes[kSecValueData] = data

        var status = SecItemAdd(attributes as CFDictionary, nil)
        if status == errSecDuplicateItem {
            status = SecItemUpdate(baseQuery as CFDictionary, [kSecValueData: data] as CFDictionary)
        }
        guard status == errSecSuccess else { throw KeychainError(status: status) }
    }

    func delete() throws {
        let status = SecItemDelete(baseQuery as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError(status: status)
        }
    }
}
