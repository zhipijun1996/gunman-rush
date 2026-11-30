"""Keep the original movie clock and audio; remove only setup and shutdown frames."""
import argparse
import json
import re
import subprocess
from pathlib import Path

side_rooms = {"P05", "P16", "P17", "P19", "P20"}
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("room", choices=["P01", "P02", "P03", "P04", "P06", "SHOP", *sorted(side_rooms)])
parser.add_argument("movie", type=Path)
parser.add_argument("log", type=Path)
parser.add_argument("folder", type=Path)
parser.add_argument("--low", action="store_true", help="export the separate P01 first-visit drainage route")
parser.add_argument("--niche", action="store_true", help="take the P04 bridge cellar and return trip")
parser.add_argument("--briar", action="store_true", help="show damage, local retry and the P19/P20 return")
parser.add_argument("--fragment", action="store_true", help="take the P16 life fragment and walk away")
parser.add_argument("--high-road", action="store_true", help="continue from the forest return up to P06 and back")
parser.add_argument("--descent", action="store_true", help="take the P05 western slope back into the forest")
parser.add_argument("--mill", choices=["road", "cargo", "tower", "roots"], help="select a P06 mill route")
args = parser.parse_args()
if bool(args.mill) != (args.room == "P06"):
    parser.error("P06 requires a mill route")
if args.descent and (args.room != "P05" or args.high_road):
    parser.error("The western descent is a separate P05 take")
if args.high_road and args.room != "P05":
    parser.error("The forest fork and the town road are in P05")
if args.fragment and args.room != "P16":
    parser.error("The life-fragment take is in P16")
if args.briar and args.room != "P19":
    parser.error("The tailrace brambles are in P19")
if args.niche and args.room != "P04":
    parser.error("The old road niche is in P04")
if args.low and args.room != "P01":
    parser.error("The lower route starts in P01")
text = args.log.read_text()
success = "P04_REVIEW failures=0" if args.room == "P04" else f"V29_PLAY {args.room} failures=0"
if args.room in side_rooms:
    success = f"SIDE_PLAY {args.room} failures=0"
if args.mill:
    success = f"P06 REVIEW {args.mill} failures=0"
if args.room == "SHOP":
    success = "SHOP_PLAY N02 failures=0"
if success not in text or "Done recording movie" not in text:
    parser.error("The room route or recording did not finish")
events = {name: (int(frame), room) for name, frame, room in re.findall(
    r"^V29_FRAME (\w+) (\d+) (\w+) ", text, re.M)}
marks = {name: frame for name, (frame, _) in events.items()}
if args.room in side_rooms:
    parent = {"P05":"P04", "P16": "P02", "P17": "P04", "P19": "P02", "P20": "P19"}[args.room]
    expected = (("approach", parent), ("decision", args.room), ("returned", parent))
    if args.room == "P05":
        expected = (("approach", "P04"), ("decision", "P05"), ("briar_approach", "P05"),
                    ("box_empty", "P05"), ("briar_hit", "P05"), ("briar_retry", "P05"),
                    ("forest_patrol", "P05"), ("patrol_cleared", "P05"), ("root_route", "F01"),
                    ("root_attempt", "F01"), ("forest_return", "P05"), ("return_beam", "P05"), ("pass_choice", "P05"),
                    ("launch_shelf", "P05"), ("north_road", "P06"), ("upper_return", "P05"), ("fork_return", "P05"),
                    ("old_road_return", "P04"))
    if args.descent:
        expected = (("descent_start", "P05"), ("west_slope", "P05"), ("west_apron", "P05"), ("descent_end", "F01"))
    if args.briar:
        expected = (("thorn_hit", "P19"), ("near_retry", "P19"), ("lower_berth", "P20"), ("return_sill", "P19"))
    for mark, room in expected:
        if events.get(mark, (None, None))[1] != room:
            parser.error(f"Expected the {mark} marker to occur in {room}")
mill_marks = {
    "road": ("P05", "boardwalk", "P07"),
    "cargo": ("P06", "freight_coins", "P06"),
    "tower": ("P06", "crown", "P06"),
    "roots": ("P06", "root_hang", "F16"),
}
if args.mill:
    origin, cover_mark, destination = mill_marks[args.mill]
    for name, room in (("start", origin), (cover_mark, "P06"), ("end", destination)):
        if events.get(name, (None, None))[1] != room:
            parser.error(f"Expected {name} in {room}")
start_name, cover_name, end_name = {
    "P06": ("start", "boardwalk", "end"),
    "SHOP": ("shop_arrival", "item_raised", "shop_end"),
    "P01": ("wake", "loft_view", "high_arrival"),
    "P02": ("field", "bell", "well_return"),
    "P03": ("ravine", "hoist", "old_road"),
    "P04": ("arrival", "launch_rail", "west_arrival"),
    **dict.fromkeys(side_rooms, ("approach", "decision", "returned")),
}[args.room]
if args.low:
    start_name, cover_name, end_name = "gun", "ditch_floor", "low_arrival"
