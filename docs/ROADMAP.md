# Feuille de route

Une étape à la fois. Moussa joue et valide avant la suivante.

0. **Mise en place.** `git init`, lancer `build.py` et les tests, vérifier que le jeu tourne. Découper `src/index.html` en modules (shaders, rendu, sons, dessins, règles, entrées), sans rien changer au jeu. Retirer l'affichage pour téléphone. Regrouper les textes et le nom dans un seul fichier.
1. **Prototype de combat contre la Sentinelle.** Une arène, une lampe ennemie, l'épée, le bouclier-fenêtre, l'esquive. Formes simples, aucun décor. Question à trancher : est-ce amusant pendant cinq minutes ? Sinon, on change le combat avant d'aller plus loin.
2. **La nuit.** Règle, interrupteur, variation musicale, solveur mis à jour, 4 niveaux.
3. **Lumière et musique par acte.** Une palette et un arrangement par moment, réglables dans un fichier de données.
4. **Dossiers reliés et vidéo**, avec 6 niveaux.
5. **Premier paysage** (la forêt) et la carte.
6. **Acte 1 complet**, jouable du début à la fin.
7. Actes 2, 3 et 4, puis empaquetage en application de bureau (Tauri ou Electron, à comparer) pour Linux et Windows.

## Première demande à donner à Claude Code
> Lis CLAUDE.md, docs/DESIGN.md et docs/ROADMAP.md. Fais l'étape 0 : initialise git, lance le jeu et les tests, puis découpe src/index.html en modules sans rien changer au comportement. Montre-moi le jeu avant de passer à l'étape 1.
