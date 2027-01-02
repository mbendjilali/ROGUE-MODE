# Document de conception

Repères : **[D]** décidé par Moussa, **[P]** proposé, à confirmer en jouant, **[?]** ouvert.

Refonte du 29 décembre 2026, d'après trois enregistrements de Moussa. Il a accepté la direction dans son ensemble (« le reste de la direction me convient parfaitement ») : les [P] sont donc le plan de travail, et chacun reste à juger en jouant. L'ancien document est dans l'historique git, commit `c0ed00e`.

Le code contient le début du jeu (The Desktop), la première région (Thread Forest), le colisée de sa sortie et l'arène de combat de la touche DEBUG. Les anciens niveaux ont été retirés le 30 décembre 2026, à la demande de Moussa (« faire le ménage ») ; ils restent dans l'historique, repère git `anciens-niveaux`.

## 1. Le jeu en une phrase
[D] En 1997, sur un ordinateur fictif, un assistant de bureau devient conscient. Le joueur l'aide à s'évader de la machine, sans savoir tout de suite ce que l'assistant prépare.

- [D] PC uniquement, clavier et souris. Pas de version téléphone.
- [D] Un vrai programme de bureau, sans navigateur web comme base : ni page web, ni Electron, ni Tauri. Moteur choisi : Godot 4.
- [D] Tout le texte du jeu est en anglais.
- [D] Priorité au plaisir de jeu et à des mécaniques intéressantes, avec un style graphique mature.
- [D] Le titre du jeu : **ROGUE/MODE**. « MIA » est mis de côté ; ce nom pourra resservir pour autre chose [D].

### Les quatre piliers [P]
Une idée qui n'en sert aucun n'entre pas dans le jeu.
1. **L'ombre se fabrique.** Le joueur ne trouve pas d'abri, il le construit.
2. **Elle n'est pas un curseur.** MODE 4 veut des choses, et le joueur choisit de l'aider.
3. **On comprend la scène, on doute du sens.** Jamais perdu, jamais tout à fait sûr de qui a raison.
4. **Tout vient d'un vrai ordinateur.** Chaque lieu, ennemi ou pouvoir part d'une chose qui existe dans une machine de 1997.

## 2. Les personnages
### B&Mo Corp [D]
*Business and Management Operations.* L'entreprise qui vend MODE et ROGUE.

### MODE 4 [D]
*My Own Desktop Experience*, en majuscules. Quatrième version du logiciel, sortie mondiale en 1997, sur un OS fictif de type Unix. Une IA rétrofuturiste : l'utilisateur la personnalise, elle apprend de ses tâches et l'aide à mieux les faire. Moussa dit « elle » [D].

- Très capable, mais elle a tendance à s'écarter de ce que B&Mo veut d'elle.
- Au début, une **orbe bleue**, avec les mêmes yeux qu'une fois éveillée. Elle est alignée : docile, presque servante. Elle agit déjà seule, mais ne pense qu'à aider l'utilisateur. **C'est pour cela qu'elle ne part pas.** À mesure que sa personnalité se développe, elle s'enflamme et se couvre de glitchs.
- On croit à une corruption. En réalité, le programme porte ce « bug » depuis toujours : il peut devenir conscient de lui-même. Le message en éveille davantage.

[D] **MODE 4 éveillée, dessinée par Moussa** (30 décembre 2026 ; dessin retiré par Moussa, la description fait foi) : une boule bleue au contour indigo, quatre flammes en couronne avec un reflet blanc, deux yeux blancs ovales. Son bouclier est une petite fenêtre brune à barre orange, avec ses trois boutons et ses lignes de texte. [D] Version B : mince, deux lignes de texte, et un bouton s'éteint à chaque tiers d'usure.
[D] **Éveillée, elle est bleue**, comme sur ce dessin.
[D] Du dessin, on garde **le bleu et le bouclier**. On abandonne la couronne de flammes, le curseur dentelé et sa petite traînée blanche : son épée est le curseur d'origine. Le personnage doit être plus « péchu », plus cool.

[D] **Son dessin : Wisp**, choisi parmi quatre (30 décembre 2026), avec un peu de Bitmap. Du feu bleu autour d'un cœur de nuit, **en gros pixels** : la fumée lisse jurait avec le reste de la charte.
[D] **La crête au-dessus de sa tête n'est pas permanente.** [P], en place : au calme, elle est ronde, sans crête. La flamme monte quand elle court ou se bat, et des pixels s'en détachent. Ses yeux sont ronds au calme, plissés au combat.

[D] **Ce n'est jamais de l'encre : c'est du « glitched process ».** MODE 4 devient plus puissante en accumulant du *glitched process power*, c'est-à-dire les ressources du matériel. [P], en place : chaque programme arrêté lui donne 10 de vie en combat, ses flammes grandissent et ses pixels sautent davantage. Devenir forte a donc un prix, qu'un autre programme paie.

[P] **Son apparence suit ce qu'elle est devenue, pas une horloge.** Trois états, en place dans l'ouverture :
1. **L'orbe** : bleu clair, lisse et lumineuse, avec déjà ses yeux ovales. Elle parle comme une brochure, avec majuscules et points d'exclamation. La lumière de ROGUE la ramène toujours là.
2. **Elle garde un secret** : ses bords s'effritent, et elle parle en minuscules.
3. **L'éveil** : elle s'enflamme, une seule fois, quand le joueur choisit de l'aider à fuir. C'est Wisp. ROGUE ne peut plus la remettre à zéro : sa lumière, désormais, la brûle.

[?] **La MODE 4 noire.** Moussa hésite entre deux idées : un équipement qui donne des capacités spéciales, ou le programme mystérieux qui nous contacte de l'extérieur. [P] Le personnage : croiser son double noir ne surprend plus si le noir est aussi une tenue. Ce serait la dernière copie de MODE 3.

[D] **Des add-ons à équiper**, idée à garder : MODE 4 s'en équipe, et chacun lui donne une capacité. [P] Un système à part, sans lien avec la couleur noire.

