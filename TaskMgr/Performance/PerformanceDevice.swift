//
//  PerformanceDevice.swift
//  TaskMgr
//
//  Device colors and shared surfaces for the Performance page.
//

import SwiftUI

enum PerformanceStyle {
    static let background = Color(light: 0xffffff, dark: 0x191919)
    static let thumbnail = Color(light: 0xffffff, dark: 0x282828)
    static let selected = Color(light: 0xeeeeee, dark: 0x262626)
    static let caption = Color(light: 0x585858, dark: 0xbfbfbf)
    static let grid = Color(light: 0xe4e4e4, dark: 0x2c2c2c)
    static let border = Color(light: 0xb0b0b0, dark: 0x585858)
}

/// Each physical disk is identified by its BSD name.
enum PerformanceDevice: Hashable, Identifiable {
    case cpu, memory, disk(String), network, gpu

    var id: Self { self }

    var activityDescription: String {
        switch self {
        case .cpu:
            let hardware = HardwareInfo.current
            if let p = hardware.performanceCores, let e = hardware.efficiencyCores, e > 0, p > 0 {
                return tr("Average utilization across %@ performance cores and %@ efficiency cores.", String(p), String(e))
            }
            return tr("Average utilization across all logical processors.")
        case .memory: return tr("RAM used by apps and macOS, including compressed memory.")
        case .disk: return tr("Percentage of time the disk spends reading or writing data.")
        case .network: return tr("S is the upload rate and R is the download rate. The graph combines both.")
        case .gpu: return tr("Percentage of time the GPU spends processing graphics and compute tasks.")
        }
    }

    var tint: Color {
        switch self {
        case .cpu: Color(light: 0x117c9b, dark: 0x4094af)
        case .memory: Color(light: 0x2861b4, dark: 0x548bd4)
        case .disk: Color(light: 0x508500, dark: 0x8cb538)
        case .network: Color(light: 0xb03265, dark: 0xd05a85)
        case .gpu: Color(light: 0x8a299b, dark: 0xb45bbd)
        }
    }

    /// The area below the line uses a deeper hue so the history is visible even at low load.
    var fill: Color {
        switch self {
        case .cpu: Color(light: 0xd2edf5, dark: 0x0a4657)
        case .memory: Color(light: 0xd7e6fb, dark: 0x082552)
        case .disk: Color(light: 0xe2efce, dark: 0x364b0a)
        case .network: Color(light: 0xf9dae6, dark: 0x5d1831)
        case .gpu: Color(light: 0xf1d9f7, dark: 0x550e59)
        }
    }
}
