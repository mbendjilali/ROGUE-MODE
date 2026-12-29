# Feuille de route

Une étape à la fois. Moussa joue et valide avant la suivante.

**Refonte du 29 décembre 2026, proposée, en attente de l'accord de Moussa.** Ne pas toucher au code avant. Le nouveau jeu est décrit dans `docs/DESIGN.md`.

## Fait : le prototype
Passage à Godot 4, combat, nuit, interface, forêt, combat dans le monde : jouables. Validés par Moussa : le combat (musique et difficulté), la forêt, le passage du puzzle au combat, la ruée. L'interface (carte, menus, plein écran) n'a pas reçu d'avis.

Ce qui en reste dans le nouveau jeu : les règles de l'ombre et de la nuit, le combat entier, le solveur, le moniteur, les musiques, le décor de la forêt. Ce qui change : la carte par écrans, les niveaux du bureau, le personnage et son histoire.

## À faire
1. **Prototype de la grande carte.** Un morceau de Thread Forest, 3 × 3 écrans d'un seul tenant, caméra qui suit.
   - La carte est sombre, la lumière y forme des îlots.
   - Un œil de ROGUE patrouille. S'il voit MODE 4, le combat commence sur place ; on en sort en gagnant ou en se cachant.
   - Deux puzzles placés dans la carte.
   - Deux façons de se déplacer, à comparer : clic qui appelle, ou clavier.
   - *À juger :* se déplace-t-on avec plaisir ? l'alternance est-elle vivante ? Sinon, on change ici, avant de construire la suite.
2. **MODE 4 et ROGUE dans le jeu.** Les nouveaux noms, l'orbe bleue et ses états jusqu'à l'encre, la couleur de lumière de la forêt.
3. **Le début.** Le bureau, trois ou quatre tâches, le message, l'éveil, la première rencontre avec ROGUE. Cinq à dix minutes.
4. **Dialogues et artefacts.** Parler avec MODE 4, choisir, se souvenir des choix ; lire les traces des développeurs et des anciens MODE.
5. **Thread Forest complète**, avec sa mécanique (arrêter un programme), ses indices et son objet. Le jeu se joue alors du lancement à la fin de la première région.
6. **Data Mine**, un nouveau sbire, la révélation et le malware.
7. **Memory Leak**, si le jeu a besoin d'une région de plus.
8. **Hell BIOS et ROGUE.**
9. **L'évasion et les fins**, puis export pour Windows et Linux.

À placer quand Moussa le voudra : les **vagues infinies** du mode DEBUG.
