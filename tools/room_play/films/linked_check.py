"""Validate room transitions, input and view continuity. Encode all cuts from the same take."""
import argparse
from pathlib import Path
from fractions import Fraction
from hashlib import sha256
import json
import re
import subprocess
import time

from linked_docs import validate
from check import check
from linked import digest, read, write


def inspect(tape):
    rows = tape["rows"]
    changes = []
    timeline = []
    prior = {}
    keys = ("room","view","crossing","coins","hp","wave","sealed","cleared")
    for i, row in enumerate(rows):
        check(i == row["t"] and row["hp"] > 0, i)
        if row["room"] != prior.get("room"):
            changes.append((i,row["room"]))
        diff = {k:v for k,v in row.items() if k in keys and v != prior.get(k)}
        if diff or row["events"]:
            timeline.append(dict(tick=i,seconds=round(i/60,4),events=row["events"],**diff))
        prior = row
    check([r for _,r in changes] == ["P05","P06","P07","P06","P05"], changes)
    check(rows[0]["entry"]=="d004" and rows[0]["gun"] and rows[0]["coins"]==0, rows[0])
    check(rows[-1]["entry"]=="d005" and rows[-1]["coins"]==70 and rows[-1]["floor"], rows[-1])
    check(all(any(row.get("wave")==n and row["sealed"] for row in rows) for n in [1,2]), "two waves")
    check(any(row.get("cleared") and row["wave"]==2 for row in rows), "arena clear")
    check(sum(1 for ev in timeline if ev.get("crossing"))==4, "seam count")
    swaps = [[e["tick"],"F6",e["view"]=="geometry"] for e in timeline if e["tick"] and "view" in e]
    check(tape["inputs"] and len(swaps)==12 and swaps==tape["swaps"], swaps)
    check({rows[t]["room"] for t,_,enabled in swaps if enabled}=={"P05","P06","P07"}, swaps)
    return timeline,changes


# Force independent chapter starts on the two observed P07 transitions. The
# completed trace must agree before we accept the files or publish the report.
CUTS = (601,1481)
COLOR = "scale=in_range=full:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709,format=yuv420p"
FF = ["ffmpeg","-v","error","-xerror","-n","-filter_complex_threads","2","-filter_threads","2","-threads","1"]


def encode(base, path, commands):
    # Accept a completed take or follow one while Godot is still writing. Feed
    # only closed images. Match every byte against the final source manifest.
    cmd = FF + ["-framerate","30","-f","image2pipe","-c:v","mjpeg","-i","-","-vf",COLOR,"-an",
          "-c:v","libx264","-threads","2","-preset","veryfast","-crf","16","-bf","0","-colorspace",
          "bt709","-color_primaries","bt709","-color_trc","bt709","-movflags","+faststart",
          "-force_key_frames",f"expr:eq(n,{CUTS[0]})+eq(n,{CUTS[1]})",str(path)]
    commands.append(cmd)
    sent = {}
    with subprocess.Popen(cmd,stdin=subprocess.PIPE) as proc:
        deadline = time.monotonic()+240
        while True:
            name = f"raw/{len(sent):05}.jpg"
            if not (base/f"raw/{len(sent)+1:05}.jpg").exists():
                if not (base/"complete.json").exists():
                    if (base/"exit.json").exists() and read(base/"exit.json"):
                        raise ValueError("Failed recording")
                    check(time.monotonic()<deadline, "Stalled recording")
                    time.sleep(.3)
                    continue
                if not (base/name).exists(): break
            data = (base/name).read_bytes()
            proc.stdin.write(data)
            sent[name] = sha256(data).hexdigest()
            deadline = time.monotonic()+240
    check(proc.returncode==0, "Encoding failed")
    return sent


def probe(path, n, commands):
    data = path.read_bytes()
    check(0 < data.index(b"moov") < data.index(b"mdat"), path)
    cmd = ["ffprobe","-v","error","-show_entries","packet=pts,duration,data_hash,flags:stream",
           "-show_data_hash","sha256","-of","json",str(path)]
    commands.append(cmd)
    info = json.loads(subprocess.check_output(cmd))
    stream, = info["streams"]
    check(stream["codec_name"]=="h264" and stream["pix_fmt"]=="yuv420p", path)
    check((stream["width"],stream["height"])==(960,540) and not stream.get("side_data_list"), path)
    packets = info["packets"]
    t = Fraction(stream["time_base"])
    check(len(packets)==n and stream["avg_frame_rate"]=="30/1" and "K" in packets[0]["flags"], path)
    check(t*stream["duration_ts"]==Fraction(n,30), path)
    for i, packet in enumerate(packets):
        check(t*packet["pts"]==Fraction(i,30) and t*packet["duration"]==Fraction(1,30), (path,i))
    return stream,[p["data_hash"] for p in packets]


def transcode(base, media):
    media.mkdir(exist_ok=True)
    full = media/"linked.mp4"
    commands = []
    sent = encode(base,full,commands)
    check(read(base/"complete.json") and read(base/"exit.json")==0, "No complete recording")
    validate(base)
    hashes = read(base/"hashes.json")
    for name, sha in hashes.items():
        check(digest(base/name)==sha, name)
    check(sent=={k:v for k,v in hashes.items() if k.startswith("raw/")}, "Stale frames")
    tape = read(base/"trace.json")
    timeline, changes = inspect(tape)
    n = len(tape["rows"])//2
    a,b = CUTS
    check((changes[2][0]//2,changes[3][0]//2)==CUTS, "Unexpected chapter boundaries")
    split = FF + ["-i",str(full),"-map","0:v","-c","copy","-f","segment","-segment_frames",f"{a},{b}",
                  "-segment_start_number","1","-reset_timestamps","1","-segment_format_options",
                  "movflags=+faststart",str(media/"linked-%d.mp4")]
    commands.append(split)
    subprocess.run(split,check=True)
    cmd = FF + ["-framerate","30","-i",str(base/"raw/%05d.jpg"),"-threads","1","-i",str(full),
                "-filter_complex",f"[0:v]{COLOR}[ref];[1:v][ref]psnr=stats_file=-","-f","null","-"]
    commands.append(cmd)
    stats = subprocess.check_output(cmd)
    quality = [float(x) for x in re.findall(rb"psnr_avg:([0-9.]+|inf)",stats)]
    check(len(quality)==n and min(quality)>30, ("Frame mismatch",len(quality)))
    results = {}
    for suffix,start,end in [("",0,n),("-1",0,a),("-2",a,b),("-3",b,n)]:
        path = media/f"linked{suffix}.mp4"
        stream,packets = probe(path,end-start,commands)
        if not suffix:
            original = packets
        else:
            check(packets==original[start:end], "Different H.264 packets")
        results[path.name] = dict(sha256=digest(path),bytes=path.stat().st_size,stream=stream,
            first_frame=start,end_exclusive=end,start_seconds=start/30,end_seconds=end/30,
            min_psnr_db=min(quality[start:end]),pts_exact=True,faststart=True)
        print(path,end-start,results[path.name]["sha256"],flush=True)
    write(media/"linked-check.json",dict(version=read(base/"version.json"),originals=digest(base/"hashes.json"),
          verifier=digest(Path(__file__)),trace=digest(base/"trace.json"),ticks=n*2,frames=n,hz=60,step=2,
          audio=False,seconds=n/30,room_changes=changes,timeline=timeline,movies=results,exit_code=0,
          commands=commands,identical_chapter_packets=True,complete=True))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("take",type=Path)
    parser.add_argument("media",type=Path)
    args = parser.parse_args()
    transcode(args.take.resolve(),args.media.resolve())
