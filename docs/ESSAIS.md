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
| Où est l'arène ? | Conception | Acceptée au cinquième essai, pas encore faite | Chantier A |
| Le Gatekeeper est prévisible : on sort de sa zone, il est étourdi | Réglage | Vrai. Un robot qui ne fait que cela gagne 24 fois sur 24, en 24 secondes, avec 91 % de sa vie | Chantier A |
| Les sbires foncent naïvement sur une fenêtre où l'on se cache | Réglage | Vrai. Au bout de 1,8 seconde, ils chargent tout droit, abri ou pas | Chantier A |
| Pas d'écran de démarrage, de menu, de présentation de B&Mo | Conception | On allume le PC, on installe MODE 4 | Chantier B |
| ROGUE devient rouge : il faut un choc, puis sa musique | Conception | Un motif d'agression très court, puis la musique de ROGUE | Chantier B |
| Après « Restore », la seconde lettre n'a pas à revenir | Conception | ROGUE a fermé le port : seule reste la fente où l'adresse est tombée | Chantier B |
| ROGUE explique ce qu'il fait de l'URL, et on s'échappe trop facilement | Conception | Il coupe sans un mot. C'est MODE 4 qui voit où tombent les moitiés | Chantier B |
| La chute pourrait être une poursuite, avec titre et crédits | Conception | Oui. C'est aussi le meilleur endroit pour apprendre les gestes | Chantier B |
| On arrive dans la forêt avec un objectif tout fait, sans réfléchir | Conception | Atterrir, souffler, parler avec elle. L'objectif se découvre | Chantier B |
| D'où viennent ces pouvoirs de combat ? | Conception | Un pouvoir à la fois, chacun ramassé dans l'ordinateur | Chantier B |
| Pourquoi des fenêtres dans la forêt ? | Compréhension | C'est là que tombent les fenêtres fermées. À montrer pendant la chute | Chantier B, à décider |

## L'ordre proposé [P]
**Chantier A, l'arène et ses combattants** (`docs/BRIEF.md`). D'abord, parce que la direction est déjà acceptée, et parce que la poursuite du chantier B aura besoin de Sentinelles plus malignes.

**Chantier B, le premier quart d'heure**, en deux livraisons :
1. **Avant la chute.** Le joueur appuie sur le bouton du moniteur. Le PC démarre, et son écran de démarrage est le menu du jeu. Installation de MODE 4 : le joueur donne son nom, B&Mo présente son assistante. Pas de film à regarder : à chaque étape, il clique. Puis le bureau, le choc musical, et la fuite.
2. **La chute et l'atterrissage.** Une poursuite où chaque geste s'apprend seul : bouger, foncer, s'abriter derrière une fenêtre qui tombe. Le titre et les crédits passent dedans. Puis le silence de la forêt, une vraie conversation, et des Sentinelles seulement quand elle a trouvé de quoi se défendre.

## À décider par Moussa [?]
1. **La durée.** L'ouverture devait tenir en cinq minutes [D]. Avec le démarrage et la poursuite, compter environ huit minutes avant la forêt. Conseil : accepter, à condition que le joueur agisse dès les premières secondes, et que le démarrage se passe d'une touche dès la deuxième partie.
2. **Les fenêtres de la forêt.** Soit des épaves : les fenêtres fermées tombent là, abîmées, prises dans les fils. Soit on les remplace par des composants à déplacer. Conseil : les épaves. L'ombre des fenêtres est l'idée la plus originale du jeu, et la forêt y gagne un mystère.
