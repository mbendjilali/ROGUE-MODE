---
paths:
  - "game/world.gd"
  - "game/world_view.gd"
  - "game/threshold.gd"
  - "game/arrival.gd"
  - "game/forest.gd"
  - "game/leaves.gd"
  - "game/board.gd"
  - "game/threads.json"
  - "game/desktop.json"
  - "tools/map.py"
  - "tools/knots.*"
  - "tools/hunt.gd"
---
# Grande carte et puzzles

## Commandes
- Poursuites de la forêt, 21 combats sans image : `godot --headless --path game -s "$PWD/tools/hunt.gd" -- <fonceur|habile|cache|fuyard> <plan, 0 à 3>`, 20 s. Repères en tête du fichier. Lancer les quatre robots ensemble dès qu'on touche aux Sentinelles.
- Grande carte : `python tools/map.py [graine]` écrit `game/threads.json` à partir des puzzles de `tools/knots.json`. `node tools/knots.js` vérifie les puzzles de la carte et celui du bureau (`game/desktop.json`) ; `node tools/knots.js gen <0 à 3> <secondes> [graine]` en cherche d'autres, 3 pour le bureau (une solution toutes les 3 minutes par processus environ, en lancer 8). Le moindre changement de clôture ou de lampe oblige à revérifier.

## Fichiers
- `world.gd` : règles de la grande carte, sans affichage. Lampes fixes, œil de ROGUE, patrouilles (`Patrol`), programmes à arrêter (`Program`, `stop`), traces à lire, dossiers reliés (`links`), fusible (`Fuse`), puzzles (« nœuds », de la taille d'un écran, avec batterie), appel (`call_to`) et clavier (`steer`), points d'arrêt, morceaux d'adresse, sortie. `lure(p)` attire l'œil vers un bruit. Réglages du danger en tête de fichier : `EYE_*`, `WATCH_*`. `mercy` : le tout premier regard hésite, le temps d'apprendre. `process()` : 10 de vie en combat par programme arrêté (`PROCESS`) ; ne jamais parler d'encre noire, c'est du « glitched process » [D]. `spotted` et `guarded` demandent un combat, `resume()` en revient. Mêmes règles que `tools/knots.js`.
- `forest.gd` : la forêt en vrais volumes, vue `Forest` (536 × 302), bâtie une fois par `lay()` ; `look()` suit la caméra, `work()` anime. `up()` : où l'on voit un point du sol ; `under()` : l'inverse. `leaves.gd` : les feuillages, peints d'avance. Un programme arrêté est changé par `refresh()`.
- Hauteurs : trois étages (`World.STEP` = 110). `ground(p)` la hauteur, `behind_a_step()` la lumière arrêtée par une falaise, `stone()` ce qui bloque. Un puzzle reste à la hauteur 0. La souris passe par `world_view.pointed()`, jamais par `position + cam`.
- `arrival.gd` : ses premiers pas dans la forêt, première partie seulement (`_kept.arrived`, la réponse du joueur). Chute, silence, nom du lieu, une question (`Texts.ARRIVAL`), l'adresse. Les aides (marcher, lampes) ne viennent que si le joueur ne bouge pas, brûle ou sèche. Test `arrive`.
- `threshold.gd` : la sortie de la clairière (`threshold` dans `threads.json`) : l'épée à prendre dans les ronces (`sword`), puis à trancher ; le bouclier à prendre (`shield`), puis le scanner ; une Sentinelle seule (`w.meet`). `taking` : la scène de la trouvaille, où rien d'autre ne bouge et où l'image s'approche (`world_view._nearer`). `armed()`, `shielded()` : sans l'arme, pas le geste. Sortie par un autre côté, elle a les deux sans scène. Battue, `w.rouse()` ouvre l'œil de ROGUE. Tant que `world.threshold` existe, ROGUE dort et ne se dessine pas. Un script ou un test qui pose MODE 4 plus loin appelle d'abord `open_up()`, sinon la Sentinelle l'attaque. Test `door`.
- `world_view.gd` (étend `arena.gd`) : caméra, envoi à `world.gdshader`, et ce qui se dessine par-dessus. `board.gd` : le circuit imprimé, peint une seule fois en deux images, couleurs et signaux. Chaque programme y a son propre nœud : en arrêter un ne redessine que lui (`touch_up`).
- `threads.json` : la carte. `props` = composants (`name` : un programme), `walls` = nappes de câbles, `knots` = puzzles, `tiers`, `ramps`, `bridges`, `holes` = étages, escaliers, ponts, la Chute, `eye` = chemins de l'œil, `patrols` = rondes, `fuses`, `links` = fusibles et dossiers jumeaux. Dans `texts.gd` : `FILES` = fenêtres, `SAYS` = ce que MODE 4 en dit la première fois, `TRACES` = documents à lire (et son commentaire), `PROGRAMS` = ce que disent les programmes. Dosage [D] : on sait qui parle et quand, on voit une scène, personne ne donne la conclusion.

- **La cime** (`sky` dans `threads.json`, écrit par `map.py`) : `decks` feuillages (x, y, rayon, rayon du vide), `lines` câbles, `ropes` (x, y, 1 = roulée), `traces`. Dans `world.gd` : `aloft` dit qu'elle y est, `_air` et `_air_star` y remplacent `_stone` et `_star` (`_grid()`), `_climb()` la corde (prise seulement si `target` est dessus ; `_port` : celle qu'elle vient de prendre), `_tight` : elle est sur un câble, il grince et `lure()` appelle l'œil, `_tumble()` et `_landing()` la chute. Dessin : `_canopy()` dans `forest.gd`, `_draw_above()` dans `world_view.gd`. Test `high`, qui contrôle aussi la place des cordes.
- **La corniche** (`under` dans `threads.json`, écrit par `map.py`) : `lines` le chemin (demi-largeur `NARROW`), `niches` (x, y, rayon), `ropes` (échelles : pied en haut, pied en bas), `welds` (bout, bout, décalage de la lampe, demi-fenêtre ; `World.Weld`), `traces`. Dans `world.gd` : `below` dit qu'elle y est, `_low` et `_low_star` servent de grille, `_melt()` la ramène à la dernière niche. Test `ledge`.

