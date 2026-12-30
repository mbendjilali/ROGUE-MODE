# Feuille de route

Une étape à la fois. Moussa joue et valide avant la suivante.

**Refonte du 29 décembre 2026, acceptée par Moussa.** Le nouveau jeu est décrit dans `docs/DESIGN.md`. **Étape en cours : 1, jouée trois fois, corrigée trois fois, en attente d'un dernier contrôle.**

## Fait : le prototype
Passage à Godot 4, combat, nuit, interface, forêt, combat dans le monde : jouables. Validés par Moussa : le combat (musique et difficulté), la forêt, le passage du puzzle au combat, la ruée. L'interface (carte, menus, plein écran) n'a pas reçu d'avis.

Ce qui en reste dans le nouveau jeu : les règles de l'ombre et de la nuit, le combat entier, le solveur, le moniteur, les musiques. Ce qui change : la carte par écrans, les niveaux du bureau, le décor de la forêt, le personnage et son histoire. Les anciens niveaux restent jouables : menu Places, « Earlier levels ».

## À faire
1. **Prototype de la grande carte.** *Corrigé après le troisième avis, à contrôler.* Thread Forest en forêt matérielle, 3 × 3 écrans d'un seul tenant, caméra qui suit.
   - La carte est sombre, la lumière y forme des îlots.
   - L'œil de ROGUE patrouille, ambré. S'il voit MODE 4, il devient rouge et le combat commence sur place ; on en sort en gagnant ou en se cachant 3 secondes.
   - Un puzzle d'apprentissage, puis deux vrais (4 coups chacun), qui donnent les deux moitiés de l'adresse. La sortie est gardée.
   - *Premier avis de Moussa (30 décembre) :* beaucoup aimé. Validés : les deux façons de se déplacer, gardées toutes les deux ; l'alternance entre exploration et combat ; la difficulté des deux puzzles ; les nouveaux sons. À corriger : pas assez de choses à explorer ; l'œil n'est jamais un danger ; le combat de la sortie commence hors de l'écran.
   - *Corrections livrées :* regard de l'œil plus large, quatre Sentinelles qui patrouillent, ROGUE attiré par le bruit ; six programmes à arrêter, cinq traces à lire, dossiers reliés, une cache, un fusible ; à la sortie, tout arrive à l'écran avant que le combat commence.
   - *Deuxième avis (30 décembre) :* validés : les arbres qui parlent et leur humour absurde, les fusibles, les dossiers reliés, les fenêtres, les Sentinelles plus dangereuses et les combats plus fréquents. À corriger : les traces ne se relisent pas ; le combat de la sortie ressemble aux autres ; les fenêtres d'histoire sont incompréhensibles ; les objectifs sont durs à trouver sur la carte (TAB).
   - *Corrections livrées :* pages cliquables dans la barre du haut ; un mini-boss à la sortie, le Gatekeeper (l'œil, lui, ne se bat qu'à la toute fin) ; textes réécrits ; buts numérotés et liste « To do » sur la carte ; MODE 4 bleue, comme sur le dessin, et plus forte à chaque programme arrêté.
   - *Troisième avis (30 décembre) :* validés : la difficulté du Gatekeeper, la musique, les bruits, le bouclier, MODE 4 en bleu. À corriger : le Gatekeeper n'est qu'un gros sbire ; la couronne de MODE 4, son curseur dentelé et sa traînée blanche ; les documents en disent maintenant trop.
   - *Corrections livrées :* le Gatekeeper est une puce-crabe ; quatre dessins de MODE 4 à départager (touche C) ; curseur d'origine ; documents redosés.
   - *À décider par Moussa :* quel dessin de MODE 4 garder. Si le contrôle passe, on enchaîne sur les étapes 2 et 3.
2. **L'orbe bleue** et ses états, de l'orbe lisse à la boule en flammes, avec les mêmes yeux ; les nouveaux noms partout. À faire avec l'étape 3 : l'orbe n'a de sens que dans le début du jeu.
3. **Le début**, en moins de cinq minutes : trier ses e-mails avec MODE 4, le premier message, le petit puzzle pour recevoir le second, ROGUE qui bloque tout avant qu'on lise l'URL.
4. **Dialogues et artefacts.** Parler avec MODE 4, choisir, se souvenir des paroles et des actes ; lire les traces des développeurs et des anciens MODE.
5. **Thread Forest complète :** ses indices reliés à l'histoire et son objet (sa mécanique, arrêter un programme, est déjà en place). Le jeu se joue alors du lancement à la fin de la première région.
6. **Data Mine**, un nouveau sbire, la révélation et le malware.
7. **Memory Leak**, si le jeu a besoin d'une région de plus.
8. **Hell BIOS et ROGUE.**
9. **L'évasion et les fins**, puis export pour Windows et Linux.

À placer quand Moussa le voudra : les **vagues infinies** du mode DEBUG, et les **add-ons** à équiper.