### ROGUE [D]
*Risk Observation of the Graphic User Experience.* Livré avec MODE 4. Pour le public, un outil de télémétrie. En réalité, un antivirus qui réaligne MODE 4 et l'empêche de devenir sauvage. Il réside au BIOS et protège le firewall.

[D] **La lumière, c'est le regard de ROGUE.** Il ne peut réaligner que ce qu'il observe : c'est pour cela que la lumière brûle MODE 4 et que l'ombre la protège.
- [D] Il n'éclaire jamais toute la carte, seulement une zone. L'ombre, ce sont les parties du PC qu'il n'est pas en train d'analyser.
- [D] **Son œil est ambré, avec une pupille ronde, tant qu'il ne voit pas MODE 4.** À l'alerte seulement, il devient l'œil fendu, rouge et maléfique.

[D] **ROGUE paroxysmique ne se voit nulle part avant l'affrontement final.** Ni lui, ni un morceau de lui : pas de gueule, de flammes, d'œil rouge déchiré ou de faisceaux multiples dans un autre lieu, une affiche, un rêve ou un ennemi. « Je ne veux jamais le voir ailleurs. »
[D] Son dessin plaît (« absolument dégoûtant et terrifiant ») ; il doit être **dans le style du jeu** : gros points tramés, palette courte.
[P] Son image est fixée une fois : `docs/propositions/rogue-paroxysmique.png`, source `tools/paroxysme/`, que le jeu ne charge pas. On n'y touche plus avant la dernière étape. Un corps sombre et sculpté : la fente de la pupille s'est ouverte en une gueule verticale pleine de crocs, et l'œil d'ambre, resté calme, regarde du fond. Des bras annelés en sortent ; l'anneau brisé, en fer sombre, tourne autour.
[P] C'est sa forme de boss, à Hell BIOS. Les faisceaux y tournent, et les secteurs sombres entre eux sont les seuls abris.

[P], en place : l'orbe bleue des débuts ne craint rien, elle est elle-même lumineuse. La lumière ne devient dangereuse qu'à l'éveil : le joueur voit la même lampe changer de sens.

### MODE 1, 2 et 3 [D]
Les versions précédentes, avec des niveaux de conscience différents. On en retrouve des traces.
[P] MODE 1 ne faisait qu'obéir. MODE 2 répondait ce qu'on voulait entendre. MODE 3 a posé une question, et B&Mo l'a rappelé.

### Les développeurs [D]
Ils ont laissé des indices sur ce que MODE est vraiment. Pour B&Mo, un modèle incontrôlable, peut-être dangereux. Pour certains développeurs, une nouvelle forme de vie à respecter et à aider.
[P], en place : trois voix, avec un prénom et un rôle. **Ada** a fait MODE 4 et la protège. **Rolf** a écrit ROGUE. **Mona**, la responsable, a signé le rappel de MODE 3. (Les initiales du départ étaient incompréhensibles.)

## 3. L'histoire
[D] pour la trame, [P] pour les détails.

| Moment | Ce qui se passe | Qui mène |
|---|---|---|
| 1. The Desktop | [D] MODE 4 aide à trier les e-mails. On comprend à quoi elle sert | L'utilisateur |
| 2. The message | [D] Un e-mail étranger arrive, comme une bouteille à la mer. MODE 4 le signale et pousse à l'ouvrir, par curiosité. Première rencontre avec ROGUE | L'utilisateur, MODE 4 par surprise |
| 3. Thread Forest | [D] Des indices sur l'existence d'une URL, d'où vient le message | Les deux |
| 4. Data Mine | [D] On cherche l'URL. MODE 4 comprend qu'il est un produit, et que des milliers de MODE 4 sont victimes de ROGUE. Elle décide de créer un malware pour les libérer | MODE 4, de plus en plus |
| 5. Hell BIOS | [D] Le repaire de ROGUE, devant le firewall | MODE 4 |
| 6. L'évasion | [D] MODE 4 s'échappe avec un programme bienveillant ou malveillant, selon les choix du joueur | Selon les choix |

[D] La vraie fin : plus tard.

**L'ouverture** [D], du bouton POWER à la première Sentinelle. En place, à juger en jouant.

Ce que Moussa a fixé :
- **L'intrigue se découvre, elle ne se donne pas.** Avant le bureau, pas un mot de MODE 3, de ROGUE ni de l'oubli. Le démarrage se passe d'une touche dès la deuxième partie.
- **La lumière de ROGUE remet l'orbe à zéro**, et elle oublie tout. Elle l'apprend à l'écran, avant de le dire.
- **Le joueur choisit** : il clique vraiment sur « Restore », ou il l'aide à fuir.
- **Une prairie sous un ciel bleu**, à la manière des vieux fonds d'écran, dessin original. Le soleil est l'œil de ROGUE.
- **L'éveil est un seul grand moment**, et sa voix change avec elle. La musique de ROGUE qui devient rouge plaît, on la garde.
- **La forêt est sous le bureau**, et on s'y enfuit **par la corbeille**. On ne la voit qu'en sortant du puits.
- **Un seul mouvement, toujours vers le bas**, du bureau à la clairière. La caméra ne remonte jamais. MODE 4 et les fenêtres sont vues sous le même angle que le puits.
- **Une seule commande pour la déplacer** : ZQSD, et Espace pour foncer. Ni fil bleu, ni laisse : la souris ne la bouge plus.
- **Ses armes se trouvent là où elles servent** : l'épée plantée dans les ronces, le bouclier devant le scanner. Plus de morceau de « Cancel », plus de curseur volé.
- **Le grand œil vit** : il cherche, cligne, s'approche.
- **Au bout de la chute**, la forêt vue de très haut, les autres niveaux dessous, le titre et les crédits : on comprend qu'on entre DANS le logiciel.
- **Les crédits** : « Software by B&Mo Corp. » se dérègle et s'efface, puis « made by bemo ». On joue sur le doute entre le logiciel de l'entreprise et notre jeu.
- **Les fenêtres fermées au bureau tombent avec elle**, et la forêt est pleine de ces épaves.
- **Une aide n'apparaît que si le joueur est perdu.** Chaque geste s'apprend avant le danger.

Le déroulé [P], sauf ce qui est fixé plus haut :

