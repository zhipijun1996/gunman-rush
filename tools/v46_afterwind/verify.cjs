const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict'),path=require('node:path');
const dist=process.argv[2],src=process.argv[3];
const controls={};
const env={
  document:{getElementById:id=>controls[id]??={}},
  window:{addEventListener(){}},location:{search:''},URLSearchParams,Blob,Response,DecompressionStream,
  fetch:async p=>new Response(fs.readFileSync(path.join(dist,p)))
};
vm.createContext(env);
vm.runInContext(fs.readFileSync(path.join(dist,'game/boot.js'),'utf8'),env);
(async()=>{
 for(let target of ['game/index.wasm','index.pck']){
  const response=await env.bellLoad(target);
  if(target.endsWith('wasm'))await WebAssembly.compileStreaming(response.clone());
  const data=Buffer.from(await response.arrayBuffer());
  assert(data.equals(fs.readFileSync(path.join(src,path.basename(target)))));
  console.log('Verified',target,data.length);
 }
 assert.equal(controls.bar.value,100);
})().catch(e=>{console.error(e);process.exit(1)});
