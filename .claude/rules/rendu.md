---
paths:
  - "game/shaders/**"
  - "game/*_view.gd"
  - "game/arena.gd"
  - "game/board.gd"
  - "game/facade.gd"
  - "game/main.tscn"
---
# Shaders et affichage

## Fichiers
- Thread Forest : `forest.gd` rend les volumes avec `relief.gdshader` (clarté, matière, ombre au sol) ; `forest.gdshader` y pose fenêtres, MODE 4 et combat. L'ombre y est la même règle que `logic.gd` et `world.gd` : les changer ensemble.
- `shaders/` : `scene` (arène) et `world` (bureau du début avec `indoor`, grande carte sinon), tous deux dans `scene.gdshaderinc`, `#ifdef WORLD` : sol, ombres, MODE 4, et en combat faisceau, Sentinelles, bouclier ; `meadow.gdshaderinc` (la prairie du bureau et, dessous, ce qu'on traverse en tombant : terre, câbles, circuit) ; `mode4.gdshaderinc` (MODE 4, de l'orbe à Wisp selon `wild` ; ses petits portraits sont dans `hud._her`), `post` (verre, halo, balayage, l'œil, et `zoom` : l'image s'approche), `case`, `part`, `glass`, `room` (moniteur).

## Moteur
- **Rendu :** deux passes dans la vue `View`. `scene` ou `world` dessine le lieu, `post` relit l'image avec ses mipmaps. Moteur de rendu « Compatibility » (OpenGL).
- **Galbe :** `contenu = s·(1 + (.032, .055)·s.yx²)`. Les mêmes constantes sont dans `post`, `case`, `glass`, dans `facade.gd` (souris) et dans `tests/test.gd`.
- L'interface est dessinée sur 1500 × 960 et mise à l'échelle ; l'écran est calé sur des pixels entiers, sinon les lignes de balayage bavent.

- **La cime :** l'œil monte avec elle (`forest.rise`, `rise` dans `relief.gdshader`), la cime est alors à l'échelle 1 et le sol s'éloigne. Un objet de la cime a `is.z > 345` ; vu d'en bas, il est tramé. Une corde a `is.z = 300`, elle reste pleine. Ce qui est à la hauteur de MODE 4 se place avec `beside()`, ce qui est au sol avec `lift()`.
- **La corniche :** `is.z == -230.` (`World.LEDGE`) dans `relief.gdshader` : elle n'est éclairée que par les soudeurs (`weld`, `weld_at`, la même règle que `Weld.lit`). `_rise` va de -1 (corniche) à 1 (cime).
- **Le sol interdit** est couvert d'un sous-bois (`bush()` dans `relief.gdshader`, d'après la carte `wild` remplie par `forest._woods()`) : l'herbe nue veut dire qu'on peut marcher. `fence()` efface la cime au-dessus d'un puzzle.
- **Colisée vu de la forêt :** `_colosseum()` le dehors, rond ; `_pit()` le dedans, la même fosse et le même Gatekeeper que l'arène. Changer l'arène oblige à revoir `_pit()`.

## Pièges déjà rencontrés
- `CUSTOM0.y` (`is.y`) est écrasé par la clarté du point : il ne peut pas porter une marque.
- Tout ce qui place une chose à l'écran doit lire la caméra **de la même image** : `forest.look(cam)` passe en premier dans `follow()`. Un décalage d'une image ne se voit pas à l'arrêt, et fait trembler l'écran à chaque changement de direction (test `eye`).
- Sur une fenêtre claire, une annonce ajoutée à la couleur du fond devient blanche : la mélanger, pas l'ajouter (`path` dans `scene.gdshaderinc`).
- Un `uniform` d'un fichier `.gdshaderinc` ne peut pas porter le nom d'une variable locale du shader qui l'inclut : « Redefinition », et tout l'écran devient noir.
- Un tableau (`PackedVector4Array`…) donné à un matériau est partagé, pas copié : modifié ensuite pour un autre, il change aussi dans le premier. `.duplicate()` avant de l'envoyer (disques de lumière dessinés trop haut).
- Les déchirures de glitch passaient sur les yeux de MODE 4 et cassaient son visage : `face` les en écarte.
- Des plis trop sombres dans le fond ressemblent à des ombres sûres. Tout décor doit rester plus clair qu'une ombre.
- Rien ne doit passer par-dessus le dialogue de fin : la lampe y est cachée par `pane` dans `post`.
- Ce qui ne sert qu'au combat dans les shaders doit être remis à zéro par `world_view.gd` (`values`), sinon la carte en garde la trace : `keep_at` oublié rendait une patrouille invisible, il ne restait que son faisceau. Même chose pour ce qui ne sert qu'au bureau (`indoor`, `wild`, `gate_k`, et dans `post` `sun` et `zoom`).
- Shader : une valeur `flat` n'est pas interpolée. Une hauteur qui varie d'un coin à l'autre d'une face a besoin de son propre `varying`, sinon la paroi est d'une seule couleur.