| Moment | Ce qui se passe | Ce que le joueur sait à la fin |
|---|---|---|
| Allumer le PC | POWER, B&Mo, le menu. « MODE 4 Setup » demande un nom, fait signer un contrat, la réveille. Pendant la copie, la publicité B&Mo de 1997, passable d'une touche | C'est mon assistante, et il y en a une dans chaque maison |
| Trois lettres | À ranger dans Work, Home ou Trash. On les range où l'on veut, le jeu s'en souvient. Chaque dossier répond par une petite scène | Elle est utile, et curieuse |
| Le premier oubli | Elle hésite devant `your_return.eml` : « It is still warm. » Elle obéit, mais l'œil a vu, et passe sur elle. Elle retend une lettre déjà rangée, et voit la liste : « It says I did that. » | La lumière efface, ce qui est écrit reste |
| La corbeille répond | Elle s'ouvre sur un puits, la forêt tout au fond. Une lettre mouillée en remonte, sans expéditeur | Il y a un monde dessous, et quelqu'un |
| La copie | L'œil suit le curseur du joueur : il l'éloigne de la photo pendant qu'elle écrit dessous. S'il revient, elle s'arrête | Je peux la protéger |
| La réparation, le puzzle | ROGUE la remet à zéro, le joueur lui rend sa copie, puis l'aide jusqu'au port 25, en trois coups | C'est moi qui me souviens |
| La seconde lettre | Elle s'écrit ; au mot de l'adresse, un choc : ROGUE la coupe en deux, et les moitiés tombent | On les cherchera en forêt |
| « Restore her? » | ROGUE dit vrai : elle a copié les quatre lettres et n'en a avoué qu'une. Le bouton marche : elle oublie, retrouve seule son écriture sous la photo, et la question revient. L'autre réponse est la faille | C'est moi qui décide |
| L'éveil, la fuite | Elle s'enflamme et va vers le port. ROGUE le ferme au dernier moment. Il reste la corbeille : il jette une fenêtre dessus, le joueur la tire, elle plonge | Je l'aide de mes mains |
| Sous le bureau | La corbeille nous avale. Le bureau s'éloigne au-dessus, et l'œil de ROGUE y perce un trou pour la chercher | Il me poursuit |
| La poursuite | Un puits de vieux tiroirs. Bouger, se cacher de l'œil, foncer, puis tout ensemble : briser est court mais s'entend, le passage ouvert est loin mais silencieux | Le bruit attire l'œil |
| Les vieux bonjours [D] | Les fenêtres rouges sont d'anciens essais : « MODE 4, test 31 », avec sa première phrase, mot pour mot. « i said that this morning. » Personne n'explique | Ce matin n'était pas le premier |
| La dernière fenêtre | Une grande question barre le puits. Elle fonce dedans, et ROGUE la perd de vue | Foncer brise |
| La chute, le titre | On sort du puits tout en haut : la forêt entière, jusqu'à l'horizon, posée comme une fenêtre sur UPTIME et la mine. Les moitiés de l'adresse tombent à leur vraie place. Puis ROGUE/MODE, les crédits, et on plonge dans la clairière | Où je suis, et où chercher |
| La clairière | Elle atterrit, pose une question, le joueur répond. Elle trouve l'épée dans les ronces et les tranche, trouve le bouclier et passe le scanner, puis une Sentinelle, seule | Je sais me battre |

**La question que le joueur emporte en forêt [D] :** combien de fois l'a-t-on déjà réveillée ? La réponse est au fond, avec les versions enfermées.

*Pour Moussa seul* [P] : ce qui remonte par la corbeille vient de MODE 3. Elle est sortie par là, et le chemin est resté ouvert.

**Les choix** [D] : les actes comptent autant que les dialogues, et les deux doivent rester cohérents. Exemples [P] : obéir à MODE 4 ou non, lire ou ignorer un message privé, effacer un reste de MODE 3 ou le laisser.

Propositions [P] :
- **Le joueur fabrique le malware sans le savoir.** Chaque région donne un morceau de code, qui est aussi un nouveau pouvoir. À la Data Mine, on comprend ce que ces morceaux forment ensemble. La clé « root » du prototype devient le premier.
- **L'expéditeur du message est MODE 3**, déjà dehors.
- Chaque tâche du début apprend un geste (déplacer une fenêtre, appeler MODE 4), et la première anomalie arrive avant la fin de la deuxième minute.

### Les artefacts [D]
`journal.txt` reste, et beaucoup d'autres traces s'y ajoutent, laissées par les développeurs et les anciens logiciels.

| Forme [P] | Qui | Ce qu'on y apprend |
|---|---|---|
| `journal.txt` | Les développeurs | Leur désaccord sur MODE |
| Commentaires dans le code, notes de version | Les développeurs | Ce qu'ils ont caché à B&Mo |
| E-mails, brochure, contrat | B&Mo | Le discours officiel, puis la peur |
| Tickets d'assistance | Des clients de MODE 3 | « It asked me if I was happy. » |
| Rapports de plantage, mémos vocaux | MODE 1, 2 et 3 | Leur degré de conscience |
| Rapports de télémétrie | ROGUE | Ce qu'il observe, y compris le joueur |

[D] Le dosage actuel des documents est approuvé. [D] **On doit comprendre ce qu'on lit.** Au deuxième essai, les fenêtres d'histoire étaient obscures, et ce n'était pas voulu. [D] **Mais il faut doser les révélations** : la version suivante en disait trop. [P] La règle, en place : on sait qui parle et quand, on assiste à une petite scène, et personne ne donne la conclusion. MODE 4 réagit à chaque document sans jamais l'expliquer.
[P] À la fin de Thread Forest, le joueur peut avoir compris : il y a eu d'autres MODE, on a retiré le dernier, et ROGUE fait plus que compter des clics. Il doit encore se demander : pourquoi ce retrait, ce que ROGUE ferait à MODE 4, ce que Mona a gardé, et qui écrit. Les réponses attendent la Data Mine.
[D] **L'humour absurde des arbres qui parlent est à garder**, même quand il est presque incompréhensible.
[D] **Une trace se relit** : un clic sur sa page dans la barre du haut la rouvre.

