local _, NS = ...

-- GloryCore : demarrage, evenements, commandes.
--   /glorycore (ou /ach)         la fenetre
--   /ach releve                  refait tous les releves du personnage

local T = NS.T
local releve = NS.releve
local Proteger = NS.Proteger

if NS.suite and NS.suite.Annoncer then NS.suite.Annoncer("GloryCore") end

local cadre = CreateFrame("Frame")
cadre:RegisterEvent("PLAYER_LOGIN")

-- Un releve differe d'un instant, jamais deux fois de suite pour rien.
local prevus = {}
local function Bientot(cle, delai, fn)
    if prevus[cle] then return end
    prevus[cle] = true
    local apres = NS.Lecture("C_Timer.After")
    local function Faire() prevus[cle] = nil Proteger(cle, fn) end
    if apres then apres(delai, Faire) else Faire() end
end

-- Rares et boss tues, sans le journal de combat (interdit aux add-ons sur
-- ce client). Deux sources autorisees :
--   - un monstre vu mort (cible, survol, focus, plaques de nom) dont le
--     butin est pour moi ou mon groupe (le jeu ne le grise pas : pas
--     « tap denied ») : on l'a tue ;
--   - un corps fouille : la source du butin (GetLootSourceInfo) l'atteste.
-- En instance, le jeu peut cacher l'identite des monstres : on ne compte
-- alors rien (aucune invention).
local idDe, nIds = {}, 0
local function IdDe(guid)
    local id = idDe[guid]
    if id == nil then
        id = tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)")) or false
        nIds = nIds + 1
        if nIds > 3000 then idDe, nIds = {}, 0 end
        idDe[guid] = id
    end
    return id
end

local function RareTue(id)
    local f = NS.base.Fiche(NS.ClePersonnage())
    if not f then return end
    local rares = NS.base.Table(f, "rares")
    if rares[id] then return end
    rares[id] = NS.Appeler(time) or true
    NS.Changer("rares", "donjons")
    if NS.VerifierHautsFaits then NS.VerifierHautsFaits() end
end

local comptes = {}
local function MortConstatee(guid)
    guid = NS.Sur(guid)
    if type(guid) ~= "string" or comptes[guid] then return end
    local id = IdDe(guid)
    if not id then return end
    comptes[guid] = true
    if NS.base.EstRare(id) then RareTue(id) end
    local zone = releve.instance
    if not zone then return end
    for _, b in ipairs(NS.base.BossDeZone(zone) or {}) do
        if b.id == id then
            local f = NS.base.Fiche(NS.ClePersonnage())
            local boss = NS.base.Table(f, "boss")
            boss[zone] = type(boss[zone]) == "table" and boss[zone] or {}
            if not boss[zone]["pnj:" .. id] then
                boss[zone]["pnj:" .. id] = true
                NS.Changer("donjons")
            end
            return
        end
    end
end

-- Un monstre visible : mort, et dont le butin n'est pas refuse au joueur.
local function VoirUnite(unite)
    if type(unite) ~= "string" then return end
    if not NS.Sur(NS.Appeler(UnitExists, unite)) then return end
    if NS.Sur(NS.Appeler(UnitIsPlayer, unite)) ~= false then return end
    if NS.Sur(NS.Appeler(UnitIsDead, unite)) ~= true then return end
    if NS.Sur(NS.Appeler(UnitIsTapDenied, unite)) ~= false then return end
    MortConstatee(NS.Appeler(UnitGUID, unite))
end

local function CorpsFouille()
    local n = tonumber(NS.Sur(NS.Appeler(GetNumLootItems))) or 0
    local lire = _G.GetLootSourceInfo
    if not lire then return end
    for emplacement = 1, n do
        local r = { pcall(lire, emplacement) }
        if r[1] then
            for k = 2, #r, 2 do MortConstatee(r[k]) end
        end
    end
end

