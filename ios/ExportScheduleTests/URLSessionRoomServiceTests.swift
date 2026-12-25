//
//  URLSessionRoomServiceTests.swift
//  ExportScheduleTests
//
//  通信を差し替えて、リクエストの形と、エラーの対応を確認する。
//

import Testing
import Foundation
@testable import ExportSchedule

@MainActor
struct URLSessionRoomServiceTests {
    private let baseURL = URL(string: "https://rooms.test")!

    private func response(_ status: Int, for request: URLRequest) -> URLResponse {
        HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!
    }

    @Test func issueTokenSendsTheAttestation() async throws {
        var sent: URLRequest?
        let service = URLSessionRoomService(baseURL: baseURL) { request in
            sent = request
            return (Data(#"{"token":"t","recoveryCode":"r"}"#.utf8), response(201, for: request))
        }

        let credential = try await service.issueToken(attestation: .development(secret: "s"))

        #expect(credential == RoomCredential(token: "t", recoveryCode: "r"))
        #expect(sent?.url?.absoluteString == "https://rooms.test/v1/tokens")
        #expect(sent?.httpMethod == "POST")
        #expect(sent?.value(forHTTPHeaderField: "Content-Type") == "application/json")
        let body = try JSONSerialization.jsonObject(with: #require(sent?.httpBody)) as? [String: [String: String]]
        #expect(body == ["attestation": ["type": "dev", "secret": "s"]])
    }

    @Test(arguments: [
        (401, "unauthorized", RoomAPIError.unauthorized),
        (403, "attestation_failed", RoomAPIError.attestationFailed),
        (429, "rate_limited", RoomAPIError.rateLimited),
        (500, "internal_error", RoomAPIError.server(status: 500, code: "internal_error")),
    ])
    func mapsErrorResponses(status: Int, code: String, expected: RoomAPIError) async {
        let service = URLSessionRoomService(baseURL: baseURL) { request in
            (Data(#"{"code":"\#(code)","message":"m"}"#.utf8), response(status, for: request))
        }

        await #expect(throws: expected) { try await service.requestChallenge() }
    }

    @Test func mapsTransportFailuresToNetworkError() async {
        let service = URLSessionRoomService(baseURL: baseURL) { _ in throw URLError(.notConnectedToInternet) }

        await #expect(throws: RoomAPIError.network) { try await service.requestChallenge() }
    }

    @Test func failsWhenTheBaseURLIsNotConfigured() async {
        let service = URLSessionRoomService(baseURL: nil) { _ in throw URLError(.badURL) }

        await #expect(throws: RoomAPIError.notConfigured) { try await service.requestChallenge() }
    }
}
