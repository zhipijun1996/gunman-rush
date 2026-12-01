"""Capture the two-thumb P07 replay and the native second-wave survey."""
import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    repo = Path(__file__).resolve().parents[3]
    parser.add_argument("--project", type=Path, default=repo / "production")
    parser.add_argument("--runner", type=Path, default=repo / "tools/godot.sh")
    parser.add_argument("--work", type=Path, required=True, help="Temporary capture and isolated profile directory")
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--pack-existing", action="store_true", help="Encode previously captured route.avi, room.png and p07-events.json")
    args = parser.parse_args()
    work, output = args.work.resolve(), args.output.resolve()
    work.mkdir(parents=True, exist_ok=True)
    output.mkdir(parents=True, exist_ok=True)
    fps = 30
    common = ["bash", str(args.runner.resolve()), "--path", str(args.project.resolve()),
              "--audio-driver", "Dummy", "--rendering-method", "gl_compatibility",
              "--resolution", "1280x720", "--fixed-fps", str(fps)]
    raw = work / "route.avi"
    env = dict(os.environ, GUNMAN_DATA_HOME=str(work / "profile"), P07_REPLAY_OUTPUT=str(work))
    if not args.pack_existing:
        subprocess.run(common + ["--write-movie", str(raw), "--script", "res://tests/plains_p07.gd",
                                 "--", "--pictures"], env=env, check=True)
        subprocess.run(common + ["--script", "res://tests/p07_arena_overview.gd"], env=env, check=True)
    events = {row["key"]: row for row in json.loads((work / "p07-events.json").read_text())}
    required = ["approach", "forecourt", "lock", "first_wave", "second_wave", "crossfire", "contested_landing", "board", "shuttle", "gunner_bank",
                "arena_open", "cleared", "station", "returned"]
    frames = [events[key]["movie_frame"] for key in required]
    if frames != sorted(frames) or events["contested_landing"]["hp"] > events["crossfire"]["hp"]:
        raise ValueError("Capture is missing ordered arena play or consistent health during the contested fallback")
    start, end = frames[0], frames[-1] + 10
    seconds = (end - start) / fps
    video_kbps = min(1500, int(22500 / seconds) - 80)
    filtering = (f"[0:v]trim=start_frame={start}:end_frame={end},setpts=PTS-STARTPTS,scale=960:-2[v];"
                 f"[0:a]atrim=start={start/fps:.8f}:end={end/fps:.8f},asetpts=PTS-STARTPTS[a]")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(raw), "-filter_complex", filtering,
                    "-map", "[v]", "-map", "[a]", "-c:v", "libx264", "-preset", "fast", "-threads", "2",
                    "-b:v", f"{video_kbps}k", "-maxrate", f"{video_kbps + 200}k", "-bufsize", f"{video_kbps * 2}k",
                    "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "68k", "-movflags", "+faststart",
                    str(output / "P07.mp4")], check=True)
    shutil.copyfile(work / "room.png", output / "P07.png")
    print(f"P07 {seconds:.2f} s, {output / 'P07.mp4'}, {output / 'P07.png'}")


if __name__ == "__main__":
    main()
