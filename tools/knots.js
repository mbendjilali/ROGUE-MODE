// Puzzles de la grande carte (« noeuds ») : solveur et generateur. Memes regles que game/world.gd.
// Tout est sombre, donc sur. Chaque lampe fixe eclaire un disque ; fenetres et composants arretent sa lumiere, aussi loin qu'elle porte.
// Un coup : deplacer une fenetre. Entre deux coups, le joueur envoie MODE 4 ou il veut : on suit donc l'ensemble des cases qu'elle peut atteindre.
//   node tools/knots.js                      verifie les noeuds de game/threads.json, et celui du bureau (game/desktop.json)
//   node tools/knots.js gen <0|1|2|3> <secondes> [graine]   en cherche de nouveaux sur le modele du noeud ; 3 : le bureau
const fs=require('fs'),path=require('path');
const W=1600,H=900,TOP=36,INSET=9,FAR=50,BODY=12,TRUNK=-8;
// La recherche se fait sur des cases de 20 px, quatre fois plus vite ; la solution est ensuite rejouee sur les cases de 10 px du jeu.
let C,NX,NY,N,Q,dq,best,stamp;function grid(c){C=c;NX=W/c;NY=H/c;N=NX*NY;Q=new Int32Array(N);dq=new Int32Array(4*N);best=new Int32Array(N);stamp=new Int32Array(N)}
grid(20);let mark=0;
let seed=1;const rnd=()=>{seed=(seed*1103515245+12345)&0x7fffffff;return seed/0x7fffffff};const R=(a,b)=>a+rnd()*(b-a),pick=a=>a[rnd()*a.length|0];
function boxShade(b,lx,ly,px,py,m){let a=1/(1+FAR),c=1;const dx=px-lx,dy=py-ly;
  if(b.r){const r=b.r-m,cx=b.x-lx,cy=b.y-ly,n=dx*dx+dy*dy,u=n<1e-9?1:Math.min(1,Math.max(a,(cx*dx+cy*dy)/n)),ex=dx*u-cx,ey=dy*u-cy;return ex*ex+ey*ey<=r*r}
  const x0=b.x+m-lx,x1=b.x+b.w-m-lx,y0=b.y+m-ly,y1=b.y+b.h-m-ly;
  if(Math.abs(dx)<1e-6){if(x0>0||x1<0)return false}else{let p=x0/dx,q=x1/dx;if(p>q)[p,q]=[q,p];if(p>a)a=p;if(q<c)c=q}
  if(Math.abs(dy)<1e-6){if(y0>0||y1<0)return false}else{let p=y0/dy,q=y1/dy;if(p>q)[p,q]=[q,p];if(p>a)a=p;if(q<c)c=q}
  return a<=c}
const segD=(x,y,a,b)=>{const vx=b[0]-a[0],vy=b[1]-a[1],n=vx*vx+vy*vy,u=n<1e-9?0:Math.min(1,Math.max(0,((x-a[0])*vx+(y-a[1])*vy)/n));return Math.hypot(x-a[0]-vx*u,y-a[1]-vy*u)};
const cell=(x,y)=>Math.min(NY-1,Math.max(0,y/C|0))*NX+Math.min(NX-1,Math.max(0,x/C|0));
// K : {walls:[{r,p}],props,lamps:[{x,y,r}],wins:[{x,y,w,h}],entry:[x,y],goal:[x,y]} en coordonnees locales
function prepare(K){
  K.stone=new Uint8Array(N);K.cache=new Map();
  for(let j=0;j<NY;j++)for(let i=0;i<NX;i++){const x=(i+.5)*C,y=(j+.5)*C;let s=y<TOP||x<14||x>W-14||y>H-14?1:0;
    for(const w of K.walls)for(let k=0;k+1<w.p.length;k++)if(segD(x,y,w.p[k],w.p[k+1])<w.r+BODY)s=1;
    for(const p of K.props)if(Math.hypot(x-p.x,y-p.y)<p.r+TRUNK+BODY)s=1;K.stone[j*NX+i]=s}
  for(let j=-40;j<=40;j+=10)for(let i=-40;i<=40;i+=10)K.stone[cell(K.entry[0]+i,K.entry[1]+j)]=0;       // l'embouchure est au bord
  K.base=K.lamps.map(l=>{const o=[];const D=K.props.filter(p=>Math.hypot(p.x-l.x,p.y-l.y)<l.r+p.r);
    for(let j=Math.max(0,(l.y-l.r)/C-2|0);j<Math.min(NY,(l.y+l.r)/C+2);j++)for(let i=Math.max(0,(l.x-l.r)/C-2|0);i<Math.min(NX,(l.x+l.r)/C+2);i++){const x=(i+.5)*C,y=(j+.5)*C;
      if((x-l.x)**2+(y-l.y)**2<(l.r+INSET)**2&&!D.some(p=>boxShade(p,l.x,l.y,x,y,INSET)))o.push(j*NX+i)}return Int32Array.from(o)});
  return K}
