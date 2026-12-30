# Consignes pour Claude Code

Jeu : voir `docs/DESIGN.md` (les repères [D] sont des décisions de Moussa, ne pas les changer sans lui demander). Ordre de travail : `docs/ROADMAP.md`.

Le design a été refondu le 29 décembre 2026 : MIA devient MODE 4 (« elle »), l'antivirus devient ROGUE, l'entreprise est B&Mo. Le jeu s'ouvre sur la grande carte, Thread Forest (`world.gd`). Les anciens niveaux restent derrière le menu Places, « Earlier levels » : là, le code et ce fichier disent encore MIA.

## Travailler avec Moussa
- Répondre en français, court et clair. Le texte du jeu, lui, est en anglais.
- Il juge en jouant. Livrer vite une version jouable plutôt que multiplier les tests.
- Dire franchement quand une idée affaiblit le jeu, et proposer mieux.
- Les sons ne peuvent pas être vérifiés à l'oreille par Claude : le dire, et lui demander d'écouter.

## Commandes
Le jeu est un projet Godot 4.8 dans `game/`. Aucun navigateur : c'est une décision de Moussa.
- Jouer : `godot --path game`, ou double-clic sur `Jouer.bat`.
- Après avoir ajouté un fichier ou un `class_name` : `godot --headless --path game --import`.
- Tests : `godot --headless --path game -s tests/test.gd`, avec `-- agree`, `play`, `forest`, `screen`, `night`, `fight`, `guard`, `world` ou `stress` pour n'en lancer qu'un. Ils peuvent tourner en même temps.
- Solveur (Node nécessaire) : `node tools/solver.js [niveau]`. Sans Node installé, celui de VS Code convient : `ELECTRON_RUN_AS_NODE=1 Code.exe tools/solver.js 3`. Si une règle change : `node tools/agree.js`, puis le test `agree`.
- Nouveaux niveaux : `node tools/generate.js <3 à 8> <secondes>` en cherche au hasard sur le modèle de ce niveau. En lancer plusieurs en même temps. Écrans de la forêt : `node tools/forest.js <1 à 7> <secondes>`, qui vérifie chaque traversée entrée → sortie ; les solutions vont dans `game/tests/forest.json`.
- Grande carte : `python tools/map.py [graine]` écrit `game/threads.json` à partir des puzzles de `tools/knots.json`. `node tools/knots.js` vérifie les puzzles dans la carte ; `node tools/knots.js gen <0 à 2> <secondes> [graine]` en cherche d'autres (une solution toutes les 3 minutes par processus environ, en lancer 8). Le moindre changement de clôture ou de lampe oblige à revérifier.
- Musique de nuit : comme celle de combat, avec `tools/night_music.gd`. Après `--import`, vérifier `edit/loop_mode=2` dans les `.wav.import`.
- Musique de la forêt : pareil, avec `tools/forest_music.gd` (stéréo, instruments synthétisés).
- Bande originale : `godot --headless --path game -s "$PWD/tools/soundtrack.gd" -- "$PWD/bande-originale"`. Dossier ignoré par git, à refaire si une musique change.
- Musique de combat : `godot --headless --path game -s "$PWD/tools/fight_music.gd"` la réécrit en quelques secondes, puis `--import`.
- Pour une capture sans bruit ni fenêtre par-dessus l'écran de Moussa : `--audio-driver Dummy --windowed --position 9000,9000`.