local SUIVI_UNITES = { target = true, mouseover = true, focus = true }
local veilleMorts = CreateFrame("Frame")
-- Branchee a la connexion, une fois la base prete.
local function BrancherMorts()
    for _, ev in ipairs({ "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT", "PLAYER_FOCUS_CHANGED",
        "NAME_PLATE_UNIT_ADDED", "UNIT_HEALTH", "UNIT_FLAGS", "LOOT_OPENED", "PLAYER_REGEN_ENABLED" }) do
        local ok, souci = pcall(veilleMorts.RegisterEvent, veilleMorts, ev)
        if not ok then NS.base.NoterIncident("rares, evenement " .. ev, souci) end
    end
end
veilleMorts:SetScript("OnEvent", function(_, ev, unite)
    if ev == "LOOT_OPENED" then Proteger("rares, butin", CorpsFouille) return end
    if ev == "PLAYER_TARGET_CHANGED" then unite = "target"
    elseif ev == "UPDATE_MOUSEOVER_UNIT" then unite = "mouseover"
    elseif ev == "PLAYER_FOCUS_CHANGED" then unite = "focus"
    elseif ev == "PLAYER_REGEN_ENABLED" then
        -- Fin du combat : les plaques encore affichees (corps a terre).
        for k = 1, 40 do Proteger("rares, plaques", VoirUnite, "nameplate" .. k) end
        Proteger("rares, cible", VoirUnite, "target")
        return
    end
    if NS.Sur(unite) == nil then return end
    if not (SUIVI_UNITES[unite] or (type(unite) == "string" and unite:find("^nameplate"))) then return end
    Proteger("rares, unite", VoirUnite, unite)
end)

-- Un haut fait obtenu : le bandeau du milieu de l'ecran (celui de
-- QuestCore), qui clignote, reste fixe puis part en fondu ; le son du
-- passage de niveau ; et le personnage danse (reglage, active par defaut),
-- jamais en combat, et seulement une fois arrete (il attend qu'on s'arrete,
-- quinze secondes au plus).
local danseEnAttente = false
local function DanserQuandArrete()
    if danseEnAttente then return end
    danseEnAttente = true
    local essais = 0
    local function Essayer()
        essais = essais + 1
        local vitesse = NS.Jeu("GetUnitSpeed", "player")
        local combat = InCombatLockdown and InCombatLockdown()
        if not combat and (tonumber(NS.Sur(vitesse)) or 0) == 0 then
            danseEnAttente = false
            pcall(_G.DoEmote, "DANCE")
            return
        end
        if essais >= 30 or combat then danseEnAttente = false return end
        local apres = NS.Lecture("C_Timer.After")
        if apres then apres(0.5, Essayer) else danseEnAttente = false end
    end
    Essayer()
end

local function Annoncer(x)
    local reglages = NS.base.Reglages()
    if reglages.annoncerHautsFaits == false then return end
    local api = _G.QuestCoreAPI
    local titre = T("Haut fait : ", "Feat : ") .. tostring(x.nom or "?")
    local detail = string.format(T("+%d points", "+%d points"), x.pts or 0)
    local montre = api and api.Bandeau and api.Bandeau(titre, detail, true, nil,
        { clignote = true, icone = x.icone or "Interface\\Icons\\INV_Misc_Ribbon_01" })
    if not montre then NS.Dire(titre .. "  " .. detail) end
    local son = _G.SOUNDKIT and _G.SOUNDKIT.LEVELUPSOUND or 888
    pcall(PlaySound, son)
    if reglages.danserHautFait ~= false and _G.DoEmote then DanserQuandArrete() end
end

-- Apres un changement : les hauts faits du personnage connecte, un peu plus
-- tard, et ceux obtenus a l'instant sont annonces (trois au plus a la fois).
-- Le resume des points pour l'app et la page web (lu par CalendarCore) :
-- obtenus et possibles, en tout et par categorie, pour le compte et pour
-- chaque personnage. Seulement des nombres.
local function ResumeDe(portee)
    local pts, possible, faits, possibles = NS.calcul.Points(portee)
    local cats = {}
    for _, x in pairs(faits or {}) do
        local c = x.cat and cats[x.cat] or nil
        if x.cat and not c then c = { pts = 0, possible = 0, nombre = 0 } cats[x.cat] = c end
        if c then c.pts = c.pts + (x.pts or 0) c.nombre = c.nombre + 1 end
    end
    for k, v in pairs(possibles or {}) do
        local cat = type(k) == "string" and k:match("^([^|]+)")
        if cat then
            cats[cat] = cats[cat] or { pts = 0, possible = 0, nombre = 0 }
            cats[cat].possible = cats[cat].possible + (tonumber(v) or 0)
        end
    end
    return { pts = pts or 0, possible = possible or 0, cats = cats }
