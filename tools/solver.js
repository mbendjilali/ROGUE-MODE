// Usage : node tools/solver.js [numero de niveau]. Cherche au hasard, donc donne un maximum fiable du minimum, pas une preuve.
// Nombre minimal de coups par niveau : chaque deplacement compte, eteindre ou rallumer la lampe aussi, elle brule sur place hors
// de l'ombre, et on peut agir pendant qu'elle est en route.
const L=require('./logic.js');
const mk=L.open;const {NX,NY,CELL}=L,N=NX*NY,R=(a,b)=>a+Math.random()*(b-a);
const D=new Int32Array(N),T=new Int32Array(N);
const under=(S,c)=>{const x=c%NX*CELL+5,y=(c/NX|0)*CELL+5,q=S.start;if(x>=q.x&&y>=q.y&&x<=q.x+q.w&&y<=q.y+q.h)return true;return S.wins.some(w=>x>w.x+14&&x<w.x+w.w-14&&y>w.y+14&&y<w.y+w.h-14)};
// Ou peut-on trainer la fenetre w ? Elle glisse de 10 en 10 pixels sans jamais traverser un obstacle.
function region(S,w){
  const G=10,C=162,ox=w.x%G,oy=w.y%G,seen=new Uint8Array(C*92),q=[[w.x/G|0,w.y/G|0]],out=[];seen[q[0][1]*C+q[0][0]]=1;
  for(let h=0;h<q.length;h++){const[i,j]=q[h];out.push([i*G+ox,j*G+oy]);for(const[u,v]of[[i+1,j],[i-1,j],[i,j+1],[i,j-1]]){if(u<0||v<0||u>=C||v>=92||seen[v*C+u])continue;seen[v*C+u]=1;if(L.legal(S,w,u*G+ox,v*G+oy))q.push([u,v])}}
  return out}
// Ou peut-elle etre au coup suivant ? calm : on attend toujours qu'elle s'arrete, sans jouer sur le moment.
// to : la porte visee ; elle prend toujours la plus proche de celles qu'elle peut atteindre, et une autre porte fait echouer.
function after(S,g,c,beam,calm,to){
  L.seek(S);L.shadeGrid(S,g);if(!g[c])return null;L.flood(g,[c],D);
  if(S.open){let b=null,bd=1e9;for(const e of S.exits)if(e.found)for(const k of L.doorCells(e))if(D[k]>=0&&D[k]<bd){bd=D[k];b=e}if(b)return!to||b.e===to?{win:true}:null}
  const r=L.rest(S,g,D);if(r<0)return{stops:[c]};if(beam)return{stops:under(S,r)||r===c&&under(S,c)?[r]:[]};if(calm)return{stops:[r]};
  const stops=[r];L.flood(g,[r],T);let k=c,p=[c];while(T[k]>0){let b=k;for(const q of[k-1,k+1,k-NX,k+NX])if(T[q]>=0&&T[q]<T[b])b=q;if(b===k)break;k=b;p.push(k)}
  stops.push(c,p[p.length/2|0]);if(p.length>12)stops.push(p[Math.random()*p.length|0]);return{stops:[...new Set(stops)]}}
