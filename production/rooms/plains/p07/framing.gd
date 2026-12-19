extends Node
## Frame through WorldCamera's public takeover. Keep its ordinary zoom, legal
## centers, and live zone solver running through the crossing and release.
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
	var center := view.get_center()
	if arena.started:
		# The exact viewport has a single legal center, including shake.
		if not sealed_once:
			token = camera.begin_takeover(self, center, view)
			sealed_once = true
		return
	if body.x < 500:
		release_view()
		return
	# Reversible approach from the west. Finish when the player is 66 units
	# from the left picture edge, inside the gate and BEFORE floor acceptance.
	var finish := view.position.x + 66.0
	var u := smoothstep(500.0, finish, body.x)
	var follow := Vector2(body.x + 12, clampf(body.y - 80, 410, 508))
	var target := follow.lerp(center, u)
	# Ease in from the actual live camera. Blend out the lag near the end,
	# so even a fast crossing reaches the composition without a final snap.
	var ease := 1.0 - exp(-delta / .095)
	var weight := lerpf(ease, 1, smoothstep(674, finish, body.x))
	var next := camera.base_center.lerp(target, weight)
	next.x = clampf(next.x, body.x - 348, body.x + 348)
	next.y = clampf(next.y, body.y - 168, body.y + 168)
	token = camera.begin_takeover(self, next, Rect2(next - view.size * .5, view.size))
