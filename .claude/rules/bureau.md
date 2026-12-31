---
paths:
  - "game/desktop*"
  - "game/desk_items.gd"
---
# Bureau du début

## Fichiers
- `desktop.gd` (étend `world.gd`) : le bureau du début, en étapes (`phase`), du bonjour à la descente. `_then` met en file les répliques et les gestes de la scène ; `wild` : 0 l'orbe, `ORBE` quand elle est elle-même, 1 Wisp éveillée ; `heat` : la lumière brûle ou non ; `waking` : le soleil devient l'œil de ROGUE ; `near` : l'image s'approche (réparation, éveil) ; `flare` : l'éclat de l'éveil ; `sunk()` : la descente, en pixels ; `locked()` : la scène se joue, le joueur attend. `_repair(suite)` : la lumière la remet à zéro, pour l'histoire comme pour une faute dans le puzzle. `_morning()` remet tout au matin : partie neuve, ou « Restore » (`_again`), qui reprend quand la copie est sous la photo. `_help` : quand rien n'avance depuis `LULL` secondes, elle redit quoi faire.
- `desktop.json` : places des fenêtres, des dossiers et des lettres, et le puzzle. `desktop_view.gd` (étend `world_view.gd`) : lettres, bulles, plaque de ROGUE, réparation, adresse coupée, choix, éveil, ce qu'on croise en tombant. `desk_items.gd` : icônes et enveloppes. Textes : `LETTERS`, `DESK` (ce qu'elle dit), `ORDERS` (ROGUE), `POPUPS`, `CHOICE`.

## Pièges déjà rencontrés
- Dans une scène en file (`_then`), une étape qui change `phase` peut être effacée par un joueur pressé (`_todo.clear()`) : prendre une lettre pendant le bonjour bloquait tout le début. Le test `mess` joue au hasard, puis vérifie que la scène peut encore se finir (`_finish`).
- « Restore » rejoue la journée dans le même `Desktop` : tout ce que la scène change doit revenir dans `_morning()`. La faille d'hier, oubliée dans `exit`, interdisait de poser une fenêtre près du port, et le puzzle n'avait plus de solution.
- Quand `locked()` retire la main au joueur, rien ne doit dépendre de ce qu'il a déplacé avant : la lettre mouillée tombée sous une fenêtre bloquait tout.
