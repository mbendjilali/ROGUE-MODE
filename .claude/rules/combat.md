---
paths:
  - "game/fight.gd"
  - "game/arena.gd"
  - "game/keeper.gd"
  - "game/strikes.gd"
  - "game/socket*"
  - "tools/arena.gd"
  - "tools/hunt.gd"
---
# Combat, Sentinelles, colisée

## Commandes
- Colisée joué tout seul, de la porte de la forêt à la fin : même commande avec `tools/arena.gd`, 40 s. Difficulté du Gatekeeper, 24 combats sans image : `godot --headless --path game -s "$PWD/tools/arena.gd" -- robot <recule|tourne|martele|moyen|habile> [graine] [grim, de 0 à 1]` (habile, le 1er janvier 2027 : 22 à 0, 19 à .5, 12 à 16 à 1), 20 s ; en lancer plusieurs avec d'autres graines, 24 combats ne suffisent pas à trancher. À refaire dès qu'un réglage du combat change.

## Fichiers
- `socket.gd` (étend `world.gd`), `socket.json` : le colisée, un seul écran, une fosse rectangulaire (`PIT`), d'après un dessin de Moussa, décrit dans `docs/DESIGN.md` [D]. Le combat commence dès l'entrée ; gagné, elle y marche jusqu'à la sortie ; tombée, `main._thrown_out` la remet devant la porte. Il partage traces et process avec la forêt d'où elle vient (`trip()`), n'est jamais sauvegardé, et renaît à chaque entrée. `socket_view.gd` : où en est le spectacle (`eyes`, `cheer`, `shut`, `way_out`, `left`, `hot`) ; `bowl.gd` et `bowl.gdshader` : le mur, les gradins, les passages et les blocs en volume, rendus en une image, refaite seulement quand un bloc prend un choc. Son œil est au sud de la piste : à la hauteur 0, un point de la règle est au même endroit à l'écran, et aucun mur ne couvre le sol ; `seen(p, z)` place le reste. `socket_board.gd` : le sol, puis l'image de `bowl.gd`, la loge et le public, en petites images de 534 × 300 (`Pit`, `PitIs`), le public douze fois par seconde.
- Premier combat : `World.meet()` puis `Fight.meet()`, une seule Sentinelle (`lone`), sans l'œil. `lesson` propose de parer, puis de frapper (`Texts.FIRST_BLOWS`), sans rien imposer.
- `fight.gd` : règles du combat, sans affichage. Tous les réglages de sensation sont en tête de fichier. `start()` : l'arène de DEBUG ; `hunt()` : la poursuite sur la grande carte ; `duel()` : le mini-boss du colisée (`BOSS_*`, `MAX_*`, `AIR*`, `STAB_*`, `_command`, `_choose`). Combos : `_land(geste, numéro)` note chaque geste qui touche dans `line`, et dit ce qu'il rapporte (`GAINS`) ; `_mark` retient l'ennemi traversé ou paré, que le prochain clic frappe (`STAB_BACK`, `COUNTER`) ; `_wind_up` et `_in_heavy` : le coup chargé (`wind` monte aussi pendant la ruée, le bouclier l'annule) ; `lesson` : le geste que ce combat propose d'essayer (`main._teach`, `Texts.LESSONS`, retenu dans `moves` de la sauvegarde), écrit en bas par `arena._try_it`. Une Sentinelle dont la cible est derrière une fenêtre en fait le tour (`_post`, `_change_place`) ; sous une fenêtre, elle la pousse une fois (`SHOVE`, `_pusher`, `_edge`), puis s'y glisse (`under`, `CRAWL`). Elle ne charge jamais dedans. `arena.gd` envoie son état aux shaders et ne dessine que l'épée, les éclats et la batterie de MODE 4.
- `keeper.gd` : le mini-boss à l'écran (pattes, volets, regard, carcasse), sans effet sur le combat ; dessiné par `shaders/gatekeeper.gdshaderinc`.
- `strikes.gd` : les images des coups, la rafale et ceux de MODE 4 (`ROWS`), et son épée en 32 directions et trois tailles (`BLADES`, `blade`), peintes une seule fois (`sheet()`, dans un fil à part au démarrage : `warm()`), posées par `arena._salvo` et `arena._ravage`. `OFF` et `FAR` : où tombe chaque coup, lus aussi par `keeper.gd`.

