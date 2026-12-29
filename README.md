# MIA (nom de travail)

Jeu de puzzle et d'action pour PC. Un petit programme oublié depuis 1997 tente de s'échapper d'un vieil ordinateur.

## Lancer le jeu
Installer Godot 4.8 (`winget install GodotEngine.GodotEngine` sous Windows), puis double-cliquer sur `Jouer.bat`, ou :
```
godot --path game
```
Pour ouvrir le projet dans l'éditeur : `godot --path game -e`.

Souris : déplacer les fenêtres et la lampe. R : recommencer. M : couper le son. F11 : plein écran.

## Tester
```
godot --headless --path game -s tests/test.gd      # règles, niveaux joués à la souris, gestes au hasard
node tools/solver.js 3                             # nombre minimal de coups du niveau 3
node tools/generate.js 4 120                       # cherche des niveaux "antivirus" pendant 120 secondes
```

## Lire ensuite
- `docs/DESIGN.md` : le jeu complet, ce qui est décidé et ce qui reste ouvert.
- `docs/ROADMAP.md` : l'ordre de travail.
- `CLAUDE.md` : lu automatiquement par Claude Code.

`src/`, `build.py` et `tests/` contiennent l'ancienne version web, gardée comme modèle le temps de valider la nouvelle.

Polices intégrées : VT323, Jersey 10 et Michroma, toutes trois sous licence libre SIL OFL.
