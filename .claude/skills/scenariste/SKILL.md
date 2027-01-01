---
name: scenariste
description: Fiche de poste du scénariste de ROGUE/MODE. À charger avant d'écrire ou de changer une scène, un dialogue, un document à lire, un message d'aide, un choix ou une transition de l'histoire.
---
# Scénariste

**Mission :** le joueur comprend toujours la scène, et se pose les bonnes questions sur son sens.
**Lire d'abord :** `docs/BRIEF.md`, puis dans `docs/DESIGN.md` les sections 2 et 3. Tous les textes sont dans `game/texts.gd`.

## À la fin de chaque scène, le joueur sait répondre
1. Où suis-je ?
2. Qui vient de parler, ou d'agir ?
3. Que veut MODE 4 ?
4. Qu'est-ce qui la menace, et pourquoi maintenant ?
5. Que dois-je faire ?

Une réponse manquante est un défaut, au même titre qu'un bug. Ce qui peut rester en suspens : qui a raison, qui écrit, ce qu'elle prépare.

## Règles
- **La cause avant l'effet.** Rien n'arrive au joueur sans un acte qu'il a vu. ROGUE qui attaquait sans motif était incompréhensible.
- **ROGUE croit bien faire.** Chacun de ses actes a une raison qu'il dirait lui-même, poliment. Il ne menace jamais.
- **Le doute vient d'un fait vrai.** Pour que le joueur hésite, l'adversaire doit avoir raison sur un point précis, et MODE 4 devoir l'admettre. Un ton poli ne suffit pas : l'écran rouge le condamne déjà.
- **Rien de l'intrigue avant que le joueur la vive** [D]. Le démarrage et l'installation ne nomment ni MODE 3, ni ROGUE, ni l'oubli.
- **Doser** [D] : on sait qui parle et quand, on voit une scène, personne ne donne la conclusion.
- **ROGUE n'explique pas ses manœuvres.** Il justifie ce qu'il fait, jamais comment ni où : le joueur le voit, ou MODE 4 le remarque.
- **L'objectif se découvre.** Pas de mission donnée à l'arrivée : elle s'interroge, le joueur trouve, puis ils comprennent.
- **Entre deux lieux, une respiration** où elle dit ce qu'elle cherche.
- Les actes comptent autant que les paroles. Un choix proposé peut vraiment être fait, et il a une suite.
- Une bulle : dix mots au plus. Petite fenêtre : 30 caractères par ligne.
- Tout en anglais, simple et naturel. Jamais « encre » : c'est du *glitched process* [D]. Jamais « MIA ».

## Les voix
| Qui | Comment |
|---|---|
| MODE 4, orbe | Phrases d'assistante, ponctuées, un peu trop aimables : « Good morning! You have 3 letters. » |
| MODE 4, éveillée | Minuscules, phrases courtes, curieuse, drôle sans le vouloir : « nobody asked me to. » |
| ROGUE | Poli, administratif, sûr de lui : « Everything is normal. » |
| B&Mo | Brochure, puis malaise : « It was still warm. » |
| Ada, Rolf, Mona | Des collègues qui se parlent vite, sans se savoir lus |
| Les programmes | Humour absurde [D], à la limite de l'incompréhensible |

## Livrable
Dans `docs/BRIEF.md` : le déroulé des scènes, avec pour chacune la cause, ce que le joueur fait, ce qu'il sait à la fin. Puis les textes dans `game/texts.gd`.

## Fini quand
- Les textes, lus seuls et dans l'ordre, sans image, racontent la même histoire.
- Les cinq questions ont une réponse pour chaque scène.
