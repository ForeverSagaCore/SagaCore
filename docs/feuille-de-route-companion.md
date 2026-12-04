# SagaCore Companion : feuille de route

Mise à jour : 5 décembre 2026.

## Fait (non publié)

- CalendarCore 0.1 et sa boîte aux lettres (CalendarCoreInbox), installés en jeu.
- Format d'échange v1 et code SCAL1 (`docs/calendarcore-format.md`).
- App iPhone : 9 défauts corrigés, nouvel accueil au design du site, polices du site.
- App Mac : lit l'export de CalendarCore, renvoie les « Fait » à l'iPhone, pose l'agenda dans la boîte aux lettres jeu fermé.
- Web app au design du site (maquette fonctionnelle, lit vos vraies sauvegardes).
- App iPhone sans app Mac (étape 1) : dossier du jeu choisi une fois dans Fichiers, relu à chaque ouverture, agenda renvoyé par la boîte aux lettres. À compiler.

## À faire maintenant (dans l'ordre)

1. Installer Auctionator, jeu fermé.
2. Lancer le jeu, vérifier les add-ons (CalendarCore, sa boîte aux lettres, Auctionator), ouvrir `/agenda`, se déconnecter.
3. Xcode : lancer l'app Mac, vérifier la synchronisation.
4. Xcode : lancer l'app iPhone, signaler les erreurs de compilation.
5. Brancher Auctionator dans CraftCore (prix en repli, liste de courses, recherche sur clic).

## Implémentations prévues

### App iPhone autonome (sans app Mac)
- Ouvrir CalendarCore.lua depuis l'app Fichiers, comme la web app.
- Renvoyer l'agenda au jeu par le code SCAL1.
- L'app Mac devient un bonus « synchro automatique ».

### Synchro automatique sans app Mac
- Réglage unique : le dossier SavedVariables est rangé dans le cloud du joueur (iCloud Drive, OneDrive, Google Drive), un lien le remplace dans le dossier du jeu.
- L'app iPhone retient ce dossier et relit les données à chaque ouverture.
- L'app iPhone dépose l'agenda dans la boîte aux lettres du même dossier ; si le jeu était ouvert, elle le redépose.
- À tester d'abord sur le client Forever, avec une copie du dossier d'origine.

### Communauté (Discord) : week-end
- Widget officiel Discord dans la web app et l'app iPhone : membres en ligne, bouton Rejoindre.
- Salon d'annonces affiché dans la web app et l'app iPhone : petit robot Discord, relais Cloudflare Worker sur le compte du site, rien de stocké, aucun compte joueur.
- Les discussions restent dans Discord (bouton qui ouvre l'app Discord).
- Écarté : le chat du jeu via l'API Battle.net (elle ne donne pas les conversations).

### Publication
- Web app sur le site, dans les 7 langues, page d'aide (chemins du dossier WTF, matrice des systèmes).
- Revue vie privée de l'export (aucun nom d'autre joueur).
- Première publication de l'app iPhone sur l'App Store.
