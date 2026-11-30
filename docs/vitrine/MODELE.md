# Modele des images de presentation (vitrine)

Toutes les images de la suite (CurseForge, Ko-fi, GitHub, Wago, reseaux) suivent ce modele. Script de reference : `canevas.py`.

## Canevas
- 3840 x 2160 (4K), fond : le parchemin clair de la suite (`CraftCore/Media/parchemin_clair.tga`).
- Encre : titres brun fonce (52, 30, 12), phrases brun clair (92, 62, 34). Police : Friz Quadrata (celle du jeu).
- Les fenetres en haut a gauche, a leur taille, avec une ombre douce brune. Plusieurs fenetres qui se touchent en jeu restent collees exactement comme en jeu.
- Rien ne touche le filet du pied : marge d'au moins 60 px au-dessus.

## Points forts (3 au plus)
- Sur la capture : une accolade fine brune le long des elements concernes, toujours a la meme distance du bord de la fenetre (70 px), cote exterieur, la pastille numerotee au milieu. Jamais de trait qui traverse une fenetre.
- Pastille : disque sombre, anneau dore, chiffre dore.
- A droite : la colonne des legendes, une par numero : pastille, titre (64 px), phrase (44 px).

## Pied
- Un filet brun sur toute la largeur.
- A gauche : l'icone de l'add-on dans un anneau a la couleur de sa famille ; le grand titre (110 px) qui raconte un resultat concret ; la phrase « Add-on : a quoi il sert » (56 px).
- A droite : le logo SagaCore (docs/logo), 250 px, sans toucher le filet.

## Familles (couleur de l'anneau)
- Quetes (QuestCore) : or (196, 150, 40)
- Artisanat (CraftCore) : cuivre (176, 96, 40)
- Carte (MapCore) : vert
- Gloire et heritage (GloryCore, LegacyCore) : violet
- Equipement (StuffCore) : bleu
- Combat (AuraCore, ClassCore) : rouge
- Outils de la suite (MacroCore, FriendsCore) : gris acier (110, 120, 135)

## Captures
- Personnage immobile (pas de fondu), interface du jeu masquee autour, fenetre bien remplie, le plus grand ecran possible.
- Detourage : rectangle aux coins arrondis par le script ; pour un detourage au pixel des cadres ornes, PNG transparents fournis par Jerome.
