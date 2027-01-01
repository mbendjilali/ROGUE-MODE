# Le monde de ROGUE/MODE

> Document d'avant la réunion du 31 décembre 2026. Depuis : Metrocity s'appelle UPTIME, Legacy est retirée, The Port n'est plus que la dernière image, Hell BIOS est jeté. En cas de désaccord, `ROADMAP.md` et `DESIGN.md` l'emportent.

Proposition [P], à juger en regardant. Rien n'est encore dans le jeu : les cartes actuelles n'ont pas bougé.

**Dépassé en partie par `docs/REUNION.md`, qui l'emporte.** [D] On descend sans jamais remonter : la rampe vers la forêt et le Bus vers les stations déjà visitées, plus bas, sont abandonnés. LOST+FOUND devient une halte entre deux étages [P].

**Pour te promener dans les lieux :** double-clic sur `Voir les profondeurs.bat`. Touches 1 à 8 pour changer de lieu, la souris ou ZQSD pour regarder autour, H pour cacher les textes, Échap pour sortir.

---

## 1. La machine, du bureau au BIOS

![La machine en coupe](monde/coupe.png)

On s'évade en descendant. Chaque profondeur est une vraie pièce de l'ordinateur, et **on voit toujours la suivante par les trous de celle où l'on est**.

| | Lieu | Pièce | Lumière, ombre | Le geste qui la rend différente | Qui y vit | Dans l'histoire | Par ses trous, on voit |
|---|---|---|---|---|---|---|---|
| 0 | **Desktop** | l'écran | chaude, sans danger | Déplacer une fenêtre | l'utilisateur | Elle s'éveille et tombe | la forêt |
| 1 | **Thread Forest** | le processeur | ambre sur bleu nuit | Arrêter un programme : son ombre s'en va avec lui | les porteurs, les arbres qui parlent | On cherche les deux moitiés de l'adresse | les lumières de la ville |
| 2 | **Metrocity** | la carte mère | ambre et néons sur violet | Le Bus passe au-dessus : elle marche **dans son ombre**, et tu règles les aiguillages | les bricoleurs, les employés, la publicité | Elle voit son visage sur une affiche : « in every home » | la ligne noyée, un ascenseur « Drive C: » |
| 3 | **Data Mine** | le disque dur | blanche, qui tourne comme un phare | Pousser des wagons sur leurs rails : leurs ombres alignées font un chemin | les mineurs | Elle comprend qu'elle est un produit parmi des milliers | une lueur rouge au fond du puits |
| 4 | **Hell BIOS** | la puce du démarrage | rouge, partout | « Read only » : **tu ne peux plus rien déplacer**. Il reste l'ombre des pales du ventilateur, et les endroits que ROGUE ne regarde pas | les démons (le vrai nom de ces programmes sous Unix), ROGUE | Le repaire, le firewall | l'aube, derrière le mur de feu |
| 5 | **The Port** | le modem | rose et or | Elle entre dans la lumière, et rien ne brûle | des bateaux en papier : des lettres | Le départ | la mer |

**Deux détours**, qu'on peut finir le jeu sans voir :

| Lieu | Pièce | Lumière, ombre | Le geste | Qui y vit | Dans l'histoire | Où |
|---|---|---|---|---|---|---|
| **Memory Leak** (aquatique) | la mémoire vive, inondée | pâle, sur bleu profond | Monter l'eau : on passe par-dessus tout, mais il n'y a plus d'ombre. La baisser : les murs et leurs ombres reviennent | des poissons-flèches, les restes de MODE 1, 2 et 3 | « It has my eyes. » | De la ville à la mine, par une ligne noyée |
| **Legacy** (far west), **retirée** | les vieux ports d'extension | soleil orange, ombres violettes | Tourner le soleil avec l'horloge de la rue. À midi, plus d'ombre nulle part | les « drivers », qui sont ici des conducteurs de diligence | Des avis de recherche : MODE 4 | Au bout d'une vieille ligne du Bus |

**Tes thèmes ont tous trouvé leur pièce.** La question que je me suis posée pour chacun : est-ce que ça existe dans un ordinateur de 1997, et est-ce que ça change la façon de jouer avec l'ombre ?

- **La ville sous les crevasses de la forêt, c'est Metrocity.** On la regarde pendant toute la première région, puis on y descend. Une seule ville : plus fort, et moins de travail.
- **ROGUE grandit en descendant.** Un œil dans la forêt, des yeux sur les affiches en ville, un phare dans la mine, un visage entier en enfer.
- **La ligne principale tient toute seule :** forêt, ville, mine, enfer. C'est déjà quatre grandes régions, le maximum qu'on s'est fixé. Memory Leak et Legacy viennent après, s'il reste de l'envie.

### Comment ça s'emboîte
- **Forêt vers ville :** par Socket 4 et son gardien. Une fois en bas, on ouvre un raccourci : la rampe autour du plus vieil arbre, qui remonte dans la forêt.
- **Ville vers mine :** l'ascenseur « Drive C: », fermé au début. Ou le détour par l'eau.
- **Legacy vers mine :** un vieux tunnel de chemin de fer.
- **Mine vers enfer :** le puits du centre. Enfer vers port : la brèche dans le firewall.
- **Le Bus** remonte vers toute station déjà visitée. **La corbeille** a une trappe partout, sauf en enfer : tout ce qu'on y jette tombe au même endroit.

### Un foyer ? Oui : LOST+FOUND, le fond de la corbeille

![Lost+Found](monde/lost_found.jpg)

Le joueur connaît la corbeille depuis la première minute. Il ne sait pas ce qu'il y a au fond. **ROGUE n'y regarde jamais : pour lui, c'est déjà effacé.**

