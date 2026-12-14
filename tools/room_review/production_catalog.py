"""Search terms describe design use. The Godot catalog owns behavior and values."""
from collections import defaultdict
import re

from room_review.production_sources import ELEMENTS, PROJECT, ROOT, WORKLINE, read_json, rel, resource

INTENT = WORKLINE / "object_intent.tsv"
ENEMY_REVIEW = ROOT / "docs/project/worklines/regional_enemy_design/scope.md"
MODE_PARAMETERS = {
    "appearance", "attach_face", "cross_direction", "direction", "facing",
    "initial_level", "initial_route", "material_family", "pass_direction",
    "rotation_direction", "state_scope", "vortex_direction", "wall_face",
}
# Shared components also serve narrower definitions. Their fixed semantics come
# from the corresponding definition/consumer; the parameters remain in detail.
FIXED_FIELDS = {"EquipmentSite": {"kind"}}
# These presentation choices stay in detail without expanding the gameplay index.
ART_FIELDS = {"WorldMovingPlatform": {"rigging_style"}}
# Flags that change available interactions rather than a starting state.
BEHAVIOR_FLAGS = {
    "hazard.explosive_container": "chain_enabled",
    "hazard.falling_weight": "pressure_weight",
    "internal.bool_condition": "invert",
    "platform.crumble": "one_way",
    "platform.moving": "one_way",
    "platform.windchime_dandelion": "one_way",
    "surface.projectile_mirror": "two_sided",
    "switch.shot": "repeat_enabled",
    "terrain.push_crate": "pressure_weight",
    "traversal.hook": "hang_enabled",
    "traversal.moving_hook": "hang_enabled",
}


def mode_key(name, value):
    if isinstance(value, bool):
        value = str(value).lower()
    return f"{name}={value}"


