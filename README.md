# MIA (nom de travail)

Jeu de puzzle et d'action pour PC. Un petit programme oublié depuis 1997 tente de s'échapper d'un vieil ordinateur.

## Lancer le jeu
```
python3 build.py
```
puis ouvrir `dist/index.html` dans un navigateur récent (WebGL 2). Aucune autre dépendance.

## Tester
```
pip install playwright          # une seule fois ; Google Chrome doit être installé
python3 tests/play.py           # joue les quatre niveaux avec leur solution
python3 tests/stress.py         # gestes au hasard, "bad" et "clair" doivent valoir 0
python3 tests/shots.py          # captures dans tests/shots
node tools/solver.js 3          # nombre minimal de coups du niveau 3
node tools/generate.js 4 120    # cherche des niveaux "antivirus" pendant 120 secondes
```

## Lire ensuite
- `docs/DESIGN.md` : le jeu complet, ce qui est décidé et ce qui reste ouvert.
- `docs/ROADMAP.md` : l'ordre de travail, avec la première demande à donner à Claude Code.
- `CLAUDE.md` : lu automatiquement par Claude Code.

Polices intégrées : VT323, Jersey 10 et Michroma, toutes trois sous licence libre SIL OFL.
