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
local HAUT_LIGNE, ECART_LIGNE = 20, 2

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
-- Les langues des ambassades : leur nom, et l'adjectif de l'ambassade.
local LANGUES_NOMS = {
    fr = { "Français", "French", "francophone", "French-speaking" },
    en = { "Anglais", "English", "anglophone", "English-speaking" },
    de = { "Allemand", "German", "germanophone", "German-speaking" },
    es = { "Espagnol", "Spanish", "hispanophone", "Spanish-speaking" },
    it = { "Italien", "Italian", "italophone", "Italian-speaking" },
    ru = { "Russe", "Russian", "russophone", "Russian-speaking" },
    zh = { "Chinois", "Chinese", "sinophone", "Chinese-speaking" },
}
local LANGUES_ORDRE = { "fr", "en", "de", "es", "it", "ru", "zh" }
local function NomDeLangue(cle)
    local x = LANGUES_NOMS[cle]
    return x and T(x[1], x[2]) or tostring(cle or "")
end
local function NomsDeLangues(liste)
    local t = {}
    for _, c in ipairs(liste or {}) do table.insert(t, NomDeLangue(c)) end
    return table.concat(t, ", ")
end
local function Parle(m, cle)
    for _, c in ipairs(m.langues or {}) do if c == cle then return true end end
    return false
