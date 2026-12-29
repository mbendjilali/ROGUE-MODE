// Usage : node tools/solver.js [numero de niveau]. Cherche au hasard, donc donne un maximum fiable du minimum, pas une preuve.
// Nombre minimal de coups par niveau : chaque deplacement compte, eteindre ou rallumer la lampe aussi, elle brule sur place hors
// de l'ombre, et on peut agir pendant qu'elle est en route.
const L=require('./logic.js');
const mk=l=>({wins:l.wins.map(w=>({...w})),cells:l.cells||[],start:l.start,exit:l.exit,lamp:{...l.lamp},night:false});const {NX,NY,CELL}=L,N=NX*NY,R=(a,b)=>a+Math.random()*(b-a);
const D=new Int32Array(N),T=new Int32Array(N);
const under=(S,c)=>{const x=c%NX*CELL+5,y=(c/NX|0)*CELL+5,q=S.start;if(x>=q.x&&y>=q.y&&x<=q.x+q.w&&y<=q.y+q.h)return true;return S.wins.some(w=>x>w.x+14&&x<w.x+w.w-14&&y>w.y+14&&y<w.y+w.h-14)};
// Ou peut-elle etre au coup suivant ? calm : on attend toujours qu'elle s'arrete, sans jouer sur le moment.
function after(S,g,c,beam,calm){
  L.shadeGrid(S,g);if(!g[c])return null;L.flood(g,[c],D);const e=L.exitCells(S);if(e.some(k=>D[k]>=0))return{win:true};
  const r=L.rest(S,g,D);if(r<0)return{stops:[c]};if(beam)return{stops:under(S,r)||r===c&&under(S,c)?[r]:[]};if(calm)return{stops:[r]};
  const stops=[r];L.flood(g,[r],T);let k=c,p=[c];while(T[k]>0){let b=k;for(const q of[k-1,k+1,k-NX,k+NX])if(T[q]>=0&&T[q]<T[b])b=q;if(b===k)break;k=b;p.push(k)}
  stops.push(c,p[p.length/2|0]);if(p.length>12)stops.push(p[Math.random()*p.length|0]);return{stops:[...new Set(stops)]}}
// flips : nombre maximal d'interrupteurs. Un coup s'ecrit [fenetre, x, y], ['L', x, y] pour la lampe, ['N'] pour l'interrupteur.
function search(l,{maxD=6,width=50,tries=60,beam=!!l.beam,flips=l.night?9:0,calm=false}={}){
  const S=mk(l),g=new Uint8Array(N),m=L.mid(l.start),ex=L.mid(l.exit),mov=l.wins.map((w,i)=>w.fixed?-1:i).filter(i=>i>=0);
  const sc=c=>-Math.hypot(c%NX*CELL+5-ex.x,(c/NX|0)*CELL+5-ex.y);
  const set=s=>{s.w.forEach((p,i)=>{S.wins[i].x=p[0];S.wins[i].y=p[1]});S.lamp={x:s.l[0],y:s.l[1]};S.night=!!(s.n&1)};
  let a=after(S,g,L.cellOf(m.x,m.y),beam,calm);if(a.win)return{d:0,h:[]};
  const st=L.cellOf(m.x,m.y);let F=[...new Set([...a.stops,...(calm?[]:[st])])].map(c=>({w:l.wins.map(w=>[w.x,w.y]),l:[l.lamp.x,l.lamp.y],n:0,c,h:[]}));
  for(let d=1;d<=maxD;d++){let O=[];const per=Math.ceil(width*tries/F.length);
    for(const f of F)for(let t=0;t<per;t++){const n={w:f.w.map(p=>[...p]),l:[...f.l],n:f.n,c:f.c,h:f.h};let what;
      if(!t){if(f.n>=flips)continue;n.n++;what=['N']}
      else if(l.move&&(!mov.length||Math.random()<.45)){n.l=[R(40,1560)|0,R(76,860)|0];what=['L',...n.l]}else{if(!mov.length)continue;set(f);const i=mov[Math.random()*mov.length|0],w=S.wins[i];let k=0,x,y;do{x=R(0,1600-w.w)|0;y=R(36,900-w.h)|0}while(!L.legal(S,w,x,y)&&++k<30);if(k>=30)continue;n.w[i]=[x,y];what=[i,x,y]}
      set(n);const r=after(S,g,f.c,beam,calm);if(!r)continue;const h=[...f.h,what];if(r.win)return{d,h,c:f.c};for(const c of r.stops)O.push({...n,c,h})}
    O.sort((p,q)=>sc(q.c)-sc(p.c));const pick=[],seen={};for(const o of O){const k=o.c*2+(o.n&1);seen[k]=(seen[k]||0)+1;if(seen[k]<=2)pick.push(o);if(pick.length>=width*.6)break}for(let i=0;i<width*.4&&O.length;i++)pick.push(O[Math.random()*O.length|0]);F=pick;if(!F.length)return null}
  return null}
module.exports={search,after,under,R,mk,L};
if(require.main===module){const ls=require('../game/levels.json');const only=process.argv[2];ls.forEach((l,i)=>{if(only&&+only!==i+1)return;const r=[];for(let k=0;k<4;k++)r.push(search(l));const b=r.filter(Boolean).sort((a,b)=>a.d-b.d);console.log('niveau',i+1,'coups',r.map(x=>x?x.d:'-').join(' '),JSON.stringify(b[0]))})}
