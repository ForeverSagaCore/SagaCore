local _, NS = ...

-- Noeuds de recolte d'apres la base du jeu (QuestieDB, si elle est la) : dans
-- quelles zones une matiere se recolte. Rien n'est affiche ni guide d'apres
-- cette base : elle sert seulement a dire au joueur qu'une matiere existe
-- dans sa zone alors qu'il n'y a encore rien releve.

NS.noeudsJeu = {}
local noeudsJeu = NS.noeudsJeu

-- Secours, si ItemDB n'a pas d'objectDrops pour une matiere : les noeuds
-- (identifiants ObjectDB) qui la donnent. Vide tant que ce n'est pas verifie
-- en jeu.
local NOEUDS = {}

local presence = {}

-- Les zones (cartes de type zone) ou la matiere se recolte, { [zone] = true },
-- ou false si la base n'en sait rien. Garde pour la session.
function noeudsJeu.Presence(objet)
    objet = tonumber(objet)
    if not objet then return false end
    if presence[objet] ~= nil then return presence[objet] end
    local m = NS.marchands
    local S = NS.suite or _G.CoreSuite
    if not (m and m.Lire and m.CarteDeZone and S and S.Lieux) then return false end
    local zones = false
    local liste = m.Lire("ItemDB", objet, "objectDrops")
    if type(liste) ~= "table" or #liste == 0 then liste = NOEUDS[objet] end
    for _, ob in ipairs(type(liste) == "table" and liste or {}) do
        local spawns = m.Lire("ObjectDB", ob, "spawns")
        for area, pts in pairs(type(spawns) == "table" and spawns or {}) do
            local carte = m.CarteDeZone(area)
            local z = carte and S.Lieux.ZoneDe(carte)
            if z and type(pts) == "table" and #pts > 0 then
                zones = zones or {}
                zones[z] = true
            end
        end
    end
    presence[objet] = zones
    return zones
end

-- ---------------------------------------------------------------------------
-- Ou en trouver : les zones ou la matiere pousse (base du jeu), avec leur
-- tranche de niveaux, celles du niveau du personnage d'abord. Sert meme
-- quand rien n'a encore ete releve. Cartes du jeu (uiMapID) ; les villes
-- et les continents n'y sont pas.
-- ---------------------------------------------------------------------------

local NIVEAUX_ZONES = {
    [1411] = { 1, 10 }, [1412] = { 1, 10 }, [1413] = { 10, 25 }, [1416] = { 30, 40 },
    [1417] = { 30, 40 }, [1418] = { 35, 45 }, [1419] = { 45, 55 }, [1420] = { 1, 10 },
    [1421] = { 10, 20 }, [1422] = { 51, 58 }, [1423] = { 53, 60 }, [1424] = { 20, 30 },
    [1425] = { 40, 50 }, [1426] = { 1, 10 }, [1427] = { 43, 50 }, [1428] = { 50, 58 },
    [1429] = { 1, 10 }, [1430] = { 55, 60 }, [1431] = { 18, 30 }, [1432] = { 10, 20 },
    [1433] = { 15, 25 }, [1434] = { 30, 45 }, [1435] = { 35, 45 }, [1436] = { 10, 20 },
    [1437] = { 20, 30 }, [1438] = { 1, 10 }, [1439] = { 10, 20 }, [1440] = { 18, 30 },
    [1441] = { 25, 35 }, [1442] = { 15, 27 }, [1443] = { 30, 40 }, [1444] = { 40, 50 },
    [1445] = { 35, 45 }, [1446] = { 40, 50 }, [1447] = { 45, 55 }, [1448] = { 48, 55 },
    [1449] = { 48, 55 }, [1451] = { 55, 60 }, [1452] = { 55, 60 },
}
noeudsJeu.NIVEAUX_ZONES = NIVEAUX_ZONES

local function NomDeCarte(carte)
    local info = NS.Appeler(NS.Lecture("C_Map.GetMapInfo"), carte)
    return type(info) == "table" and type(info.name) == "string" and info.name ~= "" and info.name or nil
end

