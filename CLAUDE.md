# Consignes pour Claude Code

Jeu : voir `docs/DESIGN.md` (les repères [D] sont des décisions de Moussa, ne pas les changer sans lui demander). Ordre de travail : `docs/ROADMAP.md`.

Le jeu a été refondu le 29 décembre 2026 : MIA est devenue MODE 4 (« elle »), l'antivirus ROGUE, l'entreprise B&Mo. Il s'ouvre sur le bureau (`desktop.gd`), passe à la grande carte, Thread Forest (`world.gd`), dont la porte mène au colisée du Gatekeeper (`socket.gd`), et la touche DEBUG ouvre une arène de combat. Les anciens niveaux (bureau, nuit, forêt par écrans) et leur solveur ont été retirés : ils sont au repère git `anciens-niveaux`.

## Travailler avec Moussa
- Répondre en français, court et clair. Le texte du jeu, lui, est en anglais.
- Il juge en jouant. Livrer vite une version jouable plutôt que multiplier les tests.
- Dire franchement quand une idée affaiblit le jeu, et proposer mieux.
- Les sons ne peuvent pas être vérifiés à l'oreille par Claude : le dire, et lui demander d'écouter.

## Le studio
Moussa est le directeur créatif : il décide ce qu'est le jeu, et juge en jouant. Claude tient les autres postes, un à la fois, avec une fiche par métier.

| Étape | Qui | Ce qui en sort |
|---|---|---|
| 1. Brief | Claude propose, Moussa valide | `docs/BRIEF.md` : un seul chantier, ce que le joueur doit vivre et comprendre, ce qu'on ne touche pas |
| 2. Conception | `game-designer`, `level-designer`, `scenariste` | Les règles et les scènes, dans le brief |
| 3. Image et son | `directeur-artistique` | Ce qu'on voit et entend |
| 4. Réalisation | `programmeur` | Une version jouable |
| 5. Contrôle | `testeur` | Cinq problèmes au plus, corrigés avant de livrer |
| 6. Essai | Moussa joue | Ses notes sont triées dans `docs/ESSAIS.md` : bug, réglage, compréhension ou conception. Ses décisions deviennent des [D] dans `docs/DESIGN.md`, ses leçons entrent dans la fiche du métier concerné |

- Tous les métiers sauf le testeur sont des skills (`.claude/skills/`) : charger la fiche avant de faire le travail. Le testeur est un agent à part (`.claude/agents/`) : il n'a pas suivi la conversation, et c'est ce qui le rend utile. Un passage par chantier, pas plus.
- Une petite correction ne passe pas par tout le circuit : la fiche concernée, un test, et c'est livré.
- Deux métiers en désaccord : l'expérience du joueur l'emporte. Si c'est une affaire de goût, demander à Moussa.

