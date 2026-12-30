# Les essais

Une note d'essai dit où le jeu fait mal, pas forcément quel remède donner. Chaque note est donc rangée d'après sa cause :
- **Bug :** le jeu ne fait pas ce qui était prévu. Corrigé tout de suite, avec un test.
- **Réglage :** la règle est bonne, son dosage non. Mesuré avec des robots, avant et après.
- **Compréhension :** la règle existe, mais le joueur ne pouvait pas la deviner.
- **Conception :** il manque quelque chose. Cela devient un chantier, avec un brief que Moussa valide.

## Sixième essai, Moussa, 30 décembre 2026
Deux parties, de l'intro au Gatekeeper.

| Note | Cause | Ce qu'on en fait | État |
|---|---|---|---|
| Un faisceau invisible bloque MODE 4 (deux captures) | Bug | La règle interdisait une bande large de 80 pixels au plus, que l'écran montrait dans l'ombre. Elle est maintenant dessinée. Les puzzles ne changent pas | **Corrigé** |
| Reset fonctionne en plein combat, à côté de E | Bug | La touche R ne fait plus rien pendant un combat. Le bouton RESET du moniteur et le menu marchent toujours | **Corrigé** |
| À quoi servent les process ? | Compréhension | Chacun donne une barre de batterie de plus en combat. Le jeu le dit quand on en prend un, et sur la carte | **Corrigé**, à revoir avec les pouvoirs |
| Où est l'arène ? | Conception | Acceptée au cinquième essai, dessinée par Moussa pendant le chantier | Chantier A, **livré**, à juger |
| Le Gatekeeper est prévisible : on sort de sa zone, il est étourdi | Réglage | Vrai. Un robot qui ne fait que cela gagne 24 fois sur 24, en 24 secondes, avec 91 % de sa vie. Maintenant, 0 fois sur 24 | Chantier A, **livré**, à juger |
| Les sbires foncent naïvement sur une fenêtre où l'on se cache | Réglage | Vrai. Au bout de 1,8 seconde, ils chargent tout droit, abri ou pas. Maintenant, ils poussent la fenêtre | Chantier A, **livré**, à juger |
| Pas d'écran de démarrage, de menu, de présentation de B&Mo | Conception | On allume le PC, on installe MODE 4 | Chantier B |
| ROGUE devient rouge : il faut un choc, puis sa musique | Conception | Un motif d'agression très court, puis la musique de ROGUE | Chantier B |
| Après « Restore », la seconde lettre n'a pas à revenir | Conception | ROGUE a fermé le port : seule reste la fente où l'adresse est tombée | Chantier B |
| ROGUE explique ce qu'il fait de l'URL, et on s'échappe trop facilement | Conception | Il coupe sans un mot. C'est MODE 4 qui voit où tombent les moitiés | Chantier B |
| La chute pourrait être une poursuite, avec titre et crédits | Conception | Oui. C'est aussi le meilleur endroit pour apprendre les gestes | Chantier B |
| On arrive dans la forêt avec un objectif tout fait, sans réfléchir | Conception | Atterrir, souffler, parler avec elle. L'objectif se découvre | Chantier B |
| D'où viennent ces pouvoirs de combat ? | Conception | Un pouvoir à la fois, chacun ramassé dans l'ordinateur | Chantier B |
| Pourquoi des fenêtres dans la forêt ? | Compréhension | C'est là que tombent les fenêtres fermées. À montrer pendant la chute, en épaves [D] | Chantier B |

## Pendant le chantier de l'arène, Moussa, 30 décembre 2026

| Note | Cause | Ce qu'on en fait | État |
|---|---|---|---|
| Un dessin de l'arène : rectangle bleu et violet, blocs triangulaires, foule en délire | Conception | L'arène ovale et dorée est refaite d'après le dessin | **Livré**, à juger |
| On devrait voir le Gatekeeper se décrocher du processeur | Conception | Il y dort, ses broches sautent, il s'arrache | **Livré**, à juger |
| Dans Thread Forest, à part les Sentinelles, il n'y a pas de vie | Conception | De petits programmes au travail, très rapides, qui déplacent des blocs : c'est là que l'ordinateur traite ses processus | Chantier suivant, **la forêt vivante** |

Le testeur, au même moment : quitter l'arène par un menu figeait MODE 4 devant la porte ; foncer vers le Gatekeeper, comme le jeu le conseille, faisait prendre le coup ; les commandes n'étaient pas rappelées ; ESPACE et RESET pouvaient gâcher une victoire ; courir en rond rendait le combat sans fin. Les cinq sont **corrigés**.

## L'ordre [D]
**Chantier A, l'arène et ses combattants** (`docs/BRIEF.md`). D'abord, parce que la direction est déjà acceptée, et parce que la poursuite du chantier B aura besoin de Sentinelles plus malignes. **Livré le 30 décembre.**

**Ensuite, la forêt vivante**, demandée par Moussa [D]. Un petit brief d'abord.

**Chantier B, le premier quart d'heure**, en deux livraisons :
1. **Avant la chute.** Le joueur appuie sur le bouton du moniteur. Le PC démarre, et son écran de démarrage est le menu du jeu. Installation de MODE 4 : le joueur donne son nom, B&Mo présente son assistante. Pas de film à regarder : à chaque étape, il clique. Puis le bureau, le choc musical, et la fuite.
2. **La chute et l'atterrissage.** Une poursuite où chaque geste s'apprend seul : bouger, foncer, s'abriter derrière une fenêtre qui tombe. Le titre et les crédits passent dedans. Puis le silence de la forêt, une vraie conversation, et des Sentinelles seulement quand elle a trouvé de quoi se défendre.

## Décidé par Moussa, le 30 décembre [D]
1. **Le Gatekeeper peut changer :** ce qui le fige, et une attaque de plus, une rafale de coups de pattes dans une direction précise, avec peu de temps pour l'esquiver ou la parer.
2. **Le début peut durer plus de cinq minutes.** Compter environ huit minutes avant la forêt, à condition que le joueur agisse dès les premières secondes, et que le démarrage se passe d'une touche dès la deuxième partie.
3. **Les fenêtres de la forêt sont des épaves :** c'est là que tombent les fenêtres qu'on ferme, abîmées, prises dans les fils. On les voit tomber pendant la poursuite.
