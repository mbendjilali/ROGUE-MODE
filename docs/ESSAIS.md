# Les essais

Une note d'essai dit où le jeu fait mal, pas forcément quel remède donner. Chaque note est donc rangée d'après sa cause :
- **Bug :** le jeu ne fait pas ce qui était prévu. Corrigé tout de suite, avec un test.
- **Réglage :** la règle est bonne, son dosage non. Mesuré avec des robots, avant et après.
- **Compréhension :** la règle existe, mais le joueur ne pouvait pas la deviner.
- **Conception :** il manque quelque chose. Cela devient un chantier, avec un brief que Moussa valide.

## Septième essai, Moussa, 30 décembre 2026
L'arène, première version.

| Note | Cause | Ce qu'on en fait | État |
|---|---|---|---|
| Les sons de la foule, c'est du bruit blanc | Réglage | Vrai, et mesurable : c'étaient les deux sons les plus proches du bruit blanc du jeu. Ce sont maintenant des voix, qui scandent sur le tempo de la musique et hurlent quand il se passe quelque chose | **Corrigé**, à écouter |
| Le Gatekeeper est lourd, ses sons au décrochage ne le disent pas | Réglage | L'arrachement était quatre fois moins fort que la frappe tournoyante de MODE 4. Huit broches de plus en plus graves, la foule qui retient son souffle, il force, il s'arrache, il retombe | **Corrigé**, à écouter |
| Sa rafale n'est pas assez nerveuse | Réglage | Douze coups au lieu de cinq, vingt par seconde, un souffle, et le dernier compte double. Mêmes dégâts au total, même couloir, même temps pour l'esquiver | **Corrigé**, à juger |
| Certains dessins d'attaque sont simplistes | Conception | Un décor est peint d'avance, une attaque était dessinée à chaque image, donc avec peu de formes. La rafale est maintenant peinte d'avance, image par image | **Corrigé** pour la rafale ; les autres attaques, à voir avec Moussa |
| Les mécaniques de combat sont trop restreintes, on devrait pouvoir lier nos combos | Conception | Proposition faite à Moussa | **À valider** |
| Un coup d'épée chargé, en maintenant le clic gauche | Conception | Dans la même proposition | **À valider** |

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
| Dans Thread Forest, à part les Sentinelles, il n'y a pas de vie | Conception | De petits programmes au travail, très rapides, qui déplacent des blocs : c'est là que l'ordinateur traite ses processus | Chantier de **la forêt vivante**, **livré**, à juger |

Le testeur, au même moment : quitter l'arène par un menu figeait MODE 4 devant la porte ; foncer vers le Gatekeeper, comme le jeu le conseille, faisait prendre le coup ; les commandes n'étaient pas rappelées ; ESPACE et RESET pouvaient gâcher une victoire ; courir en rond rendait le combat sans fin. Les cinq sont **corrigés**.

## Pendant le chantier de la forêt vivante, le testeur, 30 décembre 2026
Il a remarqué les petits programmes « tout de suite, sans qu'on m'en parle », et compris qu'arrêter un programme les fait tout lâcher.

| Ce qu'il a trouvé | Ce qu'on en fait | État |
|---|---|---|
| La première attaque arrive avant que le joueur ait appris à la voir venir : 65 joueurs simulés sur 120 n'avaient jamais lu la phrase qui l'explique | Le tout premier regard hésite 3,5 s, et la phrase passe avant toutes les autres. Après : aucun, et 3,7 s pour la lire au pire | **Corrigé** |
| Arrêter un programme attire ROGUE, et rien ne le dit | Le bandeau et MODE 4 le disent | **Corrigé** |
| Le Gatekeeper reproche au joueur de s'éloigner alors qu'il est collé à lui | Le conseil dépend de ce qu'il fait. Tombé sans l'avoir jamais figé, on lui redit la règle | **Corrigé** |
| Marteler ESPACE et clic sans regarder gagne 65 fois sur 240, en deux fois moins de temps qu'un joueur moyen | Pour le chantier des combos : répéter le même geste doit rapporter moins | **À faire** |
| Un programme pouvait mourir alors qu'on avait lâché le bouton, carte ouverte | Ouvrir un menu lâche ce qu'on tenait | **Corrigé** |

En passant, trouvé par les tests au hasard : sur le bureau du début, une lettre à la main et collée contre un dossier, elle rouvrait la lettre au lieu de la ranger. **Corrigé.**

## L'ordre [D]
**Chantier A, l'arène et ses combattants**. D'abord, parce que la direction est déjà acceptée, et parce que la poursuite du chantier B aura besoin de Sentinelles plus malignes. **Livré le 30 décembre.**

**Ensuite, la forêt vivante** (`docs/BRIEF.md`), demandée par Moussa [D]. **Livrée le 30 décembre.**

**Chantier B, le premier quart d'heure**, en deux livraisons :
1. **Avant la chute.** Le joueur appuie sur le bouton du moniteur. Le PC démarre, et son écran de démarrage est le menu du jeu. Installation de MODE 4 : le joueur donne son nom, B&Mo présente son assistante. Pas de film à regarder : à chaque étape, il clique. Puis le bureau, le choc musical, et la fuite.
2. **La chute et l'atterrissage.** Une poursuite où chaque geste s'apprend seul : bouger, foncer, s'abriter derrière une fenêtre qui tombe. Le titre et les crédits passent dedans. Puis le silence de la forêt, une vraie conversation, et des Sentinelles seulement quand elle a trouvé de quoi se défendre.

**Puis une démo pour des amies de Moussa** [D] : une fois le début refait, pas avant. Un fichier zip pour Windows, sans la touche DEBUG, envoyé sans rien expliquer du jeu.

## Décidé par Moussa, le 30 décembre [D]
1. **Le Gatekeeper peut changer :** ce qui le fige, et une attaque de plus, une rafale de coups de pattes dans une direction précise, avec peu de temps pour l'esquiver ou la parer.
2. **Le début peut durer plus de cinq minutes.** Compter environ huit minutes avant la forêt, à condition que le joueur agisse dès les premières secondes, et que le démarrage se passe d'une touche dès la deuxième partie.
3. **Les fenêtres de la forêt sont des épaves :** c'est là que tombent les fenêtres qu'on ferme, abîmées, prises dans les fils. On les voit tomber pendant la poursuite.
