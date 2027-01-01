//
//  ProcessColumn.swift
//  TaskMgr
//
//  Fixed column widths shared by the list header and its rows so they stay aligned.
//

import SwiftUI

/// Column geometry for the Processes table. The Name column takes the remaining width.
enum ProcessColumn {
    static let status: CGFloat = 124
    static let cpu: CGFloat = 70
    static let memory: CGFloat = 84
    static let disk: CGFloat = 96
    static let network: CGFloat = 96
    static let gpu: CGFloat = 60
    static let energy: CGFloat = 96
    static let rowHeight: CGFloat = 28
    static let headerHeight = rowHeight * 2

    /// Combined width of the metric columns (CPU through Energy), used to pad section-header rows.
    static var metricsWidth: CGFloat {
        let hidden = AppPrefs.shared.hiddenColumns
        var width = cpu + memory
        if !hidden.contains(OptionalColumn.disk.rawValue) { width += disk }
        if !hidden.contains(OptionalColumn.network.rawValue) { width += network }
        if !hidden.contains(OptionalColumn.gpu.rawValue) { width += gpu }
        if !hidden.contains(OptionalColumn.energy.rawValue) { width += energy }
        return width
    }
}
