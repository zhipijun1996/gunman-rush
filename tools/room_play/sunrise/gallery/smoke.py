"""Local phone-size checks. Never deploy or change the assembled site."""
import argparse
import json
import shutil
from contextlib import contextmanager
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from tempfile import TemporaryDirectory
from threading import Thread
from urllib.parse import quote, unquote, urlsplit
from zipfile import ZipFile

from playwright.sync_api import sync_playwright

from folio import verify
from save import save


class Handler(SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass


def touch_zoom(page, context):
    stage = page.locator("#stage")
    area = stage.bounding_box()
    cx = area["x"] + area["width"] / 2
    cy = area["y"] + area["height"] / 2
    session = context.new_cdp_session(page)

    def touch(event, gap):
        points = [{"x": cx + offset * gap, "y": cy, "id": i} for i, offset in enumerate([-1, 1])] if gap else []
        session.send("Input.dispatchTouchEvent", {"type": "touch" + event, "touchPoints": points})

    try:
        touch("Start", 30)
        for gap in (36, 48, 60, 72):
            touch("Move", gap)
        touch("End", 0)
        page.wait_for_function("parseInt(document.querySelector('#fit').innerText) > 150")
    finally:
        session.detach()


def run(site, url, browser, screens):
    data = json.loads((site / "manifest.json").read_bytes())
    rooms = data["rooms"]
    first = rooms[0]
    clips = [(room["id"], i, m) for room in rooms for i, m in enumerate(room["clips"])]
    film = next((it for it in clips if it[2]["neighbor"] and it[2]["frame"] > 0), clips[0] if clips else None)
    errors, requests = [], []
    settings = dict(viewport={"width": 390, "height": 844}, has_touch=True, is_mobile=True, locale="zh-CN")
    context = browser.new_context(**settings)
    p = context.new_page()
    p.set_default_timeout(10000)
    p.on("pageerror", lambda error: errors.append(str(error)))
    def record(req):
        if urlsplit(req.url).scheme in ("http", "https"):
            if not req.url.startswith(url):
                errors.append("unexpected request " + req.url)
            else:
                requests.append(req.url[len(url):])
    p.on("request", record)
    p.goto(url, wait_until="networkidle")
    assert p.locator("article.current").get_attribute("id") == first["id"]
    assert all(not path or path in data["previews"] for path in requests), requests
    assert all(not path or path.startswith(first["id"] + "-") for path in requests), requests
    result = dict(rooms=len(rooms), screen="390x844", boot_bytes=sum(
        (site / (path or "index.html")).stat().st_size for path in requests), preview=data["preview"])

    def snap(name):
        if screens:
            p.screenshot(path=str(screens / (name + ".png")))

    def opened():
        p.wait_for_function("document.querySelector('#art').naturalWidth && !document.querySelector('#loading').textContent")

    def closed():
        p.wait_for_function("!document.querySelector('dialog[open]') && !history.state?.dawn")

    def go(rid):
        if len(rooms) == 1:
            assert first["id"] == rid
            return
        p.locator("#index summary").tap()
        p.locator(f'.tiles a[href="#{rid}"]').tap()
        p.locator(f"#{rid}.current").wait_for()

    def watch(part):
        p.wait_for_function("""start => {
            const v = document.querySelector('video');
            return v.readyState >= 2 && !v.seeking && (!v.paused || v.ended) && v.currentTime >= start - .002;
        }""", arg=part["frame"] / 30)
        timing = p.locator("video").evaluate("(v) => v.currentTime")
        assert timing - part["frame"] / 30 < 2, (part, timing)
        return timing

    snap("landing")
    p.locator(".current .maps .picture").first.tap()
    opened()
    touch_zoom(p, context)
    result["pinch"] = p.locator("#fit").inner_text()
    snap("pinch")
    p.locator("#fit").tap()
    p.locator("#light [data-full]").tap()
    p.locator("#restore").wait_for()
    p.locator("#restore").tap()
    if len(rooms) > 1 or len(first["maps"]) > 1:
        p.locator("#after").tap()
        opened()
    snap("view")
    p.locator("#light [data-close]").tap()
    closed()
    go(first["id"])
    if len(rooms) > 1:
        p.locator("#index summary").tap()
        snap("directory")
        p.go_back()
        p.locator("#index:not([open])").wait_for()
    else:
        assert p.locator("#index, .next, .prev, .notes").count() == 0
    if p.locator(".current .strip").count():
        for j, sample in enumerate(first["samples"]):
            p.locator(f'.current [data-pick="{j}"]').tap()
            assert p.locator(".current .strip [aria-pressed=true]").get_attribute("href") == sample["file"]
        p.locator('.current [data-pick="0"]').tap()
    p.locator(".current .maps .zoom").first.tap()
    opened()
    p.go_back()
    closed()
    with p.expect_download() as download:
        p.locator(".current .maps [download]").first.tap()
    assert download.value.suggested_filename == first["maps"][0]["file"]
    download.value.delete()
    if first["samples"]:
        p.locator(".current .samples .picture").first.tap()
        opened()
        if len(first["samples"]) > 1:
            p.locator("#after").tap()
            opened()
            snap("follow")
        p.locator("#light [data-close]").tap()
        closed()
    if p.locator("#featured").count():
        assert not any(r.endswith(".mp4") for r in requests)
        feature = p.locator("#featured")
        rid = feature.get_attribute("data-room")
        idx = int(feature.get_attribute("data-index"))
        parts = next(r["clips"] for r in rooms if r["id"] == rid)
        feature.tap()
        watch(parts[idx])
        assert p.locator("#cinema [download]").get_attribute("href").endswith(parts[idx]["file"])
        result["short"] = parts[idx]["caption"]
        snap("short")
        if len(parts) > 1:
            switch = (idx + 1) % len(parts)
            p.locator("#chapters").select_option(str(switch))
            watch(parts[switch])
            assert p.locator("#cinema [download]").get_attribute("href").endswith(parts[switch]["file"])
            result["switch"] = True
        p.locator("#cinema [data-close]").tap()
        closed()
        p.reload(wait_until="networkidle")
    if film:
        rid, i, part = film
        go(rid)
        p.route("**/*.mp4", lambda route: route.abort(), times=1)
        p.locator(".current [data-film]").nth(i).tap()
        p.locator("#retry").wait_for()
        snap("retry")
        p.locator("#retry").tap()
        result["played"] = dict(room=rid, frame=part["frame"], observed=watch(part), retry=True)
        assert p.locator("video").evaluate("(v) => v.src.startsWith('blob:')")
        assert p.locator("#cinema .external").get_attribute("href").endswith(part["file"])
        if part["frame"]:
            p.locator("#begin").tap()
            watch(dict(frame=0))
        p.locator("#restart").tap()
        watch(part)
        snap("movie")
        p.locator("#cinema [data-close]").tap()
        closed()
        assert p.locator("video").evaluate("(v) => !v.getAttribute('src')")
        another = next((it for it in clips if it[0] != rid and it[2]["file"] == part["file"]), None)
        if another:
            prior = sum(r.endswith(".mp4") for r in requests)
            go(another[0])
            p.locator(".current [data-film]").nth(another[1]).tap()
            watch(another[2])
            assert sum(r.endswith(".mp4") for r in requests) == prior
            result["reused"] = another[0]
            p.go_back()
            closed()
    go(first["id"])
    for room in (rooms[1:] + rooms[:1] if len(rooms) > 1 else []):
        p.locator(".current .next").tap()
        assert p.locator("article.current").get_attribute("id") == room["id"]
        assert p.evaluate("document.body.scrollWidth <= innerWidth")
    for width, height in [(320, 568), (844, 390), (1280, 800)]:
        p.set_viewport_size(dict(width=width, height=height))
        p.wait_for_function("width => innerWidth === width", arg=width)
        assert p.evaluate("document.body.scrollWidth <= innerWidth")
        snap("screen-" + str(width))
    context.close()
    for js in (False, True):
        c = browser.new_context(**settings, java_script_enabled=js)
        p = c.new_page()
        p.on("pageerror", lambda error: errors.append(str(error)))
        p.set_default_timeout(10000)
        rid = film[0] if film else first["id"]
        p.goto(url + "#" + rid)
        assert p.locator("article:visible").count() == 1
        assert p.locator("article:visible").get_attribute("id") == rid
        expected = next(r for r in rooms if r["id"] == rid)["maps"][0]["file"]
        assert p.locator("article:visible .picture").first.get_attribute("href") == expected
        if film and js:
            p.locator(".current .watch").tap()
            watch(next(r for r in rooms if r["id"] == rid)["clips"][0])
        c.close()
    assert not errors, errors
    result.update(loopback=True, no_script=True, browser=browser.version)
    return result


@contextmanager
def serving_root(site, relocate):
    if not relocate:
        yield site, ""
        return
    with TemporaryDirectory() as temp:
        path = Path("art preview") / "晨潮" / "album"
        copy = Path(temp) / path
        shutil.copytree(site, copy)
        verify(copy)
        yield Path(temp), quote(path.as_posix()) + "/"


def check_offline(site, url, room):
    """Read the same no-Range host, unpack a single room and verify all its links."""
    pin = verify(site)["checks"]
    with TemporaryDirectory() as tmp:
        out = Path(tmp) / "selected.zip"
        source = unquote(url) + "index.html"
        estimate = save(source, out, [room], pin, size_only=True)
        assert not out.exists()
        result = save(source, out, [room], pin)
        assert result["zip_bytes"] == estimate["zip_estimate"]
        directory = Path(tmp) / "selected"
        with ZipFile(out) as archive:
            archive.extractall(directory)
        check = verify(directory)
        assert check["rooms"] == 1 and check["checks"] == estimate["checks"]
        assert json.loads((directory / "manifest.json").read_bytes())["rooms"][0]["id"] == room
        return dict(room=room, bytes=result["zip_bytes"], films=check["films"])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    parser.add_argument("--screens", type=Path)
    parser.add_argument("--relocate", action="store_true", help="临时复制到多级目录，从子路径访问")
    parser.add_argument("--offline-room", help="另从本地测试站下载一间并复验解压包")
    args = parser.parse_args()
    site = args.out.absolute()
    verify(site)
    if args.screens:
        if args.screens.resolve().is_relative_to(site):
            parser.error("截图须与站点分开")
        args.screens.mkdir(parents=True)
    with serving_root(site, args.relocate) as (root, prefix):
        check_browser(site, root, prefix, args.screens, args.offline_room)


def check_browser(site, root, prefix, screens, offline_room):
    handler = partial(Handler, directory=str(root))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server, sync_playwright() as pw:
        worker = Thread(target=server.serve_forever, daemon=True)
        worker.start()
        try:
            browser = pw.chromium.launch(executable_path=shutil.which("chromium"), args=["--disable-gpu"])
            try:
                url = f"http://127.0.0.1:{server.server_port}/" + prefix
                result = run(site, url, browser, screens)
                if offline_room:
                    result["offline"] = check_offline(site, url, offline_room)
                result["relocated"] = bool(prefix)
                print(json.dumps(result, ensure_ascii=False))
            finally:
                browser.close()
        finally:
            server.shutdown()
            worker.join()


if __name__ == "__main__":
    main()
