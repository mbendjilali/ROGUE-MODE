---
paths:
  - "game/depths/**"
  - "game/depths.tscn"
  - "tools/monde/**"
  - "tools/volumes/**"
  - "tools/paroxysme/**"
  - "docs/monde/**"
---
# Plans et essais hors du jeu

## Commandes
- Plans du monde (`docs/MONDE.md`) : `python tools/monde/coupe.py`, `foret.py` ou `plans.py` redessine l'image dans `docs/monde/` et mesure les chemins. Demande numpy et Pillow.
- Essai des vrais volumes et des hauteurs de sol, une clairière inventée : `Essayer les hauteurs.bat`, ou `tools/volumes/essai.gd` suivi d'un dossier absolu pour les photos et les mesures (commande en tête du fichier), 8 s. `hauteurs.png` devient `docs/propositions/foret.png`.

## Fichiers
- `depths/`, `depths.tscn` : une visionneuse des huit lieux proposés (`Voir les profondeurs.bat`), à part du jeu, sans aucune règle. `boot.gd`, touche 6 : le fond de la machine, QUARANTINE, qui remplace Hell BIOS. Un lieu par fichier, sur `place.gd` ; de vrais volumes, rendus en 536 × 302. À retirer si Moussa refuse la proposition.
- QUARANTINE (`boot.gd`) : `_block` le mur, `version()` le numéro de chaque cellule, `_mode` et `_lame` les prisonniers (images de 24 × 28 points), `_cage` les quatre cages, `_tower_` le mirador, `_handler` et `_crawl` les gardiens. `mood.mono` : le noir et blanc, moitié dans `screen.gdshader` (avant MODE 4, qui reste bleue), moitié dans `post.gdshader`. Poser tout ce qui est fixe avant `_tower_()` : après le premier `done()`, une boîte part avec l'objet mobile suivant. `aura` large autour du mirador le brûle.
- `tools/volumes/` : `carte.gd`, la clairière (arbres, sentier, lampes, `DEAD` et `REAPERS` : threads morts et faucheurs) ; `regles.gd`, qui étend `World` : falaises, escaliers, une marche fait de l'ombre et arrête la lumière ; `sous_bois.gd`, le sol peint et l'alphabet 3 × 5 que le shader relit (`GLYPHS`, `LETTERS`, `letter()`) ; `decor.gd`, les volumes, dont ceux qui bougent (`work`) : feuillages en fenêtres (`_leaves`, `_sheet`), arbre qui se charge (`_launch`), fils et courrier (`_line`, `Carte.LINES`) ; `sol.gdshader`, le même calcul d'ombre que `regles.gd`, à changer ensemble (l'essai compte les cases en désaccord).
- `tools/paroxysme/` : la planche de ROGUE paroxysmique, 3 s (commande en tête de `planche.gd`). `rogue.gdshader` le sculpte en 536 × 302 (clarté, matière, distance), `points.gdshader` le peint au style du jeu. Réservé à l'affrontement final [D] : rien n'en est repris ailleurs, et on n'y touche plus une fois accepté.

## Pièges déjà rencontrés
- Une hauteur se lit à une falaise vue de face, haut de l'écran vers le haut. Vue de dessus, une marche n'est qu'un trait.
- Un feuillage posé au sol fait une boule : lever la couronne et montrer le tronc.
- `decor.gd` : `_done()` doit vider ses tableaux, sinon chaque objet mobile emporte tout le décor d'avant.
