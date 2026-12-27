"""Registration errors should stop handoff before running a partial suite."""
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

from tools.room_play import catalog


class CatalogTest(unittest.TestCase):
    def test_registry_is_not_the_entire_campaign(self):
        index = catalog.registry(catalog.documents())
        self.assertEqual(sorted(index), [f"P{i:02}" for i in range(1, 23)])
        self.assertEqual(index["P22"], dict(source="production/rooms/world/P22.json", entry="d595",
                                             view="formal", alternate="geometry", flags=["H"],
                                             scenery="production/game/room_play/views/p22.gd",
                                             art="production/game/room_play/views/crest_dawn/room.gd"))
        self.assertEqual(catalog.registry({"P22": catalog.documents()["P22"]})["P22"], index["P22"])
        self.assertIsNone(catalog.assembly("P22"))
        self.assertEqual(index["P21"], dict(source="production/rooms/world/P21.json", entry="d400",
                                             view="formal", alternate="geometry",
                                             assembly="production/game/room_play/stage/p21.gd",
                                             scenery="production/game/room_play/views/p21.gd",
                                             art="production/game/room_play/views/belfry_dawn/room.gd"))
        self.assertEqual(index["P07"], dict(source="production/rooms/world/P07.json", entry="d006",
                                             view="formal", alternate="geometry"))
        self.assertEqual(index["P04"], dict(source="production/rooms/play/P04.json", entry="right",
                                             view="causeway", alternate="geometry",
                                             art="production/game/room_play/views/causeway_dawn/room.gd"))
        self.assertEqual(index["P10"], dict(source="production/rooms/world/P10.json", entry="d012",
                                             view="formal", alternate="geometry",
                                             assembly="production/game/room_play/stage/p10.gd",
                                             scenery="production/game/room_play/stage/p10_view.gd",
                                             art="production/game/room_play/views/weigh_dawn/room.gd"))
        self.assertEqual(index["P11"], dict(source="production/rooms/world/P11.json", entry="d013",
                                             view="formal", alternate="geometry",
                                             assembly="production/game/room_play/stage/p11.gd",
                                             scenery="production/game/room_play/stage/p11_land.gd",
                                             art="production/game/room_play/views/nest_dawn/room.gd"))
        self.assertEqual(index["P18"], dict(source="production/rooms/world/P18.json", entry="d401",
                                             view="formal", alternate="geometry",
                                             assembly="production/game/room_play/stage/p18.gd",
                                             scenery="production/game/room_play/views/p18.gd",
                                             art="production/game/room_play/views/hollow_dawn/room.gd"))
        self.assertEqual(index["P13"], dict(source="production/rooms/world/P13.json", entry="d018",
                                             view="formal", alternate="geometry",
                                             assembly="production/game/room_play/stage/p13.gd",
                                             scenery="production/game/room_play/views/p13.gd",
                                             art="production/game/room_play/views/loam_dawn/room.gd"))
        self.assertEqual(index["P14"], dict(source="production/rooms/world/P14.json", entry="d018",
                                             view="formal", alternate="geometry",
                                             assembly="production/game/room_play/stage/p14.gd",
                                             scenery="production/game/room_play/views/p14.gd",
                                             art="production/game/room_play/views/glean_dawn/room.gd"))
        self.assertEqual(index["P15"], dict(source="production/rooms/world/P15.json", entry="d019",
                                             view="formal", alternate="geometry",
                                             assembly="production/game/room_play/stage/p15.gd",
                                             scenery="production/game/room_play/views/p15.gd",
                                             art="production/game/room_play/views/spore_dawn/room.gd"))
        self.assertEqual(index["P12"]["source"], "production/rooms/play/P12.json")
        self.assertEqual(index["P12"]["entry"], "bottom")
        self.assertEqual(index["P08"]["view"], "formal")
        self.assertEqual(index["P08"]["art"], "production/game/room_play/views/town/finished/room.gd")
        self.assertTrue((catalog.ROOT / index["P08"]["art"]).is_file())
        self.assertEqual(index["P08"]["entry"], "d007")
        self.assertEqual(index["P08"]["assembly"], "production/game/room_play/stage/p08.gd")
        self.assertEqual(index["P08"]["scenery"], "production/game/room_play/views/p08.gd")
        self.assertEqual(index["P09"], dict(source="production/rooms/world/P09.json", entry="d220",
                                             view="formal", alternate="geometry",
                                             assembly="production/game/room_play/stage/p09.gd",
                                             scenery="production/game/room_play/views/p09.gd",
                                             art="production/game/room_play/views/quay_dawn/room.gd"))
        self.assertEqual(set(catalog.treasure_art()), {"P16", "P17", "P20"})
        for key, edge in (("P16", "d009"), ("P17", "d010"), ("P20", "d331")):
            expected = dict(source=f"production/rooms/world/{key}.json", entry=edge,
                            view="formal", alternate="geometry",
                            assembly=f"production/game/room_play/stage/{key.lower()}.gd",
                            scenery=f"production/game/room_play/views/{key.lower()}.gd",
                            art=f"production/game/room_play/views/treasures/{key.lower()}.gd")
            self.assertEqual(index[key], expected)
        self.assertEqual(index["P12"]["art"], "production/game/room_play/views/clockheart/room.gd")
        self.assertEqual(index["P05"]["entry"], "right")
        self.assertEqual(index["P05"]["view"], "plain")

    def test_world_view_does_not_shadow_other_registries(self):
        self.assertEqual(catalog.world_art(), {"P09": "quay_dawn/room.gd",
                                               "P10": "weigh_dawn/room.gd", "P11": "nest_dawn/room.gd",
                                               "P13": "loam_dawn/room.gd",
                                               "P14": "glean_dawn/room.gd",
                                               "P15": "spore_dawn/room.gd",
                                               "P18": "hollow_dawn/room.gd",
                                               "P21": "belfry_dawn/room.gd",
                                               "P22": "crest_dawn/room.gd"})
        for key in ("P04", "P07", "P08", "P16", "missing"):
            with patch.object(catalog, "constant", return_value={key: "nest_dawn/room.gd"}):
                self.assertRaisesRegex(ValueError, "invalid world view", catalog.world_art)

    def test_reward_room_preloads_cannot_silently_swap_identities(self):
        studies = catalog.constant(catalog.TREASURE_VIEW, "STUDIES")
        for bad in ({"P16": "treasures/p17.gd"}, {"P01": "treasures/p01.gd"}):
            with patch.object(catalog, "constant", side_effect=[studies, bad]):
                self.assertRaisesRegex(ValueError, "mismatched reward room artwork", catalog.treasure_art)
        with patch.object(catalog, "constant", side_effect=[{**studies, "P20": "p16.gd"}, {}]):
            self.assertRaisesRegex(ValueError, "mismatched reward room studies", catalog.treasure_art)

    def test_conflicting_source_unknown_view_and_dangling_link(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp).resolve()
            for folder in (catalog.ROOMS, catalog.VIEWS, catalog.STAGE, catalog.BINDINGS.parent):
                (root / folder).mkdir(parents=True)
            for path in (catalog.STAGE / "geometry.gd", catalog.HOST / "run.gd",
                         catalog.VIEWS / "geometry.gd", catalog.VIEWS / "scenery.gd"):
                (root / path).touch()
            (root / catalog.STAGE / "host.gd").write_text('const ENTRIES := {"P06":"d005"}')
            (root / catalog.VIEWS / "setup.gd").write_text('const DETAILS := {}\nstatic var ART := {}')
            (root / catalog.BINDINGS).write_text('{"rooms":{}}')
            sample = dict(id="P05", entrance={"a": [1, 2]}, sides=[], wells=[], view="plain", links={})
            with patch.object(catalog, "ROOT", root):
                for reason, data in (("duplicate", dict(id="P06")), ("unknown view", dict(view="typo")),
                                     ("invalid link", dict(links={"edge": ["P06", "a"]})),
                                     ("invalid world binding", {})):
                    room = {**sample, **data}
                    path = root / catalog.ROOMS / (room["id"] + ".json")
                    path.write_text(json.dumps(room))
                    with self.assertRaisesRegex(ValueError, reason):
                        catalog.documents()
                    path.unlink()

    def test_only_sentry_wall_contact_can_request_an_exact_retry(self):
        rows = [{"enemies": [{}] * 4 + [{"uid": "east_fan"}]}]
        for key, field, diff, retry in [("P05", "enemies[4].x", .007, True),
                                        ("P05", "enemies[4].x", .011, False),
                                        ("P05", "enemies[4].hp", .001, False),
                                        ("P05", "x", .001, False), ("P19", "enemies[4].x", .001, False)]:
            report = {"fields": {field: {"max_abs": diff}}}
            self.assertEqual(catalog.confirmable(key, rows, report), retry)

    def test_art_requires_a_local_preload_and_a_play_document(self):
        with tempfile.TemporaryDirectory() as tmp, patch.object(catalog, "ROOT", Path(tmp).resolve()):
            setup = catalog.ROOT / catalog.VIEWS / "setup.gd"
            setup.parent.mkdir(parents=True)
            (setup.parent / "probe.gd").touch()
            for value, error in [('{"P05":"probe.gd"}', "preload"), ('{"P05":preload("absent.gd")}', "missing"),
                                 ('{"P05":preload("probe.gd"),"P05":preload("probe.gd")}', "duplicate")]:
                setup.write_text("static var ART := " + value)
                with self.assertRaisesRegex(ValueError, error):
                    catalog.constant(catalog.VIEWS / "setup.gd", "ART")
        runtime = catalog.constant
        with patch.object(catalog, "constant", side_effect=lambda path, key:
                          {"P06": "probe.gd"} if key == "ART" else runtime(path, key)):
            with self.assertRaisesRegex(ValueError, "local play document"):
                catalog.documents()
