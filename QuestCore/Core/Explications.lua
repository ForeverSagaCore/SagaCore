local _, NS = ...

-- Comment faire une quete de classe, de metier ou d'une suite remarquable :
-- ce que la base sait de chaque objectif (qui laisse l'objet et ou, dans
-- quel objet du monde, chez quel marchand, ou tuer, ou utiliser), et le
-- conseil ecrit a la main quand la base ne dit pas tout (Data/Conseils.lua :
-- purifier une gemme, attendre une forge, un rituel a plusieurs...).
-- Les autres quetes n'en ont pas : elles restent comme le journal du jeu.

NS.explications = {}
local X = NS.explications

local function Lire(entite, id, champ) return NS.ref.Lire(entite, id, champ) end
local function Liste(v) return type(v) == "table" and v or {} end

-- Une seule classe dans le masque : une quete de classe.
local function UneSeuleClasse(m)
    m = tonumber(m) or 0
    if m <= 0 then return false end
    while m % 2 == 0 do m = m / 2 end
    return m == 1
end

local remarquables
local function Remarquable(id)
    if not remarquables then
        remarquables = {}
        for _, s in ipairs(NS.remarquablesDonnees or {}) do
            for _, q in ipairs(s.ids or {}) do remarquables[q] = true end
        end
    end
    return remarquables[id] == true
end

-- Les quetes qui ont leur explication : classe, metier, suites remarquables.
function X.Concernee(id)
    id = tonumber(id)
    if not id then return false end
    if UneSeuleClasse(Lire("QuestDB", id, "requiredClasses")) then return true end
    local rs = Lire("QuestDB", id, "requiredSkill")
    if type(rs) == "table" and tonumber(rs[1]) then return true end
    return Remarquable(id) or (NS.conseilsQuetes and NS.conseilsQuetes[id] ~= nil) or false
end

-- Le conseil ecrit a la main, dans la langue du joueur (anglais a defaut).
function X.Conseil(id)
    local c = NS.conseilsQuetes and NS.conseilsQuetes[tonumber(id) or 0]
    if type(c) ~= "table" then return nil end
    return c[NS.langue or "enUS"] or c[GetLocale and GetLocale() or "enUS"] or c.enUS or c.frFR
end

-- La zone d'un PNJ ou d'un objet du monde, et son donjon s'il en est un.
local function ZoneDe(entite, idE)
    local z = tonumber(Lire(entite, idE, "zoneID"))
    if not z or z <= 0 then
        for zone in pairs(Liste(Lire(entite, idE, "spawns"))) do z = tonumber(zone) if z then break end end
    end
    if not z then return nil end
    local d = NS.donjons and NS.donjons.DeZone and NS.donjons.DeZone(z)
    if d and d.nom then return string.format(NS.L.EXPLAIN_DUNGEON, d.nom), true end
    local nom = NS.ref.NomDeZone and NS.ref.NomDeZone(z)
    return nom, false
end

