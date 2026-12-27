"""Server-render all original links. Enhancement is optional, even on file URLs."""
from html import escape
from pathlib import Path

HERE = Path(__file__).resolve().parent
ICONS = {
    "left": "M15 5l-7 7 7 7",
    "right": "M9 5l7 7-7 7",
    "close": "M5 5l14 14M5 19L19 5",
    "plus": "M4 12h16M12 4v16",
    "minus": "M4 12h16",
    "expand": "M4 9V4h5m6 0h5v5m0 6v5h-5m-6 0H4v-5",
    "open": "M12 5H5v14h14v-7M11 13l9-9m-6 0h6v6",
    "download": "M12 3v12M6 10l6 6 6-6M4 17v3h16v-3",
    "play": "M7 4l13 8-13 8Z",
    "index": "M4 4h6v6H4zm10 0h6v6h-6zM4 14h6v6H4zm10 0h6v6h-6Z",
    "view": "M8 5H4v4m12-4h4v4M4 15v4h4m8 0h4v-4M12 9v6m-3-3h6",
    "restart": "M5 10a8 8 0 1 1 2 8M5 4v6h6",
    "shrink": "M9 4v5H4m16 0h-5V4M4 15h5v5m6 0v-5h5",
}
MARK = """<svg class="mark" viewBox="0 0 54 44" fill="none" stroke="currentColor" stroke-width="1.5" aria-hidden="true">
<path d="M6 26q9-4 19 0t23 0M1 30q10-4 20 0t28 0M10 34q8-3 16 0t14 1M24 39h6"/>
<path d="M16 22a11 11 0 0 1 22 1M27 2v6M12 9l4 4M42 9l-4 4M6 19l6 1m30 0 6-1"/>
<path d="M19 22c2-10 15-10 16 2z" stroke="none" fill="currentColor"/></svg>"""


def icon(name):
    return f'<svg class="i i-{name}" aria-hidden="true"><use href="#ic-{name}"/></svg>'


def fmt(seconds):
    ms = round(seconds * 1000)
    if ms < 60000:
        return f"{ms / 1000:.3f}".rstrip("0").rstrip(".") + " 秒"
    return f"{ms // 60000:02}:{ms // 1000 % 60:02}.{ms % 1000:03}"


def links(filename, word):
    return (f'<a class="external" href="{filename}" target="_blank" rel="noopener">{word}{icon("open")}</a>'
            f'<a class="tap" aria-label="下载{word}" href="{filename.split("#")[0]}" download>{icon("download")}</a>')


def picture(room, pic, idx, kind):
    w, h = pic["size"]
    title = escape(room["name"]) + (" · 整房" if kind == "maps" else " · 跟随镜头")
    file = pic["file"]
    kind_link = "原图" if not pic.get("encoding") else ("无损图" if pic["encoding"] == "lossless" else "高清图")
    label = "单屏整图" if room["id"] == "P22" else "整房图"
    if kind == "samples":
        label = "跟随帧"
    return f"""<div class="shot" data-idx="{idx}">
<a class="picture" href="{file}" data-image data-kind="{kind_link}" data-preview="{pic['preview']}" aria-label="放大{title}，第 {idx+1} 张">
<img src="{pic['preview']}" alt="{title}" width="{w}" height="{h}" loading="lazy" decoding="async"></a>
<div class="tools"><a class="zoom" data-image href="{file}">{icon("expand")}放大{label}</a>
<span class="dimensions">{w} × {h}</span>{links(file,kind_link)}</div></div>"""


def pictures(room, kind):
    pics = room[kind]
    if not pics:
        return '<p class="empty">本次预览未附跟随帧</p>'
    single = len(pics) == 1
    controls = ""
    if not single:
        controls = f"""<div class="arrows">
<button class="tap" data-step="-1" aria-label="上一张">{icon("left")}</button>
<span class="count"><b>1</b> / {len(pics)}</span>
<button class="tap" data-step="1" aria-label="下一张">{icon("right")}</button></div>"""
    title = (f'{icon("view")}跟随镜头' if kind == "samples" else "整房图")
    head = f'<div class="subhead"><h3>{title}</h3>{controls}</div>' if (kind == "samples" or not single) else ""
    strip = ""
    if kind == "samples" and 2 <= len(pics) <= 6:
        strip = '<div class="strip">' + "".join(
            f'<a href="{p["file"]}" data-pick="{i}" aria-label="第 {i+1} 张跟随帧"><img loading="lazy" decoding="async" src="{p["preview"]}" alt=""></a>'
            for i, p in enumerate(pics)) + '</div>'
    return (f'<section class="gallery {kind}">{head}<div class="shots">'
            + "".join(picture(room, pic, i, kind) for i, pic in enumerate(pics)) + '</div>' + strip + '</section>')


