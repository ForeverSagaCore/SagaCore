#!/bin/bash
# Forever SagaCore : connecter le jeu a l'app SagaCore Companion (Mac).
#
# Une seule fois, jeu ferme. Range les sauvegardes de la suite et la boite
# aux lettres de CalendarCore dans un dossier « SagaCore » de votre iCloud
# Drive, et laisse a leur place un raccourci : le jeu ne voit aucune
# difference, l'app iPhone et la page web lisent ce dossier.
# Une copie complete des sauvegardes est gardee a cote du jeu.
# Relancez ce fichier pour tout remettre comme avant.
#
# Rien n'est envoye nulle part, hors de votre propre iCloud Drive.

set -u
# Francais si le Mac est en francais, anglais sinon.
case "$(defaults read -g AppleLocale 2>/dev/null)" in fr*) FR=1 ;; *) FR= ;; esac
t() { if [ -n "$FR" ]; then printf '%s' "$1"; else printf '%s' "$2"; fi; }
ICLOUD="$HOME/Library/Mobile Documents/com~apple~CloudDocs"
CIBLE="$ICLOUD/SagaCore"
BT_CONNECTER="$(t "Connecter" "Connect")"
BT_REMETTRE="$(t "Tout remettre" "Put everything back")"

dire() { osascript -e "display dialog \"$1\" buttons {\"OK\"} default button 1 with title \"Forever SagaCore\"" >/dev/null 2>&1; }
choix() { osascript -e "button returned of (display dialog \"$1\" buttons {\"$2\", \"$3\"} default button 2 with title \"Forever SagaCore\")" 2>/dev/null; }
fin() { echo "$1"; dire "$1"; exit "${2:-0}"; }

# 1. Le jeu doit etre ferme.
if pgrep -f "World of Warcraft/.*\.app/Contents/MacOS" >/dev/null 2>&1; then
    fin "$(t "Fermez d'abord le jeu, puis relancez ce fichier." "Close the game first, then run this file again.")" 1
fi

# 2. iCloud Drive.
[ -d "$ICLOUD" ] || fin "$(t "iCloud Drive n'est pas activé sur ce Mac : Réglages Système, votre nom, iCloud, iCloud Drive. Puis relancez ce fichier." "iCloud Drive is off on this Mac : System Settings, your name, iCloud, iCloud Drive. Then run this file again.")" 1

