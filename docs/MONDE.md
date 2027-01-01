# Les lieux sous la forêt

Ce que Moussa a décidé à la réunion du 31 décembre 2026 et depuis, puis ce que le level designer et le directeur artistique proposent. Aucun de ces lieux n'est jouable. Les premières propositions, abandonnées en partie, sont dans l'historique git de ce fichier.

**Se promener dans les images :** double-clic sur `Voir les profondeurs.bat`. Touches 1 à 8 pour changer de lieu, souris ou ZQSD pour regarder, H pour cacher les textes, Échap pour sortir. Elles datent d'avant la réunion, sauf le fond (touche 6).

## Décidé par Moussa [D]
1. **Le concept dicte l'image.** On voyage dans le logiciel d'une machine. Un lieu représente ce que la machine y fait, et ça se comprend au premier coup d'œil. Ce n'est pas un décor connu qu'on habille en ordinateur.
2. **On s'échappe en s'enfonçant.** « La seule façon d'échapper à l'emprise de ROGUE, c'est en s'enfonçant plus profondément dans son territoire. On y pénètre, on s'y faufile, on s'engouffre et on détruit ses hordes de sbires qui nous traquent. On y dérobe le matériel nécessaire à notre évasion, et on y devient plus fort, pour enfin affronter ROGUE, au plus profond de son royaume, au paroxysme de sa puissance, afin de réduire en miettes le pare-feu et s'échapper. »
3. **Plus on descend, plus la matière du jeu est déstructurée, abstraite.** « Une bonne piste à suivre. Au moins, testons-la. »
4. **On descend dans un seul sens**, sans jamais remonter.
5. **De vrais volumes partout.**
6. **Pas de matériel visible** (ventilateurs, puces) : « on est littéralement du code ». [P] On n'en voit que l'effet.

## Les lieux, du haut vers le bas
| Lieu | Avis de Moussa | Ce qu'il reste à faire |
|---|---|---|
| UPTIME, la ville (ex-Metrocity) [D] | Superbe : le panneau publicitaire, la hauteur des tours, les niveaux. Mais elle pourrait venir d'un autre jeu | Nouvelle image : là où logent, vivent et se déplacent les programmes. Les files de petits porteurs y ont leur place [D] (code et bruits de pas : `swarm.gd` et `sound.gd` au commit `6fdfe16`). Une lampe n'éclaire que son étage |
| LOST+FOUND, le fond de la corbeille | « Un grand oui. » Le courrier, les fenêtres, les disquettes qui tombent comme des flocons | La mettre au thème sans rien perdre de cela |
| Data Mine | La plus forte | La pousser : une tour de Babel à l'envers, creusée dans les données, en pleine activité |
| Memory Leak | Où sont les emplacements mémoire ? | Nouvelle image : des cases numérotées, vides ou pleines |
| Le fond : QUARANTINE (Hell BIOS est jeté) | Une prison « au premier coup d'œil » [D] | En noir et blanc, avec les MODE nettoyées [D] : `propositions/fond.png` |
| Legacy, The Port | Faibles ; au choix du studio | Legacy est retirée. Du Port reste la dernière image, la sortie |

## Proposé [P]
- **Une règle :** rien n'est fait de matière, tout est fait de ce qu'un ordinateur de 1997 sait afficher : fenêtres, barres, blocs, lettres. Si une forme bouge, c'est qu'un programme travaille.
- **Le noir veut dire « à l'abri »**, partout, sans exception.
- **MODE 4 ne perd rien en descendant.** Tout en bas, c'est la dernière image.
- **Une même fenêtre**, en haut, a sa barre et sa photo ; au milieu, elle est découpée en blocs numérotés ; tout en bas, il ne reste que les lignes qui la décrivent, et elles font encore de l'ombre.
- **Un seul geste nouveau par étage**, sinon on n'en apprend aucun. Quatre grandes régions au plus.
- **Chaque étage a une entrée, un butin gardé et une sortie vers le bas.** Le butin : en forêt, l'adresse (où aller) ; en ville, le nom d'un programme autorisé (passer inaperçue) ; dans la mine, les morceaux effacés d'un virus (casser le pare-feu) ; dans la mémoire, en détour, de la place (plus de force).
- **UPTIME :** chaque tour est un programme, chaque étage une fenêtre ouverte. Une tâche commence, un étage s'ajoute et son ombre s'allonge. Les rues sont des files d'attente vers une place où un seul passe à la fois. Le métro est une barre de progression, et l'on marche dans son ombre. MODE 4 voit son visage sur une affiche : « in every home ».
- **Data Mine :** on pousse des wagons sur leurs rails, et leurs ombres alignées font un chemin. MODE 4 comprend qu'elle est un produit parmi des milliers.
- **Memory Leak :** vide, une case est un sol pâle, sans abri ; pleine, elle fait de l'ombre. La fuite est un programme qui prend sans jamais rendre : il fait des abris, puis il emmure. Les restes de MODE 1, 2 et 3 : « It has my eyes. »
- **LOST+FOUND, halte entre deux étages :** ROGUE n'y regarde jamais, pour lui c'est déjà effacé. On y retrouve les lettres jetées au début et les programmes arrêtés en forêt, on parle avec MODE 4, on équipe ses add-ons. Un écran affiche « TRASH 71% », et il monte. Juste avant le fond, ROGUE demande très poliment : « Permanently delete 1,204 items? » **Un foyer qu'on perd.**
- **Au fond**, on essaie que le joueur ne puisse plus rien déplacer : MODE 4 n'a plus besoin de nous. Le plus risqué, donc d'abord sur un seul écran.

## Images et plans
Dessinés avant la réunion, à prendre pour leurs formes et non pour leurs chemins de retour : [la machine en coupe](monde/coupe.png), [Lost+Found](monde/lost_found.jpg), [les autres plans](monde/plans.png), [les huit lieux](monde/planche.jpg). [Le plan de la forêt](monde/foret_plan.png) est celui qui a été construit [D].

Chaque plan a une forme qu'on reconnaît d'un coup d'œil : la forêt est une fleur, la ville deux rives et deux ponts, la mine une cible. On va partout, et il y a deux chemins entre deux lieux, sauf vers l'arrivée ou la sortie.
