#!/usr/bin/env bash
# Native, uncut v37 grant and tailrace evidence, with isolated fresh review profiles.
set -euo pipefail
room=${1:?Expected P16, SHOP or P19}
out=$(realpath -m "${2:?Output directory required}")
here=$(cd "$(dirname "$0")/v29" && pwd)
cd "$here/../../../.."
case "$room" in
  P16) play="$here/../../P16/play.gd"; feature=(--fragment); overviews=(P16);;
  P19) play="$here/../../P19/play.gd"; feature=(); overviews=(P19 P20);;
  SHOP) play="$here/shop.gd"; feature=(); overviews=();;
  *) exit 2;;
esac
mkdir -p "$out"
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
python3 "$here/grant_sources.py" "$room" > "$scratch/$room-grants-sources.json"
capture() {
  local name=$1
  shift
  ROOM_REVIEW_STILLS="$scratch" GUNMAN_DATA_HOME="$scratch/profile-$name" bash tools/godot.sh --path production --audio-driver Dummy "$@" > "$scratch/$name.log" 2>&1 || { cat "$scratch/$name.log"; return 1; }
  cat "$scratch/$name.log"
  ! rg -q '^(ERROR|SCRIPT ERROR|V29_FAIL|SHOP_FAIL|WARNING: [0-9]+ ObjectDB instances)' "$scratch/$name.log"
}
for id in "${overviews[@]}"; do
  capture "overview-$id" --fixed-fps 60 --script "$here/overview.gd" -- "$id" "$scratch/$id-overview.png"
done
capture play --fixed-fps 30 --resolution 1280x720 --write-movie "$scratch/take.avi" --script "$play" -- "$room"
python3 "$here/export.py" "${feature[@]}" "$room" "$scratch/take.avi" "$scratch/play.log" "$scratch"
python3 "$here/grant_sources.py" "$room" | cmp - "$scratch/$room-grants-sources.json"
case "$room" in
  P16) pieces=(P16-fragment.mp4 P16-fragment-cover.jpg P16-reward.png P16-item_raised.png P16-control_returned.png);;
  P19) pieces=(P19-play.mp4 P19-cover.jpg P19-lower_enemy.png P19-decision.png P19-spillway.png P20-lower_berth.png);;
  SHOP) pieces=(SHOP-purchase.mp4 SHOP-purchase-cover.jpg SHOP-quote.png SHOP-item_raised.png SHOP-sold_out.png);;
esac
for id in "${overviews[@]}"; do pieces+=("$id-overview.png"); done
pieces+=("$room-grants-sources.json")
for file in "${pieces[@]}"; do
  name=$file
  if [[ $file == P19-cover.jpg ]]; then name=P19-play-cover.jpg; fi
  cp "$scratch/$file" "$out/$name"
done
