local _, NS = ...

-- Les boutons d'une quete : sans "Toute la suite" quand la suite n'a qu'une
-- quete (le premier bouton).
local function SansSuiteSiSeule(n, boutons)
    if (n or 0) <= 1 then table.remove(boutons, 1) end
    return boutons
end

-- Fenetre principale : les personnages a gauche, a droite les quetes en
-- cours du personnage choisi (par zone, comme le journal du jeu), puis ce
-- qu'il peut fournir aux autres et ce que les autres peuvent lui fournir.

NS.fenetre = {}
local fen = NS.fenetre
local L = NS.L

-- Meme taille que la fenetre de CraftCore : la page d'equipement est la sienne.
local LARGEUR, HAUTEUR = 1060, 740
local HAUTEUR_BANDEAU = 118
local LARGEUR_LISTE = 170
-- Ecart du menu au filet, et du filet au contenu : le meme que CraftCore.
local ECART_MENU = 14
local HAUTEUR_LIGNE = 20
-- Largeur utile d'une page (contenu et Parametres), place de la barre de
-- defilement comprise.
local LARGEUR_CONTENU = LARGEUR - LARGEUR_LISTE - 2 * NS.charte.MARGE - 60
-- Un niveau de hierarchie et l'espace avant un titre : ceux de la charte.
local RETRAIT = NS.charte.RETRAIT
local ESPACE_SECTION = NS.charte.ESPACE_SECTION
-- Place prise par le + / - de depliage et par l'icone (ou le rond) au debut
-- d'une ligne : un texte s'aligne sous celui d'une ligne a icone.
local PAS_MARQUEUR = 18
local PAS_ICONE = 20
-- Puces des explications : retrait de la puce, puis de la suite du texte.
local PAS_PUCE = 12
local LARGEUR_PUCE = 10
-- Boutons et champs poses sur une ligne : une seule hauteur, celle de la ligne.
local HAUTEUR_BOUTON_LIGNE = HAUTEUR_LIGNE

-- Un nom de personnage a la couleur exacte de sa classe (le pretre en blanc),
-- le meme partout ou QuestCore l'ecrit dans un texte.
function NS.NomEnCouleur(cle)
    local nom = NS.NomCourt(cle)
    local p = NS.base and NS.base.PersoParCle and NS.base.PersoParCle(cle)
    local c = p and p.classe and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[p.classe]
    if not (c and c.r) then return nom end
    return string.format("|cff%02x%02x%02x%s|r", math.floor(c.r * 255 + 0.5), math.floor(c.g * 255 + 0.5),
        math.floor(c.b * 255 + 0.5), nom)
end
local function CouleurDeClasse(cle)
    local p = NS.base and NS.base.PersoParCle and NS.base.PersoParCle(cle)
    local c = p and p.classe and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[p.classe]
    if c and c.r then return { c.r, c.g, c.b } end
    return nil
end

-- Une aide raccourcie (une ligne) quand la langue en a une, sinon le texte
-- d'origine : jamais un texte anglais a la place d'une traduction.
local function Court(cle)
    local court = cle .. "_SHORT"
    local t = NS.LANGUES and NS.langue and NS.LANGUES[NS.langue]
    if NS.langue == "enUS" or (t and t[court]) then return L[court] or L[cle] end
    return L[cle]
end

local cadre
local etat = { cle = nil, ouvertes = {} }

-- Personnage choisi : le meme dans toute la suite (CraftCore, QuestCore).
-- Les personnages de la faction regardee (onglets Alliance / Horde).
local function PersosVisibles()
    local S, liste = NS.suite, {}
    for _, p in ipairs(NS.base.Persos()) do
        if not (S and S.Visible) or S.Visible(p.cle) then table.insert(liste, p) end
    end
    return liste
end

local function ChoisirPerso(cle)
    etat.cle = cle
    local S = NS.suite
    if S and S.PoserPersonnage and cle then etat.persoVu = S.PoserPersonnage(cle) end
end

-- Applique le choix fait dans un autre add-on, s'il est plus recent.
local function SuivreLaSuite()
    local S = NS.suite
    if not (S and S.Personnage) then return end
    local cle, version = S.Personnage()
    if version and version ~= etat.persoVu then
        etat.persoVu = version
        if cle and NS.base.PersoParCle(cle) then etat.cle = cle end
    end
end

-- ---------------------------------------------------------------------------
-- Lignes : une seule fabrique, reutilisee d'un dessin a l'autre.
-- ---------------------------------------------------------------------------

local function Ligne(contenu, index)
    contenu.lignes = contenu.lignes or {}
    local l = contenu.lignes[index]
    if l then return l end
    l = CreateFrame("Button", nil, contenu)
    l:SetHeight(HAUTEUR_LIGNE)
    pcall(l.RegisterForClicks, l, "LeftButtonUp")
    l:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    l.marqueur = l:CreateTexture(nil, "ARTWORK")
    l.marqueur:SetSize(14, 14)
    l.icone = l:CreateTexture(nil, "ARTWORK")
    l.icone:SetSize(16, 16)
    l.droite = l:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    l.droite:SetPoint("RIGHT", l, "RIGHT", -6, 0)
    l.droite:SetJustifyH("RIGHT")
    l.gauche = l:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    l.gauche:SetJustifyH("LEFT")
    l.gauche:SetWordWrap(false)
    l.gauche:SetPoint("RIGHT", l.droite, "LEFT", -12, 0)
    l.filet = l:CreateTexture(nil, "ARTWORK")
    NS.charte.Filet(l.filet, l)
    l.filet:SetColorTexture(0.54, 0.39, 0.17, 0.6)
    NS.charte.PoliceStable(l.gauche)
    -- Ce qui fait la ligne de base ; tout ce qui s'y ajoute a la demande
    -- (boutons, barre, rond, surlignage, bouton du journal...) est cache a
    -- chaque nouvelle pose.
    l.deBase = {}
    for _, r in ipairs({ l:GetRegions() }) do l.deBase[r] = true end
    contenu.lignes[index] = l
    return l
end

-- Une ligne reprise d'un rendu precedent repart de zero : ses ajouts caches,
-- son icone sans decoupe ni teinte, pleine opacite.
local function RemettreAZero(l)
    for _, enfant in ipairs({ l:GetChildren() }) do enfant:Hide() end
    for _, r in ipairs({ l:GetRegions() }) do
        if not l.deBase[r] then r:Hide() end
    end
    l.icone:SetTexCoord(0, 1, 0, 1)
    l.icone:SetDesaturated(false)
    l.icone:SetVertexColor(1, 1, 1)
    l.icone:SetSize(16, 16)
    l:SetAlpha(1)
end

