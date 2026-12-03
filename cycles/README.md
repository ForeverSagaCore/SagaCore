# Cycles de sorts d'AuraCore

AuraCore propose un cycle de sorts conseillé pour chaque classe (en bêta : des estimations, jamais une règle). Chacun peut aussi faire **son propre cycle** dans le jeu et le **partager**.

## Faire son cycle dans le jeu

1. Ouvrez AuraCore, catégorie **Le combat**, page **Mon cycle**.
2. Choisissez le mode : dégâts ou tank, une cible ou plusieurs.
3. Cliquez **Enregistrer**, lancez vos sorts dans l'ordre voulu, puis **Terminer**. Ce qui reste sur vous (aura, sceau, armure) devient « à garder ».
4. Cochez **Utiliser mon cycle à la place du conseillé**.

## Le code d'un cycle

La page **Mon cycle** affiche le code de votre cycle, à copier. Il tient sur une ligne :

```
AURACORE1:PALADIN:degats=+19740,+21084,20271,879;tank=+25780,+465,+21084,20271,20925
```

- `AURACORE1` : le format.
- `PALADIN` : la classe, en anglais et en majuscules, comme le jeu la nomme (WARRIOR, PALADIN, HUNTER, ROGUE, PRIEST, SHAMAN, MAGE, WARLOCK, DRUID).
- Puis un bloc par mode, séparés par `;` : `degats`, `degatsMulti`, `tank`, `tankMulti`.
- Dans chaque bloc, les sorts dans l'ordre, par leur numéro, séparés par `,`. Un `+` devant : à garder sur vous.
- Au plus 12 sorts par mode.

Pour utiliser un code : collez-le dans **Mon cycle**, puis **Importer**.

## Proposer votre cycle

Ouvrez une demande avec le modèle **Proposer un cycle** (onglet Issues), ou ajoutez un fichier `CLASSE-nom.txt` dans ce dossier par une pull request. Le fichier contient le code sur la première ligne, puis quelques mots : pour quel rôle, quel niveau, quelle arme.

Les cycles retenus sont publiés sur le site, à copier en un clic. Rien d'automatique : AuraCore ne lance jamais un sort à votre place, il montre un ordre, et vous jouez.
