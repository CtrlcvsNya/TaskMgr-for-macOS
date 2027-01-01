//
//  HeatTier.swift
//  TaskMgrCore
//
//  Which of the four heat steps a value falls into.
//

/// Maps a value onto the heat tints used for table cells.
public enum HeatTier {
    /// Tier for `value`: 0 below the first threshold, up to `thresholds.count` at or above the last.
    public static func tier(_ value: Double, _ thresholds: [Double]) -> Int {
        // Thresholds are ascending and most cells are idle.
        thresholds.firstIndex { !(value >= $0) } ?? thresholds.count
    }
}
