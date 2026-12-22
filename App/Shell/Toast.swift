// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import DesignSystem
import SwiftUI

/// The design's toast: a capsule at the bottom of the screen with an icon from the asset
/// catalog, a short message and at most one action. At the largest text sizes the action
/// sits below the message, and the capsule becomes a rounded rectangle, so neither text
/// is cut.
struct Toast: View {
    let message: Text
    var icon: String?
    var actionTitle: Text?
    var action: (() -> Void)?
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let theme = ThemeTokens.forScheme(scheme)
        let stacked = typeSize.isAccessibilitySize
        let layout = stacked
            ? AnyLayout(VStackLayout(alignment: .trailing, spacing: Primitives.Space._4))
            : AnyLayout(HStackLayout(spacing: Primitives.Space._12))
        // A corner radius larger than half the height draws a capsule.
        let shape = RoundedRectangle(cornerRadius: stacked ? Primitives.Radius._24 : Primitives.Radius.full)
        layout {
            HStack(spacing: Primitives.Space._12) {
                if let icon {
                    DesignIcon(name: icon, size: 16)
                        .foregroundStyle(theme.textSecondary)
                        .accessibilityHidden(true)
                }
                message
                    .textStyle(.textCallout)
                    .foregroundStyle(theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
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
            shape
                .fill(theme.toastFill)
                .shadow(DesignShadow.composer(scheme))
        }
        .overlay(shape.strokeBorder(theme.materialChromeStroke, lineWidth: 1))
        .accessibilityElement(children: .contain)
    }
}
