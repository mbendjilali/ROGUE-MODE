# Document de conception

Repères : **[D]** décidé par Moussa, **[P]** proposé et non rejeté, à confirmer en jouant, **[?]** ouvert.

## 1. Le jeu en une phrase
[D] Dans un vieil ordinateur, on aide un petit programme bogué, qui semble avoir une conscience, à échapper à l'antivirus et à s'évader sur Internet.

- [D] PC uniquement, clavier et souris. Pas de version téléphone.
- [D] Un vrai programme de bureau, sans navigateur web comme base : ni page web, ni Electron, ni Tauri. Moteur choisi : Godot 4.
- [D] Tout le texte du jeu est en anglais.
- [D] Priorité au plaisir de jeu et à des mécaniques intéressantes, avec un style graphique mature.
- [P] 50 à 60 niveaux, 4 à 6 heures.

## 2. Le personnage
[D] Un assistant conversationnel autonome des années 90 qui a bogué, et qu'on veut désormais sauver. Le nom « Ombre » est abandonné, et l'idée doit encore évoluer.

[P] Nom de travail : **MIA**, « My Interactive Assistant ». Depuis le bogue, le système la note *Missing In Action*. Pendant l'histoire, elle passe d'**assistant**, qui répond quand on l'appelle, à **daemon**, un programme qui vit seul.
[?] Le nom final. Il se change à un seul endroit : `NAME`, dans `game/texts.gd`.

Elle est vue comme une masse d'encre à deux yeux. La lumière la détruit.

### Montrer sa conscience sans la dire [P]
| Acte | Indices |
|---|---|
| 1 | Elle suit le curseur des yeux, hésite devant un passage étroit |
| 2 | Elle s'arrête devant la photo du couloir. Des lignes que personne n'a écrites apparaissent dans `journal.txt` |
| 3 | Elle désobéit une fois, et elle a raison. Elle bouge une fenêtre pour aider |
| 4 | Elle écrit directement au joueur |

## 3. L'histoire [D] pour la trame, [P] pour les détails
| Acte | Sentiment | Objectif |
|---|---|---|
| 1. Curiosité | « Quel est ce bogue ? » | L'aider à traverser le bureau |
| 2. Attachement | « Elle comprend » | Explorer la machine |
| 3. Menace | « Je ne les laisserai pas l'effacer » | La protéger, vaincre les sbires |
| 4. Évasion | « Il faut qu'elle parte » | Reconnecter Internet, trouver l'adresse, abattre le pare-feu, vaincre l'antivirus |

Grands moments de l'acte 4 :
1. [D] **Reconnecter Internet.** [P] Guider le signal du modem le long d'un câble : certains relais veulent de la lumière, d'autres de l'ombre. Le chant du modem se mêle à la musique.
2. [D] **Trouver une URL de destination.** [P] Ses morceaux sont cachés dans les niveaux passés et n'apparaissent que sous une ombre. Le joueur la tape lui-même.
3. [D] **Détruire le pare-feu**, protégé par l'antivirus. [P] Il se reconstruit tant que l'antivirus vit.
4. [D] **L'antivirus, boss final.** On ne voit que ses scans jusque-là, jamais l'entité.
5. [D] **Éteindre la lampe soi-même** comme coup fatal : l'antivirus est fait de lumière. C'est la réponse au « do not turn it off » du premier niveau. Le mur tombe, elle s'échappe, l'écran s'éteint comme un vieux tube.

L'histoire passe par les fenêtres, qui ont un double usage [D] : enseigner la règle et raconter.

### Qui écrit `journal.txt`
[D] L'équipe qui a développé MIA.

[P] Ce que cela permet :
- **Plusieurs voix, signées par des initiales.** L'une la protège et explique comment l'aider. Une autre veut l'effacer : c'est elle qui a tapé `kill -9 mia`. Une troisième doute, puis change d'avis.
- **Les lignes sans initiales sont de MIA.** Le joueur le comprend seul, à l'acte 2.
- **L'antivirus vient de la même équipe**, écrit pour la contenir quand elle a commencé à agir seule. Les sbires sont ses sous-programmes.
- **« Do not turn it off » change de sens.** Au niveau 1, on croit à un conseil pour la protéger. À l'acte 4, on comprend que la lampe servait à la garder enfermée. L'éteindre la libère.
- Le journal s'arrête un jour de 1997. La dernière entrée s'adresse à celui qui rallumera la machine : le joueur.

