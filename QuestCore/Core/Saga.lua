local _, NS = ...

-- Nouvelle saga : monter un personnage de 1 a la fin de sa zone de depart,
-- guide pas a pas par la suite (quetes, maitres de classe, metiers, pierre
-- de foyer), en decouvrant au passage ce que fait chaque add-on.
--   * le trajet des quetes : un parcours (genre "saga") dans l'ordre des
--     etudes (Data/Sagas.lua), guide par l'objectif "saga" (Core/Guidage.lua) ;
--   * les jalons : ce qui n'est pas une quete (maitre de classe, apprendre un
--     metier, acheter son outil, lier sa pierre de foyer), chacun a son
--     niveau, glisse dans le guidage au bon moment ;
--   * les decouvertes : une fonction de la suite montree une fois, au moment
--     ou elle sert ;
--   * chapitre 2 : le premier donjon (sa suite de quetes, puis le donjon).
-- Une saga par personnage (QuestCoreDB.sagas), un plan prepare pour le compte
-- (QuestCoreDB.sagaPreparee), propose au prochain personnage qui correspond.

NS.saga = {}
local saga = NS.saga

local function Lire(...) return NS.ref.Lire(...) end
local function L() return NS.L end
local function S() return _G.CoreSuite end

-- La zone de depart de chaque race (identifiant de race du jeu).
local ZONE_DE_RACE = { [1] = 1429, [3] = 1426, [7] = 1426, [4] = 1438, [2] = 1411, [8] = 1411, [6] = 1412, [5] = 1420 }
local NOM_DE_RACE = { [1] = "Human", [2] = "Orc", [3] = "Dwarf", [4] = "NightElf", [5] = "Scourge", [6] = "Tauren",
    [7] = "Gnome", [8] = "Troll" }
local CAMP_DE_RACE = { [1] = "Alliance", [3] = "Alliance", [4] = "Alliance", [7] = "Alliance",
    [2] = "Horde", [5] = "Horde", [6] = "Horde", [8] = "Horde" }
-- Classes possibles par race (Classic).
local CLASSES_DE_RACE = {
    [1] = { "WARRIOR", "PALADIN", "ROGUE", "PRIEST", "MAGE", "WARLOCK" },
    [3] = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST" },
    [7] = { "WARRIOR", "ROGUE", "MAGE", "WARLOCK" },
    [4] = { "WARRIOR", "HUNTER", "ROGUE", "PRIEST", "DRUID" },
    [2] = { "WARRIOR", "HUNTER", "ROGUE", "SHAMAN", "WARLOCK" },
    [8] = { "WARRIOR", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE" },
    [6] = { "WARRIOR", "HUNTER", "SHAMAN", "DRUID" },
    [5] = { "WARRIOR", "ROGUE", "PRIEST", "MAGE", "WARLOCK" },
}
saga.CLASSES_DE_RACE = CLASSES_DE_RACE
saga.RACES = { 1, 3, 7, 4, 2, 8, 6, 5 }

-- Metiers : ligne de competence, sort d'apprenti (son nom dans la langue du
-- jeu), principal ou secondaire.
local SORT_DE_METIER = { [186] = 2575, [182] = 2366, [393] = 8613, [171] = 2259, [164] = 2018, [333] = 7411,
    [202] = 4036, [165] = 2108, [197] = 3908, [185] = 2550, [129] = 3273, [356] = 7620 }
saga.PRINCIPAUX = { 182, 186, 393, 171, 164, 333, 202, 165, 197 }
saga.SECONDAIRES = { 185, 129, 356 }
local RECOLTE = { [182] = true, [186] = true, [393] = true }
-- Les paires conseillees par classe (etude du 2026-12-07) : pour les lanceurs
-- de sorts, herboristerie et alchimie, qui se font dans la zone de depart.
local PAIRES = { WARRIOR = { 186, 164 }, PALADIN = { 186, 164 }, HUNTER = { 393, 165 }, ROGUE = { 393, 165 },
    SHAMAN = { 393, 165 }, DRUID = { 393, 165 }, PRIEST = { 182, 171 }, MAGE = { 182, 171 }, WARLOCK = { 182, 171 } }
-- Le premier donjon de chaque camp (zone du donjon).
local NIVEAU_DONJON = 13

local NOMS_METIERS = {
    [182] = { frFR = "Herboristerie", enUS = "Herbalism", deDE = "Kräuterkunde", esES = "Herboristería", itIT = "Erbalismo", ruRU = "Травничество", zhCN = "草药学" },
    [186] = { frFR = "Minage", enUS = "Mining", deDE = "Bergbau", esES = "Minería", itIT = "Estrazione", ruRU = "Горное дело", zhCN = "采矿" },
    [393] = { frFR = "Dépeçage", enUS = "Skinning", deDE = "Kürschnerei", esES = "Desuello", itIT = "Scuoiatura", ruRU = "Снятие шкур", zhCN = "剥皮" },
    [171] = { frFR = "Alchimie", enUS = "Alchemy", deDE = "Alchemie", esES = "Alquimia", itIT = "Alchimia", ruRU = "Алхимия", zhCN = "炼金术" },
    [164] = { frFR = "Forge", enUS = "Blacksmithing", deDE = "Schmiedekunst", esES = "Herrería", itIT = "Forgiatura", ruRU = "Кузнечное дело", zhCN = "锻造" },
    [333] = { frFR = "Enchantement", enUS = "Enchanting", deDE = "Verzauberkunst", esES = "Encantamiento", itIT = "Incantamento", ruRU = "Наложение чар", zhCN = "附魔" },
    [202] = { frFR = "Ingénierie", enUS = "Engineering", deDE = "Ingenieurskunst", esES = "Ingeniería", itIT = "Ingegneria", ruRU = "Инженерное дело", zhCN = "工程学" },
    [165] = { frFR = "Travail du cuir", enUS = "Leatherworking", deDE = "Lederverarbeitung", esES = "Peletería", itIT = "Conciatura", ruRU = "Кожевничество", zhCN = "制皮" },
    [197] = { frFR = "Couture", enUS = "Tailoring", deDE = "Schneiderei", esES = "Sastrería", itIT = "Sartoria", ruRU = "Портняжное дело", zhCN = "裁缝" },
    [185] = { frFR = "Cuisine", enUS = "Cooking", deDE = "Kochkunst", esES = "Cocina", itIT = "Cucina", ruRU = "Кулинария", zhCN = "烹饪" },
    [129] = { frFR = "Secourisme", enUS = "First Aid", deDE = "Erste Hilfe", esES = "Primeros auxilios", itIT = "Primo soccorso", ruRU = "Первая помощь", zhCN = "急救" },
    [356] = { frFR = "Pêche", enUS = "Fishing", deDE = "Angeln", esES = "Pesca", itIT = "Pesca", ruRU = "Рыбная ловля", zhCN = "钓鱼" },
}
local function Langue()
    local S_ = S()
    return (S_ and S_.Langue and S_.Langue()) or NS.langue or (GetLocale and GetLocale()) or "enUS"
end
function saga.NomDeMetier(ligne)
    local n = NOMS_METIERS[ligne]
    if not n then return "#" .. tostring(ligne) end
    return n[Langue()] or n.enUS
end

function saga.NomDeRace(race)
    local info = NS.Lecture("C_CreatureInfo.GetRaceInfo")
    local ok, r = pcall(info or function() end, race)
    if ok and type(r) == "table" and r.raceName then return r.raceName end
    return NOM_DE_RACE[race] or tostring(race)
end

function saga.NomDeClasse(classe)
    local noms = _G.LOCALIZED_CLASS_NAMES_MALE
    return (type(noms) == "table" and noms[classe]) or classe
end

function saga.CouleurDeClasse(classe)
    local c = _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[classe]
    return c and string.format("|cff%02x%02x%02x", c.r * 255, c.g * 255, c.b * 255) or "|cffffffff"
end

function saga.NomDeZone(carte)
    local info = NS.Appeler(NS.Lecture("C_Map.GetMapInfo"), carte)
    return type(info) == "table" and info.name or tostring(carte)
end

function saga.NomDeDonjon(zone)
    -- Les donjons propres a Forever n'ont pas de zone du jeu : leur nom vient
    -- de la liste des donjons.
    local D = NS.donjons
    local okD, dj = pcall(function() return D and D.DeZone and D.DeZone(zone) end)
    if okD and type(dj) == "table" and type(dj.nom) == "string" and dj.nom ~= "" then return dj.nom end
    local nom = NS.Appeler(NS.Lecture("C_Map.GetAreaInfo"), zone)
    return type(nom) == "string" and nom ~= "" and nom or tostring(zone)
end

-- ---------------------------------------------------------------------------
-- Donnees et rangement
-- ---------------------------------------------------------------------------

function saga.ZoneDeRace(race) return ZONE_DE_RACE[tonumber(race) or 0] end
function saga.Donnees(carte) return NS.SAGAS and NS.SAGAS[carte] end
function saga.PaireConseillee(classe) return PAIRES[classe] or { 182, 171 } end
function saga.EstRecolte(ligne) return RECOLTE[ligne] == true end
function saga.CampDeRace(race) return CAMP_DE_RACE[race] end

local function Base()
    _G.QuestCoreDB = type(_G.QuestCoreDB) == "table" and _G.QuestCoreDB or {}
    local db = _G.QuestCoreDB
    db.sagas = type(db.sagas) == "table" and db.sagas or {}
    db.sagaVues = type(db.sagaVues) == "table" and db.sagaVues or {}
    return db
end

function saga.De(cle)
    if not cle then return nil end
    local s = Base().sagas[cle]
    return type(s) == "table" and s or nil
end

function saga.Preparee()
    local plan = Base().sagaPreparee
    return type(plan) == "table" and plan or nil
end

function saga.Preparer(plan)
    if type(plan) ~= "table" then Base().sagaPreparee = nil return end
    Base().sagaPreparee = { race = plan.race, classe = plan.classe, metiers = plan.metiers,
        secondaires = plan.secondaires, quand = time and time() or 0 }
end

-- Le plan prepare convient-il a ce personnage (race, et classe si choisie) ?
function saga.PlanPour(p)
    local plan = saga.Preparee()
    if not (plan and p) then return nil end
    if tonumber(plan.race) ~= tonumber(p.race) then return nil end
    if plan.classe and p.classe and plan.classe ~= p.classe then return nil end
    return plan
end

-- Le plan par defaut d'un personnage : la paire conseillee pour sa classe,
-- cuisine et secourisme.
function saga.PlanParDefaut(p)
    local paire = saga.PaireConseillee(p and p.classe)
    return { race = p and p.race, classe = p and p.classe, metiers = { paire[1], paire[2] }, secondaires = { 185, 129 } }
end

-- Une saga est-elle possible pour ce personnage (zone de depart connue) ?
function saga.Possible(p)
    local carte = p and saga.ZoneDeRace(p.race)
    return carte ~= nil and saga.Donnees(carte) ~= nil
end

-- ---------------------------------------------------------------------------
-- Commencer, abandonner
-- ---------------------------------------------------------------------------

local function OrdreDesQuetes(d, race, classe)
    local ordre = d.ordres[tostring(race) .. ":" .. tostring(classe)]
    if not ordre then
        -- Une combinaison absente des etudes : la meme race, sinon la zone.
        for cle, ids in pairs(d.ordres) do
            if cle:match("^" .. tostring(race) .. ":") then ordre = ids break end
        end
    end
    if not ordre then for _, ids in pairs(d.ordres) do ordre = ids break end end
    local t = {}
    for _, id in ipairs(ordre or {}) do table.insert(t, id) end
    return t
end