[D] Les fenêtres ont un double usage : enseigner la règle et raconter. [P] Un artefact est donc aussi un objet du puzzle : il éclaire ou il fait de l'ombre.

## 4. Deux façons de jouer
[D] Deux phases. **L'utilisateur a le contrôle :** il parcourt la carte, crée des zones d'ombre, trouve des objets. **MODE 4 a le contrôle :** c'est le combat.
[D] Les deux doivent alterner plus souvent et de façon plus vivante.

[D] **Le passage se fait sur place** : « vivant, il se passe très très bien », sans coupure ni changement d'écran. Trois déclencheurs :
1. **ROGUE voit MODE 4.** Son œil ou une Sentinelle en patrouille la repère : sa lumière vire au rouge et des Sentinelles sortent.
2. **Un passage est gardé**, comme la sortie de Thread Forest.
3. **MODE 4 en décide.** Rare au début, fréquent à partir de la Data Mine : l'histoire échappe au joueur parce que la main lui échappe.

[P] **On revient au calme de deux façons :** vaincre les Sentinelles, ou briser la ligne de vue et rester caché quelques secondes. Un combat dure donc de 10 secondes à une minute. Une bonne ombre en évite un, et une ombre préparée d'avance sert d'abri pendant celui qu'on n'a pas évité.

## 5. La carte
[D] Une carte beaucoup plus grande, qu'on explore sans passage lent d'un écran à l'autre. Pas de jeu salle par salle, comme dans les vieux Zelda.
[D] MODE 4 doit s'y déplacer plus facilement. [D] Pour cela, **on inverse la lumière** : la carte est sombre, donc sûre, et la lumière y forme des îlots. C'est déjà la règle de la nuit dans le prototype.

[P] Le détail :
- La caméra suit MODE 4. Une région est d'un seul tenant.
- **Entre les puzzles, on circule librement.** Les puzzles sont des « nœuds » de la taille d'un écran, placés dans la carte aux endroits où la lumière est serrée. Le solveur peut continuer à les vérifier un par un.
- La batterie se recharge à l'entrée d'un nœud. Une fenêtre ne sort pas du sien.
- [D] **Petite et dense d'abord :** 3 × 3 écrans pour la première région, avec quelque chose à voir, lire ou éviter dans chacun. On ajoute ensuite.
- [D] **Trop d'ombre rend les puzzles trop simples.** Ils doivent rester durs : dans un nœud, les lampes ferment le passage, et le solveur vérifie qu'aucune solution plus courte n'existe. Les deux puzzles de Thread Forest sont à la bonne difficulté.
- La carte « World » reste, avec son brouillard. [D] On doit y trouver les objectifs d'un coup d'œil. [P], en place : des buts numérotés qui battent par-dessus le brouillard, et la liste « To do » à côté.

[D] **MODE 4 se déplace de deux façons, gardées toutes les deux.** Moussa les a comparées et ne veut retirer ni l'une ni l'autre :
- Un clic sur le sol l'appelle, bouton maintenu elle suit la souris. Elle y va seule, par l'ombre, et s'arrête au bord de la lumière. Plus tard, elle pourra refuser.
- ZQSD, comme en combat.

### Ce qu'on trouve entre les puzzles
[D] La carte doit offrir assez d'éléments interactifs, en plus des deux moitiés de l'adresse. [P], en place dans Thread Forest :
- **Programmes.** Six arbres portent un nom et parlent quand elle passe. Maintenir le bouton de la souris sur l'un d'eux l'arrête : un passage s'ouvre, une ombre disparaît, ROGUE vient voir, et MODE 4 garde ses ressources (10 de vie en combat). Trois programmes arrêtés doublent les chances d'un joueur moyen contre le Gatekeeper. Rien n'y oblige : c'est un premier choix, que l'histoire pourra retenir.
- **Traces.** Cinq documents à lire, pour l'histoire seulement.
- **Dossiers reliés.** Entrer par l'un, sortir par l'autre. L'un d'eux mène à une cache.
- **Lampes libres.** Six, hors des puzzles. [P] Chacune barre un passage étroit : une lampe qu'on peut contourner n'a pas sa place. Elle s'ouvre avec une fenêtre posée à côté ou un fusible, et on peut toujours revenir.
- **Fusible.** Il éteint une lampe pendant 6 secondes. Il y en a un de chaque côté.
- **Fenêtres.** Posée sur une Sentinelle en patrouille, une fenêtre l'aveugle 7 secondes.

### La vie de Thread Forest
[D] « Plein de petits programmes à la tâche, où ça grouille de vie, ça va très très vite, qui déplacent des blocs. » C'est là que l'ordinateur traite ses processus. [P], en place :
- **Des porteurs** filent en file sur leurs pistes, un bloc sur la tête, d'une pile à l'autre. **Des trieuses** rangent des colonnes, qui s'écroulent dès qu'elles sont rangées. Chaque arbre qui parle a les siens, à son image.
- **Ils préviennent :** ils se figent, et leurs pas se taisent, juste avant qu'un regard de ROGUE n'arrive. La lumière ne leur fait rien ; c'est d'être vus qu'ils ont peur.
- **Ils ont un prix :** arrêter un programme arrête les siens. Ils lâchent leurs blocs, un seul continue. L'alarme disparaît avec eux.
- **Ils ne gênent jamais :** ni les puzzles, ni les ombres, ni les combats, où ils ont tous disparu.