const hit=(a,b,p)=>a.x<b.x+b.w+p&&b.x<a.x+a.w+p&&a.y<b.y+b.h+p&&b.y<a.y+a.h+p;
function legal(K,P,i,x,y){const w=K.wins[i];if(x<6||y<TOP+6||x+w.w>W-6||y+w.h>H-6)return false;const r={x,y,w:w.w,h:w.h};
  for(let k=0;k<P.length;k++)if(k!==i&&hit(r,{x:P[k][0],y:P[k][1],w:K.wins[k].w,h:K.wins[k].h},4))return false;
  for(const l of K.lamps)if(hit(r,{x:l.x-34,y:l.y-34,w:68,h:68},0))return false;
  for(const m of [K.entry,K.goal])if(hit(r,{x:m[0]-40,y:m[1]-40,w:80,h:80},0))return false;
  for(const p of K.props){const dx=Math.max(x-p.x,p.x-x-w.w,0),dy=Math.max(y-p.y,p.y-y-w.h,0);if(dx*dx+dy*dy<(p.r+2)**2)return false}return true}
function light(K,P,g){                         // g : 1 la ou elle peut aller
  for(let c=0;c<N;c++)g[c]=K.stone[c]?0:1;
  K.lamps.forEach((l,n)=>{const B=[];for(let k=0;k<P.length;k++){const w=K.wins[k],b={x:P[k][0],y:P[k][1],w:w.w,h:w.h},dx=Math.max(b.x-l.x,l.x-b.x-b.w,0),dy=Math.max(b.y-l.y,l.y-b.y-b.h,0);if(dx*dx+dy*dy<l.r*l.r)B.push(shade(K,n,k,b))}
    mark++;for(const o of B)for(const c of o)stamp[c]=mark;for(const c of K.base[n])if(stamp[c]!==mark)g[c]=0});return g}
function shade(K,n,k,b){                       // les cases de la lampe n que la fenetre k, placee en b, met a l'ombre
  const id=((n*8+k)*2048+b.x)*2048+b.y;let o=K.cache.get(id);if(o)return o;o=[];const l=K.lamps[n];
  for(const c of K.base[n])if(boxShade(b,l.x,l.y,(c%NX+.5)*C,((c/NX|0)+.5)*C,INSET))o.push(c);if(K.cache.size>40000)K.cache.clear();K.cache.set(id,o);return o}
function flood(g,from){const o=new Uint8Array(N);let h=0,t=0;for(let c=0;c<N;c++)if(from[c]&&g[c]){o[c]=1;Q[t++]=c}
  while(h<t){const c=Q[h++],x=c%NX;for(const n of [x>0?c-1:-1,x<NX-1?c+1:-1,c-NX,c+NX])if(n>=0&&n<N&&g[n]&&!o[n]){o[n]=1;Q[t++]=n}}return o}
