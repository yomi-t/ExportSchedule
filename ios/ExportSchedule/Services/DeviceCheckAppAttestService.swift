//
//  DeviceCheckAppAttestService.swift
//  ExportSchedule
//
//  DeviceCheck を import する唯一のファイル。
//

import DeviceCheck
import Foundation

final class DeviceCheckAppAttestService: AppAttestProviding {
    var isSupported: Bool { DCAppAttestService.shared.isSupported }

    func generateKey() async throws -> String {
        do {
            return try await DCAppAttestService.shared.generateKey()
        } catch {
            throw Self.map(error)
        }
    }

    func attestKey(_ keyId: String, clientDataHash: Data) async throws -> Data {
        do {
            return try await DCAppAttestService.shared.attestKey(keyId, clientDataHash: clientDataHash)
        } catch {
            throw Self.map(error)
        }
    }

    private static func map(_ error: Error) -> AppAttestError {
        (error as? DCError)?.code == .serverUnavailable ? .serverUnavailable : .failed
    }
}
