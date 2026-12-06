#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/../.."
sheet=art/rooms/P12/production-entry-source.png
scenery=production/assets/scenery
convert "$sheet" -crop 940x791+16+0 +repage -resize 560x -quality 91 "$scenery/p12/tower_front.webp"
convert "$sheet" -crop 110x146+136+196 +repage -resize 70x -modulate 57,72,100 -quality 90 "$scenery/p12/tower_shaft.webp"
convert "$sheet" -crop 944x633+964+160 +repage -resize 520x -quality 91 "$scenery/p09/factory_loading_door.webp"
convert "$sheet" -crop 374x410+300+381 +repage -resize 204x -modulate 67,74,100 -channel A -fx 'u.a*min(1,j/30)*min(1,i/16)*min(1,(w-1-i)/16)' +channel -quality 91 "$scenery/clockheart/tower_inside.webp"
convert art/rooms/P12/tower-hall-source.webp -crop 1344x887+430+0 +repage -resize 1160x -quality 88 "$scenery/clockheart/tower_entry_hall.webp"