// Combien de cases eclairees reste-t-il a traverser jusqu'au but ? 0 : elle y est.
function need(K,g,reach){best.fill(1e9);let a=2*N,b=2*N;const goal=cell(...K.goal);for(let c=0;c<N;c++)if(reach[c]){best[c]=0;dq[b++]=c}
  while(a<b){const c=dq[a++],x=c%NX,d=best[c];if(c===goal)return d;for(const n of [x>0?c-1:-1,x<NX-1?c+1:-1,c-NX,c+NX]){if(n<0||n>=N||K.stone[n])continue;const e=d+(g[n]?0:1);if(e<best[n]){best[n]=e;if(g[n])dq[--a]=n;else if(b<4*N)dq[b++]=n}}}
  return 1e9}
// Une place legale ne compte que si la fenetre peut y glisser sans rien traverser.
const S=20;
function places(K,P,i){const nx=W/S|0,ny=H/S|0,ok=new Int8Array(nx*ny),seen=new Uint8Array(nx*ny),q=[],o=[];const L=(a,b)=>{const k=b*nx+a;if(!ok[k])ok[k]=legal(K,P,i,a*S+6,b*S+2)?1:-1;return ok[k]>0};
  const x0=Math.round((P[i][0]-6)/S),y0=Math.round((P[i][1]-2)/S);for(let b=-1;b<2;b++)for(let a=-1;a<2;a++){const x=x0+a,y=y0+b;if(x>=0&&y>=0&&x<nx&&y<ny&&L(x,y)&&!seen[y*nx+x]){seen[y*nx+x]=1;q.push([x,y])}}
  while(q.length){const [x,y]=q.pop();o.push([x*S+6,y*S+2]);for(const [a,b] of [[1,0],[-1,0],[0,1],[0,-1]]){const u=x+a,v=y+b;if(u>=0&&v>=0&&u<nx&&v<ny&&!seen[v*nx+u]&&L(u,v)){seen[v*nx+u]=1;q.push([u,v])}}}return o}
function search(K,{maxD=7,width=40,tries=60,end=1e15}={}){
  const g=new Uint8Array(N),st=new Uint8Array(N);st[cell(...K.entry)]=1;const P0=K.wins.map(w=>[w.x,w.y]);
  light(K,P0,g);let r=flood(g,st);if(!r[cell(...K.entry)])return null;let n=need(K,g,r);if(n===0)return [];
  let beam=[{P:P0,r,n,m:[]}],last=n,stuck=0;              // deux coups sans rien gagner : on abandonne
  for(let d=1;d<=maxD;d++){const next=[],known=new Set();
    for(const s of beam){if(Date.now()>end)return null;
      for(let i=0;i<K.wins.length;i++){const L=places(K,s.P,i);
        for(let t=0;t<tries;t++){const p=pick(L);if(!p)break;const P=s.P.slice();P[i]=p;light(K,P,g);const r=flood(g,s.r),n=need(K,g,r);
          if(n===0)return [...s.m,[i,...p]];
          if(n>=1e9)continue;let h=n>>1;for(let c=0;c<N;c+=17)h=(h*31+r[c])|0;h+=':'+i;if(known.has(h)&&rnd()<.8)continue;known.add(h);next.push({P,r,n:n+rnd()*3,m:[...s.m,[i,...p]]})}}}
    next.sort((a,b)=>a.n-b.n);beam=next.slice(0,width*.7|0);while(beam.length<width&&next.length>beam.length)beam.push(pick(next));if(!beam.length)return null
    const low=Math.min(...beam.map(b=>b.n|0));if(low>=last-1&&++stuck>1)return null;if(low<last)last=low;}
  return null}
function replay(K,M,err=0){                    // a appeler sur la grille fine
  const g=new Uint8Array(N);let P=K.wins.map(w=>[w.x,w.y]),st=new Uint8Array(N);st[cell(...K.entry)]=1;light(K,P,g);let r=flood(g,st);
  for(const [i,x,y] of M){let u=x+R(-err,err),v=y+R(-err,err);if(!legal(K,P,i,u,v)){u=x;v=y}if(!legal(K,P,i,u,v))return false;P=P.slice();P[i]=[u,v];light(K,P,g);r=flood(g,r)}return need(K,g,r)===0}
