// Offline bootstrap test. Run separately with Node 22+ after web.py.
// Use the shipped Godot preloader, substituting only the DOM and Wasm runtime.
import { readFileSync } from 'node:fs';
import { strict as assert } from 'node:assert';
import { createHash } from 'node:crypto';
import vm from 'node:vm';

const dist = new URL('../../build/m5/web-dist/',import.meta.url);
const read = name => readFileSync(new URL(name,dist));
const sha = bytes => createHash('sha256').update(new Uint8Array(bytes)).digest('hex');
const info = JSON.parse(read('build-info.json'));
const html = read('index.html');
assert.equal(sha(html),info.index_sha256);
const code = html.toString().match(/<script>([^]*?)<\/script>/)[1];
class Element { focus() {} getContext() { return {}; } }
const elements = Object.fromEntries([...html.toString().matchAll(/id="(.*?)"/g)].map(m => [m[1],new Element()]));
for (const query of ['', '?room=P07', '?room=P06']) {
  const unavailable = query === '?room=P06';
  const room = query === '?room=P07' ? 'P07' : 'P06';
  let launched = false;
  const ctx = vm.createContext({
    ReadableStream, Response, Uint8Array, ArrayBuffer, TransformStream, DecompressionStream, URLSearchParams, navigator:{language:'zh-CN'},
    console, setTimeout, clearTimeout, requestAnimationFrame:()=>{}, isSecureContext:true,
    HTMLCanvasElement:Element, location:{search:query}, addEventListener:()=>{},
    fetch:async name => unavailable ? new Response(null,{status:503}) : new Response(read(name)),
    document:{
      documentElement:{}, getElementById:id=>elements[id], createElement:()=>new Element(),
      head:{appendChild(script) {
        vm.runInContext(read(script.src).toString(),ctx);
        ctx.Godot = async config => {
          await new Promise(resolve => config.instantiateWasm({},resolve));
          return {
            initFS:async()=>{},
            initConfig:cfg => assert.equal(cfg.canvasResizePolicy,0),
            copyToFS(name,data) {
              assert.equal(name,'game.pck');
              assert.equal(sha(data),info.files.pck.sha256);
            },
            callMain(args) {
              assert.deepEqual([...args],['--main-pack','game.pck','--',room]);
              ctx.roomReady();
              launched = true;
            }
          };
        };
        script.onload();
      }}
    },
    WebAssembly:{async instantiateStreaming(response) {
      const data = await (await response).arrayBuffer();
      assert.equal(sha(data),info.files.wasm.sha256);
      assert(WebAssembly.validate(data));
      return {};
    }}
  });
  ctx.window = ctx;
  vm.runInContext(code,ctx);
  if (unavailable) {
    let reloaded = false;
    ctx.console = { ...console, error() {} };
    ctx.location.reload = () => { reloaded = true; };
    await elements.windowed.onclick();
    assert(!launched);
    assert.match(elements.status.textContent,/503/);
    assert.equal(elements.retry.hidden,false);
    elements.retry.onclick();
    assert(reloaded);
    console.log('Download failure and retry OK');
    continue;
  }
  await elements.windowed.onclick();
  assert(launched);
  assert.equal(elements.cover.hidden,true);
  assert.equal(elements.progress.value,100);
  console.log(room,'offline bootstrap OK');
}
