local NOM_ADDON, NS = ...

-- Socle de MapCore : lectures sous filet, base de sauvegarde.

-- La version du .toc : celle que le jeu affiche (jamais une version a part).
do
    local lire = (_G.C_AddOns and _G.C_AddOns.GetAddOnMetadata) or _G.GetAddOnMetadata
    local ok, v = false, nil
    if lire then ok, v = pcall(lire, NOM_ADDON or "MapCore", "Version") end
    NS.VERSION = (ok and type(v) == "string" and v ~= "") and v or "4.0.13"
end
NS.base = {}
local base = NS.base

function NS.Lecture(...)
    for i = 1, select("#", ...) do
        local chemin = select(i, ...)
        local valeur = _G
        for morceau in string.gmatch(chemin, "[^%.]+") do
            if type(valeur) ~= "table" then valeur = nil break end
            valeur = valeur[morceau]
        end
        if type(valeur) == "function" then return valeur end
    end
    return nil
end

function NS.Appeler(fn, ...)
    if type(fn) ~= "function" then return nil end
    local r = { pcall(fn, ...) }
    if not r[1] then
        local S = _G.CoreSuite if S and S.Signaler then pcall(S.Signaler, "MapCore", "appel", r[2]) end
        return nil
    end
    return unpack(r, 2, 15)
end

function NS.Dire(texte)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cff6cc283MapCore|r " .. tostring(texte)) end
end

-- "Nom - Royaume", la meme cle que les autres add-ons de la suite.
function NS.ClePersonnage()
    local nom = NS.Appeler(UnitName, "player")
    local royaume = NS.Appeler(_G.SagaCoreRoyaume or GetRealmName)
    if type(nom) ~= "string" or nom == "" or nom == _G.UNKNOWNOBJECT then return nil end
    if type(royaume) ~= "string" or royaume == "" then return nil end
    return nom .. " - " .. royaume
end

function NS.NomCourt(cle) return (tostring(cle or "?"):match("^(.-) %- ")) or tostring(cle) end

function base.Init()
    MapCoreDB = type(MapCoreDB) == "table" and MapCoreDB or {}
    local d = MapCoreDB
    d.reperes = d.reperes or {}
    d.reglages = d.reglages or {}
    d.reglages.general = d.reglages.general or {}
    d.incidents = d.incidents or {}
end

function base.ReglagesGeneraux()
    local d = MapCoreDB
    if type(d) ~= "table" then return {} end
    d.reglages = d.reglages or {}
    d.reglages.general = d.reglages.general or {}
    return d.reglages.general
end

function base.NoterIncident(quoi, souci)
    local S = _G.CoreSuite if S and S.Signaler then pcall(S.Signaler, "MapCore", quoi, souci) end
    local d = MapCoreDB
    if type(d) ~= "table" then return end
    d.incidents = d.incidents or {}
    table.insert(d.incidents, { quoi = quoi, souci = tostring(souci), quand = NS.Appeler(time) })
    while #d.incidents > 20 do table.remove(d.incidents, 1) end
end

-- Reperes de l'utilisateur : { id, carte, x, y, icone (1 a 8), note, rayon (0 a 3) }.
function base.Reperes()
    local d = MapCoreDB
    if type(d) ~= "table" then return {} end
    d.reperes = d.reperes or {}
    return d.reperes
end

function base.NouveauRepere(carte, x, y)
    local liste = base.Reperes()
    local maxi = 0
    for _, r in ipairs(liste) do maxi = math.max(maxi, r.id or 0) end
    local r = { id = maxi + 1, carte = carte, x = x, y = y, icone = 1, note = "", rayon = 0 }
    table.insert(liste, r)
    return r
end

function base.SupprimerRepere(id)
    local liste = base.Reperes()
    for rang, r in ipairs(liste) do
        if r.id == id then table.remove(liste, rang) return end
    end
end

