//
//  RoomSettingsSectionView.swift
//  ExportSchedule
//
//  設定タブの、表示名と復旧用コード。
//

import SwiftUI

struct RoomSettingsSectionView: View {
    @State private var viewModel = RoomSettingsViewModel()
    @State private var showsRecoveryCode = false

    var body: some View {
        VStack(spacing: 16) {
            AppSection("settings.profile.title") {
                TextField("settings.profile.displayName", text: $viewModel.defaultDisplayName)
            } footer: {
                Text("settings.profile.footer")
            }

            AppSection("settings.recoveryCode.title") {
                recoveryCodeContent
            } footer: {
                Text("settings.recoveryCode.footer")
            }
        }
        .onAppear {
            showsRecoveryCode = false
            viewModel.load()
        }
    }

    @ViewBuilder
    private var recoveryCodeContent: some View {
        if let errorMessage = viewModel.errorMessage {
            Text(errorMessage)
                .foregroundStyle(.red)
        } else if let code = viewModel.recoveryCode {
            if showsRecoveryCode {
                Text(code)
                    .font(.body.monospaced())
                    .textSelection(.enabled)
            }
            Button(showsRecoveryCode ? "settings.recoveryCode.hide" : "settings.recoveryCode.show") {
                showsRecoveryCode.toggle()
            }
        } else {
            Text("settings.recoveryCode.none")
                .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    RoomSettingsSectionView()
}