## Moteur
- **Fenêtre qu'on traîne :** `_glide` dans `world.gd` avance par petits pas et longe les obstacles, elle ne traverse jamais. `knots.js` fait pareil : une place légale mais sans chemin ne compte pas.
- **Grande carte :** cases de 10 px sur 10400 × 6600, `AStarGrid2D`. Une lampe n'est recalculée que si une fenêtre qui la touche a bougé (`_shine`, 1,7 ms). Au plus à l'écran : 36 composants, 7 fenêtres, 10 lumières ; `map.py` affiche le nombre de composants. 19 fenêtres au plus sur la carte (il y en a 19) : l'emplacement 19 de l'atlas (2880 × 2600, `ATLAS`, `main.gd`, `windows.gd`, `world_view.gd`) sert au dialogue de fin.
- **L'ouest est figé [D] :** `tools/west.json` garde ses abris, sentiers et arbres, `map.py` ne tire au hasard qu'à l'est de `SEAM`. Dans `lamps`, `saves`, `links`, ajouter à la fin : les index servent aux fusibles, aux sauvegardes et aux tests. `ring` : le colisée vu du dehors, rien n'y pousse. `rooms` : la poche que garde `lock_4`.
- Position d'une fenêtre en `float` séparés (double précision), pas en `Vector2`, pour rester d'accord avec `knots.js`.
- **Lampes libres** (hors des nœuds : `lamps[FREE:]` dans `map.py`, à partir de la 10) : chacune barre un passage étroit et ne se contourne pas, sauf la 13, un raccourci. Elle s'ouvre par une fenêtre ou par un de ses deux fusibles, un de chaque côté. Le test `finds` (tableau `gates`) le prouve : une lampe ajoutée s'y ajoute. Elles sont posées après le tirage des arbres, pour ne pas les déplacer.
- Toute fenêtre de la carte sert : près d'une lampe ou d'une ronde.
- `World.anger()` : le cran du prochain combat (`Fight.HUNTS`).

