//
//  RoomDebugSectionView.swift
//  ExportSchedule
//
//  DEBUG ビルド専用。ルームの画面ができるまで、トークンの発行を確認するための項目。
//

#if DEBUG
import SwiftUI

struct RoomDebugSectionView: View {
    @State private var message: String?
    @State private var isLoading = false

    var body: some View {
        AppSection("debug.room.title") {
            Button("debug.room.issue") {
                Task {
                    isLoading = true
                    defer { isLoading = false }
                    do {
                        _ = try await RoomCredentialProvider.shared.credential()
                        message = String(localized: "debug.room.issued")
                    } catch {
                        message = error.localizedDescription
                    }
                }
            }
            .disabled(isLoading)
            Button("debug.room.delete", role: .destructive) {
                do {
                    try RoomCredentialProvider.shared.reset()
                    message = String(localized: "debug.room.deleted")
                } catch {
                    message = error.localizedDescription
                }
            }
            .disabled(isLoading)
            if let message {
                Text(message)
                    .foregroundStyle(.secondary)
            }
        } footer: {
            Text("debug.room.footer")
        }
    }
}
#endif
