# Brief : Thread Forest sur le plan du level designer, moitié ouest

Étape 2 de `ROADMAP.md`. Décidé par Moussa le 31 décembre 2026 : **la carte suit le plan du L.D.** (`docs/monde/foret_plan.png`), par moitiés [D]. D'abord l'ouest et la Chute, qu'il joue ; le reste ensuite. Une première carte, l'ancien rectangle avec des falaises, s'en était écartée sans le dire : elle est abandonnée.

## Ce que le joueur doit vivre
- Sortir de BOOT dans une vraie forêt, puis, à THE RIM, voir le sol s'ouvrir : la Chute, INIT dressé au milieu, les lumières d'UPTIME tout en bas.
- Se repérer à INIT. Reconnaître chaque quartier. Choisir entre plusieurs chemins.
- Lire une hauteur d'un coup d'œil : on monte et on descend par des escaliers.

## Ce qui est dans cette moitié
Une unité du plan de `tools/monde/foret.py` vaut 100 unités du jeu. Carte : 62 × 66.

| Lieu | Centre | Hauteur | Ce qu'on y trouve |
|---|---|---|---|
| BOOT | 4, 38 (coin) | 0 | L'arrivée, puzzle inchangé |
| Clairière | 27, 43 | 0 | Premier point d'arrêt, premier programme |
| Ouest | 24, 32 | 0 | Une lampe, une patrouille ; pont vers le nord |
| THE RIM | 40, 37 et 45, 45 | 0 | Premier regard dans le trou, point d'arrêt |
| Le bas | 35, 54 | −110 | Deux escaliers y descendent ; lampe, programme |
| Seuil de RECALL | 25,5, 18 | 0 | Point d'arrêt |
| RECALL | 18, 6 (coin) | 0 | Puzzle inchangé, l'adresse (`tail`) |
| Nord | 47, 13 | +110 | Un escalier y monte ; patrouille, programme |
| Rebord nord | 49, 23,5 | 0 | Un escalier y descend ; INIT vu de l'autre côté |
| Trois culs-de-sac | 13,5, 30 ; 31, 61,4 ; 55,5, 6 | | Une trace au fond de chacun |

- Les dossiers des culs-de-sac sud et nord sont jumeaux : c'est le deuxième chemin entre le bas et le nord. Celui de l'ouest attend l'est.
- Trois ponts partent vers l'est : on les voit, ils ne sont pas encore ouverts, et le jeu le dit.
- **Provisoire :** la porte du Gatekeeper est au bout du pont nord, et la moitié d'adresse de RECALL suffit à l'ouvrir. Sans cela, la forêt n'aurait pas de fin avant la moitié est.
- Les petits programmes sont partis : leurs files iront à UPTIME [D].
- Les puzzles restent à la hauteur 0 : règles et visée inchangées.

- [P] Les points d'arrêt sont des abris : ni l'œil ni les patrouilles n'y voient. Celui de THE RIM est au bord même du trou, INIT en face.
- [P] La carte (TAB) montre le trou, les étages, les escaliers, les ponts, et INIT dès le début.
- [P] Les Sentinelles abandonnent après 1,5 s sans la voir (2,3 avant) : dans des couloirs, on a moins de directions où fuir.

## Ce qu'on ne touche pas
Les puzzles, la règle de l'ombre, le style validé de `propositions/foret.png`, la sauvegarde.

## Pas dans cette moitié
Scheduler, la seconde moitié de l'adresse, la vraie place de la porte ; la cime et ses câbles, les corniches, les raccourcis à ouvrir.

## Réussi si
Moussa, sans explication, dit où est INIT, prend deux chemins différents pour aller au même endroit, et n'hésite jamais entre un trou, une falaise et un mur.