// flips : nombre maximal d'interrupteurs. Un coup s'ecrit [fenetre, x, y], ['L', x, y] pour la lampe, ['N'] pour l'interrupteur.
function search(l,{maxD=6,width=50,tries=60,beam=!!l.beam,flips=l.night?9:0,calm=false,from,to,root}={}){
  const S=mk(l,from,root),g=new Uint8Array(N),m=L.mid(S.start),ex=L.mid(S.exits.find(e=>!to||e.e===to)),mov=l.wins.map((w,i)=>w.fixed?-1:i).filter(i=>i>=0);
  const sc=c=>-Math.hypot(c%NX*CELL+5-ex.x,(c/NX|0)*CELL+5-ex.y);
  const set=s=>{s.w.forEach((p,i)=>{S.wins[i].x=p[0];S.wins[i].y=p[1]});S.lamp={x:s.l[0],y:s.l[1]};S.night=!!(s.n&1);S.exits.forEach((e,i)=>e.found=s.f[i])},seen=()=>S.exits.map(e=>e.found);
  let a=after(S,g,L.cellOf(m.x,m.y),beam,calm,to);if(!a)return null;if(a.win)return{d:0,h:[]};
  const st=L.cellOf(m.x,m.y);let F=[...new Set([...a.stops,...(calm?[]:[st])])].map(c=>({w:l.wins.map(w=>[w.x,w.y]),l:[l.lamp.x,l.lamp.y],n:0,f:seen(),c,h:[]}));
  for(let d=1;d<=maxD;d++){let O=[];const per=Math.ceil(width*tries/F.length);
    for(const f of F){set(f);const reach=mov.map(i=>region(S,S.wins[i]));for(let t=0;t<per;t++){const n={w:f.w.map(p=>[...p]),l:[...f.l],n:f.n,f:f.f,c:f.c,h:f.h};let what;
      if(!t){if(f.n>=flips)continue;n.n++;what=['N']}
      else if(l.move&&(!mov.length||Math.random()<.45)){n.l=[R(40,1560)|0,R(76,860)|0];what=['L',...n.l]}else{if(!mov.length)continue;const k=Math.random()*mov.length|0,p=reach[k][Math.random()*reach[k].length|0];n.w[mov[k]]=[...p];what=[mov[k],...p]}
      set(n);const r=after(S,g,f.c,beam,calm,to);if(!r)continue;n.f=seen();const h=[...f.h,what];if(r.win)return{d,h,c:f.c};for(const c of r.stops)O.push({...n,c,h})}}
    O.sort((p,q)=>sc(q.c)-sc(p.c));const pick=[],had={};for(const o of O){const k=o.c*2+(o.n&1);had[k]=(had[k]||0)+1;if(had[k]<=2)pick.push(o);if(pick.length>=width*.6)break}for(let i=0;i<width*.4&&O.length;i++)pick.push(O[Math.random()*O.length|0]);F=pick;if(!F.length)return null}
  return null}
// Rejoue une solution, chaque geste decale au hasard d'au plus jitter pixels : gagne-t-elle encore ? Mesure la marge laissee au joueur.
function replay(l,h,jitter=0,from,to,root){
  const S=mk(l,from,root),g=new Uint8Array(N),m=L.mid(S.start),q=()=>Math.round(R(-jitter,jitter));let c=L.cellOf(m.x,m.y),r=after(S,g,c,l.beam,true,to);
  for(const a of h){if(!r||r.win||!r.stops.length)return false;c=r.stops[0];if(a[0]==='N')S.night=!S.night;else if(a[0]==='L')S.lamp={x:a[1]+q(),y:a[2]+q()};else{const w=S.wins[a[0]],x=a[1]+q(),y=a[2]+q();if(!L.legal(S,w,x,y))return false;w.x=x;w.y=y}
    r=after(S,g,c,l.beam,true,to)}
  return!!(r&&r.win)}
const margin=(l,h,{jitter=12,n=40,from,to,root}={})=>{let k=0;for(let i=0;i<n;i++)if(replay(l,h,jitter,from,to,root))k++;return k/n};
module.exports={region,replay,margin,search,after,under,R,mk,L};
if(require.main===module){const ls=require('../game/levels.json');const only=process.argv[2];ls.forEach((l,i)=>{if(only&&+only!==i+1||l.doors)return;const r=[];for(let k=0;k<4;k++)r.push(search(l));const b=r.filter(Boolean).sort((a,b)=>a.d-b.d);console.log('niveau',i+1,'coups',r.map(x=>x?x.d:'-').join(' '),JSON.stringify(b[0]))})}