-- { { zone, nom, min, max } }, les zones a la portee du personnage d'abord
-- (la plus proche de son niveau), puis les plus hautes.
function noeudsJeu.ZonesOu(objet, niveau)
    local zones = noeudsJeu.Presence(objet)
    if type(zones) ~= "table" then return {} end
    niveau = tonumber(niveau) or tonumber(NS.Appeler(NS.Lecture("UnitLevel"), "player")) or 60
    local res = {}
    for z in pairs(zones) do
        local n = NIVEAUX_ZONES[z]
        local nom = n and NomDeCarte(z)
        if nom then table.insert(res, { zone = z, nom = nom, min = n[1], max = n[2] }) end
    end
    local function Ecart(e)
        if niveau < e.min then return (e.min - niveau) * 2 end
        if niveau > e.max then return niveau - e.max end
        return 0
    end
    table.sort(res, function(a, b)
        local ea, eb = Ecart(a), Ecart(b)
        if ea ~= eb then return ea < eb end
        return a.min < b.min
    end)
    return res
end

-- Le meme en une ligne : « Strangleronce 30-45, Arathi 30-40 », chaque
-- tranche a la couleur de difficulte du jeu pour ce niveau (vert facile,
-- or a son niveau, orange un peu haut, rouge trop haut). `parchemin` :
-- les memes couleurs, foncees, lisibles sur le parchemin. `maxi` zones.
local TEINTES = {
    sombre = { "40c040", "ffd100", "ff8040", "ff4040" },
    parchemin = { "1f6b1f", "7a5200", "a04000", "9a1010" },
}
function noeudsJeu.TexteZones(objet, maxi, niveau, parchemin)
    niveau = tonumber(niveau) or tonumber(NS.Appeler(NS.Lecture("UnitLevel"), "player")) or 60
    local t = parchemin and TEINTES.parchemin or TEINTES.sombre
    local morceaux = {}
    for i, e in ipairs(noeudsJeu.ZonesOu(objet, niveau)) do
        if i > (maxi or 3) then break end
        local c = niveau >= e.max and t[1] or (niveau >= e.min and t[2] or (niveau + 5 >= e.min and t[3] or t[4]))
        table.insert(morceaux, e.nom .. " |cff" .. c .. e.min .. "-" .. e.max .. "|r")
    end
    return table.concat(morceaux, ", ")
end

-- ---------------------------------------------------------------------------
-- Export compagnon : les ressources a recolter (app SagaCore Companion)
-- ---------------------------------------------------------------------------
-- Pour l'iPhone, qui propose une session de farming par une liste et non un
-- texte libre. Ecrit dans la fiche du personnage connecte :
-- CraftCoreDB.personnages[cle].compagnon = { maj, ici, recoltes = {
--   { objet, nom, ligne, metier, rang, couleur, zones = { noms }, ici,
--     niveauMin, niveauMax (depecage : niveau des betes) } } }
-- La meilleure option en premier : celle qui fait monter le metier (orange,
-- puis jaune, puis vert, gris en dernier), dans la zone ou l'on est d'abord,
-- puis la plus haute. Rangs requis : ceux du jeu d'origine (1.12). Les noeuds
-- sont nommes ici parce que ItemDB.objectDrops melange noeuds et coffres.
-- Lecture seule de l'API (GetRealZoneText, C_Map.GetAreaInfo, UnitLevel,
-- InCombatLockdown, GetTime, time, C_Timer.After, C_Item.GetItemInfo par
-- objets.Info) ; rien n'est affiche, aucune action protegee.

local HERBO, MINAGE, DEPECAGE = 182, 186, 393

