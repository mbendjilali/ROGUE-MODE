# Chantier en cours : les combos et le coup chargé

Un seul chantier à la fois. **Validé par Moussa le 30 décembre 2026**, livré le même jour, à juger en jouant. Une démonstration de relief est livrée avec lui (en bas de page).

## Pourquoi
« Je commence à trouver les mécaniques de combat trop restreintes : on devrait pouvoir lier nos combos. » Et, trouvé par le testeur : marteler ESPACE et clic sans regarder gagnait plus d'une fois sur quatre.

## À la fin, le joueur doit
- **enchaîner** sans s'arrêter : chaque geste qui touche en appelle un autre, et il le voit écrit à l'écran ;
- **choisir** son coup selon ce que fait l'ennemi, au lieu de toujours frapper pareil ;
- **sentir** que varier paie, et que marteler ne paie pas.

## Les gestes
| Geste | Comment | Ce qu'il fait |
|---|---|---|
| **Coup** (`cut`) | clic | Comme avant |
| **Ruée** (`dash`) | ESPACE | Comme avant |
| **Dans le dos** (`backstab`) | un clic juste après avoir traversé un ennemi | Elle se retourne et frappe deux fois plus fort |
| **Riposte** (`riposte`) | un clic juste après avoir arrêté un coup au bouclier | Elle bondit sur celui qui l'a frappée, deux fois plus fort |
| **Tourbillon** (`whirl`) | ESPACE et clic ensemble | Comme avant |
| **Coup chargé** (`cleave`) | tenir le clic une demi-seconde, relâcher | Une grande lame droite traverse tout sur trois fois la longueur de l'épée, assomme les Sentinelles, fait voler les fenêtres |

- **Le prix du coup chargé :** pendant qu'elle le prépare, elle marche deux fois moins vite et n'a pas de bouclier. Un coup reçu, une ruée ou le bouclier l'annulent.
- **Contre le Gatekeeper :** il coupe une attaque tant que son cadre est turquoise, mais pas deux fois de suite. En jaune, trop tard : c'est la ruée qu'il faut.
- **En fin d'enchaînement**, il se prépare plus vite.
- **Varier :** changer de geste rend un peu de ruée, et un geste nouveau remplit la barre orange trois fois plus vite qu'un geste répété.
- **Marteler :** une ruée lancée moins d'une seconde après la précédente ne fige plus le Gatekeeper. Une parade parfaite demande d'avoir baissé son bouclier soi-même, et une riposte, de ne pas frapper déjà.

## Ce que le joueur apprend, dans l'ordre
Un geste par combat, dans la forêt, jamais deux : d'abord les commandes, puis le dos, le coup chargé, la riposte, et varier. La phrase est écrite en bas de l'écran, où elle ne cache personne, et y reste jusqu'à ce que le geste soit réussi. Pas réussi en deux combats, il cède la place et revient plus tard. Le chantier du premier quart d'heure les fera apprendre en jouant, un à un.

## Ce qu'on voit et entend
- Chaque coup a ses propres images, peintes d'avance comme la rafale du Gatekeeper.
- L'enchaînement s'écrit en bas de l'écran comme une ligne de commande : `> dash | backstab | cleave`.
- La charge allume douze crans autour d'elle. Pleine, tout clignote ; coupée, ils s'éparpillent.
- Trois bruits de coup en plus.
- **La foule :** ce ne sont plus des voix en boucle. Neuf cris de robots, chacun en trois versions, choisis selon ce qui se passe. Entre deux, elle se tait.

## On ne touche pas
Le croissant de l'épée, la ruée, le bouclier, les Sentinelles, le dessin et les attaques du Gatekeeper, les musiques, la difficulté approuvée.

## Fini quand
- Un joueur moyen gagne aussi souvent qu'avant, à dix points près.
- Marteler ne gagne pas plus d'une fois sur dix.
- Une image se calcule en moins de 8 ms.
- Moussa a joué.

## Mesuré à la livraison
- Contre le Gatekeeper, le robot moyen gagne 47 fois sur 96 (39 avant), le robot habile 24 sur 24. Reculer ou tourner en rond : 0 sur 24, comme avant. Les nouveaux gestes le rendaient trop facile : il a 340 de vie, contre 300.
- Marteler ESPACE et clic : moins d'une fois sur dix. Avant : 65 sur 240.
- Tenir le bouclier et marteler le clic : 8 sur 144. Le testeur avait trouvé cette faille, qui gagnait 91 fois sur 144.
- 2 ms par image en combat.

---

# Démonstration : le relief dans la forêt
Demandée par Moussa : « une fausse 3D avec un effet de parallaxe. Un peu comme une ville à la Blade Runner. » Touche **P** pour l'allumer et l'éteindre, afin de comparer.

- Les arbres et les composants se dressent et penchent quand la caméra bouge.
- Six crevasses laissent voir l'étage du dessous : une ville de cartes soudées, ses néons, son trafic, et de petits soudeurs au travail.
- **Rien ne change dans les règles** : ombres, chemins et puzzles sont les mêmes, et MODE 4 passe au-dessus des crevasses. Pendant un puzzle le relief s'aplatit, pour qu'une ombre reste exactement là où on la voit. En combat, il baisse d'un tiers.
- Moins d'une milliseconde de plus par image.
