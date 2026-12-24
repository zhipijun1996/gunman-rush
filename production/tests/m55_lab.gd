extends OrdinaryRoomSession
## Run tests/m55_lab.tscn directly. Pass -- --basin for the return climb,
## --front to meet the runner, --basin --recalled to test a settled animal,
## or --empty to try the same jump without it. Every route uses the starter gun.
const RIDGE := {
	"start":[192,174], "foot":Vector2(432,320),
	"path":[[108,0],[186,96],[252,96],[336,192]],
	"solids":[[0,192,352,384],[352,320,176,256],[528,416,144,160],[672,512,288,64]],
	"goal":[488,144,160,16]
}
# Leave one recoil stop clear of the touch overlay on the left.
const BASIN := {
	"start":[240,446], "foot":Vector2(692,192),
	"path":[[-112,0],[-159,96],[-240,96],[-298,272]],
	"solids":[[0,288,144,288],[144,464,320,112],[464,288,128,288],[592,192,368,384]]
}

static var _growth := {}
var basin := false
var front := false
var empty := false
var recalled := false
var allow_write := true
var attempts := 0
var commits := 0
var beetle: EnemyActor
var behavior
var error := ""

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	basin = basin or args.has("--basin")
	front = front or args.has("--front")
	empty = empty or args.has("--empty")
	recalled = recalled or args.has("--recalled")
	var layout := BASIN if basin else RIDGE
	var doc := {
		"schema":3, "room_id":"trial-basin" if basin else "trial-ridge",
		"bounds":[0,0,960,576],
		"root":{"definition_id":"room.standard","definition_version":1,
			"properties":{"terrain_material":"windchime_plains",
				"start_point":[512,302] if front else layout.start}},
		"entities":{}
	}
	for i: int in layout.solids.size():
		var id := "floor%d" % i
		doc.entities[id] = {"id":id, "definition_id":"platform.solid",
			"definition_version":1, "properties":{"rect":layout.solids[i]}}
	if layout.has("goal"):
		doc.entities.goal = {"id":"goal", "definition_id":"platform.one_way",
			"definition_version":1, "properties":{"rect":layout.goal}}
	error = open(doc)
	if error.is_empty(): error = _equip_sidearm()
	if error.is_empty() and not empty:
		error = _install_beetle(layout)
	if not error.is_empty(): push_error(error)

# The independent layouts have no room bindings. Mirror the world's rank
# lookup so the pulse uses the live starter damage, even without open_content.
func _equip_sidearm() -> String:
	if _growth.is_empty():
		var catalog := WorldContentCatalog.new()
		var loaded := catalog.load_locked()
		if not loaded.ok: return str(loaded.error)
		_growth = catalog.object("growth").value
	if not state.has("gun"):
		var kit := state.candidate()
		kit.flags.append("gun")
		if not state.commit(kit,state.revision): return "trial gun unavailable"
	var rank := WorldWeaponWorkshop.rank(state,"attack")
	player.tuning.projectile_damage = _growth.shared_attack.levels[rank].damage
	return ""

func _install_beetle(layout: Dictionary) -> String:
	var motor := EnemyFactory.create_for_behavior(&"shell_beetle")
	if motor == null: return "shell_beetle unavailable"
	motor.position = layout.foot
	room.add_child(motor)
	beetle = motor.get_node("Actor")
	beetle.bind_encounter(controller,policy,lifetime,&"trial_shell",[])
	behavior = beetle.attack_behavior
	if behavior == null or not behavior.configure_escape(layout.path,recalled,_remember):
		return "trial escape path rejected"
	return ""

# In-memory receipt only. The target room tests its own save adapter.
func _remember() -> bool:
	attempts += 1
	if not allow_write: return false
	recalled = true
	commits += 1
	return true
