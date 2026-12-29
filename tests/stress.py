"""Gestes au hasard : bad = creature coincee, clair = passage en pleine lumiere. Les deux doivent rester a 0."""
import asyncio, pathlib
from playwright.async_api import async_playwright
PAGE = (pathlib.Path(__file__).parent.parent / 'dist' / 'test.html').as_uri()
ARGS = ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist']
JS="""(()=>{let bad=0,n=0,w=0,clair=0,ex=[];for(let k=0;k<240;k++){const lv=k%3;load(lv);for(let g=0;g<4;g++){const o=S.wins.filter(w=>!w.fixed);for(let q=0;q<60;q++){const z=o[Math.random()*o.length|0],X=Math.random()*(W-z.w),Y=TOP+Math.random()*(H-TOP-z.h);if(legal(S,z,X,Y)){z.x=X;z.y=Y;break}}if(lv&&Math.random()<.5){S.lamp.x=60+Math.random()*1480;S.lamp.y=90+Math.random()*750}dirty=true;for(let i=0;i<420&&!done;i++){if(dirty||C.moved){dirty=false;C.moved=0;recalc()}const a=C.x,b=C.y,f=burn;step(.017);if(!done&&f===burn&&(a!==C.x||b!==C.y)&&!dark(S,C.x,C.y,1))clair++}n++;if(done){w++;break}recalc();if(dark(S,C.x,C.y,1)&&(goal<0||Math.hypot(C.vx,C.vy)<1&&C.wait<=0&&TD[cellOf(C.x,C.y)]!==0&&!(canExit&&0))){bad++;if(ex.length<4)ex.push([lv,C.x|0,C.y|0,goal,TD[cellOf(C.x,C.y)],canExit])}}}return JSON.stringify({n,w,bad,clair,ex})})()"""
async def m():
  async with async_playwright() as p:
    b=await p.chromium.launch(channel='chrome',args=ARGS)
    pg=await b.new_page(viewport={'width':700,'height':560});pg.on('pageerror',lambda e:print('ERR',e))
    await pg.goto(PAGE);await pg.wait_for_timeout(800);print(await pg.evaluate("s=>ev(s)",JS));await b.close()
asyncio.run(m())
