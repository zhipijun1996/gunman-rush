(() => {
  "use strict";
  const one = (selector, base = document) => base.querySelector(selector);
  const all = (selector, base = document) => Array.from(base.querySelectorAll(selector));
  const rooms = all("article");
  const menu = one("#index");
  const light = one("#light");
  const cinema = one("#cinema");
  const video = one("video");
  const chapters = one("#chapters");
  const stage = one("#stage");
  const art = one("#art");
  const message = one("#loading");
  const label = one("#label");
  const fit = one("#fit");
  const notice = one("#notice");
  const retry = one("#retry");
  const progress = one("progress");
  const indexOfHash = () => rooms.find(r => r.id === location.hash.slice(1)) || rooms[0];
  const circular = (n, size) => ((n % size) + size) % size;
  const textTitle = r => one("h2", r).innerText.replace(/^(P\d\d)\s*/, "$1 · ");
  let selected = indexOfHash(), modal = null, redirected = null;
  let gallery, imageIndex, viewerRoom, imageVersion = 0;
  let transfer, cached, film, stall, generation = 0;

  function display(room, top = true) {
    selected = room;
    rooms.forEach(r => r.classList.toggle("current", room === r));
    all(".tiles a").forEach(a => {
      if (a.hash === "#" + room.id) a.setAttribute("aria-current", "page");
      else a.removeAttribute("aria-current");
    });
    document.title = textTitle(room) + " · 晨潮";
    if (top) window.scrollTo(0, 0);
    all(".shots", room).forEach(updateCounter);
  }
  function moveTo(room, replace = false) {
    if (replace || room !== selected)
      history[replace ? "replaceState" : "pushState"](null, "", "#" + room.id);
    display(room);
  }
  function show(dialog) {
    modal = dialog;
    history.pushState({ dawn: dialog.id }, "", location.href);
    if (dialog === menu) {
      menu.open = true;
      const pane = one(".menu");
      const active = one("[aria-current]", pane);
      if (active) pane.scrollTop = Math.max(0, active.offsetTop - 120);
    } else dialog.showModal();
  }
  function hide() {
    if (!modal) return;
    const dialog = modal;
    modal = null;
    if (dialog === menu) { menu.open = false; return; }
    if (document.fullscreenElement && document.exitFullscreen) document.exitFullscreen().catch(() => {});
    dialog.close();
    if (dialog === light) {
      light.classList.remove("immersive");
      imageVersion++;
      art.removeAttribute("src");
      pointers.clear();
    } else clearVideo();
  }
  function close() {
    if (!modal) return;
    if (modal === light && viewerRoom !== selected) redirected = viewerRoom;
    hide();
    if (history.state?.dawn) history.back();
    else if (redirected) { moveTo(redirected, true); redirected = null; }
  }
  window.addEventListener("popstate", () => {
    const wasOpen = !!modal;
    hide();
    if (redirected) { moveTo(redirected, true); redirected = null; }
    else if (indexOfHash() !== selected) display(indexOfHash());
    else if (menu && !wasOpen && history.state?.dawn === "index") menu.open = false;
  });
  window.addEventListener("hashchange", () => {
    if (indexOfHash() !== selected) { hide(); display(indexOfHash()); }
  });
  if (menu) one("summary", menu).onclick = e => {
    e.preventDefault();
    menu.open ? close() : show(menu);
  };
  all(".tiles a,.dock a[href^='#']").forEach(a => a.onclick = e => {
    if (e.ctrlKey || e.metaKey || e.shiftKey || e.altKey) return;
    e.preventDefault();
    const open = menu?.open;
    hide();
    moveTo(document.getElementById(a.hash.slice(1)), open);
  });
  all("dialog").forEach(dialog => dialog.oncancel = e => { e.preventDefault(); close(); });
  all("[data-close]").forEach(b => b.onclick = close);
  one("[data-full]", light).onclick = async () => {
    light.classList.add("immersive");
    draw();
    if (stage.requestFullscreen && document.fullscreenEnabled) {
      try { await stage.requestFullscreen(); } catch { /* The viewport still fills the window. */ }
    }
  };
  one("#restore").onclick = () => {
    if (document.fullscreenElement) document.exitFullscreen().catch(() => {});
    light.classList.remove("immersive");
    draw();
  };
  document.addEventListener("fullscreenchange", () => {
    if (!document.fullscreenElement) light.classList.remove("immersive");
    if (light.open) draw();
  });
  const videoFull = one("[data-full]", cinema);
  videoFull.onclick = async () => {
    if (video.readyState < 1) return;
    try {
      if (video.requestFullscreen && document.fullscreenEnabled) await video.requestFullscreen();
      else if (video.webkitEnterFullscreen) video.webkitEnterFullscreen();
      else videoFull.style.visibility = "hidden";
    } catch { videoFull.style.visibility = "hidden"; }
  };
  function updateCounter(shots) {
    const count = one(".count b", shots.closest(".gallery"));
    if (!count || !shots.clientWidth) return;
    const offset = shots.children[1].offsetLeft - shots.firstElementChild.offsetLeft;
    if (offset) {
      const current = Math.round(shots.scrollLeft / offset);
      count.textContent = String(current + 1);
      all("[data-pick]", shots.closest(".gallery")).forEach((el, i) =>
        el.setAttribute("aria-pressed", String(i === current)));
    }
  }
  function slide(shots, i) {
    const items = shots.children;
    const target = items[circular(i, items.length)];
    shots.scrollLeft = target.offsetLeft - items[0].offsetLeft;
    updateCounter(shots);
  }
  all(".shots").forEach(shots => {
    shots.onscroll = () => updateCounter(shots);
    all("[data-pick]", shots.closest(".gallery")).forEach(a => a.onclick = e => {
      e.preventDefault();
      slide(shots, Number(a.dataset.pick));
    });
    all("[data-step]", shots.closest(".gallery")).forEach(b => b.onclick = () => {
      const count = one(".count b", shots.closest(".gallery"));
      slide(shots, Number(count.textContent) - 1 + Number(b.dataset.step));
    });
  });

  function setLinks(dialog, anchor) {
    one(".external", dialog).href = anchor.href;
    one("[download]", dialog).href = anchor.href.split("#")[0];
  }

  // Fit is the baseline. Zoom keeps the touched point under the fingers.
  let z = 1, x = 0, y = 0;
  const clamp = (v, limit) => Math.max(-limit, Math.min(v, limit));
  function draw() {
    const w = stage.clientWidth, h = stage.clientHeight;
    const iw = art.naturalWidth || w, ih = art.naturalHeight || h;
    const ratio = Math.min(w / iw, h / ih);
    x = clamp(x, Math.max(0, (iw * ratio * z - w) / 2));
    y = clamp(y, Math.max(0, (ih * ratio * z - h) / 2));
    art.style.transform = "translate(" + x + "px," + y + "px) scale(" + z + ")";
    fit.textContent = Math.round(z * 100) + "%";
  }
  function zoom(value, from = [0, 0], to = from) {
    const next = Math.min(16, Math.max(1, value));
    x = to[0] - (from[0] - x) * next / z;
    y = to[1] - (from[1] - y) * next / z;
    z = next;
    draw();
  }
  function point(e) {
    const r = stage.getBoundingClientRect();
    return [e.clientX - r.left - r.width / 2, e.clientY - r.top - r.height / 2];
  }
  const pointers = new Map();
  let finger, lastTap, pinching;
  const distance = (a, b) => Math.hypot(a[0] - b[0], a[1] - b[1]);
  const center = (a, b) => [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2];
  stage.onpointerdown = e => {
    if (e.button !== 0 || e.target.closest("button")) return;
    stage.setPointerCapture(e.pointerId);
    pointers.set(e.pointerId, point(e));
    if (pointers.size === 1) { finger = point(e); pinching = false; }
    else { pinching = true; lastTap = null; }
  };
  stage.onpointermove = e => {
    if (!pointers.has(e.pointerId)) return;
    const old = [...pointers.values()];
    pointers.set(e.pointerId, point(e));
    if (old.length === 1) zoom(z, old[0], point(e));
    else if (old.length === 2) {
      const now = [...pointers.values()];
      zoom(z * distance(...now) / Math.max(distance(...old), 1), center(...old), center(...now));
    }
  };
  stage.onpointercancel = e => { pointers.delete(e.pointerId); lastTap = null; pinching = true; };
  stage.onpointerup = e => {
    if (!pointers.delete(e.pointerId) || pinching || pointers.size) return;
    const end = point(e);
    const dx = end[0] - finger[0], dy = end[1] - finger[1];
    if (z === 1 && Math.abs(dx) > 55 && Math.abs(dx) > Math.abs(dy) * 1.5) {
      navigate(dx < 0 ? 1 : -1);
    } else if (distance(finger, end) < 12) {
      if (lastTap && Date.now() - lastTap.at < 360 && distance(lastTap.where, end) < 32) {
        zoom(z > 1 ? 1 : 3, end);
        lastTap = null;
      } else lastTap = { at: Date.now(), where: end };
    }
  };
  stage.addEventListener("wheel", e => { e.preventDefault(); zoom(z * Math.exp(-e.deltaY * .002), point(e)); }, {passive:false});
  fit.onclick = () => zoom(1);
  one("#more").onclick = () => zoom(z * 1.65);
  one("#less").onclick = () => zoom(z / 1.65);
  art.onload = draw;
  window.addEventListener("resize", () => { if (light.open) draw(); });
  function picture(group, i, magnify = false) {
    const nonce = ++imageVersion;
    gallery = group;
    viewerRoom = gallery.closest("article");
    const pics = all(".picture", gallery);
    imageIndex = circular(i, pics.length);
    const a = pics[imageIndex];
    const isMap = gallery.classList.contains("maps");
    one("#before").hidden = one("#after").hidden = pics.length === 1 && (!isMap || rooms.length === 1);
    label.textContent = (isMap ? textTitle(viewerRoom) : viewerRoom.id + " · 跟随")
      + (pics.length > 1 ? "  " + (imageIndex+1) + "/" + pics.length : "");
    one("#before").ariaLabel = isMap ? "上一幅整房图" : "上一张跟随帧";
    one("#after").ariaLabel = isMap ? "下一幅整房图" : "下一张跟随帧";
    lastTap = null;
    setLinks(light, a);
    const kind = a.dataset.kind;
    one(".external", light).firstChild.textContent = kind;
    one("[download]", light).setAttribute("aria-label", "下载" + kind);
    art.src = a.dataset.preview;
    art.alt = one("img", a).alt;
    zoom(1);
    if (magnify) {
      const img = one("img", a);
      const fitHeight = stage.clientWidth * Number(img.getAttribute("height")) / Number(img.getAttribute("width"));
      const factor = Math.min(3, stage.clientHeight * .76 / fitHeight);
      if (factor > 1.2) {
        z = factor;
        draw();
      }
    }
    message.textContent = "正在载入" + kind + "…";
    const full = new Image();
    full.onload = () => {
      if (nonce !== imageVersion) return;
      art.src = full.src;
      message.textContent = "";
    };
    full.onerror = () => {
      if (nonce === imageVersion) message.textContent = kind + "未载入，可点下方链接重试";
    };
    full.src = a.href;
    if (viewerRoom === selected) slide(one(".shots", gallery), imageIndex);
  }
  function navigate(dir) {
    let group = gallery, n = imageIndex + dir;
    if (gallery.classList.contains("maps") && (n < 0 || n >= all(".picture", group).length)) {
      const room = rooms[circular(rooms.indexOf(viewerRoom) + dir, rooms.length)];
      group = one(".maps", room);
      n = dir > 0 ? 0 : all(".picture", group).length - 1;
    }
    picture(group, n);
  }
  one("#before").onclick = () => navigate(-1);
  one("#after").onclick = () => navigate(1);

  // The static host may ignore Range requests. Wait for one complete, verified-size
  // file, then give the browser a seekable blob. Never fetch film on page load.
  function clearVideo() {
    generation++;
    clearTimeout(stall);
    if (transfer) { transfer.abort(); transfer = null; }
    video.onloadedmetadata = video.onseeked = video.onerror = null;
    video.pause();
    video.removeAttribute("src");
    video.load();
  }
  function release() {
    if (cached) URL.revokeObjectURL(cached.url);
    cached = null;
  }
  function playFilm(anchor) {
    clearVideo();
    film = anchor;
    const n = generation, cfg = anchor.dataset;
    const src = cfg.film;
    const start = Number(cfg.start);
    setLinks(cinema, anchor);
    one(".external", cinema).href = src;
    one("#begin").hidden = !start;
    const owner = anchor.closest("article");
    const entries = all("[data-film]", owner);
    const heading = one("#movie-name");
    heading.textContent = textTitle(owner) + " · 原速";
    heading.hidden = entries.length > 1;
    chapters.hidden = !heading.hidden;
    if (!chapters.hidden) {
      chapters.replaceChildren(...entries.map((a, i) =>
        new Option(owner.id + " · " + a.dataset.part, String(i))));
      chapters.selectedIndex = entries.indexOf(anchor);
      chapters.onchange = () => playFilm(entries[chapters.selectedIndex]);
    }
    one("#timecode").textContent = cfg.title;
    notice.hidden = false;
    retry.hidden = true;
    progress.hidden = false;
    progress.removeAttribute("value");
    const status = one("span", notice);
    status.textContent = "载入原片 · " + cfg.size;
    function failure() {
      if (generation !== n) return;
      clearTimeout(stall);
      notice.hidden = false;
      progress.hidden = true;
      retry.hidden = false;
      status.textContent = "未能播放，可重试或直接打开原片";
    }
    function attach(url) {
      if (generation !== n) return;
      video.onerror = failure;
      video.onloadedmetadata = () => {
        if (generation !== n) return;
        function ready() {
          if (generation !== n) return;
          video.onseeked = null;
          notice.hidden = true;
          video.play().catch(() => { /* iOS may need another tap on native controls. */ });
        }
        if (start > 0) {
          video.onseeked = ready;
          try { video.currentTime = start; } catch { failure(); }
        } else ready();
      };
      video.muted = true;
      video.preload = "auto";
      video.src = url;
      video.load();
    }
    if (location.protocol === "file:") { attach(src); return; }
    if (cached && cached.file === src) { attach(cached.url); return; }
    release();
    const request = new XMLHttpRequest();
    transfer = request;
    request.open("GET", src);
    request.responseType = "blob";
    // Reset only on progress. Long films on a slow connection can take minutes.
    function resetStall() {
      clearTimeout(stall);
      stall = setTimeout(() => {
        if (generation !== n || transfer !== request) return;
        request.abort();
        failure();
      }, 45000);
    }
    resetStall();
    request.onprogress = e => {
      if (generation !== n) return;
      resetStall();
      progress.value = e.loaded / (e.lengthComputable ? e.total : Number(cfg.bytes));
      status.textContent = "载入原片 · " + Math.round(progress.value * 100) + "%";
    };
    request.onerror = failure;
    request.onload = () => {
      if (generation !== n) return;
      transfer = null;
      clearTimeout(stall);
      if (request.status !== 200 || request.response.size !== Number(cfg.bytes)) { failure(); return; }
      const blob = request.response.slice(0, request.response.size, "video/mp4");
      cached = {file:src, url:URL.createObjectURL(blob)};
      attach(cached.url);
    };
    request.send();
  }
  retry.onclick = () => { release(); playFilm(film); };
  function replay(start) {
    if (video.readyState >= 1) {
      video.currentTime = start;
      video.play().catch(() => {});
    }
  }
  one("#begin").onclick = () => replay(0);
  one("#restart").onclick = () => replay(Number(film.dataset.start));
  window.addEventListener("pagehide", () => { hide(); release(); });
  if (light.showModal) {
    document.addEventListener("click", e => {
      if (e.ctrlKey || e.metaKey || e.shiftKey || e.altKey || e.defaultPrevented) return;
      const image = e.target.closest("[data-image]");
      const play = e.target.closest("[data-film],[data-first],#featured");
      if (image) {
        e.preventDefault();
        show(light);
        picture(image.closest(".gallery"), Number(image.closest(".shot").dataset.idx), image.classList.contains("zoom"));
      } else if (play) {
        e.preventDefault();
        show(cinema);
        if (play.id === "featured") {
          const owner = document.getElementById(play.dataset.room);
          playFilm(all("[data-film]", owner)[Number(play.dataset.index)]);
        } else playFilm(play.hasAttribute("data-first") ? one("[data-film]", selected) : play);
      }
    });
  }
  document.addEventListener("keydown", e => {
    if (e.ctrlKey || e.metaKey || e.altKey || e.shiftKey) return;
    if (e.key === "Escape" && menu?.open) { close(); return; }
    if (modal === cinema || menu?.open) return;
    const step = {ArrowRight:1, ArrowLeft:-1}[e.key];
    if (step) {
      e.preventDefault();
      if (modal === light) navigate(step);
      else moveTo(rooms[circular(rooms.indexOf(selected) + step, rooms.length)]);
    } else if (modal === light) {
      if (["+", "="].includes(e.key)) zoom(z * 1.65);
      if (e.key === "-") zoom(z / 1.65);
      if (e.key === "0") zoom(1);
    }
  });
  display(selected, false);
  document.documentElement.classList.add("enhanced");
})();