end
local function EcrireResume()
    local d = NS.base.DB()
    local r = type(d.resume) == "table" and d.resume or {}
    r.persos = type(r.persos) == "table" and r.persos or {}
    local okC, compte = pcall(ResumeDe, "deux")
    if okC then r.compte = compte end
    -- Tous les personnages une fois par session, ensuite le connecte seul.
    local liste = {}
    if not NS.resumeFait then
        for _, p in ipairs(NS.persos.Liste()) do table.insert(liste, p.cle) end
        NS.resumeFait = true
    else
        table.insert(liste, NS.ClePersonnage())
    end
    for _, cle in ipairs(liste) do
        local ok, res = pcall(ResumeDe, "perso:" .. cle)
        if ok then r.persos[cle] = res end
    end
    r.maj = NS.Appeler(time)
    d.resume = r
end
NS.EcrireResume = EcrireResume

local function VerifierHautsFaits()
    local cle = NS.ClePersonnage()
    if not cle then return end
    NS.calcul.Points("perso:" .. cle)
    local liste = NS.calcul.nouveaux
    NS.calcul.nouveaux = {}
    for k = 1, math.min(3, #liste) do Annoncer(liste[k]) end
    Proteger("resume", EcrireResume)
end
NS.VerifierHautsFaits = function() Bientot("hautsFaits", 3, VerifierHautsFaits) end

local EVENEMENTS = {
    "PLAYER_ENTERING_WORLD", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA",
    "QUEST_TURNED_IN", "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "BANKFRAME_OPENED", "PLAYERBANKSLOTS_CHANGED",
    "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "SKILL_LINES_CHANGED", "NEW_RECIPE_LEARNED",
    "UPDATE_FACTION", "PLAYER_LEVEL_UP", "ENCOUNTER_END", "BOSS_KILL",
    "PLAYER_PVP_RANK_CHANGED", "PLAYER_PVP_KILLS_CHANGED", "UPDATE_BATTLEFIELD_STATUS", "UPDATE_BATTLEFIELD_SCORE",
    "PLAYER_XP_UPDATE",
}

cadre:SetScript("OnEvent", function(_, ev, a1, a2, a3, a4, a5)
    if ev == "PLAYER_LOGIN" then
        NS.base.Init()
        for _, e in ipairs(EVENEMENTS) do pcall(cadre.RegisterEvent, cadre, e) end
        Proteger("fenetre", NS.fenetre.Construire)
        Proteger("rares", BrancherMorts)
        Proteger("rythme", releve.Rythme)
        -- Les releves un peu apres la connexion (le jeu doit etre pret), les
        -- grandes listes ensuite, par petits morceaux.
        Bientot("tout", 4, releve.Tout)
        Bientot("preparer", 15, NS.base.Preparer)
        -- Un premier releve des hauts faits, une fois les listes pretes.
        Bientot("hautsFaitsInit", 40, VerifierHautsFaits)
        return
    end
    -- Ce qui peut faire un haut fait (pas les sacs : trop frequent).
    local HF = { QUEST_TURNED_IN = true, ZONE_CHANGED_NEW_AREA = true, ZONE_CHANGED = true, ENCOUNTER_END = true, BOSS_KILL = true,
        SKILL_LINES_CHANGED = true, NEW_RECIPE_LEARNED = true, UPDATE_FACTION = true, PLAYER_LEVEL_UP = true,
        PLAYER_PVP_RANK_CHANGED = true, UPDATE_BATTLEFIELD_STATUS = true }
    if HF[ev] then NS.VerifierHautsFaits() end
    if ev == "PLAYER_ENTERING_WORLD" or ev == "ZONE_CHANGED_NEW_AREA" or ev == "ENCOUNTER_END" or ev == "BOSS_KILL" then
        -- Le journal des donjons note ses victoires a sa facon : relu apres lui.
        Bientot("journalDonjons", 5, releve.JournalDesDonjons)
    end
    if ev == "PLAYER_ENTERING_WORLD" or ev:find("^ZONE_CHANGED") then
        Bientot("zone", 1, releve.ZoneActuelle)
    elseif ev == "QUEST_TURNED_IN" then
        Proteger("quete rendue", releve.QueteRendue, a1)
    elseif ev == "BAG_UPDATE_DELAYED" then
        Bientot("sacs", 1, releve.Sacs)
    elseif ev == "PLAYER_EQUIPMENT_CHANGED" then
        Bientot("equipement", 1, releve.Equipement)
    elseif ev == "BANKFRAME_OPENED" or ev == "PLAYERBANKSLOTS_CHANGED" then
        Bientot("banque", 1, releve.Banque)
    elseif ev == "TRADE_SKILL_SHOW" or ev == "TRADE_SKILL_LIST_UPDATE" or ev == "NEW_RECIPE_LEARNED" then
        Bientot("recettes", 2, function() releve.Recettes() NS.Changer("metiers") end)
    elseif ev == "SKILL_LINES_CHANGED" then
        Bientot("metiers", 2, function() releve.NiveauxDesMetiers() NS.Changer("metiers") end)
    elseif ev == "UPDATE_FACTION" then
        Bientot("reputations", 3, releve.Reputations)
    elseif ev == "PLAYER_LEVEL_UP" then
        Bientot("niveau", 1, releve.Identite)
    elseif ev == "PLAYER_XP_UPDATE" then
        Proteger("rythme", releve.Rythme)
    elseif ev == "ENCOUNTER_END" then
        Proteger("rencontre", releve.Rencontre, a1, a2, a5)
    elseif ev == "BOSS_KILL" then
        Proteger("rencontre", releve.Rencontre, a1, a2, 1)
    elseif ev == "PLAYER_PVP_RANK_CHANGED" or ev == "PLAYER_PVP_KILLS_CHANGED" then
        Bientot("jcj", 2, releve.JcJ)
    elseif ev == "UPDATE_BATTLEFIELD_STATUS" or ev == "UPDATE_BATTLEFIELD_SCORE" then
        Proteger("champ", releve.FinDeChamp)
    end
end)

SLASH_GLORYCORE1 = "/glorycore"
SLASH_GLORYCORE2 = "/ach"
SlashCmdList.GLORYCORE = function(arg)
    arg = (arg or ""):lower()
    if arg:match("^rel") or arg:match("^scan") then
        releve.Tout()
        NS.Dire(T("Relevés refaits.", "Records refreshed."))
        return
    end
    if NS.fenetre and NS.fenetre.Ouvrir and NS.fenetre.Ouvrir() then return end
    NS.Dire(T("La fenêtre n'est pas encore prête.", "The window is not ready yet."))
end

-- Pour les autres add-ons de la suite (l'initiation de QuestCore) : le
-- nombre de hauts faits obtenus par un personnage.
_G.GloryCoreAPI = _G.GloryCoreAPI or {}
_G.GloryCoreAPI.NombreDeFaits = function(cle)
    cle = cle or (NS.ClePersonnage and NS.ClePersonnage())
    if not cle then return 0 end
    -- Le releve a jour (les hauts faits se datent au calcul des points).
    pcall(NS.calcul.Points, "perso:" .. cle)
    -- Seulement les hauts faits vraiment obtenus en jouant (dates) : ce qui
    -- etait deja acquis au premier releve n'est pas un « premier haut fait ».
    local f = NS.base and NS.base.Fiche and NS.base.Fiche(cle)
    local hf = type(f) == "table" and type(f.hautsFaits) == "table" and f.hautsFaits or {}
    local n = 0
    for _, x in pairs(hf) do
        if type(x) == "table" and (tonumber(x.t) or 0) > 0 then n = n + 1 end
    end
    return n
end
