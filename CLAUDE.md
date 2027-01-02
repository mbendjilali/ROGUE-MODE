# Consignes pour Claude Code

Jeu : voir `docs/DESIGN.md` (les repères [D] sont des décisions de Moussa, ne pas les changer sans lui demander). Ordre de travail : `docs/ROADMAP.md`.

Le jeu a été refondu le 29 décembre 2026 : MIA est devenue MODE 4 (« elle »), l'antivirus ROGUE, l'entreprise B&Mo. Il s'ouvre sur un écran éteint et l'installation de MODE 4 (`startup.gd`), puis le bureau (`desktop.gd`), la poursuite dessous (`chase.gd`) et la chute (`crossing.gd`), passe à la grande carte, Thread Forest (`world.gd`), dont la porte mène au colisée du Gatekeeper (`socket.gd`), et la touche DEBUG ouvre une arène de combat. Les anciens niveaux (bureau, nuit, forêt par écrans) et leur solveur ont été retirés : ils sont au repère git `anciens-niveaux`.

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
| 5 bis. Expérience | `joueur-exigeant` | Un avis sur le level design, le game design et le scénario, pas sur les bugs. Claude trie, Moussa tranche |
| 6. Essai | Moussa joue | Ses notes sont triées dans `docs/ESSAIS.md` : bug, réglage, compréhension ou conception. Ses décisions deviennent des [D] dans `docs/DESIGN.md`, ses leçons entrent dans la fiche du métier concerné |

- Tous les métiers sauf les deux testeurs sont des skills (`.claude/skills/`) : charger la fiche avant de faire le travail. Les testeurs sont des agents à part (`.claude/agents/`) : ils n'ont pas suivi la conversation, et c'est ce qui les rend utiles. Un passage par chantier, pas plus.
- Une petite correction ne passe pas par tout le circuit : la fiche concernée, un test, et c'est livré.
- Deux métiers en désaccord : l'expérience du joueur l'emporte. Si c'est une affaire de goût, demander à Moussa.

## Consignes par sujet
Le détail des commandes, des fichiers, du moteur et des pièges est rangé dans `.claude/rules/`. Une fiche se charge d'elle-même quand on ouvre un de ses fichiers avec Read ou Edit, mais pas toujours depuis Bash. **Avant de modifier un de ces sujets, vérifier que sa fiche est chargée ; sinon la lire.**

| Fiche | À lire avant de toucher à |
|---|---|
| `carte.md` | `world*`, `threshold`, `arrival`, `forest`, `leaves`, `board`, `threads.json`, `tools/map.py`, `tools/knots.*` : Thread Forest et tous les puzzles, celui du bureau compris |
| `bureau.md` | `startup`, `desktop*`, `desk_items`, `chase`, `crossing` : l'ouverture |
| `combat.md` | `fight`, `arena`, `keeper`, `strikes`, `socket*` : combat, Sentinelles, Gatekeeper, et leurs robots de test |
| `rendu.md` | `shaders/`, `*_view`, `arena`, `board`, `facade` |
| `son.md` | `sound`, `synth`, les musiques |
| `propositions.md` | `depths/`, `tools/monde/`, `tools/paroxysme/` |

Un piège nouveau s'écrit dans la fiche de son sujet ; ici seulement s'il concerne tout le projet.

