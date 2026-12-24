// node tools/m7/delivery/phone.mjs [build folder containing m7.json and dist/]
import assert from "node:assert/strict";
import {createHash} from "node:crypto";
import {readFileSync, statSync} from "node:fs";
import {createRequire} from "node:module";
import {pathToFileURL} from "node:url";
const require = createRequire(import.meta.url);
const {Window} = await import(pathToFileURL(require.resolve("happy-dom", {
  paths:[process.cwd()+"/build/m6/ui/mock",process.cwd()+"/tools/m6/test",process.cwd()]
})).href);
const out = process.argv[2] || "/dev/shm/m7phone";
const report = JSON.parse(readFileSync(out+"/m7.json","utf8"));
for (const [path,digest] of Object.entries(report.built)) {
  const bytes = readFileSync(out+"/dist/"+path);
  assert.ok(bytes.length < 24*1024*1024,path);
  assert.equal(createHash("sha256").update(bytes).digest("hex"),digest,path);
}
const file = pathToFileURL(out+"/dist/m7/index.html");
const html = readFileSync(file,"utf8");
const win = new Window({url:file.href,width:390,height:844,
  settings:{disableJavaScriptFileLoading:true,disableCSSFileLoading:true,disableIframePageLoading:true}});
const doc = win.document;
doc.body.innerHTML = html.split("<body>")[1].split("</body>")[0];
const get = q => doc.querySelector(q), list = q => [...doc.querySelectorAll(q)];
assert.ok(get('a[href="map.png"][download]'));
assert.ok(get('a[href="film.mp4"]'));
assert.ok(get(".take").textContent.includes("P07"));
assert.ok(get(".take").textContent.includes("脚本触控"));
const png = readFileSync(new URL("map.png",file));
assert.equal(png.readUInt32BE(0),0x89504e47);
assert.deepEqual([png.readUInt32BE(16),png.readUInt32BE(20)],
  get("#sheet").getAttribute("viewBox").split(" ").map(Number).slice(2));
assert.equal(png[25],6); // RGB + alpha
for (const el of list("[href],[src],[poster]")) {
  for (const attr of ["src","href","poster"]) {
    const link = el.getAttribute(attr);
    if (link?.startsWith("#")) assert.ok(get(link));
    else if(link) assert.ok(statSync(new URL(link,file)).size,link);
  }
}
const view = get("#viewport"), stage = get("#stage"), viewer = get("dialog");
const dims = () => stage.getAttribute("viewBox").split(" ").map(Number);
Object.defineProperties(view,{clientWidth:{value:374},clientHeight:{value:710}});
view.setPointerCapture = () => {};
const clips = list("video");
assert.equal(clips.length,report.built["m7/extra.mp4"] ? 2 : 1);
let playing = null, ready = 0;
for (const clip of clips) {
  clip.play = async () => {playing = clip; clip.onplay();};
  clip.pause = () => {if (clip===playing) playing = null;};
  Object.defineProperties(clip,{readyState:{get:()=>ready},currentTime:{value:0,writable:true}});
}
win.eval(get("script").textContent);
const video = clips[0], select = get("#jump"), cues = list("[data-sec]");
assert.equal(cues.length,report.cues.length);
cues.at(-1).click();
assert.ok(playing===video);
ready = 1;
video.onloadedmetadata();
assert.equal(video.currentTime,report.cues.at(-1)[0]);
for (const [i,[t,s]] of report.cues.entries()) {
  assert.ok(cues[i].textContent.includes(s));
  cues[i].click();
  assert.equal(video.currentTime,t);
  video.currentTime = 0;
  video.ontimeupdate();
  select.value=String(i);
  select.onchange();
  assert.equal(video.currentTime,t);
  video.ontimeupdate();
  assert.equal(get('[aria-current="step"]').dataset.sec,String(t));
}
assert.equal(list(".card").length,6);
assert.equal(list("#sheet image").length,6);
assert.equal(new Set(list("[data-door]").map(d=>d.dataset.door)).size,6);
const pointer = (action,pointerId,clientX,clientY=350) =>
  view["onpointer"+action]({button:0,pointerId,clientX,clientY});
for (const button of list("[data-id]")) {
  button.click();
  assert.ok(viewer.open);
  assert.ok(playing === null);
  const all = button.dataset.id==="all";
  if (all) {
    assert.ok(get("#stage #sheet"));
    get("#legend").click();
    assert.equal(get("#marks").style.display,"none");
  } else {
    assert.equal(get("#open").getAttribute("href"),button.dataset.id+".png");
    assert.equal(get("#stage image").getAttribute("href"),button.dataset.id+".png");
  }
  const orig = dims();
  pointer("down",1,130);
  pointer("down",2,230);
  pointer("move",2,330);
  assert.equal(dims()[2],orig[2]/2);
  const x = dims()[0];
  pointer("up",2,330);
  pointer("move",1,170);
  assert.ok(dims()[0]<x);
  pointer("cancel",1,170);
  get("#fit").click();
  assert.deepEqual(dims(),orig);
  get("#plus").click();
  assert.ok(dims()[2]<orig[2]);
  get("#close").click();
  await new Promise(setImmediate);
  assert.ok(!viewer.open);
  assert.ok(get("#overview #sheet"));
  assert.notEqual(get("#marks").style.display,"none");
}
console.log({scope:"Simulated DOM only. No playback, rendering or device checks.",
  version:report.version,rooms:6,doors:report.ports,cues:cues.length,clips:clips.length,
  verified:Object.keys(report.built).length,pinch:true,pan:true,fit:true});
await win.happyDOM.close();
