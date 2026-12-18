// The map and room index are two views of the same selection.
const all = selector => Array.from(document.querySelectorAll(selector));
const byId = id => document.getElementById(id);
const filters = all("select[data-filter]");
const keys = all("[data-key]");
const options = new Map(Array.from(filters[0].options, o => [o.value, o.dataset.ids.split(" ")]));
const rooms = options.get("all");
const shapes = new Map(all(".shape").map(a => [a.getAttribute("href").slice(1), a]));
const index = new Map(all(".index a").map(a => [a.hash.slice(1), a]));
const viewport = byId("viewport");
const svg = viewport.querySelector("svg");
const edges = all("[data-edge]");
const itineraries = all("[data-route]");
const steps = all("[data-stop]");
const levels = [1, 1.5, 2.25, 3.25];
let level = 0;
let selected = rooms[0];
let visible = rooms;

function centerRoom() {
  if (level === 0) return;
  const room = shapes.get(selected).getBoundingClientRect();
  const box = viewport.getBoundingClientRect();
  viewport.scrollLeft += room.x + room.width / 2 - box.x - box.width / 2;
  viewport.scrollTop += room.y + room.height / 2 - box.y - box.height / 2;
}

function zoom(next) {
  const old = levels[level];
  level = next;
  const w = viewport.clientWidth / 2, h = viewport.clientHeight / 2;
  const x = (viewport.scrollLeft + w) / old, y = (viewport.scrollTop + h) / old;
  svg.style.width = levels[level] * 100 + "%";
  viewport.scrollLeft = x * levels[level] - w;
  viewport.scrollTop = y * levels[level] - h;
  byId("minus").disabled = byId("fit").disabled = level === 0;
  byId("plus").disabled = level === levels.length - 1;
}
byId("minus").onclick = () => zoom(level - 1);
byId("fit").onclick = () => zoom(0);
byId("plus").onclick = () => zoom(level + 1);

function selectRoom(id, stop) {
  selected = id;
  const entry = byId("read-stop");
  entry.href = "#" + id;
  entry.textContent = "看定位 · " + index.get(id).getAttribute("aria-label");
  const first = stop || steps.find(s => s.dataset.stop === id && !s.closest("[data-route]").hidden);
  for (const s of steps) {
    if (s === first) s.setAttribute("aria-current", "step");
    else s.removeAttribute("aria-current");
  }
  for (const rid of rooms) {
    const current = rid === id;
    byId(rid).hidden = !current;
    for (const link of [shapes.get(rid), index.get(rid)]) {
      if (current) link.setAttribute("aria-current", "true");
      else link.removeAttribute("aria-current");
    }
  }
}

function filter(key) {
  visible = options.get(key);
  const route = itineraries.find(it => it.dataset.route === key);
  for (const it of itineraries) it.hidden = it !== route;
  byId("itinerary").hidden = !route;
  svg.classList.toggle("routed", Boolean(route));
  const crossed = new Set(route ? route.dataset.edges.split(" ") : []);
  for (const e of edges) e.classList.toggle("crossed", crossed.has(e.dataset.edge));
  for (const menu of filters) menu.value = key;
  for (const button of keys) button.setAttribute("aria-pressed", String(key === button.dataset.key));
  for (const rid of rooms) {
    index.get(rid).hidden = !visible.includes(rid);
    index.get(rid).style.order = visible.indexOf(rid);
    shapes.get(rid).classList.toggle("muted", !visible.includes(rid));
  }
  byId("count").textContent = visible.length + " 间";
  selectRoom(!route && visible.includes(selected) ? selected : visible[0]);
  centerRoom();
}

function changeFilter(key, anchor) {
  filter(key);
  if (location.hash !== anchor) history.replaceState(null, "", anchor);
}
for (const menu of filters) {
  menu.onchange = () => changeFilter(menu.value, "#" + menu.closest("section").id);
}
for (const button of keys) {
  button.onclick = () => changeFilter(button.dataset.key, "#map");
}
for (const link of all("[data-trip]")) {
  link.onclick = () => filter(link.dataset.trip);
}
for (const step of steps) {
  step.onclick = () => {
    selectRoom(step.dataset.stop, step);
    centerRoom();
    if (location.hash !== "#map") history.replaceState(null, "", "#map");
    viewport.scrollIntoView({block: "nearest"});
  };
}

const jump = byId("jump");
jump.onchange = () => {
  if (jump.value) location.hash = "#" + jump.value;
  jump.value = "";
};

function followHash() {
  const id = location.hash.slice(1);
  const target = byId(id);
  if (!target) return;
  const rid = id.startsWith("facts-") ? id.slice(6) : id;
  if (rooms.includes(rid)) {
    if (!visible.includes(rid)) filter("all");
    selectRoom(rid);
    byId(rid).focus({preventScroll: true});
  }
  if (target.matches("details")) {
    target.open = true;
  } else if (id === "map") {
    centerRoom();
  }
  target.scrollIntoView({block: "start"});
}
filter("all");
window.addEventListener("hashchange", followHash);
window.addEventListener("resize", centerRoom);
followHash();

const chapters = all("nav a");
function markChapter() {
  let active = chapters.filter(a => byId(a.hash.slice(1)).getBoundingClientRect().top <= 90).pop();
  if (active?.hash === "#rooms" && location.hash === "#map"
      && byId("map").getBoundingClientRect().top >= 0) active = chapters.find(a => a.hash === "#map");
  for (const a of chapters) {
    if (a === active) a.setAttribute("aria-current", "location");
    else a.removeAttribute("aria-current");
  }
}
window.addEventListener("scroll", markChapter, {passive: true});
window.addEventListener("hashchange", markChapter);
markChapter();
