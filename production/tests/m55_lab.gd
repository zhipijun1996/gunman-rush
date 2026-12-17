extends OrdinaryRoomSession
## Run tests/m55_lab.tscn directly. Pass -- --basin for the return climb,
## --front to meet the runner or --empty to try the same jump without it.
const RIDGE := {
	"start":[192,174], "foot":Vector2(432,320),
	"path":[[108,0],[186,96],[252,96],[336,192]],
	"solids":[[0,192,352,384],[352,320,176,256],[528,416,144,160],[672,512,288,64]],
	"goal":[488,144,160,16]
}
const BASIN := {
	"start":[96,446], "foot":Vector2(548,192),
	"path":[[-112,0],[-159,96],[-240,96],[-298,272]],
	"solids":[[0,464,320,112],[320,288,128,288],[448,192,512,384]]
}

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
	if error.is_empty() and not empty:
		error = _install_beetle(layout)
	if not error.is_empty(): push_error(error)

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