## Moteur
- **Ombre en combat :** même forme, donnée par six demi-plans (`Fight.shadow_of`) que la règle et le shader lisent tous les deux. Le test `fight` la compare à `box_shade`.
- **Mini-boss :** `Fight.frame_of` donne le cadre d'une attaque ; la règle (`_crush`) et le dessin (`arena._frame_of`) le lisent tous les deux. `grown` = taille affichée et taille de l'ombre ; `there()` = il est sur la carte. Le couloir de la rafale : `lane_of` et `in_lane`, lus par la règle (`_stab`) et par l'écran (`arena._lane`). `frozen()` = « Not Responding », dégâts triples et œil fermé, seulement par `_freeze` : ruée au travers du coup (`_dare`, qui protège aussi du reste du coup), parade parfaite, bloc (`_snag`), cadenas brisé. `waking()` et `pins_out()` : son réveil dans le processeur, lus par `keeper.gd` (`_rise`) et par le shader (`keep_up`). L'œil ne se bat pas [D].
- **Colisée :** `Fight.sealed` = l'arène est fermée (`_keep`), il n'y a pas de fenêtre, et l'œil glisse dans sa loge au lieu de tourner ; `bored()` l'énerve quand elle ne fait que fuir. `Fight.Block` : un bloc triangulaire, `hp` 2 puis fendu puis brisé. `blocks` est le même tableau dans le combat et dans `Socket`. Tout ce qu'un bloc couvre à l'écran est peint en vert plein dans `PitIs`, pour que le shader ne le couvre pas de sa propre ombre.
- **Gatekeeper vaincu :** `beaten`, dans la forêt et dans la sauvegarde dès la victoire. Elle revient alors dans une arène sans combat (`socket_view.after`, `keeper.lie`). Seul `begin()` l'efface.
- **Poursuites :** `HUNTS`, huit crans. Le dernier nombre est le rythme (`pace()`) : il raccourcit annonces et repos, accélère les ennemis, renchérit les coups, et baisse la vie gagnée. Il ne touche **ni aux étourdissements ni au super-combo** [D] : les gestes du joueur gardent les mêmes effets partout. Pour le Gatekeeper, il va de 1 à `GRIMMEST` selon `World.grim()` (la montée, moins deux crans par entrée au colisée). Il vaut 1 dans l'arène DEBUG.
- **La montée :** `World.beat`, sauvé dans `memo()` : +1 par victoire, +2 ou +3 selon la vie qui reste (`INTACT`), -1 par chute ; `anger()` y ajoute les programmes arrêtés.
- Le passage se juge de la même façon avant de viser et pendant (`_open_way` avec `TOUCHES`), sinon une Sentinelle vise et renonce sans fin contre un obstacle.

## Pièges déjà rencontrés
- Une Sentinelle qui n'attaque plus un abri le rend sûr pour toujours, et le combat ne finit pas. À chaque changement de leurs chemins, relancer un robot qui se cache et un robot qui fuit, pas seulement ceux qui se battent.
- Plus de Sentinelles rendait le combat plus facile : chacune rend de la vie. D'où `pace()`.
- Un super-sbire fonçait sans fin dans une falaise vers un abri hors d'atteinte : `_walled` l'en empêche, et après `GIVE_UP` elles la perdent. Un mur peut être plus mince que le pas de mesure : compter la largeur du corps.
- Cachée au premier instant, elle « s'échappait » avant l'arrivée de la première Sentinelle : `_watch` attend qu'il y en ait une.
- Le coup chargé part quand on relâche le clic : un robot ou un test qui appelle `slash()` doit appeler `release()`, sinon MODE 4 charge sans fin et ne frappe plus. `main` relâche aussi quand un menu s'ouvre ou que la fenêtre perd le clavier.
- Tout ce qui se déclenche « juste après » un geste se déclenche tout seul chez qui martèle : l'épée baissait et relevait le bouclier, et chaque clic donnait une parade parfaite. Compter depuis l'appui du joueur, pas depuis l'état du personnage.
- `main.away` : la fenêtre du jeu n'est pas au premier plan, le combat est en pause. Un outil qui joue avec une vraie fenêtre doit le remettre à `false` à chaque image.
- Un coup plus fort rend le combat plus facile, même pour qui martèle : à chaque geste ajouté, relancer les robots, y compris ceux qui appuient sans regarder.
- Une attaque annoncée doit pouvoir s'esquiver en courant, sans la ruée : demi-cadre < `SPEED` × temps où il ne bouge plus.
- Les ennemis importants ont leur propre dessin, jamais une fenêtre plus grosse [D].
- Si le mini-boss se fige même après avoir touché, foncer sans réfléchir gagne presque toujours. S'il se fige dès qu'il rate, reculer d'un pas gagne toujours : 24 fois sur 24.
- Un projecteur qui suit MODE 4 brûle sans arrêt dès qu'elle se bat sur place. Il doit être lent (`GATE`), brûler peu (`RING_DRAIN`) et se fermer quand elle a bien joué.
- `main.play_world` remplace à chaque image les commandes du combat par la souris et le clavier : un robot qui joue dans le jeu complet doit avancer `fight.frame` lui-même, puis appeler `_process(0)`.
- `Fight.hunt()` : placer MODE 4 (`at`) avant de faire arriver les Sentinelles, sinon la première tombe dans un arbre.
- Des arrêts sur image à chaque coup s'additionnent et passent pour des saccades : ne figer que ce qui est touché.
- Un ennemi qui marche en ligne droite se coince derrière la première fenêtre et offre un abri gratuit : `_way_round`.
- En combat, une fenêtre posée sur la lampe éteint toute l'arène : la lampe doit la repousser.
- Dans la lumière rouge, une alerte rouge ou orange ne se voit pas : turquoise, puis jaune.
- Une Sentinelle n'arrive que là d'où l'on peut marcher jusqu'à MODE 4 (`_reached`, dans `_landing`). Sans cela, au bord du trou, plus de la moitié arrivaient dans le vide et le combat ne finissait pas.
- Fuir dépend de trois choses : les arbres-abris (`tools/map.py`), la forêt épaisse qui arrête leur regard (`World.thick`), et `LOSE`. Changer la carte oblige à relancer les quatre robots de `tools/hunt.gd`.