**Ce que ça lui apporte**
- **Le lieu se remplit de ce qu'il a fait.** Les lettres qu'il a jetées au début, les programmes qu'il a arrêtés dans la forêt : ils sont là, autour du feu, et ils lui parlent. Le jeu retient déjà ces choix ; seule la lettre de Mum revient pour l'instant, au bureau.
- On y parle avec MODE 4 au calme, on équipe ses add-ons à l'établi, on relit les traces sur l'étagère.
- On y tombe par une trappe, on en repart par le Bus : c'est le raccourci entre les profondeurs.

**Et l'urgence ?** Un écran affiche « TRASH 71% ». Il monte. À chaque retour, quelqu'un manque. Juste avant l'enfer, ROGUE demande très poliment : « Permanently delete 1,204 items? ». **C'est un foyer qu'on perd**, et ce qui décide MODE 4 à aller le chercher.

**L'autre idée :** le dernier wagon du Bus de nuit. Un foyer qui voyage avec nous, plus léger à faire, mais que rien ne remplit et qu'on ne peut pas perdre.

---

## 2. Les plans

### Thread Forest

![Plan de Thread Forest](monde/foret_plan.png)

Fini le rectangle. La forêt pousse **autour d'un trou**, la Chute, et ses crevasses la coupent en quartiers.

- **Le repère : init, l'arbre numéro 1.** Le premier programme lancé, le seul qu'on ne peut pas arrêter. Ses racines ont crevé le sol, et pendent dans le ciel de Metrocity. On le voit de presque partout, on n'y va jamais tout droit.
- **Trois étages.** Le sol ; la cime, où l'on marche sur des câbles et d'où l'on aperçoit la porte trop tôt ; les corniches des soudeurs, dans les crevasses.
- **Les règles ne changent pas.** Un étage est une carte plate, comme aujourd'hui. On passe de l'un à l'autre par une échelle.
- **Tes puzzles sont intacts**, posés ailleurs. Le premier est l'arrivée. Les deux grands sont chacun d'un côté du trou, dans l'ordre qu'on veut.
- **Chaque cul-de-sac a quelque chose au fond**, et les dossiers jumeaux en font des raccourcis.

*Vérifié par calcul, sur le dessin :* on peut aller partout, même avant d'avoir ouvert un seul raccourci. Une fois les raccourcis ouverts, il y a toujours deux chemins entre deux lieux, sauf à l'arrivée, à l'entrée du puzzle Scheduler, au balcon, aux racines et à la porte. De l'arrivée à la porte, avec les deux puzzles : dix écrans de marche.

**Le prix :** 15 écrans à remplir, contre 9 aujourd'hui. Je propose de construire d'abord la moitié ouest et la Chute, de te la faire jouer, puis le reste.

### Les autres

![Les autres plans](monde/plans.png)

Chacun a **une forme qu'on reconnaît d'un coup d'œil** : la forêt est une fleur, la ville deux rives et deux ponts, la mine une cible, l'enfer un éventail devant un œil. Même calcul : on va partout, et il y a deux chemins entre deux lieux, sauf vers l'arrivée ou la sortie.

---

## 3. Les écrans

![Les huit lieux](monde/planche.jpg)

Fabriqués avec le moteur du jeu, animés, avec un vrai relief : la caméra bouge, les façades tournent, le fond glisse moins vite. MODE 4 y est à l'abri d'une ombre, sauf au foyer et au port, où elle n'en a pas besoin.

Ce sont des **décors à regarder**. On n'y joue pas encore, et ce relief n'est pas fait comme celui de la forêt (touche P) : ici, de vrais volumes, qui permettent des ponts et des façades. Si tu l'aimes, c'est lui qu'il faut garder pour les nouvelles cartes, après l'avoir essayé avec les règles de l'ombre sur un seul écran.

---

## 4. Ce que j'ai laissé de côté

- **Une ville fantôme, une neige, un désert de plus.** Joli, mais sans pièce d'ordinateur derrière, ni nouveau geste.
- **Le Bus comme lieu à part.** Il relie les autres. S'il devient un lieu, ce sera le foyer.
- **De l'eau et des wagons partout.** Un seul geste par profondeur, sinon on n'en apprend aucun.
- **Des étages en vraie 3D.** On ne se déplace que sur du plat : tomber, sauter ou viser en hauteur casserait les règles de l'ombre.

**Franchement : les huit lieux ensemble, c'est environ 45 écrans, cinq fois la forêt d'aujourd'hui.** Trop pour les commencer tous. Dans l'ordre : la forêt, la ville, la mine, l'enfer. Le foyer est petit, et peut arriver avec la ville.

---

## 5. À toi de décider

1. **Le foyer est-il au fond de la corbeille ?** Je recommande oui, et qu'on le perde avant l'enfer. Sinon, le dernier wagon du Bus.
2. **La ville sous la forêt est-elle Metrocity, deuxième grande région ?** Je recommande oui. Elle passe avant la mine, et l'histoire gagne une étape : l'affiche.
3. **Legacy et Memory Leak sont-ils des détours, faits en dernier ?** Je recommande oui. Si tu n'en gardes qu'un : Memory Leak, à cause des anciens MODE.
4. **En enfer, le joueur peut-il ne plus rien déplacer ?** Je recommande d'essayer : c'est le moment où MODE 4 n'a plus besoin de nous. C'est aussi le plus risqué, donc à tester sur un seul écran d'abord.
5. **La forêt passe-t-elle à 15 écrans ?** Je recommande oui, en deux fois : la moitié ouest et la Chute, tu joues, puis on continue.
