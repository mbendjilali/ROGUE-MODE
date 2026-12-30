# Chantier en cours : l'arène et ses combattants

Un seul chantier à la fois. **Validé par Moussa le 30 décembre 2026**, avec une attaque de plus pour le Gatekeeper, puis un dessin de l'arène et une entrée en scène. **Livré le même jour, à juger en jouant.** Les notes d'origine sont dans `docs/ESSAIS.md`.

## Pourquoi
Le combat de la sortie n'avait pas son lieu, et il était résolu dès qu'on l'avait compris : reculer d'un pas étourdissait le Gatekeeper. Un robot qui ne faisait que cela gagnait 24 fois sur 24, en 24 secondes. Les Sentinelles, elles, fonçaient sur les abris sans réfléchir : un robot qui restait sous la première fenêtre s'en sortait 81 fois sur 84, en 4 secondes.

## À la fin, le joueur doit
- **sentir**, en entrant, qu'il est dans une arène et qu'il n'en sortira pas ;
- **gagner** parce qu'il a pris un risque au bon moment, pas parce qu'il a reculé ;
- **se méfier** de son abri : il protège de la lumière, pas des Sentinelles.

## Le lieu [D]
Une fosse rectangulaire, bleue et violette, **d'après le dessin de Moussa** (`docs/dessins/arene.png`), derrière la porte de la forêt. Un seul écran, immobile.
- **Entrée, 5 secondes, une seule fois :** la grille claque, les yeux s'ouvrent dans les gradins, l'œil de ROGUE s'allume dans sa loge et se braque sur le processeur, au milieu. **Le Gatekeeper en est une pièce :** ses broches sautent une à une, puis il s'arrache, et son trou reste. Aux essais suivants, 2 secondes.
- **Public :** des fenêtres de toutes les tailles, serrées tout autour, qui trépignent, font la ola et brandissent des pancartes.
- **Lumière :** l'œil suit MODE 4 avec un projecteur, plus étroit et plus lent qu'elle. Deux grands blocs triangulaires donnent la seule ombre.
- **Tombée :** elle se retrouve devant la porte, dans la forêt. Elle peut recommencer tout de suite, ou aller chercher des process.
- **Gagné :** le silence, les gradins se vident, la porte s'ouvre, et le joueur sort quand il veut.

## Le Gatekeeper [D]
Son dessin et ses trois cadenas ne changent pas. Sa vie passe de 180 à 300 : c'est ce qui fait durer le combat une minute. En échange, chaque cadenas brisé rend 40 de vie à MODE 4.

| Ce que fait le joueur | Résultat |
|---|---|
| Il s'éloigne en marchant | Rien : il enchaîne aussitôt |
| Il fonce (ESPACE) à travers l'attaque, au dernier moment | Figé 1,6 s |
| Parade parfaite | Figé 1,8 s |
| Il l'attire contre un bloc | Figé 2,6 s. Le premier choc fend le bloc, le second le brise : une ombre de moins |
| Il court en rond | Le projecteur s'énerve : plus rapide, il brûle davantage |

Il choisit au hasard parmi ce qui a un sens à cette distance, jamais deux fois de suite la même attaque.
- **Maximize, Minimize, Charge :** comme avant.
- **Burst**, la nouvelle : il lève quatre pattes acérées, un couloir se dessine vers MODE 4, puis il frappe cinq fois en avançant. La direction se fixe 0,24 s avant le premier coup : on esquive de côté, ou on lève le bouclier à cet instant précis. Reculer ne sert à rien, il avance plus vite. Un bouclier levé trop tôt tient, mais y laisse presque tout.

## Les Sentinelles [D]
- **Abri :** elles ne chargent plus dans les fenêtres. La plus proche vient pousser celle qui cache MODE 4, avec une annonce de 0,45 s. Les autres attendent autour.
- **Obstacle :** si rien ne passe, elles changent de côté.
- **Rythme :** chaque charge s'annonce vite (0,38 s) ou se fait attendre (0,67 s).
- Pas plus de vie, pas plus nombreuses. Se cacher marche encore, si on les sème d'abord.

## Ce que le joueur apprend, dans l'ordre
1. Pendant que le Gatekeeper se réveille, les commandes.
2. Le bandeau du début lui dit de foncer à travers les coups, puis de frapper.
3. Toutes les quatre attaques sans oser, le jeu le lui redit.
4. Au premier cadenas brisé, on lui parle des blocs.

## On ne touche pas
Le dessin du Gatekeeper et des Sentinelles, les musiques, l'épée, la ruée, le bouclier. Six bruits s'ajoutent : la rumeur du public, ses cris, les broches qui sautent, les pattes qui se lèvent, les pattes qui frappent, l'esquive réussie.

## Fini quand
- Le robot qui recule gagne moins d'une fois sur trois.
- Le robot habile gagne de 19 à 23 fois sur 24, comme avant.
- Le combat dure de 60 à 90 secondes, contre 24 avant.
- Le robot qui reste sous une fenêtre ne s'en sort plus une fois sur deux ; celui qui fuit, autant qu'avant.
- Le testeur, devant une photo, dit « une arène » sans qu'on le lui souffle.
- Moussa a joué.

## Mesuré à la livraison
| | Avant | Maintenant |
|---|---|---|
| Le robot qui recule gagne | 24 sur 24 | 0 sur 24 |
| Celui qui court en rond | | 0 sur 24 |
| Le robot moyen | | 21 sur 48 |
| Le robot habile | 21 sur 24 | 40 sur 48 |
| Durée d'un combat | 24 s | 60 s |
| Rester sous une fenêtre, dans la forêt, permet de s'échapper | 81 sur 84 | 13 sur 84 |