## 4. Les puzzles
### Règles actuelles, jouables
- Une fenêtre projette une ombre. MIA ne vit que dans l'ombre ou sous une fenêtre.
- [D] On ne la contrôle pas : elle rampe seule vers le point d'ombre atteignable le plus proche de la sortie.
- Elle se fige dès que le joueur tient un objet.
- [D] La lampe et les fenêtres ne se déplacent pas en même temps.
- Chaque déplacement coûte une barre. Remettre un objet à sa place rembourse.
- [D] Elle ne traverse jamais la lumière. Éclairée, elle brûle sur place et se dissout en 1,15 s.
- [D] Une fenêtre ne traverse jamais une autre fenêtre, même d'un geste vif : elle glisse le long.
- Médaille au nombre minimal de coups trouvé par le solveur, record gardé.
- Cellule solaire : la sortie n'est ouverte que si la cellule est éclairée.
- Antivirus : un faisceau traverse l'écran toutes les 10,7 s. Seules les fenêtres et les failles protègent.
- **Nuit**, à partir du niveau 5 ([D] un coup du joueur, [P] le reste). Un clic sur la lampe, ou la touche N, l'éteint ou la rallume, pour une barre.
  - Tout devient sombre, donc sûr, sauf autour des fenêtres claires : elles éclairent à 150 px à la ronde.
  - Une fenêtre sombre (photo, terminal) arrête cette lumière. Une fenêtre claire abrite donc le jour et brûle la nuit.
  - Les fenêtres claires alimentent aussi les cellules solaires.
  - L'interrupteur n'est jamais remboursé : MIA profite aussitôt de l'obscurité.
  - Pointeur sur la lampe : un pointillé montre ce que l'autre moment éclairera, sans rien payer.
  - Elle va plus vite la nuit : elle y est chez elle.
  - La lampe dort, elle n'est jamais tout à fait éteinte : un croissant de lune y reste allumé, et le journal le dit. L'éteindre pour de bon reste le geste de la fin.

### Mécaniques à ajouter
| Élément | Effet | Statut |
|---|---|---|
| Dossiers reliés | Elle entre par l'un, sort par l'autre | [P] |
| Vidéo | Éclaire par intermittence | [P] |
| Fenêtres publicitaires | S'ouvrent seules | [P] |
| Loupe, miroir, corbeille, téléchargement | Agrandit l'ombre ; seconde lampe ; supprime une fenêtre ; fenêtre qui grandit | [P] |
| Zones figées | L'ombre y reste imprimée | [P] |
| Fichiers cachés | Lisibles seulement sous une ombre | [P] |

[D] Rythme : réflexion et temps réel peuvent se mêler ou se succéder. [P] Un niveau calme suit un niveau tendu.

## 5. Le combat
[D] Énergique, en temps réel, pas de commandes à taper. Seulement à certains moments. MIA porte une épée et un bouclier et doit passer à travers les sbires.
[D] Le combat a exactement la charte graphique des puzzles : même bureau, mêmes fenêtres, même lumière, même MIA.
[D] En combat, la lumière est rouge et maléfique, et la musique plus inquiétante. [P] La lampe est un œil fendu qui suit MIA et bat comme un cœur, en rythme avec la musique.
[D] Certaines fenêtres sont verrouillées. [P] Ce sont « Task manager » et « Terminal », avec le cadenas des puzzles.
[D] Le bouclier se brise s'il est trop brûlé ou frappé : 5 s pour se refaire, 3 s s'il n'est pas brisé. [P] Une parade parfaite ne l'use pas.
[D] Un super-combo quand la barre de combo est pleine. [P] « Select all, delete », touche E : un rectangle de sélection fige tout autour de MIA, puis les curseurs frappent six fois.
[D] Il doit être exigeant : faisceau large, soin faible, Sentinelles peu nombreuses mais réactives et dangereuses, difficiles à étourdir, sans leur donner plus de vie. La difficulté et la musique actuelles plaisent : les garder.
[D] **Pendant le combat, la lampe appartient à l'ennemi.** Il a deux façons de la détruire : la frapper par ses sbires, ou l'exposer à la lumière.