-- { ligne, objet, noeuds = { { identifiant ObjectDB, rang requis } } }
local RECOLTES = {
    { ligne = HERBO, objet = 2447, noeuds = { { 1618, 1 }, { 3724, 1 } } },        -- Pacifique
    { ligne = HERBO, objet = 765, noeuds = { { 1617, 1 }, { 3725, 1 } } },         -- Feuillargent
    { ligne = HERBO, objet = 2449, noeuds = { { 1619, 15 }, { 3726, 15 } } },      -- Terrestrine
    { ligne = HERBO, objet = 785, noeuds = { { 1620, 50 }, { 3727, 50 } } },       -- Mage royal
    { ligne = HERBO, objet = 2450, noeuds = { { 1621, 70 }, { 3729, 70 } } },      -- Eglantine
    { ligne = HERBO, objet = 3820, noeuds = { { 2045, 85 } } },                    -- Etouffante
    { ligne = HERBO, objet = 2453, noeuds = { { 1622, 100 } } },                   -- Doulourante
    { ligne = HERBO, objet = 3355, noeuds = { { 1623, 115 } } },                   -- Acierite sauvage
    { ligne = HERBO, objet = 3369, noeuds = { { 1628, 120 } } },                   -- Tombeline
    { ligne = HERBO, objet = 3356, noeuds = { { 1624, 125 } } },                   -- Sang-royal
    { ligne = HERBO, objet = 3357, noeuds = { { 2041, 150 } } },                   -- Vieterne
    { ligne = HERBO, objet = 3818, noeuds = { { 2042, 160 } } },                   -- Pali
    { ligne = HERBO, objet = 3821, noeuds = { { 2046, 170 } } },                   -- Dorepine
    { ligne = HERBO, objet = 3358, noeuds = { { 2043, 185 } } },                   -- Moustache de Khadgar
    { ligne = HERBO, objet = 3819, noeuds = { { 2044, 195 } } },                   -- Hivernale
    { ligne = HERBO, objet = 4625, noeuds = { { 2866, 205 } } },                   -- Fleur de feu
    { ligne = HERBO, objet = 8831, noeuds = { { 142140, 210 } } },                 -- Lotus pourpre
    { ligne = HERBO, objet = 8836, noeuds = { { 142141, 220 } } },                 -- Larmes d'Arthas
    { ligne = HERBO, objet = 8838, noeuds = { { 142142, 230 } } },                 -- Soleillette
    { ligne = HERBO, objet = 8839, noeuds = { { 142143, 235 } } },                 -- Aveuglette
    { ligne = HERBO, objet = 8845, noeuds = { { 142144, 245 } } },                 -- Champignon fantome
    { ligne = HERBO, objet = 8846, noeuds = { { 142145, 250 } } },                 -- Gromsang
    { ligne = HERBO, objet = 13464, noeuds = { { 176583, 260 } } },                -- Sansam dore
    { ligne = HERBO, objet = 13463, noeuds = { { 176584, 270 } } },                -- Feuiller
    { ligne = HERBO, objet = 13465, noeuds = { { 176586, 280 } } },                -- Sauge-argent
    { ligne = HERBO, objet = 13466, noeuds = { { 176587, 285 } } },                -- Fleur de peste
    { ligne = HERBO, objet = 13467, noeuds = { { 176588, 290 } } },                -- Calot de glace
    { ligne = HERBO, objet = 13468, noeuds = { { 176589, 300 } } },                -- Lotus noir
    { ligne = MINAGE, objet = 2770, noeuds = { { 1731, 1 }, { 2055, 1 }, { 3763, 1 } } },       -- Cuivre
    { ligne = MINAGE, objet = 2771, noeuds = { { 1732, 65 }, { 2054, 65 }, { 103711, 65 } } },  -- Etain
    { ligne = MINAGE, objet = 2775, noeuds = { { 1733, 75 }, { 105569, 75 } } },                -- Argent
    { ligne = MINAGE, objet = 2772, noeuds = { { 1735, 125 } } },                               -- Fer
    { ligne = MINAGE, objet = 2776, noeuds = { { 1734, 155 }, { 73941, 155 } } },               -- Or
    { ligne = MINAGE, objet = 3858, noeuds = { { 2040, 175 }, { 123310, 175 } } },              -- Mithril
    { ligne = MINAGE, objet = 7911, noeuds = { { 2047, 230 }, { 123309, 230 } } },              -- Vrai-argent
    { ligne = MINAGE, objet = 11370, noeuds = { { 165658, 230 } } },                            -- Sombrefer
    { ligne = MINAGE, objet = 10620, noeuds = { { 324, 245 }, { 175404, 275 }, { 177388, 275 } } }, -- Thorium
}

