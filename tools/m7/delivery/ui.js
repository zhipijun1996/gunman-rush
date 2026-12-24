(() => {
  "use strict";
  const $ = q => document.querySelector(q);
  const film = $("#film video"), jump = $("#jump"), rail = $(".rail");
  const buttons = [...rail.children];
  const times = buttons.map(button => Number(button.dataset.sec));
  const videos = [...document.querySelectorAll("video")];
  let active = -1;
  function highlight(i) {
    if (i === active) return;
    buttons[active]?.removeAttribute("aria-current");
    active = i;
    jump.value = i < 0 ? "" : String(i);
    if (i < 0) return;
    const button = buttons[i];
    button.setAttribute("aria-current","step");
    const dx = button.getBoundingClientRect().left - rail.getBoundingClientRect().left;
    if (dx < 0 || dx + button.offsetWidth > rail.clientWidth) rail.scrollLeft += dx;
  }
  let start;
  function seek(i) {
    if (!buttons[i]) return;
    start = times[i];
    if (film.readyState) {
      film.currentTime = start;
      start = undefined;
    }
    highlight(i);
    film.play().catch(() => {}); // Keep native controls if inline play is denied.
  }
  film.onloadedmetadata = () => {
    if (start !== undefined) {
      film.currentTime = start;
      start = undefined;
    }
  };
  film.ontimeupdate = () => {
    if (start === undefined) highlight(times.findLastIndex(t => film.currentTime >= t));
  };
  videos.forEach(v => v.onplay = () => videos.forEach(other => { if (other !== v) other.pause(); }));
  buttons.forEach((b,i) => b.onclick = () => seek(i));
  jump.onchange = () => seek(Number(jump.value));
  film.ontimeupdate();

  const viewer = $("dialog"), viewport = $("#viewport"), stage = $("#stage"), sheet = $("#sheet");
  const marks = $("#marks"), legend = $("#legend");
  const fingers = new Map();
  let bounds, x, y, zoom;
  const clamp = (v,l,h) => Math.max(l,Math.min(h,v));
  const scale = () => Math.max(bounds.w/viewport.clientWidth, bounds.h/viewport.clientHeight);
  function draw() {
    if (!viewer.open || !viewport.clientWidth || !viewport.clientHeight) return;
    const u = scale()/zoom, w = viewport.clientWidth*u, h = viewport.clientHeight*u;
    const dx = Math.max(0,(bounds.w-w)/2), dy = Math.max(0,(bounds.h-h)/2);
    x = clamp(x,bounds.cx-dx,bounds.cx+dx);
    y = clamp(y,bounds.cy-dy,bounds.cy+dy);
    stage.setAttribute("viewBox",[x-w/2,y-h/2,w,h].join(" "));
  }
  function fit() {
    x = bounds.cx;
    y = bounds.cy;
    zoom = 1;
    draw();
  }
  function toggleMarks(on) {
    marks.style.display = on ? "" : "none";
    legend.textContent = on ? "隐藏标注" : "显示标注";
    legend.setAttribute("aria-pressed",String(on));
  }
  function show(button) {
    videos.forEach(v => v.pause());
    $("#title").textContent = button.dataset.title;
    const all = button.dataset.id === "all";
    $("#open").hidden = all;
    legend.hidden = !all;
    if (all) {
      const [l,t,w,h] = sheet.getAttribute("viewBox").split(" ").map(Number);
      bounds = {w,h,cx:l+w/2,cy:t+h/2};
      // Move the original SVG into the viewer. Keep its clip IDs unique.
      sheet.setAttribute("x",l);
      sheet.setAttribute("y",t);
      sheet.setAttribute("width",w);
      sheet.setAttribute("height",h);
      $("#overview").style.height = $("#overview").offsetHeight+"px";
      stage.appendChild(sheet);
    } else {
      const img = button.querySelector("img");
      const w = Number(img.getAttribute("width")), h = Number(img.getAttribute("height"));
      bounds = {w,h,cx:w/2,cy:h/2};
      const image = document.createElementNS("http://www.w3.org/2000/svg","image");
      image.setAttribute("href",img.getAttribute("src"));
      image.setAttribute("width",w);
      image.setAttribute("height",h);
      $("#open").href = img.getAttribute("src");
      stage.appendChild(image);
    }
    viewer.showModal();
    fit();
  }
  document.querySelectorAll("[data-id]").forEach(button => button.onclick = () => show(button));
  $("#close").onclick = () => viewer.close();
  viewer.onclose = () => {
    fingers.clear();
    if (sheet.parentElement === stage) {
      toggleMarks(true);
      for (const name of ["x","y","width","height"]) sheet.removeAttribute(name);
      $("#overview").appendChild(sheet);
      $("#overview").style.height = "";
    }
    stage.replaceChildren();
  };
  legend.onclick = () => toggleMarks(marks.style.display === "none");
  new ResizeObserver(draw).observe(viewport);
  const center = {x:0,y:0};
  function move(ratio, from=center, to=from) {
    const next = clamp(zoom*ratio,1,32);
    x += scale()*(from.x/zoom-to.x/next);
    y += scale()*(from.y/zoom-to.y/next);
    zoom = next;
    draw();
  }
  $("#fit").onclick = fit;
  $("#plus").onclick = () => move(1.6);
  $("#minus").onclick = () => move(1/1.6);
  function point(e) {
    const rect = viewport.getBoundingClientRect();
    return {x:e.clientX-rect.left-viewport.clientWidth/2,y:e.clientY-rect.top-viewport.clientHeight/2};
  }
  function gesture() {
    const [p,q] = fingers.values();
    return q ? {x:(p.x+q.x)/2,y:(p.y+q.y)/2,d:Math.max(1,Math.hypot(p.x-q.x,p.y-q.y))} : {...p,d:1};
  }
  viewport.onpointerdown = e => {
    if (e.button !== 0) return;
    fingers.set(e.pointerId,point(e));
    viewport.setPointerCapture(e.pointerId);
  };
  viewport.onpointermove = e => {
    if (!fingers.has(e.pointerId)) return;
    const from = gesture();
    fingers.set(e.pointerId,point(e));
    const to = gesture();
    move(to.d/from.d,from,to);
  };
  viewport.onpointerup = viewport.onpointercancel = viewport.onlostpointercapture =
    e => fingers.delete(e.pointerId);
  viewport.addEventListener("wheel",e => {
    e.preventDefault();
    move(Math.exp(-e.deltaY*.004),point(e));
  },{passive:false});
  viewport.ondblclick = e => zoom > 1 ? fit() : move(3,point(e));
})();