### Le cœur du combat [P]
Le bouclier est une petite fenêtre : il **arrête les coups** et il **projette une ombre**. Il n'y en a qu'un pour deux menaces. Tourné vers la lampe, il laisse passer les coups ; tourné vers le sbire, il laisse passer la lumière. Tout le combat vient de ce dilemme.

- Clavier (WASD, donc ZQSD en AZERTY, par position physique des touches) : se déplacer.
- Souris : viser. Clic gauche : épée. Clic droit maintenu : bouclier.
- L'épée est un curseur de souris volé. [D] Au repos, sa pointe montre toujours la souris.
- [D] **Espace : ruée**, à la place de l'esquive. [P] MIA file là où pointe l'épée, traverse les Sentinelles et les blesse ; rien ne la touche pendant ce temps. Elle coupe une annonce tant que la direction n'est pas fixée (jaune).
- [D] **Espace et clic : super-attaque.** [P] Une frappe tournoyante : tout ce qui entoure MIA est blessé et assommé, les fenêtres volent. La ruée suivante se fait alors attendre 2,4 s (barre violette). Elle ne remplace pas le super-combo de la barre pleine (E).
- L'arène contient des fenêtres. Elles abritent, et un coup d'épée peut les pousser pour changer les ombres.
- Dans l'ombre, elle récupère. En lumière, elle s'épuise progressivement, sans mourir aussitôt.
- Un sbire projette aussi une ombre : on peut s'y cacher.

Essayé dans le prototype [P], à confirmer en jouant :
- La lampe tourne autour de l'arène, et son faisceau la cherche. Elle brûle tout autour d'elle, même dans son dos, et si MIA reste une seconde derrière elle, elle saute à l'opposé ([D] : pas d'abri derrière la lampe). Les Sentinelles encerclent MIA, la première à l'opposé de la lampe : le dilemme vient d'elles.
- Une Sentinelle est une petite fenêtre de l'antivirus, avec un œil. Sa charge est annoncée par la lumière du scan, qui vire au jaune quand la direction est fixée (du rouge ne se verrait pas dans la lumière du combat). Assommée, elle pâlit comme un programme qui ne répond plus.
- Une charge dans le vide s'enchaîne sur une autre à partir de la vague 4. Une Sentinelle frappée sans être assommée riposte. Elle vise où MIA va être, passe dans le dos du bouclier, s'écarte parfois de l'épée et mord si MIA reste collée à elle.
- [D] Une Sentinelle ne s'étourdit jamais elle-même : une parade simple, un mur ou une fenêtre percutée l'arrêtent, rien de plus. Seules une fenêtre lancée par MIA et une parade parfaite l'assomment, puis elle résiste 3 s.
- Le super-sbire s'emporte à la moitié de sa vie : ses annonces raccourcissent.
- Bouclier levé au dernier moment : parade parfaite, la lampe s'éteint 1,8 s.
- Une charge qui finit dans une fenêtre la fait glisser, et la fenêtre se casse au cinquième choc ([D] : vie des fenêtres augmentée de moitié).
- Une fenêtre lancée à l'épée blesse, même celle qui abritait MIA.
- L'épée trace un grand croissant blanc dont le sens alterne, le troisième coup est double, et MIA recule un peu quand elle touche ([D] : dans l'esprit de Hollow Knight, dessin original).
- Un coup fige un instant la Sentinelle touchée, jamais tout le jeu : ces arrêts s'additionnaient et passaient pour des saccades.
- Les ombres suivent la même règle que dans les puzzles, un peu plus longues.
- Une fenêtre abîmée se couvre de glitchs, ceux des failles.
- Après la dernière vague, une faille s'ouvre et MIA s'en va.
- Mort : reprise au début de la vague en cours.

[P] Le contrôle direct est un moment de l'histoire. Coincée par le premier sbire, elle écrit « help me » et le joueur peut enfin la diriger. Il n'existe qu'en combat, sinon les puzzles deviennent trop simples.