# 3. Le dossier du jeu (celui qui contient WTF et Interface).
trouver() {
    for d in "/Applications/World of Warcraft/_forever_" "$HOME/Applications/World of Warcraft/_forever_" /Volumes/*/"World of Warcraft/_forever_"; do
        [ -d "$d/WTF/Account" ] && { echo "$d"; return; }
    done
}
JEU="$(trouver)"
if [ -z "$JEU" ]; then
    INVITE="$(t "Choisissez le dossier _forever_ du jeu (il contient WTF et Interface)." "Choose the game's _forever_ folder (it holds WTF and Interface).")"
    JEU="$(osascript -e "POSIX path of (choose folder with prompt \"$INVITE\")" 2>/dev/null)"
    JEU="${JEU%/}"
fi
[ -d "$JEU/WTF/Account" ] || fin "$(t "Ce dossier ne contient pas WTF/Account. Choisissez le dossier _forever_ du jeu." "This folder has no WTF/Account. Choose the game's _forever_ folder.")" 1
BOITE="$JEU/Interface/AddOns/CalendarCoreInbox"

# 4. Deja connecte : proposer de tout remettre.
if [ -L "$BOITE" ]; then
    r="$(choix "$(t "Le jeu est déjà connecté à SagaCore Companion. Voulez-vous tout remettre comme avant ?" "The game is already connected to SagaCore Companion. Put everything back as before ?")" "$BT_REMETTRE" "$(t "Laisser connecté" "Keep connected")")"
    [ "$r" = "$BT_REMETTRE" ] || exit 0
    for lien in "$JEU"/WTF/Account/*/SavedVariables; do
        if [ -L "$lien" ]; then
            vrai="$(readlink "$lien")"
            rm "$lien" && cp -Rp "$vrai" "$lien" || fin "$(t "Impossible de remettre $lien : rien d'autre n'a été changé." "Could not put back $lien : nothing else was changed.")" 1
        fi
    done
    vrai="$(readlink "$BOITE")"
    rm "$BOITE" && cp -Rp "$vrai" "$BOITE"
    fin "$(t "C'est remis comme avant. Le dossier SagaCore de votre iCloud Drive reste là : supprimez-le si vous n'en voulez plus." "Everything is back as before. The SagaCore folder stays in your iCloud Drive : delete it if you no longer want it.")"
fi

[ -d "$BOITE" ] || fin "$(t "L'add-on CalendarCoreInbox n'est pas installé : installez Forever SagaCore avec CalendarCore, puis relancez ce fichier." "The CalendarCoreInbox add-on is not installed : install Forever SagaCore with CalendarCore, then run this file again.")" 1

r="$(choix "$(t "Les sauvegardes de la suite vont être rangées dans iCloud Drive, dossier SagaCore. Le jeu ne verra aucune différence. Une copie complète est gardée à côté du jeu." "The suite's saved variables will be moved to iCloud Drive, SagaCore folder. The game will see no difference. A full copy is kept next to the game.")" "$(t "Annuler" "Cancel")" "$BT_CONNECTER")"
[ "$r" = "$BT_CONNECTER" ] || exit 0

# 5. Copie complete avant tout.
COPIE="$JEU/_SagaCore_copie_$(date +%Y%m%d_%H%M%S)"
mkdir -p "$COPIE"
for sv in "$JEU"/WTF/Account/*/SavedVariables; do
    compte="$(basename "$(dirname "$sv")")"
    [ -d "$sv" ] && cp -Rp "$sv" "$COPIE/$compte" || true
done
cp -Rp "$BOITE" "$COPIE/CalendarCoreInbox"

# 6. Le dossier SagaCore, puis chaque compte et la boite : copie, verification, lien.
mkdir -p "$CIBLE" || fin "$(t "Impossible de créer le dossier SagaCore dans iCloud Drive." "Could not create the SagaCore folder in iCloud Drive.")" 1
deplacer() {  # $1 : dossier du jeu, $2 : destination dans iCloud
    [ -L "$1" ] && return 0
    [ -e "$2" ] && mv "$2" "$2.ancien.$(date +%s)"
    mkdir -p "$(dirname "$2")"
    cp -Rp "$1" "$2" || return 1
    diff -rq "$1" "$2" >/dev/null || { rm -rf "$2"; return 1; }
    rm -rf "$1" && ln -s "$2" "$1"
}
for sv in "$JEU"/WTF/Account/*/SavedVariables; do
    compte="$(basename "$(dirname "$sv")")"
    [ "$compte" = "SavedVariables" ] && continue
    deplacer "$sv" "$CIBLE/$compte/SavedVariables" || fin "$(t "Échec pour le compte $compte. Vos sauvegardes sont intactes, copie dans $COPIE." "Failed for account $compte. Your saved variables are intact, copy in $COPIE.")" 1
done
deplacer "$BOITE" "$CIBLE/CalendarCoreInbox" || fin "$(t "Échec pour la boîte aux lettres. Vos sauvegardes sont intactes, copie dans $COPIE." "Failed for the mailbox. Your saved variables are intact, copy in $COPIE.")" 1

# 7. Garder le dossier sur ce Mac (sinon le jeu ne trouverait plus ses fichiers).
brctl download "$CIBLE" >/dev/null 2>&1 || true
open -R "$CIBLE"
fin "$(t "C'est connecté. Dernière étape, importante : dans le Finder qui vient de s'ouvrir, clic droit sur le dossier SagaCore, puis Conserver le téléchargement. Sur l'iPhone, dans SagaCore Companion, choisissez ce dossier SagaCore une fois." "Connected. Last step, important : in the Finder window that just opened, right-click the SagaCore folder, then Keep Downloaded. On the iPhone, in SagaCore Companion, choose this SagaCore folder once.")"
