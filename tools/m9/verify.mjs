// Run with node tools/m9/verify.mjs <built-directory>. Browser layout needs a separate visual check.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { createRequire } from "node:module";
import { join } from "node:path";
import { fileURLToPath } from "node:url";

const require = createRequire(import.meta.url);
const paths = [fileURLToPath(new URL("../../build/m6/ui/mock/", import.meta.url)), process.cwd()];
const { Window } = await import(require.resolve("happy-dom", { paths }));
const read = name => readFileSync(join(process.argv[2], name), "utf8");
const win = new Window({ url:"https://atlas.test/", settings:{ disableJavaScriptFileLoading:true, disableCSSFileLoading:true } });
const doc = win.document;
doc.documentElement.innerHTML = read("index.html").replace(/<script\b[^>]*>[\s\S]*?<\/script>|<link\b[^>]+>/g, "");
win.eval(read("data.js"));
win.eval(read("app.js"));
const { world, plan } = win.ATLAS;
const $ = selector => doc.querySelector(selector);
const all = selector => Array.from(doc.querySelectorAll(selector));
const click = selector => $(selector).dispatchEvent(new win.MouseEvent("click", { bubbles:true, cancelable:true }));
const active = id => assert.equal($('#land [aria-current="true"]').id, "land-" + id);
const pick = i => {
  $("#picker").value = String(i);
  $("#picker").dispatchEvent(new win.Event("change"));
};
assert.equal(all("#land polygon").length, 22);
assert.equal(all("#land rect").length, 7);
assert.equal(all("#openings g").length, 30);
assert.equal(all("#order ol a").length, 22);
assert.equal(all("#seams a").length, 7);
assert.equal(all("#journeys article").length, plan.routes.length);
for (const r of world.rooms) {
  click("#land-" + r.id + " polygon");
  active(r.id);
  assert.ok($("#room").textContent.includes(r.status));
  assert.ok($("#selection").textContent.includes(r.id));
  assert.equal($("#selection").getAttribute("href"), "#room");
}
click("#plus");
assert.ok(parseFloat($("#atlas").style.width) > 100);
click("#fit");
assert.equal($("#atlas").style.width, "100%");

click('[data-mode="route"]');
let stops = 0;
for (const [i,r] of plan.routes.entries()) {
  pick(i);
  for (const [j,id] of r.path.entries()) {
    stops++;
    if (j) click("#next");
    active(id);
    assert.equal($('#trail [aria-current="step"]').dataset.step, String(j));
    const next = r.path[j+1];
    assert.equal($("#next").disabled, !next);
    if (!next) assert.equal($("#cursor path"), null);
    else {
      const d = world.doors.find(e => (e.a === id && e.b === next) || (e.b === id && e.a === next));
      assert.ok(d, id + " → " + next);
      assert.ok(!$("#door-" + d.id).classList.contains("fade"));
      const angle = {右:0, 下:90, 左:180, 上:270}[d.a === id ? d.side_a : d.side_b];
      assert.ok($("#cursor path").getAttribute("transform").endsWith("rotate(" + angle + ")"));
    }
  }
  click("#trail button");
  active(r.path[0]);
  click("#land-" + r.path[1]);
  active(r.path[1]);
  assert.equal($('#trail [aria-current="step"]').dataset.step, "1");
}
click('[data-mode="stage"]');
const order = plan.stages.flatMap(s => s.rooms.map(r => r.id));
assert.equal(new Set(order).size, 22);
for (const [j,id] of order.entries()) {
  if (j) click("#next");
  active(id);
  assert.equal($("#cursor path"), null);
}
assert.ok($("#next").disabled);
click("#prev");
active(order.at(-2));
for (const e of world.doors.filter(e => !e.b.startsWith("P"))) {
  click("#land-" + e.b + " rect");
  active(e.b);
  assert.ok($("#brief").textContent.includes(e.a));
}
click('#order a[href="#build-1"]');
active(order[0]);
assert.ok(!doc.body.textContent.includes("undefined"));
console.log("M9.1 DOM OK · 22 rooms · 30 doors · 7 seams · " + stops + " route stops · " + plan.stages.length + " batches");
await win.happyDOM.close();

// Open the same links used in the review handoff from cold starts.
for (const [fragment, id] of Object.entries({
  "route-3":"P02", "route-7":"P08", "route-12":"P06",
  "route-9":"P08", "route-10":"P18", P19:"P19", "build-1":"P01",
  order:null, journeys:null, map:null
})) {
  const cold = new Window({url:"https://atlas.test/#"+fragment, settings:{
    disableJavaScriptFileLoading:true, disableCSSFileLoading:true
  }});
  const page = cold.document;
  page.documentElement.innerHTML = read("index.html").replace(/<script\b[^>]*>[\s\S]*?<\/script>|<link\b[^>]+>/g, "");
  cold.eval(read("data.js"));
  cold.eval(read("app.js"));
  if (id) assert.equal(page.querySelector('#land [aria-current="true"]').id, "land-"+id);
  else assert.equal(cold.location.hash, "#"+page.getElementById(fragment).id);
  await cold.happyDOM.close();
}
console.log("M9.1 review handoff links OK");
