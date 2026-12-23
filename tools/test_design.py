import json
import unittest
from pathlib import Path

import design
import icons


class Design(unittest.TestCase):
    def test_aliases(self):
        palette = {"a": "{b}", "b": {"dark": "#010203fe", "light": "#ffffff"}}
        self.assertEqual(design.resolve(palette, "a", "dark"), "0xfe030201")
        self.assertEqual(design.resolve(palette, "a", "light"), "0xffffffff")
        with self.assertRaises(ValueError):
            design.resolve({"a": "{b}", "b": "{a}"}, "a", "dark")

    def test_icons(self):
        files = list(icons.ICONS.glob("*.svg"))
        self.assertEqual(len(files), 182)
        for path in files:
            with self.subTest(icon=path.name):
                lines = icons.icon_lines(path.read_text(encoding="utf-8"))
                self.assertTrue(lines)
                self.assertTrue(all(line["points"] for line in lines))
        self.assertGreater(len(icons.logo_shapes(icons.LOGO.read_text())["bird"]), 2)

    def test_reproducible_output(self):
        root = Path(__file__).resolve().parents[1]
        data = json.loads((root / "assets/design/tokens.json").read_text(encoding="utf-8"))
        generated = (root / "src/ui/design_generated.odin").read_text(encoding="utf-8")
        self.assertEqual(generated.split("\n", 2)[2], "\n".join([*design.tokens(data), *design.geometry()]) + "\n")

    def test_invalid_tokens(self):
        with self.assertRaises(ValueError):
            design.enum("Colour", ["Ink", "Ink"])
        with self.assertRaises(ValueError):
            design.pixels("10pt")
        with self.assertRaises(ValueError):
            design.packed("#1122")

