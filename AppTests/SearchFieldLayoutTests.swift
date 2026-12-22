// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import SwiftUI
import Testing
import UIKit
@testable import Rameno

/// The search field on Home keeps its text inside the field at the largest text size: the
/// field is at least as tall as a line of its text.
@MainActor @Suite struct SearchFieldLayoutTests {
    /// The phone the design draws, 402 by 874 points.
    private static let screen = CGSize(width: 402, height: 874)
    /// The space below the field with the keyboard down.
    private static let belowField: CGFloat = 40

    /// Every text field in `view` and below it.
    private func textFields(in view: UIView) -> [UITextField] {
        let own = (view as? UITextField).map { [$0] } ?? []
        return own + view.subviews.flatMap { textFields(in: $0) }
    }

    @Test func theQueryAtTheLargestTextSizeStaysInsideTheField() async throws {
        let model = try SearchFixtures.model(search: ScriptedTitleSearch { _ in .success([]) })
        model.query = "Spy game"
        model.submit()
        await model.searchTask?.value

        let home = HomeView(model: model, open: { _ in })
            .environment(\.dynamicTypeSize, .accessibility5)
        let controller = UIHostingController(rootView: home)
        let window = UIWindow(frame: CGRect(origin: .zero, size: Self.screen))
        if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
            window.windowScene = scene
        }
        window.frame = CGRect(origin: .zero, size: Self.screen)
        window.rootViewController = controller
        window.isHidden = false
        defer { window.isHidden = true }
        controller.view.setNeedsLayout()
        controller.view.layoutIfNeeded()

        let field = try #require(textFields(in: controller.view).first)
        let font = try #require(field.font)
        // The text in the field has grown with the text size.
        #expect(font.pointSize > 40, "the font of the field is \(font.pointSize) points")

        let frame = field.convert(field.bounds, to: controller.view)
        // The field is centered in the capsule, whose bottom edge is 40 points above the
        // bottom of the screen.
        let capsuleHeight = 2 * (controller.view.bounds.height - Self.belowField - frame.midY)
        // A line of the query fits in the text field, and the text field in the capsule.
        #expect(font.lineHeight <= frame.height + 0.5, "a line is \(font.lineHeight), the field \(frame.height)")
        #expect(frame.height <= capsuleHeight + 0.5, "the field is \(frame.height), the capsule \(capsuleHeight)")
    }
}
