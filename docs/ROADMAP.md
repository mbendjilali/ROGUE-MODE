# Feuille de route

Une étape à la fois. Moussa joue et valide avant la suivante.

0. **Passage à Godot 4.** Les 4 niveaux refaits à l'identique dans `game/`, sans navigateur. Une fois validés par Moussa : retirer la version web (`src/index.html`, `src/fonts.css`, `src/bezel.svg`, `src/music.js`, `src/levels.js`, `build.py`, `tests/`) et déplacer `src/logic.js` dans `tools/`, où le solveur lira `game/levels.json`.
1. **Prototype de combat contre la Sentinelle.** Une arène, une lampe ennemie, l'épée, le bouclier-fenêtre, l'esquive. Formes simples, aucun décor. Question à trancher : est-ce amusant pendant cinq minutes ? Sinon, on change le combat avant d'aller plus loin.
2. **La nuit.** Règle, interrupteur, variation musicale, solveur mis à jour, 4 niveaux.
3. **Lumière et musique par acte.** Une palette et un arrangement par moment, réglables dans un fichier de données. La musique est aujourd'hui en 4 pistes audio fixes : il faudra un générateur de notes pour changer de tempo ou de mode.
4. **Dossiers reliés et vidéo**, avec 6 niveaux.
5. **Premier paysage** (la forêt) et la carte.
6. **Acte 1 complet**, jouable du début à la fin.
7. Actes 2, 3 et 4, puis export Godot pour Windows et Linux.