movie_name = f"{args.room}-low" if args.low else f"{args.room}-play"
cover_name_out = f"{args.room}-low-cover" if args.low else f"{args.room}-cover"
if args.mill:
    cover_name = cover_mark
    movie_name = f"P06-{args.mill}"
    cover_name_out = f"{movie_name}-cover"
if args.room == "P05":
    start_name, cover_name, end_name = "approach", "decision", "forest_return"
    cover_name_out = "P05-play-cover"
    if args.high_road:
        start_name, cover_name, end_name = "forest_return", "high_road", "old_road_return"
        movie_name, cover_name_out = "P05-high", "P05-high-cover"
    elif args.descent:
        start_name, cover_name, end_name = "descent_start", "west_slope", "descent_end"
        movie_name, cover_name_out = "P05-descent", "P05-descent-cover"
if args.fragment:
    start_name, cover_name, end_name = "fragment_approach", "item_raised", "fragment_walk"
    movie_name, cover_name_out = "P16-fragment", "P16-fragment-cover"
if args.room == "SHOP":
    movie_name, cover_name_out = "SHOP-purchase", "SHOP-purchase-cover"
if args.niche:
    start_name, cover_name, end_name = "grass_distant", "grass_open", "return_road"
    movie_name = "P04-niche"
    cover_name_out = "P04-niche-cover"
if args.briar:
    start_name, cover_name, end_name = "briar_start", "thorn_hit", "briar_end"
    movie_name, cover_name_out = "P19-briar", "P19-briar-cover"
start, cover, end = [marks[key] for key in (start_name, cover_name, end_name)]
if (args.room == "P04" and not args.niche) or args.room in side_rooms:
    # Sample the settled pose before the next thumb press, while the reward is still visible.
    cover -= 2
raw = subprocess.check_output(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
                               "stream=r_frame_rate,nb_frames", "-of", "json", str(args.movie)])
stream = json.loads(raw)["streams"][0]
num, denom = map(int, stream["r_frame_rate"].split("/"))
fps = num / denom
# P04 has a six-frame settled hold before the next real doorway or shell shutdown.
last_hold = .20 if args.room == "P04" or args.room in side_rooms else .60
if args.mill:
    last_hold = 0  # Each P06 take already has a deliberate real-time hold.
end = min(int(stream["nb_frames"]), end + round(fps * last_hold))
if not 0 <= start < cover < end:
    parser.error(f"Unexpected frame order: {start}, {cover}, {end}")
# trim rather than seek in the player. Both streams have the same source timebase.
base = ["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", str(args.movie)]
# Limit bandwidth for the two longer mobile reviews.
rate_control = ["-crf", "24"]
if args.room in side_rooms or args.room == "SHOP" or args.mill:
    # Longer returns share the same 3 MB review-page budget as short one-room takes.
    length = (end - start) / fps
    kbps = min(1650, int(2_850_000 * 8 / length / 1000) - 120)
    if kbps <= 0:
        parser.error("The room take is too long for the review-page media budget.")
    rate_control += ["-maxrate", f"{kbps}k", "-bufsize", f"{kbps}k"]
elif args.room == "P04" and not args.niche:
    rate_control += ["-maxrate", "1170k", "-bufsize", "1250k"]
elif args.room in {"P01", "P03", "P04"}:
    rate_control += ["-maxrate", "1550k", "-bufsize", "1800k"]
subprocess.run(base + ["-vf", f"trim=start_frame={start}:end_frame={end},setpts=PTS-STARTPTS",
                       "-af", f"atrim=start={start/fps}:end={end/fps},asetpts=PTS-STARTPTS",
                       "-threads", "2", "-c:v", "libx264", *rate_control, "-preset", "veryfast",
                       "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "96k", "-movflags", "+faststart",
                       str(args.folder / f"{movie_name}.mp4")], check=True)
def save_frame(frame, output, extra):
    filters = ["-vf", f"select=eq(n\\,{frame})", "-frames:v", "1", "-threads", "1"]
    subprocess.run(base + filters + extra + [str(output)], check=True)


poster = {"P05":"forest_patrol", "P16": "box_burst", "P17": "item_raised", "P19": "lower_enemy", "P20": "item_raised"}.get(args.room)
if args.briar:
    poster = "thorn_hit"
elif args.fragment:
    poster = "item_raised"
elif args.high_road:
    poster = "pass_choice"
elif args.descent:
    poster = "west_slope"
save_frame(marks[poster] if poster else cover, args.folder / f"{cover_name_out}.jpg", ["-q:v", "2"])
if args.room == "P04" and not args.niche:
    save_frame(cover, args.folder / "P04-launch_rail.png", [])
    save_frame(marks["guardrail"]-2, args.folder / "P04-guardrail.png", [])
if args.room in side_rooms:
    # Keep the route decision as a separate still from the feature selected for the poster.
    if not args.briar and not args.fragment and not args.high_road and not args.descent:
        save_frame(cover, args.folder / f"{args.room}-decision.png", [])
    if (args.folder / f"{movie_name}.mp4").stat().st_size > 3_000_000:
        parser.error("Side-room MP4 exceeds the 3 MB review-page media budget.")
print(f"{args.room}: recorded frames {start}..{end}, {(end-start)/fps:.2f}s at {fps:g} frames/s")
