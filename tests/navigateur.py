"""Ouvre dist/test.html pour les tests, dans Google Chrome ou, a defaut, dans le Chromium de Playwright."""
import pathlib
from playwright.async_api import Error
PAGE = (pathlib.Path(__file__).parent.parent / 'dist' / 'test.html').as_uri()
ARGS = ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist']
async def lancer(p):
  try:return await p.chromium.launch(channel='chrome',args=ARGS)
  except Error:return await p.chromium.launch(args=ARGS)
