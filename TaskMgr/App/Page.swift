//
//  Page.swift
//  TaskMgr
//
//  The pages of the app, mirroring Windows Task Manager's navigation.
//

import SwiftUI

/// The pages, mirroring Windows Task Manager's tabs (Performance holds CPU, Memory, Disk, Network and GPU).
enum Page: String, CaseIterable, Identifiable {
    case processes, performance, appHistory, startup, users, details, services, settings
    var id: String { rawValue }

    var title: String {
        switch self {
        case .processes: tr("Processes")
        case .performance: tr("Performance")
        case .appHistory: tr("App history")
        case .startup: tr("Startup apps")
        case .users: tr("Users")
        case .details: tr("Details")
        case .services: tr("Services")
        case .settings: tr("Settings")
        }
    }

    var symbol: String {
        switch self {
        case .processes: "list.bullet.rectangle"
        case .performance: "waveform.path.ecg.rectangle"
        case .appHistory: "clock.arrow.circlepath"
        case .startup: "gauge.with.dots.needle.33percent"
        case .users: "person.2"
        case .details: "list.bullet"
        case .services: "gearshape.2"
        case .settings: "gearshape"
        }
    }
}
