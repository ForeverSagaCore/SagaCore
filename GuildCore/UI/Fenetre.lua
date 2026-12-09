local _, NS = ...

-- La fenetre de GuildCore, comme celles de la suite (menu a gauche) :
-- Bivouacs (mon bivouac, mes compagnons a plus ou moins 3 niveaux, les
-- bivouacs de la guilde et leurs membres), Membres (par grade ou par
-- niveau, et qui est a promouvoir pour les officiers), Parametres (le grade
-- de chaque bivouac).

NS.fenetre = {}
local F = NS.fenetre
local T = NS.T
local B = NS.bivouacs

local VERT = { 0.35, 0.85, 0.35 }
local GRIS = { 0.6, 0.6, 0.6 }
local HAUT_LIGNE, ECART_LIGNE = 24, 4

local function SurParchemin() return NS.charte and NS.charte.Fond and NS.charte.Fond() == "parchemin" end

local function CouleurClasse(classe)
    local c = classe and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[classe]
    if c then return c.r, c.g, c.b end
    return 1, 1, 1
end

local function Passage(m)
    if m.enLigne then return m.zone ~= "" and m.zone or T("En ligne", "Online") end
    local h = tonumber(m.heures)
    if not h then return T("Hors ligne", "Offline") end
    if h < 24 then return T("Vu aujourd'hui", "Seen today") end
    local j = math.floor(h / 24)
    if j == 1 then return T("Vu hier", "Seen yesterday") end
    return string.format(T("Vu il y a %d j", "Seen %d d ago"), j)
end

-- Inviter dans le groupe (un clic du joueur).
local function Inviter(nom)
    local f = NS.Lecture("C_PartyInfo.InviteUnit", "InviteUnit")
    if f then NS.Appeler(f, nom) end
end

