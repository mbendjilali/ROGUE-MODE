// Regles du jeu pour le solveur : les memes que game/logic.gd. Changer l un oblige a changer l autre, puis relancer tools/agree.js.
// Ecran logique 1600 x 900. Une fenetre projette l'ombre comprise entre elle et son agrandissement 1+t vu de la lampe.
const W=1600,H=900,TOP=36,CELL=10,NX=W/CELL,NY=H/CELL,INSET=9,GLOW=150,FAR=50,LIGHTS=['notes','alert','anti','clock','glow'];
function boxShade(b,lx,ly,px,py,m,t=b.t){      // le segment entre le point et son image a la hauteur de la fenetre la touche-t-il ?
  if(b.round)return discShade(b,1/(1+t),lx,ly,px,py,m);
  let a=1/(1+t),c=1;const dx=px-lx,dy=py-ly;
  const x0=b.x+m-lx,x1=b.x+b.w-m-lx,y0=b.y+m-ly,y1=b.y+b.h-m-ly;
  if(Math.abs(dx)<1e-6){if(x0>0||x1<0)return false}else{let p=x0/dx,q=x1/dx;if(p>q)[p,q]=[q,p];if(p>a)a=p;if(q<c)c=q}
  if(Math.abs(dy)<1e-6){if(y0>0||y1<0)return false}else{let p=y0/dy,q=y1/dy;if(p>q)[p,q]=[q,p];if(p>a)a=p;if(q<c)c=q}
  return a<=c;
}
function discShade(b,a,lx,ly,px,py,m){         // la meme chose pour un arbre ou un rocher
  const r=b.w/2-m;if(r<=0)return false;const cx=b.x+b.w/2-lx,cy=b.y+b.h/2-ly;let dx=px-lx,dy=py-ly;const n=dx*dx+dy*dy,u=n<1e-9?1:Math.min(1,Math.max(a,(cx*dx+cy*dy)/n));
  dx=dx*u-cx;dy=dy*u-cy;return dx*dx+dy*dy<=r*r}
const within=(r,x,y)=>x>r.x&&y>r.y&&x<r.x+r.w&&y<r.y+r.h;
const inGlow=(b,x,y,m)=>{if(b.round){const ex=x-b.x-b.w/2,ey=y-b.y-b.h/2,k=GLOW+m+b.w/2;return ex*ex+ey*ey<k*k}const dx=Math.max(b.x-x,x-b.x-b.w,0),dy=Math.max(b.y-y,y-b.y-b.h,0);return dx*dx+dy*dy<(GLOW+m)*(GLOW+m)};
const light=b=>LIGHTS.includes(b.kind);
// S.all : fenetres puis arbres, rochers, champignons. La nuit, ce qui est clair eclaire depuis son centre ; seul ce qui est sombre arrete cette lumiere.
const glowing=(S,x,y,m)=>{for(const b of S.all)if(light(b)&&inGlow(b,x,y,m)&&!S.all.some(o=>!light(o)&&boxShade(o,b.x+b.w/2,b.y+b.h/2,x,y,m,FAR)))return true;return false};
const shaded=(S,x,y,m)=>{if(S.night)return!glowing(S,x,y,m);for(const b of S.all)if(boxShade(b,S.lamp.x,S.lamp.y,x,y,m))return true;return false};
function wet(S,x,y){                           // elle ne traverse pas l'eau, sauf sur un pont
  for(const a of S.water){const vx=a[2]-a[0],vy=a[3]-a[1],n=vx*vx+vy*vy,u=n<1e-9?0:Math.min(1,Math.max(0,((x-a[0])*vx+(y-a[1])*vy)/n)),dx=x-a[0]-vx*u,dy=y-a[1]-vy*u;if(dx*dx+dy*dy<a[4]*a[4])return!S.bridges.some(r=>within(r,x,y))}
  return false}
// Les cellules solaires alimentent les sorties : une seule sans lumiere, et elles se referment.
const lit=(S,c)=>!shaded(S,c.x,c.y,-4),isOpen=S=>S.cells.every(c=>lit(S,c));
const dark=(S,x,y,m=INSET)=>within(S.start,x,y)||(S.open&&S.exits.some(e=>e.found&&within(e,x,y)))||shaded(S,x,y,m);
const walk=(S,x,y,m=INSET)=>dark(S,x,y,m)&&!wet(S,x,y);
const mid=r=>({x:r.x+r.w/2,y:r.y+r.h/2});
const seek=S=>{for(const e of S.exits)if(!e.found){const m=mid(e);if(shaded(S,m.x,m.y,0))e.found=true}};          // une faille cachee apparait des qu'une ombre la couvre
// Un niveau, pret a jouer. from : cote par lequel elle entre, quand le lieu a plusieurs portes. root : elle a la cle, les failles cadenassees s'ouvrent.
function open(l,from,root=false){
  const S={wins:l.wins.map(w=>({...w})),props:(l.props||[]).map(p=>({kind:p.kind,round:true,fixed:true,x:p.x-p.r,y:p.y-p.r,w:p.r*2,h:p.r*2,t:p.t})),water:l.water||[],bridges:l.bridges||[],cells:l.cells||[],lamp:{...l.lamp},night:false,exits:[],shut:[],open:true};
  S.all=[...S.wins,...S.props];
  if(l.doors){from=l.doors[from]?from:l.entry;for(const k in l.doors){const d=l.doors[k];if(k===from)S.start=d;else if(d.closed||d.lock&&!root)S.shut.push(d);else S.exits.push({...d,e:k,found:!d.secret})}}
  else{S.start=l.start;S.exits.push({...l.exit,found:true})}
  return S}