## Commandes
Le jeu est un projet Godot 4.8 dans `game/`. Aucun navigateur : c'est une décision de Moussa.
- Jouer : `godot --path game`, ou double-clic sur `Jouer.bat`.
- Après avoir ajouté un fichier ou un `class_name` : `godot --headless --path game --import`.
- Tests : `godot --headless --path game -s tests/test.gd`, avec `-- rules`, `desk`, `mess`, `screen`, `fight`, `knots`, `finds`, `eye`, `gate`, `life` ou `stress` pour n'en lancer qu'un. Les lancer tous en même temps : 20 s.
- Ouverture jouée toute seule, du bureau à la forêt, avec une photo à chaque moment et tout ce qui s'affiche dans `recit.txt` : `godot --path game --audio-driver Dummy --windowed --position 9000,9000 -s "$PWD/tools/playthrough.gd" -- <dossier absolu>`, 30 s. Ajouter `restore` pour le joueur qui laisse réparer MODE 4 ; `--headless` pour le récit sans les photos.
- Colisée joué tout seul, de la porte de la forêt à la fin : même commande avec `tools/arena.gd`, 40 s. Difficulté du Gatekeeper, 24 combats sans image : `godot --headless --path game -s "$PWD/tools/arena.gd" -- robot <recule|tourne|martele|moyen|habile> [graine]`, 20 s ; en lancer plusieurs avec d'autres graines, 24 combats ne suffisent pas à trancher. À refaire dès qu'un réglage du combat change.
- Poursuites de la forêt, 21 combats sans image : `godot --headless --path game -s "$PWD/tools/hunt.gd" -- <fonceur|habile|cache|fuyard> <plan, 0 à 3>`, 20 s. Repères en tête du fichier. Lancer les quatre robots ensemble dès qu'on touche aux Sentinelles.
- Node n'est pas installé : celui de VS Code convient, `ELECTRON_RUN_AS_NODE=1 Code.exe tools/knots.js`.
- Grande carte : `python tools/map.py [graine]` écrit `game/threads.json` à partir des puzzles de `tools/knots.json`. Les pistes des petits programmes (`lanes`, `sorters`) sont calculées en dernier : les changer ne déplace rien d'autre. `node tools/knots.js` vérifie les puzzles de la carte et celui du bureau (`game/desktop.json`) ; `node tools/knots.js gen <0 à 3> <secondes> [graine]` en cherche d'autres, 3 pour le bureau (une solution toutes les 3 minutes par processus environ, en lancer 8). Le moindre changement de clôture ou de lampe oblige à revérifier.
- Plans du monde (`docs/MONDE.md`) : `python tools/monde/coupe.py`, `foret.py` ou `plans.py` redessine l'image dans `docs/monde/` et mesure les chemins. Demande numpy et Pillow.
- Planche de Thread Forest sans matériel : `python tools/monde/foret_logiciel.py` redessine `docs/propositions/foret.png` (numpy et Pillow, à installer).
- Essai des vrais volumes et des hauteurs de sol, un écran de forêt : `Essayer les hauteurs.bat`, ou `tools/volumes/essai.gd` suivi d'un dossier absolu pour les photos, la planche et les mesures (commande en tête du fichier). Hors du jeu : `regles.gd` étend `World`, une marche y fait de l'ombre comme une fenêtre fixe ; même calcul dans `sol.gdshader` (`stair`), changer l'un oblige à changer l'autre. À retirer si Moussa refuse.
- Musique de nuit : comme celle de combat, avec `tools/night_music.gd`. Après `--import`, vérifier `edit/loop_mode=2` dans les `.wav.import`.
- Musique de la forêt : pareil, avec `tools/forest_music.gd` (stéréo, instruments synthétisés). Celle du bureau : `tools/desk_music.gd`, qui en hérite.
- Bande originale : `godot --headless --path game -s "$PWD/tools/soundtrack.gd" -- "$PWD/bande-originale"`. Dossier ignoré par git, à refaire si une musique change.
- Musique de combat : `godot --headless --path game -s "$PWD/tools/fight_music.gd"` la réécrit en quelques secondes, puis `--import`.
- Pour une capture sans bruit ni fenêtre par-dessus l'écran de Moussa : `--audio-driver Dummy --windowed --position 9000,9000`.

