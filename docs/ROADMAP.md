# Feuille de route

Mise à jour le 1er janvier 2027. Une étape à la fois : Moussa joue et valide avant la suivante. Le jeu est décrit dans `docs/DESIGN.md`, le chantier en cours dans `docs/BRIEF.md`, chaque note d'essai dans `docs/ESSAIS.md`.

## Où on en est
| Dans le jeu, jouable | État |
|---|---|
| Le bureau, l'installation de MODE 4, l'attaque de ROGUE | Refaits, du POWER au titre du jeu, poursuite comprise. **À juger** |
| Thread Forest entière, en vrais volumes, ses puzzles et ses Sentinelles | **Le sol est accepté**, ouest et est [D]. La cime est jouée, ses retours sont traités. La corniche reste, seule [D] |
| Le Gatekeeper et son arène | **Acceptés** [D]. Il est plus dur pour qui joue bien, à juger |
| Combos, coup chargé, bouclier B | Livrés. Dosage à juger |
| Tout ce qui est sous la forêt | **Rien n'est dans le jeu**, seulement des images |

## L'ordre
1. **Se mettre d'accord sur l'image.** **Fait.** La forêt est validée [D], le fond aussi dans son idée [D]. La prison en noir et blanc est acceptée [D]. Reste à confirmer d'un regard : ROGUE repeint au style du jeu.
2. **La forêt et l'arène en vrais volumes** [D]. **Fait.** Une seule technique partout ; la touche P disparaît. La forêt est refaite sur le plan du level designer [D], tout le sol et le colisée du Gatekeeper sont acceptés [D]. La cime et une corniche sont en place ; on n'en fait pas d'autres [D]. Les puzzles validés gardent leurs règles.
3. **Le premier quart d'heure** [D]. *En cours.* Ouverture à refaire d'après le second essai : `docs/PLAN-OUVERTURE.md` (quatre idées [D]) et `docs/STORYBOARD.md` [P], à valider avant tout code. Livré, à juger : allumer le PC, installer MODE 4, le générique, le choc de ROGUE, la fuite, la poursuite qui apprend les gestes un à un. Reste : l'atterrissage, sa conversation, pas de Sentinelle avant de savoir se défendre.
4. **La démo pour ses amies** [D], quand Moussa le dit. Un dossier à ouvrir sous Windows. Personne ne leur explique rien : on regarde où elles se perdent.
5. **La forêt finie :** ses indices reliés à l'histoire, les dialogues, ce dont MODE 4 se souvient.
6. **Les étages du dessous**, un à la fois : une image acceptée, puis la carte.
7. **ROGUE, au fond, puis l'évasion et les fins.** Son paroxysme est déjà dessiné (`propositions/rogue-paroxysmique.png`) et ne se montre pas avant [D].

## Les étages, du haut vers le bas
On descend sans jamais remonter [D]. Un lieu montre ce que la machine y fait, et ça se comprend au premier coup d'œil [D].

| Lieu | Avis de Moussa | Ce qu'il reste à faire |
|---|---|---|
| Thread Forest | **Validée** [D] : `propositions/foret.png` | L'étendre à la grande carte : étape 2 |
| UPTIME, la ville (ex-Metrocity) [D] | Superbe, mais elle pourrait venir d'un autre jeu | Nouvelle image : là où logent, vivent et se déplacent les programmes. Les files de petits porteurs y ont leur place [D] (leur code et leurs bruits de pas : `swarm.gd` et `sound.gd` au commit `6fdfe16`). Garder le panneau, la hauteur, les niveaux. Une lampe n'éclaire que son étage |
| LOST+FOUND | « Un grand oui » | La mettre au thème sans perdre le courrier, les fenêtres et la neige de disquettes |
| Data Mine | La plus forte | La pousser : une tour de Babel à l'envers, creusée dans les données, en pleine activité |
| Memory Leak | Où sont les emplacements mémoire ? | Nouvelle image : des cases numérotées, vides ou pleines |
| Legacy, The Port | Faibles ; au choix du studio | Legacy est retirée. Du Port reste la dernière image, la sortie |
| Le fond (ex-Hell BIOS, jeté) | Une prison « au premier coup d'œil » [D] | En noir et blanc, avec les MODE nettoyées [D] : `propositions/fond.png`, à confirmer |

Pas de matériel visible (ventilateurs, puces) : « on est littéralement du code ». [P] On n'en voit que l'effet.

## Plus tard
Les **vagues infinies** du mode DEBUG et les **add-ons** à équiper.
