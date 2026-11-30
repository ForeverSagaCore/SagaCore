local _, NS = ...

-- Suites remarquables : les suites de quetes hors du commun de la liste
-- Data/Remarquables.lua (sac de couchage, cles, mascottes...), pour le
-- personnage connecte. Meme forme et memes etats que Classe et metiers
-- (Core/ClasseMetiers.lua), dont on reprend tout : les etapes, l'etat de
-- chaque quete et sa raison, les comptes, ce que le guidage vise. Le suivi
-- en fait un onglet de l'itineraire ; le guidage le type "classeMetiers"
-- avec quoi = "remarquables". Lecture seule : rien n'est jamais appele qui
-- agisse.
--
-- Suivi par defaut ; « Ne plus suivre » le retire pour ce personnage
-- (QuestCoreDB.permanents[personnage].remarquables = false).

NS.remarquables = {}
local R = NS.remarquables
local L = NS.L

local function CM() return NS.classeMetiers end
local function S() return NS.suite or _G.CoreSuite end
local function Lire(...) return NS.ref.Lire(...) end

-- Suivi par defaut : seul un « Ne plus suivre » du joueur le retire.
function R.Suivi()
    local f = CM().Fiche(false)
    return not (f and f.remarquables == false)
end

local cache
function R.Invalider() cache = nil end

-- quoi : ignore (meme forme d'appel que Classe et metiers).
function R.Suivre(_, oui)
    local f = CM().Fiche(true)
    if f then
        if oui then f.remarquables = nil else f.remarquables = false end
    end
    if not oui then
        local g = NS.guidage
        if g and g.EstActif and g.EstActif("classeMetiers", { quoi = "remarquables" }) then pcall(S().Arreter, "joueur") end
    end
    cache = nil
    CM().Rafraichir()
    return R.Suivi()
end

-- Le niveau requis le plus bas d'une suite : son rang dans la liste.
local function NiveauDe(ids)
    local n
    for _, id in ipairs(ids) do
        local r = tonumber(Lire("QuestDB", id, "requiredLevel")) or 0
        if not n or r < n then n = r end
    end
    return n or 0
end

-- Tout, comme CM.Tout : { sections = { { cle = "remarquables", titre, vide,
-- chaines = { { titre, pourquoi, cle, etapes, faites, total, finie } } } },
-- maintenant, fait, total, attendre }. Les suites par niveau. Gardee une
-- seconde (le suivi se redessine souvent).
function R.Tout(moi)
    if not moi then return { sections = {}, maintenant = 0, fait = 0, total = 0 } end
    local t = (GetTime and GetTime()) or 0
    if cache and cache.moi == moi and t - cache.t < 1 and t >= cache.t then return cache.r end
    local r = { sections = {}, maintenant = 0, fait = 0, total = 0, metiers = {} }
    if R.Suivi() then
        local s = { cle = "remarquables", titre = L.NOTABLE_TITLE, chaines = {} }
        local base = _G.QuestDB
        if not (type(base) == "table" and base.Get) then
            s.vide = L.NO_DB
        else
            local liste = {}
            for _, d in ipairs(NS.remarquablesDonnees or {}) do
                -- Ses quetes : celles que la base connait, pour ce personnage.
                local connues = {}
                for _, id in ipairs(d.ids or {}) do
                    if Lire("QuestDB", id, "name") then table.insert(connues, id) end
                end
                local ids = CM().Miennes(moi, connues)
                if #ids > 0 then
                    local premiere = ids[1]
                    for _, id in ipairs(ids) do premiere = math.min(premiere, id) end
                    table.insert(liste, { cle = "r:" .. d.cle, ids = ids, niveau = NiveauDe(ids), premiere = premiere,
                        titre = L["NOTABLE_" .. d.cle], pourquoi = L["NOTABLE_" .. d.cle .. "_WHY"] })
                end
            end
            s.chaines = CM().Chaines(moi, liste, {})
            if #s.chaines == 0 then s.vide = L.NOTABLE_NONE end
        end
        table.insert(r.sections, s)
    end
    CM().Totaliser(r)
    cache = { moi = moi, t = t, r = r }
    return r
end

-- Pour le guidage, comme CM.AGuider : les quetes a viser maintenant.
function R.AGuider(moi)
    return CM().Viser(moi, R.Tout(moi))
end

-- Le suivi se tient a jour : une quete prise, rendue, un niveau.
do
    local f = CreateFrame("Frame")
    for _, ev in ipairs({ "QUEST_ACCEPTED", "QUEST_TURNED_IN", "QUEST_REMOVED", "PLAYER_LEVEL_UP" }) do
        pcall(f.RegisterEvent, f, ev)
    end
    f:SetScript("OnEvent", function() cache = nil end)
end
