"""Guard the compatibility-only scope of the ninth patch."""
from pathlib import Path
import re
import unittest

PATCH = (Path(__file__).resolve().parents[1] / "patches"
         / "0009-v4_9_1-esphome-compatibility.patch")


class TestV491Scope(unittest.TestCase):
    def test_only_the_packet_header_and_action_compatibility_change(self):
        source = PATCH.read_text(encoding="utf-8")
        paths = re.findall(r"^diff --git a/(\S+) b/", source, re.MULTILINE)
        self.assertEqual(paths, [
            "components/socket_transmitter/__init__.py",
            "components/wmbus_meter/__init__.py",
            "components/wmbus_meter/wmbus_meter.cpp",
            "components/wmbus_meter/wmbus_meter.h",
            "components/wmbus_radio/__init__.py",
            "components/wmbus_radio/packet.cpp",
        ])
        packet = source.split("diff --git a/components/wmbus_radio/packet.cpp", 1)[1]
        self.assertEqual(re.findall(r"^[+-](?![+-]).*$", packet, re.MULTILINE), [
            '+#if __has_include("esphome/core/alloc_helpers.h")',
            '+#include "esphome/core/alloc_helpers.h"',
            "+#endif",
        ])
        for suffix, old, new in (
            ("cpp", "std::string Meter::as_json(bool pretty_print) {",
             "std::string Meter::as_json(bool pretty_print) const {"),
            ("h", "  std::string as_json(bool pretty_print = false);",
             "  std::string as_json(bool pretty_print = false) const;"),
        ):
            meter = source.split(f"diff --git a/components/wmbus_meter/wmbus_meter.{suffix}", 1)[1]
            meter = meter.split("diff --git", 1)[0]
            self.assertEqual(re.findall(r"^[+-](?![+-]).*$", meter, re.MULTILINE),
                             ["-" + old, "+" + new])
        self.assertEqual(source.count('"synchronous": False'), 3)
        self.assertNotIn('"synchronous": True', source)
        removed = '-            f"return frame.as_{config[CONF_FORMAT]}();", args, ""'
        added = '+            f"return frame->as_{config[CONF_FORMAT]}();", args, ""'
        self.assertIn(removed, source)
        self.assertIn(added, source)


if __name__ == "__main__":
    unittest.main()