### Le combat dans le monde [D] ; [P] le détail, à confirmer en jouant
Première faille gardée : celle du grand arbre, au bout de la forêt.
- Le puzzle devient l'arène. MIA atteint la faille, elle se referme ; la lampe s'éteint, puis se rallume rouge. « help me. » s'affiche, et le joueur la dirige.
- Même décor, mêmes fenêtres, **là où le joueur les a laissées** : sa solution est aussi son abri.
- Arbres et rochers font de l'ombre et arrêtent tout : charges, super-sbire, fenêtres lancées, MIA. On ne se cache pas sous le feuillage, sinon rien ne pourrait plus l'atteindre.
- Trois vagues courtes, environ 40 secondes. Le super-sbire arrive en dernier et porte l'objet. Mort : reprise de la vague, le puzzle n'est pas à refaire.
- Victoire : la lampe se rendort, la nuit et sa musique reviennent, l'objet luit par terre. MIA le brandit, puis la faille s'ouvre.
- Une fois l'objet gagné, le passage n'est plus gardé.
- Les Sentinelles contournent fenêtres et troncs. Tenue à distance plus de 5 s, l'une d'elles charge d'où elle est.

### Les ennemis [P]
| Sbire | Attaque | Usage de la lampe | Leçon |
|---|---|---|---|
| Sentinelle | Charge courte, annoncée | Balaie lentement en cône | Aller d'abri en abri |
| Quarantaine | Cage qui rétrécit | Éclaire l'intérieur de la cage | Esquiver, briser |
| Mise à jour | Répare et renforce les autres | Rallume les zones d'ombre | Choisir sa cible |
| Super-sbire, vagues 4, 6 et 7 [D] | Trois charges qui traversent les fenêtres ordinaires et plient le bouclier [P] | La même | L'attirer contre un mur ou une fenêtre verrouillée, ou le parer parfaitement |
| Gardien | Blocs de lumière | Lampe fixe et puissante | Parer et renvoyer |
| **Antivirus** | Réunit les quatre, en trois phases | Il *est* la lampe | Éteindre la lumière |

6 à 8 niveaux de combat en tout.

### Vagues infinies [D], pas encore développées
La touche DEBUG ouvre aujourd'hui l'arène du prototype. Ce mode deviendra une suite de vagues sans fin : les sbires y deviennent de plus en plus puissants, et MIA y reçoit de plus en plus de boosts.
[?] Quels boosts, choisis ou donnés, gardés ou perdus à la mort ?

## 6. Le monde
[D] Le fond d'écran change et montre des paysages, comme dans une aventure. Inspirations : D&D et les premiers jeux Zelda sur console. Décors originaux, aucun élément repris de ces univers.

| Région [P] | Acte | Effet sur le jeu |
|---|---|---|
| Le bureau, plis de tissu | 1 | Les bases |
| La forêt | 2 | Les arbres font de l'ombre |
| Le désert | 2 | Presque aucun abri, ombres longues |
| La montagne enneigée | 3 | La neige renvoie la lumière |
| La cité en ruine, fichiers supprimés | 3 | Repaire des sbires |
| La mer, le réseau | 4 | L'évasion |

### La forêt [D] : des écrans reliés ; [P] le reste, à confirmer en jouant
Sept écrans. MIA passe de l'un à l'autre par les failles, sans dialogue de fin : le noir balaie l'écran dans le sens de la marche et le nom du lieu s'affiche.

| | Ouest | Milieu | Est |
|---|---|---|---|
| Tout au nord | | The tree line, cadenassé, fin de la région | |
| Nord | Edge of the wood | The clearing, deux sorties et une cadenassée | The old bridge, rivière et pont |
| Sud | The hollow oak, secret | The still pond, une sortie cachée | The great tree, faille gardée |

- Arbres et rochers font de l'ombre et arrêtent les fenêtres. Ils ne bougent pas.
- Plusieurs sorties : elle prend la plus proche qu'elle peut atteindre. **C'est l'ombre du joueur qui décide où elle va.**
- L'eau ne se traverse que sur le pont.
- Les champignons éclairent la nuit, comme les fenêtres claires.
- Une faille cachée n'apparaît que si son emplacement est à l'ombre. Le sentier n'y mène pas, la carte dit seulement « something is hidden here », mais le bord de l'écran grésille de temps en temps à cet endroit, et le journal le dit.
- Le chêne creux porte un premier morceau d'adresse, « www. », pour la recherche d'URL de l'acte 4. Ses lignes sans heure sont de MIA.
- Les failles sont à sens unique : pour revenir, on passe par la carte. [D] Revenir sur ses pas par les failles : plus tard.
- **La clé « root »** [P] : gagnée au grand arbre, elle ouvre les failles cadenassées. Le joueur voit celle de la clairière dès son deuxième écran (« permission denied »), et y revient avec la clé. Elle s'affiche à côté de la batterie.
- The tree line annonce la région suivante : la mousse y cède au sable. La lampe s'y déplace et s'y éteint, les deux à la fois.
- Une médaille par traversée, de 2 à 4 coups.
- Style : sol en gros pixels tramés, comme sur une vieille console, sous des fenêtres nettes ; lumière vert et or ; lucioles la nuit.