const margin=(K,M)=>{grid(10);prepare(K);let k=replay(K,M)?0:-60;for(let i=0;i<60&&k>=0;i++)k+=replay(K,M,12);grid(20);prepare(K);return k/60};
// ---------- modeles ----------
const SIZES=[[300,190],[270,170],[250,220],[330,150],[290,210]];
const MODEL={                                  // fence : la cloture du noeud, avec son embouchure
 0:{min:1,max:2,entry:[230,460],goal:[1540,440],walls:()=>[{r:22,p:[[1000,0],[1000,R(300,380)|0]]},{r:22,p:[[1000,900],[1000,R(560,640)|0]]}],lamps:[1,2],props:[2,3],wins:[1,1]},
 1:{fence:[{r:24,p:[[0,340],[0,100],[100,0],[1600,0]]},{r:24,p:[[0,560],[0,800],[100,900],[1600,900]]}],entry:[50,450],goal:[1480,450],walls:()=>pick([
   [{r:22,p:[[540,0],[540,R(480,560)|0]]},{r:22,p:[[1080,900],[1080,R(330,410)|0]]}],
   [{r:22,p:[[560,900],[560,R(340,420)|0]]},{r:22,p:[[1060,0],[1060,R(470,560)|0]]}]]),lamps:[4,5],props:[3,5],wins:[2,3]},
 2:{fence:[{r:24,p:[[0,900],[680,900]]},{r:24,p:[[900,900],[1500,900],[1600,800],[1600,0]]}],entry:[790,850],goal:[170,190],walls:()=>pick([
   [{r:22,p:[[560,900],[560,R(420,520)|0],[460,R(320,400)|0]]},{r:22,p:[[1060,0],[1060,R(330,430)|0]]}],
   [{r:22,p:[[0,R(480,540)|0],[380,R(480,540)|0]]},{r:22,p:[[620,0],[620,R(330,460)|0]]},{r:22,p:[[1000,900],[1000,R(520,600)|0]]}]]),lamps:[5,6],props:[3,5],wins:[3,3]},
 // le bureau : l'oeil de ROGUE eclaire tout, une petite lampe garde le port, et rien d'autre que quatre fenetres
 3:{min:3,max:4,entry:[80,600],goal:[1520,600],walls:()=>[],props:[0,0],wins:[4,4],sizes:[[320,214],[270,180],[200,196],[300,150]],
   lights:()=>[{x:R(660,940)|0,y:R(200,420)|0,r:2000},{x:R(1290,1420)|0,y:R(420,760)|0,r:R(230,310)|0}]}};
function random(M){const own=M.walls(),K={own,walls:[...own,...(M.fence||[])],props:[],lamps:[],wins:[],entry:M.entry,goal:M.goal};const far=(x,y,r,m)=>Math.hypot(x-m[0],y-m[1])>r;
  if(M.lights)K.lamps=M.lights();const nl=M.lights?K.lamps.length:M.lamps[0]+(rnd()*(M.lamps[1]-M.lamps[0]+1)|0),np=M.props[0]+(rnd()*(M.props[1]-M.props[0]+1)|0),nw=M.wins[0]+(rnd()*(M.wins[1]-M.wins[0]+1)|0);
  for(let t=0;t<300&&K.lamps.length<nl;t++){const r=R(210,340)|0,x=R(70,W-70)|0,y=R(100,H-60)|0;if(far(x,y,r+50,K.entry)&&far(x,y,70,K.goal)&&K.lamps.every(l=>far(x,y,190,[l.x,l.y])))K.lamps.push({x,y,r})}
  for(let t=0;t<300&&K.props.length<np;t++){const r=pick([48,56,64,90,110]),x=R(r,W-r)|0,y=R(r+40,H-r)|0;if(far(x,y,r+90,K.entry)&&far(x,y,r+80,K.goal)&&K.lamps.every(l=>far(x,y,r+60,[l.x,l.y]))&&K.props.every(p=>far(x,y,r+p.r+50,[p.x,p.y])))K.props.push({kind:r>80?'tree':pick(['cap','coil']),x,y,r})}
  for(let t=0;t<400&&K.wins.length<nw;t++){const [w,h]=M.sizes?M.sizes[K.wins.length]:SIZES[K.wins.length+(rnd()*3|0)];const i=K.wins.length;K.wins.push({w,h});const x=6+S*(R(0,(W-w)/S)|0),y=2+S*(R(2,(H-h)/S)|0);if(legal(K,K.wins.slice(0,i).map(w=>[w.x,w.y]),i,x,y)){K.wins[i].x=x;K.wins[i].y=y}else K.wins.pop()}
  return K.wins.length===nw&&K.lamps.length===nl?prepare(K):null}
