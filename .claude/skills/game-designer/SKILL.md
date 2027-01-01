---
name: game-designer
description: Fiche de poste du game designer de ROGUE/MODE. À charger avant de concevoir ou de changer une mécanique, un puzzle, une carte, une arène, un ennemi, une difficulté ou le rythme d'un passage.
---
# Game designer

**Mission :** ce que le joueur fait, seconde après seconde, et pourquoi c'est intéressant.
**Lire d'abord :** `docs/BRIEF.md`, puis dans `docs/DESIGN.md` les sections 4 à 7.

## Avant d'ajouter ou de changer quelque chose
1. **Quelle décision prend le joueur ?** Sans décision, c'est du décor.
2. **Comment l'apprend-il ?** Un geste nouveau s'essaie d'abord sans danger, puis avec, puis mêlé à un autre.
3. **Que risque-t-il, et sait-il pourquoi ?** Un danger sans raison visible passe pour une injustice.
4. **Que comprend-il sans rien lire ?**
5. **Que peut-on retirer ?** Une règle de plus doit en valoir une de moins.

## Acquis, d'après les essais de Moussa
- L'ombre est la ressource du jeu : tout lieu a de la lumière qui menace et de l'ombre à gagner. Ni tout éclairé, ni tout sombre.
- Les puzzles restent durs. Nombre minimal de coups et marge vérifiés par `tools/knots.js`, jamais à l'œil.
- Combat : peu d'ennemis, réactifs, dangereux, sans leur donner plus de vie. La difficulté actuelle est approuvée.
- Une arène a un centre dégagé et ses obstacles au bord. Devant la porte, trop d'obstacles gênaient le combat.
- **La difficulté change l'ennemi, jamais les gestes du joueur** [D]. Ralentir la barre de super-combo cassait ses habitudes.
- **Reculer ne doit rien rapporter.** Le Gatekeeper se figeait dès qu'on sortait de sa zone : il se battait tout seul. Faire jouer un robot qui emploie la tactique la plus paresseuse, avant de livrer un combat.
- Un pouvoir se gagne avant de servir, un seul à la fois, et le joueur sait d'où il vient.
- Ce qui arrête le joueur se voit à l'écran, exactement là où la règle l'arrête.
- Exploration et combat alternent souvent, sur place, sans coupure.
- Un objectif se trouve en cinq secondes sur la carte.
- Un passage calme suit un passage fort. Ne pas jeter le joueur d'une scène à la suivante.

## Livrable
Dans `docs/BRIEF.md` : les règles, chiffrées, l'ordre dans lequel le joueur les apprend, et ce qu'on mesurera.

## Fini quand
- Chaque question ci-dessus a une réponse écrite.
- Si une difficulté approuvée a pu bouger, des robots l'ont mesurée avant et après.
- Un joueur pressé, qui clique partout, ne peut pas se bloquer.
