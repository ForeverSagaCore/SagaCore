local _, NS = ...

-- Le modele commun des pages "Mon histoire" et "Disponibles" : les memes
-- zones, le meme ordre, la meme ligne de zone et la meme ligne de quete.
--
--   zone      la carte de zone du jeu (un donjon reste sa propre zone) ; les
--             quetes de classe ou de metier vont dans la zone de leur donneur ;
--   quetes    chaque quete restante avec un seul etat :
--               rendre   dans le journal, terminee
--               cours    dans le journal
--               prendre  prenable maintenant (disponibles.Liste)
--               bloquee  une quete precedente manque (pre = laquelle)
--               objet    lancee par un objet a ramasser (objet, source)
--               haute    trop haute (niveau requis, ou au-dessus de niveau + 3)
--               retiree  retiree du jeu (seulement avec le reglage)
--             les quetes grises (couleur du jeu) portent gris = true ;
--   compteur  aPrendre (a prendre, non grises), temps (secondes de trajet
--             estime depuis le personnage), faites / total ;
--   palier    1 maintenant (a prendre ou dans le journal), 2 plus tard
--             (reste autre chose que du gris), 3 derriere (fini, ou gris).
--
-- Ordre : la zone ou l'on est en tete ; puis les continents, le sien
-- d'abord ; dans un continent, par palier puis par temps de trajet.
-- Lecture seule de l'API du jeu et de la base ; rien n'est jamais lance.

NS.pages = {}
local pages = NS.pages

local Lire = function(...) return NS.ref.Lire(...) end
local function S() return NS.suite or _G.CoreSuite end

-- Les memes constantes que le guidage (Core/Guidage.lua, PLAN).
local VITESSE, VOL_VITESSE, T_VOL, VOL_MIN = 7, 25, 30, 700

local function Info(carte)
    if not carte then return nil end
    local info = NS.Appeler(NS.Lecture("C_Map.GetMapInfo"), carte)
    return type(info) == "table" and info or nil
end

-- ---------------------------------------------------------------------------
-- Geographie : zone et continent d'une carte
-- ---------------------------------------------------------------------------

local zoneDeCarte, continentDeCarte = {}, {}

-- La carte de zone d'une carte du jeu : une grotte compte dans sa zone ; un
-- donjon reste lui-meme.
local function ZoneDeCarte(carte)
    if not carte then return nil end
    if zoneDeCarte[carte] ~= nil then return zoneDeCarte[carte] or nil end
    local z = carte
    if not (NS.carte.EstInstance and NS.carte.EstInstance(carte)) then
        local Li = S() and S().Lieux
        if Li and Li.ZoneDe then
            local ok, r = pcall(Li.ZoneDe, carte)
            if ok and r then z = r end
        end
    end
    zoneDeCarte[carte] = z
    return z
end

-- Le continent (carte de type 2) d'une carte ; un donjon : celui de son entree.
local function ContinentDe(carte)
    if not carte then return nil end
    if continentDeCarte[carte] ~= nil then return continentDeCarte[carte] or nil end
    local c, trouve = carte, nil
    local e = NS.carte.EntreeDInstance and NS.carte.EntreeDInstance(carte)
    if type(e) == "table" and e.carte then c = e.carte end
    for _ = 1, 8 do
        local info = Info(c)
        if not info then break end
        if info.mapType == 2 then trouve = c break end
        if (info.mapType or 0) < 2 then break end
        c = info.parentMapID
        if not c or c == 0 then break end
    end
    continentDeCarte[carte] = trouve or false
    return trouve
end
pages.ContinentDe = ContinentDe

-- La zone (AreaTable) ou se prend une quete : la sienne, sinon celle de son
-- donneur (quetes de classe, de metier).
local function AireDeQuete(id)
    local zone = tonumber(Lire("QuestDB", id, "zoneOrSort")) or 0
    if zone > 0 then return zone end
    local debut = Lire("QuestDB", id, "startedBy")
    if type(debut) ~= "table" then return nil end
    for _, pnj in ipairs(type(debut[1]) == "table" and debut[1] or {}) do
        local z = tonumber(Lire("NpcDB", pnj, "zoneID"))
        if z and z > 0 then return z end
    end
    for _, objet in ipairs(type(debut[2]) == "table" and debut[2] or {}) do
        local z = tonumber(Lire("ObjectDB", objet, "zoneID"))
        if z and z > 0 then return z end
    end
    return nil
