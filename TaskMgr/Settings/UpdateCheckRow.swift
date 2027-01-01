import SwiftUI
import TaskMgrCore

/// Checks are user-initiated and scoped to the Settings page.
struct UpdateCheckRow: View {
    let version: String

    private enum Status: Equatable {
        case idle, checking, failed
        case finished(ReleaseCheck)
    }
    @State private var status = Status.idle

    var body: some View {
        HStack(spacing: 12) {
            indicator.frame(width: 22)
            VStack(alignment: .leading, spacing: 3) {
                Text(tr("App updates"))
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            if case .finished(.available(_, let url)) = status {
                releaseLink(url)
            } else if status == .failed {
                releaseLink(ReleaseCheck.latestURL)
            }
            Button(status == .failed ? tr("Retry") : tr("Check for updates")) {
                status = .checking
            }
            .disabled(status == .checking)
        }
        .padding(.vertical, 3)
        .task(id: status == .checking) {
            guard status == .checking else { return }
            do {
                let result = try await ReleaseCheck.check(installedVersion: version)
                if !Task.isCancelled { status = .finished(result) }
            } catch {
                if !Task.isCancelled { status = .failed }
            }
        }
    }

    private var message: String {
        switch status {
        case .idle: tr("Check GitHub Releases for a new version of Task Manager.")
        case .checking: tr("Checking for updates…")
        case .failed: tr("Couldn’t check for updates. Check your connection or try again later.")
        case .finished(.upToDate): tr("Task Manager is up to date.")
        case .finished(.installedIsNewer(let latest)): tr("Your version is newer than the latest release (%@).", latest)
        case .finished(.available(let latest, _)): tr("Task Manager %@ is available.", latest)
        }
    }

    @ViewBuilder
    private var indicator: some View {
        switch status {
        case .idle: Image(systemName: "arrow.triangle.2.circlepath").font(.title3)
        case .checking: ProgressView().controlSize(.small)
        case .failed: Image(systemName: "exclamationmark.triangle").font(.title3).foregroundStyle(.orange)
        case .finished(.available): Image(systemName: "arrow.down.circle").font(.title3).foregroundStyle(Color.accentColor)
        case .finished: Image(systemName: "checkmark.circle").font(.title3).foregroundStyle(.green)
        }
    }

    private func releaseLink(_ url: URL) -> some View {
        Link(destination: url) {
            Label(tr("View release"), systemImage: "arrow.up.right")
        }
        .buttonStyle(.link)
        .help(url.absoluteString)
    }
}