-- Le Camping 101 de chaque metier choisi, glisse apres les quetes de son
-- niveau (il se prend chez l'aventurier, vers le niveau 5).
local function AvecCamping(ids, d, lignes)
    local ajouts = {}
    for _, ligne in ipairs(lignes) do
        local m = d.metiers[ligne]
        if m and m.camping then table.insert(ajouts, m.camping) end
    end
    if #ajouts == 0 then return ids end
    local place = #ids + 1
    for i, id in ipairs(ids) do
        if (tonumber(Lire("QuestDB", id, "questLevel")) or 0) >= 6 then place = i break end
    end
    for k, id in ipairs(ajouts) do table.insert(ids, place + k - 1, id) end
    return ids
end

-- Les metiers de l'initiation : les deux choisis, les secondaires choisis,
-- et toujours la cuisine et le secourisme (tout le monde peut les apprendre).
function saga.LignesChoisies(s)
    local t, vus = {}, {}
    local function Ajouter(l)
        l = tonumber(l)
        if l and not vus[l] then vus[l] = true table.insert(t, l) end
    end
    for _, l in ipairs(s and s.metiers or {}) do Ajouter(l) end
    for _, l in ipairs(s and s.secondaires or {}) do Ajouter(l) end
    Ajouter(185)
    Ajouter(129)
    return t
end

-- Commencer la saga du personnage connecte : son trajet (un parcours), ses
-- jalons, et le guidage lance. mode "decouverte" : sans trajet de zone de
-- depart (personnage deja avance), seulement les decouvertes.
function saga.Commencer(cle, p, plan, mode)
    if not (cle and p) then return nil end
    plan = plan or saga.PlanPour(p) or saga.PlanParDefaut(p)
    local s = { race = p.race, classe = p.classe, metiers = plan.metiers or {}, secondaires = plan.secondaires or {},
        debut = time and time() or 0, visites = {}, decouvertes = {}, niveauMaitre = 0, mode = mode or "depart",
        niveauDebut = p.niveau }
    if s.mode == "depart" then
        local carte = saga.ZoneDeRace(p.race)
        local d = carte and saga.Donnees(carte)
        if not d then return nil end
        s.zone = carte
        local ids = AvecCamping(OrdreDesQuetes(d, p.race, p.classe), d, saga.LignesChoisies(s))
        local pc = NS.parcours.CreerSaga(cle, ids, string.format(L().SAGA_ROUTE_NAME, saga.NomDeZone(carte)))
        s.uid = pc and pc.uid or nil
    end
    Base().sagas[cle] = s
    -- Le plan prepare a servi.
    if saga.PlanPour(p) then Base().sagaPreparee = nil end
    Base().sagaVues[cle] = true
    -- Le chrono part avec l'initiation.
    if s.mode == "depart" then pcall(saga.DemarrerChrono, p, s) end
    if s.mode == "depart" and NS.guidage and NS.guidage.Lancer then pcall(NS.guidage.Lancer, "saga", {}) end
    -- Le suivi s'ouvre sur l'onglet de la saga : chaque etape, pas a pas.
    if s.mode == "depart" and NS.suivi and NS.suivi.MontrerSaga then pcall(NS.suivi.MontrerSaga) end
    if S() and S().RafraichirVerrous then pcall(S().RafraichirVerrous) end
    saga.Rafraichir()
    return s
end

function saga.Abandonner(cle)
    local s = saga.De(cle)
    if not s then return end
    if NS.guidage and NS.guidage.EstActif and NS.guidage.EstActif("saga", {}) then
        pcall(S().Arreter, "joueur")
    end
    if s.uid then
        for _, pc in ipairs(NS.parcours.Liste(cle)) do
            if pc.uid == s.uid then NS.parcours.Supprimer(cle, pc.id) break end
        end
    end
    Base().sagas[cle] = nil
    if S() and S().RafraichirVerrous then pcall(S().RafraichirVerrous) end
    saga.Rafraichir()
end

-- Arreter le tutoriel pour ce personnage : le guidage s'arrete, son trajet
-- s'efface, et toute la suite s'ouvre. La saga reste notee (arretee) : la
-- page Initiation ne revient plus pour lui.
function saga.Arreter(cle)
    local s = saga.De(cle)
    if not s then return end
    -- Le guidage de l'initiation s'arrete.
    if NS.guidage and NS.guidage.EstActif and NS.guidage.EstActif("saga", {}) then
        pcall(S().Arreter, "joueur")
    end
    -- Son trajet disparait (les quetes du journal, elles, restent).
    for _, pc in ipairs(NS.parcours.Liste(cle) or {}) do
        if (s.uid and pc.uid == s.uid) or pc.genre == "saga" then pcall(NS.parcours.Supprimer, cle, pc.id) end
    end
    -- Tout ce que l'initiation avait note (etapes vues, nouveautes, chrono,
    -- rappels, ouvertures) est efface : il ne reste que la trace qu'elle a
    -- ete arretee, pour qu'elle ne revienne pas sur ce personnage.
    Base().sagas[cle] = { arretee = true, terminee = true, mode = s.mode, zone = s.zone, race = s.race, classe = s.classe }
    saga.Oublier()
    -- Toute la suite s'ouvre, tout de suite (colonnes, menus, raccourcis).
    if S() and S().RafraichirVerrous then pcall(S().RafraichirVerrous) end
    if S() and S().RafraichirRaccourcis then pcall(S().RafraichirRaccourcis) end
    saga.Rafraichir()
    if NS.fenetre and NS.fenetre.Rendre then pcall(NS.fenetre.Rendre) end
    if NS.Dire then NS.Dire(L().SAGA_STOPPED) end
end

-- La demande avant d'arreter (fenetre du jeu, comme partout dans le jeu).
function saga.DemanderArret(cle)
    cle = cle or (NS.ClePersonnage and NS.ClePersonnage())
    if not (cle and saga.De(cle)) then return end
    -- La question de QuestCore (jamais la fenetre systeme du jeu, qu'un
    -- add-on ne doit pas toucher).
    if NS.suivi and NS.suivi.Demander then
        NS.suivi.Demander(L().SAGA_STOP_ASK, function() saga.Arreter(cle) end,
            { libOui = L().SAGA_STOP_YES, libNon = L().SAGA_STOP_NO, large = true })
    end
end

-- Terminer l'initiation, tous ses objectifs atteints : elle est reussie,
-- toute la suite s'ouvre, et la page Initiation presente chaque outil avec
-- sa page d'aide. Les quetes manquees restent faisables.
function saga.Terminer(cle)
    cle = cle or (NS.ClePersonnage and NS.ClePersonnage())
    local s = cle and saga.De(cle)
    if not s or s.terminee then return end
    if saga.CompterChrono then pcall(saga.CompterChrono) end
    s.terminee = true
    s.reussie = true
    if s.chrono then s.chronoFin = s.chrono end
    if NS.guidage and NS.guidage.EstActif and NS.guidage.EstActif("saga", {}) then
        pcall(S().Arreter, "joueur")
    end
    saga.Oublier()
    if S() and S().RafraichirVerrous then pcall(S().RafraichirVerrous) end
    if S() and S().RafraichirRaccourcis then pcall(S().RafraichirRaccourcis) end
    saga.Rafraichir()
    if NS.Dire then NS.Dire(L().SAGA_FINISHED) end
    if NS.fenetre and NS.fenetre.OuvrirPage then pcall(NS.fenetre.OuvrirPage, "initiation") end
end

function saga.Parcours(cle)
    local s = saga.De(cle)
    return s and s.uid and NS.parcours.TrouverUid(cle, s.uid) or nil
end

function saga.Rafraichir()
    if saga.Oublier then saga.Oublier() end
    if S() and S().Invalider then pcall(S().Invalider) end
    if NS.carte and NS.carte.Invalider then pcall(NS.carte.Invalider) end
    if NS.suivi and NS.suivi.Rendre then pcall(NS.suivi.Rendre) end
    if NS.fenetre and NS.fenetre.Visible and NS.fenetre.Visible() then pcall(NS.fenetre.Rendre) end
end

-- ---------------------------------------------------------------------------
-- Les jalons : ce qui n'est pas une quete
-- ---------------------------------------------------------------------------

-- Le personnage connait-il ce metier (et a quel rang) ?
local function RangDeMetier(ligne)
    local CM = NS.classeMetiers
    if not (CM and CM.Metiers) then return nil end
    local ok, liste = pcall(CM.Metiers)
    for _, m in ipairs(ok and liste or {}) do
        if m.ligne == ligne then return m.rang or 0 end
    end
    -- Le sort d'apprenti connu (avant que la liste du jeu suive).
    local sort = SORT_DE_METIER[ligne]
    local connu = NS.Lecture("IsPlayerSpell") or NS.Lecture("IsSpellKnown")
    if sort and connu then
        local okS, oui = pcall(connu, sort)
        if okS and oui then return 1 end
    end
    return nil
end
saga.RangDeMetier = RangDeMetier

-- Les outils qui font le meme travail (une autre pioche, un autre couteau
-- a depecer, un autre marteau) : achetes ailleurs, gagnes en quete, ils
-- comptent comme l'outil prevu.
local OUTILS_EQUIVALENTS = {
    [2901] = { 756, 778, 1819, 1959, 9465, 20723 },   -- pioche de mineur
    [7005] = { 12709, 19901 },                          -- couteau a depecer
}
local OUTILS_VRAIS = { [2901] = true, [7005] = true, [5956] = true, [6217] = true, [6219] = true }
local function UnExemplaire(id)
    local compter = NS.Lecture("GetItemCount")
    local ok, n = pcall(compter or function() return 0 end, id)
    if ok and (tonumber(n) or 0) > 0 then return true end
    local porte = NS.Lecture("IsEquippedItem")
    local okE, oui = pcall(porte or function() return false end, id)
    return okE and oui == true
end
local function Possede(objet)
    if UnExemplaire(objet) then return true end
    for _, autre in ipairs(OUTILS_EQUIVALENTS[objet] or {}) do
        if UnExemplaire(autre) then return true end
    end
    -- Un objet du meme nom (une version propre au serveur, par exemple).
    local info = NS.Lecture("GetItemInfo")
    local okN, nom = pcall(info or function() end, objet)
    if okN and type(nom) == "string" and nom ~= "" and UnExemplaire(nom) then return true end
    return false
end

local function NomDeLObjet(o)
    local info = NS.Lecture("GetItemInfo")
    local ok, nom = pcall(info or function() end, o.objet)
    if ok and type(nom) == "string" then return nom end
    local n = Lire("ItemDB", o.objet, "name")
    return n or o.nomObjet or ("#" .. tostring(o.objet))
end

local function NomDuPnj(lieu)
    if lieu and lieu.pnj then
        local n = Lire("NpcDB", lieu.pnj, "name")
        if type(n) == "string" and n ~= "" then return n end
    end
    return lieu and lieu.nom or "?"
end
saga.NomDuPnj = NomDuPnj

-- Des PNJ que la base range parmi les maitres mais qui n'enseignent aucun
-- sort (Forever) : jamais proposes comme maitre de classe.
local PAS_MAITRES = { [258785] = true } -- Grande pretresse Mims : oublier ses talents seulement
saga.PAS_MAITRES = PAS_MAITRES

-- Le maitre de classe le plus proche (meme continent), sinon le premier.
local function MaitreProche(lieux)
    local Lx = S() and S().Lieux
    local ici = Lx and Lx.Ici and Lx.Ici()
    local meilleur, choix, premier
    for _, l in ipairs(lieux or {}) do
        if not PAS_MAITRES[l.pnj or 0] then
        premier = premier or l
        if ici and ici.wx and Lx.Monde then
            local wx, wy, c = Lx.Monde(l.carte, l.x / 100, l.y / 100)
            if wx and c == ici.continent then
                local dist = (wx - ici.wx) ^ 2 + (wy - ici.wy) ^ 2
                if not meilleur or dist < meilleur then meilleur, choix = dist, l end
            end
        end
        end
    end
    return choix or premier or (lieux and lieux[1])
end

-- { { cle, genre, niveau, texte, lieu, prix, fait, visite } } dans l'ordre :
-- par niveau, la pierre de foyer, le maitre de classe, puis chaque metier
-- (son maitre, puis ses achats). Le niveau d'un metier est le premier
-- passage du trajet pres de son maitre (etude), jamais avant le niveau requis.
local ORDRE_GENRE = { foyer = 1, maitre = 2, apprendre = 3, outil = 3 }
function saga.Jalons(p, s)
    local liste = {}
    if not (p and s and s.mode == "depart") then return liste end
    local d = saga.Donnees(s.zone)
    if not d then return liste end
    local LL = L()
    local visites = type(s.visites) == "table" and s.visites or {}
    if d.foyer then
        table.insert(liste, { cle = "foyer", genre = "foyer", niveau = d.foyer.niveau or 5, lieu = d.foyer,
            texte = string.format(LL.SAGA_J_HEARTH, NomDuPnj(d.foyer)), fait = visites.foyer == true })
    end
    local m = d.maitres and d.maitres[s.classe]
    if m then
        local plafond = math.floor((d.niveau or 12) + 0.99)
        for _, n in ipairs(m.niveaux or {}) do
            if n <= plafond then
                local cleJ = "maitre" .. n
                table.insert(liste, { cle = cleJ, genre = "maitre", niveau = n, lieux = m.lieux,
                    texte = string.format(LL.SAGA_J_TRAINER, n),
                    fait = (tonumber(s.niveauMaitre) or 0) >= n or visites[cleJ] == true })
            end
        end
    end
    for rangLigne, ligne in ipairs(saga.LignesChoisies(s)) do
        local mt = d.metiers and d.metiers[ligne]
        if mt then
            local niveau = math.max(1, tonumber(mt.niveau) or 1)
            local rang = RangDeMetier(ligne)
            if mt.formateur then
                local cleJ = "apprendre" .. ligne
                table.insert(liste, { cle = cleJ, genre = "apprendre", niveau = niveau, lieu = mt.formateur, ligne = ligne,
                    rangLigne = rangLigne, sous = 0,
                    texte = string.format(LL.SAGA_J_LEARN, saga.NomDeMetier(ligne)), fait = rang ~= nil })
            end
            for k, o in ipairs(mt.outils or {}) do
                local cleJ = "outil" .. ligne .. "_" .. k
                table.insert(liste, { cle = cleJ, genre = "outil", niveau = niveau, lieu = o, prix = o.prix, ligne = ligne,
                    rangLigne = rangLigne, sous = k,
                    texte = string.format(LL.SAGA_J_BUY, NomDeLObjet(o)),
                    fait = Possede(o.objet) or visites[cleJ] == true
                        -- Un vrai outil (pioche, couteau, marteau, baguette) :
                        -- le metier qui a deja monte prouve qu'on l'a.
                        or (OUTILS_VRAIS[o.objet] and (rang or 0) >= 2) or false })
            end
        end
    end
    for _, j in ipairs(liste) do j.visite = visites[j.cle] == true end
    table.sort(liste, function(a, b)
        if a.niveau ~= b.niveau then return a.niveau < b.niveau end
        local ga, gb = ORDRE_GENRE[a.genre] or 9, ORDRE_GENRE[b.genre] or 9
        if ga ~= gb then return ga < gb end
        if (a.rangLigne or 0) ~= (b.rangLigne or 0) then return (a.rangLigne or 0) < (b.rangLigne or 0) end
        if (a.sous or 0) ~= (b.sous or 0) then return (a.sous or 0) < (b.sous or 0) end
        return a.cle < b.cle
    end)
    return liste
