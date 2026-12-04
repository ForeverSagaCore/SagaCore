local _, NS = ...

-- Le code d'agenda SCAL1 : le meme texte court ecrit par l'app iPhone, la
-- page web et CalendarCore, pour faire passer l'agenda d'un cote a l'autre
-- sans serveur. Il n'est jamais execute : il est decoupe, chaque champ est
-- verifie, et tout ce qui ne va pas est refuse.
--
--   SCAL1:<somme>:<activite>;<activite>;...
--   somme    : Adler-32 de ce qui suit le deuxieme « : », 8 chiffres hexa.
--   activite : 9 champs separes par des virgules :
--     id (32 hexa), modifie (secondes), date (secondes), duree (minutes),
--     type (craft, farming, metier, zone, quetes), drapeaux (f : faite,
--     s : supprimee), perso (« Nom - Royaume »), cible (zone:12, quete:176,
--     objet:2447, metier:171 ou vide), detail (le titre montre).
--   Dans perso, cible et detail, % , ; : | l'espace et les caracteres de
--   controle s'ecrivent %XX (hexa). Les blancs du code sont ignores : un
--   code coupe en plusieurs lignes reste bon.

NS.code = {}
local C = NS.code

C.PREFIXE = "SCAL1"
C.MAX_LONGUEUR = 40000
C.MAX_ACTIVITES = 300
C.TYPES = { craft = true, farming = true, metier = true, zone = true, quetes = true }
local CIBLES = { zone = true, quete = true, objet = true, metier = true }

function C.Somme(s)
    local a, b = 1, 0
    for i = 1, #s do
        a = (a + string.byte(s, i)) % 65521
        b = (b + a) % 65521
    end
    return string.format("%08x", b * 65536 + a)
end

local function Coder(s)
    return (string.gsub(tostring(s or ""), "[%%,;:|%s%c]", function(c) return string.format("%%%02X", string.byte(c)) end))
end

-- Le texte decode ne garde ni barre verticale (codes de couleur et liens du
-- jeu) ni caractere de controle.
local function Decoder(s)
    local t = string.gsub(s, "%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end)
    t = string.gsub(t, "|", "/")
    t = string.gsub(t, "%c", " ")
    return t
end

local function Entier(s, mini, maxi)
    if type(s) ~= "string" or not string.match(s, "^%d+$") then return nil end
    local n = tonumber(s)
    if not n or n < mini or n > maxi then return nil end
    return n
end

-- Une activite de l'agenda (table) en un morceau de code.
local function Morceau(a)
    local drapeaux = (a.faite and "f" or "") .. (a.supprimee and "s" or "")
    return table.concat({
        a.id, string.format("%d", a.modifie or 0), string.format("%d", a.date or 0), string.format("%d", a.duree or 60),
        a.type, drapeaux, Coder(a.perso), Coder(a.cible), Coder(a.detail),
    }, ",") .. (((tonumber(a.objectif) or 0) > 0) and ("," .. string.format("%d", a.objectif)) or "")
end

-- Toutes les activites en un code (ordre par date).
function C.Encoder(liste)
    local morceaux = {}
    for _, a in ipairs(liste or {}) do
        if type(a) == "table" and type(a.id) == "string" and C.TYPES[a.type] then table.insert(morceaux, Morceau(a)) end
    end
    local corps = table.concat(morceaux, ";")
    return C.PREFIXE .. ":" .. C.Somme(corps) .. ":" .. corps
end

-- Le code en liste d'activites. Rend nil et la raison si le code est refuse.
function C.Decoder(code)
    if type(code) ~= "string" then return nil, "vide" end
    code = string.gsub(code, "%s", "")
    if code == "" then return nil, "vide" end
    if #code > C.MAX_LONGUEUR then return nil, "trop long" end
    local prefixe, somme, corps = string.match(code, "^(SCAL%d+):(%x%x%x%x%x%x%x%x):(.*)$")
    if not prefixe then return nil, "pas un code SCAL1" end
    if prefixe ~= C.PREFIXE then return nil, "version inconnue" end
    if string.lower(somme) ~= C.Somme(corps) then return nil, "code abime (somme fausse)" end
    local liste = {}
    if corps == "" then return liste, nil, somme end
    for morceau in string.gmatch(corps .. ";", "([^;]*);") do
        if #liste >= C.MAX_ACTIVITES then return nil, "trop d'activites" end
        local champs = {}
        for v in string.gmatch(morceau .. ",", "([^,]*),") do table.insert(champs, v) end
        -- 9 champs, ou 10 avec l'objectif (rang vise ou quantite).
        if #champs ~= 9 and #champs ~= 10 then return nil, "activite mal formee" end
        local id = string.lower(champs[1])
        if not string.match(id, "^" .. string.rep("%x", 32) .. "$") then return nil, "identifiant invalide" end
        local modifie = Entier(champs[2], 0, 4102444800)
        local date = Entier(champs[3], 946684800, 4102444800)
        local duree = Entier(champs[4], 0, 1440)
        if not (modifie and date and duree) then return nil, "date ou duree invalide" end
        local genre = champs[5]
        if not C.TYPES[genre] then return nil, "type inconnu" end
        local drapeaux = champs[6]
        if not string.match(drapeaux, "^[fs]*$") then return nil, "drapeaux invalides" end
        local perso, cible, detail = Decoder(champs[7]), Decoder(champs[8]), Decoder(champs[9])
        if #perso > 100 or #detail > 160 then return nil, "texte trop long" end
        if cible ~= "" then
            local sorte, n = string.match(cible, "^(%a+):(%d+)$")
            if not (sorte and CIBLES[sorte] and tonumber(n)) then cible = "" end
        end
        table.insert(liste, {
            id = id, modifie = modifie, date = date, duree = duree, type = genre,
            faite = string.find(drapeaux, "f", 1, true) ~= nil,
            supprimee = string.find(drapeaux, "s", 1, true) ~= nil,
            perso = perso, cible = cible, detail = detail,
            objectif = champs[10] and Entier(champs[10], 0, 999999) or nil,
        })
    end
    return liste, nil, string.lower(somme)
end
