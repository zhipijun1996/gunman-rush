extends Node
## Anticipate the first seal while crossing the eaves. The ordinary room's
## camera remains the only view owner, including during the fixed composition.
var session: OrdinaryRoomSession
var fight: WorldRoomEncounter
var view: Rect2
var token := -1
var sealed_once := false

func attach(value: OrdinaryRoomSession) -> void:
	session = value
	process_physics_priority = session.camera.process_physics_priority - 1
	for encounter: WorldRoomEncounter in session.encounters:
		if encounter.encounter.id == "enc_P07":
			fight = encounter
	for zone: Dictionary in session.camera.zones.zones:
		if zone.get("encounter", "") == "enc_P07":
			view = FixedWorldProvider.rect(zone.display)
	assert(fight != null and view.has_area())

func release_view() -> void:
	if token >= 0:
		session.camera.end_takeover(token)
		token = -1

func _physics_process(delta: float) -> void:
	if not session.lifetime.active: return
	var camera := session.camera
	var arena := fight.arena
	if arena.cleared or arena.failed:
		release_view()
		set_physics_process(false)
		return
	var body := session.player.position
	if arena.started:
		# Exact viewport-sized rectangle disables drift and kick for both waves.
		if not sealed_once:
			token = camera.begin_takeover(self, view.get_center(), view)
			sealed_once = true
		return
	if body.x < 500:
		release_view()
		return
	# A reversible lead exposes the opposite shutter before the warning.
	# Keep the near edge inside the viewport if the player pauses on the lip.
	var amount := smoothstep(500.0, 796.0, body.x)
	var center := view.get_center()
	center.x = clampf(center.x, body.x - 348, body.x + 348)
	var target := Vector2(body.x + 12, clampf(body.y - 80, 410, 508)).lerp(center, amount)
	var next := camera.base_center.lerp(target, 1.0 - exp(-delta / 0.08))
	# Allow a little more lead while moving. Approach the lock by position,
	# so fast crossings do not end with a one-frame catch-up.
	next.x = maxf(next.x, minf(center.x, view.get_center().x - (802.0 - body.x) * 2.35))
	if body.x >= 802:
		next = center
	next.x = clampf(next.x, body.x - 348, body.x + 348)
	next.y = clampf(next.y, body.y - 168, body.y + 168)
	token = camera.begin_takeover(self, next, Rect2(next - view.size * .5, view.size))
