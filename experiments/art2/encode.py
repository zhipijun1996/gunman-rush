"""Encode the A2 take, then align both takes in a single mobile video."""
import argparse
import importlib.util
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "build/art2"
spec = importlib.util.spec_from_file_location("export15", ROOT / "experiments/art15/encode.py")
helper = importlib.util.module_from_spec(spec)
spec.loader.exec_module(helper)
helper.OUT = ROOT / "build"


def sync():
    clips = [ROOT / "build/art15/v4/film/rescue.mp4", OUT / "film/rescue.mp4"]
    args = ["ffmpeg", "-v", "error", "-y", "-filter_complex_threads", "2"]
    graph = []
    for i, label in enumerate(["A1.5", "A2"]):
        args.extend(["-threads", "1", "-i", str(clips[i])])
        graph.append(f"[{i}:v]scale=800:450:flags=area,drawtext=font=DejaVu Sans:"
                     f"text={label}:fontsize=19:x=13:y=12:fontcolor=white:"
                     f"box=1:boxcolor=black@0.60:boxborderw=6[v{i}]")
    graph.append("[v0][v1]vstack=inputs=2[v]")
    subprocess.run(args + ["-filter_complex", ";".join(graph), "-map", "[v]", "-an",
                           "-c:v", "libx264", "-threads", "3", "-preset", "veryfast",
                           "-g", "60", "-crf", "19", "-maxrate", "3900k", "-bufsize",
                           "5900k", "-pix_fmt", "yuv420p", "-movflags", "+faststart",
                           str(OUT / "sync.mp4")], check=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--follow", action="store_true", help="Fresh film directory only")
    parser.add_argument("--sync", action="store_true", help="Only create the comparison")
    args = parser.parse_args()
    if args.sync:
        sync()
    else:
        helper.encode("art2", args.follow)
