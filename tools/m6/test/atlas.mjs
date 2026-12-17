// Exercise the shipped HTML, SVG ids and JSON together. DOM only, no browser.
// Run from project root with node tools/m6/test/atlas.mjs
import { Window } from "happy-dom";
import { readFileSync } from "node:fs";
import { createHash } from "node:crypto";
import assert from "node:assert/strict";
import { pathToFileURL } from "node:url";

const file = process.argv[2] ? pathToFileURL(process.argv[2]) : new URL("../../../build/m6/dist/index.html",import.meta.url);
const html = readFileSync(file, "utf8");
const window = new Window({url:file.href});
const doc = window.document;
doc.body.innerHTML = html.split("<body>")[1].split("</body>")[0];
const find = s => doc.querySelector(s);
const list = s => [...doc.querySelectorAll(s)];
const {plan,light,rooms,overview} = JSON.parse(find("#m6-data").textContent);
const external = [...new Set(plan.edges.flatMap(e => [e.a,e.b]).filter(id=>!id.startsWith("P")))];
assert.equal(plan.rooms.length,22);
assert.equal(plan.routes.length,7);
assert.equal(light.length,5);
assert.equal(external.length,7);
assert.equal(plan.edges.length,36);
assert.ok(overview.length > 0);
const stage = find("#m6-stage"), map = find("#m6-stage svg");
// Happy DOM has no layout engine. Use real room transforms and center markers,
// approximate the painted extent of a room and supply a phone viewport.
Object.defineProperties(stage,{clientWidth:{value:352},clientHeight:{value:248}});
const transforms = new Map();
for(const node of [map,...list("#m6-stage [id^=room-], #m6-stage [data-center]")]) {
  let x=0, y=0;
  for (let n=node; n && n!==map; n=n.parentElement) {
    const m=n.getAttribute("transform")?.match(/translate\(\s*([-.\d]+)[ ,]+([-.\d]+)/);
    if (m) { x+=+m[1]; y+=+m[2]; }
  }
  transforms.set(node,{x,y});
  node.getScreenCTM = () => new window.DOMMatrix().translate(x,y);
  node.getBBox = () => node.hasAttribute("data-center")
    ? {x:+node.getAttribute("cx")-1,y:+node.getAttribute("cy")-1,width:2,height:2}
    : {x:-110,y:-80,width:220,height:175};
}
stage.setPointerCapture = () => {};
window.eval(find("script:last-of-type").textContent);
const click = selector => {
  const b=find(selector);
  assert.ok(b && !b.disabled,"Not clickable: "+selector);
  b.click();
};
const text = () => find("#m6-pages").textContent;
const includes = value => assert.ok(text().includes(value),value);
const choose = (selector,index) => {
  const select=find(selector);
  select.value=String(index);
  select.dispatchEvent(new window.Event("change",{bubbles:true}));
};
function view() {
  const v=map.getAttribute("viewBox").split(/\s+/).map(Number);
  assert.equal(v.length,4);
  assert.ok(v.every(Number.isFinite));
  return v;
}
function focused(id,cls="m6-now") {
  const node=find("#room-"+id);
  assert.ok(node.classList.contains(cls),id+" "+cls);
  const [x,y,w,h]=view(), center=transforms.get(node);
  assert.ok(center.x>=x && center.x<=x+w && center.y>=y && center.y<=y+h,"focus "+id);
}
const search = q => {
  click("#m6-search");
  const input=find("#m6-filter");
  input.value=q;
  input.dispatchEvent(new window.Event("input"));
};
const lookup = id => {
  search(id.toLowerCase());
  assert.equal(list("#m6-results button").length,1);
  click('#m6-results button[data-room="'+id+'"]');
  assert.equal(find("#m6-catalog").open,false);
  focused(id);
};
const roomName = id => plan.rooms.find(r=>r.id===id)?.name || find("#room-"+id).getAttribute("data-name");

includes(plan.title);
includes(plan.lead);
assert.ok(find("#m6-image").hidden);
assert.ok(find("#m6-download").href.startsWith("blob:"));
assert.equal(list("#m6-stage [id^=room-]").length,29);
assert.equal(list("#m6-stage [id^=edge-]").length,plan.edges.length);
for(const [i,item] of overview.entries()) {
  click('#m6-pages [data-chapter="'+i+'"]');
  includes(item.title); includes(item.text);
  click("#m6-tabs [data-mode=read]");
}
click("#m6-tabs [data-mode=notes]");
includes(plan.idea);
for(const g of Object.values(plan.gates)) includes(g);
click("#m6-tabs [data-mode=area]");
for(const [i,zone] of light.entries()){
  choose("#m6-zone",i);
  includes(zone.title); includes(zone.text);
  const ids=plan.rooms.filter(r=>r.zone===zone.zone).map(r=>r.id);
  assert.deepEqual(list("#m6-pages [data-room]").map(el=>el.dataset.room),ids);
  for(const id of ids) assert.ok(!find("#room-"+id).classList.contains("m6-dim"));
  click("#m6-pages [data-room]");
  focused(ids[0]);
  click("#m6-pages [data-area]");
  assert.equal(find("#m6-zone option[selected]").value,String(i));
}
let exitChecks=0;
for(const id of [...plan.rooms.map(r=>r.id),...external]) {
  lookup(id);
  includes(roomName(id));
  if(external.includes(id)) includes("区外接点");
  else {
    const room=plan.rooms.find(r=>r.id===id), detail=rooms.find(r=>r.id===id);
    for(const value of [room.beat,room.landmark,room.role,detail.size,detail.space,detail.play,detail.choice,detail.returning,detail.art]) includes(value);
    assert.equal(list("#m6-pages details").length,2);
    for(const d of list("#m6-pages details")) { assert.equal(d.open,false); d.open=true; }
  }
  for (const e of plan.edges.filter(e=>e.a===id || e.b===id)) {
    const to=e.a===id?e.b:e.a;
    click('#m6-pages [data-room="'+to+'"]');
    focused(to);
    click('#m6-pages [data-room="'+id+'"]');
    focused(id);
    exitChecks++;
  }
}
for(const q of [plan.rooms[0].name,plan.rooms[0].landmark,plan.rooms[0].zone]) {
  search(q);
  assert.ok(find('#m6-results [data-room="'+plan.rooms[0].id+'"]'));
  click("#m6-results button");
}
click("#m6-tabs [data-mode=tour]");
let checks=0;
const routeLog=[];
for(const [k,route] of plan.routes.entries()) {
  choose("#m6-trip",k);
  const path=route.path, n=path.length;
  const captions=[];
  function verify(i) {
    const id=path[i], next=path[i+1];
    focused(id);
    assert.equal(find(".here").dataset.room,id);
    assert.ok(find(".here").textContent.includes("第 "+(i+1)+" / "+n+" 站"));
    assert.equal(find('[aria-current="step"]').dataset.step,String(i));
    assert.equal(find('[aria-label="上一站"]').disabled,!i);
    assert.equal(find('[aria-label="下一站"]').disabled,!next);
    assert.ok(find(".station"), "Missing route caption. Rebuild with python3 tools/m6/build.py");
    const caption=find(".station").textContent.trim();
    assert.ok(caption.length>=6,route.id+" "+id);
    if(captions[i]) assert.equal(caption,captions[i]);
    captions[i]=caption;
    if(i===0) includes(route.why);
    else assert.ok(!text().includes(route.why));
    if(i>1 && id===path[i-2]) assert.ok(find(".here").textContent.includes("原路返回"));
    if(path.indexOf(id)<i) {
      assert.notEqual(captions[path.indexOf(id)],caption,"Repeated prompt "+route.id+" "+id);
      assert.ok(!find(".here").textContent.includes("初到"));
    }
    const active=list('#m6-stage [id^=edge-].m6-now');
    assert.equal(active.length,next?1:0);
    if(next) {
      focused(next,"m6-next");
      assert.ok(find(".leg").textContent.includes(roomName(next)));
      const edge=plan.edges.findIndex(e=>e.a===id && e.b===next || !e.one && e.b===id && e.a===next);
      assert.equal(active[0].id,"edge-"+edge);
    } else includes("已到终点");
    checks++;
  }
  verify(0);
  for(let i=1;i<n;i++) { click('[aria-label="下一站"]'); verify(i); }
  click(".here");
  focused(path.at(-1));
  click("#m6-tabs [data-mode=tour]");
  verify(n-1);
  for(let i=n-2;i>=0;i--) { click('[aria-label="上一站"]'); verify(i); }
  const mid=Math.floor(n/2);
  click('.line[data-step="'+mid+'"]');
  verify(mid);
  click('.links [data-step="0"]');
  verify(0);
  routeLog.push(route.id+" "+n);
}
click('[data-op="fit"]');
assert.equal(find("#m6-scale").value,"100%");
click('[data-op="plus"]');
assert.equal(find("#m6-scale").value,"155%");
click('[data-op="minus"]');
assert.equal(find("#m6-scale").value,"100%");
click('[data-op="expand"]');
assert.ok(doc.body.classList.contains("wide"));
click('[data-op="expand"]');
assert.ok(!doc.body.classList.contains("wide"));
const pointer=(event,pointerId,clientX,clientY,target=stage) => stage["onpointer"+event]({target,button:0,pointerId,clientX,clientY});
pointer("down",1,120,110); pointer("down",2,220,110); pointer("move",2,320,110);
pointer("up",2,320,110); pointer("up",1,120,110);
assert.equal(find("#m6-scale").value,"200%");
const x0=view()[0];
pointer("down",1,120,100); pointer("move",1,155,100); pointer("up",1,155,100);
assert.notEqual(view()[0],x0);
pointer("down",1,160,100,find("#room-P03 [data-center]"));
pointer("up",1,160,100);
focused("P03");
assert.equal(find("#m6-tabs [data-mode=read]").getAttribute("aria-pressed"),"true");
console.log(JSON.stringify({sha256:createHash("sha256").update(html).digest("hex"),rooms:rooms.length,external:external.length,exitChecks,zones:light.length,chapters:overview.length,routes:routeLog,checks,zoom:"OK",scope:"Offline DOM with simulated SVG layout, no browser"},null,2));
await window.happyDOM.close();
