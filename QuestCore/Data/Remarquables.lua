-- Suites de quetes remarquables : les suites qui donnent une recompense hors
-- du commun (sac, cle, mascotte, monture, jouet, objet unique), ou qui
-- commencent par un objet trouve. Lues par Core/Remarquables.lua.
--
-- Comment la liste a ete faite (a refaire de la meme facon si la base
-- change) : dans la QuestieDB, toutes les quetes qu'un objet recompense
-- (ItemDB questRewards), en gardant les objets atypiques :
--   classe 1 (conteneur, sac), 13 (cle), 15/1 a 15/5 (divers : reactif,
--   mascotte, fete, autre, monture), 15/0 qui ne s'ouvre pas (drapeau 4
--   absent : pas un simple paquet de butin), 0/8 (consommable "autre" :
--   jouets comme le yeti mecanique).
-- Sans les quetes de classe (une seule classe, onglet Classe), de metier
-- (requiredSkill, onglet Metiers), a repeter (specialFlags 1) ni retirees
-- par Questie. Chaque quete gardee est remontee a toute sa suite
-- (preQuestGroup, preQuestSingle, nextQuestInChain, breadcrumbs). Puis tri a
-- la main : les paquets de butin, livres de metier et recompenses de
-- reputation repetees sont ecartes ; restent les suites dont la recompense
-- vaut le detour. Essais : essais_remarquables.lua (critere verifie).
--
-- ids : toutes les quetes de la suite, toutes factions (le personnage ne
-- garde que les siennes : race, classe, faction). titre et pourquoi : cles
-- de langue (Locale/*.lua, NOTABLE_*).

local _, NS = ...

NS.remarquablesDonnees = {
    { cle = "BOOKS", ids = { 91741, 92124, 91743, 91745, 91752, 91758, 91772, 91775 } },
    { cle = "CLEARCUTTER", ids = { 98424, 98427 } },
    { cle = "BIGOBOX", ids = { 983, 1001, 1002, 1003 } },
    { cle = "SANDERS", ids = { 136, 138, 139, 140 } },
    { cle = "VYRIN", ids = { 257, 258, 271, 531 } },
    { cle = "SHIPWRIGHT", ids = { 97914, 97926 } },
    { cle = "WATCHERS", ids = { 56, 57, 58 } },
    { cle = "RAENE", ids = { 991, 1023, 1024, 1026, 1027, 1028, 1055, 1029, 1030, 1045, 1046 } },
    { cle = "SLEEPING_BAG", ids = { 79007, 79008, 79192, 79980, 79974, 79975, 79976 } },
    { cle = "WEEVIL", ids = { 93176 } },
    { cle = "RAPTOR", ids = { 655, 672, 674, 675, 701, 702, 847 } },
    { cle = "ILALAI", ids = { 207, 203, 204, 205, 95786, 95787, 95799, 629, 95748, 95770, 95775, 96078 } },
    { cle = "CORTELLO", ids = { 624, 625, 626 } },
    { cle = "KROLDOK", ids = { 94973, 94974, 94980, 94981 } },
    { cle = "KODO", ids = { 97446 } },
    { cle = "OOX", ids = { 351, 648, 485, 836, 2766, 2767, 3721 } },
    { cle = "PLATINUM", ids = { 2278, 2279, 2280, 2439, 2440 } },
    { cle = "SPRITE", ids = { 2969, 2970, 2972, 3841, 3842, 3843, 4297, 4298 } },
    { cle = "SEARING_KEY", ids = { 3181, 3182, 3201 } },
    { cle = "RAKHLIKH", ids = { 2784, 2621, 2622, 2623, 2783, 2801, 2681, 2702, 2701, 2721, 2743, 2744, 3141,
        3508, 3509, 3510, 3511, 3602, 3621, 3625, 3626, 3627, 3628 } },
    { cle = "SHADOWFORGE", ids = { 3801, 3802 } },
    { cle = "FROZEN_EGG", ids = { 4726, 4808, 4809, 4810, 4907, 4734 } },
    { cle = "YETI", ids = { 3783, 977, 5163 } },
    { cle = "WORG", ids = { 4729 } },
    { cle = "SMOLDERWEB", ids = { 4862 } },
    { cle = "SCHOLOMANCE", ids = { 5066, 5090, 5091, 5092, 5097, 5533, 5537, 5538, 5801, 5803, 5505,
        5093, 5094, 5095, 5096, 5098, 838, 964, 5514, 5802, 5804, 5511 } },
    { cle = "VALTHALAK", ids = { 8960, 9032, 8961, 8962, 8963, 8964, 8965, 8966, 8967, 8968, 8969, 8970,
        8985, 8986, 8987, 8988, 8989, 8990, 8991, 8992, 8994, 8995, 8996 } },
    { cle = "GONG", ids = { 8286, 8288, 8301, 8303, 8305, 8519, 8555, 8575, 8576, 8577, 8578, 8584, 8585, 8586,
        8587, 8597, 8598, 8606, 8620, 8728, 8729, 8730, 8733, 8734, 8735, 8736, 8741, 8742, 8743 } },
}
