# This Source Code Form is subject to the terms of the Mozilla Public
# License, v. 2.0. If a copy of the MPL was not distributed with this
# file, You can obtain one at https://mozilla.org/MPL/2.0/.

"""Tests of scripts/tokens.py. Run them with:

    python3 -m unittest discover -s scripts/tests
"""

import importlib.util
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parent.parent / "tokens.py"
spec = importlib.util.spec_from_file_location("tokens", SCRIPT)
tokens = importlib.util.module_from_spec(spec)
spec.loader.exec_module(tokens)


def px(value):
    return {"value": value, "unit": "px"}


class TextStyleTests(unittest.TestCase):
    def test_a_text_style_becomes_a_static_member(self):
        styles = {
            "ios": {
                "headline": {
                    "$type": "typography",
                    "$value": {
                        "fontFamily": "SF Pro Text",
                        "fontWeight": 600,
                        "fontSize": px(17),
                        "lineHeight": px(22),
                        "letterSpacing": px(0),
                    },
                }
            }
        }

        lines = tokens.styles_extension(styles, "typography", "DesignTextStyle", "Styles.")

        self.assertIn(
            "    public static let iosHeadline = DesignTextStyle(family: \"SF Pro Text\", "
            "weight: 600, size: 17, lineHeight: 22, tracking: 0)",
            lines,
        )

    def test_a_style_without_a_line_height_keeps_the_fonts_own(self):
        value = {
            "fontFamily": "New York",
            "fontWeight": 600,
            "fontSize": px(20),
            "letterSpacing": px(0.48),
        }

        self.assertEqual(
            tokens.typography(value),
            "DesignTextStyle(family: \"New York\", weight: 600, size: 20, lineHeight: nil, tracking: 0.48)",
        )

    def test_a_size_in_another_unit_is_refused(self):
        value = {
            "fontFamily": "SF Pro Text",
            "fontWeight": 400,
            "fontSize": {"value": 1, "unit": "rem"},
            "letterSpacing": px(0),
        }

        with self.assertRaises(ValueError):
            tokens.typography(value)

    def test_a_weight_off_the_scale_is_refused(self):
        value = {
            "fontFamily": "SF Pro Text",
            "fontWeight": 450,
            "fontSize": px(17),
            "letterSpacing": px(0),
        }

        with self.assertRaises(ValueError):
            tokens.typography(value)


class ShadowTests(unittest.TestCase):
    def test_a_shadow_becomes_a_static_member(self):
        effects = {
            "shadow": {
                "sheet": {
                    "$type": "shadow",
                    "$value": {
                        "color": "#0319264d",
                        "offsetX": px(0),
                        "offsetY": px(-8),
                        "blur": px(40),
                        "spread": px(0),
                    },
                }
            }
        }

        lines = tokens.styles_extension(effects, "shadow", "DesignShadow", "Effects.")

        self.assertIn(
            "    public static let shadowSheet = DesignShadow(color: SwiftUI.Color(.sRGB, "
            "red: 3 / 255, green: 25 / 255, blue: 38 / 255, opacity: 77 / 255), "
            "x: 0, y: -8, blur: 40, spread: 0)",
            lines,
        )

    def test_a_list_of_shadows_is_refused(self):
        with self.assertRaises(ValueError):
            tokens.shadow([])

    def test_a_token_of_another_type_in_the_file_is_refused(self):
        effects = {"shadow": {"odd": {"$type": "color", "$value": "#000000"}}}

        with self.assertRaises(ValueError):
            tokens.styles_extension(effects, "shadow", "DesignShadow", "Effects.")


class TokenCheckTests(unittest.TestCase):
    def test_the_committed_tokens_swift_is_current(self):
        self.assertEqual(tokens.OUTPUT.read_text(encoding="utf-8"), tokens.generate())


if __name__ == "__main__":
    unittest.main()
