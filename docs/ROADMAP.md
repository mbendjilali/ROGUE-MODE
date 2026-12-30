# Feuille de route

Une étape à la fois. Moussa joue et valide avant la suivante.

**Refonte du 29 décembre 2026, acceptée par Moussa.** Le nouveau jeu est décrit dans `docs/DESIGN.md`. **Étapes en cours : 2 et 3, livrées ensemble, à juger en jouant.**

## Fait
- **Le prototype** : passage à Godot 4, combat, nuit, interface, forêt. Il en reste les règles de l'ombre, le combat entier, le moniteur et les musiques. Ses niveaux ont été retirés le 30 décembre 2026 (repère git `anciens-niveaux`).
- **Étape 1, la grande carte.** Thread Forest, 3 × 3 écrans d'un seul tenant. Quatre essais de Moussa le 30 décembre. Validés : les deux façons de se déplacer, l'alternance entre exploration et combat, la difficulté des puzzles, les arbres qui parlent, les fusibles, les dossiers reliés, les Sentinelles et la fréquence des combats, le Gatekeeper (dessin et combat), les documents, la musique et les bruits, MODE 4 en Wisp.
  - *Quatrième avis, corrections livrées :* Wisp en plus gros pixels et sans crête au calme ; Gatekeeper un peu plus facile ; après l'avoir combattu, la première Sentinelle en patrouille devenait invisible, seul son faisceau restait : réparé.

## À faire
1. *Fait, voir ci-dessus.*
2. **L'orbe bleue** et ses états. *Livré, à juger* : cinq étapes, de l'orbe lisse à Wisp, qui suivent ce qu'elle fait sans qu'on le lui demande.
3. **Le début**, en moins de cinq minutes. *Livré, à juger* : trois lettres à ranger, la lettre sans expéditeur, un puzzle en trois coups, ROGUE qui bloque l'adresse, puis Thread Forest sans coupure. Menu System, « New game » pour tout reprendre du début.
   - *À demander à Moussa :* la durée ressentie, la clarté des gestes, le passage de l'orbe à Wisp, la musique du bureau.
4. **Dialogues et artefacts.** Parler avec MODE 4, choisir, se souvenir des paroles et des actes (le rangement des lettres du début est déjà retenu) ; lire les traces des développeurs et des anciens MODE.
5. **Thread Forest complète :** ses indices reliés à l'histoire et son objet (sa mécanique, arrêter un programme, est déjà en place). Le jeu se joue alors du lancement à la fin de la première région.
6. **Data Mine**, un nouveau sbire, la révélation et le malware.
7. **Memory Leak**, si le jeu a besoin d'une région de plus.
8. **Hell BIOS et ROGUE.**
9. **L'évasion et les fins**, puis export pour Windows et Linux.

À placer quand Moussa le voudra : les **vagues infinies** du mode DEBUG, et les **add-ons** à équiper.