def sample_note(room, data):
    # A report can occur in multiple plan entries with different captions.
    windows = {}
    for part in room["clips"]:
        source = data["takes"][part["take"]]["report"]
        windows.setdefault(source, []).append(data["films"][part["file"]])
    if not windows:
        return ""
    sources = {data["takes"][s["take"]]["report"] for s in room["samples"]}
    if not sources <= windows.keys():
        return '<p class="sample-note">跟拍另含其他场次的画面</p>'
    for sample in room["samples"]:
        source = data["takes"][sample["take"]]["report"]
        if not any(f["from_tick"] <= sample["tick"] < f["until_tick"] for f in windows[source]):
            return '<p class="sample-note">同局跟拍，含短片之外的画面</p>'
    return ""


def clip(part, movies, compact=False, number=0, revisit=False):
    movie = movies[part["file"]]
    lead = (part["tick"] - movie["from_tick"]) / 60
    seconds = part["frame"] / 30
    if part["neighbor"]:
        location = f'从 {part["neighbor"]} {"返回" if revisit else "进入"}'
    elif part["side"]:
        location = f'{part["side"]} 侧起录'
    else:
        location = "房内起始" if part["tick"] else "本房起录"
    note = escape(part["caption"])
    label = f"第 {number} 段" if number else ""
    if revisit and not number:
        label = "同段"
    title = " · ".join(filter(None, (label, note, location)))
    stamp = fmt(lead)
    duration = fmt(movie["frames"] / 30)
    file = part["file"]
    href = f"{file}#t={seconds:.6f}"
    size = f"{movie['bytes']/1_000_000:.1f} MB"
    if compact:
        return (f'<a class="watch" data-film="{file}" data-start="{seconds:.8f}" data-title="从头播放" '
                f'data-size="{size}" data-bytes="{movie["bytes"]}" href="{href}">'
                f'{icon("play")}看实录 <small>· {duration} · 无声</small></a>{links(file, "原片")}')
    timing = f"入房 {stamp}" if lead else f"共 {duration}"
    if not revisit:
        timing += f" · 共 {duration}" if lead else f" · {size}"
    restart = f"入房 {stamp}" if lead else "片首"
    return f"""<div class="clip">
<a class="play" data-film="{file}" data-start="{seconds:.8f}" data-title="{restart}" data-part="{title}" data-size="{size}" data-bytes="{movie['bytes']}" href="{href}">
{icon("play")}<span>{title}<small>{timing}</small></span></a>
{"" if revisit else links(file,"原片")}</div>"""


def article(data, index, group):
    rooms = data["rooms"]
    room = rooms[index]
    rid = room["id"]
    prev, nxt = rooms[index - 1]["id"], rooms[(index+1) % len(rooms)]["id"]
    movies = data["films"]
    shots = room["clips"]
    excerpt = any(movies[p["file"]].get("excerpt") for p in shots)
    if shots:
        # Preserve all chapter targets in manifest order. A return is not a second file.
        files = list(dict.fromkeys(p["file"] for p in shots))
        count = f"<small>· {len(files)} 段</small>" if len(files) > 1 else ""
        seen = set()
        clips = ""
        for part in shots:
            file = part["file"]
            number = files.index(file) + 1 if len(files) > 1 else 0
            clips += clip(part, movies, number=number, revisit=file in seen)
            seen.add(file)
        first = shots[0]
        play = (f'<a class="watch" data-first href="{first["file"]}#t={first["frame"]/30:.6f}">'
                + icon("play") + f'看{"精选" if excerpt else "实录"}{count}</a>')
    else:
        clips = '<p class="empty">本次预览未附实录</p>'
        play = '<span class="empty">暂无实录</span>'
    stage = "本轮新作" if room["new"] else "原作复看"
    single = len(rooms) == 1
    compact = single and not excerpt and len(shots) == 1 and not shots[0]["tick"] and not shots[0]["caption"]
    edition = "单间预览" if single else f'{stage}<b>{group:02}</b>'
    film_rows = "" if compact else f"""<section class="movies">
<div class="subhead"><h3>{icon("play")}原速{"精选" if excerpt else "实录"}</h3><span>30 帧 / 秒 · 无声</span></div>
{clips}</section>"""
    if single:
        dock = clip(shots[0], movies, True) if compact else play
    else:
        dock = f"""
<a class="prev" href="#{prev}" aria-label="上一间 {prev}">{icon("left")}上一间</a>
{play}<a class="next" href="#{nxt}" aria-label="下一间 {nxt}">下一间{icon("right")}</a>"""
    return f"""<article id="{rid}" aria-labelledby="title-{rid}">
<header class="title"><h2 id="title-{rid}"><span>{rid}</span>{escape(room['name'])}</h2>
<div class="edition">{edition}</div></header>
<div class="layout">
{pictures(room,"maps")}
<div class="right">
{pictures(room,"samples")}{sample_note(room, data)}
{film_rows}</div></div>
<nav class="dock" aria-label="{'实录' if single else '房间导航'}"><div>{dock}</div></nav>
</article>"""


