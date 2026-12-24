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
# Hash staged code, source artwork, import settings and the textures Godot actually loads.
archive=""
stage_manifest() (
  cd "$tmp"
  export LC_ALL=C
  sha256sum *.gd .godot/global_script_class_cache.cfg \
    game/player/{player.tscn,player_motor.gd,player_controller.gd,actions/*.gd} \
    config/{player_tuning.json,imported_world/current.lock.json} \
    game/rewards/drops/{enemy_drop_service,world_coin_drops,plains_loot_motion}.gd \
    game/progression/world/world_services.gd \
    game/presentation/{world/art/plains_stage_visual,effects/pixel_vfx}.gd \
    shaders/plains_loot_02.gdshader game/combat/{damage/frame_damage_policy.gd,weapons/*.gd} \
    resources/weapons/pulse_gun.tres
  art=(rooms/plains/dawn rooms/plains/p06/visual assets/scenery/p06 assets/vfx/gunman-coin-turn)
  find -L game -name player_projectile.gd -print0 | sort -z | xargs -0 -r sha256sum
  find "${art[@]}" -type f -print0 | sort -z | xargs -0 -r sha256sum
  find "${art[@]}" -name '*.import' -exec sed -n 's|^path="res://\(.*\)"$|\1|p' {} + \
    | sort -u | xargs -d '\n' -r sha256sum
)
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
    archive=*) archive=$(realpath -m "${p#*=}");;
  esac
  args+=("$p")
done
if ((auto)); then
  options+=(--fixed-fps 60)
  if ((!render)); then options+=(--headless --disable-render-loop); fi
fi
sed -i "s/^window\/size\/viewport_width=.*/window\/size\/viewport_width=${size%x*}/;s/^window\/size\/viewport_height=.*/window\/size\/viewport_height=${size#*x}/;s/stretch\/mode=\"canvas_items\"/stretch\/mode=\"viewport\"\nwindow\/stretch\/aspect=\"keep\"/" "$tmp/project.godot"
if [[ -n "$archive" ]]; then stage_manifest > "$archive"; fi
HOME="$tmp" "$godot" --path "$tmp" "${options[@]}" --script res://main.gd -- "${args[@]}"
if [[ -n "$archive" ]]; then stage_manifest | cmp "$archive" -; fi