end

function saga.CompteJalons(p, s)
    local fait, total = 0, 0
    for _, j in ipairs(saga.Jalons(p, s)) do
        total = total + 1
        if j.fait then fait = fait + 1 end
    end
    return fait, total
end

-- Le lieu d'un jalon : { carte, x, y (0-1), nom }.
function saga.LieuDe(j)
    local l = j.lieu or MaitreProche(j.lieux)
    if not l then return nil end
    return { carte = l.carte, x = l.x / 100, y = l.y / 100, nom = NomDuPnj(l) }
end

-- Le jalon a faire maintenant : pas fait, pas deja visite, a son niveau, et
-- payable (on ne guide pas vers un achat sans l'argent).
function saga.JalonActuel(p, s)
    local argent = NS.Appeler(NS.Lecture("GetMoney")) or 0
    for _, j in ipairs(saga.Jalons(p, s)) do
        if not j.fait and not j.visite and (p.niveau or 1) >= j.niveau and (not j.prix or argent >= j.prix) then
            return j
        end
    end
    return nil
end

function saga.Visite(cle, cleJalon)
    local s = saga.De(cle)
    if not (s and cleJalon) then return end
    s.visites = type(s.visites) == "table" and s.visites or {}
    s.visites[cleJalon] = true
    if saga.Oublier then saga.Oublier() end
end

-- Un jalon passe, a refaire : on y retourne.
function saga.Revoir(cle, cleJalon)
    local s = saga.De(cle)
    if s and type(s.visites) == "table" then s.visites[cleJalon] = nil end
    if NS.guidage and NS.guidage.Lancer then pcall(NS.guidage.Lancer, "saga", {}) end
    saga.Rafraichir()
end

-- ---------------------------------------------------------------------------
-- Les deblocages : en initiation, rien de la suite n'apparait avant de
-- servir. Chaque add-on, chaque page s'ouvre quand le jeu le rend utile :
-- une potion dans les sacs (AuraCore), un buff a poser sur les autres, un
-- metier appris (CraftCore), un objet a porter (StuffCore), un premier haut
-- fait (GloryCore)... Avant, il n'est pas affiche (Suite.lua :
-- _G.CoreSuiteInitiation.Verrouille). En s'ouvrant, il s'annonce et prend
-- place dans « Nouveau » du suivi. Seulement pour ce personnage, et
-- seulement pendant l'initiation. Le niveau sert d'ordre (mode decouverte)
-- et de repli quand une entree n'a pas de declencheur.
-- ---------------------------------------------------------------------------

local function Installe(addon)
    if not addon or addon == "QuestCore" then return true end
    local ok, oui = pcall(function() return S() and S().Installe and S().Installe(addon) end)
    return ok and oui == true
end

local function Fen() return NS.fenetre end
local function OuvrirAddon(cle) return function() if S() and S().Ouvrir then pcall(S().Ouvrir, cle) end end end
local function OuvrirPage(page) return function() if Fen() and Fen().OuvrirPage then Fen().OuvrirPage(page) end end end

-- Les signes du jeu, lus sous pcall (rien de protege).
local function Api(nom, fn, ...)
    local a = _G[nom]
    if not (type(a) == "table" and type(a[fn]) == "function") then return nil end
    local ok, r, r2 = pcall(a[fn], ...)
    if ok then return r, r2 end
    return nil
end
local function Signe(s, cle) return s and type(s.signes) == "table" and s.signes[cle] or nil end
local function NoterSigne(s, cle, valeur)
    if not s then return end
    s.signes = type(s.signes) == "table" and s.signes or {}
    s.signes[cle] = valeur == nil and true or valeur
end
local function Appel(nom, ...)
    local f = NS.Lecture and NS.Lecture(nom)
    if not f then return nil end
    local ok, r, r2, r3 = pcall(f, ...)
    if ok then return r, r2, r3 end
    return nil
end
-- Les quetes de la saga deja rendues.
local function Rendues(p, s)
    local n = 0
    local ok, chapitres = pcall(saga.Chapitres, p, s)
    for _, c in ipairs(ok and chapitres or {}) do
        for _, e in ipairs(c.etapes) do if e.genre == "quete" and e.action == "R" and e.fait then n = n + 1 end end
    end
    return n
end
local function Metiers()
    local ok, l = pcall(function() return NS.classeMetiers.Metiers() end)
    return ok and type(l) == "table" and l or {}
end
local RECOLTE_SUITE = { [182] = true, [186] = true, [393] = true, [356] = true }
local function Recolte()
    for _, m in ipairs(Metiers()) do if RECOLTE_SUITE[m.ligne] then return true end end
    return false
end
local function Onglet(p, quoi)
    local ok, n = pcall(function() return NS.classeMetiers.Compter(NS.classeMetiers.Tout(p), quoi) end)
    return ok and (tonumber(n) or 0) > 0
end
local function Persos()
    local ok, l = pcall(function() return S() and S().ListePersos and S().ListePersos() end)
    return ok and type(l) == "table" and #l or 1
end
local function EnGroupe()
    if _G.IsInGroup then local ok, oui = pcall(_G.IsInGroup) if ok and oui then return true end end
    return (tonumber(Appel("GetNumGroupMembers")) or 0) > 0
end
-- Un objet meilleur que ce que l'on porte, dans les sacs : une arme ou une
-- piece d'armure blanche ou mieux, que le personnage peut porter (aucune
-- ligne rouge dans son infobulle), d'un niveau d'objet plus haut que ce qui
-- occupe sa place (ou pour une place vide). Lecture seule.
local EMPLACEMENTS = {
    INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_BODY = { 4 },
    INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 }, INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 },
    INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 }, INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 },
    INVTYPE_CLOAK = { 15 }, INVTYPE_WEAPON = { 16, 17 }, INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 },
    INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 }, INVTYPE_RANGED = { 18 },
    INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 },
}
local scanneur
local function Portable(sac, case)
    if not scanneur then
        local cree = NS.Lecture("CreateFrame")
        if not cree then return false end
        scanneur = cree("GameTooltip", "QuestCoreSagaScanneur", nil, "GameTooltipTemplate")
    end
    scanneur:SetOwner(_G.WorldFrame, "ANCHOR_NONE")
    scanneur:ClearLines()
    local ok = pcall(scanneur.SetBagItem, scanneur, sac, case)
    if not ok then return false end
    for i = 2, scanneur:NumLines() do
        for _, cote in ipairs({ "TextLeft", "TextRight" }) do
            local fs = _G["QuestCoreSagaScanneur" .. cote .. i]
            if fs and fs:IsShown() and (fs:GetText() or "") ~= "" then
                local r, g, b = fs:GetTextColor()
                if r and r > 0.9 and g < 0.2 and b < 0.2 then return false end
            end
        end
    end
    return true
end
local function NiveauObjet(lien)
    local info = NS.Lecture("GetItemInfo")
    if not (info and lien) then return 0 end
    local ok, _, _, qualite, niv = pcall(info, lien)
    return ok and (tonumber(niv) or 0) or 0, ok and qualite or nil
