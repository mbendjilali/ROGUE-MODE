---
paths:
  - "game/depths/**"
  - "game/depths.tscn"
  - "tools/monde/**"
  - "tools/volumes/**"
  - "docs/monde/**"
---
# Plans et essais hors du jeu

## Commandes
- Plans du monde (`docs/MONDE.md`) : `python tools/monde/coupe.py`, `foret.py` ou `plans.py` redessine l'image dans `docs/monde/` et mesure les chemins. Demande numpy et Pillow.
- Essai des vrais volumes et des hauteurs de sol, une clairière inventée : `Essayer les hauteurs.bat`, ou `tools/volumes/essai.gd` suivi d'un dossier absolu pour les photos et les mesures (commande en tête du fichier), 8 s. `hauteurs.png` devient `docs/propositions/foret.png`.

## Fichiers
- `depths/`, `depths.tscn` : une visionneuse des huit lieux proposés (`Voir les profondeurs.bat`), à part du jeu, sans aucune règle. `boot.gd` et `boot.gdshader`, touche 6 : le fond de la machine, qui remplace Hell BIOS. Un lieu par fichier, sur `place.gd` ; de vrais volumes, rendus en 536 × 302. À retirer si Moussa refuse la proposition.
- Le fond : `live` fige tout une ligne sur deux (`HOLD`) ; `mood.rogue.evil` et `near` disent à la visionneuse de rougir l'œil et d'approcher l'image. Le bord du noir est calculé dans `_run` et dans le shader (`unread`) : changer l'un oblige à changer l'autre.
- `tools/volumes/` : `carte.gd`, la clairière (arbres, sentier, lampes) ; `regles.gd`, qui étend `World` : falaises, escaliers, une marche fait de l'ombre et arrête la lumière ; `sous_bois.gd`, le sol peint ; `decor.gd`, les volumes ; `sol.gdshader`, le même calcul d'ombre que `regles.gd`, à changer ensemble (l'essai compte les cases en désaccord).

## Pièges déjà rencontrés
- Une hauteur se lit à une falaise vue de face, haut de l'écran vers le haut. Vue de dessus, une marche n'est qu'un trait.
- Un feuillage posé au sol fait une boule : lever la couronne et montrer le tronc.
