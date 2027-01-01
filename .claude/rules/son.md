---
paths:
  - "game/sound.gd"
  - "game/synth.gd"
  - "game/music/**"
  - "tools/*music.gd"
  - "tools/soundtrack.gd"
---
# Musique et bruitages

## Commandes
- Musique de nuit : comme celle de combat, avec `tools/night_music.gd`. Après `--import`, vérifier `edit/loop_mode=2` dans les `.wav.import`.
- Musique de la forêt : pareil, avec `tools/forest_music.gd` (stéréo, instruments synthétisés). Celle du bureau : `tools/desk_music.gd`, qui en hérite, sans tic-tac [D]. Celle du menu : `tools/setup_music.gd`.
- Bande originale : `godot --headless --path game -s "$PWD/tools/soundtrack.gd" -- "$PWD/bande-originale"`. Dossier ignoré par git, à refaire si une musique change.
- Musique de combat : `godot --headless --path game -s "$PWD/tools/fight_music.gd"` la réécrit en quelques secondes, puis `--import`.

## Fichiers
- `sound.gd` : cinq musiques de 4 pistes, jouées en même temps au même tempo et fondues l'une dans l'autre (`MOODS` : thème, nuit, forêt, bureau, accueil ; `World.mood()` choisit), 5 pistes pour le combat, et bruitages. `synth.gd` fabrique les bruitages au démarrage, en 3 s, dans un fil à part. `droid` : un petit robot qui siffle (`DROIDS`, `CHIRPS`), pour la foule ; `mob` : ce qu'elle dit (`MOBS`), que `sound._crowd` tire au sort, à gauche puis à droite, sans boucle [D], toujours à plusieurs, jamais pendant une attaque (test `screen`) ; `_metal`, `_creak`, `_drive` : le poids du Gatekeeper ; `shock` : ROGUE coupe la lettre ; `sound._shock` tait la musique 1,6 s, puis celle de combat entre ; `follow_startup(state, dt)` : le générique, puis la musique du menu et de l'installation ; `letter0..3`, `hello` : le générique B&Mo ; `patter` : les pas des petits programmes, dont le silence prévient.

## Pièges déjà rencontrés
- Un `AudioStreamSynchronized` joue ses pistes à plein volume tant qu'on ne les a pas réglées : les mettre à `SILENT` avant `play()`.
- Un son grave qui sature avale l'aigu : saturer le grave d'abord (`_drive`), ajouter le métal et l'air ensuite.