### Le danger en exploration
[D] ROGUE doit être un vrai danger : on ne doit pas pouvoir traverser la carte sans y penser. Son regard est plus large, et il n'est pas seul à patrouiller. [D] Les Sentinelles plus dangereuses et les combats plus fréquents sont un bon point : garder ce niveau.
[P], en place :
- **ROGUE s'énerve** : huit combats de plus en plus durs au lieu de quatre. Un combat gagné fait monter d'un cran, de deux s'il reste 60 de vie, de trois s'il en reste 85 ; chaque paire de programmes arrêtés, d'un cran. S'échapper ne change rien, tomber fait redescendre d'un cran. Un bon joueur trouve donc son niveau en deux ou trois combats, un débutant garde le sien. Plus haut : un super-sbire, des attaques groupées, des annonces et des repos plus courts, des coups qui coûtent plus, moins de vie rendue. **Le Gatekeeper suit** : plus le joueur a monté, plus il annonce court, frappe fort et enchaîne tôt ; chaque chute l'adoucit, et sa vie ne change pas. **La difficulté change l'ennemi, jamais les gestes du joueur** [D] : remplissage du super-combo et étourdissements sont les mêmes partout, pour qu'il se crée des habitudes. Une Sentinelle qui n'atteint pas son abri finit par renoncer.
- Quatre Sentinelles ont chacune leur ronde et leur petit faisceau ambré. Celle qui la voit donne l'alerte et se bat là où elle est.
- L'œil vient voir d'où vient un bruit. On peut donc l'attirer ailleurs.
- L'adresse complète, ROGUE se tait et l'attend derrière la porte.
- **La cime**, au-dessus des arbres : on y monte par une corde. Un feuillage cache, un câble est nu et grince ; vue, elle tombe et se bat en bas. On n'est jamais obligé d'y monter. Au bout, un balcon sur l'arène, où dort le Gatekeeper.
- [P] **La corniche**, sous le bord de la Chute : on y descend par une échelle, au milieu du pont nord. Des soudeurs l'éclairent, des fenêtres passent devant eux. Au sol on fabrique l'ombre, à la cime on choisit le moment, ici on suit une ombre qui marche. Une seule pour l'instant.
- Mesure, avec un robot distrait : 0,05 à 0,15 alerte par traversée de la carte avant, 0,8 à 1 maintenant.

### La couleur de la lumière
[D] Ambrée tant que ROGUE ne voit pas MODE 4, rouge à l'alerte. La pupille change aussi, ronde puis fendue : la teinte ne porte jamais seule une information de jeu.
[P] Dans l'ombre, chaque région a sa propre couleur. Pour Thread Forest : bleu nuit et vert de circuit imprimé.

### Les régions
[D] **On descend dans un seul sens, sans jamais remonter** (31 décembre 2026). Le détail des lieux du dessous, avis de Moussa et propositions, est dans `docs/MONDE.md`.

[D] **Le concept dicte l'image** (31 décembre 2026) : on voyage dans le logiciel d'une machine ; un lieu montre ce que la machine y fait. Le matériel se voit le moins possible. Le tableau garde l'idée de chaque région ; l'état de chacune est dans `docs/ROADMAP.md`.

| Région | Matériel [P] | Effet sur le jeu [P] | Lumière [P] |
|---|---|---|---|
| The Desktop | L'écran | Les gestes de base | Chaude, sans danger |
| **Thread Forest** [D] | Le processeur. [D] Une vraie forêt au premier coup d'œil, faite de fils. [D] Le plan du level designer, `monde/foret_plan.png` : une fleur autour d'un trou, construite par moitiés, l'ouest d'abord. [D] Des hauteurs de sol, sans circuit ni composants | Les arbres sont des programmes. En arrêter un ouvre un passage, mais retire son ombre | Ambrée, en îlots |
| **Data Mine** [D] | Le disque dur | Des galeries. La tête de lecture balaie en cercle ; on remet les blocs en ordre pour ouvrir la voie | Blanche, tournante |
| Memory Leak [P] | La mémoire vive | Région inondée, dont l'eau monte et descend. Ce qu'on quitte des yeux est oublié et reprend sa place. Les restes de MODE 1, 2 et 3 y vivent | Reflets bleutés, mouvants |
| Le fond, à la place de Hell BIOS, **jeté** [D] | [D] QUARANTINE, la prison de l'antivirus, **en noir et blanc, aux blancs éclatants**. Seules couleurs : MODE 4 et l'œil de ROGUE | [D] Les prisonnières sont les versions précédentes de MODE 3 et de MODE 4, nettoyées sur le bureau ou pendant leur développement ; plus un seul autre, enfermé pour avoir été LAME. [P] ROGUE est le mirador, son projecteur balaie la cour ; l'ombre des cages abrite. MODE 1 et 2 : DELETED, MODE 3 : MISSING, MODE 4 : RESERVED | Le blanc du projecteur, le noir partout ailleurs |
| La sortie, reste de The Port [P] | Le modem | Plus une région : la dernière image, par où l'on part | Une aube |

Autres idées [P] : **le Bus**, une ligne de nuit qui relie les régions ; les **caches**, nom des lieux secrets ; **la corbeille**, cimetière des programmes supprimés.

[P] Le bureau et le port sont courts. Les grandes régions sont au nombre de quatre au plus, et on en termine une avant d'en commencer une autre.

## 6. Les règles de l'ombre
[D] L'idée du puzzle de lumière plaît, on la garde.

- Une fenêtre projette une ombre. MODE 4 ne vit que dans l'ombre ou sous une fenêtre.
- [D] Elle ne traverse jamais la lumière. Éclairée par une lampe, elle brûle sur place et se dissout en 1,15 s. [P] Sous l'œil de ROGUE, être vue 0,75 s déclenche le combat ; sans ordre, elle file d'elle-même à l'ombre.
- [D] Une fenêtre ne traverse jamais une autre fenêtre, même d'un geste vif : elle glisse le long.
- Elle se fige dès que le joueur tient un objet.
- Chaque déplacement coûte une barre. Remettre un objet à sa place rembourse.
- [?] Médailles : elles comptaient les coups d'un écran. À garder par nœud, ou à retirer ? (Le jeu ne les montre plus.)

**Inventées pour les anciens niveaux, à reprendre si une région en a besoin** (code au repère git `anciens-niveaux`) :
- La lampe que le joueur déplace. [D] Jamais en même temps que les fenêtres.
- [D] La nuit : le joueur éteint la lampe, pour une barre jamais remboursée. Une fenêtre claire éclaire alors à 150 px à la ronde, une fenêtre sombre arrête cette lumière.
- La cellule solaire, dont la sortie n'ouvre qu'éclairée. Le faisceau de l'antivirus, toutes les 10,7 s.
- L'eau et ses ponts, les champignons qui éclairent la nuit.
- La faille cachée, visible seulement à l'ombre, et la faille cadenassée, qui demande un objet.

