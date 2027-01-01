---
paths:
  - "game/depths/**"
  - "game/depths.tscn"
  - "tools/monde/**"
  - "tools/paroxysme/**"
  - "tools/traversee/**"
  - "docs/monde/**"
---
# Plans et essais hors du jeu

## Commandes
- Plans du monde (`docs/MONDE.md`) : `python tools/monde/coupe.py`, `foret.py` ou `plans.py` redessine l'image dans `docs/monde/` et mesure les chemins. Demande numpy et Pillow.

## Fichiers
- `depths/`, `depths.tscn` : une visionneuse des huit lieux proposés (`Voir les profondeurs.bat`), à part du jeu, sans aucune règle. `boot.gd`, touche 6 : le fond de la machine, QUARANTINE, qui remplace Hell BIOS. Un lieu par fichier, sur `place.gd` ; de vrais volumes, rendus en 536 × 302. À retirer si Moussa refuse la proposition.
- QUARANTINE (`boot.gd`) : `_block` le mur, `version()` le numéro de chaque cellule, `_mode` et `_lame` les prisonniers (images de 24 × 28 points), `_cage` les quatre cages, `_tower_` le mirador, `_handler` et `_crawl` les gardiens. `mood.mono` : le noir et blanc, moitié dans `screen.gdshader` (avant MODE 4, qui reste bleue), moitié dans `post.gdshader`. Poser tout ce qui est fixe avant `_tower_()` : après le premier `done()`, une boîte part avec l'objet mobile suivant. `aura` large autour du mirador le brûle.
- L'essai des hauteurs (`tools/volumes/`), remplacé par `game/forest.gd`, est au commit `6fdfe16`.
- `tools/paroxysme/` : la planche de ROGUE paroxysmique, 3 s (commande en tête de `planche.gd`). `rogue.gdshader` le sculpte en 536 × 302 (clarté, matière, distance), `points.gdshader` le peint au style du jeu. Réservé à l'affrontement final [D] : rien n'en est repris ailleurs, et on n'y touche plus une fois accepté.
- `tools/traversee/` : les cinq tableaux de la traversée (`docs/propositions/traversee-*.png`, `docs/STORYBOARD.md`). `vues.gd` met la vraie forêt et les vrais lieux de `depths/` dans une seule scène et la photographie (`VIEWS`), puis `tableaux.gd` y peint MODE 4, les textes et le verre. Garder une référence à chaque lieu de `depths/` : libéré trop tôt, son sol ne se peint pas. Images fixes, hors du jeu ; commandes en tête de fichier.

## Pièges déjà rencontrés
- Shader : un `uniform` ne peut pas porter le nom d'un paramètre d'un `.gdshaderinc` inclus (« Redefinition »).
- Une hauteur se lit à une falaise vue de face, haut de l'écran vers le haut. Vue de dessus, une marche n'est qu'un trait.
- Un feuillage posé au sol fait une boule : lever la couronne et montrer le tronc.
- `forest.gd` : `_done()` doit vider ses tableaux, sinon chaque objet mobile emporte tout le décor d'avant.
