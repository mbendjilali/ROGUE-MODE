"""Captures des ecrans principaux dans tests/shots."""
import asyncio, pathlib
from playwright.async_api import async_playwright
PAGE = (pathlib.Path(__file__).parent.parent / 'dist' / 'test.html').as_uri()
ARGS = ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist']
OUT = pathlib.Path(__file__).parent / 'shots'; OUT.mkdir(exist_ok=True)
async def m():
  async with async_playwright() as p:
    b=await p.chromium.launch(channel='chrome',args=ARGS)
    pg=await b.new_page(viewport={'width':1400,'height':930});pg.on('pageerror',lambda e:print('ERR',e))
    await pg.goto(PAGE);await pg.wait_for_timeout(2500);ev=lambda s:pg.evaluate('s=>ev(s)',s)
    for n,js in [('a1','load(0)'),('a2','load(2)'),('a3','load(3);scan.t=8.2+1.1'),('a4','load(0);coups=1;REC[0]=1;done=true;modal=1;art();ui()')]:
      await ev(js+';pw=1;0');await pg.wait_for_timeout(2600 if n!='a3' else 1200);await pg.screenshot(path=OUT/(n+'.png'))
    await b.close()
asyncio.run(m())
