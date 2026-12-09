local _, NS = ...

-- Les bivouacs : les membres de la guilde ranges par tranche de niveau,
-- calees sur les donjons. Chacun est dans le bivouac de son niveau ; il peut
-- en suivre d'autres en invite. Tout vient de la liste de guilde du jeu : les
-- membres sans l'add-on y sont aussi (niveau, classe, zone, connexion).
-- Rien n'est envoye ici, tout est lu.

NS.bivouacs = {}
local B = NS.bivouacs
local T = NS.T

B.LISTE = {
    { min = 1,  max = 12, fr = "Bivouac des Novices",    en = "Novices' Camp",    rangFr = "Novice",    rangEn = "Novice",
      icone = "Interface\\Icons\\INV_Misc_Note_01" },
    { min = 13, max = 21, fr = "Bivouac des Éclaireurs", en = "Scouts' Camp",     rangFr = "Éclaireur", rangEn = "Scout",
      icone = "Interface\\Icons\\Ability_Hunter_EagleEye" },
    { min = 22, max = 29, fr = "Bivouac des Pisteurs",   en = "Trackers' Camp",   rangFr = "Pisteur",   rangEn = "Tracker",
      icone = "Interface\\Icons\\Ability_Tracking" },
    { min = 30, max = 37, fr = "Bivouac des Aventuriers", en = "Adventurers' Camp", rangFr = "Aventurier", rangEn = "Adventurer",
      icone = "Interface\\Icons\\INV_Misc_Map_01" },
    { min = 38, max = 45, fr = "Bivouac des Vétérans",   en = "Veterans' Camp",   rangFr = "Vétéran",   rangEn = "Veteran",
      icone = "Interface\\Icons\\INV_Shield_06" },
    { min = 46, max = 54, fr = "Bivouac des Champions",  en = "Champions' Camp",  rangFr = "Champion",  rangEn = "Champion",
      icone = "Interface\\Icons\\INV_Sword_39" },
    { min = 55, max = 59, fr = "Bivouac des Légendes",   en = "Legends' Camp",    rangFr = "Légende",   rangEn = "Legend",
      icone = "Interface\\Icons\\INV_Misc_Head_Dragon_01" },
    -- Au niveau 60 : la Maison mere, ou se retrouvent tous les niveaux 60.
    { min = 60, max = 60, fr = "La Maison mère",         en = "The Mother House", rangFr = "Héros",     rangEn = "Hero",
      icone = "Interface\\Icons\\INV_BannerPVP_02", maison = true },
}
-- Ecart de niveau des compagnons (plus ou moins 3).
B.ECART = 3

function B.Nom(i) local b = B.LISTE[i] return b and T(b.fr, b.en) or "?" end
function B.Rang(i) local b = B.LISTE[i] return b and T(b.rangFr, b.rangEn) or "?" end
function B.Tranche(i)
    local b = B.LISTE[i]
    if not b then return "" end
    if b.min == b.max then return tostring(b.min) end
    return b.min .. "-" .. b.max
end
function B.De(niveau)
    niveau = tonumber(niveau) or 1
    for i, b in ipairs(B.LISTE) do
        if niveau >= b.min and niveau <= b.max then return i end
    end
    return #B.LISTE
end