function local(k,world){                       // un noeud de threads.json, ramene dans son ecran
  const [ox,oy]=k.at,sub=(x,y)=>[x-ox,y-oy],inside=(x,y,r)=>x>ox-r&&y>oy-r&&x<ox+W+r&&y<oy+H+r;
  return prepare({walls:world.walls.map(w=>({r:w.r,p:w.p.map(q=>sub(...q))})),props:world.props.filter(p=>inside(p.x,p.y,p.r)).map(p=>({...p,x:p.x-ox,y:p.y-oy})),lamps:world.lamps.filter(l=>inside(l.x,l.y,l.r)).map(l=>({...l,x:l.x-ox,y:l.y-oy})),wins:k.wins.map(w=>({...w,x:w.x-ox,y:w.y-oy})),entry:sub(...k.entry),goal:sub(...k.goal)})}
if(require.main===module){const [,,cmd,which,secs,s0]=process.argv;
  if(cmd==='gen'){seed=+(s0||1)*7919+13;const M=MODEL[which],end=Date.now()+secs*1000;let tried=0,easy=0,dead=0,short=0,edge=0;
    while(Date.now()<end){const K=random(M);if(!K)continue;tried++;
      const low=M.min||4,quick=search(K,{maxD:low-1,width:14,tries:22,end});if(quick){easy++;continue}                                              // trop simple
      let sol=search(K,{maxD:M.max||7,width:36,tries:40,end});if(!sol){dead++;continue}if(sol.length<low){short++;continue}
      for(let t=0;t<2;t++){const less=search(K,{maxD:sol.length-1,width:80,tries:90,end:Math.max(end,Date.now()+12000)});if(less)sol=less}if(sol.length<low){short++;continue}
      const m=margin(K,sol);if(m<.3){edge++;continue}
      console.log(JSON.stringify({d:sol.length,m:+m.toFixed(2),used:new Set(sol.map(q=>q[0])).size,sol,walls:K.own,props:K.props,lamps:K.lamps,wins:K.wins}))}
    console.error('essais',tried,'faciles',easy,'insolubles',dead,'courts',short,'au pixel',edge)}
  else for(const file of ['threads','desktop']){const world=JSON.parse(fs.readFileSync(path.join(__dirname,'../game/'+file+'.json')));seed=5;
    for(const k of world.knots){const K=local(k,world),t=Date.now();const sol=search(K,{maxD:(k.par||6)+1,width:60,tries:70});const known=k.solution.map(([i,x,y])=>[i,x-k.at[0],y-k.at[1]]);
      let less=null;for(let t=0;t<3&&!less&&known.length>1;t++){const s=search(K,{maxD:known.length-1,width:90,tries:90});if(s&&margin(K,s)>=0)less=s}   // une solution des cases de 20 px qui ne tient pas sur celles de 10 px ne compte pas

      console.log(k.name,'par',k.par,'trouve',sol&&sol.length,'plus court',less&&less.length,'marge',margin(K,known),JSON.stringify(less||known),(Date.now()-t)+' ms')}}}
module.exports={prepare,search,replay,margin,local};
