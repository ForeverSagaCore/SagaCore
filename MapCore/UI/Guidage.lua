local _, NS = ...

-- Guidage de MapCore : le catalogue de ses objectifs, declare au moteur de la
-- suite (Core/Suite.lua).
--   tournee {}                         la tournee de recolte, en boucle :
--                                      seul le joueur l'arrete ;
--   service { carte, x, y, nom }       un point de la carte, atteint a
--                                      l'arrivee.

local function S() return NS.suite or _G.CoreSuite end
local page = NS.pageCarte

local TYPES = {}

TYPES.tournee = {
    icone = "Interface\\Icons\\INV_Misc_Map_01",
    AideClic = function() return NS.L and NS.L.FARM_CLICK end,
    Libelle = function()
        local t = page.Tournee()
        local info = t.carte and NS.Appeler(NS.Lecture("C_Map.GetMapInfo"), t.carte)
        local titre = NS.L and NS.L.FARM_TITLE or "?"
        if type(info) == "table" and info.name then return titre .. " (" .. info.name .. ")" end
        return titre
    end,
    Preparer = function(p, etat)
        local t = page.Tournee()
        if not t.carte or #t.points == 0 then return false end
        etat.faits, etat.chaine = {}, {}
        return true
    end,
    Etapes = function(p, etat)
        etat.faits = type(etat.faits) == "table" and etat.faits or {}
        local t = page.Tournee()
        if not t.carte or #t.points == 0 then return nil, "inconnu" end
        local Lx = S().Lieux
        local ici = Lx.Ici()
        -- Passer pres d'un lieu le compte comme visite, dans n'importe quel
        -- ordre : la tournee se recalcule depuis la ou l'on est.
        if ici and ici.wx then
            for _, pt in ipairs(t.points) do
                local cle = page.CleLieu(pt)
                if not page.LieuRecent(cle) then
                    local wx, wy = Lx.Monde(t.carte, pt.x, pt.y)
                    if wx and math.sqrt((wx - ici.wx) ^ 2 + (wy - ici.wy) ^ 2) < 15 then etat.faits[cle] = GetTime() end
                end
            end
        end
        -- Les lieux visites il y a peu ; une fois repousses, ils reviennent
        -- d'eux-memes dans la tournee.
        local fait = 0
        for _, pt in ipairs(t.points) do if page.LieuRecent(page.CleLieu(pt)) then fait = fait + 1 end end
        local cc = _G.CraftCoreAPI
        local ordre = {}
        for _, q in ipairs((page.OrdreTournee())) do
            local nom = cc and cc.Objet and cc.Objet(q.objet)
            table.insert(ordre, { carte = q.carte, x = q.x, y = q.y, wx = q.wx, wy = q.wy, cle = q.cle,
                qui = nom, titre = NS.L and NS.L.FARM_TITLE })
        end
        if #ordre == 0 then return nil, "inconnu" end
        return ordre, nil, nil, { fait = fait, total = #t.points }
    end,
    Arrivee = function(p, etat, etape)
        etat.faits = type(etat.faits) == "table" and etat.faits or {}
        if etape and etape.cle then etat.faits[etape.cle] = GetTime() end
        pcall(page.Rendre)
        return "suivante"
    end,
    Clic = function() if NS.fenetre and NS.fenetre.Basculer then NS.fenetre.Basculer() end end,
    Fin = function() pcall(page.Rendre) end,
}

TYPES.service = (function()
    local t = S().TypePoint({
        icone = "Interface\\Icons\\INV_Misc_Map_01",
        Clic = function() if NS.fenetre and NS.fenetre.Basculer then NS.fenetre.Basculer() end end,
        Fin = function() pcall(page.Rendre) end,
    })
    local Etapes = t.Etapes
    t.Etapes = function(p, etat)
        local e = Etapes(p, etat)
        -- Rien a nommer si le type de point n'a pas rendu d'etape.
        if type(e) == "table" and type(e[1]) == "table" then
            e[1].titre = NS.L and NS.L.GO_TITLE or p.nom
            e[1].guidage = p.nom
        end
        return e
    end
    return t
end)()

S().DeclarerObjectifs("MapCore", TYPES)