-- Ce que coute une unite qui manque, pour le plan : 1 si le personnage
-- peut la recolter (metier au bon rang, une zone a sa portee), 4 si
-- seulement l'hotel des ventes la propose, 25 sinon (rien a sa portee).
-- Garde pour la session, par objet.
local memoCout = {}
function noeudsJeu.CoutDUneUnite(objet)
    objet = tonumber(objet)
    if not objet then return 1 end
    if memoCout[objet] then return memoCout[objet] end
    local def
    for _, r in ipairs(RECOLTES) do if r.objet == objet then def = r break end end
    if not def then
        -- Pas une recolte connue (drop, peche, objet d'un autre metier...) :
        -- a l'hotel des ventes si un prix est connu, sinon une unite dont la
        -- source n'est pas sure, comptee plus cher qu'une herbe a portee.
        local E = NS.encheres
        local prix = E and E.PrixUnitaire and E.PrixUnitaire(objet)
        memoCout[objet] = prix and 4 or 6
        return memoCout[objet]
    end
    local fiche = NS.base and NS.base.Personnage and NS.base.Personnage()
    local m = type(fiche) == "table" and type(fiche.metiers) == "table" and fiche.metiers[tostring(def.ligne)]
    local rang = type(m) == "table" and tonumber(m.rang) or nil
    local requis = 9999
    for _, n in ipairs(def.noeuds or {}) do requis = math.min(requis, tonumber(n[2]) or 9999) end
    local niveau = tonumber(NS.Appeler(NS.Lecture("UnitLevel"), "player")) or 60
    -- Sans zone connue, on ne juge que le rang du metier.
    local zones = noeudsJeu.ZonesOu and noeudsJeu.ZonesOu(objet, niveau) or {}
    local zoneOk = #zones == 0
    for _, z in ipairs(zones) do
        if z.min <= niveau + 5 then zoneOk = true break end
    end
    local cout
    if rang and rang >= requis and zoneOk then
        cout = 1
    else
        local E = NS.encheres
        local prix = E and E.PrixUnitaire and E.PrixUnitaire(objet)
        cout = prix and 4 or 25
    end
    memoCout[objet] = cout
    return cout
end
function noeudsJeu.OublierCouts() memoCout = {} end

-- Depecage : le cuir selon le niveau des betes (fourchettes du jeu d'origine,
-- approchees). Pas de noeud : pas de zone, le niveau des betes a la place.
local CUIRS = {
    { objet = 2318, min = 1, max = 20 },    -- Cuir leger
    { objet = 2319, min = 20, max = 30 },   -- Cuir moyen
    { objet = 4234, min = 30, max = 40 },   -- Cuir lourd
    { objet = 4304, min = 40, max = 50 },   -- Cuir epais
    { objet = 8170, min = 50, max = 60 },   -- Cuir robuste
}

-- Le rang de depecage qu'une bete demande, et le niveau maximal d'une bete
-- pour un rang (regle du jeu d'origine).
local function RangPourBete(niveau)
    if niveau <= 10 then return 1 end
    if niveau <= 20 then return (niveau - 10) * 10 end
    return niveau * 5
end
local function BeteMaxPourRang(rang)
    if rang >= 100 then return math.floor(rang / 5) end
    return 10 + math.floor(rang / 10)
end

-- Couleur de la recolte : orange jusqu'a +25, jaune jusqu'a +50, vert
-- jusqu'a +100, puis gris (plus aucun point).
local ORDRE_COULEUR = { orange = 1, jaune = 2, vert = 3, gris = 4 }
local function Couleur(rang, requis)
    local e = rang - requis
    if e < 25 then return "orange" end
    if e < 50 then return "jaune" end
    if e < 100 then return "vert" end
    return "gris"
end

-- { [zone (AreaTable)] = nombre de points } d'un noeud, garde pour la session.
local pointsDuNoeud = {}
local function PointsDuNoeud(ob)
    if pointsDuNoeud[ob] then return pointsDuNoeud[ob] end
    local t = {}
    local m = NS.marchands
    local spawns = m and m.Lire and m.Lire("ObjectDB", ob, "spawns")
    for zone, pts in pairs(type(spawns) == "table" and spawns or {}) do
        if type(pts) == "table" and #pts > 0 and tonumber(zone) then
            t[tonumber(zone)] = (t[tonumber(zone)] or 0) + #pts
        end
    end
    pointsDuNoeud[ob] = t
    return t
end

local nomsManquants = false
local function NomDe(objet)
    local info = NS.objets and NS.objets.Info and NS.objets.Info(objet)
    if info and info.nom then return info.nom end
    nomsManquants = true
    local m = NS.marchands
    local nom = m and m.Lire and m.Lire("ItemDB", objet, "name")
    return type(nom) == "string" and nom ~= "" and nom or nil
end

local function NomDeZone(zone)
    local nom = NS.Appeler(NS.Lecture("C_Map.GetAreaInfo"), zone)
    return type(nom) == "string" and nom ~= "" and nom or nil
end

function noeudsJeu.ExporterCompagnon()
    local fiche = NS.base and NS.base.Personnage and NS.base.Personnage()
    if type(fiche) ~= "table" or fiche.temporaire then return false end
    nomsManquants = false
    local ici = NS.Appeler(NS.Lecture("GetRealZoneText"))
    if type(ici) ~= "string" then ici = nil end
    local metiers = type(fiche.metiers) == "table" and fiche.metiers or {}
    local function Rang(ligne)
        local m = metiers[tostring(ligne)]
        return type(m) == "table" and tonumber(m.rang) or 0, type(m) == "table" and m.nom or nil
    end

    local liste = {}
    for _, r in ipairs(RECOLTES) do
        local rang, metier = Rang(r.ligne)
        if rang > 0 then
            -- Le noeud le plus haut accessible decide de la couleur ; les
            -- zones viennent de tous les noeuds accessibles.
            local requis, parZone = nil, {}
            for _, n in ipairs(r.noeuds) do
                if n[2] <= rang then
                    requis = math.max(requis or 0, n[2])
                    for zone, nb in pairs(PointsDuNoeud(n[1])) do parZone[zone] = (parZone[zone] or 0) + nb end
                end
            end
            local nom = requis and NomDe(r.objet)
            if nom then
                local zones = {}
                for zone, nb in pairs(parZone) do
                    local nz = NomDeZone(zone)
                    if nz then table.insert(zones, { nom = nz, nb = nb, ici = (nz == ici) }) end
                end
                table.sort(zones, function(a, b)
                    if a.ici ~= b.ici then return a.ici end
                    if a.nb ~= b.nb then return a.nb > b.nb end
                    return a.nom < b.nom
                end)
                local noms = {}
                for k = 1, math.min(3, #zones) do noms[k] = zones[k].nom end
                table.insert(liste, { objet = r.objet, nom = nom, ligne = r.ligne, metier = metier, rang = requis,
                    couleur = Couleur(rang, requis), zones = noms, ici = (zones[1] and zones[1].ici) or nil })
            end
        end
    end

    local rangD, metierD = Rang(DEPECAGE)
    if rangD > 0 then
        local niveauPerso = tonumber((NS.Appeler(NS.Lecture("UnitLevel"), "player"))) or tonumber(fiche.niveau) or 60
        -- Une bete que l'on peut depecer, et vaincre (3 niveaux au-dessus au plus).
        local plafond = math.min(BeteMaxPourRang(rangD), niveauPerso + 3)
        for _, c in ipairs(CUIRS) do
            if c.min <= plafond and RangPourBete(c.min) <= rangD then
                local haut = math.min(c.max, plafond)
                local nom = NomDe(c.objet)
                if nom then
                    table.insert(liste, { objet = c.objet, nom = nom, ligne = DEPECAGE, metier = metierD,
                        rang = RangPourBete(haut), couleur = Couleur(rangD, RangPourBete(haut)), zones = {},
                        niveauMin = c.min, niveauMax = haut })
                end
            end
        end
    end

    table.sort(liste, function(a, b)
        local ca, cb = ORDRE_COULEUR[a.couleur] or 9, ORDRE_COULEUR[b.couleur] or 9
        if ca ~= cb then return ca < cb end
        if (a.ici or false) ~= (b.ici or false) then return a.ici == true end
        if a.rang ~= b.rang then return a.rang > b.rang end
        return a.objet < b.objet
    end)
    fiche.compagnon = { maj = NS.Appeler(time), ici = ici, recoltes = liste }
    return true
end

-- Au fil de l'eau : une fois par rafale, au plus toutes les 30 secondes,
-- jamais en combat. A la deconnexion, seulement si quelque chose a change.
local exportPrevu, exportSale, dernierExport = false, false, -100

local function Exporter()
    exportSale = false
    dernierExport = (_G.GetTime and _G.GetTime()) or 0
    local ok, souci = pcall(noeudsJeu.ExporterCompagnon)
    if not ok and NS.base and NS.base.NoterIncident then NS.base.NoterIncident("export compagnon", souci) end
end

function noeudsJeu.ExporterBientot(delai)
    exportSale = true
    if exportPrevu then return end
    local plusTard = NS.Lecture("C_Timer.After")
    if not plusTard then return end
    local maintenant = (_G.GetTime and _G.GetTime()) or 0
    local attente = math.max(tonumber(delai) or 10, dernierExport + 30 - maintenant)
    exportPrevu = true
    local ok = pcall(plusTard, attente, function()
        exportPrevu = false
        local combat = NS.Lecture("InCombatLockdown")
        if combat and NS.Appeler(combat) then noeudsJeu.ExporterBientot(15) return end
        Exporter()
    end)
    if not ok then exportPrevu = false end
end

function noeudsJeu.ExporterSiBesoin()
    if exportSale then Exporter() end
end

-- Un nom d'objet arrive : l'export le reprend, s'il en manquait.
function noeudsJeu.NomsManquants() return nomsManquants end
