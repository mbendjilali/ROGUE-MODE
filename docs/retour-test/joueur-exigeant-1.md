# ROGUE/MODE, du PC éteint à la sortie de Thread Forest : rapport du joueur exigeant

**Indépendance, à lire d'abord.** Le retour de Moussa était recopié dans mon contexte de départ : ennui sur le bureau, chute pauvre et répétitive, transitions absentes, combat sans introduction, niveau de 10 minutes, demande de « x10 ». Je ne l'ai pas demandé, mais je l'ai vu. Là où je suis d'accord avec lui, ce n'est pas une confirmation indépendante : fiez-vous aux preuves. `docs/BRIEF.md` et `docs/DESIGN.md` contiennent aussi des avis de lui. Je n'ai ouvert ni `ESSAIS.md`, ni `retour-test/`, ni les messages de commit.

**Comment j'ai joué.** Des robots ont joué en temps simulé, et j'ai regardé les photos et les rafales. Je n'ai ni tenu la souris, ni entendu le son.
- **Ouverture** : une partie complète, 5:46, 76 photos. Un robot lit et clique plus vite qu'un humain : vos minutes seront plus longues.
- **Forêt** : un robot « fonceur » (marche vers l'ennemi et clique ; graines 1, 2, 5) et un robot « fuyard » (graines 3, 4).
- **Limite** : aucun robot n'a passé la porte. La sortie de la forêt n'est donc pas jugée.

Photos dans `C:/Users/bendj/AppData/Local/Temp/je/` (forêt dans `f/`, arrivée dans `r2/`).

---

## 1. Verdict

**Je demanderais le remboursement, probablement avant la forêt. À un ami, je parlerais du bouton Cancel, pas du jeu.** Les idées d'écriture sont au-dessus du lot, mais pendant presque six minutes je range, je lis, je tombe et j'attends ; puis le combat arrive, et cliquer suffit.

| Domaine | Note | Pourquoi |
|---|---|---|
| Spectacle | 4 | Trois images fortes (réparation, écran rouge, éveil), puis environ 100 s de vide sombre. |
| Ennui (10 = jamais) | 3 | Trois passages où je ferme le jeu, dont un dès la première minute. |
| Clarté | 3 | Je sais quoi cliquer, rarement pourquoi, et jamais comment je suis arrivé là. |
| Jeu | 3 | L'ombre fabriquée est une vraie idée, mais elle sert peu, et le premier combat se gagne en 4 s en cliquant. |
| Décor | 5 | La forêt vaut 7, la poursuite et la descente valent 2. |
| Personnages | 6 | ROGUE poli et inquiétant est réussi ; MODE a de belles répliques, mais ne décide presque rien devant moi. |

---

## 2. La courbe d'envie

| Scène (temps robot) | Envie | Pourquoi |
|---|---|---|
| Démarrage, générique | 3/5 | « Coffee not found » : il y a un ton. |
| Installation | 3 | Le contrat est drôle, mais ce sont cinq pages de Next. |
| Trois lettres (0:23–1:22) | **2** | Le même geste trois fois, sans risque ni effet visible. **Je ferme vers 1:00.** |
| Lettre mouillée, ROGUE | 3 | Enfin une anomalie. |
| Réparation (vers 2:02) | 4 | « I will restore her. It does not hurt. », puis le même « Good morning, Sam! ». |
| Retrouver la copie | 3 | Bonne idée, mais le bandeau me souffle où chercher. |
| Puzzle d'ombre | 3 | Trois fenêtres à tirer, tout est expliqué. |
| Écran rouge, Restore | 4 | « Cancel is not available. » Meilleur moment du jeu. |
| Éveil | 4 | « you did not click it. » Elle me rend mon geste. |
| Poursuite (3:38–4:57) | 3, puis **2** | 80 s dans le même vide violet. |
| Stop her / Cancel | 4 | Le bouton gris marche enfin. |
| Titre | 3 | Posé, peu animé. |
| Descente (5:03–5:21) | **2** | Rien à faire. **Je ferme.** |
| Arrivée | 2, puis 3 | Immobile, deux questions ; la main revient après environ 25 s. |
| Sortie de boot | 4 | La forêt s'ouvre, elle est belle. |
| Recall | 4 | « one half. not scared with me, you said. » |
| Retour à pied | 2 | Chemin inverse, rien de neuf. |
| Premier combat | 2 | Quatre secondes de clics. |
| Deuxième combat | **1** | Fondue en 5 à 7 s, sans savoir pourquoi. **Je ferme.** |
| Marche vers Scheduler | 2 | Je traverse, je ne cherche rien. |

La courbe monte sur les scènes écrites et retombe chaque fois qu'on me donne la main. C'est le pire sens possible.

---

## 3. Ce qui mérite de rester

1. **La menace par les règles de l'interface.** « Cancel is not available. », puis le même bouton gris qui cède au bout de la poursuite. Une règle posée, subie, puis cassée par moi.
2. **Le jeu se souvient de mes réponses.** « you said home. so i stayed there too. », et la réplique de Recall. C'est la seule preuve que MODE me regarde.
3. **La forêt comme lieu.** Arbres faits de fenêtres, abîme, ponts, colisée (photos `l/`). On la reconnaît sur une seule image.

---

## 4. Les problèmes de fond, du plus coûteux au moins coûteux

### 1. Le combat arrive sans avoir été appris, et il ne demande rien. **À refaire.**
- **Ce que je vis.** Une alerte, un écran rouge, je clique, c'est fini. Puis le suivant me tue.
- **Preuves.**
  - Le fonceur gagne son premier combat en 4 s à chaque partie, sans parer ni esquiver.
  - Règle : les Sentinelles tournent sans frapper pendant 12 s, ou jusqu'à mon premier coup (`GENTLE`, `game/fight.gd`).
  - Une seule ligne donne quatre commandes : « ZQSD: move SPACE: rush click: sword right click: shield ». `docs/DESIGN.md` §7 promet pourtant « un geste s'apprend à la fois ».
  - La poursuite enseigne un plongeon avec clic ou Espace ; en combat, clic devient l'épée et Espace la ruée. Épée et bouclier ne sont jamais vus avant.
- **Pourquoi c'est fondamental.** Le dilemme du bouclier (arrêter le coup ou arrêter la lumière) est tout l'intérêt du système, et le premier combat ne le pose jamais.
- **Direction.** L'épée et le bouclier se trouvent et servent à autre chose avant le premier ennemi. Le premier combat se gagne grâce au bouclier, contre une seule Sentinelle.

### 2. Aucun changement de lieu n'a de cause visible. **À refaire.**
- **Ce que je vis.** Bureau, vide, câbles, pluie bleue, forêt. Je subis une suite de fonds d'écran.
- **Preuves.**
  - En rafale, l'écran rouge grésille, puis elle est déjà au centre du vide. On ne la voit pas traverser la faille, alors que je viens de la dégager.
  - Le bandeau « Clear the rift. » reste affiché au début de la poursuite, alors que c'est fait.
  - L'arrivée, d'après la règle (`game/arrival.gd`) : 0,6 s de noir, puis environ 0,65 s de chute. Ma rafale commence quand elle est déjà au sol, et l'image ne bouge plus (`b3.png`).
  - Les moitiés ADDR et ESS tombent près d'elle (photos 65–67) : bon fil conducteur. Mais elles sortent de l'image sans atterrir, et une ligne de texte me dit qu'elles sont là.
  - Personne ne dit pourquoi il y a une forêt sous un bureau.
- **Pourquoi c'est fondamental.** Sans cause, la fuite n'est pas une aventure.
- **Direction.** Montrer chaque seuil : elle passe la faille, la forêt apparaît d'en haut pendant la chute, les deux moitiés se séparent au-dessus d'elle et je vois où chacune tombe. La carte serait alors expliquée sans un mot.

### 3. La première minute n'a aucun enjeu. **À refaire.**
- **Ce que je vis.** Lire, cliquer un dossier, trois fois.
- **Preuves.** De 0:23 à 1:22. Je peux ranger n'importe où, rien ne change à l'écran. La conséquence ne vient que plus tard, dans une réplique.
- **Pourquoi c'est fondamental.** C'est la minute où l'on décide de rester, et elle annonce un jeu de classement.
- **Direction.** Trois lettres, trois gestes différents, et chacune laisse une trace visible. MODE prend une initiative qui me gêne ou me fait rire : son désir doit se voir avant la lettre étrange.
- **[D]** DESIGN dit que « le début et sa durée plaisent » (cinquième essai). C'est une décision de Moussa ; elle me gêne, et son dernier retour semble la contredire.

### 4. Cent secondes de chute pour une seule image. **À refaire.**
- **Preuves.**
  - Poursuite, photos 54 à 60 : même vide presque noir, mêmes fenêtres qui montent.
  - Descente, photos 66 à 68 : presque la même image, lignes bleues et petits rectangles. 21 s (`FALLING := 21.0`), aucune décision.
  - Les parties suivent des tables fixes (« Rien n'est tiré au sort », `game/chase.gd`), et une faute ne fait rejouer que la partie en cours.
- **Ce qui marche.** Dans la dernière partie, briser une fenêtre rouge fait du bruit, passer par un trou est silencieux. C'est le seul vrai choix, et il arrive à la fin.
- **Direction.** Une poursuite deux fois plus courte, trois lieux reconnaissables, le choix bruit/silence dès le milieu. La descente doit être supprimée, ou devenir un moment où je fais quelque chose pour elle.

### 5. Bien jouer est puni, mal jouer n'apprend rien. **À refaire.**
- **Preuves.**
  - Une victoire facile monte la difficulté de deux ou trois crans. Le deuxième combat arrive 7 à 11 s après, avec jusqu'à quatre Sentinelles, et il est presque toujours perdu en 5 à 7 s.
  - La phrase « you made it look easy. he sent better ones » est bonne, mais j'ai gagné en cliquant : je n'ai rien prouvé.
  - Défaite : « She melted. / back to the last breakpoint ». Rien sur la cause, aucune nouvelle réplique, aucune scène.
- **Direction.** Monter selon les gestes maîtrisés, pas selon la vie restante. Une chute doit changer quelque chose : une phrase de ROGUE, une peur de MODE, un passage ouvert.
- **[D]** Moussa a demandé de garder ce niveau de danger. Je conteste la marche entre le premier et le deuxième combat, pas le niveau.

### 6. La forêt est belle et presque vide de raisons de chercher. **À refaire en partie.**
- **Preuves.**
  - Après le tutoriel, deux puzzles obligatoires (Recall, Scheduler), et la même idée : une fenêtre fait de l'ombre devant une lampe.
  - Le fonceur trouve 0 ou 1 trace, en 4:09 à 6:41 de jeu, et voit environ 400 cases sur 770 de la carte.
  - Le contenu existe : six programmes à arrêter, six traces, une cime, une corniche. Rien ne me fait dévier pour y aller.
- **Pourquoi c'est fondamental.** Un joueur distrait traverse le meilleur décor du jeu sans rien y découvrir.
- **Direction.** Mettre un de ces lieux sur le chemin obligé, avec une règle nouvelle. Arrêter un programme devrait être un dilemme que tout le monde rencontre.

### 7. Ce que les personnages savent n'a pas de source. **Retouche.**
- **Preuves.** À 1:52, la note dit déjà « its light made you forget. ask them to hide you ». Le premier effacement vu à l'écran est à 2:02. Rien ne montre comment elle le sait.
- **Direction.** Me montrer un premier petit oubli avant la note, que je remarque et pas elle.

### 8. La souris change de sens au moins trois fois. **Retouche lourde.**
- **Preuves.** Bureau : elle tire des fenêtres et appelle MODE. Chute : MODE la suit en continu. Forêt : elle appelle de nouveau. Combat : elle vise. L'aide de déplacement ne s'affiche que si la souris ne bouge pas.
- **Pourquoi c'est fondamental.** Je ne sais plus si je suis l'utilisateur ou MODE. Or c'est le sujet du jeu.
- **Direction.** Mettre en scène chaque passage de main : elle me demande de la guider, puis prend la main.
- **[D]** Les deux phases de contrôle et « les aides se taisent » sont des décisions de Moussa. Je garde la première ; la seconde me gêne ici.

### 9. Le combat se lit mal. **Retouche.**
- **Preuves.** Photo `f/021` : la Sentinelle est une fenêtre d'environ 70 px parmi des arbres en fenêtres, tous éclairés en rouge. Un bandeau couvre le haut de l'écran pendant 2,2 s.
- **Direction.** Vider le décor autour de l'ennemi et lui donner une silhouette qu'aucun arbre ne partage.

### 10. Le jeu m'explique ce que je viens de comprendre. **Retouche.**
- **Preuves.** « where did she hide the copy? » s'affiche alors qu'elle a dit « under the photo » 24 s plus tôt. « Its light makes her forget. » vient juste après qu'elle l'a dit. À l'inverse, énergie, batterie et programmes à arrêter ne m'ont pas paru clairs.
- **Direction.** Se taire sur l'histoire, parler sur les règles.

---

## Réponses courtes aux autres questions

- **Tactique la plus paresseuse.** Cliquer sur l'ennemi le plus proche : elle suffit au premier combat, puis échoue.
- **Fuir.** Mon fuyard tombe à chaque combat, en 6 à 17 s. Il ne cherche pas l'ombre : cela ne prouve pas qu'on ne peut pas se cacher.
- **Ce que chacun veut.** ROGUE : réparer. Très clair. MODE : sortir et retrouver l'adresse. Je le sais parce qu'elle le dit.
- **Réplique à garder.** « i kept them all. one said hello to me. » Juste derrière : « what is a mum? » et, chez MODE 3, « when it is dark in here, where do you go? ».
- **Réplique à couper.** « There is no way down. Please stop. » : ROGUE y perd son calme pour rien.
- **Ce que je veux savoir ensuite.** Qui a écrit la lettre mouillée, et ROGUE a-t-il raison ?
- **Scènes sans image forte : 8 sur 15 environ.** Installation, trois lettres, recherche de la copie, puzzle d'ombre, milieu de poursuite, descente, arrivée, premier combat.
- **Minutes de vrai jeu (supposé).** Moins de la moitié des six minutes d'ouverture. Dans la forêt, 21 à 60 s de combat par partie, en 4 à 11 combats.
- **Où est l'âme ?** Dans les textes et dans les boutons. Pas encore dans ce que je fais avec les mains.

---

## 5. Ce que je couperais

- Une des trois lettres, et deux pages de l'installation.
- La moitié de la poursuite, et la descente sous sa forme actuelle.
- Une des deux questions de l'arrivée.
- Le retour à pied après Recall.
- La ligne aux quatre commandes.
- Les bandeaux qui répètent MODE.

---

## 6. Ce que je n'ai pas pu juger

- **Le son et la musique.**
- **Les sensations** : poids des coups, souplesse, stress. Je n'ai pas tenu la souris.
- **La durée pour un humain.** Mes temps viennent de robots.
- **Scheduler, la porte, le colisée et le Gatekeeper.** Mon robot s'est bloqué devant Scheduler, en (6799, 2778) : une lampe barre le passage. Il faut sans doute déplacer la fenêtre voisine `reminder.eml` (supposé). C'est peut-être seulement mon robot ; à vérifier par un humain.
- **Recall sans la touche R.** Mon robot a pris la moitié, puis s'est arrêté à 263 px de l'entrée avec 1 d'énergie et sans message. À vérifier aussi.
- **La chute d'arrivée en images.** Je n'en connais que la règle.
- **L'œil qui suit la souris sur le bureau.** Non vérifié.
- **La cime et la corniche.** Vues en photo, pas jouées.

Aucun fichier du projet modifié, aucun commit. `records.json` est daté de 15:27:07, avant ma première photo (15:33:18), et tous mes scripts avaient la sauvegarde coupée.
