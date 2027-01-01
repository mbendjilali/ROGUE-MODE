# Brief : le premier quart d'heure

Étape 3 de la feuille de route, 1er janvier 2027. Deux livraisons : *avant la chute* (jouable), puis *la chute et l'atterrissage*. [P] tant que Moussa n'y a pas joué.

## Ce que le joueur doit vivre
Il installe une assistante aimable, lui donne son nom et signe un contrat un peu trop honnête. Il l'aime bien. Quelqu'un d'autre décide pour elle, devant lui. Il la fait sortir, de ses mains.

## Livraison 1 : avant la chute
| Moment | Ce que fait le joueur | Ce qu'il comprend |
|---|---|---|
| L'écran est éteint | Il appuie sur POWER | C'est mon ordinateur |
| Le PC démarre, puis son menu | Il choisit New game | B&Mo fait des ordinateurs aimables |
| MODE 4 Setup, six pages | Il écrit son nom, accepte le contrat, la réveille | C'est mon assistante. Rien de plus : l'intrigue se découvre [D] |
| Le bureau, ses lettres, le puzzle | Comme avant | Comme avant |
| La seconde lettre s'écrit | Il lit, et le choc l'interrompt au mot de l'adresse | ROGUE ne veut pas qu'on lise la suite |
| Restore, ou la faille | Il choisit | C'est moi qui décide |
| La fuite | ROGUE jette une fenêtre sur la faille, il la tire de côté | Je peux l'aider avec mes mains |

### Règles
- Dès la deuxième fois, une touche passe le démarrage. « Continue » est alors en haut du menu.
- « New game » demande confirmation, et l'ancienne partie ne s'efface qu'au réveil de MODE 4.
- POWER, en jeu, enregistre et éteint. Au bureau, on reprend au même grand moment, pas au matin.
- Un double clic ne saute ni l'allumage ni une page.
- La fuite ne peut pas se perdre. Une fenêtre poussée vers le bord sort de l'écran ; une seule à tirer, et la chute suit aussitôt : trois cassaient l'élan.
- Après « Restore », ni puzzle ni seconde lettre à refaire : le port est fermé, et fendu.

## Livraison 2 : la chute et l'atterrissage
- **Livré, à juger : la poursuite** (`chase.gd`), qui remplace une fuite trop simple [D]. Dans l'ordre : bouger (10 s), se cacher quand l'œil brûle (25 s), foncer dans les fenêtres rouges (13 s), les trois ensemble (25 s), puis « Cancel ».
- Une fenêtre la pousse vers l'œil, puis lui fait de l'ombre ; trop haut, elle brûle. Il annonce son regard 1,9 s avant ; en pleine lumière, elle est prise en 1,25 s au début, 0,5 s dans la dernière partie. **Trop facile pour Moussa [D], donc durcie [P] :** il regarde parfois deux fois de suite, la seconde depuis l'autre bord, et l'ombre tourne ; dans la dernière partie, on choisit : briser est court, mais il l'entend et regarde aussitôt par le trou, et la vitre n'est plus un abri ; une rangée sur deux laisse un passage ouvert à un bord, silencieux ; il regarde encore avant « Cancel ». Reprise quatre fois dans une partie, il ne regarde plus qu'une fois. La partie en cours reprend alors, jamais le tout.
- Mesuré, robot au quart de seconde de retard : repris 1,7 fois par descente avant, presque jamais dans les trois dernières parties ; après, environ 5 fois pour qui brise tout, 2 fois pour qui prend les passages ouverts. Parfait, il n'est jamais pris, des deux façons : c'est juste. Un robot attentif sort à chaque fois, en moins de 100 s, repris trois fois au plus ; celui qui attend et celui qui fonce tout droit ne passent pas.
- **Les aides se taisent [D].** La consigne d'une partie n'apparaît que si la souris ne bouge pas, si elle brûle, si rien n'est brisé, ou après une prise ; « Cancel » ne se dit qu'après un échec.
- Ensuite le silence, le titre, et la descente calme : une curiosité, une question, une peur, plus aucune règle [D]. Les fenêtres fermées au bureau tombent avec elle [D].
- **Livré, à juger : l'arrivée** (`arrival.gd`) [P]. Elle tombe, deux secondes de silence, le nom du lieu seul. Puis elle pose deux questions (« is this outside? », « are you scared too? »), le joueur répond d'un clic, et elle dit que l'adresse est tombée là, en deux. Sa réponse revient à la première moitié trouvée. S'il se tait, elle n'insiste pas. Marcher et les lampes ne s'expliquent que s'il ne bouge pas, brûle ou sèche trente secondes.
- Premier combat : les Sentinelles tournent sans frapper jusqu'à son premier coup d'épée, douze secondes au plus. Rien d'autre ne change dans les combats.

## Ce qu'on ne touche pas
Le puzzle du bureau, les trois premières lettres, la réparation, Thread Forest, les combats, les musiques. Une ancienne sauvegarde s'ouvre.

## Réussi si
Le joueur pressé arrive à la fuite sans se bloquer, celui qui lit sourit pendant l'installation, et les deux sursautent à la seconde lettre.
