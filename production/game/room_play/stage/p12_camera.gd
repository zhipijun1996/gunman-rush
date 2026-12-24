extends Node
## The first safe step across the gap opens the view. Keep the ordinary
## camera in charge of follow, look, door limits and player visibility.
const WIDE := 0.664
var session: OrdinaryRoomSession
var deck: Rect2
var revealing := false
var exposure := 0.0

static func install(visit: OrdinaryRoomSession) -> void:
	if visit.state.value.entry not in ["d016","d013"] or visit.state.value.get("visited_states",{}).has("P12"): return
	if visit.state.has("W") or visit.state.has("D"): return
	var reveal := new()
	reveal.session = visit
	var portal := FixedWorldProvider.point(visit.active_document.exits.d246.spawn)
	for surface in visit.room.platforms:
		if surface.has_point(portal + Vector2.DOWN*19):
			reveal.deck = surface
			break
	if not reveal.deck.has_area():
		reveal.free()
		return
	reveal.process_physics_priority = 1200
	visit.add_child(reveal)

func _physics_process(delta: float) -> void:
	var camera := session.camera
	if not camera.is_current(): return
	var body := session.player
	var feet := body.position + Vector2.DOWN*18
	# Start easing back before a reversing player reaches the lip. Merely
	# jumping under the bell retains the same view of the landing.
	if feet.x < deck.position.x or feet.y > deck.position.y+2:
		revealing = false
	elif feet.x < deck.position.x+320 and body.velocity.x < 0:
		revealing = false
	elif body.grounded_contact() and absf(feet.y-deck.position.y)<2 and (body.velocity.x>0 or feet.x>=deck.position.x+320):
		revealing = true
	if not revealing and exposure <= 0: return
	exposure = move_toward(exposure, float(revealing), delta/.36)
	var zone := camera.zones.zone("main")
	var fraction := smoothstep(0,1,exposure)
	zone.zoom = lerpf(camera.settings.zoom,WIDE,fraction)
	zone.offset = [0,lerpf(camera.settings.composition_offset[1],-341,fraction)]
	# Bound the normal follow range above the deck so an upward shot
	# cannot leave the landing at the lower edge of the viewport.
	if exposure > 0:
		zone.anchor = [0,deck.position.y]
		zone.follow_range = [-1,396]
	else:
		for key in ["zoom","offset","anchor","follow_range"]: zone.erase(key)