## Fichiers de `game/`
- `logic.gd` : règles pures, sans affichage. Mêmes règles que `tools/logic.js`, utilisé par le solveur.
- `game.gd` : une partie (MIA, antivirus, gestes du joueur). Aucun affichage : elle émet des signaux.
- `levels.json` : niveaux. `en` = batterie, `par` = médaille, `fixed` = verrouillée, `t` = hauteur de la fenêtre, `beam` = antivirus, `night` = la lampe a un interrupteur. Un lieu de la forêt a en plus `doors` (côté → faille, `to` : lieu voisin, `closed` : ne sert qu'à entrer, `secret` : cachée tant qu'aucune ombre ne la couvre, `lock` : cadenassée sans cet objet, `guard` : gardée par des Sentinelles qui portent cet objet), `map` (colonne et rangée sur la carte), `dry` (sable), `entry`, `props` (arbres, rochers, champignons), `water`, `bridges`, et un `par` par traversée ("lr" : de la gauche vers la droite).
- `texts.gd` : tous les textes et le nom du personnage (`NAME`).
- `main.gd`, `main.tscn` : boucle, clavier, envoi de l'état aux shaders, passages d'un lieu à l'autre, sauvegarde (`user://records.json` : records, lieux vus, failles cachées, objets, réglages).
- `windows.gd` : dessin des fenêtres et du bureau. `hud.gd` : interface dans l'écran (batterie, menus, plein écran, carte), reçoit la souris avant le jeu. `facade.gd`, `key.gd` : moniteur et touches WORLD, DEBUG, RESET.
- `world.gd` : règles de la grande carte, sans affichage. Lampes fixes, œil de ROGUE, patrouilles (`Patrol`), programmes à arrêter (`Program`, `stop`), traces à lire, dossiers reliés (`links`), fusible (`Fuse`), puzzles (« nœuds », de la taille d'un écran, avec batterie), appel (`call_to`) et clavier (`steer`), points d'arrêt, morceaux d'adresse, sortie. `lure(p)` attire l'œil vers un bruit. Réglages du danger en tête de fichier : `EYE_*`, `WATCH_*`. `process()` : 10 de vie en combat par programme arrêté (`PROCESS`) ; ne jamais parler d'encre noire, c'est du « glitched process » [D]. `spotted` et `guarded` demandent un combat, `resume()` en revient. Mêmes règles que `tools/knots.js`.
- `world_view.gd` (étend `arena.gd`) : caméra, envoi à `world.gdshader`, et ce qui se dessine par-dessus. `board.gd` : le circuit imprimé, peint une seule fois en deux images, couleurs et signaux. Chaque programme y a son propre nœud : en arrêter un ne redessine que lui (`touch_up`).
- `threads.json` : la carte. `props` = composants (`name` : un programme), `walls` = nappes de câbles, `knots` = puzzles, `eye` = chemins de l'œil, `patrols` = rondes, `rooms` = pièces fermées. Dans `texts.gd` : `FILES` = fenêtres, `SAYS` = ce que MODE 4 en dit la première fois, `TRACES` = documents à lire (et son commentaire), `PROGRAMS` = ce que disent les programmes. Dosage [D] : on sait qui parle et quand, on voit une scène, personne ne donne la conclusion.
- `fight.gd` : règles du combat, sans affichage. Tous les réglages de sensation sont en tête de fichier. `start()` : l'arène de DEBUG ; `hunt()` : la poursuite sur la grande carte ; avec `sealed`, le mini-boss de la sortie (`BOSS_*`, `MAX_*`, `AIR*`, `_command`) ; `ambush()` : une faille gardée, dans le décor et avec les fenêtres du puzzle. `game.ambushed` le déclenche, `game.overcome()` rend la main au puzzle. `arena.gd` envoie son état à `scene.gdshader`, le même que les puzzles, et ne dessine que l'épée, les éclats et la batterie de MIA.
- `keeper.gd` : le mini-boss à l'écran (pattes, volets, regard, carcasse), sans effet sur le combat ; dessiné par `shaders/gatekeeper.gdshaderinc`.
- `sound.gd` : musique en 4 pistes synchronisées (`music/`), 4 autres pour la nuit (`music/night/`) et 4 pour la forêt (`music/forest/`) jouées en même temps, 5 pour le combat (`music/fight/`), et bruitages. `synth.gd` fabrique les bruitages au démarrage.
- `shaders/` : `forest` (sol de la forêt, peint une fois par lieu dans la vue `Ground`), `scene` et `world` (tous deux dans `scene.gdshaderinc`, `#ifdef WORLD` pour la grande carte : bureau ou circuit, ombres, MIA, et en combat faisceau, Sentinelles, bouclier), `mode4.gdshaderinc` (MODE 4 : quatre dessins, `person`, touche C, en attendant le choix de Moussa ; ses petits portraits sont dans `hud._her`), `post` (verre, halo, balayage), `case`, `part`, `glass`, `room` (moniteur).

## Moteur
- Écran logique 1600 × 900. Grille de 160 × 90 cases de 10 px pour les chemins.
- **Ombre :** une fenêtre de hauteur `t` couvre tout ce qui est entre elle et son agrandissement `1+t` vu de la lampe. Test exact dans `box_shade`, distance approchée par recherche ternaire dans le shader (`shade_of`). Changer l'un oblige à changer l'autre. Arbres, rochers et champignons sont des disques : `_disc_shade`, `disc_of` dans le shader, `discShade` en JavaScript.
- **Sorties :** MIA prend la plus proche à pied parmi celles qu'elle peut atteindre (`door`). Même règle dans `after` du solveur.
- **Chemins :** `recalc` coûte jusqu'à 11 ms la nuit. Ne mettre `dirty` que si la lumière ou une fenêtre a changé, pas à chaque pas.
- **Nuit :** `glowing` dans `logic.gd`, `moon` dans le shader, `glowing` dans `tools/logic.js` : changer l'un oblige à changer les autres. Est éclairé ce qui est à moins de `GLOW` d'une fenêtre claire, sauf si une fenêtre sombre coupe la ligne vers son centre.
- **Ombre en combat :** même forme, donnée par six demi-plans (`Fight.shadow_of`) que la règle et le shader lisent tous les deux. Le test `fight` la compare à `box_shade`.
- **Mini-boss :** `Fight.frame_of` donne le cadre d'une attaque ; la règle (`_crush`) et le dessin (`arena._frame_of`) le lisent tous les deux. `grown` = taille affichée et taille de l'ombre ; `there()` = il est sur la carte ; `frozen()` = « Not Responding », dégâts triples, seulement si sa dernière attaque a raté (`landed`). L'œil ne se bat pas [D].
- **Barre du haut et carte :** `hud.PAGES` = abscisse des traces cliquables, `hud.REGION` = cadre de la carte (TAB).
- **Fenêtre qu'on traîne :** `_slide` dans `game.gd` avance par pas de 4 px et longe les obstacles, elle ne traverse jamais. Le solveur fait pareil (`region`) : une place légale mais sans chemin ne compte pas.
- **`INSET = 9` :** une case n'est sombre qu'à 9 px du bord. Deux ombres ne communiquent que si elles se recouvrent vraiment à l'écran. Ne pas réduire : c'est ce qui empêchait de tricher.
- **Instinct :** `rest()` choisit la case atteignable la plus proche de la sortie.
- **Rendu :** deux passes dans la vue `View`. `scene` dessine le bureau, `post` relit l'image avec ses mipmaps. Moteur de rendu « Compatibility » (OpenGL).
- **Galbe :** `contenu = s·(1 + (.032, .055)·s.yx²)`. Les mêmes constantes sont dans `post`, `case`, `glass`, dans `facade.gd` (souris) et dans `tests/test.gd`.
- **Grande carte :** cases de 10 px sur 4800 × 2700, `AStarGrid2D`. Une lampe n'est recalculée que si une fenêtre qui la touche a bougé (`_shine`, 1,7 ms). Au plus à l'écran : 36 composants, 7 fenêtres, 10 lumières ; `map.py` affiche le nombre de composants. 15 fenêtres au plus sur la carte, l'emplacement 15 de l'atlas (2880 × 2080) sert au dialogue de fin.
- 12 arbres, rochers et champignons au plus par lieu, 4 failles de sortie (tailles des tableaux du shader).
- Les fenêtres sont peintes dans un atlas 2048 × 2048, emplacements de 720 × 520, échelle 2. Le dialogue de fin occupe l'emplacement 5, donc 5 fenêtres au plus par niveau.
- Positions en `float` séparés (double précision), pas en `Vector2`, pour rester d'accord avec le solveur.
- L'interface est dessinée sur 1500 × 960 et mise à l'échelle ; l'écran est calé sur des pixels entiers, sinon les lignes de balayage bavent.

## Pièges déjà rencontrés
- Changer `tools/map.py` déplace les composants posés au hasard. Une fenêtre qui doit glisser quelque part a besoin d'une clairière (`glades`), sinon la trace devient impossible à lire. Le test `world` le vérifie.
- `tools/knots.js` cherche sur des cases de 20 px : une solution plus courte n'est vraie que si elle tient sur celles de 10 px (`margin`).
- Repeindre tout le circuit coûte 270 ms : jamais pendant le jeu.
- `tools/map.py` garde le devant de la porte libre d'arbres posés au hasard (`arena`) : le mini-boss a besoin de place.
- Une attaque annoncée doit pouvoir s'esquiver en courant, sans la ruée : demi-cadre < `SPEED` × temps où il ne bouge plus.
- Les ennemis importants ont leur propre dessin, jamais une fenêtre plus grosse [D].
- Les déchirures de glitch passaient sur les yeux de MODE 4 et cassaient son visage : `face` les en écarte.
- Si le mini-boss se fige même après avoir touché, foncer sans réfléchir gagne presque toujours.
- `Fight.hunt()` : placer MODE 4 (`at`) avant de faire arriver les Sentinelles, sinon la première tombe dans un arbre.
- Le regard de ROGUE s'arrête aux clôtures des nœuds et de la cache : `hushed` dans la règle, `hush` dans le shader. Changer l'un oblige à changer l'autre.
- GDScript : après `if a: if b: …` sur une ligne, le `else` ou `elif` de la ligne suivante se rattache au second `if`. Sans erreur ni avertissement.
- La sauvegarde est dans le dossier `config/name` de `project.godot` : changer ce nom ferait perdre celle de Moussa.
- Sur la grande carte, une Sentinelle doit arriver dans le terrain ouvert (`_landing`) : derrière la clôture d'un nœud, personne ne peut l'atteindre et la lumière finit par tuer MODE 4.
- Appelée à un endroit inaccessible d'un nœud, elle en sortait pour s'en approcher par dehors : ses seuils sont fermés pendant le calcul du chemin (`sill`).
- Les deux passages de `board.gd` doivent tirer autant de nombres au hasard, sinon les signaux quittent les pistes.
- Sans contact strict entre ombres, on peut faire sauter MIA d'une ombre à l'autre.
- Si un déplacement est gratuit, une seule fenêtre suffit à traverser l'écran par petits pas.
- Des plis trop sombres dans le fond ressemblent à des ombres sûres. Tout décor doit rester plus clair qu'une ombre.
- Des arrêts sur image à chaque coup s'additionnent et passent pour des saccades : ne figer que ce qui est touché.
- Un niveau dessiné à la main est souvent insoluble : toujours passer par le solveur.
- Le solveur cherche au hasard : son minimum est fiable en pratique, pas prouvé. `margin` rejoue la solution avec 12 px d'erreur : sous .3, le niveau se joue au pixel près, le rejeter.
- Un ennemi qui marche en ligne droite se coince derrière la première fenêtre et offre un abri gratuit : `_way_round`.
- Rien ne doit passer par-dessus le dialogue de fin : la lampe y est cachée par `pane` dans `post`.
- En combat, une fenêtre posée sur la lampe éteint toute l'arène : la lampe doit la repousser.
- Une fenêtre verrouillée ne doit pas couvrir l'orbite de la lampe (`_clear_of_lamp`) : rien ne pourrait plus l'en écarter.
- Dans la lumière rouge, une alerte rouge ou orange ne se voit pas : turquoise, puis jaune.
- Ce qui ne sert qu'au combat dans `scene.gdshader` doit être remis à zéro par `arena.clear()`, sinon le puzzle suivant en garde la trace.
- La nuit est puissante : la plupart des dispositions au hasard se règlent en deux coups. Il faut des fenêtres claires verrouillées près des failles, et vérifier que le niveau est impossible de jour avec la batterie donnée.
- Chaque niveau doit contenir une fenêtre `notes` : le journal porte l'indice et les messages.
- Lignes de `journal.txt` : 30 caractères au plus dans les petites fenêtres.
- Trois médailles de la forêt étaient trop faciles à battre : chercher plus court avec `search(…, {maxD: par - 1, width: 70, tries: 110})` pendant 45 s par traversée avant de fixer un `par`.
