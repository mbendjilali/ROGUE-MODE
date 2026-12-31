---
paths:
  - "game/world.gd"
  - "game/world_view.gd"
  - "game/swarm*.gd"
  - "game/under.gd"
  - "game/board.gd"
  - "game/threads.json"
  - "game/desktop.json"
  - "tools/map.py"
  - "tools/knots.*"
  - "tools/hunt.gd"
---
# Grande carte, puzzles, petits programmes

## Commandes
- Poursuites de la forêt, 21 combats sans image : `godot --headless --path game -s "$PWD/tools/hunt.gd" -- <fonceur|habile|cache|fuyard> <plan, 0 à 3>`, 20 s. Repères en tête du fichier. Lancer les quatre robots ensemble dès qu'on touche aux Sentinelles.
- Grande carte : `python tools/map.py [graine]` écrit `game/threads.json` à partir des puzzles de `tools/knots.json`. Les pistes des petits programmes (`lanes`, `sorters`) sont calculées en dernier : les changer ne déplace rien d'autre. `node tools/knots.js` vérifie les puzzles de la carte et celui du bureau (`game/desktop.json`) ; `node tools/knots.js gen <0 à 3> <secondes> [graine]` en cherche d'autres, 3 pour le bureau (une solution toutes les 3 minutes par processus environ, en lancer 8). Le moindre changement de clôture ou de lampe oblige à revérifier.

## Fichiers
- `world.gd` : règles de la grande carte, sans affichage. Lampes fixes, œil de ROGUE, patrouilles (`Patrol`), programmes à arrêter (`Program`, `stop`), traces à lire, dossiers reliés (`links`), fusible (`Fuse`), puzzles (« nœuds », de la taille d'un écran, avec batterie), appel (`call_to`) et clavier (`steer`), points d'arrêt, morceaux d'adresse, sortie. `lure(p)` attire l'œil vers un bruit. Réglages du danger en tête de fichier : `EYE_*`, `WATCH_*`. `mercy` : le tout premier regard hésite, le temps d'apprendre. `process()` : 10 de vie en combat par programme arrêté (`PROCESS`) ; ne jamais parler d'encre noire, c'est du « glitched process » [D]. `spotted` et `guarded` demandent un combat, `resume()` en revient. Mêmes règles que `tools/knots.js`.
- `swarm.gd` : les petits programmes de Thread Forest, sans affichage et sans effet sur le reste. `Lane` : une piste en boucle et ses porteurs, `who` le programme dont ils dépendent ; `Sorter` : une trieuse. `dread()` : un regard approche, ils se figent (`EARLY`, d'avance sur `eye_sees`). `_close()` : leur programme s'arrête ou repart. Ce qui est hors de l'écran ne bouge pas. `swarm_view.gd` les redessine à chaque image dans la vue `Life` (536 × 302), que `scene.gdshaderinc` pose sur le sol. Leurs pistes sont peintes par `board.gd` (`_track`). Leurs mots : `Texts.MUTTER`.
- `under.gd` : la ville sous la forêt, vue par les crevasses (`CRACKS`), peinte une seule fois dans la vue `Under` ; `hands()` : ses soudeurs. `shaders/depth.gdshaderinc` : le relief, `stand()` (arbres et composants dressés) et `below()` (crevasses). Démonstration, touche P ou menu System (`main.set_depth`, gardé dans `records.json`). Décor seulement : `rise` tombe à 0 dans un puzzle, sinon une ombre ne serait plus là où on la voit. `EYE`, `SLAB`, `DEEP` et `TALL` sont écrits dans les deux fichiers.
- `world_view.gd` (étend `arena.gd`) : caméra, envoi à `world.gdshader`, et ce qui se dessine par-dessus. `board.gd` : le circuit imprimé, peint une seule fois en deux images, couleurs et signaux. Chaque programme y a son propre nœud : en arrêter un ne redessine que lui (`touch_up`).
- `threads.json` : la carte. `props` = composants (`name` : un programme), `walls` = nappes de câbles, `knots` = puzzles, `lanes` et `sorters` = pistes et trieuses des petits programmes, `eye` = chemins de l'œil, `patrols` = rondes, `rooms` = pièces fermées. Dans `texts.gd` : `FILES` = fenêtres, `SAYS` = ce que MODE 4 en dit la première fois, `TRACES` = documents à lire (et son commentaire), `PROGRAMS` = ce que disent les programmes. Dosage [D] : on sait qui parle et quand, on voit une scène, personne ne donne la conclusion.

## Moteur
- **Fenêtre qu'on traîne :** `_glide` dans `world.gd` avance par petits pas et longe les obstacles, elle ne traverse jamais. `knots.js` fait pareil : une place légale mais sans chemin ne compte pas.
- **Grande carte :** cases de 10 px sur 4800 × 2700, `AStarGrid2D`. Une lampe n'est recalculée que si une fenêtre qui la touche a bougé (`_shine`, 1,7 ms). Au plus à l'écran : 36 composants, 7 fenêtres, 10 lumières ; `map.py` affiche le nombre de composants. 15 fenêtres au plus sur la carte, l'emplacement 15 de l'atlas (2880 × 2080) sert au dialogue de fin.
- Position d'une fenêtre en `float` séparés (double précision), pas en `Vector2`, pour rester d'accord avec `knots.js`.

## Pièges déjà rencontrés
- Changer `tools/map.py` déplace les composants posés au hasard. Une fenêtre qui doit glisser quelque part a besoin d'une clairière (`glades`), sinon la trace devient impossible à lire. Le test `finds` le vérifie.
- `tools/knots.js` cherche sur des cases de 20 px : une solution plus courte n'est vraie que si elle tient sur celles de 10 px (`margin`).
- Repeindre tout le circuit coûte 270 ms : jamais pendant le jeu.
- Vue sous une fenêtre, elle s'échappait avant l'arrivée des Sentinelles : tant qu'elles savent où elle est (`_roof`), le compte de `LOSE` ne tourne pas.
- Le regard de ROGUE s'arrête aux clôtures des nœuds et de la cache : `hushed` dans la règle, `hush` dans le shader. Changer l'un oblige à changer l'autre.
- Sur la grande carte, une Sentinelle doit arriver dans le terrain ouvert (`_landing`) : derrière la clôture d'un nœud, personne ne peut l'atteindre et la lumière finit par tuer MODE 4.
- Appelée à un endroit inaccessible d'un nœud, elle en sortait pour s'en approcher par dehors : ses seuils sont fermés pendant le calcul du chemin (`sill`).
- Les deux passages de `board.gd` doivent tirer autant de nombres au hasard, sinon les signaux quittent les pistes.
- Sans contact strict entre ombres, on peut la faire sauter d'une ombre à l'autre.
- Si un déplacement est gratuit, une seule fenêtre suffit à traverser l'écran par petits pas.
- Un niveau dessiné à la main est souvent insoluble : toujours passer par `knots.js`.
- `knots.js` cherche au hasard : son minimum est fiable en pratique, pas prouvé. `margin` rejoue la solution avec 12 px d'erreur : sous .3, le niveau se joue au pixel près, le rejeter.
- Une fenêtre verrouillée ne doit pas couvrir l'orbite de la lampe (`_clear_of_lamp`) : rien ne pourrait plus l'en écarter.
