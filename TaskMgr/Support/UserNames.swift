//
//  UserNames.swift
//  TaskMgr
//
//  Account names for display: the short login name or the full name, per the Settings page.
//

import Foundation
import Darwin

/// Looks up account names by uid.
enum UserNames {
    private static var cache: [uid_t: (short: String, full: String)] = [:]

    static func display(_ uid: uid_t) -> String {
        let names = lookup(uid)
        return AppPrefs.shared.fullUserNames ? names.full : names.short
    }

    private static func lookup(_ uid: uid_t) -> (short: String, full: String) {
        if let hit = cache[uid] { return hit }
        // Keep the storage behind both C strings alive until Swift owns a copy.
        let fallback = "uid \(uid)"
        var size = 1024
        while size <= 1 << 20 {
            var record = passwd()
            var entry: UnsafeMutablePointer<passwd>?
            var buffer = [CChar](repeating: 0, count: size)
            let names: (short: String, full: String)? = buffer.withUnsafeMutableBufferPointer { storage in
                let status = getpwuid_r(uid, &record, storage.baseAddress, storage.count, &entry)
                if status == ERANGE { return nil }
                guard status == 0, entry != nil else { return (fallback, fallback) }
                let short = record.pw_name.map { String(cString: $0) } ?? fallback
                let gecos = record.pw_gecos.map { String(cString: $0) } ?? ""
                let full = String(gecos.prefix { $0 != "," })
                return (short, full.isEmpty ? short : full)
            }
            if let names {
                cache[uid] = names
                return names
            }
            size *= 2
        }
        return (fallback, fallback)
    }
}
