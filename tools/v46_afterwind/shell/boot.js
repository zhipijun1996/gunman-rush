'use strict';
const $=s=>document.getElementById(s);
const cfg=__GODOT_CONFIG__;
cfg.executable="game/index";cfg.mainPack="index.pck";
cfg.canvas=$("game");
cfg.canvasResizePolicy=0;
cfg.ensureCrossOriginIsolationHeaders=false;
cfg.fileSizes={"index.pck":cfg.fileSizes["index.pck"],"game/index.wasm":cfg.fileSizes["index.wasm"]};
const bundles=__FILES__;
const total=bundles.wasm.bytes+bundles.pck.bytes;
let received=0;
function say(text){$('info').textContent=text}
async function part(src){
 const req=await fetch("game/"+src);
 if(!req.ok)throw new Error("资源下载失败 "+req.status);
 const raw=await req.arrayBuffer();
 received+=raw.byteLength;
 const done=Math.min(100,Math.floor(received/total*100));
 $('bar').value=done;
 say(done===100?"正在唤醒时钟…":"正在载入三间房　"+done+"%");
 return raw;
}
async function bellLoad(file){
 const type=file.split(".").pop(),spec=bundles[type];
 if(!spec)return fetch(file);
 const data=await Promise.all(spec.parts.map(part));
 const compressed=new Blob(data);
 if(compressed.size!==spec.bytes)throw new Error('资源长度异常，请重新加载');
 const decoded=compressed.stream().pipeThrough(new DecompressionStream('gzip'));
 return new Response(decoded,{headers:{'Content-Type':type==='wasm'?'application/wasm':'application/octet-stream'}});
}
function failed(message){
 $('game').hidden=true;$('intro').hidden=false;
 document.body.classList.remove('playing');$('retry').hidden=false;$('bar').hidden=true;
 say(String(message).slice(0,148));
}
window.addEventListener('contextmenu',e=>{if(e.target===$('game'))e.preventDefault()});
async function start(mode){
 $('play').disabled=$('tour').disabled=$('resume').disabled=true;
 const url=new URL(location.href);
 url.searchParams.set('mode',mode);
 history.replaceState(null,'',url);
 try{
   if(typeof Engine==='undefined')throw new Error('引擎载入失败，请刷新');
   if(!window.DecompressionStream)throw new Error('请使用新版 Safari 或 Chrome 打开');
   if(!Engine.isWebGLAvailable(2))throw new Error('浏览器没有开启 WebGL 2，请在系统浏览器打开');
   $('bar').hidden=false;say('正在准备场景…');
   $('game').hidden=false;$('game').style.visibility='hidden';const engine=new Engine(cfg);
   await engine.startGame({onExit:code=>failed('游戏已退出 '+code)});
   $('game').style.visibility='visible';$('intro').hidden=true;$('game').hidden=false;document.body.classList.add('playing');$('game').focus();
 }catch(err){console.error(err);failed(err.message||'网络中断，请重试')}
}
$('play').onclick=()=>start('fresh');
$('tour').onclick=()=>start('tour');
$('resume').onclick=()=>start('resume');
try {
 const row=JSON.parse(localStorage.getItem('afterwind1'));
 if(Array.isArray(row) && row.length===6){
   $('resume').hidden=false;
   $('resume').textContent='继续 · '+['收割场','磨坊','钟庭'][row[5]];
   $('play').textContent='新一轮';
   $('play').classList.remove('primary');
   say('同一浏览器保留机关和收集进度 · 新一轮会覆盖进度');
 }
}catch(e){}
