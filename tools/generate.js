// Usage : node tools/generate.js <3|4> <secondes>. 3 = cellule solaire, 4 = antivirus. Affiche : minimum de coups, niveau, solution.
const {search,after,under,R,mk,L}=require('./solver.js');
const mode=process.argv[2],T=Date.now()+ +process.argv[3]*1000;const j=(a,b)=>Math.round(R(a,b)/10)*10;let n=0,best=[];
while(Date.now()<T){
 const sy=j(80,740),ey=j(80,740);let l;
 if(mode==='3')l={move:true,start:{x:0,y:sy,w:80,h:130,e:'l'},exit:{x:1520,y:ey,w:80,h:130,e:'r'},lamp:{x:j(300,1300),y:j(120,800)},cells:[{x:j(350,1250),y:j(150,780)}],wins:[{kind:'term',x:j(300,1050),y:j(120,680),w:270,h:180,t:.3,fixed:true},{kind:'notes',x:0,y:0,w:270,h:210,t:.4},{kind:'image',x:0,y:0,w:270,h:170,t:.4}]};
 else l={beam:true,move:true,start:{x:0,y:sy,w:80,h:130,e:'l'},exit:{x:1520,y:ey,w:80,h:130,e:'r'},lamp:{x:j(300,1300),y:j(120,800)},cells:[],wins:[{kind:'anti',x:j(420,860),y:j(120,680),w:320,h:180,t:.4,fixed:true},{kind:'notes',x:0,y:0,w:280,h:220,t:.45},{kind:'image',x:0,y:0,w:270,h:180,t:.45}]};
 const S=mk(l);const f=l.wins[0];if(L.hit(f,l.start,30)||L.hit(f,l.exit,30))continue;if(l.cells.some(c=>L.hit(f,{x:c.x-60,y:c.y-60,w:120,h:120})))continue;
 let ok=true;for(const w of S.wins)if(!w.fixed)w.x=-9999;for(const i of[1,2]){const w=S.wins[i];let k=0;do{w.x=j(60,1500-w.w);w.y=j(60,860-w.h)}while((!L.legal(S,w,w.x,w.y)||Math.hypot(w.x+w.w/2-l.lamp.x,w.y+w.h/2-l.lamp.y)<230)&&++k<60);if(k>=60)ok=false;l.wins[i].x=w.x;l.wins[i].y=w.y}if(!ok)continue;
 const m=L.mid(l.start),g=new Uint8Array(L.NX*L.NY),a=after(mk(l),g,L.cellOf(m.x,m.y),l.beam);if(a.win||!a.stops.length||a.stops.some(c=>c%L.NX>30&&!l.beam))continue;
 n++;const q=search(l,{maxD:mode==='3'?3:2,width:24,tries:40,beam:l.beam});if(q)continue;        // trop facile
 const r=search(l,{maxD:5,width:50,tries:60,beam:l.beam});if(!r)continue;
 const r2=search(l,{maxD:r.d-1,width:60,tries:90,beam:l.beam});const d=r2?r2.d:r.d;if(d<(mode==='3'?4:3))continue;best.push([d,l,r2||r]);console.log(d,JSON.stringify(l),JSON.stringify((r2||r).h))}
console.log('essais',n)
