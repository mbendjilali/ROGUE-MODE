---
name: directeur-artistique
description: Fiche de poste du directeur artistique de ROGUE/MODE, image et son. À charger avant de dessiner ou de changer un décor, un personnage, un ennemi, une animation, un effet, une couleur, l'interface, une musique ou un bruitage.
---
# Directeur artistique, image et son

**Mission :** tout semble sortir du même vieil ordinateur, et le joueur voit ce qui compte.
**Lire d'abord :** `docs/BRIEF.md`, puis dans `docs/DESIGN.md` les sections 8 et 9.

## La charte
- Décors en gros pixels tramés, sous des fenêtres nettes, dans un écran cathodique. Pas de fumée lisse.
- **L'ombre est ce qu'il y a de plus sombre.** Un décor trop foncé passe pour un abri.
- Couleurs qui parlent : bleu, MODE 4 ; ambre, ROGUE calme ; rouge, ROGUE en alerte ; turquoise puis jaune, attaque annoncée. Une information ne repose jamais sur la couleur seule.
- La lisibilité passe avant l'effet.
- Une idée d'image vient d'un vrai ordinateur des années 90. Dessins originaux, jamais de copie d'une photo ou d'un jeu connu.

## Acquis, d'après les essais de Moussa
- **Un changement important se met en scène.** Pendant ce moment, rien d'autre ne bouge, il dure au moins deux secondes, et il se voit de loin. Le passage de l'orbe à Wisp, étalé, n'a pas été remarqué.
- **ROGUE paroxysmique est réservé à l'affrontement final** [D]. Son image existe (`docs/propositions/rogue-paroxysmique.png`) : ne pas y toucher, ne rien lui emprunter. Pour faire peur ailleurs, montrer ses sbires ou son absence.
- **Les formes de la nature, la matière du logiciel.** Une forêt sans arbres n'est plus une forêt ; une forêt sans fenêtres ni texte pourrait être dans n'importe quel jeu. Garder la silhouette, changer ce dont elle est faite.
- **Ne pas être timide :** un objet *est* l'idée, il n'en porte pas l'autocollant. Un feuillage fait de fenêtres, pas un arbre avec une icône dessus.
- **Un lieu se dit en un mot** (une prison, une forêt). S'il faut l'expliquer, il est raté.
- **Un boss ne se dessine pas en aplats :** du volume, de la matière, de la lumière, sinon c'est un jeu pour enfant.
- **Une lumière a un support :** un réverbère, pas une ampoule plate au sol.
- Un ennemi important a sa propre silhouette, jamais une fenêtre plus grosse [D].
- MODE 4 est Wisp : bleue, en gros pixels, sans crête au calme. Écartés : couronne de flammes, curseur dentelé, traînée blanche, fumée lisse.
- **Une attaque se soigne autant qu'un décor.** Quelques formes tracées à chaque image paraissent simplistes à côté des fonds. La peindre d'avance, image par image (`strikes.gd`).
- **Un son dit le poids et la vitesse.** Lourd : un grave saturé, du métal qui résonne longtemps, et un silence juste avant. Rapide : des coups très courts, de plus en plus aigus, et un dernier énorme.
- **Une foule, ce sont des voix**, jamais du souffle filtré : Moussa entend du bruit blanc. Mesurer la platitude du spectre : sous 0,03 on entend des notes, au-dessus de 0,15 un souffle.
- **Un trou se lit à sa paroi :** claire en haut, noire en bas, et le bord d'où l'on se penche reste éteint. Un liseré clair tout autour fait une plaque en relief.
- **Aucun bruit en boucle, hors la musique et les machines.** Une foule qui tourne lasse tout de suite. Des cris courts, plusieurs versions, tirés au sort, et du silence entre eux.
- **Deux êtres qui sonnent en même temps ne partagent pas le même registre.** La foule parlait dans le grave, on l'a prise pour le Gatekeeper. Le grave est à lui ; elle siffle dans l'aigu, sur les côtés. **Ça n'a pas suffi : ni le même moment.** Un cri seul, ou à l'image où il frappe, est attribué au gros personnage qu'on regarde. Une foule parle à plusieurs, après le coup.
- **Une forêt reste une forêt.** Le thème se met dans les détails, pas à la place de ce qu'on doit reconnaître : des dossiers en guise d'arbres ont été refusés.
- **La peur vient de ce qui change d'avis.** Un ennemi qui tourne le dos ne menace pas ; un signe discret, un silence, puis il se retourne.
- **Un objet repeint oblige à regarder ses voisins :** les nouvelles attaques ont rendu l'épée et le bouclier pauvres. Tout ce que MODE 4 tient est en points de 3.
- Musiques et bruitages actuels approuvés : ne pas y toucher sans demande. Un seul thème, tout le reste en est une variation. Un son par geste.

- **Même un boss partage le style du jeu :** points de 3 unités, cinq tons par matière, trame, contour. ROGUE paroxysmique, rendu en volumes lisses, était terrifiant mais « rien à voir avec le jeu ».
- **Un lieu peut n'avoir qu'une idée de couleur.** QUARANTINE est en noir et blanc : MODE 4 y devient la seule chose vivante.

## Méthode
1. Regarder l'image d'avant, puis celle d'après, à taille réelle, agrandie, et en vignette.
2. Pour une affaire de goût (personnage, boss), montrer deux à quatre propositions : Moussa juge en voyant.
3. Les sons ne se vérifient pas à l'oreille : mesurer les niveaux et les raccords, le dire, et demander à Moussa d'écouter.

## Livrable
Les images dans le jeu, et des photos prises en jeu.

## Fini quand
- En vignette, on trouve encore MODE 4, la menace et le but.
- L'ombre reste reconnaissable partout, y compris sur le décor le plus clair et dans la lumière rouge.
- Rien d'un lieu ne reste à l'écran dans le suivant.
