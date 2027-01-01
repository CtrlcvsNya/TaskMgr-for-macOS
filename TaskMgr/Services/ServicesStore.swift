//
//  ServicesStore.swift
//  TaskMgr
//
//  Owns the service list, selection, filters and the start / stop / restart actions.
//

import Foundation
import Observation

enum ServiceSort { case name, pid, description, status, domain }

/// Which services are listed.
enum ServiceDomainFilter: Hashable {
    case all, system, user
    var title: String {
        switch self {
        case .all: tr("All")
        case .system: "system"
        case .user: "gui/\(getuid())"
        }
    }
}

@Observable
final class ServicesStore {
    private(set) var items: [ServiceItem] = []
    private(set) var loaded = false
    var selection: String?
    var sortKey: ServiceSort = .name
    var ascending = true
    var domain: ServiceDomainFilter = .all

    var selected: ServiceItem? { items.first { $0.id == selection } }

    /// Rescans in the background; called on a timer while the page is open.
    func refresh() async {
        let found = await Task.detached(priority: .utility) { ServiceScanner.scan() }.value
        guard !Task.isCancelled else { return }
        if found != items { items = found }
        loaded = true
    }

    func perform(_ action: ServiceScanner.Action) async {
        guard let service = selected else { return }
        let strings = AppPrefs.shared.strings
        let error = await Task.detached { ServiceScanner.perform(action, on: service, strings: strings) }.value
        if let error {
            let title = switch action {
            case .start: tr("Couldn’t start %@", service.label)
            case .stop: tr("Couldn’t stop %@", service.label)
            case .restart: tr("Couldn’t restart %@", service.label)
            }
            ProcessActions.showError(title, error)
        }
        await refresh()
    }

    /// Filtered and sorted rows.
    func rows(matching query: String) -> [ServiceItem] {
        let text = query.trimmingCharacters(in: .whitespaces)
        let searchPID = Int32(text)
        let filter = domain
        var list = items.filter { item in
            if filter == .system && !item.isSystem { return false }
            if filter == .user && item.isSystem { return false }
            return text.isEmpty || (searchPID != nil && item.pid == searchPID)
                || item.label.localizedCaseInsensitiveContains(text)
                || item.description.localizedCaseInsensitiveContains(text)
        }
        let key = sortKey
        let order: (ServiceItem, ServiceItem) -> Bool = { a, b in
            switch key {
            case .name: a.label.localizedStandardCompare(b.label) == .orderedAscending
            case .pid: (a.pid ?? -1) < (b.pid ?? -1)
            case .description: a.description.localizedStandardCompare(b.description) == .orderedAscending
            case .status: a.isRunning && !b.isRunning
            case .domain: a.domain < b.domain
            }
        }
        let forward = ascending
        list.sort { forward ? order($0, $1) : order($1, $0) }
        return list
    }
}