## Fichiers de `game/`
- `logic.gd` : la règle de l'ombre (`box_shade` point par point, `shadow_row` ligne par ligne) et la fenêtre (`Win`). Mêmes règles que `tools/knots.js`.
- `texts.gd` : tous les textes.
- `main.gd`, `main.tscn` : boucle, clavier, passage d'un lieu à l'autre (`start_desk`, `start_world`, `start_socket`, `start_fight`, `new_game`, `_through` : le voile), sauvegarde (`user://records.json` : `threads`, `desk`, réglages ; les clés inconnues, celles des anciens niveaux, y restent). `realm` : la vue du lieu en cours.
- `windows.gd` : dessin des fenêtres et du bureau. `hud.gd` : interface dans l'écran (batterie, menus, plein écran, carte, traces à lire), reçoit la souris avant le jeu. `facade.gd`, `key.gd` : moniteur et touches WORLD, DEBUG, RESET.
- `desktop.gd` (étend `world.gd`) : le bureau du début, en étapes (`phase`), du bonjour à la descente. `_then` met en file les répliques et les gestes de la scène ; `wild` : 0 l'orbe, `ORBE` quand elle est elle-même, 1 Wisp éveillée ; `heat` : la lumière brûle ou non ; `waking` : le soleil devient l'œil de ROGUE ; `near` : l'image s'approche (réparation, éveil) ; `flare` : l'éclat de l'éveil ; `sunk()` : la descente, en pixels ; `locked()` : la scène se joue, le joueur attend. `_repair(suite)` : la lumière la remet à zéro, pour l'histoire comme pour une faute dans le puzzle. `_morning()` remet tout au matin : partie neuve, ou « Restore » (`_again`), qui reprend quand la copie est sous la photo. `_help` : quand rien n'avance depuis `LULL` secondes, elle redit quoi faire.
- `desktop.json` : places des fenêtres, des dossiers et des lettres, et le puzzle. `desktop_view.gd` (étend `world_view.gd`) : lettres, bulles, plaque de ROGUE, réparation, adresse coupée, choix, éveil, ce qu'on croise en tombant. `desk_items.gd` : icônes et enveloppes. Textes : `LETTERS`, `DESK` (ce qu'elle dit), `ORDERS` (ROGUE), `POPUPS`, `CHOICE`.
- `world.gd` : règles de la grande carte, sans affichage. Lampes fixes, œil de ROGUE, patrouilles (`Patrol`), programmes à arrêter (`Program`, `stop`), traces à lire, dossiers reliés (`links`), fusible (`Fuse`), puzzles (« nœuds », de la taille d'un écran, avec batterie), appel (`call_to`) et clavier (`steer`), points d'arrêt, morceaux d'adresse, sortie. `lure(p)` attire l'œil vers un bruit. Réglages du danger en tête de fichier : `EYE_*`, `WATCH_*`. `mercy` : le tout premier regard hésite, le temps d'apprendre. `process()` : 10 de vie en combat par programme arrêté (`PROCESS`) ; ne jamais parler d'encre noire, c'est du « glitched process » [D]. `spotted` et `guarded` demandent un combat, `resume()` en revient. Mêmes règles que `tools/knots.js`.
- `swarm.gd` : les petits programmes de Thread Forest, sans affichage et sans effet sur le reste. `Lane` : une piste en boucle et ses porteurs, `who` le programme dont ils dépendent ; `Sorter` : une trieuse. `dread()` : un regard approche, ils se figent (`EARLY`, d'avance sur `eye_sees`). `_close()` : leur programme s'arrête ou repart. Ce qui est hors de l'écran ne bouge pas. `swarm_view.gd` les redessine à chaque image dans la vue `Life` (536 × 302), que `scene.gdshaderinc` pose sur le sol. Leurs pistes sont peintes par `board.gd` (`_track`). Leurs mots : `Texts.MUTTER`.
- `under.gd` : la ville sous la forêt, vue par les crevasses (`CRACKS`), peinte une seule fois dans la vue `Under` ; `hands()` : ses soudeurs. `shaders/depth.gdshaderinc` : le relief, `stand()` (arbres et composants dressés) et `below()` (crevasses). Démonstration, touche P ou menu System (`main.set_depth`, gardé dans `records.json`). Décor seulement : `rise` tombe à 0 dans un puzzle, sinon une ombre ne serait plus là où on la voit. `EYE`, `SLAB`, `DEEP` et `TALL` sont écrits dans les deux fichiers.
- `world_view.gd` (étend `arena.gd`) : caméra, envoi à `world.gdshader`, et ce qui se dessine par-dessus. `board.gd` : le circuit imprimé, peint une seule fois en deux images, couleurs et signaux. Chaque programme y a son propre nœud : en arrêter un ne redessine que lui (`touch_up`).
- `socket.gd` (étend `world.gd`), `socket.json` : le colisée, un seul écran, une fosse rectangulaire (`PIT`), d'après `docs/dessins/arene.png` [D]. Le combat commence dès l'entrée ; gagné, elle y marche jusqu'à la sortie ; tombée, `main._thrown_out` la remet devant la porte. Il partage traces et process avec la forêt d'où elle vient (`trip()`), n'est jamais sauvegardé, et renaît à chaque entrée. `socket_view.gd` : où en est le spectacle (`eyes`, `cheer`, `shut`, `way_out`, `left`, `hot`) ; `socket_board.gd` : décor et public, peints en petites images de 534 × 300 (`Pit`, `PitIs`), le décor une seule fois, le public douze fois par seconde.
- `threads.json` : la carte. `props` = composants (`name` : un programme), `walls` = nappes de câbles, `knots` = puzzles, `lanes` et `sorters` = pistes et trieuses des petits programmes, `eye` = chemins de l'œil, `patrols` = rondes, `rooms` = pièces fermées. Dans `texts.gd` : `FILES` = fenêtres, `SAYS` = ce que MODE 4 en dit la première fois, `TRACES` = documents à lire (et son commentaire), `PROGRAMS` = ce que disent les programmes. Dosage [D] : on sait qui parle et quand, on voit une scène, personne ne donne la conclusion.
- `fight.gd` : règles du combat, sans affichage. Tous les réglages de sensation sont en tête de fichier. `start()` : l'arène de DEBUG ; `hunt()` : la poursuite sur la grande carte ; `duel()` : le mini-boss du colisée (`BOSS_*`, `MAX_*`, `AIR*`, `STAB_*`, `_command`, `_choose`). Combos : `_land(geste, numéro)` note chaque geste qui touche dans `line`, et dit ce qu'il rapporte (`GAINS`) ; `_mark` retient l'ennemi traversé ou paré, que le prochain clic frappe (`STAB_BACK`, `COUNTER`) ; `_wind_up` et `_in_heavy` : le coup chargé ; `lesson` : le geste que ce combat propose d'essayer (`main._teach`, `Texts.LESSONS`, retenu dans `moves` de la sauvegarde), écrit en bas par `arena._try_it`. Une Sentinelle dont la cible est derrière une fenêtre en fait le tour (`_post`, `_change_place`) ; sous une fenêtre, elle la pousse une fois (`SHOVE`, `_pusher`, `_edge`), puis s'y glisse (`under`, `CRAWL`). Elle ne charge jamais dedans. `arena.gd` envoie son état aux shaders et ne dessine que l'épée, les éclats et la batterie de MODE 4.
- `keeper.gd` : le mini-boss à l'écran (pattes, volets, regard, carcasse), sans effet sur le combat ; dessiné par `shaders/gatekeeper.gdshaderinc`.
- `strikes.gd` : les images des coups, la rafale et ceux de MODE 4 (`ROWS`), et son épée en 32 directions et trois tailles (`BLADES`, `blade`), peintes une seule fois (`sheet()`, dans un fil à part au démarrage : `warm()`), posées par `arena._salvo` et `arena._ravage`. `OFF` et `FAR` : où tombe chaque coup, lus aussi par `keeper.gd`.
- `sound.gd` : quatre musiques de 4 pistes, jouées en même temps au même tempo et fondues l'une dans l'autre (`MOODS` : thème, nuit, forêt, bureau ; `World.mood()` choisit), 5 pistes pour le combat, et bruitages. `synth.gd` fabrique les bruitages au démarrage, en 3 s, dans un fil à part. `droid` : un petit robot qui siffle (`DROIDS`, `CHIRPS`), pour la foule ; `mob` : ce qu'elle dit (`MOBS`), que `sound._crowd` tire au sort, à gauche puis à droite, sans boucle [D] ; `_metal`, `_creak`, `_drive` : le poids du Gatekeeper ; `patter` : les pas des petits programmes, dont le silence prévient.
- `shaders/` : `scene` (arène) et `world` (bureau du début avec `indoor`, grande carte sinon), tous deux dans `scene.gdshaderinc`, `#ifdef WORLD` : sol, ombres, MODE 4, et en combat faisceau, Sentinelles, bouclier ; `meadow.gdshaderinc` (la prairie du bureau et, dessous, ce qu'on traverse en tombant : terre, câbles, circuit) ; `mode4.gdshaderinc` (MODE 4, de l'orbe à Wisp selon `wild` ; ses petits portraits sont dans `hud._her`), `post` (verre, halo, balayage, l'œil, et `zoom` : l'image s'approche), `case`, `part`, `glass`, `room` (moniteur).
- `depths/`, `depths.tscn` : une visionneuse des huit lieux proposés (`Voir les profondeurs.bat`), à part du jeu, sans aucune règle. `boot.gd` et `boot.gdshader`, touche 6 : le fond de la machine, qui remplace Hell BIOS. Un lieu par fichier, sur `place.gd` ; de vrais volumes, rendus en 536 × 302. À retirer si Moussa refuse la proposition.

## Moteur
- Écran logique 1600 × 900, chemins sur des cases de 10 px.
- **Ombre :** une fenêtre de hauteur `t` couvre tout ce qui est entre elle et son agrandissement `1+t` vu de la lampe. Test exact dans `box_shade`, distance approchée par recherche ternaire dans le shader (`shade_of`). Changer l'un oblige à changer l'autre. Les composants sont des disques : `_disc_shade`, `disc_of` dans le shader, le cas `b.r` de `boxShade` dans `knots.js`.
- **Ombre en combat :** même forme, donnée par six demi-plans (`Fight.shadow_of`) que la règle et le shader lisent tous les deux. Le test `fight` la compare à `box_shade`.
- **Mini-boss :** `Fight.frame_of` donne le cadre d'une attaque ; la règle (`_crush`) et le dessin (`arena._frame_of`) le lisent tous les deux. `grown` = taille affichée et taille de l'ombre ; `there()` = il est sur la carte. Le couloir de la rafale : `lane_of` et `in_lane`, lus par la règle (`_stab`) et par l'écran (`arena._lane`). `frozen()` = « Not Responding », dégâts triples et œil fermé, seulement par `_freeze` : ruée au travers du coup (`_dare`, qui protège aussi du reste du coup), parade parfaite, bloc (`_snag`), cadenas brisé. `waking()` et `pins_out()` : son réveil dans le processeur, lus par `keeper.gd` (`_rise`) et par le shader (`keep_up`). L'œil ne se bat pas [D].
- **Colisée :** `Fight.sealed` = l'arène est fermée (`_keep`), il n'y a pas de fenêtre, et l'œil glisse dans sa loge au lieu de tourner ; `bored()` l'énerve quand elle ne fait que fuir. `Fight.Block` : un bloc triangulaire, `hp` 2 puis fendu puis brisé. `blocks` est le même tableau dans le combat et dans `Socket`. Le dessus d'un bloc est peint en vert plein dans `PitIs`, pour que le shader ne le couvre pas de sa propre ombre.
- **Barre du haut et carte :** `hud.PAGES` = abscisse des traces cliquables, `hud.REGION` = cadre de la carte (TAB).
- **Fenêtre qu'on traîne :** `_glide` dans `world.gd` avance par petits pas et longe les obstacles, elle ne traverse jamais. `knots.js` fait pareil : une place légale mais sans chemin ne compte pas.
- **`INSET = 9` :** la règle rogne chaque fenêtre de 9 px : la lumière passe un peu sous son bord. Le shader fait pareil pour les lampes fixes, donc ce qui arrête MODE 4 se voit toujours (`in_light`, test `rules`). Avant, une bande large de 80 px pouvait l'arrêter en pleine ombre, entre deux fenêtres presque jointes. Deux ombres ne communiquent que si elles se recouvrent vraiment à l'écran. Ne pas réduire : c'est ce qui empêchait de tricher.
- **Rendu :** deux passes dans la vue `View`. `scene` ou `world` dessine le lieu, `post` relit l'image avec ses mipmaps. Moteur de rendu « Compatibility » (OpenGL).
- **Galbe :** `contenu = s·(1 + (.032, .055)·s.yx²)`. Les mêmes constantes sont dans `post`, `case`, `glass`, dans `facade.gd` (souris) et dans `tests/test.gd`.
- **Grande carte :** cases de 10 px sur 4800 × 2700, `AStarGrid2D`. Une lampe n'est recalculée que si une fenêtre qui la touche a bougé (`_shine`, 1,7 ms). Au plus à l'écran : 36 composants, 7 fenêtres, 10 lumières ; `map.py` affiche le nombre de composants. 15 fenêtres au plus sur la carte, l'emplacement 15 de l'atlas (2880 × 2080) sert au dialogue de fin.
- Position d'une fenêtre en `float` séparés (double précision), pas en `Vector2`, pour rester d'accord avec `knots.js`.
- L'interface est dessinée sur 1500 × 960 et mise à l'échelle ; l'écran est calé sur des pixels entiers, sinon les lignes de balayage bavent.

## Pièges déjà rencontrés
- Une Sentinelle qui n'attaque plus un abri le rend sûr pour toujours, et le combat ne finit pas. À chaque changement de leurs chemins, relancer un robot qui se cache et un robot qui fuit, pas seulement ceux qui se battent.
- Un `AudioStreamSynchronized` joue ses pistes à plein volume tant qu'on ne les a pas réglées : les mettre à `SILENT` avant `play()`.
- Sur une fenêtre claire, une annonce ajoutée à la couleur du fond devient blanche : la mélanger, pas l'ajouter (`path` dans `scene.gdshaderinc`).
- Un `uniform` d'un fichier `.gdshaderinc` ne peut pas porter le nom d'une variable locale du shader qui l'inclut : « Redefinition », et tout l'écran devient noir.
- Le coup chargé part quand on relâche le clic : un robot ou un test qui appelle `slash()` doit appeler `release()`, sinon MODE 4 charge sans fin et ne frappe plus. `main` relâche aussi quand un menu s'ouvre ou que la fenêtre perd le clavier.
- Tout ce qui se déclenche « juste après » un geste se déclenche tout seul chez qui martèle : l'épée baissait et relevait le bouclier, et chaque clic donnait une parade parfaite. Compter depuis l'appui du joueur, pas depuis l'état du personnage.
- `main.away` : la fenêtre du jeu n'est pas au premier plan, le combat est en pause. Un outil qui joue avec une vraie fenêtre doit le remettre à `false` à chaque image.
- Un coup plus fort rend le combat plus facile, même pour qui martèle : à chaque geste ajouté, relancer les robots, y compris ceux qui appuient sans regarder.
- Un nom de constante déjà pris dans `texts.gd` empêche de compiler tout le jeu, avec des erreurs qui parlent d'autre chose. Vérifier avec `--check-only -s res://texts.gd`.
- L'image d'une vue transparente (`Life`) a ses couleurs déjà multipliées par leur transparence : `fond * (1 - a) + image`, pas `mix`.
- Un son grave qui sature avale l'aigu : saturer le grave d'abord (`_drive`), ajouter le métal et l'air ensuite.
- Un temps par image mesuré pendant que Windows fait autre chose peut être cinq fois trop grand. Refaire la mesure sur l'ancienne version juste après, avant d'accuser le nouveau code.
- Changer `tools/map.py` déplace les composants posés au hasard. Une fenêtre qui doit glisser quelque part a besoin d'une clairière (`glades`), sinon la trace devient impossible à lire. Le test `finds` le vérifie.
- `tools/knots.js` cherche sur des cases de 20 px : une solution plus courte n'est vraie que si elle tient sur celles de 10 px (`margin`).
- Repeindre tout le circuit coûte 270 ms : jamais pendant le jeu.
- Une attaque annoncée doit pouvoir s'esquiver en courant, sans la ruée : demi-cadre < `SPEED` × temps où il ne bouge plus.
- Les ennemis importants ont leur propre dessin, jamais une fenêtre plus grosse [D].
- Les déchirures de glitch passaient sur les yeux de MODE 4 et cassaient son visage : `face` les en écarte.
- Si le mini-boss se fige même après avoir touché, foncer sans réfléchir gagne presque toujours. S'il se fige dès qu'il rate, reculer d'un pas gagne toujours : 24 fois sur 24.
- Un projecteur qui suit MODE 4 brûle sans arrêt dès qu'elle se bat sur place. Il doit être lent (`GATE`), brûler peu (`RING_DRAIN`) et se fermer quand elle a bien joué.
- Vue sous une fenêtre, elle s'échappait avant l'arrivée des Sentinelles : tant qu'elles savent où elle est (`_roof`), le compte de `LOSE` ne tourne pas.
- `main.play_world` remplace à chaque image les commandes du combat par la souris et le clavier : un robot qui joue dans le jeu complet doit avancer `fight.frame` lui-même, puis appeler `_process(0)`.
- `Fight.hunt()` : placer MODE 4 (`at`) avant de faire arriver les Sentinelles, sinon la première tombe dans un arbre.
- Le regard de ROGUE s'arrête aux clôtures des nœuds et de la cache : `hushed` dans la règle, `hush` dans le shader. Changer l'un oblige à changer l'autre.
- GDScript : après `if a: if b: …` sur une ligne, le `else` ou `elif` de la ligne suivante se rattache au second `if`. Sans erreur ni avertissement.
- La sauvegarde est dans `custom_user_dir_name` de `project.godot`, resté sur l'ancien nom du jeu, MIA : le changer ferait perdre celle de Moussa.
- Sur la grande carte, une Sentinelle doit arriver dans le terrain ouvert (`_landing`) : derrière la clôture d'un nœud, personne ne peut l'atteindre et la lumière finit par tuer MODE 4.
- Appelée à un endroit inaccessible d'un nœud, elle en sortait pour s'en approcher par dehors : ses seuils sont fermés pendant le calcul du chemin (`sill`).
- Les deux passages de `board.gd` doivent tirer autant de nombres au hasard, sinon les signaux quittent les pistes.
- Sans contact strict entre ombres, on peut la faire sauter d'une ombre à l'autre.
- Si un déplacement est gratuit, une seule fenêtre suffit à traverser l'écran par petits pas.
- Des plis trop sombres dans le fond ressemblent à des ombres sûres. Tout décor doit rester plus clair qu'une ombre.
- Des arrêts sur image à chaque coup s'additionnent et passent pour des saccades : ne figer que ce qui est touché.
- Un niveau dessiné à la main est souvent insoluble : toujours passer par `knots.js`.
- `knots.js` cherche au hasard : son minimum est fiable en pratique, pas prouvé. `margin` rejoue la solution avec 12 px d'erreur : sous .3, le niveau se joue au pixel près, le rejeter.
- Un ennemi qui marche en ligne droite se coince derrière la première fenêtre et offre un abri gratuit : `_way_round`.
- Rien ne doit passer par-dessus le dialogue de fin : la lampe y est cachée par `pane` dans `post`.
- En combat, une fenêtre posée sur la lampe éteint toute l'arène : la lampe doit la repousser.
- Une fenêtre verrouillée ne doit pas couvrir l'orbite de la lampe (`_clear_of_lamp`) : rien ne pourrait plus l'en écarter.
- Dans la lumière rouge, une alerte rouge ou orange ne se voit pas : turquoise, puis jaune.
- Ce qui ne sert qu'au combat dans les shaders doit être remis à zéro par `world_view.gd` (`values`), sinon la carte en garde la trace : `keep_at` oublié rendait une patrouille invisible, il ne restait que son faisceau. Même chose pour ce qui ne sert qu'au bureau (`indoor`, `wild`, `gate_k`, et dans `post` `sun` et `zoom`).
- Dans une scène en file (`_then`), une étape qui change `phase` peut être effacée par un joueur pressé (`_todo.clear()`) : prendre une lettre pendant le bonjour bloquait tout le début. Le test `mess` joue au hasard, puis vérifie que la scène peut encore se finir (`_finish`).
- « Restore » rejoue la journée dans le même `Desktop` : tout ce que la scène change doit revenir dans `_morning()`. La faille d'hier, oubliée dans `exit`, interdisait de poser une fenêtre près du port, et le puzzle n'avait plus de solution.
- Quand `locked()` retire la main au joueur, rien ne doit dépendre de ce qu'il a déplacé avant : la lettre mouillée tombée sous une fenêtre bloquait tout.
- Shader : une valeur `flat` n'est pas interpolée. Une hauteur qui varie d'un coin à l'autre d'une face a besoin de son propre `varying`, sinon la paroi est d'une seule couleur.
- Test : appeler `_process` à la main des dizaines de milliers de fois sans `await process_frame` fait mettre une minute à Godot pour fermer.
- Lignes d'une fenêtre à lire : 30 caractères au plus dans les petites.
