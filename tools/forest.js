// Usage : node tools/forest.js <lieu, 1 a 7> <secondes>. Cherche des dispositions pour un ecran de la foret, dont toutes les
// traversees (entree -> sortie) se font avec la batterie. Affiche : coups par traversee, lieu, solutions.
const {search,margin,after,R,mk,L}=require('./solver.js');
const j=(a,b)=>Math.round(R(a,b)/10)*10,I=(a,b)=>Math.floor(R(a,b+1));
const SIZE={term:[270,180,.3],notes:[270,210,.4],image:[270,180,.45],alert:[340,170,.45],clock:[200,220,.4]};
const w=(kind,fixed)=>{const[a,b,t]=SIZE[kind];return{kind,x:0,y:0,w:a,h:b,t,...(fixed?{fixed}:{})}};
const l=(y,o={})=>({x:0,y,w:80,h:130,...o}),r=(y,o={})=>({x:1520,y,w:80,h:130,...o}),t=(x,o={})=>({x,y:36,w:140,h:74,...o}),b=(x,o={})=>({x,y:826,w:140,h:74,...o});
// Les portes voisines sont alignees. closed : ne sert qu'a entrer. secret : invisible tant qu'aucune ombre ne la couvre.
// go : traversees demandees, avec le nombre de coups voulu. need : combien d'entre elles exigent la nuit.
const PLACES={
 1:{doors:{l:l(400,{closed:true}),r:r(300,{to:9}),b:b(420,{closed:true})},entry:'l',go:{lr:[4,4],br:[3,4]},move:false,trees:[4,6],rocks:[1,2],wins:()=>[w('notes'),w('image')]},
 2:{doors:{l:l(300,{closed:true}),r:r(560,{to:10}),b:b(560,{to:12})},entry:'l',go:{lr:[4,5],lb:[3,5]},move:true,trees:[3,5],rocks:[1,2],wins:()=>[w('notes'),w('image'),...(Math.random()<.4?[w('term',true)]:[])]},
 3:{doors:{l:l(560,{closed:true}),b:b(1000,{to:13})},entry:'l',go:{lb:[4,5]},night:true,need:1,trees:[2,4],rocks:[1,2],glows:[2,3],water:[[600,-20,740,300,58],[740,300,690,620,58],[690,620,800,920,58]],bridge:()=>({x:600,y:j(200,560),w:250,h:100}),wins:()=>[w('notes'),w('image')]},
 4:{doors:{r:r(620,{closed:true}),t:t(420,{to:8})},entry:'r',go:{rt:[4,5]},night:true,need:1,big:[120,140],trees:[2,3],rocks:[1,2],glows:[3,4],wins:()=>[w('notes'),w('image')]},
 5:{doors:{t:t(560,{closed:true}),r:r(330,{to:13}),l:l(620,{to:11,secret:true})},entry:'t',go:{tr:[4,5],tl:[2,5]},night:true,need:1,trees:[3,5],rocks:[1,2],glows:[2,3],water:[[700,480,900,510,115],[770,420,840,560,110]],mark:[150,580,30],wins:()=>[w('notes'),w('image')]},
 6:{doors:{l:l(330,{closed:true}),t:t(1000,{closed:true}),r:r(620)},entry:'t',go:{tr:[4,5],lr:[4,5]},night:true,need:1,big:[140,160],trees:[2,4],rocks:[1,2],glows:[2,4],wins:()=>[w('notes'),w('image'),...(Math.random()<.5?[w('clock',true)]:[w('alert',true)])]},
 7:{doors:{b:b(1200,{closed:true}),t:t(260)},entry:'b',go:{bt:[4,6]},night:true,need:1,move:true,trees:[1,2],rocks:[4,6],glows:[2,3],wins:()=>[w('notes'),w('image'),...(Math.random()<.6?[w('alert',true)]:[w('clock',true)])]}};
