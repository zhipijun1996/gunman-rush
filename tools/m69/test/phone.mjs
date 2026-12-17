// node tools/m69/test/phone.mjs  (happy-dom 21 via NODE_PATH or the local review cache)
import assert from "node:assert/strict";
import {createHash} from "node:crypto";
import {readFileSync} from "node:fs";
import {createRequire} from "node:module";
import {pathToFileURL} from "node:url";
const require = createRequire(import.meta.url);
const {Window} = await import(pathToFileURL(require.resolve("happy-dom", {
  paths:[process.cwd()+"/build/m6/ui/mock",process.cwd()+"/tools/m6/test",process.cwd()]
})).href);
const file = process.argv[2] ? pathToFileURL(process.argv[2]+"/index.html") : new URL("../../../build/m69/dist/index.html",import.meta.url);
const html = readFileSync(file,"utf8");
const win = new Window({url:file.href,width:390,height:844});
const doc = win.document;
doc.body.innerHTML = html.split("<body>")[1].split("</body>")[0];
const get = q => doc.querySelector(q), list = q => [...doc.querySelectorAll(q)];
const {world,rooms,region,task,example} = JSON.parse(get("#payload").textContent);
const {routes,pilot} = region;
const atlas = get("#atlas"), map = get("#atlas svg");
const view = () => map.getAttribute("viewBox").split(" ").map(Number);
const original = view();
assert.ok(html.includes(readFileSync(new URL("world.svg",file),"utf8").trim()));
assert.equal(list("script[src],link,img,iframe").length,0);
assert.equal(list("#atlas .land").length,29);
assert.equal(list("#atlas .port").length,30);
Object.defineProperties(atlas,{clientWidth:{value:390},clientHeight:{value:350}});
atlas.setPointerCapture = () => {};
win.eval(get("script:last-of-type").textContent);
const click = q => {
  const b = get(q);
  assert.ok(b && !b.disabled && !b.hidden,q);
  b.click();
};
const page = name => click('nav [data-page="'+name+'"]');
const op = name => click('[data-action="'+name+'"]');
const read = s => assert.ok(get("#panel").textContent.includes(s),s);
const pointer = (type,pointerId,clientX,clientY,target=atlas) =>
  atlas["onpointer"+type]({target,button:0,pointerId,clientX,clientY});
