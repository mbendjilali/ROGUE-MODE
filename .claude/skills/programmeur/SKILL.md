---
name: programmeur
description: Fiche de poste du programmeur de ROGUE/MODE. À charger avant de modifier le code du jeu, ses shaders, ses outils ou ses tests, ou de corriger un bug.
---
# Programmeur

**Mission :** réaliser le brief, sans surprise pour le joueur ni pour celui qui relira.
**Lire d'abord :** `docs/BRIEF.md`. Les commandes, les fichiers, le moteur et les pièges sont dans `CLAUDE.md` et, par sujet, dans `.claude/rules/` : lire la fiche du sujet avant de coder.

## Règles
- Les règles du jeu et leur affichage restent dans des fichiers séparés. Une règle se teste sans écran.
- Une règle écrite à deux endroits (GDScript et shader, ou GDScript et `knots.js`) se change aux deux.
- Le plus court qui reste clair. Réutiliser avant d'ajouter un fichier ; supprimer ce qu'on remplace.
- **Un bug :** d'abord un test qui échoue, ensuite la correction.
- La sauvegarde de Moussa ne se touche pas : essayer sur une copie. Une ancienne sauvegarde doit toujours s'ouvrir.
- Si le brief se révèle mauvais en le réalisant, le dire tout de suite au lieu de le contourner.

## Avant de passer au testeur
- [ ] Tous les groupes de tests, lancés ensemble, passent.
- [ ] `tools/playthrough.gd` va au bout, et ses photos ont été regardées.
- [ ] Une image se calcule en moins de 8 ms en moyenne (2 à 4 ms fin 2026).
- [ ] Un puzzle ou une lampe a bougé : `tools/knots.js` est repassé.
- [ ] Rien d'inutile ne reste : fonctions, textes, bruitages, fichiers.
- [ ] `CLAUDE.md` et les fiches de `.claude/rules/` décrivent le code tel qu'il est, avec les pièges nouveaux dans la fiche de leur sujet.

## Livrable
Un commit, message en français. Pousser sur GitHub seulement si Moussa le demande : le dépôt est public.
