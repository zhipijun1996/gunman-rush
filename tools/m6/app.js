(() => {
  "use strict";
  const $ = id => document.getElementById("m6-" + id);
  const {plan, light, rooms, overview} = JSON.parse($("data").textContent);
  const {routes, edges, gates} = plan;
  const byId = new Map(plan.rooms.map(row => [row.id, {...row, ...rooms.find(r => r.id === row.id)}]));
  const allIds = [...new Set(edges.flatMap(edge => [edge.a, edge.b]).concat([...byId.keys()]))];
  const external = allIds.filter(id => !byId.has(id));
  const outsideName = id => plan.external?.[id] || roomNode(id).getAttribute("data-name");
  const name = id => byId.get(id)?.name ?? outsideName(id) ?? id;
  const linked = (e, a, b) => e.a === a && e.b === b || !e.one && e.b === a && e.a === b;
  const gate = e => e.gate.split("+").filter(Boolean).map(k => gates[k.trim()] || k).join(" ＋ ");
  const esc = s => String(s ?? "").replaceAll("&","&amp;").replaceAll("<","&lt;").replaceAll(">","&gt;").replaceAll('"',"&quot;");
  const icon = (symbol, cls = "") => `<svg aria-hidden="true" class="ico ${cls}"><use href="#m6-${symbol}"/></svg>`;
  const arrow = icon("arrow");
  const chip = id => `<span class="code">${esc(id)}</span>`;
  const para = value => value ? `<p>${esc(value)}</p>` : "";
  const label = value => `<div class="eyebrow">${esc(value)}</div>`;
  const heading = value => `<h2>${esc(value)}</h2>`;
  const row = (id, sub = "") => `<button class="line" data-room="${esc(id)}">${chip(id)}
    <span>${byId.has(id) ? esc(name(id)) : esc(outsideName(id) || "区外接点")}${sub ? `<small>${esc(sub)}</small>` : ""}</span>${arrow}</button>`;
  const swatch = c => /^#[\da-f]{6}$/i.test(c) ? `<i style="background:${c}" title="${c}"></i>` : "";
  const pages = $("pages"), catalog = $("catalog"), folio = $("folio");
  const stage = $("stage"), map = stage.querySelector("svg"), atlas = $("atlas");
  const initial = Math.max(0, routes.findIndex(r => r.id === "first"));
  const steps = routes.map(() => 0);
  let mode = "read", room = null, route = initial, area = 0;
  const current = () => routes[route].path[steps[route]];
  const tripLabel = (path, index) => {
    const visits = path.slice(0, index).filter(id => id === path[index]).length;
    return index >= 2 && path[index - 2] === path[index] ? "原路返回" :
      visits ? `第 ${visits + 1} 次经过` :
      !["first","east"].includes(routes[route].id) && routes[initial].path.includes(path[index]) ? "再访" : "";
  };

  function exits(id) {
    return edges.filter(e => e.a === id || e.b === id).map(e => {
      const dest = e.a === id ? e.b : e.a;
      const way = e.one ? (e.a === id ? "单向出" : "仅来路") : "双向";
      return row(dest, [way, gate(e), e.via].filter(Boolean).join(" · "));
    }).join("");
  }

  function readPage() {
    if (!room) {
      const start = routes[initial].path.find(id => byId.has(id));
      return label(`${light.length} 个片区　·　${byId.size} 间房　·　${routes.length} 条路线`) +
        heading(plan.title) + para(plan.lead) +
        `<div class="links"><button class="solid" data-room="${start}">初到${esc(name(start))} ${arrow}</button>
        <button class="soft" data-mode="area">浏览片区</button></div>
        ${overview.length ? '<h3>区域导读</h3>' + overview.map((item,i) =>
          `<button class="line" data-chapter="${i}"><span class="code">${String(i+1).padStart(2,"0")}</span><span>${esc(item.title)}</span>${arrow}</button>`).join("") : ""}`;
    }
    const r = byId.get(room);
    const zoneIndex = light.findIndex(z => z.zone === r?.zone);
    let body = `<div class="crumb"><button data-op="intro">${icon("arrow","rev")} 读图</button>
        ${r ? `<button data-area="${zoneIndex}">${swatch(light[zoneIndex].palette[0])}${esc(r.zone)}</button>` : "区外接点"}</div>
        <div class="headline">${chip(room)}${heading(name(room))}</div>`;
    if (r) {
      body += para(r.landmark) + `<details class="entry"><summary>行动与选择</summary>${para(r.beat)}${para(r.play)}${para(r.choice)}</details>
        <details class="entry"><summary>房间设计</summary>${label(r.role)}${para(r.size)}${para(r.space)}
        <h3>再来时</h3>${para(r.returning)}<h3>声与光</h3>${para(r.art)}</details>`;
    }
    return body + `<h3>相邻通道</h3>${exits(room)}`;
  }

  function picker(items, selected, which, title) {
    return `<label class="select"><select aria-label="${title}" id="m6-${which}">
      ${items.map((s, i) => `<option value="${i}" ${i === selected ? "selected" : ""}>${esc(s)}</option>`).join("")}</select></label>`;
  }

  // A room's general prompt can point the wrong way on a return visit.
  // Keep these short captions keyed by arrival and departure, never by step number.
  function stationText(path, i) {
    const [from, id, to] = [path[i-1], path[i], path[i+1]];
    const r = byId.get(id);
    if (!r) return id === "Z01" ?
      (routes[route].id === "press" ? "在主轴前折返，出心室后改走轴廊。" : "穿过空管后亲自调查主轴。只进门看一眼，镇顶的近路仍不会开。") :
      to ? `从区外接点进入风铃平原，先去${name(to)}。` : "到达区外接点，这趟路走到这里。";
    switch (id) {
      case "P01":
        if (from === "F08") return r.returning;
        break;
      case "P02":
        if (routes[route].id === "forest") return "沿熟悉的草沟借枪越岸，经过白草洞时可以再进去看看。";
        break;
      case "P03":
        if (from === "P05") return "西梯已放。等门廊靠岸，听见闷响再跨上去，随屋摆到东岸下车。";
        if (from === "P11") return "穿过窄缝落在东高岸，身后是刚放下的东梯。这回不用等窗，直上晨潮。";
        if (to === "P10") return "跟着窗影贴地往东，沿滩底进井。绕过西岸，旧檐里的补给也就留在身后。";
        break;
      case "P04":
        if (from === "P16") return "从地下沿根杈两次换脚，朝破板上方透光的地方爬回西埠。";
        break;
      case "P05":
        if (to === "F01") return "跳上系船墩先别转身，越过空隙上望台，从台下落到林口。";
        break;
      case "P06":
        if (to === "P22") return "从林顶钩回双铃前，认准铃下的帆骨，再荡向帆坞。";
        if (path.indexOf(id) < i) return "再过双铃，跳起向下开枪，越过甲虫直奔镇门。幼鸟归巢只奖一次。";
        break;
      case "P07":
        if (routes[route].id === "H") return "两篱之间已经安静，穿过旧战场就能回镇。";
        break;
      case "P08":
        if (to === "P13" && routes[route].id === "east") return "先不找米拉。沿绷紧的铃绳登上屋顶，追着钟轴走。";
        if (to === "P21") return routes[route].id === "east" ?
          "从台下短归，补上与米拉的交谈。第二根闸栓退开，院门通了。" :
          "长布卷起，沿梯落回镇里。两根闸栓都已退开，直接进院。";
        if (to === "P09") return "回头穿过刚开的东闩，省下绕行旧院的一整段路。";
        if (to === "P12") return "进西驿歇脚，再沿调查后露出的梯子登台，绕开旧战场。";
        if (to === "P14") return "从铃铺外攀上桥背，离开熟悉的镇路，去看井侧的孤架。";
        if (!to) return "回到晒架下。可以在西驿歇脚，或去铃铺看看这趟的收获。";
        break;
      case "P09":
        if (to === "G01") return "东闩已开。向东走平桥，不用碰敌人也能抵达工城。";
        if (to === "P08") return "从引道侧抬闩。门内的布声一下变近，穿小门便能进西驿。";
        break;
      case "P10":
        if (to === "P19") return "这次不爬井壁，穿过斗底，在井台脚找下暗渠的那条路。";
        break;
      case "P12":
        if (to === "P08") return "从心室回来，长布已经卷起。走桥下露出的梯子，几步就回到镇上。";
        if (to === "P13") return "桥已经放平，向西过岛回轴廊，换条路下镇。";
        if (from === "P08") return "沿短梯登台，踩过锁稳的桥板，直接走到心室门前。";
        break;
      case "P13":
        if (to === "P08") return "从轴廊往下看，找准布架的位置，顺着短檐落回镇里。";
        break;
      case "P14":
        if (to === "P15") return "到桥面先找石座，再从内侧折下，落向悬铃。";
        if (to === "P19") return "镇篱已升，桥下的连闸也开了。攀下西墩，落到渠边干窝。";
        if (to === "P08") return "从渠里攀回桥面，借反冲越过断口，沿西墙回到铃铺。";
        break;
      case "P15":
        if (to === "P14") return "踩回白石岸，贴外壁攀上去，省下绕铃半圈的路。";
        if (to === "P20") return r.choice;
        break;
      case "P16":
        if (from === "P22") return "从井底落到箱旁的平地，踩根结逐段回升，朝西口找旧檐。";
        break;
      case "P17":
        return "记住一重一轻两声木响。下次站在摆影滩东岸，听见轻响就知道窗正向你靠来。";
    }
    return r.beat;
  }

  function tourPage() {
    const {path, why} = routes[route];
    const i = steps[route], id = current(), dest = path[i+1], last = i === path.length-1;
    const nextEdge = edges.find(e => linked(e, id, dest));
    const status = tripLabel(path,i) || (byId.has(id) ? "初到" : "区外");
    const hint = nextEdge ? [gate(nextEdge), nextEdge.a === id && nextEdge.via].filter(Boolean).join(" · ") : "";
    return picker(routes.map(r => r.name), route, "trip", "选择路线") +
      `<div class="position">
        <button class="soft" aria-label="上一站" data-step="${i-1}" ${!i ? "disabled" : ""}>${icon("arrow","rev")}</button>
        <button class="here" data-room="${id}"><small>第 ${i+1} / ${path.length} 站 · ${status}</small>${esc(name(id))}</button>
        <button class="solid" aria-label="下一站" data-step="${i+1}" ${last ? "disabled" : ""}>${arrow}</button>
      </div>
      <div class="track"><div style="width:${100*(i+1)/path.length}%"></div></div>
      <p class="station">${esc(stationText(path, i))}</p>
      <div class="leg">${last ? '已到终点' : `下一站　<b>${esc(name(dest))}</b>`}${para(hint)}</div>
      <div class="links"><button class="soft" data-room="${id}">查看此处 ${arrow}</button>
      <button data-step="0">回起点</button></div>
      <h3>沿途各站</h3>${i === 0 ? para(why) : ""}${path.map((p, j) => `<button class="line" data-step="${j}" ${j === i ? 'aria-current="step"' : ""}>
        <span class="code">${String(j+1).padStart(2,"0")}</span><span>${esc(name(p))}</span><small>${tripLabel(path,j)}</small></button>`).join("")}`;
  }

  function areaPage() {
    const z = light[area];
    return picker(light.map(item => item.zone), area, "zone", "选择片区") +
      `<div class="palette">${z.palette.map(swatch).join("")}</div>${heading(z.title)}${para(z.text)}
      ${plan.rooms.filter(r => r.zone === z.zone).map(r => row(r.id, r.landmark)).join("")}`;
  }

  function notesPage() {
    return label("区域设计") + heading(plan.title) + para(plan.idea) +
      overview.map((item,i) => `<h3 id="m6-chapter-${i}">${esc(item.title)}</h3>${para(item.text)}`).join("") +
      `<details class="entry"><summary>通行条件</summary>${Object.entries(gates).map(([key, text]) =>
        `<h3>${esc(text)}</h3>${edges.filter(e => e.gate.split("+").map(k => k.trim()).includes(key))
          .map(e => row(e.a, `${e.one ? "→" : "↔"} ${name(e.b)} · ${gate(e)} ${e.via}`)).join("")}`).join("")}</details>
      <details class="entry"><summary>区外接点</summary>${external.map(id => row(id)).join("")}</details>`;
  }

  function indexList() {
    const q = $("filter").value.trim().toLowerCase();
    const result = [...light.map(z => z.zone), null].map(zone => {
      const ids = zone === null ? external : plan.rooms.filter(r => r.zone === zone).map(r => r.id);
      const matches = ids.filter(id => [id, name(id), zone ?? "区外接点", byId.get(id)?.landmark].join(" ").toLowerCase().includes(q));
      return matches.length ? `<h3>${esc(zone ?? "区外接点")}</h3>${matches.map(id => row(id)).join("")}` : "";
    }).join("");
    $("results").innerHTML = result || "<p>未找到匹配的房间</p>";
    $("results").scrollTop = 0;
  }

  $("search").onclick = () => {
    $("filter").value = "";
    indexList();
    catalog.showModal();
  };
  $("filter").oninput = indexList;
  $("filter").onkeydown = e => {
    if (e.key === "Enter") $("results").querySelector("button")?.click();
  };

  // Work in the SVG's native coordinates, including nested transforms.
  const [x0,y0,width,height] = map.getAttribute("viewBox").trim().split(/[,\s]+/).map(Number);
  const middle = {x:x0 + width/2, y:y0 + height/2};
  const roomNode = id => document.getElementById("room-" + id);
  const edgeNodes = edges.map((_, i) => document.getElementById("edge-" + i));
  const clamp = (x, a, b) => Math.min(b, Math.max(a, x));
  const minScale = () => Math.min(stage.clientWidth / width, stage.clientHeight / height);
  let camera = {...middle, z:1}, maxZoom = 10;
  function bounds(node) {
    const m = map.getScreenCTM().inverse().multiply(node.getScreenCTM());
    const b = node.getBBox();
    const points = [b.x,b.x+b.width].flatMap(x => [b.y,b.y+b.height].map(y => new DOMPoint(x,y).matrixTransform(m)));
    const xs = points.map(p => p.x), ys = points.map(p => p.y);
    const left = Math.min(...xs), right = Math.max(...xs), top = Math.min(...ys), bottom = Math.max(...ys);
    return {left, right, top, bottom, x:(left+right)/2, y:(top+bottom)/2};
  }
  const boxes = new Map(allIds.map(id => {
    const g = roomNode(id), marker = g.querySelector("[data-center]");
    const box = bounds(g);
    if (marker) {
      const {x,y} = bounds(marker);
      Object.assign(box, {x,y});
    }
    return [id, box];
  }));
  function move({x,y,z}) {
    maxZoom = Math.max(8, 4.5 / minScale());
    z = clamp(z, 1, maxZoom);
    const w = stage.clientWidth / (minScale()*z), h = stage.clientHeight / (minScale()*z);
    x = w > width ? middle.x : clamp(x, x0 + w/2, x0 + width - w/2);
    y = h > height ? middle.y : clamp(y, y0 + h/2, y0 + height - h/2);
    camera = {x,y,z};
    map.setAttribute("viewBox", [x-w/2,y-h/2,w,h].join(" "));
    $("scale").value = Math.round(z*100) + "%";
    $("tools").querySelector('[data-op="minus"]').disabled = z <= 1;
    $("tools").querySelector('[data-op="plus"]').disabled = z >= maxZoom;
  }
  function frame(ids) {
    if (!ids.length) return move({...middle,z:1});
    const bs = ids.map(id => boxes.get(id));
    const left = Math.min(...bs.map(b => b.left)), right = Math.max(...bs.map(b => b.right));
    const top = Math.min(...bs.map(b => b.top)), bottom = Math.max(...bs.map(b => b.bottom));
    const scale = Math.min(stage.clientWidth / (right-left), stage.clientHeight / (bottom-top));
    move({x:(left+right)/2,y:(top+bottom)/2,z:scale * (ids.length === 1 ? .49 : .79) / minScale()});
  }

  function highlight() {
    const isTour = mode === "tour", isArea = mode === "area";
    const id = isTour ? current() : mode === "read" ? room : null;
    const path = isTour ? routes[route].path : [];
    const dest = path[steps[route]+1];
    const members = isArea ? plan.rooms.filter(r => r.zone === light[area].zone).map(r => r.id) : [];
    const keep = new Set([...members, ...path]);
    if (id && !isTour) edges.forEach(e => {
      if (e.a === id || e.b === id) { keep.add(e.a); keep.add(e.b); }
    });
    for (const key of allIds) {
      const cl = roomNode(key).classList;
      cl.toggle("m6-dim", !!keep.size && !keep.has(key));
      cl.toggle("m6-now", id === key);
      cl.toggle("m6-next", dest === key);
    }
    edges.forEach((e,i) => {
      const hot = isTour && linked(e, id, dest);
      const active = isTour ? path.slice(1).some((b,j) => linked(e, path[j], b)) :
        isArea ? keep.has(e.a) && keep.has(e.b) : id && (e.a === id || e.b === id);
      const cl = edgeNodes[i].classList;
      cl.toggle("m6-dim", !!keep.size && !active);
      cl.toggle("m6-live", !!active);
      cl.toggle("m6-now", hot);
    });
    frame(isArea ? members : id ? [id,dest].filter(Boolean) : []);
  }

  const normalized = e => {
    const box = stage.getBoundingClientRect();
    return {x:e.clientX - box.left - box.width/2, y:e.clientY - box.top - box.height/2};
  };
  function zoom(factor, origin = {x:0,y:0}, target = origin) {
    const z = clamp(camera.z * factor, 1, maxZoom);
    const x = camera.x + (origin.x/camera.z - target.x/z) / minScale();
    const y = camera.y + (origin.y/camera.z - target.y/z) / minScale();
    move({x,y,z});
  }
  const pointers = new Map();
  let tap;
  function gesture() {
    const [p,q] = pointers.values();
    return q ? {x:(p.x+q.x)/2, y:(p.y+q.y)/2, span:Math.hypot(p.x-q.x, p.y-q.y)} : p;
  }
  function targetRoom(e) {
    const hit = e.target.closest('[id^="room-"]');
    if (hit) return hit.id.slice(5);
    const p = normalized(e), s = minScale()*camera.z;
    let best = 23, nearest;
    for (const [id,r] of boxes) {
      const d = Math.hypot((r.x-camera.x)*s-p.x,(r.y-camera.y)*s-p.y);
      if (d < best) { best = d; nearest = id; }
    }
    return nearest;
  }
  stage.onpointerdown = e => {
    if (e.button !== 0) return;
    stage.setPointerCapture(e.pointerId);
    pointers.set(e.pointerId, normalized(e));
    tap = pointers.size === 1 ? {id:targetRoom(e), x:e.clientX, y:e.clientY} : null;
  };
  stage.onpointermove = e => {
    if (!pointers.has(e.pointerId)) return;
    const before = gesture();
    pointers.set(e.pointerId, normalized(e));
    const after = gesture();
    if (tap && Math.hypot(e.clientX-tap.x,e.clientY-tap.y) < 5) return;
    tap = null;
    zoom(before.span && after.span ? after.span / before.span : 1, before, after);
  };
  stage.onpointerup = e => {
    pointers.delete(e.pointerId);
    if (tap?.id) showRoom(tap.id);
    tap = null;
  };
  stage.onpointercancel = stage.onlostpointercapture = e => {
    if (pointers.delete(e.pointerId)) tap = null;
  };
  stage.addEventListener("wheel", e => {
    if (!e.ctrlKey && !e.metaKey && !expanded && !desktop.matches) return;
    e.preventDefault();
    zoom(Math.exp(-Math.sign(e.deltaY)*.21),normalized(e));
  }, {passive:false});
  stage.onkeydown = e => {
    const actions = {"-":.68, "+":1.47, "=":1.47};
    const deltas = {ArrowLeft:[-65,0],ArrowRight:[65,0],ArrowUp:[0,-65],ArrowDown:[0,65]};
    if (actions[e.key]) zoom(actions[e.key]);
    else if (e.key === "0") frame([]);
    else if (deltas[e.key]) {
      const [x,y] = deltas[e.key];
      zoom(1,{x,y},{x:0,y:0});
    } else return;
    e.preventDefault();
  };

  const desktop = matchMedia("(min-width: 920px) and (min-height: 540px)");
  let expanded = false;
  function expand(on) {
    expanded = on;
    const b = $("tools").querySelector('[data-op="expand"]');
    b.setAttribute("aria-pressed", on);
    b.innerHTML = on ? icon("close")+"收起" : icon("expand")+"展开";
    document.body.classList.toggle("wide", on);
    folio.inert = document.querySelector(".mast").inert = on;
    move(camera);
  }
  function render(goTop = true) {
    if (expanded) expand(false);
    for (const b of $("tabs").querySelectorAll("[data-mode]")) {
      b.setAttribute("aria-pressed", b.dataset.mode === mode);
    }
    pages.innerHTML = {read:readPage,tour:tourPage,area:areaPage,notes:notesPage}[mode]();
    folio.scrollTop = 0;
    highlight();
    if (goTop && !desktop.matches) {
      if (mode === "tour") atlas.scrollIntoView({block:"start"});
      else window.scrollTo(0,0);
    }
  }
  function showRoom(id) {
    if (catalog.open) catalog.close();
    room = id;
    mode = "read";
    render();
  }
  pages.addEventListener("change", e => {
    if (e.target === $("trip")) route = +e.target.value;
    else if (e.target === $("zone")) area = +e.target.value;
    else return;
    render();
  });
  document.addEventListener("click", e => {
    const button = e.target.closest("button");
    if (!button || button.disabled) return;
    const d = button.dataset;
    if (d.room) return showRoom(d.room);
    if (d.chapter !== undefined) {
      mode = "notes";
      render(false);
      $("chapter-" + d.chapter).scrollIntoView({block:"start"});
      return;
    }
    if (d.mode) mode = d.mode;
    else if (d.step !== undefined) steps[route] = +d.step;
    else if (d.area !== undefined) { mode = "area"; area = +d.area; }
    else if (d.op === "intro") room = null;
    else if (d.op === "top") return window.scrollTo(0,0);
    else if (d.op === "expand") return expand(!expanded);
    else if (d.op === "fit") return frame([]);
    else if (d.op === "plus" || d.op === "minus") return zoom(d.op === "plus" ? 1.55 : 1/1.55);
    else return;
    render();
  });
  document.addEventListener("keydown", e => {
    if (e.key === "Escape" && expanded) expand(false);
  });
  if (location.protocol === "file:") {
    // Keep the full, unmodified drawing available when only the HTML is copied.
    $("image").hidden = true;
    const copy = new XMLSerializer().serializeToString(map);
    $("download").href = URL.createObjectURL(new Blob([copy], {type:"image/svg+xml;charset=utf-8"}));
  }
  stage.style.setProperty("--map-ratio", width/height);
  map.setAttribute("preserveAspectRatio", "xMidYMid meet");
  render(false);
  new ResizeObserver(() => move(camera)).observe(stage);
})();
