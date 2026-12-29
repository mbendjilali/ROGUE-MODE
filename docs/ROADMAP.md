# Feuille de route

Une étape à la fois. Moussa joue et valide avant la suivante.

**En pause depuis le 29 décembre 2026, après l'étape 5 :** Moussa revoit le design du jeu, donc cette feuille de route. Ne pas commencer l'étape 6 sans son accord.

0. **Passage à Godot 4.** Fait et validé le 29 décembre 2026 : les 4 niveaux refaits à l'identique, version web retirée (elle reste dans l'historique git, commit `64dc7ea`).
1. **Prototype de combat contre la Sentinelle.** *Validé par Moussa le 29 décembre 2026 (touche « Fight », devenue DEBUG) : musique et difficulté réussies.* Une arène, une lampe ennemie, l'épée, le bouclier-fenêtre, l'esquive. Premier retour : les mécaniques plaisent ; demandé et fait : même charte que les puzzles, faisceau plus large, soin plus faible, Sentinelles plus fortes et plus nombreuses. Deuxième retour : légèrement trop difficile ; demandé et fait : fenêtres verrouillées, vie des fenêtres +50 %, bouclier brisable, super-sbire, super-combo, lumière rouge, musique inquiétante. Question à trancher : est-ce amusant pendant cinq minutes ? Sinon, on change le combat avant d'aller plus loin.
2. **La nuit.** *Faite le 29 décembre 2026.* Règle, interrupteur, variation musicale, solveur, niveaux 5 à 8. Retour de Moussa : musique réussie ; niveaux trop simples ; un bug permettait de passer une fenêtre à travers une autre. Fait : bug corrigé, niveau 7 refait, solveur qui tient compte du trajet des fenêtres.
3. **Interface.** *Livrée le 29 décembre 2026, en attente du verdict.* Touches WORLD et DEBUG, batterie dans l'écran, menus, carte, plein écran. Bande originale exportée.
4. **La forêt**, premier monde à explorer : 6 écrans reliés, un secret, sa musique. *Validée le 29 décembre 2026 (« très sympathique »).* Retour : pièce secrète jamais trouvée ; fait : la faille cachée grésille et le journal la situe. Revenir sur ses pas par les failles : plus tard, décision de Moussa. Demandé et fait côté combat : l'épée pointe vers la souris, espace devient une ruée, espace et clic une super-attaque.
5. **Le combat entre dans le monde.** Des sbires gardent un passage de la forêt, un objet à gagner rouvre un chemin. *Validée le 29 décembre 2026.* Le grand arbre est gardé, la clé « root » ouvre une faille de la clairière, septième lieu. Retour : le passage du puzzle au combat plaît, les nouveaux sons aussi ; la ruée est « très sympa » mais très puissante, garder son temps de recharge. Bug corrigé : ce combat se jouait sans musique.
6. **Dossiers reliés et vidéo**, avec 6 niveaux.
7. **Acte 1 complet**, jouable du début à la fin, avec la palette et l'arrangement de chaque moment.
8. **Vagues infinies** dans le mode DEBUG : sbires de plus en plus puissants, boosts pour MIA. À placer quand Moussa le voudra.
9. Actes 2, 3 et 4, puis export Godot pour Windows et Linux.