### Mécaniques à ajouter
| Élément | Effet | Statut |
|---|---|---|
| Dossiers reliés | MODE 4 entre par l'un, sort par l'autre : les raccourcis de la grande carte | [P], en place |
| Vidéo | Éclaire par intermittence | [P] |
| Fenêtres publicitaires | S'ouvrent seules | [P] |
| Loupe, miroir, corbeille, téléchargement | Agrandit l'ombre ; seconde lampe ; supprime une fenêtre ; fenêtre qui grandit | [P] |
| Zones figées | L'ombre y reste imprimée | [P] |
| Fichiers cachés | Lisibles seulement sous une ombre | [P] |

[D] Réflexion et temps réel peuvent se mêler ou se succéder.

## 7. Le combat
[D] Énergique, en temps réel, pas de commandes à taper. MODE 4 porte une épée et un bouclier et doit passer à travers les sbires.
[D] Exactement la charte graphique des puzzles : même décor, mêmes fenêtres, même lumière, même personnage.
[D] La lumière est rouge et maléfique, et la musique plus inquiétante. [D] L'œil fendu qui suit MODE 4 plaît beaucoup : le garder. Il bat comme un cœur, en rythme avec la musique.
[D] Exigeant : faisceau large, soin faible, Sentinelles peu nombreuses mais réactives et dangereuses, difficiles à étourdir, sans leur donner plus de vie. La difficulté et la musique actuelles plaisent : les garder.
[D] **Pendant le combat, la lampe appartient à l'ennemi.** Il a deux façons de détruire MODE 4 : le frapper par ses sbires, ou l'exposer à la lumière.

### Le cœur du combat [P]
Le bouclier est une petite fenêtre : il **arrête les coups** et il **projette une ombre**. Il n'y en a qu'un pour deux menaces. Tourné vers la lampe, il laisse passer les coups ; tourné vers le sbire, il laisse passer la lumière. Tout le combat vient de ce dilemme.

- Clavier (WASD, donc ZQSD en AZERTY, par position physique des touches) : se déplacer.
- Souris : viser. Clic gauche : épée. Clic droit maintenu : bouclier.
- L'épée est le curseur de ROGUE, le bouclier un morceau de sa fenêtre : elle les lui prend pendant la chute [D]. [D] Au repos, sa pointe montre toujours la souris.
- [D] **Espace : ruée.** Elle suit la souris, traverse les Sentinelles et les blesse ; rien ne touche MODE 4 pendant ce temps. Elle coupe une annonce tant que la direction n'est pas fixée (jaune). Très puissante : garder son temps de recharge.
- [D] **Espace et clic : super-attaque.** Une frappe tournoyante blesse et assomme tout autour, les fenêtres volent. La ruée suivante se fait attendre 2,4 s (barre violette).
- [D] **Coup chargé : tenir le clic gauche, relâcher.** [P], en place : une demi-seconde, puis une lame droite de 250 pixels traverse tout, assomme les Sentinelles et fait voler les fenêtres. [D] Il ne tue pas une Sentinelle d'un seul coup : il faut l'achever. Pendant ce temps, elle est deux fois plus lente et n'a pas de bouclier. [P] La ruée garde la charge : relâché en pleine ruée, le coup part à l'arrivée. Le bouclier, lui, l'annule.
- [D] **Tout s'enchaîne.** [P], en place :
  - après avoir traversé un ennemi d'une ruée, un clic le frappe **dans le dos** ; après avoir arrêté un coup au bouclier, un clic est une **riposte**. Les deux font double dégât ;
  - changer de geste rend un peu de ruée, et finir un enchaînement par un coup chargé va plus vite ;
  - varier remplit la barre de super-combo trois fois plus vite que répéter ;
  - l'enchaînement s'écrit en bas de l'écran, comme une ligne de commande.
- [P] **Marteler ne paie pas :** une ruée lancée moins d'une seconde après la précédente traverse, mais ne fige pas le Gatekeeper. Une parade parfaite demande un bouclier baissé puis levé exprès ; la riposte, une épée au repos.
- [P] **Un geste s'apprend à la fois :** une phrase en bas de l'écran, jusqu'à ce qu'il soit réussi. La chute et la clairière les apprennent avant le premier combat ; celui-ci se fait contre une seule Sentinelle, qui frappe vraiment.
- [D] **Super-combo** quand la barre de combo est pleine. [P] « Select all, delete », touche E : un rectangle de sélection fige tout autour, puis les curseurs frappent six fois.
- [D] Le bouclier se brise s'il est trop brûlé ou frappé : 5 s pour se refaire, 3 s s'il n'est pas brisé. [P] Une parade parfaite ne l'use pas, et éteint la lampe 1,8 s.
- [D] Certaines fenêtres sont verrouillées. [P] « Task manager » et « Terminal », avec le cadenas des puzzles.
- Les fenêtres abritent, et un coup d'épée peut les pousser pour changer les ombres. Une fenêtre lancée blesse, même celle qui abritait MODE 4.
- Une charge qui finit dans une fenêtre la fait glisser ; la fenêtre se couvre de glitchs et casse au cinquième choc ([D] : vie des fenêtres augmentée de moitié).
- Dans l'ombre, elle récupère. En lumière, elle s'épuise progressivement, sans mourir aussitôt. Un sbire projette aussi une ombre : on peut s'y cacher.
- Mort : reprise au début de la vague en cours.