def render(data):
    rooms = data["rooms"]
    blocks, contents = [], []
    for fresh, heading in ((True, "本轮新作"), (False, "原作复看")):
        subset = [(i, r) for i, r in enumerate(rooms) if r["new"] == fresh]
        if not subset:
            continue
        group = '<section><h3>' + heading + f' <span>{len(subset)} 间</span></h3><div class="tiles">'
        for n, (idx, r) in enumerate(subset, 1):
            rid = r["id"]
            blocks.append(article(data, idx, n))
            group += (f'<a href="#{rid}"><img loading="lazy" src="{rid}.webp" alt=""><span>'
                      f'<b>{rid}</b>{escape(r["name"])}</span></a>')
        contents.append(group + '</div></section>')
    icons = "".join(f'<symbol id="ic-{k}" viewBox="0 0 24 24"><path d="{v}"/></symbol>' for k, v in ICONS.items())
    single = len(rooms) == 1
    cover = "分段预览" if data["preview"] and not single else "风铃平原"
    menu = "" if single else f"""<details id="index"><summary>{icon("index")}目录<span>{len(rooms)}</span>{icon("close")}</summary>
<div class="menu"><div>{"".join(contents)}</div></div></details>"""
    featured = ""
    for room in rooms:
        for index, part in enumerate(room["clips"]):
            if part.get("feature"):
                href = f'{part["file"]}#t={part["frame"]/30:.6f}'
                title = escape(part["caption"])
                featured = (f'<a id="featured" data-room="{room["id"]}" data-index="{index}" href="{href}">'
                            f'{icon("play")}{title}短片</a>')
    return f"""<!doctype html>
<html lang="zh-CN">
<head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<link rel="icon" href="data:,">
<meta name="theme-color" content="#101f25"><meta name="color-scheme" content="dark">
<title>晨潮 · 风铃平原</title>
<style>{(HERE/"folio.css").read_text()}</style>
</head>
<body class="{'solo' if single else 'folio'}">
<svg width="0" height="0" class="symbols" aria-hidden="true">{icons}</svg>
<header class="mast"><div class="bar">
<h1>{MARK}晨潮<span>{cover}</span></h1>
{featured}{menu}</div></header>
<main>{"".join(blocks)}</main>
<dialog id="light" aria-label="全屏图片">
<div class="line">
<button class="tap" aria-label="关闭" data-close>{icon("close")}</button>
<div class="jump"><button class="tap" id="before" aria-label="上一张">{icon("left")}</button>
<b id="label"></b><button class="tap" id="after" aria-label="下一张">{icon("right")}</button></div>
<button class="tap" aria-label="全屏" data-full>{icon("expand")}</button></div>
<div id="stage"><img alt="" id="art" draggable="false"><span id="loading" role="status"></span>
<button class="tap" id="restore" aria-label="退出全屏">{icon("shrink")}</button></div>
<div class="line tools"><div class="scale">
<button class="tap" id="less" aria-label="缩小">{icon("minus")}</button>
<button id="fit" aria-label="适配整图">100%</button>
<button class="tap" id="more" aria-label="放大">{icon("plus")}</button>
</div>{links("#","原图")}</div>
</dialog>
<dialog id="cinema" aria-label="原速实录">
<div class="line"><button class="tap" aria-label="关闭" data-close>{icon("close")}</button><b id="movie-name"></b><select id="chapters" aria-label="切换实录片段" hidden></select>
<button class="tap" aria-label="全屏" data-full>{icon("expand")}</button></div>
<div class="screen"><video playsinline muted controls preload="none"></video>
<div id="notice"><span role="status"></span><progress max="1"></progress>
<button id="retry">再试一次</button></div></div>
<div class="line tools"><button id="begin" hidden>片首</button><button id="restart" aria-label="回到本房起点">{icon("restart")}<span id="timecode"></span></button>{links("#","原片")}</div>
</dialog>
<script>{(HERE/"folio.js").read_text()}</script>
</body></html>
"""