-- Pour les autres add-ons de la suite : les reperes poses sur une carte.
_G.MapCoreAPI = {
    Reperes = function(carte)
        local liste = {}
        for _, r in ipairs(base.Reperes()) do
            if r.carte == carte then table.insert(liste, r) end
        end
        return liste
    end,
    -- Ouvre la carte (dans un donjon : son plan).
    Ouvrir = function()
        local S = _G.CoreSuite
        if S and S.Ouvrir and S.membres and S.membres.MapCore then S.Ouvrir("MapCore")
        elseif NS.fenetre and NS.fenetre.Ouvrir then NS.fenetre.Ouvrir() end
        if NS.pageCarte and NS.pageCarte.Rendre then pcall(NS.pageCarte.Rendre) end
    end,
    -- Ouvre la carte sur un point { carte, x (0-1), y (0-1), nom, icone }.
    Montrer = function(dst) if NS.pageCarte and NS.pageCarte.Localiser then NS.pageCarte.Localiser(dst) end end,
    -- La tournee de recolte, pour l'itineraire du suivi de QuestCore :
    -- { carte, points, faits, total, guide }, ou nil s'il n'y en a pas.
    Tournee = function()
        local pg = NS.pageCarte
        if not (pg and pg.Tournee) then return nil end
        local t = pg.Tournee()
        if not t.carte or #(t.points or {}) == 0 then return nil end
        local faits = 0
        local guide = pg.EnGuidage and pg.EnGuidage() or false
        if guide and pg.FaitsTournee then for _ in pairs(pg.FaitsTournee()) do faits = faits + 1 end end
        return { carte = t.carte, points = t.points, faits = faits, total = #t.points, guide = guide }
    end,
    -- Guider la tournee, ou l'arreter si c'est elle qui est guidee.
    BasculerTournee = function() if NS.pageCarte and NS.pageCarte.BasculerTournee then NS.pageCarte.BasculerTournee() end end,
    GuiderTournee = function(oui)
        local pg = NS.pageCarte
        if not pg then return end
        if (oui ~= false) ~= (pg.EnGuidage and pg.EnGuidage() or false) and pg.BasculerTournee then pg.BasculerTournee() end
    end,
    EffacerTournee = function() if NS.pageCarte and NS.pageCarte.EffacerTournee then NS.pageCarte.EffacerTournee() end end,
    -- Le service le plus proche du personnage sur son continent ("banque",
    -- "courrier", "auberge"...) : { carte, x (0-1), y (0-1), nom }, ou nil.
    ServicePlusProche = function(categorie)
        local S = _G.CoreSuite
        local Lx = S and S.Lieux
        if not (Lx and Lx.Ici and Lx.Monde and NS.SERVICES) then return nil end
        local ici = Lx.Ici()
        if not (ici and ici.wx) then return nil end
        local camp = NS.Appeler(NS.Lecture("UnitFactionGroup"), "player")
        local lettre = camp == "Alliance" and "A" or (camp == "Horde" and "H" or nil)
        local meilleur, cible
        for carte, liste in pairs(NS.SERVICES) do
            for _, e in ipairs(liste) do
                local fac = e[6] or ""
                if e[1] == categorie and (fac == "" or not lettre or fac:find(lettre, 1, true)) then
                    local x, y = (tonumber(e[2]) or 0) / 100, (tonumber(e[3]) or 0) / 100
                    local wx, wy, c = Lx.Monde(carte, x, y)
                    if wx and c == ici.continent then
                        local d = (wx - ici.wx) ^ 2 + (wy - ici.wy) ^ 2
                        if not meilleur or d < meilleur then
                            meilleur = d
                            cible = { carte = carte, x = x, y = y, nom = (e[4] ~= "" and e[4]) or nil }
                        end
                    end
                end
            end
        end
        return cible
    end,
}

-- ---------------------------------------------------------------------------
-- Ou sont mes personnages : derniere position connue et foyer
-- ---------------------------------------------------------------------------
-- Note a la connexion, a chaque changement de zone, quand le foyer change et
-- a la deconnexion. Pour les autres personnages, c'est la ou on les a laisses.

local function Secret(v) return _G.issecretvalue and _G.issecretvalue(v) end

function base.NoterPosition()
    local d = MapCoreDB
    local cle = NS.ClePersonnage and NS.ClePersonnage()
    if type(d) ~= "table" or not cle then return end
    d.persos = type(d.persos) == "table" and d.persos or {}
    local p = d.persos[cle] or {}
    d.persos[cle] = p
    local carte = NS.Appeler(NS.Lecture("C_Map.GetBestMapForUnit"), "player")
    if carte and not Secret(carte) then
        local pos = NS.Appeler(NS.Lecture("C_Map.GetPlayerMapPosition"), carte, "player")
        if type(pos) == "table" and pos.GetXY then
            local ok, x, y = pcall(pos.GetXY, pos)
            if ok and x and y and not Secret(x) and not Secret(y) and (x ~= 0 or y ~= 0) then
                p.carte, p.x, p.y = carte, x, y
            end
        end
    end
    local zone = NS.Appeler(NS.Lecture("GetRealZoneText"))
    if type(zone) == "string" and zone ~= "" then p.zone = zone end
    local sous = NS.Appeler(NS.Lecture("GetSubZoneText"))
    p.sousZone = (type(sous) == "string" and sous ~= "") and sous or nil
    local foyer = NS.Appeler(NS.Lecture("GetBindLocation"))
    if type(foyer) == "string" and foyer ~= "" then p.foyer = foyer end
    local niveau = NS.Appeler(NS.Lecture("UnitLevel"), "player")
    if tonumber(niveau) then p.niveau = tonumber(niveau) end
    local _, classe = NS.Appeler(NS.Lecture("UnitClass"), "player")
    if type(classe) == "string" then p.classe = classe end
    p.quand = NS.Appeler(NS.Lecture("time"))
end

-- Tous les personnages notes, le connecte d'abord.
function base.Positions()
    local d = MapCoreDB
    local liste = {}
    local moi = NS.ClePersonnage and NS.ClePersonnage()
    for cle, p in pairs(type(d) == "table" and type(d.persos) == "table" and d.persos or {}) do
        if type(p) == "table" then
            local copie = { cle = cle, moi = cle == moi }
            for k, v in pairs(p) do copie[k] = v end
            table.insert(liste, copie)
        end
    end
    table.sort(liste, function(a, b)
        if a.moi ~= b.moi then return a.moi end
        return a.cle < b.cle
    end)
    return liste
end
