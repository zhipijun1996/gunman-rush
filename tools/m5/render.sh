#!/usr/bin/env bash
# Encode only the continuous room take. Godot runs two physics ticks per frame.
set -euo pipefail
cd "$(dirname "$0")/../.."
out=${2:-build/m5/review}
mkdir -p "$out"
room=${1:?P06 or P07}
take=build/m5/$room-film
proof=docs/project/worklines/room_rebuild/rooms
case "$room" in
 P06) map=build/m5/P06-atlas/atlas.png; shots=(1 9 20 28.6); end=P05;;
 P07) map=build/m5/p07-overview/room.png; shots=(1 6 13 21); end=P08;;
 *) exit 2;;
esac
ticks=$(python3 -c 'import json,sys; print(sum(step["n"] for step in json.load(open(sys.argv[1]))))' "$take/route.json")
grep -q "M5 START $room " "$take/log"
grep -q "M5 END $ticks ticks, $end " "$take/log"
awk -F, -v start="$room" -v end="$end" -v ticks="$ticks" '
 NR==1 {next}
 NR==2 && $2!=start {exit 1}
 $1!=NR-2 || (NR>2 && ($12<prev || $12>prev+1)) {exit 1}
 {prev=$12}
 END {if (NR!=ticks+1 || $2!=end || ticks%2) exit 1}
' "$take/trace.csv"
start=$(awk -F, 'NR==2 {printf "%.6f", $12/30}' "$take/trace.csv")
duration=$(awk -v ticks="$ticks" 'BEGIN {printf "%.6f", ticks/60}')
echo "$room -> $end  ticks=$ticks  start=$start  duration=$duration  gain=+4dB"
film=$out/$room.mp4
convert "$map" -quality 93 "$out/$room.webp"
ffmpeg -loglevel error -y -threads 2 -ss "$start" -i "$take/full.avi" -t "$duration" \
 -vf 'scale=in_range=full:out_range=tv:out_color_matrix=bt709,format=yuv420p' -colorspace bt709 \
 -c:v libx264 -crf 17 -threads 3 -preset veryfast -maxrate 4050k -bufsize 4M -g 60 \
 -c:a aac -af volume=4dB -b:a 160k -movflags +faststart "$film"
for i in "${!shots[@]}"; do
 ffmpeg -loglevel error -y -threads 2 -ss "${shots[i]}" -i "$film" -frames:v 1 -quality 93 "$out/$room-$i.webp"
done
# Histogram length varies. Check the actual delivery tracks, not the tail of
# ffmpeg's progress log, and flag silent or truncated captures.
ffmpeg -nostats -hide_banner -i "$film" -vn -af volumedetect -f null - 2>&1 |
 awk '/mean_volume:|max_volume:/ {print} /max_volume:/ {audible=($(NF-1)+0 > -90)} END {if (!audible) exit 1}'
ffprobe -v error -show_entries stream=codec_name,width,height,r_frame_rate,duration,nb_frames,channels,sample_rate -of csv=p=0 "$film"
test "$(ffprobe -v error -select_streams v:0 -show_entries stream=nb_frames -of csv=p=0 "$film")" = "$((ticks/2))"
sha256sum "$take/route.json" "$take/trace.csv" "$take/full.avi" "$film"
# Compact evidence for the in-repo checks. The phone review keeps the full 720p take.
ffmpeg -loglevel error -y -threads 2 -i "$film" -vf scale=768:432 -c:v libx264 -preset veryfast -threads 2 -crf 26 \
 -c:a aac -b:a 96k -movflags +faststart "$proof/$room-live.mp4"
cp "$out/$room-2.webp" "$proof/$room-camera.webp"
