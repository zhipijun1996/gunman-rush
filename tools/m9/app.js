(() => {
  "use strict";
  const { world, plan } = window.ATLAS;
  const { rooms, external, doors } = world;
  const { stages, routes } = plan;
  const $ = id => document.getElementById(id);
  const escape = s => String(s).replaceAll("&", "&amp;").replaceAll("<", "&lt;").replaceAll(">", "&gt;").replaceAll('"', "&quot;");
  const number = n => String(n).padStart(2, "0");
  const byId = new Map([...rooms, ...external].map(r => [r.id, r]));
  const internal = id => id.startsWith("P");
  const seams = doors.filter(e => !internal(e.b));
  const order = stages.flatMap((stage, batch) => stage.rooms.map(r => ({ ...r, batch })));
  const indexOf = id => order.findIndex(r => r.id === id);
  const label = id => id + " " + escape(byId.get(id).name);
  const edge = (a, b) => doors.find(e => (e.a === a && e.b === b) || (e.b === a && e.a === b));
  const condition = e => escape(e.note || e.gate || "接缝无额外条件。");
  const pair = e => e.a + " " + e.side_a + "口 · " + e.b;
  const visit = (hash, title) => '<a href="#' + hash + '">' + title + '</a>';
  const paragraph = (title, body) => '<p><strong>' + title + '</strong>' + escape(body) + '</p>';
  const head = (kicker, title) => '<small>' + kicker + '</small><h2>' + escape(title) + '</h2>';
  const buttons = Array.from(document.querySelectorAll("[data-mode]"));
  const picker = $("picker"), viewport = $("viewport");
  const zooms = [1, 1.65, 2.5, 4];
  const state = { room: 0, route: 0, stage: 0, seam: 0 };
  let mode = "room", station = 0, zoom = 0;

  // The viewBox, margin and edge labels are registered to the V45 shared pixel layer.
  const normals = { 上: [0,-1], 下: [0,1], 左: [-1,0], 右: [1,0] };
  const mid = ({ p: [[x,y],[u,v]] }) => [(x + u)/2, (y + v)/2];
  function anchor(id) {
    // Offset only the printed numbers in narrow bays, never the polygons or door segments.
    const labels = {
      P03:[21095,17650], P05:[15955,16400], P13:[22620,17765], P19:[19205,20065], P20:[18700,21155]
    };
    if (internal(id)) return labels[id] || byId.get(id).anchor;
    const e = seams.find(d => d.b === id);
    return mid(e).map((n, i) => n + normals[e.side_a][i] * (i ? 645 : 780));
  }
  $("land").innerHTML = [...rooms, ...external].map(r => {
    const [x,y] = anchor(r.id);
    const inside = internal(r.id);
    const shape = inside ? '<polygon points="' + r.outline.join(" ") + '"/>' :
      '<rect width="1290" height="700" x="' + (x - 645) + '" y="' + (y - 350) + '" rx="120"/>';
    return `<a href="#${r.id}" aria-label="${label(r.id)}" id="land-${r.id}" class="${inside ? "area" : "outside"}">
      <title>${label(r.id)}</title>${shape}<text x="${x}" y="${y}" dy=".35em">${inside ? r.id.slice(1) : r.id}</text></a>`;
  }).join("");
  $("openings").innerHTML = doors.map(e => {
    const d = "M" + e.p.join("L");
    return `<g id="door-${e.id}" class="${e.gate ? "gate" : "port"}"><path class="sill" d="${d}"/><path d="${d}"/></g>`;
  }).join("");

  function itinerary() {
    if (mode === "route") return routes[state.route].path;
    if (mode === "stage") return stages[state.stage].rooms.map(r => r.id);
    if (mode === "seam") return [seams[state.seam].a, seams[state.seam].b];
    return rooms.map(r => r.id);
  }
  function current() {
    return mode === "room" ? rooms[state.room].id : itinerary()[station];
  }
  function center() {
    if (!zoom) return;
    const [x,y] = anchor(current());
    viewport.scrollLeft = (x - 13450) / 13100 * $("atlas").clientWidth - viewport.clientWidth/2;
    viewport.scrollTop = (y - 8900) / 13000 * $("atlas").clientHeight - viewport.clientHeight/2;
  }
  function scaleTo(value) {
    zoom = Math.max(0, Math.min(value, zooms.length - 1));
    $("atlas").style.width = (100 * zooms[zoom]) + "%";
    $("minus").disabled = $("fit").disabled = !zoom;
    $("plus").disabled = zoom === zooms.length - 1;
    center();
  }
  $("minus").onclick = () => scaleTo(zoom - 1);
  $("plus").onclick = () => scaleTo(zoom + 1);
  $("fit").onclick = () => scaleTo(0);
  window.addEventListener("resize", center);

  function lightMap() {
    const path = itinerary(), id = current();
    for (const rid of byId.keys()) {
      const shape = $("land-" + rid);
      shape.classList.toggle("fade", mode !== "room" && !path.includes(rid));
      shape.setAttribute("aria-current", rid === id ? "true" : "false");
    }
    // A production batch has no traversal implied between its members.
    const crossed = mode === "route" || mode === "seam" ?
      path.slice(1).map((to, i) => edge(path[i], to)) : [];
    for (const d of doors) {
      $("door-" + d.id).classList.toggle("fade", mode !== "room" && !crossed.includes(d));
    }
    const d = mode === "route" && crossed[station];
    if (d) {
      const [x,y] = mid(d);
      const angle = { 右:0, 下:90, 左:180, 上:270 }[id === d.a ? d.side_a : d.side_b];
      $("cursor").innerHTML = `<path transform="translate(${x} ${y}) rotate(${angle})" d="M-120-170L100 0-120 170"/>`;
    } else $("cursor").innerHTML = "";
    $("key").innerHTML = '<i></i>' + ({room:"房号省略 P", route:"沿途", stage:"同批", seam:"接缝两侧"})[mode];
    $("selection").innerHTML = label(id) + "<b>" + (internal(id) ? escape(byId.get(id).status) : "区外接收段") + "</b> 档案 ↓";
    center();
  }

  function configure() {
    const choices = {
      room: rooms.map(r => label(r.id)),
      route: routes.map((r,i) => number(i+1) + " · " + escape(r.title)),
      stage: stages.map((s,i) => number(i+1) + " · " + escape(s.title)),
      seam: seams.map(pair)
    };
    for (const b of buttons) b.setAttribute("aria-pressed", String(b.dataset.mode === mode));
    picker.innerHTML = choices[mode].map((s,i) => `<option value="${i}">${s}</option>`).join("");
    picker.value = String(state[mode]);
    picker.setAttribute("aria-label", {room:"选房间", route:"换一段旅程", stage:"换制作批次", seam:"选区外接缝"}[mode]);
  }
  const repeat = (path, i) => path.indexOf(path[i]) < i;
  function steps() {
    const travel = mode === "route";
    $("walk").hidden = !travel && mode !== "stage";
    if ($("walk").hidden) return;
    const path = itinerary(), id = current(), next = path[station + 1];
    const i = travel ? station : indexOf(id);
    const total = travel ? path.length : order.length;
    $("prev").textContent = travel ? "上一站" : "上一间";
    $("next").textContent = travel ? "下一站" : "下一间";
    $("prev").disabled = i === 0;
    $("next").disabled = i === total - 1;
    const turn = travel && next && path[station-1] === next;
    const desc = travel ? (turn ? "折返" : repeat(path,station) ? "回访" : next ? "行进" : "末站") : "制作序号";
    $("now").innerHTML = `<small>${desc}　${number(i+1)} / ${number(total)}</small>` +
      (travel ? id + (next ? " → " + next : " · 结束") : label(id));
    $("trail").innerHTML = path.map((rid,j) => {
      const k = travel ? j+1 : indexOf(rid)+1;
      const tag = travel && repeat(path,j) ? " 回" : "";
      return `<button data-step="${j}" aria-current="${station === j ? "step" : "false"}">
        <small>${number(k)}${tag}</small>${rid}</button>`;
    }).join("");
  }

  function focusRoom(id) {
    const r = byId.get(id);
    const i = indexOf(id);
    const neighbors = doors.filter(e => e.a === id || e.b === id).map(e => {
      const here = e.a === id, other = here ? e.b : e.a;
      return `<li><b>${here ? e.side_a : e.side_b}口</b>
        <div>${visit(other, label(other))}${internal(other) ? "" : " · 区外"}<p>${condition(e)}</p></div></li>`;
    }).join("");
    const build = internal(id) ? '<p class="duty">' + visit("build-" + (i+1), "制作第 " + number(i+1) + " 间") +
      (order[i].duty ? "　" + escape(order[i].duty) : "") + '</p><p>' + escape(order[i].focus) + '</p>' : "";
    const related = routes.flatMap((r,j) => r.path.includes(id) ? [visit("route-" + (j+1), escape(r.title))] : []);
    return head("房间档案　/　" + (internal(id) ? escape(r.status) : "区外接收段"), id + " " + r.name) +
      (r.detail ? '<p>' + escape(r.detail) + '</p>' : "") + build +
      '<h3>相邻开口</h3><p class="hint">门条件包括靠近揭示。房内能否抵达门口，还要看能力与现场互动。</p><ul class="doors">' + neighbors + '</ul>' +
      (related.length ? '<h3>经过这里的旅程</h3><div class="links">' + related.join("") + '</div>' : "");
  }
  function brief() {
    if (mode === "room") return head("区域总监提案", "22 间房，7 处区外接缝") +
      '<p>' + escape(plan.lead) + '</p><p class="hint">点房间查看档案。房名沿用 V45 作定位参考，具体设计留给单房创作。</p><div class="links"><a href="#plan">规划思路 ↓</a><a href="#journeys">全部旅程 ↓</a><a href="#order">22 间总序 ↓</a></div>';
    if (mode === "route") {
      const r = routes[state.route], path = r.path, next = path[station + 1];
      const d = next && edge(current(), next);
      return head("玩家旅程　/　" + number(state.route+1), r.title) +
        '<p class="hint">点站点逐步查看。箭头指向下一站，「回」表示再次经过。</p>' +
        (d ? '<p class="callout">' + current() + " → " + next + "　" + condition(d) + '</p>' : "") +
        paragraph("前提", r.when) + paragraph("探索", r.play) + paragraph("节奏风险", r.watch) + visit("journeys", "全部旅程 ↓");
    }
    if (mode === "stage") {
      const s = stages[state.stage];
      return head("制作批次　/　" + number(state.stage+1), s.title) +
        '<p class="hint">序号表示制作先后。玩家可走的路线见「玩家旅程」。</p>' +
        paragraph("排期依据", s.why) + paragraph("整段验收", s.check) + visit("order", "查看 22 间总序 ↓");
    }
    const e = seams[state.seam];
    return head("区外接缝　/　" + number(state.seam+1), pair(e)) +
      '<p>' + label(e.b) + " · 区外仅标接收段</p><p>" + condition(e) + '</p>' + visit("seams", "全部接缝 ↓");
  }

  function directory() {
    $("plan").innerHTML = head("01　/　区域规划", "规划思路") +
      '<div class="columns">' + plan.principles.map(p => '<article><h3>' + escape(p.title) + '</h3><p>' +
        escape(p.text) + '</p></article>').join("") + '</div>';
    $("journeys").innerHTML = head("02　/　玩家视角", "可选旅程") +
      '<p class="hint">每段都可独立查看。箭头按经过顺序排列，重复房号表示回访。</p>' +
      routes.map((r,i) => `<article><h3><em>${number(i+1)}</em>${escape(r.title)}${visit("route-" + (i+1), "看地图 ↑")}</h3>
        <p>${escape(r.when)}</p><p class="path">${r.path.join(" → ")}</p>
        <details><summary>展开走法与节奏风险</summary><p>${escape(r.play)}</p>${paragraph("留意", r.watch)}</details></article>`).join("");
    $("order").innerHTML = head("03　/　制作视角", "22 间逐房制作顺序") +
      '<p class="hint">按批次与制作序号排列。点任一房间定位，查看该批次的验收安排。</p>' +
      stages.map((s,i) => `<article><h3><em>${number(i+1)}</em>${escape(s.title)}${visit("stage-" + (i+1), "看批次 ↑")}</h3>
        <p>${escape(s.why)}</p><ol>${s.rooms.map(r => {
          const k = indexOf(r.id)+1;
          return `<li><a href="#build-${k}"><em>${number(k)}</em>${label(r.id)}<small>${escape(byId.get(r.id).status)}</small></a>
            <p>${r.duty ? "<b>" + escape(r.duty) + "</b>　" : ""}${escape(r.focus)}</p></li>`;
        }).join("")}</ol>${paragraph("整段验收", s.check)}</article>`).join("");
    $("seams").innerHTML = head("04　/　区域边界", "7 处区外接缝") +
      '<p class="hint">图中虚框只标区外接收段，未绘制外区内部路线。</p><ul class="doors">' +
      seams.map((e,i) => '<li><div>' + visit("seam-" + (i+1), pair(e) + " " + escape(byId.get(e.b).name) + " ↑") +
        '<p>' + condition(e) + '</p></div></li>').join("") + '</ul>';
  }

  function render(top = false, keepHash = false) {
    configure();
    lightMap();
    steps();
    $("brief").innerHTML = brief();
    $("room").innerHTML = focusRoom(current());
    const hash = mode === "room" ? current() : mode + "-" + (state[mode]+1) + "-" + (station+1);
    if (!keepHash && location.hash !== "#" + hash) {
      try { history.replaceState(null, "", "#" + hash); } catch { /* local file preview */ }
    }
    if (top) $("map").scrollIntoView({ block:"start" });
  }
  function show(kind, value, step = 0, top = false) {
    mode = kind;
    state[kind] = value;
    station = step;
    render(top);
  }
  function selectRoom(id, fromMap = false) {
    if (fromMap && mode !== "room") {
      const path = itinerary();
      if (path.includes(id)) {
        const later = path.indexOf(id, station + 1);
        station = later < 0 ? path.indexOf(id) : later;
        render();
        return;
      }
    }
    if (internal(id)) show("room", rooms.findIndex(r => r.id === id), 0, !fromMap);
    else show("seam", seams.findIndex(e => e.b === id), 1, !fromMap);
  }
  function build(i, top) {
    const item = order[i];
    show("stage", item.batch, stages[item.batch].rooms.findIndex(r => r.id === item.id), top);
  }
  function follow(hash, fromMap = false) {
    if (byId.has(hash)) selectRoom(hash, fromMap);
    else {
      const [kind,n,j = "1"] = hash.split("-");
      const i = Number(n)-1, step = Number(j)-1;
      if (kind === "build" && order[i]) build(i, true);
      else {
        const list = ({route: routes[i]?.path, stage: stages[i]?.rooms, seam: seams[i] && [1,2]})[kind];
        if (!Array.isArray(list) || !list[step]) return false;
        show(kind, i, step, true);
      }
    }
    return true;
  }
  function advance(delta) {
    if (mode === "stage") build(indexOf(current()) + delta, false);
    else {
      station += delta;
      render();
    }
  }
  $("prev").onclick = () => advance(-1);
  $("next").onclick = () => advance(1);
  $("trail").onclick = event => {
    const target = event.target.closest("button");
    if (target) {
      station = Number(target.dataset.step);
      render();
      $("trail").children[station].focus({preventScroll:true});
    }
  };
  for (const button of buttons) button.onclick = () => {
    const kind = button.dataset.mode;
    if (kind !== mode) show(kind, state[kind], 0, true);
    else $("map").scrollIntoView();
  };
  picker.onchange = () => show(mode, Number(picker.value));
  document.addEventListener("click", event => {
    if (event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
    const a = event.target.closest('a[href^="#"]');
    if (a && follow(a.getAttribute("href").slice(1), !!a.closest("#land"))) event.preventDefault();
  });
  window.addEventListener("hashchange", () => follow(location.hash.slice(1)));
  directory();
  scaleTo(0);
  const initial = location.hash.slice(1);
  if (!follow(initial)) {
    render(false, true);
    if ($(initial)) $(initial).scrollIntoView();
  }
})();
