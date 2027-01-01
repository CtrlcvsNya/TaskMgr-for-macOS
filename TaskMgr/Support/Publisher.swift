//
//  Publisher.swift
//  TaskMgr
//

import Foundation
import Security

/// Shared by the startup scanner and process search. Reading a signature can involve disk I/O.
nonisolated enum Publisher {
    /// The signer's name from the code signature, e.g. "Docker Inc." from "Developer ID Application: Docker Inc. (ABC123)".
    static func name(at path: String) -> String {
        let url = URL(fileURLWithPath: ProcessGrouping.bundlePath(path) ?? path) as CFURL
        var code: SecStaticCode?
        var info: CFDictionary?
        guard SecStaticCodeCreateWithPath(url, [], &code) == errSecSuccess, let code,
              SecCodeCopySigningInformation(code, SecCSFlags(rawValue: kSecCSSigningInformation), &info) == errSecSuccess,
              let certificates = (info as? [String: Any])?[kSecCodeInfoCertificates as String] as? [SecCertificate],
              let leaf = certificates.first,
              var name = SecCertificateCopySubjectSummary(leaf) as String? else { return "Unknown" }

        if name == "Software Signing" || name == "macOS Software Signing" ||
            (name.hasPrefix("Apple") && !name.contains(":")) { return "Apple" }
        if let colon = name.range(of: ": ") { name = String(name[colon.upperBound...]) }     // drop "Developer ID Application: "
        if let open = name.range(of: " (", options: .backwards), name.hasSuffix(")") { name = String(name[..<open.lowerBound]) }   // drop team id
        return name
    }

    @concurrent
    static func names(at paths: [String]) async -> [String: String] {
        var results: [String: String] = [:]
        for path in paths {
            if Task.isCancelled { break }
            results[path] = name(at: path)
        }
        return results
    }
}