-- « A, B, C et 4 autres (Zone, Zone) » pour une liste de PNJ ou d'objets.
local MAX_NOMS, MAX_ZONES = 3, 2
local function Qui(entite, ids)
    local noms, vus, zones, vz = {}, {}, {}, {}
    local enDonjon = {}
    for _, idE in ipairs(ids) do
        local nom = Lire(entite, idE, "name")
        if type(nom) == "string" and not vus[nom] then vus[nom] = true table.insert(noms, nom) end
        local z, donjon = ZoneDe(entite, idE)
        if z and not vz[z] then
            vz[z] = true
            -- Les donjons d'abord : c'est la que tout se joue.
            if donjon then table.insert(enDonjon, z) else table.insert(zones, z) end
        end
    end
    if #noms == 0 then return nil end
    for i = #enDonjon, 1, -1 do table.insert(zones, 1, enDonjon[i]) end
    local montres = {}
    for i = 1, math.min(MAX_NOMS, #noms) do montres[i] = noms[i] end
    local texte = table.concat(montres, ", ")
    if #noms > MAX_NOMS then texte = texte .. " " .. string.format(NS.L.EXPLAIN_MORE, #noms - MAX_NOMS) end
    if #zones > 0 then
        local zm = {}
        for i = 1, math.min(MAX_ZONES, #zones) do zm[i] = zones[i] end
        texte = texte .. " (" .. table.concat(zm, ", ") .. (#zones > MAX_ZONES and ", ..." or "") .. ")"
    end
    return texte
end

-- D'ou vient un objet : laisse par des creatures, dans un objet du monde,
-- chez un marchand, dans un autre objet ; sinon nil.
local function SourceDObjet(objet)
    local pnj = Liste(Lire("ItemDB", objet, "npcDrops"))
    local obj = Liste(Lire("ItemDB", objet, "objectDrops"))
    local vendeurs = Liste(Lire("ItemDB", objet, "vendors"))
    local dans = Liste(Lire("ItemDB", objet, "itemDrops"))
    local L = NS.L
    local morceaux = {}
    if #pnj > 0 then local t = Qui("NpcDB", pnj) if t then table.insert(morceaux, string.format(L.EXPLAIN_DROP, t)) end end
    if #obj > 0 then local t = Qui("ObjectDB", obj) if t then table.insert(morceaux, string.format(L.EXPLAIN_IN_OBJECT, t)) end end
    if #vendeurs > 0 then local t = Qui("NpcDB", vendeurs) if t then table.insert(morceaux, string.format(L.EXPLAIN_VENDOR, t)) end end
    if #dans > 0 then
        local noms = {}
        for _, i in ipairs(dans) do local n = Lire("ItemDB", i, "name") if n and #noms < MAX_NOMS then table.insert(noms, n) end end
        if #noms > 0 then table.insert(morceaux, string.format(L.EXPLAIN_IN_OBJECT, table.concat(noms, ", "))) end
    end
    -- Sinon : la recompense d'une autre quete (souvent l'etape d'avant).
    if #morceaux == 0 then
        local noms = {}
        for _, q in ipairs(Liste(Lire("ItemDB", objet, "questRewards"))) do
            local n = NS.ref.NomDeQuete and NS.ref.NomDeQuete(q) or Lire("QuestDB", q, "name")
            if n and #noms < 2 then table.insert(noms, "« " .. n .. " »") end
        end
        if #noms > 0 then table.insert(morceaux, string.format(L.EXPLAIN_REWARD, table.concat(noms, ", "))) end
    end
    if #morceaux == 0 then return nil end
    return table.concat(morceaux, " ; ")
end
X.SourceDObjet = function(objet)
    objet = tonumber(objet)
    if not objet then return nil end
    local ok, t = pcall(SourceDObjet, objet)
    return ok and t or nil
end

-- Les lignes « comment faire » d'une quete, dans l'ordre : le conseil, puis
-- un objectif par ligne. Rend {} pour une quete qui n'est pas concernee.
local cache = {}
function X.Lignes(id)
    id = tonumber(id)
    if not id or not X.Concernee(id) then return {} end
    if cache[id] then return cache[id] end
    local L = NS.L
    local lignes = {}
    local conseil = X.Conseil(id)
    if conseil then table.insert(lignes, { texte = conseil, conseil = true }) end
    -- L'objet remis au depart (a utiliser) : ce qu'on en fait est dans les
    -- objectifs du jeu ; on dit seulement qu'on l'a deja.
    local depart = tonumber(Lire("QuestDB", id, "sourceItemId"))
    if depart and depart > 0 then
        local n = Lire("ItemDB", depart, "name")
        if n then table.insert(lignes, { texte = string.format(L.EXPLAIN_GIVEN, n) }) end
    end
    local o = Liste(Lire("QuestDB", id, "objectives"))
    for _, c in ipairs(Liste(o[1])) do
        local pnj = type(c) == "table" and tonumber(c[1])
        local nom = pnj and Lire("NpcDB", pnj, "name")
        if nom then
            local z = ZoneDe("NpcDB", pnj)
            table.insert(lignes, { texte = z and string.format(L.EXPLAIN_KILL, nom, z) or nom })
        end
    end
    for _, c in ipairs(Liste(o[2])) do
        local ob = type(c) == "table" and tonumber(c[1])
        local nom = ob and Lire("ObjectDB", ob, "name")
        if nom then
            local z = ZoneDe("ObjectDB", ob)
            table.insert(lignes, { texte = z and string.format(L.EXPLAIN_USE, nom, z) or nom })
        end
    end
    for _, c in ipairs(Liste(o[3])) do
        local objet = type(c) == "table" and tonumber(c[1])
        local nom = objet and Lire("ItemDB", objet, "name")
        if nom and objet ~= depart then
            local src = SourceDObjet(objet)
            table.insert(lignes, { texte = string.format(L.EXPLAIN_ITEM, nom, src or L.EXPLAIN_NO_SOURCE), inconnu = src == nil })
        end
    end
    -- Ou la rendre, toujours (le receveur n'est pas toujours le donneur).
    local fin = NS.ref.Receveurs(id)
    if fin[1] then table.insert(lignes, { texte = string.format(L.TRACK_TURN_IN, fin[1]), rendu = true }) end
    -- Une liste vide tant que la base se charge : on ne la garde pas.
    if #lignes > 0 then cache[id] = lignes end
    return lignes
end

function X.Invalider() cache = {} end

-- Le bloc « Comment faire » d'une infobulle.
function X.Infobulle(tt, id)
    local lignes = X.Lignes(id)
    if #lignes == 0 then return end
    tt:AddLine(" ")
    tt:AddLine(NS.L.EXPLAIN_TITLE, 1, 0.82, 0)
    for _, l in ipairs(lignes) do
        if l.conseil then tt:AddLine(l.texte, 1, 1, 1, true)
        elseif l.rendu then tt:AddLine(l.texte, 0.31, 0.82, 0.41, true)
        else tt:AddLine(l.texte, 0.8, 0.8, 0.8, true) end
    end
end
