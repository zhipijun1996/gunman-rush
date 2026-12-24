"""Rate-limited full take for hosts with small per-file limits."""
import argparse
import json
from pathlib import Path
import subprocess

from linked_docs import validate
from linked_check import FF, COLOR, check, read, write, digest, probe, inspect


def transcode(base, media):
    check(read(base/"complete.json") and read(base/"exit.json")==0, "Capture failed")
    validate(base)
    hashes = read(base/"hashes.json")
    for name, sha in hashes.items():
        check(digest(base/name)==sha,name)
    tape = read(base/"trace.json")
    inspect(tape)
    n = len(tape["rows"])//2
    media.mkdir(exist_ok=True)
    path = media/"linked-mobile.mp4"
    cmd = FF + ["-framerate","30","-i",str(base/"raw/%05d.jpg"),"-vf",COLOR,"-an","-c:v","libx264",
        "-threads","3","-preset","veryfast","-crf","19","-maxrate","2850k","-bufsize","5700k",
        "-bf","0","-colorspace","bt709","-color_primaries","bt709","-color_trc","bt709",
        "-movflags","+faststart",str(path)]
    subprocess.run(cmd,check=True)
    commands = [cmd]
    check(path.stat().st_size < 24*1024**2,path)
    stream,_ = probe(path,n,commands)
    decode = ["ffprobe","-v","error","-threads","2","-count_frames","-show_entries",
              "stream=nb_read_frames","-of","json",str(path)]
    commands.append(decode)
    job = subprocess.run(decode,check=True,capture_output=True)
    check(not job.stderr and int(json.loads(job.stdout)["streams"][0]["nb_read_frames"])==n,"Decode failure")
    result = dict(originals=digest(base/"hashes.json"),verifier=digest(Path(__file__)),commands=commands,
          first_frame=0,end_exclusive=n,decoded=n,stream=stream,audio=False,pts_exact=True,
          faststart=True,sha256=digest(path),bytes=path.stat().st_size,exit_code=0,complete=True)
    write(media/"linked-mobile-check.json",result)
    print(path,n,result["bytes"],result["sha256"])


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("take",type=Path)
    parser.add_argument("media",type=Path)
    args = parser.parse_args()
    transcode(args.take.resolve(),args.media.resolve())
