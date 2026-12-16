import json
import sys
import unittest
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
from work_room import World, room_facts


class RoomFactsTest(unittest.TestCase):
    def test_p06_connections(self):
        facts = room_facts("P06")
        self.assertEqual(facts["room"], "P06")
        plan = facts["plan"]
        self.assertEqual(plan["construction_scale"], {"x": 500, "y": 500})
        self.assertEqual(plan["bounds_world"], [0, 0, 2950, 1700])
        doors = {door["id"]: door for door in plan["doors"]}
        self.assertEqual({k: (d["other_room"], d["side"]) for k, d in doors.items()}, {
            "d005": ("P05", "bottom"), "d006": ("P07", "right"),
            "d014": ("P10", "top"), "d224": ("F16", "left"),
        })
        self.assertEqual(doors["d224"]["opening_world"], [[0, 575], [0, 925]])
        self.assertEqual(doors["d224"]["requires"], ["H"])
        link, = plan["zone_links"]
        self.assertEqual((link["from"], link["to"]), (plan["default_zone"], doors["d014"]["zone"]))
        self.assertEqual((link["requires"], link["reverse_requires"]), (["W"], []))
        self.assertEqual(facts["runtime"]["doors"]["d224"], {
            "local_exit": True, "other_binding": "placeholder", "other_exit": True,
        })

    def test_unbound_neighbor_and_missing_exit(self):
        facts = room_facts("F16")
        self.assertEqual(facts["runtime"]["binding"], "placeholder")
        self.assertEqual(facts["runtime"]["doors"]["d480"], {
            "local_exit": False, "other_binding": "unbound", "other_exit": False,
        })

    def test_unknown_room(self):
        with self.assertRaisesRegex(ValueError, "未知房号"):
            room_facts("P999")

    def test_unexpected_context_is_not_exported(self):
        expected = room_facts("P06")
        world = World()
        room = world.rooms["P06"]
        authoring = room["authoring"]
        construction = authoring["construction"]
        for record in [room, authoring, construction, authoring["construction_scale"],
                       *construction["doors"], *room["zone_links"], *world.data["doors"],
                       *world.bindings["rooms"].values()]:
            record.update(review="PRIVATE", description="PRIVATE", note="PRIVATE", extra="PRIVATE")
        original = world.document

        def document(room_id):
            doc = original(room_id)
            doc["entities"] = ["PRIVATE"]
            doc["exits"]["PRIVATE"] = {}
            for entry in doc["exits"].values():
                entry["spawn"] = "PRIVATE"
            return doc

        with patch("work_room.World", return_value=world), patch.object(world, "document", document):
            self.assertEqual(json.loads(json.dumps(room_facts("P06"))), expected)


if __name__ == "__main__":
    unittest.main()
