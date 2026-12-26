//
//  URLSessionRoomService.swift
//  ExportSchedule
//
//  `URLSession` を使う RoomProviding の実装。
//

import Foundation

final class URLSessionRoomService: RoomProviding {
    typealias Transport = (URLRequest) async throws -> (Data, URLResponse)

    private let baseURL: URL?
    private let transport: Transport

    init(baseURL: URL? = RoomConfiguration.apiBaseURL,
         transport: @escaping Transport = { try await URLSession.shared.data(for: $0) }) {
        self.baseURL = baseURL
        self.transport = transport
    }

    private struct ChallengeResponse: Decodable {
        let challenge: String
    }

    private struct TokenRequest: Encodable {
        let attestation: DeviceAttestation
    }

    private struct ErrorResponse: Decodable {
        let code: String
    }

    func requestChallenge() async throws -> String {
        let response: ChallengeResponse = try await send(request(path: "v1/challenges"))
        return response.challenge
    }

    func issueToken(attestation: DeviceAttestation) async throws -> RoomCredential {
        var request = try request(path: "v1/tokens")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(TokenRequest(attestation: attestation))
        return try await send(request)
    }

    private func request(path: String) throws -> URLRequest {
        guard let baseURL else { throw RoomAPIError.notConfigured }
        var request = URLRequest(url: baseURL.appending(path: path))
        request.httpMethod = "POST"
        return request
    }

    private func send<Response: Decodable>(_ request: URLRequest) async throws -> Response {
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await transport(request)
        } catch is URLError {
            throw RoomAPIError.network
        }
        guard let status = (response as? HTTPURLResponse)?.statusCode else {
            throw RoomAPIError.network
        }
        guard (200..<300).contains(status) else {
            throw Self.error(status: status, data: data)
        }
        do {
            return try JSONDecoder().decode(Response.self, from: data)
        } catch {
            throw RoomAPIError.server(status: status, code: "invalid_response")
        }
    }

    private static func error(status: Int, data: Data) -> RoomAPIError {
        let code = (try? JSONDecoder().decode(ErrorResponse.self, from: data))?.code ?? "unknown"
        return switch (status, code) {
        case (401, _): .unauthorized
        case (403, "attestation_failed"): .attestationFailed
        case (429, _): .rateLimited
        default: .server(status: status, code: code)
        }
    }
}