end

-- Sous-zone -> zone parente (QuestieDB, ZoneDB), lue une fois, lecture seule :
-- une sous-zone sans carte a elle (salle, grotte) compte dans sa zone.
local versParent
local function Parente(aire)
    if not versParent then
        versParent = {}
        local lib = _G.LibQuestieDB
        local support = lib and lib.Support and lib.Support.Get and lib.Support.Get("ZoneDB")
        local prive = support and support.private
        for _, champ in ipairs({ "subZoneToParentZone", "subZoneToParentZoneOverride" }) do
            local t = prive and prive[champ]
            if type(t) == "string" then
                local fn = loadstring(t)
                local ok, rendu = false, nil
                if fn then ok, rendu = pcall(fn) end
                t = ok and rendu or nil
            end
            if type(t) == "table" then
                for sous, parent in pairs(t) do versParent[sous] = parent end
            end
        end
    end
    local garde = 0
    while versParent[aire] and versParent[aire] ~= aire and garde < 5 do
        local carte = NS.carte.CarteDeZone and NS.carte.CarteDeZone(aire)
        if carte then break end
        aire, garde = versParent[aire], garde + 1
    end
    return aire
end

-- La cle de zone d'une AreaTable : sa carte de zone, ou l'aire elle-meme.
local function CleDAire(aire)
    aire = Parente(aire)
    local carte = NS.carte.CarteDeZone and NS.carte.CarteDeZone(aire)
    local z = carte and ZoneDeCarte(carte)
    if z then return "c" .. z, z end
    return "a" .. aire, nil
end

-- La cle de zone (celle du modele) d'une AreaTable.
function pages.CleDAire(aire) return (CleDAire(tonumber(aire) or 0)) end

-- ---------------------------------------------------------------------------
-- Partie fixe : les quetes de l'histoire du personnage, par zone
-- ---------------------------------------------------------------------------
-- { [cle] = { cle, carte, aires = { [aire] = n }, ids = {...}, niveau } },
-- gardee par race, classe et faction (comme Mon histoire).

local fixes = {}

