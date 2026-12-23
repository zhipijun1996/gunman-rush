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
        self.assertEqual(sorted(index), ["P01", "P02", "P03", "P04", "P05", "P06", "P07", "P19"])
        self.assertEqual(index["P07"], dict(source="production/rooms/world/P07.json", entry="d006",
                                             view="formal", alternate="geometry"))
        self.assertEqual(index["P04"], dict(source="production/rooms/play/P04.json", entry="right",
                                             view="causeway", alternate="geometry"))
        self.assertEqual(index["P05"]["entry"], "right")
        self.assertEqual(index["P05"]["view"], "plain")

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
