#!/usr/bin/env bash
# Stage read-only production resources with an isolated project and user://.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
prod=$(cd "$here/../../production" && pwd)
godot=${GODOT:-/workspace/toolchains/godot/godot-4.7.2-gunman-sd1/godot-linux-x86_64}
mkdir -p /dev/shm/herd
tmp=$(mktemp -d /dev/shm/herd/run.XXXXXX)
trap 'rm -rf -- "$tmp"' EXIT
mkdir "$tmp/.godot"
cp "$prod/project.godot" "$tmp/"
cp "$prod/.godot/global_script_class_cache.cfg" "$tmp/.godot/"
for d in game scripts resources config assets shaders rooms scenes terrain47; do ln -s "$prod/$d" "$tmp/$d"; done
ln -s "$prod/.godot/imported" "$tmp/.godot/imported"
cp "$here"/*.gd "$tmp/"
options=()
args=()
auto=0
render=0
size=800x450
for p; do
  case "$p" in
    route=*) auto=1; p="route=$(realpath "${p#*=}")";;
    ticks=*) auto=1;;
    render=1) render=1;;
    pan=1) size=3400x1175;;
    still=*) render=1; options+=(--audio-driver Dummy --disable-vsync --display-driver x11); p="still=$(realpath -m "${p#*=}")";;
    movie=*) render=1; p="movie=$(realpath -m "${p#*=}")"
             options+=(--write-movie "${p#*=}" --disable-vsync --display-driver x11);;
    log=*) p="log=$(realpath -m "${p#*=}")";;
    archive=*) (cd "$tmp"; sha256sum *.gd game/player/{player.tscn,player_motor.gd,player_controller.gd,actions/*.gd} config/{player_tuning.json,imported_world/current.lock.json} game/rewards/drops/{enemy_drop_service,world_coin_drops,plains_loot_motion}.gd game/progression/world/world_services.gd game/presentation/{world/art/plains_stage_visual,effects/pixel_vfx}.gd shaders/plains_loot_02.gdshader assets/vfx/gunman-coin-turn/gunman-coin-turn.{png,tres} game/combat/{damage/frame_damage_policy.gd,weapons/*.gd} resources/weapons/pulse_gun.tres; find -L game -name player_projectile.gd -exec sha256sum {} +) > "${p#*=}";;
  esac
  args+=("$p")
done
if ((auto)); then
  options+=(--fixed-fps 60)
  if ((!render)); then options+=(--headless --disable-render-loop); fi
fi
sed -i "s/^window\/size\/viewport_width=.*/window\/size\/viewport_width=${size%x*}/;s/^window\/size\/viewport_height=.*/window\/size\/viewport_height=${size#*x}/;s/stretch\/mode=\"canvas_items\"/stretch\/mode=\"viewport\"\nwindow\/stretch\/aspect=\"keep\"/" "$tmp/project.godot"
HOME="$tmp" "$godot" --path "$tmp" "${options[@]}" --script res://main.gd -- "${args[@]}"
