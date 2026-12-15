"""Regression tests for the V46 planning/production boundary. No Godot required."""
import contextlib
import io
from pathlib import Path
import sys
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
from room_review.production_sources import World, read_json
from room_review.world_graph import Graph, WORK, index
from v46 import check, show_room


class WorldGraphTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.graph = Graph()
        cls.journeys = index(read_json(WORK / "journeys.json"), "行程")

    def test_full_atlas_and_probes(self):
        g = self.graph
        self.assertEqual((len(g.rooms), len(g.nodes), len(g.doors)), (323, 465, 416))
        self.assertTrue({"mill", "coach", "ditch", "wicket"} <= self.journeys.keys())
        check(g, self.journeys)
        for room in g.rooms:
            with contextlib.redirect_stdout(io.StringIO()) as output:
                show_room(g, room, self.journeys)
            self.assertIn(room, output.getvalue())

    def test_receiver_cannot_be_used_as_a_complete_room(self):
        g = self.graph
        self.assertEqual(g.status("F16"), "placeholder")
        self.assertIsNotNone(g.route(g.node("F16"), g.node("F01")))
        self.assertIsNone(g.route(g.node("F16"), g.node("F01"), bound=True))
        self.assertEqual(g.crossings["d246"], "interaction")
        self.assertEqual(g.crossings["d005"], "boundary")

    def test_local_wall_and_unlocked_return_are_different(self):
        g = self.graph
        lower, upper = g.node("P06"), g.node("P10")
        self.assertIsNone(g.route(lower, upper, [], True))
        self.assertEqual(g.route(lower, upper, ["W"], True)[0][0], "P06_link_1")
        self.assertEqual(g.route(upper, lower, [], True)[0][0], "d014")
        with self.assertRaisesRegex(ValueError, "未知状态"):
            g.route(lower, upper, ["wall_jump"])

    def test_shifted_shared_opening_rejected_even_for_unbuilt_room(self):
        w = World()
        w.rooms["F16"]["authoring"]["construction"]["doors"][0]["shared_layer_opening_world"][0][0] += 1
        with self.assertRaisesRegex(ValueError, "接缝"):
            Graph(w)

    def test_declared_unlock_is_needed_from_both_sides(self):
        g = self.graph
        a, b = g.node("P08"), g.node("P09")
        self.assertEqual(g.doors["d008"]["one_way_from"], "P09")
        for start, end in ((a,b), (b,a)):
            self.assertIsNone(g.route(start, end, [], True))
            self.assertTrue(g.route(start, end, ["town_east_wicket_open"], True))

    def test_dangling_room_and_stale_lock_rejected(self):
        w = World()
        del w.bindings["rooms"]["F16"]
        with self.assertRaisesRegex(ValueError, "只接了一侧"):
            Graph(w)
        w.lock["bundle_sha256"] = "another release"
        with self.assertRaisesRegex(ValueError, "世界差异"):
            Graph(w)

    def test_actual_exit_regressions(self):
        for room, key, field, value, message in (
            ("P06", "d005", "interaction", {"label": "test"}, "意外交互"),
            ("P06", "d006", "direction", [-1, 0], "同向出口"),
            ("P21", "d400", "span", [602, 950], "开口偏移"),
            ("P06", "d005", "point", [900, 1720], "开口偏移"),
        ):
            with self.subTest(key=key, field=field):
                w = World()
                original = w.document

                def altered(r):
                    doc = original(r)
                    if r == room:
                        doc["exits"][key][field] = value
                    return doc

                with patch.object(w, "document", altered), self.assertRaisesRegex(ValueError, message):
                    Graph(w)

    def test_bypass_invalidates_journey(self):
        w = World()
        w.rooms["P06"]["zone_links"][0]["requires"] = []
        with self.assertRaisesRegex(ValueError, "mill"):
            check(Graph(w), self.journeys)


if __name__ == "__main__":
    unittest.main()
