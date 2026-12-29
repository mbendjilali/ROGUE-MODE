"""Joue les quatre niveaux avec leur solution."""
import asyncio, pathlib
from playwright.async_api import async_playwright
PAGE = (pathlib.Path(__file__).parent.parent / 'dist' / 'test.html').as_uri()
ARGS = ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist']
import sys
SOL=[[('w',2,515,462)],[('w',2,508,589),('L',40,557)],[('w',1,489,56),('L',1558,112),('L',43,278),('w',1,1173,194)],[('w',1,245,322),('w',2,987,613),('L',241,139)]]
only=[int(x) for x in sys.argv[1:]] or [0,1,2,3]
async def m():
  async with async_playwright() as p:
    b=await p.chromium.launch(channel='chrome',args=ARGS)
    pg=await b.new_page(viewport={'width':700,'height':560});pg.on('pageerror',lambda e:print('ERR',e));pg.on('console',lambda m:m.type=='error' and 'fonts' not in m.text and print('console',m.text[:200]))
    await pg.goto(PAGE);await pg.wait_for_timeout(900);ev=lambda s:pg.evaluate('s=>ev(s)',s)
    async def at(x,y):
      return await ev(f"(()=>{{let sx={x}/800-1,sy={y}/450-1,vx=sx,vy=sy;for(let i=0;i<30;i++){{sx=vx/(1+.032*sy*sy);sy=vy/(1+.055*sx*sx)}}const r=cv.getBoundingClientRect();return[r.left+(sx*.5+.5)*r.width,r.top+(sy*.5+.5)*r.height]}})()")
    async def repos():
      for _ in range(60):
        await pg.wait_for_timeout(250)
        if await ev('done||goal>=0&&!canExit&&C.wait<=0&&Math.hypot(C.vx,C.vy)<2&&Math.hypot(C.x-(goal%160*10+5),C.y-((goal/160|0)*10+5))<14'):return
    for lv in only:
      await pg.click(f'#n{lv}');await pg.wait_for_timeout(900)
      for a in SOL[lv]:
        await repos()
        if lv==3:
          while await ev('scan.t')>3.5 :await pg.wait_for_timeout(200)
        if a[0]=='L':X=await ev('[S.lamp.x,S.lamp.y]');T=(a[1],a[2])
        else:X=await ev(f'[S.wins[{a[1]}].x+100,S.wins[{a[1]}].y+14]');T=(a[2]+100,a[3]+14)
        await pg.mouse.move(*await at(*X));await pg.wait_for_timeout(60);await pg.mouse.down();await pg.mouse.move(*await at((X[0]+T[0])/2,(X[1]+T[1])/2));await pg.mouse.move(*await at(*T));await pg.mouse.up()
        print('  ',a,await ev("JSON.stringify([C.x|0,C.y|0,burn,coups,S.en,goal])"))
      for _ in range(70):
        await pg.wait_for_timeout(250)
        if await ev('modal'):break
      print('niveau',lv+1,'fini' if await ev('done') else 'ECHEC',await ev("JSON.stringify([coups,burn,C.x|0,C.y|0,canExit,goal,REC])"))
    print('debord',await ev('document.documentElement.scrollWidth-innerWidth'));await b.close()
asyncio.run(m())