-- Reglages : ceux du compte (grades choisis par les officiers) et ceux du
-- personnage (bivouacs suivis en invite).
function B.Compte()
    GuildCoreDB = type(GuildCoreDB) == "table" and GuildCoreDB or {}
    GuildCoreDB.compte = type(GuildCoreDB.compte) == "table" and GuildCoreDB.compte or {}
    local c = GuildCoreDB.compte
    c.grades = type(c.grades) == "table" and c.grades or {}
    c.avecAddon = type(c.avecAddon) == "table" and c.avecAddon or {}
    -- Ceux qui ont Forever SagaCore (n'importe quel add-on de la suite) :
    -- la suite annonce sa version a la guilde a chaque connexion.
    c.avecSuite = type(c.avecSuite) == "table" and c.avecSuite or {}
    return c
end
function B.Perso()
    GuildCoreDB = type(GuildCoreDB) == "table" and GuildCoreDB or {}
    GuildCoreDB.persos = type(GuildCoreDB.persos) == "table" and GuildCoreDB.persos or {}
    local cle = NS.ClePersonnage() or "?"
    local p = GuildCoreDB.persos[cle]
    if type(p) ~= "table" then p = {} GuildCoreDB.persos[cle] = p end
    p.suivis = type(p.suivis) == "table" and p.suivis or {}
    return p
end

-- Le nom court (sans royaume) et le nom complet d'un membre.
local function NomCourt(nom) return (type(nom) == "string" and nom:match("^([^%-]+)")) or nom end
B.NomCourt = NomCourt

-- ---------------------------------------------------------------------------
-- La liste de guilde
-- ---------------------------------------------------------------------------
local membres, quand = {}, -10

function B.EnGuilde()
    local f = NS.Lecture("IsInGuild")
    return f and NS.Appeler(f) and true or false
end
function B.NomDeGuilde()
    local f = NS.Lecture("GetGuildInfo")
    return f and NS.Appeler(f, "player") or nil
end

-- Demande au jeu de relire la liste (au plus toutes les 15 s).
local demande = -100
function B.Actualiser()
    local t = (GetTime and GetTime()) or 0
    if t - demande < 15 then return end
    demande = t
    local f = NS.Lecture("C_GuildInfo.GuildRoster", "GuildRoster")
    if f then NS.Appeler(f) end
end

local function DernierPassage(i)
    local f = NS.Lecture("GetGuildRosterLastOnline")
    if not f then return nil end
    local a, m, j, h = NS.Appeler(f, i)
    if not (a or m or j or h) then return nil end
    return ((tonumber(a) or 0) * 365 + (tonumber(m) or 0) * 30 + (tonumber(j) or 0)) * 24 + (tonumber(h) or 0)
end

function B.Membres()
    local t = (GetTime and GetTime()) or 0
    if t - quand < 1 then return membres end
    quand, membres = t, {}
    if not B.EnGuilde() then return membres end
    local nb = NS.Lecture("GetNumGuildMembers")
    local info = NS.Lecture("GetGuildRosterInfo")
    if not (nb and info) then return membres end
    local total = tonumber((NS.Appeler(nb))) or 0
    local avec = B.Compte().avecAddon
    local avecSuite = B.Compte().avecSuite
    local moi = NS.Appeler(UnitName, "player")
    local E0 = NS.espaces
    local races = (E0 and E0.Races and E0.Races()) or {}
    local maRace = E0 and E0.MaRace and E0.MaRace()
    local langues = (E0 and E0.ToutesLangues and E0.ToutesLangues()) or {}
    local mesLangues = E0 and E0.MesLangues and E0.MesLangues()
    for i = 1, total do
        local nom, grade, rangIndex, niveau, _, zone, _, _, enLigne, _, classe = NS.Appeler(info, i)
        if type(nom) == "string" and nom ~= "" then
            local court = NomCourt(nom)
            table.insert(membres, {
                nom = nom, court = court, grade = grade or "", rang = tonumber(rangIndex) or 0,
                niveau = tonumber(niveau) or 1, zone = zone or "", enLigne = enLigne and true or false,
                classe = classe, bivouac = B.De(niveau), heures = (not enLigne) and DernierPassage(i) or 0,
                addon = avec[court] ~= nil or court == moi, moi = court == moi,
                suite = (avecSuite[court] or avec[court] or (court == moi and {})) and true or false,
                versionSuite = avecSuite[court] and avecSuite[court].version or nil,
                race = (court == moi) and maRace or races[court],
                langues = (court == moi) and mesLangues or langues[court],
            })
        end
    end
    return membres
end
function B.Oublier() quand = -10 end
function B.CompterSuite()
    local n, total = 0, 0
    for _, m in ipairs(B.Membres()) do
        total = total + 1
        if m.suite then n = n + 1 end
    end
    return n, total
end

-- Mon niveau et mon bivouac.
function B.MonNiveau() return tonumber(NS.Appeler(UnitLevel, "player")) or 1 end
function B.MonBivouac() return B.De(B.MonNiveau()) end

-- Les membres d'un bivouac : en ligne d'abord, puis les plus proches de mon
-- niveau, puis par nom.
function B.DuBivouac(i)
    local r, mon = {}, B.MonNiveau()
    for _, m in ipairs(B.Membres()) do if m.bivouac == i then table.insert(r, m) end end
    table.sort(r, function(a, b)
        if a.enLigne ~= b.enLigne then return a.enLigne end
        local da, db = math.abs(a.niveau - mon), math.abs(b.niveau - mon)
        if da ~= db then return da < db end
        return a.court < b.court
    end)
    return r
end

-- Les compagnons : les membres en ligne a plus ou moins 3 niveaux, sauf moi.
function B.Compagnons()
    local r, mon = {}, B.MonNiveau()
    for _, m in ipairs(B.Membres()) do
        if m.enLigne and not m.moi and math.abs(m.niveau - mon) <= B.ECART then table.insert(r, m) end
    end
    table.sort(r, function(a, b)
        local da, db = math.abs(a.niveau - mon), math.abs(b.niveau - mon)
        if da ~= db then return da < db end
        return a.court < b.court
    end)
    return r
end

function B.Compter(i)
    local n, enLigne = 0, 0
    for _, m in ipairs(B.Membres()) do
        if m.bivouac == i then
            n = n + 1
            if m.enLigne then enLigne = enLigne + 1 end
        end
    end
    return n, enLigne
end

-- ---------------------------------------------------------------------------
-- Les grades : chaque bivouac peut avoir son grade de guilde (choisi par un
-- officier dans les parametres). Le jeu interdit a un add-on de promouvoir :
-- GuildCore montre seulement qui est a promouvoir.
-- ---------------------------------------------------------------------------
function B.Grades()
    local nb = NS.Lecture("GuildControlGetNumRanks")
    local nom = NS.Lecture("GuildControlGetRankName")
    local r = {}
    if not (nb and nom) then return r end
    for i = 1, tonumber((NS.Appeler(nb))) or 0 do
        local n = NS.Appeler(nom, i)
        if type(n) == "string" and n ~= "" then table.insert(r, { index = i - 1, nom = n }) end
    end
    return r
end
function B.GradeDuBivouac(i)
    local g = B.Compte().grades[B.NomDeGuilde() or "?"]
    return type(g) == "table" and tonumber(g[i]) or nil
end
-- Les reglages (grade de chaque bivouac, referents des ordres) : au seul
-- maitre de guilde ; il les envoie a toute la guilde.
function B.EstMaitre()
    local f = NS.Lecture("IsGuildLeader")
    return f and NS.Appeler(f) and true or false
end
function B.PoserGrade(i, index)
    if not B.EstMaitre() then return end
    local c = B.Compte()
    local cle = B.NomDeGuilde() or "?"
    c.grades[cle] = type(c.grades[cle]) == "table" and c.grades[cle] or {}
    c.grades[cle][i] = tonumber(index)
    c.gradesModifies = c.gradesModifies or {}
    c.gradesModifies[cle] = time and time() or 0
    if NS.espaces and NS.espaces.EnvoyerGrades then pcall(NS.espaces.EnvoyerGrades) end
end
function B.PeutPromouvoir()
    local f = NS.Lecture("CanGuildPromote")
    return f and NS.Appeler(f) and true or false
end
-- Les membres dont le grade est celui d'un bivouac plus bas que le leur.
function B.APromouvoir()
    local r, gradesBivouac = {}, {}
    local avecGrade = false
    for i = 1, #B.LISTE do
        local g = B.GradeDuBivouac(i)
        if g then gradesBivouac[g] = true avecGrade = true end
    end
    if not avecGrade then return r end
    for _, m in ipairs(B.Membres()) do
        local cible = B.GradeDuBivouac(m.bivouac)
        if cible and gradesBivouac[m.rang] and cible < m.rang then
            table.insert(r, { membre = m, cible = cible })
        end
    end
    return r
end

-- ---------------------------------------------------------------------------
-- Qui a l'add-on : un petit bonjour sur le canal cache de la guilde a la
-- connexion ; chacun repond une fois. Rien d'autre ne passe pour l'instant.
-- ---------------------------------------------------------------------------
local PREFIXE = "GuildCore"
local dernierBonjour = -1000
local function Envoyer(texte, canal, cible)
    local C = _G.C_ChatInfo
    if not (C and C.SendAddonMessage) then return end
    pcall(C.SendAddonMessage, PREFIXE, texte, canal, cible)
end
function B.Bonjour()
    if not B.EnGuilde() then return end
    local t = (GetTime and GetTime()) or 0
    if t - dernierBonjour < 120 then return end
    dernierBonjour = t
    Envoyer("H1;" .. NS.VERSION, "GUILD")
end

local f = CreateFrame("Frame")
local C = _G.C_ChatInfo
if C and C.RegisterAddonMessagePrefix then pcall(C.RegisterAddonMessagePrefix, PREFIXE) end
f:RegisterEvent("CHAT_MSG_ADDON")
f:RegisterEvent("GUILD_ROSTER_UPDATE")
f:RegisterEvent("PLAYER_GUILD_UPDATE")
f:SetScript("OnEvent", function(_, ev, prefixe, texte, canal, auteur)
    if ev == "CHAT_MSG_ADDON" then
        if _G.issecretvalue and (_G.issecretvalue(prefixe) or _G.issecretvalue(texte) or _G.issecretvalue(auteur)) then return end
        -- La version de Forever SagaCore d'un membre (guilde ou reponse privee).
        if prefixe == "SagaCoreVer" and type(texte) == "string" and (canal == "GUILD" or canal == "WHISPER") then
            local court = NomCourt(auteur)
            if court and court ~= NS.Appeler(UnitName, "player") then
                B.Compte().avecSuite[court] = { version = texte:sub(1, 20), quand = NS.Appeler(time) or 0 }
                B.Oublier()
                if NS.fenetre and NS.fenetre.Rendre then pcall(NS.fenetre.Rendre) end
            end
            return
        end
        if prefixe ~= PREFIXE or type(texte) ~= "string" then return end
        local court = NomCourt(auteur)
        if not court or court == NS.Appeler(UnitName, "player") then return end
        local version = texte:match("^H1;([%w%.]+)") or texte:match("^R1;([%w%.]+)")
        if not version then return end
        B.Compte().avecAddon[court] = { version = version, quand = NS.Appeler(time) or 0 }
        B.Oublier()
        -- Un bonjour recu : on repond une fois, en prive.
        if texte:find("^H1;") and canal == "GUILD" then Envoyer("R1;" .. NS.VERSION, "WHISPER", auteur) end
        if NS.fenetre and NS.fenetre.Rendre then pcall(NS.fenetre.Rendre) end
    else
        B.Oublier()
        if NS.fenetre and NS.fenetre.Rendre then pcall(NS.fenetre.Rendre) end
    end
end)

-- ===========================================================================
-- L'agenda de la guilde (dans ce fichier : il se charge sans relancer le jeu).
-- ===========================================================================
do

-- L'agenda de la guilde : des evenements (un titre, un jour, une heure) que
-- chacun peut poser. Ils passent aux membres connectes qui ont GuildCore par
-- le canal cache des add-ons de la guilde ; a la connexion, on demande ceux
-- a venir. Le plus recent gagne ; une suppression se transmet aussi.

NS.agenda = {}
local A = NS.agenda

local PREFIXE = "GuildCore"
local GARDER = 60 * 86400 -- une suppression se retient 60 jours

local function Maintenant() return NS.Appeler(time) or 0 end

function A.DebutDuJour(t)
    local d = date("*t", t)
    return time({ year = d.year, month = d.month, day = d.day, hour = 0 })
end

-- Les evenements de la guilde du personnage connecte.
function A.Base()
    GuildCoreDB = type(GuildCoreDB) == "table" and GuildCoreDB or {}
    GuildCoreDB.agenda = type(GuildCoreDB.agenda) == "table" and GuildCoreDB.agenda or {}
    local g = NS.bivouacs and NS.bivouacs.NomDeGuilde() or nil
    if not g then return nil end
    local t = GuildCoreDB.agenda[g]
    if type(t) ~= "table" then t = {} GuildCoreDB.agenda[g] = t end
    return t
end

-- Les evenements (non supprimes) entre deux instants, par date.
function A.Entre(debut, fin)
    local r = {}
    for _, e in pairs(A.Base() or {}) do
        if type(e) == "table" and not e.supprime and (e.date or 0) >= debut and (e.date or 0) < fin then table.insert(r, e) end
    end
    table.sort(r, function(a, b)
        if a.date ~= b.date then return a.date < b.date end
        return (a.titre or "") < (b.titre or "")
    end)
    return r
end

local function Moi() return NS.Appeler(UnitName, "player") or "?" end
local function Propre(texte)
    texte = tostring(texte or ""):gsub("[;|\r\n]", " "):gsub("^%s+", ""):gsub("%s+$", "")
    if #texte > 60 then texte = texte:sub(1, 60) end
    return texte
end
A.Propre = Propre

-- ---------------------------------------------------------------------------
-- Envoi : une file, un message par seconde au plus (la limite du jeu).
-- ---------------------------------------------------------------------------
local file = {}
local ticker
local function Vider()
    local m = table.remove(file, 1)
    if m then
        local C = _G.C_ChatInfo
        if C and C.SendAddonMessage then pcall(C.SendAddonMessage, PREFIXE, m[1], m[2], m[3]) end
    end
    if #file == 0 and ticker then ticker:Cancel() ticker = nil end
end
local function Envoyer(texte, canal, cible)
    if not (NS.bivouacs and NS.bivouacs.EnGuilde()) then return end
    table.insert(file, { texte, canal or "GUILD", cible })
    if not ticker and C_Timer and C_Timer.NewTicker then ticker = C_Timer.NewTicker(1, Vider) end
end

-- E2 : avec l'espace (bivouac ou ordre) d'une sortie ; E1 reste compris.
local function Message(e)
    return table.concat({ "E2", e.id, tostring(e.date or 0), tostring(e.modifie or 0), e.supprime and "1" or "0",
        Propre(e.auteur), Propre(e.espace or ""):sub(1, 12), Propre(e.titre) }, ";")
end
A.Envoyer = Envoyer

-- ---------------------------------------------------------------------------
-- Poser, supprimer, fusionner.
-- ---------------------------------------------------------------------------
function A.Ajouter(quand, titre, espace)
    local base = A.Base()
    titre = Propre(titre)
    if not base or titre == "" then return nil end
    local id = string.format("%s%d%03d", Propre(Moi()):sub(1, 6), Maintenant(), math.random(0, 999))
    local e = { id = id, date = quand, titre = titre, auteur = Moi(), modifie = Maintenant(),
        espace = (espace and espace ~= "") and espace or nil }
    base[id] = e
    Envoyer(Message(e))
    return e
end

function A.Supprimer(id)
    local base = A.Base()
    local e = base and base[id]
    if not e or e.auteur ~= Moi() then return end
    e.supprime, e.modifie = true, Maintenant()
    Envoyer(Message(e))
end

local function Fusionner(e)
    local base = A.Base()
    if not base then return false end
    local actuel = base[e.id]
    if actuel and (actuel.modifie or 0) >= (e.modifie or 0) then return false end
    -- Un evenement reste a son auteur : personne d'autre ne le change.
    if actuel and actuel.auteur ~= e.auteur then return false end
    base[e.id] = e
    return true
end

-- Le menage : les suppressions trop anciennes s'oublient.
local function Elaguer()
    local base = A.Base()
    if not base then return end
    local limite = Maintenant() - GARDER
    for id, e in pairs(base) do
        if type(e) ~= "table" or (e.supprime and (e.modifie or 0) < limite) then base[id] = nil end
    end
end

-- A la connexion : demander les evenements a venir aux membres connectes.
function A.Demander()
    Elaguer()
    Envoyer("Q1", "GUILD")
end

-- Repondre a une demande : nos evenements a venir (et nos suppressions
-- recentes), en prive, un par seconde.
local function Repondre(cible)
    local base = A.Base()
    if not base then return end
    local depuis = A.DebutDuJour(Maintenant())
    local n = 0
    for _, e in pairs(base) do
        if type(e) == "table" and (e.date or 0) >= depuis and n < 40 then
            Envoyer(Message(e), "WHISPER", cible)
            n = n + 1
        end
    end
end

local f = CreateFrame("Frame")
f:RegisterEvent("CHAT_MSG_ADDON")
f:SetScript("OnEvent", function(_, _, prefixe, texte, canal, auteur)
    if prefixe ~= PREFIXE or type(texte) ~= "string" then return end
    local court = NS.bivouacs and NS.bivouacs.NomCourt(auteur) or auteur
    if court == Moi() then return end
    if texte == "Q1" and canal == "GUILD" then Repondre(auteur) return end
    local id, d, m, sup, aut, esp, titre = texte:match("^E2;([^;]+);(%d+);(%d+);([01]);([^;]*);([^;]*);(.*)$")
    if not id then
        id, d, m, sup, aut, titre = texte:match("^E1;([^;]+);(%d+);(%d+);([01]);([^;]*);(.*)$")
        esp = ""
    end
    if not id then return end
    local e = { id = id, date = tonumber(d), modifie = tonumber(m), supprime = sup == "1" or nil,
        auteur = aut ~= "" and aut or court, titre = Propre(titre), espace = (esp and esp ~= "") and esp or nil }
    if Fusionner(e) and NS.fenetre and NS.fenetre.Rendre then pcall(NS.fenetre.Rendre) end
end)

end

-- ===========================================================================
-- Les espaces : un bivouac ("b" et son numero) ou un ordre ("o" et sa
-- classe). Chaque membre qui a GuildCore partage sa fiche (niveau, metiers,
-- hauts faits) ; chaque espace a sa discussion ; chaque ordre a ses trois
-- referents (un triumvirat, designe par les officiers).
-- ===========================================================================
do
local E = {}
NS.espaces = E
local B = NS.bivouacs
local A = NS.agenda
local function Maintenant() return NS.Appeler(time) or 0 end
local function Moi() return NS.Appeler(UnitName, "player") or "?" end
local function Propre(t) return A.Propre(t) end
local function Envoyer(texte, canal, cible) A.Envoyer(texte, canal, cible) end

local function DB()
    GuildCoreDB = type(GuildCoreDB) == "table" and GuildCoreDB or {}
    local g = B.NomDeGuilde() or "?"
    GuildCoreDB.espaces = type(GuildCoreDB.espaces) == "table" and GuildCoreDB.espaces or {}
    local t = GuildCoreDB.espaces[g]
    if type(t) ~= "table" then t = {} GuildCoreDB.espaces[g] = t end
    t.profils = type(t.profils) == "table" and t.profils or {}
    t.discussions = type(t.discussions) == "table" and t.discussions or {}
    t.referents = type(t.referents) == "table" and t.referents or {}
    t.races = type(t.races) == "table" and t.races or {}
    t.langues = type(t.langues) == "table" and t.langues or {}
    t.lus = type(t.lus) == "table" and t.lus or {}
    return t
end

-- ---------------------------------------------------------------------------
-- La fiche : niveau, metiers (nom et rang), nombre de hauts faits.
-- ---------------------------------------------------------------------------
local METIERS_CONNUS = {
    ["alchimie"] = 1, ["forge"] = 1, ["enchantement"] = 1, ["ingénierie"] = 1, ["herboristerie"] = 1, ["minage"] = 1,
    ["dépeçage"] = 1, ["travail du cuir"] = 1, ["couture"] = 1, ["cuisine"] = 1, ["secourisme"] = 1, ["pêche"] = 1,
    ["alchemy"] = 1, ["blacksmithing"] = 1, ["enchanting"] = 1, ["engineering"] = 1, ["herbalism"] = 1, ["mining"] = 1,
    ["skinning"] = 1, ["leatherworking"] = 1, ["tailoring"] = 1, ["cooking"] = 1, ["first aid"] = 1, ["fishing"] = 1,
}
local function MesMetiers()
    local r = {}
    local nb, info = NS.Lecture("GetNumSkillLines"), NS.Lecture("GetSkillLineInfo")
    if not (nb and info) then return r end
    local entete = ""
    for i = 1, tonumber((NS.Appeler(nb))) or 0 do
        local nom, estEntete, _, rang = NS.Appeler(info, i)
        if estEntete then entete = tostring(nom or "")
        elseif type(nom) == "string" then
            local bas = nom:lower()
            local metier = METIERS_CONNUS[bas] or entete == (_G.TRADE_SKILLS or "") or entete == (_G.SECONDARY_SKILLS or "")
            if metier and tonumber(rang) then table.insert(r, { nom = nom, rang = tonumber(rang) }) end
        end
    end
    return r
end
local function MaGloire()
    local api = _G.GloryCoreAPI
    if api and api.NombreDeFaits then
        local ok, n = pcall(api.NombreDeFaits)
        if ok and tonumber(n) then return tonumber(n) end
    end
    return nil
end
function E.MaFiche()
    return { niveau = NS.Appeler(UnitLevel, "player") or 1, metiers = MesMetiers(), gloire = MaGloire(), quand = Maintenant() }
end
-- La race (nom anglais du jeu : Human, NightElf, Scourge...) : la sienne,
-- ou celle qu'un membre qui a GuildCore a envoyee (P2). Inconnue sinon.
function E.MaRace()
    local _, r = NS.Appeler(UnitRace, "player")
    return r
end
function E.Races() return DB().races end
function E.Race(court)
    if court == Moi() then return E.MaRace() end
    return DB().races[court]
end
-- Les langues parlees (ambassades). La sienne : celle du jeu, plus celles
-- que le joueur ajoute dans les Parametres (le choix vaut pour tout le
-- compte). Celles des autres : envoyees avec la race (P2). Jamais de
-- nationalite : seulement des langues.
E.LANGUES = {
    { cle = "fr", locales = { frFR = true } },
    { cle = "en", locales = { enUS = true, enGB = true } },
    { cle = "de", locales = { deDE = true } },
    { cle = "es", locales = { esES = true, esMX = true } },
    { cle = "it", locales = { itIT = true } },
    { cle = "ru", locales = { ruRU = true } },
    { cle = "zh", locales = { zhCN = true, zhTW = true } },
}
local LANGUE_CONNUE = {}
for _, l in ipairs(E.LANGUES) do LANGUE_CONNUE[l.cle] = true end
function E.LangueDuJeu()
    local loc = NS.Appeler(GetLocale) or "enUS"
    for _, l in ipairs(E.LANGUES) do if l.locales[loc] then return l.cle end end
    return "en"
end
local function Compte()
    GuildCoreDB = type(GuildCoreDB) == "table" and GuildCoreDB or {}
    GuildCoreDB.mesLangues = type(GuildCoreDB.mesLangues) == "table" and GuildCoreDB.mesLangues or {}
    return GuildCoreDB.mesLangues
end
-- Ses langues, dans l'ordre des ambassades ; celle du jeu toujours dedans.
function E.MesLangues()
    local choix = Compte()
    local jeu = E.LangueDuJeu()
    local r = {}
    for _, l in ipairs(E.LANGUES) do
        if l.cle == jeu or choix[l.cle] then table.insert(r, l.cle) end
    end
    return r
end
function E.ParleLangue(cle) return E.LangueDuJeu() == cle or Compte()[cle] == true end
function E.PoserLangue(cle, oui)
    if not LANGUE_CONNUE[cle] or cle == E.LangueDuJeu() then return end
    Compte()[cle] = oui and true or nil
    if E.EnvoyerFiche then pcall(E.EnvoyerFiche, nil, true) end
end
function E.ToutesLangues() return DB().langues end

-- Les messages non lus d'un espace (depuis la derniere visite).
function E.NonLus(cle)
    local lu = tonumber(DB().lus[cle]) or 0
    local n = 0
    for _, m in ipairs(E.Messages(cle)) do if (m.quand or 0) > lu and m.auteur ~= Moi() then n = n + 1 end end
    return n
end
function E.MarquerLu(cle) DB().lus[cle] = Maintenant() end
function E.Fiche(court)
    if court == Moi() then return E.MaFiche() end
    return DB().profils[court]
end

local dernierProfil = -1000
function E.EnvoyerFiche(cible, force)
    if not B.EnGuilde() then return end
    local t = (GetTime and GetTime()) or 0
    if not cible and not force and t - dernierProfil < 120 then return end
    if not cible then dernierProfil = t end
    local f = E.MaFiche()
    local m = {}
    for _, x in ipairs(f.metiers) do table.insert(m, Propre(x.nom):gsub("[:,]", " ") .. ":" .. x.rang) end
    local texte = "P1;" .. tostring(f.niveau) .. ";" .. tostring(f.gloire or "") .. ";" .. table.concat(m, ",")
    Envoyer(texte:sub(1, 250), cible and "WHISPER" or "GUILD", cible)
    local race = E.MaRace()
    -- La race, puis les langues parlees : « P2;Dwarf;fr,en ». Les anciennes
    -- versions ne lisent que la race.
    Envoyer("P2;" .. tostring(race or "") .. ";" .. table.concat(E.MesLangues(), ","), cible and "WHISPER" or "GUILD", cible)
end

-- ---------------------------------------------------------------------------
-- La discussion d'un espace : sur le canal cache de la guilde, chacun ne
-- garde que celle des espaces ; les 60 derniers messages par espace.
-- ---------------------------------------------------------------------------
local GARDER_MSG = 60
local function Noter(cle, auteur, texte, quand)
    local d = DB().discussions
    d[cle] = type(d[cle]) == "table" and d[cle] or {}
    table.insert(d[cle], { auteur = auteur, texte = texte, quand = quand or Maintenant() })
    while #d[cle] > GARDER_MSG do table.remove(d[cle], 1) end
end
function E.Messages(cle) return DB().discussions[cle] or {} end
-- Un message d'un groupe dans la fenetre de discussion du jeu, comme ceux
-- du canal de guilde : [Guilde - nom du groupe] [auteur] : message.
function E.Afficher(cle, auteur, msg)
    local nomEspace = cle:sub(1, 1) == "b" and B.Nom(tonumber(cle:sub(2)))
        or (NS.fenetre and NS.fenetre.NomEspace and NS.fenetre.NomEspace(cle)) or cle
    local cadre = _G.DEFAULT_CHAT_FRAME
    if not cadre then return end
    local guilde = (_G.GUILD ~= nil and tostring(_G.GUILD)) or "Guilde"
    local qui = string.format("|Hplayer:%s|h[%s]|h", tostring(auteur), tostring(auteur))
    local info = _G.ChatTypeInfo and _G.ChatTypeInfo.GUILD
    cadre:AddMessage(string.format("[%s - %s] %s : %s", guilde, tostring(nomEspace), qui, msg),
        info and info.r or 0.25, info and info.g or 1, info and info.b or 0.25)
end
function E.Dire(cle, texte)
    texte = Propre(texte)
    if texte == "" or not cle then return end
    texte = texte:sub(1, 200)
    Noter(cle, Moi(), texte)
    Envoyer("C1;" .. cle .. ";" .. texte, "GUILD")
    pcall(E.Afficher, cle, Moi(), texte)
end

-- ---------------------------------------------------------------------------
-- Les referents d'un ordre : trois au plus, designes par un officier.
-- ---------------------------------------------------------------------------
E.REFERENTS = 3
function E.Referents(classe)
    local r = DB().referents[classe]
    return type(r) == "table" and type(r.noms) == "table" and r.noms or {}
end
local function EnvoyerReferents(classe, canal, cible)
    local r = DB().referents[classe]
    if type(r) ~= "table" then return end
    Envoyer("T1;" .. classe .. ";" .. tostring(r.modifie or 0) .. ";" .. tostring(r.par or "") .. ";" .. table.concat(r.noms or {}, ","), canal or "GUILD", cible)
end
function E.BasculerReferent(classe, court)
    if not B.EstMaitre() then return false end
    local db = DB().referents
    local r = type(db[classe]) == "table" and db[classe] or { noms = {} }
    local noms, trouve = {}, false
    for _, n in ipairs(r.noms or {}) do if n == court then trouve = true else table.insert(noms, n) end end
    if not trouve then
        if #noms >= E.REFERENTS then return false end
        table.insert(noms, court)
    end
    db[classe] = { noms = noms, modifie = Maintenant(), par = Moi() }
    EnvoyerReferents(classe)
    return true
end
-- Un officier pose le referent numero k d'un ordre (nom vide : l'enleve).
function E.PoserReferent(classe, k, court)
    if not B.EstMaitre() then return false end
    local db = DB().referents
    local r = type(db[classe]) == "table" and db[classe] or { noms = {} }
    local noms = {}
    for i = 1, E.REFERENTS do noms[i] = (r.noms or {})[i] or "" end
    if court and court ~= "" then
        for i = 1, E.REFERENTS do if noms[i] == court then noms[i] = "" end end
    end
    noms[k] = court or ""
    local liste = {}
    for i = 1, E.REFERENTS do if noms[i] ~= "" then table.insert(liste, noms[i]) end end
    db[classe] = { noms = liste, modifie = Maintenant(), par = Moi() }
    EnvoyerReferents(classe)
    return true