const tap = q => {
  assert.ok(get(q),q);
  pointer("down",1,120,110,get(q));
  pointer("up",1,120,110);
};
const all = [...world.rooms,...world.external];
function focus(id,cls="selected") {
  const [x,y,w,h] = view();
  const r = all.find(r=>r.id===id);
  assert.ok(get("#room-"+id).classList.contains(cls),id+" "+cls);
  assert.ok(x<=r.x && y<=r.y && x+w>=r.x+r.w && y+h>=r.y+r.h,"focus "+id);
}
read(region.title);
read(region.lead);
assert.equal(get('#panel a[href="map.png"]').textContent,"高清整图");
assert.equal(readFileSync(new URL("map.png",file)).readUInt32BE(0),0x89504e47);
region.chapters.forEach(c=>{ read(c.title); read(c.text); });
op("plus"); assert.ok(view()[2]<original[2]);
op("minus"); assert.equal(get("#zoom").value,"100%");
op("expand"); assert.ok(doc.body.classList.contains("wide"));
pointer("down",1,120,110); pointer("down",2,220,110); pointer("move",2,320,110);
pointer("up",1,120,110); pointer("up",2,320,110);
assert.equal(get("#zoom").value,"200%");
const x = view()[0];
pointer("down",1,120,110,get("#room-P07 .ground"));
pointer("move",1,155,110); pointer("up",1,155,110);
assert.ok(view()[0]<x);
read(region.title);
op("fit"); assert.equal(get("#zoom").value,"100%");
tap("#room-P02 .ground");
focus("P02");
assert.ok(!doc.body.classList.contains("wide"));
let checks=0;
for (const r of all) {
  op("index");
  const query = get("#query");
  query.value = r.id.toLowerCase();
  query.dispatchEvent(new win.Event("input"));
  assert.equal(list("#results button").length,1);
  click('#results [data-room="'+r.id+'"]');
  assert.equal(get("#catalog").open,false);
  focus(r.id);
  read(r.name); read(r.w+" × "+r.h);
  read("约宽 "+(r.w/800).toFixed(1)+" 屏、高 "+(r.h/450).toFixed(1)+" 屏");
  const note = rooms.find(i=>i.id===r.id);
  if (note) [note.kind,...note.hard,note.soft,note.audit,note.freedom].filter(Boolean).forEach(read);
  else read("区外接点");
  for (const d of world.doors.filter(d=>[d.a,d.b].includes(r.id))) {
    const dest = d.a===r.id ? d.b : d.a;
    read(d.id);
    read(d.gate || "门本身无锁");
    click('#panel [data-room="'+dest+'"]');
    focus(dest);
    click('#panel [data-room="'+r.id+'"]');
    focus(r.id);
    checks++;
  }
}
assert.equal(checks,60);
for (const d of world.doors) {
  tap("#door-"+d.id+" .hit");
  focus(d.a); focus(d.b,"waypoint");
  read(d.id); read(d.gate || "门本身无锁");
}
page("pilot");
for(const id of pilot) focus(id,"pilot");
assert.deepEqual(list("#panel [data-room]").map(b=>b.dataset.room),pilot);
page("trip");
let stations = 0;
const used = new Set();
for (const [j,r] of routes.entries()) {
  const select = get("#route");
  select.value = String(j);
  select.dispatchEvent(new win.Event("change"));
  read(r.why);
  for (const [i,id] of r.path.entries()) {
    if(i) click('.row [data-step="'+i+'"]');
    const dest = r.path[i+1];
    const active = get("#atlas .port.selected");
    focus(id);
    read(r.notes[i]);
    assert.equal(get("[aria-current=step]").dataset.step,String(i));
    assert.equal(get(".row .soft").disabled,i===0);
    assert.equal(get(".row .primary").disabled,!dest);
    if(dest) {
      focus(dest,"waypoint");
      const d = world.doors.find(d=>d.a===id && d.b===dest || d.a===dest && d.b===id);
      assert.equal(active.id,"door-"+d.id);
      read(d.gate || "门本身无锁");
      used.add(d.id);
    } else assert.equal(active,null);
    stations++;
  }
  click(".current"); page("trip");
  focus(r.path.at(-1));
  click(".row .soft");
  focus(r.path.at(-2));
  click('.line[data-step="0"]');
  focus(r.path[0]);
}
assert.equal(used.size,world.doors.length);
page("task");
assert.equal(get("#task").value,task);
for (const [name,value] of [["handoff.json",example],["world-agent.txt","\uFEFF"+task]]) {
  const url = get('[download="'+name+'"]').getAttribute("href");
  assert.equal(decodeURIComponent(url.slice(url.indexOf(",")+1)),value);
  assert.equal(readFileSync(new URL(name,file),"utf8"),value);
}
let copied;
Object.defineProperty(win.navigator,"clipboard",{value:{writeText:async s=>{copied=s;}}});
op("copy");
await new Promise(setImmediate);
assert.equal(copied,task);
read("已复制");
win.navigator.clipboard.writeText = async () => { throw new Error("denied"); };
op("copy");
await new Promise(setImmediate);
read("长按");
assert.equal(get("#task").selectionStart,0);
assert.equal(get("#task").selectionEnd,task.length);
assert.ok(get('a[href="world-agent.html"]'));
const brief = readFileSync(new URL("world-agent.html", file), "utf8");
assert.ok(brief.slice(0,1024).includes('<meta charset="utf-8">'));
doc.body.innerHTML = brief.split("<body>")[1].split("</body>")[0];
assert.equal(get("pre").textContent,example);
assert.equal(get("article h1").textContent,task.split("\n")[0].slice(2));
for (const name of ["world-agent.txt","handoff.json"]) {
  assert.equal(get(`[download="${name}"]`).getAttribute("href"),name);
}
win.eval(get("script:last-of-type").textContent);
click("#copy");
await new Promise(setImmediate);
assert.equal(get("textarea").value,task);
assert.equal(get("textarea").selectionEnd,task.length);
copied = null;
win.navigator.clipboard.writeText = async s => { copied=s; };
click("#copy");
await new Promise(setImmediate);
assert.equal(copied,task);
assert.ok(get("textarea").hidden);
console.log(JSON.stringify({scope:"Offline DOM, 390×350 simulated map viewport, no browser or device",
  sha256:createHash("sha256").update(html).digest("hex"),rooms:rooms.length,external:world.external.length,
  checks,doors:used.size,routes:routes.length,stations,pilot:[...new Set(pilot)],zoom:true,copyAndFallback:true,downloads:true},null,2));
await win.happyDOM.close();
