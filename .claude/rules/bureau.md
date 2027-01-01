---
paths:
  - "game/desktop*"
  - "game/desk_items.gd"
  - "game/startup.gd"
  - "game/chase.gd"
  - "game/crossing.gd"
---
# Bureau du début

## Fichiers
- `startup.gd` (nœud `View/Startup`, au-dessus du bureau) : écran éteint, démarrage, générique B&Mo (`LOGO`), menu, « MODE 4 Setup » (`state`, puis `page`). Il ne connaît pas le jeu : `chosen` et `ended` préviennent `main.gd` (`_on_startup`, `_installed`, `_power`, `_before`). Sans `records_path` (tests, photos), on arrive droit au bureau. Le nom est dans `Texts.player` et la clé `name` de la sauvegarde ; `{name}` et `{, name}` le placent dans un texte (`Texts.named`).
- La fuite, phase `FLEE` : `_block_way()` la lance, `Plug` est une fenêtre de ROGUE, `_over_rift` dit si elle bouche encore la faille, `_cleared` compte, `PUSHED` : poussée au-delà, elle sort seule. `stage` : le moment où `recall()` reprend quand on a éteint ; une étape nouvelle doit y avoir sa place (test `start`). `_shut()` : après « Restore », le port fermé, droit au choix.
- La poursuite, phase `CHASE` : `chase.gd` en tient les règles, sans écran ni hasard (`RISE` : ce qui monte, `LOOKS` : quand il regarde) ; `desktop.gd` lui passe la souris et les touches, `_chased` répond à ses événements, `_quiet()` la termine ; `desktop_view._hunt` la dessine par-dessus `crossing.gd`. Changer `RISE` ou `LOOKS` : relancer le test `chase`, où `tests/diver.gd` joue un joueur attentif ; mais il réagit sans délai : pour la difficulté, lui donner un quart de seconde de retard et une visée imprécise. Dans `ALL`, aucun regard programmé : briser le provoque (`HEARD` : annonce, brûlure), et `Diver.quiet` joue celui qui prend les passages ouverts ; mesurer les deux. `_hint`/`_lost_there` : une consigne seulement si le joueur est perdu. Chaque moment où il brûle doit avoir sa rangée entre 205 et 700 de haut, sinon aucune ombre n'est possible. La poursuite attend quand la fenêtre du jeu n'est plus au premier plan : un script qui la joue remet `main.away = false` à chaque image.
- Autour de la poursuite : `BEHIND` (elle passe derrière l'écran, le bureau vu à l'envers), `CHASE`, `CUT` (`_cut_scene`, `_cutting` : ROGUE coupe le fil bleu, ZQSD ensuite ; `_hunted` : son curseur la charge, se plante, devient l'épée), `FALL` (la chute et le générique, `desktop_view._plunge`, `_credit`). `_alone` ne compte que le clavier : tant qu'il vaut 0, l'aide revient. Dans les tests, `Diver.under` joue la poursuite et le fil.
- `crossing.gd` : le décor sous le bureau, dans la vue `Forest`, avec la vraie forêt au fond. `well()` le puits de tiroirs, `mouth()` sa sortie, `plunge()` la chute, `peek()` la forêt vue par la corbeille. `SLOTS` tronçons recyclés vers le bas : reprendre plus haut demande `restart()`. `LABELS` : étiquettes ; `seen(p)` : un point de la carte à l'écran ; `halves` : où tombent les moitiés de l'adresse. Shaders `boxes`, `behind`, `lip`, `sign`. `main._dig()` le construit, `_cover()` l'enlève. **Sans écran il n'existe pas** : les tests ne le voient jamais, regarder les photos du playthrough.
- `desktop.gd` (étend `world.gd`) : le bureau du début, en étapes (`phase`), du bonjour à la chute dans la forêt. `_then` met en file les répliques et les gestes de la scène ; `wild` : 0 l'orbe, `ORBE` quand elle est elle-même, 1 Wisp éveillée ; `heat` : la lumière brûle ou non ; `waking` : le soleil devient l'œil de ROGUE ; `near` : l'image s'approche (réparation, éveil) ; `flare` : l'éclat de l'éveil ; `locked()` : la scène se joue, le joueur attend. `_repair(suite)` : la lumière la remet à zéro, pour l'histoire comme pour une faute dans le puzzle. `_morning()` remet tout au matin : partie neuve, ou « Restore » (`_again`), qui reprend quand la copie est sous la photo. `_help` : quand rien n'avance depuis `LULL` secondes, elle redit quoi faire.
- `desktop.json` : places des fenêtres, des dossiers et des lettres, et le puzzle. `desktop_view.gd` (étend `world_view.gd`) : lettres, bulles, plaque de ROGUE, réparation, adresse coupée, choix, éveil, ce qu'on croise en tombant. `desk_items.gd` : icônes et enveloppes. Textes : `LETTERS`, `DESK` (ce qu'elle dit), `ORDERS` (ROGUE), `POPUPS`, `CHOICE`.

## Pièges déjà rencontrés
- « New » plante une forêt neuve pendant l'installation (`_fresh`). Revenir au menu puis « Continue » doit la jeter (`_resume`), sinon elle écrase la partie.
- Rien de l'intrigue avant le bureau [D] : ni MODE 3, ni ROGUE, ni l'oubli dans le démarrage, le menu ou l'installation (test `start`).
- `desktop.gd` étend `World` : un nom de fonction ou de variable y est souvent déjà pris (`_free`, `_flee`).
- Test au hasard du menu : « Shut down » ferme vraiment le programme, et le test s'arrête sans bilan. Pas de « TOUT EST BON » veut dire échec.
- Dans une scène en file (`_then`), une étape qui change `phase` peut être effacée par un joueur pressé (`_todo.clear()`) : prendre une lettre pendant le bonjour bloquait tout le début. Le test `mess` joue au hasard, puis vérifie que la scène peut encore se finir (`_finish`).
- « Restore » rejoue la journée dans le même `Desktop` : tout ce que la scène change doit revenir dans `_morning()`. La faille d'hier, oubliée dans `exit`, interdisait de poser une fenêtre près du port, et le puzzle n'avait plus de solution.
- Quand `locked()` retire la main au joueur, rien ne doit dépendre de ce qu'il a déplacé avant : la lettre mouillée tombée sous une fenêtre bloquait tout.
