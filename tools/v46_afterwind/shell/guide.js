const el=id=>document.getElementById(id);
const film=el('film'), tabs=[...document.querySelectorAll('nav button')];
const chapters=[
 [[0,'乘风上行'],[7.8,'落入磨坊'],[17,'击开铜扣'],[24.3,'绕回麦田']],
 [[0,'越过麦渠'],[7.3,'找棘轮'],[17.5,'飞越缺口'],[22.8,'探钟顶']]
];
const names=['逆风收割场','倒悬磨坊','风止钟庭'];
let active=0;
for (const [id,x,rest,w,type] of decks) {
 const y=({pawl:-165,echo:-763})[id]??rest;
 const line=document.createElementNS('http://www.w3.org/2000/svg','path');
 line.setAttribute('d','M'+x+' '+y+'h'+w);
 line.setAttribute('stroke',type==='lift'?'#c48853':'#988fa9');
 el('floor').appendChild(line);
}
function update(){
 const trace=trails[active], t=film.currentTime||0;
 const [x,y,room]=trace[Math.min(trace.length-1,Math.floor(t*12))];
 el('cursor').setAttribute('cx',x);
 el('cursor').setAttribute('cy',y);
 el('position').textContent=names[room]+' · 00:'+String(Math.floor(t)).padStart(2,'0');
 document.querySelectorAll('.chapters button').forEach((btn,i)=>{
   btn.setAttribute('aria-current',t>=chapters[active][i][0] && t<(chapters[active][i+1]?.[0]??Infinity));
 });
}
function pick(i){
 const tag=['sunset','channel'][i];
 if(i!==active) {
   film.pause();film.poster=tag+'.jpg';film.src=tag+'.mp4';film.load();
   active=i;
 }
 tabs.forEach((b,j)=>b.setAttribute('aria-pressed',i===j));
 film.setAttribute('aria-label',tabs[i].textContent+'实机录屏');
 el('direct').href=tag+'.mp4';
 el('caption').textContent=['登上翼架，击开磨坊铜扣，让短桥升起。','沿麦渠躲过锯轮，跳过铜扣，反冲直达上层。'][i];
 document.querySelector('.chapters').replaceChildren(...chapters[i].map(([t,label])=>{
   const b=document.createElement('button'),s=document.createElement('small');
   s.textContent='00:'+String(Math.floor(t)).padStart(2,'0');
   b.append(s,label);
   b.onclick=()=>{film.currentTime=t;film.play().catch(()=>{});};
   return b;
 }));
 for(const [n,id] of [[i,'route'],[1-i,'other']])el(id).setAttribute('points',trails[n].map(([x,y])=>x+','+y).join(' '));
 update();
}
tabs.forEach((b,i)=>b.onclick=()=>pick(i));
film.addEventListener('timeupdate',update);
film.addEventListener('seeked',update);
pick(0);
