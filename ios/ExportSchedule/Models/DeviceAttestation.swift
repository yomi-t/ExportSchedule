//
//  DeviceAttestation.swift
//  ExportSchedule
//

import Foundation

/// トークン発行時に、正規のアプリであることを示す証明。
enum DeviceAttestation: Encodable, Sendable, Hashable {
    /// App Attest の証明。`attestationObject` は base64。
    case appAttest(keyId: String, challenge: String, attestationObject: String)
    /// 開発用の合言葉(シミュレーター向け。本番のサーバーは受け付けない)。
    case development(secret: String)

    private enum CodingKeys: String, CodingKey {
        case type, keyId, challenge, attestationObject, secret
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case let .appAttest(keyId, challenge, attestationObject):
            try container.encode("app_attest", forKey: .type)
            try container.encode(keyId, forKey: .keyId)
            try container.encode(challenge, forKey: .challenge)
            try container.encode(attestationObject, forKey: .attestationObject)
        case let .development(secret):
            try container.encode("dev", forKey: .type)
            try container.encode(secret, forKey: .secret)
        }
    }
}