-- Pose une ligne : retrait, marqueur de depliage, icone, textes, clic.
local function Poser(contenu, index, y, options)
    local l = Ligne(contenu, index)
    RemettreAZero(l)
    l:ClearAllPoints()
    l:SetPoint("TOPLEFT", contenu, "TOPLEFT", 0, -y)
    l:SetPoint("TOPRIGHT", contenu, "TOPRIGHT", 0, -y)
    local x = 2 + (options.retrait or 0)
    -- Le filet d'un titre part du debut du titre : rien ne depasse a gauche.
    l.filet:ClearAllPoints()
    l.filet:SetPoint("BOTTOMLEFT", l, "BOTTOMLEFT", x, 0)
    l.filet:SetPoint("BOTTOMRIGHT", l, "BOTTOMRIGHT", -8, 0)
    l.marqueur:ClearAllPoints()
    l.marqueur:SetPoint("LEFT", l, "LEFT", x, 0)
    if options.depliable then
        l.marqueur:SetTexture(options.deplie and "Interface\\Buttons\\UI-MinusButton-Up"
            or "Interface\\Buttons\\UI-PlusButton-Up")
        l.marqueur:Show()
        x = x + PAS_MARQUEUR
    else
        l.marqueur:Hide()
    end
    l.icone:ClearAllPoints()
    l.icone:SetPoint("LEFT", l, "LEFT", x, 0)
    if options.etatQuete ~= nil then
        -- Le rond du journal de quetes du jeu, comme dans le suivi.
        if options.etatQuete == -1 or not (NS.suivi and NS.suivi.Rond and NS.suivi.Rond(l, options.etatQuete, x - 1, -1)) then
            NS.suivi.Icone(l.icone, options.etatQuete)
            l.icone:Show()
        else
            l.icone:Hide()
        end
        x = x + PAS_ICONE
    elseif options.icone then
        l.icone:SetTexture(options.icone)
        l.icone:Show()
        x = x + PAS_ICONE
    else
        l.icone:Hide()
    end
    l.gauche:ClearAllPoints()
    l.gauche:SetPoint("LEFT", l, "LEFT", x, 0)
    l.gauche:SetPoint("RIGHT", l.droite, "LEFT", -12, 0)
    l.gauche:SetFontObject(options.police or "GameFontHighlightSmall")
    l.gauche:SetText(options.texte or "")
    local c = options.couleur or { 1, 1, 1 }
    -- Pleine opacite : une ligne reprise d'un texte explicatif (50 %) ne
    -- doit pas le rester.
    l.gauche:SetTextColor(c[1], c[2], c[3], 1)
    -- Un nom de personnage (a la couleur de sa classe) : la police des noms
    -- de la suite, jamais encre. Remis a zero a chaque pose.
    l.gauche.nomDePerso = options.nomDePerso and true or nil
    l.gauche.couleurPropre = options.nomDePerso and true or nil
    if options.nomDePerso then l.gauche.encre, l.gauche.couleurOrigine = nil, nil end
    local hauteurLigne = HAUTEUR_LIGNE
    if options.section and NS.charte.TitreDeSection(l.gauche, l.filet) then hauteurLigne = HAUTEUR_LIGNE + 6 end
    l:SetHeight(hauteurLigne)
    l.droite:ClearAllPoints()
    l.droite:SetPoint("RIGHT", l, "RIGHT", -(options.decalageDroite or 6), 0)
    l.droite:SetText(options.droite or "")
    -- Ligne mise en avant (zone ou l'on se trouve).
    if options.surligne then
        if not l.surligne then
            l.surligne = l:CreateTexture(nil, "BACKGROUND")
            l.surligne:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
            l.surligne:SetBlendMode("ADD")
            l.surligne:SetAllPoints()
        end
        l.surligne:Show()
    end
    local cd = options.couleurDroite or { 0.6, 0.6, 0.6 }
    l.droite:SetTextColor(cd[1], cd[2], cd[3])
    l.filet:SetShown(options.filet == true)
    -- Barre d'avancement a la facon des reputations du jeu : barre des
    -- competences et reputations de la fiche de personnage, cadre dore,
    -- texte blanc dessus ; couleur selon l'avancement, comme les niveaux de
    -- reputation (rouge, orange, jaune, vert).
    if options.barre then
        if not l.barre then
            local ok, b = pcall(CreateFrame, "StatusBar", nil, l, "BackdropTemplate")
            b = ok and b or CreateFrame("StatusBar", nil, l)
            b.sansEncre = true
            b:SetSize(170, 10)
            b:SetStatusBarTexture("Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar")
            b:SetMinMaxValues(0, 1)
            b.fond = b:CreateTexture(nil, "BACKGROUND")
            b.fond:SetAllPoints()
            b.fond:SetColorTexture(0, 0, 0, 0.65)
            local okC, cadreBarre = pcall(CreateFrame, "Frame", nil, b, "BackdropTemplate")
            cadreBarre = okC and cadreBarre or CreateFrame("Frame", nil, b)
            cadreBarre:SetPoint("TOPLEFT", -2, 2)
            cadreBarre:SetPoint("BOTTOMRIGHT", 2, -2)
            if cadreBarre.SetBackdrop then
                -- Bordure d'infobulle du jeu : coins arrondis.
                cadreBarre:SetBackdrop({ edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 5 })
                cadreBarre:SetBackdropBorderColor(0.8, 0.65, 0.35, 1)
            end
            cadreBarre:SetFrameLevel(b:GetFrameLevel() + 2)
            b.texte = cadreBarre:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            b.texte:SetPoint("CENTER", b, "CENTER", 0, 0)
            b.texte:SetWordWrap(false)
            b.texte:SetShadowOffset(1, -1)
            l.barre = b
        end
        -- Le texte de la barre : la police et la taille du corps (la barre
        -- n'est pas encree, elle prend donc la classe ici).
        if NS.charte.ClasseCorps then NS.charte.ClasseCorps(l.barre.texte) end
        l.barre:ClearAllPoints()
        l.barre:SetPoint("RIGHT", l, "RIGHT", -28, 0)
        l.barre:SetSize(options.barreHaute and 200 or 170, options.barreHaute and 16 or 14)
        l.barre:SetValue(options.barre)
        local c = options.couleurBarre
        if not c then
            local couleurs = _G.FACTION_BAR_COLORS
            local rang = (options.barre >= 1 and 8) or (options.barre >= 0.75 and 5) or (options.barre >= 0.5 and 4)
                or (options.barre >= 0.25 and 3) or 2
            local f = type(couleurs) == "table" and couleurs[rang]
            c = f and { f.r, f.g, f.b } or { 0.2, 0.7, 0.2 }
        end
        l.barre:SetStatusBarColor(c[1], c[2], c[3])
        l.barre.texte:SetText(options.texteBarre or "")
        l.barre.texte:SetTextColor(1, 1, 1)
        l.barre:Show()
        l.droite:SetText("")
        l.gauche:SetPoint("RIGHT", l.barre, "LEFT", -12, 0)
    end
    -- Rangee de boutons du jeu, de gauche a droite, a la place du texte.
    l.boutons = l.boutons or {}
    local bx = x
    local defs = options.boutons or {}
    -- A droite (sur la ligne d'un titre) : du dernier au premier.
    local aDroite = options.boutonsADroite == true
    local suivant
    for rang, def in ipairs(defs) do
        local b = l.boutons[rang]
        if not b then
            b = CreateFrame("Button", nil, l, "UIPanelButtonTemplate")
            b:SetHeight(HAUTEUR_BOUTON_LIGNE)
            l.boutons[rang] = b
        end
        b:SetText(def[1])
        b:SetWidth(math.max(60, (b.GetTextWidth and b:GetTextWidth() or 50) + 24))
        b:ClearAllPoints()
        b:SetScript("OnClick", def[2])
        b:SetEnabled(def[3] ~= false)
        b:Show()
        bx = bx + b:GetWidth() + 6
    end
    -- Placement : de gauche a droite, ou cale a droite en partant du dernier.
    if aDroite then
        for rang = #defs, 1, -1 do
            local b = l.boutons[rang]
            if suivant then b:SetPoint("RIGHT", suivant, "LEFT", -6, 0)
            elseif options.droite and options.droite ~= "" then
                -- Avec un etat a droite : les boutons juste avant lui.
                b:SetPoint("RIGHT", l.droite, "RIGHT", -((l.droite:GetStringWidth() or 0) + 12), 0)
            else b:SetPoint("RIGHT", l, "RIGHT", -4, 2) end
            suivant = b
        end
        l.gauche:SetPoint("RIGHT", suivant or l.droite, "LEFT", -12, 0)
    else
        local px = x
        for rang = 1, #defs do
            local b = l.boutons[rang]
            b:SetPoint("LEFT", l, "LEFT", px, 0)
            px = px + b:GetWidth() + 6
        end
    end
    -- Ligne attenuee (Disponibles : ce qui ne se fait pas maintenant).
    l:SetAlpha(options.attenue and 0.4 or 1)
    -- Maj+clic / Ctrl+clic sur une quete : la lier ou la partager (Base.lua).
    local auClic = options.auClic
    l:SetScript("OnClick", (auClic or options.survol) and function(self, ...)
        if NS.lien and NS.lien.Clic(self) then return end
        if auClic then return auClic(self, ...) end
    end or nil)
    l:EnableMouse(options.auClic ~= nil or options.survol ~= nil)
    local hl = l:GetHighlightTexture()
    if hl then hl:SetAlpha(options.auClic and 1 or 0) end
    l:SetScript("OnEnter", options.survol)
    l:SetScript("OnLeave", options.survol and function() GameTooltip:Hide() end or nil)
    l:Show()
    return y + hauteurLigne
end

-- Titre de page ou de section, dans la police des titres ; ses boutons
-- d'action (un a trois) sur la meme ligne, cales a droite.
local function Titre(contenu, index, y, texte, boutons)
    if y > 0 then y = y + ESPACE_SECTION end
    y = Poser(contenu, index, y, { texte = texte, section = true, filet = true, boutons = boutons, boutonsADroite = true })
    return y + 6
end

-- Un reglage oui / non sur une ligne : une case a cocher du jeu, calee a
-- droite, son libelle a sa gauche. Jamais un bouton dont le texte change au
-- clic. La ligne ne doit pas avoir de boutons cales a droite.
local function CaseSurLigne(l, texte, coche, auClic)
    local c = l.caseReglage
    if not c then
        c = CreateFrame("CheckButton", nil, l, "UICheckButtonTemplate")
        c:SetSize(24, 24)
        c.libelle = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        c.libelle:SetPoint("RIGHT", c, "LEFT", -2, 0)
        c.libelle:SetJustifyH("RIGHT")
        c.libelle:SetWordWrap(false)
        l.caseReglage = c
    end
    c:ClearAllPoints()
    c:SetPoint("RIGHT", l, "RIGHT", -4, 0)
    c.libelle:SetText(texte or "")
    c.libelle:SetTextColor(1, 1, 1)
    c:SetChecked(coche and true or false)
    c:SetScript("OnClick", function(self) auClic(self:GetChecked() and true or false) end)
    c:Show()
    l.gauche:SetPoint("RIGHT", c.libelle, "LEFT", -12, 0)
    return c
end

-- ---------------------------------------------------------------------------
-- Rendu
-- ---------------------------------------------------------------------------

local function Etat(p, id)
    local e = NS.ref.Etat(p, id)
    if e == "faite" then return L.PAGES_STATE_DONE, { 0.31, 0.82, 0.41 } end
    if e == "en cours" then return L.STATE_ACTIVE, { 1, 0.82, 0 } end
    return L.STATE_TODO, { 0.6, 0.6, 0.6 }
end

-- Apres un changement de parcours : fenetre, suivi et carte a jour.
local function ParcoursChange()
    if NS.carte then
        NS.carte.Invalider()
        pcall(NS.carte.Rendre)
    end
    if NS.suivi then pcall(NS.suivi.Rendre) end
    fen.Rendre()
end

local function SurvolObjet(objet)
    return function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if GameTooltip.SetItemByID then pcall(GameTooltip.SetItemByID, GameTooltip, objet) end
        GameTooltip:Show()
    end
end

-- ---------------------------------------------------------------------------
-- A quelle quete sert cet objet ? Sur la ligne du titre des quetes en cours :
-- une case ou deposer un objet (clic sans objet : les objets de quete des
-- sacs), et un champ pour taper son nom. Les resultats remplacent la liste.
-- ---------------------------------------------------------------------------

local function Rechercher(texte, objet, sacs)
    etat.recherche, etat.rechercheObjet, etat.rechercheSacs = texte, objet, sacs
    fen.Rendre()
end

-- Un nom a partir de trois lettres : en dessous, presque tout correspond.
local function RechercheActive()
    return (etat.recherche and string.len(etat.recherche) >= 3) or etat.rechercheObjet ~= nil or etat.rechercheSacs == true
end

local function ObjetSousLeCurseur()
    local quoi, objet = NS.Appeler(NS.Lecture("GetCursorInfo"))
    if quoi == "item" and tonumber(objet) then return tonumber(objet) end
    return nil
end

local function DeposerObjet()
    local objet = ObjetSousLeCurseur()
    if not objet then return false end
    pcall(ClearCursor)
    Rechercher(nil, objet, false)
    return true
end

local function OutilsDeRecherche(contenu)
    local o = contenu.rechercheObjet
    if o then return o end
    o = {}
    -- La case : biseau d'un bouton d'action du jeu, icone de l'objet dedans.
    local case = CreateFrame("Button", nil, contenu)
    -- Meme hauteur que les boutons de la ligne du titre.
    case:SetSize(HAUTEUR_BOUTON_LIGNE, HAUTEUR_BOUTON_LIGNE)
    case.icone = case:CreateTexture(nil, "ARTWORK")
    case.icone:SetAllPoints()
    case.biseau = case:CreateTexture(nil, "OVERLAY")
    case.biseau:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    case.biseau:SetPoint("TOPLEFT", -6, 6)
    case.biseau:SetPoint("BOTTOMRIGHT", 6, -6)
    case:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    pcall(case.RegisterForClicks, case, "LeftButtonUp")
    pcall(case.RegisterForDrag, case, "LeftButton")
    case:SetScript("OnReceiveDrag", DeposerObjet)
    case:SetScript("OnClick", function()
        if DeposerObjet() then return end
        if etat.rechercheSacs then Rechercher(nil, nil, false) else Rechercher(nil, nil, true) end
    end)
    case:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if etat.rechercheObjet and GameTooltip.SetItemByID then
            pcall(GameTooltip.SetItemByID, GameTooltip, etat.rechercheObjet)
        else
            GameTooltip:AddLine(L.SEARCH_SLOT_TIP, 1, 1, 1, true)
        end
        GameTooltip:Show()
    end)
    case:SetScript("OnLeave", function() GameTooltip:Hide() end)
    o.case = case
    -- Le champ : celui de recherche du jeu, a defaut un champ simple.
    local ok, champ = pcall(CreateFrame, "EditBox", nil, contenu, "SearchBoxTemplate")
    if not ok or not champ then champ = CreateFrame("EditBox", nil, contenu, "InputBoxTemplate") end
    champ:SetSize(150, HAUTEUR_BOUTON_LIGNE)
    champ:SetAutoFocus(false)
    champ:SetMaxLetters(60)
    champ:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    champ:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    champ:HookScript("OnTextChanged", function(self, parUtilisateur)
        if not parUtilisateur then return end
        local texte = self:GetText() or ""
        if texte == (etat.recherche or "") then return end
        Rechercher(texte, nil, false)
    end)
    -- La croix du champ efface aussi l'objet depose et la liste des sacs.
    if champ.clearButton then
        champ.clearButton:HookScript("OnClick", function() Rechercher(nil, nil, false) end)
    end
    if champ.Instructions then champ.Instructions:SetText(L.SEARCH_ITEM_HINT) end
    o.champ = champ
    contenu.rechercheObjet = o
    return o
end

-- Pose la case et le champ sur la ligne du titre, a gauche de ses boutons :
-- meme hauteur, meme centre, et le meme ecart de 6 que entre deux boutons
-- (le cadre du champ deborde de 5 a gauche, d'ou -11).
local function PoserRecherche(contenu, ligne)
    local o = OutilsDeRecherche(contenu)
    local premier = ligne.boutons and ligne.boutons[1]
    o.champ:ClearAllPoints()
    if premier and premier:IsShown() then
        o.champ:SetPoint("RIGHT", premier, "LEFT", -6, 0)
    else
        o.champ:SetPoint("RIGHT", ligne, "RIGHT", -6, 2)
    end
    o.case:ClearAllPoints()
    o.case:SetPoint("RIGHT", o.champ, "LEFT", -11, 0)
    ligne.gauche:SetPoint("RIGHT", o.case, "LEFT", -12, 0)
    local texte = etat.rechercheObjet and NS.ref.NomDObjet(etat.rechercheObjet) or (etat.recherche or "")
    if (o.champ:GetText() or "") ~= texte then o.champ:SetText(texte) end
    if etat.rechercheObjet then
        o.case.icone:SetTexture(NS.ref.IconeDObjet(etat.rechercheObjet))
        o.case.icone:SetAlpha(1)
    else
        o.case.icone:SetTexture("Interface\\PaperDoll\\UI-Backpack-EmptySlot")
        o.case.icone:SetAlpha(etat.rechercheSacs and 1 or 0.7)
    end
    if o.case.LockHighlight then
        if etat.rechercheSacs then o.case:LockHighlight() else o.case:UnlockHighlight() end
    end
    o.case:Show()
    o.champ:Show()
end

local ROLES = { objectif = "SEARCH_ROLE_OBJECTIVE", requis = "SEARCH_ROLE_REQUIRED",
    fourni = "SEARCH_ROLE_PROVIDED", commence = "SEARCH_ROLE_STARTS" }

-- Les resultats : chaque objet, puis les quetes ou il sert (deux niveaux,
-- comme le reste de la fenetre).
local function RendreRecherche(contenu, p, index, y)
    local gris = { 0.6, 0.6, 0.6 }
    if not NS.ref.IndexObjetsPret() then
        index = index + 1
        return index, Poser(contenu, index, y, { retrait = RETRAIT, texte = L.SEARCH_WAIT, couleur = gris })
    end
    local objets
    if etat.rechercheObjet then objets = { etat.rechercheObjet }
    elseif etat.rechercheSacs then objets = NS.ref.ObjetsDeQueteDesSacs()
    else objets = NS.ref.ChercherObjets(etat.recherche or "") end
    -- Par nom ou dans les sacs : seuls les objets qui servent encore a une
    -- quete du jeu (pas celles retirees).
    if not etat.rechercheObjet then
        local gardes = {}
        for _, objet in ipairs(objets) do
            if #NS.ref.QuetesDeLObjet(objet, p) > 0 then table.insert(gardes, objet) end
        end
        objets = gardes
    end
    if etat.rechercheSacs then
        index = index + 1
        y = Poser(contenu, index, y, { retrait = 0, texte = string.format(L.SEARCH_BAGS_TITLE, #objets),
            police = "GameFontNormalSmall", couleur = { 1, 0.82, 0 } })
    end
    if #objets == 0 then
        index = index + 1
        return index, Poser(contenu, index, y, { retrait = RETRAIT,
            texte = etat.rechercheSacs and L.SEARCH_BAGS_NONE or L.SEARCH_NONE, couleur = gris })
    end
    local compter = NS.Lecture("C_Item.GetItemCount", "GetItemCount")
    for _, objet in ipairs(objets) do
        local n = tonumber(NS.Appeler(compter, objet)) or 0
        index = index + 1
        local idObjet = objet
        y = Poser(contenu, index, y, { retrait = 0, icone = NS.ref.IconeDObjet(objet),
            texte = NS.ref.NomDObjet(objet), couleur = { 1, 1, 1 },
            droite = n > 0 and string.format(L.SEARCH_IN_BAGS, n) or nil,
            survol = SurvolObjet(idObjet) })
        local quetes = NS.ref.QuetesDeLObjet(objet, p)
        if #quetes == 0 then
            index = index + 1
            y = Poser(contenu, index, y, { retrait = RETRAIT, texte = L.SEARCH_NO_QUEST, couleur = gris })
        end
        for _, q in ipairs(quetes) do
            local r, g, b = NS.ref.CouleurDeNiveau(q.niveau, p.niveau)
            local etatTexte, etatCouleur
            if q.etat == "faite" then etatTexte, etatCouleur = L.PAGES_STATE_DONE, { 0.31, 0.82, 0.41 }
            elseif q.etat == "en cours" then etatTexte, etatCouleur = L.SEARCH_STATE_ACTIVE, { 1, 0.82, 0 }
            else etatTexte, etatCouleur = L.SEARCH_STATE_TODO, gris end
            local idQ, enCours = q.id, q.etat == "en cours"
            index = index + 1
            y = Poser(contenu, index, y, { retrait = RETRAIT,
                texte = string.format("[%d] %s", q.niveau, q.nom), couleur = { r, g, b },
                droite = etatTexte, couleurDroite = etatCouleur,
                survol = function(self)
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    local qj = p.quetes and p.quetes[idQ]
                    if qj then NS.ref.InfobulleDeQuete(GameTooltip, qj, idQ, p)
                    else NS.ref.InfobulleDeLaBase(GameTooltip, idQ, p) end
                    GameTooltip:Show()
                end,
                -- En cours : la quete depliee dans la liste ; sinon, ou elle
                -- se prend, sur la carte.
                auClic = function()
                    if enCours then
                        etat.ouvertes[idQ] = true
                        Rechercher(nil, nil, false)
                    else
                        fen.VoirQuete(idQ, p)
                    end
                end })
            local detail = L[ROLES[q.role] or "SEARCH_ROLE_OBJECTIVE"]
            if #q.autres > 0 then
                local noms = {}
                for _, x in ipairs(q.autres) do table.insert(noms, NS.ref.NomDObjet(x)) end
                detail = string.format(L.SEARCH_WITH, detail, table.concat(noms, ", "))
            end
            index = index + 1
            y = Poser(contenu, index, y, { retrait = RETRAIT * 2, texte = detail, couleur = { 0.75, 0.75, 0.75 } })
        end
        y = y + 4
    end
    return index, y
end

local function RendreQuetes(contenu, p, index, y)
    -- Par zone, comme les en-tetes du journal du jeu ; dans une zone, par niveau.
    local parZone, zones = {}, {}
    local total = 0
    -- Filtre : toutes les quetes, ou seulement celles a rendre.
    local filtre = NS.base.FiltreARendre()
    local nRendre = NS.base.NombreARendre(p)
    local boutonsTitre = {
        -- Le meme bouton Guider que le suivi (personnage connecte seulement).
        (p.cle == NS.ClePersonnage()) and { NS.guidage.EstActif("rendus", {}) and L.GUIDE_STOP or L.GUIDE_START, function()
            NS.guidage.Basculer("rendus", {})
            fen.Rendre()
        end, nRendre > 0 or NS.guidage.EstActif("rendus", {}) } or nil,
    }
    for id, q in pairs(p.quetes or {}) do
      if not filtre or q.complete == true then
        local zone = q.zone or L.ZONE_OTHER
        if not parZone[zone] then parZone[zone] = {} table.insert(zones, zone) end
        table.insert(parZone[zone], id)
        total = total + 1
      end
    end
    table.sort(zones)
    index = index + 1
    y = Titre(contenu, index, y, string.format(filtre and L.TURNIN_TITLE or L.ACTIVE, total), boutonsTitre)
    PoserRecherche(contenu, contenu.lignes[index])
    if RechercheActive() then return RendreRecherche(contenu, p, index, y) end
    if total == 0 then
        index = index + 1
        y = Poser(contenu, index, y, { retrait = RETRAIT, texte = filtre and L.TURNIN_NONE or L.NONE_ACTIVE,
            couleur = { 0.6, 0.6, 0.6 } })
        return index, y
    end
    for _, zone in ipairs(zones) do
        -- Zone repliable, son + au bord gauche du filet, comme les disponibles.
        local cleZ = "qz" .. zone
        local fermeeZ = etat.ouvertes[cleZ] == false
        index = index + 1
        y = Poser(contenu, index, y, { retrait = 0, depliable = true, deplie = not fermeeZ, texte = zone,
            police = "GameFontNormalSmall", couleur = { 1, 0.82, 0 },
            auClic = function()
                if etat.ouvertes[cleZ] == false then etat.ouvertes[cleZ] = nil else etat.ouvertes[cleZ] = false end
                fen.Rendre()
            end })
        local ids = fermeeZ and {} or parZone[zone]
        table.sort(ids, function(a, b)
            local qa, qb = p.quetes[a], p.quetes[b]
            if (qa.niveau or 0) ~= (qb.niveau or 0) then return (qa.niveau or 0) < (qb.niveau or 0) end
            return tostring(qa.titre) < tostring(qb.titre)
        end)
        for _, id in ipairs(ids) do
            local q = p.quetes[id]
            local ouverte = etat.ouvertes[id] == true
            local r, g, b = NS.ref.CouleurDeNiveau(q.niveau, p.niveau)
            local droite, couleurDroite
            if q.complete == true then
                local receveurs = filtre and NS.ref.Receveurs(id) or {}
                droite = receveurs[1] and string.format(L.TRACK_TURN_IN, receveurs[1]) or L.DONE
                couleurDroite = { 0.31, 0.82, 0.41 }
            elseif q.complete == -1 then
                droite, couleurDroite = L.FAILED, { 0.9, 0.3, 0.3 }
            else
                local faits = 0
                for _, o in ipairs(q.objectifs or {}) do if o.fait then faits = faits + 1 end end
                droite = string.format(L.OBJ_COUNT, faits, #(q.objectifs or {}))
            end
            local idQuete = id
            index = index + 1
            local qSurvol = q
            y = Poser(contenu, index, y, { retrait = RETRAIT,
                etatQuete = (q.complete == true) and true or (q.complete == -1 and -1 or false),
                survol = function(self)
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    NS.ref.InfobulleDeQuete(GameTooltip, qSurvol, idQuete, p)
                    GameTooltip:Show()
                end,
                texte = string.format("[%d] %s", q.niveau or 0, q.titre or ("#" .. id)), couleur = { r, g, b },
                droite = droite, couleurDroite = couleurDroite,
                auClic = function()
                    etat.ouvertes[idQuete] = not etat.ouvertes[idQuete] or nil
                    fen.Rendre()
                end })
            if ouverte then
                -- Un niveau sous le texte de la quete (apres son rond).
                local retrait2 = RETRAIT * 2 + PAS_ICONE
                for _, o in ipairs(q.objectifs or {}) do
                    index = index + 1
                    y = Poser(contenu, index, y, { retrait = retrait2, texte = "- " .. ((NS.suivi and NS.suivi.TexteObjectif) and NS.suivi.TexteObjectif(o) or tostring(o.texte or "")),
                        couleur = o.fait and { 0.31, 0.82, 0.41 } or { 0.85, 0.85, 0.85 } })
                end
                -- Ce que rapporte la quete : argent et experience, puis les objets.
                local resume = NS.ref.ResumeRecompenses(q)
                if resume then
                    index = index + 1
                    y = Poser(contenu, index, y, { retrait = retrait2, texte = string.format(L.REWARD_LINE, resume),
                        couleur = { 1, 0.82, 0 } })
                end
                local r = q.recompenses
                for _, o in ipairs(r and r.objets or {}) do
                    index = index + 1
                    y = Poser(contenu, index, y, { retrait = retrait2, icone = NS.ref.IconeDObjet(o.objet),
                        texte = NS.ref.NomDObjet(o.objet) .. ((o.n or 1) > 1 and (" x" .. o.n) or ""),
                        couleur = { 1, 1, 1 }, survol = SurvolObjet(o.objet) })
                end
                for rang, o in ipairs(r and r.choix or {}) do
                    index = index + 1
                    y = Poser(contenu, index, y, { retrait = retrait2, icone = NS.ref.IconeDObjet(o.objet),
                        texte = (rang == 1 and (L.REWARD_CHOICE .. " ") or "") .. NS.ref.NomDObjet(o.objet)
                            .. ((o.n or 1) > 1 and (" x" .. o.n) or ""),
                        couleur = { 0.85, 0.85, 0.85 }, survol = SurvolObjet(o.objet) })
                end
                -- Parcours : toute la suite, ou cette quete dans un parcours libre.
                if NS.parcours then
                    local suite = NS.parcours.Suite(p, id)
                    local cleP = p.cle
                    -- Ajouter a un parcours : les parcours libres et « Nouveau
                    -- parcours » dans la liste deroulante de la suite (jamais
                    -- une rangee d'un bouton par parcours).
                    local choix, actions = {}, {}
                    for _, pc in ipairs(NS.parcours.Liste(cleP)) do
                        if pc.genre == "selection" then
                            local idP = pc.id
                            table.insert(choix, { "p" .. tostring(idP), pc.nom })
                            actions["p" .. tostring(idP)] = function()
                                NS.parcours.Ajouter(cleP, idP, idQuete)
                                ParcoursChange()
                            end
                        end
                    end
                    table.insert(choix, { "nouveau", L.ROUTE_NEW })
                    actions.nouveau = function()
                        NS.parcours.CreerSelection(cleP, p, idQuete)
                        ParcoursChange()
                    end
                    local S = _G.CoreSuite
                    local avecListe = S and S.ListeDeroulante ~= nil
                    local boutons = { { string.format(L.ROUTE_MAKE_CHAIN, #suite), function()
                        local pc = NS.parcours.CreerSuite(cleP, p, idQuete)
                        if pc then
                            etat.page = "parcours"
                            etat.ouvertes["pc" .. pc.id] = true
                        end
                        ParcoursChange()
                    end, #suite > 0 } }
                    if not avecListe then
                        table.insert(boutons, { L.ROUTE_ADD, function()
                            etat.ajoutParcours = (etat.ajoutParcours ~= idQuete) and idQuete or nil
                            fen.Rendre()
                        end })
                    end
                    index = index + 1
                    -- Une seule quete : pas de "toute la suite".
                    y = Poser(contenu, index, y + 2, { retrait = retrait2, boutons = SansSuiteSiSeule(#suite, boutons) }) + 2
                    if avecListe then
                        local l = contenu.lignes[index]
                        if not l.listeAjout then
                            l.listeAjout = S.ListeDeroulante(l, function() return l.choixAjout or {} end,
                                function() return nil end,
                                function(v) local f = l.actionsAjout and l.actionsAjout[v] if f then f() end end)
                        end
                        l.choixAjout, l.actionsAjout = choix, actions
                        local li = l.listeAjout
                        li:ClearAllPoints()
                        local premier = l.boutons and l.boutons[1]
                        if premier and premier:IsShown() then
                            li:SetPoint("LEFT", premier, "RIGHT", 6, 0)
                        else
                            li:SetPoint("LEFT", l, "LEFT", 2 + retrait2, 0)
                        end
                        if li.Rendre then pcall(li.Rendre) end
                        -- Rien n'est choisi d'office : la liste dit ce qu'elle fait.
                        if li.bouton and li.bouton.libelle then li.bouton.libelle:SetText(L.ROUTE_ADD) end
                        li:Show()
                        y = y + 4
                    elseif etat.ajoutParcours == idQuete then
                        -- Sans la liste de la suite : le repli d'origine.
                        local rangee = {}
                        for _, c in ipairs(choix) do
                            local v = c[1]
                            table.insert(rangee, { c[2], function() etat.ajoutParcours = nil actions[v]() end })
                        end
                        index = index + 1
                        y = Poser(contenu, index, y, { retrait = retrait2 + RETRAIT, boutons = rangee }) + 2
                    end
                end
                local donneurs = NS.ref.Donneurs(id)
                local parObjet = NS.ref.LignesDepartParObjet(id)
                if parObjet then
                    for _, l in ipairs(parObjet) do
                        index = index + 1
                        y = Poser(contenu, index, y, { retrait = retrait2, texte = l, couleur = { 0.7, 0.7, 0.7 } })
                    end
                elseif #donneurs > 0 then
                    index = index + 1
                    y = Poser(contenu, index, y, { retrait = retrait2,
                        texte = string.format(L.GIVEN_BY, table.concat(donneurs, ", ")), couleur = { 0.7, 0.7, 0.7 } })
                end
                local receveurs = NS.ref.Receveurs(id)
                if #receveurs > 0 then
                    index = index + 1
                    y = Poser(contenu, index, y, { retrait = retrait2,
                        texte = string.format(L.TURN_IN, table.concat(receveurs, ", ")), couleur = { 0.7, 0.7, 0.7 } })
                end
                local groupe, une = NS.ref.Prerequis(id)
                for _, pre in ipairs(groupe) do
                    local texteEtat, c = Etat(p, pre)
                    index = index + 1
                    y = Poser(contenu, index, y, { retrait = retrait2,
                        texte = string.format(L.PREREQ, NS.ref.NomDeQuete(pre, p)), couleur = { 0.7, 0.7, 0.7 },
                        droite = texteEtat, couleurDroite = c })
                end
                for _, pre in ipairs(une) do
                    local texteEtat, c = Etat(p, pre)
                    index = index + 1
                    y = Poser(contenu, index, y, { retrait = retrait2,
                        texte = string.format(L.PREREQ, NS.ref.NomDeQuete(pre, p)), couleur = { 0.7, 0.7, 0.7 },
                        droite = texteEtat, couleurDroite = c })
                end
                for _, suite in ipairs(NS.ref.Suites(id)) do
                    local texteEtat, c = Etat(p, suite)
                    index = index + 1
                    y = Poser(contenu, index, y, { retrait = retrait2,
                        texte = string.format(L.NEXT, NS.ref.NomDeQuete(suite, p)), couleur = { 0.7, 0.7, 0.7 },
                        droite = texteEtat, couleurDroite = c })
                end
                y = y + 4
            end
        end
    end
    return index, y
end

local function Origine(sacs, banque)
    if sacs > 0 and banque > 0 then return L.BAGS .. ", " .. L.BANK end
    return banque > 0 and L.BANK or L.BAGS
end

local function RendreEchanges(contenu, p, index, y)
    if not NS.ref.StocksDisponibles() then
        index = index + 1
        y = Titre(contenu, index, y, string.format(L.CAN_GIVE, 0))
        index = index + 1
        y = Poser(contenu, index, y, { retrait = RETRAIT, texte = L.NEED_CRAFTCORE, couleur = { 0.6, 0.6, 0.6 } })
        return index, y
    end
    local donner = NS.ref.CePeutFournir(p)
    index = index + 1
    y = Titre(contenu, index, y, string.format(L.CAN_GIVE, #donner))
    if #donner == 0 then
        index = index + 1
        y = Poser(contenu, index, y, { retrait = RETRAIT, texte = L.CAN_GIVE_NONE, couleur = { 0.6, 0.6, 0.6 } })
    end
    for _, b in ipairs(donner) do
        index = index + 1
        y = Poser(contenu, index, y, { retrait = RETRAIT, icone = NS.ref.IconeDObjet(b.objet),
            texte = string.format(L.FOR_QUEST, NS.ref.NomDObjet(b.objet), NS.NomEnCouleur(b.cle),
                NS.ref.NomDeQuete(b.quete, b.perso), b.n, b.requis),
            droite = (b.sacs + b.banque) .. " (" .. Origine(b.sacs, b.banque) .. ")",
            couleurDroite = { 0.31, 0.82, 0.41 }, survol = SurvolObjet(b.objet) })
    end
    local recevoir = NS.ref.CeQuOnPeutLuiFournir(p)
    index = index + 1
    y = Titre(contenu, index, y, string.format(L.CAN_GET, #recevoir))
    if #recevoir == 0 then
        index = index + 1
        y = Poser(contenu, index, y, { retrait = RETRAIT, texte = L.CAN_GET_NONE, couleur = { 0.6, 0.6, 0.6 } })
    end
    for _, b in ipairs(recevoir) do
        index = index + 1
        y = Poser(contenu, index, y, { retrait = RETRAIT, icone = NS.ref.IconeDObjet(b.objet),
            texte = NS.ref.NomDObjet(b.objet) .. " : " .. NS.ref.NomDeQuete(b.quete, p) .. " ("
                .. b.n .. "/" .. b.requis .. ")",
            droite = string.format(L.FROM_CHAR, NS.NomEnCouleur(b.cle), b.sacs + b.banque, Origine(b.sacs, b.banque)),
            couleurDroite = { 1, 0.82, 0 }, survol = SurvolObjet(b.objet) })
    end
    return index, y
end

-- Personnages en haut, comme dans CraftCore : un portrait encadre par
-- personnage (le vrai pour le connecte, l'icone de classe pour les autres).
-- Le suivi, lui, reste toujours sur le personnage connecte.
local TAILLE_PORTRAIT = 30

local function PoserVisage(texture, p, estConnecte)
    texture:SetTexCoord(0, 1, 0, 1)
    if estConnecte and SetPortraitTexture and pcall(SetPortraitTexture, texture, "player") then return end
    local coords = _G.CLASS_ICON_TCOORDS and p.classe and _G.CLASS_ICON_TCOORDS[p.classe]
    if coords then
        texture:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
        pcall(texture.SetTexCoord, texture, coords[1], coords[2], coords[3], coords[4])
        return
    end
    texture:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
end

local function CreerPortrait(parent)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(TAILLE_PORTRAIT, TAILLE_PORTRAIT)
    b.cadre = b:CreateTexture(nil, "BACKGROUND")
    b.cadre:SetAllPoints()
    b.cadre:SetTexture("Interface\\Buttons\\UI-EmptySlot-Disabled")
    b.visage = b:CreateTexture(nil, "ARTWORK")
    b.visage:SetPoint("TOPLEFT", 4, -4)
    b.visage:SetPoint("BOTTOMRIGHT", -4, 4)
    b.halo = b:CreateTexture(nil, "OVERLAY")
    -- Halo un peu plus grand que le portrait, comme dans CraftCore.
    b.halo:SetPoint("TOPLEFT", b, "TOPLEFT", -2, 2)
    b.halo:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 2, -2)
    b.halo:SetTexture("Interface\\Buttons\\CheckButtonHilight")
    b.halo:SetBlendMode("ADD")
    b.halo:Hide()
    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end

-- La barre des personnages : celle de la suite, la meme partout.
local function RendreListe()
    local S = NS.suite or _G.CoreSuite
    local bande = cadre.bande
    local cles, dernier = S.BandePersos(bande, { choisi = etat.cle, auClic = function(cle)
        ChoisirPerso(cle)
        fen.Rendre()
    end })
    bande.ordre = cles
    bande.boutons = { dernier }
end

-- ---------------------------------------------------------------------------
-- Quetes communes : celles qu'au moins deux personnages ont en cours.
-- ---------------------------------------------------------------------------

local function Avancement(q)
    if q.complete == true then return L.DONE, { 0.31, 0.82, 0.41 } end
    if q.complete == -1 then return L.FAILED, { 0.9, 0.3, 0.3 } end
    local faits = 0
    for _, o in ipairs(q.objectifs or {}) do if o.fait then faits = faits + 1 end end
    return string.format(L.OBJ_COUNT, faits, #(q.objectifs or {})), nil
end

local function RendreCommunes(contenu, index, y)
    local parQuete = {}
    for _, p in ipairs(PersosVisibles()) do
        for id, q in pairs(p.quetes or {}) do
            parQuete[id] = parQuete[id] or {}
            table.insert(parQuete[id], { p = p, q = q })
        end
    end
    local parZone, zones, total = {}, {}, 0
    for id, liste in pairs(parQuete) do
        if #liste >= 2 then
            local zone = liste[1].q.zone or L.ZONE_OTHER
            if not parZone[zone] then parZone[zone] = {} table.insert(zones, zone) end
            table.insert(parZone[zone], id)
            total = total + 1
        end
    end
    table.sort(zones)
    -- Tout ouvrir / tout fermer : les zones et le detail de chaque quete.
    local toutOuvert = total > 0
    for zone, ids in pairs(parZone) do
        if etat.ouvertes["qz" .. zone] == false then toutOuvert = false end
        for _, id in ipairs(ids) do if etat.ouvertes["commune" .. id] ~= true then toutOuvert = false end end
    end
    index = index + 1
    y = Titre(contenu, index, y, string.format(L.COMMON_TITLE, total), total > 0 and {
        { toutOuvert and L.COMMON_CLOSE_ALL or L.COMMON_OPEN_ALL, function()
            for zone, ids in pairs(parZone) do
                etat.ouvertes["qz" .. zone] = (not toutOuvert) and nil or false
                for _, id in ipairs(ids) do etat.ouvertes["commune" .. id] = (not toutOuvert) and true or nil end
            end
            fen.Rendre()
        end },
    } or nil)
    -- Ce que c'est, pour qui n'a qu'un personnage.
    index = index + 1
    y = Poser(contenu, index, y, { retrait = RETRAIT, texte = L.COMMON_HELP, police = "GameFontDisableSmall",
        couleur = { 0.6, 0.6, 0.6 } }) + 4
    if total == 0 then
        index = index + 1
        y = Poser(contenu, index, y, { retrait = RETRAIT, texte = L.COMMON_NONE, couleur = { 0.6, 0.6, 0.6 } })
        return index, y
    end
    for _, zone in ipairs(zones) do
        -- Zone repliable, son + au bord gauche du filet, comme les disponibles.
        local cleZ = "qz" .. zone
        local fermeeZ = etat.ouvertes[cleZ] == false
        index = index + 1
        y = Poser(contenu, index, y, { retrait = 0, depliable = true, deplie = not fermeeZ, texte = zone,
            police = "GameFontNormalSmall", couleur = { 1, 0.82, 0 },
            auClic = function()
                if etat.ouvertes[cleZ] == false then etat.ouvertes[cleZ] = nil else etat.ouvertes[cleZ] = false end
                fen.Rendre()
            end })
        local ids = fermeeZ and {} or parZone[zone]
        table.sort(ids, function(a, b)
            local qa, qb = parQuete[a][1].q, parQuete[b][1].q
            if (qa.niveau or 0) ~= (qb.niveau or 0) then return (qa.niveau or 0) < (qb.niveau or 0) end
            return tostring(qa.titre) < tostring(qb.titre)
        end)
        for _, id in ipairs(ids) do
            local liste = parQuete[id]
            table.sort(liste, function(a, b) return tostring(a.p.cle) < tostring(b.p.cle) end)
            local q, premier = liste[1].q, liste[1].p
            local cleOuverte = "commune" .. id
            local ouverte = etat.ouvertes[cleOuverte] == true
            local r, g, b = NS.ref.CouleurDeNiveau(q.niveau, premier.niveau)
            local idQuete = id
            index = index + 1
            y = Poser(contenu, index, y, { retrait = RETRAIT,
                texte = string.format("[%d] %s", q.niveau or 0, q.titre or ("#" .. id)), couleur = { r, g, b },
                droite = string.format(L.COMMON_COUNT, #liste),
                survol = function(self)
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    NS.ref.InfobulleDeQuete(GameTooltip, q, idQuete, premier)
                    GameTooltip:Show()
                end,
                auClic = function()
                    etat.ouvertes[cleOuverte] = not etat.ouvertes[cleOuverte] or nil
                    fen.Rendre()
                end })
            -- Ou en est chacun.
            for _, e in ipairs(liste) do
                local texteEtat, couleurEtat = Avancement(e.q)
                index = index + 1
                y = Poser(contenu, index, y, { retrait = RETRAIT * 2,
                    etatQuete = (e.q.complete == true) and true or (e.q.complete == -1 and -1 or false),
                    texte = NS.NomCourt(e.p.cle), couleur = CouleurDeClasse(e.p.cle) or { 0.9, 0.9, 0.9 },
                    nomDePerso = CouleurDeClasse(e.p.cle) ~= nil,
                    droite = texteEtat, couleurDroite = couleurEtat })
                if ouverte then
                    for _, o in ipairs(e.q.objectifs or {}) do
                        index = index + 1
                        y = Poser(contenu, index, y, { retrait = RETRAIT * 3 + PAS_ICONE,
                            texte = "- " .. ((NS.suivi and NS.suivi.TexteObjectif) and NS.suivi.TexteObjectif(o) or tostring(o.texte or "")),
                            couleur = o.fait and { 0.31, 0.82, 0.41 } or { 0.85, 0.85, 0.85 } })
                    end
                end
            end
        end
    end
    return index, y
end

-- ---------------------------------------------------------------------------
-- Parcours : suites de quetes a faire dans l'ordre, comme les projets de
-- CraftCore.
-- ---------------------------------------------------------------------------

local COULEURS_ETAPE = {
    faite = { 0.31, 0.82, 0.41 }, rendre = { 0.31, 0.82, 0.41 }, cours = { 1, 0.82, 0 },
    prendre = { 1, 0.82, 0 }, attente = { 0.6, 0.6, 0.6 },
}

local function TexteEtape(p, id, e)
    if e == "faite" then return L.STATE_DONE end
    if e == "rendre" then return L.DONE end
    if e == "cours" then
        local q = p.quetes[id]
        local faits = 0
        for _, o in ipairs(q.objectifs or {}) do if o.fait then faits = faits + 1 end end
        return string.format(L.OBJ_COUNT, faits, #(q.objectifs or {}))
    end
    if e == "prendre" then return L.ROUTE_TO_TAKE end
    local niveau = tonumber(NS.ref.Lire("QuestDB", id, "requiredLevel")) or 0
    if p.niveau and niveau > p.niveau then return string.format(L.ROUTE_LEVEL, niveau) end
    return L.ROUTE_WAITING
end

local function SurvolEtape(p, id)
    return function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        local q = p.quetes and p.quetes[id]
        if q then
            NS.ref.InfobulleDeQuete(GameTooltip, q, id, p)
        else
            NS.ref.InfobulleDeLaBase(GameTooltip, id, p)
        end
        GameTooltip:Show()
    end
end

local function RendreParcours(contenu, p, index, y, filtre)
    -- Filtre : "kit" (trajets de donjon, page Donjons) ou les autres
    -- (page Parcours), comme les onglets Itineraire du suivi.
    local liste = {}
    for _, pc in ipairs(NS.parcours.Liste(p.cle)) do
        -- La saga a son propre bloc (RendreSaga) : pas dans la liste.
        if pc.genre ~= "saga" and (not filtre or ((pc.genre == "kit") == (filtre == "kit"))) then table.insert(liste, pc) end
    end
    if filtre == "kit" and #liste == 0 then return index, y end
    -- Progression : seulement pour le personnage connecte (son experience).
    local connecte = p.cle == NS.ClePersonnage()
    local manque = connecte and NS.disponibles.XPManquante() or 0
    index = index + 1
    -- Le guidage vers un niveau est dans Progression.
    y = Titre(contenu, index, y, string.format(filtre == "kit" and L.ROUTE_TITLE_KIT or L.ROUTE_TITLE, #liste))
    if #liste == 0 then
        index = index + 1
        y = Poser(contenu, index, y, { retrait = RETRAIT, texte = L.ROUTE_NONE, couleur = { 0.6, 0.6, 0.6 } })
        return index, y
    end
    -- Regroupes par genre, chaque groupe se replie.
    local groupes = {
        { cle = "suite", titre = L.ROUTE_GROUP_CHAINS, aide = L.ROUTE_GROUP_CHAINS_HELP, liste = {} },
        { cle = "selection", titre = L.ROUTE_GROUP_FREE, aide = L.ROUTE_GROUP_FREE_HELP, liste = {} },
        { cle = "progression", titre = L.ROUTE_GROUP_LEVEL, aide = L.ROUTE_GROUP_LEVEL_HELP, liste = {} },
        { cle = "kit", titre = L.ROUTE_GROUP_KIT, aide = L.ROUTE_GROUP_KIT_HELP, liste = {} },
    }
    for _, pc in ipairs(liste) do
        table.insert((pc.genre == "suite" and groupes[1].liste) or (pc.genre == "progression" and groupes[3].liste)
            or (pc.genre == "kit" and groupes[4].liste) or groupes[2].liste, pc)
    end
    for _, groupe in ipairs(groupes) do
      if #groupe.liste > 0 then
        local cleGroupe = "grp" .. groupe.cle
        -- Page Donjons : les trajets directement sous leur titre.
        local sansEntete = filtre == "kit"
        local groupeFerme = not sansEntete and etat.ouvertes[cleGroupe] == false
        -- Chaque genre de parcours sous son propre titre de section (comme
        -- les autres pages), avec ce qu'il est, en une ligne.
        if not sansEntete then
        if y > 0 then y = y + ESPACE_SECTION end
        index = index + 1
        y = Poser(contenu, index, y, { retrait = 0, depliable = true, deplie = not groupeFerme, section = true, filet = true,
            texte = groupe.titre .. " (" .. #groupe.liste .. ")",
            auClic = function()
                if etat.ouvertes[cleGroupe] == false then etat.ouvertes[cleGroupe] = nil
                else etat.ouvertes[cleGroupe] = false end
                fen.Rendre()
            end }) + 2
        end
        if not groupeFerme and not sansEntete and groupe.aide then
            index = index + 1
            y = Poser(contenu, index, y, { retrait = RETRAIT, texte = groupe.aide, police = "GameFontDisableSmall",
                couleur = { 0.6, 0.6, 0.6 } }) + 2
        end
      if not groupeFerme then
    for _, pc in ipairs(groupe.liste) do
        local faites, total, pct = NS.parcours.Avancement(p, pc)
        local cleOuverte = "pc" .. pc.id
        local ouvert = etat.ouvertes[cleOuverte] == true
        local idP = pc.id
        index = index + 1
        y = Poser(contenu, index, y, { retrait = RETRAIT, depliable = true, deplie = ouvert,
            police = "GameFontNormalSmall", texte = pc.nom, couleur = { 1, 0.82, 0 },
            droite = string.format(L.ROUTE_PROGRESS, faites, total, pct),
            couleurDroite = pct >= 100 and { 0.31, 0.82, 0.41 } or { 1, 1, 1 },
            survol = pc.genre == "zone" and function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                NS.ref.InfobulleDeZone(GameTooltip, p, pc)
                GameTooltip:Show()
            end or nil,
            auClic = function()
                etat.ouvertes[cleOuverte] = not etat.ouvertes[cleOuverte] or nil
                fen.Rendre()
            end })
        if pc.genre == "progression" and pc.objectifXP then
            index = index + 1
            y = Poser(contenu, index, y, { retrait = RETRAIT, couleur = { 0.75, 0.75, 0.75 },
                texte = string.format(L.ROUTE_LEVEL_PLAN, pc.xpPrevue or 0, pc.objectifXP)
                    .. (pc.tempsPrevu and string.format(L.ROUTE_TIME_PLAN, math.max(1, math.floor(pc.tempsPrevu / 60 + 0.5)))
                    or "") })
            -- L'autre voie : des monstres, si c'est plus court que le trajet.
            local manque = (NS.Appeler(UnitXPMax, "player") or 0) - (NS.Appeler(UnitXP, "player") or 0)
            local alt = NS.disponibles and NS.disponibles.ParLesMonstres
                and NS.disponibles.ParLesMonstres(manque, NS.Appeler(UnitLevel, "player"))
            if alt and pc.niveauVise == (NS.Appeler(UnitLevel, "player") or 0) + 1 then
                local plusVite = not pc.tempsPrevu or alt.secondes < pc.tempsPrevu
                index = index + 1
                y = Poser(contenu, index, y, { retrait = RETRAIT,
                    couleur = plusVite and { 0.31, 0.82, 0.41 } or { 0.75, 0.75, 0.75 },
                    texte = NS.disponibles.TexteMonstres(alt) .. (plusVite and L.ALT_FASTER or "") })
            end
        end
        -- La prochaine chose a faire, toujours visible.
        local rang, prochaine = NS.parcours.Prochaine(p, pc)
        index = index + 1
        if prochaine then
            local e = NS.parcours.EtatEtape(p, prochaine)
            y = Poser(contenu, index, y, { retrait = RETRAIT,
                texte = string.format(L.ROUTE_NEXT, rang, NS.ref.NomDeQuete(prochaine, p)),
                couleur = { 0.9, 0.9, 0.9 }, droite = TexteEtape(p, prochaine, e), couleurDroite = COULEURS_ETAPE[e],
                survol = SurvolEtape(p, prochaine) })
        else
            y = Poser(contenu, index, y, { retrait = RETRAIT, texte = L.ROUTE_FINISHED, couleur = { 0.31, 0.82, 0.41 } })
        end
        if ouvert then
            for r, id in ipairs(pc.etapes) do
                local e = NS.parcours.EtatEtape(p, id)
                local choisie = etat.etapeChoisie and etat.etapeChoisie[1] == idP and etat.etapeChoisie[2] == r
                local niveau = (p.quetes[id] and p.quetes[id].niveau) or NS.ref.Lire("QuestDB", id, "questLevel") or 0
                local rangEtape = r
                index = index + 1
                y = Poser(contenu, index, y, { retrait = RETRAIT * 2,
                    etatQuete = (e == "rendre") and true or ((e == "cours") and false or nil),
                    icone = (e == "prendre") and "Interface\\GossipFrame\\AvailableQuestIcon" or nil,
                    texte = (tonumber(niveau) or 0) > 0
                        and string.format("%d. [%d] %s", r, niveau, NS.ref.NomDeQuete(id, p))
                        or string.format("%d. %s", r, NS.ref.NomDeQuete(id, p)),
                    couleur = (e == "faite") and { 0.55, 0.55, 0.55 } or { 1, 1, 1 },
                    droite = TexteEtape(p, id, e), couleurDroite = COULEURS_ETAPE[e],
                    survol = SurvolEtape(p, id),
                    auClic = function()
                        if choisie then etat.etapeChoisie = nil else etat.etapeChoisie = { idP, rangEtape } end
                        fen.Rendre()
                    end })
                if choisie then
                    index = index + 1
                    y = Poser(contenu, index, y + 2, { retrait = RETRAIT * 3, boutons = {
                        { L.ROUTE_UP, function()
                            NS.parcours.Deplacer(p.cle, idP, rangEtape, -1)
                            etat.etapeChoisie = { idP, rangEtape - 1 }
                            ParcoursChange()
                        end, rangEtape > 1 },
                        { L.ROUTE_DOWN, function()
                            NS.parcours.Deplacer(p.cle, idP, rangEtape, 1)
                            etat.etapeChoisie = { idP, rangEtape + 1 }
                            ParcoursChange()
                        end, rangEtape < #pc.etapes },
                        { L.ROUTE_REMOVE, function()
                            NS.parcours.Retirer(p.cle, idP, rangEtape)
                            etat.etapeChoisie = nil
                            ParcoursChange()
                        end },
                    } }) + 2
                end
            end
            local confirmer = etat.confirmerParcours == idP
            local uidP = pc.uid
            local guideIci = NS.guidage.EstActif("parcours", { uid = uidP })
            if etat.renommer == idP then
                index = index + 1
                local yLigne = y + 4
                y = Poser(contenu, index, yLigne, { retrait = RETRAIT, texte = "" }) + 4
                local saisie = contenu.saisieNom
                if not saisie then
                    saisie = CreateFrame("EditBox", nil, contenu, "InputBoxTemplate")
                    saisie:SetSize(240, 20)
                    saisie:SetAutoFocus(true)
                    saisie:SetMaxLetters(40)
                    contenu.saisieNom = saisie
                end
                saisie:ClearAllPoints()
                saisie:SetPoint("TOPLEFT", contenu, "TOPLEFT", RETRAIT * 2 + 6, -yLigne)
                saisie:SetText(pc.nom or "")
                saisie:SetScript("OnEnterPressed", function(self)
                    local nom = strtrim and strtrim(self:GetText() or "") or (self:GetText() or "")
                    if nom ~= "" then pc.nom = nom end
                    etat.renommer = nil
                    self:ClearFocus()
                    ParcoursChange()
                end)
                saisie:SetScript("OnEscapePressed", function(self)
                    etat.renommer = nil
                    self:ClearFocus()
                    fen.Rendre()
                end)
                saisie:Show()
                if saisie.SetFocus then saisie:SetFocus() end
            end
            index = index + 1
            y = Poser(contenu, index, y + 4, { retrait = RETRAIT, boutons = {
                { L.ROUTE_RENAME, function()
                    etat.renommer = (etat.renommer ~= idP) and idP or nil
                    fen.Rendre()
                end },
                { confirmer and L.ROUTE_DELETE_CONFIRM or L.ROUTE_DELETE, function()
                    if confirmer then
                        if guideIci then NS.suite.Arreter("joueur") end
                        NS.parcours.Supprimer(p.cle, idP)
                        etat.confirmerParcours = nil
                    else
                        etat.confirmerParcours = idP
                    end
                    ParcoursChange()
                end },
                (p.cle == NS.ClePersonnage()) and { guideIci and L.ROUTE_GUIDE_STOP or L.ROUTE_GUIDE_START, function()
                    NS.guidage.Basculer("parcours", { uid = uidP })
                    if not guideIci and NS.suivi and NS.suivi.MontrerParcours then pcall(NS.suivi.MontrerParcours, idP) end
                    fen.Rendre()
                end } or nil,
            } }) + 4
            -- Montre sur la carte : une case (le libelle « Sur la carte » de
            -- chaque langue, sans son « oui »).
            do
                local texte = L.ROUTE_MAP_ON or ""
                texte = string.match(texte, "^(.-)%s*:") or string.match(texte, "^(.-)：") or texte
                CaseSurLigne(contenu.lignes[index], texte, pc.carte == true, function(oui)
                    pc.carte = oui
                    ParcoursChange()
                end)
            end
        end
        y = y + 6
    end
      end
        y = y + 4
      end
    end
    return index, y
end

-- ---------------------------------------------------------------------------
-- Mon histoire et Disponibles : un seul modele (Core/Pages.lua), les memes
-- zones dans le meme ordre, la meme ligne de zone, la meme ligne de quete et
-- les memes actions.
--   Disponibles  la zone ou l'on est, puis par continent les zones ou une
--                quete est a prendre maintenant ;
--   Mon histoire les memes, plus, replies sous chaque continent, "Plus tard"
--                (rien a prendre maintenant) et "Derriere vous" (fini ou gris).
-- Une zone : "N a prendre . 12 min" et la barre des quetes rendues. Depliee :
-- chaque quete restante et son etat, les grises repliees en bas. Une quete
-- depliee : voir sur la carte, guider, toute la suite.
-- ---------------------------------------------------------------------------

-- "[12] " a la couleur de difficulte du jeu pour ce personnage.
local function NiveauColore(niveau, niveauPerso)
    if not niveau or niveau <= 0 then return "" end
    local r, g, b = NS.ref.CouleurDeNiveau(niveau, niveauPerso)
    return string.format("|cff%02x%02x%02x[%d]|r ", math.floor(r * 255), math.floor(g * 255), math.floor(b * 255), niveau)
end

-- Un texte coupe a `n` caracteres (UTF-8), pour tenir sur une ligne.
local function Couper(texte, n)
    texte = tostring(texte or "")
    local compte, fin = 0, #texte
    for i = 1, #texte do
        local o = texte:byte(i)
        if o < 128 or o >= 192 then
            compte = compte + 1
            if compte > n then fin = i - 1 break end
        end
    end
    if fin < #texte then return texte:sub(1, fin) .. "..." end
    return texte
end

local function Minutes(secondes)
    return string.format(L.PAGES_MINUTES, math.max(1, math.ceil((secondes or 0) / 60)))
end

-- Le compteur d'une zone, le meme sur les deux pages.
local function Compteur(z, n)
    n = n or 0
    local texte = string.format(L.PAGES_TO_TAKE, n)
    if z.temps then texte = texte .. " · " .. Minutes(z.temps) end
    return (n > 0 and "|cffffd100" or "|cff8c8c8c") .. texte .. "|r"
end

-- Ce que dit la ligne d'une quete, a droite, et sa couleur.
local GRIS = { 0.6, 0.6, 0.6 }
local function TexteEtat(p, q)
    local e = q.etat
    if e == "faite" then return L.PAGES_STATE_DONE, { 0.31, 0.82, 0.41 } end
    if e == "rendre" then return L.STORY_TURN_IN, { 0.31, 0.82, 0.41 } end
    if e == "cours" then
        return string.format(L.STORY_ACTIVE_PCT, NS.suivi.Avancement(p.quetes and p.quetes[q.id]) or 0), { 1, 0.82, 0 }
    end
    if e == "prendre" then return L.STORY_TO_TAKE, { 1, 0.82, 0 } end
    if e == "bloquee" then
        if q.pre then return string.format(L.PAGES_AFTER, Couper(NS.ref.NomDeQuete(q.pre, p), 30)), GRIS end
        return L.PAGES_UNAVAILABLE, GRIS
    end
    if e == "objet" then
        local _, pnj, conteneur = NS.pages.SourceDObjet(q.id)
        if pnj then return string.format(L.PAGES_ITEM_ON, Couper(pnj, 28)), { 0.85, 0.85, 0.85 } end
        if conteneur then return string.format(L.PAGES_ITEM_IN, Couper(conteneur, 28)), { 0.85, 0.85, 0.85 } end
        return L.PAGES_ITEM_UNKNOWN, GRIS
    end
    if e == "haute" then
        local requis = tonumber(NS.ref.Lire("QuestDB", q.id, "requiredLevel")) or 0
        if p.niveau and requis > p.niveau then return string.format(L.ROUTE_LEVEL, requis), GRIS end
        return L.PAGES_TOO_HIGH, GRIS
    end
    if e == "retiree" then return L.STORY_RETIRED, GRIS end
    return L.PAGES_UNAVAILABLE, GRIS
end

-- Voir une quete sur la carte : son donneur (ou l'entree de son donjon), ou
-- pour une quete lancee par un objet, le monstre le plus proche qui le
-- donne. Jamais sans effet : rien de connu, on le dit.
local function Localiser(id, p)
    local D = NS.donjons
    if (D.LieuDuDonneur(id) ~= nil) or (D.DeQuete and D.DeQuete(id) and not NS.pages.Lieu(id, p)) then
        fen.VoirQuete(id, p)
        return
    end
    local lieu = NS.pages.Lieu(id, p)
    if lieu and NS.pageCarte and NS.pageCarte.MontrerQuete then
        NS.pageCarte.MontrerQuete(id, lieu.carte, lieu.x, lieu.y, NS.ref.NomDeQuete(id, p), lieu.nom, true)
        fen.OuvrirCarte()
        return
    end
    NS.Dire(L.PAGES_NOWHERE)
end

-- Une ligne de quete, et depliee : d'ou elle vient et ses actions.
-- Une etape de suite (pages Quetes de classe, de metiers, Suites
-- remarquables) porte en plus : rang (sa place dans la suite, « 2. »),
-- donjon (l'icone de donjon devant), raison (bloquee : ce qui manque, a
-- droite) et suivante (vient apres, pas encore faisable : en gris, sans etat).
local GRIS_SUITE = { 0.55, 0.55, 0.55 }
-- Un texte long en lignes qui tiennent dans la largeur : d'abord une phrase
-- (ou une partie entre « ; ») par ligne, puis coupe aux mots si besoin.
local mesure
local function Decouper(contenu, texte, largeur)
    mesure = mesure or contenu:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    mesure:Hide()
    local lignes = {}
    local parties = {}
    local reste = tostring(texte or "")
    while true do
        local a, b = reste:find("[%.;]%s+")
        if not a then break end
        table.insert(parties, reste:sub(1, a))
        reste = reste:sub(b + 1)
    end
    if reste ~= "" then table.insert(parties, reste) end
    for _, partie in ipairs(parties) do
        local cour = ""
        for mot in partie:gmatch("%S+") do
            local essai = cour == "" and mot or (cour .. " " .. mot)
            mesure:SetText(essai)
            if cour ~= "" and (mesure:GetStringWidth() or 0) > largeur then
                table.insert(lignes, cour)
                cour = mot
            else
                cour = essai
            end
        end
        if cour ~= "" then table.insert(lignes, cour) end
    end
    return lignes
end

local function LigneQuetePage(contenu, p, index, y, q, retrait)
    local id = q.id
    local cleOuverte = "pq" .. id
    local ouverte = etat.ouvertes[cleOuverte] == true
    local droite, couleurDroite = TexteEtat(p, q)
    if q.raison then droite, couleurDroite = Couper(q.raison, 40), GRIS end
    if q.suivante then droite = nil end
    local rr, gg, bb = NS.ref.CouleurDeNiveau(q.niveau, p.niveau)
    local options = { retrait = retrait, texte = (q.rang and (q.rang .. ". ") or "")
            .. (q.donjon and (NS.ref.IconeDonjon(16) .. " ") or "") .. string.format("[%d] %s", q.niveau, NS.ref.NomDeQuete(id, p)),
        couleur = q.suivante and GRIS_SUITE or { rr, gg, bb }, droite = droite, couleurDroite = couleurDroite, decalageDroite = 28,
        survol = SurvolEtape(p, id),
        auClic = function()
            etat.ouvertes[cleOuverte] = not etat.ouvertes[cleOuverte] or nil
            fen.Rendre()
        end }
    -- Le rond du journal pour les quetes prises, le ! pour celles a prendre,
    -- l'icone de l'objet pour celles qu'un objet lance ; les autres gardent
    -- la meme marge (textes alignes).
    if q.suivante then
        options.retrait = retrait + PAS_ICONE
    elseif q.etat == "faite" then
        -- Faite : comme dans les donjons et le suivi, le point
        -- d'interrogation vert et toute la ligne en vert, "Faite" au bout.
        options.etatQuete = "fait"
        options.couleur = { 0.31, 0.82, 0.41 }
        options.droite, options.couleurDroite = L.PAGES_STATE_DONE, { 0.31, 0.82, 0.41 }
    elseif q.etat == "rendre" or q.etat == "cours" then
        options.etatQuete = q.etat == "rendre"
    elseif q.etat == "prendre" then
        options.icone = "Interface\\GossipFrame\\AvailableQuestIcon"
    elseif q.etat == "objet" then
        options.icone = NS.ref.IconeDObjet((NS.pages.SourceDObjet(id)))
    else
        options.retrait = retrait + PAS_ICONE
    end
    index = index + 1
    y = Poser(contenu, index, y, options)
    if not ouverte then return index, y end
    local sous = retrait + PAS_ICONE
    -- D'ou elle vient : l'objet qui la lance, ou celui qui la donne.
    local objet, pnj, conteneur = NS.pages.SourceDObjet(id)
    local origine
    if objet and #NS.ref.Donneurs(id) <= 1 and not NS.donjons.LieuDuDonneur(id) then
        local nomObjet = NS.ref.NomDObjet(objet)
        origine = pnj and string.format(L.PAGES_ITEM_FROM, nomObjet, pnj)
            or conteneur and string.format(L.PAGES_ITEM_FROM, nomObjet, conteneur)
            or string.format(L.PAGES_ITEM_START, nomObjet)
    else
        local donneurs = NS.ref.Donneurs(id)
        origine = donneurs[1] and string.format(L.DUNGEON_GIVER, donneurs[1]) or nil
    end
    if q.etat == "rendre" or q.etat == "cours" or q.etat == "faite" then origine = nil end
    local connu = NS.pages.Lieu(id, p) ~= nil or (NS.donjons.DeQuete and NS.donjons.DeQuete(id) ~= nil)
    if origine then
        index = index + 1
        y = Poser(contenu, index, y, { retrait = sous, texte = origine, couleur = { 0.85, 0.85, 0.85 } })
    end
    if not connu and q.etat ~= "rendre" and q.etat ~= "cours" and q.etat ~= "faite" then
        index = index + 1
        y = Poser(contenu, index, y, { retrait = sous, texte = L.PAGES_NOWHERE, couleur = GRIS })
    end
    -- Comment faire (quetes de classe, de metier, suites remarquables), aere
    -- comme l'infobulle : le titre ; notre conseil, une idee par ligne ; ce
    -- que dit la base de quetes (chaque objet, puis d'ou il vient dessous) ;
    -- a qui la rendre.
    if NS.explications and q.etat ~= "faite" then
        local X = NS.explications
        local okX, lignesX = pcall(X.Lignes, id)
        if okX and #lignesX > 0 then
            local largeur = (contenu:GetWidth() or 600) - 60
            local function Ecrire(texte, retraitX, couleur, puce)
                for rangM, morceau in ipairs(Decouper(contenu, texte, math.max(200, largeur - retraitX))) do
                    index = index + 1
                    y = Poser(contenu, index, y, { retrait = retraitX + ((rangM > 1 and puce) and LARGEUR_PUCE or 0),
                        texte = ((rangM == 1 and puce) and "• " or "") .. morceau, couleur = couleur })
                end
            end
            index = index + 1
            -- Qui le dit : QuestCore, a sa couleur (encre sur le parchemin).
            local S = NS.suite or _G.CoreSuite
            -- La couleur claire : l'encrage du parchemin la fonce comme le reste.
            local qui = (S and S.Signe) and S.Signe("QuestCore") or "QuestCore"
            y = Poser(contenu, index, y + 6, { retrait = sous, texte = qui .. " : " .. L.EXPLAIN_TITLE, couleur = { 1, 0.82, 0 } }) + 2
            local base, rendu = false, nil
            for _, lx in ipairs(lignesX) do
                if lx.conseil then
                    for _, m in ipairs(X.Morceaux(lx.texte)) do
                        Ecrire(m.texte, sous + RETRAIT + (m.puce and PAS_PUCE or 0), { 1, 1, 1 }, m.puce)
                    end
                elseif lx.rendu then
                    rendu = lx.texte
                else
                    if not base then
                        base = true
                        index = index + 1
                        y = Poser(contenu, index, y + 8, { retrait = sous + RETRAIT, texte = L.EXPLAIN_FROM_DB, couleur = GRIS }) + 2
                    end
                    Ecrire(lx.nom or lx.texte, sous + RETRAIT + PAS_PUCE, { 1, 1, 1 }, true)
                    if lx.detail then Ecrire(lx.detail, sous + RETRAIT * 2 + PAS_PUCE, GRIS) end
                end
            end
            if rendu then
                y = y + 6
                Ecrire(rendu, sous + RETRAIT, { 0.31, 0.82, 0.41 })
            end
            y = y + 6
        end
    end
    -- Les actions : voir, guider (cette quete seule, annulable par le meme
    -- bouton), toute la suite en itineraire.
    local boutons = {}
    local enJournal = q.etat == "rendre" or q.etat == "cours"
    table.insert(boutons, { L.DUNGEON_LOCATE_GIVER, function() Localiser(id, p) end, connu or enJournal })
    if p.cle == NS.ClePersonnage() then
        local params = { ids = { id } }
        local actif = NS.guidage.EstActif("quetes", params)
        local guidable = enJournal or ((q.etat == "prendre" or q.etat == "objet")
            and #(NS.carte.PointsPour(id, p) or {}) > 0)
        table.insert(boutons, { actif and L.GUIDE_STOP or L.GUIDE_START, function()
            NS.guidage.Basculer("quetes", { ids = { id } })
            fen.Rendre()
        end, actif or guidable })
    end
    local suite = NS.parcours.Suite(p, id)
    if #suite > 1 then
        local cleP = p.cle
        table.insert(boutons, { string.format(L.ROUTE_MAKE_CHAIN, #suite), function()
            local pc = NS.parcours.CreerSuite(cleP, p, id)
            if pc then
                etat.page = "parcours"
                etat.ouvertes["pc" .. pc.id] = true
            end
            ParcoursChange()
        end })
    end
    index = index + 1
    y = Poser(contenu, index, y + 2, { retrait = sous, boutons = boutons }) + 4
    return index, y
end

-- Ce que montre chaque page, zone par zone (le meme modele, Core/Pages.lua) :
--   Disponibles  toutes les quetes prenables maintenant, partout (et celles
--                qu'un objet a ramasser lance) ; pas de barre ;
--   Mon histoire les zones a sa portee et celles ou il a deja rendu des
--                quetes : la barre faites / total, les quetes en cours et
--                celles a sa portee (avec leur raison), les grises et les
--                faites repliees en bas.
local function QuetesDeLaPage(z, histoire)
    local liste, grises = {}, {}
    for _, q in ipairs(z.quetes or {}) do
        if histoire then
            if q.portee then table.insert(q.gris and grises or liste, q) end
        elseif q.disponible then
            table.insert(liste, q)
        end
    end
    return liste, grises
end

local function CompteDeLaPage(z, histoire)
    if histoire then return z.aPrendre or 0 end
    return z.disponibles or 0
end

-- Un groupe replie dans une zone (quetes grises, quetes faites).
local function Repli(contenu, p, index, y, cle, texte, quetes, retrait)
    if #quetes == 0 then return index, y end
    local ouvert = etat.ouvertes[cle] == true
    index = index + 1
    y = Poser(contenu, index, y, { retrait = retrait, depliable = true, deplie = ouvert, texte = texte, couleur = GRIS,
        auClic = function() etat.ouvertes[cle] = not ouvert or nil fen.Rendre() end })
    if ouvert then
        for _, q in ipairs(quetes) do index, y = LigneQuetePage(contenu, p, index, y, q, retrait + RETRAIT) end
    end
    return index, y
end

-- Une zone : sa ligne (la meme sur les deux pages ; la barre seulement dans
-- Mon histoire), et depliee, ses quetes.
local function LigneDeZone(contenu, p, index, y, z, retrait, histoire)
    local cleOuverte = "pz" .. z.cle
    local ouverte = etat.ouvertes[cleOuverte]
    if ouverte == nil then ouverte = z.ici == true end
    local ici = z.ici and ("   |cff4fd16a" .. L.STORY_HERE .. "|r") or ""
    index = index + 1
    if z.vide then
        y = Poser(contenu, index, y, { retrait = retrait, texte = z.nom .. ici, couleur = { 1, 1, 1 } })
        index = index + 1
        return index, Poser(contenu, index, y, { retrait = retrait + RETRAIT, texte = L.PAGES_HERE_EMPTY, couleur = GRIS })
    end
    local options = { retrait = retrait, depliable = true, deplie = ouverte,
        texte = NiveauColore(z.niveau, p.niveau) .. z.nom
            .. (z.donjon and ("  |cff8c8c8c(" .. L.PAGES_DUNGEON .. ")|r") or "") .. "   "
            .. Compteur(z, CompteDeLaPage(z, histoire)) .. ici,
        couleur = { 1, 1, 1 },
        auClic = function()
            etat.ouvertes[cleOuverte] = not ouverte
            fen.Rendre()
        end }
    if histoire then
        options.barre = z.total > 0 and (z.faites / z.total) or 0
        options.texteBarre = string.format(L.STORY_BAR, z.faites, z.total,
            z.total > 0 and math.floor(z.faites * 100 / z.total) or 0)
    end
    y = Poser(contenu, index, y, options)
    if not ouverte then return index, y end
    local dedans = retrait + RETRAIT
    local quetes, grises = QuetesDeLaPage(z, histoire)
    -- Toute la zone en un itineraire (il rejoint les itineraires, sans
    -- arreter le guidage en cours).
    -- Toute la zone, c'est toutes ses quetes qui restent : grises, a prendre,
    -- bloquees par une precedente ou trop hautes pour l'instant (l'itineraire
    -- met chacune derriere ce qu'il faut faire avant).
    local restantes = {}
    for _, q in ipairs(z.quetes or {}) do
        if q.etat ~= "retiree" then table.insert(restantes, q.id) end
    end
    if #restantes > 0 and p.cle == NS.ClePersonnage() then
        local aire, nomZ = z.aire, z.nom
        index = index + 1
        y = Poser(contenu, index, y + 2, { retrait = dedans, boutons = { { L.STORY_ZONE_ROUTE, function()
            local cleP = NS.ClePersonnage()
            local pc = cleP and NS.parcours.CreerZone(cleP, p, aire, nomZ, restantes)
            if pc then
                NS.Dire(string.format(L.STORY_ZONE_ROUTE_DONE, pc.nom, #pc.etapes))
                etat.page = "parcours"
                etat.ouvertes["pc" .. pc.id] = true
                ParcoursChange()
            end
        end }, { L.GUIDE_START, function()
            -- Guider toute la zone : son itineraire (cree ou mis a jour), guide
            -- dans l'ordre le plus court.
            local cleP = NS.ClePersonnage()
            local pc = cleP and NS.parcours.CreerZone(cleP, p, aire, nomZ, restantes)
            if pc and NS.guidage and NS.guidage.Lancer then
                ParcoursChange()
                NS.guidage.Lancer("parcours", { uid = pc.uid })
            end
        end } } }) + 2
    end
    if #quetes == 0 and #grises == 0 then
        index = index + 1
        y = Poser(contenu, index, y, { retrait = dedans, couleur = GRIS,
            texte = histoire and L.STORY_ZONE_DONE or L.PAGES_HERE_NONE })
    end
    if histoire then
        -- Mon histoire : toutes les quetes de la zone dans l'ordre des
        -- niveaux, faites comprises (en vert) : on voit ou l'on en est.
        local toutes = {}
        for _, q in ipairs(quetes) do table.insert(toutes, q) end
        for _, q in ipairs(grises) do table.insert(toutes, q) end
        for _, q in ipairs(z.faitesIds or {}) do table.insert(toutes, q) end
        table.sort(toutes, function(a, b)
            local na, nb = tonumber(a.niveau) or 0, tonumber(b.niveau) or 0
            if na ~= nb then return na < nb end
            return (tonumber(a.id) or 0) < (tonumber(b.id) or 0)
        end)
        for _, q in ipairs(toutes) do index, y = LigneQuetePage(contenu, p, index, y, q, dedans) end
    else
        for _, q in ipairs(quetes) do index, y = LigneQuetePage(contenu, p, index, y, q, dedans) end
    end
    return index, y + 4
end

-- Une page qui n'a pas pu se calculer le dit, sous son titre (jamais vide).
local function PageEnEchec(contenu, index, y, quoi, souci)
    NS.base.NoterIncident(quoi, souci)
    index = index + 1
    y = Poser(contenu, index, y, { retrait = RETRAIT, texte = L.PAGE_FAILED or "", couleur = GRIS })
    return index, y
end

local function RendrePageDeQuetes(contenu, p, index, y, page)
    local histoire = page == "histoire"
    index = index + 1
    if histoire then
        -- Quetes qu'on ne peut plus prendre : comptees ou non (le reglage),
        -- une case sur la ligne du titre.
        y = Titre(contenu, index, y, L.NAV_STORY)
        CaseSurLigne(contenu.lignes[index], L.SET_STORY_RETIRED, NS.histoire.AvecRetirees(), function(oui)
            NS.histoire.PoserAvecRetirees(oui)
            fen.Rendre()
        end)
    else
        y = Titre(contenu, index, y, L.PAGES_TITLE_AVAIL)
    end
    local ok, m = pcall(NS.pages.Modele, p)
    if not ok then return PageEnEchec(contenu, index, y, "pages", m) end
    -- Ce que montre la page, et comment lire une ligne : une ligne chacune.
    local aides = histoire and { Court("PAGES_HELP_STORY"), Court("PAGES_HELP_COUNT"), Court("PAGES_HELP_CLICK") }
        or { Court("PAGES_HELP_AVAIL"), L.PAGES_HELP_COUNT_AVAIL, Court("PAGES_HELP_CLICK") }
    for _, texte in ipairs(aides) do
        index = index + 1
        y = Poser(contenu, index, y, { retrait = RETRAIT, texte = texte, police = "GameFontDisableSmall", couleur = GRIS })
    end
    y = y + 8
    -- La zone ou l'on est, toujours en tete, meme vide.
    if m.ici then index, y = LigneDeZone(contenu, p, index, y, m.ici, 0, histoire) y = y + 6 end
    local rang = 0
    for _, c in ipairs(m.continents) do
        local zones, total = {}, 0
        for _, z in ipairs(c.zones) do
            if (histoire and z.dansHistoire) or (not histoire and (z.disponibles or 0) > 0) then
                table.insert(zones, z)
                total = total + CompteDeLaPage(z, histoire)
            end
        end
        if m.ici and not m.ici.vide and m.ici.continent == c.carte then total = total + CompteDeLaPage(m.ici, histoire) end
        if #zones > 0 or c.ici then
            rang = rang + 1
            local cleC = "pcont" .. tostring(c.carte or 0)
            local ouvert = etat.ouvertes[cleC]
            if ouvert == nil then ouvert = c.ici or (rang == 1 and not m.ici) end
            index = index + 1
            -- Le continent : un titre de section repliable (le gabarit des
            -- titres, comme les groupes de parcours), son compte en gris.
            y = Poser(contenu, index, y + ESPACE_SECTION, { retrait = 0, depliable = true, deplie = ouvert,
                section = true, filet = true,
                texte = c.nom .. "   |cff8c8c8c" .. string.format(L.PAGES_TO_TAKE, total) .. "|r",
                auClic = function() etat.ouvertes[cleC] = not ouvert fen.Rendre() end }) + 2
            if ouvert then
                if #zones == 0 then
                    index = index + 1
                    y = Poser(contenu, index, y, { retrait = RETRAIT, texte = L.PAGES_NONE_HERE, couleur = GRIS })
                end
                for _, z in ipairs(zones) do index, y = LigneDeZone(contenu, p, index, y, z, RETRAIT, histoire) end
            end
        end
    end
    return index, y
end

local function RendreHistoire(contenu, p, index, y) return RendrePageDeQuetes(contenu, p, index, y, "histoire") end
local function RendreDisponibles(contenu, p, index, y) return RendrePageDeQuetes(contenu, p, index, y, "disponibles") end

-- Ouvre une quete dans la page qui la montre : sa zone, son continent, son
-- groupe et ses grises depliees (clic sur un ! de la carte, page Niveau).
local function DeplierQuete(p, id)
    local z = NS.pages.ZoneDeQuete(p, id)
    if not z then return "disponibles" end
    etat.ouvertes["pz" .. z.cle] = true
    etat.ouvertes["pcont" .. tostring(z.continent or 0)] = true
    etat.ouvertes["pq" .. id] = true
    for _, q in ipairs(z.quetes) do
        if q.id == id and q.gris then etat.ouvertes["pg" .. z.cle] = true end
    end
    return "disponibles"
end

-- ---------------------------------------------------------------------------
-- Donjons : chaque donjon, son entree et ses quetes. Pour chaque quete qui
-- reste : chez qui la prendre, et ce qu'il faut avoir fait avant.
-- ---------------------------------------------------------------------------

local RendreDonjonOuvert
-- Recompenses d'une quete en une ligne : celles du journal si elle y est,
-- sinon celles de la base. Trois objets au plus, a la couleur de leur qualite.
local function LigneDeRecompenses(p, id)
    local q = p.quetes and p.quetes[id]
    local objets = {}
    local r = q and q.recompenses
    if r then
        for _, o in ipairs(r.objets or {}) do table.insert(objets, o.objet) end
        for _, o in ipairs(r.choix or {}) do table.insert(objets, o.objet) end
    else
        for _, objet in ipairs(NS.ref.ObjetsDeLaBase(id) or {}) do table.insert(objets, objet) end
    end
    if #objets == 0 then return nil end
    local morceaux = {}
    local info = NS.Lecture("C_Item.GetItemInfo", "GetItemInfo")
    for k, objet in ipairs(objets) do
        if k > 3 then table.insert(morceaux, "+" .. (#objets - 3)) break end
        local qualite = select(3, NS.Appeler(info, objet))
        local c = qualite and _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[qualite]
        local hex = c and c.hex or "|cffffffff"
        table.insert(morceaux, string.format("|T%s:16|t %s%s|r", tostring(NS.ref.IconeDObjet(objet)), hex,
            NS.ref.NomDObjet(objet)))
    end
    return string.format(L.DUNGEON_REWARDS, table.concat(morceaux, "   "))
end

-- Un donjon deplie : son entree, puis ses rubriques, dans l'ordre ou les
-- faire (NS.donjons.Preparation) : les suites de quetes d'abord, les quetes
-- a prendre avant d'y aller, celles qui se prennent dedans, puis plus tard
-- (niveau) et deja faites. Une quete par ligne, son etat a droite.
RendreDonjonOuvert = function(contenu, p, d, index, y)
    if NS.ref.ConstruireIndexRecompenses then NS.ref.ConstruireIndexRecompenses() end
    local prep = NS.donjons.Preparation(p, d)
    local suites, avant, dedans, plusTard = prep.suites, prep.avant, prep.dedans, prep.plusTard
    local aPrendre, enPoche = prep.trajet, prep.enPoche
    -- Un trajet deja cree pour ce donjon suit tout seul.
    pcall(NS.donjons.MettreAJourKit, p, d)

    -- L'entree, puis une rangee : nos deux actions a gauche, le journal de
    -- donjons (DungeonJournal) seul a droite.
    local e = d.entrees[1]
    if e then
        local nomZone = NS.Appeler(NS.Lecture("C_Map.GetMapInfo"), e.carte)
        nomZone = type(nomZone) == "table" and nomZone.name or "?"
        index = index + 1
        y = Poser(contenu, index, y + 2, { retrait = RETRAIT * 2,
            texte = string.format(L.DUNGEON_ENTRANCE, nomZone, e.x * 100, e.y * 100),
            couleur = { 0.85, 0.85, 0.85 } })
    end
    local boutons = {}
    if e then
        local nomD, entree = d.nom, e
        table.insert(boutons, { L.DUNGEON_SHOW_MAP, function()
            if NS.pageCarte and NS.pageCarte.MontrerEntree then
                NS.pageCarte.MontrerEntree(entree.carte, entree.x, entree.y, nomD)
            end
            fen.OuvrirCarte()
        end })
    end
    if #aPrendre > 0 then
        local ids, cleP, nomD, zoneD = aPrendre, p.cle, d.nom, d.zone
        table.insert(boutons, { string.format(L.DUNGEON_KIT_ROUTE, #ids), function()
            local pc = NS.parcours.CreerKit and NS.parcours.CreerKit(cleP, ids, string.format(L.DUNGEON_KIT_NAME, nomD), zoneD)
            if pc then
                etat.page = "parcours"
                etat.ouvertes["pc" .. pc.id] = true
                -- Comme tout nouveau trajet : le suivi le montre et la fleche part.
                if cleP == NS.ClePersonnage() then
                    if NS.suivi and NS.suivi.MontrerParcours then pcall(NS.suivi.MontrerParcours, pc.id) end
                    pcall(NS.guidage.Lancer, "parcours", { uid = pc.uid })
                end
                fen.Rendre()
            end
        end })
    end
    index = index + 1
    y = Poser(contenu, index, y, { retrait = RETRAIT * 2, boutons = boutons })
    do
        local l = contenu.lignes[index]
        local installe = _G.ForeverDungeonJournal_NS ~= nil
        local connu = installe and NS.donjons.NomDansLeJournal(d) ~= nil
        if not l.journal then
            l.journal = CreateFrame("Button", nil, l, "UIPanelButtonTemplate")
            l.journal:SetHeight(HAUTEUR_BOUTON_LIGNE)
            if l.journal.SetMotionScriptsWhileDisabled then l.journal:SetMotionScriptsWhileDisabled(true) end
            l.journal:SetScript("OnLeave", function() GameTooltip:Hide() end)
        end
        local b = l.journal
        b:SetText(L.DUNGEON_JOURNAL)
        b:SetWidth((b:GetTextWidth() or 120) + 24)
        b:ClearAllPoints()
        b:SetPoint("RIGHT", l, "RIGHT", -8, 0)
        b:SetEnabled(connu)
        local donjon = d
        b:SetScript("OnClick", function() NS.donjons.OuvrirJournal(donjon, false) end)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(L.DUNGEON_JOURNAL, 1, 0.82, 0)
            GameTooltip:AddLine(connu and L.DUNGEON_JOURNAL_TIP or (installe and L.DUNGEON_JOURNAL_UNKNOWN
                or L.DUNGEON_JOURNAL_MISSING), 1, 1, 1, true)
            GameTooltip:Show()
        end)
        b:Show()
        l.journalVu = true
    end
    if not (_G.ForeverDungeonJournal_NS ~= nil) then
        index = index + 1
        y = Poser(contenu, index, y, { retrait = RETRAIT * 2, police = "GameFontDisableSmall", couleur = { 0.6, 0.6, 0.6 },
            texte = L.DUNGEON_JOURNAL_MISSING })
    end
    y = y + 4

    -- Une quete par ligne, son etat a droite ; un clic la deplie : chez qui
    -- la prendre (et le voir sur la carte), ce qui la debloque, ses recompenses.
    local function Quete(q, retrait)
        local id = q.id
        local niveau = tonumber(NS.ref.Lire("QuestDB", id, "questLevel")) or 0
        local droite, couleurDroite
        if q.etat == "faite" then
            droite, couleurDroite = L.DUNGEON_DONE, { 0.31, 0.82, 0.41 }
        elseif q.etat == "rendre" then
            droite, couleurDroite = L.STORY_TURN_IN, { 0.31, 0.82, 0.41 }
        elseif q.etat == "cours" then
            droite, couleurDroite = L.DUNGEON_IN_LOG, { 0.31, 0.82, 0.41 }
        elseif q.dedans then
            -- Se prend dans l'instance : seulement indiquee.
            droite, couleurDroite = L.DUNGEON_INSIDE, { 0.4, 0.75, 1 }
        elseif q.etat == "prendre" then
            droite, couleurDroite = L.STORY_TO_TAKE, { 1, 0.82, 0 }
        else
            local requis = q.niveau or tonumber(NS.ref.Lire("QuestDB", id, "requiredLevel")) or 0
            if p.niveau and requis > p.niveau then
                droite, couleurDroite = string.format(L.ROUTE_LEVEL, requis), { 0.6, 0.6, 0.6 }
            else
                droite, couleurDroite = L.DUNGEON_LOCKED, { 0.6, 0.6, 0.6 }
            end
        end
        local cleOuverte = "dq" .. id
        local ouverte = etat.ouvertes[cleOuverte] == true
        local rr, gg, bb = NS.ref.CouleurDeNiveau(niveau, p.niveau)
        -- Faite : toute la ligne en vert, avec le point d'interrogation vert,
        -- comme dans le suivi. Plus disponible : en gris.
        if q.etat == "faite" then rr, gg, bb = 0.31, 0.82, 0.41 end
        if q.etat == "plusDispo" then
            rr, gg, bb = 0.6, 0.6, 0.6
            droite, couleurDroite = L.DUNGEON_GONE, { 0.6, 0.6, 0.6 }
        end
        -- Dans mon journal et en groupe : la partager, comme DungeonJournal.
        local boutons
        local enGroupe = NS.Appeler(NS.Lecture("IsInGroup"))
        if (q.etat == "cours" or q.etat == "rendre") and enGroupe and p.connecte then
            boutons = { { L.DUNGEON_SHARE, function()
                local indexDe = NS.Lecture("GetQuestLogIndexByID")
                local i = indexDe and NS.Appeler(indexDe, id)
                if i and i > 0 then
                    NS.Appeler(NS.Lecture("SelectQuestLogEntry"), i)
                    NS.Appeler(NS.Lecture("QuestLogPushQuest"))
                end
            end } }
        end
        index = index + 1
        y = Poser(contenu, index, y, { retrait = retrait, boutons = boutons, boutonsADroite = boutons ~= nil,
            etatQuete = (q.etat == "faite") and "fait" or ((q.etat == "rendre") and true or ((q.etat == "cours") and false or nil)),
            icone = (q.etat == "prendre" and not q.dedans) and "Interface\\GossipFrame\\AvailableQuestIcon" or nil,
            texte = string.format("[%d] %s", niveau, NS.ref.NomDeQuete(id, p)),
            couleur = { rr, gg, bb },
            droite = droite, couleurDroite = couleurDroite, decalageDroite = 28,
            survol = SurvolEtape(p, id),
            auClic = function()
                etat.ouvertes[cleOuverte] = not etat.ouvertes[cleOuverte] or nil
                fen.Rendre()
            end })
        if not ouverte then return end
        -- Un niveau sous le texte de la quete (apres son icone).
        local sous = retrait + PAS_ICONE + RETRAIT
        -- Maillon d'une suite : la quete du donjon qu'il debloque.
        if q.pour then
            index = index + 1
            y = Poser(contenu, index, y, { retrait = sous, texte = string.format(L.DUNGEON_FOR, NS.ref.NomDeQuete(q.pour, p)),
                couleur = { 0.85, 0.85, 0.85 } })
        end
        if q.etat == "prendre" or q.etat == "attente" then
            local donneurs = NS.ref.Donneurs(id)
            if donneurs[1] then
                index = index + 1
                y = Poser(contenu, index, y, { retrait = sous, texte = string.format(L.DUNGEON_GIVER, donneurs[1]),
                    couleur = { 0.85, 0.85, 0.85 } })
                local lieu = NS.donjons.LieuDuDonneur(id)
                if lieu then
                    index = index + 1
                    y = Poser(contenu, index, y, { retrait = sous, boutons = { { L.DUNGEON_LOCATE_GIVER, function()
                        fen.VoirQuete(id, p)
                    end } } })
                end
            end
        end
        if q.etat == "attente" then
            local manque = NS.donjons.PrealablesManquants(p, id)
            local noms = {}
            for k, pre in ipairs(manque) do
                if k > 3 then table.insert(noms, "...") break end
                local ep = NS.parcours.EtatEtape(p, pre)
                local tag = (ep == "prendre" and L.DUNGEON_PRE_TAKE) or ((ep == "cours" or ep == "rendre") and L.DUNGEON_PRE_ACTIVE)
                    or L.DUNGEON_PRE_LOCKED
                table.insert(noms, NS.ref.NomDeQuete(pre, p) .. " |cff8c8c8c(" .. tag .. ")|r")
            end
            if #noms > 0 then
                index = index + 1
                y = Poser(contenu, index, y, { retrait = sous, texte = string.format(L.DUNGEON_AFTER, table.concat(noms, ", ")),
                    couleur = { 0.7, 0.7, 0.7 } })
            end
        end
        local recompenses = LigneDeRecompenses(p, id)
        if recompenses then
            index = index + 1
            y = Poser(contenu, index, y, { retrait = sous, texte = recompenses,
                couleur = { 0.85, 0.85, 0.85 }, police = "GameFontHighlightSmall" })
        end
        y = y + 2
    end

    local function Rubrique(texte)
        index = index + 1
        y = Poser(contenu, index, y + 6, { retrait = RETRAIT * 2, police = "GameFontNormalSmall", couleur = { 1, 0.82, 0 },
            texte = texte }) + 2
    end
    -- 1. Les suites de quetes qui se font avant (le plus long, en premier).
    if #suites > 0 then
        Rubrique(string.format(L.DUNGEON_CHAINS, #suites))
        for _, q in ipairs(suites) do Quete(q, RETRAIT * 2) end
    end
    -- 2. Les quetes du donjon a prendre avant d'y aller.
    -- Rien a prendre du tout (tout est fait) : pas de rubrique vide.
    local toutFait = #(d.restantes or {}) == 0
    if #avant > 0 or not toutFait then
        Rubrique(#avant > 0 and string.format(L.DUNGEON_KIT, enPoche, #avant) or L.DUNGEON_KIT_TITLE)
    end
    if #avant == 0 and not toutFait then
        index = index + 1
        y = Poser(contenu, index, y, { retrait = RETRAIT * 2, texte = L.DUNGEON_KIT_EMPTY,
            couleur = { 0.6, 0.6, 0.6 } })
    end
    for _, q in ipairs(avant) do Quete(q, RETRAIT * 2) end
    -- 3. Celles qui se prennent dans l'instance : indiquees, pas guidees.
    if #dedans > 0 then
        Rubrique(string.format(L.DUNGEON_INSIDE_LIST, #dedans))
        for _, q in ipairs(dedans) do
            local pasPrise = q.etat ~= "cours" and q.etat ~= "rendre"
            Quete({ id = q.id, etat = q.etat, dedans = pasPrise }, RETRAIT * 2)
        end
    end
    if #plusTard > 0 then
        Rubrique(string.format(L.DUNGEON_LATER, #plusTard))
        for _, q in ipairs(plusTard) do Quete(q, RETRAIT * 2) end
    end
    -- Deja faites : elles restent listees, marquees comme faites.
    if #(d.faitesIds or {}) > 0 then
        Rubrique(string.format(L.DUNGEON_DONE_LIST, #d.faitesIds))
        for _, id in ipairs(d.faitesIds) do Quete({ id = id, etat = "faite" }, RETRAIT * 2) end
    end
    -- Plus disponibles : la quete vers laquelle elles menent est deja faite
    -- (le jeu ne les propose plus) ; ni a faire, ni comptees.
    if #(d.plusDispoIds or {}) > 0 then
        Rubrique(string.format(L.DUNGEON_GONE_LIST, #d.plusDispoIds))
        for _, id in ipairs(d.plusDispoIds) do Quete({ id = id, etat = "plusDispo" }, RETRAIT * 2) end
    end
    return index, y + 6
end

local function RendreDonjons(contenu, p, index, y)
    if not (NS.donjons and NS.donjons.Disponible()) then
        index = index + 1
        y = Poser(contenu, index, y + 8, { retrait = RETRAIT, texte = L.DUNGEON_NO_BASE, couleur = { 0.6, 0.6, 0.6 } })
        return index, y
    end
    index = index + 1
    y = Titre(contenu, index, y, L.NAV_DUNGEONS)
    local ok, liste = pcall(NS.donjons.Liste, p)
    if not ok then return PageEnEchec(contenu, index, y, "donjons", liste) end
    index = index + 1
    y = Poser(contenu, index, y, { retrait = RETRAIT, texte = Court("DUNGEON_HELP"), police = "GameFontDisableSmall",
        couleur = { 0.6, 0.6, 0.6 } }) + 4
    local zoneIci = NS.Appeler(NS.Lecture("GetRealZoneText"))
    local raids = false
    for _, d in ipairs(liste) do
        if d.raid and not raids then
            raids = true
            index = index + 1
            y = Titre(contenu, index, y, L.DUNGEON_RAIDS)
        end
        local cleOuverte = "donjon" .. d.zone
        local ouverte = etat.ouvertes[cleOuverte] == true
        local ici = zoneIci and d.nom == zoneIci
        local niveaux = ""
        -- Tout fini : toute la ligne en vert (le fait passe avant la couleur
        -- de niveau).
        local fini = d.total > 0 and d.faites >= d.total
        if d.mini then
            local milieu = math.floor((d.mini + (d.maxi or d.mini)) / 2)
            local r, g, b = NS.ref.CouleurDeNiveau(milieu, p.niveau)
            if fini then r, g, b = 0.31, 0.82, 0.41 end
            niveaux = string.format("|cff%02x%02x%02x[%s]|r ", math.floor(r * 255), math.floor(g * 255),
                math.floor(b * 255), (d.maxi and d.maxi ~= d.mini) and (d.mini .. "-" .. d.maxi) or tostring(d.mini))
        end
        index = index + 1
        y = Poser(contenu, index, y, { retrait = 0, depliable = true, deplie = ouverte,
            texte = niveaux .. d.nom .. (ici and ("   |cff4fd16a" .. L.STORY_HERE .. "|r") or ""),
            police = "GameFontHighlightSmall", surligne = ici, couleur = fini and { 0.31, 0.82, 0.41 } or { 1, 1, 1 },
            barre = d.total > 0 and (d.faites / d.total) or 0,
            texteBarre = string.format(L.DUNGEON_BAR, d.faites, d.total),
            auClic = function()
                etat.ouvertes[cleOuverte] = not etat.ouvertes[cleOuverte] or nil
                fen.Rendre()
            end })
        if ouverte then
            index, y = RendreDonjonOuvert(contenu, p, d, index, y)
        end
    end
    return index, y
end

local MarquerMenu
local PoserOnglet, MarquerSelection

-- Memoire : on rouvre la page ou on s'etait arrete, meme apres /reload.
local pageRestauree = false
local function Memoire()
    if type(QuestCoreDB) ~= "table" then return nil end
    QuestCoreDB.memoire = type(QuestCoreDB.memoire) == "table" and QuestCoreDB.memoire or {}
    return QuestCoreDB.memoire
end

-- ---------------------------------------------------------------------------
-- Progression : le niveau suivant et un objectif de niveau. Seulement l'XP
-- des recompenses de quetes ; les monstres tues en route raccourcissent.
-- ---------------------------------------------------------------------------
local function BoutonGuiderNiveau(p, vise)
    local connecte = p.cle == NS.ClePersonnage()
    if not connecte then return nil end
    local actif = NS.guidage.EstActif and NS.guidage.EstActif("niveau", { niveau = vise })
    return { actif and L.GUIDE_STOP or L.GUIDE_START, function()
        if actif then pcall(NS.guidage.Basculer, "niveau", { niveau = vise })
        else
            local ok, lance = pcall(NS.guidage.Lancer, "niveau", { niveau = vise })
            if not ok then NS.base.NoterIncident("progression", lance) end
        end
        fen.Rendre()
    end }
end

local function LigneDeQuete(contenu, p, index, y, id, droite)
    local niveau = tonumber(NS.ref.Lire("QuestDB", id, "questLevel")) or 0
    local q = p.quetes and p.quetes[id]
    local rr, gg, bb = NS.ref.CouleurDeNiveau(niveau, p.niveau)
    index = index + 1
    y = Poser(contenu, index, y, { retrait = RETRAIT,
        icone = q and (q.complete == true and "Interface\\GossipFrame\\ActiveQuestIcon" or "Interface\\GossipFrame\\IncompleteQuestIcon")
            or "Interface\\GossipFrame\\AvailableQuestIcon",
        texte = string.format("[%d] %s", niveau, NS.ref.NomDeQuete(id, p)), couleur = { rr, gg, bb },
        droite = droite, couleurDroite = { 1, 0.82, 0 }, survol = SurvolEtape(p, id) })
    return index, y
end

local function Explication(contenu, index, y, texte)
    index = index + 1
    y = Poser(contenu, index, y, { retrait = RETRAIT, texte = texte, police = "GameFontDisableSmall",
        couleur = { 0.6, 0.6, 0.6 } }) + 4
    return index, y
end

-- ---------------------------------------------------------------------------
-- Nouvelle saga (Core/Saga.lua), en tete de la page Parcours : la saga en
-- cours (chapitre, avancement, temps, jalons, decouvertes), sinon son
-- accueil (commencer, ou decouvrir la suite) et la preparation d'un
-- prochain personnage.
-- ---------------------------------------------------------------------------

local VERT = { 0.31, 0.82, 0.41 }
local BLANC = { 1, 1, 1 }

-- Une liste deroulante de la suite, calee a droite de la ligne posee.
local function ListeSaga(contenu, cleListe, y, options, lire, poser)
    local S = _G.CoreSuite
    if not (S and S.ListeDeroulante) then return y end
    contenu.sagaListes = contenu.sagaListes or {}
    local li = contenu.sagaListes[cleListe]
    if not li then
        li = S.ListeDeroulante(contenu, options, lire, poser, function() pcall(fen.Rendre) end)
        contenu.sagaListes[cleListe] = li
    end
    li:ClearAllPoints()
    li:SetPoint("TOPRIGHT", contenu, "TOPRIGHT", -6, -(y - HAUTEUR_LIGNE - 2))
    li:Show()
    if li.Rendre then pcall(li.Rendre) end
    return y + 8
end

local function OptionsMetiers(liste)
    local o = {}
    for _, ligne in ipairs(liste) do table.insert(o, { ligne, NS.saga.NomDeMetier(ligne) }) end
    return o
end

-- Les choix de metiers d'un plan : deux principaux, les secondaires. Le plan
-- est lu par Plan() a chaque fois (les listes restent d'un rendu a l'autre).
local function RendreChoixMetiers(contenu, index, y, Plan, prefixe)
    local SG = NS.saga
    local t = Plan()
    for rang = 1, 2 do
        index = index + 1
        y = Poser(contenu, index, y, { retrait = RETRAIT, texte = rang == 1 and L.SAGA_PROF1 or L.SAGA_PROF2, couleur = BLANC })
        y = ListeSaga(contenu, prefixe .. "m" .. rang, y, function() return OptionsMetiers(SG.PRINCIPAUX) end,
            function() local tp = Plan() return tp and tp.metiers[rang] end,
            function(v)
                local t = Plan()
                if not t then return end
                local autre = rang == 1 and 2 or 1
                -- Deux fois le meme metier : les deux s'echangent.
                if t.metiers[autre] == v then t.metiers[autre] = t.metiers[rang] end
                t.metiers[rang] = v
            end)
    end
    index = index + 1
    y = Poser(contenu, index, y + 4, { retrait = RETRAIT, texte = L.SAGA_SECONDARY, couleur = BLANC })
    for _, ligne in ipairs(SG.SECONDAIRES) do
        local avec = false
        for _, l in ipairs(t.secondaires) do if l == ligne then avec = true end end
        index = index + 1
        y = Poser(contenu, index, y, { retrait = RETRAIT * 2, texte = SG.NomDeMetier(ligne), couleur = BLANC })
        CaseSurLigne(contenu.lignes[index], "", avec, function(oui)
            for i = #t.secondaires, 1, -1 do if t.secondaires[i] == ligne then table.remove(t.secondaires, i) end end
            if oui then table.insert(t.secondaires, ligne) end
            fen.Rendre()
        end)
    end
    return index, y
end

local function CopiePlan(plan)
    local t = { race = plan.race, classe = plan.classe, metiers = {}, secondaires = {} }
    for _, l in ipairs(plan.metiers or {}) do table.insert(t.metiers, l) end
    for _, l in ipairs(plan.secondaires or {}) do table.insert(t.secondaires, l) end
    return t
end

-- Preparer un prochain personnage : race, classe, metiers ; son plan
-- l'attend a sa premiere connexion.
local function RendrePreparation(contenu, p, index, y)
    local SG = NS.saga
    local ouvert = etat.ouvertes.sagaPrep == true
    local plan = SG.Preparee()
    index = index + 1
    y = Poser(contenu, index, y + 6, { retrait = RETRAIT, depliable = true, deplie = ouvert, texte = L.SAGA_PREPARE,
        couleur = { 1, 0.82, 0 }, police = "GameFontNormalSmall",
        auClic = function() etat.ouvertes.sagaPrep = not ouvert or nil fen.Rendre() end })
    if plan then
        index = index + 1
        y = Poser(contenu, index, y, { retrait = RETRAIT * 2, couleur = VERT,
            texte = string.format(L.SAGA_PREPARED, SG.NomDeRace(plan.race), SG.NomDeClasse(plan.classe),
                SG.NomDeMetier(plan.metiers[1]), SG.NomDeMetier(plan.metiers[2])),
            boutons = { { L.SAGA_CLEAR, function() SG.Preparer(nil) fen.Rendre() end } }, boutonsADroite = true })
    end
    if not ouvert then return index, y end
    index, y = Explication(contenu, index, y, L.SAGA_PREPARE_HELP)
    if type(etat.sagaPrep) ~= "table" then
        local base = plan or { race = p.race or 1, classe = p.classe }
        local t = CopiePlan(base)
        if not SG.CLASSES_DE_RACE[t.race] then t.race = SG.RACES[1] end
        local classes = SG.CLASSES_DE_RACE[t.race] or {}
        local valide = false
        for _, c in ipairs(classes) do if c == t.classe then valide = true end end
        if not valide then t.classe = classes[1] end
        if #t.metiers < 2 then
            local paire = SG.PaireConseillee(t.classe)
            t.metiers = { paire[1], paire[2] }
            t.secondaires = { 185, 129 }
        end
        etat.sagaPrep = t
    end
    index = index + 1
    y = Poser(contenu, index, y, { retrait = RETRAIT, texte = L.SAGA_RACE, couleur = BLANC })
    y = ListeSaga(contenu, "prepRace", y, function()
        local o = {}
        for _, r in ipairs(SG.RACES) do table.insert(o, { r, SG.NomDeRace(r) }) end
        return o
    end, function() return etat.sagaPrep and etat.sagaPrep.race end, function(v)
        local tp = etat.sagaPrep
        tp.race = v
        local classes = SG.CLASSES_DE_RACE[v] or {}
        local valide = false
        for _, c in ipairs(classes) do if c == tp.classe then valide = true end end
        if not valide then tp.classe = classes[1] end
    end)
    index = index + 1
    y = Poser(contenu, index, y, { retrait = RETRAIT, texte = L.SAGA_CLASS, couleur = BLANC })
    y = ListeSaga(contenu, "prepClasse", y, function()
        local o = {}
        for _, c in ipairs(SG.CLASSES_DE_RACE[etat.sagaPrep and etat.sagaPrep.race] or {}) do
            table.insert(o, { c, SG.NomDeClasse(c) })
        end
        return o
    end, function() return etat.sagaPrep and etat.sagaPrep.classe end, function(v)
        local tp = etat.sagaPrep
        tp.classe = v
        local paire = SG.PaireConseillee(v)
        tp.metiers = { paire[1], paire[2] }
    end)
    index, y = RendreChoixMetiers(contenu, index, y, function() return etat.sagaPrep end, "prep")
    index = index + 1
    y = Poser(contenu, index, y + 4, { retrait = RETRAIT, boutons = { { L.SAGA_SAVE, function()
        SG.Preparer(etat.sagaPrep)
        etat.sagaPrep = nil
        etat.ouvertes.sagaPrep = nil
        fen.Rendre()
    end } } })
    return index, y
end

-- L'initiation en cours d'un personnage : l'avancement, l'etape du moment
-- et son conseil, puis chaque chapitre avec toutes ses etapes. Ce qui est
-- fait passe en vert ; un chapitre fini se replie (un clic le rouvre).
local function RendreSagaEnCours(contenu, p, index, y, s)
    local SG = NS.saga
    local connecte = p.cle == NS.ClePersonnage()
    local boutons = {}
    if connecte and s.mode == "depart" and not s.arretee and not s.reussie then
        local actif = NS.guidage.EstActif("saga", {})
        table.insert(boutons, { actif and L.GUIDE_STOP or L.GUIDE_START, function()
            NS.guidage.Basculer("saga", {})
            fen.Rendre()
        end })
    end
    if not s.arretee and not s.reussie then
        table.insert(boutons, { L.SAGA_STOP, function() SG.DemanderArret(p.cle) end })
    end
    index = index + 1
    y = Titre(contenu, index, y, L.SAGA_TITLE, boutons)
    if s.arretee then return Explication(contenu, index, y, L.SAGA_STOPPED) end
    if s.mode ~= "depart" then return index, y end
    -- Initiation reussie : chaque outil de la suite et son aide.
    if s.reussie then
        index, y = Explication(contenu, index, y, L.SAGA_DONE_EXPLAIN)
        local SU = NS.suite or _G.CoreSuite
        for _, b in ipairs(SG.Bilan()) do
            local a = b.addon
            index = index + 1
            y = Poser(contenu, index, y, { retrait = RETRAIT, texte = (SU and SU.NomAffiche and SU.NomAffiche(a) or a),
                couleur = { 1, 0.82, 0 }, police = "GameFontNormal", boutonsADroite = true,
                boutons = { { L.SAGA_HELP_BUTTON, function() if SU and SU.OuvrirInfo then pcall(SU.OuvrirInfo, "aide", a) end end } } })
            index = index + 1
            y = Poser(contenu, index, y, { retrait = RETRAIT * 2, couleur = GRIS, texte = b.texte })
        end
        return index, y
    end
    local accueil = SG.Accueil(s.zone)
    if accueil then index, y = Explication(contenu, index, y, accueil) end
    local chapitres = SG.Chapitres(p, s)
    local f, t, pct = SG.Avancement(p, p.cle)
    index = index + 1
    y = Poser(contenu, index, y, { retrait = RETRAIT, texte = SG.NomDeZone(s.zone), couleur = { 1, 0.82, 0 },
        police = "GameFontNormalSmall", barre = t > 0 and (f / t) or 0,
        texteBarre = string.format(L.SAGA_BAR, f, t, pct) })
    index = index + 1
    y = Poser(contenu, index, y, { retrait = RETRAIT, couleur = GRIS,
        texte = string.format(L.SAGA_ESTIMATE, SG.TexteDuree(SG.MinutesRestantes(p, p.cle))) })

    -- Une etape, ligne de la page (quete : infobulle et clic comme ailleurs).
    local courante = SG.Courante(p, s, chapitres)
    local function Etape(e, retrait)
        local actuelle = courante and courante.cle == e.cle
        local couleur = e.fait and VERT or (actuelle and BLANC or (e.faisable and { 1, 0.82, 0 } or GRIS))
        local droite, cd
        if e.fait then droite, cd = L.PAGES_STATE_DONE, VERT
        elseif actuelle then droite, cd = L.SAGA_NOW, BLANC
        elseif e.genre == "jalon" and e.jalon.visite then droite, cd = L.SAGA_REDO, { 1, 0.82, 0 } end
        local opts = { retrait = retrait, texte = e.texte, couleur = couleur, droite = droite, couleurDroite = cd,
            etatQuete = e.fait and "fait" or nil }
        if e.genre == "quete" then
            local id = e.id
            opts.survol = function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                local qj = p.quetes and p.quetes[id]
                if qj then NS.ref.InfobulleDeQuete(GameTooltip, qj, id, p)
                else NS.ref.InfobulleDeLaBase(GameTooltip, id, p) end
                GameTooltip:Show()
            end
            opts.auClic = function() if NS.fenetre.OuvrirQuete then NS.fenetre.OuvrirQuete(p.cle, id) end end
        elseif e.genre == "decouverte" and connecte and not e.fait and e.faisable then
            local cleD = e.decouverte.cle
            opts.boutons = { { e.decouverte.action and L.SAGA_SHOW or L.SAGA_GOT_IT, function() SG.Decouvrir(p.cle, cleD) fen.Rendre() end } }
            opts.boutonsADroite = true
            opts.droite = nil
        elseif e.genre == "fin" and connecte then
            opts.boutons = { { L.SAGA_END_BUTTON, function() SG.Terminer(p.cle) end } }
            opts.boutonsADroite = true
            opts.droite = nil
        elseif e.genre == "jalon" and e.jalon.visite and not e.fait and connecte then
            local cleJ = e.jalon.cle
            opts.auClic = function() SG.Revoir(p.cle, cleJ) end
        end
        index = index + 1
        y = Poser(contenu, index, y, opts)
    end

    -- Maintenant : l'etape, ce qu'il faut faire, le conseil.
    if courante then
        index = index + 1
        y = Poser(contenu, index, y + 6, { retrait = 0, section = true, filet = true, texte = L.SAGA_NOW }) + 2
        Etape(courante, RETRAIT)
        local consigne = SG.Consigne(courante)
        if consigne then
            index = index + 1
            y = Poser(contenu, index, y, { retrait = RETRAIT * 2, couleur = { 0.85, 0.85, 0.85 }, texte = consigne })
        end
        local conseil = SG.ConseilDuMoment(p, s)
        if conseil then
            index = index + 1
            y = Poser(contenu, index, y, { retrait = RETRAIT * 2, couleur = { 1, 0.5, 0.25 }, texte = conseil })
        end
    end

    -- Ce qui vient de s'ouvrir dans la suite.
    local nouveautes = connecte and SG.Nouveautes(p, s) or {}
    if #nouveautes > 0 then
        index = index + 1
        y = Poser(contenu, index, y + 6, { retrait = 0, section = true, filet = true, texte = L.SAGA_NEW }) + 2
        index = index + 1
        y = Poser(contenu, index, y, { retrait = RETRAIT, couleur = GRIS, texte = L.SAGA_NEW_EXPLAIN })
        for _, e in ipairs(nouveautes) do Etape(e, RETRAIT) end
    end

    -- Toutes les etapes, par niveau estime : un paquet par niveau.
    etat.ouvertes = etat.ouvertes or {}
    for _, g in ipairs(SG.ParNiveau(p, s, chapitres)) do
        local fini = g.total > 0 and g.fait >= g.total
        local ici = false
        for _, e in ipairs(g.etapes) do if courante and e.cle == courante.cle then ici = true end end
        local cleO = "sagaNiv" .. g.niveau
        local ouvert
        if etat.ouvertes[cleO] ~= nil then ouvert = etat.ouvertes[cleO] == true else ouvert = ici end
        index = index + 1
        y = Poser(contenu, index, y + 8, { retrait = RETRAIT, depliable = true, deplie = ouvert,
            police = "GameFontNormal", etatQuete = fini and "fait" or nil,
            texte = string.format(L.SAGA_LEVEL, g.niveau),
            couleur = fini and VERT or (ici and { 1, 0.82, 0 } or BLANC),
            droite = string.format("%d / %d", g.fait, g.total), couleurDroite = fini and VERT or GRIS,
            auClic = function() etat.ouvertes[cleO] = not ouvert fen.Rendre() end })
        if ouvert then
            for _, e in ipairs(g.etapes) do Etape(e, RETRAIT * 2) end
        end
    end

    -- Le chrono : chaque chapitre, son temps reel face a l'estime.
    if s.chrono then
        local lignes, bilan = SG.ChronoBilan(p, s, chapitres)
        local ORANGE = { 1, 0.5, 0.25 }
        index = index + 1
        y = Poser(contenu, index, y + 10, { retrait = 0, section = true, filet = true, texte = L.SAGA_CHRONO_TITLE }) + 2
        index = index + 1
        y = Poser(contenu, index, y, { retrait = RETRAIT, couleur = GRIS, texte = L.SAGA_CHRONO_EXPLAIN })
        for _, l in ipairs(lignes) do
            local droite, cd
            if l.reel and l.compare then
                droite = string.format("%s / %s", SG.TexteChrono(l.reel), SG.TexteDuree(l.estime))
                cd = l.reel <= l.estime * 60 and VERT or ORANGE
            elseif l.reel and l.estime == 0 then
                droite, cd = SG.TexteChrono(l.reel), BLANC
            elseif l.reel then
                droite, cd = L.SAGA_CHRONO_NOCMP, GRIS
            elseif l.enCours then
                droite = l.estime > 0 and string.format("%s / %s", SG.TexteChrono(l.enCours), SG.TexteDuree(l.estime))
                    or SG.TexteChrono(l.enCours)
                cd = BLANC
            else
                droite, cd = l.estime > 0 and SG.TexteDuree(l.estime) or nil, GRIS
            end
            index = index + 1
            y = Poser(contenu, index, y, { retrait = RETRAIT, texte = l.titre or string.format(L.SAGA_CHAPTER_TITLE, l.rang, ""),
                couleur = l.reel and (l.compare and BLANC or GRIS) or (l.enCours and { 1, 0.82, 0 } or GRIS),
                droite = droite, couleurDroite = cd })
        end
        index = index + 1
        y = Poser(contenu, index, y + 4, { retrait = RETRAIT, texte = L.SAGA_CHRONO_TOTAL, couleur = BLANC,
            police = "GameFontNormal",
            droite = string.format("%s / %s", SG.TexteChrono(s.chronoFin or s.chrono), SG.TexteDuree(SG.ChronoEstime(p, s))),
            couleurDroite = BLANC })
        local ecart = math.floor(math.abs(bilan.ecart) / 60)
        if bilan.compare and ecart >= 1 then
            index = index + 1
            y = Poser(contenu, index, y, { retrait = RETRAIT, couleur = bilan.ecart >= 0 and VERT or ORANGE,
                texte = string.format(bilan.ecart >= 0 and L.SAGA_CHRONO_AHEAD or L.SAGA_CHRONO_BEHIND, SG.TexteDuree(ecart)) })
        end
    end
    return index, y
end

-- L'accueil : commencer sa saga (zone de depart), ou decouvrir la suite.
local function RendreAccueilSaga(contenu, p, index, y)
    local SG = NS.saga
    local connecte = p.cle == NS.ClePersonnage()
    index = index + 1
    y = Titre(contenu, index, y, L.SAGA_TITLE)
    if connecte and SG.Possible(p) and (p.niveau or 1) <= 12 then
        local carte = SG.ZoneDeRace(p.race)
        local d = SG.Donnees(carte)
        index, y = Explication(contenu, index, y, L.SAGA_INTRO1)
        index, y = Explication(contenu, index, y, L.SAGA_INTRO2)
        index, y = Explication(contenu, index, y, L.SAGA_INTRO3)
        local n = 0
        local ordre = d.ordres[tostring(p.race) .. ":" .. tostring(p.classe)]
        if ordre then n = #ordre else for _, ids in pairs(d.ordres) do n = math.max(n, #ids) end end
        index = index + 1
        y = Poser(contenu, index, y, { retrait = RETRAIT, couleur = BLANC,
            texte = string.format(L.SAGA_FIGURES, SG.NomDeZone(carte), n, math.floor(d.niveau + 0.5),
                SG.TexteDuree(math.floor((d.minutes + (d.donjon and (SG.MINUTES_DONJON or 60) or 0)) * 1.3 + 0.5))) })
        index = index + 1
        y = Poser(contenu, index, y, { retrait = RETRAIT, couleur = GRIS, texte = L.SAGA_PROFS_HINT })
        local plan = SG.PlanPour(p)
        if plan then
            index = index + 1
            y = Poser(contenu, index, y, { retrait = RETRAIT, couleur = VERT, texte = L.SAGA_PLAN_READY })
        end
        if type(etat.sagaMoi) ~= "table" or etat.sagaMoi.cle ~= p.cle then
            etat.sagaMoi = CopiePlan(plan or SG.PlanParDefaut(p))
            etat.sagaMoi.cle = p.cle
        end
        index, y = RendreChoixMetiers(contenu, index, y, function() return etat.sagaMoi end, "moi")
        index = index + 1
        y = Poser(contenu, index, y + 4, { retrait = RETRAIT, boutons = { { L.SAGA_START, function()
            local t = etat.sagaMoi
            etat.sagaMoi = nil
            SG.Commencer(p.cle, p, t, "depart")
        end } } })
    elseif connecte then
        index, y = Explication(contenu, index, y, L.SAGA_DISCOVER_INTRO)
        index = index + 1
        y = Poser(contenu, index, y, { retrait = RETRAIT, boutons = { { L.SAGA_DISCOVER_START, function()
            SG.Commencer(p.cle, p, nil, "decouverte")
        end } } })
    end
    return index, y
end

local function RendreSaga(contenu, p, index, y)
    if not (NS.saga and NS.SAGAS) then return index, y end
    local s = NS.saga.De(p.cle)
    if s then
        index, y = RendreSagaEnCours(contenu, p, index, y, s)
    else
        index, y = RendreAccueilSaga(contenu, p, index, y)
    end
    return index, y + 6
end

local function RendreNiveauSuivant(contenu, p, index, y)
    local vise = (p.niveau or 0) + 1
    index = index + 1
    y = Titre(contenu, index, y, string.format(L.LEVEL_NEXT_TITLE, vise), { BoutonGuiderNiveau(p, vise) })
    if p.cle ~= NS.ClePersonnage() then
        return Explication(contenu, index, y, L.LEVEL_CONNECT)
    end
    local besoin = NS.disponibles.XPJusquA(p, vise)
    index = index + 1
    y = Poser(contenu, index, y, { retrait = RETRAIT, couleur = { 1, 1, 1 },
        texte = string.format(L.LEVEL_NEXT_LINE, p.niveau or 0, NS.ref.NombreLisible(besoin), vise) })
    index, y = Explication(contenu, index, y, L.LEVEL_ONLY_QUESTS)
    local ok, ids = pcall(NS.disponibles.EtapesPourNiveau, p)
    if not ok or type(ids) ~= "table" or #ids == 0 then
        return Explication(contenu, index, y, L.LEVEL_NONE)
    end
    -- Deux blocs : ce qui est deja fini (a rendre), puis ce qu'il y a a
    -- prendre au plus pres. Chaque quete avec son XP.
    local rendre, prendre = {}, {}
    for _, id in ipairs(ids) do
        local q = p.quetes and p.quetes[id]
        table.insert((q and q.complete == true) and rendre or prendre, id)
    end
    local cumul = 0
    local function Bloc(titre, liste)
        if #liste == 0 then return end
        index = index + 1
        y = Poser(contenu, index, y + 6, { retrait = 0, section = true, filet = true, texte = string.format(titre, #liste) }) + 2
        for _, id in ipairs(liste) do
            local q = p.quetes and p.quetes[id]
            local xp = tonumber(q and q.recompenses and q.recompenses.xp) or tonumber((NS.ref.XPDeLaBase(id, p.niveau))) or 0
            cumul = cumul + xp
            index, y = LigneDeQuete(contenu, p, index, y, id, string.format(L.LEVEL_XP, NS.ref.NombreLisible(xp)))
        end
    end
    Bloc(L.LEVEL_BLOCK_TURNIN, rendre)
    Bloc(L.LEVEL_BLOCK_TAKE, prendre)
    -- La conclusion : le niveau est-il atteint avec ces quetes ?
    index = index + 1
    if cumul >= besoin then
        y = Poser(contenu, index, y + 8, { retrait = RETRAIT, couleur = { 0.31, 0.82, 0.41 },
            texte = string.format(L.LEVEL_REACHED, vise) })
    else
        y = Poser(contenu, index, y + 8, { retrait = RETRAIT, couleur = { 1, 1, 1 },
            texte = string.format(L.LEVEL_MISSING, NS.ref.NombreLisible(besoin - cumul)) })
    end
    return index, y
end

local function ObjectifDeNiveau(p)
    local g = NS.base.ReglagesGeneraux()
    g.objectifNiveau = type(g.objectifNiveau) == "table" and g.objectifNiveau or {}
    local n = tonumber(g.objectifNiveau[p.cle])
    if not n or n <= (p.niveau or 0) then n = math.min((p.niveau or 0) + 5, NS.disponibles.NIVEAU_MAX) end
    return n, g.objectifNiveau
end

local function RendreObjectifNiveau(contenu, p, index, y)
    local vise, memoire = ObjectifDeNiveau(p)
    index = index + 1
    y = Titre(contenu, index, y, L.LEVEL_GOAL_TITLE, { BoutonGuiderNiveau(p, vise) })
    index, y = Explication(contenu, index, y, L.LEVEL_GOAL_HELP)
    -- Le niveau vise : la liste deroulante de la suite, a droite.
    index = index + 1
    y = Poser(contenu, index, y, { retrait = RETRAIT, texte = L.LEVEL_GOAL_CHOOSE, couleur = { 1, 1, 1 } })
    local S = _G.CoreSuite
    if S and S.ListeDeroulante then
        if not contenu.listeNiveau then
            local cleP = p.cle
            contenu.listeNiveau = S.ListeDeroulante(contenu, function()
                local o = {}
                local pp = NS.base.PersoParCle(etat.cle)
                for n = ((pp and pp.niveau) or 1) + 1, NS.disponibles.NIVEAU_MAX do
                    table.insert(o, { n, string.format(L.LEVEL_GOAL_ITEM, n) })
                end
                return o
            end, function()
                local pp = NS.base.PersoParCle(etat.cle)
                return pp and (ObjectifDeNiveau(pp)) or nil
            end, function(v)
                local pp = NS.base.PersoParCle(etat.cle)
                if pp then local _, m = ObjectifDeNiveau(pp) m[pp.cle] = tonumber(v) end
            end, function() pcall(fen.Rendre) end)
        end
        local li = contenu.listeNiveau
        li:ClearAllPoints()
        li:SetPoint("TOPRIGHT", contenu, "TOPRIGHT", -6, -(y - HAUTEUR_LIGNE - 2))
        li:Show()
        if li.Rendre then pcall(li.Rendre) end
        y = y + 8
    end
    local besoin = NS.disponibles.XPJusquA(p, vise)
    local plan, manque = NS.disponibles.PlanVers(p, vise)
    index = index + 1
    y = Poser(contenu, index, y + 4, { retrait = RETRAIT, couleur = { 1, 1, 1 },
        texte = string.format(L.LEVEL_GOAL_LINE, NS.ref.NombreLisible(besoin), vise) })
    index, y = Explication(contenu, index, y, L.LEVEL_ONLY_QUESTS)
    if #plan == 0 then return Explication(contenu, index, y, L.LEVEL_NONE) end
    -- Niveau par niveau : les zones qui y menent, jamais de decimales.
    for _, e in ipairs(plan) do
        local premiere = e.zones[1]
        local nomZones = premiere.nom .. ((#e.zones > 2) and string.format(L.LEVEL_MORE_ZONES, #e.zones - 1) or (#e.zones == 2 and L.LEVEL_MORE_ZONE) or "")
        local niveaux = (e.jusqua > e.niveau) and string.format(L.LEVEL_STEP_RANGE, e.niveau, e.jusqua)
            or string.format(L.LEVEL_STEP, e.niveau)
        index = index + 1
        y = Poser(contenu, index, y, { retrait = RETRAIT, police = "GameFontNormalSmall", couleur = { 1, 0.82, 0 },
            icone = "Interface\\GossipFrame\\AvailableQuestIcon",
            texte = niveaux .. " : " .. nomZones,
            droite = string.format(L.LEVEL_STEP_QUESTS, e.quetes), couleurDroite = { 1, 1, 1 },
            auClic = function()
                -- La premiere zone dans Disponibles, ouverte.
                if NS.pages.CleDAire then etat.ouvertes["pz" .. NS.pages.CleDAire(premiere.zone)] = true end
                etat.page = "disponibles"
                fen.Rendre()
            end })
    end
    if manque > 0 then
        index, y = Explication(contenu, index, y, string.format(L.LEVEL_GOAL_SHORT, NS.ref.NombreLisible(manque)))
    end
    return index, y
end

-- ---------------------------------------------------------------------------
-- Quetes de classe, Quetes de metiers, Suites remarquables : les onglets de
-- l'itineraire du suivi, sous les memes noms, pour qui n'ouvre que la
-- fenetre. Memes donnees (Core/ClasseMetiers.lua, Core/Remarquables.lua),
-- memes chiffres, memes groupes et memes suites (Core/ClasseMetiers.lua :
-- Compter, Grouper, LignesDeSuite) ; memes actions (Guider, Suivre, Ne plus
-- suivre) ; une quete : la ligne de quete des autres pages (clic : sa fiche).
-- ---------------------------------------------------------------------------

-- Le nom d'une page de suites (celui de l'onglet rond du suivi).
local function NomDesSuites(quoi)
    if quoi == "classe" then return L.PERM_CLASS end
    if quoi == "metiers" then return L.PERM_PROFS end
    return L.NOTABLE_TITLE or L.JOURNAL_NOTABLE
end

-- D'ou viennent les suites d'une page, et ce qu'on peut y faire. Les suites
-- remarquables seulement si leur module est la (Core/Remarquables.lua) ;
-- leur guidage seulement s'il est declare.
local function SourceDesSuites(quoi)
    if quoi == "remarquables" then
        local R = NS.remarquables
        if not (R and R.Tout) then return nil end
        -- Comme l'onglet du suivi : le meme guidage, suivre et ne plus suivre.
        return { Tout = R.Tout, Suivi = function() return not R.Suivi or R.Suivi("remarquables") end,
            Suivre = R.Suivre and function(oui) R.Suivre("remarquables", oui) end or nil, guide = R.AGuider and { "classeMetiers", { quoi = "remarquables" } } or nil,
            suivre = L.NOTABLE_FOLLOW, aide = L.JOURNAL_NOTABLE_HELP }
    end
    local CM = NS.classeMetiers
    if not CM then return nil end
    return { Tout = CM.Tout, Suivi = function() return CM.Suivi(quoi) end,
        Suivre = function(oui) CM.Suivre(quoi, oui) end, guide = { "classeMetiers", { quoi = quoi } },
        suivre = quoi == "classe" and L.PERM_FOLLOW_CLASS or L.PERM_FOLLOW_PROFS,
        aide = quoi == "classe" and L.JOURNAL_CLASS_HELP or L.JOURNAL_PROFS_HELP }
end

-- Une etape de suite en ligne de quete (LigneQuetePage).
local function QueteDEtape(e, rang, suivante)
    local etat_ = e.etat
    if etat_ == "prendre" and e.code == "objet" then etat_ = "objet" end
    -- Quete de donjon, ou objectifs qui ne se font qu'en donjon : l'icone.
    local d = e.etat ~= "faite" and NS.donjons and NS.donjons.TexteDonjon and NS.donjons.TexteDonjon(e.id)
    return { id = e.id, etat = etat_, niveau = e.niveauQuete or 0, rang = rang, suivante = suivante,
        raison = (not suivante and e.etat == "bloquee") and e.texte or nil, donjon = d or nil }
end

local function RendreSuites(contenu, p, index, y, quoi)
    local CM = NS.classeMetiers
    local src = SourceDesSuites(quoi)
    local connecte = p.cle == NS.ClePersonnage()
    local suivi = src ~= nil and connecte and src.Suivi()
    -- Les actions, sur la ligne du titre : Suivre ; ou Guider (Arreter) et
    -- Ne plus suivre (apres confirmation), comme le suivi.
    local boutons = {}
    if src and connecte then
        if not suivi then
            if src.Suivre then
                table.insert(boutons, { src.suivre, function() src.Suivre(true) fen.Rendre() end })
            end
        else
            if src.guide then
                local nom, params = src.guide[1], src.guide[2]
                local okA, actif = pcall(NS.guidage.EstActif, nom, params)
                table.insert(boutons, { (okA and actif) and L.GUIDE_STOP or L.GUIDE_START, function()
                    pcall(NS.guidage.Basculer, nom, params)
                    fen.Rendre()
                end })
            end
            if src.Suivre then
                table.insert(boutons, { L.PERM_UNFOLLOW, function()
                    NS.suivi.Demander(L.PERM_UNFOLLOW_ASK, function() src.Suivre(false) fen.Rendre() end)
                end })
            end
        end
    end
    index = index + 1
    y = Titre(contenu, index, y, NomDesSuites(quoi), boutons)
    if not (src and CM) then return index, y end
    index, y = Explication(contenu, index, y, src.aide)
    -- Les metiers, les chaines de ClassCore : ceux du personnage en jeu.
    if not connecte then return Explication(contenu, index, y, L.JOURNAL_CONNECT) end
    if not suivi then return Explication(contenu, index, y, L.PERM_NOT_FOLLOWED) end
    local ok, tout = pcall(src.Tout, p)
    if not ok or type(tout) ~= "table" then
        if not ok then return PageEnEchec(contenu, index, y, "suites", tout) end
        return index, y
    end
    -- Le bilan du suivi : faisable maintenant (le chiffre de l'onglet rond),
    -- et l'avancement en %.
    local n, f, tot = CM.Compter(tout, quoi)
    index = index + 1
    y = Poser(contenu, index, y, { retrait = RETRAIT, texte = string.format(L.PERM_BILAN_NOW, n),
        couleur = n > 0 and { 1, 0.82, 0 } or GRIS,
        droite = tot > 0 and (CM.Pourcent(f, tot) .. " %") or nil,
        couleurDroite = (tot > 0 and f >= tot) and { 0.31, 0.82, 0.41 } or { 1, 1, 1 } }) + 4
    for _, sec in ipairs(tout.sections or {}) do
        if CM.DansOnglet(sec, quoi) then
            -- La partie (la classe, un metier) : repliable, son % a droite.
            local cleS = "suites" .. quoi .. ":" .. tostring(sec.cle)
            local ouvert = etat.ouvertes[cleS] ~= false
            local total = sec.total or 0
            index = index + 1
            -- La partie : un titre de section repliable (le gabarit des titres).
            y = Poser(contenu, index, y + ESPACE_SECTION, { retrait = 0, depliable = true, deplie = ouvert,
                section = true, filet = true, texte = sec.titre,
                droite = total > 0 and (CM.Pourcent(sec.faites or 0, total) .. " %") or nil,
                couleurDroite = (total > 0 and (sec.faites or 0) >= total) and { 0.31, 0.82, 0.41 } or { 1, 1, 1 },
                auClic = function()
                    if ouvert then etat.ouvertes[cleS] = false else etat.ouvertes[cleS] = nil end
                    fen.Rendre()
                end }) + 2
            if ouvert then
                if sec.vide then
                    index = index + 1
                    y = Poser(contenu, index, y, { retrait = RETRAIT, texte = sec.vide, couleur = GRIS })
                end
                local maintenant, plusTard, faites = CM.Grouper(sec)
                if #maintenant == 0 and #(sec.chaines or {}) > 0 then
                    index = index + 1
                    y = Poser(contenu, index, y, { retrait = RETRAIT, texte = L.PERM_NOTHING_NOW, couleur = GRIS })
                end
                -- Les groupes du suivi ; le nombre : les quetes deroulees dessous.
                local function Groupe(titre, liste, couleur)
                    if #liste == 0 then return end
                    local nG = 0
                    for _, c in ipairs(liste) do nG = nG + select(2, CM.LignesDeSuite(c)) end
                    index = index + 1
                    y = Poser(contenu, index, y + 4, { retrait = RETRAIT, police = "GameFontNormalSmall", couleur = couleur,
                        texte = titre .. " (" .. nG .. ")" }) + 2
                    for _, c in ipairs(liste) do
                        for _, l in ipairs((CM.LignesDeSuite(c))) do
                            index, y = LigneQuetePage(contenu, p, index, y, QueteDEtape(l.e, l.rang, l.suivante), RETRAIT * 2)
                        end
                        y = y + 4
                    end
                end
                Groupe(L.PERM_GROUP_NOW, maintenant, { 1, 0.82, 0 })
                Groupe(L.PERM_GROUP_LATER, plusTard, GRIS)
                Groupe(L.PERM_GROUP_DONE, faites, { 0.31, 0.82, 0.41 })
            end
        end
    end
    return index, y
end

function fen.Rendre()
    if not cadre or not cadre:IsShown() then return end
    local m = Memoire()
    if m and not pageRestauree then
        pageRestauree = true
        if m.page then etat.page = m.page end
    end
    -- "En cours" et "A rendre" : le filtre partage avec le suivi et la carte.
    if etat.page == "recolte" then etat.page = "parcours" end
    if etat.page == "remarquables" and not NS.remarquables then etat.page = "quetes" end
    if etat.page == "quetes" and NS.base.FiltreARendre() then etat.page = "rendre"
    elseif etat.page == "rendre" and not NS.base.FiltreARendre() then etat.page = "quetes" end
    local ok, souci = pcall(function()
        local persos = PersosVisibles()
        SuivreLaSuite()
        -- Arrive par LT / RT depuis un autre add-on : premier ou dernier onglet.
        local entree = NS.suite and NS.suite.PrendreEntree and NS.suite.PrendreEntree()
        if entree == "debut" then etat.page = "quetes" elseif entree == "fin" then etat.page = "carte" end
        local visible = false
        for _, p in ipairs(persos) do if p.cle == etat.cle then visible = true end end
        if not etat.cle or not NS.base.PersoParCle(etat.cle) or not visible then
            -- Par defaut, le personnage connecte (s'il est de la faction regardee).
            local moi = NS.ClePersonnage()
            local moiVisible = false
            for _, p in ipairs(persos) do if p.cle == moi then moiVisible = true end end
            etat.cle = moiVisible and moi or (persos[1] and persos[1].cle)
        end
        -- L'equipement a son add-on (StuffCore) : plus d'onglet ici. La carte
        -- des trajets reste, ouverte par les boutons Trajet et Carte du suivi
        -- (sans onglet a droite).
        if etat.page == "equipement" then etat.page = etat.pageMenu or "quetes" end
        RendreListe()
        MarquerMenu()
        -- Initiation : une page ouverte compte comme decouverte.
        if NS.saga and NS.saga.PageVue and etat.cle == NS.ClePersonnage() then pcall(NS.saga.PageVue, etat.page) end
        local surReglages = etat.page == "reglages"
        local surEquipement = etat.page == "equipement"
        local surCarte = etat.page == "carte"
        cadre.reglages:SetShown(surReglages)
        cadre.defilement:SetShown(not surReglages and not surEquipement and not surCarte)
        cadre.zoneFixe:SetShown(surEquipement or surCarte)
        cadre.bandeau.trait:SetShown(surEquipement)
        PoserOnglet()
        for page_, onglet in pairs({ equipement = cadre.ongletEquipement, carte = cadre.ongletCarte }) do
            local choisi = etat.page == page_
            if onglet.SetChecked then onglet:SetChecked(choisi) end
            MarquerSelection(onglet, choisi, onglet.Icon)
            onglet:Hide()
        end
        if surEquipement then
            NS.equipement.Rendre(cadre.zoneFixe, cadre.bandeau, etat.cle)
        else
            NS.equipement.Cacher(cadre.zoneFixe, cadre.bandeau)
        end
        if surCarte then
            NS.pageCarte.Rendre(cadre.zoneFixe, cadre.zone, cadre.menu, cadre.boutonsMenu[fen.PAGES[#fen.PAGES].cle])
        else
            NS.pageCarte.Cacher()
        end
        if not cadre.fondMenu:IsShown() then pcall(NS.charte.FondDuJournal, cadre.fondMenu) end
        local parchemin = NS.charte.Fond() == "parchemin"
        if cadre.parchemin then cadre.parchemin.Montrer(parchemin) end
        local contenu = cadre.contenu
        -- Tout ce qu'une page a pose dans le contenu (lignes, champ de
        -- saisie, liste deroulante, textes...) disparait avant la suivante,
        -- sans liste a tenir : chaque page remontre ce qu'elle utilise.
        -- Seul le champ de recherche reste pose pendant la saisie (le cacher
        -- lui ferait perdre la main) ; ailleurs que sur les quetes en cours,
        -- il disparait comme le reste.
        local garder = {}
        if contenu.rechercheObjet and (etat.page == "quetes" or etat.page == "rendre")
                and etat.cle and NS.base.PersoParCle(etat.cle) then
            garder[contenu.rechercheObjet.case] = true
            garder[contenu.rechercheObjet.champ] = true
        end
        for _, enfant in ipairs({ contenu:GetChildren() }) do
            if not garder[enfant] then enfant:Hide() end
        end
        for _, region in ipairs({ contenu:GetRegions() }) do region:Hide() end
        local p = etat.cle and NS.base.PersoParCle(etat.cle)
        local index, y = 0, 0
        if not p then
            index = index + 1
            y = Poser(contenu, index, y, { texte = L.NOT_READ, couleur = { 0.6, 0.6, 0.6 } })
        else
            -- Le titre : le nom de l'add-on seul. Les onglets disent la page.
            cadre.titre:SetText(L.TITLE)
            if etat.page == "disponibles" then
                index, y = RendreDisponibles(contenu, p, index, y)
            elseif etat.page == "histoire" then
                index, y = RendreHistoire(contenu, p, index, y)
            elseif etat.page == "donjons" then
                -- Les trajets de donjon d'abord (comme l'onglet Donjons du
                -- suivi), puis les donjons.
                index, y = RendreParcours(contenu, p, index, y, "kit")
                index, y = RendreDonjons(contenu, p, index, y)
            elseif etat.page == "initiation" then
                -- L'initiation pas a pas : tous ses chapitres, toutes ses etapes.
                local okS, iS, yS = pcall(RendreSaga, contenu, p, index, y)
                if okS then index, y = iS, yS else pcall(NS.base.NoterIncident, "saga", iS) end
            elseif etat.page == "parcours" then
                index, y = RendreParcours(contenu, p, index, y, "autres")
                -- Preparer un prochain personnage : a part de sa propre initiation.
                if NS.saga and NS.SAGAS then
                    local okP, iP, yP = pcall(RendrePreparation, contenu, p, index, y)
                    if okP then index, y = iP, yP else pcall(NS.base.NoterIncident, "saga", iP) end
                end
            elseif etat.page == "niveau" then
                index, y = RendreNiveauSuivant(contenu, p, index, y)
            elseif etat.page == "objectif" then
                index, y = RendreObjectifNiveau(contenu, p, index, y)
            elseif etat.page == "classe" or etat.page == "metiers" or etat.page == "remarquables" then
                index, y = RendreSuites(contenu, p, index, y, etat.page)
            elseif etat.page == "communes" then
                index, y = RendreCommunes(contenu, index, y)
            elseif p.nonReleve then
                if contenu.rechercheObjet then
                    contenu.rechercheObjet.case:Hide()
                    contenu.rechercheObjet.champ:Hide()
                end
                index = index + 1
                y = Poser(contenu, index, y, { texte = L.NOT_READ, couleur = { 0.6, 0.6, 0.6 } })
            else
                index, y = RendreQuetes(contenu, p, index, y)
            end
            -- Pendant une recherche d'objet, seulement ses resultats.
            if (etat.page == "quetes" or etat.page == "rendre") and not RechercheActive() then
                index, y = RendreEchanges(contenu, p, index, y)
            end
        end
        contenu:SetHeight(math.max(y + 8, 1))
        -- Textes a l'encre sur le parchemin, survol brun ; rien sur noir.
        NS.charte.Encrer(contenu, parchemin)
        NS.charte.Encrer(cadre.reglages, parchemin)
        NS.charte.Encrer(cadre.zoneFixe, parchemin, false)
        NS.charte.Encrer(cadre.bandeau, parchemin, false)
        for _, l in ipairs(contenu.lignes or {}) do
            local hl = l.GetHighlightTexture and l:GetHighlightTexture()
            if hl then
                if parchemin then hl:SetVertexColor(0.55, 0.35, 0.1) else hl:SetVertexColor(1, 1, 1) end
            end
        end
        -- Manette : element choisi retrouve, indications sous la fenetre.
        if NS.manette then
            NS.manette.ApresRendu(cadre)
            local dernier
            for _, b in ipairs(cadre.bande.boutons or {}) do if b:IsShown() then dernier = b end end
            local PAGES_ = fen.PAGES
            NS.manette.Indices(cadre, cadre.boutonsMenu[PAGES_[1].cle], cadre.boutonsMenu[PAGES_[#PAGES_].cle],
                nil, dernier, nil)
        end
    end)
    if m and etat.page then m.page = etat.page end
    if not ok then NS.base.NoterIncident("fenetre", souci) end
end

-- ---------------------------------------------------------------------------
-- Parametres du suivi : a la place de la liste, par le bouton du pied.
-- ---------------------------------------------------------------------------

local function PctTexte(v) return string.format("%d %%", math.floor(v * 100 + 0.5)) end

local function ConstruireReglages(parent)
    local panneau = CreateFrame("Frame", nil, parent)
    panneau.lignes = {}
    local y = 0
    -- Titre de section : les memes espacements que Titre() des autres pages
    -- (ESPACE_SECTION avant, ligne de titre, filet en bas, 6 apres).
    local function Titre(texte)
        if y > 0 then y = y + ESPACE_SECTION end
        local hauteur = HAUTEUR_LIGNE + 6
        local f = panneau:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        f:SetPoint("LEFT", panneau, "TOPLEFT", 0, -(y + hauteur / 2))
        f:SetWordWrap(false)
        f:SetText(texte)
        local filet = panneau:CreateTexture(nil, "ARTWORK")
        filet:SetHeight(1)
        filet:SetColorTexture(0.54, 0.39, 0.17, 0.6)
        filet:SetPoint("TOPLEFT", panneau, "TOPLEFT", 0, -(y + hauteur))
        filet:SetPoint("RIGHT", panneau, "RIGHT", -8, 0)
        -- La police des titres de la suite, comme les autres pages.
        table.insert(panneau.lignes, function() pcall(NS.charte.TitreDeSection, f, filet) end)
        y = y + hauteur + 6
    end
    -- Le libelle d'un reglage, a gauche, sur une seule ligne : il s'arrete
    -- avant la colonne des controles, cales a droite.
    local function Libelle(texte)
        local f = panneau:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        f:SetPoint("TOPLEFT", panneau, "TOPLEFT", RETRAIT, -(y + 5))
        f:SetPoint("TOPRIGHT", panneau, "TOPRIGHT", -230, -(y + 5))
        f:SetJustifyH("LEFT")
        f:SetWordWrap(false)
        f:SetText(texte)
        return f
    end
    -- Un reglage oui / non : une case a cocher du jeu, calee a droite, comme
    -- dans le panneau Options de la suite (le meme controle aux deux endroits).
    local function Case(texte, lire, poser, actif)
        local libelle = Libelle(texte)
        local case = CreateFrame("CheckButton", nil, panneau, "UICheckButtonTemplate")
        case:SetSize(24, 24)
        case:SetPoint("TOPRIGHT", panneau, "TOPRIGHT", -8, -y)
        case:SetScript("OnClick", function(self)
            pcall(poser, self:GetChecked() and true or false)
            pcall(NS.suivi.Appliquer)
            for _, f in ipairs(panneau.lignes) do pcall(f) end
            pcall(fen.Rendre)
        end)
        table.insert(panneau.lignes, function()
            local ok, v = pcall(lire)
            case:SetChecked(ok and v and true or false)
            if actif then
                local libre = actif()
                case:SetEnabled(libre)
                libelle:SetAlpha(libre and 1 or 0.5)
            end
        end)
        y = y + 30
        return case
    end
    local function Bouton(texte, largeur, ancre, dx)
        local b = CreateFrame("Button", nil, panneau, "UIPanelButtonTemplate")
        b:SetText(texte)
        -- Jamais de texte qui deborde : le bouton prend la largeur de son libelle.
        local mesure = b.GetTextWidth and b:GetTextWidth() or 0
        b:SetSize(math.max(largeur, (mesure or 0) + 28), 22)
        b:SetPoint("LEFT", ancre, "RIGHT", dx or 6, 0)
        return b
    end
    -- Les boutons d'une ligne de reglage, cales a droite comme les listes et
    -- les cases (le dernier contre le bord), leur libelle a gauche.
    local function ADroite(...)
        local suivant
        for rang = select("#", ...), 1, -1 do
            local b = select(rang, ...)
            b:ClearAllPoints()
            if suivant then b:SetPoint("RIGHT", suivant, "LEFT", -6, 0)
            else b:SetPoint("TOPRIGHT", panneau, "TOPRIGHT", -8, -y) end
            suivant = b
        end
    end
    -- Une valeur reglable par - et + : `lire` et `poser` la tiennent.
    local function Reglage(texte, lire, poser, pas, mini, maxi, format)
        local libelle = Libelle(texte)
        -- La valeur entre deux fleches, le controle commun de la suite.
        local S = _G.CoreSuite
        if S and S.Curseur then
            -- Fleche simple : un pas ; fleche double : cinq pas.
            local cu = S.Curseur(panneau, mini, maxi, pas, lire, function(v) poser(v) NS.suivi.Appliquer() end, format,
                nil, pas * 5)
            cu:SetPoint("TOPRIGHT", panneau, "TOPRIGHT", -8, -y)
            cu.surParchemin = function() return NS.charte.Fond and NS.charte.Fond() == "parchemin" end
            table.insert(panneau.lignes, cu.Rendre)
            y = y + 30
            return
        end
        local moins = Bouton("-", 26, libelle, 8)
        local valeur = panneau:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        valeur:SetWidth(64)
        valeur:SetPoint("LEFT", moins, "RIGHT", 4, 0)
        local plus = Bouton("+", 26, valeur, 4)
        local function Montrer() valeur:SetText(format(lire())) end
        local function Changer(sens)
            local v = lire() + sens * pas
            v = math.max(mini, math.min(maxi, math.floor(v / pas + 0.5) * pas))
            poser(v)
            Montrer()
            NS.suivi.Appliquer()
        end
        moins:SetScript("OnClick", function() Changer(-1) end)
        plus:SetScript("OnClick", function() Changer(1) end)
        table.insert(panneau.lignes, Montrer)
        y = y + 30
    end
    -- Un choix parmi plusieurs : le bouton en place est grise.
    local function Choix(texte, cle, options, table_, apres, actif)
        table_ = table_ or function() return NS.suivi.Reglages() end
        local libelle = Libelle(texte)
        -- La liste deroulante commune de la suite.
        local S = _G.CoreSuite
        if S and S.ListeDeroulante then
            local li = S.ListeDeroulante(panneau, options, function() return table_()[cle] end,
                function(v)
                    if apres then apres(v) else table_()[cle] = v end
                    NS.suivi.Appliquer()
                end, function() pcall(fen.Rendre) end)
            li:SetPoint("TOPRIGHT", panneau, "TOPRIGHT", -8, -y)
            table.insert(panneau.lignes, li.Rendre)
            if actif then
                table.insert(panneau.lignes, function()
                    local libre = actif()
                    S.ActiverListe(li, libre)
                    libelle:SetAlpha(libre and 1 or 0.5)
                end)
            end
            y = y + 30
            return
        end
        local boutons, ancre = {}, libelle
        for rang, o in ipairs(options) do
            local b = Bouton(o[2], 70, ancre, rang == 1 and 8 or 6)
            b.valeur = o[1]
            b:SetScript("OnClick", function()
                if apres then apres(o[1]) else table_()[cle] = o[1] end
                for _, x in ipairs(boutons) do x:SetEnabled(x.valeur ~= o[1]) end
                NS.suivi.Appliquer()
                fen.Rendre()
            end)
            table.insert(boutons, b)
            ancre = b
        end
        table.insert(panneau.lignes, function()
            local actuel = table_()[cle]
            for _, x in ipairs(boutons) do x:SetEnabled(x.valeur ~= actuel) end
        end)
        y = y + 30
    end
    local function S() return NS.suivi.Reglages() end

    Titre(L.SET_WINDOW)
    -- Parametrage par defaut de la suite : une case ; cochee, les fonds sont grises.
    local function Libre() local S = _G.CoreSuite return not (S and S.ParDefaut and S.ParDefaut()) end
    do
        local libelle = Libelle(L.SET_DEFAULT_SETUP)
        local case = CreateFrame("CheckButton", nil, panneau, "UICheckButtonTemplate")
        case:SetSize(24, 24)
        case:SetPoint("TOPRIGHT", panneau, "TOPRIGHT", -8, -y)
        case:SetScript("OnClick", function(self)
            local S = _G.CoreSuite
            if S and S.PoserParDefaut then S.PoserParDefaut(self:GetChecked() and true or false) end
            for _, f in ipairs(panneau.lignes) do pcall(f) end
            pcall(fen.Rendre)
        end)
        table.insert(panneau.lignes, function() case:SetChecked(not Libre()) end)
        y = y + 30
    end
    Choix(L.SET_BACKGROUND, "fond", function() return NS.charte.OptionsDeFond() end,
        function() return { fond = NS.charte.FondComplet() } end, function(v) NS.charte.PoserFondComplet(v) end, Libre)
    Titre(L.SET_MAP)
    -- (Le fondu de la carte en courant est celui de toute la suite : plus de
    -- reglage ici, il ne faisait plus rien.)
    local function OptionCarte(texte, cle)
        Case(texte, function() return NS.pageCarte.Reglages()[cle] end, function(v)
            NS.pageCarte.Reglages()[cle] = v
            NS.carte.Invalider()
            pcall(NS.pageCarte.Rendre)
        end)
    end
    OptionCarte(L.MAPPAGE_OPT_REVEAL, "reveler")
    OptionCarte(L.MAPPAGE_OPT_OTHERS, "autres")
    OptionCarte(L.MAPPAGE_OPT_AVAILABLE, "disponibles")
    OptionCarte(L.MAPPAGE_OPT_ETA, "temps")
    Titre(L.SET_STORY)
    Case(L.SET_STORY_RETIRED, function() return NS.histoire.AvecRetirees() end,
        function(v) NS.histoire.PoserAvecRetirees(v) end)
    Titre(L.SET_TRACKER)
    -- Fond des suivis (quetes et recolte), commun a la suite.
    Choix(L.SET_TRACK_BG, "fondSuivis", { { "gris", L.SET_BG_GREY }, { "parchemin", L.SET_BG_PARCHMENT_T } },
        function() return { fondSuivis = NS.charte.FondDesSuivis() } end,
        function(v) NS.charte.PoserFondDesSuivis(v) end, Libre)
    Reglage(L.SET_FONT, function() return S().taille end, function(v) S().taille = v end, 1, 9, 20,
        function(v) return tostring(v) end)
    Choix(L.SET_REST_MODE, "modeRepos", { { "visible", L.SET_REST_VISIBLE }, { "survol", L.SET_REST_HOVER } })
    Reglage(L.SET_ALPHA_REST, function() return S().alphaRepos end, function(v) S().alphaRepos = v end,
        0.05, 0, 1, PctTexte)
    Reglage(L.SET_ALPHA_MOVE, function() return S().alphaMouvement end, function(v) S().alphaMouvement = v end,
        0.05, 0, 1, PctTexte)
    Reglage(L.SET_ALPHA_HOVER, function() return S().alphaSurvol end, function(v) S().alphaSurvol = v end,
        0.05, 0.1, 1, PctTexte)
    Case(L.SET_PARTY, function() return NS.groupe.Actif() end, function(v) NS.groupe.PoserActif(v) end)
    -- Couleur du cadeau des dons partiels (le vert reste celui du don complet).
    Choix(L.SET_GIFT, "couleurDon", { { "violet", L.SET_GIFT_PURPLE }, { "bleu", L.SET_GIFT_BLUE },
        { "orange", L.SET_GIFT_ORANGE }, { "rouge", L.SET_GIFT_RED }, { "jaune", L.SET_GIFT_YELLOW } },
        function() return { couleurDon = NS.suivi.Reglages().couleurDon or "violet" } end,
        function(v) NS.suivi.Reglages().couleurDon = v pcall(NS.suivi.Rendre) end)
    Choix(L.SET_DONE_PLACE, "termineesDansQuetes", { { false, L.SET_DONE_TURNIN_ONLY }, { true, L.SET_DONE_BOTH } })
    Choix(L.SET_GROUP, "regroupement", { { "zone", L.SET_GROUP_ZONE }, { "etat", L.SET_GROUP_STATE } })
    Choix(L.SET_COMBAT, "modeCombat", { { "normal", L.SET_COMBAT_NORMAL }, { "estompe", L.SET_COMBAT_FADE },
        { "cache", L.SET_COMBAT_HIDE } })
    Choix(L.SET_NATIVE, "masquerNatif", { { false, L.SET_NATIVE_SHOW }, { true, L.SET_NATIVE_HIDE } }, nil,
        function(v) NS.suivi.MasquerNatif(v) end)
    -- Avec CraftCore : souder le suivi des quetes sous celui de la recolte.
    if NS.suivi.CraftCorePresent() then
        Case(L.SET_WELD, function() return S().souder end, function(v) NS.suivi.Souder(v) end)
        Case(L.SET_SAME_ALPHA, function() return S().memeOpacite end, function(v) S().memeOpacite = v end)
    end
    -- Ancrer : la fenetre ne bouge plus (sauf en mode Edition du jeu).
    Case(L.SET_LOCK, function() return NS.suite and NS.suite.Ancree and NS.suite.Ancree("QuestCoreSuivi") or false end,
        function(v) if NS.suite and NS.suite.PoserAncre then NS.suite.PoserAncre("QuestCoreSuivi", v) end end)
    local centrer = Bouton(L.SET_CENTER_BUTTON, 90, Libelle(L.SET_CENTER), 8)
    ADroite(centrer)
    centrer:SetScript("OnClick", function() NS.suivi.Centrer() end)
    y = y + 30
    -- Mode developpeur : groupe simule, pour travailler l'affichage en groupe.
    -- Prive : seulement sur le poste de l'auteur (/sagacore prive).
    if NS.suite and NS.suite.Prive and NS.suite.Prive() then
    Titre(L.SET_DEV)
    Choix(L.SET_DEV_GROUP, "simuGroupe", { { 0, L.SET_DEV_OFF }, { 1, "1" }, { 2, "2" }, { 3, "3" }, { 4, "4" } },
        function() return { simuGroupe = NS.groupe.Simulation() } end,
        function(v) NS.groupe.PoserSimulation(v) end)
    local avancee = Bouton(L.SET_DEV_STEP_BUTTON, 120, Libelle(L.SET_DEV_STEP), 8)
    ADroite(avancee)
    avancee:SetScript("OnClick", function()
        if not NS.groupe.SimulerAvancee() then NS.Dire(L.SET_DEV_STEP_NONE) end
    end)
    y = y + 30
    end
    -- Bandeau des quetes : ce qui vient d'avancer, quelques secondes a l'ecran.
    Titre(L.SET_BANNER)
    Case(L.SET_BANNER_SHOW, function() return NS.bandeau.Reglages().actif end, function(v) NS.bandeau.Reglages().actif = v end)
    local function B() return NS.bandeau.Reglages() end
    local function Secondes(v)
        local t = string.format("%.2f", v):gsub("0+$", ""):gsub("%.$", "")
        if NS.langue and NS.langue ~= "enUS" and NS.langue ~= "zhCN" then t = t:gsub("%.", ",") end
        return string.format(L.SET_BANNER_SECONDS, t)
    end
    Reglage(L.SET_BANNER_DURATION, function() return B().duree end, function(v) B().duree = v end,
        0.5, 1, 15, Secondes)
    Choix(L.SET_BANNER_HIDE, "disparition", { { "fondu", L.SET_BANNER_FADE }, { "net", L.SET_BANNER_CUT } },
        function() return B() end, function(v) B().disparition = v end)
    Reglage(L.SET_BANNER_FADE_TIME, function() return B().fondu end, function(v) B().fondu = v end,
        0.25, 0.25, 3, Secondes)
    local apercu = Bouton(L.SET_BANNER_PREVIEW, 90, Libelle(L.SET_BANNER_TRY), 8)
    ADroite(apercu)
    apercu:SetScript("OnClick", function() NS.bandeau.Apercu() end)
    y = y + 30
    -- Deplacer le bandeau : une case (cochee pendant qu'on le place), plus
    -- un bouton du libelle a changer au clic. Recentrer sur sa propre ligne.
    Case(L.SET_BANNER_MOVE, function() return NS.bandeau.EnPlacement() end, function(v)
        if (v and true or false) ~= (NS.bandeau.EnPlacement() and true or false) then NS.bandeau.Placer() end
    end)
    local recentrer = Bouton(L.SET_BANNER_CENTER, 90, Libelle(L.SET_BANNER_PLACE), 8)
    ADroite(recentrer)
    recentrer:SetScript("OnClick", function() NS.bandeau.Recentrer() end)
    y = y + 30
    y = y + 6
    -- L'aide du bas : une seule ligne.
    local aide = panneau:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    aide:SetPoint("TOPLEFT", panneau, "TOPLEFT", RETRAIT, -y)
    aide:SetPoint("TOPRIGHT", panneau, "TOPRIGHT", -8, -y)
    aide:SetJustifyH("LEFT")
    aide:SetWordWrap(false)
    aide:SetText(Court("SET_HELP"))

    panneau:SetHeight(y + (aide:GetStringHeight() or 14) + 12)
    panneau:SetScript("OnShow", function() for _, f in ipairs(panneau.lignes) do f() end end)
    return panneau
end

-- ---------------------------------------------------------------------------
-- Onglet lateral d'equipement (repris de CraftCore)
-- ---------------------------------------------------------------------------

local function CouleurSelection()
    local c = _G.NORMAL_FONT_COLOR
    if type(c) == "table" and c.r then return c.r, c.g, c.b end
    return 1, 0.82, 0
end

-- Halo de case cochee du jeu, le meme repere que CraftCore.
MarquerSelection = function(element, choisi, ancre)
    if not element then return end
    -- Onglet : en retrait (plus sombre) quand il n'est pas ouvert ; pas de
    -- transparence.
    if element.estOnglet then
        element.choisi = choisi and true or false
        element:SetAlpha(choisi and 1 or ((NS.suite or _G.CoreSuite or {}).ALPHA_ONGLET or 0.7))
        if element.Icon then
            local v = choisi and 1 or 0.55
            element.Icon:SetVertexColor(v, v, v)
        end
        return
    end
    if not element.haloSelection and element.CreateTexture then
        local halo = element:CreateTexture(nil, "OVERLAY")
        halo:SetTexture("Interface\\Buttons\\CheckButtonHilight")
        halo:SetBlendMode("ADD")
        halo:SetPoint("TOPLEFT", ancre or element, "TOPLEFT", -2, 2)
        halo:SetPoint("BOTTOMRIGHT", ancre or element, "BOTTOMRIGHT", 2, -2)
        element.haloSelection = halo
    end
    if element.haloSelection then
        element.haloSelection:SetVertexColor(CouleurSelection())
        element.haloSelection:SetShown(choisi and true or false)
    end
    element:SetAlpha(choisi and 1 or 0.5)
end

-- Onglet du grimoire du jeu, meme taille et meme dessin que les onglets de
-- la suite (a gauche) et ceux de CraftCore. Celui qui n'est pas ouvert
-- reste en retrait (plus sombre), et s'eclaire au survol.
local TAILLE_ONGLET = 34
local function CreerOngletLateral(fenetreMere, icone, auClic)
    local onglet = CreateFrame("CheckButton", nil, fenetreMere)
    onglet:SetSize(TAILLE_ONGLET, TAILLE_ONGLET)
    local fond = onglet:CreateTexture(nil, "BACKGROUND")
    fond:SetTexture("Interface\\SpellBook\\SpellBook-SkillLineTab")
    do local S = NS.suite or _G.CoreSuite if S and S.TeinteOnglet then S.TeinteOnglet(fond) end end
    fond:SetSize(TAILLE_ONGLET * 2, TAILLE_ONGLET * 2)
    fond:SetPoint("TOPLEFT", -3, 12)
    local face = onglet:CreateTexture(nil, "ARTWORK")
    face:SetAllPoints()
    face:SetTexture(icone)
    onglet.Icon = face
    onglet.estOnglet = true
    onglet:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    onglet:SetCheckedTexture("Interface\\Buttons\\CheckButtonHilight")
    local halo = onglet:GetCheckedTexture()
    if halo then halo:SetBlendMode("ADD") end
    onglet:SetScript("OnClick", function(self)
        if PlaySound and SOUNDKIT then PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB) end
        self:SetChecked(self.choisi and true or false)
        auClic()
    end)
    onglet:SetScript("OnEnter", function(self)
        self.Icon:SetVertexColor(1, 1, 1)
        self:SetAlpha(1)
        if not self.tooltipText then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.tooltipText)
        GameTooltip:Show()
    end)
    onglet:SetScript("OnLeave", function(self)
        if not self.choisi then self.Icon:SetVertexColor(0.55, 0.55, 0.55) self:SetAlpha(((NS.suite or _G.CoreSuite or {}).ALPHA_ONGLET or 0.7)) end
        GameTooltip:Hide()
    end)
    return onglet
end

-- Hauteur de l'onglet Equipement : exactement celle de CraftCore, comptee
-- depuis le trait sous l'en-tete. On la lit sur sa fenetre quand elle est la ;
-- sinon on la recalcule comme CraftCore la pose : onglets de metier depuis le
-- trait, puis un ecart plus grand, la progression, et l'equipement dessous.
local function DecalageDeCraftCore()
    local cc = _G.CraftCoreWindow
    local sien = cc and cc.ongletEquipement
    local ref = cc and (cc.fond or cc.zone)
    if sien and sien.IsShown and sien:IsShown() and sien.GetTop and ref and ref.GetTop then
        local a, b = sien:GetTop(), ref:GetTop()
        if a and b then return a - b end
    end
    local haut = (NS.suite and NS.suite.HAUT_ONGLET) or -7
    local ecart = (NS.suite and NS.suite.ECART_ENTRE_ONGLETS) or 14
    local metiers = cc and cc.ordreOnglets and #cc.ordreOnglets or 0
    if metiers < 1 then metiers = 2 end
    return haut - metiers * TAILLE_ONGLET - (metiers - 1) * ecart - 30 - TAILLE_ONGLET - ecart
end

PoserOnglet = function()
    local onglet = cadre and cadre.ongletEquipement
    if not onglet then return end
    -- A la hauteur de l'onglet Equipement de CraftCore.
    local y = DecalageDeCraftCore()
    if onglet.dernierY == y then return end
    onglet.dernierY = y
    onglet:ClearAllPoints()
    if NS.suite and NS.suite.AncreHaut then
        local ancre, point = NS.suite.AncreHaut(cadre, "droite")
        onglet:SetPoint("TOPLEFT", ancre, point, 0, y)
    else
        onglet:SetPoint("TOPLEFT", cadre, "TOPRIGHT", 0, y - 60)
    end
end

-- Le menu en sections, dans la structure du suivi : le journal (en cours,
-- a rendre, itineraires), trouver des quetes, les suites de quetes (classe,
-- metiers, remarquables) et la progression.
local PAGES = {
    -- Initiation (Core/Saga.lua) : au-dessus du journal, seulement pour un
    -- personnage en initiation, ou sous le niveau 13 dans sa zone de depart.
    { cle = "initiation", section = "MENU_INITIATION", libelle = "NAV_INITIATION", icone = "Interface\\Icons\\INV_Scroll_03",
        visible = function(p) return NS.saga ~= nil and p ~= nil and NS.saga.Visible(p.cle, p) end },
    { cle = "quetes", section = "MENU_JOURNAL", libelle = "NAV_ACTIVE", icone = "Interface\\Icons\\INV_Misc_Book_08" },
    { cle = "rendre", libelle = "NAV_TURNIN", icone = "Interface\\GossipFrame\\ActiveQuestIcon" },
    { cle = "communes", libelle = "NAV_COMMON", icone = "Interface\\Icons\\INV_Misc_Book_09" },
    { cle = "parcours", libelle = "NAV_ROUTES", icone = "Interface\\Icons\\INV_Misc_Map_01" },
    { cle = "disponibles", section = "MENU_FIND", libelle = "NAV_AVAILABLE", icone = "Interface\\GossipFrame\\AvailableQuestIcon" },
    { cle = "histoire", libelle = "NAV_STORY", icone = "Interface\\Icons\\INV_Misc_Book_11" },
    { cle = "donjons", libelle = "NAV_DUNGEONS", icone = "Interface\\Icons\\INV_Misc_Key_14" },
    -- L'onglet lateral Suites de quetes du suivi : sa section, ses trois
    -- onglets, memes noms et memes icones.
    { cle = "classe", section = "TRACK_SIDE_CHAINS", libelle = "PERM_CLASS", icone = "Interface\\Icons\\INV_Misc_Book_09" },
    { cle = "metiers", libelle = "PERM_PROFS", icone = "Interface\\Icons\\Trade_BlackSmithing" },
    { cle = "remarquables", nom = function() return NomDesSuites("remarquables") end,
        icone = "Interface\\Icons\\INV_Misc_Bag_10", si = function() return NS.remarquables ~= nil end },
    { cle = "niveau", section = "MENU_PROGRESS", libelle = "NAV_NEXT_LEVEL", icone = "Interface\\Icons\\Spell_Holy_SurgeOfLight" },
    { cle = "objectif", libelle = "NAV_LEVEL_GOAL", icone = "Interface\\Icons\\Ability_Hunter_Pathfinding" },
    { cle = "reglages", section = "MENU_OTHER", libelle = "SETTINGS", icone = "Interface\\Icons\\Trade_Engineering" },
}

-- Une ligne de menu, le modele de liste du jeu (comme CraftCore).
-- Une ligne de menu : le modele commun de la suite (meme aspect, meme
-- survol, meme selection partout).
local function CreerLigneDeMenu(parent, icone)
    return (NS.suite or _G.CoreSuite).LigneDeMenu(parent, icone)
end

fen.PAGES = PAGES

function fen.Page() return etat.page or "quetes" end

-- LB / RB : rubrique voisine du menu de gauche.
-- S'arrete aux bouts ; depuis un onglet de droite (Equipement, Carte), on
-- revient a la rubrique du menu qu'on avait quittee.
function fen.PageVoisine(pas)
    local index
    for rang, page in ipairs(PAGES) do if page.cle == fen.Page() then index = rang break end end
    if not index then
        etat.page = etat.pageMenu or PAGES[1].cle
        fen.Rendre()
        return
    end
    local suivant = math.max(1, math.min(#PAGES, index + pas))
    if suivant == index then return end
    etat.page = PAGES[suivant].cle
    etat.pageMenu = etat.page
    if etat.page == "quetes" or etat.page == "rendre" then NS.base.PoserFiltreARendre(etat.page == "rendre") end
    fen.Rendre()
end

-- LT / RT : les onglets de droite de l'add-on. QuestCore n'en a plus
-- (l'equipement est dans StuffCore, la carte s'ouvre par ses boutons) :
-- une seule entree, LT / RT ne changent rien ici.
local ONGLETS = { "quetes" }
function fen.OngletVoisin(pas)
    local index = 1
    for rang, cle in ipairs(ONGLETS) do if cle == etat.page then index = rang break end end
    local suivant = math.max(1, math.min(#ONGLETS, index + pas))
    if suivant == index then return end
    if index == 1 then etat.pageMenu = fen.Page() end
    if suivant == 1 then etat.page = etat.pageMenu or "quetes"
    else etat.page = ONGLETS[suivant] end
    fen.Rendre()
end

-- Le personnage affiche est-il le dernier de la bande ? (la croix droite
-- passe alors aux add-ons de la suite, en haut a droite)
function fen.DernierPersonnage()
    local persos = PersosVisibles()
    return #persos == 0 or (persos[#persos].cle == etat.cle)
end

-- Croix gauche / droite : personnage voisin dans la bande du haut.
function fen.PersonnageVoisin(pas)
    local persos = cadre and cadre.bande and cadre.bande.ordre or {}
    if #persos == 0 then return end
    local index = 1
    for rang, cle in ipairs(persos) do if cle == etat.cle then index = rang break end end
    ChoisirPerso(persos[((index - 1 + pas) % #persos) + 1])
    if PlaySound and SOUNDKIT and SOUNDKIT.IG_CHARACTER_INFO_TAB then PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB) end
    fen.Rendre()
end

-- Le menu se repose a chaque rendu : une page cachee (Initiation hors
-- initiation) laisse sa place, une page verrouillee (initiation) reste
-- grisee et tres pale tant qu'elle n'est pas debloquee.
local function PlacerMenu()
    if not (cadre and cadre.menu and cadre.boutonsMenu) then return end
    local p = etat.cle and NS.base.PersoParCle(etat.cle)
    local init = _G.CoreSuiteInitiation
    local yMenu = 0
    -- Le titre de categorie attend la premiere page visible de sa categorie.
    local titreEnAttente
    for _, page in ipairs(PAGES) do
        local b = cadre.boutonsMenu[page.cle]
        local titre = cadre.titresMenu and cadre.titresMenu[page.cle]
        if titre then
            titre:Hide()
            titreEnAttente = titre
        end
        local visible = true
        if page.visible then
            local ok, oui = pcall(page.visible, p)
            visible = ok and oui == true
        end
        -- Initiation : une page pas encore utile n'apparait pas du tout.
        local verrou, raison = false, nil
        if visible and init and init.Verrouille then
            local ok, v, r = pcall(init.Verrouille, "QuestCore", page.cle)
            if ok then verrou, raison = v == true, r end
        end
        if b then
            b.verrou, b.raison = verrou or nil, raison
            b:SetAlpha(1)
            if b.icone and b.icone.SetDesaturated then b.icone:SetDesaturated(false) end
            b:SetShown(visible and not verrou)
        end
        if visible and not verrou and b then
            if titreEnAttente then
                if yMenu > 0 then yMenu = yMenu + 6 end
                titreEnAttente:ClearAllPoints()
                titreEnAttente:SetPoint("TOPLEFT", cadre.menu, "TOPLEFT", 8, -(yMenu + 4))
                titreEnAttente:Show()
                yMenu = yMenu + 24
                titreEnAttente = nil
            end
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", cadre.menu, "TOPLEFT", 12, -yMenu)
            b:SetPoint("RIGHT", cadre.menu, "RIGHT", 0, 0)
            yMenu = yMenu + 26
        end
    end
end
fen.PlacerMenu = PlacerMenu

MarquerMenu = function()
    -- Une page verrouillee ou cachee : retour a l'initiation (ou au journal).
    local bPage = cadre.boutonsMenu and cadre.boutonsMenu[etat.page or "quetes"]
    PlacerMenu()
    if bPage and (bPage.verrou or not bPage:IsShown()) then
        local bInit = cadre.boutonsMenu.initiation
        etat.page = (bInit and bInit:IsShown()) and "initiation" or "quetes"
    end
    for cle, b in pairs(cadre.boutonsMenu or {}) do
        local choisi = cle == (etat.page or "quetes")
        local SuiteM = NS.suite or _G.CoreSuite SuiteM.MarquerLigneDeMenu(b, choisi)
    end
end

local function Construire()
    cadre = NS.charte.Fenetre("QuestCoreFenetre", LARGEUR, HAUTEUR, {})
    cadre:SetPoint("CENTER")
    cadre:Hide()
    table.insert(UISpecialFrames, "QuestCoreFenetre")
    if cadre.portrait or (cadre.PortraitContainer and cadre.PortraitContainer.portrait) then
        local portrait = cadre.portrait or cadre.PortraitContainer.portrait
        portrait:SetTexture("Interface\\Icons\\INV_Misc_Book_08")
    end

    local bande = CreateFrame("Frame", nil, cadre)
    bande:SetPoint("LEFT", cadre.entete, "LEFT", 0, 0)
    bande:SetPoint("RIGHT", cadre.entete, "RIGHT", 0, 0)
    bande:SetHeight(TAILLE_PORTRAIT + 4)
    cadre.bande = bande

    -- Menu de gauche : les pages de QuestCore (les reglages pour commencer).
    local menu = CreateFrame("Frame", nil, cadre)
    menu:SetPoint("TOPLEFT", cadre.zone, "TOPLEFT", 0, 0)
    menu:SetPoint("BOTTOMLEFT", cadre.zone, "BOTTOMLEFT", 0, 0)
    menu:SetWidth(LARGEUR_LISTE)
    cadre.menu = menu
    local trait = cadre:CreateTexture(nil, "ARTWORK")
    -- Plus de trait visible entre le menu et le contenu : il ne sert que de repere.
    trait:SetColorTexture(0, 0, 0, 0)
    trait:SetWidth(1)
    trait:SetPoint("TOPLEFT", menu, "TOPRIGHT", ECART_MENU, 0)
    trait:SetPoint("BOTTOMLEFT", menu, "BOTTOMRIGHT", ECART_MENU, 0)

    -- Fond du menu : celui du journal de quetes de la carte, comme CraftCore.
    local fondMenu = cadre.fond:CreateTexture(nil, "BACKGROUND", nil, 5)
    fondMenu:SetPoint("TOPLEFT", cadre.fond, "TOPLEFT", 3, -3)
    fondMenu:SetPoint("BOTTOMRIGHT", trait, "BOTTOMLEFT", -1, -(NS.charte.MARGE - 3))
    fondMenu:Hide()
    cadre.fondMenu = fondMenu

    -- Une page dont le module manque (Suites remarquables) n'est pas au menu.
    for rang = #PAGES, 1, -1 do
        if PAGES[rang].si and not PAGES[rang].si() then table.remove(PAGES, rang) end
    end
    cadre.boutonsMenu = {}
    local yMenu = 0
    for rang, page in ipairs(PAGES) do
        -- Titre de section : la petite police doree des categories.
        if page.section then
            if rang > 1 then yMenu = yMenu + 6 end
            local t = menu:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            local S = _G.CoreSuite
            if S and S.TitreDeMenu then S.TitreDeMenu(t) end
            t:SetPoint("TOPLEFT", menu, "TOPLEFT", 8, -(yMenu + 4))
            t:SetText(L[page.section])
            yMenu = yMenu + 24
            cadre.titresMenu = cadre.titresMenu or {}
            cadre.titresMenu[page.cle] = t
        end
        local b = CreerLigneDeMenu(menu, page.icone)
        b:SetPoint("TOPLEFT", menu, "TOPLEFT", 12, -yMenu)
        b:SetPoint("RIGHT", menu, "RIGHT", 0, 0)
        yMenu = yMenu + 26
        local texte = b.text or b.Text or (b.GetFontString and b:GetFontString())
        if texte then texte:SetText(page.nom and page.nom() or L[page.libelle]) end
        local cle = page.cle
        b:SetScript("OnClick", function(self)
            -- Initiation : une page pas encore debloquee reste fermee.
            if self.verrou then
                local f = _G.UIErrorsFrame
                if f and self.raison then f:AddMessage(self.raison, 1, 0.82, 0) end
                return
            end
            -- En cours / A rendre : le filtre partage avec le suivi.
            if cle == "quetes" or cle == "rendre" then NS.base.PoserFiltreARendre(cle == "rendre") end
            etat.page = cle
            fen.Rendre()
        end)
        cadre.boutonsMenu[cle] = b
    end

    local okD, defilement = pcall(CreateFrame, "ScrollFrame", nil, cadre, "ScrollFrameTemplate")
    if not okD or not defilement then
        defilement = CreateFrame("ScrollFrame", nil, cadre, "UIPanelScrollFrameTemplate")
    end
    defilement:SetPoint("TOPLEFT", trait, "TOPRIGHT", ECART_MENU, 0)
    defilement:SetPoint("BOTTOMRIGHT", cadre.zone, "BOTTOMRIGHT", -18, 0)
    local contenu = CreateFrame("Frame", nil, defilement)
    contenu:SetSize(LARGEUR_CONTENU, 1)
    defilement:SetScrollChild(contenu)
    cadre.contenu = contenu
    cadre.defilement = defilement

    -- Parchemin au choix (Parametres), sur toute la zone de droite.
    NS.charte.Parchemin(cadre, { "TOPLEFT", trait, "TOPRIGHT", 2, NS.charte.MARGE - 4 },
        { "BOTTOMRIGHT", cadre.fond, "BOTTOMRIGHT", -4, 4 }, cadre.fond)

    local fermer = NS.charte.BoutonDePied(cadre, L.CLOSE, 110)
    fermer:SetScript("OnClick", function() cadre:Hide() end)

    -- Parametres dans une zone qui defile a la molette : plus rien ne passe
    -- sous le pied quand la liste s'allonge.
    -- Avec la barre de defilement du jeu (on voit qu'il y a une suite), un
    -- peu d'air en haut et en bas, et un pas de molette egal a une ligne
    -- d'option : aucune option ne reste coupee a moitie au bord.
    local okR, reglages = pcall(CreateFrame, "ScrollFrame", nil, cadre, "ScrollFrameTemplate")
    if not okR or not reglages then
        reglages = CreateFrame("ScrollFrame", nil, cadre, "UIPanelScrollFrameTemplate")
    end
    -- Titres et libelles alignes sur ceux des autres pages (titre a 2,
    -- libelles a 2 + RETRAIT du bord du contenu).
    reglages:SetPoint("TOPLEFT", trait, "TOPRIGHT", ECART_MENU + 2, -4)
    reglages:SetPoint("BOTTOMRIGHT", cadre.zone, "BOTTOMRIGHT", -18, 6)
    reglages:EnableMouseWheel(true)
    local panneauReglages = ConstruireReglages(reglages)
    -- La meme largeur utile que les autres pages (le panneau part 2 plus a
    -- droite : son bord droit tombe au meme endroit).
    panneauReglages:SetWidth(LARGEUR_CONTENU - 2)
    reglages:SetScrollChild(panneauReglages)
    local PAS = 30
    reglages:SetScript("OnMouseWheel", function(self, sens)
        local maximum = math.max(0, (panneauReglages:GetHeight() or 0) - (self:GetHeight() or 0))
        local cible = (self:GetVerticalScroll() or 0) - sens * PAS
        cible = math.floor(cible / PAS + 0.5) * PAS
        self:SetVerticalScroll(math.max(0, math.min(maximum, cible)))
    end)
    reglages:SetScript("OnShow", function() for _, f in ipairs(panneauReglages.lignes) do f() end end)
    reglages:Hide()
    cadre.reglages = reglages

    -- Page d'equipement, batie comme celle de CraftCore : bandeau de
    -- comparaison en bas, zone fixe au-dessus.
    local bandeau = CreateFrame("Frame", nil, cadre)
    bandeau:SetPoint("BOTTOMLEFT", trait, "BOTTOMRIGHT", ECART_MENU, 0)
    bandeau:SetPoint("BOTTOMRIGHT", cadre.zone, "BOTTOMRIGHT", 0, 0)
    bandeau:SetHeight(HAUTEUR_BANDEAU)
    bandeau:Hide()
    cadre.bandeau = bandeau
    local traitBandeau = cadre:CreateTexture(nil, "ARTWORK")
    traitBandeau:SetColorTexture(0.54, 0.39, 0.17, 0.6)
    traitBandeau:SetHeight(1)
    traitBandeau:SetPoint("BOTTOMLEFT", bandeau, "TOPLEFT", 0, 4)
    traitBandeau:SetPoint("BOTTOMRIGHT", bandeau, "TOPRIGHT", 0, 4)
    traitBandeau:Hide()
    bandeau.trait = traitBandeau
    local zoneFixe = CreateFrame("Frame", nil, cadre)
    zoneFixe:SetPoint("TOPLEFT", trait, "TOPRIGHT", ECART_MENU, 0)
    zoneFixe:SetPoint("BOTTOMRIGHT", bandeau, "TOPRIGHT", 0, 8)
    zoneFixe:Hide()
    cadre.zoneFixe = zoneFixe

    -- Onglet lateral, a droite, comme celui de CraftCore.
    local onglet = CreerOngletLateral(cadre, "Interface\\Icons\\INV_Chest_Chain", function()
        etat.page = (etat.page == "equipement") and "quetes" or "equipement"
        fen.Rendre()
    end)
    onglet.tooltipText = L.NAV_EQUIPMENT
    cadre.ongletEquipement = onglet

    -- Carte, juste dessous.
    local ongletCarte = CreerOngletLateral(cadre, "Interface\\Icons\\INV_Misc_Map_01", function()
        etat.page = (etat.page == "carte") and "quetes" or "carte"
        fen.Rendre()
    end)
    ongletCarte.tooltipText = L.NAV_MAP
    ongletCarte:SetPoint("TOPLEFT", onglet, "BOTTOMLEFT", 0, -((NS.suite and NS.suite.ECART_ENTRE_ONGLETS) or 14))
    cadre.ongletCarte = ongletCarte

    cadre:SetScript("OnShow", function()
        -- La carte etait en filigrane (clic sur la fleche) : elle revient dans
        -- la fenetre, avec la molette et le glisser.
        if NS.pageCarte and NS.pageCarte.EnFiligrane and NS.pageCarte.EnFiligrane() then pcall(NS.pageCarte.Filigrane, false) end
        fen.Rendre()
    end)
    -- Les add-ons de la suite, en haut a droite : on bascule de l'un a l'autre.
    if NS.suite then pcall(NS.suite.Entete, cadre, "QuestCore", cadre.entete) end
end

function fen.Basculer()
    if not cadre then Construire() end
    if cadre:IsShown() then cadre:Hide() else cadre:Show() end
end

function fen.Visible() return cadre and cadre:IsShown() end

function fen.Ouvrir()
    if not cadre then Construire() end
    if not cadre:IsShown() then cadre:Show() end
end

function fen.Cadre() return cadre end

-- Ouvre la fenetre sur une quete disponible (clic sur un ! de la carte).
function fen.OuvrirDisponible(id)
    if not cadre then Construire() end
    ChoisirPerso(NS.ClePersonnage() or etat.cle)
    local p = NS.base.PersoParCle(etat.cle)
    local ok, page = pcall(DeplierQuete, p, id)
    etat.page = (ok and p and page) or "disponibles"
    if cadre:IsShown() then fen.Rendre() else cadre:Show() end
end

-- Ouvre la fenetre sur la carte du personnage connecte.
function fen.OuvrirReglages()
    fen.Ouvrir()
    etat.page, etat.pageMenu = "reglages", "reglages"
    fen.Rendre()
end

-- "Voir sur la carte" d'une quete a prendre : la carte de la zone ou elle
-- se prend, son point d'exclamation qui clignote (clic : guidage).
function fen.VoirQuete(id, p, sansFleche)
    local lieu = NS.donjons.LieuDuDonneur(id)
    -- Donneur a l'interieur d'un donjon (sa carte ne s'affiche pas) : on
    -- montre l'entree du donjon, sur la carte de sa zone.
    local info = lieu and NS.Appeler(NS.Lecture("C_Map.GetMapInfo"), lieu.carte)
    local dedans = not lieu or (type(info) == "table" and (info.mapType or 0) >= 4)
    local d = dedans and NS.donjons.DeQuete and NS.donjons.DeQuete(id)
    local e = d and d.entrees and d.entrees[1]
    if e and NS.pageCarte and NS.pageCarte.MontrerEntree then
        NS.pageCarte.MontrerEntree(e.carte, e.x, e.y, d.nom)
        fen.OuvrirCarte()
        return
    end
    if not lieu then return end
    -- Voir sur la carte ne fait que montrer : jamais de guidage en plus (le
    -- guidage, c'est le bouton Guider).
    sansFleche = true
    if NS.pageCarte and NS.pageCarte.MontrerQuete then
        NS.pageCarte.MontrerQuete(id, lieu.carte, lieu.x, lieu.y, NS.ref.NomDeQuete(id, p), lieu.nom, sansFleche)
    end
    fen.OuvrirCarte()
end

function fen.OuvrirCarte()
    if not cadre then Construire() end
    ChoisirPerso(NS.ClePersonnage() or etat.cle)
    etat.page = "carte"
    if NS.pageCarte and NS.pageCarte.EnFiligrane and NS.pageCarte.EnFiligrane() then pcall(NS.pageCarte.Filigrane, false) end
    if cadre:IsShown() then fen.Rendre() else cadre:Show() end
end

-- Ouvre la fenetre sur une page, pour le personnage connecte (messages).
function fen.OuvrirPage(page)
    if not cadre then Construire() end
    ChoisirPerso(NS.ClePersonnage() or etat.cle)
    if page == "quetes" or page == "rendre" then NS.base.PoserFiltreARendre(page == "rendre") end
    etat.page = page
    if cadre:IsShown() then fen.Rendre() else cadre:Show() end
end

-- Ouvre la fenetre sur un donjon (page Donjons, ce donjon deplie).
function fen.OuvrirDonjon(zone)
    if not cadre then Construire() end
    ChoisirPerso(NS.ClePersonnage() or etat.cle)
    etat.page = "donjons"
    if zone then etat.ouvertes["donjon" .. zone] = true end
    if cadre:IsShown() then fen.Rendre() else cadre:Show() end
end

-- Ouvre la fenetre sur les parcours du personnage connecte.
function fen.OuvrirParcours()
    if not cadre then Construire() end
    ChoisirPerso(NS.ClePersonnage() or etat.cle)
    etat.page = "parcours"
    if cadre:IsShown() then fen.Rendre() else cadre:Show() end
end

-- Ouvre la fenetre sur un personnage, une quete depliee (clic droit dans le suivi).
function fen.OuvrirQuete(cle, id)
    if not cadre then Construire() end
    ChoisirPerso(cle)
    etat.page = "quetes"
    if id then etat.ouvertes[id] = true end
    if cadre:IsShown() then fen.Rendre() else cadre:Show() end
end

-- Reglages de QuestCore dans Options, Add-ons, Forever SagaCore : les memes
-- que la page Reglages de la fenetre.
do
    local function Apres() pcall(NS.suivi.Appliquer) pcall(fen.Rendre) end
    local function S() return NS.suivi.Reglages() end
    local function B() return NS.bandeau.Reglages() end
    local function OuiNon() return { { true, L.YES }, { false, L.NO } } end
    local function Carte(texte, cle)
        return { "case", texte, function() return NS.pageCarte.Reglages()[cle] end,
            function(v) NS.pageCarte.Reglages()[cle] = v pcall(NS.carte.Invalider) pcall(NS.pageCarte.Rendre) end }
    end
    local function Case(texte, lire, poser) return { "case", texte, lire, function(v) poser(v) Apres() end } end
    local function Choix(texte, options, lire, poser) return { "choix", texte, options, lire, function(v) poser(v) Apres() end } end
    local function Valeur(texte, lire, poser, pas, mini, maxi, format)
        return { "valeur", texte, lire, function(v) poser(v) Apres() end, pas, mini, maxi, format }
    end
    local function Secondes(v)
        local t = string.format("%.2f", v):gsub("0+$", ""):gsub("%.$", "")
        if NS.langue and NS.langue ~= "enUS" and NS.langue ~= "zhCN" then t = t:gsub("%.", ",") end
        return string.format(L.SET_BANNER_SECONDS, t)
    end
    _G.SagaCoreOptions = type(_G.SagaCoreOptions) == "table" and _G.SagaCoreOptions or {}
    _G.SagaCoreOptions.QuestCore = { titre = "QuestCore", ordre = 2, elements = function()
        local liste = {
            { "section", L.SET_MAP },
            Carte(L.MAPPAGE_OPT_REVEAL, "reveler"),
            Carte(L.MAPPAGE_OPT_OTHERS, "autres"),
            Carte(L.MAPPAGE_OPT_AVAILABLE, "disponibles"),
            Carte(L.MAPPAGE_OPT_ETA, "temps"),
            { "section", L.SET_STORY },
            Case(L.SET_STORY_RETIRED, function() return NS.histoire.AvecRetirees() end, function(v) NS.histoire.PoserAvecRetirees(v) end),
            { "section", L.SET_TRACKER },
            Valeur(L.SET_FONT, function() return S().taille end, function(v) S().taille = v end, 1, 9, 20),
            Choix(L.SET_REST_MODE, { { "visible", L.SET_REST_VISIBLE }, { "survol", L.SET_REST_HOVER } },
                function() return S().modeRepos end, function(v) S().modeRepos = v end),
            Valeur(L.SET_ALPHA_REST, function() return S().alphaRepos end, function(v) S().alphaRepos = v end, 0.05, 0, 1, PctTexte),
            Valeur(L.SET_ALPHA_MOVE, function() return S().alphaMouvement end, function(v) S().alphaMouvement = v end, 0.05, 0, 1, PctTexte),
            Valeur(L.SET_ALPHA_HOVER, function() return S().alphaSurvol end, function(v) S().alphaSurvol = v end, 0.05, 0.1, 1, PctTexte),
            Case(L.SET_PARTY, function() return NS.groupe.Actif() end, function(v) NS.groupe.PoserActif(v) end),
            Choix(L.SET_GIFT, { { "violet", L.SET_GIFT_PURPLE }, { "bleu", L.SET_GIFT_BLUE }, { "orange", L.SET_GIFT_ORANGE },
                { "rouge", L.SET_GIFT_RED }, { "jaune", L.SET_GIFT_YELLOW } },
                function() return S().couleurDon or "violet" end, function(v) S().couleurDon = v pcall(NS.suivi.Rendre) end),
            Choix(L.SET_DONE_PLACE, { { false, L.SET_DONE_TURNIN_ONLY }, { true, L.SET_DONE_BOTH } },
                function() return S().termineesDansQuetes == true end, function(v) S().termineesDansQuetes = v end),
            Choix(L.SET_GROUP, { { "zone", L.SET_GROUP_ZONE }, { "etat", L.SET_GROUP_STATE } },
                function() return S().regroupement or "zone" end, function(v) S().regroupement = v end),
            Choix(L.SET_COMBAT, { { "normal", L.SET_COMBAT_NORMAL }, { "estompe", L.SET_COMBAT_FADE }, { "cache", L.SET_COMBAT_HIDE } },
                function() return S().modeCombat or "normal" end, function(v) S().modeCombat = v end),
            Choix(L.SET_NATIVE, { { false, L.SET_NATIVE_SHOW }, { true, L.SET_NATIVE_HIDE } },
                function() return S().masquerNatif == true end, function(v) NS.suivi.MasquerNatif(v) end),
        }
        if NS.suivi.CraftCorePresent() then
            table.insert(liste, Case(L.SET_WELD, function() return S().souder end, function(v) NS.suivi.Souder(v) end))
            table.insert(liste, Case(L.SET_SAME_ALPHA, function() return S().memeOpacite end, function(v) S().memeOpacite = v end))
        end
        table.insert(liste, { "case", L.SET_LOCK,
            function() return NS.suite and NS.suite.Ancree and NS.suite.Ancree("QuestCoreSuivi") end,
            function(v) if NS.suite and NS.suite.PoserAncre then NS.suite.PoserAncre("QuestCoreSuivi", v) end end })
        table.insert(liste, { "bouton", L.SET_CENTER, L.SET_CENTER_BUTTON, function() NS.suivi.Centrer() end })
        table.insert(liste, { "section", L.SET_BANNER })
        table.insert(liste, { "case", L.SET_BANNER_SHOW, function() return B().actif end, function(v) B().actif = v end })
        table.insert(liste, { "valeur", L.SET_BANNER_DURATION, function() return B().duree end, function(v) B().duree = v end, 0.5, 1, 15, Secondes })
        table.insert(liste, { "choix", L.SET_BANNER_HIDE, { { "fondu", L.SET_BANNER_FADE }, { "net", L.SET_BANNER_CUT } },
            function() return B().disparition end, function(v) B().disparition = v end })
        table.insert(liste, { "valeur", L.SET_BANNER_FADE_TIME, function() return B().fondu end, function(v) B().fondu = v end, 0.25, 0.25, 3, Secondes })
        table.insert(liste, { "bouton", L.SET_BANNER_TRY, L.SET_BANNER_PREVIEW, function() NS.bandeau.Apercu() end })
        table.insert(liste, { "case", L.SET_BANNER_MOVE, function() return NS.bandeau.EnPlacement() end, function(v)
            if (v and true or false) ~= (NS.bandeau.EnPlacement() and true or false) then NS.bandeau.Placer() end
        end })
        table.insert(liste, { "bouton", L.SET_BANNER_PLACE, L.SET_BANNER_CENTER, function() NS.bandeau.Recentrer() end })
        return liste
    end }
end
