#!/usr/bin/env bash
# Run the actual keyboard/mouse adapters and a separate damage/re-entry fixture.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p /dev/shm/herd
suite=$(mktemp -d /dev/shm/herd/controls.XXXXXX)
trap 'rm -rf -- "$suite"' EXIT
cat > "$suite/controls.gd" <<'GDSCRIPT'
extends "res://main.gd"
func _initialize():
	super._initialize()
	test.call_deferred()

func key(k,down):
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = down
	root.push_input(e,true)

func tap(k):
	key(k,true)
	key(k,false)

func mouse(down,pos):
	var e := InputEventMouseButton.new()
	e.position = pos
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	root.push_input(e,true)

func test():
	for i in 6: await physics_frame
	assert(world.player.is_on_floor())
	key(KEY_A,true)
	for i in 99: await physics_frame
	assert(world.player.position.x < 2950)
	key(KEY_A,false)
	mouse(true,Vector2(730,270))
	mouse(false,Vector2(730,270))
	for i in 10: await physics_frame
	print("FIRED ",world.player.position,world.beasts.herd[0].state)
	assert(world.beasts.herd[0].state == "deliver")
	key(KEY_SPACE,true)
	for i in 22: await physics_frame
	key(KEY_SPACE,false)
	assert(world.player.position.y < 617)
	print("JUMP ",world.player.position)
	tap(KEY_R)
	for i in 5: await physics_frame
	assert(world.player.position.x == 3352 and world.hp == 5 and world.beasts.herd[0].state == "graze")
	key(KEY_D,true)
	for i in 16: await physics_frame
	key(KEY_D,false)
	assert(world.exit_port == 2)
	tap(KEY_ENTER)
	for i in 4: await physics_frame
	assert(world.port == 2 and world.player.position.x == 3352)
	print("RETRY ENTRY EXIT PASS ",run_id)
	tap(KEY_1)
	for i in 4: await physics_frame
	assert(world.player.position.x == 48)
	key(KEY_A,true)
	for i in 16: await physics_frame
	key(KEY_A,false)
	assert(world.exit_port == 1)
	tap(KEY_ENTER)
	for i in 4: await physics_frame
	assert(world.port == 1 and world.player.position.x == 48)
	print("LEFT ENTRY EXIT PASS ",run_id)
	tap(KEY_2)
	for i in 4: await physics_frame
	var start_pos: Vector2 = world.player.position
	var rack: Vector2 = world.level.RACK
	assert(wallet.gold == 0 and not wallet.claimed and wallet.ledger().drops.size() == 1)
	assert(wallet.unit.amount == 5 and wallet.unit.kind == "coin")
	# An independent pre-existing balance must not count as this pickup.
	wallet.state.value = wallet.earned_candidate(wallet.state.candidate(),"fixture",7)
	wallet.state.revision += 1
	world.player.position = rack
	world.collect()
	assert(not wallet.claimed and wallet.gold == 7 and world.events.is_empty())
	world.beasts.cargo = "rack"
	world.beasts.cargo_p = rack
	# A near miss horizontally or at the corner of the body is not contact.
	for offset in [Vector2(25,0), Vector2(23,29)]:
		world.player.position = rack + offset
		world.collect()
		assert(not wallet.claimed and wallet.gold == 7 and world.events.is_empty())
	world.player.position = rack
	world.collect()
	world.collect()
	world.player.position = start_pos
	assert(wallet.claimed and wallet.gold == 12 and world.beasts.cargo == "claimed")
	assert(wallet.ledger().drops.is_empty() and not wallet.collect())
	assert(world.events.size() == 1 and world.events[0].kind == "coin")
	assert(world.events[0].data.amount == 5 and world.events[0].data.gold == 12)
	var revision := wallet.state.revision
	for i in 5:
		assert(world.hurt("test",world.player.position+Vector2.RIGHT))
		await physics_frame
		assert(world.hp == 4-i)
		assert(not world.hurt("test_again",world.player.position+Vector2.RIGHT))
		for j in 41: await physics_frame
	assert(not world.ctrl.active and world.hp == 0)
	tap(KEY_ENTER)
	for i in 4: await physics_frame
	assert(world.port == 2 and world.hp == 5)
	for entry in [KEY_1,KEY_2,KEY_R]:
		assert(wallet.gold == 12 and wallet.claimed and world.beasts.cargo == "claimed")
		assert(world.scene.pickups.is_empty())
		world.player.position = rack
		world.collect()
		assert(world.events.is_empty() and wallet.state.revision == revision)
		tap(entry)
		for i in 4: await physics_frame
	assert(wallet.gold == 12 and wallet.state.revision == revision)
	print("IFRAMES DEATH REENTRY SINGLE CLAIM PASS ",run_id)
	quit()
GDSCRIPT
# Reuse precisely the isolated project assembled by run.sh; swap its test entry only.
export suite
sed -e 's#^here=.*#here=$PWD#' -e '/^HOME=/i cp "$suite/controls.gd" "$tmp/"' \
    -e 's#--script res://main.gd#--headless --fixed-fps 60 --disable-render-loop --script res://controls.gd#' \
    run.sh > "$suite/run.sh"
timeout 120 bash "$suite/run.sh" "log=$suite/ticks.jsonl" 2>&1 | tee "$suite/output"
! grep -q 'ERROR:' "$suite/output" || exit 1
grep -q 'IFRAMES DEATH REENTRY SINGLE CLAIM PASS 10' "$suite/output"