class Catalog:
    def __init__(self, world, snapshot):
        self.world = world
        self.snapshot = snapshot
        self.index = read_json(ELEMENTS / "index.json")
        self.definitions = {key: read_json(resource(path)) for key, path in self.index["definitions"].items()}
        self.behaviors = {key: read_json(resource(path)) for key, path in self.index["behaviors"].items()}
        self.design = {}
        self.variants = defaultdict(dict)
        self.read_intent()
        self._approved = {"enemy." + key: scope for key, scope in self.enemy_review().items()}
        self.world_species = {r["id"]: r["name"] for r in world.data["enemy_species"]}
        self.world_aliases = defaultdict(dict)
        for identity, binding in world.bindings["enemy_species"].items():
            definition = binding["definition_id"]
            if definition not in self.definitions or identity not in self.world_species:
                raise ValueError(f"世界物种映射失效：{identity}/{definition}")
            self.world_aliases[definition][identity] = self.world_species[identity]

    def read_intent(self):
        for number, line in enumerate(INTENT.read_text(encoding="utf-8").splitlines(), 1):
            if not line or line.startswith("#"):
                continue
            key, effect, judgment, conditions, deps, evidence, name = (
                "" if field == "-" else field for field in line.split("\t")
            )
            identity, _, mode = key.partition("@")
            data = dict(effect=effect, judgment=judgment, conditions=conditions,
                        dependencies=deps.split(",") if deps else [], evidence=evidence or None, name=name or None)
            target, entry = (self.variants[identity], mode) if mode else (self.design, identity)
            if entry in target or not all((effect, judgment, conditions)):
                raise ValueError(f"{rel(INTENT)}:{number} 摘要重复或缺项：{key}")
            target[entry] = data

    def fields(self, definition):
        return self.behaviors.get(definition.get("component"), {}).get("fields", {}) | definition.get("creation_fields", {})

    def modes(self, definition):
        component = definition.get("component")
        excluded = MODE_PARAMETERS | FIXED_FIELDS.get(component, set()) | ART_FIELDS.get(component, set())
        modes = {key: spec["choices"] for key, spec in self.fields(definition).items()
                 if len(spec.get("choices", [])) > 1 and key not in excluded}
        flag = BEHAVIOR_FLAGS.get(definition["id"])
        if flag:
            if self.fields(definition).get(flag, {}).get("type") != "bool":
                raise ValueError(f"行为开关失效：{definition['id']}.{flag}")
            modes[flag] = [False, True]
        return modes

    def enemy_review(self):
        source = ENEMY_REVIEW.read_text(encoding="utf-8")
        return {key: scope.strip() for key, scope in
                re.findall(r"^\| `(gc_\w+)` \| [^\n|]+ \| ([^\n|]+) \|", source, re.M)}

    def approved(self):
        return self._approved

    def identity(self, identity):
        if identity in self.world.bindings["enemy_species"]:
            return self.world.bindings["enemy_species"][identity]["definition_id"]
        if identity not in self.design and f"enemy.{identity}" in self.design:
            return f"enemy.{identity}"
        return identity

    def entries(self, identity):
        definition = self.definitions.get(identity)
        return list(self.variants[identity]) if definition and self.modes(definition) else [""]

    def summary(self, identity, mode=""):
        definition = self.definitions.get(identity)
        native = self.snapshot["native_boss_scenes"].get(identity.removeprefix("boss."))
        approved = self.approved().get(identity)
        annotation = self.design[identity] | self.variants[identity].get(mode, {})
        doc = (definition["documentation"] if definition else
               f"docs/data/bosses/{identity.removeprefix('boss.')}.md" if native else
               "docs/data/enemies/regional_monsters.md")
        regions = self.snapshot["regions"].get(identity)
        if regions is None and approved:
            regions = ["gear_city"]
        note = annotation["evidence"] or self.design[identity]["evidence"]
        return {
            "id": identity, "mode": mode or None,
            "name": (annotation.get("name") or self.design[identity]["name"] or
                     (definition["name"] if definition else self.title(identity, doc))),
            "verification_entry": note,
            "verification_basis": (
                "docs/project/worklines/mechanism_libraries/scope.md"
                if note and definition and definition["library"] == "mechanisms" else doc
            ),
            "verification": "有专项入口，按版本和范围复验" if note else "当前范围未验",
            "design": ("已审定稿" if approved else "认可范围见正文；未单独核对"
                       if not definition or definition["library"] != "mechanisms" else "公共库定稿"),
            "implementation": ("正式 Definition" if definition else "正式原生战场入口" if native else "设计已交付，未注册"),
            "regions": regions,
            "documentation": doc,
            "effect": annotation["effect"], "judgment": annotation["judgment"],
            "conditions": annotation["conditions"],
        }

    def title(self, identity, doc):
        content = (ROOT / doc).read_text(encoding="utf-8")
        if identity.startswith("boss."):
            return content.splitlines()[0].removeprefix("# ").split(" · ")[0]
        match = re.search(r"^### .*? ([^\n]+?) · `" + re.escape(identity.removeprefix("enemy.")) + r"`", content, re.M)
        if not match:
            raise ValueError(f"缺少物种正文：{identity}")
        return match[1]

    def group(self, identity):
        if identity.startswith(("enemy.", "boss.")):
            return "enemy"
        return "object"

    def search(self, kind=None, region=None, terms=None, ability=None):
        if region and region not in self.index["mechanism_libraries"]["regions"]:
            raise ValueError(f"未知运行区域：{region}")
        result = []
        for identity in sorted(self.design):
            if kind and self.group(identity) != kind:
                continue
            for mode in self.entries(identity):
                row = self.summary(identity, mode)
                if region and row["regions"] is not None and region not in row["regions"]:
                    continue
                search = " ".join(str(row[k]) for k in ("id", "name", "mode", "effect", "judgment", "conditions"))
                if ability and not re.search(
                    rf"(?<![A-Za-z0-9_]){re.escape(ability)}(?![A-Za-z0-9_])",
                    row["conditions"],
                ):
                    continue
                aliases = self.world_aliases[identity]
                search += " " + " ".join([*aliases, *aliases.values()])
                if all(term.casefold() in search.casefold() for term in terms or []):
                    result.append(row)
        return result

    def detail(self, key):
        identity, _, mode = key.partition("@")
        identity = self.identity(identity)
        if identity not in self.design:
            raise ValueError(f"未登记对象：{identity}")
        if mode and mode not in self.variants[identity]:
            raise ValueError(f"未知模式：{key}；可选 {', '.join(self.entries(identity))}")
        trail = set()
        result = {}

        def visit(item, variant):
            full = item + ("@" + variant if variant else "")
            if full in trail:
                raise ValueError("依赖成环：" + " → ".join([*sorted(trail), full]))
            if full in result:
                return
            if item not in self.design or (variant and variant not in self.variants[item]):
                raise ValueError(f"无法解析必要依赖：{full}")
            trail.add(full)
            base = self.design[item]
            change = self.variants[item].get(variant, {})
            definition = self.definitions.get(item)
            dependencies = list(dict.fromkeys(base["dependencies"] + change.get("dependencies", [])))
            if definition and "members" in definition:
                for member in definition["members"]:
                    target = member["definition"]
                    if item == "assembly.one_shot_route" and member["id"] == "result" and variant:
                        continue  # The selected result contract supplies its actual target.
                    if target not in {entry.split("@")[0] for entry in dependencies}:
                        dependencies.append(target)
            direct = self.summary(item, variant)
            direct["modes"] = list(filter(None, self.entries(item)))
            if not variant:
                direct["variants"] = {key: {name: value for name, value in data.items()
                                            if value and name != "name"}
                                      for key, data in self.variants[item].items()}
            direct["dependency_keys"] = dependencies
            if definition:
                direct["placeable"] = definition.get("placeable", False)
                direct["definition_path"] = rel(resource(self.index["definitions"][item]))
                direct["definition"] = definition
                component = definition.get("component")
                if component:
                    direct["behavior_path"] = rel(resource(self.index["behaviors"][component]))
                    direct["behavior_contract"] = self.behaviors[component]
                if item.startswith("enemy."):
                    direct["runtime_registry"] = self.snapshot["enemy_registry"][definition["defaults"]["behavior"]]
                    direct["world_species_aliases"] = self.world_aliases[item]
                    direct["placement"] = "schema 3 enemy.<id> → EnemyFactory；按写入房源检查空间与档案"
                else:
                    direct["placement"] = "WorldElementCatalog.instantiate_definition"
                direct["instantiation_source"] = (
                    "production/game/enemies/enemy_factory.gd" if item.startswith("enemy.") else
                    "production/game/world/elements/world_element_catalog.gd")
            elif item.startswith("boss."):
                direct["resource"] = self.snapshot["native_boss_scenes"][item.removeprefix("boss.")]
                direct["placement"] = "正式遭遇 site.boss → WorldNativeBoss"
                direct["instantiation_source"] = "production/game/content/world_native_boss.gd"
            else:
                direct["approval"] = self.approved().get(item)
                direct["approval_source"] = rel(ENEMY_REVIEW)
            result[full] = direct
            for dep in dependencies:
                target, _, target_mode = dep.partition("@")
                visit(target, target_mode)
            trail.remove(full)

        visit(identity, mode)
        return result

    def contract_texts(self, details):
        """Read the current prose once per page or selected species section."""
        contracts = {}
        documents = {}
        for row in details.values():
            document = row["documentation"].split("#", 1)[0]
            if document not in documents:
                documents[document] = (ROOT / document).read_text(encoding="utf-8")
            content = documents[document]
            if document == "docs/data/enemies/regional_monsters.md":
                species = row["id"].removeprefix("enemy.")
                section = re.search(
                    r"^### [^\n]*`" + re.escape(species) + r"`[^\n]*\n.*?(?=^#{2,3} |\Z)",
                    content, re.M | re.S,
                )
                shared = content.partition("\n## 2.")[0]
                contracts.setdefault(document + "#共用约定", shared.strip())
                if not section:
                    raise ValueError(f"怪物正文缺失：{species}")
                contracts[document + "#" + species] = section[0].strip()
            else:
                contracts.setdefault(document, content)
        return contracts

    def check(self):
        registered = set(self.definitions)
        native = {"boss." + key for key in self.snapshot["native_boss_scenes"]}
        approved = set(self.approved())
        region_ids = set(self.index["mechanism_libraries"]["regions"])
        if set(self.design) != registered | native | approved:
            raise ValueError(f"选型索引漏项或过时：{sorted(set(self.design) ^ (registered | native | approved))}")
        if not set(self.variants) <= registered:
            raise ValueError(f"未注册模式所属对象：{sorted(set(self.variants) - registered)}")
        behavior_ids = set()
        for identity, definition in self.definitions.items():
            wanted = {mode_key(field, value) for field, choices in self.modes(definition).items() for value in choices}
            if wanted != set(self.variants[identity]):
                raise ValueError(f"{identity} 模式摘要缺失或失效：{sorted(wanted ^ set(self.variants[identity]))}")
            if identity.startswith("enemy."):
                behavior = definition["defaults"]["behavior"]
                behavior_ids.add(behavior)
                runtime = self.snapshot["enemy_registry"].get(behavior, {})
                if definition["definition_resource"] != runtime.get("resource"):
                    raise ValueError(f"物种资源与 EnemyBehaviorRegistry 不一致：{identity}")
                for path in (runtime["resource"], runtime["scene"], runtime["behavior_script"]):
                    if path:
                        resource(path)
            regions = set(self.snapshot["regions"][identity])
            if not regions or not regions <= region_ids:
                raise ValueError(f"运行区域异常：{identity}")
        unindexed = set(self.snapshot["enemy_registry"]) - behavior_ids
        if unindexed:
            raise ValueError(f"运行物种缺少 Definition 关联：{sorted(unindexed)}")
        for identity in self.design:
            for mode in ["", *self.variants[identity]]:
                details = self.detail(identity + ("@" + mode if mode else ""))
                for row in details.values():
                    paths = [row["documentation"], row["verification_entry"]]
                    if row.get("resource"):
                        paths.append(rel(resource(row["resource"])))
                    for value in filter(None, paths):
                        if not (ROOT / value.split("#")[0]).is_file():
                            raise ValueError(f"{identity} 引用失效：{value}")
        return dict(definitions=len(registered), placeable=sum(bool(d.get("placeable")) for d in self.definitions.values()), modes=sum(map(len, self.variants.values())),
                    native_bosses=len(native), approved_only=len(approved - registered),
                    entries=len(self.search()))
