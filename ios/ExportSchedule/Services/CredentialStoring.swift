//
//  CredentialStoring.swift
//  ExportSchedule
//
//  資格情報の保存先の抽象化。
//

import Foundation

protocol CredentialStoring {
    /// 保存された資格情報を返す。未保存なら `nil`。読み出せない場合は例外を投げる。
    func load() throws -> RoomCredential?
    func save(_ credential: RoomCredential) throws
    func delete() throws
}
