# ROGUE/MODE

Jeu de puzzle et d'action pour PC. En 1997, un assistant de bureau devient conscient et tente de s'échapper de son ordinateur.

## Lancer le jeu
Installer Godot 4.8 (`winget install GodotEngine.GodotEngine` sous Windows), puis double-cliquer sur `Jouer.bat`, ou :
```
godot --path game
```
Pour ouvrir le projet dans l'éditeur : `godot --path game -e`.

Souris : appeler MODE 4, déplacer les fenêtres. ZQSD : la diriger. Tab : la carte. R : recommencer. M : couper le son. P : le relief. F11 : plein écran.
En combat, clic gauche : épée, maintenu puis relâché : coup chargé ; clic droit maintenu : bouclier ; Espace : ruée ; E : super-combo.
Menu System, « New game » : tout reprendre du début.

## Tester
```
godot --headless --path game -s tests/test.gd      # règles, le début et la forêt joués à la souris, combat, gestes au hasard
node tools/knots.js                                # vérifie les puzzles : solution, nombre minimal de coups, marge
```

## Lire ensuite
- `docs/DESIGN.md` : le jeu complet, ce qui est décidé et ce qui reste ouvert.
- `docs/ROADMAP.md` : l'ordre de travail. `docs/BRIEF.md` : le chantier en cours.
- `docs/MONDE.md` : les lieux à venir. `docs/ESSAIS.md` : les retours d'essai et leur suite.
- `CLAUDE.md` : lu automatiquement par Claude Code.

Polices intégrées : VT323, Jersey 10 et Michroma, toutes trois sous licence libre SIL OFL.