## Commandes
Le jeu est un projet Godot 4.8 dans `game/`. Aucun navigateur : c'est une décision de Moussa.
- Jouer : `godot --path game`, ou double-clic sur `Jouer.bat`.
- Après avoir ajouté un fichier ou un `class_name` : `godot --headless --path game --import`.
- Tests : `godot --headless --path game -s tests/test.gd`, avec `-- rules`, `start`, `desk`, `chase`, `mess`, `screen`, `fight`, `knots`, `finds`, `eye`, `gate`, `life`, `high`, `ledge`, `arrive`, `door` ou `stress` pour n'en lancer qu'un. Les lancer tous en même temps : 20 s.
- Ouverture jouée toute seule, de l'écran éteint à la forêt, avec une photo à chaque moment et tout ce qui s'affiche dans `recit.txt` : `godot --path game --audio-driver Dummy --windowed --position 9000,9000 -s "$PWD/tools/playthrough.gd" -- <dossier absolu>`, 1 min 40. Ajouter `restore` pour le joueur qui laisse réparer MODE 4 ; `seuil` pour la seule sortie de la clairière ; `chute` pour reprendre à la fuite par la corbeille (50 s) ; `--headless` pour le récit sans les photos.
- Node n'est pas installé : celui de VS Code convient, `ELECTRON_RUN_AS_NODE=1 Code.exe tools/knots.js`.
- Pour une capture sans bruit ni fenêtre par-dessus l'écran de Moussa : `--audio-driver Dummy --windowed --position 9000,9000`.

## Fichiers de `game/`
- `logic.gd` : la règle de l'ombre (`box_shade` point par point, `shadow_row` ligne par ligne) et la fenêtre (`Win`). Mêmes règles que `tools/knots.js`.
- `texts.gd` : tous les textes.
- `main.gd`, `main.tscn` : boucle, clavier, passage d'un lieu à l'autre (`start_desk`, `start_world`, `start_socket`, `start_fight`, `new_game`, `_through` : le voile), sauvegarde (`user://records.json` : `threads`, `desk`, `name`, réglages ; les clés inconnues, celles des anciens niveaux, y restent). `realm` : la vue du lieu en cours.
- `windows.gd` : dessin des fenêtres et du bureau. `hud.gd` : interface dans l'écran (batterie, menus, plein écran, carte, traces à lire), reçoit la souris avant le jeu. `facade.gd`, `key.gd` : moniteur et touches WORLD, DEBUG, RESET, POWER.

## Moteur
- Écran logique 1600 × 900, chemins sur des cases de 10 px.
- **Ombre :** une fenêtre de hauteur `t` couvre tout ce qui est entre elle et son agrandissement `1+t` vu de la lampe. Test exact dans `box_shade`, distance approchée par recherche ternaire dans le shader (`shade_of`). Changer l'un oblige à changer l'autre. Les composants sont des disques : `_disc_shade`, `disc_of` dans le shader, le cas `b.r` de `boxShade` dans `knots.js`.
- **Barre du haut et carte :** `hud.PAGES` = abscisse des traces cliquables, `hud.REGION` = cadre de la carte (TAB).
- **`INSET = 9` :** la règle rogne chaque fenêtre de 9 px : la lumière passe un peu sous son bord. Le shader fait pareil pour les lampes fixes, donc ce qui arrête MODE 4 se voit toujours (`in_light`, test `rules`). Avant, une bande large de 80 px pouvait l'arrêter en pleine ombre, entre deux fenêtres presque jointes. Deux ombres ne communiquent que si elles se recouvrent vraiment à l'écran. Ne pas réduire : c'est ce qui empêchait de tricher.

## Pièges déjà rencontrés
- Un nom de constante déjà pris dans `texts.gd` empêche de compiler tout le jeu, avec des erreurs qui parlent d'autre chose. Vérifier avec `--check-only -s res://texts.gd`.
- Un temps par image mesuré pendant que Windows fait autre chose peut être cinq fois trop grand. Refaire la mesure sur l'ancienne version juste après, avant d'accuser le nouveau code.
- GDScript : après `if a: if b: …` sur une ligne, le `else` ou `elif` de la ligne suivante se rattache au second `if`. Sans erreur ni avertissement.
- La sauvegarde est dans `custom_user_dir_name` de `project.godot`, resté sur l'ancien nom du jeu, MIA : le changer ferait perdre celle de Moussa.
- Test : appeler `_process` à la main des dizaines de milliers de fois sans `await process_frame` fait mettre une minute à Godot pour fermer.
- Lignes d'une fenêtre à lire : 30 caractères au plus dans les petites.
