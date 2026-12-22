// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import DesignSystem
import SwiftUI
import Testing

/// The text styles and effect styles that scripts/tokens.py generates reach code with the
/// values of the token files.
struct StylesTests {
    @Test func aTextStyleCarriesItsSizeWeightAndLineHeight() {
        let style = DesignTextStyle.iosHeadline

        #expect(style.size == 17)
        #expect(style.weight == 600)
        #expect(style.fontWeight == .semibold)
        #expect(style.lineHeight == 22)
        #expect(style.tracking == 0)
        #expect(style.design == .default)
    }

    @Test func aStyleWithTheFontsOwnLineHeightHasNone() {
        #expect(DesignTextStyle.textBody.lineHeight == nil)
        #expect(DesignTextStyle.textBody.extraLineSpace() == 0)
    }

    @Test func aFixedLineHeightAddsSpaceToTheFontsOwn() {
        let space = DesignTextStyle.textSheetOverview.extraLineSpace()

        #expect(space > 0)
        #expect(space < DesignTextStyle.textSheetOverview.lineHeight! - DesignTextStyle.textSheetOverview.size)
    }

    @Test func theSectionLabelKeepsItsLetterSpacing() {
        #expect(DesignTextStyle.textSectionLabel.tracking == 0.48)
    }

    @Test func newYorkIsTheSerifDesign() {
        #expect(DesignTextStyle.displayPrompt.design == .serif)
        #expect(DesignTextStyle.displayPrompt.size == 28)
        #expect(DesignTextStyle.displayPrompt.lineHeight == 33.6)
    }

    @Test func aStyleGrowsWithTheNearestSystemTextStyle() {
        #expect(DesignTextStyle.displayPrompt.relativeTextStyle == .title)
        #expect(DesignTextStyle.textBody.relativeTextStyle == .body)
        #expect(DesignTextStyle.textButton.relativeTextStyle == .subheadline)
        #expect(DesignTextStyle.textDetails.relativeTextStyle == .footnote)
        #expect(DesignTextStyle.textCaption.relativeTextStyle == .caption)
    }

    @Test func aShadowCarriesItsOffsetAndBlur() {
        let shadow = DesignShadow.shadowLightComposer

        #expect(shadow.x == 0)
        #expect(shadow.y == 8)
        #expect(shadow.blur == 24)
        #expect(shadow.spread == 0)
        #expect(shadow.radius == 12)
    }

    @Test func eachSchemeGetsItsOwnShadow() {
        #expect(DesignShadow.composer(.light).color == DesignShadow.shadowLightComposer.color)
        #expect(DesignShadow.composer(.dark).color == DesignShadow.shadowDarkComposer.color)
        #expect(DesignShadow.passepartout(.dark).color == DesignShadow.shadowDarkPassepartout.color)
        #expect(DesignShadow.shadowSheet.y == -8)
    }
}
