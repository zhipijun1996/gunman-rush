(() => {
  "use strict";
  const $ = id => document.getElementById(id);
  const {world, region, rooms, task, example} = JSON.parse($("payload").textContent);
  const all = [...world.rooms, ...world.external];
  const byId = new Map(all.map(r => [r.id, r]));
  const intent = new Map(rooms.map(r => [r.id, r]));
  const {doors} = world, {routes, pilot} = region;
  const links = id => doors.filter(d => d.a === id || d.b === id);
  const other = (d, id) => d.a === id ? d.b : d.a;
  const edge = (a, b) => links(a).find(d => other(d, a) === b);
  const side = (d, id) => d.a === id ? d.side_a : d.side_b;
  const name = id => byId.get(id).name;
  const esc = value => String(value).replaceAll("&","&amp;").replaceAll("<","&lt;").replaceAll(">","&gt;").replaceAll('"',"&quot;");
  const code = id => `<span class="code">${esc(id)}</span>`;
  const label = text => `<div class="kicker">${esc(text)}</div>`;
  const para = text => text ? `<p>${esc(text)}</p>` : "";
  const title = text => `<h2>${esc(text)}</h2>`;
  const entry = (id, text = "", action = `data-room="${id}"`) =>
    `<button class="line" ${action}>${code(id)}<span>${esc(name(id))}${text ? `<small>${esc(text)}</small>` : ""}</span></button>`;
  const section = (heading, text) => text ? `<h3>${esc(heading)}</h3>${para(text)}` : "";
  const panel = $("panel"), atlas = $("atlas"), map = atlas.querySelector("svg");
  const catalog = $("catalog"), query = $("query");
  let page = "plan", room = world.rooms[0].id, door = null, trip = 0;
  const stops = routes.map(() => 0);
  const here = () => routes[trip].path[stops[trip]];
  const next = () => routes[trip].path[stops[trip]+1];

  // World-space camera. Account for letterboxing when anchoring zoom under a finger.
  const [left, top, width, height] = map.getAttribute("viewBox").split(/[ ,]+/).map(Number);
  const cx = left + width/2, cy = top + height/2;
  let x = cx, y = cy, zoom = 1;
  const unit = () => Math.max(width / atlas.clientWidth, height / atlas.clientHeight);
  const clamp = (v, min, max) => Math.min(max, Math.max(min, v));
  function draw() {
    if (!atlas.clientWidth || !atlas.clientHeight) return;
    const u = unit()/zoom, w = u*atlas.clientWidth, h = u*atlas.clientHeight;
    const dx = Math.max(0,(width-w)/2), dy = Math.max(0,(height-h)/2);
    x = clamp(x,cx-dx,cx+dx);
    y = clamp(y,cy-dy,cy+dy);
    map.setAttribute("viewBox", [x-w/2,y-h/2,w,h].join(" "));
    $("zoom").value = Math.round(zoom*100) + "%";
  }
  function frame(ids) {
    x = cx; y = cy; zoom = 1;
    if (ids.length) {
      const rs = ids.map(id => byId.get(id));
      const l = Math.min(...rs.map(r => r.x)), t = Math.min(...rs.map(r => r.y));
      const w = Math.max(...rs.map(r => r.x+r.w))-l, h = Math.max(...rs.map(r => r.y+r.h))-t;
      x = l+w/2; y = t+h/2;
      zoom = clamp(.80*unit()/Math.max(w/atlas.clientWidth,h/atlas.clientHeight),1,9);
    }
    draw();
  }
  const origin = {x:0,y:0};
  function change(factor, before = origin, after = before) {
    const scale = unit(), z = clamp(zoom*factor,1,14);
    x += scale*(before.x/zoom-after.x/z);
    y += scale*(before.y/zoom-after.y/z);
    zoom = z;
    draw();
  }
  const fingers = new Map();
  const point = e => {
    const box = atlas.getBoundingClientRect();
    return {x:e.clientX-box.left-atlas.clientWidth/2, y:e.clientY-box.top-atlas.clientHeight/2};
  };
  const distance = (p,q) => Math.hypot(p.x-q.x,p.y-q.y);
  function pinch() {
    const [a,b] = fingers.values();
    return b ? {x:(a.x+b.x)/2,y:(a.y+b.y)/2,d:Math.max(1,distance(a,b))} : {...a,d:1};
  }
  let tap;
  atlas.onpointerdown = e => {
    if (e.button !== 0) return;
    const p = point(e);
    fingers.set(e.pointerId,p);
    tap = fingers.size === 1 ? {p,target:e.target.closest(".land,.port")} : null;
    atlas.setPointerCapture(e.pointerId);
  };
  atlas.onpointermove = e => {
    if (!fingers.has(e.pointerId)) return;
    const p = point(e);
    if (tap && distance(tap.p,p)<6) return;
    tap = null;
    const a = pinch();
    fingers.set(e.pointerId,p);
    const b = pinch();
    change(b.d/a.d,a,b);
  };
  atlas.onpointercancel = atlas.onlostpointercapture = e => {
    if (fingers.delete(e.pointerId)) tap = null;
  };
  atlas.onpointerup = e => {
    if (!fingers.delete(e.pointerId)) return;
    const target = tap?.target;
    tap = null;
    if (!target) return;
    if (target.classList.contains("land")) selectRoom(target.id.slice(5));
    else {
      door = doors.find(d => "door-"+d.id === target.id);
      show("door");
    }
  };
  atlas.addEventListener("wheel", e => {
    if (e.ctrlKey || document.body.classList.contains("wide")) {
      e.preventDefault();
      change(Math.exp(-e.deltaY*.004),point(e));
    }
  }, {passive:false});
  new ResizeObserver(draw).observe(atlas);

  function planPage() {
    return label(`总监规划 · ${rooms.length} 间房 / ${world.external.length} 个区外接点 / ${doors.length} 处门`) +
      title(region.title) + para(region.lead) +
      `<div class="actions"><button class="primary" data-page="trip">沿路线读图</button>
       <button class="soft" data-page="pilot">看首批</button>
       <a class="soft" href="map.png" target="_blank" rel="noopener">高清整图</a></div>
       <p class="callout">待定 · 首批先验证哪些房间，哪些决定继续留给关卡作者？</p>
       <small>底图按 V45 等比绘制。轮廓表示规划边界，不能据此推断可行走面。以下为设计方案，尚未实装验证。</small>` +
      region.chapters.map(c => section(c.title,c.text)).join("") +
      `<div class="actions"><button class="soft" data-action="index">查阅房间</button>
       <button class="soft" data-page="task">世界设计任务书</button></div>`;
  }
  // Conditions here refer to the shared opening. Access inside a room is separate.
  const approach = {
    d014: "从 P06 上攀需壁攀，从 P10 落回无需壁攀",
    d017: "在 P03 到达右口需壁攀",
    d222: "入口往返只需基础动作，深入森林另看房内条件",
    d246: "从 P12 入塔需主动互动",
  };
  const gate = d => [d.gate || "门本身无锁",approach[d.id]].filter(Boolean).join(" · ");
  const via = (d, id) => `${side(d,id)}侧 · ${d.id} · ${gate(d)}`;
  function roomPage() {
    const r = byId.get(room), note = intent.get(room);
    return label(`${room} · ${note ? note.kind+"房" : "区外接点"}${pilot.includes(room) ? " · 拟首批" : ""}`) +
      `<div class="row">${title(r.name)}<button class="soft" data-action="index">换房</button></div>
       <small>边界宽 × 高　${r.w} × ${r.h} 像素<br>
       约宽 ${(r.w/800).toFixed(1)} 屏、高 ${(r.h/450).toFixed(1)} 屏<br>
       按 800 × 450 像素估算，实际游玩镜头可能不同。</small>` +
      (note ? section("硬职责",note.hard.join("\n") || "未另设硬职责。") +
        section("体验设想 · 可替换",note.soft) + section("留给作者",note.freedom) + section("现状与风险", note.audit)
        : para("只列与风铃平原相接的门。")) +
      `<h3>相邻房间与门槛</h3><small>门本身无锁时，房内仍可能需要能力或互动。</small>` +
      links(room).map(d => entry(other(d,room),via(d,room))).join("") +
      `<div class="actions"><button class="soft" data-page="trip">回到路线</button>
       <button class="soft" data-action="locate">图上定位</button></div>`;
  }
  function doorPage() {
    const {a,b,id,p} = door;
    const length = Math.hypot(p[0][0]-p[1][0],p[0][1]-p[1][1]);
    return label(`实际门段 · ${id} · ${length} 像素`) + title(`${a} ${side(door,a)}侧 ↔ ${b} ${side(door,b)}侧`) +
      para(gate(door)) + "<small>点开两侧房间，查阅房内的行动与通行要求。</small>" +
      entry(a) + entry(b);
  }
  function tripPage() {
    const {path,why,notes} = routes[trip], i = stops[trip], id = here(), dest = next();
    const choices = routes.map((r,j) =>
      `<option value="${j}" ${j===trip?"selected":""}>${j+1} · ${esc(r.name)}</option>`).join("");
    const visit = path.slice(0,i).filter(k => k===id).length + 1;
    return `<select aria-label="选择路线" id="route">${choices}</select>
      <div class="row"><button class="soft" data-step="${i-1}" ${i ? "" : "disabled"}>上一站</button>
        ${label(`第 ${i+1} / ${path.length} 站`)}
        <button class="primary" data-step="${i+1}" ${dest ? "" : "disabled"}>下一站</button></div>
      <button class="current" data-room="${id}">${code(id)} ${esc(name(id))} ›</button>
      ${visit>1 ? `<small>第 ${visit} 次经过</small>` : ""}
      <p class="station">${esc(notes[i])}</p>
      ${dest ? `<div class="callout">去 ${dest} ${esc(name(dest))}<small>${esc(via(edge(id,dest),id))}</small></div>` : label("已到终点")}
      <details ${i===0 ? "open" : ""}><summary>这条路线的用意与前提</summary>${para(why)}</details>
      <h3>逐站定位</h3>` +
      path.map((rid,j) => entry(rid,`第 ${j+1} 站`,`data-step="${j}" ${j===i ? 'aria-current="step"' : ""}`)).join("");
  }
  function pilotPage() {
    const chapter = region.chapters.find(c => c.title.includes("首批"));
    return label(`提案 · ${new Set(pilot).size} 间房 · ${pilot.length} 站`) +
      title(chapter?.title || "首批验证范围") + para(chapter?.text) +
      "<h3>按顺序查阅</h3>" +
      pilot.map((id,i) => entry(id,`第 ${i+1} 站 · ${intent.get(id).kind}房`)).join("");
  }
  function taskPage() {
    return label("交给另一会话") + title("世界设计 Agent 任务书") +
      para("复制任务书全文，粘贴到新的会话。可同时下载示例，供对方参考。") +
      `<div class="actions"><button class="primary" data-action="copy">复制全文</button>
       <a class="soft" href="world-agent.html">打开专页</a>
       <a class="soft" download="handoff.json" href="data:application/json;charset=utf-8,${encodeURIComponent(example)}">下载示例</a></div>
       <p id="status" role="status"></p>
       <textarea id="task" readonly aria-label="任务书全文"></textarea>
       <div class="actions"><button class="soft" data-action="select">全选文字</button>
       <a class="soft" download="world-agent.txt" href="data:text/plain;charset=utf-8,%EF%BB%BF${encodeURIComponent(task)}">下载任务书</a></div>`;
  }
  function selectText() {
    const box = $("task");
    box.focus();
    box.select();
    box.setSelectionRange(0,box.value.length);
  }
  async function copyTask() {
    const status = $("status");
    try {
      await navigator.clipboard.writeText(task);
      status.textContent = "已复制任务书全文。";
    } catch {
      if (status !== $("status")) return;
      selectText();
      status.textContent = "无法自动复制，已选中全文。请长按选择「复制」。";
    }
  }
  function filter() {
    const q = query.value.trim().toLowerCase();
    $("results").innerHTML = all.filter(r => (r.id+r.name).toLowerCase().includes(q))
      .map(r => entry(r.id,intent.has(r.id) ? intent.get(r.id).kind+"房" : "区外接点")).join("") ||
      "<p>未找到房间，请换个编号或房名。</p>";
    $("results").scrollTop = 0;
  }

  function locate() {
    frame({plan:[],room:[room],trip:[here(),next()].filter(Boolean),pilot,task:[],door:[door?.a,door?.b]}[page]);
  }
  function expand(wide) {
    document.body.classList.toggle("wide",wide);
    $("expand").setAttribute("aria-pressed",String(wide));
    $("expand").textContent = wide ? "收起" : "大图";
    draw();
  }
  function show(mode) {
    page = mode;
    document.body.dataset.mode = mode;
    expand(false);
    for (const tab of document.querySelectorAll("nav button")) {
      tab.setAttribute("aria-pressed",String(tab.dataset.page===(mode==="door" ? "room" : mode)));
    }
    panel.innerHTML = {plan:planPage,room:roomPage,trip:tripPage,pilot:pilotPage,task:taskPage,door:doorPage}[page]();
    if (page==="task") $("task").value = task;
    if (page==="trip") $("route").onchange = e => {
      trip = Number(e.target.value);
      show("trip");
    };
    for (const el of atlas.querySelectorAll(".selected,.waypoint,.pilot")) el.classList.remove("selected","waypoint","pilot");
    // Paint highlights above every neighbouring landscape, below the real openings.
    for (const el of atlas.querySelectorAll(".trace")) el.remove();
    const mark = (id,cls) => {
      const item = $("room-"+id);
      item.classList.add(cls);
      const trace = item.querySelector(".rim").cloneNode(false);
      trace.setAttribute("class","trace "+cls);
      map.insertBefore(trace,map.querySelector(".port"));
    };
    let tip = "点房间或门查看 · 双指缩放 · 轮廓仅示规划边界";
    if (page==="room") {
      mark(room,"selected");
      tip = `金边 · ${room} ${name(room)}`;
    } else if (page==="trip" || page==="door") {
      const [a,b] = page==="trip" ? [here(),next()] : [door.a,door.b];
      mark(a,"selected");
      tip = `金边 ${a} · 终点`;
      if (b) {
        mark(b,"waypoint");
        const d = edge(a,b);
        $("door-"+d.id).classList.add("selected");
        tip = `金边 ${a}　${page==="trip" ? "→" : "↔"}　虚线 ${b}　·　${d.id}`;
      }
    } else if (page==="pilot") {
      new Set(pilot).forEach(id => mark(id,"pilot"));
      tip = "青边 · 首批拟验证的房间";
    }
    $("legend").textContent = tip;
    $("locate").hidden = page==="plan" || page==="task";
    locate();
    window.scrollTo(0,page==="task" && window.innerWidth<850 ? $("book").offsetTop : 0);
  }
  function selectRoom(id) {
    if (catalog.open) catalog.close();
    room = id;
    show("room");
  }
  query.oninput = filter;
  document.addEventListener("keydown", e => {
    if (e.key==="Escape" && !catalog.open) expand(false);
  });
  document.addEventListener("click", e => {
    const button = e.target.closest("button");
    if (!button || button.disabled) return;
    const data = button.dataset;
    if (data.room) return selectRoom(data.room);
    if (data.page) return show(data.page);
    if (data.step !== undefined) {
      stops[trip] = Number(data.step);
      return show("trip");
    }
    switch (data.action) {
      case "plus": change(1.6); break;
      case "minus": change(1/1.6); break;
      case "fit": frame([]); break;
      case "expand": expand(!document.body.classList.contains("wide")); break;
      case "locate": locate(); window.scrollTo(0,0); break;
      case "index": query.value = ""; filter(); catalog.showModal(); query.focus(); break;
      case "copy": copyTask(); break;
      case "select": selectText(); break;
    }
  });
  show("plan");
})();