const id=+process.argv[2],M=PLACES[id],end=Date.now()+ +process.argv[3]*1000,why={};let n=0;
const gap=(p,d)=>Math.hypot(Math.max(d.x-p.x,p.x-d.x-d.w,0),Math.max(d.y-p.y,p.y-d.y-d.h,0))-p.r;
const toWater=(p,a)=>{const vx=a[2]-a[0],vy=a[3]-a[1],u=Math.min(1,Math.max(0,((p.x-a[0])*vx+(p.y-a[1])*vy)/(vx*vx+vy*vy)));return Math.hypot(p.x-a[0]-vx*u,p.y-a[1]-vy*u)-a[4]-p.r};
function place(){
  const o={place:id,...(M.night&&{night:true}),move:!!M.move,doors:M.doors,entry:M.entry,lamp:{x:j(300,1300),y:j(140,780)},cells:[],props:[],...(M.water&&{water:M.water}),wins:[]};
  if(M.bridge)o.bridges=[M.bridge()];const D=Object.values(M.doors);
  const put=(kind,r0,r1,t,x0=70,x1=1530,y0=110,y1=850)=>{for(let k=0;k<80;k++){const p={kind,x:j(x0,x1),y:j(y0,y1),r:j(r0,r1),t};
      if(p.y-p.r<46||p.y+p.r>890)continue;if(D.some(d=>gap(p,d)<45)||Math.hypot(p.x-o.lamp.x,p.y-o.lamp.y)<p.r+80)continue;
      if((o.water||[]).some(a=>toWater(p,a)<12)||(o.bridges||[]).some(d=>gap(p,d)<30))continue;
      if(o.props.some(q=>Math.hypot(p.x-q.x,p.y-q.y)<(p.r+q.r)*(kind==='tree'&&q.kind==='tree'?.85:1)+(kind==='tree'&&q.kind==='tree'?0:14)))continue;o.props.push(p);return true}return false};
  if(M.mark)o.props.push({kind:'glow',x:M.mark[0],y:M.mark[1],r:M.mark[2],t:.12});
  if(M.big&&!put('tree',...M.big,.5,620,960,400,540))return null;
  for(let k=I(...M.trees);k--;)if(!put('tree',45,80,.55))return null;
  for(let k=I(...(M.glows||[0,0]));k--;)if(!put('glow',25,35,.12))return null;
  for(let k=I(...M.rocks);k--;)if(!put('rock',30,50,.25))return null;
  const S=mk(o,M.entry);S.shut=D.filter(d=>d!==M.doors[M.entry]&&!d.secret);
  for(const q of M.wins()){let k=0;S.wins.push(q);do{q.x=j(100,1500-q.w);q.y=j(50,890-q.h)}while((!L.legal(S,q,q.x,q.y)||Math.hypot(q.x+q.w/2-o.lamp.x,q.y+q.h/2-o.lamp.y)<200)&&++k<60);if(k>=60)return null}
  o.wins=S.wins;return o}
if(require.main===module){
while(Date.now()<end){
  const o=place();if(!o)continue;n++;const no=k=>{why[k]=(why[k]||0)+1},sol={};let ok=true,most=0,nights=0;
  const go=Object.entries(M.go);
  for(const[k,want]of go){const q={from:k[0],to:k[1]};if(search(o,{...q,maxD:want[0]-1,width:16,tries:25})){no(k+' trop facile');ok=false;break}}
  if(!ok)continue;
  for(const[k,want]of go){const q={from:k[0],to:k[1]},s=search(o,{...q,maxD:want[1],width:40,tries:45,calm:true});
    if(!s){no(k+' introuvable');ok=false;break}if(s.d<want[0]){no(k+' trop facile');ok=false;break}
    if(margin(o,s.h,q)<.4){no(k+' au pixel pres');ok=false;break}sol[k]=s.h;most=Math.max(most,s.d)}
  if(!ok)continue;
  for(const[k]of go){const q={from:k[0],to:k[1]},s=search(o,{...q,maxD:sol[k].length-1,width:50,tries:70});if(s){no(k+' plus court');ok=false;break}
    if(M.need&&!search(o,{...q,maxD:most+1,width:40,tries:50,flips:0}))nights++}
  if(!ok)continue;if(M.need&&nights<M.need){no('possible sans la nuit');continue}
  console.log(go.map(([k])=>k+sol[k].length).join(' '),JSON.stringify(o),JSON.stringify(sol))}
console.log('essais',n,JSON.stringify(why))}
module.exports={PLACES};