end
local function EquipementDansLesSacs()
    local C = _G.C_Container
    local nbCases = (C and C.GetContainerNumSlots) or _G.GetContainerNumSlots
    local lienDe = (C and C.GetContainerItemLink) or _G.GetContainerItemLink
    local info = (_G.C_Item and _G.C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant
    local porte = NS.Lecture("GetInventoryItemLink")
    if not (nbCases and lienDe and info and porte) then return false end
    for sac = 0, 4 do
        local okN, n = pcall(nbCases, sac)
        for case = 1, (okN and tonumber(n)) or 0 do
            local okL, lien = pcall(lienDe, sac, case)
            if okL and lien then
                local okT, _, _, _, place, _, classeO = pcall(info, lien)
                local places = okT and (classeO == 2 or classeO == 4) and EMPLACEMENTS[place] or nil
                if places then
                    local niv, qualite = NiveauObjet(lien)
                    if (qualite or 0) >= 1 and niv > 0 then
                        -- Le moins bon de ses emplacements (bagues, bijoux, armes).
                        local pire
                        for _, slot in ipairs(places) do
                            local okP, l = pcall(porte, "player", slot)
                            local n2 = (okP and l) and NiveauObjet(l) or 0
                            if not pire or n2 < pire then pire = n2 end
                        end
                        if niv > (pire or 0) and Portable(sac, case) then return true end
                    end
                end
            end
        end
    end
    return false
end
local function Niveau(p) return (p and p.niveau) or 1 end
local function JcJ(s)
    if Signe(s, "champ") then return true end
    if Api("PvPCoreAPI", "EnChamp") then return true end
    return (tonumber(Appel("GetPVPLifetimeStats")) or 0) > 0
end
local function Manette()
    local v = Appel("GetCVar", "GamePadEnable")
    if v == "1" then return true end
    local C = _G.C_GamePad
    if C and C.GetActiveDeviceID then local ok, id = pcall(C.GetActiveDeviceID) if ok and id then return true end end
    return false
end

local DEBLOCAGES = {
    -- Toujours la : le guidage et le suivi.
    { cle = "guidage", niveau = 1, texte = "SAGA_D_GUIDE", action = function()
        if NS.guidage and NS.guidage.Lancer then pcall(NS.guidage.Lancer, "saga", {}) end
    end },
    { cle = "suivi", niveau = 1, texte = "SAGA_D_TRACKER", action = function()
        if NS.suivi and NS.suivi.MontrerSaga then pcall(NS.suivi.MontrerSaga) end
    end },
    -- Une manette branchee.
    { cle = "manette", niveau = 1, texte = "SAGA_D_PAD", debloque = function() return Manette() end },
    -- QuestCore, page par page.
    { cle = "carte", niveau = 1, texte = "SAGA_D_MAP", action = function() if Fen() then Fen().OuvrirCarte() end end,
      debloque = function() return (tonumber(Appel("GetNumQuestLogEntries")) or 0) > 0 end },
    { cle = "histoire", niveau = 2, addon = "QuestCore", page = "histoire", texte = "SAGA_D_STORY", action = OuvrirPage("histoire"),
      debloque = function(p, s) return Rendues(p, s) >= 1 end },
    { cle = "lien", niveau = 3, texte = "SAGA_D_LINK", debloque = function() return EnGroupe() end },
    { cle = "disponibles", niveau = 3, addon = "QuestCore", page = "disponibles", texte = "SAGA_D_AVAILABLE",
      action = OuvrirPage("disponibles"), debloque = function(p, s) return Rendues(p, s) >= 3 end },
    { cle = "niveau", niveau = 2, addon = "QuestCore", page = "niveau", texte = "SAGA_D_NEXTLEVEL", action = OuvrirPage("niveau"),
      debloque = function(p) return Niveau(p) >= 2 end },
    { cle = "classe", niveau = 4, addon = "QuestCore", page = "classe", texte = "SAGA_D_CLASS", action = OuvrirPage("classe"),
      debloque = function(p, s) return Signe(s, "queteClasse") ~= nil or Onglet(p, "classe") end },
    { cle = "metiers", niveau = 5, addon = "QuestCore", page = "metiers", texte = "SAGA_D_PROFS", action = OuvrirPage("metiers"),
      debloque = function() return #Metiers() > 0 end },
    { cle = "communes", niveau = 6, addon = "QuestCore", page = "communes", texte = "SAGA_D_ALTS", action = OuvrirPage("communes"),
      debloque = function() return Persos() >= 2 end },
    { cle = "parcours", niveau = 6, addon = "QuestCore", page = "parcours", texte = "SAGA_D_ROUTES", action = OuvrirPage("parcours"),
      debloque = function(p, s) return Rendues(p, s) >= 8 end },
    { cle = "remarquables", niveau = 9, addon = "QuestCore", page = "remarquables", texte = "SAGA_D_NOTABLE",
      action = OuvrirPage("remarquables"), debloque = function(p) return Onglet(p, "remarquables") end },
    { cle = "donjons", niveau = 10, addon = "QuestCore", page = "donjons", texte = "SAGA_D_DUNGEONS", action = OuvrirPage("donjons"),
      debloque = function(p) return Niveau(p) >= 10 end },
    { cle = "objectif", niveau = 10, addon = "QuestCore", page = "objectif", texte = "SAGA_D_LEVEL", action = OuvrirPage("objectif"),
      debloque = function(p) return Niveau(p) >= 10 end },
    -- AuraCore : des qu'il a quelque chose a suivre.
    { cle = "auracore", niveau = 2, addon = "AuraCore", texte = "SAGA_D_AURA", action = OuvrirAddon("AuraCore"),
      debloque = function() return Api("AuraCoreAPI", "ConsommableDansLesSacs") == true or Api("AuraCoreAPI", "BuffConnu") == true end },
    { cle = "aura_conso", niveau = 2, addon = "AuraCore", page = "conso", texte = "SAGA_D_AURA_CONSO",
      debloque = function() return Api("AuraCoreAPI", "ConsommableDansLesSacs") == true end },
    { cle = "aura_buffs", niveau = 2, addon = "AuraCore", page = "petits", texte = "SAGA_D_AURA_BUFFS",
      debloque = function() return Api("AuraCoreAPI", "BuffConnu") == true end },
    { cle = "aura_groupe", niveau = 3, addon = "AuraCore", page = "groupe", texte = "SAGA_D_AURA_GROUP",
      debloque = function() return EnGroupe() end },
    { cle = "aura_nuisibles", niveau = 3, addon = "AuraCore", page = "nuisibles", texte = "SAGA_D_AURA_DEBUFF",
      debloque = function(_, s) return Signe(s, "nuisible") ~= nil end },
    { cle = "aura_cible", niveau = 3, addon = "AuraCore", page = "cible", texte = "SAGA_D_AURA_TARGET",
      debloque = function(_, s) return Signe(s, "cible") ~= nil end },
    { cle = "aura_cycle", niveau = 4, addon = "AuraCore", page = "cycle", texte = "SAGA_D_AURA_CYCLE",
      debloque = function(p) return Niveau(p) >= 4 end },
    { cle = "aura_moncycle", niveau = 6, addon = "AuraCore", page = "moncycle", texte = "SAGA_D_AURA_MYCYCLE",
      debloque = function(p) return Niveau(p) >= 6 end },
    { cle = "aura_defensifs", niveau = 6, addon = "AuraCore", page = "defensifs", texte = "SAGA_D_AURA_DEF",
      debloque = function(p) return Niveau(p) >= 6 end },
    -- ClassCore : au premier maitre de classe, a la premiere quete de classe.
    { cle = "classecore", niveau = 2, addon = "ClassCore", texte = "SAGA_D_CLASSCORE", action = OuvrirAddon("ClassCore"),
      debloque = function(p, s) return Signe(s, "maitre") ~= nil or Signe(s, "queteClasse") ~= nil or Onglet(p, "classe")
          or (tonumber(Appel("UnitCharacterPoints", "player")) or 0) > 0 end },
    { cle = "classe_sorts", niveau = 2, addon = "ClassCore", page = "sorts", texte = "SAGA_D_CL_SPELLS",
      debloque = function(_, s) return Signe(s, "maitre") ~= nil end },
    { cle = "classe_quetes", niveau = 4, addon = "ClassCore", page = "quetes", texte = "SAGA_D_CL_QUESTS",
      debloque = function(p, s) return Signe(s, "queteClasse") ~= nil or Onglet(p, "classe") end },
    { cle = "classe_talents", niveau = 10, addon = "ClassCore", page = "talents", texte = "SAGA_D_CL_TALENTS",
      debloque = function(p) return (tonumber(Appel("UnitCharacterPoints", "player")) or 0) > 0 or Niveau(p) >= 10 end },
    { cle = "classe_objets", niveau = 10, addon = "ClassCore", page = "objets", texte = "SAGA_D_CL_ITEMS",
      debloque = function(p) return Niveau(p) >= 10 end },
    { cle = "classe_familiers", niveau = 10, addon = "ClassCore", page = "familiers", texte = "SAGA_D_CL_PETS",
      debloque = function() return Appel("IsSpellKnown", 1515) == true or Appel("HasPetUI") == true end },
    -- CraftCore : au premier metier appris ; StuffCore : au premier objet a porter.
    { cle = "craftcore", niveau = 5, addon = "CraftCore", texte = "SAGA_D_CRAFT", action = OuvrirAddon("CraftCore"),
      debloque = function() return #Metiers() > 0 end },
    { cle = "stuffcore", niveau = 3, addon = "StuffCore", texte = "SAGA_D_STUFF", action = OuvrirAddon("StuffCore"),
      debloque = function() return EquipementDansLesSacs() end },
    -- MapCore : au premier voyage dans une autre zone, ou a la premiere recolte.
    { cle = "mapcore", niveau = 6, addon = "MapCore", texte = "SAGA_D_MAPCORE", action = OuvrirAddon("MapCore"),
      debloque = function(_, s)
          local z = Signe(s, "zones")
          local n = 0
          if type(z) == "table" then for _ in pairs(z) do n = n + 1 end end
          return n >= 2 or Recolte()
      end },
    -- GloryCore : au premier vrai haut fait.
    { cle = "glorycore", niveau = 2, addon = "GloryCore", texte = "SAGA_D_GLORY", action = OuvrirAddon("GloryCore"),
      attente = "SAGA_LOCKED_GLORY",
      debloque = function()
          local n = Api("GloryCoreAPI", "NombreDeFaits")
          return (tonumber(n) or 0) >= 1
      end },
    -- PvPCore : au premier contact JcJ ; sa carte et ses macros au premier champ de bataille.
    { cle = "pvpcore", niveau = 10, addon = "PvPCore", texte = "SAGA_D_PVP", action = OuvrirAddon("PvPCore"),
      debloque = function(_, s) return JcJ(s) end },
    { cle = "pvp_carte", niveau = 10, addon = "PvPCore", page = "carte", texte = "SAGA_D_PVP_BG",
      debloque = function(_, s) return Signe(s, "champ") ~= nil end },
    { cle = "pvp_macros", niveau = 10, addon = "PvPCore", page = "macros", texte = "SAGA_D_PVP_BG",
      debloque = function(_, s) return Signe(s, "champ") ~= nil end },
    { cle = "pvp_parties", niveau = 10, addon = "PvPCore", page = "parties", texte = "SAGA_D_PVP_BG",
      debloque = function(_, s) return Signe(s, "champ") ~= nil end },
    -- GuildCore : des que le personnage est dans une guilde.
    { cle = "guildcore", niveau = 5, addon = "GuildCore", texte = "SAGA_D_GUILD", action = OuvrirAddon("GuildCore"),
      debloque = function() return Appel("IsInGuild") and true or false end },
    -- CalendarCore (l'agenda de l'app) et FriendsCore (le choix des add-ons de
    -- trajet) servent le compte, pas le debutant : apres l'initiation.
    { cle = "calendarcore", niveau = 25, addon = "CalendarCore", texte = "SAGA_D_CALENDAR", action = OuvrirAddon("CalendarCore") },
    { cle = "friendscore", niveau = 25, addon = "FriendsCore", texte = "SAGA_D_FRIENDS", action = OuvrirAddon("FriendsCore") },
    -- Le patrimoine s'ouvre au niveau 25 : apres l'initiation.
    { cle = "legacycore", niveau = 25, addon = "LegacyCore", texte = "SAGA_D_LEGACY", action = OuvrirAddon("LegacyCore") },
}
saga.NoterSigne = NoterSigne
saga.DEBLOCAGES = DEBLOCAGES

-- Les outils de la suite installes, chacun avec sa page d'aide :
-- { { addon, texte } }, QuestCore en premier.
function saga.Bilan()
    local t, vus = {}, {}
    for _, dcv in ipairs(DEBLOCAGES) do
        local a = dcv.addon
        if a and not vus[a] and Installe(a) and not dcv.page then
            vus[a] = true
            table.insert(t, { addon = a, texte = L()[dcv.texte] or dcv.texte })
        end
    end
    table.insert(t, 1, { addon = "QuestCore", texte = L().SAGA_DONE_QUESTCORE })
    return t
end

-- Une fonction de la suite est-elle ouverte pour ce personnage ? Une fois
-- ouverte, elle le reste (notee dans sa saga). Celles qui ont un
-- declencheur (debloque) s'ouvrent quand elles servent vraiment ; les
-- autres, au niveau prevu.
-- Un declencheur encore faux n'est relu qu'une fois toutes les deux
-- secondes (les menus demandent souvent ; certains releves coutent).
local essais = {}
-- Ouvertures a revoir une fois (leur declencheur etait trop large).
local A_REVOIR = { stuffcore = true, calendarcore = true, friendscore = true, pvpcore = true }
function saga.Ouvert(dcv, p, s)
    if not dcv then return true end
    if s and type(s.ouverts) == "table" and (tonumber(s.ouvertsRevus) or 0) < 1 then
        for c in pairs(A_REVOIR) do s.ouverts[c] = nil end
        s.ouvertsRevus = 1
    end
    local ouverts = s and type(s.ouverts) == "table" and s.ouverts or nil
    if ouverts and ouverts[dcv.cle] then return true end
    local maintenant = (GetTime and GetTime()) or 0
    local e = essais[dcv.cle]
    if e and e.s == s and e.niveau == (p and p.niveau) and maintenant - e.t < 2 then return false end
    local oui
    if dcv.debloque then
        local ok, r = pcall(dcv.debloque, p, s)
        oui = ok and r == true
    else
        oui = ((p and p.niveau) or 1) >= (dcv.niveau or 1)
    end
    if oui and s then
        s.ouverts = ouverts or {}
        s.ouverts[dcv.cle] = true
    end
    if not oui then essais[dcv.cle] = { t = maintenant, s = s, niveau = p and p.niveau } end
    return oui
end

-- Ce qui vient de s'ouvrir et n'a pas encore ete montre : le suivi et la
-- page les presentent au moment present, un clic les fait decouvrir.
function saga.Nouveautes(p, s)
    local t = {}
    if not (p and s) then return t end
    local vues = type(s.decouvertes) == "table" and s.decouvertes or {}
    -- Un add-on qui vient de s'ouvrir se presente seul : ses pages ouvertes
    -- en meme temps ne font pas une ligne de plus.
    local addonNeuf = {}
    for _, dcv in ipairs(DEBLOCAGES) do
        if dcv.addon and not dcv.page and not vues[dcv.cle] then addonNeuf[dcv.addon] = true end
    end
    for _, dcv in ipairs(DEBLOCAGES) do
        if dcv.cle == "guidage" or dcv.cle == "suivi" then
            -- deja la des le depart : pas une nouveaute
        elseif dcv.page and dcv.addon ~= "QuestCore" and addonNeuf[dcv.addon] then
            -- rien : l'add-on se presente pour elle
        elseif Installe(dcv.addon) and (dcv.niveau or 1) < 25 and not vues[dcv.cle] and saga.Ouvert(dcv, p, s) then
            table.insert(t, { cle = "d:" .. dcv.cle, genre = "decouverte", decouverte = dcv, niveau = p.niveau or 1,
                texte = L()[dcv.texte] or dcv.texte, fait = false, faisable = true })
        end
    end
    return t
end


-- ---------------------------------------------------------------------------
-- Les etapes, chapitre par chapitre
-- ---------------------------------------------------------------------------

local function TexteLocal(t)
    if type(t) ~= "table" then return t end
    return t[Langue()] or t.enUS or t.frFR
end

local function Textes(carte)
    local T = NS.SAGA_TEXTES
    return T and T.zones and T.zones[carte] or nil
end

function saga.Conseil(cle, ...)
    local T = NS.SAGA_TEXTES
    local t = T and T.conseils and TexteLocal(T.conseils[cle])
    if not t then return nil end
    local ok, txt = pcall(string.format, t, ...)
    return ok and txt or t
end

-- L'etat d'une quete pour une action : fait, faisable maintenant.
local function EtatAction(p, action, id)
    local e = NS.parcours.EtatEtape(p, id)
    if e == "ecartee" then return nil end
    -- Pas encore prise, et lancee par un objet qu'on ne sait pas trouver
    -- (ex. le Traite de l'entente) : l'etape n'est pas proposee ; elle
    -- revient d'elle-meme si l'objet arrive dans les sacs.
    if (e == "prendre" or e == "attente") and NS.disponibles and NS.disponibles.Trouvable then
        local ok, oui = pcall(NS.disponibles.Trouvable, p, id)
        if ok and not oui then return nil end
    end
    if action == "P" then return e ~= "prendre" and e ~= "attente", e == "prendre" end
    if action == "F" then return e == "rendre" or e == "faite", e == "cours" end
    return e == "faite", e == "rendre"
end

local TEXTE_ACTION = { P = "SAGA_A_TAKE", F = "SAGA_A_DO", R = "SAGA_A_TURNIN" }

-- Les chapitres de la saga, chacun avec toutes ses etapes, dans l'ordre :
-- { { rang, titre, intro, debut, fin, minutes, fait, total, etapes = {
--   { cle, genre ("quete", "jalon", "decouverte"), action, id, jalon,
--     decouverte, niveau, texte, fait, faisable } } } }
local Calculer
-- Les chapitres sont relus souvent (fenetre, suivi, guidage) : gardes une
-- seconde, et recalcules a chaque evenement (saga.Oublier).
local memo = { t = -1 }
function saga.Oublier() memo.t = -1 end
function saga.Chapitres(p, s)
    local maintenant = (GetTime and GetTime()) or 0
    if memo.t >= 0 and maintenant - memo.t < 1 and memo.p == p and memo.s == s and memo.niveau == (p and p.niveau) then
        return memo.val
    end
    local val = Calculer(p, s)
    memo.t, memo.p, memo.s, memo.niveau, memo.val = maintenant, p, s, p and p.niveau, val
    return val
end
Calculer = function(p, s)
    local liste = {}
    if not (p and s and s.mode == "depart") then return liste end
    local d = saga.Donnees(s.zone)
    if not (d and d.chapitres) then return liste end
    local textes = Textes(s.zone)
    local LL = L()
    -- Les quetes du personnage (sa race, sa classe, ses metiers) : celles
    -- que les chapitres n'ont pas sont glissees dans le chapitre de leur niveau.
    local connues = {}
    for _, ch in ipairs(d.chapitres) do
        for _, code in ipairs(ch.etapes) do connues[tonumber(code:sub(2))] = true end
    end
    -- Les quetes Camping 101 de chaque metier de l'initiation : rangees
    -- juste apres « Apprendre ce metier » (pas parmi les quetes de la zone).
    local campings = {}
    for _, ligne in ipairs(saga.LignesChoisies(s)) do
        local mt = d.metiers and d.metiers[ligne]
        local c = mt and tonumber(mt.camping)
        if c and not connues[c] then campings[ligne] = c connues[c] = true end
    end
    local pc = saga.Parcours(NS.ClePersonnage())
    local ajouts = {}
    for _, id in ipairs(pc and pc.etapes or {}) do
        if not connues[id] then table.insert(ajouts, id) connues[id] = true end
    end
    local jalons = saga.Jalons(p, s)
    local kj = 1
    local faitesD = type(s.decouvertes) == "table" and s.decouvertes or {}
    for rang, ch in ipairs(d.chapitres) do
        local tx = textes and textes.chapitres and textes.chapitres[rang]
        local c = { rang = rang, debut = ch.debut, fin = ch.fin, minutes = ch.minutes, etapes = {}, extras = {},
            titre = (tx and TexteLocal(tx.titre)) or string.format(LL.SAGA_CHAPTER_N, rang),
            intro = tx and TexteLocal(tx.intro) or nil }
        local dernier = rang == #d.chapitres
        -- Jalons et decouvertes du niveau de ce chapitre, en tete.
        while jalons[kj] and (jalons[kj].niveau <= ch.fin or dernier) do
            local j = jalons[kj]
            table.insert(c.extras, { cle = "j:" .. j.cle, genre = "jalon", jalon = j, niveau = j.niveau, texte = j.texte,
                fait = j.fait, faisable = (p.niveau or 1) >= j.niveau })
            kj = kj + 1
        end
        -- Les decouvertes ne sont plus rangees par niveau : chacune arrive
        -- quand elle sert (saga.Nouveautes), au moment present.
        for k, code in ipairs(ch.etapes) do
            local action, id = code:sub(1, 1), tonumber(code:sub(2))
            local fait, faisable = EtatAction(p, action, id)
            if fait ~= nil then
                table.insert(c.etapes, { cle = code, genre = "quete", action = action, id = id,
                    estime = ch.niveaux and ch.niveaux[k] or ch.debut,
                    niveau = tonumber(Lire("QuestDB", id, "questLevel")) or ch.debut,
                    texte = string.format(LL[TEXTE_ACTION[action]], NS.ref.NomDeQuete(id, p) or ("#" .. id)),
                    fait = fait, faisable = faisable })
            end
        end
        -- Les quetes en plus (classe, race, Camping 101) de ce niveau.
        for i = #ajouts, 1, -1 do
            local id = ajouts[i]
            local niv = tonumber(Lire("QuestDB", id, "questLevel")) or 1
            if niv <= ch.fin or dernier then
                for _, action in ipairs({ "P", "F", "R" }) do
                    local fait, faisable = EtatAction(p, action, id)
                    if fait ~= nil then
                        table.insert(c.etapes, { cle = action .. id, genre = "quete", action = action, id = id, niveau = niv,
                            estime = math.max(ch.debut, math.min(ch.fin, niv)),
                            texte = string.format(LL[TEXTE_ACTION[action]], NS.ref.NomDeQuete(id, p) or ("#" .. id)),
                            fait = fait, faisable = faisable })
                    end
                end
                table.remove(ajouts, i)
            end
        end
        -- Jalons et decouvertes glisses avant la premiere quete de leur
        -- niveau (sinon a la fin du chapitre) : tout se lit dans l'ordre.
        for _, x in ipairs(c.extras) do
            local place = #c.etapes + 1
            for k, e in ipairs(c.etapes) do
                if e.genre == "quete" and not e.camping and (e.estime or e.niveau) >= x.niveau then place = k break end
            end
            x.estime = x.niveau
            table.insert(c.etapes, place, x)
        end
        -- Chaque metier appris ici : sa quete Camping 101 suit aussitot son
        -- dernier jalon (apprendre, puis l'outil a acheter).
        for ligne, cq in pairs(campings) do
            local apres
            for k, e in ipairs(c.etapes) do
                if e.genre == "jalon" and e.jalon.ligne == ligne then apres = k end
            end
            if apres then
                local niveauJ = c.etapes[apres].niveau
                for _, action in ipairs({ "P", "F", "R" }) do
                    local fait, faisable = EtatAction(p, action, cq)
                    if fait ~= nil then
                        apres = apres + 1
                        table.insert(c.etapes, apres, { cle = action .. cq, genre = "quete", action = action, id = cq,
                            camping = ligne, niveau = tonumber(Lire("QuestDB", cq, "questLevel")) or niveauJ, estime = niveauJ,
                            texte = string.format(LL[TEXTE_ACTION[action]], NS.ref.NomDeQuete(cq, p) or ("#" .. cq)),
                            fait = fait, faisable = faisable })
                    end
                end
                campings[ligne] = nil
            end
        end
        c.extras = nil
        -- Sous le titre : ce que contient le chapitre (quetes et niveaux).
        if not c.intro then
            local vues, n = {}, 0
            for _, e in ipairs(c.etapes) do
                if e.genre == "quete" and not vues[e.id] then vues[e.id] = true n = n + 1 end
            end
            c.intro = string.format(LL.SAGA_CHAPTER_INFO, n, ch.debut, math.max(ch.debut, ch.fin))
        end
        c.fait, c.total = 0, #c.etapes
        for _, e in ipairs(c.etapes) do if e.fait then c.fait = c.fait + 1 end end
        table.insert(liste, c)
    end
    -- Dernier chapitre : le premier donjon.
    local donjon = d.donjon
    if donjon then
        local fini = faitesD["donjon"] == true
        local c = { rang = #liste + 1, debut = 13, fin = 18, etapes = {}, donjon = donjon, minutes = saga.MINUTES_DONJON or 60,
            titre = string.format(LL.SAGA_CHAPTER_DUNGEON, saga.NomDeDonjon(donjon)), intro = LL.SAGA_DUNGEON_INTRO }
        table.insert(c.etapes, { cle = "d:donjon", genre = "decouverte", niveau = 12, texte = string.format(LL.SAGA_DUNGEON_STEP_N, saga.NomDeDonjon(donjon)),
            decouverte = { cle = "donjon", action = function() if Fen() and Fen().OuvrirDonjon then Fen().OuvrirDonjon(donjon) end end },
            fait = fini, faisable = (p.niveau or 1) >= 12 })
        -- Les quetes du donjon a prendre dehors (et les suites qui y menent) :
        -- l'initiation s'assure qu'elles sont dans le journal avant d'y aller.
        local D = NS.donjons
        if D and D.Liste and D.Preparation then
            local okL, tous = pcall(D.Liste, p)
            local okZ, ref = pcall(function() return D.DeZone and D.DeZone(donjon) end)
            local zoneRef = okZ and type(ref) == "table" and ref.zone or donjon
            for _, dj in ipairs(okL and tous or {}) do
                if dj.zone == donjon or dj.zone == zoneRef then
                    local okP, prep = pcall(D.Preparation, p, dj)
                    if okP and prep then
                        local function Ajouter(id, actions)
                            for _, action in ipairs(actions) do
                                local fait, faisable = EtatAction(p, action, id)
                                if fait ~= nil then
                                    table.insert(c.etapes, { cle = action .. id, genre = "quete", action = action, id = id,
                                        niveau = tonumber(Lire("QuestDB", id, "questLevel")) or 13, estime = 13,
                                        texte = string.format(LL[TEXTE_ACTION[action]], NS.ref.NomDeQuete(id, p) or ("#" .. id)),
                                        fait = fait, faisable = faisable })
                                end
                            end
                        end
                        for _, q in ipairs(prep.suites or {}) do Ajouter(q.id, { "P", "F", "R" }) end
                        for _, q in ipairs(prep.avant or {}) do Ajouter(q.id, { "P" }) end
                    end
                    break
                end
            end
        end
        c.fait, c.total = 0, #c.etapes
        for _, e in ipairs(c.etapes) do if e.fait then c.fait = c.fait + 1 end end
        table.insert(liste, c)
    end
    return liste
end

-- Une quete qui se fait au fil de l'eau : prise, et dont chaque objectif est
-- un rang a atteindre dans un metier (Camping 101 : « Atteindre une
-- competence de 20 en minage »). Elle ne bloque pas la suite : on avance, elle
-- reste dans son niveau avec son compte, et son rendu revient en temps voulu.
local function AuFilDeLeau(p, e)
    if not (e.genre == "quete" and e.action == "F") then return false end
    local q = p and p.quetes and p.quetes[e.id]
    local objs = type(q) == "table" and q.objectifs or nil
    if type(objs) ~= "table" or #objs == 0 then return e.camping ~= nil end
    local S = NS.suivi
    if not (S and S.ObjectifDeMetier) then return e.camping ~= nil end
    for _, o in ipairs(objs) do
        local ok, rang = pcall(S.ObjectifDeMetier, o.texte)
        if not (ok and rang) then return false end
    end
    return true
end
saga.AuFilDeLeau = AuFilDeLeau

-- L'etape du moment : la premiere pas faite et faisable, dans l'ordre. Les
-- etapes de decouverte ne bloquent jamais la suite (on les fait d'un clic),
-- ni les quetes qui se font au fil de l'eau (un rang de metier a atteindre).
-- Renvoie l'etape, son chapitre, et les quetes faisables qui la suivent
-- dans le meme chapitre (pour un trajet groupe).
local Pexer
-- Tous les objectifs atteints : le niveau du premier donjon, et le chapitre
-- du donjon fait (ses quetes prises). Les quetes manquees plus tot ne
-- retiennent pas : elles restent faisables, l'initiation peut finir.
function saga.ObjectifsAtteints(p, s, chapitres)
    if not (p and s and s.mode == "depart") or s.terminee then return false end
    chapitres = chapitres or saga.Chapitres(p, s)
    local dernier = chapitres[#chapitres]
    if not (dernier and dernier.donjon) then return false end
    if (tonumber(p.niveau) or 0) < (dernier.debut or NIVEAU_DONJON) then return false end
    for _, e in ipairs(dernier.etapes) do
        if not e.fait and e.genre == "quete" then return false end
    end
    return true, dernier.debut
end
function saga.Courante(p, s, chapitres)
    chapitres = chapitres or saga.Chapitres(p, s)
    local okF, fini, niveauD = pcall(saga.ObjectifsAtteints, p, s, chapitres)
    if okF and fini then
        local LL = L()
        return { cle = "fin", genre = "fin", niveau = niveauD, texte = LL.SAGA_END_STEP,
            consigne = string.format(LL.SAGA_HOW_END, niveauD or NIVEAU_DONJON), fait = false, faisable = true }, nil, {}
    end
    local e, c, suite = saga.CouranteDansLaSaga(p, s, chapitres)
    if e then return e, c, suite end
    -- Plus rien de faisable, mais pas tout fait : le niveau manque.
    local ok, px = pcall(Pexer, p, s, chapitres)
    if ok and px then return px, nil, {} end
    return nil
end
function saga.CouranteDansLaSaga(p, s, chapitres)
    chapitres = chapitres or saga.Chapitres(p, s)
    -- Rien d'autre a faire : la premiere quete au fil de l'eau redevient
    -- l'etape du moment.
    local enAttente, chAttente
    for _, c in ipairs(chapitres) do
        for k, e in ipairs(c.etapes) do
            if not enAttente and not e.fait and e.faisable and AuFilDeLeau(p, e) then enAttente, chAttente = e, c end
            if not e.fait and e.faisable and e.genre ~= "decouverte"
                and not (e.genre == "jalon" and e.jalon.visite) and not AuFilDeLeau(p, e) then
                local suite = {}
                if e.genre == "quete" then
                    for k2 = k + 1, #c.etapes do
                        local e2 = c.etapes[k2]
                        if #suite >= 3 then break end
                        if e2.genre ~= "quete" then break end
                        if not e2.fait and e2.faisable then table.insert(suite, e2.id) end
                    end
                end
                return e, c, suite
            end
        end
    end
    if enAttente then return enAttente, chAttente, {} end
    return nil
end

-- Le niveau qui ouvre une etape (quete : son niveau requis, ou son niveau
-- moins l'ecart « plus tard » ; jalon, decouverte : son niveau).
local function NiveauQuiOuvre(e)
    if e.genre == "quete" then
        local requis = tonumber(Lire("QuestDB", e.id, "requiredLevel")) or 0
        local niveauQ = tonumber(Lire("QuestDB", e.id, "questLevel")) or 0
        local ecart = NS.disponibles and NS.disponibles.ECART_PLUS_TARD or 3
        return math.max(requis, niveauQ - ecart)
    end
    return tonumber(e.niveau) or 0
end
-- Toutes les quetes faisables de la zone de depart sont faites, mais il
-- reste des etapes que seul le niveau ouvre (et le premier donjon) : une
-- etape « Monter au niveau N », avec la zone la plus adaptee et la plus
-- proche (meme classement que Prochain niveau). Le guidage la suit en
-- quetes vers le niveau suivant.
Pexer = function(p, s, chapitres)
    local niveau = tonumber(p and p.niveau) or 0
    local cible, reste = nil, false
    for _, c in ipairs(chapitres) do
        for _, e in ipairs(c.etapes) do
            if not e.fait then
                reste = true
                if not e.faisable then
                    local n = NiveauQuiOuvre(e)
                    if n > niveau and (not cible or n < cible) then cible = n end
                end
            end
        end
        if c.donjon and c.debut and niveau < c.debut and (not cible or c.debut < cible) then cible = c.debut end
    end
    if not (reste and cible) then return nil end
    local zone
    local d = NS.disponibles
    if d and d.PlanVers then
        local ok, plan = pcall(d.PlanVers, p, cible)
        local z = ok and type(plan) == "table" and plan[1] and plan[1].zones and plan[1].zones[1]
        zone = z and z.nom or nil
    end
    local LL = L()
    return { cle = "pexer", genre = "pexer", niveau = cible, estime = cible, zone = zone,
        texte = string.format(LL.SAGA_LEVELUP_STEP, cible),
        consigne = zone and string.format(LL.SAGA_HOW_LEVELUP, cible, zone)
            or string.format(LL.SAGA_HOW_LEVELUP_ANY, cible),
        fait = false, faisable = true }
end

-- Toutes les etapes rangees par niveau estime du personnage : un paquet par
-- niveau (« Niveau 2 », « Niveau 3 »...), dans l'ordre de la saga. Le niveau
-- ne recule jamais : une etape plus basse placee apres reste dans le paquet
-- en cours. { { niveau, etapes, fait, total, chapitre (rang du premier) } }
function saga.ParNiveau(p, s, chapitres)
    chapitres = chapitres or saga.Chapitres(p, s)
    local groupes, g, haut = {}, nil, 0
    for _, c in ipairs(chapitres) do
        for _, e in ipairs(c.etapes) do
            local n = math.max(haut, tonumber(e.estime or e.niveau) or 1)
            if c.donjon then n = math.max(n, c.debut or n) end
            if not g or n > g.niveau then
                g = { niveau = n, etapes = {}, fait = 0, total = 0, chapitre = c }
                table.insert(groupes, g)
            end
            haut = n
            table.insert(g.etapes, e)
            g.total = g.total + 1
            if e.fait then g.fait = g.fait + 1 end
        end
    end
    return groupes
end

-- Ce qu'il faut faire, concretement, pour une etape (pour un debutant).
function saga.Consigne(e)
    if not e then return nil end
    local LL = L()
    if e.genre == "quete" then
        return LL[({ P = "SAGA_HOW_TAKE", F = "SAGA_HOW_DO", R = "SAGA_HOW_TURNIN" })[e.action] or "SAGA_HOW_DO"]
    end
    if e.genre == "jalon" then
        return LL[({ maitre = "SAGA_HOW_TRAINER", apprendre = "SAGA_HOW_LEARN", outil = "SAGA_HOW_BUY",
            foyer = "SAGA_HOW_HEARTH" })[e.jalon.genre] or "SAGA_HOW_TRAINER"]
    end
    if e.genre == "decouverte" then return LL.SAGA_HOW_DISCOVER end
    if e.genre == "pexer" or e.genre == "fin" then return e.consigne end
    return nil
end

function saga.Maintenant(p, s)
    local e = saga.Courante(p, s)
    if not e then return nil end
    return e.texte, e.genre == "quete" and e.id or nil, e.jalon
end

-- Ancienne liste a plat (le suivi) : toutes les etapes des chapitres.
function saga.Etapes(p, s)
    local t = {}
    for _, c in ipairs(saga.Chapitres(p, s)) do for _, e in ipairs(c.etapes) do table.insert(t, e) end end
    return t
end

function saga.Decouvertes(p, s)
    local liste = {}
    local faites = s and type(s.decouvertes) == "table" and s.decouvertes or {}
    for _, dcv in ipairs(DEBLOCAGES) do
        if Installe(dcv.addon) and dcv.niveau < 25 then
            table.insert(liste, { cle = dcv.cle, niveau = (s and s.mode == "depart") and dcv.niveau or 1,
                texte = L()[dcv.texte] or dcv.texte, action = dcv.action, fait = faites[dcv.cle] == true })
        end
    end
    return liste
end

function saga.Decouvrir(cle, cleD)
    local s = saga.De(cle)
    if not s then return end
    s.decouvertes = type(s.decouvertes) == "table" and s.decouvertes or {}
    s.decouvertes[cleD] = true
    for _, dcv in ipairs(DEBLOCAGES) do
        if dcv.cle == cleD and dcv.action then pcall(dcv.action) end
    end
    if cleD == "donjon" then
        local zone = saga.Donjon(cle)
        if zone and Fen() and Fen().OuvrirDonjon then Fen().OuvrirDonjon(zone) end
    end
    saga.Rafraichir()
end

-- Une page de QuestCore ouverte : sa decouverte est faite.
function saga.PageVue(page)
    local cle = NS.ClePersonnage and NS.ClePersonnage()
    local s = cle and saga.De(cle)
    if not s then return end
    for _, dcv in ipairs(DEBLOCAGES) do
        if dcv.addon == "QuestCore" and dcv.page == page then
            s.decouvertes = type(s.decouvertes) == "table" and s.decouvertes or {}
            s.decouvertes[dcv.cle] = true
        end
    end
end

-- ---------------------------------------------------------------------------
-- Avancement et temps
-- ---------------------------------------------------------------------------

-- faites, total, pourcentage : toutes les etapes des chapitres.
function saga.Avancement(p, cle)
    local s = saga.De(cle)
    if not s then return 0, 0, 0 end
    local f, t = 0, 0
    for _, c in ipairs(saga.Chapitres(p, s)) do f, t = f + c.fait, t + c.total end
    return f, t, t > 0 and math.floor(f * 100 / t + 0.5) or 0
end

local MARGE = 1.3
-- Le retard sur le plan (minutes) : le temps de jeu passe, face au temps
-- que l'estimation prevoyait pour les etapes deja faites. Ce qui depasse
-- vient des detours : il s'ajoute a l'estimation (l'estime d'origine reste).
function saga.Retard(p, s, cle)
    if not (s and s.chrono) then return 0 end
    local est = saga.ChronoEstime(p, s)
    local f, t = saga.Avancement(p, cle)
    if est <= 0 or t <= 0 then return 0 end
    local attendu = est * f / t
    return math.max(0, math.floor((tonumber(s.chrono) or 0) / 60 - attendu + 0.5))
end
-- Le premier donjon : au moins une heure (groupe, trajet, l'instance).
local MINUTES_DONJON = 60
saga.MINUTES_DONJON = MINUTES_DONJON
function saga.MinutesRestantes(p, cle)
    local s = saga.De(cle)
    local d = s and s.zone and saga.Donnees(s.zone)
    if not d then return nil end
    local f, t = saga.Avancement(p, cle)
    local reste = t > 0 and (1 - f / t) or 1
    local donjon = (d.donjon and not s.terminee) and MINUTES_DONJON or 0
    return math.floor(((d.minutes or 240) * reste + donjon) * MARGE + 0.5)
end

-- ---------------------------------------------------------------------------
-- Le chrono : des que l'initiation est lancee, le temps de jeu passe dessus
-- se compte (connecte, comme /played), a cote du temps estime. A la fin de
-- chaque chapitre, son temps reel est note : on compare chapitre par
-- chapitre, et sur tout ce qui est fait, le reel a l'estime.
--   s.chrono : secondes de jeu depuis le lancement ;
--   s.chronoChapitres[rang] : s.chrono a la fin du chapitre ;
--   s.chronoAuDebut[rang] : etapes deja faites quand le chrono a demarre
--     (une saga commencee avant le chrono : ces chapitres-la ne se comparent
--     pas, faute de vrai depart) ;
--   s.chronoFin : le temps final, l'initiation finie.
-- ---------------------------------------------------------------------------

local function EstimeDuChapitre(chapitres, k)
    local c = chapitres[k]
    if not (c and c.minutes) then return 0 end
    local avant = 0
    for j = k - 1, 1, -1 do
        if chapitres[j].minutes and not chapitres[j].donjon then avant = chapitres[j].minutes break end
    end
    if c.donjon then return math.floor(c.minutes * MARGE + 0.5) end
    return math.floor(math.max(0, c.minutes - avant) * MARGE + 0.5)
end

-- Demarre le chrono d'une saga (au lancement, ou a la premiere seconde
-- comptee pour une saga commencee avant).
local function DemarrerChrono(p, s)
    if s.chrono then return end
    s.chrono = 0
    s.chronoChapitres = {}
    s.chronoAuDebut = {}
    local ok, chapitres = pcall(saga.Chapitres, p, s)
    for _, c in ipairs(ok and chapitres or {}) do
        s.chronoAuDebut[c.rang] = c.fait
        if c.total > 0 and c.fait >= c.total then s.chronoChapitres[c.rang] = -1 end
    end
end
saga.DemarrerChrono = DemarrerChrono

-- Le temps estime de toute l'initiation (minutes).
function saga.ChronoEstime(p, s)
    local d = s and s.zone and saga.Donnees(s.zone)
    return d and math.floor(((d.minutes or 240) + (d.donjon and MINUTES_DONJON or 0)) * MARGE + 0.5) or 0
end

-- Chapitre par chapitre : { rang, titre, estime (min), reel (s) ou nil,
-- compare (vrai si le chapitre a ete chronometre du debut a la fin) },
-- puis le bilan : estime et reel de ce qui se compare, ecart (s, positif =
-- en avance).
function saga.ChronoBilan(p, s, chapitres)
    chapitres = chapitres or saga.Chapitres(p, s)
    local lignes, estime, reel = {}, 0, 0
    local marques = type(s.chronoChapitres) == "table" and s.chronoChapitres or {}
    local auDebut = type(s.chronoAuDebut) == "table" and s.chronoAuDebut or {}
    local depart, enCours = 0, false
    for k, c in ipairs(chapitres) do
        local fin = marques[c.rang]
        local l = { rang = c.rang, titre = c.titre, estime = EstimeDuChapitre(chapitres, k) }
        if type(fin) == "number" and fin >= 0 then
            l.reel = math.max(0, fin - depart)
            l.compare = (auDebut[c.rang] or 0) == 0 and l.estime > 0
            if l.compare then
                estime = estime + l.estime * 60
                reel = reel + l.reel
            end
            depart = fin
        elseif type(fin) == "number" then
            depart = 0
        elseif not enCours and c.fait < c.total then
            -- Le chapitre en cours : son temps jusqu'ici.
            enCours = true
            l.enCours = math.max(0, (tonumber(s.chrono) or 0) - depart)
        end
        table.insert(lignes, l)
    end
    return lignes, { estime = estime, reel = reel, ecart = estime - reel, compare = estime > 0 }
end

-- Le temps passe, compte toutes les 5 secondes pour le personnage connecte.
local dernierTop
local INACTIF_MAX = 300
local function CompterChrono()
    local maintenant = (GetTime and GetTime()) or 0
    local ecoule = dernierTop and (maintenant - dernierTop) or 0
    dernierTop = maintenant
    local cle = NS.ClePersonnage and NS.ClePersonnage()
    local p = cle and NS.base and NS.base.PersoParCle(cle)
    local s = cle and saga.De(cle)
    if not (p and s and s.mode == "depart" and not s.terminee) then return end
    DemarrerChrono(p, s)
    -- Absent (AFK) : le chrono s'arrete. En passant absent, le temps sans
    -- rien faire qui a precede (5 minutes au plus, le delai du jeu) est
    -- retire ; il repart quand le joueur revient.
    if NS.Appeler(UnitIsAFK, "player") then
        if not s.chronoAFK then
            s.chronoAFK = true
            local inactif = s.chrono - (tonumber(s.chronoActif) or s.chrono)
            s.chrono = math.max(0, s.chrono - math.min(INACTIF_MAX, math.max(0, inactif)))
            s.chronoActif = s.chrono
        end
        return
    end
    if s.chronoAFK then s.chronoAFK = nil s.chronoActif = s.chrono end
    if s.chronoActif == nil then s.chronoActif = s.chrono end
    -- Une pause de la machine ne compte pas.
    if ecoule > 0 and ecoule < 30 then s.chrono = s.chrono + ecoule end
    -- Les chapitres finis prennent leur temps.
    local ok, chapitres = pcall(saga.Chapitres, p, s)
    for _, c in ipairs(ok and chapitres or {}) do
        if c.total > 0 and c.fait >= c.total and s.chronoChapitres[c.rang] == nil then
            s.chronoChapitres[c.rang] = s.chrono
        end
    end
    -- Le suivi se remet a jour a chaque minute.
    local minute = math.floor(s.chrono / 60)
    if minute ~= s.chronoMinute then
        s.chronoMinute = minute
        if NS.suivi and NS.suivi.Rendre then pcall(NS.suivi.Rendre) end
    end
end
saga.CompterChrono = CompterChrono

-- La derniere activite du joueur (bouger, lancer un sort, combattre,
-- ramasser, parler a un PNJ, valider une ligne de discussion...) : notee
-- sur le chrono, pour retirer le temps d'inactivite quand il passe absent.
do
    local function Actif()
        local cle = NS.ClePersonnage and NS.ClePersonnage()
        local s = cle and saga.De(cle)
        if s and s.chrono and not s.chronoAFK then s.chronoActif = s.chrono end
    end
    local f = CreateFrame("Frame")
    for _, ev in ipairs({ "PLAYER_STARTED_MOVING", "PLAYER_STOPPED_MOVING", "UNIT_SPELLCAST_SUCCEEDED", "PLAYER_REGEN_DISABLED",
        "LOOT_OPENED", "QUEST_DETAIL", "QUEST_ACCEPTED", "QUEST_TURNED_IN", "GOSSIP_SHOW", "MERCHANT_SHOW", "TRAINER_SHOW",
        "PLAYER_TARGET_CHANGED", "BAG_UPDATE_DELAYED", "PLAYER_ENTERING_WORLD", "PLAYER_FLAGS_CHANGED" }) do
        pcall(f.RegisterEvent, f, ev)
    end
    f:SetScript("OnEvent", function(_, ev, unite)
        if ev == "UNIT_SPELLCAST_SUCCEEDED" and unite ~= "player" then return end
        if ev == "PLAYER_FLAGS_CHANGED" then
            -- Passer absent ou revenir : le chrono le voit tout de suite.
            if unite == "player" then pcall(CompterChrono) end
            return
        end
        if ev == "PLAYER_ENTERING_WORLD" then
            -- Une nouvelle connexion : l'absence d'avant ne compte plus.
            local cle = NS.ClePersonnage and NS.ClePersonnage()
            local s = cle and saga.De(cle)
            if s then s.chronoAFK = nil end
        end
        Actif()
    end)
    if hooksecurefunc and _G.ChatEdit_OnEnterPressed then pcall(hooksecurefunc, "ChatEdit_OnEnterPressed", Actif) end
end

-- Le chrono en texte (heures et minutes).
function saga.TexteChrono(secondes)
    return saga.TexteDuree(math.floor((tonumber(secondes) or 0) / 60))
end

function saga.TexteDuree(minutes)
    minutes = math.max(0, tonumber(minutes) or 0)
    local h, m = math.floor(minutes / 60), minutes % 60
    if h == 0 then return string.format(L().SAGA_MINUTES, m) end
    return string.format(L().SAGA_HOURS, h, m)
end

-- Le chapitre en cours (son rang), le premier pas fini.
function saga.Chapitre(p, cle)
    local s = saga.De(cle)
    if not s or s.mode ~= "depart" then return nil end
    for _, c in ipairs(saga.Chapitres(p, s)) do
        if c.fait < c.total then return c.rang, c end
    end
    return nil
end

function saga.Donjon(cle)
    local s = saga.De(cle)
    local d = s and s.zone and saga.Donnees(s.zone)
    return d and d.donjon or nil
end

function saga.Accueil(carte)
    local tx = Textes(carte)
    return tx and TexteLocal(tx.accueil) or nil
end

-- L'initiation est-elle en cours pour ce personnage (saga de depart pas finie) ?
function saga.EnCours(cle, p)
    local s = saga.De(cle)
    if not (s and s.mode == "depart") then return false end
    if s.terminee then return false end
    return true
end

-- La page Initiation a-t-elle un sens pour ce personnage : saga en cours,
-- ou personnage sous le niveau 13 sans saga dans sa zone de depart.
function saga.Visible(cle, p)
    if saga.EnCours(cle, p) then return true end
    local s = saga.De(cle)
    if s and s.reussie and not s.arretee then return true end
    if s then return false end
    return p ~= nil and (p.niveau or 99) < NIVEAU_DONJON and saga.Possible(p)
end

-- ---------------------------------------------------------------------------
-- Les verrous de la suite (Suite.lua lit _G.CoreSuiteInitiation)
-- ---------------------------------------------------------------------------

local function Moi()
    local cle = NS.ClePersonnage and NS.ClePersonnage()
    local p = cle and NS.base and NS.base.PersoParCle(cle)
    return p, cle
end

function saga.Verrouille(addon, page)
    local p, cle = Moi()
    if not (p and cle and saga.EnCours(cle, p)) then return false end
    if addon == "QuestCore" and (page == nil or page == "initiation" or page == "quetes" or page == "rendre"
        or page == "reglages") then return false end
    for _, dcv in ipairs(DEBLOCAGES) do
        if dcv.addon == addon and (dcv.page == page or (page == nil and dcv.page == nil)) then
            if saga.Ouvert(dcv, p, saga.De(cle)) then return false end
            if dcv.attente then return true, L()[dcv.attente] or dcv.attente end
            if dcv.debloque then return true, L().SAGA_LOCKED_USE end
            return true, string.format(L().SAGA_LOCKED, dcv.niveau)
        end
    end
    -- Une page ou un add-on que l'initiation ne connait pas : libre.
    return false
end

_G.CoreSuiteInitiation = {
    Actif = function()
        local p, cle = Moi()
        return cle ~= nil and saga.EnCours(cle, p)
    end,
    Verrouille = function(addon, page) return saga.Verrouille(addon, page) end,
}

local function RafraichirVerrous()
    if S() and S().RafraichirVerrous then pcall(S().RafraichirVerrous) end
end

-- ---------------------------------------------------------------------------
-- Validations, conseils et accueil
-- ---------------------------------------------------------------------------

local function Annoncer(texte, r, g, b)
    if not texte then return end
    local f = _G.UIErrorsFrame
    if f and f.AddMessage then pcall(f.AddMessage, f, texte, r or 0.31, g or 0.82, b or 0.41) end
    if NS.Dire then NS.Dire(texte) end
end

-- Ce qui etait fait au dernier passage : une etape qui vient de se faire
-- est annoncee (« Etape validee »), un chapitre fini aussi, un deblocage
-- aussi. Rien n'est annonce au premier passage (connexion).
local avant
local niveauAvant
function saga.Verifier()
    essais = {}
    local p, cle = Moi()
    local s = cle and saga.De(cle)
    if not (p and s and s.mode == "depart") then avant = nil return end
    local chapitres = saga.Chapitres(p, s)
    local maintenant, nouvelles = {}, {}
    local finis = {}
    for _, c in ipairs(chapitres) do
        for _, e in ipairs(c.etapes) do
            if e.fait then
                maintenant[e.cle] = true
                if avant and not avant[e.cle] then table.insert(nouvelles, e) end
            end
        end
        if c.total > 0 and c.fait >= c.total then
            maintenant["chap" .. c.rang] = true
            if avant and not avant["chap" .. c.rang] then table.insert(finis, c) end
        end
    end
    if avant then
        if #nouvelles == 1 then
            Annoncer(saga.Conseil("etape_validee", nouvelles[1].texte) or nouvelles[1].texte)
        elseif #nouvelles > 1 then
            Annoncer(string.format(L().SAGA_STEPS_DONE, #nouvelles))
        end
        for _, c in ipairs(finis) do Annoncer(saga.Conseil("chapitre_fini", c.titre) or c.titre, 1, 0.82, 0) end
        -- Ce qui vient de s'ouvrir (une potion dans les sacs, un metier
        -- appris, un premier haut fait...) : annonce, et la suite se met a jour.
        local ouvre, annonces = false, {}
        local addonOuvert = {}
        for _, dcv in ipairs(DEBLOCAGES) do
            if Installe(dcv.addon) and (dcv.niveau or 1) < 25 then
                local deja = type(s.ouverts) == "table" and s.ouverts[dcv.cle]
                if not deja and saga.Ouvert(dcv, p, s) then
                    ouvre = true
                    if dcv.addon and not dcv.page then addonOuvert[dcv.addon] = true end
                    table.insert(annonces, dcv)
                end
            end
        end
        -- Une annonce par nouveaute (un add-on ouvert parle pour ses pages).
        local dites = {}
        for _, dcv in ipairs(annonces) do
            local texte = L()[dcv.annonce or dcv.texte] or dcv.texte
            if not (dcv.page and dcv.addon ~= "QuestCore" and addonOuvert[dcv.addon]) and not dites[texte] then
                dites[texte] = true
                Annoncer(texte, 1, 0.82, 0)
            end
        end
        if ouvre then RafraichirVerrous() end
    else
        -- Premier passage (connexion) : ce qui est deja utile s'ouvre sans bruit.
        for _, dcv in ipairs(DEBLOCAGES) do
            if Installe(dcv.addon) then saga.Ouvert(dcv, p, s) end
        end
    end
    -- Toute la saga faite : l'initiation se termine, tout est debloque.
    if #chapitres > 0 and not saga.Courante(p, s, chapitres) then
        local tout = true
        for _, c in ipairs(chapitres) do if c.fait < c.total then tout = false end end
        if tout and not s.terminee then
            pcall(CompterChrono)
            s.terminee = true
            s.reussie = true
            if s.chrono then
                s.chronoFin = s.chrono
                Annoncer(string.format(L().SAGA_CHRONO_DONE, saga.TexteChrono(s.chrono),
                    saga.TexteDuree(saga.ChronoEstime(p, s))), 0.31, 0.82, 0.41)
            end
            Annoncer(L().SAGA_FINISHED, 1, 0.82, 0)
            RafraichirVerrous()
        end
    end
    avant, niveauAvant = maintenant, p.niveau
end

-- Un conseil quand une etape importante attend (metier, outil, maitre,
-- pierre de foyer) : rappele de temps en temps tant qu'elle n'est pas faite.
local dernierConseil = 0
local CONSEIL_TOUTES = 240
local function Conseiller()
    local p, cle = Moi()
    local s = cle and saga.De(cle)
    if not (p and s and saga.EnCours(cle, p)) then return end
    local e = saga.Courante(p, s)
    if not (e and e.genre == "jalon") then return end
    local maintenant = (GetTime and GetTime()) or 0
    if maintenant - dernierConseil < CONSEIL_TOUTES then return end
    dernierConseil = maintenant
    local j = e.jalon
    local texte
    if j.genre == "apprendre" then texte = saga.Conseil("metier_pas_appris", saga.NomDeMetier(j.ligne))
    elseif j.genre == "outil" then texte = saga.Conseil("outil_manquant", (j.texte or ""):gsub("^[^:]*:%s*", ""))
    elseif j.genre == "maitre" then texte = saga.Conseil("maitre_classe")
    elseif j.genre == "foyer" then texte = saga.Conseil("foyer") end
    Annoncer(texte or j.texte, 1, 0.5, 0.25)
end
-- ---------------------------------------------------------------------------
-- Les rappels : de petits oublis de debutant, reperes au bon moment, dits
-- dans une fenetre du jeu avec une case « Ne plus afficher ce message »
-- (pour tout le compte). Chacun revient au plus toutes les dix minutes tant
-- que la situation dure. Lecture seule, aucune action protegee.
-- ---------------------------------------------------------------------------
local RAPPEL_APRES = 600     -- secondes de jeu sans progres avant un rappel
local RAPPEL_ENCORE = 1800   -- le meme rappel : au plus une fois par demi-heure
local RAPPEL_ESPACE = 900    -- deux rappels : au moins 15 minutes d'ecart

local function Rang(ligne)
    for _, m in ipairs(Metiers()) do if m.ligne == ligne then return m.rang or 0 end end
    return nil
end
-- La detection active (pistage du jeu) : sa texture, en minuscules.
local function Detection()
    local f = NS.Lecture("GetTrackingTexture")
    local ok, t = pcall(function() return f and f() end)
    return ok and type(t) == "string" and string.lower(t) or (ok and t) or nil
end
local function CasesLibres()
    local C = _G.C_Container
    local libres = (C and C.GetContainerNumFreeSlots) or _G.GetContainerNumFreeSlots
    if not libres then return nil end
    local n = 0
    for sac = 0, 4 do
        local ok, l = pcall(libres, sac)
        n = n + ((ok and tonumber(l)) or 0)
    end
    return n
end
local function UsureBasse()
    local f = NS.Lecture("GetInventoryItemDurability")
    if not f then return false end
    for slot = 1, 18 do
        local ok, cur, max = pcall(f, slot)
        if ok and tonumber(cur) and tonumber(max) and max > 0 and cur / max <= 0.2 then return true end
    end
    return false
end

-- Un metier de recolte appris qui ne monte pas : la detection oubliee ?
-- (minage 186 : Decouverte de gisements, herboristerie 182 : Decouverte
-- d'herbes ; le depecage 393 n'a pas de detection, juste un geste a savoir).
local RECOLTES = {
    { cle = "detection_minage", ligne = 186, texte = "SAGA_REMIND_MINING", trace = "earthquake", traceId = 136025 },
    { cle = "detection_herbes", ligne = 182, texte = "SAGA_REMIND_HERBS", trace = "flower", traceId = 133939 },
    { cle = "depecage", ligne = 393, texte = "SAGA_REMIND_SKINNING" },
}
local RAPPELS = {}
for _, r in ipairs(RECOLTES) do
    table.insert(RAPPELS, { cle = r.cle, texte = r.texte, test = function(p, s, suivi)
        local rang = Rang(r.ligne)
        if not rang then suivi[r.cle] = nil return false end
        local t = suivi[r.cle]
        -- Un point gagne : le compte repart.
        if not t or rang > (t.rang or 0) then suivi[r.cle] = { rang = rang, depuis = s.chrono or 0 } return false end
        if (s.chrono or 0) - t.depuis < RAPPEL_APRES then return false end
        -- La bonne detection deja active : rien a rappeler.
        local d = r.trace and Detection()
        if r.trace and ((type(d) == "string" and d:find(r.trace, 1, true)) or d == r.traceId) then return false end
        return true
    end })
end
-- (Les sacs pleins valent pour tous les personnages : RappelSacs, plus bas.)
-- Un point de talent qui attend.
table.insert(RAPPELS, { cle = "talent", texte = "SAGA_REMIND_TALENT", test = function(_, s, suivi)
    local n = tonumber(Appel("UnitCharacterPoints", "player")) or 0
    if n <= 0 then suivi.talent = nil return false end
    suivi.talent = suivi.talent or { depuis = s.chrono or 0 }
    return (s.chrono or 0) - suivi.talent.depuis >= 120
end })
-- Hors de l'itineraire : l'etape du moment attend depuis bien plus que sa
-- part du temps estime (au moins 15 minutes de jeu). On le dit gentiment :
-- revenir au plan pour tenir le temps prevu.
table.insert(RAPPELS, { cle = "itineraire", texte = "SAGA_REMIND_ROUTE",
    texteFn = function(p, s)
        local e = saga.Courante(p, s)
        return string.format(L().SAGA_REMIND_ROUTE, e and e.texte or "")
    end,
    test = function(p, s, suivi)
        local e = saga.Courante(p, s)
        if not e or e.genre == "pexer" or e.genre == "fin" then suivi.etape = nil return false end
        local t = suivi.etape
        if not t or t.cle ~= e.cle then suivi.etape = { cle = e.cle, depuis = s.chrono or 0 } return false end
        -- Une seule fois par etape : on ne repete pas.
        if t.dit then return false end
        local _, total = saga.Avancement(p, NS.ClePersonnage())
        local part = total > 0 and (saga.ChronoEstime(p, s) * 60 / total) or 300
        if (s.chrono or 0) - t.depuis >= math.max(900, 3 * part) then t.dit = true return true end
        return false
    end })
-- Equipement presque casse : reparer.
table.insert(RAPPELS, { cle = "usure", texte = "SAGA_REMIND_REPAIR", test = function() return UsureBasse() end })
saga.RAPPELS = RAPPELS

local function RappelsCoupes()
    local db = Base()
    db.sagaRappelsOff = type(db.sagaRappelsOff) == "table" and db.sagaRappelsOff or {}
    return db.sagaRappelsOff
end

-- La fenetre du rappel : la question de QuestCore (jamais la fenetre
-- systeme du jeu), un bouton OK et la case « Ne plus afficher ce message ».
local function MontrerRappel(r, p, s)
    local texte = L()[r.texte] or r.texte
    if r.texteFn then
        local ok, t = pcall(r.texteFn, p, s)
        if ok and type(t) == "string" and t ~= "" then texte = t end
    end
    if not (NS.suivi and NS.suivi.Informer) then return Annoncer(texte, 1, 0.5, 0.25) end
    NS.suivi.Informer(texte, L().SAGA_REMIND_NEVER, function(coche)
        if coche then RappelsCoupes()[r.cle] = true end
    end)
end

local function Rappeler()
    local p, cle = Moi()
    local s = cle and saga.De(cle)
    if not (p and s and saga.EnCours(cle, p)) then return end
    local inCombat = NS.Lecture("InCombatLockdown")
    if inCombat and inCombat() then return end
    s.rappels = type(s.rappels) == "table" and s.rappels or {}
    local suivi = s.rappels
    suivi.vus = type(suivi.vus) == "table" and suivi.vus or {}
    -- Jamais pendant qu'on ecrit dans la discussion, et jamais deux rappels
    -- a moins de 15 minutes de jeu l'un de l'autre.
    local saisie = NS.Lecture("ChatEdit_GetActiveWindow")
    if saisie and saisie() then return end
    if suivi.dernier and (s.chrono or 0) - suivi.dernier < RAPPEL_ESPACE then return end
    local coupes = RappelsCoupes()
    for _, r in ipairs(RAPPELS) do
        local ok, oui = pcall(r.test, p, s, suivi)
        if ok and oui and not coupes[r.cle] then
            local vu = suivi.vus[r.cle]
            if not vu or (s.chrono or 0) - vu >= RAPPEL_ENCORE then
                suivi.vus[r.cle] = s.chrono or 0
                suivi.dernier = s.chrono or 0
                MontrerRappel(r, p, s)
                return
            end
        end
    end
end
saga.Rappeler = Rappeler

-- Pour tous les personnages, initiation ou non : les sacs presque pleins
-- (deux places ou moins), pour vendre avant que le prochain butin soit
-- perdu. Au plus toutes les dix minutes de jeu, jamais en combat, avec la
-- meme case « Ne plus afficher ce message ».
local SACS_PRESQUE = 2
local dernierSacs
-- Une quete de classe prise (la premiere, ou une suite oubliee) : dire
-- qu'elle fait partie des quetes de la classe, ou en suivre toute la suite,
-- et proposer de la suivre (onglet Suites de quetes, Classe), pour ne rien
-- manquer et ne pas revenir plus tard en zone de bas niveau. Une fois par
-- suite, rien si la classe est deja suivie ; case « Ne plus afficher ».
local function SuiteDeClasse(id)
    local api = _G.ClassCoreAPI
    if not (id and api and api.QuetesDeClasse) then return nil end
    local ok, chaines = pcall(api.QuetesDeClasse)
    if not ok or type(chaines) ~= "table" then return nil end
    for _, c in ipairs(chaines) do
        for _, q in ipairs(type(c.ids) == "table" and c.ids or {}) do
            if tonumber(q) == id then return c end
        end
    end
    return nil
end
local function QueteDeClasse(id)
    id = tonumber(id)
    local c = SuiteDeClasse(id)
    if not c then return end
    local p, cle = Moi()
    local s = cle and saga.De(cle)
    if s and not s.terminee then NoterSigne(s, "queteClasse") end
    local CM = NS.classeMetiers
    if (CM and CM.Suivi and CM.Suivi("classe")) or RappelsCoupes().quete_classe then return end
    local db = Base()
    db.sagaSuitesVues = type(db.sagaSuitesVues) == "table" and db.sagaSuitesVues or {}
    local marque = tostring(cle) .. ":" .. tostring(c.cle or id)
    if db.sagaSuitesVues[marque] then return end
    db.sagaSuitesVues[marque] = true
    local nom = NS.ref.NomDeQuete(id, p) or c.titre or ("#" .. id)
    local LL = L()
    local texte = string.format(LL.SAGA_CLASS_QUEST, nom, LL.TRACK_SIDE_CHAINS, LL.PERM_CLASS, LL.TRACK_SIDE_CHAINS, LL.PERM_CLASS)
    if not (NS.suivi and NS.suivi.Demander) then return Annoncer(texte, 1, 0.82, 0) end
    NS.suivi.Demander(texte, function()
        -- Suivre la classe, sans changer d'onglet : le suivi reste ou il est
        -- (l'initiation, les quetes...), la suite attend dans Suites de quetes.
        if CM and CM.Suivre then pcall(CM.Suivre, "classe", true) end
    end, { libOui = L().SAGA_CLASS_FOLLOW, libNon = L().SAGA_CLASS_LATER, large = true,
        case = L().SAGA_REMIND_NEVER, surCase = function(coche) if coche then RappelsCoupes().quete_classe = true end end })
end
saga.QueteDeClasse = QueteDeClasse

local function RappelSacs()
    if RappelsCoupes().sacs_pleins then return end
    local inCombat = NS.Lecture("InCombatLockdown")
    if inCombat and inCombat() then return end
    local n = CasesLibres()
    if n == nil or n > SACS_PRESQUE then return end
    local maintenant = (GetTime and GetTime()) or 0
    if dernierSacs and maintenant - dernierSacs < RAPPEL_ENCORE then return end
    dernierSacs = maintenant
    local texte = n == 0 and L().SAGA_REMIND_BAGS or string.format(L().SAGA_REMIND_BAGS_ALMOST, n)
    MontrerRappel({ cle = "sacs_pleins", texte = texte })
end
saga.RappelSacs = RappelSacs

saga.ConseilDuMoment = function(p, s)
    local e = saga.Courante(p, s)
    if not (e and e.genre == "jalon") then return nil end
    local j = e.jalon
    if j.genre == "apprendre" then return saga.Conseil("metier_pas_appris", saga.NomDeMetier(j.ligne)) end
    if j.genre == "maitre" then return saga.Conseil("maitre_classe") end
    if j.genre == "foyer" then return saga.Conseil("foyer") end
    return nil
end

-- Un nouveau personnage (niveau 1 a 3) avec la suite : la page Initiation
-- de QuestCore, une seule fois.
local function Accueillir()
    local p, cle = Moi()
    if not (p and cle) then return end
    local db = Base()
    if db.sagaVues[cle] or saga.De(cle) then return end
    if (p.niveau or 99) > 3 or not saga.Possible(p) then return end
    db.sagaVues[cle] = true
    if NS.fenetre and NS.fenetre.OuvrirPage then pcall(NS.fenetre.OuvrirPage, "initiation") end
    if NS.Dire then NS.Dire(L().SAGA_WELCOME_CHAT) end
end

do
    local f = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_LOGIN", "TRAINER_SHOW", "SKILL_LINES_CHANGED", "PLAYER_LEVEL_UP", "QUEST_TURNED_IN",
        "QUEST_ACCEPTED", "QUEST_LOG_UPDATE", "BAG_UPDATE_DELAYED",
        -- Ce qui ouvre la suite au bon moment (sorts, groupe, zones, JcJ...).
        "LEARNED_SPELL_IN_TAB", "SPELLS_CHANGED", "CHARACTER_POINTS_CHANGED", "GROUP_ROSTER_UPDATE", "UNIT_AURA",
        "PLAYER_TARGET_CHANGED", "ZONE_CHANGED_NEW_AREA", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_FLAGS_CHANGED",
        "UPDATE_BATTLEFIELD_STATUS", "PLAYER_PVP_KILLS_CHANGED", "UNIT_PET", "NEW_RECIPE_LEARNED", "BOSS_KILL",
        "ENCOUNTER_END", "UPDATE_FACTION" }) do
        pcall(f.RegisterEvent, f, e)
    end
    local prevu = false
    local function Plus(tard)
        if prevu then return end
        prevu = true
        local apres = NS.Lecture("C_Timer.After")
        local function Faire()
            prevu = false
            essais = {}
            saga.Oublier()
            pcall(saga.Verifier)
            saga.Rafraichir()
        end
        if apres then apres(tard or 1, Faire) else Faire() end
    end
    f:SetScript("OnEvent", function(_, e, a1, a2)
        if e == "QUEST_ACCEPTED" then
            -- Classic : (index du journal, id) ; ailleurs : (id).
            local id = tonumber(a2) or tonumber(a1)
            local apresQ = NS.Lecture("C_Timer.After")
            if apresQ then apresQ(1, function() pcall(QueteDeClasse, id) end) else pcall(QueteDeClasse, id) end
        end
        if e == "UNIT_AURA" and a1 ~= "player" then return end
        if e == "UNIT_PET" and a1 ~= "player" then return end
        if e == "PLAYER_LOGIN" then
            local apres = NS.Lecture("C_Timer.After")
            if apres then
                apres(12, function() pcall(Accueillir) pcall(saga.Verifier) RafraichirVerrous() end)
                local ticker = NS.Lecture("C_Timer.NewTicker")
                if ticker then
                    ticker(30, function() pcall(Conseiller) end)
                    ticker(20, function() pcall(Rappeler) end)
                    ticker(15, function() pcall(RappelSacs) end)
                    ticker(5, function() pcall(CompterChrono) end)
                end
            end
            return
        end
        local p, cle = Moi()
        local s = cle and saga.De(cle)
        if not s then return end
        if e == "TRAINER_SHOW" then
            -- Un maitre de classe (pas un maitre de metier) : le niveau ou
            -- l'on y est passe compte pour ses jalons.
            local metier = NS.Appeler(NS.Lecture("IsTradeskillTrainer"))
            if not metier then
                s.niveauMaitre = math.max(tonumber(s.niveauMaitre) or 0, p and p.niveau or 0)
                NoterSigne(s, "maitre")
            end
        end
        if not s.terminee then
            if e == "UNIT_AURA" and not Signe(s, "nuisible") then
                -- Un effet nuisible sur soi (poison, malediction, maladie...).
                local nom
                local C = _G.C_UnitAuras
                if C and C.GetAuraDataByIndex then
                    local ok, d = pcall(C.GetAuraDataByIndex, "player", 1, "HARMFUL")
                    nom = ok and d and d.name or nil
                elseif _G.UnitDebuff then
                    local ok, n = pcall(_G.UnitDebuff, "player", 1)
                    nom = ok and n or nil
                end
                if nom then NoterSigne(s, "nuisible") else return end
            elseif e == "UNIT_AURA" then
                return
            end
            if e == "PLAYER_TARGET_CHANGED" and not Signe(s, "cible") then
                -- Une cible a risque : elite, ou deux niveaux de plus.
                local ok, risque = pcall(function()
                    if not (_G.UnitExists("target") and _G.UnitCanAttack("player", "target")) then return false end
                    local cl = _G.UnitClassification("target")
                    if cl == "elite" or cl == "rareelite" or cl == "worldboss" then return true end
                    local n = tonumber(_G.UnitLevel("target")) or 0
                    return n < 0 or n - (tonumber(_G.UnitLevel("player")) or 1) >= 2
                end)
                if ok and risque then NoterSigne(s, "cible") else return end
            elseif e == "PLAYER_TARGET_CHANGED" then
                return
            end
            if e == "ZONE_CHANGED_NEW_AREA" or e == "PLAYER_LOGIN" then
                local C = _G.C_Map
                local ok, carte = pcall(function() return C and C.GetBestMapForUnit and C.GetBestMapForUnit("player") end)
                if ok and carte then
                    local z = type(Signe(s, "zones")) == "table" and Signe(s, "zones") or {}
                    z[carte] = true
                    NoterSigne(s, "zones", z)
                end
                local okI, _, genre = pcall(function() return _G.IsInInstance() end)
                if okI and genre == "pvp" then NoterSigne(s, "champ") end
            end
            if e == "UPDATE_BATTLEFIELD_STATUS" then
                local okI, _, genre = pcall(function() return _G.IsInInstance() end)
                if okI and genre == "pvp" then NoterSigne(s, "champ") end
            end
        end
        Plus(e == "QUEST_LOG_UPDATE" and 2 or 1)
    end)
end
