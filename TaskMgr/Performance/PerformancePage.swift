//
//  PerformancePage.swift
//  TaskMgr
//
//  A list of devices on the left and the selected device's detail on the right.
//

import SwiftUI

struct PerformancePage: View {
    let store: PerformanceStore
    @State private var selected: PerformanceDevice = .cpu
    @AppStorage("showKernelTimes") private var showKernelTimes = false
    @AppStorage("cpuPerProcessor") private var perProcessor = true

    /// Fall back to CPU when the selected disk is removed.
    private var current: PerformanceDevice { store.devices.contains(selected) ? selected : .cpu }

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(store.devices) { device in
                        DeviceCard(device: device, summary: store.summary(for: device),
                                   selected: current == device) { selected = device }
                    }
                }
                .padding(.vertical, 8)
                .padding(.leading, 4)
                .padding(.trailing, 12)
            }
            .frame(width: 260)
            detail
                .padding(.horizontal, 22)
                .padding(.top, 12)
                .padding(.bottom, 20)
        }
        .background(PerformanceStyle.background)
        .performanceTipLayer()
        .taskCommandBar(.performance) {
            Menu {
                if current == .cpu {
                    Picker(tr("Change graph to"), selection: $perProcessor) {
                        Text(tr("Overall utilization")).tag(false)
                        Text(tr("Logical processors")).tag(true)
                    }
                    Toggle(tr("Show kernel times"), isOn: $showKernelTimes)
                    Divider()
                }
                Picker(tr("Real-time update speed"), selection: Bindable(AppPrefs.shared).refresh) {
                    ForEach(RefreshSpeed.allCases) { Text($0.title).tag($0) }
                }
            } label: {
                Image(systemName: "ellipsis").frame(width: 24, height: 24)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .accessibilityLabel(tr("More options"))
        }
    }

    @ViewBuilder
    private var detail: some View {
        switch current {
        case .cpu: CPUDetail(store: store, perProcessor: $perProcessor, showKernelTimes: $showKernelTimes)
        case .memory: MemoryDetail(store: store)
        case .disk(let id): DiskDetail(store: store, diskID: id)
        case .network: NetworkDetail(store: store)
        case .gpu: GPUDetail(store: store)
        }
    }
}
