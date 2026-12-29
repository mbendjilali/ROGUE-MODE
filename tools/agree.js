// Usage : node tools/agree.js. Écrit game/tests/agreement.json : ce que répondent les règles JavaScript du solveur
// sur 320 situations au hasard. game/tests/test.gd vérifie que logic.gd répond pareil. À relancer si une règle change.
const L=require('./logic.js'),levels=require('../game/levels.json'),fs=require('fs'),path=require('path');
let seed=1997;const rnd=()=>{seed=(seed*1103515245+12345)%2147483648;return seed/2147483648},R=(a,b)=>a+rnd()*(b-a);
const hash=a=>{let s=0;for(const v of a)s=(s*31+v+7)%1000003;return s},out=[];
for(let n=0;n<320;n++){
 const level=n%levels.length,l=levels[level],round=n%2?x=>x:x=>Math.round(x/10)*10;          // une fois sur deux, positions rondes : les bords tombent pile
 const sides=l.doors?Object.keys(l.doors):[''],from=sides[rnd()*sides.length|0],root=rnd()<.5,S=L.open(l,from,root);S.night=!!l.night&&rnd()<.6;S.lamp={x:round(R(40,1560)),y:round(R(80,860))};
 for(const w of S.wins)if(!w.fixed)for(let k=0;k<40;k++){const x=round(R(0,1600-w.w)),y=round(R(40,900-w.h));if(L.legal(S,w,x,y)){w.x=x;w.y=y;break}}
 L.seek(S);const g=L.shadeGrid(S),m=L.mid(S.start),D=L.flood(g,[L.cellOf(m.x,m.y)]),b=S.wins[S.wins.length-1],tries=[];
 for(let k=0;k<12;k++){const x=round(R(-20,1500)),y=round(R(20,860));tries.push([x,y,L.legal(S,b,x,y)?1:0])}
 out.push({level,from,root:root?1:0,night:S.night?1:0,lamp:[S.lamp.x,S.lamp.y],wins:S.wins.map(w=>[w.x,w.y]),open:S.open?1:0,grid:hash(g),reach:hash(D),rest:L.rest(S,g,D),exits:L.exitCells(S),tries})}
fs.writeFileSync(path.join(__dirname,'../game/tests/agreement.json'),JSON.stringify(out).replace(/\},\{/g,'},\n{')+'\n');console.log(out.length,'situations');
