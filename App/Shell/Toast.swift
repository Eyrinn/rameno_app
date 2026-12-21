// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import DesignSystem
import SwiftUI

/// The design's toast: a capsule at the bottom of the screen with an icon from the asset
/// catalog, a short message and at most one action.
struct Toast: View {
    let message: Text
    var icon: String?
    var actionTitle: Text?
    var action: (() -> Void)?
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let theme = ThemeTokens.forScheme(scheme)
        HStack(spacing: Primitives.Space._12) {
            if let icon {
                DesignIcon(name: icon, size: 16)
                    .foregroundStyle(theme.textSecondary)
                    .accessibilityHidden(true)
            }
            message
                .textStyle(.textCallout)
                .foregroundStyle(theme.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let actionTitle, let action {
                PlainButton(title: actionTitle, action: action)
            }
        }
        .padding(.leading, Primitives.Space._16)
        // Without a button, the message keeps the space the leading edge has.
        .padding(.trailing, action == nil ? Primitives.Space._16 : Primitives.Space._8)
        .padding(.vertical, Primitives.Space._12)
        // A toast without the button keeps the height a toast with one has.
        .frame(minHeight: action == nil ? PlainButton.height + 2 * Primitives.Space._12 : nil)
        .background {
            Capsule()
                .fill(theme.toastFill)
                .shadow(DesignShadow.composer(scheme))
        }
        .overlay(Capsule().strokeBorder(theme.materialChromeStroke, lineWidth: 1))
        .accessibilityElement(children: .contain)
    }
}
