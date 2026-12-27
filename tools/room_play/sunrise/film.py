"""Record the production world replay from the project root. Ticks start at 0.

Use --verify OUTPUT to check a completed take. See README.md for examples.
"""
import argparse, fcntl, hashlib, itertools, json, os, re, shlex, shutil, subprocess, sys, time, traceback
from fractions import Fraction
from pathlib import Path
from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = Path(os.environ.get('SUNRISE_ROOT','/dev/shm/dawn22')).expanduser().resolve()
ROOM = Path('tools/room_play')
GAME = Path('production')
ATLAS = {'P01','P02','P03','P04','P05','P06','P07','P12','P13','P16','P17','P19','P20'}

def require(ok, detail):
    if not ok: raise ValueError(detail)

def digest(p):
    with p.open('rb') as f: return hashlib.file_digest(f,'sha256').hexdigest()

def read(p): return json.loads(p.read_bytes())

def write(p, data):
    with p.open('x') as f: json.dump(data,f,indent=2,ensure_ascii=False)

def run(log, cmd, env=None):
    start = time.monotonic()
    with log.open('xb') as f:
        proc = subprocess.run(cmd,env=env,stdout=f,stderr=subprocess.STDOUT,timeout=3600)
    command = shlex.join(map(str,cmd))
    with (out/'commands.log').open('a') as f:
        print(log.relative_to(out),proc.returncode,round(time.monotonic()-start,3),command,file=f)
    proc.check_returncode()
    return log.read_text()

def source(args):
    files = [HERE/'film.py',HERE/'watch.gd',args.keys]
    if args.touch: files.append(ROOM/'p08/capture.gd')
    if args.save: files.append(args.save)
    if args.source:
        files.append(args.source)
    else:
        for p in GAME.rglob('*'):
            if len(p.parts)>2 and '.godot' in p.parts and p.parts[2] not in ('uid_cache.bin','global_script_class_cache.cfg','imported'): continue
            if p.is_file(): files.append(p)
    hashes = {str(p):digest(p) for p in sorted(files)}
    return ''.join(f'{h}  {p}\n' for p,h in hashes.items())

def check(phase):
    require(digest(out/'source.sha256')==source_hash,'Modified source list')
    if args.source:
        run(out/(phase+'.lock.log'),['sha256sum','--quiet','-c',args.source])
    run(out/(phase+'.log'),['sha256sum','--quiet','-c',out/'source.sha256'])

def check_engine_log(path, log):
    # Godot may return zero after a rendering error. Trace codes use --allow-error separately.
    for number,line in enumerate(log.splitlines(),1):
        line = re.sub(r'\x1b\[[0-9;]*m','',line).strip()
        if re.match(r'(?i)(?:script )?warning\s*:',line): continue
        if re.search(r'(?i)\b(?:error|err_\w+|failed|crash(?:ed)?|fatal|panic)\b(?!")',line):
            raise ValueError(f'{path}:{number}: {line}')
    require('4.7.2.' in log,(path,'Missing Godot 4.7.2 banner'))

def driver(tag, plan=None):
    main = 'res://game/room_play/run.gd'
    host = 'host' if args.touch else 'stage'
    if args.touch: main = str((ROOM/'p08/capture.gd').resolve())
    directory = out/tag
    directory.mkdir()
    options = dict(DISPLAY=args.display,LIBGL_ALWAYS_SOFTWARE='1',LP_NUM_THREADS='2',MESA_SHADER_CACHE_DISABLE='true',
                   DAWN22_DIR=str(directory))
    for name in ('HOME','TMPDIR','XDG_CONFIG_HOME','XDG_DATA_HOME','XDG_CACHE_HOME'):
        d = directory/name
        d.mkdir()
        options[name] = str(d)
    env = {**os.environ,**options}
    write(directory/'environment.json',options)
    trace = directory/'trace.json'
    cmd = ['godot','--fixed-fps','60','--resolution',args.size,'--path',GAME]
    if plan:
        write(directory/'schedule.json',plan)
        (directory/'frames').mkdir()
        bridge = directory/'run.gd'
        bridge.write_text(f'''extends {json.dumps(main,ensure_ascii=False)}
func _start() -> void:
\tsuper._start()
\tif not {host} or not {host}.active or not record: return
\trecord.process_mode = Node.PROCESS_MODE_ALWAYS
\tvar observer = preload({json.dumps(str(out/'watch.gd'),ensure_ascii=False)}).new()
\t{host}.add_child(observer)
\tobserver.attach({host})
''')
        main = bridge
        cmd += ['--display-driver','x11','--rendering-driver','opengl3','--disable-vsync','--audio-driver','Dummy']
    else:
        cmd += ['--headless']
    cmd += ['--script',main,'--']
    if args.touch:
        cmd += [keys,trace,'',args.room,args.edge,str(args.save.resolve()) if args.save else '',args.slot]
    else:
        cmd += [args.room,args.edge,keys,trace,'world','capture',*args.flags]
    print(tag,args.room,args.edge,args.flags,flush=True)
    log = run(directory/'godot.log',cmd,env)
    check_engine_log(directory/'godot.log',log)
    if plan: require('llvmpipe' in log, 'Software renderer not found')
    if args.touch: require('P08_TRACE_COMPLETE' in log,'P08 driver incomplete')
    require(trace.is_file(),trace)
    if plan and trace.read_bytes() != baseline.read_bytes():
        other = read(trace)
        for i,(a,b) in enumerate(itertools.zip_longest(rows,other)):
            if a != b: raise ValueError(('First trace mismatch',tag,i,a,b))
        raise ValueError(('Trace JSON byte mismatch',tag))
    return trace,[json.loads(s[4:]) for s in log.splitlines() if s.startswith('MAP ')]