function area(x0,y0,x1,y1,f){                  // appelle f sur chaque case du rectangle, et une de plus autour
  const i1=Math.min(NX-1,Math.ceil(x1/CELL)),j1=Math.min(NY-1,Math.ceil(y1/CELL));for(let j=Math.max(0,Math.floor(y0/CELL)-1);j<=j1;j++)for(let i=Math.max(0,Math.floor(x0/CELL)-1);i<=i1;i++)f(j*NX+i,i*CELL+5,j*CELL+5)}
function shadeGrid(S,g){                       // meme resultat que walk() sur chaque case, sans parcourir tout l'ecran pour chaque fenetre
  g=g||new Uint8Array(NX*NY);S.open=isOpen(S);g.fill(S.night?1:0);const X=S.lamp.x,Y=S.lamp.y;
  if(S.night){const r=GLOW+INSET;for(const b of S.all)if(light(b)){const cx=b.x+b.w/2,cy=b.y+b.h/2,D=S.all.filter(o=>!light(o)&&hit(b,o,r));area(b.x-r,b.y-r,b.x+b.w+r,b.y+b.h+r,(k,x,y)=>{if(g[k]&&inGlow(b,x,y,INSET)&&!D.some(o=>boxShade(o,cx,cy,x,y,INSET,FAR)))g[k]=0})}}
  else for(const b of S.all){const k=1+b.t,x0=X+(b.x-X)*k,y0=Y+(b.y-Y)*k;area(Math.min(b.x,x0),Math.min(b.y,y0),Math.max(b.x+b.w,x0+b.w*k),Math.max(b.y+b.h,y0+b.h*k),(c,x,y)=>{if(!g[c]&&boxShade(b,X,Y,x,y,INSET))g[c]=1})}
  for(const r of S.open?[S.start,...S.exits.filter(e=>e.found)]:[S.start])area(r.x,r.y,r.x+r.w,r.y+r.h,(k,x,y)=>{if(within(r,x,y))g[k]=1});
  for(const a of S.water)area(Math.min(a[0],a[2])-a[4],Math.min(a[1],a[3])-a[4],Math.max(a[0],a[2])+a[4],Math.max(a[1],a[3])+a[4],(k,x,y)=>{if(g[k]&&wet(S,x,y))g[k]=0});
  return g}
const cellOf=(x,y)=>Math.min(NY-1,Math.max(0,y/CELL|0))*NX+Math.min(NX-1,Math.max(0,x/CELL|0));
const Q=new Int32Array(NX*NY);
function flood(g,from,D){                      // distances en pas, dans l'ombre seulement
  D=D||new Int32Array(NX*NY);D.fill(-1);let h=0,t=0;for(const c of from)if(D[c]<0){D[c]=0;Q[t++]=c}
  while(h<t){const c=Q[h++],x=c%NX,d=D[c]+1;
    if(x>0&&g[c-1]&&D[c-1]<0){D[c-1]=d;Q[t++]=c-1}if(x<NX-1&&g[c+1]&&D[c+1]<0){D[c+1]=d;Q[t++]=c+1}
    if(c>=NX&&g[c-NX]&&D[c-NX]<0){D[c-NX]=d;Q[t++]=c-NX}if(c<NX*(NY-1)&&g[c+NX]&&D[c+NX]<0){D[c+NX]=d;Q[t++]=c+NX}}
  return D}
const doorCells=e=>{const m=mid(e),o=[];for(let j=-1;j<2;j++)for(let i=-1;i<2;i++)o.push(cellOf(m.x+i*CELL,m.y+j*CELL));return o};
const exitCells=S=>S.open?S.exits.filter(e=>e.found).flatMap(doorCells):[];
// Son instinct : parmi les cases sombres qu'elle peut atteindre, celle qui est la plus proche d'une sortie, sans coller a la lumiere.
function rest(S,g,D){const E=S.exits.filter(e=>e.found).map(mid);let b=-1,bd=1e18;for(let c=NX*4;c<NX*(NY-1);c++){if(D[c]<0)continue;const x=c%NX;if(x<1||x>NX-2||!g[c-1]||!g[c+1]||!g[c-NX]||!g[c+NX])continue;const px=x*CELL+5,py=(c/NX|0)*CELL+5;for(const m of E){const dx=px-m.x,dy=py-m.y,d=dx*dx+dy*dy;if(d<bd){bd=d;b=c}}}return b}
const hit=(a,b,p=0)=>a.x<b.x+b.w+p&&b.x<a.x+a.w+p&&a.y<b.y+b.h+p&&b.y<a.y+a.h+p;
function legal(S,b,x,y){                       // une fenetre reste a l'ecran, sans recouvrir une autre fenetre, une faille, un arbre ni une cellule
  if(x<0||y<TOP||x+b.w>W||y+b.h>H)return false;const r={x,y,w:b.w,h:b.h};
  for(const o of S.wins)if(o!==b&&hit(r,o,4))return false;if(hit(r,S.start,6))return false;
  for(const d of S.shut)if(hit(r,d,6))return false;for(const e of S.exits)if(!e.secret&&hit(r,e,6))return false;
  for(const o of S.props){const k=o.w/2+2,dx=Math.max(x-o.x-o.w/2,o.x+o.w/2-x-b.w,0),dy=Math.max(y-o.y-o.h/2,o.y+o.h/2-y-b.h,0);if(dx*dx+dy*dy<k*k)return false}
  for(const c of S.cells)if(hit(r,{x:c.x-34,y:c.y-34,w:68,h:68}))return false;return true}
const LAMP={x0:40,y0:TOP+40,x1:W-40,y1:H-40};
if(typeof module!=='undefined')module.exports={light,GLOW,W,H,TOP,CELL,NX,NY,LAMP,open,dark,walk,wet,seek,shadeGrid,flood,exitCells,doorCells,rest,legal,cellOf,hit,mid,isOpen};
