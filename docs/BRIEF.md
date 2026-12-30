# Chantier en cours : la forêt vivante

Un seul chantier à la fois. **Validé par Moussa le 30 décembre 2026**, livré le même jour, à juger en jouant. Trois corrections de l'arène sont livrées avec lui (`docs/ESSAIS.md`, septième essai).

## Pourquoi
« Dans Thread Forest, à part les Sentinelles, il n'y a pas de vie. » C'est pourtant là que l'ordinateur travaille : « plein de petits programmes à la tâche, où ça grouille de vie, ça va très très vite, qui déplacent des blocs. »

## À la fin, le joueur doit
- **voir** un lieu qui travaillait avant lui, et qui se moque bien de lui ;
- **remarquer** que les petits programmes se figent juste avant que ROGUE ne regarde, et s'en servir ;
- **hésiter**, au moins une fois, avant d'arrêter un programme, parce qu'il voit qui en vivait.

## Qui ils sont
- **Des porteurs**, en file sur des pistes peintes sur le circuit, un bloc de couleur sur la tête. Ils tiennent leur droite, posent leur bloc sur la pile du bout, en prennent un autre, et repartent.
- **Trois trieuses**, où des petites mains rangent des colonnes par taille. Quand tout est rangé, tout s'écroule, et on recommence.
- **Chaque arbre qui parle a les siens**, à son image : ceux d'`idle_0` dorment, ceux de `wait_17` font la queue, ceux de `zombie_9` portent une pile d'un côté, puis la rapportent.
- De temps en temps, l'un d'eux marmonne trois mots.

## Les règles
| Situation | Ce qu'ils font |
|---|---|
| MODE 4 à moins de 58 pixels | Ils la contournent. Elle ne pousse personne, personne ne l'arrête |
| Un regard de ROGUE approche, œil ou Sentinelle | Ils se figent un peu avant qu'il n'arrive, et leurs pas se taisent |
| Dans une lampe fixe | Rien : la lumière ne leur fait rien |
| On arrête leur programme | Ils lâchent leurs blocs et s'arrêtent. Un seul continue : personne ne lui a dit. Il n'y a plus d'alarme à cet endroit |
| Un combat | Ils ont tous disparu, et reviennent après |

Ils n'entrent jamais dans un puzzle, ne changent aucune ombre, et n'existent ni sur le bureau ni dans l'arène.

## Ce que le joueur apprend, dans l'ordre
1. Dès le premier écran, une file passe devant elle, sans danger. Elle dit qu'ils sont tous en retard.
2. Ils traversent la lumière d'une lampe. Elle, non : elle le remarque.
3. La première fois qu'ils se figent près d'elle, elle dit ce que ça veut dire. Une seule fois, et ce tout premier regard hésite 3,5 secondes : on apprend sans danger, puis avec.
4. S'il arrête un programme, il voit les siens tout lâcher.

## On ne touche pas
Les puzzles, les traces, les Sentinelles, la difficulté, la musique. Un seul bruit s'ajoute : leurs pas.

## Fini quand
- Neuf fois sur dix, ils se figent avant que ROGUE ne la voie, assez tôt pour bouger (une seconde et demie).
- En vignette, on trouve encore MODE 4, les traces et les Sentinelles.
- Une image se calcule en moins de 8 ms.
- Le testeur parle d'eux sans qu'on lui en parle.
- Moussa a joué.

## Mesuré à la livraison
- Vue 45 fois par ROGUE, elle a été prévenue 44 fois, 3,4 secondes avant en moyenne.
- Ils se figent aussi pour un regard qui passe à côté : une alerte n'est pas une certitude.
- 1,8 ms par image dans la forêt, contre 1,7 avant.
