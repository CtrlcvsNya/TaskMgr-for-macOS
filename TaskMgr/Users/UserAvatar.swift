//
//  UserAvatar.swift
//  TaskMgr
//

import AppKit
import Collaboration
import SwiftUI

/// Each account row keeps its picture across process samples. UID 0 represents multiple services.
struct UserAvatar: View {
    let uid: uid_t
    @State private var picture: CGImage?

    var body: some View {
        ZStack {
            if let picture {
                Image(decorative: picture, scale: 1)
                    .resizable()
                    .scaledToFill()
            } else {
                Circle().fill(uid == 0 ? Color.secondary.opacity(0.22) : Color.accentColor.opacity(0.18))
                Image(systemName: uid == 0 ? "gearshape.fill" : "person.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(uid == 0 ? Color.primary : Color(light: 0x0067c0, dark: 0x60cdff))
            }
        }
        .frame(width: 20, height: 20)
        .clipShape(Circle())
        .overlay(Circle().strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.5))
        .accessibilityHidden(true)
        .task(id: uid) {
            guard uid != 0, picture == nil else { return }
            let image = await Self.loadPicture(for: uid)
            if !Task.isCancelled { picture = image }
        }
    }

    @concurrent
    private static func loadPicture(for uid: uid_t) async -> CGImage? {
        let account = CBUserIdentity(posixUID: uid, authority: .default())
        return account?.image?.cgImage(forProposedRect: nil, context: nil, hints: nil)
    }
}
