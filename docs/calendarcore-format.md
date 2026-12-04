# CalendarCore : format d'échange v1

Le même format pour l'add-on CalendarCore, l'app SagaCore Companion (Mac et iPhone) et la page web locale. Aucun serveur : tout passe par les fichiers du joueur, son iCloud privé ou un code qu'il copie lui-même.

## 1. L'instantané (jeu vers téléphone)

Écrit par CalendarCore à la déconnexion et à chaque `/reload`, dans sa sauvegarde :

```lua
CalendarCoreDB.instantane = {
  format = 1, date = <secondes>,
  persos = { ["Nom - Royaume"] = {
    nom, royaume, classe, faction, niveau,
    lieu = { zone, sousZone, foyer }, tempsDeJeu, vuLe,
    quetes = { [id] = { titre, zone, niveau, complete (true ou -1), objectifs = { { texte, fait } } } },
    itineraires = { { id, nom, genre, etapes, faites } },
    zones = { { id, nom, niveauMin, niveauMax, quetes, ici } },
    suites = { { id, nom, premiere, zone, etapes, niveau, ici } },
    metiers = { [ligne] = { nom, rang, rangMax } },
    recoltes = { { objet, nom, metier, rang, couleur, zones, ici, niveauMin, niveauMax } },
    hautsFaits = { [cle] = { nom, pts, t } },
    reputations = { [id] = { nom, rang, valeur, mini, maxi } },
  } },
}
```

Liste blanche, champ par champ. Jamais : le nom d'un autre joueur (cibles JcJ, commandes de groupe), le nom du compte, les réglages, les journaux techniques.

## 2. L'agenda

Une activité :

| Champ | Sens |
|---|---|
| id | 32 chiffres hexa (UUID sans tirets) |
| modifie | dernière modification, en secondes ; la plus récente gagne |
| date | début, en secondes |
| duree | en minutes (0 à 1440) |
| type | craft, farming, metier, zone, quetes |
| faite, supprimee | drapeaux ; une suppression est retenue 60 jours |
| perso | « Nom - Royaume » |
| cible | zone:12, quete:176, objet:2447, metier:171 ou vide |
| detail | le titre montré |

Côté jeu : `CalendarCoreDB.agenda[id] = { modifie, date, duree, type, faite, supprimee, perso, cible, detail }`.
Côté app : `agenda.json` dans l'iCloud privé.

## 3. Le code SCAL1

```
SCAL1:<somme>:<activité>;<activité>;...
```

- somme : Adler-32 de ce qui suit le deuxième « : », 8 chiffres hexa minuscules ;
- activité : `id,modifie,date,duree,type,drapeaux,perso,cible,detail` (drapeaux : `f` faite, `s` supprimée) ;
- dans perso, cible et detail : `%` `,` `;` `:` `|`, les blancs et les caractères de contrôle s'écrivent `%XX` ;
- les blancs du code sont ignorés ; 40 000 caractères et 300 activités au plus ;
- le décodage ne garde ni barre verticale ni caractère de contrôle ; rien n'est jamais exécuté.

## 4. Le retour vers le jeu

- Code collé dans la page Importer de CalendarCore (partout) ;
- ou boîte aux lettres : l'add-on CalendarCoreInbox ne déclare que `CalendarCoreInboxDB = { code = "SCAL1:...", ecritLe }`. L'app Mac ou la page web écrit ce fichier **jeu fermé seulement**, d'un bloc, avec une copie `.bak`. CalendarCore le fusionne à la connexion puis le vide.