local function Fixe(p)
    local cleF = tostring(p.race) .. ":" .. tostring(p.classe) .. ":" .. tostring(p.faction)
    if fixes[cleF] then return fixes[cleF] end
    local base = NS.ref.Base("QuestDB")
    local ids = base and base.GetAllIds and base.GetAllIds() or {}
    local zones, avecCarte = {}, false
    for _, id in ipairs(ids) do
        if NS.histoire.Admise(p, id) then
            local aire = AireDeQuete(id)
            if aire then
                local cle, carte = CleDAire(aire)
                if carte then avecCarte = true end
                local z = zones[cle]
                if not z then
                    z = { cle = cle, carte = carte, aires = {}, ids = {}, niveaux = {} }
                    zones[cle] = z
                end
                z.aires[aire] = (z.aires[aire] or 0) + 1
                table.insert(z.ids, id)
                local niveau = tonumber(Lire("QuestDB", id, "questLevel")) or 0
                if niveau > 0 then table.insert(z.niveaux, niveau) end
            end
        end
    end
    for _, z in pairs(zones) do
        table.sort(z.niveaux)
        z.niveau = z.niveaux[math.max(1, math.floor((#z.niveaux + 1) / 2))] or 0
        z.niveaux = nil
        -- L'aire principale : celle qui a le plus de quetes (itineraire de zone).
        local maxi
        for aire, n in pairs(z.aires) do
            if not maxi or n > maxi or (n == maxi and aire < z.aire) then maxi, z.aire = n, aire end
        end
    end
    -- Base ou cartes pas encore pretes : rien de garde, on relira.
    if #ids > 0 and avecCarte then fixes[cleF] = zones end
    return zones
end

-- ---------------------------------------------------------------------------
-- Etat de chaque quete
-- ---------------------------------------------------------------------------

-- Fermee : une quete exclusive faite ou prise, ou le niveau maximum depasse.
local function Fermee(p, id)
    for _, autre in ipairs(Lire("QuestDB", id, "exclusiveTo") or {}) do
        if p.faites and p.faites[autre] then return true end
        if p.quetes and p.quetes[autre] then return true end
    end
    local maxi = tonumber(Lire("QuestDB", id, "requiredMaxLevel")) or 0
    return maxi > 0 and p.niveau ~= nil and p.niveau > maxi
end

local function Grise(niveau, niveauPerso)
    local r, v, b = NS.ref.CouleurDeNiveau(niveau, niveauPerso)
    return r == 0.5 and v == 0.5 and b == 0.5
end

-- Une quete lancee par un objet : l'objet, et d'ou il vient (le premier
-- monstre qui le lache, sinon le premier objet du monde qui le contient).
local sourcesVues = {}
function pages.SourceDObjet(id)
    local vu = sourcesVues[id]
    if vu ~= nil then return vu.objet, vu.pnj, vu.conteneur end
    local debut = Lire("QuestDB", id, "startedBy")
    local objets = type(debut) == "table" and type(debut[3]) == "table" and debut[3] or {}
    local res = {}
    for _, objet in ipairs(objets) do
        res.objet = res.objet or objet
        for _, pnj in ipairs(Lire("ItemDB", objet, "npcDrops") or {}) do
            local nom = Lire("NpcDB", pnj, "name")
            if nom then res.objet, res.pnj = objet, nom break end
        end
        if res.pnj then break end
        for _, o in ipairs(Lire("ItemDB", objet, "objectDrops") or {}) do
            local nom = Lire("ObjectDB", o, "name")
            if nom then res.objet, res.conteneur = objet, nom break end
        end
        if res.conteneur then break end
    end
    sourcesVues[id] = res
    return res.objet, res.pnj, res.conteneur
end

-- Le premier prerequis qui manque, ou nil.
local function Manque(p, id)
    local D = NS.donjons
    local manque = D and D.PrealablesManquants and D.PrealablesManquants(p, id) or {}
    return manque[1]
end

local function EtatDe(p, id, dispo, avecRetirees)
    local q = p.quetes and p.quetes[id]
    if q then return (q.complete == true) and "rendre" or "cours" end
    -- Prenable maintenant (disponibles.Liste) : a prendre, quel que soit son niveau.
    -- Une quete d'un metier que vous n'avez pas : elle ne vous concerne pas.
    -- Ecartee (le donneur ne la propose pas, metier impossible) : elle ne
    -- compte plus dans la zone (le 100 % reste atteignable).
    if NS.parcours.Ecartee and NS.parcours.Ecartee(p, id) then return nil end
    if dispo[id] then return "prendre" end
    local retiree = NS.histoire.Retiree(id) or (NS.ref.Retiree and NS.ref.Retiree(id))
    if retiree then return avecRetirees and "retiree" or nil end
    if Fermee(p, id) then return nil end
    local requis = tonumber(Lire("QuestDB", id, "requiredLevel")) or 0
    if p.niveau and requis > p.niveau then return "haute" end
    if not NS.parcours.PrerequisRemplis(p, id) then return "bloquee", Manque(p, id) end
    local debut = Lire("QuestDB", id, "startedBy")
    if type(debut) == "table" and type(debut[3]) == "table" and #debut[3] > 0 then return "objet" end
    return "indispo"
end

-- L'ordre des quetes dans une zone : ce qui se fait maintenant d'abord.
local RANG = { faite = 0, rendre = 1, cours = 2, prendre = 3, objet = 4, bloquee = 5, haute = 6, indispo = 7, retiree = 8 }

-- Partie qui suit le jeu : gardee tant que rien ne change (niveau, quetes
-- faites, journal, suivi bas niveau, reglage des retirees).
local dyn, cleDyn

local function Signature(p)
    local n, journal = 0, {}
    for _ in pairs(p.faites or {}) do n = n + 1 end
    local ecartees = 0
    for _ in pairs(type(p.nonProposees) == "table" and p.nonProposees or {}) do ecartees = ecartees + 1 end
    n = n .. "e" .. ecartees
    for id, q in pairs(p.quetes or {}) do table.insert(journal, id .. (q.complete == true and "r" or "")) end
    table.sort(journal)
    return table.concat({ tostring(p.cle), tostring(p.niveau), n, table.concat(journal, ","),
        tostring(NS.disponibles.BasNiveau()), tostring(NS.histoire.AvecRetirees()) }, ":")
end

local function NomDeZone(z)
    local info = z.carte and Info(z.carte)
    if info and type(info.name) == "string" and info.name ~= "" then return info.name end
    return NS.ref.NomDeZone(z.aire) or ("#" .. tostring(z.aire))
end

local function Calculer(p)
    local cle = Signature(p)
    if dyn and cleDyn == cle then return dyn end
    local dispo = {}
    for _, d in ipairs(NS.disponibles.Liste(p)) do dispo[d.id] = d end
    local avecRetirees = NS.histoire.AvecRetirees()
    local bas = NS.disponibles.BasNiveau()
    local liste = {}
    for _, f in pairs(Fixe(p)) do
        local z = { cle = f.cle, carte = f.carte, aire = f.aire, niveau = f.niveau, quetes = {}, faites = 0, total = 0,
            aPrendre = 0, journal = 0, grises = 0, autres = 0, disponibles = 0, faitesIds = {} }
        z.nom = NomDeZone(z)
        -- Donjon : une instance qui a une entree dehors (pas un champ de bataille).
        z.donjon = f.carte ~= nil and NS.carte.EntreeDInstance ~= nil and NS.carte.EntreeDInstance(f.carte) ~= nil
        z.continent = ContinentDe(f.carte)
        for _, id in ipairs(f.ids) do
            if p.faites and p.faites[id] then
                z.faites, z.total = z.faites + 1, z.total + 1
                table.insert(z.faitesIds, { id = id, etat = "faite", niveau = tonumber(Lire("QuestDB", id, "questLevel")) or 0 })
            else
                local etat, pre = EtatDe(p, id, dispo, avecRetirees)
                if etat then
                    local niveau = tonumber(Lire("QuestDB", id, "questLevel")) or 0
                    local enJournal = etat == "rendre" or etat == "cours"
                    local gris = (not bas) and (not enJournal) and niveau > 0 and Grise(niveau, p.niveau)
                    -- Disponible : prenable maintenant, ou lancee par un objet a ramasser.
                    local disponible = etat == "prendre" or etat == "objet"
                    -- A portee : dans le journal, ou au plus niveau + 3 (quete et niveau requis).
                    local requis = tonumber(Lire("QuestDB", id, "requiredLevel")) or 0
                    local portee = enJournal or ((etat == "prendre" or etat == "objet" or etat == "bloquee" or etat == "haute")
                        and niveau <= (p.niveau or 0) + NS.disponibles.ECART_PLUS_TARD
                        and requis <= (p.niveau or 0) + NS.disponibles.ECART_PLUS_TARD)
                    table.insert(z.quetes, { id = id, etat = etat, pre = pre, niveau = niveau, gris = gris,
                        disponible = disponible, portee = portee })
                    z.total = z.total + 1
                    if disponible then z.disponibles = z.disponibles + 1 end
                    if enJournal then z.journal = z.journal + 1
                    elseif gris then z.grises = z.grises + 1
                    elseif etat == "prendre" and portee then z.aPrendre = z.aPrendre + 1
                    elseif portee then z.autres = z.autres + 1 end
                end
            end
        end
        if z.total > 0 then
            table.sort(z.quetes, function(a, b)
                if a.gris ~= b.gris then return not a.gris end
                if RANG[a.etat] ~= RANG[b.etat] then return RANG[a.etat] < RANG[b.etat] end
                if a.niveau ~= b.niveau then return a.niveau < b.niveau end
                return a.id < b.id
            end)
            table.sort(z.faitesIds, function(a, b)
                if a.niveau ~= b.niveau then return a.niveau < b.niveau end
                return a.id < b.id
            end)
            -- Mon histoire : les zones ou il a deja rendu des quetes, et celles
            -- a sa portee (une quete a portee, pas grise, ou dans le journal).
            z.dansHistoire = z.faites > 0 or z.journal > 0 or z.aPrendre > 0 or z.autres > 0
            z.palier = ((z.aPrendre > 0 or z.journal > 0) and 1) or (z.autres > 0 and 2) or 3
            table.insert(liste, z)
        end
    end
    dyn, cleDyn = liste, cle
    return liste
end

function pages.Invalider() dyn = nil end

-- ---------------------------------------------------------------------------
-- Trajet estime depuis le personnage
-- ---------------------------------------------------------------------------

local lieuxVus = {}
local function LieuDuDonneur(id)
    local vu = lieuxVus[id]
    if vu == nil then
        vu = NS.donjons.LieuDuDonneur(id) or false
        lieuxVus[id] = vu
    end
    return vu or nil
end

local function Monde(carte, x, y)
    local Li = S() and S().Lieux
    if not (Li and Li.Monde and carte) then return nil end
    local ok, wx, wy, inst = pcall(Li.Monde, carte, x, y)
    if ok and wx then return { wx = wx, wy = wy, inst = inst } end
    return nil
end

local function Ecart(a, b) return math.sqrt((a.wx - b.wx) ^ 2 + (a.wy - b.wy) ^ 2) end

-- Le point de la zone vise : le donneur a prendre le plus proche, dans la
-- zone meme (une quete de la zone peut se prendre en ville) ; sinon le
-- centre de la zone, ou l'entree du donjon.
local function Cible(z, ici)
    local meilleur, md
    for _, q in ipairs(z.quetes) do
        if q.etat == "prendre" and not q.gris then
            local lieu = LieuDuDonneur(q.id)
            local m = lieu and ZoneDeCarte(lieu.carte) == z.carte and Monde(lieu.carte, lieu.x, lieu.y)
            if m and m.inst == ici.inst then
                local d = Ecart(ici, m)
                if not md or d < md then meilleur, md = m, d end
            end
        end
    end
    if meilleur then return meilleur end
    if not z.carte then return nil end
    local e = z.donjon and NS.carte.EntreeDInstance and NS.carte.EntreeDInstance(z.carte)
    if type(e) == "table" and e.carte then return Monde(e.carte, e.x, e.y) end
    return Monde(z.carte, 0.5, 0.5)
end

-- Le temps d'un trajet : a pied, ou par deux vols connus si c'est plus court
-- (la regle du guidage).
local function Temps(a, b, vols)
    local d = Ecart(a, b)
    local t = d / VITESSE
    if #vols >= 2 and d > VOL_MIN then
        local va, da, vb, db
        for _, v in ipairs(vols) do
            local x, y = Ecart(a, v), Ecart(b, v)
            if not da or x < da then va, da = v, x end
            if not db or y < db then vb, db = v, y end
        end
        if va ~= vb then
            local tv = (da + db) / VITESSE + Ecart(va, vb) / VOL_VITESSE + T_VOL
            if tv < t then t = tv end
        end
    end
    return t
end

-- ---------------------------------------------------------------------------
-- Le modele des deux pages
-- ---------------------------------------------------------------------------

-- Rend { ici = zone ou { nom, vide = true } ou nil, continents = {
--   { carte, nom, zones = {...}, aPrendre, ici } } }. `ici` n'est que pour le
-- personnage connecte ; les temps de trajet aussi.
function pages.Modele(p)
    local zones = Calculer(p)
    local connecte = p.cle == NS.ClePersonnage()
    local Li = S() and S().Lieux
    local position = connecte and Li and Li.Ici and Li.Ici() or nil
    local ici = position and position.wx and { wx = position.wx, wy = position.wy, inst = position.continent } or nil
    local carteIci = connecte and NS.Appeler(NS.Lecture("C_Map.GetBestMapForUnit"), "player") or nil
    local zoneIci = carteIci and ZoneDeCarte(carteIci) or nil
    local continentIci = carteIci and ContinentDe(carteIci) or nil
    local nomIci = connecte and NS.Appeler(NS.Lecture("GetRealZoneText")) or nil
    local vols = {}
    if ici then
        for _, v in pairs(type(p.volsConnus) == "table" and p.volsConnus or {}) do
            local m = Monde(v.carte, v.x, v.y)
            if m and m.inst == ici.inst then table.insert(vols, m) end
        end
    end
    local res = { continents = {} }
    local parContinent = {}
    for _, z in ipairs(zones) do
        z.ici = connecte and ((zoneIci ~= nil and z.carte == zoneIci)
            or (zoneIci == nil and type(nomIci) == "string" and z.nom == nomIci)) or false
        z.temps = nil
        if ici then
            local c = Cible(z, ici)
            if c and c.inst == ici.inst then z.temps = Temps(ici, c, vols) end
        end
        if z.ici then
            res.ici = z
        else
            local cleC = z.continent or 0
            local c = parContinent[cleC]
            if not c then
                local info = z.continent and Info(z.continent)
                c = { carte = z.continent, nom = (info and info.name) or NS.L.ZONE_OTHER, zones = {}, aPrendre = 0,
                    ici = z.continent ~= nil and z.continent == continentIci }
                parContinent[cleC] = c
                table.insert(res.continents, c)
            end
            table.insert(c.zones, z)
            c.aPrendre = c.aPrendre + z.aPrendre
        end
    end
    if res.ici then
        local c = parContinent[res.ici.continent or 0]
        if c then c.aPrendre = c.aPrendre + res.ici.aPrendre end
    elseif connecte and type(nomIci) == "string" and nomIci ~= "" then
        res.ici = { nom = nomIci, vide = true, cle = "ici" }
    end
    -- Continents : le sien d'abord, puis par nom ("Autres" en dernier).
    table.sort(res.continents, function(a, b)
        if a.ici ~= b.ici then return a.ici end
        if (a.carte == nil) ~= (b.carte == nil) then return a.carte ~= nil end
        return a.nom < b.nom
    end)
    for _, c in ipairs(res.continents) do
        -- Par trajet : une zone lointaine ne passe jamais devant une proche.
        table.sort(c.zones, function(a, b)
            local ta, tb = a.temps or math.huge, b.temps or math.huge
            if ta ~= tb then return ta < tb end
            if a.niveau ~= b.niveau then return a.niveau < b.niveau end
            return a.nom < b.nom
        end)
    end
    return res
end

-- La zone d'une quete dans le modele (pour ouvrir la page sur elle).
function pages.ZoneDeQuete(p, id)
    for _, z in ipairs(Calculer(p)) do
        for _, q in ipairs(z.quetes) do if q.id == id then return z end end
    end
    return nil
end

-- Ou voir une quete sur la carte : { carte, x, y, nom } du donneur ; pour une
-- quete lancee par un objet, le monstre (ou objet du monde) le plus proche
-- qui le donne (nom = "objet : monstre"). nil si la base ne sait pas.
function pages.Lieu(id, p)
    local lieu = LieuDuDonneur(id)
    if lieu then return lieu end
    local debut = Lire("QuestDB", id, "startedBy")
    local objets = type(debut) == "table" and type(debut[3]) == "table" and debut[3] or {}
    if #objets == 0 then return nil end
    local Li = S() and S().Lieux
    local position = Li and Li.Ici and Li.Ici() or nil
    local ici = position and position.wx and { wx = position.wx, wy = position.wy, inst = position.continent } or nil
    local meilleur, md
    for _, objet in ipairs(objets) do
        local nomObjet = Lire("ItemDB", objet, "name") or ("#" .. objet)
        for _, source in ipairs({ { "npcDrops", "NpcDB" }, { "objectDrops", "ObjectDB" } }) do
            for _, ent in ipairs(Lire("ItemDB", objet, source[1]) or {}) do
                local nom = Lire(source[2], ent, "name")
                for zone, liste in pairs(Lire(source[2], ent, "spawns") or {}) do
                    local carte = NS.carte.CarteDeZone and NS.carte.CarteDeZone(zone)
                    for _, pt in ipairs(type(liste) == "table" and liste or {}) do
                        if carte and type(pt) == "table" and tonumber(pt[1]) and tonumber(pt[2]) and pt[1] >= 0 then
                            local l = { carte = carte, x = pt[1] / 100, y = pt[2] / 100,
                                nom = nomObjet .. " : " .. tostring(nom or "?") }
                            local d = 0
                            if ici then
                                local m = Monde(carte, l.x, l.y)
                                d = (m and m.inst == ici.inst) and Ecart(ici, m) or math.huge
                            end
                            if not md or d < md then meilleur, md = l, d end
                            if not ici then return meilleur end
                        end
                    end
                end
            end
        end
    end
    return meilleur
end
