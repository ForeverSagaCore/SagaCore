# Forever SagaCore : connecter le jeu a SagaCore Companion (Windows).
#
# Une seule fois, jeu ferme. Range les sauvegardes de la suite et la boite
# aux lettres de CalendarCore dans un dossier « SagaCore » de votre OneDrive
# (ou Google Drive), et laisse a leur place une jonction : le jeu ne voit
# aucune difference, la page web et l'app lisent ce dossier.
# Une copie complete des sauvegardes est gardee a cote du jeu.
# Relancez ce fichier pour tout remettre comme avant.
# Rien n'est envoye nulle part, hors de votre propre cloud.

Add-Type -AssemblyName System.Windows.Forms
$ErrorActionPreference = "Stop"
$FR = (Get-Culture).TwoLetterISOLanguageName -eq "fr"
function T($f, $e) { if ($FR) { $f } else { $e } }
function Dire($t) { [System.Windows.Forms.MessageBox]::Show($t, "Forever SagaCore") | Out-Null }
function Demander($t) { [System.Windows.Forms.MessageBox]::Show($t, "Forever SagaCore", "YesNo") -eq "Yes" }
function Fin($t) { Dire $t; exit }

# 1. Le jeu doit etre ferme.
if (Get-Process | Where-Object { $_.Path -like "*World of Warcraft*" -and $_.Name -notlike "Battle.net*" }) {
    Fin (T "Fermez d'abord le jeu, puis relancez ce fichier." "Close the game first, then run this file again.")
}

# 2. Le cloud : OneDrive d'abord, sinon Google Drive.
$cloud = $env:OneDrive
if (-not $cloud -or -not (Test-Path $cloud)) {
    foreach ($g in @("G:\Mon Drive", "G:\My Drive")) { if (Test-Path $g) { $cloud = $g; break } }
}
if (-not $cloud -or -not (Test-Path $cloud)) { Fin (T "Aucun OneDrive ni Google Drive trouvé sur ce PC. Installez-en un, connectez-vous, puis relancez ce fichier." "No OneDrive or Google Drive found on this PC. Install one, sign in, then run this file again.") }
$cible = Join-Path $cloud "SagaCore"

# 3. Le dossier du jeu (celui qui contient WTF et Interface).
$jeu = $null
foreach ($d in @("C:\Program Files (x86)\World of Warcraft\_forever_", "C:\Program Files\World of Warcraft\_forever_", "D:\World of Warcraft\_forever_")) {
    if (Test-Path (Join-Path $d "WTF\Account")) { $jeu = $d; break }
}
if (-not $jeu) {
    $f = New-Object System.Windows.Forms.FolderBrowserDialog
    $f.Description = (T "Choisissez le dossier _forever_ du jeu (il contient WTF et Interface)." "Choose the game's _forever_ folder (it holds WTF and Interface).")
    if ($f.ShowDialog() -ne "OK") { exit }
    $jeu = $f.SelectedPath
}
if (-not (Test-Path (Join-Path $jeu "WTF\Account"))) { Fin (T "Ce dossier ne contient pas WTF\Account. Choisissez le dossier _forever_ du jeu." "This folder has no WTF\Account. Choose the game's _forever_ folder.") }
$boite = Join-Path $jeu "Interface\AddOns\CalendarCoreInbox"
function EstLien($p) { (Test-Path $p) -and ((Get-Item $p -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) }

# 4. Deja connecte : proposer de tout remettre.
if (EstLien $boite) {
    if (-not (Demander (T "Le jeu est déjà connecté à SagaCore Companion. Tout remettre comme avant ?" "The game is already connected to SagaCore Companion. Put everything back as before ?"))) { exit }
    foreach ($sv in Get-ChildItem (Join-Path $jeu "WTF\Account") -Directory | ForEach-Object { Join-Path $_.FullName "SavedVariables" }) {
        if (EstLien $sv) {
            $vrai = (Get-Item $sv -Force).Target
            cmd /c rmdir "$sv" | Out-Null
            Copy-Item $vrai $sv -Recurse
        }
    }
    $vrai = (Get-Item $boite -Force).Target
    cmd /c rmdir "$boite" | Out-Null
    Copy-Item $vrai $boite -Recurse
    Fin (T "C'est remis comme avant. Le dossier SagaCore de votre cloud reste là : supprimez-le si vous n'en voulez plus." "Everything is back as before. The SagaCore folder stays in your cloud : delete it if you no longer want it.")
}
if (-not (Test-Path $boite)) { Fin (T "L'add-on CalendarCoreInbox n'est pas installé : installez Forever SagaCore avec CalendarCore, puis relancez ce fichier." "The CalendarCoreInbox add-on is not installed : install Forever SagaCore with CalendarCore, then run this file again.") }
if (-not (Demander (T "Les sauvegardes de la suite vont être rangées dans $cible. Le jeu ne verra aucune différence. Une copie complète est gardée à côté du jeu. Connecter ?" "The suite's saved variables will be moved to $cible. The game will see no difference. A full copy is kept next to the game. Connect ?"))) { exit }

# 5. Copie complete avant tout.
$copie = Join-Path $jeu ("_SagaCore_copie_" + (Get-Date -Format "yyyyMMdd_HHmmss"))
New-Item -ItemType Directory $copie | Out-Null
foreach ($c in Get-ChildItem (Join-Path $jeu "WTF\Account") -Directory) {
    $sv = Join-Path $c.FullName "SavedVariables"
    if (Test-Path $sv) { Copy-Item $sv (Join-Path $copie $c.Name) -Recurse }
}
Copy-Item $boite (Join-Path $copie "CalendarCoreInbox") -Recurse

# 6. Copie, verification, jonction (pas besoin des droits d'administrateur).
function Deplacer($depuis, $vers) {
    if (EstLien $depuis) { return }
    if (Test-Path $vers) { Rename-Item $vers ($vers + ".ancien." + [DateTimeOffset]::Now.ToUnixTimeSeconds()) }
    New-Item -ItemType Directory (Split-Path $vers) -Force | Out-Null
    Copy-Item $depuis $vers -Recurse
    $a = (Get-ChildItem $depuis -Recurse -File | Measure-Object Length -Sum).Sum
    $b = (Get-ChildItem $vers -Recurse -File | Measure-Object Length -Sum).Sum
    if ($a -ne $b) { Remove-Item $vers -Recurse -Force; throw "copie incomplete" }
    Remove-Item $depuis -Recurse -Force
    cmd /c mklink /J "$depuis" "$vers" | Out-Null
    # OneDrive : toujours garder sur cet appareil.
    attrib +P -U "$vers" /S /D 2>$null | Out-Null
}
try {
    New-Item -ItemType Directory $cible -Force | Out-Null
    foreach ($c in Get-ChildItem (Join-Path $jeu "WTF\Account") -Directory) {
        $sv = Join-Path $c.FullName "SavedVariables"
        if ($c.Name -ne "SavedVariables" -and (Test-Path $sv)) { Deplacer $sv (Join-Path $cible "$($c.Name)\SavedVariables") }
    }
    Deplacer $boite (Join-Path $cible "CalendarCoreInbox")
} catch {
    Fin ((T "Échec : " "Failed : ") + $_.Exception.Message + (T ". Vos sauvegardes sont intactes, copie dans " ". Your saved variables are intact, copy in ") + $copie)
}
Fin (T "C'est connecté. Ouvrez la page web SagaCore Companion et choisissez une fois le dossier SagaCore de votre cloud." "Connected. Open the SagaCore Companion web page and choose the SagaCore folder of your cloud once.")
