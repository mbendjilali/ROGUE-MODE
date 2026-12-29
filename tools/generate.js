// Usage : node tools/generate.js <3 a 8> <secondes>. Dispositions au hasard sur le modele du niveau demande, filtrees par le solveur.
// Affiche : minimum de coups, niveau, solution. Les niveaux de nuit sont impossibles de jour avec une barre de plus que le minimum.
const {search,after,margin,R,mk,L}=require('./solver.js');
const j=(a,b)=>Math.round(R(a,b)/10)*10,pick=a=>a[Math.random()*a.length|0];
const W={term:[270,180,.3],notes:[270,210,.4],image:[270,180,.45],anti:[320,180,.4],alert:[340,170,.45],clock:[200,220,.4]};
const w=(kind,fixed)=>{const[a,b,t]=W[kind];return{kind,x:0,y:0,w:a,h:b,t,...(fixed?{fixed}:{})}};
// want : coups voulus. flips : interrupteurs voulus dans la solution. at : ou poser une fenetre, pres d'une faille ou vers le milieu.
const near=(kind,at,fixed=true)=>({...w(kind,fixed),at}),some=(p,...a)=>Math.random()<p?a:[];
const MODEL={
 3:{want:[4,5],move:true,cells:1,wins:()=>[w('term',true),w('notes'),w('image')]},
 4:{want:[3,4],move:true,beam:true,wins:()=>[w('anti',true),w('notes'),w('image')]},
 5:{want:[2,2],night:true,flips:1,wins:()=>[w('alert',true),w('image'),w('notes')]},
 6:{want:[3,4],night:true,flips:2,wins:()=>[near('alert',pick(['start','exit'])),near('clock',pick(['start','exit'])),...some(.4,w('term',true)),...some(.5,w('image')),w('notes')]},
 7:{want:[3,5],night:true,flips:1,cells:1,wins:()=>[near('alert',pick(['start','exit'])),near('clock',pick(['start','exit','mid']),Math.random()<.6),...some(.4,w('term',true)),...some(.7,w('image',Math.random()<.3)),near('notes',pick(['exit','mid']),Math.random()<.3)]},
 8:{want:[4,5],night:true,flips:1,move:true,beam:true,wins:()=>[near('anti',pick(['mid','exit'])),near('notes',pick(['start','exit','mid']),Math.random()<.6),...some(.6,near(pick(['clock','alert']),pick(['start','exit','mid']))),w('image'),...some(.5,w('term',true))]}};
const mode=+process.argv[2],M=MODEL[mode],end=Date.now()+ +process.argv[3]*1000;let n=0;const why={};
function rift(side){return side==='l'?{x:0,y:j(60,750),w:80,h:130,e:'l'}:side==='r'?{x:1520,y:j(60,750),w:80,h:130,e:'r'}:side==='b'?{x:j(200,1300),y:826,w:140,h:74,e:'b'}:{x:j(200,1300),y:36,w:140,h:74,e:'t'}}
function layout(){
  const l={...(M.beam&&{beam:true}),...(M.night&&{night:true}),move:!!M.move&&(!M.night||Math.random()<.4),start:rift(M.night?pick(['l','l','b','t']):'l'),exit:rift(M.night?pick(['r','r','b','t']):'r'),lamp:{x:j(300,1300),y:j(120,800)},cells:[],wins:[]};
  if(Math.hypot(l.start.x-l.exit.x,l.start.y-l.exit.y)<800)return null;
  if(M.cells)l.cells=[{x:j(350,1250),y:j(150,780)}];
  const S=mk(l);
  for(const b of M.wins()){let k=0;S.wins.push(b);const at=b.at;delete b.at;const q=at==='start'?l.start:at==='exit'?l.exit:null;
    do{if(q){const m=L.mid(q),a=R(0,7),d=R(150,330);b.x=Math.round((m.x+Math.cos(a)*d-b.w/2)/10)*10;b.y=Math.round((m.y+Math.sin(a)*d-b.h/2)/10)*10}else{b.x=b.fixed?j(250,1350-b.w):j(60,1540-b.w);b.y=j(60,880-b.h)}}while((!L.legal(S,b,b.x,b.y)||Math.hypot(b.x+b.w/2-l.lamp.x,b.y+b.h/2-l.lamp.y)<(M.move?230:170))&&++k<60);if(k>=60)return null}
  l.wins=S.wins;return l}
while(Date.now()<end){
  const l=layout();if(!l)continue;
  const m=L.mid(l.start),a=after(mk(l),new Uint8Array(L.NX*L.NY),L.cellOf(m.x,m.y),l.beam);if(a.win||!a.stops.length)continue;n++;
  const no=k=>{why[k]=(why[k]||0)+1};
  if(search(l,{maxD:M.want[0]-1,width:20,tries:30})){no('trop facile');continue}
  const r=search(l,{maxD:M.want[1],width:50,tries:50,calm:true});if(!r){no('introuvable sans jouer sur le moment');continue}if(r.d<M.want[0]){no('trop facile');continue}
  if(M.flips&&r.h.filter(h=>h[0]==='N').length<M.flips){no('pas assez de nuit');continue}
  if(M.night&&search(l,{maxD:r.d+1,width:40,tries:60,flips:0})){no('possible sans la nuit');continue}       // avec une batterie de d+1
  if(search(l,{maxD:r.d-1,width:60,tries:90})){no('plus court en jouant sur le moment');continue}
  const m2=margin(l,r.h);if(m2<.3){no('solution au pixel pres');continue}
  console.log(r.d,JSON.stringify(l),JSON.stringify(r.h))}
console.log('essais',n,JSON.stringify(why))
