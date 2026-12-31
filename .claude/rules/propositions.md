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
- Planche de Thread Forest sans matériel : `python tools/monde/foret_logiciel.py` redessine `docs/propositions/foret.png` (numpy et Pillow, à installer).
- Essai des vrais volumes et des hauteurs de sol, un écran de forêt : `Essayer les hauteurs.bat`, ou `tools/volumes/essai.gd` suivi d'un dossier absolu pour les photos, la planche et les mesures (commande en tête du fichier). Hors du jeu : `regles.gd` étend `World`, une marche y fait de l'ombre comme une fenêtre fixe ; même calcul dans `sol.gdshader` (`stair`), changer l'un oblige à changer l'autre. À retirer si Moussa refuse.

## Fichiers
- `depths/`, `depths.tscn` : une visionneuse des huit lieux proposés (`Voir les profondeurs.bat`), à part du jeu, sans aucune règle. `boot.gd` et `boot.gdshader`, touche 6 : le fond de la machine, qui remplace Hell BIOS. Un lieu par fichier, sur `place.gd` ; de vrais volumes, rendus en 536 × 302. À retirer si Moussa refuse la proposition.
