"""Assemble src/ en une seule page : dist/index.html (le jeu) et dist/test.html (le meme jeu, avec window.ev pour les tests)."""
import re, pathlib
R = pathlib.Path(__file__).parent; src = R / 'src'; out = R / 'dist'; out.mkdir(exist_ok=True)
read = lambda f: (src / f).read_text(encoding='utf-8')
strip = lambda f: re.sub(r"\nif\(typeof module.*", "", read(f))      # retire l'export Node
page = read('index.html')
for mark, text in {'/*LOGIC*/': strip('logic.js'), '/*LEVELS*/': strip('levels.js'), '/*MUSIC*/': read('music.js'),
                   '/*POLICES*/': read('fonts.css'), '<!--COQUE-->': read('bezel.svg')}.items():
    assert mark in page, mark
    page = page.replace(mark, text)
(out / 'index.html').write_text(page, encoding='utf-8')
(out / 'test.html').write_text(page.replace('window.ombre=', 'window.ev=s=>eval(s);window.ombre='), encoding='utf-8')
print('dist/index.html', len(page) // 1024, 'Ko')
