//
//  CoreGrid.swift
//  TaskMgr
//
//  Equal-sized cells indexed by processor number. Favor complete rows for common chip layouts.
//

import SwiftUI

struct CoreGrid<Cell: View>: View {
    let count: Int
    let minimumCellHeight: CGFloat
    @ViewBuilder let cell: (Int) -> Cell

    private var columns: Int {
        let preferred = max(1, Int(Double(count).squareRoot().rounded(.up)))
        let limit = min(8, preferred + 2)
        guard preferred <= limit else { return 8 }
        return (preferred...limit).first { count.isMultiple(of: $0) } ?? preferred
    }

    var body: some View {
        let width = columns
        let rows = (count + width - 1) / width
        VStack(spacing: 4) {
            ForEach(0..<rows, id: \.self) { row in
                HStack(spacing: 4) {
                    ForEach(0..<width, id: \.self) { column in
                        let index = row * width + column
                        Group {
                            if index < count { cell(index) } else { Color.clear }
                        }
                        .frame(maxWidth: .infinity, minHeight: minimumCellHeight, maxHeight: .infinity)
                    }
                }
            }
        }
    }
}
