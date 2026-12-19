"""Exercise the phase acceptance consumer with controlled changes to a real record."""
import json
from pathlib import Path
import tempfile
import unittest

from room_review.production_context import RECORDS, candidate_review_input, evaluate, read_record, source_signatures
from room_review.production_sources import ROOT, World, digest, rel


class PhaseAcceptance(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.world = World()

    def test_real_sketch_and_changed_evidence(self):
        _, record = read_record("P14")
        self.assertEqual(evaluate(self.world, "P14", record, "design")[0]["status"], "通过")
        sketch = record["checks"]["sketch"]
        sketch["artifacts"][0]["path"] = "build/evidence-deliberately-missing.svg"
        sketch["input_sha256"] = "0" * 64
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory)
            (path / "P14.json").write_text(json.dumps(record), encoding="utf-8")
            result = evaluate(self.world, "P14", read_record("P14", path)[1], "design")[0]
        self.assertEqual(result["status"], "失败")
        self.assertIn("证据缺失", result["action"])
        self.assertIn("来源已变", result["action"])

    def test_design_reads_exposed_collision_from_the_candidate(self):
        _, record = read_record("P14")
        doc = self.world.document("P14")
        example = next(e for e in doc["entities"].values() if e["definition_id"] == "terrain.polygon")
        polygon = dict(example, id="surface_probe", properties=dict(example["properties"]))
        doc["entities"][polygon["id"]] = polygon
        with tempfile.TemporaryDirectory(dir=ROOT) as directory:
            path = Path(directory) / "candidate.json"
            record["trial"] = {"room_document": rel(path)}

            def inspect(points):
                polygon["properties"]["points"] = points
                path.write_text(json.dumps(doc))
                return next(row for row in evaluate(self.world, "P14", record, "design")
                            if row["item"] == "standing_surfaces")

            # Both slopes of this low mound are exposed to the player.
            exposed = inspect([[410, 490], [450, 470], [490, 490], [490, 510], [410, 510]])
            self.assertEqual(exposed["status"], "失败")
            self.assertIn("slopes", exposed, exposed.get("action"))
            self.assertEqual(len(exposed["slopes"]), 2)
            # The same mound inside the solid bank has no exposed walking surface.
            buried = inspect([[410, 790], [450, 770], [490, 790], [490, 810], [410, 810]])
            self.assertEqual(buried["status"], "通过")
            self.assertGreater(exposed["polygon_rock_fraction"], buried["polygon_rock_fraction"])

    def test_not_applicable_is_local(self):
        _, record = read_record("P15", RECORDS)
        record["applicability"] = {"recovery": {"applicable": False, "reason": "只修订静态布景"}}
        record["checks"]["recovery"] = {"status": "不适用"}
        result = {row["item"]: row["status"] for row in evaluate(self.world, "P15", record, "implementation")}
        self.assertEqual(result["recovery"], "不适用")
        self.assertEqual(result["approval"], "未验")
        self.assertEqual(result["runtime"], "未验")

    def test_candidate_file_check_cannot_override_design_review(self):
        _, record = read_record("P14")
        record["stage"] = "design"
        record.pop("trial", None)

        def status():
            return {r["item"]: r["status"] for r in evaluate(self.world, "P14", record, "design")}

        self.assertEqual(status(), {"sketch": "通过", "candidate_review": "未验"})
        signature = source_signatures(self.world, "P14", record)["sketch"]
        record["candidate_review"] = {
            "status": "失败", "observation": "登乘后松开控制仍能抵达上站",
            "input_sha256": candidate_review_input(record, signature),
        }
        self.assertEqual(status()["candidate_review"], "失败")
        record["candidate_review"]["status"] = "通过"
        self.assertEqual(status()["candidate_review"], "未验")
        record["candidate_review"]["first_read"] = "从低岸只看见上方连续升降轨道"
        self.assertEqual(status()["candidate_review"], "通过")
        record["trial"] = {"room_document": rel(self.world.document_path("P13"))}
        self.assertEqual(status()["candidate_review"], "未验")

    def test_playable_route_requires_current_continuous_crossing_and_review(self):
        _, record = read_record("P14")
        document = self.world.document_path("P14")
        doc = self.world.document("P14")
        entry, exit_id = list(doc["exits"])[:2]
        door = next(d for d in self.world.data["doors"] if d["id"] == exit_id)
        neighbor = next(room for room in (door["a"], door["b"]) if room != "P14")
        spawn = doc["exits"][entry]["spawn"]
        gate = doc["exits"][exit_id]
        end = gate["interaction"]["at"] if "interaction" in gate else gate["point"]
        trial = {"room_document": rel(document), "room_document_sha256": digest(document)}
        record.update(stage="design", trial=trial)

        def results():
            return {r["item"]: r for r in evaluate(self.world, "P14", record, "design")}

        self.assertEqual(results()["route_review"]["status"], "未验")
        with tempfile.TemporaryDirectory(dir=ROOT) as directory:
            path = Path(directory) / "trace.json"
            trace = {"schema": 1, "room": "P14", "start_state": {"flags": ["gun"], "gun": True},
                     "source": "candidate", "entry": entry, "exit": exit_id, "destination": neighbor,
                     "room_document_sha256": digest(document), "status": "complete", "expected_exit": exit_id,
                     "samples": [{"x": spawn[0], "y": spawn[1], "frame": 0},
                                 {"x": end[0], "y": end[1], "frame": 6}]}

            def review(payload):
                path.write_text(json.dumps(payload))
                trial["probe_artifacts"] = [{"path": rel(path), "sha256": digest(path)}]
                record["route_review"] = {"input_sha256": results()["route_review"]["input_sha256"],
                                          "reviewer": "独立实机复核", "observation": "从进门读到回路，返回时认出入口",
                                          "status": "通过", "trace": rel(path)}
                return results()["route_review"]["status"]

            for change in ({"status": "interrupted"}, {"status": "recording"}, {"exit": entry},
                           {"room_document_sha256": "0" * 64}, {"destination": "P14"},
                           {"samples": [trace["samples"][0]]},
                           {"samples": [trace["samples"][0], trace["samples"][1] | {"frame": 60}]}):
                with self.subTest(change=change):
                    self.assertEqual(review(trace | change), "未验")
            self.assertEqual(review(trace), "通过")
            incoming = next(d for d in self.world.data["doors"] if d["id"] == entry)
            other = next(r for r in (incoming["a"], incoming["b"]) if r != "P14")
            offset = [spawn[0] + 18, spawn[1]]
            physical = trace | {"start_mode": "physical_arrival", "entry_from": other,
                                "entry_landing": [doc["exits"][entry]["point"], offset],
                                "samples": [dict(frame=0, x=offset[0], y=offset[1]), trace["samples"][1]]}
            self.assertEqual(review(physical), "通过")
            self.assertEqual(review(physical | {"entry_from": "P14"}), "未验")
            self.assertEqual(review(physical | {"start_mode": "spawn"}), "未验")
            self.assertEqual(review(trace), "通过")

            def delivered():
                return next(r["status"] for r in evaluate(self.world, "P14", record, "delivery")
                            if r["item"] == "route_review")
            self.assertEqual(delivered(), "未验")
            self.assertEqual(review(trace | {"source": "bound"}), "通过")
            self.assertEqual(delivered(), "通过")
            record["route_review"]["reviewer"] = ""
            self.assertEqual(results()["route_review"]["status"], "未验")
            record["route_review"].update(reviewer="独立复核", status="失败", observation="上岸后一路走到出口")
            self.assertEqual(results()["route_review"]["status"], "失败")
            record["route_review"]["input_sha256"] = "0" * 64
            self.assertEqual(results()["route_review"]["status"], "未验")

    def test_whole_room_gate_exposes_a_visual_failure(self):
        _, record = read_record("P14")
        record["checks"]["normal_camera"] = {"status": "失败", "next": "复核右侧拱门硬边"}
        results = {row["item"]: row for row in evaluate(self.world, "P14", record, "delivery")}
        self.assertEqual(results["sketch"]["status"], "通过")
        self.assertEqual(results["normal_camera"]["stage"], "art")
        self.assertEqual(results["normal_camera"]["status"], "失败")
        self.assertIn("first_encounter", results)