-- ---------------------------------------------------------------------------
-- Les lignes : un membre (rond de classe, nom a sa couleur, niveau, zone ou
-- dernier passage, marque de l'add-on, bouton Inviter), un titre de groupe,
-- un bivouac (icone, nom, tranche, membres, case Suivre).
-- ---------------------------------------------------------------------------
local function Pool(page, genre, creer)
    page.pools = page.pools or {}
    local p = page.pools[genre]
    if not p then p = { n = 0, liste = {} } page.pools[genre] = p end
    p.n = p.n + 1
    local l = p.liste[p.n]
    if not l then
        l = creer()
        p.liste[p.n] = l
    end
    l:Show()
    return l
end
local function ViderPools(page)
    for _, p in pairs(page.pools or {}) do
        for _, l in ipairs(p.liste) do l:Hide() end
        p.n = 0
    end
end

-- Une ligne de membre, en colonnes fixes (rien ne se colle si une case est
-- vide) : l'embleme de Forever SagaCore s'il a la suite (sinon sa place
-- reste vide), le rond de sa classe, son nom (couleur de sa classe, police
-- des noms de la suite), son niveau, son grade de guilde, sa zone ou son
-- dernier passage ; Inviter a droite.
local T_ROND = 20
-- Le symbole « a Forever SagaCore » : une icone du jeu (un livre), nette a
-- cette taille, en rond comme les icones de classe.
F.SYMBOLE_SUITE = "Interface\\Icons\\INV_Misc_Book_09"

-- Le symbole dans son cercle : l'icone en rond, dans l'anneau d'or epais du
-- jeu (celui de la minicarte), le tout de la taille d'une icone de classe.
-- Rend un cadre de T_ROND de cote ; :SetDesaturated pour l'icone.
local function RondDuSymbole(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(T_ROND, T_ROND)
    local t = math.floor(T_ROND / 1.7 + 0.5)
    f.icone = f:CreateTexture(nil, "ARTWORK")
    f.icone:SetSize(t, t)
    f.icone:SetPoint("CENTER", f, "CENTER", 0, 0)
    f.icone:SetTexture(F.SYMBOLE_SUITE)
    local S = _G.CoreSuite
    if S and S.ArrondirSansBord then S.ArrondirSansBord(f.icone)
    elseif f.icone.SetMask then pcall(f.icone.SetMask, f.icone, "Interface\\CharacterFrame\\TempPortraitAlphaMask") end
    f.anneau = f:CreateTexture(nil, "OVERLAY")
    f.anneau:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    f.anneau:SetSize(t * 2.7, t * 2.7)
    f.anneau:SetPoint("TOPLEFT", f.icone, "TOPLEFT", -t * 0.3, t * 0.3)
    f.SetDesaturated = function(self, oui) self.icone:SetDesaturated(oui) self.anneau:SetDesaturated(oui) end
    return f
end


-- Un titre de rubrique, a la place de la charte. Avec `basculer`, il se
-- deroule : le bouton plus / moins du jeu devant, un clic ouvre ou ferme.
local function PoserTitre(page, y, texte, droite, ouvert, basculer, bouton)
    local t = Pool(page, "titre", function()
        local f = CreateFrame("Button", nil, page.cadre)
        f:SetSize(page.O.LARGEUR - 10, 30)
        local ch = NS.charte or {}
        f.marque = f:CreateTexture(nil, "ARTWORK")
        f.marque:SetSize(14, 14)
        f.t = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        f.t:SetJustifyH("LEFT")
        f.t:SetWordWrap(false)
        f.d = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        f.d:SetPoint("TOPRIGHT", f, "TOPRIGHT", -10, -((ch.TITRE_Y or 4) + 2))
        f.d:SetJustifyH("RIGHT")
        f.filet = f:CreateTexture(nil, "ARTWORK")
        f.filet:SetSize(page.O.LARGEUR - 10 - (ch.TITRE_X or 2), 1)
        -- Un bouton sur la ligne du titre (Entrer, Retour...), cale a droite.
        f.bouton = page.O.Bouton(f, 90, function(self) if self.auClic then self.auClic() end end)
        f.bouton:ClearAllPoints()
        f.bouton:SetPoint("TOPRIGHT", f, "TOPRIGHT", -10, -1)
        f:SetScript("OnClick", function(self) if self.basculer then self.basculer() F.Rendre() end end)
        -- Titre et filet comme ceux des rubriques : la charte les habille.
        table.insert(page.sections, { f.t, f.filet })
        return f
    end)
    local ch = NS.charte or {}
    local tx, ty = ch.TITRE_X or 2, ch.TITRE_Y or 4
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT", page.cadre, "TOPLEFT", 0, -y)
    t.basculer = basculer
    t:EnableMouse(basculer ~= nil)
    t.t:ClearAllPoints()
    if basculer then
        t.marque:ClearAllPoints()
        t.marque:SetPoint("TOPLEFT", t, "TOPLEFT", tx, -(ty + 1))
        t.marque:SetTexture(ouvert and "Interface\\Buttons\\UI-MinusButton-Up" or "Interface\\Buttons\\UI-PlusButton-Up")
        t.marque:Show()
        t.t:SetPoint("TOPLEFT", t, "TOPLEFT", tx + 20, -ty)
        if not t.dansFocus then table.insert(page.focus, t) t.dansFocus = true end
    else
        t.marque:Hide()
        t.t:SetPoint("TOPLEFT", t, "TOPLEFT", tx, -ty)
    end
    t.filet:ClearAllPoints()
    t.filet:SetPoint("TOPLEFT", t, "TOPLEFT", tx, -(ty + (ch.TITRE_FILET or 22)))
    t.t:SetText(texte)
    t.d:SetText(droite or "")
    t.d:ClearAllPoints()
    if bouton then
        t.bouton:SetText(bouton[1])
        t.bouton.auClic = bouton[2]
        t.bouton:Show()
        t.d:SetPoint("RIGHT", t.bouton, "LEFT", -12, 0)
    else
        t.bouton:Hide()
        t.d:SetPoint("TOPRIGHT", t, "TOPRIGHT", -10, -(ty + 2))
    end
    return y + 34
end

local function PoserTexte(page, y, texte, gris)
    local t = Pool(page, "texte", function()
        local fs = page.cadre:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        fs:SetWidth(page.O.LARGEUR - 20 - page.O.RETRAIT)
        fs:SetJustifyH("LEFT")
        fs:SetWordWrap(true)
        local f = CreateFrame("Frame", nil, page.cadre)
        f.fs = fs
        fs:SetParent(f)
        f:SetSize(page.O.LARGEUR - 10, 18)
        fs:SetPoint("TOPLEFT", f, "TOPLEFT", page.O.RETRAIT, 0)
        return f
    end)
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT", page.cadre, "TOPLEFT", 0, -y)
    t.fs:SetText(texte)
    if gris then t.fs:SetTextColor(0.55, 0.55, 0.55) else t.fs:SetTextColor(0.9, 0.9, 0.9) end
    local h = math.max(16, math.ceil(t.fs:GetStringHeight() or 16))
    t:SetHeight(h)
    return y + h + 6
end

-- ---------------------------------------------------------------------------
-- Pages
-- ---------------------------------------------------------------------------
-- La legende du symbole, sous l'explication d'une page.
local function PoserLegende(page, y)
    local l = Pool(page, "legende", function()
        local f = CreateFrame("Frame", nil, page.cadre)
        f:SetSize(page.O.LARGEUR - 10, T_ROND)
        f.icone = RondDuSymbole(f)
        f.icone:SetPoint("LEFT", f, "LEFT", page.O.RETRAIT, 0)
        f.fs = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        f.fs:SetPoint("LEFT", f.icone, "RIGHT", 8, 0)
        f.fs:SetJustifyH("LEFT")
        f.fs:SetWordWrap(false)
        return f
    end)
    l:ClearAllPoints()
    l:SetPoint("TOPLEFT", page.cadre, "TOPLEFT", 0, -y)
    l.fs:SetText(T("Ce symbole devant un membre : il a Forever SagaCore.", "This symbol before a member : they have Forever SagaCore."))
    return y + T_ROND + 6
end

-- ---------------------------------------------------------------------------
-- Le petit menu d'un membre (clic sur sa ligne, ou A a la manette) : au fond
-- d'infobulle de la suite, comme ses listes deroulantes. Jamais le menu du
-- jeu. Chuchoter, Inviter dans mon groupe, Voir la fiche.
-- ---------------------------------------------------------------------------
local menu
local function Menu()
    if menu then return menu end
    local capteur = CreateFrame("Button", nil, UIParent)
    capteur:SetAllPoints(UIParent)
    capteur:SetFrameStrata("TOOLTIP")
    capteur:SetFrameLevel(5)
    capteur:RegisterForClicks("AnyUp")
    capteur:Hide()
    local ok, m = pcall(CreateFrame, "Frame", "GuildCoreMenu", UIParent, "BackdropTemplate")
    if not ok or not m then m = CreateFrame("Frame", "GuildCoreMenu", UIParent) end
    m:SetFrameStrata("TOOLTIP")
    m:SetFrameLevel(20)
    m:EnableMouse(true)
    m:Hide()
    if m.SetBackdrop then
        m:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
        m:SetBackdropColor(0.04, 0.04, 0.05, 0.96)
        m:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)
    end
    m.titre = m:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    m.titre:SetPoint("TOPLEFT", m, "TOPLEFT", 12, -10)
    m.lignes = {}
    for i = 1, 3 do
        local b = CreateFrame("Button", nil, m)
        b:SetSize(200, 22)
        b:SetPoint("TOPLEFT", m, "TOPLEFT", 6, -10 - 20 - (i - 1) * 22)
        b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        b.texte = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        b.texte:SetPoint("LEFT", b, "LEFT", 8, 0)
        b:SetScript("OnClick", function(self) m:Hide() capteur:Hide() if self.action then pcall(self.action) end end)
        m.lignes[i] = b
    end
    m:SetSize(212, 10 + 20 + 3 * 22 + 10)
    m:SetScript("OnHide", function() capteur:Hide() end)
    capteur:SetScript("OnClick", function() m:Hide() end)
    table.insert(UISpecialFrames, "GuildCoreMenu")
    m.capteur = capteur
    menu = m
    return m
end

local function Chuchoter(nom)
    local f = _G.ChatFrame_SendTell
    if f then pcall(f, nom) end
end

-- La fiche d'un membre : l'infobulle, a la place fixe de la fenetre.
local NomDeRace
local function Fiche(m, ancre)
    GameTooltip:SetOwner(ancre, "ANCHOR_NONE")
    GameTooltip:ClearAllPoints()
    local fen = _G.GuildCoreFenetre
    if fen then GameTooltip:SetPoint("TOPLEFT", fen, "TOPRIGHT", 8, 0) else GameTooltip:SetPoint("CENTER") end
    GameTooltip:SetText(m.court, CouleurClasse(m.classe))
    GameTooltip:AddLine(string.format(T("Niveau %d, %s", "Level %d, %s"), m.niveau, B.Nom(m.bivouac)), 1, 1, 1)
    GameTooltip:AddLine(m.race and NomDeRace(m.race) or T("Race inconnue : il n'a pas GuildCore.", "Unknown race : no GuildCore."), 0.8, 0.8, 0.8)
    if m.grade ~= "" then GameTooltip:AddLine(string.format(T("Grade : %s", "Rank : %s"), m.grade), 0.8, 0.8, 0.8) end
    GameTooltip:AddLine(Passage(m), 0.8, 0.8, 0.8)
    local E0 = NS.espaces
    local fiche = E0 and E0.Fiche and E0.Fiche(m.court)
    if fiche then
        for _, x in ipairs(fiche.metiers or {}) do GameTooltip:AddDoubleLine(x.nom, tostring(x.rang or 0), 1, 0.82, 0, 1, 1, 1) end
        if fiche.gloire then GameTooltip:AddLine(string.format(T("%d hauts faits", "%d feats"), fiche.gloire), 1, 0.82, 0) end
    end
    if m.suite then
        GameTooltip:AddLine(m.versionSuite and string.format(T("A Forever SagaCore (%s)", "Has Forever SagaCore (%s)"), m.versionSuite)
            or T("A Forever SagaCore", "Has Forever SagaCore"), 1, 0.82, 0)
    end
    GameTooltip:AddLine(T("Clic : chuchoter, inviter dans mon groupe.", "Click : whisper, invite to my group."), 0.6, 0.6, 0.6)
    local S = _G.CoreSuite
    if S and S.EnTete then S.EnTete(GameTooltip, "GuildCore") end
    GameTooltip:Show()
end

local function OuvrirMenu(m, ancre)
    local x = Menu()
    x.titre:SetText(m.court)
    x.titre:SetTextColor(CouleurClasse(m.classe))
    local actions = {
        { T("Chuchoter", "Whisper"), function() Chuchoter(m.nom) end, not m.moi },
        { T("Inviter dans mon groupe", "Invite to my group"), function() Inviter(m.nom) end, m.enLigne and not m.moi },
        { T("Voir la fiche", "See the sheet"), function() Fiche(m, ancre) end, true },
    }
    for i, a in ipairs(actions) do
        local b = x.lignes[i]
        b.texte:SetText(a[1])
        b.action = a[3] and a[2] or nil
        b:SetEnabled(a[3] and true or false)
        b.texte:SetTextColor(a[3] and 1 or 0.45, a[3] and 1 or 0.45, a[3] and 1 or 0.45)
    end
    x:ClearAllPoints()
    x:SetPoint("TOPLEFT", ancre, "BOTTOMLEFT", 40, 2)
    x.capteur:Show()
    x:Show()
end

-- ---------------------------------------------------------------------------
-- Un tableau : des colonnes de largeur fixe, les memes pour l'en-tete et
-- toutes les lignes ; les chiffres alignes a droite. cols = { { cle, titre,
-- largeur, droite } }, la premiere colonne commence apres l'icone.
-- ---------------------------------------------------------------------------
local function XColonnes(page, cols, avecSymbole)
    local x = page.O.RETRAIT + (avecSymbole and (T_ROND + 6) or 0) + T_ROND + 8
    local r = {}
    for i, c in ipairs(cols) do r[i] = x x = x + c[3] + 12 end
    return r
end

-- L'en-tete d'un tableau ; tri = { cle, descendant } ou nil (pas de tri).
local function PoserEntetes(page, y, cols, avecSymbole, tri, surTri)
    local e = Pool(page, "entete", function()
        local f = CreateFrame("Frame", nil, page.cadre)
        f:SetSize(page.O.LARGEUR - 10, 18)
        f.cases = {}
        return f
    end)
    e:ClearAllPoints()
    e:SetPoint("TOPLEFT", page.cadre, "TOPLEFT", 0, -y)
    local xs = XColonnes(page, cols, avecSymbole)
    for i, c in ipairs(cols) do
        local b = e.cases[i]
        if not b then
            b = CreateFrame("Button", nil, e)
            b:SetHeight(18)
            b.fs = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            b.fs:SetAllPoints()
            b:SetScript("OnClick", function(self) if self.surTri then self.surTri(self.cle) F.Rendre() end end)
            e.cases[i] = b
            table.insert(page.focus, b)
        end
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", e, "TOPLEFT", xs[i], 0)
        b:SetWidth(c[3])
        b.fs:SetJustifyH(c[4] and "RIGHT" or "LEFT")
        local fleche = ""
        if tri and tri.cle == c[1] then fleche = tri.descendant and "  v" or "  ^" end
        b.fs:SetText(c[2] .. fleche)
        b.cle, b.surTri = c[1], surTri
        b:EnableMouse(surTri ~= nil)
        b:Show()
    end
    for i = #cols + 1, #e.cases do e.cases[i]:Hide() end
    return y + 22
end

-- Une ligne de membre du tableau : symbole SagaCore (ou sa place vide), rond
-- de classe, puis les colonnes. Survol : sa fiche ; clic : son menu.
local COLS_MEMBRES = {
    { "nom", T("Nom", "Name"), 140 }, { "niveau", T("Niv.", "Lvl"), 30, true }, { "race", T("Race", "Race"), 96 },
    { "grade", T("Grade", "Rank"), 130 }, { "vu", T("Zone ou dernier passage", "Zone or last seen"), 230 },
}
-- Les races (nom anglais du jeu) et leur continent de depart.
local RACES = {
    Human = { "Humain", "Human", "E" }, Dwarf = { "Nain", "Dwarf", "E" }, Gnome = { "Gnome", "Gnome", "E" },
    NightElf = { "Elfe de la nuit", "Night Elf", "K" }, Orc = { "Orc", "Orc", "K" }, Troll = { "Troll", "Troll", "K" },
    Tauren = { "Tauren", "Tauren", "K" }, Scourge = { "Mort-vivant", "Undead", "E" }, Undead = { "Mort-vivant", "Undead", "E" },
}
function NomDeRace(r)
    local x = r and RACES[r]
    if x then return T(x[1], x[2]) end
    return r or ""
end
local function NomDeClasse(classe)
    local l = _G.LOCALIZED_CLASS_NAMES_MALE
    return (l and classe and l[classe]) or tostring(classe or "")
end
local function NouvelleLigneMembre(page)
    local O = page.O
    local l = CreateFrame("Button", nil, page.cadre)
    l:SetSize(O.LARGEUR - 10 + O.DROITE, HAUT_LIGNE)
    l:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    pcall(l.RegisterForClicks, l, "LeftButtonUp", "RightButtonUp")
    l.addon = RondDuSymbole(l)
    l.addon:SetPoint("LEFT", l, "LEFT", O.RETRAIT, 0)
    l.rond = l:CreateTexture(nil, "ARTWORK")
    l.rond:SetSize(T_ROND, T_ROND)
    l.rond:SetPoint("LEFT", l.addon, "RIGHT", 6, 0)
    local xs = XColonnes(page, COLS_MEMBRES, true)
    l.cols = {}
    for i, c in ipairs(COLS_MEMBRES) do
        local fs = l:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        fs:SetPoint("LEFT", l, "LEFT", xs[i], 0)
        fs:SetWidth(c[3])
        fs:SetJustifyH(c[4] and "RIGHT" or "LEFT")
        fs:SetWordWrap(false)
        l.cols[c[1]] = fs
    end
    l.cols.nom.couleurPropre = true
    l.cols.nom.nomDePerso = true
    l:SetScript("OnEnter", function(self) if self.membre then Fiche(self.membre, self) end end)
    l:SetScript("OnLeave", function() GameTooltip:Hide() end)
    l:SetScript("OnClick", function(self) if self.membre then GameTooltip:Hide() OuvrirMenu(self.membre, self) end end)
    table.insert(page.focus, l)
    return l
end

local function PoserMembre(page, y, m)
    local l = Pool(page, "membre", function() return NouvelleLigneMembre(page) end)
    l:ClearAllPoints()
    l:SetPoint("TOPLEFT", page.cadre, "TOPLEFT", 0, -y)
    l.membre = m
    local S = _G.CoreSuite
    if not (S and S.IconeRondeDeClasse and S.IconeRondeDeClasse(l.rond, m.classe)) then
        l.rond:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
    end
    l.rond:SetDesaturated(not m.enLigne)
    local c = l.cols
    c.nom:SetText(m.court)
    c.nom:SetTextColor(CouleurClasse(m.classe))
    c.nom.encre, c.nom.couleurOrigine = nil, nil
    c.niveau:SetText(m.niveau)
    c.race:SetText(NomDeRace(m.race))
    c.grade:SetText(m.grade or "")
    c.vu:SetText(Passage(m))
    for _, k in ipairs({ "niveau", "race", "grade" }) do c[k]:SetTextColor(1, 1, 1) end
    -- En ligne : sa zone en vert ; hors ligne : son dernier passage, en
    -- clair, et les icones eteintes (jamais de gris sur gris).
    if m.enLigne then c.vu:SetTextColor(VERT[1], VERT[2], VERT[3]) else c.vu:SetTextColor(0.8, 0.8, 0.8) end
    l.addon:SetShown(m.suite)
    l.addon:SetDesaturated(not m.enLigne)
    return y + HAUT_LIGNE + ECART_LIGNE
end

-- ---------------------------------------------------------------------------
-- Les ordres (une classe chacun) et la prochaine sortie d'un espace.
-- ---------------------------------------------------------------------------
local ORDRES = {
    WARRIOR = { "Ordre des Guerriers", "Order of Warriors" }, PALADIN = { "Ordre des Paladins", "Order of Paladins" },
    HUNTER = { "Ordre des Chasseurs", "Order of Hunters" }, ROGUE = { "Ordre des Voleurs", "Order of Rogues" },
    PRIEST = { "Ordre des Prêtres", "Order of Priests" }, SHAMAN = { "Ordre des Chamans", "Order of Shamans" },
    MAGE = { "Ordre des Mages", "Order of Mages" }, WARLOCK = { "Ordre des Démonistes", "Order of Warlocks" },
    DRUID = { "Ordre des Druides", "Order of Druids" },
}
local ORDRE_CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
local function NomOrdre(classe)
    local o = ORDRES[classe]
    if o then return T(o[1], o[2]) end
    return string.format(T("Ordre : %s", "Order : %s"), NomDeClasse(classe))
end
local function MaClasse()
    local _, c = NS.Appeler(UnitClass, "player")
    return c
end
local function ProchaineSortie(cle)
    local AG0 = NS.agenda
    if not (AG0 and AG0.Entre) then return nil end
    local maintenant = NS.Appeler(time) or 0
    for _, e in ipairs(AG0.Entre(maintenant - 3600, maintenant + 60 * 86400)) do
        if e.espace == cle then return e end
    end
    return nil
end
local function TexteSortie(e)
    if not e then return "" end
    return date("%d/%m %H:%M", e.date or 0) .. "  " .. (e.titre or "")
end

local function PasEnGuilde(page, y)
    y = PoserTitre(page, y, T("Pas de guilde", "No guild"))
    return PoserTexte(page, y, T("Ce personnage n'est dans aucune guilde. Rejoignez-en une : ses membres apparaîtront ici, rangés par bivouac.",
        "This character is in no guild. Join one : its members will show here, sorted by camp."), true)
end

-- ---------------------------------------------------------------------------
-- Membres : toute la guilde, avec recherche, filtres et tri ; tient a des
-- centaines de membres (la page defile, rien n'est plafonne).
-- ---------------------------------------------------------------------------
F.filtres = { texte = "", statut = "tous", bivouac = "", classe = "", race = "" }
F.tri = { cle = "vu", descendant = false }
local function Trier(liste)
    local cle, desc = F.tri.cle, F.tri.descendant
    local function v(m)
        if cle == "nom" then return m.court:lower() end
        if cle == "niveau" then return m.niveau end
        if cle == "race" then return m.race and NomDeRace(m.race) or "~" end
        if cle == "grade" then return m.rang end
        return m.enLigne and -1 or (m.heures or 0)
    end
    table.sort(liste, function(a, b)
        local x, y = v(a), v(b)
        if x == y then return a.court < b.court end
        if desc then return x > y end
        return x < y
    end)
end
local function PageMembres()
    return { cle = "membres", icone = "Interface\\Icons\\INV_Misc_GroupNeedMore",
        libelle = function() return T("Membres", "Members") end,
        construire = function(page, O)
            page.t1 = O.Section()
            page.resume = O.Detail(18)
            page.rTexte = O.Rangee()
            page.saisie = O.Saisie(page.rTexte, 200, function(v) F.filtres.texte = v or "" end)
            page.saisie:SetPoint("RIGHT", page.rTexte, "RIGHT", -10, 0)
            page.saisie:SetScript("OnTextChanged", function(self, user) if user then F.filtres.texte = self:GetText() or "" F.Rendre() end end)
            page.rStatut = O.Rangee()
            O.Liste(page.rStatut, { { "tous", function() return T("Tous", "All") end }, { "enligne", function() return T("En ligne", "Online") end } },
                function() return F.filtres.statut end, function(v) F.filtres.statut = v end)
            page.rBivouac = O.Rangee()
            O.Liste(page.rBivouac, function()
                local o = { { "", function() return T("Tous", "All") end } }
                for i = 1, #B.LISTE do table.insert(o, { tostring(i), function() return B.Nom(i) end }) end
                return o
            end, function() return F.filtres.bivouac end, function(v) F.filtres.bivouac = v end)
            page.rClasse = O.Rangee()
            O.Liste(page.rClasse, function()
                local o = { { "", function() return T("Toutes", "All") end } }
                for _, c in ipairs(ORDRE_CLASSES) do table.insert(o, { c, function() return NomDeClasse(c) end }) end
                return o
            end, function() return F.filtres.classe end, function(v) F.filtres.classe = v end)
            page.rRace = O.Rangee()
            O.Liste(page.rRace, function()
                local o = { { "", function() return T("Toutes", "All") end } }
                for _, r in ipairs({ "Human", "Dwarf", "Gnome", "NightElf", "Orc", "Troll", "Tauren", "Scourge" }) do
                    table.insert(o, { r, function() return NomDeRace(r) end })
                end
                table.insert(o, { "?", function() return T("Inconnue (sans GuildCore)", "Unknown (no GuildCore)") end })
                return o
            end, function() return F.filtres.race or "" end, function(v) F.filtres.race = v end)
            page.yListe = page.y + 6
        end,
        rendre = function(page)
            if F.pageVue ~= "membres" and not F.garderFiltres then F.filtres = { texte = "", statut = "tous", bivouac = "", classe = "", race = "" } end
            F.garderFiltres = nil
            F.pageVue = "membres"
            ViderPools(page)
            B.Actualiser()
            page.t1:SetText(T("Les membres", "The members"))
            page.rTexte.nom:SetText(T("Rechercher un nom", "Search a name"))
            page.rStatut.nom:SetText(T("Statut", "Status"))
            page.rBivouac.nom:SetText(T("Bivouac", "Camp"))
            page.rClasse.nom:SetText(T("Classe", "Class"))
            page.rRace.nom:SetText(T("Race", "Race"))
            if not page.saisie:HasFocus() then page.saisie:SetText(F.filtres.texte or "") end
            local tous = B.Membres()
            local enLigne, avecSuite = 0, 0
            for _, m in ipairs(tous) do
                if m.enLigne then enLigne = enLigne + 1 end
                if m.suite then avecSuite = avecSuite + 1 end
            end
            page.resume:SetText(string.format(T("%d membres, %d en ligne, %d avec Forever SagaCore. Cliquez sur un membre pour lui chuchoter ou l'inviter dans votre groupe.",
                "%d members, %d online, %d with Forever SagaCore. Click a member to whisper or invite them to your group."), #tous, enLigne, avecSuite))
            local y = page.yListe
            if not B.EnGuilde() then page.hauteur = PasEnGuilde(page, y) return end
            local f = F.filtres
            local cherche = (f.texte or ""):lower()
            local liste = {}
            for _, m in ipairs(tous) do
                local ok = (cherche == "" or m.court:lower():find(cherche, 1, true))
                    and (f.statut ~= "enligne" or m.enLigne)
                    and (f.bivouac == "" or tostring(m.bivouac) == f.bivouac)
                    and (f.classe == "" or m.classe == f.classe)
                    and ((f.race or "") == "" or (f.race == "?" and not m.race) or m.race == f.race)
                if ok then table.insert(liste, m) end
            end
            Trier(liste)
            y = PoserTitre(page, y, T("Liste", "List"), string.format(T("Affichés : %d sur %d", "Shown : %d of %d"), #liste, #tous))
            y = PoserLegende(page, y)
            y = PoserEntetes(page, y, COLS_MEMBRES, true, F.tri, function(cle)
                if F.tri.cle == cle then F.tri.descendant = not F.tri.descendant else F.tri = { cle = cle, descendant = cle == "niveau" } end
                F.garderFiltres = true
            end)
            if #liste == 0 then y = PoserTexte(page, y, T("Aucun membre ne correspond.", "No member matches."), true) end
            for _, m in ipairs(liste) do y = PoserMembre(page, y, m) end
            page.hauteur = y
        end }
end

-- ---------------------------------------------------------------------------
-- Parametres : le grade de chaque bivouac, et les trois referents de chaque
-- ordre (designes par un officier).
-- ---------------------------------------------------------------------------
local function PageReglages()
    return { cle = "reglages", icone = "Interface\\Icons\\INV_Misc_Gear_01",
        libelle = function() return T("Paramètres", "Settings") end,
        construire = function(page, O)
            -- Les referents : une rangee par ordre, trois listes.
            page.t2 = O.Section()
            page.intro2 = O.Detail(28)
            page.refs = {}
            for _, classe in ipairs(ORDRE_CLASSES) do
                local r = O.Rangee()
                r.listes = {}
                for k = 1, 3 do
                    local li = O.Liste(r, function()
                        local o = { { "", function() return T("Aucun", "None") end } }
                        for _, m in ipairs(B.Membres()) do
                            if m.classe == classe then local nom = m.court table.insert(o, { nom, function() return nom end }) end
                        end
                        return o
                    end, function()
                        local E0 = NS.espaces
                        return (E0 and E0.Referents(classe)[k]) or ""
                    end, function(v)
                        local E0 = NS.espaces
                        if E0 and E0.PoserReferent then E0.PoserReferent(classe, k, v) end
                    end)
                    li:SetWidth(140) if li.bouton then li.bouton:SetWidth(140) end
                    r.listes[k] = li
                end
                r.listes[3]:ClearAllPoints()
                r.listes[3]:SetPoint("RIGHT", r, "RIGHT", -10, 0)
                r.listes[2]:ClearAllPoints()
                r.listes[2]:SetPoint("RIGHT", r.listes[3], "LEFT", -8, 0)
                r.listes[1]:ClearAllPoints()
                r.listes[1]:SetPoint("RIGHT", r.listes[2], "LEFT", -8, 0)
                r.valeur = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                r.valeur:SetPoint("RIGHT", r, "RIGHT", -10, 0)
                r.valeur:SetJustifyH("RIGHT")
                r.classe = classe
                table.insert(page.refs, r)
            end
        end,
        rendre = function(page)
            F.pageVue = "reglages"
            local maitre = B.EstMaitre()
            page.t2:SetText(T("Les référents des ordres", "The orders' referents"))
            page.intro2:SetText(maitre and T("Trois référents par ordre, choisis parmi les membres de la classe : les décisions se prennent à plusieurs.",
                "Three referents per order, picked among the class's members : decisions are made together.")
                or T("Seul le maître de guilde désigne les référents.", "Only the guild master appoints the referents."))
            local E0 = NS.espaces
            for _, r in ipairs(page.refs) do
                r.nom:SetText(NomOrdre(r.classe))
                for _, li in ipairs(r.listes) do li:SetShown(maitre) end
                local refs = E0 and E0.Referents(r.classe) or {}
                r.valeur:SetText(#refs > 0 and table.concat(refs, ", ") or T("Aucun", "None"))
                r.valeur:SetShown(not maitre)
            end
        end }
end

F.Outils = { Pool = function(...) return Pool(...) end, PoserTitre = function(...) return PoserTitre(...) end,
    PoserTexte = function(...) return PoserTexte(...) end, PoserMembre = function(...) return PoserMembre(...) end,
    PoserLegende = function(...) return PoserLegende(...) end }


-- ---------------------------------------------------------------------------
-- Agenda de la guilde : le mois en grille (lundi en premier), le jour choisi
-- et ses evenements, puis un evenement a poser ce jour-la. La grille reprend
-- les tuiles de CalendarCore (roche du jeu, liseré, lueur d'or).
-- ---------------------------------------------------------------------------
local AG = NS.agenda
local HAUT_CASE, ECART_CASE = 54, 6
local BORD = { 0.55, 0.42, 0.2 }
local OR = { 1, 0.82, 0 }
local function Teinter(f)
    if not f.SetBackdropBorderColor then return end
    local p = SurParchemin()
    local a
    if f.allumee or f.actif then a = p and 0.85 or 1
    elseif f.tuile then a = 0.35
    else a = p and 0.6 or 0.8 end
    if f.roche then f.roche:SetAlpha(a) end
    if f.stries then f.stries:SetAlpha(a) end
    if f.lueur then f.lueur:SetShown(f.allumee == true) end
    if f.allumee or f.actif then f:SetBackdropBorderColor(1, 0.82, 0, 1)
    else f:SetBackdropBorderColor(BORD[1], BORD[2], BORD[3], p and 0.7 or 1) end
end
local function Allumer(f) f.allumee = true Teinter(f) end
local function Eteindre(f) f.allumee = false Teinter(f) end
local function Tuile(parent)
    local ok, f = pcall(CreateFrame, "Button", nil, parent, "BackdropTemplate")
    if not ok or not f then f = CreateFrame("Button", nil, parent) end
    if f.SetBackdrop then f:SetBackdrop({ edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12 }) end
    f.roche = f:CreateTexture(nil, "BACKGROUND", nil, -7)
    f.roche:SetPoint("TOPLEFT", 3, -3)
    f.roche:SetPoint("BOTTOMRIGHT", -3, 3)
    if not pcall(f.roche.SetTexture, f.roche, "Interface\\FrameGeneral\\UI-Background-Rock", "REPEAT", "REPEAT") then
        f.roche:SetTexture("Interface\\FrameGeneral\\UI-Background-Rock")
    end
    if f.roche.SetHorizTile then f.roche:SetHorizTile(true) f.roche:SetVertTile(true) end
    f.roche:SetVertexColor(0.42, 0.38, 0.34)
    f.stries = f:CreateTexture(nil, "BACKGROUND", nil, -6)
    f.stries:SetPoint("TOPLEFT", 3, -3)
    f.stries:SetPoint("BOTTOMRIGHT", -3, 3)
    local okA = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("_UI-Frame-TopTileStreaks")
        and pcall(f.stries.SetAtlas, f.stries, "_UI-Frame-TopTileStreaks")
    if not okA then f.stries:SetColorTexture(0, 0, 0, 0.2) end
    f.lueur = f:CreateTexture(nil, "BORDER", nil, 1)
    f.lueur:SetPoint("TOPLEFT", 4, -4)
    f.lueur:SetPoint("BOTTOMRIGHT", -4, 4)
    f.lueur:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    f.lueur:SetBlendMode("ADD")
    f.lueur:SetAlpha(0.45)
    f.lueur:Hide()
    pcall(f.RegisterForClicks, f, "LeftButtonUp")
    if hooksecurefunc then
        hooksecurefunc(f, "LockHighlight", Allumer)
        hooksecurefunc(f, "UnlockHighlight", Eteindre)
    end
    f:SetScript("OnEnter", Allumer)
    f:SetScript("OnLeave", Eteindre)
    Teinter(f)
    return f
end
local function NomDuMois(m)
    local noms = { T("Janvier", "January"), T("Février", "February"), T("Mars", "March"), T("Avril", "April"),
        T("Mai", "May"), T("Juin", "June"), T("Juillet", "July"), T("Août", "August"),
        T("Septembre", "September"), T("Octobre", "October"), T("Novembre", "November"), T("Décembre", "December") }
    return noms[m] or ""
end
local function Midi(annee, mois, jour) return time({ year = annee, month = mois, day = jour, hour = 12 }) end
local function LibelleJour(debut, aujourdhui)
    if debut == aujourdhui then return T("Aujourd'hui", "Today") end
    if debut == AG.DebutDuJour(aujourdhui + 36 * 3600) then return T("Demain", "Tomorrow") end
    local d = date("*t", debut)
    local jours = { T("Dimanche", "Sunday"), T("Lundi", "Monday"), T("Mardi", "Tuesday"), T("Mercredi", "Wednesday"),
        T("Jeudi", "Thursday"), T("Vendredi", "Friday"), T("Samedi", "Saturday") }
    return string.format("%s %d %s", jours[d.wday], d.day, NomDuMois(d.month):lower())
end

local function JoursDuMois(annee, mois)
    local fin = time({ year = mois == 12 and annee + 1 or annee, month = mois == 12 and 1 or mois + 1, day = 1, hour = 12 })
    return date("*t", fin - 86400).day
end

local function PageAgenda()
    return { cle = "agenda", icone = "Interface\\Icons\\Spell_Holy_BorrowedTime",
        libelle = function() return T("Agenda", "Calendar") end,
        construire = function(page, O)
            local lc = math.floor((O.LARGEUR - 10 + O.DROITE - O.RETRAIT + ECART_CASE) / 7)
            -- Le titre : le mois. Sur sa ligne, a droite : Ajouter un
            -- evenement, puis mois precedent et suivant (boutons a la hauteur
            -- de la charte, centres sur le titre).
            page.tMois = O.Section()
            local filet = page.sections[#page.sections][2]
            local H = (NS.charte and NS.charte.HAUTEUR_BOUTON) or 22
            local function Fleche(sens)
                local b = CreateFrame("Button", nil, page.cadre)
                b:SetSize(H, H)
                local base = sens < 0 and "Interface\\Buttons\\UI-SpellbookIcon-PrevPage-" or "Interface\\Buttons\\UI-SpellbookIcon-NextPage-"
                b:SetNormalTexture(base .. "Up")
                b:SetPushedTexture(base .. "Down")
                b:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
                b:SetScript("OnClick", function()
                    local m = F.mois
                    local mois, annee = m.mois + sens, m.annee
                    if mois < 1 then mois, annee = 12, annee - 1 elseif mois > 12 then mois, annee = 1, annee + 1 end
                    F.mois = { annee = annee, mois = mois }
                    local auj = date("*t")
                    if auj.year == annee and auj.month == mois then F.jour = AG.DebutDuJour(time())
                    else F.jour = AG.DebutDuJour(Midi(annee, mois, 1)) end
                    F.Rendre()
                end)
                table.insert(page.focus, b)
                return b
            end
            page.bPrec = Fleche(-1)
            page.bSuiv = Fleche(1)
            page.bSuiv:SetPoint("BOTTOMRIGHT", filet, "TOPRIGHT", 0, 3)
            page.bPrec:SetPoint("RIGHT", page.bSuiv, "LEFT", -2, 0)
            page.bNouveau = O.Bouton(page.cadre, 160, function() F.saisie = true F.nouveauTitre = nil F.espaceSortie = nil F.retour = nil end)
            page.bNouveau:ClearAllPoints()
            page.bNouveau:SetPoint("RIGHT", page.bPrec, "LEFT", -12, 0)
            -- En saisie : Annuler, a la meme place.
            page.bAnnuler = O.Bouton(page.cadre, 100, function() F.saisie = nil F.Revenir() end)
            page.bAnnuler:ClearAllPoints()
            page.bAnnuler:SetPoint("BOTTOMRIGHT", filet, "TOPRIGHT", 0, 3)

            page.intro = O.Detail(18)
            page.intro:SetWordWrap(false)
            local entete = CreateFrame("Frame", nil, page.cadre)
            entete:SetSize(lc * 7, 16)
            O.Placer(entete, 16, 6, O.RETRAIT)
            page.entete = entete
            local noms = { T("Lun", "Mon"), T("Mar", "Tue"), T("Mer", "Wed"), T("Jeu", "Thu"), T("Ven", "Fri"), T("Sam", "Sat"), T("Dim", "Sun") }
            for i = 1, 7 do
                local f = entete:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
                f:SetPoint("TOPLEFT", entete, "TOPLEFT", (i - 1) * lc, 0)
                f:SetWidth(lc - ECART_CASE)
                f:SetJustifyH("CENTER")
                f:SetText(noms[i])
            end
            local grille = CreateFrame("Frame", nil, page.cadre)
            grille:SetSize(lc * 7, (HAUT_CASE + ECART_CASE) * 6)
            O.Placer(grille, (HAUT_CASE + ECART_CASE) * 6, 4, O.RETRAIT)
            page.grille = grille
            page.cases = {}
            for r = 1, 6 do
                for c = 1, 7 do
                    local b = Tuile(grille)
                    b:SetSize(lc - ECART_CASE, HAUT_CASE)
                    b:SetPoint("TOPLEFT", grille, "TOPLEFT", (c - 1) * lc, -((r - 1) * (HAUT_CASE + ECART_CASE)))
                    b.num = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                    b.num:SetPoint("TOPLEFT", b, "TOPLEFT", 8, -7)
                    b.num.couleurPropre = true
                    b.nb = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
                    b.nb:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -9, 8)
                    b.nb.couleurPropre = true
                    b:SetScript("OnClick", function(self)
                        if self.debut then F.jour = self.debut end
                        F.Rendre()
                    end)
                    table.insert(page.focus, b)
                    table.insert(page.cases, b)
                end
            end
            -- Le jour choisi et ses evenements, sous le calendrier.
            page.tJour = O.Section()
            page.dJour = O.Detail(18)
            page.dJour:SetWordWrap(false)
            page.zone = O.Rangee(24)
            page.yZone = page.y - 24
            page.lignes = {}

            -- Le formulaire d'un evenement : a la place du calendrier, le
            -- temps de la saisie (titre, jour, heure, minutes ; Ajouter).
            local form = CreateFrame("Frame", nil, page.cadre)
            form:SetPoint("TOPLEFT", entete, "TOPLEFT", -O.RETRAIT, 0)
            form:SetSize(O.LARGEUR - 10, 200)
            page.form = form
            local function Rangee(n)
                local r = CreateFrame("Frame", nil, form)
                r:SetSize(O.LARGEUR - 10, 24)
                r:SetPoint("TOPLEFT", form, "TOPLEFT", 0, -((n - 1) * 30))
                r.nom = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                r.nom:SetPoint("LEFT", O.RETRAIT, 0)
                r.nom:SetJustifyH("LEFT")
                return r
            end
            page.rTitre = Rangee(1)
            page.saisie = O.Saisie(page.rTitre, 230, function(v) F.nouveauTitre = v end)
            page.saisie:SetPoint("RIGHT", page.rTitre, "RIGHT", -10, 0)
            page.rJour = Rangee(2)
            O.Curseur(page.rJour, 1, 31, 1, function() return date("*t", F.jour).day end, function(v)
                local d = date("*t", F.jour)
                v = math.min(v, JoursDuMois(d.year, d.month))
                F.jour = AG.DebutDuJour(time({ year = d.year, month = d.month, day = v, hour = 12 }))
            end, function(v)
                local d = date("*t", F.jour)
                return LibelleJour(AG.DebutDuJour(time({ year = d.year, month = d.month, day = math.min(v, JoursDuMois(d.year, d.month)), hour = 12 })),
                    AG.DebutDuJour(time()))
            end)
            page.rHeure = Rangee(3)
            O.Curseur(page.rHeure, 0, 23, 1, function() return F.nouvelleHeure or 20 end,
                function(v) F.nouvelleHeure = v end, function(v) return string.format("%02d h", v) end)
            page.rMinute = Rangee(4)
            O.Curseur(page.rMinute, 0, 45, 15, function() return F.nouvelleMinute or 30 end,
                function(v) F.nouvelleMinute = v end, function(v) return string.format("%02d min", v) end)
            page.rAjout = Rangee(5)
            page.bAjout = O.Bouton(page.rAjout, 160, function()
                local titre = page.saisie:GetText()
                if AG.Propre(titre) == "" then return end
                local d = date("*t", F.jour)
                local quand = time({ year = d.year, month = d.month, day = d.day, hour = F.nouvelleHeure or 20, min = F.nouvelleMinute or 30 })
                if AG.Ajouter(quand, titre, F.espaceSortie) then
                    page.saisie:SetText("")
                    F.nouveauTitre, F.saisie = nil, nil
                    F.Revenir()
                end
            end)
            page.bAjout:ClearAllPoints()
            page.bAjout:SetPoint("RIGHT", page.rAjout, "RIGHT", -10, 0)
        end,
        rendre = function(page)
            F.pageVue = "agenda"
            local maintenant = NS.Appeler(time) or 0
            local aujourdhui = AG.DebutDuJour(maintenant)
            if not F.mois then
                local d = date("*t", maintenant)
                F.mois = { annee = d.year, mois = d.month }
            end
            F.jour = F.jour or aujourdhui
            local enGuilde = NS.bivouacs.EnGuilde()
            if not enGuilde then F.saisie = nil end
            local saisie = F.saisie == true

            -- Le calendrier ou le formulaire, jamais les deux.
            page.bPrec:SetShown(not saisie)
            page.bSuiv:SetShown(not saisie)
            page.bNouveau:SetShown(not saisie and enGuilde)
            page.bAnnuler:SetShown(saisie)
            page.entete:SetShown(not saisie)
            page.grille:SetShown(not saisie)
            page.form:SetShown(saisie)
            page.tJour:SetShown(not saisie)
            page.sections[#page.sections][2]:SetShown(not saisie)
            page.dJour:SetShown(not saisie)
            page.zone:SetShown(not saisie)
            page.bNouveau:SetText(T("Ajouter un événement", "Add an event"))
            page.bAnnuler:SetText(T("Annuler", "Cancel"))

            if saisie then
                page.tMois:SetText(F.espaceSortie and string.format(T("Nouvelle sortie : %s", "New outing : %s"), F.NomEspace(F.espaceSortie))
                    or T("Nouvel événement", "New event"))
                page.intro:SetText(T("Il s'affichera dans l'agenda de la guilde, chez les membres connectés qui ont GuildCore.",
                    "It will show in the guild's calendar, for online members who have GuildCore."))
                page.rTitre.nom:SetText(T("Titre", "Title"))
                if not page.saisie:HasFocus() then page.saisie:SetText(F.nouveauTitre or "") end
                page.rJour.nom:SetText(T("Jour", "Day"))
                page.rHeure.nom:SetText(T("Heure", "Hour"))
                page.rMinute.nom:SetText(T("Minutes", "Minutes"))
                page.rAjout.nom:SetText("")
                page.bAjout:SetText(T("Ajouter", "Add"))
                -- La page s'arrete sous le formulaire.
                local _, _, _, _, yEntete = page.entete:GetPoint(1)
                page.hauteur = -(yEntete or 0) + 5 * 30
                return
            end

            local m = F.mois
            page.tMois:SetText(string.format("%s %d", NomDuMois(m.mois), m.annee))
            local premier = Midi(m.annee, m.mois, 1)
            local decalage = (date("*t", premier).wday + 5) % 7
            local debutGrille = AG.DebutDuJour(premier - decalage * 86400)
            local finGrille = AG.DebutDuJour(debutGrille + 42 * 86400 + 12 * 3600)
            local parJour, duMois = {}, 0
            for _, e in ipairs(AG.Entre(debutGrille, finGrille)) do
                local j = AG.DebutDuJour(e.date or 0)
                parJour[j] = parJour[j] or {}
                table.insert(parJour[j], e)
                if date("*t", j).month == m.mois then duMois = duMois + 1 end
            end
            local j = debutGrille
            for _, b in ipairs(page.cases) do
                local d = date("*t", j)
                b.debut = j
                local ici = d.month == m.mois
                b:SetShown(ici)
                if ici then
                    local liste = parJour[j] or {}
                    b.num:SetText(d.day)
                    if j == aujourdhui then b.num:SetTextColor(OR[1], OR[2], OR[3])
                    elseif #liste > 0 then b.num:SetTextColor(1, 1, 1)
                    else b.num:SetTextColor(GRIS[1], GRIS[2], GRIS[3]) end
                    b.nb:SetText(#liste > 0 and tostring(#liste) or "")
                    b.nb:SetTextColor(OR[1], OR[2], OR[3])
                    b.tuile = #liste == 0
                    b.actif = (j == F.jour) or nil
                    Teinter(b)
                end
                j = AG.DebutDuJour(j + 36 * 3600)
            end
            if not enGuilde then
                page.intro:SetText(T("Rejoignez une guilde : son agenda s'affichera ici.", "Join a guild : its calendar will show here."))
            elseif duMois == 0 then
                page.intro:SetText(T("Rien de prévu ce mois-ci. « Ajouter un événement » pour en poser un.",
                    "Nothing planned this month. « Add an event » to plan one."))
            else
                page.intro:SetText(string.format(T("%d événement(s) de la guilde ce mois-ci. Choisissez un jour pour le détail.",
                    "%d guild event(s) this month. Pick a day for the detail."), duMois))
            end

            page.tJour:SetText(LibelleJour(F.jour, aujourdhui))
            local zone = page.zone
            for _, l in ipairs(page.lignes) do l:Hide() end
            local liste = AG.Entre(F.jour, AG.DebutDuJour(F.jour + 36 * 3600))
            local moi = NS.Appeler(UnitName, "player")
            local y = 0
            for n, e in ipairs(liste) do
                local l = page.lignes[n]
                if not l then
                    l = CreateFrame("Frame", nil, zone)
                    l:SetHeight(HAUT_LIGNE)
                    l.heure = l:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                    l.heure:SetPoint("LEFT", l, "LEFT", page.O.RETRAIT, 0)
                    l.heure:SetWidth(46)
                    l.heure:SetJustifyH("LEFT")
                    l.titre = l:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                    l.titre:SetPoint("LEFT", l.heure, "RIGHT", 6, 0)
                    l.titre:SetJustifyH("LEFT")
                    l.titre:SetWordWrap(false)
                    l.suppr = CreateFrame("Button", nil, l, "UIPanelButtonTemplate")
                    l.suppr:SetSize(90, 22)
                    l.suppr:SetPoint("RIGHT", l, "RIGHT", -10, 0)
                    l.suppr:SetText(T("Supprimer", "Delete"))
                    l.suppr:SetScript("OnClick", function(self) if self.id then AG.Supprimer(self.id) end F.Rendre() end)
                    l.auteur = l:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                    l.auteur:SetPoint("RIGHT", l.suppr, "LEFT", -10, 0)
                    l.auteur:SetJustifyH("RIGHT")
                    l.titre:SetPoint("RIGHT", l.auteur, "LEFT", -10, 0)
                    table.insert(page.focus, l.suppr)
                    page.lignes[n] = l
                end
                l:ClearAllPoints()
                l:SetPoint("TOPLEFT", zone, "TOPLEFT", 0, -y)
                l:SetPoint("RIGHT", zone, "RIGHT", 0, 0)
                l.heure:SetText(date("%H:%M", e.date or 0))
                l.titre:SetText(e.titre or "")
                l.auteur:SetText(string.format(T("par %s", "by %s"), e.auteur or "?"))
                l.auteur:SetTextColor(GRIS[1], GRIS[2], GRIS[3])
                l.suppr.id = e.id
                l.suppr:SetShown(e.auteur == moi)
                l:Show()
                y = y + HAUT_LIGNE + 6
            end
            page.dJour:SetText(#liste == 0 and T("Rien de prévu ce jour-là.", "Nothing planned that day.")
                or T("Les événements de la guilde ce jour-là.", "The guild's events that day."))
            zone:SetHeight(math.max(y, 24))
            page.hauteur = page.yZone + math.max(y, 24)
        end }
end

-- ---------------------------------------------------------------------------
-- Bivouacs et Ordres : la meme structure. En haut, des onglets (Vue
-- d'ensemble, puis chaque groupe, le sien marque) : on sait toujours ou l'on
-- est, et on change de groupe d'un clic. La vue d'ensemble est un tableau de
-- bord : son groupe en quatre cases (pres de vous, pour un groupe, prochaine
-- sortie, discussion), puis tous les groupes en cases. Le detail d'un
-- groupe : ses sorties, sa discussion (le sien seulement), ses membres en
-- ligne (du plus proche au plus loin) et hors ligne.
-- ---------------------------------------------------------------------------
local E = NS.espaces
local function CleEspace(genre, cle) return genre .. tostring(cle) end
local GRAND = 786

-- Les deux familles de groupes.
local function Faction()
    local f = NS.Appeler(UnitFactionGroup, "player")
    return f
end
local GROUPES = {
    b = {
        page = "bivouacs",
        titre = function() return T("Bivouacs", "Camps") end,
        liste = function() local r = {} for i = 1, #B.LISTE do r[i] = i end return r end,
        nom = function(i) return B.Nom(i) end,
        court = function(i)
            local n = B.Nom(i)
            if B.LISTE[i] and B.LISTE[i].maison then return (n:gsub("^La ", ""):gsub("^The ", "")) end
            return (n:gsub("^Bivouac des ", ""):gsub("^Bivouac du ", ""):gsub("' Camp$", "s"):gsub(" Camp$", ""))
        end,
        mien = function() return B.MonBivouac() end,
        contient = function(i, m) return m.bivouac == i end,
        icone = function(tex, i) tex:SetTexture(B.LISTE[i].icone) end,
        info = function(i)
            local b = B.LISTE[i]
            if b and b.min == b.max then return string.format(T("niveau %s", "level %s"), B.Tranche(i)) end
            return string.format(T("niveaux %s", "levels %s"), B.Tranche(i))
        end,
        votre = function(i)
            local b = B.LISTE[i]
            if b and b.maison then return T("Votre maison", "Your house") end
            return T("Votre bivouac", "Your camp")
        end,
        tous = function() return T("Tous les bivouacs", "All the camps") end,
        reserve = function() return T("La discussion est réservée aux membres de ce bivouac.", "The chat is reserved to this camp's members.") end,
        lecteurs = function() return T("Lue par les membres de votre bivouac qui ont GuildCore, et reprise dans leur fenêtre de discussion.",
            "Read by your camp's members who have GuildCore, and shown in their chat window.") end,
    },
    o = {
        page = "ordres",
        titre = function() return T("Ordres", "Orders") end,
        liste = function()
            -- Les classes de sa faction ; une autre classe seulement si un
            -- membre de la guilde l'a.
            local presentes = {}
            for _, m in ipairs(B.Membres()) do if m.classe then presentes[m.classe] = true end end
            local f = Faction()
            local r = {}
            for _, c in ipairs(ORDRE_CLASSES) do
                local horsFaction = (c == "SHAMAN" and f == "Alliance") or (c == "PALADIN" and f == "Horde")
                if not horsFaction or presentes[c] then table.insert(r, c) end
            end
            return r
        end,
        nom = function(c) return NomOrdre(c) end,
        court = function(c)
            local l = _G.LOCALIZED_CLASS_NAMES_MALE
            return (l and l[c]) or c
        end,
        mien = function() return MaClasse() end,
        contient = function(c, m) return m.classe == c end,
        icone = function(tex, c)
            local S = _G.CoreSuite
            if not (S and S.IconeRondeDeClasse and S.IconeRondeDeClasse(tex, c)) then tex:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark") end
        end,
        info = function() return "" end,
        votre = function() return T("Votre ordre", "Your order") end,
        tous = function() return T("Tous les ordres", "All the orders") end,
        reserve = function() return T("La discussion est réservée aux membres de cet ordre.", "The chat is reserved to this order's members.") end,
        lecteurs = function() return T("Lue par les membres de votre ordre qui ont GuildCore, et reprise dans leur fenêtre de discussion.",
            "Read by your order's members who have GuildCore, and shown in their chat window.") end,
    },
}
F.onglets = {}
F.horsLigne = {}

function F.NomEspace(cleTexte)
    local genre, cle = tostring(cleTexte):sub(1, 1), tostring(cleTexte):sub(2)
    if genre == "b" then return B.Nom(tonumber(cle)) end
    return NomOrdre(cle)
end
-- Ouvrir un groupe (son onglet) depuis n'importe ou.
function F.Entrer(genre, cle)
    local g = GROUPES[genre]
    if not g then return end
    F.onglets[genre] = cle
    F.pageVue = g.page
    if F.w then F.w.page = g.page F.w.Rendre() end
end
-- Revenir de l'agenda a l'onglet d'ou l'on venait.
function F.Revenir()
    local r = F.retour
    F.retour, F.espaceSortie = nil, nil
    if r and F.w then
        F.onglets[r.genre] = r.cle
        F.pageVue = r.page
        F.w.page = r.page
        F.w.Rendre()
    end
end
local function ProposerSortie(genre, cle)
    local g = GROUPES[genre]
    F.retour = { page = g.page, genre = genre, cle = F.onglets[genre] }
    F.espaceSortie = CleEspace(genre, cle)
    F.saisie, F.nouveauTitre = true, nil
    if F.w then F.pageVue = "agenda" F.w.page = "agenda" end
end

-- ---------------------------------------------------------------------------
-- La proximite : meme zone (en ligne), meme continent de depart (jusqu'au
-- niveau 20, d'apres la race), niveau le plus proche.
-- ---------------------------------------------------------------------------
local function Moi()
    for _, m in ipairs(B.Membres()) do if m.moi then return m end end
    return { niveau = B.MonNiveau(), zone = "", race = E and E.MaRace and E.MaRace() }
end
local function Proximite(m, moi)
    local s = math.abs((m.niveau or 1) - (moi.niveau or 1))
    if m.enLigne and moi.zone and moi.zone ~= "" and m.zone == moi.zone then s = s - 100 end
    local a, b = m.race and RACES[m.race], moi.race and RACES[moi.race]
    if a and b and a[3] == b[3] and (m.niveau or 1) <= 20 and (moi.niveau or 1) <= 20 then s = s - 10 end
    return s
end
local function TrierProches(liste, moi)
    table.sort(liste, function(x, y)
        local a, b = Proximite(x, moi), Proximite(y, moi)
        if a ~= b then return a < b end
        return x.court < y.court
    end)
end
local TANKS = { WARRIOR = true }
local SOINS = { PRIEST = true, DRUID = true, SHAMAN = true, PALADIN = true }

-- Les membres d'un groupe : en ligne (proches d'abord), hors ligne.
local function MembresDu(genre, cle)
    local g = GROUPES[genre]
    local enLigne, horsLigne = {}, {}
    for _, m in ipairs(B.Membres()) do
        if g.contient(cle, m) then table.insert(m.enLigne and enLigne or horsLigne, m) end
    end
    TrierProches(enLigne, Moi())
    table.sort(horsLigne, function(x, y)
        if (x.heures or 0) ~= (y.heures or 0) then return (x.heures or 0) < (y.heures or 0) end
        return x.court < y.court
    end)
    return enLigne, horsLigne
end

-- ---------------------------------------------------------------------------
-- Les elements : la marque « c'est le mien » (son portrait dans l'anneau
-- d'or), les onglets, les cases du tableau de bord.
-- ---------------------------------------------------------------------------
local function MarqueMoi(parent, taille)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(taille, taille)
    f.portrait = f:CreateTexture(nil, "ARTWORK")
    f.portrait:SetAllPoints()
    local S = _G.CoreSuite
    if S and S.ArrondirSansBord then S.ArrondirSansBord(f.portrait)
    elseif f.portrait.SetMask then pcall(f.portrait.SetMask, f.portrait, "Interface\\CharacterFrame\\TempPortraitAlphaMask") end
    f.anneau = f:CreateTexture(nil, "OVERLAY")
    f.anneau:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    f.anneau:SetSize(taille * 2.7, taille * 2.7)
    f.anneau:SetPoint("TOPLEFT", f, "TOPLEFT", -taille * 0.3, taille * 0.3)
    f.Rafraichir = function(self) pcall(SetPortraitTexture, self.portrait, "player") end
    f:Rafraichir()
    return f
end

-- La rangee d'onglets du jeu (ceux de CraftCore), en haut de la page.
local function PoserOnglets(page, genre)
    local g = GROUPES[genre]
    local ids = g.liste()
    local mien = g.mien()
    local actuel = F.onglets[genre]
    local items = { { id = nil, texte = T("Vue d'ensemble", "Overview") } }
    for _, id in ipairs(ids) do table.insert(items, { id = id, texte = g.court(id), mien = id == mien }) end
    page.onglets = page.onglets or {}
    local mesure = page.mesure or page.cadre:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    page.mesure = mesure
    mesure:Hide()
    local largeurs, total = {}, 0
    for i, it in ipairs(items) do
        mesure:SetText(it.texte)
        largeurs[i] = math.floor((mesure:GetStringWidth() or 60) + 30)
        total = total + largeurs[i] + 2
    end
    local echelle = total > GRAND and (GRAND / total) or 1
    local precedent
    for i, it in ipairs(items) do
        local o = page.onglets[i]
        if not o then
            local ok, cree = pcall(CreateFrame, "Button", nil, page.cadre, "PanelTopTabButtonTemplate")
            if not ok or not cree then ok, cree = pcall(CreateFrame, "Button", nil, page.cadre, "PanelTabButtonTemplate") end
            if not ok or not cree then cree = CreateFrame("Button", nil, page.cadre, "UIPanelButtonTemplate") end
            o = cree
            o:SetHeight(28)
            o:SetScript("OnClick", function(self) F.onglets[self.genre] = self.id F.Rendre() end)
            -- A la manette, les onglets se changent avec les gachettes
            -- (changerOnglet) : la croix ne sert qu'au contenu.
            page.onglets[i] = o
        end
        o.genre, o.id = genre, it.id
        o:SetText(it.texte)
        o:ClearAllPoints()
        if precedent then o:SetPoint("LEFT", precedent, "RIGHT", 2, 0)
        else o:SetPoint("TOPLEFT", page.cadre, "TOPLEFT", 0, 0) end
        precedent = o
        local actif = it.id == actuel
        if actif then
            if _G.PanelTemplates_SelectTab then pcall(_G.PanelTemplates_SelectTab, o) end
            o:SetAlpha(1)
        else
            if _G.PanelTemplates_DeselectTab then pcall(_G.PanelTemplates_DeselectTab, o) end
            o:SetAlpha(0.8)
        end
        local l = math.floor(largeurs[i] * echelle)
        o:SetWidth(l)
        local fs = o.GetFontString and o:GetFontString()
        if fs then
            fs:SetWidth(l - 14)
            fs:SetWordWrap(false)
            fs:ClearAllPoints()
            fs:SetPoint("CENTER", o, "BOTTOM", 0, actif and 15 or 11)
        end
        o:Show()
    end
    for i = #items + 1, #page.onglets do page.onglets[i]:Hide() end
    return 38
end

-- Une case du tableau de bord (la tuile de l'agenda) : un titre en or et
-- jusqu'a trois lignes ; toute la case se clique.
local function Case(page)
    return Pool(page, "case", function()
        local f = Tuile(page.cadre)
        f.titre = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        f.titre.couleurPropre = true
        f.titre:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -10)
        f.titre:SetPoint("RIGHT", f, "RIGHT", -12, 0)
        f.titre:SetJustifyH("LEFT")
        f.titre:SetWordWrap(false)
        f.lignes = {}
        for k = 1, 3 do
            local fs = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            fs:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -12 - k * 18)
            fs:SetPoint("RIGHT", f, "RIGHT", -12, 0)
            fs:SetJustifyH("LEFT")
            fs:SetWordWrap(false)
            fs.couleurPropre = true
            f.lignes[k] = fs
        end
        f:HookScript("OnClick", function(self) if self.auClic then self.auClic() F.Rendre() end end)
        f:HookScript("OnEnter", function(self)
            if self.bulle then
                GameTooltip:SetOwner(self, "ANCHOR_NONE")
                GameTooltip:ClearAllPoints()
                local fen = _G.GuildCoreFenetre
                if fen then GameTooltip:SetPoint("TOPLEFT", fen, "TOPRIGHT", 8, 0) else GameTooltip:SetPoint("CENTER") end
                GameTooltip:SetText(self.bulle, 1, 1, 1, 1, true)
                local S = _G.CoreSuite
                if S and S.EnTete then S.EnTete(GameTooltip, "GuildCore") end
                GameTooltip:Show()
            end
        end)
        f:HookScript("OnLeave", function() GameTooltip:Hide() end)
        table.insert(page.focus, f)
        return f
    end)
end
local function Ligne(fs, texte, r, g, b)
    fs:SetText(texte or "")
    fs:SetTextColor(r or 1, g or 1, b or 1)
end
local function Hex(classe)
    local c = _G.RAID_CLASS_COLORS and classe and _G.RAID_CLASS_COLORS[classe]
    if not c then return "ffffffff" end
    return string.format("ff%02x%02x%02x", c.r * 255, c.g * 255, c.b * 255)
end

-- Une case de groupe (la rangee « tous les groupes ») : icone, nom, info,
-- en ligne ; le sien a le bord d'or et sa marque.
local function CaseGroupe(page)
    return Pool(page, "caseGroupe", function()
        local f = Tuile(page.cadre)
        f.icone = f:CreateTexture(nil, "ARTWORK")
        f.icone:SetSize(28, 28)
        f.icone:SetPoint("TOP", f, "TOP", 0, -10)
        local function Texte(y, police)
            local fs = f:CreateFontString(nil, "OVERLAY", police)
            fs:SetPoint("TOP", f, "TOP", 0, y)
            fs:SetPoint("LEFT", f, "LEFT", 4, 0)
            fs:SetPoint("RIGHT", f, "RIGHT", -4, 0)
            fs:SetJustifyH("CENTER")
            fs:SetWordWrap(false)
            fs.couleurPropre = true
            return fs
        end
        f.nom = Texte(-44, "GameFontNormalSmall")
        f.info = Texte(-60, "GameFontHighlightSmall")
        f.enLigne = Texte(-76, "GameFontHighlightSmall")
        f:HookScript("OnClick", function(self) if self.auClic then self.auClic() F.Rendre() end end)
        table.insert(page.focus, f)
        return f
    end)
end

-- La discussion : l'heure, le nom a la couleur de sa classe, le texte ;
-- comme le chat du jeu.
local function PoserMessage(page, y, msg, classes)
    local l = Pool(page, "msg", function()
        local f = CreateFrame("Frame", nil, page.cadre)
        f:SetSize(page.O.LARGEUR - 10, 18)
        f.fs = f:CreateFontString(nil, "OVERLAY", "ChatFontNormal")
        f.fs:SetPoint("TOPLEFT", f, "TOPLEFT", page.O.RETRAIT, 0)
        f.fs:SetWidth(page.O.LARGEUR - 20 - page.O.RETRAIT)
        f.fs:SetJustifyH("LEFT")
        f.fs:SetWordWrap(true)
        f.fs.couleurPropre = true
        return f
    end)
    l:ClearAllPoints()
    l:SetPoint("TOPLEFT", page.cadre, "TOPLEFT", 0, -y)
    l.fs:SetText(string.format("|cff8c8c8c%s|r  |c%s%s|r : %s", date("%H:%M", msg.quand or 0), Hex(classes[msg.auteur]),
        tostring(msg.auteur), tostring(msg.texte)))
    l.fs:SetTextColor(1, 1, 1)
    local h = math.max(16, math.ceil(l.fs:GetStringHeight() or 16))
    l:SetHeight(h)
    return y + h + 3
end
-- La saisie de la discussion (une par page), avec son invite quand elle est
-- vide.
local function PoserSaisie(page, y, genre, cle)
    local O = page.O
    if not page.disc then
        local r = CreateFrame("Frame", nil, page.cadre)
        r:SetSize(O.LARGEUR - 10, 24)
        r.saisie = CreateFrame("EditBox", nil, r, "InputBoxTemplate")
        r.saisie:SetHeight(20)
        r.saisie:SetAutoFocus(false)
        r.saisie:SetMaxLetters(200)
        r.saisie:SetPoint("LEFT", r, "LEFT", O.RETRAIT + 6, 0)
        r.saisie:SetPoint("RIGHT", r, "RIGHT", -10, 0)
        r.invite = r.saisie:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        r.invite:SetPoint("LEFT", r.saisie, "LEFT", 2, 0)
        local function Invite() r.invite:SetShown((r.saisie:GetText() or "") == "" and not r.saisie:HasFocus()) end
        r.saisie:SetScript("OnEditFocusGained", Invite)
        r.saisie:SetScript("OnEditFocusLost", Invite)
        r.saisie:SetScript("OnTextChanged", Invite)
        r.saisie:SetScript("OnEnterPressed", function(self)
            local t = self:GetText()
            if t and t:match("%S") and r.cle then E.Dire(r.cle, t) E.MarquerLu(r.cle) end
            self:SetText("")
            F.Rendre()
            self:SetFocus()
        end)
        r.saisie:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        r.Invite = Invite
        table.insert(page.focus, r.saisie)
        page.disc = r
    end
    local r = page.disc
    r.cle = CleEspace(genre, cle)
    r.invite:SetText(T("Écrire un message, puis Entrée pour l'envoyer", "Write a message, then Enter to send it"))
    r.Invite()
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", page.cadre, "TOPLEFT", 0, -y)
    r:Show()
    return y + 30
end

-- ---------------------------------------------------------------------------
-- Le tableau de bord (onglet Vue d'ensemble).
-- ---------------------------------------------------------------------------
local function TableauDeBord(page, genre, y)
    local g = GROUPES[genre]
    local mien = g.mien()
    local cleMien = CleEspace(genre, mien)
    local enLigne, horsLigne = MembresDu(genre, mien)
    local ouvrirMien = function() F.onglets[genre] = mien end
    y = PoserTitre(page, y, g.nom(mien), g.votre(mien) .. (g.info(mien) ~= "" and ("  ·  " .. g.info(mien)) or ""), nil, nil,
        { T("Proposer une sortie", "Plan an outing"), function() ProposerSortie(genre, mien) end })
    y = PoserTexte(page, y, string.format(T("%d membres, dont %d en ligne. Cliquez sur une case pour ouvrir votre groupe.",
        "%d members, %d of them online. Click a box to open your group."), #enLigne + #horsLigne, #enLigne), true)
    -- Les quatre cases.
    local ecart = 8
    local lc = math.floor((GRAND - 3 * ecart) / 4)
    local cases = {}
    for k = 1, 4 do
        local c = Case(page)
        c:SetSize(lc, 92)
        c:ClearAllPoints()
        c:SetPoint("TOPLEFT", page.cadre, "TOPLEFT", (k - 1) * (lc + ecart), -y)
        c.auClic = ouvrirMien
        c.actif, c.tuile = nil, nil
        Teinter(c)
        for _, fs in ipairs(c.lignes) do Ligne(fs, "") end
        c.titre:SetTextColor(1, 0.82, 0)
        cases[k] = c
    end
    -- 1. Pres de vous : les trois plus proches en ligne.
    local proches = {}
    for _, m in ipairs(enLigne) do if not m.moi then table.insert(proches, m) end end
    cases[1].titre:SetText(T("Près de vous", "Near you"))
    cases[1].bulle = T("Les membres en ligne de votre groupe, du plus proche au plus loin : même zone, même continent de départ (race), niveau le plus proche.",
        "Your group's online members, closest first : same zone, same starting continent (race), closest level.")
    local moi = Moi()
    local memeZone, memeNiveau = 0, 0
    for _, m in ipairs(proches) do
        if moi.zone and moi.zone ~= "" and m.zone == moi.zone then memeZone = memeZone + 1 end
        if math.abs((m.niveau or 1) - (moi.niveau or 1)) <= B.ECART then memeNiveau = memeNiveau + 1 end
    end
    Ligne(cases[1].lignes[1], string.format(T("En ligne : %d", "Online : %d"), #proches))
    Ligne(cases[1].lignes[2], string.format(T("Dans votre zone : %d", "In your zone : %d"), memeZone))
    Ligne(cases[1].lignes[3], string.format(T("À votre niveau : %d", "At your level : %d"), memeNiveau))
    -- 2. Pour un groupe : tanks, soigneurs, autres en ligne.
    local tanks, soins, autres = 0, 0, 0
    for _, m in ipairs(proches) do
        if TANKS[m.classe] then tanks = tanks + 1 elseif SOINS[m.classe] then soins = soins + 1 else autres = autres + 1 end
    end
    cases[2].titre:SetText(T("Pour un groupe", "For a group"))
    cases[2].bulle = T("Qui est en ligne dans votre groupe, par rôle : guerriers pour tanker, prêtres, druides, chamans et paladins pour soigner.",
        "Who is online in your group, by role : warriors to tank, priests, druids, shamans and paladins to heal.")
    Ligne(cases[2].lignes[1], string.format(T("Tanks : %d", "Tanks : %d"), tanks))
    Ligne(cases[2].lignes[2], string.format(T("Soigneurs : %d", "Healers : %d"), soins))
    Ligne(cases[2].lignes[3], string.format(T("Autres : %d", "Others : %d"), autres))
    -- 3. Prochaine sortie.
    local sortie = ProchaineSortie(cleMien)
    cases[3].titre:SetText(T("Prochaine sortie", "Next outing"))
    cases[3].bulle = T("Les sorties de votre groupe sont aussi dans l'agenda de la guilde.", "Your group's outings are also in the guild calendar.")
    if sortie then
        Ligne(cases[3].lignes[1], date("%d/%m  %H:%M", sortie.date or 0), 1, 0.82, 0)
        Ligne(cases[3].lignes[2], sortie.titre or "")
        Ligne(cases[3].lignes[3], string.format(T("par %s", "by %s"), sortie.auteur or "?"), 0.8, 0.8, 0.8)
    else
        Ligne(cases[3].lignes[1], T("Aucune sortie prévue.", "No outing planned."), 0.8, 0.8, 0.8)
        Ligne(cases[3].lignes[2], T("Bouton en haut à droite", "Button at the top right"), 0.8, 0.8, 0.8)
        Ligne(cases[3].lignes[3], T("pour en proposer une.", "to plan one."), 0.8, 0.8, 0.8)
    end
    -- 4. Discussion : les non lus et le dernier message.
    local msgs = E.Messages(cleMien)
    local nonLus = E.NonLus(cleMien)
    cases[4].titre:SetText(T("Discussion", "Chat"))
    cases[4].bulle = g.lecteurs()
    if nonLus > 0 then Ligne(cases[4].lignes[1], string.format(T("%d nouveau(x) message(s)", "%d new message(s)"), nonLus), 1, 0.82, 0)
    else Ligne(cases[4].lignes[1], T("Rien de nouveau.", "Nothing new."), 0.8, 0.8, 0.8) end
    local classes = {}
    for _, m in ipairs(B.Membres()) do classes[m.court] = m.classe end
    Ligne(cases[4].lignes[2], string.format(T("Messages : %d", "Messages : %d"), #msgs))
    local dernier = msgs[#msgs]
    if dernier then Ligne(cases[4].lignes[3], string.format(T("Dernier : %s", "Last : %s"), date("%d/%m %H:%M", dernier.quand or 0)), 0.8, 0.8, 0.8)
    else Ligne(cases[4].lignes[3], T("Écrivez le premier message.", "Write the first message."), 0.8, 0.8, 0.8) end
    y = y + 92 + 18
    -- Tous les groupes, en cases.
    y = PoserTitre(page, y, g.tous())
    y = PoserTexte(page, y, T("Cliquez sur un groupe pour voir ses membres et ses sorties. Le vôtre a le bord doré.",
        "Click a group to see its members and outings. Yours has the golden border."), true)
    local ids = g.liste()
    -- Sept cases par rangee, la meme taille pour les bivouacs et les ordres.
    local e2, parRangee = 6, 7
    local lg = math.floor((GRAND - (parRangee - 1) * e2) / parRangee)
    for k, id in ipairs(ids) do
        local c = CaseGroupe(page)
        c:SetSize(lg, 96)
        c:ClearAllPoints()
        local col, rangee = (k - 1) % parRangee, math.floor((k - 1) / parRangee)
        c:SetPoint("TOPLEFT", page.cadre, "TOPLEFT", col * (lg + e2), -(y + rangee * (96 + e2)))
        g.icone(c.icone, id)
        local n, enL = 0, 0
        for _, m in ipairs(B.Membres()) do
            if g.contient(id, m) then n = n + 1 if m.enLigne then enL = enL + 1 end end
        end
        -- Les bivouacs pas encore atteints : grises (toujours ouvrables),
        -- pour montrer le chemin qui reste.
        local aVenir = genre == "b" and type(id) == "number" and type(mien) == "number" and id > mien
        c.nom:SetText(g.court(id))
        c.info:SetText(genre == "b" and B.Tranche(id) or string.format(T("%d membres", "%d members"), n))
        c.enLigne:SetText(string.format(T("%d en ligne", "%d online"), enL))
        c.icone:SetDesaturated(aVenir)
        if aVenir then
            c.nom:SetTextColor(0.5, 0.5, 0.5)
            c.info:SetTextColor(0.5, 0.5, 0.5)
            c.enLigne:SetTextColor(0.5, 0.5, 0.5)
            c.icone:SetAlpha(0.6)
        else
            c.nom:SetTextColor(1, 0.82, 0)
            c.info:SetTextColor(1, 1, 1)
            if enL > 0 then c.enLigne:SetTextColor(VERT[1], VERT[2], VERT[3]) else c.enLigne:SetTextColor(0.8, 0.8, 0.8) end
            c.icone:SetAlpha(1)
        end
        c.actif = id == mien or nil
        c.tuile = aVenir or nil
        Teinter(c)
        c.auClic = function() F.onglets[genre] = id end
    end
    local rangees = math.max(1, math.ceil(#ids / parRangee))
    return y + rangees * (96 + e2) + 4
end

-- ---------------------------------------------------------------------------
-- Le detail d'un groupe (son onglet).
-- ---------------------------------------------------------------------------
local function Detail(page, genre, cle, y)
    local g = GROUPES[genre]
    local cleE = CleEspace(genre, cle)
    local chezMoi = cle == g.mien()
    local enLigne, horsLigne = MembresDu(genre, cle)
    local droite = chezMoi and ("|cffffd100" .. g.votre(cle) .. "|r" .. (g.info(cle) ~= "" and ("  ·  " .. g.info(cle)) or "")) or g.info(cle)
    y = PoserTitre(page, y, g.nom(cle), droite, nil, nil,
        chezMoi and { T("Proposer une sortie", "Plan an outing"), function() ProposerSortie(genre, cle) end } or nil)
    local resume = string.format(T("%d membres, dont %d en ligne.", "%d members, %d of them online."), #enLigne + #horsLigne, #enLigne)
    if genre == "o" then
        local refs = E.Referents(cle)
        resume = resume .. "  " .. (#refs > 0 and (T("Référents : ", "Referents : ") .. table.concat(refs, ", "))
            or T("Pas encore de référents : le maître de guilde les désigne dans Paramètres.", "No referents yet : the guild master appoints them in Settings."))
    end
    y = PoserTexte(page, y, resume, true)
    -- Les sorties (30 jours).
    local maintenant = NS.Appeler(time) or 0
    local sorties = {}
    for _, e in ipairs(AG.Entre(AG.DebutDuJour(maintenant), maintenant + 30 * 86400)) do
        if e.espace == cleE then table.insert(sorties, e) end
    end
    y = PoserTitre(page, y + 6, T("Sorties", "Outings"), tostring(#sorties))
    if #sorties == 0 then
        y = PoserTexte(page, y, chezMoi and T("Aucune sortie prévue. Proposez-en une avec le bouton en haut à droite : elle s'affiche ici et dans l'agenda.",
            "No outing planned. Plan one with the button at the top right : it shows here and in the calendar.")
            or T("Aucune sortie prévue.", "No outing planned."), true)
    else
        for _, e in ipairs(sorties) do
            y = PoserTexte(page, y, string.format("|cffffd100%s|r  %s  |cffcccccc%s|r", date("%d/%m %H:%M", e.date or 0), e.titre or "",
                string.format(T("par %s", "by %s"), e.auteur or "?")), false)
        end
    end
    -- La discussion : seulement chez soi.
    if chezMoi then
        y = PoserTitre(page, y + 6, T("Discussion", "Chat"))
        y = PoserTexte(page, y, g.lecteurs(), true)
        local classes = {}
        for _, m in ipairs(B.Membres()) do classes[m.court] = m.classe end
        local msgs = E.Messages(cleE)
        if #msgs == 0 then y = PoserTexte(page, y, T("Personne n'a encore écrit ici.", "Nobody has written here yet."), true) end
        for i = math.max(1, #msgs - 9), #msgs do y = PoserMessage(page, y, msgs[i], classes) end
        y = PoserSaisie(page, y + 2, genre, cle)
        E.MarquerLu(cleE)
    else
        if page.disc then page.disc:Hide() end
        y = PoserTexte(page, y + 4, g.reserve(), true)
    end
    -- Les membres en ligne, du plus proche au plus loin.
    y = PoserTitre(page, y + 6, T("En ligne", "Online"), "|cff59d959" .. #enLigne .. "|r")
    y = PoserTexte(page, y, T("Du plus proche au plus loin de vous : même zone, même continent de départ, niveau proche. Cliquez sur un membre pour lui chuchoter ou l'inviter.",
        "Closest to you first : same zone, same starting continent, close level. Click a member to whisper or invite them."), true)
    if #enLigne == 0 then y = PoserTexte(page, y, T("Personne en ligne pour l'instant.", "Nobody online for now."), true)
    else
        y = PoserLegende(page, y)
        y = PoserEntetes(page, y, COLS_MEMBRES, true)
        for _, m in ipairs(enLigne) do y = PoserMembre(page, y, m) end
    end
    -- Hors ligne, replie par defaut.
    local k = genre .. tostring(cle)
    local ouvert = F.horsLigne[k] == true
    y = PoserTitre(page, y + 6, T("Hors ligne", "Offline"), tostring(#horsLigne), ouvert, function() F.horsLigne[k] = not ouvert end)
    if ouvert then
        if #horsLigne > 0 then y = PoserEntetes(page, y, COLS_MEMBRES, true) end
        for _, m in ipairs(horsLigne) do y = PoserMembre(page, y, m) end
    end
    return y
end

local function PageGroupes(genre, cle, icone)
    local g = GROUPES[genre]
    return { cle = cle, icone = icone,
        libelle = g.titre,
        construire = function() end,
        -- Gachettes de la manette : l'onglet precedent ou suivant (en boucle).
        changerOnglet = function(pas)
            local ordre = { false }
            for _, id in ipairs(g.liste()) do table.insert(ordre, id) end
            local actuel = F.onglets[genre]
            local rang = 1
            for k, id in ipairs(ordre) do if id == actuel or (id == false and actuel == nil) then rang = k end end
            rang = ((rang - 1 + pas) % #ordre) + 1
            local v = ordre[rang]
            F.onglets[genre] = v ~= false and v or nil
        end,
        rendre = function(page)
            -- En arrivant sur la page : la vue d'ensemble.
            if F.pageVue ~= cle then F.onglets[genre] = nil end
            F.pageVue = cle
            ViderPools(page)
            if page.disc then page.disc:Hide() end
            B.Actualiser()
            if not B.EnGuilde() then
                for _, o in ipairs(page.onglets or {}) do o:Hide() end
                page.hauteur = PasEnGuilde(page, 0)
                return
            end
            -- Un onglet d'un groupe qui n'existe plus : la vue d'ensemble.
            local actuel = F.onglets[genre]
            if actuel ~= nil then
                local existe = false
                for _, id in ipairs(g.liste()) do if id == actuel then existe = true end end
                if not existe then F.onglets[genre] = nil actuel = nil end
            end
            local y = PoserOnglets(page, genre)
            if actuel == nil then y = TableauDeBord(page, genre, y) else y = Detail(page, genre, actuel, y) end
            page.hauteur = y
        end }
end
local function PageBivouacs() return PageGroupes("b", "bivouacs", "Interface\\Icons\\Spell_Fire_Fire") end
local function PageOrdres() return PageGroupes("o", "ordres", "Interface\\Icons\\INV_Misc_Book_11") end

-- ---------------------------------------------------------------------------
function F.Construire()
    local S = _G.CoreSuite
    if F.w or not (S and S.FenetreAPages) then return F.w end
    F.w = S.FenetreAPages({
        nom = "GuildCoreFenetre", cle = "GuildCore", icone = "Interface\\Icons\\INV_Misc_TabardPVP_01",
        titre = function() return "GuildCore" end,
        pages = { PageAgenda(), PageBivouacs(), PageOrdres(), PageMembres(), PageReglages() },
        sansBande = true,
    })
    -- La fenetre rouverte : chaque page revient a son etat par defaut.
    if F.w and F.w.cadre and F.w.cadre.HookScript then F.w.cadre:HookScript("OnShow", function() F.pageVue = nil end) end
    local fen = _G.GuildCoreFenetre
    if fen and fen.HookScript and not (F.w and F.w.cadre) then fen:HookScript("OnShow", function() F.pageVue = nil end) end
    return F.w
end

function F.Rendre()
    if F.w and F.w.Rendre then pcall(F.w.Rendre) end
end

function F.Ouvrir()
    local S = _G.CoreSuite
    if F.Construire() and S and S.Ouvrir then S.Ouvrir("GuildCore") return true end
    return false
end