end
local NomDeRace
local function Fiche(m, ancre)
    GameTooltip:SetOwner(ancre, "ANCHOR_NONE")
    GameTooltip:ClearAllPoints()
    local fen = _G.GuildCoreFenetre
    if fen then GameTooltip:SetPoint("TOPLEFT", fen, "TOPRIGHT", 8, 0) else GameTooltip:SetPoint("CENTER") end
    GameTooltip:SetText(m.court, CouleurClasse(m.classe))
    GameTooltip:AddLine(string.format(T("Niveau %d, %s", "Level %d, %s"), m.niveau, B.Nom(m.bivouac)), 1, 1, 1)
    GameTooltip:AddLine(m.race and NomDeRace(m.race) or T("Race inconnue : il n'a pas GuildCore.", "Unknown race : no GuildCore."), 0.8, 0.8, 0.8)
    if m.langues and #m.langues > 0 then
        GameTooltip:AddLine(string.format(T("Parle : %s", "Speaks : %s"), NomsDeLangues(m.langues)), 0.8, 0.8, 0.8)
    end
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
F.filtres = { texte = "", statut = "", bivouac = "", classe = "", race = "", langue = "" }
F.tri = { cle = "vu", descendant = false }
local function Trier(liste)
    local cle, desc = F.tri.cle, F.tri.descendant
    local function v(m)
        if cle == "nom" then return m.court:lower() end
        if cle == "niveau" then return m.niveau end
        if cle == "race" then return m.race and NomDeRace(m.race) or "~" end
        if cle == "grade" then return m.rang end
        -- Le passage tel qu'il est affiche : en ligne, puis par jour ; le
        -- meme jour, par nom (l'ordre se voit).
        if m.enLigne then return -1 end
        local h = tonumber(m.heures)
        if not h then return 99999 end
        return h < 24 and 0 or math.floor(h / 24)
    end
    table.sort(liste, function(a, b)
        local x, y = v(a), v(b)
        if x == y then return a.court:lower() < b.court:lower() end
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
            -- Une seule ligne de filtres : la recherche, puis une liste par
            -- critere ; chaque liste dit son critere quand elle montre tout.
            page.rFiltres = O.Rangee(26)
            local S = _G.CoreSuite
            local gauche = O.RETRAIT
            local dispo = O.LARGEUR - 10 - gauche - 10
            local ecart = 8
            local lSaisie = math.floor(dispo * 0.16)
            local lListe = math.floor((dispo - lSaisie - 5 * ecart) / 5)
            page.saisie = O.Saisie(page.rFiltres, lSaisie, function(v) F.filtres.texte = v or "" end)
            page.saisie:ClearAllPoints()
            page.saisie:SetPoint("LEFT", page.rFiltres, "LEFT", gauche + 6, 0)
            page.saisie:SetScript("OnTextChanged", function(self, user)
                page.invite:SetShown((self:GetText() or "") == "" and not self:HasFocus())
                if user then F.filtres.texte = self:GetText() or "" F.garderFiltres = true F.Rendre() end
            end)
            page.invite = page.saisie:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            page.invite:SetPoint("LEFT", page.saisie, "LEFT", 2, 0)
            page.saisie:HookScript("OnEditFocusGained", function() page.invite:Hide() end)
            page.saisie:HookScript("OnEditFocusLost", function(self) page.invite:SetShown((self:GetText() or "") == "") end)
            local x = gauche + 6 + lSaisie + ecart
            local function Filtre(options, cle)
                local li = S.ListeDeroulante(page.rFiltres, options, function() return F.filtres[cle] or "" end,
                    function(v) F.filtres[cle] = v end,
                    function() F.garderFiltres = true F.Rendre() end,
                    function(o) table.insert(page.focus, o) return o end)
                li:SetWidth(lListe)
                if li.bouton then li.bouton:SetWidth(lListe) end
                li:ClearAllPoints()
                li:SetPoint("LEFT", page.rFiltres, "LEFT", x, 0)
                x = x + lListe + ecart
                table.insert(page.controles, li)
                return li
            end
            Filtre({ { "", function() return T("Tous les membres", "All members") end },
                { "enligne", function() return T("En ligne", "Online") end } }, "statut")
            Filtre(function()
                local o = { { "", function() return T("Toutes les classes", "All classes") end } }
                for _, c in ipairs(ORDRE_CLASSES) do table.insert(o, { c, function() return NomDeClasse(c) end }) end
                return o
            end, "classe")
            Filtre(function()
                local o = { { "", function() return T("Toutes les races", "All races") end } }
                for _, r in ipairs({ "Human", "Dwarf", "Gnome", "NightElf", "Orc", "Troll", "Tauren", "Scourge" }) do
                    table.insert(o, { r, function() return NomDeRace(r) end })
                end
                table.insert(o, { "?", function() return T("Race inconnue", "Unknown race") end })
                return o
            end, "race")
            Filtre(function()
                local o = { { "", function() return T("Tous les bivouacs", "All camps") end } }
                for i = 1, #B.LISTE do table.insert(o, { tostring(i), function() return B.Nom(i) end }) end
                return o
            end, "bivouac")
            Filtre(function()
                local o = { { "", function() return T("Toutes les langues", "All languages") end } }
                for _, c in ipairs(LANGUES_ORDRE) do table.insert(o, { c, function() return NomDeLangue(c) end }) end
                table.insert(o, { "?", function() return T("Langue inconnue", "Unknown language") end })
                return o
            end, "langue")
            page.yListe = page.y + 6
        end,
        rendre = function(page)
            if F.pageVue ~= "membres" and not F.garderFiltres then F.filtres = { texte = "", statut = "", bivouac = "", classe = "", race = "", langue = "" } end
            F.garderFiltres = nil
            F.pageVue = "membres"
            ViderPools(page)
            B.Actualiser()
            page.t1:SetText(T("Les membres", "The members"))
            page.rFiltres.nom:SetText("")
            page.invite:SetText(T("Nom", "Name"))
            if not page.saisie:HasFocus() then page.saisie:SetText(F.filtres.texte or "") end
            page.invite:SetShown((page.saisie:GetText() or "") == "" and not page.saisie:HasFocus())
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
                    and ((f.langue or "") == "" or (f.langue == "?" and not (m.langues and #m.langues > 0)) or Parle(m, f.langue))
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
-- Parametres : le suivi de la guilde (les memes reglages que le suivi des
-- quetes), puis les trois referents de chaque ordre (designes par un
-- officier).
-- ---------------------------------------------------------------------------
local function PageReglages()
    return { cle = "reglages", icone = "Interface\\Icons\\INV_Misc_Gear_01",
        libelle = function() return T("Paramètres", "Settings") end,
        construire = function(page, O)
            -- Le suivi de la guilde : les memes reglages que le suivi des
            -- quetes de QuestCore (la taille du texte est celle du suivi des
            -- quetes, comme Mes fabrications). Apres chaque changement, le
            -- suivi est reapplique.
            local function SVR() return F.suivi.Reglages() end
            local function Appliquer() if F.suivi and F.suivi.Appliquer then pcall(F.suivi.Appliquer) end end
            local function Pct(v) return string.format("%d %%", math.floor(v * 100 + 0.5)) end
            page.t1 = O.Section()
            page.rAfficher = O.Rangee()
            page.cAfficher = O.Case(page.rAfficher, function(oui)
                if F.suivi and F.suivi.Afficher then pcall(F.suivi.Afficher, oui and true or false) end
                Appliquer()
            end)
            page.cAfficher:SetPoint("RIGHT", page.rAfficher, "RIGHT", -10, 0)
            page.rRepos = O.Rangee()
            O.Liste(page.rRepos, { { "visible", function() return T("Visible", "Visible") end },
                { "survol", function() return T("Au survol seulement", "On hover only") end } },
                function() return SVR().modeRepos end, function(v) SVR().modeRepos = v Appliquer() end)
            page.rAlphaRepos = O.Rangee()
            O.Curseur(page.rAlphaRepos, 0, 1, 0.05, function() return SVR().alphaRepos end,
                function(v) SVR().alphaRepos = v Appliquer() end, Pct, nil, 0.25)
            page.rAlphaMouvement = O.Rangee()
            O.Curseur(page.rAlphaMouvement, 0, 1, 0.05, function() return SVR().alphaMouvement end,
                function(v) SVR().alphaMouvement = v Appliquer() end, Pct, nil, 0.25)
            page.rAlphaSurvol = O.Rangee()
            O.Curseur(page.rAlphaSurvol, 0.1, 1, 0.05, function() return SVR().alphaSurvol end,
                function(v) SVR().alphaSurvol = v Appliquer() end, Pct, nil, 0.25)
            page.rCombat = O.Rangee()
            O.Liste(page.rCombat, { { "normal", function() return T("Comme d'habitude", "As usual") end },
                { "estompe", function() return T("Estompé", "Faded") end },
                { "cache", function() return T("Caché", "Hidden") end } },
                function() return SVR().modeCombat end, function(v) SVR().modeCombat = v Appliquer() end)
            page.rAncrer = O.Rangee()
            page.cAncrer = O.Case(page.rAncrer, function(oui)
                local SI = NS.suite or _G.CoreSuite
                if SI and SI.PoserAncre then SI.PoserAncre("GuildCoreSuivi", oui and true or false) end
                Appliquer()
            end)
            page.cAncrer:SetPoint("RIGHT", page.rAncrer, "RIGHT", -10, 0)
            page.rCentrer = O.Rangee()
            page.bCentrer = O.Bouton(page.rCentrer, 90, function()
                if F.suivi and F.suivi.Centrer then pcall(F.suivi.Centrer) end
                Appliquer()
            end)
            page.bCentrer:SetPoint("RIGHT", page.rCentrer, "RIGHT", -10, 0)
            -- Les langues parlees : celle du jeu est cochee d'office ; les
            -- autres s'ajoutent, et ouvrent les ambassades correspondantes.
            page.tLangues = O.Section()
            page.introLangues = O.Detail(28)
            page.langues = {}
            for _, cle in ipairs(LANGUES_ORDRE) do
                local r = O.Rangee()
                r.case = O.Case(r, function(oui)
                    local E0 = NS.espaces
                    if E0 and E0.PoserLangue then E0.PoserLangue(cle, oui and true or false) end
                end)
                r.case:SetPoint("RIGHT", r, "RIGHT", -10, 0)
                r.cle = cle
                table.insert(page.langues, r)
            end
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
            local sv = F.suivi.Reglages()
            page.t1:SetText(T("Le suivi de la guilde", "The guild tracker"))
            page.rAfficher.nom:SetText(T("Afficher le suivi de la guilde", "Show the guild tracker"))
            page.cAfficher:SetChecked(sv.afficher ~= false)
            page.rRepos.nom:SetText(T("À l'arrêt", "When standing still"))
            page.rAlphaRepos.nom:SetText(T("Visibilité à l'arrêt", "Visibility when standing still"))
            page.rAlphaMouvement.nom:SetText(T("Visibilité en déplacement", "Visibility when moving"))
            page.rAlphaSurvol.nom:SetText(T("Visibilité sous la souris", "Visibility under the mouse"))
            page.rCombat.nom:SetText(T("En combat", "In combat"))
            page.rAncrer.nom:SetText(T("Ancrer le suivi", "Lock the tracker"))
            do
                local SI = NS.suite or _G.CoreSuite
                page.cAncrer:SetChecked(SI and SI.Ancree and SI.Ancree("GuildCoreSuivi") and true or false)
            end
            page.rCentrer.nom:SetText(T("Position du suivi", "Tracker position"))
            page.bCentrer:SetText(T("Centrer à l'écran", "Center on screen"))
            page.tLangues:SetText(T("Vos langues", "Your languages"))
            page.introLangues:SetText(T("La langue de votre jeu est cochée d'office. Cochez celles que vous parlez aussi : vous rejoignez leurs ambassades, et les autres membres le voient sur votre fiche.",
                "Your game's language is ticked already. Tick the others you speak : you join their embassies, and other members see it on your sheet."))
            do
                local E0 = NS.espaces
                local jeu = E0 and E0.LangueDuJeu and E0.LangueDuJeu()
                for _, r in ipairs(page.langues) do
                    r.nom:SetText(NomDeLangue(r.cle))
                    r.case:SetChecked(E0 and E0.ParleLangue and E0.ParleLangue(r.cle) or false)
                    r.case:SetEnabled(r.cle ~= jeu)
                end
            end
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
        estMien = function(i) return i == B.MonBivouac() end,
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
        estMien = function(c) return c == MaClasse() end,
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
    -- Les ambassades : une par langue parlee, jamais par nationalite. On est
    -- dans celle de la langue de son jeu, et dans celles des langues qu'on
    -- ajoute dans les Parametres.
    a = {
        page = "ambassades",
        titre = function() return T("Ambassades", "Embassies") end,
        liste = function() return LANGUES_ORDRE end,
        nom = function(c)
            local x = LANGUES_NOMS[c]
            return x and T("Ambassade " .. x[3], x[4] .. " Embassy") or tostring(c)
        end,
        court = function(c) return NomDeLangue(c) end,
        mien = function() local E0 = NS.espaces return E0 and E0.LangueDuJeu and E0.LangueDuJeu() or "en" end,
        estMien = function(c) local E0 = NS.espaces return E0 and E0.ParleLangue and E0.ParleLangue(c) or false end,
        contient = function(c, m) return Parle(m, c) end,
        icone = function(tex, c) tex:SetTexture("Interface\\Icons\\INV_Scroll_03") end,
        info = function() return "" end,
        votre = function() return T("Votre ambassade", "Your embassy") end,
        tous = function() return T("Toutes les ambassades", "All the embassies") end,
        reserve = function() return T("La discussion est réservée à ceux qui parlent cette langue. Ajoutez vos langues dans les Paramètres.",
            "The chat is reserved to those who speak this language. Add your languages in Settings.") end,
        lecteurs = function() return T("Lue par les membres de cette ambassade qui ont GuildCore, et reprise dans leur fenêtre de discussion.",
            "Read by this embassy's members who have GuildCore, and shown in their chat window.") end,
    },
}
F.onglets = {}
F.horsLigne = {}

function F.NomEspace(cleTexte)
    local genre, cle = tostring(cleTexte):sub(1, 1), tostring(cleTexte):sub(2)
    if genre == "b" then return B.Nom(tonumber(cle)) end
    if genre == "a" then return GROUPES.a.nom(cle) end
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
    for _, id in ipairs(ids) do table.insert(items, { id = id, texte = g.court(id), mien = g.estMien(id) }) end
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
            -- Qui y joue reste toujours lisible, meme grise.
            if enL > 0 then c.enLigne:SetTextColor(VERT[1], VERT[2], VERT[3]) else c.enLigne:SetTextColor(0.5, 0.5, 0.5) end
            c.icone:SetAlpha(0.6)
        else
            c.nom:SetTextColor(1, 0.82, 0)
            c.info:SetTextColor(1, 1, 1)
            if enL > 0 then c.enLigne:SetTextColor(VERT[1], VERT[2], VERT[3]) else c.enLigne:SetTextColor(0.8, 0.8, 0.8) end
            c.icone:SetAlpha(1)
        end
        c.actif = g.estMien(id) or nil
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
    local chezMoi = g.estMien(cle)
    local enLigne, horsLigne = MembresDu(genre, cle)
    local droite = chezMoi and ("|cffffd100" .. g.votre(cle) .. "|r" .. (g.info(cle) ~= "" and ("  ·  " .. g.info(cle)) or "")) or g.info(cle)
    y = PoserTitre(page, y, g.nom(cle), droite, nil, nil,
        chezMoi and { T("Proposer une sortie", "Plan an outing"), function() ProposerSortie(genre, cle) end } or nil)
    local resume = string.format(T("%d membres, dont %d en ligne.", "%d members, %d of them online."), #enLigne + #horsLigne, #enLigne)
    if genre == "a" then
        resume = resume .. "  " .. T("Seuls ceux qui ont GuildCore y figurent.", "Only those who have GuildCore are listed.")
    end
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
local function PageAmbassades() return PageGroupes("a", "ambassades", "Interface\\Icons\\INV_Scroll_03") end

-- ---------------------------------------------------------------------------
function F.Construire()
    local S = _G.CoreSuite
    if F.w or not (S and S.FenetreAPages) then return F.w end
    F.w = S.FenetreAPages({
        nom = "GuildCoreFenetre", cle = "GuildCore", icone = "Interface\\Icons\\INV_Misc_TabardPVP_01",
        titre = function() return "GuildCore" end,
        pages = { PageAgenda(), PageBivouacs(), PageOrdres(), PageAmbassades(), PageMembres(), PageReglages() },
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


-- ===========================================================================
-- Le suivi de la guilde : une petite fenetre comme Mes quetes et Mes
-- fabrications, construite exactement comme le suivi des quetes de QuestCore
-- (UI/Suivi.lua) : meme cadre, memes boutons de titre (reglages a gauche ;
-- replier et fermer a droite), memes onglets ronds, meme filet, memes lignes
-- (Ligne / Poser), memes polices et memes tailles (la taille du suivi des
-- quetes, comme Mes fabrications), meme hauteur fixe reglee aux poignees,
-- meme resume replie, meme opacite (a l'arret, en deplacement, sous la
-- souris, en combat).
-- Trois onglets ronds : Bivouacs, Ordres, Agenda. Une ligne par groupe ; au
-- survol, qui y est en ligne. Un clic ouvre le groupe dans la fenetre de
-- GuildCore.
-- ===========================================================================
do
    local SV = {}
    F.suivi = SV
    -- Memes mesures que le suivi des quetes.
    local LARGEUR, HAUTEUR = 300, 354
    local HAUTEUR_MINI = 214
    local HAUT_ONGLETS = 38
    -- En bas, sous un filet : la saisie d'un message au canal de guilde.
    local ZONE_SAISIE = 34
    local HAUTEUR_REPLIE = 100 + ZONE_SAISIE
    local ECART_TITRE_BLOC = 3
    local VERT_SUIVI = { 0.31, 0.82, 0.41 }
    local cadreS

    function SV.Reglages()
        GuildCoreDB = type(GuildCoreDB) == "table" and GuildCoreDB or {}
        GuildCoreDB.suivi = type(GuildCoreDB.suivi) == "table" and GuildCoreDB.suivi or {}
        local s = GuildCoreDB.suivi
        if s.afficher == nil then s.afficher = true end
        if s.vue ~= "o" and s.vue ~= "a" and s.vue ~= "agenda" then s.vue = "b" end
        if type(s.alphaRepos) ~= "number" then s.alphaRepos = 1 end
        if type(s.alphaMouvement) ~= "number" then s.alphaMouvement = 0.15 end
        if type(s.alphaSurvol) ~= "number" then s.alphaSurvol = 1 end
        if s.modeRepos ~= "survol" then s.modeRepos = "visible" end
        if s.modeCombat ~= "estompe" and s.modeCombat ~= "cache" then s.modeCombat = "normal" end
        if type(s.hauteur) ~= "number" then s.hauteur = nil end
        -- La saisie ajoutee en bas : une hauteur deja reglee grandit d'autant,
        -- la liste garde sa place (une seule fois).
        if not s.saisieV1 then
            s.saisieV1 = true
            if s.hauteur then s.hauteur = s.hauteur + ZONE_SAISIE end
        end
        return s
    end
    local Reg = SV.Reglages

    -- La taille du suivi des quetes (reglage de QuestCore, 12 par defaut),
    -- lue comme Mes fabrications : les suivis de la suite ont tous la meme.
    -- Deux tailles seulement : le titre d'un bloc au reglage + 3, tout le
    -- reste au reglage. La police de chaque texte reste la sienne.
    local function TailleDesQuetes()
        local d = _G.QuestCoreDB
        local s = type(d) == "table" and type(d.reglages) == "table" and type(d.reglages.general) == "table"
            and d.reglages.general.suivi
        return tonumber(type(s) == "table" and s.taille) or 12
    end
    local function TailleSuivi(fs, titreBloc)
        if not (fs and fs.GetFont and fs.SetFont) then return end
        local fichier, _, drapeaux = fs:GetFont()
        if not fichier then return end
        fs:SetFont(NS.Police and NS.Police(fichier) or fichier, TailleDesQuetes() + (titreBloc and ECART_TITRE_BLOC or 0), drapeaux)
    end
    local function Police(nom, repli) return _G[nom] and nom or repli end
    local TITRE = Police("ObjectiveTrackerHeaderFont", "GameFontNormal")

    -- L'icone de classe du suivi des quetes (onglets des membres) : le rond
    -- de classe du jeu, sur une texture jamais masquee.
    local function IconeDeClasse(tex, classe)
        local coords = classe and _G.CLASS_ICON_TCOORDS and _G.CLASS_ICON_TCOORDS[classe]
        if coords then
            tex:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
            tex:SetTexCoord(unpack(coords))
        else
            tex:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
            tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        end
    end

    -- -----------------------------------------------------------------------
    -- Lignes : celles du suivi des quetes (Ligne, Poser), sans ce qui n'a pas
    -- de sens ici (etoile, petite carte, longue-vue, don, Guider).
    -- -----------------------------------------------------------------------
    local function Ligne(index)
        local corps = cadreS.corps
        corps.lignes = corps.lignes or {}
        local l = corps.lignes[index]
        if l then return l end
        l = CreateFrame("Button", nil, corps)
        pcall(l.RegisterForClicks, l, "LeftButtonUp", "RightButtonUp")
        -- Surbrillance de la ligne : la barre du journal de quetes du jeu.
        l:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        l.droite = l:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        l.droite:SetPoint("TOPRIGHT", l, "TOPRIGHT", 0, 0)
        l.droite:SetJustifyH("RIGHT")
        -- Separateur fin, au-dessus d'un en-tete (pas le premier).
        l.separateur = l:CreateTexture(nil, "ARTWORK")
        l.separateur:SetHeight(1)
        l.separateur:SetPoint("BOTTOMLEFT", l, "TOPLEFT", 0, 7)
        l.separateur:SetPoint("BOTTOMRIGHT", l, "TOPRIGHT", 0, 7)
        l.separateur:SetColorTexture(0.8, 0.65, 0.35, 0.35)
        l.separateur:Hide()
        l.texte = l:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        l.texte:SetPoint("TOPLEFT", l, "TOPLEFT", 0, 0)
        l.texte:SetPoint("TOPRIGHT", l, "TOPRIGHT", 0, 0)
        l.texte:SetJustifyH("LEFT")
        l.texte:SetWordWrap(true)
        corps.lignes[index] = l
        return l
    end

    local function Poser(index, y, texte, options)
        local corps = cadreS.corps
        local l = Ligne(index)
        local retrait = options.retrait or 0
        if options.separateur then y = y + 14 end
        l.separateur:SetShown(options.separateur == true)
        l:ClearAllPoints()
        l:SetPoint("TOPLEFT", corps, "TOPLEFT", retrait, -y)
        l:SetPoint("RIGHT", corps, "RIGHT", -4, 0)
        if l.rondIcone then l.rondIcone:Hide() end
        l.texte:ClearAllPoints()
        if options.iconeRonde or options.classe then
            -- Le rond du jeu, comme les onglets du suivi : fond de mini-carte,
            -- l'icone masquee en rond, l'anneau dore de pistage par-dessus.
            -- Une classe : son rond du jeu, sur une autre texture, jamais
            -- masquee (aucune coupe d'image sur une texture masquee).
            if not l.rondIcone then
                local f = CreateFrame("Frame", nil, l)
                f:SetSize(18, 18)
                f.fond = f:CreateTexture(nil, "BACKGROUND")
                f.fond:SetSize(15, 15)
                f.fond:SetPoint("CENTER")
                f.fond:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
                f.image = f:CreateTexture(nil, "ARTWORK", nil, 1)
                f.image:SetSize(13, 13)
                f.image:SetPoint("CENTER")
                if f.image.SetMask then pcall(f.image.SetMask, f.image, "Interface\\CharacterFrame\\TempPortraitAlphaMask") end
                f.classe = f:CreateTexture(nil, "ARTWORK", nil, 1)
                f.classe:SetSize(13, 13)
                f.classe:SetPoint("CENTER")
                f.anneau = f:CreateTexture(nil, "OVERLAY")
                f.anneau:SetSize(31, 31)
                f.anneau:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
                f.anneau:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
                l.rondIcone = f
            end
            local f = l.rondIcone
            f:ClearAllPoints()
            f:SetPoint("TOPLEFT", l, "TOPLEFT", 1, 2)
            local image
            if options.classe then
                f.image:Hide()
                IconeDeClasse(f.classe, options.classe)
                image = f.classe
            else
                f.classe:Hide()
                f.image:SetTexture(options.iconeRonde)
                image = f.image
            end
            image:SetDesaturated(options.iconeGrise == true)
            image:SetAlpha(options.iconeGrise and 0.6 or 1)
            image:Show()
            f.anneau:SetDesaturated(options.iconeGrise == true)
            f:Show()
            l.texte:SetPoint("TOPLEFT", l, "TOPLEFT", 22, 0)
        else
            l.texte:SetPoint("TOPLEFT", l, "TOPLEFT", 0, 0)
        end
        l.droite:SetText(options.droite or "")
        if options.droite then
            local cd = options.couleurDroite or { 0.8, 0.8, 0.8 }
            l.droite:SetTextColor(cd[1], cd[2], cd[3])
        end
        l.texte:SetPoint("TOPRIGHT", l, "TOPRIGHT", 0, 0)
        l.texte:SetFontObject(options.police or Police("ObjectiveTrackerLineFont", "GameFontHighlightSmall"))
        TailleSuivi(l.texte, options.zone)
        TailleSuivi(l.droite)
        -- Ce qui est a droite est centre sur la premiere ligne ; le texte
        -- s'arrete avant, jamais dessous.
        local _, tailleLigne = l.texte:GetFont()
        local milieu = -math.floor((tonumber(tailleLigne) or 12) / 2 + 0.5)
        l.droite:ClearAllPoints()
        l.droite:SetPoint("RIGHT", l, "TOPRIGHT", 0, milieu)
        if options.droite then
            local large = (l.droite:GetStringWidth() or 0) + 8
            l.texte:SetPoint("TOPRIGHT", l, "TOPRIGHT", -math.ceil(large), 0)
        end
        -- Titres sur une seule ligne, tronques.
        l.texte:SetWordWrap(not options.uneLigne)
        if l.texte.SetMaxLines then l.texte:SetMaxLines(options.uneLigne and 1 or 0) end
        l.texte:SetText(texte)
        local c = options.couleur or { 0.8, 0.8, 0.8 }
        l.texte:SetTextColor(c[1], c[2], c[3])
        local hauteur = math.max(12, (l.texte:GetStringHeight() or 12))
        l:SetHeight(hauteur)
        l:SetScript("OnClick", options.auClic)
        l:EnableMouse(options.auClic ~= nil or options.survol ~= nil)
        -- Manette : de ligne en ligne ; seules les lignes de groupe s'allument.
        l.pasPilote = not (options.titre or options.zone)
        local hl = l:GetHighlightTexture()
        if hl then hl:SetAlpha(options.titre and 1 or 0) end
        if options.auClic then
            l:SetScript("OnEnter", function(self)
                self.texte:SetTextColor(1, 1, 1)
                if options.survol then
                    -- Toujours au meme endroit, contre le suivi (la suite
                    -- place l'infobulle).
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    pcall(options.survol, GameTooltip)
                    GameTooltip:Show()
                end
            end)
            l:SetScript("OnLeave", function(self)
                self.texte:SetTextColor(c[1], c[2], c[3])
                if options.survol then GameTooltip:Hide() end
            end)
        elseif options.survol then
            l:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                pcall(options.survol, GameTooltip)
                GameTooltip:Show()
            end)
            l:SetScript("OnLeave", function() GameTooltip:Hide() end)
        else
            l:SetScript("OnEnter", nil)
            l:SetScript("OnLeave", nil)
        end
        l:Show()
        return y + hauteur + (options.apres or 2)
    end

    -- L'infobulle signee GuildCore : le titre d'abord, puis le reste.
    local function Signer(tt)
        local S = _G.CoreSuite
        if S and S.EnTete then pcall(S.EnTete, tt, "GuildCore") end
    end
    -- Nom d'un membre, a la couleur exacte de sa classe.
    local function NomEnClasse(m)
        local r, g, b = CouleurClasse(m.classe)
        return string.format("|cff%02x%02x%02x%s|r", math.floor(r * 255), math.floor(g * 255), math.floor(b * 255), tostring(m.court or ""))
    end
    -- L'infobulle d'un groupe : comme la fenetre, en petit. Les membres en
    -- ligne : nom (couleur de classe), niveau, classe ; leur zone a droite.
    local function BulleGroupe(genre, id)
        return function(tt)
            local g = GROUPES[genre]
            tt:SetText(g.nom(id), 1, 0.82, 0)
            pcall(function()
                local enLigne, horsLigne = MembresDu(genre, id)
                local info = g.info(id)
                if info ~= "" then tt:AddLine(info, 0.8, 0.8, 0.8) end
                tt:AddLine(string.format(T("%d membres, dont %d en ligne", "%d members, %d of them online"), #enLigne + #horsLigne, #enLigne), 1, 1, 1)
                if genre == "o" and E and E.Referents then
                    local refs = E.Referents(id)
                    if #refs > 0 then tt:AddLine(T("Référents : ", "Referents : ") .. table.concat(refs, ", "), 0.8, 0.8, 0.8) end
                end
                if #enLigne > 0 then tt:AddLine(" ") end
                for _, m in ipairs(enLigne) do
                    tt:AddDoubleLine(NomEnClasse(m) .. "  " .. tostring(m.niveau or "") .. "  " .. NomDeClasse(m.classe), m.zone or "",
                        1, 1, 1, VERT[1], VERT[2], VERT[3])
                end
                if #horsLigne > 0 then tt:AddLine(string.format(T("%d hors ligne", "%d offline"), #horsLigne), 0.6, 0.6, 0.6) end
                local sortie = ProchaineSortie(CleEspace(genre, id))
                if sortie then tt:AddLine(string.format(T("Prochaine sortie : %s", "Next outing : %s"), TexteSortie(sortie)), 1, 0.82, 0) end
                tt:AddLine(T("Clic : ouvrir dans GuildCore.", "Click : open in GuildCore."), 0.6, 0.6, 0.6)
            end)
            Signer(tt)
        end
    end
    local function OuvrirPage(page)
        if F.Ouvrir and F.Ouvrir() and F.w then F.pageVue = page F.w.page = page F.w.Rendre() end
    end

    local function Comptes(genre)
        local g = GROUPES[genre]
        local mien = g.mien()
        local n = 0
        for _, m in ipairs(B.Membres()) do if g.contient(mien, m) and m.enLigne and not m.moi then n = n + 1 end end
        return n
    end
    local function SortiesAVenir()
        local maintenant = NS.Appeler(time) or 0
        return (AG and AG.Entre) and AG.Entre(maintenant - 3600, maintenant + 14 * 86400) or {}
    end

    -- -----------------------------------------------------------------------
    -- Place et hauteur : tenu par son coin BAS gauche, comme les autres
    -- suivis ; il s'ouvre vers le haut et son bas reste ou on l'a pose.
    -- -----------------------------------------------------------------------
    local function TenirParLeBas()
        local gauche, bas = cadreS:GetLeft(), cadreS:GetBottom()
        if not gauche or not bas then return end
        local s = Reg()
        cadreS:ClearAllPoints()
        cadreS:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", gauche, bas)
        s.point, s.relatif, s.x, s.y = "BOTTOMLEFT", "BOTTOMLEFT", gauche, bas
    end
    local function Enregistrer()
        local s = Reg()
        TenirParLeBas()
        -- Une hauteur trop petite n'est jamais gardee.
        if not s.replie and (cadreS:GetHeight() or 0) >= HAUTEUR_MINI then s.hauteur = cadreS:GetHeight() end
    end
    local function Placer()
        local s = Reg()
        cadreS:ClearAllPoints()
        if s.point then
            cadreS:SetPoint(s.point, UIParent, s.relatif or s.point, s.x or 0, s.y or 0)
        else
            cadreS:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 40, -260)
        end
        -- Ancienne position (haut, centre...) : convertie une fois par le bas.
        if s.point ~= "BOTTOMLEFT" then pcall(TenirParLeBas) end
    end
    -- La place du bas du suivi jusqu'en haut de l'ecran.
    local function HauteurMaxi()
        local maxi = 900
        if not cadreS then return maxi end
        local bas = cadreS:GetBottom()
        local hautEcran = UIParent:GetTop()
        if not bas or not hautEcran then return maxi end
        hautEcran = hautEcran * (UIParent:GetEffectiveScale() or 1) / (cadreS:GetEffectiveScale() or 1)
        return math.max(HAUTEUR_MINI, math.min(maxi, math.floor(hautEcran - bas)))
    end

    -- -----------------------------------------------------------------------
    -- Rendu
    -- -----------------------------------------------------------------------
    local function RendreSansFond()
        local s = Reg()
        local corps = cadreS.corps
        for _, l in ipairs(corps.lignes or {}) do l:Hide() end
        local enGuilde = B.EnGuilde()
        if cadreS.titre then cadreS.titre:SetText(enGuilde and (B.NomDeGuilde() or "GuildCore") or "GuildCore") end
        cadreS.replier:SetNormalTexture(s.replie and "Interface\\Buttons\\UI-PlusButton-Up"
            or "Interface\\Buttons\\UI-MinusButton-Up")
        local sorties = enGuilde and SortiesAVenir() or {}
        local nb = enGuilde and Comptes("b") or 0
        local no = enGuilde and Comptes("o") or 0
        local na = enGuilde and Comptes("a") or 0
        cadreS.defilement:SetShown(not s.replie)
        cadreS.poignee:SetShown(not s.replie)
        cadreS.poigneeHaut:SetShown(cadreS.poignee:IsShown())
        cadreS.resume:SetShown(s.replie == true)
        for cle, b in pairs(cadreS.vues) do
            b:SetShown(not s.replie)
            b:Choisir(s.vue == cle)
            b:Compter(cle == "agenda" and #sorties or (cle == "b" and nb) or (cle == "a" and na) or no)
        end
        cadreS.filetHaut:SetShown(not s.replie)
        -- La saisie ecrit a votre groupe de l'onglet affiche (bivouac, ordre,
        -- ambassade) ; sur l'agenda, elle est grisee.
        do
            local sa = cadreS.saisie
            local gS = enGuilde and GROUPES[s.vue]
            local mienS = gS and gS.mien()
            if gS and mienS ~= nil then
                sa.cle = CleEspace(s.vue, mienS)
                sa.nomGroupe = F.NomEspace(sa.cle)
                sa.invite:SetText(string.format(T("Écrire à %s, puis Entrée", "Write to %s, then Enter"), tostring(sa.nomGroupe)))
                sa:Enable()
            else
                sa.cle, sa.nomGroupe = nil, nil
                sa.invite:SetText(T("Choisissez un groupe pour écrire", "Pick a group to write"))
                sa:ClearFocus()
                sa:Disable()
            end
        end
        if s.replie then
            -- Replie : la fenetre garde sa bordure entiere, avec une ligne de
            -- resume ; jamais un cadre coupe.
            TailleSuivi(cadreS.resume)
            cadreS.resume:SetText(string.format(T("Bivouac : %d   Ordre : %d   Ambassade : %d   Sorties : %d", "Camp : %d   Order : %d   Embassy : %d   Outings : %d"), nb, no, na, #sorties))
            cadreS:SetHeight(HAUTEUR_REPLIE)
            return
        end
        cadreS:SetHeight(math.min(math.max(s.hauteur or HAUTEUR, HAUTEUR_MINI), HauteurMaxi()))

        local index, y = 0, 0
        if not enGuilde then
            index = index + 1
            y = Poser(index, y, T("Ce personnage n'est dans aucune guilde.", "This character is in no guild."), { couleur = GRIS })
        elseif s.vue == "agenda" then
            -- En-tete du bloc : comme une zone du suivi des quetes.
            index = index + 1
            y = Poser(index, y, T("Prochaines sorties", "Next outings"), { police = "GameFontNormal", zone = true,
                uneLigne = true, couleur = OR, droite = tostring(#sorties), apres = 4 })
            if #sorties == 0 then
                index = index + 1
                y = Poser(index, y, T("Rien de prévu dans les deux semaines.", "Nothing planned in the next two weeks."), { couleur = GRIS })
            end
            for _, e in ipairs(sorties) do
                local groupe = e.espace and F.NomEspace(e.espace) or T("Guilde", "Guild")
                index = index + 1
                y = Poser(index, y, e.titre or "", { uneLigne = true, titre = true, police = TITRE,
                    couleur = { 0.9, 0.9, 0.9 }, iconeRonde = "Interface\\Icons\\Spell_Holy_BorrowedTime",
                    droite = date("%d/%m %H:%M", e.date or 0),
                    survol = function(tt)
                        tt:SetText(e.titre or "", 1, 0.82, 0)
                        tt:AddLine(date("%d/%m/%Y  %H:%M", e.date or 0), 1, 1, 1)
                        tt:AddLine(groupe, 0.8, 0.8, 0.8)
                        if e.auteur then tt:AddLine(string.format(T("Proposée par %s", "Planned by %s"), e.auteur), 0.8, 0.8, 0.8) end
                        tt:AddLine(T("Clic : ouvrir l'agenda.", "Click : open the calendar."), 0.6, 0.6, 0.6)
                        Signer(tt)
                    end,
                    auClic = function() GameTooltip:Hide() OuvrirPage("agenda") end })
                y = y + 6
            end
        else
            local genre = s.vue
            local g = GROUPES[genre]
            local mien = g.mien()
            local total = 0
            for _, m in ipairs(B.Membres()) do if m.enLigne then total = total + 1 end end
            index = index + 1
            y = Poser(index, y, g.titre(), { police = "GameFontNormal", zone = true, uneLigne = true, couleur = OR,
                droite = string.format(T("%d en ligne", "%d online"), total), couleurDroite = VERT_SUIVI, apres = 4 })
            for _, id in ipairs(g.liste()) do
                local n, enL = 0, 0
                for _, m in ipairs(B.Membres()) do
                    if g.contient(id, m) then n = n + 1 if m.enLigne then enL = enL + 1 end end
                end
                -- Les bivouacs pas encore atteints : en gris.
                local aVenir = genre == "b" and type(id) == "number" and type(mien) == "number" and id > mien
                local couleur = g.estMien(id) and OR or (aVenir and GRIS or { 0.9, 0.9, 0.9 })
                local idG = id
                local o = { uneLigne = true, titre = true, police = TITRE, couleur = couleur, iconeGrise = aVenir,
                    droite = enL > 0 and string.format(T("%d en ligne", "%d online"), enL) or string.format(T("%d membres", "%d members"), n),
                    couleurDroite = enL > 0 and VERT_SUIVI or nil,
                    survol = BulleGroupe(genre, idG),
                    auClic = function()
                        GameTooltip:Hide()
                        if F.Ouvrir and F.Ouvrir() then F.Entrer(genre, idG) end
                    end }
                if genre == "o" then o.classe = id
                elseif genre == "a" then o.iconeRonde = "Interface\\Icons\\INV_Scroll_03"
                else o.iconeRonde = B.LISTE[id] and B.LISTE[id].icone end
                index = index + 1
                y = Poser(index, y, g.court(id), o)
                y = y + 6
            end
        end
        corps:SetHeight(math.max(y, 1))
    end

    function SV.Rendre()
        if not (cadreS and cadreS:IsShown()) then return end
        local ok = pcall(RendreSansFond)
        if not ok then return end
        -- Fond des suivis (gris ou parchemin), commun a la suite : pose apres
        -- chaque rendu ; sur parchemin, les textes passent a l'encre.
        local ch = NS.charte
        if not (ch and ch.HabillerSuivi) then return end
        pcall(function()
            local parchemin = ch.HabillerSuivi(cadreS)
            cadreS.corps.sansEchelle = true
            ch.Encrer(cadreS.corps, parchemin, false)
            ch.EncrerTextes({ cadreS.resume, cadreS.saisie and cadreS.saisie.invite }, parchemin)
            local comptes = {}
            for _, b in pairs(cadreS.vues) do table.insert(comptes, b.compte) end
            ch.EncrerTextes(comptes, parchemin)
        end)
    end

    -- -----------------------------------------------------------------------
    -- Visibilite : selon qu'on se deplace, qu'on combat, qu'on survole le
    -- suivi. Le passage d'une opacite a l'autre est progressif.
    -- -----------------------------------------------------------------------
    local function Cible(survole)
        local s = Reg()
        if survole then return s.alphaSurvol end
        local enCombat = NS.Appeler(UnitAffectingCombat, "player")
        if enCombat then
            if s.modeCombat == "cache" then return 0 end
            if s.modeCombat == "estompe" then return s.alphaMouvement end
        end
        local vitesse = NS.Appeler(GetUnitSpeed, "player") or 0
        -- En combat, le jeu peut rendre une valeur secrete : on ne s'en sert pas.
        if _G.issecretvalue and _G.issecretvalue(vitesse) then vitesse = 0 end
        -- En vol (maitre de vol, monture volante) : le suivi reste lisible.
        local enVol = (NS.Appeler(UnitOnTaxi, "player")) or (_G.IsFlying and NS.Appeler(_G.IsFlying))
        if (tonumber(vitesse) or 0) > 0 and not enVol then return s.alphaMouvement end
        if s.modeRepos == "survol" then return s.alphaMouvement end
        return s.alphaRepos
    end
    -- Environ un tiers de seconde pour passer d'une opacite a l'autre.
    local function Fondre(f, cible, pas)
        local actuel = f:GetAlpha() or 1
        if math.abs(actuel - cible) < 0.01 then return end
        local vitesse = 3 * pas
        if actuel < cible then actuel = math.min(cible, actuel + vitesse) else actuel = math.max(cible, actuel - vitesse) end
        f:SetAlpha(actuel)
    end
    local cumul = 0
    local function SurMiseAJour(self, ecoule)
        cumul = cumul + (ecoule or 0)
        if cumul < 0.05 then return end
        local pas = cumul
        cumul = 0
        -- En train d'ecrire : le suivi reste net.
        Fondre(self, Cible(self:IsMouseOver() or (self.saisie and self.saisie:HasFocus())), pas)
    end

    -- -----------------------------------------------------------------------
    -- Construction : celle du suivi des quetes.
    -- -----------------------------------------------------------------------
    local function Construire()
        if cadreS then return cadreS end
        local ch = NS.charte
        if not (ch and ch.Fenetre) then return nil end
        local s = Reg()
        cadreS = ch.Fenetre("GuildCoreSuivi", LARGEUR, s.hauteur or HAUTEUR, { portrait = false, strate = "MEDIUM", sansPied = true })
        -- Reglages de l'add-on, en haut a gauche : un clic les ouvre.
        local reglages = CreateFrame("Button", nil, cadreS)
        reglages:SetSize(14, 14)
        reglages:SetPoint("TOPLEFT", cadreS, "TOPLEFT", 19, -5)
        -- Au niveau du bouton de fermeture, au-dessus du cadre du jeu.
        local fermer = cadreS.fermer or cadreS.CloseButton
        reglages:SetFrameLevel(math.max(cadreS:GetFrameLevel() + 20, (fermer and fermer:GetFrameLevel() or 0) + 2))
        reglages:SetNormalTexture("Interface\\Buttons\\UI-OptionsButton")
        reglages:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
        reglages:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(T("Ouvrir les paramètres", "Open the settings"), 1, 1, 1)
            GameTooltip:Show()
        end)
        reglages:SetScript("OnLeave", function() GameTooltip:Hide() end)
        reglages:SetScript("OnClick", function() OuvrirPage("reglages") end)
        cadreS.boutonReglages = reglages
        Placer()
        cadreS:SetResizable(true)
        if cadreS.SetResizeBounds then
            cadreS:SetResizeBounds(LARGEUR, HAUTEUR_MINI, LARGEUR, 900)
        elseif cadreS.SetMinResize then
            cadreS:SetMinResize(LARGEUR, 90)
            cadreS:SetMaxResize(LARGEUR, 900)
        end
        cadreS:SetScript("OnDragStart", function(self)
            -- Ancre : ne bouge qu'en mode Edition du jeu.
            local SI = NS.suite or _G.CoreSuite
            if SI and SI.Libre and not SI.Libre("GuildCoreSuivi") then return end
            self:StartMoving()
        end)
        cadreS:SetScript("OnDragStop", function(self)
            self:StopMovingOrSizing()
            Enregistrer()
        end)
        do
            local SI = NS.suite or _G.CoreSuite
            if SI and SI.Ancrable then
                pcall(SI.Ancrable, "GuildCoreSuivi", cadreS, T("Suivi de la guilde", "Guild tracker"), function()
                    if cadreS.replier then SV.Rendre() end
                end)
            end
        end
        cadreS.fermer:SetScript("OnClick", function()
            Reg().afficher = false
            cadreS:Hide()
        end)

        -- Dans la barre de titre, a gauche de la croix : replier.
        local niveauTitre = (cadreS.fermer:GetFrameLevel() or cadreS:GetFrameLevel()) + 1
        local replier = CreateFrame("Button", nil, cadreS)
        replier:SetFrameLevel(niveauTitre)
        replier:SetSize(16, 16)
        replier:SetPoint("RIGHT", cadreS.fermer, "LEFT", -2, 0)
        replier:SetHighlightTexture("Interface\\Buttons\\UI-PlusButton-Hilight", "ADD")
        replier:SetScript("OnClick", function()
            local r = Reg()
            if not r.replie then Enregistrer() end
            r.replie = not r.replie or nil
            SV.Rendre()
        end)
        cadreS.replier = replier

        -- Ligne de resume, montree quand le suivi est replie.
        -- Le haut de la zone, au-dessus de la saisie.
        local hautZone = CreateFrame("Frame", nil, cadreS)
        hautZone:SetPoint("TOPLEFT", cadreS.zone, "TOPLEFT", 0, 0)
        hautZone:SetPoint("BOTTOMRIGHT", cadreS.zone, "BOTTOMRIGHT", 0, ZONE_SAISIE)
        local resume = cadreS:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        resume:SetPoint("LEFT", hautZone, "LEFT", 2, 0)
        resume:SetPoint("RIGHT", hautZone, "RIGHT", -2, 0)
        resume:SetJustifyH("LEFT")
        -- Une seule ligne, coupee au bord : jamais sur deux lignes.
        resume:SetWordWrap(false)
        resume:Hide()
        cadreS.resume = resume

        -- Corps defilant a la molette, sous la rangee d'onglets : la fenetre
        -- garde sa hauteur, seule la liste defile.
        local defilement = CreateFrame("ScrollFrame", nil, cadreS)
        defilement:SetPoint("TOPLEFT", cadreS.zone, "TOPLEFT", 0, -HAUT_ONGLETS)
        defilement:SetPoint("BOTTOMRIGHT", cadreS.zone, "BOTTOMRIGHT", 0, ZONE_SAISIE)
        defilement:EnableMouseWheel(true)
        defilement:SetScript("OnMouseWheel", function(self, sens)
            local maximum = math.max(0, (cadreS.corps:GetHeight() or 0) - (self:GetHeight() or 0))
            local cible = math.max(0, math.min(maximum, (self:GetVerticalScroll() or 0) - sens * 24))
            self:SetVerticalScroll(cible)
        end)
        local corps = CreateFrame("Frame", nil, defilement)
        corps:SetSize(LARGEUR - 2 * ch.MARGE - 10, 1)
        defilement:SetScrollChild(corps)
        cadreS.defilement = defilement
        cadreS.corps = corps

        -- Quatre onglets en boutons ronds, comme ceux de Mes fabrications :
        -- l'icone du jeu et un compte a cote, le nom en infobulle. Celui qui
        -- est affiche est en couleur, les autres en gris.
        cadreS.vues = {}
        local largeurZone = LARGEUR - 2 * ch.MARGE - 10
        local function OngletRond(rang, v, nombre)
            local pas = math.floor(largeurZone / (nombre or 3))
            local b = CreateFrame("Button", nil, cadreS)
            b:SetSize(24, 24)
            b:SetPoint("TOPLEFT", cadreS.zone, "TOPLEFT", (rang - 1) * pas + 2, 0)
            b.fond = b:CreateTexture(nil, "BACKGROUND")
            b.fond:SetSize(19, 19)
            b.fond:SetPoint("CENTER")
            b.fond:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
            b.image = b:CreateTexture(nil, "ARTWORK")
            b.image:SetPoint("CENTER")
            b.image:SetSize(16, 16)
            b.image:SetTexture(v[3])
            if b.image.SetMask then pcall(b.image.SetMask, b.image, "Interface\\CharacterFrame\\TempPortraitAlphaMask") end
            b.anneau = b:CreateTexture(nil, "OVERLAY")
            b.anneau:SetSize(41, 41)
            b.anneau:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
            b.anneau:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
            b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight", "ADD")
            b.compte = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            b.compte:SetPoint("LEFT", b, "RIGHT", 4, 0)
            b.nom = v[2]
            function b.Compter(self, texte)
                TailleSuivi(self.compte)
                self.compte:SetText(tostring(texte or ""))
            end
            -- Onglet pour la manette, comme Mes fabrications.
            b.ongletPilote = true
            function b.Choisir(self, oui)
                self.choisi = oui and true or nil
                self.image:SetDesaturated(not oui)
                self.image:SetAlpha(oui and 1 or 0.55)
                self.anneau:SetDesaturated(not oui)
                self.compte:SetTextColor(oui and 1 or 0.6, oui and 0.82 or 0.6, oui and 0 or 0.6)
            end
            b:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                GameTooltip:SetText(self.nom, 1, 0.82, 0)
                GameTooltip:Show()
            end)
            b:SetScript("OnLeave", function() GameTooltip:Hide() end)
            return b
        end
        local PAGES = { b = "bivouacs", o = "ordres", a = "ambassades", agenda = "agenda" }
        for rang, v in ipairs({
            { "b", T("Bivouacs (en ligne dans le vôtre)", "Camps (online in yours)"), "Interface\\Icons\\Spell_Fire_Fire" },
            { "o", T("Ordres (en ligne dans le vôtre)", "Orders (online in yours)"), "Interface\\Icons\\INV_Misc_Book_11" },
            { "a", T("Ambassades (en ligne dans la vôtre)", "Embassies (online in yours)"), "Interface\\Icons\\INV_Scroll_03" },
            { "agenda", T("Agenda (sorties des deux semaines à venir)", "Calendar (outings in the next two weeks)"), "Interface\\Icons\\Spell_Holy_BorrowedTime" } }) do
            local b = OngletRond(rang, v, 4)
            local cle = v[1]
            b:SetScript("OnClick", function()
                Reg().vue = cle
                cadreS.defilement:SetVerticalScroll(0)
                SV.Rendre()
            end)
            -- Double clic : l'onglet s'ouvre dans la fenetre de GuildCore.
            b:SetScript("OnDoubleClick", function() OuvrirPage(PAGES[cle]) end)
            b.vue = cle
            cadreS.vues[cle] = b
        end
        -- Filet sous les onglets, puis de l'air avant la liste.
        local filetHaut = cadreS:CreateTexture(nil, "ARTWORK")
        filetHaut:SetHeight(1)
        filetHaut:SetPoint("TOPLEFT", cadreS.zone, "TOPLEFT", 0, -HAUT_ONGLETS + 6)
        filetHaut:SetPoint("TOPRIGHT", cadreS.zone, "TOPRIGHT", 0, -HAUT_ONGLETS + 6)
        filetHaut:SetColorTexture(0.8, 0.65, 0.35, 0.35)
        cadreS.filetHaut = filetHaut

        -- En bas : un filet, puis la saisie d'un message envoye au canal de
        -- guilde du jeu (comme /g), la meme que celle des discussions.
        local filetBas = cadreS:CreateTexture(nil, "ARTWORK")
        filetBas:SetHeight(1)
        filetBas:SetPoint("BOTTOMLEFT", cadreS.zone, "BOTTOMLEFT", 0, ZONE_SAISIE - 6)
        filetBas:SetPoint("BOTTOMRIGHT", cadreS.zone, "BOTTOMRIGHT", 0, ZONE_SAISIE - 6)
        filetBas:SetColorTexture(0.8, 0.65, 0.35, 0.35)
        cadreS.filetBas = filetBas
        local saisie = CreateFrame("EditBox", nil, cadreS, "InputBoxTemplate")
        saisie:SetHeight(20)
        saisie:SetAutoFocus(false)
        saisie:SetMaxLetters(255)
        saisie:SetPoint("BOTTOMLEFT", cadreS.zone, "BOTTOMLEFT", 6, 2)
        saisie:SetPoint("BOTTOMRIGHT", cadreS.zone, "BOTTOMRIGHT", -14, 2)
        saisie.invite = saisie:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        saisie.invite:SetPoint("LEFT", saisie, "LEFT", 2, 0)
        saisie.invite:SetPoint("RIGHT", saisie, "RIGHT", -2, 0)
        saisie.invite:SetJustifyH("LEFT")
        saisie.invite:SetWordWrap(false)
        local function Invite() saisie.invite:SetShown((saisie:GetText() or "") == "" and not saisie:HasFocus()) end
        saisie:SetScript("OnEditFocusGained", Invite)
        saisie:SetScript("OnEditFocusLost", Invite)
        saisie:SetScript("OnTextChanged", Invite)
        saisie:SetScript("OnEnterPressed", function(self)
            local t = (self:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
            if t ~= "" and self.cle then
                pcall(E.Dire, self.cle, t)
                if E.MarquerLu then pcall(E.MarquerLu, self.cle) end
            end
            self:SetText("")
            self:ClearFocus()
        end)
        saisie:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
        saisie:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(self.nomGroupe or T("Discussion", "Chat"), 1, 0.82, 0)
            GameTooltip:AddLine(self.cle and T("Votre message part à votre groupe : seuls ses membres qui ont GuildCore le lisent, dans leur fenêtre de discussion.",
                "Your message goes to your group : only its members who have GuildCore read it, in their chat window.")
                or T("Choisissez Bivouacs, Ordres ou Ambassades pour écrire à votre groupe.",
                "Pick Camps, Orders or Embassies to write to your group."), 1, 1, 1, true)
            Signer(GameTooltip)
            GameTooltip:Show()
        end)
        saisie:SetScript("OnLeave", function() GameTooltip:Hide() end)
        Invite()
        cadreS.saisie = saisie

        -- Poignee du coin, celle des fenetres de discussion du jeu.
        local poignee = CreateFrame("Button", nil, cadreS)
        poignee:SetSize(14, 14)
        poignee:SetPoint("BOTTOMRIGHT", cadreS, "BOTTOMRIGHT", -4, 4)
        poignee:SetFrameLevel(cadreS:GetFrameLevel() + 10)
        poignee:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
        poignee:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
        poignee:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
        -- La taille reste toujours reglable, meme ancre : l'ancrage fige la place.
        poignee:SetScript("OnMouseDown", function()
            -- Vers le bas : pas plus bas que le bas de l'ecran.
            local haut = cadreS:GetTop() or 900
            local maxi = math.max(HAUTEUR_MINI, math.min(900, math.floor(haut)))
            if cadreS.SetResizeBounds then cadreS:SetResizeBounds(LARGEUR, HAUTEUR_MINI, LARGEUR, maxi)
            elseif cadreS.SetMaxResize then cadreS:SetMaxResize(LARGEUR, maxi) end
            cadreS:StartSizing("BOTTOMRIGHT")
        end)
        poignee:SetScript("OnMouseUp", function()
            cadreS:StopMovingOrSizing()
            Enregistrer()
            SV.Rendre()
        end)
        cadreS.poignee = poignee

        -- La meme poignee en haut a gauche : agrandit vers le haut (le bas du
        -- suivi reste en place).
        local poigneeHaut = CreateFrame("Button", nil, cadreS)
        poigneeHaut:SetSize(14, 14)
        poigneeHaut:SetPoint("TOPLEFT", cadreS, "TOPLEFT", 4, -4)
        poigneeHaut:SetFrameLevel(cadreS:GetFrameLevel() + 10)
        for _, etat in ipairs({ { "SetNormalTexture", "Up" }, { "SetHighlightTexture", "Highlight" },
            { "SetPushedTexture", "Down" } }) do
            poigneeHaut[etat[1]](poigneeHaut, "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-" .. etat[2])
        end
        -- Image retournee : la pointe vers le coin haut gauche.
        for _, t in ipairs({ poigneeHaut:GetNormalTexture(), poigneeHaut:GetHighlightTexture(), poigneeHaut:GetPushedTexture() }) do
            if t then t:SetTexCoord(1, 0, 1, 0) end
        end
        poigneeHaut:SetScript("OnMouseDown", function()
            local maxi = HauteurMaxi()
            if cadreS.SetResizeBounds then cadreS:SetResizeBounds(LARGEUR, HAUTEUR_MINI, LARGEUR, maxi)
            elseif cadreS.SetMaxResize then cadreS:SetMaxResize(LARGEUR, maxi) end
            cadreS:StartSizing("TOPLEFT")
        end)
        poigneeHaut:SetScript("OnMouseUp", poignee:GetScript("OnMouseUp"))
        cadreS.poigneeHaut = poigneeHaut

        cadreS:SetScript("OnUpdate", SurMiseAJour)
        cadreS:HookScript("OnShow", function() SV.Rendre() end)
        if ch.SurFondDesSuivis then ch.SurFondDesSuivis(function() SV.Rendre() end) end
        cadreS:Hide()
        return cadreS
    end

    function SV.Installer()
        if not Construire() then return end
        local montrer = Reg().afficher and B.EnGuilde()
        cadreS:SetShown(montrer and true or false)
        if montrer then SV.Rendre() end
        local SI = NS.suite or _G.CoreSuite
        if SI and SI.BrancherIconesSuivis then pcall(SI.BrancherIconesSuivis) end
    end
    function SV.Basculer()
        if not Construire() then return end
        local s = Reg()
        s.afficher = not cadreS:IsShown()
        cadreS:SetShown(s.afficher)
        if s.afficher then SV.Rendre() end
    end
    function SV.Afficher(oui)
        local s = Reg()
        s.afficher = oui and true or false
        if not Construire() then return end
        cadreS:SetShown(s.afficher and B.EnGuilde() and true or false)
        if cadreS:IsShown() then SV.Rendre() end
    end
    -- Reapplique l'opacite et le rendu apres un changement de reglage.
    function SV.Appliquer()
        if not cadreS then return end
        cadreS:SetAlpha(Cible())
        SV.Rendre()
    end
    -- Centre le suivi a l'ecran (bouton des Parametres).
    function SV.Centrer()
        if not Construire() then return end
        cadreS:ClearAllPoints()
        cadreS:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        Enregistrer()
    end

    -- Chaque rendu de la fenetre (liste de guilde, messages) met aussi le
    -- suivi a jour.
    local RendreFenetre = F.Rendre
    F.Rendre = function(...)
        RendreFenetre(...)
        if cadreS and cadreS:IsShown() then SV.Rendre() end
    end

    _G.GuildCoreAPI = _G.GuildCoreAPI or {}
    _G.GuildCoreAPI.BasculerSuivi = function() SV.Basculer() end

    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_LOGIN")
    ev:RegisterEvent("PLAYER_GUILD_UPDATE")
    ev:SetScript("OnEvent", function(_, e)
        if e == "PLAYER_LOGIN" then
            if C_Timer and C_Timer.After then C_Timer.After(5, function() pcall(SV.Installer) end) else pcall(SV.Installer) end
            -- Qui est en ligne change sans evenement : un coup d'oeil regulier.
            if C_Timer and C_Timer.NewTicker then
                C_Timer.NewTicker(15, function()
                    if cadreS and cadreS:IsShown() then B.Actualiser() SV.Rendre() end
                end)
            end
        elseif cadreS then
            pcall(SV.Installer)
        end
    end)
end
