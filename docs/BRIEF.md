# Brief : Thread Forest, moitié est, puis le colisée en vrais volumes

Étape 2 de `ROADMAP.md`. Demandé par Moussa le 31 décembre 2026 : « Tu peux faire la moitié, puis le colisée. » L'ouest est joué et accepté : il ne bouge plus (`tools/west.json` garde ses arbres et ses sentiers).

## 1. La moitié est
**Ce que le joueur doit vivre :** passer un pont qu'il avait vu fermé ; faire le tour complet d'INIT ; voir le colisée se dresser derrière la porte avant d'avoir de quoi l'ouvrir.

Une unité du plan de `tools/monde/foret.py` vaut 100 unités du jeu. Carte : 104 × 66.

| Lieu | Centre | Hauteur | Ce qu'on y trouve |
|---|---|---|---|
| Rive est du RIM | 61, 42 | 0 | Bout du pont central, patrouille |
| THE SHADE | 69, 46 | 0 | `shade_d`, une lampe, un point d'arrêt ; escalier vers le bas |
| THE SAG | 87, 46 | −110 | `zombie_9`, une patrouille, un point d'arrêt |
| Cul-de-sac est | 96,5, 51 | −110 | Le dossier jumeau de celui de l'ouest |
| La serrure | 61, 57 | −110 | `lock_4` bouche un passage : l'arrêter donne la trace `lunch.chat` |
| Seuil de SCHEDULER | 65, 29 | 0 | Pont depuis le sud, escalier depuis le nord, un point d'arrêt |
| SCHEDULER | 72, 24 (coin) | 0 | Puzzle inchangé, l'autre moitié de l'adresse (`host`) |
| THE HOLLOW | 71, 13 | +110 | Bout du pont nord, un point d'arrêt |
| La porte | 82, 13 | +110 | Et derrière elle, le colisée vu du dehors |

- La porte demande de nouveau **les deux moitiés** de l'adresse.
- [P] Un chemin en bas relie la serrure au SAG : il tient lieu de second accès tant que les corniches du plan n'existent pas.

## 2. Le colisée du Gatekeeper en vrais volumes
**Ce que le joueur doit vivre :** entrer dans la fosse, lever les yeux sur les gradins. Le même lieu que celui vu de la forêt.
- Même technique que la forêt : volumes, gros points, fenêtres nettes.
- Le combat validé ne change pas d'un chiffre : mêmes murs, mêmes blocs, mêmes attaques, même lisibilité.

## Ce qu'on ne touche pas
Les puzzles, la règle de l'ombre, l'ouest, le style validé, le combat du Gatekeeper, la sauvegarde.

## Pas dans ce chantier
La cime et ses câbles, les corniches, les raccourcis à ouvrir.

## Réussi si
Moussa trouve SCHEDULER sans demander où il est, reconnaît le colisée avant d'y entrer, et retrouve dans l'arène le combat qu'il a validé.
