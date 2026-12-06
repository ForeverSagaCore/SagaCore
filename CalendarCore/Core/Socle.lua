local _, NS = ...

-- Socle de CalendarCore : ce que le socle de la suite (Suite.lua, Charte.lua)
-- attend de chaque add-on. CalendarCore peut ainsi vivre seul, avec la meme
-- fenetre et les memes reglages que la suite complete.

NS.VERSION = "0.1.0"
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
        local S = _G.CoreSuite if S and S.Signaler then pcall(S.Signaler, "CalendarCore", "appel", r[2]) end
        return nil
    end
    return unpack(r, 2, 15)
end

function NS.Dire(texte)
    -- Le nom de l'add-on a la couleur de sa famille (Suite.Signe).
    local S = _G.CoreSuite
    local signe = (S and S.Signe and S.Signe("CalendarCore")) or "|cff9aa4b3CalendarCore|r"
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(signe .. " " .. tostring(texte)) end
end

-- "Nom - Royaume", la meme cle que les autres add-ons de la suite.
function NS.ClePersonnage()
    local nom = NS.Appeler(UnitName, "player")
    local royaume = NS.Appeler(_G.SagaCoreRoyaume or GetRealmName)
    if type(nom) ~= "string" or nom == "" or nom == _G.UNKNOWNOBJECT then return nil end
    if type(royaume) ~= "string" or royaume == "" then return nil end
    return nom .. " - " .. royaume
end

function base.ReglagesGeneraux()
    CalendarCoreDB = type(CalendarCoreDB) == "table" and CalendarCoreDB or {}
    CalendarCoreDB.general = type(CalendarCoreDB.general) == "table" and CalendarCoreDB.general or {}
    return CalendarCoreDB.general
end

function base.NoterIncident(quoi, souci)
    local S = _G.CoreSuite if S and S.Signaler then pcall(S.Signaler, "CalendarCore", quoi, souci) end
    CalendarCoreDB = type(CalendarCoreDB) == "table" and CalendarCoreDB or {}
    CalendarCoreDB.incidents = type(CalendarCoreDB.incidents) == "table" and CalendarCoreDB.incidents or {}
    local l = CalendarCoreDB.incidents
    table.insert(l, { quoi = quoi, souci = tostring(souci), quand = NS.Appeler(time) })
    while #l > 30 do table.remove(l, 1) end
end
