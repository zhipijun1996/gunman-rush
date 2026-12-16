import sys
import unittest
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
from work_cast import World, cast


class CastTests(unittest.TestCase):
    def setUp(self):
        self.world = World()
        self.world.bindings["rooms"] = {
            key: self.world.bindings["rooms"][key] for key in ("P06", "F16")
        }
        self.world.data["enemy_groups"] = [
            {"room": "P05", "enemies": [{"species_id": "species.57fe007fea69", "count": 3}]},
            {"room": "F16", "enemies": [{"species_id": "unknown", "count": 1}]},
            {"room": "F08", "enemies": [{"species_id": "other", "count": 2}]},
        ]
        parts = {key: dict(id=key, definition_id="platform.moving",
                           properties=dict(motion_mode="cycle", one_way=key == "a"),
                           assembly_definition_id="assembly.counterweight_pair", assembly_id="pair")
                 for key in ("a", "b")}
        parts["foe"] = dict(id="foe", definition_id="enemy.charger", properties={})
        data = dict(rooms={"P06": dict(room_id="P06", entities=parts)}, native_boss_scenes={},
                    regions={"enemy.charger": ["windchime_plains"]}, enemy_registry={"charger": {}})
        snapshot = patch("work_cast.snapshot", return_value=data)
        self.load = snapshot.start()
        self.addCleanup(snapshot.stop)

    def test_planned_counts_are_separate_and_scope_includes_direct_neighbors(self):
        result = cast(self.world, "P06")
        self.load.assert_called_once_with("P06")
        self.assertEqual(result["neighbors"]["d224"], "F16")
        self.assertEqual(result["bindings"]["F16"], "placeholder")
        self.assertEqual(result["bindings"]["P05"], "unbound")
        self.assertEqual(result["authored_instances"]["enemy.charger"], {"P06": 1})
        self.assertEqual(result["planned_enemy_groups_by_species"], {
            "species.57fe007fea69 → enemy.charger": {"P05": 3}, "unknown → 未绑定": {"F16": 1}})
        self.assertEqual(result["assembly_origins_all_modes"], {"assembly.counterweight_pair": {"P06": 1}})

    def test_filter_keeps_effective_mode_and_counts_instance_once(self):
        result = cast(self.world, "P06", ["platform.moving@one_way=true"])
        self.assertEqual(result["authored_instances"],
                         {"platform.moving@motion_mode=cycle@one_way=true": {"P06": 1}})
        self.assertFalse(result["assembly_origins_all_modes"])
        self.assertFalse(result["planned_enemy_groups_by_species"])

    def test_aliases_and_unregistered_designs(self):
        result = cast(self.world, "P06", ["species.57fe007fea69", "enemy.gc_cargo_fly"])
        self.assertTrue(result["focus"]["enemy.charger"]["region_match"])
        proposal = result["focus"]["enemy.gc_cargo_fly"]
        self.assertFalse(proposal["region_match"])
        self.assertIsNone(proposal["placeable"])
        self.assertIn("未注册", proposal["implementation"])
        self.assertEqual(result["authored_instances"], {"enemy.charger": {"P06": 1}})

    def test_unbound_area_and_invalid_requests(self):
        with self.assertRaisesRegex(ValueError, "未知房号"):
            cast(self.world, "P999")
        self.load.assert_not_called()
        result = cast(self.world, "A03", ["enemy.charger"])
        self.load.assert_called_once_with("--catalog")
        self.assertIsNone(result["focus"]["enemy.charger"]["region_match"])
        self.assertFalse(result["authored_instances"])
        with self.assertRaisesRegex(ValueError, "未知模式"):
            cast(self.world, "P06", ["platform.moving@one_way=x"])


if __name__ == "__main__":
    unittest.main()
