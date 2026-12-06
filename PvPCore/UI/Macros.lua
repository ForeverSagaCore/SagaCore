local _, NS = ...

-- La page Macros : des macros toutes faites pour chaque champ de bataille,
-- annonces d'inc par lieu et appels d'objectif. Le joueur choisit l'annonce
-- de chaque lieu dans une liste, puis "Creer" : la macro du jeu est creee
-- (hors combat), dans le compte ou ce personnage, la place restante comptee.
-- Les lignes sont disposees a chaque affichage, comme les rubriques.

NS.pageMacros = {}
local M = NS.pageMacros
local T = NS.T

local BATAILLES = {
    { cle = "goulet", fr = "Goulet des Chanteguerres", en = "Warsong Gulch" },
    { cle = "arathi", fr = "Bassin Arathi", en = "Arathi Basin" },
    { cle = "alterac", fr = "Vallée d'Alterac", en = "Alterac Valley" },
}

function M.Reglages()
    PvPCoreDB = type(PvPCoreDB) == "table" and PvPCoreDB or {}
    PvPCoreDB.macros = type(PvPCoreDB.macros) == "table" and PvPCoreDB.macros or {}
    local r = PvPCoreDB.macros
    r.variantes = type(r.variantes) == "table" and r.variantes or {}
    if r.ou ~= "perso" then r.ou = "compte" end
    return r
end

local function Rendre()
    local w = NS.fenetre and NS.fenetre.w
    if w and w.Rendre then w.Rendre() end
end

-- Les variantes proposees pour un lieu de ce champ de bataille.
local function OptionsVariantes(quel)
    return function()
        local o = {}
        for _, v in ipairs(NS.annonces.VARIANTES) do
            if not v.goulet or quel == "goulet" then table.insert(o, { v.cle, NS.annonces.LibelleVariante(v.cle) }) end
        end
        return o
    end
end

-- Les controles d'une ligne (etat, liste, bouton) tiennent dans cette
-- largeur depuis le bord droit : le libelle s'arrete avant.
local CONTROLES = 440

-- Une ligne du gabarit des zones (NS.fenetre.LigneDeZone) : libelle a
-- gauche ; a droite, l'etat, la liste de l'annonce et le bouton.
local function Ligne(page, i)
    local l = NS.fenetre.LigneDeZone(page, i)
    if l.bouton then return l end
    -- La liste d'abord : a la manette, la liste puis le bouton.
    local S = _G.CoreSuite
    l.liste = S.ListeDeroulante(l, function() return l.options and l.options() or {} end,
        function() return l.variante end,
        function(v)
            if not l.cleVariante then return end
            M.Reglages().variantes[l.cleVariante] = v
            -- La macro deja creee pour ce lieu suit l'annonce choisie : la
            -- meme macro est mise a jour, jamais une seconde.
            local A = NS.annonces
            if l.quel and l.m and A.Existe(l.m) then
                for _, m in ipairs(A.Catalogue(l.quel, M.Reglages().variantes)) do
                    if m.cle == l.m.cle then
                        local ok, raison = A.CreerMacro(m, M.Reglages().ou == "perso")
                        if not ok and raison then NS.Dire(raison) end
                    end
                end
            end
        end,
        Rendre, function(o) table.insert(page.focus, o) end)
    table.insert(page.controles, l.liste)
    l.bouton = page.O.Bouton(l, 90, function()
        local m = l.m
        if not m then return end
        local A = NS.annonces
        if A.Existe(m) then
            local ok, raison = A.SupprimerMacro(m)
            if not ok and raison then NS.Dire(raison) end
        else
            local ok, raison = A.CreerMacro(m, M.Reglages().ou == "perso")
            if ok then NS.Dire(string.format(T("Macro « %s » créée : fenêtre Macros du jeu (/macro).", "Macro \"%s\" created : game Macros window (/macro)."), m.nom))
            elseif raison then NS.Dire(raison) end
        end
    end)
    l.bouton:SetPoint("RIGHT", l, "RIGHT", page.O.DROITE, 0)
    l.liste:SetPoint("RIGHT", l.bouton, "LEFT", -8, 0)
    l.etat = l:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    l.etat:SetWordWrap(false)
    return l
end