La carte « World » montre les niveaux du bureau et la forêt sous le brouillard. Un lieu s'y dévoile quand on y arrive.
[P] Un objet par région rouvre des passages : la clé « root » est le premier. Une fiche de personnage se cache dans la fenêtre « Properties ».
Les fenêtres restent toujours par-dessus : c'est un vieux PC dont le fond d'écran est devenu un monde. Vue de dessus, comme les ombres.

## 7. Lumière et musique
[D] La teinte de la lumière et la musique suivent l'histoire, de la tranquillité à la mélancolie, puis au danger. [D] La nuit garde la même musique, avec une variation.
Le thème actuel (`game/music/`, la mineur, 96 BPM) plaît beaucoup : il reste le thème unique, et tout le reste en est une variation.

| Moment | Lumière [P] | Musique [P] |
|---|---|---|
| Acte 1, tranquillité | Ambre doux `#ffcf94` | Même mélodie sur des accords de do majeur, 88 BPM, peu de percussions |
| Acte 2, mélancolie | Rose fané vers mauve `#e0a0b8` | Le thème actuel, en la mineur, 96 BPM |
| Nuit | En place : bleu profond, fenêtres blanc-bleu, couleurs du fond éteintes | En place : même thème et même tempo, mélodie une octave plus bas à la flûte, clochettes, nappe, presque pas de percussions, beaucoup d'écho, fondu sans coupure |
| Acte 3, danger | Orange brûlé vers rouge `#ff6a45` | Basse plus serrée, mode phrygien, 112 BPM |
| Forêt | En place : vert et or, bleu profond la nuit | En place : même thème et même tempo, à la harpe, à la flûte, à la clarinette et aux cordes, contrebasse pincée, tambour sur cadre, oiseaux ; en stéréo avec réverbération |
| Combat | [D] Rouge sang ; les attaques sont turquoise puis jaunes | En place : le thème en mode phrygien (si bémol), une octave plus bas, haché, 112 BPM, avec un bourdon qui monte de vague en vague |
| Antivirus | Blanc pur | Toutes les couches, 144 BPM, thème en morceaux |
| Évasion | Noir, puis une aube | Le thème seul, une voix, do majeur |

La teinte glisse un peu à chaque niveau, sans saut visible. Elle ne doit jamais porter seule une information de jeu.
Déjà en place : figée, il ne reste presque que la basse ; en marche, le rythme revient ; près de la sortie, la mélodie monte.

## 8. Style
- [D] Écran cathodique dans un moniteur en plastique, bureau rétro inspiré d'Ubuntu, lumière tirée de Pulse. Ce style plaît, on le garde.
- [D] La lisibilité passe avant l'effet rétro.
- [D] La batterie est dans l'interface de l'écran, les niveaux se choisissent sur la carte (touche WORLD), le combat s'ouvre par DEBUG.
- [D] Plein écran : l'image remplit l'écran. [P] Le moniteur disparaît, le verre et le balayage restent. F11, icône de la barre du haut ou menu System ; Échap pour en sortir.
- [P] Les menus de la barre du haut servent vraiment : Applications (combat), Places (carte, Tab), System (plein écran, volume, reset, quitter).
- [D] Tout ce qui s'affiche est dans l'écran ou sur le plastique, jamais en dehors. Les commandes de la façade ont toutes la même hauteur.
- [D] Les failles d'entrée et de sortie sont des glitchs noirs.
- [D] Un son pour chaque geste, et pas d'animation trop longue.

## 9. Questions ouvertes
1. Le nom final du personnage et du jeu.
2. Les membres de l'équipe : combien, quels caractères, et que sont-ils devenus ?
3. Mort en combat : reprise au début du combat ou à la dernière vague ?
4. Manette : utile pour le combat, à décider après le prototype.
