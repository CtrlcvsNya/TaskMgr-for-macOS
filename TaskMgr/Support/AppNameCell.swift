import SwiftUI

/// Shared alignment for the app names in App history and Startup apps.
struct AppNameCell: View {
    let name: String
    let iconPath: String?

    var body: some View {
        HStack(spacing: 6) {
            Image(nsImage: IconCache.shared.icon(for: iconPath))
                .resizable().frame(width: 16, height: 16)
            Text(name).lineLimit(1).help(name)
        }
        .padding(.leading, 32)
        .padding(.trailing, 8)
    }
}
