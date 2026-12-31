# Feuille de route

Une étape à la fois. Moussa joue et valide avant la suivante.

**Refonte du 29 décembre 2026, acceptée par Moussa.** Le nouveau jeu est décrit dans `docs/DESIGN.md`. **Combos et coup chargé livrés, corrigés après le neuvième essai. En cours : la direction du monde, en images, `docs/BRIEF.md`, d'après la réunion, `docs/REUNION.md`. Ensuite : le premier quart d'heure, puis une démo pour ses amies [D].** Notes d'essai et ce qu'on en fait : `docs/ESSAIS.md`.

## Fait
- **Le prototype** : passage à Godot 4, combat, nuit, interface, forêt. Il en reste les règles de l'ombre, le combat entier, le moniteur et les musiques. Ses niveaux ont été retirés le 30 décembre 2026 (repère git `anciens-niveaux`).
- **Étape 1, la grande carte.** Thread Forest, 3 × 3 écrans d'un seul tenant. Quatre essais de Moussa le 30 décembre. Validés : les deux façons de se déplacer, l'alternance entre exploration et combat, la difficulté des puzzles, les arbres qui parlent, les fusibles, les dossiers reliés, les Sentinelles et la fréquence des combats, le Gatekeeper (dessin et combat), les documents, la musique et les bruits, MODE 4 en Wisp.
  - *Quatrième avis, corrections livrées :* Wisp en plus gros pixels et sans crête au calme ; Gatekeeper un peu plus facile ; après l'avoir combattu, la première Sentinelle en patrouille devenait invisible, seul son faisceau restait : réparé.

## À faire
1. *Fait, voir ci-dessus.*
2. **L'orbe bleue** et ses états. Première version jouée : le changement ne se voyait pas. Refait avec l'étape 3, à juger.
3. **Le début**, environ huit minutes [D]. *Cinquième avis (30 décembre) :* durée, début et musiques validés ; à refaire : les raisons de ROGUE, le choix de suivre MODE 4, le passage à la forêt, l'éveil, le fond d'écran. Deuxième version jouée deux fois. *Sixième avis (30 décembre) :* il lui manque un démarrage, un choc, une vraie fuite et un atterrissage. Ordre, dans `docs/ESSAIS.md` : l'arène du Gatekeeper (livrée), la forêt vivante (livrée), les combos (livrés), puis le premier quart d'heure, dont la chute apprend les gestes un à un.
4. **Dialogues et artefacts.** Parler avec MODE 4, choisir, se souvenir des paroles et des actes (le rangement des lettres du début est déjà retenu) ; lire les traces des développeurs et des anciens MODE.
5. **Thread Forest complète :** ses indices reliés à l'histoire et son objet (sa mécanique, arrêter un programme, est déjà en place). Le jeu se joue alors du lancement à la fin de la première région.
6. **Data Mine**, un nouveau sbire, la révélation et le malware.
7. **Memory Leak**, si le jeu a besoin d'une région de plus.
8. **Hell BIOS et ROGUE.**
9. **L'évasion et les fins**, puis export pour Windows et Linux.

**Avant l'étape 6** [P] : faire jouer l'intro et Thread Forest à deux ou trois personnes qui ne connaissent pas le jeu, sans rien leur expliquer. Moussa connaît déjà l'histoire, Claude aussi : ni l'un ni l'autre ne peut plus la découvrir. C'est ce qu'un studio appelle une « tranche verticale » : un petit morceau fini, à la qualité finale, avant de construire le reste.

**La carte du monde** [P] : `docs/MONDE.md` propose la forme de tout le monde, un foyer, Metrocity, et une forêt de 15 écrans. Rien n'est commencé, cinq décisions attendent Moussa. Si elle est acceptée, elle change les étapes 5 à 8.

À placer quand Moussa le voudra : les **vagues infinies** du mode DEBUG, et les **add-ons** à équiper.
