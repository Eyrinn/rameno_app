// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import DesignSystem
import SwiftUI

/// The design's round icon button: an icon from the asset catalog on the chrome material,
/// with a 1 pt ring, 44 points across. The gear on Home is one.
struct IconButton: View {
    /// The name of the template image set in the asset catalog.
    let icon: String
    /// The width and height of the icon in the design: 20 by default, so the button pads
    /// it by 12.
    var iconSize: CGFloat = 20
    /// What VoiceOver reads for the button.
    let label: Text
    let action: () -> Void
    @Environment(\.colorScheme) private var scheme

    /// The width and height of the button.
    static let size: CGFloat = 44

    var body: some View {
        let theme = ThemeTokens.forScheme(scheme)
        Button(action: action) {
            DesignIcon(name: icon, size: iconSize)
                .foregroundStyle(theme.textPrimary)
                .frame(width: Self.size, height: Self.size)
                .background(theme.materialChrome, in: Circle())
                .overlay(Circle().strokeBorder(theme.materialChromeStroke, lineWidth: 1))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

/// The design's secondary button: an accent label, with an optional icon before it, on
/// the accent tint. It takes the pressed tint while a finger is on it. At larger text
/// sizes the button grows with its label, so the label is never cut.
struct SecondaryButton: View {
    let title: Text
    /// The name of a 12-point template icon in the asset catalog, drawn before the title.
    var icon: String?
    /// Whether the button always shows the pressed tint, as the design draws it where the
    /// button's state is on.
    var showsPressed = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Primitives.Space._8) {
                if let icon {
                    DesignIcon(name: icon, size: 12)
                        .accessibilityHidden(true)
                }
                title
                    .textStyle(.textButton)
            }
        }
        .buttonStyle(SecondaryButtonStyle(showsPressed: showsPressed))
    }
}

/// The look of the design's secondary button.
private struct SecondaryButtonStyle: ButtonStyle {
    let showsPressed: Bool
    @Environment(\.colorScheme) private var scheme

    /// The height of the button in the design.
    static let height: CGFloat = 50

    func makeBody(configuration: Configuration) -> some View {
        let theme = ThemeTokens.forScheme(scheme)
        let pressed = showsPressed || configuration.isPressed
        configuration.label
            .foregroundStyle(theme.textAccent)
            // A label too wide for one line, as at the largest text sizes, goes on to the
            // next line and the button grows with it, so the label is never cut.
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.vertical, Primitives.Space._8)
            .padding(.horizontal, Primitives.Space._24)
            .frame(minHeight: Self.height)
            .background(pressed ? theme.accentTintPressed : theme.accentTint, in: Capsule())
            .contentShape(Capsule())
    }
}

/// The design's plain button: an accent label with no fill, 36 points tall in a 44-point
/// touch target, as on the toast. At larger text sizes the button grows with its label,
/// so the label is never cut.
struct PlainButton: View {
    let title: Text
    let action: () -> Void
    @Environment(\.colorScheme) private var scheme

    /// The height of the button in the design, at the default text size.
    static let height: CGFloat = 36

    var body: some View {
        let theme = ThemeTokens.forScheme(scheme)
        Button(action: action) {
            title
                .textStyle(.textButton)
                .foregroundStyle(theme.textAccent)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, Primitives.Space._24)
                .frame(minHeight: Self.height)
                // The touch target reaches 44 points, 4 above and 4 below the button.
                .contentShape(Rectangle().inset(by: -Primitives.Space._4))
        }
        .buttonStyle(.plain)
    }
}