end
-- Le grade d'un membre (0 = chef de guilde) : un officier, a nos yeux, est
-- dans les deux premiers grades.
local function EstOfficier(court)
    for _, m in ipairs(B.Membres()) do if m.court == court then return (m.rang or 9) == 0 end end
    return false
end
-- Les grades des bivouacs, envoyes par le maitre de guilde (G1).
function E.EnvoyerGrades(canal, cible)
    if not B.EstMaitre() then return end
    local c = B.Compte()
    local cle = B.NomDeGuilde() or "?"
    local g = type(c.grades[cle]) == "table" and c.grades[cle] or {}
    local t = {}
    for i = 1, #B.LISTE do t[i] = g[i] and tostring(g[i]) or "" end
    local mod = (c.gradesModifies and c.gradesModifies[cle]) or 0
    Envoyer("G1;" .. tostring(mod) .. ";" .. table.concat(t, ","), canal or "GUILD", cible)
end

-- ---------------------------------------------------------------------------
-- Reception.
-- ---------------------------------------------------------------------------
local f = CreateFrame("Frame")
f:RegisterEvent("CHAT_MSG_ADDON")
f:RegisterEvent("SKILL_LINES_CHANGED")
f:RegisterEvent("PLAYER_LEVEL_UP")
f:SetScript("OnEvent", function(_, ev, prefixe, texte, canal, auteur)
    if ev ~= "CHAT_MSG_ADDON" then
        if C_Timer and C_Timer.After then C_Timer.After(5, function() pcall(E.EnvoyerFiche) end) end
        return
    end
    if prefixe ~= "GuildCore" or type(texte) ~= "string" then return end
    if _G.issecretvalue and (_G.issecretvalue(texte) or _G.issecretvalue(auteur)) then return end
    local court = B.NomCourt(auteur)
    if not court or court == Moi() then return end
    local maj = false
    if texte:find("^H1;") and canal == "GUILD" then
        -- Un membre se connecte : il recoit notre fiche et les referents.
        E.EnvoyerFiche(auteur)
        for classe in pairs(DB().referents) do EnvoyerReferents(classe, "WHISPER", auteur) end
        if B.EstMaitre() then E.EnvoyerGrades("WHISPER", auteur) end
    elseif texte:find("^P1;") then
        local niv, gloire, metiers = texte:match("^P1;(%d*);(%d*);(.*)$")
        local liste = {}
        for nom, rang in tostring(metiers or ""):gmatch("([^:,]+):(%d+)") do table.insert(liste, { nom = nom, rang = tonumber(rang) }) end
        DB().profils[court] = { niveau = tonumber(niv), gloire = tonumber(gloire), metiers = liste, quand = Maintenant() }
        maj = true
    elseif texte:find("^P2;") then
        local race = texte:match("^P2;([%a]+)")
        if race then DB().races[court] = race maj = true end
        local liste = texte:match("^P2;[%a]*;([%a,]*)")
        if liste then
            local l = {}
            for cle in liste:gmatch("%a+") do if LANGUE_CONNUE[cle] then table.insert(l, cle) end end
            if #l > 0 then DB().langues[court] = l maj = true end
        end
    elseif texte:find("^C1;") then
        local cle, msg = texte:match("^C1;([^;]+);(.*)$")
        if cle and msg then
            msg = Propre(msg):sub(1, 200)
            Noter(cle, court, msg)
            maj = true
            -- Un message de son bivouac, de son ordre ou d'un bivouac suivi :
            -- aussi dans la fenetre de discussion du jeu.
            local _, maClasse = NS.Appeler(UnitClass, "player")
            local suivi = cle:sub(1, 1) == "b" and B.Perso().suivis[tonumber(cle:sub(2)) or 0]
            local ambassade = cle:sub(1, 1) == "a" and E.ParleLangue(cle:sub(2))
            if cle == "b" .. B.MonBivouac() or cle == "o" .. tostring(maClasse) or suivi or ambassade then
                pcall(E.Afficher, cle, court, msg)
            end
        end
    elseif texte:find("^G1;") then
        -- Les grades des bivouacs : seul le maitre de guilde les fixe.
        local mod, liste = texte:match("^G1;(%d+);(.*)$")
        if mod and EstOfficier(court) then
            local c = B.Compte()
            local cle = B.NomDeGuilde() or "?"
            local g = {}
            local i = 0
            for v in (tostring(liste) .. ","):gmatch("([^,]*),") do
                i = i + 1
                if i <= #B.LISTE then g[i] = tonumber(v) end
            end
            c.grades[cle] = g
            c.gradesModifies = c.gradesModifies or {}
            c.gradesModifies[cle] = tonumber(mod)
            maj = true
        end
    elseif texte:find("^T1;") then
        local classe, mod, par, noms = texte:match("^T1;(%u+);(%d+);([^;]*);(.*)$")
        local r = classe and DB().referents[classe]
        if classe and (not r or (r.modifie or 0) < tonumber(mod)) then
            -- Seul un officier designe : sinon, rien ne change.
            if par == "" then par = court end
            if EstOfficier(par) then
                local liste = {}
                for n in tostring(noms or ""):gmatch("[^,]+") do if #liste < E.REFERENTS then table.insert(liste, n) end end
                DB().referents[classe] = { noms = liste, modifie = tonumber(mod), par = par }
                maj = true
            end
        end
    end
    if maj and NS.fenetre and NS.fenetre.Rendre then pcall(NS.fenetre.Rendre) end
end)
end