function M.Page()
    return { cle = "macros", icone = "Interface\\Icons\\Ability_Warrior_BattleShout",
        libelle = function() return T("Macros", "Macros") end,
        construire = function(page, O)
            page.t1 = O.Section()
            page.intro = O.Detail(NS.fenetre.DETAIL)
            page.intro:SetWordWrap(false)
            page.sReglages = O.Section()
            page.rOu = O.Rangee()
            O.Liste(page.rOu, function() return { { "compte", T("Le compte", "The account") }, { "perso", T("Ce personnage", "This character") } } end,
                function() return M.Reglages().ou end, function(v) M.Reglages().ou = v end)
            page.rPlace = O.Rangee()
            page.place = page.rPlace:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            page.place:SetPoint("RIGHT", page.rPlace, "RIGHT", O.DROITE, 0)
            page.rCanal = O.Rangee()
            page.canal = page.rCanal:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            page.canal:SetPoint("RIGHT", page.rCanal, "RIGHT", O.DROITE, 0)
            page.dRaccourcis = O.Detail(NS.fenetre.DETAIL)
            page.dRaccourcis:SetWordWrap(false)
            page.zone = CreateFrame("Frame", nil, page.cadre)
            page.zone:SetSize(O.LARGEUR - 10, 10)
            O.Placer(page.zone, 1, 12)
            page.yZone = page.y - 1
            page.titres, page.lignes, page.details = {}, {}, {}
        end,
        rendre = function(page)
            local A = NS.annonces
            page.t1:SetText(T("Macros toutes faites", "Ready-made macros"))
            page.intro:SetText(T("Choisissez l'annonce de chaque lieu, puis « Créer » : la macro écrit sur le canal du champ de bataille.",
                "Pick the call for each place, then \"Create\" : the macro writes in the battleground channel."))
            page.sReglages:SetText(T("Création", "Creation"))
            page.rOu.nom:SetText(T("Créer les macros dans", "Create macros in"))
            local compte, mc, perso, mp = A.Place()
            page.rPlace.nom:SetText(T("Place utilisée", "Room used"))
            page.place:SetText(string.format(T("Compte %d / %d  ·  Personnage %d / %d", "Account %d / %d  ·  Character %d / %d"), compte, mc, perso, mp))
            page.rCanal.nom:SetText(T("Canal des annonces", "Channel for calls"))
            page.canal:SetText(A.CommandeCanal())
            page.dRaccourcis:SetText(T("Raccourcis (Options, Raccourcis, PvPCore) : Inc 1, 2, 3, 5+ et dégagé au lieu le plus proche, cibler le porteur.",
                "Key bindings (Options, Key Bindings, PvPCore) : Inc 1, 2, 3, 5+ and clear at the nearest place, target the carrier."))
            for _, t in ipairs(page.titres) do t.fs:Hide() t.filet:Hide() end
            for _, d in ipairs(page.details) do d:Hide() end
            for _, l in ipairs(page.lignes) do l:Hide() end
            local F = NS.fenetre
            local reglages = M.Reglages()
            local y, nT, nL, nD = 0, 0, 0, 0
            for _, b in ipairs(BATAILLES) do
                nT = nT + 1
                y = F.TitreDeZone(page, nT, y, T(b.fr, b.en))
                if b.cle == "alterac" and #NS.bataille.LieuxConnus(NS.bataille.CARTES.alterac) == 0 then
                    nD = nD + 1
                    y = F.DetailDeZone(page, nD, y, T("Entrez une fois dans la Vallée d'Alterac : ses tours et cimetières viendront ici, avec les noms du jeu.",
                        "Enter Alterac Valley once : its towers and graveyards will appear here, with the game's names."))
                end
                for _, m in ipairs(A.Catalogue(b.cle, reglages.variantes)) do
                    nL = nL + 1
                    local l = Ligne(page, nL)
                    l.m, l.quel = m, b.cle
                    -- Le libelle s'arrete avant les controles : jamais sur deux lignes.
                    local suivant = F.PoserLigne(page, l, y, 1, CONTROLES)
                    l.nom:SetText(m.libelle)
                    l.nom:SetTextColor(1, 1, 1)
                    l.valeur:SetText("")
                    l.perso:Hide()
                    -- Une macro deja creee, meme par une ancienne version (autre
                    -- annonce) : elle se voit ici et reste supprimable.
                    local trouvees = A.Macros(m)
                    local existe = #trouvees > 0
                    l.bouton:SetText(existe and T("Supprimer", "Delete") or T("Créer", "Create"))
                    local etat = ""
                    if existe and (#trouvees > 1 or trouvees[1].corps ~= m.corps) then etat = "|cffff9933" .. T("Ancienne macro", "Old macro") .. "|r"
                    elseif existe then etat = "|cff4fd16a" .. T("Macro créée", "Macro created") .. "|r" end
                    l.etat:SetText(etat)
                    l.etat:ClearAllPoints()
                    if m.variante then
                        l.options = OptionsVariantes(b.cle)
                        l.variante = m.variante
                        l.cleVariante = b.cle .. ":" .. m.lieu
                        l.liste:Show()
                        l.etat:SetPoint("RIGHT", l.liste, "LEFT", -12, 0)
                    else
                        l.options, l.variante, l.cleVariante = nil, nil, nil
                        l.liste:Hide()
                        l.etat:SetPoint("RIGHT", l.bouton, "LEFT", -12, 0)
                    end
                    y = suivant
                end
            end
            page.zone:SetHeight(math.max(y, 20))
            page.hauteur = page.yZone + math.max(y, 20)
        end }
end

-- La page se tient a jour quand les macros du jeu changent.
local cadre = CreateFrame("Frame")
pcall(cadre.RegisterEvent, cadre, "UPDATE_MACROS")
cadre:SetScript("OnEvent", function()
    local w = NS.fenetre and NS.fenetre.w
    if w and w.cadre and w.cadre:IsShown() and w.page == "macros" then pcall(w.Rendre) end
end)
