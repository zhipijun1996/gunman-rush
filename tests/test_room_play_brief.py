"""Incremental handoff regressions against the actual room documents and receipts."""
from copy import deepcopy
import json
from pathlib import Path
import unittest

from tools.room_play import brief, replay


class BriefTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.rooms = brief.documents()
        cls.cases = replay.references()

    def plan(self, role, *changed, **opts):
        return brief.packet(role, changed, self.rooms, self.cases, **opts)

    def test_west_view_keeps_all_room_cases_and_continuous_replay(self):
        view = brief.VIEWS / "waterside.gd"
        plan = self.plan("engineer", view)
        self.assertEqual(plan["rooms"], ["P02"])
        self.assertIn("library/interruptible_sentry.gd", plan["reuse"]["P02"])
        self.assertEqual(set(plan["read"][2:]), {str(view), str(brief.ROOMS / "P02.json"),
                                                str(brief.LIB / "bell.gd"), str(brief.LIB / "bell_art.gd"),
                                                str(brief.LIB / "bell_plumage.gd"),
                                                str(brief.DAWN / "room.gd")})
        selected = replay.select(self.cases, plan["replay"].split("-q ")[1].split())
        expected = {name for name, c in self.cases.items() if c.args[0] == "P02"}
        self.assertEqual(set(selected), expected | {"chain"})
        self.assertTrue({"hide", "open", "reopen", "edgeclear", "two.return"} <= set(selected))
        self.assertFalse(plan["missing_replay"])
        counts = brief.measure(plan)
        packet = json.dumps(plan, ensure_ascii=False) + "\n"
        body = packet + "".join((brief.ROOT / f).read_text() for f in plan["read"])
        self.assertEqual(counts["selected"]["chars"], len(body))
        self.assertEqual(counts["selected"]["utf8_bytes"], len(body.encode()))
        self.assertLess(counts["selected"]["chars"], counts["full"]["chars"])

    def test_canal_grain_uses_the_guide_layer_without_other_dawn_rooms(self):
        paint = brief.DAWN / "canal_grain.gd"
        plan = self.plan("engineer", paint)
        self.assertEqual(plan["rooms"], ["P02"])
        self.assertIn(str(brief.WATERSIDE), plan["read"])
        self.assertIn("views/dawn/canal_grain.gd", plan["reuse"]["P02"])
        self.assertIn("views/causeway_dawn/strokes.gd", plan["reuse"]["P02"])

    def test_terrace_brushes_follow_their_live_layers_and_keep_the_opening_replay(self):
        reeds = brief.DAWN / "terrace_reeds.gd"
        plumage = brief.LIB / "finch_dawn.gd"
        layers = {reeds, plumage, brief.VIEWS / "plumes.gd", brief.LIB / "finch.gd"}
        for path in layers:
            plan = self.plan("engineer", path)
            self.assertEqual(plan["rooms"], ["P03"])
            self.assertTrue(set(map(str, layers)) <= set(plan["read"]))
            self.assertIn("res://tests/room_play_p03_views.gd", [cmd[-1] for cmd in plan["checks"]])
            self.assertIn("three.return", plan["replay"])
        rooms = deepcopy(self.rooms)
        rooms["P01"]["enemies"] = rooms["P03"].pop("enemies")
        self.assertEqual(brief.packet("enemy", [plumage], rooms, self.cases)["rooms"], ["P01"])
        self.assertEqual(brief.packet("engineer", [reeds], rooms, self.cases)["rooms"], ["P03"])
        self.assertEqual(brief.packet("engineer", [reeds], self.rooms, {})["missing_replay"], ["P03"])

    def test_role_and_expansion(self):
        sentry = brief.LIB / "interruptible_sentry.gd"
        extra = brief.HOST / "session.gd"
        enemy = self.plan("enemy", sentry)
        self.assertIn(str(brief.LIB / "encounters.gd"), enemy["read"])
        self.assertNotIn(str(brief.LIB / "fixed_dive.gd"), enemy["read"])
        integration = self.plan("integration", sentry, extra=[extra])
        self.assertIn(str(extra), integration["read"])
        self.assertNotIn(str(brief.LIB / "encounters.gd"), integration["read"])
        self.assertEqual(integration["rooms"], enemy["rooms"])
        self.assertNotEqual(integration["sha256"], enemy["sha256"])
        self.assertEqual(self.plan("integration", sentry, expand=True)["rooms"], sorted(self.rooms))
        for role in ("ideation", "blind", "director"):
            self.assertRaises(ValueError, self.plan, role, sentry)
        self.assertRaises(ValueError, self.plan, "engineer", Path("production/../AGENTS.md"))

    def test_waking_loft_uses_only_the_opening_lesson(self):
        plan = self.plan("engineer", brief.DAWN / "porch.gd")
        self.assertEqual(plan["rooms"], ["P01"])
        self.assertIn("library/straw_screen.gd", plan["reuse"]["P01"])
        self.assertNotIn("views/dawn/canal.gd", plan["reuse"]["P01"])
        self.assertTrue(plan["replay"].endswith(" one chain"))
        self.assertIn("res://tests/room_play_world_parts.gd", [cmd[-1] for cmd in plan["checks"]])

    def test_forest_gate_art_uses_only_the_opening_shortcut(self):
        plan = self.plan("engineer", brief.DAWN / "western_jamb.gd")
        self.assertEqual(plan["rooms"], ["P01"])
        self.assertIn("library/forest_shortcut.gd", plan["reuse"]["P01"])
        self.assertIn("res://tests/room_play_host.gd", [cmd[-1] for cmd in plan["checks"]])

    def test_changes_union_and_shared_code(self):
        plan = self.plan("engineer", brief.LIB / "straw_screen.gd", brief.LIB / "finch.gd")
        self.assertEqual(plan["rooms"], ["P01", "P03"])
        self.assertIn(str(brief.LIB / "devices.gd"), plan["read"])
        shared = self.plan("system_review", brief.LIB / "setup.gd")
        self.assertEqual(shared["rooms"], sorted(self.rooms))
        self.assertEqual(shared["shared_or_unknown"], [str(brief.LIB / "setup.gd")])
        self.assertTrue(shared["replay"].endswith(" all"))
        self.assertIn(str(brief.STAGE / "session.gd"), shared["read"])
        self.assertIn(str(brief.STAGE / "source.gd"), shared["read"])
        self.assertIn(str(brief.HOST / "world_parts.gd"), shared["read"])

    def test_bell_moves_independently_of_canal_which_keeps_its_guide(self):
        rooms = deepcopy(self.rooms)
        rooms["P03"]["enemies"] = rooms["P02"].pop("enemies")
        art = brief.LIB / "bell_art.gd"
        plan = brief.packet("enemy", [art], rooms, self.cases)
        self.assertEqual(plan["rooms"], ["P02", "P03"])
        self.assertIn(str(brief.VIEWS / "waterside.gd"), plan["read"])
        self.assertIn(str(brief.LIB / "bell.gd"), plan["read"])
        self.assertNotIn("views/waterside.gd", plan["reuse"]["P03"])
        self.assertNotIn("views/dawn/canal_grain.gd", plan["reuse"]["P03"])
        plume = brief.packet("engineer", [brief.LIB / "bell_plumage.gd"], rooms, self.cases)
        self.assertEqual(plume["rooms"], ["P02", "P03"])
        view = brief.packet("engineer", [brief.VIEWS / "waterside.gd"], rooms, self.cases)
        self.assertEqual(view["rooms"], ["P02"])

    def test_another_consumer_is_found_even_without_receipts(self):
        rooms = deepcopy(self.rooms)
        rooms["P01"]["enemies"] = rooms["P03"]["enemies"]
        cases = {k: c for k, c in self.cases.items() if k != "one"}
        plan = brief.packet("enemy", [brief.LIB / "fixed_dive.gd"], rooms, cases)
        self.assertEqual(plan["rooms"], ["P01", "P03"])
        self.assertEqual(plan["missing_replay"], ["P01"])

    def test_shared_plans_cover_all_registered_sources(self):
        plan = self.plan("system_review", brief.HOST / "run.gd")
        self.assertEqual(plan["rooms"], [f"P{i:02}" for i in range(1, 23)])
        self.assertFalse(plan["missing_replay"])
        self.assertEqual(len(replay.select(self.cases, plan["replay"].split("-q ")[1].split())), 77)
        self.assertIn("production/rooms/world/P06.json", plan["read"])
        self.assertNotIn("production/rooms/world/P05.json", plan["read"])
        self.assertIn("production/rooms/ordinary_room_session.gd", plan["read"])
        self.assertTrue(all((brief.ROOT / arg[1]).is_file() for arg in plan["checks"] if arg[0] == "python3"))
        for arg in plan["checks"]:
            if arg[0] == "godot":
                self.assertTrue((brief.ROOT / "production" / arg[-1].removeprefix("res://")).is_file())
        self.assertEqual(len({tuple(cmd) for cmd in plan["checks"]}), len(plan["checks"]))

    def test_town_registration_keeps_shared_host_shared(self):
        for file in [brief.STAGE / "p08.gd", brief.VIEWS / "p08.gd",
                     brief.VIEWS / "town/finished/room.gd", brief.WORLD / "P08.json"]:
            plan = self.plan("integration", file)
            self.assertEqual(plan["rooms"], ["P08"])
            self.assertIn(str(brief.STAGE / "p08.gd"), plan["read"])
            self.assertIn("res://tests/room_play_p08_seams.gd", [cmd[-1] for cmd in plan["checks"]])
        self.assertEqual(self.plan("integration", brief.STAGE / "host.gd")["rooms"], sorted(self.rooms))

    def test_reward_stage_and_view_share_the_world_source_and_check_both_ends(self):
        views = brief.catalog.treasure_art()
        selector = brief.catalog.TREASURE_VIEW
        self.assertEqual(self.plan("integration", selector)["rooms"], ["P16", "P17", "P20"])
        for key, approach in (("P16", "P02"), ("P17", "P04"), ("P20", "P19")):
            script = key.lower() + ".gd"
            sources = (brief.WORLD / (key + ".json"), brief.STAGE / script, brief.VIEWS / script)
            if key in views:
                sources += (brief.VIEWS / views[key],)
            test = "res://tests/room_play_" + script
            for file in sources:
                plan = self.plan("integration", file)
                self.assertEqual(plan["rooms"], [key])
                self.assertTrue(set(map(str, sources)) <= set(plan["read"]))
                self.assertIn(str(selector), plan["read"])
                self.assertIn("res://tests/room_play_treasure_views.gd", [cmd[-1] for cmd in plan["checks"]])
                self.assertFalse(plan["missing_replay"])
                self.assertIn(test, [cmd[-1] for cmd in plan["checks"]])
            neighbour = self.plan("integration", brief.ROOMS / (approach + ".json"))
            self.assertIn(test, [cmd[-1] for cmd in neighbour["checks"]])

    def test_town_boss_skill_and_wicket_routes_are_coupled(self):
        for key in ("P08", "P21", "P18", "P09"):
            files = [brief.WORLD / (key+".json"), brief.STAGE / (key.lower()+".gd"),
                     brief.VIEWS / (key.lower()+".gd")]
            for file in files:
                plan = self.plan("integration", file)
                self.assertEqual(plan["rooms"], [key])
                self.assertTrue(set(map(str, files)) <= set(plan["read"]))
                for name in ("room_play_p18", "room_play_p18_views", "room_play_p21", "room_play_p08_seams",
                             "room_play_p09", "room_play_p09_views", "room_play_p09_seams", "world_shortcuts"):
                    self.assertEqual([cmd[-1] for cmd in plan["checks"]].count(f"res://tests/{name}.gd"), 1)

    def test_approach_tracks_both_observers_and_the_original_study(self):
        files = {brief.VIEWS / name for name in ("p09.gd", "p09_land.gd", "p09_sound.gd", "p09_view.gd")}
        for folder in ("quay_dawn", "spindle_dawn"):
            files.add(brief.VIEWS / folder / "room.gd")
            files.update(p.relative_to(brief.ROOT) for p in (brief.ROOT / brief.VIEWS / folder).rglob("*")
                         if p.suffix in {".gd", ".gdshader"})
        for path in files:
            plan = self.plan("engineer", path)
            self.assertEqual(plan["rooms"], ["P09"], path)
            self.assertTrue(set(map(str, files)) <= set(plan["read"]), path)
            self.assertIn(str(brief.catalog.WORLD_VIEW), plan["read"])
            self.assertNotIn(str(brief.VIEWS / "hollow_dawn/room.gd"), plan["read"])
            checks = [cmd[-1] for cmd in plan["checks"]]
            for name in ("room_play_p09_views", "room_play_p09_seams", "room_play_p08_seams", "room_play_p18"):
                self.assertEqual(checks.count(f"res://tests/{name}.gd"), 1)

    def test_yard_encounter_and_scenery_share_the_visit(self):
        files = {brief.VIEWS / name for name in ("p21.gd", "p21_sky.gd", "p21_view.gd", "p21_heal.gdshader")}
        for folder in ("belfry_dawn", "patrol_dawn"):
            files.update(p.relative_to(brief.ROOT) for p in (brief.ROOT / brief.VIEWS / folder).rglob("*.gd"))
        for path in files:
            plan = self.plan("engineer", path)
            shared = path == brief.VIEWS / "patrol_dawn/enamel.gd"
            self.assertEqual(plan["rooms"], ["P18", "P21"] if shared else ["P21"], path)
            self.assertTrue(set(map(str, files)) <= set(plan["read"]), path)
            self.assertIn(str(brief.catalog.WORLD_VIEW), plan["read"])
            checks = [cmd[-1] for cmd in plan["checks"]]
            for name in ("room_play_p21", "room_play_p21_views", "room_play_p18", "room_play_p08_seams"):
                self.assertEqual(checks.count(f"res://tests/{name}.gd"), 1)

    def test_return_stages_include_views_and_real_entry_tests(self):
        for key in sorted(brief.catalog.RETURN_ROOMS):
            script = key.lower() + ".gd"
            sources = (brief.WORLD / (key + ".json"), brief.STAGE / script, brief.VIEWS / script)
            for path in sources:
                plan = self.plan("integration", path)
                self.assertEqual(plan["rooms"], [key])
                self.assertTrue(set(map(str, sources)) <= set(plan["read"]))
                self.assertFalse(plan["missing_replay"])
                checks = [cmd[-1] for cmd in plan["checks"]]
                self.assertEqual(checks.count("res://tests/room_play_" + script), 1)

    def test_fork_keeps_both_banks_rigging_and_live_basket_study(self):
        files = {brief.WORLD / "P13.json", brief.STAGE / "p13.gd", brief.VIEWS / "p13.gd"}
        files.update(p.relative_to(brief.ROOT) for p in (brief.ROOT / brief.VIEWS).glob("p13_*.gd"))
        for folder in ("loam_dawn", "reeve_dawn"):
            files.add(brief.VIEWS / folder / "room.gd")
            files.update(p.relative_to(brief.ROOT) for p in (brief.ROOT / brief.VIEWS / folder).rglob("*")
                         if p.suffix in {".gd", ".gdshader"})
        shared = {brief.catalog.WORLD_VIEW, brief.VIEWS / "p14_ink.gd"}
        for path in files:
            plan = self.plan("engineer", path)
            self.assertEqual(plan["rooms"], ["P13"], path)
            self.assertTrue(set(map(str, files | shared)) <= set(plan["read"]), path)
            checks = [cmd[-1] for cmd in plan["checks"]]
            for suite in ("room_play_p13", "room_play_p13_views", "room_play_world_parts",
                          "room_play_p14", "room_play_p15"):
                self.assertEqual(checks.count(f"res://tests/{suite}.gd"), 1)

    def test_freight_art_tracks_both_rotors_and_the_return_study(self):
        files = {brief.WORLD / "P14.json", brief.STAGE / "p14.gd", brief.VIEWS / "p14.gd"}
        files.update(p.relative_to(brief.ROOT) for p in (brief.ROOT / brief.VIEWS).glob("p14_*.gd"))
        brush = brief.VIEWS / "p14_ink.gd"
        for folder in ("glean_dawn", "rotor_dawn"):
            layers = {p.relative_to(brief.ROOT) for p in (brief.ROOT / brief.VIEWS / folder).rglob("*")
                      if p.suffix in {".gd", ".gdshader"}}
            self.assertTrue(layers, folder)
            files.update(layers)
        for path in files:
            plan = self.plan("engineer", path)
            self.assertEqual(plan["rooms"], ["P13", "P14", "P15"] if path == brush else ["P14"], path)
            self.assertTrue(set(map(str, files | {brief.catalog.WORLD_VIEW})) <= set(plan["read"]), path)
            checks = [cmd[-1] for cmd in plan["checks"]]
            for suite in ("room_play_p14", "room_play_p14_views", "room_play_p13"):
                self.assertEqual(checks.count(f"res://tests/{suite}.gd"), 1)

    def test_canopy_art_includes_the_gills_and_original_study(self):
        files = {brief.WORLD / "P15.json", brief.STAGE / "p15.gd", brief.VIEWS / "p15.gd",
                 brief.VIEWS / "spore_dawn/room.gd", brief.VIEWS / "gill_dawn/canopy.gd"}
        files.update(p.relative_to(brief.ROOT) for p in (brief.ROOT / brief.VIEWS).glob("p15_*.gd"))
        for folder in ("spore_dawn", "gill_dawn"):
            files.update(p.relative_to(brief.ROOT) for p in (brief.ROOT / brief.VIEWS / folder).rglob("*")
                         if p.suffix in {".gd", ".gdshader"})
        shared = {brief.catalog.WORLD_VIEW, brief.VIEWS / "p14_ink.gd"}
        for path in files:
            plan = self.plan("engineer", path)
            self.assertEqual(plan["rooms"], ["P15"], path)
            self.assertTrue(set(map(str, files | shared)) <= set(plan["read"]), path)
            checks = [cmd[-1] for cmd in plan["checks"]]
            for suite in ("room_play_p15", "room_play_p15_views", "room_play_p13", "room_play_p13_views"):
                self.assertEqual(checks.count(f"res://tests/{suite}.gd"), 1)

    def test_return_passages_check_both_sides(self):
        for key in ("P03", "P13", "P14", "P15"):
            plan = self.plan("integration", brief.catalog.source(self.rooms[key]))
            tests = [cmd[-1] for cmd in plan["checks"]]
            self.assertEqual(tests.count("res://tests/room_play_p13.gd"), 1)
            self.assertEqual(tests.count("res://tests/room_play_p13_views.gd"), 1)
            if key == "P13":
                self.assertIn("res://tests/room_play_world_parts.gd", tests)
                self.assertIn("res://tests/room_play_p14.gd", tests)
                self.assertIn("res://tests/room_play_p14_views.gd", tests)
                self.assertIn("res://tests/room_play_p15.gd", tests)
                self.assertIn("res://tests/room_play_p15_views.gd", tests)

    def test_shaft_routes_include_neighbour_checks_in_both_directions(self):
        files = {brief.WORLD / "P10.json", brief.STAGE / "p10.gd",
                 brief.STAGE / "p10_view.gd", brief.STAGE / "p10_camera.gd",
                 brief.VIEWS / "weigh_dawn/room.gd", brief.VIEWS / "weigh_rig/rig.gd"}
        shared = {brief.catalog.WORLD_VIEW, brief.VIEWS / "causeway_dawn/strokes.gd",
                  brief.DAWN / "air.gd", brief.DAWN / "shore.gd", brief.DAWN / "vista.gd", *brief.DAWN_SHARED}
        for folder in ("weigh_dawn", "weigh_rig"):
            files.update(path.relative_to(brief.ROOT) for path in (brief.ROOT / brief.VIEWS / folder).rglob("*.gd"))
        for file in sorted(files):
            plan = self.plan("integration", file)
            shared_crown = file in (brief.STAGE / "p10.gd", brief.VIEWS / "weigh_dawn/vane.gd")
            self.assertEqual(plan["rooms"], ["P10", "P22"] if shared_crown else ["P10"])
            self.assertTrue(set(map(str, files | shared)) <= set(plan["read"]))
            self.assertNotIn(str(brief.VIEWS / "causeway_dawn/blades.gd"), plan["read"])
            self.assertNotIn(str(brief.STAGE / "geometry.gd"), plan["reuse"]["P10"])
            for suite in ("room_play_p10", "room_play_p10_views", "room_play_p11", "plains_p06", "room_play_p22"):
                self.assertEqual([cmd[-1] for cmd in plan["checks"]].count(f"res://tests/{suite}.gd"), 1)
        for neighbour in ("P06", "P11", "P22"):
            plan = self.plan("integration", brief.WORLD / f"{neighbour}.json")
            self.assertIn("res://tests/room_play_p10.gd", [cmd[-1] for cmd in plan["checks"]])

    def test_ordinary_court_uses_bound_document_and_pressure_boss(self):
        files = [brief.WORLD / "P22.json", brief.WINDKEEPER / "windkeeper_pressure_encounter.gd",
                 brief.WINDKEEPER / "windcourt_floor.gd", Path("production/scenes/bosses/windkeeper_pressure.tscn"),
                 Path("production/resources/bosses/windkeeper_storm.tres"), brief.VIEWS / "p22.gd",
                 brief.VIEWS / "crest_dawn/room.gd", brief.VIEWS / "keeper_dawn/room.gd",
                 brief.VIEWS / "keeper_dawn/dawn.gdshader"]
        # Any new court layer must be reachable through the two entry points.
        files.extend(path.relative_to(brief.ROOT)
                     for folder in ("crest_dawn", "keeper_dawn")
                     for path in (brief.ROOT / brief.VIEWS / folder).rglob("*")
                     if path.suffix in {".gd", ".gdshader"} and path.relative_to(brief.ROOT) not in files)
        for file in files:
            plan = self.plan("integration", file)
            self.assertEqual(plan["rooms"], ["P22"])
            self.assertTrue(set(map(str, files)) <= set(plan["read"]))
            self.assertIn(str(brief.WORLD / "world_game_host.gd"), plan["read"])
            self.assertIn(str(brief.catalog.WORLD_VIEW), plan["read"])
            self.assertNotIn(str(brief.VIEWS / "nest_dawn/room.gd"), plan["read"])
            self.assertNotIn(str(brief.VIEWS / "weigh_dawn/room.gd"), plan["read"])
            self.assertIn(str(brief.STAGE / "p10.gd"), plan["read"])
            self.assertIn("production/rooms/ordinary_room_session.gd", plan["read"])
            self.assertFalse(plan["missing_replay"])
            checks = [cmd[-1] for cmd in plan["checks"]]
            for name in ("room_play_p10", "room_play_p22", "room_play_p22_views", "plains_p10", "plains_windkeeper",
                         "plains_windkeeper_retry", "world_encounters"):
                self.assertEqual(checks.count(f"res://tests/{name}.gd"), 1)
        for shared in (brief.WORLD / "world_game_host.gd", brief.WINDKEEPER / "windkeeper_encounter.gd"):
            self.assertEqual(self.plan("integration", shared)["rooms"], sorted(self.rooms))

    def test_p11_trial_checks_hopper_coin_and_live_tower_seam(self):
        inputs = [brief.WORLD / "P11.json", brief.STAGE / "p11.gd",
                  brief.STAGE / "p11_hopper.gd", brief.STAGE / "p11_coin.gd",
                  brief.STAGE / "p11_land.gd", brief.catalog.WORLD_VIEW,
                  brief.VIEWS / "nest_dawn/room.gd"]
        for file in inputs:
            plan = self.plan("integration", file)
            shared = file.name == "p11_hopper.gd"
            expected = ["P11", "P18"] if shared else ["P11"]
            if file == brief.catalog.WORLD_VIEW:
                expected = ["P09", "P10", "P11", "P13", "P14", "P15", "P18", "P21", "P22"]
            self.assertEqual(plan["rooms"], expected)
            self.assertNotIn(str(brief.STAGE / "geometry.gd"), plan["reuse"]["P11"])
            if shared:
                self.assertIn("res://tests/room_play_p18.gd", [cmd[-1] for cmd in plan["checks"]])
            self.assertTrue(set(map(str, inputs)) <= set(plan["read"]))
            self.assertFalse(plan["missing_replay"])
            checks = [cmd[-1] for cmd in plan["checks"]]
            for name in ("room_play_p11", "room_play_p11_views", "room_play_p11_hopper",
                         "room_play_p11_coin", "room_play_p10", "room_play_p12"):
                self.assertEqual(checks.count(f"res://tests/{name}.gd"), 1)

    def test_nest_layers_and_opt_in_hopper_skin(self):
        for folder in ("nest_dawn", "dawn_hopper"):
            layers = set((brief.ROOT / brief.VIEWS / folder).rglob("*.gd"))
            self.assertTrue(layers)
            files = {path.relative_to(brief.ROOT) for path in layers}
            for path in files:
                plan = self.plan("integration", path)
                self.assertEqual(plan["rooms"], ["P11", "P18"] if folder == "dawn_hopper" else ["P11"])
                self.assertTrue(set(map(str, files)) <= set(plan["read"]))

    def test_workshop_registers_study_and_both_dawn_layers(self):
        files = {brief.VIEWS / name for name in ("p18.gd", "p18_reeds.gd", "p18_valley.gd", "p18_view.gd")}
        for folder in ("hollow_dawn", "diapason_dawn"):
            files.update(p.relative_to(brief.ROOT) for p in (brief.ROOT / brief.VIEWS / folder).rglob("*")
                         if p.suffix in {".gd", ".gdshader"})
        for path in files:
            plan = self.plan("engineer", path)
            self.assertEqual(plan["rooms"], ["P18"], path)
            self.assertTrue(set(map(str, files)) <= set(plan["read"]), path)
            self.assertIn(str(brief.catalog.WORLD_VIEW), plan["read"])
            self.assertIn(str(brief.STAGE / "p11_hopper.gd"), plan["read"])
            self.assertIn(str(brief.VIEWS / "dawn_hopper/hopper.gd"), plan["read"])
            self.assertIn(str(brief.VIEWS / "patrol_dawn/enamel.gd"), plan["read"])
            self.assertNotIn(str(brief.VIEWS / "nest_dawn/room.gd"), plan["read"])
            checks = [cmd[-1] for cmd in plan["checks"]]
            for name in ("room_play_p18", "room_play_p18_views", "room_play_p21", "room_play_p09_seams"):
                self.assertEqual(checks.count(f"res://tests/{name}.gd"), 1)

    def test_tower_checks_apply_to_stage_and_silhouette(self):
        receiver = brief.WORLD / "receivers/Z01.json"
        for file in (brief.VIEWS / "p12.gd", brief.VIEWS / "p12_warning.gd",
                     brief.ROOMS / "P12.json", brief.STAGE / "p12_camera.gd", receiver,
                     *(brief.CLOCKHEART / name for name in
                       ("room.gd", "wind.gd", "sky.gd", "tower.gd", "ground.gd"))):
            plan = self.plan("integration", file)
            self.assertEqual(plan["rooms"], ["P12"])
            self.assertIn(str(receiver), plan["read"])
            self.assertFalse(plan["missing_replay"])
            self.assertIn("res://tests/room_play_p12.gd", [cmd[-1] for cmd in plan["checks"]])

    def test_reward_view_is_shared_by_compact_rooms(self):
        plan = self.plan("integration", brief.VIEWS / "rewards.gd")
        self.assertEqual(plan["rooms"], ["P01", "P02", "P03", "P04", "P05", "P12", "P19"])
        checks = [cmd[-1] for cmd in plan["checks"]]
        self.assertIn("res://tests/room_play_world_parts.gd", checks)
        self.assertIn("res://tests/room_play_p04.gd", checks)

    def test_causeway_and_all_approaches(self):
        folder = brief.ROOT / brief.VIEWS / "causeway_dawn"
        # Canal grain and the freight gate share the stroke batcher. The nest also borrows the blades.
        shared = {"causeway_dawn/strokes.gd": ["P02", "P04", "P09", "P10", "P11", "P13", "P14", "P15", "P18", "P21", "P22"],
                  "causeway_dawn/blades.gd": ["P04", "P11"]}
        layers = {"causeway.gd", "causeway_veil.gd", "causeway_dawn/room.gd", *shared}
        layers.update("causeway_dawn/" + path.name for path in folder.glob("*.gd"))
        for name in sorted(layers):
            plan = self.plan("integration", brief.VIEWS / name)
            self.assertEqual(plan["rooms"], shared.get(name, ["P04"]), name)
            self.assertTrue({"views/" + layer for layer in layers} <= set(plan["reuse"]["P04"]))
            self.assertIn("res://tests/room_play_p17.gd", [cmd[-1] for cmd in plan["checks"]])
        for key in ("P03", "P04", "P05", "P17"):
            plan = self.plan("integration", brief.catalog.source(self.rooms[key]))
            self.assertFalse(plan["missing_replay"])
            checks = [cmd[-1] for cmd in plan["checks"]]
            self.assertIn("res://tests/room_play_p04_seams.gd", checks)
            if key == "P04":
                self.assertIn("res://tests/room_play_p04.gd", checks)
                self.assertIn("library/devices.gd", plan["reuse"][key])
                self.assertIsNone(plan["replay"])

    def test_eddy_only_replaces_p05_vertical_wind(self):
        rooms = deepcopy(self.rooms)
        rooms["P01"]["devices"] = deepcopy(rooms["P05"]["devices"])
        brush = brief.DAWN / "eddy.gd"
        plan = brief.packet("engineer", [brush], rooms, self.cases)
        self.assertEqual(plan["rooms"], ["P05"])
        self.assertIn(str(brief.VIEWS / "updraft.gd"), plan["read"])
        self.assertIn("res://tests/room_play_p05_views.gd", [cmd[-1] for cmd in plan["checks"]])
        for device in rooms["P05"]["devices"]:
            device["params"]["wind_direction"] = [1, 0]
        self.assertEqual(brief.packet("engineer", [brush], rooms, self.cases)["shared_or_unknown"], [str(brush)])

    def test_branches_and_vertical_seam(self):
        for path, key in [(brief.VIEWS / "updraft.gd", "P05"), (brief.DAWN / "cistern_latch.gd", "P19"),
                          (brief.LIB / "patrol_dive.gd", "P19"), (brief.LIB / "latch_step.gd", "P19")]:
            plan = self.plan("integration", path, out="path with spaces")
            self.assertEqual(plan["rooms"], [key])
            self.assertFalse(plan["missing_replay"])
            self.assertIsNone(plan["replay"])
            self.assertIn(["python3", "tools/room_play/branch_replay.py", "path with spaces"], plan["checks"])
            self.assertIn("res://tests/room_play_branches.gd", [cmd[-1] for cmd in plan["checks"]])
        west = self.plan("engineer", brief.WATERSIDE)
        self.assertIn("res://tests/room_play_branches.gd", [cmd[-1] for cmd in west["checks"]])

    def test_original_assemblies_do_not_use_play_documents(self):
        for path, key, test in [(brief.PLAINS / "p06/visual/view.gd", "P06", "plains_p06_coins"),
                                (brief.PLAINS / "p07/beasts/field.gdshader", "P07", "plains_p07_retry")]:
            plan = self.plan("enemy", path)
            self.assertEqual(plan["rooms"], [key])
            self.assertIn(str(brief.WORLD / (key + ".json")), plan["read"])
            self.assertNotIn(str(brief.LIB / "encounters.gd"), plan["read"])
            expected = {"room_play_stage", "room_play_world", "plains_"+key.lower(), test}
            if key == "P06":
                expected.update({"room_play_world_seams", "room_play_p10", "room_play_p10_views"})
            self.assertEqual({cmd[-1] for cmd in plan["checks"] if cmd[0] == "godot"},
                             {f"res://tests/{name}.gd" for name in expected})
            self.assertFalse(plan["missing_replay"])
            self.assertIsNone(plan["replay"])

    def test_shared_plains_art_follows_both_users_and_source(self):
        finished = brief.catalog.treasure_art() | brief.catalog.world_art()
        for name in ("paint", "vista", "light", "wind"):
            with self.subTest(name=name):
                view = brief.PLAINS / "p06/visual" / (name + ".gd")
                extra = {key for key, script in finished.items()
                         if view in brief.view_layers(brief.VIEWS / script)}
                self.assertIn("P16", extra)
                self.assertEqual(self.plan("integration", view)["rooms"],
                                 sorted({"P01", "P02", "P03", "P04", "P05", "P06", "P08", "P12", "P19"} | extra))

    def test_dawn_and_world_regressions_follow_consumers(self):
        dawn = self.plan("integration", brief.DAWN / "room.gd")
        self.assertEqual(dawn["rooms"], ["P01", "P02", "P03", "P05", "P19"])
        self.assertIn("res://tests/room_play_dawn_reveal.gd", [cmd[-1] for cmd in dawn["checks"]])
        plan = self.plan("integration", brief.DAWN / "windworks.gd")
        self.assertEqual(plan["rooms"], ["P05"])
        for test in ("room_play_world_parts", "room_play_world", "room_play_world_seams"):
            self.assertIn(f"res://tests/{test}.gd", [cmd[-1] for cmd in plan["checks"]])
        shore = brief.DAWN / "shore.gd"
        finished = brief.catalog.treasure_art() | brief.catalog.world_art()
        extra = {key for key, script in finished.items()
                 if shore in brief.view_layers(brief.VIEWS / script)}
        self.assertIn("P16", extra)
        self.assertEqual(self.plan("engineer", shore)["rooms"],
                         sorted({"P01", "P02", "P03", "P04", "P05", "P12", "P19"} | extra))
        self.assertEqual(self.plan("engineer", brief.LIB / "world_opening.gd")["rooms"], ["P01"])

    def test_optional_slots_follow_reuse_and_unknowns_expand(self):
        rooms = deepcopy(self.rooms)
        rooms["P01"]["devices"] = rooms["P05"]["devices"]
        rooms["P01"]["latch"] = rooms["P19"]["latch"]
        for path, ids in [(brief.LIB / "latch_step.gd", ["P01", "P19"]),
                          (brief.DAWN / "cistern_latch.gd", ["P19"]),
                          (brief.VIEWS / "updraft.gd", ["P01", "P05"])]:
            plan = brief.packet("engineer", [path], rooms, self.cases)
            self.assertEqual(plan["rooms"], ids)
        for device in rooms["P05"]["devices"]:
            device["params"]["wind_direction"] = [1, 0]
        plan = brief.packet("engineer", [brief.VIEWS / "updraft.gd"], rooms, self.cases)
        self.assertEqual(plan["rooms"], sorted(rooms))
        self.assertTrue(plan["shared_or_unknown"])

    def test_run_uses_argument_vectors_and_rejects_missing_or_failed_checks(self):
        from unittest.mock import patch
        from subprocess import CompletedProcess
        from contextlib import redirect_stdout
        from io import StringIO

        plan = self.plan("engineer", brief.LIB / "latch_step.gd", out="new empty folder")
        with patch.object(brief.subprocess, "run") as call, redirect_stdout(StringIO()):
            with self.assertRaises(ValueError):
                brief.run(dict(plan, missing_replay=["unknown"]))
            call.assert_not_called()
            call.return_value = CompletedProcess([], 0, stdout="ok")
            brief.run(plan)
            self.assertEqual([args.args[0] for args in call.call_args_list], plan["checks"])
            call.return_value = CompletedProcess([], 0, stdout="SCRIPT ERROR: test")
            with self.assertRaises(RuntimeError):
                brief.run(plan)

    def test_shared_art_follows_registered_room_ids_not_view(self):
        from tempfile import TemporaryDirectory
        from unittest.mock import patch

        with TemporaryDirectory() as tmp:
            root = Path(tmp).resolve()
            (root / brief.VIEWS).mkdir(parents=True)
            (root / brief.STAGE).mkdir()
            (root / brief.ROOMS).mkdir(parents=True)
            (root / brief.STAGE / "host.gd").write_text("const ENTRIES := {}")
            art = brief.VIEWS / "probe.gd"
            (root / art).touch()
            (root / brief.VIEWS / "setup.gd").write_text(
                'const DETAILS := {}\nstatic var ART := {\n"P01":preload("probe.gd"),\n"P05":preload("probe.gd"),\n}')
            rooms = {key: self.rooms[key] for key in ("P01", "P05", "P19")}
            for key, room in rooms.items():
                (root / brief.ROOMS / (key + ".json")).write_text(json.dumps(room))
            with patch.object(brief, "ROOT", root), patch.object(brief.catalog, "ROOT", root), \
                    patch.object(brief.work_roles, "route", return_value=dict(skill="test", read=[])):
                index = brief.catalog.registry(rooms)
                plan = brief.packet("integration", [art], rooms, self.cases)
            self.assertEqual(plan["rooms"], ["P01", "P05"])
            self.assertEqual(index["P05"]["art"], str(art))
            self.assertNotIn("art", index["P19"])
            self.assertIn("views/probe.gd", plan["reuse"]["P01"])
            self.assertIn("res://tests/room_play_art.gd", [cmd[-1] for cmd in plan["checks"]])
