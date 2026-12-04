local _, NS = ...

-- L'agenda dans le jeu : la copie des activites preparees hors du jeu, et ce
-- que le joueur coche « Fait » ici. Chaque activite garde sa date de
-- derniere modification : entre le jeu, l'app et la page web, la plus
-- recente gagne. Une suppression est retenue 60 jours, puis oubliee.
--
--   CalendarCoreDB.agenda[id] = { modifie, date, duree, type, faite,
--     supprimee, perso, cible, detail, objectif }
--   objectif : le rang vise (craft, monter un metier) ou la quantite (farming).
--   CalendarCoreDB.imports[somme] = date : les codes deja appliques.

NS.agenda = {}
local A = NS.agenda
local T = NS.T

local OUBLI = 60 * 24 * 3600

local function Maintenant() return NS.Appeler(time) or 0 end

function A.Base()
    CalendarCoreDB = type(CalendarCoreDB) == "table" and CalendarCoreDB or {}
    local d = CalendarCoreDB
    d.agenda = type(d.agenda) == "table" and d.agenda or {}
    d.imports = type(d.imports) == "table" and d.imports or {}
    d.reglages = type(d.reglages) == "table" and d.reglages or {}
    return d
end

function A.Reglages() return A.Base().reglages end

-- Fusionne une liste d'activites (venue d'un code). Rend le nombre
-- d'ajoutees, de changees et de supprimees.
function A.Fusionner(liste)
    local d = A.Base()
    local ajoutees, changees, supprimees = 0, 0, 0
    for _, a in ipairs(liste or {}) do
        local deja = d.agenda[a.id]
        if not deja or (tonumber(a.modifie) or 0) > (tonumber(deja.modifie) or 0) then
            if not deja then
                if not a.supprimee then ajoutees = ajoutees + 1 end
            elseif a.supprimee and not deja.supprimee then
                supprimees = supprimees + 1
            else
                changees = changees + 1
            end
            d.agenda[a.id] = {
                modifie = a.modifie, date = a.date, duree = a.duree, type = a.type,
                faite = a.faite and true or nil, supprimee = a.supprimee and true or nil,
                perso = a.perso, cible = a.cible, detail = a.detail,
                objectif = ((tonumber(a.objectif) or 0) > 0) and a.objectif or nil,
            }
        end
    end
    A.Oublier()
    return ajoutees, changees, supprimees
end

-- Les vieilles suppressions et les activites passees depuis plus de 60
-- jours s'oublient.
function A.Oublier()
    local d = A.Base()
    local maintenant = Maintenant()
    for id, a in pairs(d.agenda) do
        if type(a) ~= "table" then
            d.agenda[id] = nil
        elseif a.supprimee and maintenant - (tonumber(a.modifie) or 0) > OUBLI then
            d.agenda[id] = nil
        elseif maintenant - (tonumber(a.date) or 0) > OUBLI then
            d.agenda[id] = nil
        end
    end
    for somme, quand in pairs(d.imports) do
        if maintenant - (tonumber(quand) or 0) > OUBLI then d.imports[somme] = nil end
    end
end

-- Importe un code SCAL1. Rend vrai et un message pour le joueur.
function A.Importer(code)
    local liste, souci, somme = NS.code.Decoder(code)
    if not liste then
        local RAISONS = {
            ["vide"] = T("aucun code collé.", "no code pasted."),
            ["trop long"] = T("le code est trop long.", "the code is too long."),
            ["pas un code SCAL1"] = T("ce n'est pas un code d'agenda (il commence par SCAL1).", "this is not a schedule code (it starts with SCAL1)."),
            ["version inconnue"] = T("ce code vient d'une version plus récente : mettez CalendarCore à jour.", "this code comes from a newer version : update CalendarCore."),
            ["code abime (somme fausse)"] = T("le code est incomplet ou abîmé, copiez-le à nouveau en entier.", "the code is incomplete or damaged, copy it again in full."),
        }
        return false, T("Code refusé : ", "Code refused : ") .. (RAISONS[souci] or T("une activité est mal formée.", "an activity is malformed."))
    end
    local d = A.Base()
    local deja = somme and d.imports[somme]
    local plus, change, moins = A.Fusionner(liste)
    if somme then d.imports[somme] = Maintenant() end
    if deja and plus + change + moins == 0 then
        return true, T("Ce code était déjà importé : rien n'a changé.", "This code was already imported : nothing changed.")
    end
    return true, string.format(T("Importé : %d ajoutée(s), %d modifiée(s), %d supprimée(s).",
        "Imported : %d added, %d changed, %d removed."), plus, change, moins)
end

-- Toutes les activites visibles, triees par date.
function A.Liste()
    local l = {}
    for id, a in pairs(A.Base().agenda) do
        if type(a) == "table" and not a.supprimee then
            local c = {}
            for k, v in pairs(a) do c[k] = v end
            c.id = id
            table.insert(l, c)
        end
    end
    table.sort(l, function(x, y)
        if (x.date or 0) ~= (y.date or 0) then return (x.date or 0) < (y.date or 0) end
        return x.id < y.id
    end)
    return l
end

-- Le code de tout l'agenda, suppressions comprises (pour qu'elles passent
-- aussi de l'autre cote).
function A.Code()
    local l = {}
    for id, a in pairs(A.Base().agenda) do
        if type(a) == "table" then
            local c = {}
            for k, v in pairs(a) do c[k] = v end
            c.id = id
            table.insert(l, c)
        end
    end
    table.sort(l, function(x, y) return (x.date or 0) < (y.date or 0) end)
    return NS.code.Encoder(l)
end

-- Coche ou decoche « Fait ».
function A.Basculer(id)
    local a = A.Base().agenda[id]
    if type(a) ~= "table" then return end
    a.faite = (not a.faite) and true or nil
    a.modifie = Maintenant()
end

-- Debut du jour local (minuit) d'une date en secondes.
function A.DebutDuJour(t)
    local d = date("*t", t)
    d.hour, d.min, d.sec = 0, 0, 0
    return time(d)
end

-- Les activites de la periode [debut, fin[ .
function A.Entre(debut, fin)
    local l = {}
    for _, a in ipairs(A.Liste()) do
        if (a.date or 0) >= debut and (a.date or 0) < fin then table.insert(l, a) end
    end
    return l
end