def route_of(rows):
    return [r for r,_ in itertools.groupby(row['room'] for row in rows)]

def schedule():
    clips = []
    for raw in args.clip or ([] if args.stills else [f'0:{total}']):
        start,end = raw.split(':')
        start,end = int(start or 0),int(end or total)
        require(0 <= start < end <= total and not start%2,raw)
        require(not clips or start >= clips[-1][1],raw)
        clips.append([start,end])
    video = {t for start,end in clips for t in range(start,end,2)}
    samples = set()
    if args.samples == 'auto':
        for room in dict.fromkeys(route):
            eligible = [i for i,r in enumerate(rows) if i%2==0 and r['room']==room and not r['crossing'] and (not clips or i in video)]
            if eligible:
                samples.update(eligible[len(eligible)*k//6] for k in [1,3,5])
        for start,end in clips: samples.update([start, (end-1)//2*2])
    elif args.samples != 'none':
        samples = {int(t) for t in args.samples.split(',')}
        require(all(0<=t<total for t in samples),samples)
    maps,extra = {},{}
    names = set()
    targets = list(dict.fromkeys(route)) if args.maps == 'all' else args.maps.split(',') if args.maps else []
    atlas = ATLAS | args.atlas
    for target in targets:
        room,_,at = target.replace('@',':').partition(':')
        if room.isdecimal():
            at = room
            room = rows[int(at)]['room']
        eligible = [i for i,r in enumerate(rows) if r['room']==room and not r['crossing']]
        require(eligible,('No stable visit',room))
        if at:
            t = int(at)
        else:
            valid = [i for i in eligible if not rows[i].get('paused') and not rows[i].get('interior') and not rows[i].get('menu')]
            valid = valid or eligible
            free = [i for i in valid if i not in video and i not in samples]
            # Choose the longest stable visit before reserving a separate draw.
            visits = [list(g) for _,g in itertools.groupby(enumerate(valid),key=lambda p:p[1]-p[0])]
            chosen = [i for _,i in max(visits,key=len)]
            if room in atlas and free:
                chosen = [i for i in chosen if i not in video and i not in samples] or free
            t = chosen[len(chosen)//2]
        require(t in eligible and str(t) not in maps and str(t) not in extra,('Invalid map target',target))
        name = room.lower()+'.png'
        if name in names: name = f'{room.lower()}-{t:06}.png'
        names.add(name)
        wide = dict(name=name,room=room,atlas=room in atlas,custom=room in args.atlas)
        # Legacy widening changes scenery state that may stay frozen while paused.
        # Keep those map draws out of the follow pass, even between video frames.
        separate = wide['atlas'] and (t in video or t in samples or
                                      (not wide['custom'] and bool(video or samples)))
        group = extra if separate else maps
        group[str(t)] = wide
    requested = {m['room'] for m in [*maps.values(), *extra.values()]}
    require(args.atlas<=requested,('Missing --maps target for --atlas',args.atlas-requested))
    require(video or samples or maps or extra,'Nothing requested')
    plan = dict(clips=clips,samples={str(t):rows[t]['room'] for t in sorted(samples)},maps=maps,long_edge=args.long_edge)
    return plan,extra,video|samples

def probe_args(movie):
    return ['ffprobe','-v','error','-threads','2','-show_entries',
        'stream=codec_name,pix_fmt,width,height,start_pts,duration_ts,time_base,avg_frame_rate:frame=pts,duration','-of','json',movie]

def verify_stream(data,n,size):
    stream, = data['streams']
    require([stream[k] for k in ['codec_name','pix_fmt','width','height','avg_frame_rate','start_pts']]==['h264','yuv420p',*size,'30/1',0],stream)
    tb = Fraction(stream['time_base'])
    require(tb*stream['duration_ts']==Fraction(n,30) and len(data['frames'])==n,stream)
    for i,frame in enumerate(data['frames']):
        require(tb*frame['pts']==Fraction(i,30) and tb*frame['duration']==Fraction(1,30),(i,frame))
    return stream

def encoding_options(parser):
    parser.add_argument('--preset',choices=['veryfast','medium','slow'],default='veryfast')
    parser.add_argument('--crf',type=int,choices=range(28),default=17)

def encoding(args):
    return dict(preset=args.preset,crf=args.crf)

def encode(index,start,end):
    n = (end-start+1)//2
    stem = 'run' if len(plan['clips'])==1 else f'run-{index:02}'
    movie = out/(stem+'.mp4')
    folder = out/stem
    folder.mkdir()
    for i,t in enumerate(range(start,end,2)):
        (folder/f'{i:06}.jpg').symlink_to(frames/f'{t:06}.jpg')
    original = ['ffmpeg','-v','error','-xerror','-n','-threads','1','-framerate','30','-i',folder/'%06d.jpg']
    conv = 'scale=iw:ih:in_range=full:out_range=limited:in_color_matrix=bt601:out_color_matrix=bt709,format=yuv420p'
    run(folder/'encode.log',original+['-filter_threads','1','-vf',conv,'-color_range','tv','-colorspace','bt709',
             '-color_primaries','bt709','-color_trc','bt709','-an','-c:v','libx264','-threads','2','-preset',args.preset,
             '-crf',str(args.crf),'-pix_fmt','yuv420p','-movflags','+faststart',movie])
    stream = verify_stream(json.loads(run(folder/'probe.json',probe_args(movie))),n,size)
    header = movie.read_bytes()
    require(0<header.index(b'moov')<header.index(b'mdat'),movie)
    stats = run(folder/'psnr.log',original+['-threads','1','-i',movie,'-filter_complex_threads','1','-filter_complex',
             f'[0:v]{conv}[ref];[ref][1:v]psnr=stats_file=-','-f','null','-'])
    scores = [float(x) for x in re.findall('psnr_avg:([0-9.]+|inf)',stats)]
    require(len(scores)==n and min(scores)>28,(len(scores),n,min(scores,default=None)))
    for p in folder.glob('*.jpg'): p.unlink()
    return dict(file=movie.name,from_tick=start,until_tick=end,seconds=n/30,frames=n,exact_pts=True,
                rate='30/1',stream=stream,bytes=movie.stat().st_size,minimum_psnr_db=min(scores),lowest_frame=scores.index(min(scores)))

def capture():
    global keys, total, source_hash, baseline, rows, route, plan, frames, size
    size = list(map(int,args.size.split('x')))
    raw = read(args.keys)
    if isinstance(raw,dict):
        require(raw['entry']==args.edge,'Wrong input door')
        raw = raw['keys']
    total = sum(x[0] for x in raw)
    args.touch = args.touch or bool(args.save or args.slot) or any(x[1].startswith('@') for x in raw)
    require(not (args.touch and args.flags),'P08 touch replay does not accept ability overrides')
    if args.save:
        slot = read(args.save)['profile_id']
        require(not args.slot or args.slot==slot,'Wrong save slot')
        args.slot = slot
        shutil.copyfile(args.save,out/'arrival.json')
    require(not args.slot or re.fullmatch(r'[A-Za-z_][A-Za-z_0-9]{0,47}',args.slot),'Invalid slot')
    keys = out/'input.keys'
    write(keys,raw)
    (out/'source.sha256').write_text(source(args))
    source_hash = digest(out/'source.sha256')
    check('before')
    for source_file in (HERE/'film.py', HERE/'watch.gd'):
        shutil.copyfile(source_file, out/source_file.name)
    metadata = dict(x264=encoding(args),command=shlex.join(['python3','-B',*sys.argv]),cwd=str(Path.cwd()),output_root=str(ROOT),
        version=run(out/'version.log',['git','rev-parse','HEAD']).strip() if Path('.git').exists() else 'snapshot-'+source_hash,
        engine=run(out/'godot-version.log',['godot','--version']).strip(),
        ffmpeg=run(out/'ffmpeg-version.log',['ffmpeg','-version']).splitlines()[0],source_sha256=source_hash,
        source_lock_sha256=digest(args.source) if args.source else None,keys_sha256=digest(args.keys),
        input_sha256=digest(keys),start=args.room,entry=args.edge,flags=args.flags,slot=args.slot,
        save_sha256=digest(args.save) if args.save else None,scripted=True,touch=args.touch,
        size=size,fps=30,physics_hz=60,audio=False,controller='production world',camera='follow HUD',seed=86)
    write(out/'take.json',metadata)
    baseline,_ = driver('headless')
    rows = read(baseline)
    route = route_of(rows)
    require(len(rows)==total and route[0]==args.room,(len(rows),route))
    if args.route: require(route==args.route.split(','),route)
    for i,r in enumerate(rows):
        require(r['t']==i and r['view']=='formal' and (not r.get('error') or r['error'] in args.allow_error),(i,r))
    print('headless OK',total,route,digest(baseline),flush=True)
    plan,extra,expected = schedule()
    trace,maps = driver('live',plan)
    if extra:
        _,others = driver('atlas',dict(clips=[],maps=extra,samples={},long_edge=args.long_edge))
        maps += others
    check('after')
    frames = out/'live/frames'
    require(set(p.name for p in frames.iterdir())=={f'{t:06}.jpg' for t in expected},'Missing or extra follow frame')
    frame_hashes = {}
    for t in sorted(expected):
        jpg = frames/f'{t:06}.jpg'
        with Image.open(jpg) as image:
            require(image.size==tuple(size) and image.format=='JPEG',(jpg,image.size))
        frame_hashes[jpg.name] = digest(jpg)
    write(out/'originals.json',frame_hashes)
    products = [keys,trace,out/'originals.json',out/'source.sha256',out/'take.json']
    samples = out/'samples'
    samples.mkdir()
    for t in map(int,plan['samples']):
        p = frames/f'{t:06}.jpg'
        os.link(p,samples/p.name)
        products.append(samples/p.name)
    targets = {**plan['maps'],**extra}
    require(len(maps)==len(targets) and {str(m['tick']) for m in maps}==set(targets),maps)
    for m in maps:
        t = str(m['tick'])
        require(targets[t]['room']==m['room'] and targets[t]['name']==m['name'],m)
        m['seconds'] = m['tick']/60
        p = out/m['name']
        os.link(out/('atlas' if t in extra else 'live')/p.name,p)
        with Image.open(p) as im:
            require(im.format=='PNG' and im.size==(m['width'],m['height']) and max(im.size)==args.long_edge,m)
            im.load()
            require(any(hi-lo>20 for lo,hi in im.getextrema()[:3]),'Blank '+p.name)
        products.append(p)
    print('recorded',len(frame_hashes),'follow frames',[(m['tick'],m['name']) for m in maps],flush=True)
    events = []
    for i,r in enumerate(rows):
        diff = {k:r.get(k) for k in ('room','entry','crossing','hp','exit','cleared','claimed','paused','interior','menu','error')
                if not i or rows[i-1].get(k)!=r.get(k)}
        if diff or i==total-1: events.append(dict(tick=i,seconds=i/60,changes=diff))
    write(out/'events.json',events)
    movies = [encode(j,*pair) for j,pair in enumerate(plan['clips'],1)]
    products += [out/'events.json',*[out/m['file'] for m in movies]]
    check('final')
    require(all(digest(frames/name)==h for name,h in frame_hashes.items()),'Changed original frame')
    require(read(keys)==raw and digest(keys)==metadata['input_sha256'],'Changed inputs')
    report = dict(**metadata,ticks=total,route=route,maps=maps,clips=movies,completed=True,exit_code=0,
        baseline_equal_bytes=True,trace_sha256=digest(trace),first=rows[0],last=rows[-1],
        samples=[dict(tick=int(t),seconds=int(t)/60,room=room,file=f'samples/{int(t):06}.jpg') for t,room in plan['samples'].items()],
        retained_raw=not args.release,sha256={str(p.relative_to(out)):digest(p) for p in products})
    write(out/'report.json',report)
    evidence = [p for p in out.rglob('*') if p.is_file() and p.parent!=frames and not any(x in p.parts for x in ('HOME','XDG_DATA_HOME','TMPDIR','XDG_CACHE_HOME','XDG_CONFIG_HOME'))]
    with (out/'checks.sha256').open('x') as f:
        for p in sorted(evidence): print(digest(p),' '+str(p.relative_to(out)),file=f)
    if args.release:
        for name in frame_hashes: (frames/name).unlink()
    (out/'DONE').write_text(digest(out/'checks.sha256')+'  checks.sha256\n')
    print('VERIFIED',out,digest(out/'report.json'),flush=True)

def verify(take):
    """Inspect the recorded evidence without running code from the take."""
    for name in ['DONE','checks.sha256']:
        subprocess.run(['sha256sum','--quiet','-c',name],cwd=take,check=True)
    report = read(take/'report.json')
    require(report['completed'] and report['exit_code']==0 and report['baseline_equal_bytes'],take)
    for name,h in report['sha256'].items():
        require(digest(take/name)==h,name)
    traced = (take/'headless/trace.json').read_bytes()
    for tag in ['headless','live','atlas']:
        if tag=='atlas' and not (take/tag).exists(): continue
        path = take/tag/'godot.log'
        check_engine_log(path,path.read_text())
        if tag!='headless': require((take/tag/'trace.json').read_bytes()==traced,tag)
    ticks = report['ticks']
    rows = json.loads(traced)
    require(len(rows)==ticks==sum(r[0] for r in read(take/'input.keys')),ticks)
    require(route_of(rows)==report['route'] and all(r['t']==i and r['view']=='formal' for i,r in enumerate(rows)),'Trace')
    expected = set()
    for clip in report['clips']:
        name = clip['file']
        span = range(clip['from_tick'],clip['until_tick'],2)
        require(len(span)==clip['frames'],name)
        expected.update(span)
        data = json.loads(subprocess.check_output(probe_args(take/name)))
        require(verify_stream(data,len(span),report['size'])==clip['stream'],name)
    originals = read(take/'originals.json')
    for sample in report['samples']:
        expected.add(sample['tick'])
        require(digest(take/sample['file'])==originals[f"{sample['tick']:06}.jpg"],sample)
    require(set(originals)=={f'{t:06}.jpg' for t in expected},'Originals list')
    if report['retained_raw']:
        for name,h in originals.items():
            require(digest(take/'live/frames'/name)==h,name)
    for m in report['maps']:
        row = rows[m['tick']]
        require(m['room']==row['room'] and not row['crossing'],m)
        with Image.open(take/m['name']) as im:
            require(im.size==(m['width'],m['height']),m)
            im.verify()
    print('VERIFIED',take,digest(take/'report.json'))

if __name__=='__main__':
    if sys.argv[1:2]==['--verify']:
        require(len(sys.argv)==3,'--verify requires an output name or path')
        verify((ROOT/sys.argv[2]).resolve())
        sys.exit(0)
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('out',type=Path)
    p.add_argument('room')
    p.add_argument('edge')
    p.add_argument('keys',type=Path)
    p.add_argument('flags',nargs='*')
    p.add_argument('--source',type=Path)
    p.add_argument('--route')
    p.add_argument('--maps',default='')
    p.add_argument('--atlas',default='',help='comma-separated rooms exposing PlayScenery._update_layers(Rect2)')
    p.add_argument('--samples',default='auto')
    p.add_argument('--clip',action='append')
    p.add_argument('--stills',action='store_true')
    p.add_argument('--touch',action='store_true')
    p.add_argument('--save',type=Path)
    p.add_argument('--slot',default='')
    p.add_argument('--long-edge',type=int,default=4000)
    p.add_argument('--display',default=':459')
    p.add_argument('--size',choices=['1280x720','960x540'],default='1280x720')
    encoding_options(p)
    p.add_argument('--allow-error',action='append',default=[])
    p.add_argument('--release',action='store_true',help='drop temporary JPEG sequence only after full verification')
    args = p.parse_args()
    args.atlas = set(args.atlas.split(',')) if args.atlas else set()
    out = (ROOT/args.out).resolve()
    require(out.is_relative_to(ROOT) and out!=ROOT,'Output must be inside '+str(ROOT))
    require(not out.is_relative_to(GAME.resolve()),'Output must be outside the production project')
    require(512<=args.long_edge<=6000 and 0<=args.crf<=27 and not (args.clip and args.stills),'Invalid parameters')
    require(set(args.flags)<=set(['W','H','D','Q','discovered','nocache']),'Unsupported world flags')
    if not args.keys.exists(): args.keys = ROOM/args.keys
    os.umask(0o077)
    ROOT.mkdir(parents=True,exist_ok=True)
    with (ROOT/'camera.lock').open('a') as lock:
        fcntl.flock(lock,fcntl.LOCK_EX)
        out.mkdir(parents=True)
        print('Start',out,flush=True)
        try: capture()
        except BaseException:
            (out/'FAILED').write_text(traceback.format_exc())
            raise