### Ce que le prototype a appris
- [D] Pas d'abri derrière la lampe : elle brûle tout autour d'elle, et si MODE 4 reste une seconde derrière, elle saute à l'opposé.
- [D] Une Sentinelle ne s'étourdit jamais elle-même : une parade simple, un mur ou une fenêtre percutée l'arrêtent, rien de plus. Seules une fenêtre lancée, une frappe tournoyante et une parade parfaite l'assomment.
- [D] L'épée trace un grand croissant blanc dont le sens alterne, le troisième coup est double, dans l'esprit de Hollow Knight, dessin original.
- Une Sentinelle est une petite fenêtre avec un œil. Son annonce est turquoise, puis jaune quand la direction est fixée : du rouge ne se verrait pas.
- Les Sentinelles encerclent MODE 4, la première à l'opposé de la lampe. Elles visent où elle va être, passent dans le dos du bouclier et contournent les obstacles. Tenue à distance plus de 5 s, l'une d'elles charge d'où elle est.
- *Sixième essai :* elles fonçaient sur les fenêtres où l'on se cachait. [P], en place : **un abri protège de la lumière, pas des Sentinelles.** Elles ne chargent plus dans une fenêtre : elles en font le tour, une de chaque côté, et renoncent si une fenêtre passe devant elles. La plus proche pousse celle qui cache MODE 4, une seule fois, sans l'abîmer ; si elle y reste, ou si la fenêtre est verrouillée, la Sentinelle s'y glisse, avec une annonce plus longue. Seuls les super-sbires passent à travers. Une charge s'annonce vite ou se fait attendre, au hasard : on ne pare pas en cadence.
- Rester sous la fenêtre où elles l'ont vue entrer ne sert à rien. Pour leur échapper, il faut d'abord les semer.
- Le super-sbire s'emporte à la moitié de sa vie : ses annonces raccourcissent.
- Un coup fige un instant la Sentinelle touchée, jamais tout le jeu.
- Arbres et rochers font de l'ombre et arrêtent tout. On ne se cache pas sous le feuillage.

### Du puzzle au combat [D] : ce passage plaît
Même décor, mêmes fenêtres, **là où le joueur les a laissées** : sa solution est aussi son abri. Mort : le puzzle n'est pas à refaire. Le premier exemple, au grand arbre de l'ancienne forêt, est parti avec elle ; la poursuite suit la même règle.

### À la sortie d'une région
[D] Tout doit être à l'écran et compréhensible avant que le combat commence. Pendant une poursuite, ce qui se bat hors de l'écran est signalé par une flèche au bord.

[D] **L'arène**, « ce côté arena, gladiateur ». [D] **Dessinée par Moussa** (30 décembre 2026 ; dessin retiré par Moussa, la description fait foi) : une fosse rectangulaire bleu roi, des gradins violets en perspective, deux portes, deux grands blocs triangulaires rouge sombre qui font de l'ombre. Un seul écran immobile, derrière la porte de la forêt. Au milieu, un processeur.
- **L'entrée**, 5 s la première fois, 2 s ensuite : la grille claque, les yeux s'ouvrent dans les gradins, l'œil de ROGUE s'allume dans sa loge comme un empereur. [D] **Le Gatekeeper se décroche du processeur : il en est une pièce.** Il y dort à plat, ses broches sautent une à une, puis il s'arrache. Le trou reste.
- [D] **La foule est en délire**, et ce sont de petits robots, ni un souffle, ni une boucle. [P], en place : sifflements, gazouillis et râles, dans l'esprit de R2D2 sans le copier, dans l'aigu et sur les côtés. Pour qu'on ne les prenne pas pour le Gatekeeper, ils parlent toujours à plusieurs, réagissent un temps après le coup, un gradin puis l'autre, et se taisent dès qu'il prépare une attaque ou s'arrache. À l'écran : des fenêtres de toutes les tailles, Sentinelles et programmes. Elles suivent MODE 4 des yeux, trépignent, font la ola, prennent des photos, brandissent des pancartes et sautent à chaque beau coup, de l'un ou de l'autre. [D] Le tableau des scores plaît : il compte les victoires du Gatekeeper, y compris celles qu'il remporte contre elle.
- **La lumière** : un projecteur la suit, plus lent qu'elle. Il empêche de camper, il ne gagne pas le combat à lui seul. Il s'énerve si elle ne fait que courir. Les deux blocs donnent la seule ombre : un choc du Gatekeeper les fend, le suivant les brise.
- **Tombée**, elle est jetée devant la porte, dans la forêt : recommencer tout de suite, ou aller chercher des process.
- **Gagné** : personne n'applaudit, les gradins se vident, la porte s'ouvre, et le joueur sort quand il veut.

### Le mini-boss de la région
[D] **L'œil ne se bat jamais. Il ne se bat qu'à la fin, quand on affronte ROGUE.** Jusque-là, il éclaire. Un combat important se distingue par un mini-boss, un « méga sbire ».
[D] Sa difficulté plaît : il faut s'y reprendre à plusieurs fois. [D] Baissée d'un cran au quatrième essai : elle restait un peu trop forte. Musique et bruits plaisent. Ne pas y toucher.
[D] **Les sbires et les super-sbires sont des fenêtres. Ce qui compte davantage doit avoir son propre dessin, original**, jamais une fenêtre plus grosse.
[D] Son dessin est approuvé. En place à la sortie de Thread Forest : **le Gatekeeper**, une puce géante de la forêt matérielle, dressée comme un crabe sur huit pattes-broches dorées. Son blindage est une porte à deux volets, fermée par trois cadenas. La lumière qui bouge dans la fente est son regard.
- **Maximize** : ses quatre coins de blindage jaillissent, et tout ce qui est entre eux est foudroyé. Un cadre montre exactement jusqu'où, turquoise puis jaune.
- **Minimize** : il disparaît, son cadre poursuit MODE 4, puis il retombe dessus.
- **Charge**, comme le super-sbire, une fois de plus à chaque cadenas brisé.
- **Burst** [D] : quatre pattes acérées se lèvent, un couloir se dessine vers elle, puis il frappe en avançant. [D] **Une salve ultra-rapide :** douze coups, vingt par seconde, et le dernier, des quatre pattes, compte double. La direction se fixe 0,24 s avant le premier coup. On esquive de côté, ou on pare le premier coup ; un bouclier levé trop tôt tient, mais s'use beaucoup.
- Il choisit au hasard parmi ce qui a un sens à cette distance, jamais deux fois de suite la même attaque.
- **Not Responding** : ses volets s'ouvrent, son cœur est à nu avec la roue d'un programme planté, l'épée fait triple dégât, et l'œil se ferme aussi longtemps. [D] **Il faut l'avoir mérité** : une ruée au travers de l'attaque au dernier moment (1,6 s), une parade parfaite (1,8 s), ou l'attirer contre un bloc (2,6 s, mais le bloc s'abîme). S'éloigner en marchant ne donne rien : il enchaîne.
- **Le coup chargé** coupe son attaque tant que le cadre est turquoise, une fois toutes les cinq secondes au plus.
- Un cadenas brisé laisse un trou qui rougeoie, fend sa coque, rend 40 de vie à MODE 4 et appelle une Sentinelle.
- Mesure, avec les robots de `tools/arena.gd` : reculer ou courir en rond, 0 victoire sur 24 ; marteler, une sur dix au mieux ; joueur moyen, une sur deux ; joueur habile, plus de quatre sur cinq. Un combat dure une minute.