## Pièges déjà rencontrés
- Le premier point d'arrêt (`saves[0]`) est coupé du reste du sol : pour savoir si un endroit est accessible, partir de `saves[1]`. La chute de la cime ramenait toujours au dernier point d'arrêt.
- Le pied d'une corde doit se voir d'en bas : ni fenêtre ni grand arbre au sud, dans les 300 px.
- Ramenée à une niche, elle reprenait aussitôt l'échelle voisine : `_port = at` dans `_melt`, et l'échelle loin du centre de la niche.
- `desktop.gd` et `socket.gd` étendent `World` : une fonction nouvelle de `world.gd` ne doit pas y porter un nom déjà pris.
- Au sud d'une lampe, les arbres restent bas (`forest._veils`), sinon ils cachent la lumière qui brûle.
- Changer `tools/map.py` déplace les composants posés au hasard. Une fenêtre qui doit glisser quelque part a besoin d'une clairière (`glades`), sinon la trace devient impossible à lire. Le test `finds` le vérifie.
- `tools/knots.js` cherche sur des cases de 20 px : une solution plus courte n'est vraie que si elle tient sur celles de 10 px (`margin`).
- Repeindre tout le circuit coûte 270 ms : jamais pendant le jeu.
- Vue sous une fenêtre, elle s'échappait avant l'arrivée des Sentinelles : tant qu'elles savent où elle est (`_roof`), le compte de `LOSE` ne tourne pas.
- Le regard de ROGUE et des patrouilles s'arrête aux clôtures des nœuds, de la cache, (`World.quiet`, rectangles) et en rond autour des points d'arrêt (`World.havens`, rayon `QUIET`), 4 au plus à l'écran : `hushed` dans la règle, en balade comme en combat (`fight.lit`), `hush` et `haven()` dans les deux shaders (`w < 0` : cercle). Changer l'un oblige à changer l'autre.
- Sur la grande carte, une Sentinelle doit arriver dans le terrain ouvert (`_landing`) : derrière la clôture d'un nœud, personne ne peut l'atteindre et la lumière finit par tuer MODE 4.
- Appelée à un endroit inaccessible d'un nœud, elle en sortait pour s'en approcher par dehors : ses seuils sont fermés pendant le calcul du chemin (`sill`).
- Les deux passages de `board.gd` doivent tirer autant de nombres au hasard, sinon les signaux quittent les pistes.
- Sans contact strict entre ombres, on peut la faire sauter d'une ombre à l'autre.
- Si un déplacement est gratuit, une seule fenêtre suffit à traverser l'écran par petits pas.
- Un niveau dessiné à la main est souvent insoluble : toujours passer par `knots.js`.
- `knots.js` cherche au hasard : son minimum est fiable en pratique, pas prouvé. `margin` rejoue la solution avec 12 px d'erreur : sous .3, le niveau se joue au pixel près, le rejeter.
- Une fenêtre verrouillée ne doit pas couvrir l'orbite de la lampe (`_clear_of_lamp`) : rien ne pourrait plus l'en écarter.
- `tools/lieux.gd` : photos de la forêt en jeu, à une place donnée ; un nom en « regle… » compte les points où l'image et la règle se contredisent (doit rester à 0).
- Une poursuite soudain plus dure vient souvent d'une Sentinelle hors d'atteinte : la lumière finit par tuer MODE 4. Seul le bord du trou bloque, pas le vide : `_landing` ne garde que les places que `_reached` relie à elle. Après chaque changement de `map.py`, relancer les robots de `hunt.gd` et lire le résultat lieu par lieu.
- Un test qui vise un point doit recalculer sa place à l'écran après chaque déplacement : la caméra la suit.
- `World.thick(a, b)` : la forêt épaisse (`_dense`, rempli au chargement) arrête le regard des Sentinelles, pas celui des lampes.
- Un arbre cache ce qui est derrière lui, vers le haut de l'écran. Relancer `tools/map.py` après un réglage déplace tous les arbres : revoir sur photo les mots au sol (`Texts.SIGNS`).
- La carte (TAB) dessine le relief dans `hud._relief` : étages, falaises, trou, escaliers, ponts ; INIT passe par-dessus le brouillard.
- Changer la largeur de la carte ne perd pas le brouillard d'une ancienne sauvegarde (`recall`) ; en changer la hauteur, si.
- Le tablier d'un pont dépasse le sol de 3 : à la même hauteur, l'herbe le coupait en biais selon la caméra. Un nom peint au sol (`Texts.SIGNS`) fait environ 30 de large par lettre : le garder loin des arbres et des fenêtres.
- `world.gd` lit la carte en trois temps : `_raise` et `_survey` d'abord, puis nœuds, lampes, points d'arrêt. Ce qui dépend d'eux se calcule après.
- Une fenêtre posée trop près d'une lampe est « illégale » dès le départ : toute position voisine est refusée, et elle paraît clouée. Le test `finds` les essaie toutes.
- `Desktop` étend `World` : un nouveau nom de fonction dans `world.gd` peut déjà y être pris, et le jeu ne s'ouvre plus. Lancer aussi le test `desk`.
