# Feuille de route

Une étape à la fois. Moussa joue et valide avant la suivante.

**Refonte du 29 décembre 2026, acceptée par Moussa.** Le nouveau jeu est décrit dans `docs/DESIGN.md`. **Étape en cours : 1, livrée, en attente de son avis.**

## Fait : le prototype
Passage à Godot 4, combat, nuit, interface, forêt, combat dans le monde : jouables. Validés par Moussa : le combat (musique et difficulté), la forêt, le passage du puzzle au combat, la ruée. L'interface (carte, menus, plein écran) n'a pas reçu d'avis.

Ce qui en reste dans le nouveau jeu : les règles de l'ombre et de la nuit, le combat entier, le solveur, le moniteur, les musiques. Ce qui change : la carte par écrans, les niveaux du bureau, le décor de la forêt, le personnage et son histoire. Les anciens niveaux restent jouables : menu Places, « Earlier levels ».

## À faire
1. **Prototype de la grande carte.** *Livré, à juger.* Thread Forest en forêt matérielle, 3 × 3 écrans d'un seul tenant, caméra qui suit.
   - La carte est sombre, la lumière y forme des îlots.
   - L'œil de ROGUE patrouille, ambré. S'il voit MODE 4, il devient rouge et le combat commence sur place ; on en sort en gagnant ou en se cachant 3 secondes.
   - Un puzzle d'apprentissage, puis deux vrais (4 coups chacun), qui donnent les deux moitiés de l'adresse. La sortie est gardée.
   - Deux façons de se déplacer, à comparer : clic qui appelle, ou clavier.
   - *À juger :* se déplace-t-on avec plaisir ? l'alternance est-elle vivante ? Sinon, on change ici, avant de construire la suite.
2. **L'orbe bleue** et ses états jusqu'à l'encre, avec les mêmes yeux ; les nouveaux noms partout.
3. **Le début**, en moins de cinq minutes : trier ses e-mails avec MODE 4, le premier message, le petit puzzle pour recevoir le second, ROGUE qui bloque tout avant qu'on lise l'URL.
4. **Dialogues et artefacts.** Parler avec MODE 4, choisir, se souvenir des paroles et des actes ; lire les traces des développeurs et des anciens MODE.
5. **Thread Forest complète**, avec sa mécanique (arrêter un programme), ses indices et son objet. Le jeu se joue alors du lancement à la fin de la première région.
6. **Data Mine**, un nouveau sbire, la révélation et le malware.
7. **Memory Leak**, si le jeu a besoin d'une région de plus.
8. **Hell BIOS et ROGUE.**
9. **L'évasion et les fins**, puis export pour Windows et Linux.

À placer quand Moussa le voudra : les **vagues infinies** du mode DEBUG.