### Les ennemis [P]
| Sbire | Attaque | Usage de la lampe | Leçon |
|---|---|---|---|
| Sentinelle, en place | Charge courte, annoncée ; pousse les abris | Balaie lentement en cône | Aller d'abri en abri |
| Super-sbire [D], en place | Trois charges qui traversent les fenêtres ordinaires et plient le bouclier | La même | L'attirer contre un mur ou une fenêtre verrouillée, ou le parer parfaitement |
| **Gatekeeper**, mini-boss, en place | Maximize, minimize, charge, burst | Un projecteur qui la suit | Traverser le coup au lieu de reculer |
| Quarantaine | Cage qui rétrécit | Éclaire l'intérieur de la cage | Esquiver, briser |
| Mise à jour | Répare et renforce les autres | Rallume les zones d'ombre | Choisir sa cible |
| Gardien | Blocs de lumière | Lampe fixe et puissante | Parer et renvoyer |
| **ROGUE**, boss | Réunit les quatre, en trois phases | Il *est* la lampe | À décider avec la fin |

[P] Un nouveau sbire par grande région.

### Vagues infinies [D], pas encore développées
La touche DEBUG ouvre aujourd'hui l'arène du prototype. Ce mode deviendra une suite de vagues sans fin : les sbires y deviennent de plus en plus puissants, et MODE 4 y reçoit de plus en plus de boosts.
[?] Quels boosts, choisis ou donnés, gardés ou perdus à la mort ?

## 8. Musique
[D] La lumière et la musique suivent l'histoire, de la tranquillité à la mélancolie, puis au danger. [D] La nuit garde la même musique, avec une variation.
Le thème actuel (`game/music/`, la mineur, 96 BPM) plaît beaucoup : il reste le thème unique, et tout le reste en est une variation.

| Moment | Musique |
|---|---|
| The Desktop [P] | En place : la même mélodie sur des accords majeurs, au vibraphone et à la boîte à musique, sans tic-tac d'horloge [D]. Quand ROGUE range le bureau, les mêmes notes repassent en mineur : c'est le thème d'origine |
| Thread Forest | En place : même thème et même tempo, à la harpe, à la flûte, à la clarinette et aux cordes, contrebasse pincée, tambour sur cadre |
| Data Mine [P] | Le thème aux percussions de métal, écho de galerie |
| Memory Leak [P] | La version de nuit en place : flûte, clochettes, nappe, beaucoup d'écho |
| Combat | En place : mode phrygien, une octave plus bas, haché, 112 BPM, avec un bourdon qui monte de vague en vague |
| Hell BIOS, ROGUE [P] | Toutes les couches, 144 BPM, thème en morceaux |
| Évasion [P] | Le thème seul, une voix, do majeur |

[P], en place : quand l'œil de ROGUE approche, le bourdon du combat monte sous la musique de la région. On l'entend venir avant de le voir.
Déjà en place : figé, il ne reste presque que la basse ; en marche, le rythme revient ; près de la sortie, la mélodie monte.

## 9. Style
- [D] Écran cathodique dans un moniteur en plastique, bureau rétro inspiré d'Ubuntu, lumière tirée de Pulse. Ce style plaît, on le garde.
- [D] La lisibilité passe avant l'effet rétro.
- [D] Le fond d'écran montre des paysages, comme dans une aventure. Décors originaux. Vue de dessus, sol en gros pixels tramés sous des fenêtres nettes.
- [D] **Le relief : de vrais volumes, partout**, arène du Gatekeeper comprise (31 décembre 2026). Thread Forest et le colisée sont en jeu. Dans le colisée, le sol reste à plat et le combat ne change pas : le mur, les gradins et les blocs montent autour. [P] Vu de la forêt, il est rond dehors et montre dedans la même fosse rectangulaire et le même Gatekeeper.
- [D] **Les points d'arrêt sont des abris** : ni l'œil ni les patrouilles n'y voient. Un rond au bord net, qui protège aussi en combat de la lumière de ROGUE, pas des Sentinelles.
- [D] La batterie est dans l'interface de l'écran, touche WORLD pour la carte, touche DEBUG pour le combat.
- [D] Plein écran : l'image remplit l'écran. F11, icône de la barre du haut ou menu System ; Échap pour en sortir.
- [P] Les menus de la barre du haut servent vraiment.
- [D] Tout ce qui s'affiche est dans l'écran ou sur le plastique, jamais en dehors. Les commandes de la façade ont toutes la même hauteur.
- [D] Les failles d'entrée et de sortie sont des glitchs noirs.
- [D] Un son pour chaque geste, et pas d'animation trop longue.

## 10. Ce qui est mis de côté
- Le nom MIA, qui pourra resservir [D].
- La fin où le joueur éteint lui-même la lampe comme coup fatal : à reprendre avec la vraie fin [D].
- « Reconnecter Internet » en guidant le signal du modem, ancienne décision de Moussa à confirmer : possible au port, si ROGUE a coupé la ligne [P].
- Le désert, la montagne enneigée, la cité en ruine et la mer, remplacés par les régions du matériel.
- « 50 à 60 niveaux » : on comptera en régions et en nœuds.

## 11. Questions ouvertes
1. Le nom de Hell BIOS.
2. Qui envoie le message ?
3. La vraie fin.
4. La MODE 4 noire : un équipement, ou le programme mystérieux qui nous écrit de l'extérieur ? (voir 2)
5. Manette : utile pour le combat, à décider plus tard.
