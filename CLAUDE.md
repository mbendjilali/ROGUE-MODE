# Consignes pour Claude Code

Jeu : voir `docs/DESIGN.md` (les repères [D] sont des décisions de Moussa, ne pas les changer sans lui demander). Ordre de travail : `docs/ROADMAP.md`.

## Travailler avec Moussa
- Répondre en français, court et clair. Le texte du jeu, lui, est en anglais.
- Il juge en jouant. Livrer vite une version jouable plutôt que multiplier les tests.
- Dire franchement quand une idée affaiblit le jeu, et proposer mieux.
- Les sons ne peuvent pas être vérifiés à l'oreille par Claude : le dire, et lui demander d'écouter.

## Commandes
`python3 build.py` assemble `src/` dans `dist/`. Tests : `tests/play.py`, `tests/stress.py`, `tests/shots.py`. Solveur : `node tools/solver.js [niveau]`. Reconstruire avant de tester.
Les tests utilisent un rendu logiciel lent : à pleine résolution, le jeu y tourne à quelques images par seconde, ce n'est pas un bogue.

## Fichiers
- `src/logic.js` : règles pures, sans affichage, partagées avec les outils Node.
- `src/levels.js` : niveaux. `en` = batterie, `par` = médaille, `fixed` = verrouillée, `t` = hauteur de la fenêtre, `beam` = antivirus.
- `src/music.js` : boucle 8 bits originale. `chip(ac, out)` rend `{bus, S16, step(i, t)}`.
- `src/index.html` : façade, shaders, dessins des fenêtres, sons, boucle. Contient des repères (`/*LOGIC*/`, `<!--COQUE-->`…) remplacés par `build.py`.
- `src/bezel.svg` : creux du moniteur et découpe du verre, calculés pour le galbe du shader.

## Moteur
- Écran logique 1600 × 900. Grille de 160 × 90 cases de 10 px pour les chemins.
- **Ombre :** une fenêtre de hauteur `t` couvre tout ce qui est entre elle et son agrandissement `1+t` vu de la lampe. Test exact dans `boxShade`, distance approchée par recherche ternaire dans le shader (`shadeOf`). Changer l'un oblige à changer l'autre.
- **`INSET = 9` :** une case n'est sombre qu'à 9 px du bord. Deux ombres ne communiquent que si elles se recouvrent vraiment à l'écran. Ne pas réduire : c'est ce qui empêchait de tricher.
- **Instinct :** `rest()` choisit la case atteignable la plus proche de la sortie.
- **Rendu :** deux passes WebGL 2. `fscene` dessine la scène dans une texture avec mipmaps, `fpost` ajoute verre, halo, balayage et failles.
- **Galbe :** `contenu = s·(1 + (.032, .055)·s.yx²)`. Les mêmes constantes sont dans `fpost`, dans `pt()` (souris), dans `bezel.svg` et dans `tests/play.py`.
- Les fenêtres sont peintes dans un atlas 2048 × 2048, emplacements de 720 × 520, échelle 2. Le dialogue de fin occupe l'emplacement 5, donc 5 fenêtres au plus par niveau.
- `window.ombre` expose l'état. `window.ev` n'existe que dans `dist/test.html`.

## Pièges déjà rencontrés
- Sans contact strict entre ombres, on peut faire sauter MIA d'une ombre à l'autre.
- Si un déplacement est gratuit, une seule fenêtre suffit à traverser l'écran par petits pas.
- Des plis trop sombres dans le fond ressemblent à des ombres sûres. Tout décor doit rester plus clair qu'une ombre.
- Un niveau dessiné à la main est souvent insoluble : toujours passer par le solveur.
- Le solveur cherche au hasard : son minimum est fiable en pratique, pas prouvé.
- Un texte dessiné avant le chargement des polices sort dans une police par défaut : attendre `document.fonts.load`.
- Lignes de `journal.txt` : 30 caractères au plus dans les petites fenêtres.
