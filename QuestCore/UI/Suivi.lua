local _, NS = ...

-- Suivi des quetes : un panneau leger a la maniere du suivi d'objectifs du
-- jeu, pour le personnage connecte. Deplacable par son titre, redimensionnable
-- par son coin, repliable, et la molette le fait defiler. Sous chaque objet a
-- rapporter, il dit si un autre de vos personnages en detient deja.

NS.suivi = {}
local suivi = NS.suivi
local L = NS.L

local LARGEUR, HAUTEUR = 300, 320
-- Hauteur la plus petite d'un suivi deplie : onglets, boutons et quelques lignes.
local HAUTEUR_MINI = 180
local HAUTEUR_TITRE = 28
local HAUTEUR_REPLIE = 100
local cadre
local PoserOngletsVues
local PERMANENTS
local CategorieDe, TourneeRecolte

local function Reglages()
    local g = NS.base.ReglagesGeneraux()
    g.suivi = g.suivi or {}
    local s = g.suivi
    if s.afficher == nil then s.afficher = true end
    s.replies = s.replies or {}
    -- Les quetes sont repliees par defaut : le joueur deplie celle qu'il veut.
    s.depliees = type(s.depliees) == "table" and s.depliees or {}
    s.sections = s.sections or {}
    -- Hauteur reduite par l'ancienne borne (suivi pose en bas d'ecran) : une
    -- fois, on revient a la hauteur normale.
    if not s.hauteurRetablie then
        if type(s.hauteur) == "number" and s.hauteur < 260 then s.hauteur = nil end
        s.hauteurRetablie = true
    end
    if s.regroupement ~= "etat" then s.regroupement = "zone" end
    -- Reglages d'affichage, avec leurs valeurs par defaut.
    if type(s.taille) ~= "number" then s.taille = 12 end
    if type(s.alphaRepos) ~= "number" then s.alphaRepos = 1 end
    if type(s.alphaMouvement) ~= "number" then s.alphaMouvement = 0.15 end
    if type(s.alphaSurvol) ~= "number" then s.alphaSurvol = 1 end
    if s.modeRepos ~= "survol" then s.modeRepos = "visible" end
    if s.modeCombat ~= "estompe" and s.modeCombat ~= "cache" then s.modeCombat = "normal" end
    if s.souder ~= true then s.souder = false end
    -- Soudes, les quetes sont toujours en haut et la recolte dessous.
    s.ordre = "quetes"
    -- Plus de favoris : l'ancien onglet revient aux quetes.
    if s.vue ~= "parcours" and s.vue ~= "pvp" and s.vue ~= "saga" then s.vue = "quetes" end
    if s.vueAvantItineraire == "favoris" then s.vueAvantItineraire = "quetes" end
    if s.memeOpacite == nil then s.memeOpacite = true end
    if s.masquerNatif ~= true then s.masquerNatif = false end
    -- Quete terminee : par defaut, elle quitte l'onglet Quetes pour ne plus
    -- etre que dans A rendre ; au choix, elle reste aussi dans Quetes.
    if s.termineesDansQuetes ~= true then s.termineesDansQuetes = false end
    -- L'ancienne selection, commune au compte : remplacee par la selection de
    -- chaque onglet, propre au personnage (Selection).
    s.aRendreChoisies = nil
    return s
end

-- Deux tailles seulement dans tout le suivi (liste, bilan, comptes, resume) :
-- le titre d'un bloc (zone, section) au reglage + 3, tout le reste au
-- reglage. La police de chaque texte reste la sienne.
local ECART_TITRE_BLOC = 3
-- Hauteur des boutons du bas et du bilan : celle de la charte.
local function HauteurBouton() return (NS.charte and NS.charte.HAUTEUR_BOUTON) or 22 end
local function TailleSuivi(fs, titreBloc)
    if not (fs and fs.GetFont and fs.SetFont) then return end
    local fichier, _, drapeaux = fs:GetFont()
    if not fichier then return end
    fs:SetFont(NS.Police(fichier), Reglages().taille + (titreBloc and ECART_TITRE_BLOC or 0), drapeaux)
end

-- Quetes cochees (petite carte sur leur ligne), propres au personnage et a
-- l'onglet : "quetes" ou "favoris". Le bouton Guider de l'onglet guide
-- exactement celles-la.
-- L'initiation verrouillee (cadenas du titre, ferme par defaut) : le suivi
-- reste sur elle quoi qu'il arrive ; seul le cadenas la libere.
local function SagaVerrouillee()
    local s = Reglages()
    if s.sagaVerrou == false then return false end
    local sg = NS.saga and NS.saga.De and NS.saga.De(NS.ClePersonnage())
    return sg ~= nil and sg.mode == "depart" and not sg.arretee
end
local function RefusVerrou()
    if not SagaVerrouillee() then return false end
    local ui = _G.UIErrorsFrame
    if ui and ui.AddMessage then pcall(ui.AddMessage, ui, L.SAGA_LOCKED_MSG, 1, 0.82, 0) end
    return true
end

local function Selection(onglet)
    local cle = NS.ClePersonnage()
    local d = QuestCoreDB
    if not cle or type(d) ~= "table" then return {} end
    d.choix = type(d.choix) == "table" and d.choix or {}
    local c = type(d.choix[cle]) == "table" and d.choix[cle] or {}
    d.choix[cle] = c
    c[onglet] = type(c[onglet]) == "table" and c[onglet] or {}
    return c[onglet]
end
suivi.Selection = Selection

-- L'onglet dont on coche les quetes : Quetes ou Favoris (ni A rendre, ni
-- Itineraire, ni JcJ, ni un membre du groupe).
local function OngletDeSelection()
    local s = Reglages()
    if s.vuePerso then return nil end
    if s.vue == "favoris" then return "favoris" end
    if s.vue == "quetes" and not NS.base.FiltreARendre() then return "quetes" end
    return nil
end
suivi.OngletDeSelection = OngletDeSelection

-- L'objectif du bouton Guider de l'onglet affiche : le type et ses
-- parametres, ou nil (rien a guider ici).
local function ObjectifDeLOnglet()
    local s = Reglages()
    if s.vuePerso or s.vue == "parcours" or s.vue == "pvp" then return nil end
    if s.vue ~= "favoris" and NS.base.FiltreARendre() then return "rendus", {} end
    local ids = {}
    for id in pairs(Selection(OngletDeSelection() or "quetes")) do table.insert(ids, id) end
    table.sort(ids)
    if #ids == 0 then return nil end
    return "quetes", { ids = ids }
end
suivi.ObjectifDeLOnglet = ObjectifDeLOnglet

local RendreVueParcours
local TRIS, Difficulte
local HAUT_ONGLETS = 38
local HauteurMaxi

local function Police(nom, repli)
    return _G[nom] and nom or repli
end

suivi.Reglages = Reglages


-- ---------------------------------------------------------------------------
-- Lignes
-- ---------------------------------------------------------------------------

local function Ligne(index)
    local corps = cadre.corps
    corps.lignes = corps.lignes or {}
    local l = corps.lignes[index]
    if l then return l end
    l = CreateFrame("Button", nil, corps)
    pcall(l.RegisterForClicks, l, "LeftButtonUp", "RightButtonUp")
    -- Surbrillance de la ligne (souris ou manette) : la barre du journal de
    -- quetes du jeu.
    l:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    -- Marque d'etat devant le titre : les icones du journal de quetes du jeu
    -- (rond a trois points en cours, rond au point d'interrogation a rendre).
    l.marque = l:CreateTexture(nil, "ARTWORK")
    l.marque:SetSize(16, 16)
    l.marque:SetPoint("TOPLEFT", l, "TOPLEFT", 2, 1)
    l.droite = l:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    l.droite:SetPoint("TOPRIGHT", l, "TOPRIGHT", 0, 0)
    l.droite:SetJustifyH("RIGHT")
    l.filet = l:CreateTexture(nil, "ARTWORK")
    l.filet:SetHeight(1)
    l.filet:SetPoint("BOTTOMLEFT", l, "BOTTOMLEFT", 0, -2)
    l.filet:SetPoint("BOTTOMRIGHT", l, "BOTTOMRIGHT", 0, -2)
    l.filet:SetColorTexture(0.54, 0.39, 0.17, 0.6)
    -- Separateur fin, au-dessus d'un en-tete de zone (pas le premier), avec de
    -- l'air de part et d'autre.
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
    -- Etoile de favori, a droite du titre d'une quete : l'etoile des marques
    -- de cible du jeu, en couleur quand la quete est en favori, grise sinon.
    l.etoile = CreateFrame("Button", nil, l)
    l.etoile.pasPilote = true
    l.etoile:SetSize(12, 12)
    l.etoile.t = l.etoile:CreateTexture(nil, "ARTWORK")
    l.etoile.t:SetAllPoints()
    -- Etoile pleine (favori) ou vide (pas encore) : celles du jeu si le
    -- client les a, sinon l'etoile des marques de cible, grisee.
    l.etoile.Poser = function(self, plein)
        local t = self.t
        local atlas = plein and "auctionhouse-icon-favorite" or "auctionhouse-icon-favorite-off"
        if t.SetAtlas and pcall(t.SetAtlas, t, atlas) and t:GetAtlas() then
            t:SetDesaturated(false)
            self:SetAlpha(1)
        else
            t:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_1")
            t:SetDesaturated(not plein)
            self:SetAlpha(plein and 1 or 0.35)
        end
    end
    l.etoile:SetScript("OnClick", function(self) if self.auClic then self.auClic() end end)
    l.etoile:SetScript("OnEnter", function(self)
        self:SetAlpha(1)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.actif and L.FAV_REMOVE or L.FAV_ADD, 1, 0.82, 0)
        GameTooltip:Show()
    end)
    l.etoile:SetScript("OnLeave", function(self)
        GameTooltip:Hide()
        self:Poser(self.actif)
    end)
    l.etoile:Hide()
    -- Petite carte au bout de la ligne "A rendre a ..." : choisir les quetes
    -- a rendre pour l'itineraire.
    -- Dans un petit rond, comme les boutons ronds du haut.
    l.pion = CreateFrame("Button", nil, l)
    l.pion.pasPilote = true
    l.pion:SetSize(18, 18)
    l.pion.fond = l.pion:CreateTexture(nil, "BACKGROUND")
    l.pion.fond:SetSize(14, 14)
    l.pion.fond:SetPoint("CENTER")
    l.pion.fond:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    l.pion.t = l.pion:CreateTexture(nil, "ARTWORK")
    l.pion.t:SetSize(12, 12)
    l.pion.t:SetPoint("CENTER")
    l.pion.t:SetTexture("Interface\\Icons\\INV_Misc_Map_01")
    if l.pion.t.SetMask then pcall(l.pion.t.SetMask, l.pion.t, "Interface\\CharacterFrame\\TempPortraitAlphaMask") end
    l.pion.anneau = l.pion:CreateTexture(nil, "OVERLAY")
    l.pion.anneau:SetSize(31, 31)
    l.pion.anneau:SetPoint("TOPLEFT", l.pion, "TOPLEFT", 0, 0)
    l.pion.anneau:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    l.pion:SetScript("OnClick", function(self) if self.auClic then self.auClic() end end)
    l.pion:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.actif and L.ROUTE_TURNIN_REMOVE or L.ROUTE_TURNIN_ADD, 1, 0.82, 0)
        GameTooltip:AddLine(self.aide or (self.afaire and L.ROUTE_TODO_HELP or L.ROUTE_TURNIN_HELP), 1, 1, 1, true)
        GameTooltip:Show()
    end)
    l.pion:SetScript("OnLeave", function() GameTooltip:Hide() end)
    l.pion:Hide()
    -- A cote de la petite carte : voir la quete sur la carte de QuestCore
    -- (meme rond, une longue-vue).
    l.voir = CreateFrame("Button", nil, l)
    l.voir.pasPilote = true
    l.voir:SetSize(18, 18)
    l.voir.fond = l.voir:CreateTexture(nil, "BACKGROUND")
    l.voir.fond:SetSize(14, 14)
    l.voir.fond:SetPoint("CENTER")
    l.voir.fond:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    l.voir.t = l.voir:CreateTexture(nil, "ARTWORK")
    l.voir.t:SetSize(12, 12)
    l.voir.t:SetPoint("CENTER")
    l.voir.t:SetTexture("Interface\\Icons\\INV_Misc_Spyglass_03")
    if l.voir.t.SetMask then pcall(l.voir.t.SetMask, l.voir.t, "Interface\\CharacterFrame\\TempPortraitAlphaMask") end
    l.voir.anneau = l.voir:CreateTexture(nil, "OVERLAY")
    l.voir.anneau:SetSize(31, 31)
    l.voir.anneau:SetPoint("TOPLEFT", l.voir, "TOPLEFT", 0, 0)
    l.voir.anneau:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    l.voir:SetScript("OnClick", function(self) if self.auClic then self.auClic() end end)
    l.voir:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(L.TURNIN_SHOW_MAP, 1, 0.82, 0)
        GameTooltip:Show()
    end)
    l.voir:SetScript("OnLeave", function() GameTooltip:Hide() end)
    l.voir:Hide()
    corps.lignes[index] = l
    return l
end

-- Icone d'etat d'une quete, exactement celle du journal du jeu : le jeu la
-- pose lui-meme quand il sait le faire (QuestUtil), sinon les memes images.
-- etat : true a rendre, -1 echouee, false en cours.
-- Le rond du journal de quetes du jeu, recompose a l'identique avec les memes
-- images (code du jeu, POIButton.lua) : le fond "UI-QuestPoi-QuestNumber" et,
-- dessus, "UI-QuestIcon-TurnIn-Normal" (a rendre) ou
-- "Quest-In-Progress-Icon-yellow" (en cours). Seulement des images : creer le
-- bouton du jeu lui-meme faisait bloquer l'add-on par le jeu.
local function AtlasExiste(nom)
    return C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(nom) ~= nil
end

local function RondDuJeu(ligne, etat, x, y)
    if not (AtlasExiste("UI-QuestPoi-QuestNumber")) then return nil end
    -- "fait" : le point d'interrogation du rendu, en vert (quete rendue).
    local symbole = (etat == true or etat == "fait") and "UI-QuestIcon-TurnIn-Normal" or "Quest-In-Progress-Icon-yellow"
    if not AtlasExiste(symbole) then return nil end
    if not ligne.rond then
        local support = CreateFrame("Frame", nil, ligne)
        support:SetSize(18, 18)
        support.fond = support:CreateTexture(nil, "ARTWORK", nil, 1)
        support.fond:SetSize(24, 24)
        support.fond:SetPoint("CENTER")
        support.symbole = support:CreateTexture(nil, "ARTWORK", nil, 2)
        support.symbole:SetSize(24, 24)
        support.symbole:SetPoint("CENTER")
        ligne.rond = support
    end
    ligne.rond:ClearAllPoints()
    ligne.rond:SetPoint("TOPLEFT", ligne, "TOPLEFT", x or 1, y or 2)
    ligne.rond.fond:SetAtlas("UI-QuestPoi-QuestNumber")
    ligne.rond.fond:SetSize(24, 24)
    -- "prendre" : le petit point d'exclamation des PNJ du jeu, a la taille
    -- des symboles des autres ronds, dans le meme rond.
    if etat == "prendre" then
        ligne.rond.symbole:SetTexture("Interface\\GossipFrame\\AvailableQuestIcon")
        ligne.rond.symbole:SetTexCoord(0, 1, 0, 1)
        ligne.rond.symbole:SetSize(12, 12)
    else
        ligne.rond.symbole:SetAtlas(symbole)
        ligne.rond.symbole:SetSize(24, 24)
    end
    ligne.rond.symbole:SetDesaturated(etat == "fait" or etat == "suite")
    if etat == "fait" then ligne.rond.symbole:SetVertexColor(0.3, 1, 0.3)
    elseif etat == "suite" then ligne.rond.symbole:SetVertexColor(0.55, 0.55, 0.55)
    else ligne.rond.symbole:SetVertexColor(1, 1, 1) end
    ligne.rond.fond:SetDesaturated(etat == "suite")
    ligne.rond:Show()
    return ligne.rond
end

suivi.Rond = RondDuJeu

local function IconeDeQuete(texture, etat)
    texture:SetTexCoord(0, 1, 0, 1)
    texture:SetDesaturated(false)
    if etat == "fait" then
        texture:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
        texture:SetSize(16, 16)
        return
    end
    if etat == "suite" or etat == "prendre" then
        texture:SetTexture("Interface\\GossipFrame\\AvailableQuestIcon")
        texture:SetDesaturated(etat == "suite")
        texture:SetSize(16, 16)
        return
    end
    if etat == -1 then
        texture:SetTexture("Interface\\RaidFrame\\ReadyCheck-NotReady")
        texture:SetSize(16, 16)
        return
    end
    local util = _G.QuestUtil
    if util and util.ApplyQuestIconActiveToTexture then
        local ok = pcall(util.ApplyQuestIconActiveToTexture, texture, etat == true)
        if ok then texture:SetSize(16, 16) return end
    end
    if etat == true then
        texture:SetTexture("Interface\\GossipFrame\\ActiveQuestIcon")
    elseif C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("SideInProgressquesticon") then
        texture:SetAtlas("SideInProgressquesticon")
    else
        texture:SetTexture("Interface\\GossipFrame\\IncompleteQuestIcon")
    end
    texture:SetSize(16, 16)
end

suivi.Icone = IconeDeQuete

-- Couleurs du cadeau (icone grisee puis teintee). "violet" : l'icone du jeu
-- telle quelle. Le vert est reserve au don qui complete l'objectif.
local COULEURS_DON = { vert = { 0.35, 0.95, 0.4 }, bleu = { 0.45, 0.7, 1 }, orange = { 1, 0.62, 0.25 },
    rouge = { 1, 0.35, 0.35 }, jaune = { 1, 0.88, 0.3 } }
suivi.COULEURS_DON = COULEURS_DON

-- Nom d'un membre du groupe, a la couleur de sa classe.
local function NomDeMembre(nom)
    local classe = NS.groupe and NS.groupe.Classe and NS.groupe.Classe(nom)
    local c = classe and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[classe]
    if c then
        return string.format("|cff%02x%02x%02x%s|r", math.floor(c.r * 255), math.floor(c.g * 255), math.floor(c.b * 255), tostring(nom))
    end
    return "|cff66c7ff" .. tostring(nom) .. "|r"
end

-- Les membres du groupe (avec QuestCore) qui ont cette quete dans leur
-- journal : "Groupe : Paltank (en cours), Bigdheal (a rendre)". nil sinon.
-- Sert aux quetes qui ne sont pas dans mon journal (suites, prerequis,
-- quetes de donjon) ; celles de mon journal montrent deja chacun en detail.
local function TexteDuGroupe(id)
    local membres = NS.groupe and NS.groupe.Membres and NS.groupe.Membres(id) or {}
    if #membres == 0 then return nil end
    local morceaux = {}
    for _, m in ipairs(membres) do
        local etat = (m.etat == 1 and L.GROUP_STATE_DONE) or (m.etat == -1 and L.GROUP_STATE_FAILED) or L.GROUP_STATE_ON
        table.insert(morceaux, NomDeMembre(m.nom) .. " (" .. etat .. ")")
    end
    return string.format(L.TRACK_GROUP_LINE, table.concat(morceaux, ", "))
end

-- Une ligne de texte, au retrait donne, sur plusieurs lignes au besoin.
local function Poser(index, y, texte, options)
    local corps = cadre.corps
    local l = Ligne(index)
    local retrait = options.retrait or 0
    if options.separateur then y = y + 14 + (options.guider and 6 or 0) end
    -- Le bouton Guider deborde de sa ligne : jamais colle au trait du haut.
    if options.guider and not options.separateur and y < 8 then y = y + 8 end
    -- Mini filet : plus fin et plus serre, sous nos objectifs, avant ceux
    -- du groupe.
    if options.miniFilet then y = y + 9 end
    l.separateur:ClearAllPoints()
    l.separateur:SetPoint("BOTTOMLEFT", l, "TOPLEFT", 0, options.miniFilet and 4 or 7)
    l.separateur:SetPoint("BOTTOMRIGHT", l, "TOPRIGHT", 0, options.miniFilet and 4 or 7)
    l.separateur:SetColorTexture(0.8, 0.65, 0.35, options.miniFilet and 0.22 or 0.35)
    l.separateur:SetShown(options.separateur == true or options.miniFilet == true)
    l:ClearAllPoints()
    l:SetPoint("TOPLEFT", corps, "TOPLEFT", retrait, -y)
    l:SetPoint("RIGHT", corps, "RIGHT", -4, 0)
    l.marque:Hide()
    if l.rond then l.rond:Hide() end
    if l.rondIcone then l.rondIcone:Hide() end
    l.texte:ClearAllPoints()
    if options.iconeRonde then
        -- Une icone du jeu dans le meme rond que les quetes (maitre, metier,
        -- outil, pierre de foyer) : jamais d'icone carree au milieu des ronds.
        if not l.rondIcone then
            -- Le rond du jeu, comme les onglets du suivi : fond de mini-carte,
            -- l'icone masquee en rond, l'anneau dore de pistage par-dessus.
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
            f.anneau = f:CreateTexture(nil, "OVERLAY")
            f.anneau:SetSize(31, 31)
            f.anneau:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
            f.anneau:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
            l.rondIcone = f
        end
        local f = l.rondIcone
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", l, "TOPLEFT", 1, 2)
        f.image:SetTexture(options.iconeRonde)
        f.image:SetDesaturated(options.iconeGrise == true)
        f.image:SetAlpha(options.iconeGrise and 0.6 or 1)
        f.anneau:SetDesaturated(options.iconeGrise == true)
        f:Show()
        l.texte:SetPoint("TOPLEFT", l, "TOPLEFT", 22, 0)
    elseif options.marqueTexture then
        l.marque:SetTexture(options.marqueTexture)
        l.marque:SetTexCoord(0, 1, 0, 1)
        l.marque:SetSize(14, 14)
        l.marque:Show()
        l.texte:SetPoint("TOPLEFT", l, "TOPLEFT", 20, 0)
    elseif options.marque ~= nil then
        local natif = options.marque ~= -1 and RondDuJeu(l, options.marque)
        if not natif then
            IconeDeQuete(l.marque, options.marque)
            l.marque:Show()
        end
        l.texte:SetPoint("TOPLEFT", l, "TOPLEFT", 22, 0)
    else
        l.texte:SetPoint("TOPLEFT", l, "TOPLEFT", 0, 0)
    end
    -- Etoile de favori (titres de quete).
    if options.etoile then
        l.etoile.actif, l.etoile.auClic = options.etoile.actif, options.etoile.auClic
        l.etoile:Poser(options.etoile.actif)
        l.etoile:ClearAllPoints()
        l.etoile:Show()
    else
        l.etoile:Hide()
    end
    if options.pion then
        l.pion.actif, l.pion.auClic, l.pion.afaire = options.pion.actif, options.pion.auClic, options.pion.afaire
        l.pion.aide = options.pion.aide
        l.pion.t:SetDesaturated(not options.pion.actif)
        l.pion:SetAlpha(options.pion.actif and 1 or 0.55)
        l.pion:ClearAllPoints()
        l.pion:SetPoint("RIGHT", l, "RIGHT", 0, 0)
        l.pion.anneau:SetDesaturated(not options.pion.actif)
        l.pion:Show()
    else
        l.pion:Hide()
    end
    if options.voir then
        l.voir.auClic = options.voir
        l.voir:ClearAllPoints()
        if options.pion then l.voir:SetPoint("RIGHT", l.pion, "LEFT", -2, 0)
        else l.voir:SetPoint("RIGHT", l, "RIGHT", 0, 0) end
        l.voir:Show()
    else
        l.voir:Hide()
    end
    -- Don : une petite icone de cadeau au bout d'une ligne d'objectif d'un
    -- membre ; la quantite est dans l'infobulle.
    if options.don then
        if not l.don then
            l.don = CreateFrame("Button", nil, l)
            l.don:SetSize(11, 11)
            l.don.t = l.don:CreateTexture(nil, "ARTWORK")
            l.don.t:SetAllPoints()
            l.don.t:SetTexture("Interface\\Icons\\INV_Misc_Gift_02")
            l.don.t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            l.don:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
            l.don:SetScript("OnLeave", function() GameTooltip:Hide() end)
        end
        local d = options.don
        -- Vert : le don complète son objectif. Sinon, la couleur choisie
        -- dans les réglages pour les dons partiels (violet du jeu par défaut).
        local teinte = d.complet and COULEURS_DON.vert or COULEURS_DON[Reglages().couleurDon or "violet"]
        l.don.t:SetDesaturated(teinte ~= nil)
        if teinte then l.don.t:SetVertexColor(teinte[1], teinte[2], teinte[3])
        else l.don.t:SetVertexColor(1, 1, 1) end
        l.don:ClearAllPoints()
        l.don:SetPoint("TOPRIGHT", l, "TOPRIGHT", 0, 0)
        l.don:SetScript("OnClick", d.auClic)
        l.don:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:SetText(d.texte, 1, 0.82, 0)
            -- Information de QuestCore : signee, comme l'infobulle de quete.
            if NS.ref and NS.ref.SigneQuestCore then pcall(NS.ref.SigneQuestCore, GameTooltip) end
            if d.aide then GameTooltip:AddLine(d.aide, 1, 1, 1, true) end
            if d.complet then GameTooltip:AddLine(L.GIVE_FULL, 0.31, 0.82, 0.41, true)
            else GameTooltip:AddLine(L.GIVE_PARTIAL, 0.8, 0.8, 0.8, true) end
            GameTooltip:Show()
        end)
        l.don:Show()
    elseif l.don then
        l.don:Hide()
    end
    -- Guider cette partie : chaque partie separee (itineraire, zone, donjon,
    -- rubrique) a son propre bouton, qui ne guide que ce qu'elle contient.
    if options.guider and NS.guidage then
        if not l.guide then
            l.guide = CreateFrame("Button", nil, l, "UIPanelButtonTemplate")
            l.guide:SetHeight(18)
            l.guide:SetNormalFontObject("GameFontNormalSmall")
            l.guide:SetHighlightFontObject("GameFontHighlightSmall")
            l.guide:SetScript("OnClick", function(self) if self.auClic then self.auClic() end end)
            l.guide:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetText(self:GetText() or "", 1, 0.82, 0)
                if self.aide then GameTooltip:AddLine(self.aide, 1, 1, 1, true) end
                GameTooltip:Show()
            end)
            l.guide:SetScript("OnLeave", function() GameTooltip:Hide() end)
        end
        local g = options.guider
        local ici = NS.guidage.EstActif and NS.guidage.EstActif(g.type, g.params)
        l.guide:SetText(ici and L.GUIDE_STOP or L.GUIDE_START)
        l.guide:SetWidth(math.max(56, math.ceil((l.guide:GetFontString() and l.guide:GetFontString():GetStringWidth() or 40) + 20)))
        l.guide.aide = (g.aide and (g.aide .. "\n\n") or "") .. L.GUIDE_HELP
        l.guide.auClic = function()
            if ici then NS.guidage.Basculer(false) else NS.guidage.Lancer(g.type, g.params) end
            suivi.Rendre()
        end
        l.guide:Show()
    elseif l.guide then
        l.guide:Hide()
    end
    local largeurGuide = (options.guider and l.guide and l.guide:IsShown()) and (l.guide:GetWidth() + 4) or 0
    l.droite:SetText(options.droite or "")
    if options.droite then
        local cd = options.couleurDroite or { 0.8, 0.8, 0.8 }
        l.droite:SetTextColor(cd[1], cd[2], cd[3])
    end
    if options.droite or options.etoile then
        -- Place reservee a droite (pourcentage, etoile) ; le texte s'arrete
        -- avant. Les positions verticales sont fixees apres la police.
        -- La place exacte de ce qui est a droite (etat, longue-vue) : le
        -- texte ne passe jamais dessous.
        local place = 40 + largeurGuide
        if options.droite and l.droite.GetStringWidth then
            local ok, w = pcall(l.droite.GetStringWidth, l.droite)
            if ok and tonumber(w) then
                place = math.max(place, math.ceil(w) + 8 + largeurGuide + ((options.voir and not options.pion) and 24 or 0))
            end
        end
        l.texte:SetPoint("TOPRIGHT", l, "TOPRIGHT", -place, 0)
    elseif options.don then
        l.texte:SetPoint("TOPRIGHT", l.don, "TOPLEFT", -4, -1)
    elseif largeurGuide > 0 then
        l.texte:SetPoint("TOPRIGHT", l, "TOPRIGHT", -largeurGuide, 0)
    elseif options.pion or options.margeDroite then
        l.texte:SetPoint("TOPRIGHT", l, "TOPRIGHT", -(options.margeDroite or 22), 0)
    else
        l.texte:SetPoint("TOPRIGHT", l, "TOPRIGHT", 0, 0)
    end
    l.filet:SetShown(options.filet == true)
    l.texte:SetFontObject(options.police or Police("ObjectiveTrackerLineFont", "GameFontHighlightSmall"))
    -- Taille reglable dans Parametres, deux niveaux seulement : le titre
    -- d'un bloc (zone, section) au-dessus, tout le reste (titres de quete,
    -- objectifs, details, pourcentage) a la taille reglee.
    TailleSuivi(l.texte, options.zone)
    TailleSuivi(l.droite)
    -- Tout ce qui borde la premiere ligne (rond, marque, pourcentage,
    -- etoile) est centre sur elle, quelle que soit la taille de police.
    local _, tailleLigne = l.texte:GetFont()
    local milieu = -math.floor((tonumber(tailleLigne) or 12) / 2 + 0.5)
    if l.rond and l.rond:IsShown() then
        l.rond:ClearAllPoints()
        l.rond:SetPoint("CENTER", l, "TOPLEFT", 10, milieu - 1)
    end
    if l.marque:IsShown() then
        l.marque:ClearAllPoints()
        l.marque:SetPoint("CENTER", l, "TOPLEFT", options.marqueTexture and 7 or 10, milieu)
    end
    l.droite:ClearAllPoints()
    l.droite:SetPoint("RIGHT", l, "TOPRIGHT", -largeurGuide + (options.etoile and -18 or ((options.voir and not options.pion) and -24 or 0)), milieu)
    if l.guide and l.guide:IsShown() then
        l.guide:ClearAllPoints()
        l.guide:SetPoint("RIGHT", l, "TOPRIGHT", 0, milieu)
    end
    if options.etoile then
        l.etoile:ClearAllPoints()
        l.etoile:SetPoint("RIGHT", l, "TOPRIGHT", 0, milieu - 1)
    end
    if options.droite or options.etoile then
        -- Ce qui est a droite, dans sa police finale : l'etat, puis l'etoile
        -- ou la longue-vue. Le texte s'arrete avant, jamais dessous.
        local large = (options.droite and ((l.droite:GetStringWidth() or 0) + 8) or 0) + (options.etoile and 18 or 0)
            + ((options.voir and not options.pion and not options.etoile) and 24 or 0) + largeurGuide
        l.texte:SetPoint("TOPRIGHT", l, "TOPRIGHT", -math.ceil(large), 0)
    end
    -- Titres sur une seule ligne, tronques ; le reste peut passer a la ligne.
    l.texte:SetWordWrap(not options.uneLigne)
    if l.texte.SetMaxLines then l.texte:SetMaxLines(options.uneLigne and 1 or 0) end
    l.texte:SetText(texte)
    local c = options.couleur or { 0.8, 0.8, 0.8 }
    l.texte:SetTextColor(c[1], c[2], c[3])
    local hauteur = math.max(12, (l.texte:GetStringHeight() or 12))
    l:SetHeight(hauteur)
    l:SetScript("OnClick", NS.lien and NS.lien.Envelopper(options.auClic) or options.auClic)
    -- Double clic : l'element s'ouvre dans la fenetre de QuestCore (une
    -- quete sur sa fiche, une zone sur ses quetes en cours). Les deux clics
    -- simples qui le precedent s'annulent (deplier puis replier).
    local double = options.auDoubleClic
    if not double and options.idQuete and NS.fenetre and NS.fenetre.OuvrirQuete then
        local idD = options.idQuete
        double = function() NS.fenetre.OuvrirQuete(NS.ClePersonnage(), idD) end
    elseif not double and options.zone and NS.fenetre and NS.fenetre.OuvrirPage then
        double = function() NS.fenetre.OuvrirPage("quetes") end
    end
    l:SetScript("OnDoubleClick", double)
    l:EnableMouse(options.auClic ~= nil or double ~= nil)
    -- Manette : de titre de quete en titre de quete (et les zones, pour les
    -- deplier) ; seuls les titres de quete s'allument.
    l.pasPilote = not (options.titre or options.zone)
    local hl = l:GetHighlightTexture()
    if hl then hl:SetAlpha(options.titre and 1 or 0) end
    if options.auClic then
        l:SetScript("OnEnter", function(self)
            self.texte:SetTextColor(1, 1, 1)
            if options.survol then
                -- Toujours au meme endroit : contre le haut du suivi, du cote
                -- choisi (la suite place l'infobulle).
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
        -- Une ligne qui explique au survol (sans clic).
        l:EnableMouse(true)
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

-- Nom court d'un de mes personnages, a la couleur exacte de sa classe (comme
-- partout dans la suite) ; sans classe connue, le nom tel quel.
local function NomDePersoEnClasse(cle, fiche)
    local nom = NS.NomCourt(cle)
    local couleurs = _G.RAID_CLASS_COLORS
    if not couleurs then return nom end
    -- Jeton de classe ("HUNTER") : note tel quel, ou nom traduit (CraftCore).
    local function Jeton(f)
        if type(f) ~= "table" then return nil end
        if type(f.jetonClasse) == "string" and couleurs[f.jetonClasse] then return f.jetonClasse end
        local c = f.classe
        if type(c) ~= "string" then return nil end
        if couleurs[c] then return c end
        for _, noms in ipairs({ _G.LOCALIZED_CLASS_NAMES_MALE, _G.LOCALIZED_CLASS_NAMES_FEMALE }) do
            for j, n in pairs(type(noms) == "table" and noms or {}) do if n == c then return j end end
        end
        return nil
    end
    local d = _G.QuestCoreDB
    local jeton = Jeton(fiche) or Jeton(type(d) == "table" and type(d.persos) == "table" and d.persos[cle] or nil)
    local c = jeton and couleurs[jeton]
    if not c then return nom end
    return string.format("|cff%02x%02x%02x%s|r", math.floor(c.r * 255), math.floor(c.g * 255), math.floor(c.b * 255), nom)
end

-- Qui d'autre detient un objet : "Thrall en a 7".
local function AutresDetenteurs(objet, moi)
    if not NS.ref.StocksDisponibles() then return nil end
    local morceaux = {}
    for cle, fiche in pairs(_G.CraftCoreDB.personnages) do
        if cle ~= moi.cle and type(fiche) == "table"
            and (not fiche.faction or not moi.faction or fiche.faction == moi.faction) then
            local sacs, banque = NS.ref.Detenu(cle, objet)
            if sacs + banque > 0 then table.insert(morceaux, NomDePersoEnClasse(cle, fiche) .. " " .. (sacs + banque)) end
        end
    end
    if #morceaux == 0 or not NS.ref.Envoyable(objet) then return nil end
    table.sort(morceaux)
    return string.format(L.TRACK_OTHERS, table.concat(morceaux, ", "))
end

-- ---------------------------------------------------------------------------
-- Rendu
-- ---------------------------------------------------------------------------

-- Avancement d'une quete en cours : la part des objectifs remplie (objets,
-- creatures...), en pourcentage. nil si la quete n'a rien a compter.
-- Les metiers du personnage (nom en minuscules, rang), relus au plus une
-- fois par seconde : un objectif « Atteindre une competence de 20 en
-- herboristerie » se lit sur le vrai rang du metier.
local metiersLus, metiersQuand = {}, -10
local function RangsDeMetiers()
    local t = (GetTime and GetTime()) or 0
    if t - metiersQuand < 1 then return metiersLus end
    metiersQuand, metiersLus = t, {}
    -- D'abord la fenetre des competences du jeu : le rang exact (16 / 75).
    local nb, info = NS.Lecture("GetNumSkillLines"), NS.Lecture("GetSkillLineInfo")
    if nb and info then
        local okN, n = pcall(nb)
        for i = 1, (okN and tonumber(n) or 0) do
            local okI, nom, entete, _, rang = pcall(info, i)
            if okI and not entete and type(nom) == "string" and nom ~= "" and tonumber(rang) then
                table.insert(metiersLus, { nom = nom:lower(), rang = tonumber(rang) })
            end
        end
    end
    local dejaLus = {}
    for _, m in ipairs(metiersLus) do dejaLus[m.nom] = true end
    local CM = NS.classeMetiers
    local ok, liste = pcall(CM and CM.Metiers or function() return {} end)
    for _, m in ipairs(ok and type(liste) == "table" and liste or {}) do
        if type(m.nom) == "string" and m.nom ~= "" and not m.nom:find("^#") and not dejaLus[m.nom:lower()] then
            table.insert(metiersLus, { nom = m.nom:lower(), rang = tonumber(m.rang) or 0 })
        end
    end
    return metiersLus
end
local function ObjectifDeMetier(texte)
    if type(texte) ~= "string" or texte == "" then return nil end
    local bas = texte:lower()
    for _, m in ipairs(RangsDeMetiers()) do
        if bas:find(m.nom, 1, true) then
            local but
            for chiffre in string.gmatch(bas, "%d+") do
                local x = tonumber(chiffre)
                if x and x > 1 then but = x end
            end
            if but then return math.min(m.rang, but), but end
        end
    end
    return nil
end

-- Le texte d'un objectif tel qu'affiche : un objectif de metier (que le jeu
-- donne sans compte) porte son rang, « ... herboristerie : 16/20 ».
local function TexteObjectif(o)
    local texte = tostring(o and o.texte or "")
    if texte:find("%d+%s*/%s*%d+") then return texte end
    local rang, but = ObjectifDeMetier(texte)
    if rang then return texte .. " : " .. rang .. "/" .. but end
    return texte
end
suivi.TexteObjectif = TexteObjectif
suivi.ObjectifDeMetier = ObjectifDeMetier

-- Un point gagne dans un metier : comme pour un objectif de quete, le jeu
-- dit au centre de l'ecran ou on en est (« ... herboristerie : 17/20 »).
do
    local avantRangs
    local f = CreateFrame("Frame")
    pcall(f.RegisterEvent, f, "SKILL_LINES_CHANGED")
    pcall(f.RegisterEvent, f, "PLAYER_ENTERING_WORLD")
    f:SetScript("OnEvent", function()
        metiersQuand = -10
        local rangs = {}
        for _, m in ipairs(RangsDeMetiers()) do rangs[m.nom] = m.rang end
        local precedents = avantRangs
        avantRangs = rangs
        if not precedents then return end
        local cle = NS.ClePersonnage()
        local moi = cle and NS.base and NS.base.Perso and NS.base.Perso(cle)
        for _, q in pairs(moi and moi.quetes or {}) do
            if type(q) == "table" and q.complete ~= true then
                for _, o in ipairs(q.objectifs or {}) do
                    local bas = type(o.texte) == "string" and o.texte:lower() or ""
                    for nom, rang in pairs(rangs) do
                        if precedents[nom] and rang > precedents[nom] and bas:find(nom, 1, true) then
                            local texte = TexteObjectif(o)
                            local ui = _G.UIErrorsFrame
                            if texte ~= "" and ui and ui.AddMessage then pcall(ui.AddMessage, ui, texte, 1, 0.82, 0) end
                        end
                    end
                end
            end
        end
    end)
end

local function Avancement(q)
    local fait, total = 0, 0
    for _, o in ipairs(q.objectifs or {}) do
        local n, requis = tonumber(o.n) or 0, tonumber(o.requis) or 0
        local rangM, butM = ObjectifDeMetier(o.texte)
        if rangM then n, requis = rangM, butM end
        -- Un objectif pas fini dont le compte se dit plein (le jeu donne
        -- parfois le rang atteint contre 1, ex. Camping 101 : « Atteindre 20
        -- en minage » a 13/1) : le vrai but est le nombre du texte.
        if not rangM and requis > 0 and n >= requis and not o.fait then
            local but
            for chiffre in string.gmatch(o.texte or "", "%d+") do
                local x = tonumber(chiffre)
                if x and x > n then but = x break end
            end
            if but then requis = but else n = 0 end
        end
        if requis > 0 then
            fait = fait + math.min(n, requis)
            total = total + requis
        else
            total = total + 1
            if o.fait then fait = fait + 1 end
        end
    end
    if total == 0 then return nil end
    -- 100 % seulement quand le jeu dit la quete terminee (a rendre).
    local pct = math.floor(100 * fait / total)
    if q.complete ~= true then pct = math.min(99, pct) end
    return pct
end
suivi.Avancement = Avancement

-- Tris du suivi, dans l'ordre du bouton.
TRIS = { difficulte = 1, xpPlus = 2, xpMoins = 3, orPlus = 4, orMoins = 5 }
local ORDRE_TRIS = { "difficulte", "xpPlus", "xpMoins", "orPlus", "orMoins" }

-- Rang de difficulte d'une quete, d'apres la couleur du jeu : 0 grise,
-- 1 verte, 2 jaune, 3 orange, 4 rouge.
Difficulte = function(niveau, niveauPerso)
    local r, g = NS.ref.CouleurDeNiveau(niveau or 0, niveauPerso)
    if r == 0.5 and g == 0.5 then return 0 end
    if r < 0.5 then return 1 end
    if g >= 0.9 then return 2 end
    if g >= 0.4 then return 3 end
    return 4
end

-- Le client donne les noms de zone en deux langues : "Sombrivage (Darkshore)".
-- Dans le suivi, seul le premier nom est garde.
local function NomDeZoneCourt(nom)
    if type(nom) ~= "string" then return nom end
    return (nom:gsub("%s*%([^()]*%)$", ""))
end
-- "Laird (Sombrivage (Darkshore))" -> "Laird (Sombrivage)".
local function SansSecondNom(texte)
    if type(texte) ~= "string" then return texte end
    return (texte:gsub("%s*%([^()]*%)%)$", ")"))
end

-- Une quete : son titre (icone du jeu, niveau, avancement), puis ses objectifs.
-- Favoris : les quetes qu'on se fixe (seul ou a plusieurs), par personnage.
-- Une quete rendue ou abandonnee sort des favoris.
local function Favoris()
    local cle = NS.ClePersonnage()
    local p = cle and NS.base.Perso(cle)
    if not p then return {} end
    p.favoris = type(p.favoris) == "table" and p.favoris or {}
    for id in pairs(p.favoris) do
        if not (p.quetes and p.quetes[id]) then p.favoris[id] = nil end
    end
    return p.favoris
end
suivi.ListeFavoris = Favoris

function suivi.Favori(id) return Favoris()[id] == true end

-- Rafraichissement du trajet (carte, filigrane, suivi) : differe d'une image
-- et regroupe, jamais au milieu d'un clic ou d'un releve.
local rafraichirPrevu = false
local function RafraichirTrajet()
    if NS.carte then NS.carte.Invalider() end
    local S = NS.suite or _G.CoreSuite
    if S and S.Invalider then S.Invalider() end
    if rafraichirPrevu then return end
    rafraichirPrevu = true
    local function Faire()
        rafraichirPrevu = false
        if NS.pageCarte and NS.pageCarte.EnFiligrane and NS.pageCarte.EnFiligrane() then pcall(NS.pageCarte.Rendre)
        elseif NS.fenetre and NS.fenetre.Visible() and NS.fenetre.Page() == "carte" then pcall(NS.fenetre.Rendre) end
        if suivi.Rendre then pcall(suivi.Rendre) end
    end
    local apres = _G.C_Timer and _G.C_Timer.After
    if apres then apres(0, Faire) else Faire() end
end
suivi.RafraichirTrajet = RafraichirTrajet

-- Question Oui / Non propre a QuestCore (plus de StaticPopup systeme) : une
-- seule a l'ecran, les suivantes attendent leur tour ; la reponse est
-- traitee a l'image suivante.
local question, enAttente = nil, {}
local function MontrerQuestion() end
local function Repondre(oui)
    if NS.Trace then NS.Trace("reponse : " .. (oui and "oui" or "non")) end
    local q = question and question.courante
    local coche = question and question.case and question.case:IsShown() and question.case:GetChecked() and true or false
    if question then question.courante = nil question:Hide() end
    local function Suite()
        if q and q.surCase then pcall(q.surCase, coche) end
        if q and oui and q.oui then pcall(q.oui) end
        if #enAttente > 0 then MontrerQuestion(table.remove(enAttente, 1)) end
    end
    local apres = _G.C_Timer and _G.C_Timer.After
    if apres then apres(0, Suite) else Suite() end
end
MontrerQuestion = function(q)
    if NS.Trace then NS.Trace("question : " .. tostring(q.texte)) end
    if not question then
        local ok, f = pcall(CreateFrame, "Frame", "QuestCoreQuestion", UIParent, "BackdropTemplate")
        question = ok and f or CreateFrame("Frame", "QuestCoreQuestion", UIParent)
        if question.SetBackdrop then
            question:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8",
                edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
                insets = { left = 3, right = 3, top = 3, bottom = 3 } })
            question:SetBackdropColor(0.09, 0.09, 0.09, 0.92)
            question:SetBackdropBorderColor(0.75, 0.6, 0.35, 1)
        end
        question:SetFrameStrata("FULLSCREEN_DIALOG")
        if question.SetToplevel then question:SetToplevel(true) end
        question:HookScript("OnShow", function(self) self:Raise() end)
        question:SetClampedToScreen(true)
        question:SetPoint("TOP", UIParent, "TOP", 0, -190)
        question:SetWidth(380)
        question:EnableMouse(true)
        question.texte = question:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        question.texte:SetPoint("TOPLEFT", question, "TOPLEFT", 14, -12)
        question.texte:SetPoint("TOPRIGHT", question, "TOPRIGHT", -14, -12)
        question.texte:SetJustifyH("CENTER")
        local function Bouton(libelle, oui, cote)
            local okB, b = pcall(CreateFrame, "Button", nil, question, "UIPanelButtonTemplate")
            b = okB and b or CreateFrame("Button", nil, question)
            b:SetSize(110, 22)
            b:SetText(libelle)
            b:SetPoint("BOTTOM", question, "BOTTOM", cote * 62, 10)
            b:SetScript("OnClick", function() Repondre(oui) end)
            return b
        end
        question.oui = Bouton(_G.YES or "Oui", true, -1)
        question.non = Bouton(_G.NO or "Non", false, 1)
        -- La case « Ne plus afficher ce message » (rappels), au-dessus des boutons.
        local okC, c = pcall(CreateFrame, "CheckButton", "QuestCoreQuestionCase", question, "UICheckButtonTemplate")
        if okC and c then
            c:SetSize(24, 24)
            c:SetPoint("BOTTOMLEFT", question, "BOTTOMLEFT", 14, 38)
            c.libelle = _G.QuestCoreQuestionCaseText or c.text
            if not c.libelle then
                c.libelle = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                c.libelle:SetPoint("LEFT", c, "RIGHT", 2, 0)
            end
            c:Hide()
            question.case = c
        end
        -- A la manette : A pour Oui, B pour Non, tant que la question est la.
        if question.EnableGamePadButton then
            question:SetScript("OnGamePadButtonDown", function(_, bouton)
                if bouton == "PAD1" then Repondre(true) elseif bouton == "PAD2" then Repondre(false) end
            end)
            question:SetScript("OnShow", function(self) if not (InCombatLockdown and InCombatLockdown()) then pcall(self.EnableGamePadButton, self, true) end end)
            question:SetScript("OnHide", function(self) if not (InCombatLockdown and InCombatLockdown()) then pcall(self.EnableGamePadButton, self, false) end end)
        end
        question:Hide()
    end
    -- Avec une manette : la touche sur chaque bouton.
    local manette = _G.C_GamePad and _G.C_GamePad.IsEnabled and select(2, pcall(_G.C_GamePad.IsEnabled)) == true
    -- Les icones A et B du jeu (celles de la manette choisie dans les options).
    local function Touche(t)
        if not (manette and NS.manette and NS.manette.Glyphe) then return "" end
        local ok, g = pcall(NS.manette.Glyphe, t, 13)
        return ok and g and (g .. " ") or ""
    end
    -- Libelles au choix (Arreter / Continuer...), ou un seul bouton (OK).
    question.oui:SetText(Touche("PAD1") .. (q.libOui or _G.YES or "Oui"))
    question.non:SetText(Touche("PAD2") .. (q.libNon or _G.NO or "Non"))
    question.oui:ClearAllPoints()
    if q.seul then
        question.non:Hide()
        question.oui:SetPoint("BOTTOM", question, "BOTTOM", 0, 10)
    else
        question.non:Show()
        question.oui:SetPoint("BOTTOM", question, "BOTTOM", -62, 10)
    end
    local larg = math.max(110, math.max(question.oui:GetFontString() and question.oui:GetFontString():GetStringWidth() or 0,
        question.non:GetFontString() and question.non:GetFontString():GetStringWidth() or 0) + 24)
    question.oui:SetWidth(larg)
    question.non:SetWidth(larg)
    if not q.seul then
        question.oui:ClearAllPoints()
        question.oui:SetPoint("BOTTOMRIGHT", question, "BOTTOM", -4, 10)
        question.non:ClearAllPoints()
        question.non:SetPoint("BOTTOMLEFT", question, "BOTTOM", 4, 10)
    end
    question:SetWidth(q.large and 460 or 380)
    question.courante = q
    question.texte:SetText(q.texte)
    local bas = 52
    if question.case then
        if q.case then
            question.case:SetChecked(false)
            question.case.libelle:SetText(q.case)
            question.case:Show()
            bas = bas + 28
        else
            question.case:Hide()
        end
    end
    question:SetHeight(math.max(70, (question.texte:GetStringHeight() or 30) + bas))
    question:Show()
end
local function Demander(texte, oui, options)
    local q = { texte = texte, oui = oui }
    for k, v in pairs(type(options) == "table" and options or {}) do q[k] = v end
    if question and question.courante then
        table.insert(enAttente, q)
    else
        MontrerQuestion(q)
    end
end
suivi.Demander = Demander
-- Un message a lire (un seul bouton OK), avec au besoin la case « Ne plus
-- afficher ce message » : surCase(coche) dit si elle a ete cochee.
function suivi.Informer(texte, case, surCase)
    Demander(texte, nil, { seul = true, libOui = _G.OKAY or "OK", case = case, surCase = surCase })
end

function suivi.PoserFavori(id, oui)
    Favoris()[id] = oui and true or nil
    if NS.groupe and NS.groupe.EnvoyerFavoris then pcall(NS.groupe.EnvoyerFavoris) end
    suivi.Rendre()
end

-- Ce qu'une ligne de quete dit des donjons : quete de donjon, ou objectifs
-- qui ne se font que dans un donjon (Core/Donjons.lua). nil sinon.
local function TexteDonjon(id)
    return NS.donjons and NS.donjons.TexteDonjon and NS.donjons.TexteDonjon(id) or nil
end

-- Longue-vue : la quete sur la carte de QuestCore (objectifs, rendu ou
-- donneur), sans fleche de guidage.
local function VoirSurCarte(id, moi)
    local ok, points = pcall(NS.carte.PointsPour, id, moi)
    -- D'abord un lieu sur la carte ou l'on est, puis dans la zone de la
    -- quete, puis n'importe ou dehors ; sinon un lieu de donjon (son entree).
    local ici = NS.Appeler(NS.Lecture("C_Map.GetBestMapForUnit"), "player")
    local zoneQ = tonumber(NS.ref.Lire("QuestDB", id, "zoneOrSort"))
    local carteQ = zoneQ and zoneQ > 0 and NS.carte.CarteDeZone(zoneQ)
    local liste = ok and points or {}
    local pt
    for _, cible in ipairs({ ici, carteQ, true }) do
        for _, p in ipairs(liste) do
            if p.carte and not NS.carte.EstInstance(p.carte) and (cible == true or p.carte == cible) then pt = p break end
        end
        if pt then break end
    end
    pt = pt or liste[1]
    if pt and pt.carte and NS.pageCarte and NS.pageCarte.MontrerQuete then
        NS.pageCarte.MontrerQuete(id, pt.carte, pt.x, pt.y, NS.ref.NomDeQuete(id, moi), pt.quoi, true, pt.genre, true)
    end
    if NS.fenetre and NS.fenetre.OuvrirCarte then NS.fenetre.OuvrirCarte() end
end

local function RendreQuete(moi, quetes, id, index, y, prefixe)
    local s = Reglages()
    local q = quetes[id]
    -- Quete sortie du journal entre deux rafraichissements : rien a montrer,
    -- et surtout pas d'arret du reste du suivi.
    if not q then return index, y end
    local replieQ = s.depliees[id] ~= true
    local r, g, b = NS.ref.CouleurDeNiveau(q.niveau, moi.niveau)
    local idQuete = id
    local pourcent = (q.complete ~= true and q.complete ~= -1) and Avancement(q) or nil
    local yDebut = y
    local ligneRendu, avecRecompense, yApresTitre, yFinMoi
    index = index + 1
    -- Quete qui se fait dans une instance : l'icone de donjon devant son niveau.
    local donjonQ = TexteDonjon(id) and (NS.ref.IconeDonjon() .. " ") or ""
    y = Poser(index, y, (prefixe or "") .. donjonQ .. string.format("|cff%02x%02x%02x[%d]|r %s", math.floor(r * 255),
        math.floor(g * 255), math.floor(b * 255), q.niveau or 0, q.titre or ("#" .. id)), { uneLigne = true,
        police = Police("ObjectiveTrackerHeaderFont", "GameFontNormal"), couleur = { 1, 0.82, 0 }, titre = true,
        marque = (q.complete == true) and true or (q.complete == -1 and -1 or false), idQuete = id,
        droite = pourcent and (pourcent .. " %") or nil,
        survol = function(tt)
            NS.ref.InfobulleDeQuete(tt, q, idQuete, moi)
            -- Pendant un guidage : comment ajouter ce rendu a l'itineraire.
            local G = NS.guidage
            if q.complete == true and G and G.Objectif and G.Objectif() and not G.DansLObjectif(idQuete) then
                tt:AddLine(" ")
                tt:AddLine(G.EstDetour(idQuete) and L.ROUTE_DETOUR_IN or L.ROUTE_DETOUR_TIP, 0.31, 0.82, 0.41, true)
                tt:Show()
            end
        end,
        couleurDroite = pourcent and (pourcent >= 100 and { 0.31, 0.82, 0.41 } or { 0.8, 0.8, 0.8 }) or nil,
        auClic = function(_, bouton)
            if bouton == "RightButton" then
                NS.fenetre.OuvrirQuete(moi.cle, idQuete)
            else
                s.depliees[idQuete] = not s.depliees[idQuete] or nil
                suivi.Rendre()
            end
        end })
    yApresTitre = y
    if not replieQ then
        -- Petite carte (itineraire) et longue-vue (voir sur la carte) :
        -- toujours sur la premiere ligne sous le titre, a droite, pour
        -- toutes les quetes.
        local icones = moi.cle == NS.ClePersonnage() and q.complete ~= -1
        local ongletSel = icones and OngletDeSelection()
        local choisiesQ = ongletSel and Selection(ongletSel)
        local pionQ = choisiesQ and { actif = choisiesQ[idQuete] == true, afaire = q.complete ~= true, auClic = function()
            choisiesQ[idQuete] = not choisiesQ[idQuete] or nil
            suivi.Rendre()
        end } or nil
        -- Un guidage en cours et une quete a rendre qui n'en fait pas partie :
        -- la petite carte l'ajoute a l'itineraire (detour), ou l'en retire.
        local G = NS.guidage
        if icones and q.complete == true and G and G.Objectif and G.Objectif() and not G.DansLObjectif(idQuete) then
            pionQ = { actif = G.EstDetour(idQuete), afaire = false, aide = L.ROUTE_DETOUR_HELP, auClic = function()
                G.BasculerDetour(idQuete)
            end }
        end
        local voirQ = icones and function() VoirSurCarte(idQuete, moi) end or nil
        -- Recompense (XP et or) en premier ; le survol garde le detail complet.
        local resume = NS.ref.ResumeRecompenses(q)
        if resume then
            index = index + 1
            y = Poser(index, y, string.format(L.REWARD_LINE, resume), { retrait = 22, couleur = { 1, 0.82, 0 },
                police = "GameFontNormalSmall", uneLigne = true,
                pion = pionQ, voir = voirQ, margeDroite = icones and 42 or nil })
            avecRecompense = true
            pionQ, voirQ = nil, nil
        end
        if q.complete == true then
            local receveurs = NS.ref.Receveurs(id)
            index = index + 1
            y = Poser(index, y, receveurs[1] and string.format(NS.ref.RenduAUnObjet(id) and L.TRACK_FIND_OBJECT or L.TRACK_TURN_IN, SansSecondNom(receveurs[1]))
                or L.DONE, { retrait = 22, couleur = { 0.31, 0.82, 0.41 },
                pion = pionQ, voir = voirQ, margeDroite = pionQ and 42 or nil })
        elseif q.complete == -1 then
            index = index + 1
            y = Poser(index, y, L.FAILED, { retrait = 22, couleur = { 0.9, 0.3, 0.3 } })
        else
            local objets = NS.ref.ObjetsRequis(moi, id)
            local rangObjet = 0
            local objetParRang = {}
            -- Mode groupe : les membres du groupe qui ont la meme quete (et
            -- QuestCore), sous nos objectifs.
            local membres = NS.groupe and NS.groupe.Membres(id) or {}
            for rang, o in ipairs(q.objectifs or {}) do
                index = index + 1
                local premiere = rang == 1 and pionQ ~= nil
                y = Poser(index, y, "- " .. TexteObjectif(o), { retrait = 22,
                    couleur = o.fait and { 0.5, 0.5, 0.5 } or { 0.85, 0.85, 0.85 },
                    margeDroite = premiere and 42 or nil,
                    pion = premiere and pionQ or nil, voir = premiere and voirQ or nil })
                if o.type == "item" then
                    rangObjet = rangObjet + 1
                    local requis = objets[rangObjet]
                    objetParRang[rang] = requis and requis.objet
                    -- Quete de classe, de metier ou remarquable : d'ou vient l'objet.
                    local X = NS.explications
                    local source = requis and not o.fait and X and X.Concernee(id) and X.SourceDObjet(requis.objet)
                    if source then
                        index = index + 1
                        y = Poser(index, y, source, { retrait = 32, couleur = { 0.7, 0.7, 0.7 },
                            police = "GameFontNormalSmall", uneLigne = true })
                    end
                    local autres = requis and not o.fait and AutresDetenteurs(requis.objet, moi)
                    if autres then
                        index = index + 1
                        y = Poser(index, y, autres, { retrait = 32, couleur = { 1, 0.82, 0 },
                            police = "GameFontNormalSmall" })
                    end
                end
            end
            -- Ou ca se fait : qui laisse les objets, ou sont les creatures ;
            -- sans objectif localise, qui reprend la quete.
            -- Une quete de donjon le dit en clair : elle se fait a l'interieur.
            local dQ = NS.donjons and NS.donjons.DeQuete and NS.donjons.DeQuete(id)
            local texteQ = TexteDonjon(id)
            if texteQ then
                index = index + 1
                y = Poser(index, y, texteQ, { retrait = 22,
                    couleur = { 1, 0.82, 0 }, police = "GameFontNormalSmall", uneLigne = true })
            end
            local ou, parQui = NS.ref.OuSeFait(id)
            if ou and not dQ then
                index = index + 1
                y = Poser(index, y, string.format(parQui and L.TRACK_SEE or L.TRACK_WHERE, ou), { retrait = 22,
                    couleur = { 1, 0.82, 0 }, police = "GameFontNormalSmall" })
            end
            -- Le groupe : sous nos objectifs, un mini filet, puis chacun avec
            -- son nom (couleur de sa classe) et ou il en est.
            yFinMoi = y
            for rangM, m in ipairs(membres) do
                -- Son nom, et ou il en est en tout (comme notre pourcentage).
                local fait, total = 0, 0
                for _, ob in ipairs(m.objs or {}) do
                    if ob.r > 0 then fait = fait + math.min(ob.n, ob.r) total = total + ob.r end
                end
                local nomEtPart = NomDeMembre(m.nom)
                if m.etat ~= 1 and total > 0 then
                    nomEtPart = nomEtPart .. "  |cffbbbbbb" .. math.floor(fait * 100 / total) .. " %|r"
                end
                index = index + 1
                y = Poser(index, y, nomEtPart, { retrait = 22, police = "GameFontNormalSmall", uneLigne = true, miniFilet = rangM == 1 })
                if m.etat == 1 then
                    index = index + 1
                    y = Poser(index, y, L.DONE, { retrait = 32, couleur = { 0.31, 0.82, 0.41 },
                        police = "GameFontNormalSmall" })
                else
                    for rang, o in ipairs(q.objectifs or {}) do
                        local ob = m.objs[rang]
                        if ob then
                            local fini = ob.r > 0 and ob.n >= ob.r
                            -- Il lui en manque et j'en ai en trop (en gardant
                            -- ce qu'il me faut) : bouton Donner, sur mon perso.
                            local don
                            local objet = objetParRang[rang]
                            -- Groupe simule (mode developpeur) : apercu du bouton
                            -- sur chaque objectif qui lui manque.
                            local simule = NS.groupe.Simule and NS.groupe.Simule(m.nom)
                            if not fini and simule and NS.don then
                                -- Apercu : un objectif sur deux en don complet, l'autre partiel.
                                local nom, n = m.nom, ob.r - ob.n
                                local complet = rang % 2 == 1
                                if not complet and n > 1 then n = math.ceil(n / 2) end
                                don = { texte = string.format(L.GIVE, n), aide = L.GIVE_SIMULATED, complet = complet,
                                    auClic = function() NS.don.Donner(nom, objet or 0, n) end }
                            elseif not fini and objet and NS.don and moi.cle == NS.ClePersonnage() then
                                local manque = ob.r - ob.n
                                local n = math.min(manque, NS.don.EnTrop(objet, tonumber(o.requis) or 0))
                                if n > 0 then
                                    local nom, quantite = m.nom, n
                                    local nomObjet = (NS.Appeler(_G.GetItemInfo, objet)) or ""
                                    don = { texte = string.format(L.GIVE, n), complet = n >= manque,
                                        aide = string.format(L.GIVE_TIP, nom, n, nomObjet),
                                        auClic = function() NS.don.Donner(nom, objet, quantite) end }
                                end
                            end
                            index = index + 1
                            y = Poser(index, y, "- " .. NS.groupe.TexteAvec(o.texte, ob), { retrait = 32,
                                couleur = fini and { 0.5, 0.5, 0.5 } or { 0.85, 0.85, 0.85 },
                                police = "GameFontNormalSmall", don = don })
                        end
                    end
                end
            end
        end
    end
    -- Place du bloc, pour le faire clignoter s'il vient d'avancer.
    cadre.blocs = cadre.blocs or {}
    cadre.blocs[id] = { haut = yDebut, bas = y + 2 }
    return index, y + 6
end

-- ---------------------------------------------------------------------------
-- Vue d'un membre du groupe : ses quetes et ou il en est (ce qu'il envoie).
-- Titres et objectifs : ceux qu'il envoie ; a defaut, les miens ou la base.
-- ---------------------------------------------------------------------------

-- Une quete d'un membre : titre, pourcentage, objectifs avec ses comptes.
-- ---------------------------------------------------------------------------
-- Suites de quetes : une quete d'une suite se montre avec toute sa suite.
-- Avant elle, celles deja faites (en vert, rond vert) ; elle, en entier ;
-- apres, celles qui restent, en gris. Un trait vertical relie leurs ronds.
-- Valable pour toutes les suites connues de la base (donjon ou non).
-- ---------------------------------------------------------------------------

local dejaRendues = {}
local traitsPoses = 0
-- Un trait fin, de la couleur de l'anneau dore, accroche au rond d'une
-- quete et au rond de la suivante : centre au pixel, d'un bord a l'autre.
local function Trait(ligneA, ligneB)
    local corps = cadre.corps
    local a = (ligneA.rond and ligneA.rond:IsShown() and ligneA.rond) or ligneA.marque
    local b = (ligneB.rond and ligneB.rond:IsShown() and ligneB.rond) or ligneB.marque
    if not (a and b) then return end
    corps.traits = corps.traits or {}
    traitsPoses = traitsPoses + 1
    local t = corps.traits[traitsPoses]
    if not t then
        t = corps:CreateTexture(nil, "BACKGROUND")
        t:SetColorTexture(0.8, 0.65, 0.3, 0.7)
        corps.traits[traitsPoses] = t
    end
    t:ClearAllPoints()
    t:SetWidth(1)
    t:SetPoint("TOP", a, "BOTTOM", 0, 3)
    t:SetPoint("BOTTOM", b, "TOP", 0, -3)
    t:Show()
end

local function RendueSelonLeJeu(moi, c)
    if NS.parcours and NS.parcours.RendueSelonLeJeu then return NS.parcours.RendueSelonLeJeu(moi, c) end
    return moi and moi.faites and moi.faites[c] and true or false
end

-- La suite est deja confrontee au jeu (parcours.Suite) ; ici, la quete
-- demandee doit encore y etre.
local function Chaine(moi, id)
    if not (NS.parcours and NS.parcours.Suite) then return nil end
    local ok, liste = pcall(NS.parcours.Suite, moi, id)
    if not ok or type(liste) ~= "table" or #liste < 2 then return nil end
    for _, c in ipairs(liste) do if c == id then return liste end end
    return nil
end

-- La quete qui suit une quete rendue dans sa suite, si elle n'est pas
-- encore faite : par la suite connue de la base, ou, a defaut, par une
-- quete du journal dont la suite contient celle-ci.
local function SuiteRestante(moi, id)
    local function Faite(c) return RendueSelonLeJeu(moi, c) end
    local chaine = Chaine(moi, id)
    if chaine then
        local passe = false
        for _, c in ipairs(chaine) do
            if c == id then passe = true
            elseif passe and not Faite(c) then return c end
        end
    end
    for c in pairs(moi.quetes or {}) do
        if c ~= id then
            local ch = Chaine(moi, c)
            if ch then for _, x in ipairs(ch) do if x == id then return c end end end
        end
    end
    return nil
end

local RendreEtapeBase
local function RendreAvecChaine(moi, quetes, id, index, y, prefixe, opts)
    if dejaRendues[id] then return index, y end
    local chaine = Chaine(moi, id)
    if not chaine then
        dejaRendues[id] = true
        -- Une suite seule, pas encore prise (pas dans le journal) : elle se
        -- montre comme une etape a prendre, jamais comme une quete du journal.
        if not quetes[id] then
            local rang = prefixe and tonumber(prefixe:match("^(%d+)")) or nil
            return RendreEtapeBase(moi, id, rang, NS.parcours.EtatEtape(moi, id), index, y)
        end
        return RendreQuete(moi, quetes, id, index, y, prefixe)
    end
    -- Les quetes deja rendues ne s'affichent plus : la premiere qui reste
    -- prend leur place, deroulee (dans le journal, ou a prendre) ; les
    -- suivantes, en gris, sans detail, reliees par un trait vertical.
    -- Une quete du journal placee apres des quetes pas encore faites : la
    -- base relie mal la suite ; elle se montre a part, a sa place.
    local aPart, vuTete, trou = {}, false, false
    for _, c in ipairs(chaine) do
        local fait = RendueSelonLeJeu(moi, c)
        if quetes[c] then
            if trou then aPart[c] = true else vuTete = true end
        elseif not fait then
            if vuTete then trou = true else vuTete = true end
        end
    end
    if aPart[id] then
        dejaRendues[id] = true
        return RendreQuete(moi, quetes, id, index, y, prefixe)
    end
    local hauts = {}   -- la ligne de titre de chaque quete de la suite
    local tete, apres = false, 0
    -- Le numero va a la tete de la suite (la premiere quete montree).
    local rangTete = prefixe and tonumber(prefixe:match("^(%d+)")) or nil
    for _, c in ipairs(chaine) do
        local fait = RendueSelonLeJeu(moi, c)
        -- Avant d'entrer : les quetes qui se prennent dans le donjon n'y
        -- sont pas, elles ont leur rubrique.
        local horsSujet = opts and opts.sansDonjon and c ~= id and not quetes[c]
            and NS.donjons and NS.donjons.SePrendDedans and NS.donjons.SePrendDedans(c)
        if horsSujet then
            -- montree dans sa rubrique du donjon
        elseif c ~= id and dejaRendues[c] then
            -- deja montree avec une autre suite
        elseif aPart[c] then
            -- montree a part, a sa place
        elseif quetes[c] then
            dejaRendues[c] = true
            table.insert(hauts, index + 1)
            index, y = RendreQuete(moi, quetes, c, index, y, not tete and prefixe or nil)
            tete = true
        elseif not fait and not tete then
            dejaRendues[c] = true
            table.insert(hauts, index + 1)
            index, y = RendreEtapeBase(moi, c, rangTete, NS.parcours.EtatEtape(moi, c), index, y)
            tete = true
        elseif not fait then
            dejaRendues[c] = true
            apres = apres + 1
            if apres <= 6 then
                local niveau = tonumber(NS.ref.Lire("QuestDB", c, "questLevel")) or 0
                local idC = c
                table.insert(hauts, index + 1)
                index = index + 1
                y = Poser(index, y, string.format("[%d] %s", niveau, NS.ref.NomDeQuete(c, moi)), {
                    uneLigne = true, titre = true, marque = "suite", couleur = { 0.55, 0.55, 0.55 },
                    police = Police("ObjectiveTrackerHeaderFont", "GameFontNormal"),
                    survol = function(tt) NS.ref.InfobulleDeLaBase(tt, idC, moi) end }) + 4
                local groupeC = TexteDuGroupe(c)
                if groupeC then
                    index = index + 1
                    y = Poser(index, y - 4, groupeC, { retrait = 22, couleur = { 0.85, 0.85, 0.85 },
                        police = "GameFontNormalSmall", uneLigne = true }) + 4
                end
            end
        end
    end
    -- Les traits, d'un rond au suivant (ronds a 1 point du bord, 18 de large).
    for k = 1, #hauts - 1 do Trait(Ligne(hauts[k]), Ligne(hauts[k + 1])) end
    -- Celles montrees a part : juste apres, sans trait.
    for _, c in ipairs(chaine) do
        if aPart[c] and not dejaRendues[c] then
            dejaRendues[c] = true
            index, y = RendreQuete(moi, quetes, c, index, y + 4, nil)
        end
    end
    return index, y + 4
end

-- Une quete rendue d'une suite : sa suivante, retenue tant qu'elle n'est ni
-- prise ni faite, garde la suite visible entre les deux.
local function ChainesEnAttente()
    local g = NS.base.ReglagesGeneraux()
    g.chaines = type(g.chaines) == "table" and g.chaines or {}
    local cle = NS.ClePersonnage()
    if not cle then return {} end
    g.chaines[cle] = type(g.chaines[cle]) == "table" and g.chaines[cle] or {}
    return g.chaines[cle]
end
do
    local f = CreateFrame("Frame")
    pcall(f.RegisterEvent, f, "QUEST_TURNED_IN")
    f:SetScript("OnEvent", function(_, _, idQ)
        local suivante = tonumber(NS.ref.Lire("QuestDB", tonumber(idQ) or 0, "nextQuestInChain"))
        if suivante and suivante > 0 then ChainesEnAttente()[suivante] = true end
    end)
end

-- Verrou : une quete ou une suite qui echoue est sautee (et notee) ; les
-- autres se dessinent quand meme. Jamais un suivi vide pour une seule quete.
do
    local quete, chaine = RendreQuete, RendreAvecChaine
    RendreQuete = function(moi, quetes, id, index, y, prefixe)
        local ok, i2, y2 = pcall(quete, moi, quetes, id, index, y, prefixe)
        if ok and i2 then return i2, y2 end
        if not ok then NS.base.NoterIncident("suivi, quete " .. tostring(id), i2) end
        return index, y
    end
    RendreAvecChaine = function(moi, quetes, id, index, y, prefixe, opts)
        local ok, i2, y2 = pcall(chaine, moi, quetes, id, index, y, prefixe, opts)
        if ok and i2 then return i2, y2 end
        if not ok then NS.base.NoterIncident("suivi, suite " .. tostring(id), i2) end
        return index, y
    end
end
local function RendreQueteMembre(moi, e, id, index, y)
    local titres = e.titres or {}
    local function Niveau(i)
        return (titres[i] and titres[i].niveau) or (moi and moi.quetes[i] and moi.quetes[i].niveau)
            or tonumber(NS.ref.Lire("QuestDB", i, "questLevel")) or 0
    end
    local q = e.quetes[id]
    local t = titres[id] or {}
    local mienne = moi and moi.quetes[id]
    local titre = t.titre ~= "" and t.titre or (mienne and mienne.titre) or NS.ref.NomDeQuete(id, moi)
    local niveau = Niveau(id)
    local r, g, b = NS.ref.CouleurDeNiveau(niveau, moi and moi.niveau)
    local fait, total = 0, 0
    for _, ob in ipairs(q.objs) do
        if ob.r > 0 then fait = fait + math.min(ob.n, ob.r) total = total + ob.r end
    end
    local pourcent = (q.etat ~= 1 and total > 0) and math.floor(fait * 100 / total) or nil
    index = index + 1
    y = Poser(index, y, string.format("|cff%02x%02x%02x[%d]|r %s", math.floor(r * 255), math.floor(g * 255),
        math.floor(b * 255), niveau, titre or ("#" .. id)), { uneLigne = true,
        police = Police("ObjectiveTrackerHeaderFont", "GameFontNormal"), couleur = { 1, 0.82, 0 }, titre = true,
        marque = (q.etat == 1) and true or (q.etat == -1 and -1 or false),
        droite = pourcent and (pourcent .. " %") or (mienne and L.TRACK_MEMBER_SHARED or nil),
        couleurDroite = pourcent and { 0.8, 0.8, 0.8 } or { 0.4, 0.78, 1 } })
    if q.etat == 1 then
        index = index + 1
        y = Poser(index, y, L.DONE, { retrait = 22, couleur = { 0.31, 0.82, 0.41 } })
    else
        for rang, ob in ipairs(q.objs) do
            local libelle = t.objs and t.objs[rang]
            if not libelle or libelle == "" then
                local o = mienne and mienne.objectifs and mienne.objectifs[rang]
                if o then libelle = NS.groupe.TexteAvec(o.texte, ob)
                else libelle = string.format(L.TRACK_MEMBER_OBJ, rang) .. " : " .. ob.n .. "/" .. ob.r end
            else
                libelle = libelle .. " : " .. ob.n .. "/" .. ob.r
            end
            local fini = ob.r > 0 and ob.n >= ob.r
            index = index + 1
            y = Poser(index, y, "- " .. libelle, { retrait = 22,
                couleur = fini and { 0.5, 0.5, 0.5 } or { 0.85, 0.85, 0.85 } })
        end
    end
    return index, y + 6
end

local function RendreVueMembre(moi, nom, index, y)
    local e = NS.groupe.Etat(nom)
    index = index + 1
    y = Poser(index, y, string.format(L.TRACK_MEMBER_TITLE, nom), { police = "GameFontNormal", couleur = { 1, 0.82, 0 },
        titre = true, uneLigne = true, filet = true, apres = 6 })
    local ids = {}
    for id in pairs(e and e.quetes or {}) do table.insert(ids, id) end
    if #ids == 0 then
        index = index + 1
        y = Poser(index, y, L.TRACK_MEMBER_NONE, { couleur = { 0.6, 0.6, 0.6 } })
        return index, y
    end
    -- En cours d'abord, puis a rendre ; par niveau.
    local titres = e.titres or {}
    local function Niveau(id)
        return (titres[id] and titres[id].niveau) or (moi and moi.quetes[id] and moi.quetes[id].niveau)
            or tonumber(NS.ref.Lire("QuestDB", id, "questLevel")) or 0
    end
    table.sort(ids, function(a, b)
        local fa, fb = e.quetes[a].etat == 1, e.quetes[b].etat == 1
        if fa ~= fb then return fb end
        if Niveau(a) ~= Niveau(b) then return Niveau(a) < Niveau(b) end
        return a < b
    end)
    for _, id in ipairs(ids) do
        index, y = RendreQueteMembre(moi, e, id, index, y)
    end
    return index, y
end

-- Vue Favoris : mes quetes favorites (comme dans Quetes, avancement du
-- groupe compris), puis les favoris de chaque membre que je n'ai pas deja.
local function RendreVueFavoris(moi, index, y)
    local quetes = moi and moi.quetes or {}
    local mes = {}
    for id in pairs(Favoris()) do if quetes[id] then table.insert(mes, id) end end
    table.sort(mes, function(a, b)
        local na, nb = quetes[a].niveau or 0, quetes[b].niveau or 0
        if na ~= nb then return na < nb end
        return a < b
    end)
    local vus = {}
    for _, id in ipairs(mes) do
        vus[id] = true
        index, y = RendreAvecChaine(moi, quetes, id, index, y)
    end
    local autres = false
    for _, nom in ipairs(NS.groupe and NS.groupe.Noms() or {}) do
        local e = NS.groupe.Etat(nom)
        local siens = {}
        for id in pairs(e and e.favoris or {}) do
            if e.quetes[id] and not vus[id] then table.insert(siens, id) end
        end
        if #siens > 0 then
            autres = true
            table.sort(siens)
            index = index + 1
            y = Poser(index, y, string.format(L.FAV_OF, nom), { police = "GameFontNormal", couleur = { 0.4, 0.78, 1 },
                uneLigne = true, filet = true, apres = 6, separateur = #mes > 0 })
            for _, id in ipairs(siens) do index, y = RendreQueteMembre(moi, e, id, index, y) end
        end
    end
    if #mes == 0 and not autres then
        index = index + 1
        y = Poser(index, y, L.FAV_NONE, { couleur = { 0.6, 0.6, 0.6 } })
    end
    return index, y
end

-- Onglet Initiation (Core/Saga.lua), pense comme un tutoriel : l'etape du
-- moment en tete avec ce qu'il faut faire concretement, ce qui vient de
-- s'ouvrir dans la suite, puis toutes les etapes rangees par niveau estime
-- (un separateur « Niveau N » par paquet ; celui en cours ouvert, les autres
-- replies), et en bas de quoi arreter le tutoriel. Chaque quete s'affiche
-- exactement comme ailleurs dans le suivi ; seules les vraies suites du jeu
-- sont reliees par le trait ; maitres, metiers, outils, pierre de foyer et
-- nouveautes ont leur icone dans le meme rond.
local function RendreVueSaga(moi, index, y)
    local SG = NS.saga
    local cle = NS.ClePersonnage()
    local sg = SG and SG.De(cle)
    if not (sg and moi and sg.mode == "depart" and not sg.arretee) then
        index = index + 1
        y = Poser(index, y, L.SAGA_TRACK_NONE, { uneLigne = true, couleur = { 0.6, 0.6, 0.6 } })
        return index, y
    end
    local VERT = { 0.31, 0.82, 0.41 }
    local OR = { 1, 0.82, 0 }
    local GRIS = { 0.6, 0.6, 0.6 }
    local MOINS = "Interface\\Buttons\\UI-MinusButton-Up"
    local TITRE = Police("ObjectiveTrackerHeaderFont", "GameFontNormal")
    local ICONE = { foyer = "Interface\\Icons\\INV_Misc_Rune_01", maitre = "Interface\\Icons\\INV_Misc_Book_11",
        apprendre = "Interface\\Icons\\INV_Misc_Note_01", outil = "Interface\\Icons\\INV_Misc_Bag_10",
        decouverte = "Interface\\Icons\\INV_Misc_Spyglass_02", pexer = "Interface\\Icons\\INV_Misc_Map_01",
        fin = "Interface\\Icons\\INV_Misc_Book_09" }
    local s = Reglages()
    s.sagaNiveaux = type(s.sagaNiveaux) == "table" and s.sagaNiveaux or {}
    s.depliees = type(s.depliees) == "table" and s.depliees or {}
    local quetes = moi.quetes or {}
    local SU = NS.suite or _G.CoreSuite
    -- Initiation reussie : chaque outil de la suite, un clic ouvre son aide.
    if sg.reussie then
        index = index + 1
        y = Poser(index, y, SG.NomDeZone(sg.zone), { police = "GameFontNormal", zone = true, uneLigne = true,
            couleur = OR, droite = L.SAGA_DONE_TITLE, couleurDroite = VERT, apres = 4 })
        index = index + 1
        y = Poser(index, y, L.SAGA_DONE_EXPLAIN, { couleur = GRIS, police = "GameFontNormalSmall" }) + 6
        for _, b in ipairs(SG.Bilan()) do
            local a = b.addon
            index = index + 1
            y = Poser(index, y, SU and SU.NomAffiche and SU.NomAffiche(a) or a, { uneLigne = true, titre = true, police = TITRE,
                couleur = OR, iconeRonde = SU and SU.IconeAddon and SU.IconeAddon(a) or ICONE.decouverte,
                droite = L.SAGA_HELP_BUTTON, couleurDroite = { 0.8, 0.8, 0.8 },
                survol = function(tt) tt:SetText(SU and SU.NomAffiche and SU.NomAffiche(a) or a, 1, 0.82, 0) tt:AddLine(b.texte, 1, 1, 1, true) end,
                auClic = function() if SU and SU.OuvrirInfo then pcall(SU.OuvrirInfo, "aide", a) end end })
            index = index + 1
            y = Poser(index, y, b.texte, { retrait = 22, couleur = { 0.85, 0.85, 0.85 }, police = "GameFontNormalSmall" }) + 6
        end
        return index, y
    end
    local f, t, pct = SG.Avancement(moi, cle)
    local chapitres = SG.Chapitres(moi, sg)
    local courante = SG.Courante(moi, sg, chapitres)

    -- La quete d'avant dans la suite du jeu (pour le trait).
    local function Avant(id)
        local pre = NS.ref.Lire("QuestDB", id, "preQuestSingle")
        if type(pre) == "table" then return pre end
        local g = NS.ref.Lire("QuestDB", id, "preQuestGroup")
        return type(g) == "table" and g or {}
    end
    -- Une quete, comme partout dans le suivi.
    local function Quete(e)
        local id = e.id
        local etat = NS.parcours.EtatEtape(moi, id)
        if (etat == "cours" or etat == "rendre") and quetes[id] then
            return RendreQuete(moi, quetes, id, index, y)
        elseif etat == "faite" then
            local r, g, b = NS.ref.CouleurDeNiveau(e.niveau or 1, moi.niveau)
            local i = index + 1
            return i, Poser(i, y, string.format("|cff%02x%02x%02x[%d]|r %s", math.floor(r * 255),
                math.floor(g * 255), math.floor(b * 255), e.niveau or 1, NS.ref.NomDeQuete(id, moi) or ("#" .. id)),
                { uneLigne = true, titre = true, police = TITRE, marque = "fait", couleur = VERT,
                droite = L.PAGES_STATE_DONE, couleurDroite = VERT, idQuete = id,
                survol = function(tt) NS.ref.InfobulleDeLaBase(tt, id, moi) end,
                auClic = function(_, bouton)
                    if bouton == "RightButton" and NS.fenetre and NS.fenetre.OuvrirQuete then NS.fenetre.OuvrirQuete(moi.cle, id) end
                end }) + 6
        end
        return RendreEtapeBase(moi, id, nil, etat == "prendre" and "prendre" or "attente", index, y)
    end
    -- Un maitre, un metier, un outil, la pierre de foyer, une nouveaute.
    local function Autre(e, actuelle)
        local cleO = "saga:" .. e.cle
        local deroule = s.depliees[cleO] == true or (actuelle and s.depliees[cleO] ~= false)
        local lieu = e.genre == "jalon" and SG.LieuDe(e.jalon) or nil
        local droite, cd
        if e.fait then droite, cd = L.PAGES_STATE_DONE, VERT end
        index = index + 1
        -- Une nouveaute se lit en entier (jamais coupee) ; les autres lignes
        -- tiennent sur une ligne, comme partout dans le suivi.
        y = Poser(index, y, e.texte, { uneLigne = e.genre ~= "decouverte", titre = true, police = TITRE,
            couleur = e.fait and VERT or ((actuelle or e.faisable) and OR or { 0.9, 0.9, 0.9 }),
            droite = droite, couleurDroite = cd,
            iconeRonde = ICONE[e.genre == "jalon" and e.jalon.genre or ((e.genre == "pexer" or e.genre == "fin") and e.genre) or "decouverte"],
            iconeGrise = not (e.fait or e.faisable or actuelle),
            auClic = function(_, bouton)
                -- Clic droit sur un outil a acheter : « je l'ai deja » (achete
                -- ailleurs, recu en quete...), l'etape passe.
                if bouton == "RightButton" and e.genre == "jalon" and e.jalon.genre == "outil" and not e.fait then
                    SG.Visite(cle, e.jalon.cle)
                    suivi.Rendre()
                    return
                end
                if e.genre == "fin" then
                    SG.Terminer(cle)
                    return
                end
                if e.genre == "decouverte" and e.faisable and not e.fait then
                    SG.Decouvrir(cle, e.decouverte.cle)
                    suivi.Rendre()
                    return
                end
                if e.genre == "jalon" and e.jalon.visite and not e.fait then SG.Revoir(cle, e.jalon.cle) end
                s.depliees[cleO] = not deroule
                suivi.Rendre()
            end })
        if deroule and lieu then
            index = index + 1
            y = Poser(index, y, lieu.nom or "", { retrait = 22, couleur = { 0.85, 0.85, 0.85 },
                police = "GameFontNormalSmall", uneLigne = true })
            index = index + 1
            y = Poser(index, y, string.format("%s  %.1f, %.1f", SG.NomDeZone(lieu.carte), (lieu.x or 0) * 100,
                (lieu.y or 0) * 100), { retrait = 22, couleur = GRIS, police = "GameFontNormalSmall", uneLigne = true })
        end
        y = y + 6
    end
    local function Etape(e, actuelle)
        if e.genre == "quete" then index, y = Quete(e) else Autre(e, actuelle) end
    end

    -- En-tete : la zone, l'avancement, le guidage.
    index = index + 1
    y = Poser(index, y, SG.NomDeZone(sg.zone), { police = "GameFontNormal", zone = true, uneLigne = true,
        couleur = OR, marqueTexture = MOINS, droite = pct .. " %", couleurDroite = { 1, 1, 1 }, apres = 4,
        guider = (cle == moi.cle) and { type = "saga", params = {} } or nil })
    index = index + 1
    y = Poser(index, y, string.format(L.SAGA_STEP_OF, math.min(f + 1, t), t, SG.TexteDuree(SG.MinutesRestantes(moi, cle) or 0)),
        { uneLigne = true, couleur = GRIS, police = "GameFontNormalSmall" })
    -- Le chrono : le temps de jeu depuis le lancement, face a l'estime, et
    -- l'avance ou le retard sur les chapitres deja finis.
    if sg.chrono then
        index = index + 1
        y = Poser(index, y, string.format(L.SAGA_CHRONO, SG.TexteChrono(sg.chrono)), { uneLigne = true,
            couleur = { 1, 1, 1 }, police = "GameFontNormalSmall",
            droite = string.format(L.SAGA_CHRONO_EST, SG.TexteDuree(SG.ChronoEstime(moi, sg))), couleurDroite = GRIS })
        -- Les detours : l'estime ajuste (l'estime d'origine reste au-dessus).
        local retard = SG.Retard and SG.Retard(moi, sg, cle) or 0
        if retard >= 5 then
            local total = SG.ChronoEstime(moi, sg) + retard
            index = index + 1
            y = Poser(index, y, "", { uneLigne = true, police = "GameFontNormalSmall",
                droite = string.format(L.SAGA_CHRONO_ADJ, SG.TexteDuree(retard)), couleurDroite = { 1, 0.5, 0.25 },
                survol = function(tt)
                    tt:SetText(L.SAGA_CHRONO_ADJ_TIP_T, 1, 0.82, 0)
                    tt:AddLine(string.format(L.SAGA_CHRONO_ADJ_TIP, SG.TexteDuree(retard), SG.TexteDuree(total)), 1, 1, 1, true)
                end })
        end
        local _, bilan = SG.ChronoBilan(moi, sg, chapitres)
        local ecart = math.floor(math.abs(bilan.ecart) / 60)
        if bilan.compare and ecart >= 1 then
            index = index + 1
            y = Poser(index, y, string.format(bilan.ecart >= 0 and L.SAGA_CHRONO_AHEAD or L.SAGA_CHRONO_BEHIND,
                SG.TexteDuree(ecart)), { uneLigne = true, police = "GameFontNormalSmall",
                couleur = bilan.ecart >= 0 and VERT or { 1, 0.5, 0.25 } })
        end
    end
    y = y + 6

    -- Maintenant : l'etape, et ce qu'il faut faire.
    if courante then
        index = index + 1
        y = Poser(index, y, L.SAGA_NOW, { uneLigne = true, couleur = { 1, 1, 1 }, police = "GameFontNormal",
            separateur = true }) + 2
        Etape(courante, true)
        local consigne = SG.Consigne(courante)
        if consigne then
            index = index + 1
            y = Poser(index, y, consigne, { retrait = 22, couleur = { 0.85, 0.85, 0.85 }, police = "GameFontNormalSmall" }) + 2
        end
        local conseil = SG.ConseilDuMoment(moi, sg)
        if conseil then
            index = index + 1
            y = Poser(index, y, conseil, { retrait = 22, couleur = { 1, 0.5, 0.25 }, police = "GameFontNormalSmall" }) + 2
        end
        y = y + 6
    end

    -- Ce qui vient de s'ouvrir dans la suite s'annonce a l'ecran et se
    -- decouvre dans la page Initiation : le suivi reste sur les etapes.
    -- Toutes les etapes, par niveau estime.
    for _, g in ipairs(SG.ParNiveau(moi, sg, chapitres)) do
        local fini = g.total > 0 and g.fait >= g.total
        local ici = false
        for _, e in ipairs(g.etapes) do if courante and e.cle == courante.cle then ici = true end end
        local ouvert = s.sagaNiveaux[g.niveau]
        if ouvert == nil then ouvert = ici end
        local n = g.niveau
        index = index + 1
        y = Poser(index, y, string.format(L.SAGA_LEVEL, g.niveau), { uneLigne = true, separateur = true,
            couleur = fini and VERT or (ici and OR or { 1, 1, 1 }), police = "GameFontNormal",
            droite = fini and L.PAGES_STATE_DONE or string.format("%d / %d", g.fait, g.total),
            couleurDroite = fini and VERT or { 0.8, 0.8, 0.8 },
            auClic = function() s.sagaNiveaux[n] = not ouvert suivi.Rendre() end }) + 2
        if ouvert then
            local precedent
            local vues = {}
            -- L'etape du moment est deja en haut (Maintenant) : pas deux fois.
            if courante then
                if courante.genre == "quete" and courante.id then vues[courante.id] = true end
            end
            for _, e in ipairs(g.etapes) do
                if courante and e.cle == courante.cle then
                    precedent = nil
                elseif e.genre == "quete" then
                    -- Une quete une seule fois (prendre, faire, rendre se lisent sur sa ligne).
                    if not vues[e.id] then
                        vues[e.id] = true
                        local haut = index + 1
                        Etape(e, false)
                        if precedent then
                            for _, pre in ipairs(Avant(e.id)) do
                                if pre == precedent.id then Trait(Ligne(precedent.haut), Ligne(haut)) end
                            end
                        end
                        precedent = { id = e.id, haut = haut }
                    end
                else
                    precedent = nil
                    Etape(e, false)
                end
            end
        end
        y = y + 4
    end

    return index, y
end

-- Onglets lateraux, a gauche du suivi, quand on est groupe avec des membres
-- qui ont QuestCore : le premier pour soi, puis un par membre (icone de
-- classe). Petits onglets du grimoire du jeu, retournes pour le bord gauche.
local function OngletMembre(rang)
    cadre.onglets = cadre.onglets or {}
    local b = cadre.onglets[rang]
    if b then return b end
    b = CreateFrame("CheckButton", nil, cadre)
    b:SetSize(26, 26)
    b.fond = b:CreateTexture(nil, "BACKGROUND")
    b.fond:SetTexture("Interface\\SpellBook\\SpellBook-SkillLineTab")
    do local S = NS.suite or _G.CoreSuite if S and S.TeinteOnglet then S.TeinteOnglet(b.fond) end end
    b.fond:SetTexCoord(1, 0, 0, 1)
    b.fond:SetSize(52, 52)
    b.fond:SetPoint("TOPRIGHT", b, "TOPRIGHT", 2, 9)
    b.icone = b:CreateTexture(nil, "ARTWORK")
    b.icone:SetAllPoints()
    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    b:SetCheckedTexture("Interface\\Buttons\\CheckButtonHilight")
    local halo = b:GetCheckedTexture()
    if halo then halo:SetBlendMode("ADD") end
    b:SetScript("OnClick", function(self)
        if RefusVerrou() then return end
        Reglages().vuePerso = self.nom
        suivi.Rendre()
    end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(self.nom or NS.groupe.MonNom(), 1, 0.82, 0)
        GameTooltip:AddLine(self.nom and L.TRACK_MEMBER_TIP or L.TRACK_MEMBER_ME, 1, 1, 1)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    cadre.onglets[rang] = b
    return b
end

local function IconeDeClasse(tex, unite, classeConnue)
    local classe = classeConnue
    if not classe then classe = select(2, NS.Appeler(UnitClass, unite)) end
    local coords = classe and _G.CLASS_ICON_TCOORDS and _G.CLASS_ICON_TCOORDS[classe]
    if coords then
        tex:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
        tex:SetTexCoord(unpack(coords))
    else
        tex:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
        tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    end
end

-- Deux onglets lateraux, en bas a gauche du suivi (le haut est aux membres
-- du groupe) : le suivi des quetes, et l'itineraire (boussole), grise tant
-- qu'il n'y a aucun trajet. Memes petits onglets du grimoire.
local function OngletVue(cle, icone, nom, aide)
    cadre.ongletsVues = cadre.ongletsVues or {}
    local b = cadre.ongletsVues[cle]
    if b then return b end
    b = CreateFrame("CheckButton", nil, cadre)
    b:SetSize(26, 26)
    b.fond = b:CreateTexture(nil, "BACKGROUND")
    b.fond:SetTexture("Interface\\SpellBook\\SpellBook-SkillLineTab")
    do local S = NS.suite or _G.CoreSuite if S and S.TeinteOnglet then S.TeinteOnglet(b.fond) end end
    b.fond:SetTexCoord(1, 0, 0, 1)
    b.fond:SetSize(52, 52)
    b.fond:SetPoint("TOPRIGHT", b, "TOPRIGHT", 2, 9)
    b.icone = b:CreateTexture(nil, "ARTWORK")
    b.icone:SetAllPoints()
    b.icone:SetTexture(icone)
    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    b:SetCheckedTexture("Interface\\Buttons\\CheckButtonHilight")
    b.ongletPilote = 1
    local halo = b:GetCheckedTexture()
    if halo then halo:SetBlendMode("ADD") end
    if b.SetMotionScriptsWhileDisabled then b:SetMotionScriptsWhileDisabled(true) end
    b.cle, b.nom, b.aide = cle, nom, aide
    b:SetScript("OnClick", function(self)
        if RefusVerrou() then return end
        local s = Reglages()
        s.vuePerso = nil
        if self.cle == "itineraire" or self.cle == "suites" then
            if s.vue ~= "parcours" and s.vue ~= "pvp" then s.vueAvantItineraire = s.vue end
            s.vue = "parcours"
            -- Chaque onglet lateral garde son dernier onglet rond.
            if self.cle == "suites" then s.routeCategorie = s.derniereSuite or "classe"
            else s.routeCategorie = s.dernierTrajet end
        elseif self.cle == "pvp" then
            if s.vue ~= "parcours" and s.vue ~= "pvp" then s.vueAvantItineraire = s.vue end
            s.vue = "pvp"
        else
            -- Deja dans le suivi des quetes (quetes, initiation) : on y reste,
            -- l'onglet rond choisi ne change pas.
            if s.vue ~= "quetes" and s.vue ~= "favoris" and s.vue ~= "saga" then
                local avant = s.vueAvantItineraire
                s.vue = (avant == "favoris" or avant == "saga") and avant or "quetes"
            end
        end
        suivi.Rendre()
    end)
    -- Double clic : l'onglet lateral s'ouvre dans sa fenetre (QuestCore pour
    -- les quetes, l'itineraire et les suites ; PvPCore pour le JcJ).
    b:SetScript("OnDoubleClick", function(self)
        local F = NS.fenetre
        if self.cle == "pvp" then
            local S = _G.CoreSuite
            if S and S.Ouvrir then pcall(S.Ouvrir, "PvPCore") end
        elseif F and F.OuvrirPage then
            if self.cle == "itineraire" then F.OuvrirPage("parcours")
            elseif self.cle == "suites" then F.OuvrirPage(Reglages().routeCategorie or "classe")
            else F.OuvrirPage("quetes") end
        end
    end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(self.nom, 1, 0.82, 0)
        GameTooltip:AddLine(self:IsEnabled() and self.aide or L.TRACK_SIDE_ROUTE_NONE, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    cadre.ongletsVues[cle] = b
    return b
end

-- Une boussole : la premiere des icones du jeu qui existe dans ce client.
local boussole
local function IconeBoussole()
    if boussole then return boussole end
    local candidates = {
        "Interface\\Icons\\inv_10_dungeonjewelry_explorer_trinket_1compass_color2",
        "Interface\\Icons\\inv_10_dungeonjewelry_explorer_trinket_1compass_color1",
        "Interface\\Icons\\inv_10_dungeonjewelry_explorer_trinket_1compass_color3",
        "Interface\\Icons\\INV_Misc_Map_01",
    }
    local existe = NS.Lecture("GetFileIDFromPath")
    for _, c in ipairs(candidates) do
        if not existe or NS.Appeler(existe, c) then boussole = c return c end
    end
    boussole = candidates[#candidates]
    return boussole
end

PoserOngletsVues = function(replie, nParcours)
    local s = Reglages()
    local quetes = OngletVue("quetes", "Interface\\Icons\\INV_Misc_Book_08", L.TRACK_SIDE_QUESTS, L.TRACK_SIDE_QUESTS_TIP)
    local route = OngletVue("itineraire", IconeBoussole(), L.TRACK_SIDE_ROUTE, L.TRACK_SIDE_ROUTE_TIP)
    -- Les suites de quetes a suivre dans la duree (classe, metiers,
    -- remarquables) : leur onglet, toujours la.
    local suites = OngletVue("suites", "Interface\\Icons\\INV_Scroll_03", L.TRACK_SIDE_CHAINS, L.TRACK_SIDE_CHAINS_TIP)
    local avecRoute = (nParcours or 0) > 0
    local enSuites = s.vue == "parcours" and not s.vuePerso and PERMANENTS[s.routeCategorie or ""] ~= nil
    -- Plus de trajet : retour au suivi des quetes.
    if not avecRoute and s.vue == "parcours" and not enSuites then s.vue = "quetes" end
    local enRoute = s.vue == "parcours" and not s.vuePerso and not enSuites
    -- Onglet JcJ, sous les deux autres, quand PvPCore est installe.
    local avecPvp = _G.PvPCoreAPI ~= nil
    local pvp = avecPvp and OngletVue("pvp", "Interface\\Icons\\INV_BannerPVP_02", L.TRACK_SIDE_PVP, L.TRACK_SIDE_PVP_TIP)
    if not avecPvp and s.vue == "pvp" then s.vue = "quetes" end
    local enPvp = s.vue == "pvp" and not s.vuePerso
    if enPvp then enRoute, enSuites = false, false end
    quetes:SetChecked(not enRoute and not enSuites and not enPvp and not s.vuePerso)
    suites:SetChecked(enSuites)
    route:SetChecked(enRoute)
    route:SetEnabled(avecRoute)
    route.icone:SetDesaturated(not avecRoute)
    route.icone:SetAlpha(avecRoute and 1 or 0.5)
    quetes:ClearAllPoints()
    route:ClearAllPoints()
    suites:ClearAllPoints()
    if pvp then
        pvp:ClearAllPoints()
        pvp:SetPoint("BOTTOMRIGHT", cadre, "BOTTOMLEFT", -2, 40)
        pvp:SetChecked(enPvp)
        pvp:SetShown(not replie)
        route:SetPoint("BOTTOM", pvp, "TOP", 0, 12)
    else
        route:SetPoint("BOTTOMRIGHT", cadre, "BOTTOMLEFT", -2, 40)
        if cadre.ongletsVues and cadre.ongletsVues.pvp then cadre.ongletsVues.pvp:Hide() end
    end
    -- De haut en bas : Suivi des quetes, Suites de quetes, Itineraire, JcJ.
    suites:SetPoint("BOTTOM", route, "TOP", 0, 12)
    quetes:SetPoint("BOTTOM", suites, "TOP", 0, 12)
    quetes:SetShown(not replie)
    suites:SetShown(not replie)
    route:SetShown(not replie)
end

local function PoserOngletsMembres(replie)
    local noms = (NS.groupe and not replie) and NS.groupe.Noms() or {}
    local s = Reglages()
    local trouve = s.vuePerso == nil
    for _, n in ipairs(noms) do if n == s.vuePerso then trouve = true end end
    if not trouve then s.vuePerso = nil end
    for _, b in ipairs(cadre.onglets or {}) do b:Hide() end
    if #noms == 0 then return end
    local liste = { { nom = nil, unite = "player" } }
    for _, n in ipairs(noms) do table.insert(liste, { nom = n, unite = NS.groupe.Unite(n), classe = NS.groupe.Classe and NS.groupe.Classe(n) }) end
    local precedent
    for rang, m in ipairs(liste) do
        local b = OngletMembre(rang)
        b.nom = m.nom
        IconeDeClasse(b.icone, m.unite or "none", m.classe)
        b:SetChecked(s.vuePerso == m.nom)
        b:ClearAllPoints()
        if precedent then b:SetPoint("TOP", precedent, "BOTTOM", 0, -12)
        else b:SetPoint("TOPRIGHT", cadre, "TOPLEFT", -2, -40) end
        b:Show()
        precedent = b
    end
end

-- Onglet Parcours : la liste des parcours, et le parcours choisi deplie,
-- etape par etape, pour ne travailler qu'avec lui.
local ETATS_COULEUR = { faite = { 0.5, 0.5, 0.5 }, rendre = { 0.31, 0.82, 0.41 }, cours = { 1, 0.82, 0 },
    prendre = { 1, 0.82, 0 }, attente = { 0.6, 0.6, 0.6 } }

-- Sorte d'un parcours, pour les onglets de l'itineraire.
CategorieDe = function(pc) return (pc and pc.genre == "kit") and "donjons" or "divers" end

-- La tournee de recolte de MapCore, s'il y en a une.
TourneeRecolte = function()
    local api = _G.MapCoreAPI
    if not (api and api.Tournee) then return nil end
    local ok, t = pcall(api.Tournee)
    return ok and type(t) == "table" and t or nil
end

-- Une etape pas encore au journal, presentee comme une quete du suivi :
-- niveau a la couleur du jeu, titre, recompense connue (XP de la base ;
-- l'argent n'y est pas), objectifs de la base, puis chez qui la prendre (un
-- clic : sur la carte). Le survol donne tout ce que la base en sait.
RendreEtapeBase = function(moi, id, rang, e, index, y, pion)
    local s = Reglages()
    local niveau = tonumber(NS.ref.Lire("QuestDB", id, "questLevel")) or 0
    local r, g, b = NS.ref.CouleurDeNiveau(niveau, moi.niveau)
    local attente = e == "attente"
    local replieE = s.depliees[id] ~= true
    local idE = id
    -- Petite carte et longue-vue : sur la premiere ligne sous le titre,
    -- comme pour les quetes prises ; sur le titre si l'etape est repliee.
    local voirE = pion and function() VoirSurCarte(idE, moi) end or nil
    local pionL, voirL = pion, voirE
    local function Icones()
        local p1, v1 = pionL, voirL
        pionL, voirL = nil, nil
        return { pion = p1, voir = v1, marge = p1 and 42 or nil }
    end
    index = index + 1
    local donjonE = TexteDonjon(id) and (NS.ref.IconeDonjon() .. " ") or ""
    y = Poser(index, y, (rang and (rang .. ". ") or "") .. donjonE .. string.format("|cff%02x%02x%02x[%d]|r %s", math.floor(r * 255),
        math.floor(g * 255), math.floor(b * 255), niveau, NS.ref.NomDeQuete(id, moi)), { uneLigne = true,
        police = Police("ObjectiveTrackerHeaderFont", "GameFontNormal"), titre = true,
        -- Le rond du jeu comme toute quete : a prendre (point d'exclamation),
        -- ou en attente d'un prerequis (gris, comme la suite d'une suite).
        marque = attente and "suite" or "prendre",
        -- En attente (quete d'avant, niveau) : en blanc ; le gris reste
        -- reserve aux quetes de bas niveau.
        couleur = attente and { 0.9, 0.9, 0.9 } or { 1, 0.82, 0 },
        -- Repliee : la ligne du titre seule, sans icones (memes ecarts partout).
        survol = function(tt)
            NS.ref.InfobulleDeLaBase(tt, idE, moi)
            local textes = NS.ref.Lire("QuestDB", idE, "objectivesText")
            if type(textes) == "table" and #textes > 0 then
                tt:AddLine(" ")
                tt:AddLine(L.QUEST_GOAL, 1, 0.82, 0)
                for _, t in ipairs(textes) do
                    local ligne = tostring(t):match("^%s*(.-)%s*$")
                    if ligne ~= "" then tt:AddLine(ligne, 1, 1, 1, true) end
                end
            end
        end,
        auClic = function(_, bouton)
            if bouton == "RightButton" then NS.fenetre.OuvrirQuete(moi.cle, idE) return end
            s.depliees[idE] = not s.depliees[idE] or nil
            suivi.Rendre()
        end })
    if not replieE then
        local texteE = TexteDonjon(id)
        if texteE then
            index = index + 1
            local ic = Icones()
            y = Poser(index, y, texteE, { retrait = 22, couleur = { 1, 0.82, 0 },
                police = "GameFontNormalSmall", uneLigne = true, pion = ic.pion, voir = ic.voir, margeDroite = ic.marge })
        end
        local groupeE = TexteDuGroupe(id)
        if groupeE then
            index = index + 1
            local ic = Icones()
            y = Poser(index, y, groupeE, { retrait = 22, couleur = { 0.85, 0.85, 0.85 }, police = "GameFontNormalSmall", uneLigne = true, pion = ic.pion, voir = ic.voir, margeDroite = ic.marge })
        end
        local xp, estimee = NS.ref.XPDeLaBase(id, moi.niveau)
        if xp and xp > 0 then
            index = index + 1
            local ic = Icones()
            y = Poser(index, y, string.format(L.REWARD_LINE, string.format(estimee and L.REWARD_XP_ABOUT or L.REWARD_XP, xp)), { retrait = 22,
                couleur = { 1, 0.82, 0 }, police = "GameFontNormalSmall", uneLigne = true,
                pion = ic.pion, voir = ic.voir, margeDroite = ic.marge })
        end
        local textes = NS.ref.Lire("QuestDB", id, "objectivesText")
        if type(textes) == "table" then
            -- La base coupe ses textes en paragraphes, avec des lignes vides.
            for _, t in ipairs(textes) do
                local ligne = tostring(t):match("^%s*(.-)%s*$")
                if ligne ~= "" then
                    index = index + 1
                    local ic = Icones()
                    y = Poser(index, y, "- " .. ligne, { retrait = 22, couleur = { 0.85, 0.85, 0.85 },
                        pion = ic.pion, voir = ic.voir, margeDroite = ic.marge })
                end
            end
        end
        -- Comment faire (classe, metier, remarquable) : d'ou vient chaque
        -- objectif ; le conseil complet est dans l'infobulle et la fenetre.
        if NS.explications then
            local okX, lignesX = pcall(NS.explications.Lignes, id)
            for _, lx in ipairs(okX and lignesX or {}) do
                if not lx.conseil and not lx.rendu then
                    index = index + 1
                    local ic = Icones()
                    y = Poser(index, y, lx.texte, { retrait = 32, couleur = { 0.7, 0.7, 0.7 }, police = "GameFontNormalSmall", uneLigne = true, pion = ic.pion, voir = ic.voir, margeDroite = ic.marge })
                end
            end
        end
        local detail, couleurDetail
        if e == "prendre" then
            local donneurs = NS.ref.Donneurs(id)
            detail = donneurs[1] and string.format(L.TRACK_PICK_UP, donneurs[1]) or L.ROUTE_TO_TAKE
            couleurDetail = { 1, 0.82, 0 }
        else
            local requis = tonumber(NS.ref.Lire("QuestDB", id, "requiredLevel")) or 0
            detail = (moi.niveau and requis > moi.niveau) and string.format(L.ROUTE_LEVEL, requis) or L.DUNGEON_LOCKED
            couleurDetail = { 0.6, 0.6, 0.6 }
        end
        index = index + 1
        local ic = Icones()
        y = Poser(index, y, detail, { retrait = 22, couleur = couleurDetail,
            pion = ic.pion, voir = ic.voir, margeDroite = ic.marge,
            auClic = (NS.fenetre and NS.fenetre.VoirQuete) and function() NS.fenetre.VoirQuete(idE, moi, true) end or nil })
    end
    return index, y + 6
end
-- Verrou : une etape qui echoue est sautee (et notee), le reste du suivi
-- se dessine quand meme.
do
    local brut = RendreEtapeBase
    RendreEtapeBase = function(moi, id, rang, e, index, y, pion)
        local ok, i2, y2 = pcall(brut, moi, id, rang, e, index, y, pion)
        if ok and i2 then return i2, y2 end
        if not ok then NS.base.NoterIncident("suivi, etape " .. tostring(id), i2) end
        return index, y
    end
end

-- La tournee de recolte de MapCore : ses lieux par matiere, et ceux deja
-- visites ce tour-ci.
local function RendreTournee(index, y)
    local t = TourneeRecolte()
    if not t then
        index = index + 1
        y = Poser(index, y, L.TRACK_FARM_NONE, { couleur = { 0.6, 0.6, 0.6 } })
        return index, y
    end
    local pct = t.total > 0 and math.floor(t.faits * 100 / t.total + 0.5) or 0
    local info = NS.Lecture("C_Map.GetMapInfo")
    local zone = info and NS.Appeler(info, t.carte)
    index = index + 1
    y = Poser(index, y, (type(zone) == "table" and zone.name) and string.format(L.TRACK_FARM_IN, zone.name) or L.TRACK_ROUTE_FARM,
        { police = "GameFontNormal", zone = true, uneLigne = true, couleur = { 1, 0.82, 0 },
        droite = pct .. " %", couleurDroite = { 1, 1, 1 }, apres = 4 })
    local parObjet, ordre = {}, {}
    for _, p in ipairs(t.points or {}) do
        if not parObjet[p.objet] then parObjet[p.objet] = 0 table.insert(ordre, p.objet) end
        parObjet[p.objet] = parObjet[p.objet] + 1
    end
    for _, objet in ipairs(ordre) do
        index = index + 1
        y = Poser(index, y, string.format("|T%s:14|t %s", tostring(NS.ref.IconeDObjet(objet)), NS.ref.NomDObjet(objet)),
            { retrait = 22, couleur = { 1, 1, 1 }, uneLigne = true,
            droite = string.format(L.TRACK_FARM_SPOTS, parObjet[objet]), couleurDroite = { 0.8, 0.8, 0.8 } })
    end
    return index, y + 6
end

-- Onglet JcJ (avec PvPCore) : ses rubriques (champ de bataille en cours,
-- files d'attente, rang, victoires honorables, marques, quetes JcJ), meme
-- presentation que les zones et les quetes. Rafraichi toutes les 3 secondes
-- tant que l'onglet est ouvert (temps d'attente, objectifs).
local rafraichirPvp = false
local function RendreVuePvp(index, y)
    local api = _G.PvPCoreAPI
    local rubriques = (api and api.Rubriques) and api.Rubriques() or {}
    if #rubriques == 0 then
        index = index + 1
        y = Poser(index, y, L.TRACK_PVP_EMPTY, { couleur = { 0.6, 0.6, 0.6 } })
    end
    for k, x in ipairs(rubriques) do
        index = index + 1
        y = Poser(index, y, x.titre, { police = "GameFontNormal", zone = true, uneLigne = true, couleur = { 1, 0.82, 0 },
            separateur = k > 1, apres = 4 })
        for _, e in ipairs(x.lignes or {}) do
            index = index + 1
            -- PvPCore met parfois le nom du personnage a part (e.perso) et
            -- une ligne sous la precedente en niveau 2 : on les reprend ici.
            local texte = e.texte or ""
            local p = e.perso
            if type(p) == "table" and type(p.nom) == "string" then
                local nom, k = p.nom, p.classe or p.repli
                if type(k) == "table" and tonumber(k[1]) and tonumber(k[2]) and tonumber(k[3]) then
                    nom = string.format("|cff%02x%02x%02x%s|r", math.floor(k[1] * 255 + 0.5), math.floor(k[2] * 255 + 0.5),
                        math.floor(k[3] * 255 + 0.5), nom)
                end
                texte = (texte ~= "" and (texte .. " ") or "") .. nom
            end
            y = Poser(index, y, texte, { retrait = e.niveau == 2 and 32 or 22, couleur = e.couleur or { 1, 1, 1 }, uneLigne = true,
                droite = e.droite, couleurDroite = { 0.85, 0.85, 0.85 } })
        end
    end
    if not rafraichirPvp then
        -- Une veille legere (une fois) : toutes les 3 secondes, seulement
        -- tant que l'onglet JcJ est ouvert et le suivi visible.
        rafraichirPvp = true
        local veille, attente = CreateFrame("Frame"), 3
        veille:SetScript("OnUpdate", function(_, ecoule)
            attente = attente - (ecoule or 0)
            if attente > 0 then return end
            attente = 3
            local s = Reglages()
            if s.vue == "pvp" and not s.replie and cadre and cadre:IsShown() then pcall(suivi.Rendre) end
        end)
    end
    return index, y + 6
end

-- Le continent d'une carte, et celui ou se fait une quete (son prochain
-- lieu : receveur, objectif ou donneur).
local function ContinentDeCarte(carte)
    local info = NS.Lecture("C_Map.GetMapInfo")
    for _ = 1, 6 do
        local i = carte and info and NS.Appeler(info, carte)
        if type(i) ~= "table" then return nil end
        if i.mapType == 2 then return carte, i.name end
        carte = i.parentMapID
    end
    return nil
end
-- Rend le nom du continent quand la quete se fait sur un autre que le
-- sien, sinon nil.
local function AutreContinent(id, moi)
    if not (NS.carte and NS.carte.PointsPour) then return nil end
    local ok, points = pcall(NS.carte.PointsPour, id, moi)
    local pt = ok and type(points) == "table" and points[1]
    if not (pt and pt.carte) then return nil end
    local ici = ContinentDeCarte(NS.Appeler(NS.Lecture("C_Map.GetBestMapForUnit"), "player"))
    local la, nom = ContinentDeCarte(pt.carte)
    if ici and la and ici ~= la then return nom or "?" end
    return nil
end

-- Le plan du guidage en cours, en tete de l'itineraire guide : ce qu'on
-- fait maintenant et les deux suivants, mis a jour en direct ; chaque ligne
-- dit le numero de l'etape, l'action (prendre, faire, rendre) et ou.
local COULEURS_ACTION = { prendre = { 1, 0.82, 0 }, cours = { 0.4, 0.75, 1 }, rendre = { 1, 0.6, 0.2 } }
local function RendrePlan(moi, pc, index, y)
    -- Vider une zone : l'arret en cours (ou aller, et ce qu'on y fait), ses
    -- quetes presentees comme celles de classe (rond du jeu selon leur etat
    -- reel, [niveau] nom, etat a droite, ce qui reste a faire dessous) ; puis
    -- les arrets suivants, une ligne chacun, en gris.
    local plan = pc.genre == "zone" and NS.guidage and NS.guidage.PlanActuel and NS.guidage.PlanActuel()
    if type(plan) == "table" and plan[1] then
        -- Les etapes successives chez le meme PNJ / au meme endroit : un arret.
        local arrets = {}
        for _, a in ipairs(plan) do
            local der = arrets[#arrets]
            if not der or der.nom ~= a.nom then der = { nom = a.nom, farm = a.farm, nomObjet = a.nomObjet, ids = {}, vus = {} } table.insert(arrets, der) end
            for _, l in ipairs({ a.prendre, a.faire, a.rendre }) do
                for _, id in ipairs(l or {}) do
                    -- Seulement ce qui reste a faire maintenant : une quete
                    -- ecartee ou rendue entre deux calculs n'apparait plus.
                    local e = NS.parcours.EtatEtape(moi, id)
                    if not der.vus[id] and (e == "prendre" or e == "cours" or e == "rendre") then
                        der.vus[id] = true table.insert(der.ids, id)
                    end
                end
            end
        end
        local gardes = {}
        for _, a in ipairs(arrets) do if #a.ids > 0 then table.insert(gardes, a) end end
        arrets = gardes
        local MARQUE = { prendre = "prendre", cours = false, rendre = true }
        local ETAT = { prendre = L.STORY_TO_TAKE, cours = L.TRACK_SECTION_ACTIVE, rendre = L.TRACK_SECTION_DONE }
        local COUL = { prendre = { 1, 0.82, 0 }, cours = { 1, 0.82, 0 }, rendre = { 0.31, 0.82, 0.41 } }
        local premier = arrets[1]
        if not premier then return index, y end
        index = index + 1
        y = Poser(index, y, string.format(premier.farm and L.ROUTE_PLAN_KILL or L.ROUTE_PLAN_GO, premier.nom or ""), { uneLigne = true, couleur = { 1, 0.82, 0 },
            police = "GameFontNormal" }) + 4
        if premier.farm and premier.nomObjet then
            -- Ce qu'on cherche sur eux, et ce qu'on en fait.
            index = index + 1
            y = Poser(index, y, string.format(L.ROUTE_PLAN_KILL_ITEM, premier.nomObjet), { uneLigne = true, retrait = 22,
                couleur = { 0.8, 0.8, 0.8 }, police = "GameFontHighlightSmall" }) + 2
            index = index + 1
            -- Explication : la police d'explication (50 %, posee par l'encre).
            y = Poser(index, y, L.ROUTE_PLAN_KILL_THEN, { uneLigne = true, retrait = 22,
                couleur = { 1, 1, 1 }, police = "GameFontDisableSmall" }) + 4
        end
        for _, id in ipairs(premier.ids) do
            local e = NS.parcours.EtatEtape(moi, id)
            local niveau = tonumber(NS.ref.Lire("QuestDB", id, "questLevel")) or 0
            local r, g, b = NS.ref.CouleurDeNiveau(niveau, moi.niveau)
            local idQ = id
            index = index + 1
            -- Clic : deplier la quete ici (ce qu'il faut y faire) ; clic droit :
            -- sa page dans QuestCore.
            local sR = Reglages()
            local ouverte = sR.depliees[id] == true
            y = Poser(index, y, string.format("|cff%02x%02x%02x[%d]|r ", math.floor(r * 255), math.floor(g * 255), math.floor(b * 255), niveau)
                .. (NS.ref.NomDeQuete(id, moi) or ("#" .. id)), { uneLigne = true, retrait = 8, marque = MARQUE[e],
                couleur = COUL[e] or { 0.8, 0.8, 0.8 }, droite = ETAT[e], couleurDroite = COUL[e],
                survol = function(tt) NS.ref.InfobulleDeLaBase(tt, idQ, moi) end,
                auClic = function(_, bouton)
                    if bouton == "RightButton" then
                        if NS.fenetre and NS.fenetre.OuvrirQuete then NS.fenetre.OuvrirQuete(moi.cle, idQ) end
                        return
                    end
                    sR.depliees[idQ] = not sR.depliees[idQ] or nil
                    suivi.Rendre()
                end })
            local q = moi.quetes and moi.quetes[id]
            if ouverte and e ~= "cours" then
                -- Ce qu'il y a a savoir : chez qui la prendre ou la rendre, et
                -- ce qu'elle demande.
                -- Personnages et objets du monde (avec leur endroit).
                local champ = NS.ref.Lire("QuestDB", id, e == "rendre" and "finishedBy" or "startedBy")
                local parQuelquUn = type(champ) == "table" and ((type(champ[1]) == "table" and champ[1][1]) or (type(champ[2]) == "table" and champ[2][1]))
                local liste = parQuelquUn and (e == "rendre" and NS.ref.Receveurs(id) or NS.ref.Donneurs(id)) or {}
                local qui = liste[1]
                if qui then
                    local modele = e == "rendre" and (NS.ref.RenduAUnObjet(id) and L.TRACK_FIND_OBJECT or L.GUIDE_DO_TURNIN) or L.GUIDE_DO_PICKUP
                    index = index + 1
                    y = Poser(index, y, string.format(modele, qui),
                        { retrait = 30, uneLigne = true, couleur = { 0.8, 0.8, 0.8 }, police = "GameFontNormalSmall" })
                end
                local textes = NS.ref.Lire("QuestDB", id, "objectivesText")
                for _, t in ipairs(type(textes) == "table" and textes or {}) do
                    local ligne = tostring(t):match("^%s*(.-)%s*$")
                    if ligne ~= "" then
                        index = index + 1
                        y = Poser(index, y, ligne, { retrait = 30, couleur = { 0.6, 0.6, 0.6 }, police = "GameFontNormalSmall" })
                    end
                end
            end
            if e == "cours" and q then
                for _, o in ipairs(q.objectifs or {}) do
                    if not o.fait and o.texte and o.texte ~= "" then
                        index = index + 1
                        y = Poser(index, y, TexteObjectif(o), { retrait = 30, uneLigne = true, couleur = { 0.8, 0.8, 0.8 },
                            police = "GameFontNormalSmall" })
                    end
                end
            end
            -- Tout le reste (comment l'obtenir, ou aller, recit, recompenses)
            -- est dans QuestCore : un clic l'y ouvre.
            if ouverte and NS.fenetre and NS.fenetre.OuvrirQuete then
                local idD = id
                index = index + 1
                y = Poser(index, y, L.TRACK_MORE_DETAILS, { retrait = 30, uneLigne = true, couleur = { 1, 0.82, 0 },
                    police = "GameFontNormalSmall",
                    auClic = function() NS.fenetre.OuvrirQuete(moi.cle, idD) end })
            end
            y = y + 2
        end
        y = y + 4
        for k = 2, math.min(#arrets, 4) do
            local a = arrets[k]
            index = index + 1
            y = Poser(index, y, L.ROUTE_PLAN_NEXT .. "  " .. (a.nom or "") .. "  (" .. #a.ids .. ")", { uneLigne = true,
                couleur = { 0.6, 0.6, 0.6 }, police = "GameFontNormalSmall" }) + 2
        end
        if #arrets > 4 then
            index = index + 1
            y = Poser(index, y, string.format(L.ROUTE_PLAN_MORE, #arrets - 4), { uneLigne = true,
                couleur = { 1, 1, 1 }, police = "GameFontDisableSmall" }) + 2
        end
        return index, y + 8
    end
    local S = NS.suite or _G.CoreSuite
    local e = S and S.EtatGuidage and S.EtatGuidage()
    local etapes = type(e) == "table" and e.etapes or nil
    if not (etapes and etapes[1]) then
        -- Rien a viser (zone finie pour l'instant) : le dire, ligne par ligne.
        local detail = type(e) == "table" and type(e.detail) == "string" and e.detail or nil
        if not detail then return index, y end
        local k = 0
        for ligne in string.gmatch(detail, "[^\n]+") do
            k = k + 1
            index = index + 1
            y = Poser(index, y, ligne, { uneLigne = true, couleur = k == 1 and { 1, 0.82, 0 } or { 0.7, 0.7, 0.7 },
                police = k == 1 and "GameFontNormal" or "GameFontNormalSmall" }) + (k == 1 and 4 or 2)
        end
        return index, y + 6
    end
    local rangs = {}
    for k, id in ipairs(pc.etapes or {}) do rangs[id] = k end
    for k = 1, math.min(3, #etapes) do
        local pt = etapes[k]
        local etat = pt.etatQuete or (pt.id and NS.parcours.EtatEtape(moi, pt.id)) or "prendre"
        local action = (etat == "rendre" and L.ROUTE_PLAN_TURNIN) or (etat == "cours" and L.ROUTE_PLAN_DO) or L.ROUTE_PLAN_TAKE
        local numero = pt.id and rangs[pt.id]
        local quoi = tostring(pt.titre or "?")
        local texte = (numero and (numero .. ". ") or "") .. action .. " : " .. quoi
        index = index + 1
        y = Poser(index, y, (k == 1 and L.ROUTE_PLAN_NOW or L.ROUTE_PLAN_NEXT) .. "  " .. texte, { uneLigne = true,
            couleur = k == 1 and (COULEURS_ACTION[etat] or { 1, 1, 1 }) or { 0.7, 0.7, 0.7 },
            police = k == 1 and "GameFontNormal" or "GameFontNormalSmall" }) + (k == 1 and 4 or 2)
    end
    return index, y + 6
end

-- Classe et metiers (Core/ClasseMetiers.lua) : toutes les quetes de classe,
-- puis celles de chaque metier, par niveau puis par chaine, une ligne par
-- quete avec son etat a droite ; bloquee, la raison dessous, en une ligne.
-- Une chaine de plusieurs quetes a son titre (clic : la replier) ; une
-- chaine finie est repliee tant que le joueur ne l'ouvre pas.
local MARQUE_PERM = { faite = "fait", rendre = true, cours = false, prendre = "prendre", bloquee = "suite" }
local COULEUR_PERM = { faite = { 0.25, 0.9, 0.25 }, rendre = { 0.31, 0.82, 0.41 }, cours = { 1, 0.82, 0 },
    prendre = { 1, 0.82, 0 }, bloquee = { 0.6, 0.6, 0.6 } }
local DROITE_PERM = { rendre = "TRACK_SECTION_DONE", cours = "TRACK_SECTION_ACTIVE", prendre = "STORY_TO_TAKE", faite = "PERM_DONE" }
-- L'avancement d'une partie, comme celui d'un itineraire (« 18 % ») : un
-- pourcentage, pour ne pas se lire comme un nombre de quetes. 100 % : tout
-- est fait, jamais avant.
-- (Core/ClasseMetiers.lua : le meme calcul pour la fenetre.)
local function PourcentPermanent(f, tot) return NS.classeMetiers.Pourcent(f, tot) end
-- Les onglets permanents de l'itineraire et leur source : Classe et metiers
-- (Core/ClasseMetiers.lua) ou les suites remarquables (Core/Remarquables.lua),
-- qui ont les memes fonctions (Suivi, Suivre, Tout, AGuider). Pour chacun,
-- ses textes (cles de langue) : suivre, guider, ne plus suivre.
PERMANENTS = {
    classe = { source = function() return NS.classeMetiers end, suivre = "PERM_FOLLOW_CLASS", guider = "PERM_GUIDE_CLASS",
        demander = "PERM_UNFOLLOW_ASK" },
    metiers = { source = function() return NS.classeMetiers end, suivre = "PERM_FOLLOW_PROFS", guider = "PERM_GUIDE_PROFS",
        demander = "PERM_UNFOLLOW_ASK" },
    remarquables = { source = function() return NS.remarquables end, suivre = "NOTABLE_FOLLOW", guider = "NOTABLE_GUIDE",
        demander = "NOTABLE_UNFOLLOW_ASK" },
}
-- Compte d'un onglet : faisables maintenant, faites, total. Le premier est
-- le chiffre de l'onglet rond, et celui de « A faire maintenant (N) ».
local function CompterPermanent(tout, quoi) return NS.classeMetiers.Compter(tout, quoi) end

-- quoi : "classe" (l'onglet Quetes de classe), "metiers" (Quetes de metiers)
-- ou "remarquables" (Suites remarquables) : une cle de PERMANENTS.
local function RendreClasseMetiers(moi, index, y, quoi)
    local s = Reglages()
    local def = PERMANENTS[quoi]
    local CM = def and def.source()
    if not (CM and moi and CM.Suivi(quoi)) then
        index = index + 1
        y = Poser(index, y, L.PERM_NOT_FOLLOWED, { uneLigne = true, couleur = { 0.6, 0.6, 0.6 } })
        -- Suivre d'ici, sans passer par ClassCore ou CraftCore.
        if CM and moi then
            index = index + 1
            y = Poser(index, y, L[def.suivre],
                { uneLigne = true, couleur = { 1, 0.82, 0 }, auClic = function() CM.Suivre(quoi, true) end })
        end
        return index, y
    end
    s.permOuverts = type(s.permOuverts) == "table" and s.permOuverts or {}
    local ouverts = s.permOuverts
    local tout = CM.Tout(moi)
    local PLUS, MOINS = "Interface\\Buttons\\UI-PlusButton-Up", "Interface\\Buttons\\UI-MinusButton-Up"
    local function DonjonDe(id) return NS.donjons and NS.donjons.DeQuete and NS.donjons.DeQuete(id) end
    -- Exactement comme un itineraire de donjon : deux niveaux seulement. La
    -- quete (rond du jeu, [niveau] nom, etat a droite), puis ses details en
    -- retrait de 22 ; les quetes d'une suite reliees par le trait vertical.
    -- suivante : une quete qui vient apres, pas encore faisable (comme les
    -- suivantes d'une suite du journal) : en gris, sans etat ni raison.
    local GRIS_SUITE = { 0.55, 0.55, 0.55 }
    local function LigneQuete(e, rang, suivante)
        local r, g, b = NS.ref.CouleurDeNiveau(e.niveauQuete or 0, moi.niveau)
        local c = suivante and GRIS_SUITE or COULEUR_PERM[e.etat] or COULEUR_PERM.bloquee
        local droite = not suivante and DROITE_PERM[e.etat] and L[DROITE_PERM[e.etat]] or nil
        local idQ = e.id
        local afaire = e.etat ~= "faite"
        local texteD = afaire and TexteDonjon(idQ)
        -- Les lignes sous le titre, comme une etape d'itineraire.
        local details = {}
        if texteD then
            table.insert(details, { texteD, { 1, 0.82, 0 }, "GameFontNormalSmall" })
        end
        if not suivante and afaire and e.texte and (e.etat == "bloquee" or e.code == "objet") then
            table.insert(details, { e.texte, { 0.6, 0.6, 0.6 } })
        end
        -- La longue-vue : sur la premiere ligne sous le titre (sur le titre
        -- s'il n'y en a pas), le texte s'arretant avant elle.
        local voir = (afaire and not suivante) and function() VoirSurCarte(idQ, moi) end or nil
        local surTitre = voir and #details == 0
        -- Une suivante : le niveau en gris aussi, comme dans les suites du journal.
        local niveauTexte = suivante and string.format("[%d]", e.niveauQuete or 0)
            or string.format("|cff%02x%02x%02x[%d]|r", math.floor(r * 255), math.floor(g * 255), math.floor(b * 255),
            e.niveauQuete or 0)
        index = index + 1
        local haut = index
        y = Poser(index, y, (rang and (rang .. ". ") or "") .. (texteD and (NS.ref.IconeDonjon() .. " ") or "")
            .. niveauTexte .. " " .. e.nom, { uneLigne = true, titre = true,
            police = Police("ObjectiveTrackerHeaderFont", "GameFontNormal"), marque = suivante and "suite" or MARQUE_PERM[e.etat],
            couleur = c, droite = droite, couleurDroite = c,
            voir = surTitre and voir or nil, margeDroite = surTitre and 22 or nil,
            survol = function(tt) NS.ref.InfobulleDeLaBase(tt, idQ, moi) end,
            auClic = function()
                if NS.fenetre and NS.fenetre.OuvrirQuete then NS.fenetre.OuvrirQuete(moi.cle, idQ) end
            end })
        for k, l in ipairs(details) do
            index = index + 1
            y = Poser(index, y, l[1], { retrait = 22, couleur = l[2], police = l[3], uneLigne = true,
                voir = k == 1 and voir or nil, margeDroite = (k == 1 and voir) and 22 or nil })
        end
        y = y + 6
        return haut
    end
    -- Ce qu'une suite montre, comme les suites du journal (RendreAvecChaine) :
    -- finie (« Deja fait »), toutes ses quetes ; sinon, les quetes faites ne
    -- se montrent plus. Celles qui se font maintenant sont deroulees (etat,
    -- raison, longue-vue) ; a defaut (« Plus tard »), la premiere qui reste,
    -- avec ce qui la bloque. Les autres suivent en gris. Le numero reste la
    -- place de la quete dans la suite (deux faites : la suite commence a 3).
    -- Rend { { e, rang, suivante } } et le nombre de quetes deroulees.
    -- (Core/ClasseMetiers.lua : la meme regle pour la fenetre.)
    local function Lignes(c) return NS.classeMetiers.LignesDeSuite(c) end
    local function Suite(c)
        -- Une suite remarquable : son nom, puis pourquoi elle l'est, une
        -- ligne chacun, avant ses quetes.
        if c.pourquoi then
            -- Chaque suite remarquable est une partie a elle : separee des
            -- autres, avec son propre Guider (ses quetes faisables maintenant).
            local ids = {}
            if moi and moi.cle == NS.ClePersonnage() and not c.finie then
                for _, e in ipairs(c.etapes or {}) do
                    if e.id and e.etat ~= "faite" and e.etat ~= "bloquee" then table.insert(ids, e.id) end
                end
            end
            index = index + 1
            y = Poser(index, y, c.titre or "", { uneLigne = true, couleur = { 1, 1, 1 }, police = "GameFontNormal",
                separateur = true,
                guider = #ids > 0 and { type = "quetes", params = { ids = ids, suite = true } } or nil }) + 2
            index = index + 1
            y = Poser(index, y, c.pourquoi, { uneLigne = true, couleur = { 0.6, 0.6, 0.6 }, police = "GameFontNormalSmall" }) + 4
        end
        local hauts = {}
        for _, l in ipairs((Lignes(c))) do
            local e = l.e
            local prefixe = l.rang and (l.rang .. ". ") or nil
            -- Le detail complet, comme partout dans le suivi : une quete du
            -- journal comme dans l'onglet Quetes (objectifs, recompenses...),
            -- une quete a prendre comme une etape d'itineraire (recompense,
            -- objectifs, chez qui la prendre). Les autres : une ligne et sa raison.
            if not l.suivante and (e.etat == "cours" or e.etat == "rendre") and moi.quetes and moi.quetes[e.id] then
                table.insert(hauts, index + 1)
                index, y = RendreQuete(moi, moi.quetes, e.id, index, y, prefixe)
            elseif not l.suivante and e.etat == "prendre" then
                table.insert(hauts, index + 1)
                index, y = RendreEtapeBase(moi, e.id, l.rang, "prendre", index, y)
            else
                table.insert(hauts, LigneQuete(e, l.rang, l.suivante))
            end
        end
        for k = 1, #hauts - 1 do Trait(Ligne(hauts[k]), Ligne(hauts[k + 1])) end
        y = y + 4
    end
    local montrees = {}
    for _, sec in ipairs(tout.sections) do
        if NS.classeMetiers.DansOnglet(sec, quoi) then table.insert(montrees, sec) end
    end
    for _, sec in ipairs(montrees) do
        local maintenant, plusTard, faites = NS.classeMetiers.Grouper(sec)
        -- L'en-tete, comme celui d'un itineraire : se replie au clic.
        local cleSec = sec.cle .. ":sec"
        local ouvert = ouverts[cleSec]
        if ouvert == nil then ouvert = true end
        local etait = ouvert
        local total = sec.total or 0
        index = index + 1
        y = Poser(index, y, sec.titre, { police = "GameFontNormal", zone = true, uneLigne = true,
            couleur = ouvert and { 1, 0.82, 0 } or { 0.7, 0.7, 0.7 },
            marqueTexture = ouvert and MOINS or PLUS,
            droite = total > 0 and (PourcentPermanent(sec.faites, total) .. " %") or nil,
            couleurDroite = total > 0 and sec.faites >= total and { 0.31, 0.82, 0.41 } or { 1, 1, 1 },
            separateur = index > 1, apres = 4,
            guider = (function()
                -- Guider cette partie : ses quetes faisables maintenant.
                local ids = {}
                for _, c in ipairs(maintenant) do
                    for _, e in ipairs(c.etapes or {}) do
                        if e.id and e.etat ~= "faite" and e.etat ~= "bloquee" then table.insert(ids, e.id) end
                    end
                end
                return #ids > 0 and { type = "quetes", params = { ids = ids, suite = true } } or nil
            end)(),
            auClic = function() ouverts[cleSec] = not etait suivi.Rendre() end })
        if ouvert then
            if sec.vide then
                index = index + 1
                y = Poser(index, y, sec.vide, { retrait = 22, couleur = { 0.6, 0.6, 0.6 }, uneLigne = true }) + 6
            end
            -- Les rubriques, comme celles d'un donjon (avant d'entrer, dedans...).
            -- Le nombre entre parentheses : les quetes deroulees dessous (pas
            -- les suivantes en gris) ; pour « A faire maintenant », celles qui
            -- se font maintenant, le chiffre de l'onglet rond.
            local function Groupe(titre, liste, couleur)
                if #liste == 0 then return end
                local n = 0
                for _, c in ipairs(liste) do n = n + select(2, Lignes(c)) end
                index = index + 1
                y = Poser(index, y, titre .. " (" .. n .. ")", { uneLigne = true, couleur = couleur,
                    police = "GameFontNormalSmall" }) + 2
                for _, c in ipairs(liste) do Suite(c) end
            end
            if #maintenant == 0 and #(sec.chaines or {}) > 0 then
                index = index + 1
                y = Poser(index, y, L.PERM_NOTHING_NOW, { uneLigne = true, couleur = { 0.6, 0.6, 0.6 },
                    police = "GameFontNormalSmall" }) + 6
            end
            Groupe(L.PERM_GROUP_NOW, maintenant, { 1, 0.82, 0 })
            Groupe(L.PERM_GROUP_LATER, plusTard, { 0.6, 0.6, 0.6 })
            Groupe(L.PERM_GROUP_DONE, faites, { 0.31, 0.82, 0.41 })
        end
        y = y + 4
    end
    return index, y
end

-- Le guide : quand un guidage est en cours, ce qu'il faut faire, dans
-- l'ordre, une action par ligne (prendre, faire, rendre), numerotee comme
-- sur la carte. Le meme ordre que la fleche : le trajet le plus court.

RendreVueParcours = function(moi, index, y)
    local s = Reglages()
    local categorie = s.routeCategorie or "divers"
    if categorie == "recolte" then return RendreTournee(index, y) end
    if PERMANENTS[categorie] then return RendreClasseMetiers(moi, index, y, categorie) end
    local cle = NS.ClePersonnage()
    -- Les parcours termines s'en vont d'eux-memes (et leur guidage avec).
    if moi and NS.parcours and NS.parcours.Nettoyer then
        for _, idR in ipairs(NS.parcours.Nettoyer(cle, moi)) do
            if type(s.parcoursOuverts) == "table" then s.parcoursOuverts[idR] = nil end
            if NS.carte and NS.carte.Invalider then NS.carte.Invalider() end
        end
    end
    local liste = {}
    for _, pc in ipairs((moi and NS.parcours) and NS.parcours.Liste(cle) or {}) do
        if CategorieDe(pc) == categorie then table.insert(liste, pc) end
    end
    if #liste == 0 then
        index = index + 1
        y = Poser(index, y, L.TRACK_NO_ROUTE, { couleur = { 0.6, 0.6, 0.6 } })
        return index, y
    end
    -- Plusieurs parcours peuvent etre ouverts a la fois ; le dernier choisi
    -- est celui du bouton Guider.
    local choisi = NS.parcours.Trouver(cle, s.parcoursChoisi)
    if not choisi or CategorieDe(choisi) ~= categorie then choisi = liste[1] end
    s.parcoursChoisi = choisi.id
    s.parcoursOuverts = type(s.parcoursOuverts) == "table" and s.parcoursOuverts or {}
    if next(s.parcoursOuverts) == nil then s.parcoursOuverts[choisi.id] = true end
    for _, pc in ipairs(liste) do
        local faites, total, pct, _, pourLeNiveau = NS.parcours.Avancement(moi, pc)
        -- Tout ce qui se fait a votre niveau est fait : le parcours se replie
        -- une fois (on passe a autre chose) ; il se rouvre a la demande.
        if pourLeNiveau and pc.repliePourNiveau ~= moi.niveau then
            pc.repliePourNiveau = moi.niveau
            s.parcoursOuverts[pc.id] = nil
        elseif not pourLeNiveau then
            pc.repliePourNiveau = nil
        end
        local ouvert = s.parcoursOuverts[pc.id] == true
        local idP = pc.id
        index = index + 1
        -- Meme hierarchie que l'onglet Quetes : le parcours comme une zone,
        -- ses etapes comme des quetes.
        y = Poser(index, y, pc.nom, { police = "GameFontNormal", zone = true, uneLigne = true,
            couleur = ouvert and { 1, 0.82, 0 } or { 0.7, 0.7, 0.7 },
            marqueTexture = ouvert and "Interface\\Buttons\\UI-MinusButton-Up" or "Interface\\Buttons\\UI-PlusButton-Up",
            droite = pct .. " %", couleurDroite = pct >= 100 and { 0.31, 0.82, 0.41 } or { 1, 1, 1 },
            separateur = index > 1, apres = 4,
            guider = (cle == NS.ClePersonnage() and not (total > 0 and faites >= total) and not pourLeNiveau) and { type = "parcours", params = { uid = pc.uid } } or nil,
            survol = pc.genre == "zone" and function(tt) NS.ref.InfobulleDeZone(tt, moi, pc) end or nil,
            auClic = function(_, bouton)
                if bouton == "RightButton" then NS.fenetre.OuvrirParcours() return end
                s.parcoursOuverts[idP] = not s.parcoursOuverts[idP] or nil
                s.parcoursChoisi = idP
                suivi.Rendre()
            end })
        if ouvert then
            if total > 0 and faites >= total then
                -- Tout est fait : plus rien a montrer, le bouton Supprimer
                -- est en bas du suivi.
                index = index + 1
                y = Poser(index, y, L.ROUTE_ALL_DONE, { retrait = 22, couleur = { 0.31, 0.82, 0.41 } }) + 6
            else
                -- La petite carte d'une etape : la garder dans l'itineraire
                -- (guidage et carte) ou l'en retirer ; retiree, elle reste en
                -- bas, grisee, pour la remettre.
                -- Trois groupes lisibles : en cours (quetes prises), a faire
                -- (a prendre), fait (en vert, coche) ; le numero reste celui
                -- du parcours.
                if pourLeNiveau then
                    -- Pas finie, mais rien de plus a faire a votre niveau.
                    index = index + 1
                    y = Poser(index, y, L.ROUTE_DONE_FOR_LEVEL, { retrait = 22, uneLigne = true, couleur = { 1, 0.82, 0 } })
                    index = index + 1
                    y = Poser(index, y, L.ROUTE_DONE_FOR_LEVEL_LATER, { retrait = 22, uneLigne = true,
                        couleur = { 0.5, 0.5, 0.55 }, police = "GameFontHighlightSmall" }) + 6
                end
                local enCours, aRendre, aFaire, faites, horsPortee = {}, {}, {}, {}, {}
                local dansLeTrajet = {}
                for _, id in ipairs(pc.etapes) do dansLeTrajet[id] = true end
                local CMq = NS.classeMetiers
                for rang, id in ipairs(pc.etapes) do
                    local e = NS.parcours.EtatEtape(moi, id)
                    -- Une quete d'un metier que vous n'avez pas : pas montree.
                    if e == "ecartee" or (e == "prendre" and CMq and CMq.PasPourMoi and CMq.PasPourMoi(id)) then e = "horsSujet" end
                    local q = moi.quetes[id]
                    -- Une etape rendue dont la suite continue : la suivante
                    -- prend sa place (prise, a rendre ou a prendre).
                    local suite = e == "faite" and SuiteRestante(moi, id)
                    if suite and dansLeTrajet[suite] then suite = nil end
                    if e == "horsSujet" then
                        -- rien
                    elseif (e == "cours" or e == "rendre") and q then
                        table.insert(q.complete == true and aRendre or enCours, { rang = rang, id = id })
                    elseif suite and moi.quetes[suite] then
                        table.insert(moi.quetes[suite].complete == true and aRendre or enCours, { rang = rang, id = suite })
                    elseif suite and NS.parcours.HorsDePortee(moi, suite) then
                        table.insert(horsPortee, { rang = rang, id = suite, suite = true })
                    elseif suite then
                        table.insert(aFaire, { rang = rang, id = suite, suite = true })
                    elseif e == "faite" then
                        table.insert(faites, { rang = rang, id = id })
                    elseif NS.parcours.HorsDePortee(moi, id) then
                        table.insert(horsPortee, { rang = rang, id = id, e = e })
                    else
                        table.insert(aFaire, { rang = rang, id = id, e = e })
                    end
                end
                -- Les quatre groupes : meme titre, meme retrait ; les quetes y
                -- gardent leur presentation habituelle.
                local function Groupe(titre, n, couleur, liste)
                    -- Une rubrique (a prendre, en cours, a rendre, fait ; avant,
                    -- dedans, au retour d'un donjon) : un vrai titre, avec son
                    -- trait fin au-dessus, pour savoir ou l'on est meme dans une
                    -- longue liste ; celles d'un donjon ont leur propre Guider.
                    local ids
                    if liste and cle == NS.ClePersonnage() then
                        ids = {}
                        for _, t in ipairs(liste) do table.insert(ids, t.id) end
                    end
                    index = index + 1
                    y = Poser(index, y + 4, titre .. "  " .. n, { uneLigne = true, couleur = couleur,
                        police = "GameFontNormal", miniFilet = true, retrait = 4,
                        guider = ids and #ids > 0 and { type = "quetes", params = { ids = ids, suite = true } } or nil }) + 4
                end
                -- Quetes d'un donjon : rangees selon le moment, pour qu'on sache
                -- tout de suite quoi faire avant d'entrer, quoi faire dedans,
                -- et quoi rendre au retour.
                if pc.genre == "kit" and NS.donjons and NS.donjons.DeQuete then
                    local avant, dedans, retour = {}, {}, {}
                    local function Dedans(id) return NS.donjons.DeQuete(id) ~= nil end
                    for _, t in ipairs(enCours) do table.insert(Dedans(t.id) and dedans or avant, t) end
                    -- Une quete qui se prend dans le donjon : sa rubrique.
                    local function SePrendDedans(id) return NS.donjons.SePrendDedans and NS.donjons.SePrendDedans(id) end
                    for _, t in ipairs(aFaire) do table.insert(SePrendDedans(t.id) and dedans or avant, t) end
                    -- Au retour : seulement les quetes du donjon ; un maillon
                    -- de suite a rendre se rend avant d'entrer.
                    for _, t in ipairs(aRendre) do table.insert(Dedans(t.id) and retour or avant, t) end
                    table.sort(avant, function(a2, b2) return a2.rang < b2.rang end)
                    -- Une suite se montre une fois, entiere : par sa quete la plus
                    -- loin dans le trajet (sa chaine contient toutes les autres).
                    local chaines = {}
                    local function ChaineDe(id)
                        if chaines[id] == nil then chaines[id] = Chaine(moi, id) or false end
                        return chaines[id] or nil
                    end
                    local tous = {}
                    for _, t in ipairs(avant) do table.insert(tous, t.id) end
                    local function Racine(id)
                        local racine, long = id, #(ChaineDe(id) or {})
                        for _, u in ipairs(tous) do
                            local ch = u ~= id and ChaineDe(u)
                            if ch and #ch > long then
                                for _, c in ipairs(ch) do if c == id then racine, long = u, #ch break end end
                            end
                        end
                        return racine
                    end
                    -- Numeros suivis, dans l'ordre affiche, toutes rubriques.
                    local numero = 0
                    local function Etape(t, sansDonjon)
                        if dejaRendues[t.id] then return end
                        numero = numero + 1
                        -- Une quete d'une suite : la presentation des suites
                        -- (la premiere qui reste deroulee, les suivantes en
                        -- gris, reliees par le trait).
                        if moi.quetes[t.id] or t.suite or ChaineDe(t.id) then
                            local racine = sansDonjon and Racine(t.id) or t.id
                            index, y = RendreAvecChaine(moi, moi.quetes, racine, index, y, numero .. ". ",
                                { sansDonjon = sansDonjon })
                        else
                            local idQ = t.id
                            index, y = RendreEtapeBase(moi, t.id, numero, t.e, index, y, { actif = true, aide = L.ROUTE_STEP_HELP,
                                auClic = function()
                                    if suivi.PasserEtape then suivi.PasserEtape(idP, idQ) end
                                    suivi.Rendre()
                                end })
                        end
                    end
                    if #avant > 0 then
                        Groupe(L.KIT_BEFORE, #avant, { 1, 0.82, 0 }, avant)
                        for _, t in ipairs(avant) do Etape(t, true) end
                    end
                    if #dedans > 0 then
                        Groupe(L.KIT_INSIDE, #dedans, { 0.4, 0.75, 1 }, dedans)
                        for _, t in ipairs(dedans) do Etape(t) end
                    end
                    if #retour > 0 then
                        Groupe(L.KIT_AFTER, #retour, { 1, 0.6, 0.2 }, retour)
                        for _, t in ipairs(retour) do Etape(t) end
                    end
                    enCours, aRendre, aFaire = {}, {}, {}
                end
                -- Ce qui se fait sur un autre continent : mis de cote, en bas
                -- (le guidage ne traverse pas un continent tant qu'il reste a
                -- faire ici).
                local ailleurs = {}
                local function Trier(liste)
                    local ici = {}
                    for _, t in ipairs(liste) do
                        local autre = AutreContinent(t.id, moi)
                        if autre then t.continent = autre table.insert(ailleurs, t) else table.insert(ici, t) end
                    end
                    return ici
                end
                enCours, aRendre = Trier(enCours), Trier(aRendre)
                -- Itineraire de zone : un rendu hors de la zone se fait en la
                -- quittant (le guidage ne la quitte pas tant qu'il y reste a
                -- faire) ; il dit ou, et s'il ouvre une suite.
                local enPartant = {}
                local carteZone = pc.genre == "zone" and pc.zone and NS.carte and NS.carte.CarteDeZone
                    and NS.carte.CarteDeZone(pc.zone) or nil
                if carteZone and NS.guidage and NS.guidage.RenduHorsZone then
                    local garde = {}
                    for _, t in ipairs(aRendre) do
                        local okH, ou, suite = pcall(NS.guidage.RenduHorsZone, moi, t.id, carteZone)
                        if okH and ou then t.ou, t.ouvreSuite = ou, suite table.insert(enPartant, t)
                        else table.insert(garde, t) end
                    end
                    aRendre = garde
                end
                -- Itineraire guide : le plan en direct, en tete.
                if NS.guidage and NS.guidage.EstActif and NS.guidage.EstActif("parcours", { uid = pc.uid }) then
                    index, y = RendrePlan(moi, pc, index, y)
                end
                if #enCours > 0 then
                    Groupe(L.TRACK_SECTION_ACTIVE, #enCours, { 0.4, 0.75, 1 })
                    for _, t in ipairs(enCours) do
                        index, y = RendreAvecChaine(moi, moi.quetes, t.id, index, y, t.rang .. ". ")
                    end
                end
                local aRendreEnBas = aRendre
                aRendre = {}
                -- Deja montrees dans une suite plus haut : pas deux fois.
                local resteAFaire = {}
                for _, t in ipairs(aFaire) do if not dejaRendues[t.id] then table.insert(resteAFaire, t) end end
                aFaire = resteAFaire
                -- A prendre (prenables maintenant) puis a faire (plus tard :
                -- niveau, quete d'avant...) : un groupe chacun. L'itinéraire,
                -- lui, ne suit pas ces groupes : il suit le trajet.
                local aPrendre, plusTard = {}, {}
                for _, t in ipairs(aFaire) do
                    table.insert((t.e == "prendre" or (t.suite and NS.parcours.Prenable(moi, t.id))) and aPrendre or plusTard, t)
                end
                local function Etapes(liste, titre, couleur)
                    if #liste == 0 then return end
                    Groupe(titre, #liste, couleur)
                    for _, t in ipairs(liste) do
                        local idQ = t.id
                        local avant = index
                        if t.suite or Chaine(moi, t.id) then
                            index, y = RendreAvecChaine(moi, moi.quetes, t.id, index, y, t.rang .. ". ")
                        else
                        index, y = RendreEtapeBase(moi, t.id, t.rang, t.e, index, y, { actif = true, aide = L.ROUTE_STEP_HELP,
                            auClic = function()
                                if suivi.PasserEtape then suivi.PasserEtape(idP, idQ) end
                                suivi.Rendre()
                            end })
                        end
                        -- Itineraire de zone : pourquoi elle ne se fait pas
                        -- maintenant (niveau, prerequis, retiree...), en une ligne.
                        -- (Une fois par suite : ses autres quetes sont deja montrees.)
                        local pourquoi = index ~= avant and carteZone and NS.guidage.PourquoiPasMaintenant
                            and NS.guidage.PourquoiPasMaintenant(moi, t.id, carteZone, dansLeTrajet, pc.zone)
                        if pourquoi then
                            index = index + 1
                            y = Poser(index, y, pourquoi, { uneLigne = true, retrait = 22, couleur = { 0.5, 0.5, 0.55 },
                                police = "GameFontHighlightSmall" }) + 4
                        end
                    end
                end
                Etapes(aPrendre, L.STORY_TO_TAKE, { 1, 0.82, 0 })
                Etapes(plusTard, L.ROUTE_GROUP_TODO, { 0.9, 0.9, 0.9 })
                -- Plus tard, en montant de niveau : vous serez prevenu.
                local resteHors = {}
                for _, t in ipairs(horsPortee) do if not dejaRendues[t.id] then table.insert(resteHors, t) end end
                Etapes(resteHors, L.ROUTE_GROUP_OUT_OF_REACH, { 0.6, 0.65, 0.95 })
                -- Les quetes a rendre toujours sous celles a faire.
                if #aRendreEnBas > 0 then
                    Groupe(L.TRACK_SECTION_DONE, #aRendreEnBas, { 1, 0.6, 0.2 })
                    for _, t in ipairs(aRendreEnBas) do
                        index, y = RendreAvecChaine(moi, moi.quetes, t.id, index, y, t.rang .. ". ")
                    end
                end
                if #enPartant > 0 then
                    Groupe(L.ROUTE_GROUP_LEAVING, #enPartant, { 1, 0.6, 0.2 })
                    for _, t in ipairs(enPartant) do
                        index, y = RendreAvecChaine(moi, moi.quetes, t.id, index, y, t.rang .. ". ")
                        index = index + 1
                        y = Poser(index, y, string.format(t.ouvreSuite and L.ROUTE_LEAVING_CHAIN or L.ROUTE_LEAVING_DETAIL, t.ou),
                            { uneLigne = true, retrait = 22, couleur = { 0.5, 0.5, 0.55 }, police = "GameFontHighlightSmall" }) + 4
                    end
                end
                if #ailleurs > 0 then
                    Groupe(L.ROUTE_GROUP_ELSEWHERE, #ailleurs, { 0.55, 0.55, 0.65 })
                    for _, t in ipairs(ailleurs) do
                        local niveau = tonumber(NS.ref.Lire("QuestDB", t.id, "questLevel")) or 0
                        index = index + 1
                        y = Poser(index, y, string.format("%d. [%d] %s", t.rang, niveau, NS.ref.NomDeQuete(t.id, moi)),
                            { uneLigne = true, couleur = { 0.6, 0.6, 0.7 }, police = "GameFontNormalSmall" }) + 1
                        index = index + 1
                        y = Poser(index, y, string.format(L.ROUTE_ELSEWHERE_DETAIL, t.continent), { uneLigne = true, retrait = 22,
                            couleur = { 0.5, 0.5, 0.55 }, police = "GameFontHighlightSmall" }) + 4
                    end
                end
                if #faites > 0 then
                    Groupe(L.ROUTE_GROUP_DONE, #faites, { 0.25, 0.9, 0.25 })
                    for _, t in ipairs(faites) do
                        -- Comme un titre de quete : meme police, meme place, avec
                        -- le rond du jeu et son point d'interrogation en vert.
                        local niveau = tonumber(NS.ref.Lire("QuestDB", t.id, "questLevel")) or 0
                        index = index + 1
                        y = Poser(index, y, string.format("%d. [%d] %s", t.rang, niveau, NS.ref.NomDeQuete(t.id, moi)),
                            { uneLigne = true, titre = true, marque = "fait", couleur = { 0.25, 0.9, 0.25 },
                            police = Police("ObjectiveTrackerHeaderFont", "GameFontNormal") }) + 4
                    end
                end
                local retirees = {}
                for idR in pairs(type(pc.ignorees) == "table" and pc.ignorees or {}) do
                    if NS.parcours.EtatEtape(moi, idR) ~= "faite" then table.insert(retirees, idR) end
                end
                table.sort(retirees)
                for _, idR in ipairs(retirees) do
                    local idQ = idR
                    index = index + 1
                    y = Poser(index, y, NS.ref.NomDeQuete(idR, moi), { uneLigne = true, couleur = { 0.5, 0.5, 0.5 },
                        police = "GameFontNormalSmall",
                        pion = { actif = false, aide = L.ROUTE_STEP_HELP, auClic = function()
                            NS.parcours.RemettreEtape(cle, idP, idQ)
                            if suivi.RafraichirTrajet then pcall(suivi.RafraichirTrajet) end
                            suivi.Rendre()
                        end } }) + 4
                end
            end
            y = y + 4
        end
    end
    return index, y
end

function suivi.Rendre()
    if not cadre then return end
    local ok, souci = pcall(function()
        local s = Reglages()
        local moi = NS.base.Perso(NS.ClePersonnage())
        local quetes = moi and moi.quetes or {}
        local ids = {}
        local filtre = NS.base.FiltreARendre()
        local nRendre = 0
        for id, q in pairs(quetes) do
            if q.complete == true then nRendre = nRendre + 1 end
            if filtre then
                if q.complete == true then table.insert(ids, id) end
            elseif q.complete ~= true or s.termineesDansQuetes then
                table.insert(ids, id)
            end
        end
        local total = 0
        for _ in pairs(quetes) do total = total + 1 end
        -- Tri choisi en bas du suivi : difficulte (grises, vertes, jaunes,
        -- oranges, rouges), XP ou or rapportes, du plus au moins ou l'inverse.
        local tri = TRIS[s.tri] and s.tri or "difficulte"
        local function Valeur(q)
            if tri == "difficulte" then return Difficulte(q.niveau, moi and moi.niveau) end
            local r = q.recompenses or {}
            if tri == "xpPlus" or tri == "xpMoins" then return tonumber(r.xp) or 0 end
            return tonumber(r.argent) or 0
        end
        local decroissant = tri == "xpPlus" or tri == "orPlus"
        table.sort(ids, function(a, b)
            local qa, qb = quetes[a], quetes[b]
            local va, vb = Valeur(qa), Valeur(qb)
            if va ~= vb then
                if decroissant then return va > vb end
                return va < vb
            end
            if (qa.niveau or 0) ~= (qb.niveau or 0) then return (qa.niveau or 0) < (qb.niveau or 0) end
            return tostring(qa.titre) < tostring(qb.titre)
        end)
        if cadre.titre then cadre.titre:SetText(string.format(L.TRACK_TITLE, total)) end
        cadre.replier:SetNormalTexture(s.replie and "Interface\\Buttons\\UI-PlusButton-Up"
            or "Interface\\Buttons\\UI-MinusButton-Up")

        local corps = cadre.corps
        for _, l in ipairs(corps.lignes or {}) do l:Hide() end
        for _, t in ipairs(corps.traits or {}) do t:Hide() end
        traitsPoses = 0
        dejaRendues = {}
        cadre.defilement:SetShown(not s.replie)
        cadre.poignee:SetShown(not s.replie)
        if cadre.poigneeHaut then cadre.poigneeHaut:SetShown(cadre.poignee:IsShown()) end
        cadre.resume:SetShown(s.replie == true)
        -- Plus de saga : l'onglet revient aux quetes.
        local sagaIci = NS.saga and NS.saga.De(NS.ClePersonnage())
        local avecSaga = sagaIci ~= nil and sagaIci.mode == "depart" and not sagaIci.arretee
        -- L'initiation choisie reste choisie : seul un clic du joueur sur un
        -- autre onglet la quitte. Revenue d'un detour (une vue posee sans
        -- clic), elle reprend sa place ; finie ou arretee, elle s'oublie.
        if not avecSaga and (sagaIci == nil or sagaIci.arretee or sagaIci.mode ~= "depart") and NS.ClePersonnage() then
            s.vueSaga = nil
        end
        if avecSaga and s.sagaVerrou ~= false then s.vue, s.vuePerso, s.vueSaga = "saga", nil, true end
        if cadre.cadenas then
            cadre.cadenas:SetShown(avecSaga)
            local ferme = avecSaga and s.sagaVerrou ~= false
            cadre.cadenas:SetNormalTexture(ferme and "Interface\\Buttons\\LockButton-Locked-Up" or "Interface\\Buttons\\LockButton-Unlocked-Up")
            cadre.cadenas:SetPushedTexture(ferme and "Interface\\Buttons\\LockButton-Locked-Down" or "Interface\\Buttons\\LockButton-Unlocked-Down")
        end
        if avecSaga and s.vue == "saga" then s.vueSaga = true end
        if avecSaga and s.vueSaga and s.vue == "quetes" and not s.vuePerso then s.vue = "saga" end
        if s.vue == "saga" and not avecSaga then s.vue = "quetes" end
        local vueEffective = (s.vue == "parcours" or s.vue == "favoris" or s.vue == "saga") and s.vue or (filtre and "rendre" or "quetes")
        if s.vuePerso then vueEffective = nil end
        for cle, b in pairs(cadre.vues) do b:Choisir(cle == vueEffective) end
        -- Onglets du haut : une icone et un compte (le nom au survol).
        local nFavoris = 0
        for _ in pairs(Favoris()) do nFavoris = nFavoris + 1 end
        local nCours = 0
        for _, q in pairs(quetes) do if q.complete ~= true then nCours = nCours + 1 end end
        local nParcours = NS.parcours and #NS.parcours.Liste(NS.ClePersonnage()) or 0
        cadre.vues.quetes:Compter(nCours)
        cadre.vues.rendre:Compter(nRendre)
        -- Onglet Itineraire : ses trois onglets a la place de ceux des quetes.
        local enItineraire = s.vue == "parcours" and not s.vuePerso
        for cleV, b in pairs(cadre.vues) do
            b:SetShown(not s.replie and not enItineraire and s.vue ~= "pvp" and (cleV ~= "saga" or avecSaga))
        end
        if avecSaga and cadre.vues.saga then
            local _, _, pctS = NS.saga.Avancement(moi or {}, NS.ClePersonnage())
            cadre.vues.saga:Compter((pctS or 0) .. " %")
        end
        local nDivers, nDonjons = 0, 0
        for _, pc in ipairs(NS.parcours and NS.parcours.Liste(NS.ClePersonnage()) or {}) do
            if CategorieDe(pc) == "donjons" then nDonjons = nDonjons + 1 else nDivers = nDivers + 1 end
        end
        -- La recolte n'est pas un itineraire de quetes : elle est dans MapCore.
        if s.routeCategorie == "recolte" then s.routeCategorie = nil end
        -- Classe et metiers : un onglet de plus, tant que l'objectif est suivi.
        local CM = NS.classeMetiers
        local avecPermanent = CM ~= nil and CM.Suivi()
        -- L'onglet Classe et metiers est toujours la ; non suivi, il propose de suivre.
        -- Premiere fois : la sorte du dernier parcours choisi.
        if not s.routeCategorie then
            local choisi = NS.parcours and NS.parcours.Trouver(NS.ClePersonnage(), s.parcoursChoisi)
            s.routeCategorie = choisi and CategorieDe(choisi) or (nDivers == 0 and nDonjons > 0 and "donjons") or "divers"
        end
        -- Les onglets ronds de l'onglet lateral choisi seulement : Itineraire
        -- (divers, donjons) ou Suites de quetes (classe, metiers, remarquables).
        local enSuites = PERMANENTS[s.routeCategorie] ~= nil
        if enSuites then s.derniereSuite = s.routeCategorie else s.dernierTrajet = s.routeCategorie end
        for cleR, b in pairs(cadre.vuesRoute or {}) do
            b:SetShown(not s.replie and enItineraire and (PERMANENTS[cleR] ~= nil) == enSuites)
            b:Choisir(cleR == s.routeCategorie)
        end
        if cadre.vuesRoute then
            cadre.vuesRoute.divers:Compter(nDivers)
            cadre.vuesRoute.donjons:Compter(nDonjons)
            -- Classe, metiers et suites remarquables : ce qui se fait maintenant.
            for quoi, def in pairs(PERMANENTS) do
                local src = def.source()
                local okP, toutP = pcall(function() return src and moi and src.Suivi(quoi) and src.Tout(moi) or nil end)
                cadre.vuesRoute[quoi]:Compter((okP and toutP) and (CompterPermanent(toutP, quoi)) or 0)
                cadre.vuesRoute[quoi]:SetShown(not s.replie and enItineraire and enSuites)
            end
        end
        cadre.filetHaut:SetShown(not s.replie)
        cadre.tout:Hide()
        cadre.trier:Hide()
        cadre.voirCarte:Hide()
        -- Bilan a rendre : quetes, XP et argent, et si l'XP suffit pour
        -- monter de niveau.
        local xpRendre, orRendre = 0, 0
        for _, q in pairs(quetes) do
            if q.complete == true then
                local r = q.recompenses or {}
                xpRendre = xpRendre + (tonumber(r.xp) or 0)
                orRendre = orRendre + (tonumber(r.argent) or 0)
            end
        end
        local bilan = cadre.bilan
        local manque = (NS.Appeler(UnitXPMax, "player") or 0) - (NS.Appeler(UnitXP, "player") or 0)
        local function XPDe(id)
            local q = quetes[id]
            local r = q and q.recompenses
            return tonumber(r and r.xp) or NS.ref.XPDeLaBase(id, moi and moi.niveau) or 0
        end
        local rangs = {}
        local function Titre(gauche, droite) table.insert(rangs, { genre = "titre", gauche = gauche, droite = droite }) end
        local function Detail(texte, couleur) table.insert(rangs, { genre = "detail", texte = texte, couleur = couleur }) end
        local function XP(n) return (n and n > 0) and (NS.ref.NombreLisible(n) .. " XP") or nil end
        local function Quetes(n) return string.format(n > 1 and L.TRACK_N_QUESTS or L.TRACK_1_QUEST, n) end
        -- Ce que montre l'onglet : le parcours choisi, ou les favoris.
        local srcBilan = s.vue == "parcours" and PERMANENTS[s.routeCategorie] and PERMANENTS[s.routeCategorie].source()
        if srcBilan and moi then
            -- Quetes de classe, de metiers ou suites remarquables : ce qui se
            -- fait maintenant.
            local n, f, tot = CompterPermanent(srcBilan.Tout(moi), s.routeCategorie)
            Titre(string.format(L.PERM_BILAN_NOW, n), tot > 0 and (PourcentPermanent(f, tot) .. " %") or nil)
        elseif s.vue == "parcours" and NS.parcours then
            local liste = NS.parcours.Liste(NS.ClePersonnage())
            -- Le bilan de ce qui est affiche : les parcours ouverts (a defaut,
            -- le parcours choisi), chaque quete comptee une fois.
            local ouverts = type(s.parcoursOuverts) == "table" and s.parcoursOuverts or {}
            local montres = {}
            for _, pc in ipairs(liste) do if ouverts[pc.id] then table.insert(montres, pc) end end
            if #montres == 0 then
                local pc = NS.parcours.Trouver(NS.ClePersonnage(), s.parcoursChoisi) or liste[1]
                if pc then montres = { pc } end
            end
            if #montres > 0 and moi then
                local reste, xp, vus = 0, 0, {}
                for _, pc in ipairs(montres) do
                    for _, id in ipairs(pc.etapes) do
                        if not vus[id] and NS.parcours.EtatEtape(moi, id) ~= "faite" then
                            vus[id] = true
                            reste = reste + 1
                            xp = xp + XPDe(id)
                        end
                    end
                end
                Titre(L.TRACK_COL_ROUTE .. " : " .. string.format(reste > 1 and L.TRACK_N_STEPS or L.TRACK_1_STEP, reste), XP(xp))
            end
        elseif s.vue == "saga" and moi and avecSaga then
            -- La saga : son chapitre et le temps qu'il reste.
            local cleS = NS.ClePersonnage()
            local _, _, pctS = NS.saga.Avancement(moi, cleS)
            Titre(L.SAGA_TITLE, pctS .. " %")
            local rangC, chC = NS.saga.Chapitre(moi, cleS)
            if chC then Detail(string.format(L.SAGA_CHAPTER_TITLE, rangC, chC.titre), { 1, 0.82, 0 }) end
            Detail(string.format(L.SAGA_ESTIMATE, NS.saga.TexteDuree(NS.saga.MinutesRestantes(moi, cleS))), { 0.85, 0.85, 0.85 })
        elseif s.vue == "favoris" then
            local n, xp = 0, 0
            for id in pairs(Favoris()) do n = n + 1 xp = xp + XPDe(id) end
            if n > 0 then Titre(L.TRACK_COL_FAV .. " : " .. Quetes(n), XP(xp)) end
        end
        -- Ce qu'il y a a rendre, puis la selection de l'onglet (cochees,
        -- terminees ou en cours).
        local nSel, xpSel, orSel = 0, 0, 0
        local ongletSel = OngletDeSelection()
        for idSel in pairs(ongletSel and Selection(ongletSel) or {}) do
            local qs = quetes[idSel]
            if qs and qs.complete ~= -1 then
                nSel = nSel + 1
                xpSel = xpSel + (tonumber(qs.recompenses and qs.recompenses.xp) or 0)
                orSel = orSel + (tonumber(qs.recompenses and qs.recompenses.argent) or 0)
            end
        end
        local niveauSuivant = (tonumber(NS.Appeler(UnitLevel, "player")) or 0) + 1
        if nRendre == 0 then
            Detail(L.TRACK_BILAN_NONE, { 0.6, 0.6, 0.6 })
        else
            Titre(L.TRACK_COL_TURNIN .. " : " .. Quetes(nRendre), XP(xpRendre))
            if orRendre > 0 then Detail(NS.ref.TexteArgent(orRendre), { 0.85, 0.85, 0.85 }) end
            if nSel > 0 then
                Titre(L.TRACK_COL_PATH .. " : " .. Quetes(nSel), XP(xpSel))
                if orSel > 0 then Detail(NS.ref.TexteArgent(orSel), { 0.85, 0.85, 0.85 }) end
            end
        end
        -- Prochain niveau : ce qui manque encore (lu en direct, remis a zero
        -- a chaque niveau), puis ce qu'apporte le rendu (ou la selection).
        if manque > 0 then
            Titre(string.format(L.TRACK_NEXT_LEVEL, niveauSuivant),
                string.format(L.TRACK_NEXT_LEVEL_LEFT, NS.ref.NombreLisible(manque)))
            local apport = nSel > 0 and xpSel or xpRendre
            if apport >= manque then
                Detail(string.format(L.TRACK_BAR_OK, niveauSuivant), { 0.31, 0.82, 0.41 })
            elseif apport > 0 then
                Detail(string.format(L.TRACK_NEXT_LEVEL_AFTER, NS.ref.NombreLisible(manque - apport)), { 0.6, 0.6, 0.6 })
            end
            -- L'autre voie, sans marcher : des monstres autour de vous.
            if apport < manque and NS.disponibles and NS.disponibles.ParLesMonstres then
                local alt = NS.disponibles.ParLesMonstres(manque - apport, niveauSuivant - 1)
                if alt then Detail(NS.disponibles.TexteMonstres(alt), { 0.75, 0.75, 0.75 }) end
            end
        end
        -- Boutons : trajet le plus court pour le niveau, et guidage du trajet.
        local boutons = {}
        -- Trajet niveau : dans la vue des quetes, pas dans celle d'un parcours
        -- (son propre trajet y a deja ses boutons).
        -- Onglet Parcours : le bouton guide le parcours affiche.
        local pcVue
        local categorie = s.routeCategorie or "divers"
        if s.vue == "parcours" and NS.parcours and categorie ~= "recolte" then
            pcVue = NS.parcours.Trouver(NS.ClePersonnage(), s.parcoursChoisi)
            if not pcVue or CategorieDe(pcVue) ~= categorie then
                pcVue = nil
                for _, pc in ipairs(NS.parcours.Liste(NS.ClePersonnage())) do
                    if not pcVue and CategorieDe(pc) == categorie then pcVue = pc end
                end
            end
        end
        -- Classe et metiers : Guider (ou Arreter), et Ne plus suivre (apres
        -- confirmation) ; rien d'autre.
        local defPerm = PERMANENTS[categorie]
        local srcPerm = defPerm and defPerm.source()
        if s.vue == "parcours" and srcPerm and srcPerm.Suivi(categorie) then
            local SG = NS.suite or _G.CoreSuite
            -- Un guidage par onglet : la classe seule, les metiers seuls, ou
            -- les suites remarquables seules.
            local params = { quoi = categorie }
            local ici = NS.guidage.EstActif("classeMetiers", params)
            -- Ce que Guider fera, dit precisement : combien de quetes, lesquelles.
            local moiG = NS.base.PersoParCle and NS.base.PersoParCle(NS.ClePersonnage())
            local okG, ag = pcall(srcPerm.AGuider, moiG, categorie)
            local nG = (okG and ag and #ag.ids) or 0
            table.insert(boutons, { ici and L.GUIDE_STOP or L.GUIDE_START,
                function() NS.guidage.Basculer("classeMetiers", params) end,
                string.format(L[defPerm.guider], nG) .. "\n\n" .. L.GUIDE_HELP })
            table.insert(boutons, { L.PERM_UNFOLLOW, function()
                Demander(L[defPerm.demander], function() srcPerm.Suivre(categorie, false) end)
            end, L.PERM_UNFOLLOW_HELP })
            if ici and SG and SG.PeutChangerDeGuide and SG.PeutChangerDeGuide() then
                table.insert(boutons, { L.GUIDE_SWITCH, function() SG.ChangerDeGuide() end, L.GUIDE_SWITCH_HELP })
            end
        end
        -- Recolte : guider la tournee de MapCore, ou l'effacer.
        if s.vue == "parcours" and categorie == "recolte" then
            local t = TourneeRecolte()
            local api = _G.MapCoreAPI
            if t and api then
                table.insert(boutons, { t.guide and L.GUIDE_STOP or L.GUIDE_START, function()
                    if api.BasculerTournee then pcall(api.BasculerTournee) end
                    suivi.Rendre()
                end, L.GUIDE_HELP })
                table.insert(boutons, { L.TRACK_FARM_CLEAR, function()
                    if api.EffacerTournee then pcall(api.EffacerTournee) end
                    suivi.Rendre()
                end })
            end
        end
        local S = NS.suite or _G.CoreSuite
        -- Le parcours affiche entierement fait : Supprimer (il disparait), a
        -- la place de Guider et de l'itineraire, qui n'ont plus rien a faire.
        -- Seulement celui qu'on regarde, jamais un autre.
        local fini
        if pcVue and NS.parcours and moi then
            local f, t = NS.parcours.Avancement(moi, pcVue)
            if t > 0 and f >= t then fini = pcVue end
        end

        if fini then
            local idF, nomF, uidF = fini.id, fini.nom, fini.uid
            table.insert(boutons, { L.ROUTE_DELETE, function()
                if NS.guidage.EstActif("parcours", { uid = uidF }) then S.Arreter("joueur") end
                NS.parcours.Supprimer(NS.ClePersonnage(), idF)
                if type(s.parcoursOuverts) == "table" then s.parcoursOuverts[idF] = nil end
                if NS.carte then NS.carte.Invalider() end
                suivi.Rendre()
            end, string.format(L.ROUTE_DELETE_TIP, nomF or "") })
            pcVue = nil
        end
        if pcVue then
            -- Chaque itineraire a son bouton Guider sur sa ligne : ici, seulement
            -- changer de guide pendant un guidage.
            local ici = NS.guidage.EstActif("parcours", { uid = pcVue.uid })
            if ici and S and S.PeutChangerDeGuide and S.PeutChangerDeGuide() then
                table.insert(boutons, { L.GUIDE_SWITCH, function() S.ChangerDeGuide() end, L.GUIDE_SWITCH_HELP })
            end
        elseif s.vue == "saga" then
            -- La saga : Guider (ou Arreter) toutes ses etapes, et sa page.
            local ici = NS.guidage.EstActif("saga", {})
            table.insert(boutons, { ici and L.GUIDE_STOP or L.GUIDE_START, function()
                NS.guidage.Basculer("saga", {})
                suivi.Rendre()
            end, L.SAGA_GUIDE_HELP .. "\n\n" .. L.GUIDE_HELP })
            table.insert(boutons, { L.SAGA_OPEN, function()
                if NS.fenetre and NS.fenetre.OuvrirPage then NS.fenetre.OuvrirPage("initiation") end
            end })
            -- Arreter le tutoriel : un vrai bouton, avec sa confirmation.
            table.insert(boutons, { L.SAGA_STOP, function() NS.saga.DemanderArret() end })
        elseif s.vue ~= "parcours" then
            -- Le bouton de l'onglet guide un objectif precis : A rendre, toutes
            -- les quetes terminees ; Quetes et Favoris, exactement les quetes
            -- cochees dans l'onglet (aucun bouton sans quete cochee). Arreter
            -- seulement quand c'est ce meme objectif qui est guide.
            local t, params = ObjectifDeLOnglet()
            if t and NS.guidage.EstActif(t, params) then
                table.insert(boutons, { L.GUIDE_STOP, function() NS.guidage.Basculer(false) end, L.GUIDE_HELP })
                if S and S.PeutChangerDeGuide and S.PeutChangerDeGuide() then
                    table.insert(boutons, { L.GUIDE_SWITCH, function() S.ChangerDeGuide() end, L.GUIDE_SWITCH_HELP })
                end
            elseif t == "rendus" and nRendre > 0 then
                table.insert(boutons, { L.GUIDE_START, function() NS.guidage.Lancer("rendus", {}) end,
                    string.format(L.GUIDE_WHAT_TURNIN, nRendre) .. "\n\n" .. L.GUIDE_HELP })
            elseif t == "quetes" then
                table.insert(boutons, { L.GUIDE_START, function() NS.guidage.Lancer("quetes", params) end,
                    string.format(L.GUIDE_WHAT_SEL, #params.ids) .. "\n\n" .. L.GUIDE_HELP })
            end
        end
        if #boutons > 0 then table.insert(rangs, { genre = "boutons", boutons = boutons }) end

        -- Pose des rangs.
        for _, r in ipairs(bilan.rangs) do r:Hide() end
        local yB = -8
        for k, d in ipairs(rangs) do
            local r = bilan:Rang(k)
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", bilan, "TOPLEFT", 0, yB)
            r:SetPoint("TOPRIGHT", bilan, "TOPRIGHT", 0, yB)
            r.gauche:Hide() r.droite:Hide()
            for _, b in ipairs(r.boutons) do b:Hide() end
            local hauteur, apres = math.max(14, Reglages().taille + 2), 3
            if d.genre == "titre" then
                r.gauche:SetFontObject("GameFontNormal")
                -- Meme echelle que la liste : titre de bloc, valeur au reglage.
                TailleSuivi(r.gauche, true)
                TailleSuivi(r.droite)
                r.gauche:ClearAllPoints()
                r.gauche:SetPoint("LEFT", r, "LEFT", 0, 0)
                r.gauche:SetText(d.gauche)
                r.gauche:SetTextColor(1, 0.82, 0)
                r.gauche:Show()
                r.droite:SetText(d.droite or "")
                r.droite:Show()
                hauteur = math.max(15, Reglages().taille + ECART_TITRE_BLOC + 3)
                if k > 1 then
                    -- Un peu d'air avant chaque titre, sauf le premier.
                    yB = yB - 4
                    r:ClearAllPoints()
                    r:SetPoint("TOPLEFT", bilan, "TOPLEFT", 0, yB)
                    r:SetPoint("TOPRIGHT", bilan, "TOPRIGHT", 0, yB)
                end
            elseif d.genre == "detail" then
                r.gauche:SetFontObject("GameFontHighlightSmall")
                TailleSuivi(r.gauche)
                r.gauche:ClearAllPoints()
                r.gauche:SetPoint("LEFT", r, "LEFT", 14, 0)
                -- Jamais au-dela du bord : une ligne trop longue est coupee.
                r.gauche:SetPoint("RIGHT", r, "RIGHT", -6, 0)
                r.gauche:SetJustifyH("LEFT")
                if r.gauche.SetWordWrap then r.gauche:SetWordWrap(false) end
                r.gauche:SetText(d.texte)
                r.gauche:SetTextColor(d.couleur[1], d.couleur[2], d.couleur[3])
                r.gauche:Show()
            elseif d.genre == "boutons" then
                -- Deux boutons de meme largeur, sur toute la largeur.
                yB = yB - 4
                r:ClearAllPoints()
                r:SetPoint("TOPLEFT", bilan, "TOPLEFT", 0, yB)
                r:SetPoint("TOPRIGHT", bilan, "TOPRIGHT", 0, yB)
                -- Deux par rangee ; un troisieme (Supprimer un parcours fini,
                -- par exemple) passe sur une rangee de plus.
                local n = #d.boutons
                for m, info in ipairs(d.boutons) do
                    local b = r.boutons[m] or r.NouveauBouton(m)
                    b:SetText(info[1])
                    b.action, b.aide = info[2], info[3]
                    b:ClearAllPoints()
                    local ligne = math.floor((m - 1) / 2)
                    local yL = -ligne * (HauteurBouton() + 4)
                    local seul = (m % 2 == 1) and (m == n)
                    if seul then
                        b:SetPoint("TOPLEFT", r, "TOPLEFT", 0, yL)
                        b:SetPoint("TOPRIGHT", r, "TOPRIGHT", 0, yL)
                    elseif m % 2 == 1 then
                        b:SetPoint("TOPLEFT", r, "TOPLEFT", 0, yL)
                        b:SetPoint("TOPRIGHT", r, "TOP", -2, yL)
                    else
                        b:SetPoint("TOPLEFT", r, "TOP", 2, yL)
                        b:SetPoint("TOPRIGHT", r, "TOPRIGHT", 0, yL)
                    end
                    b:Show()
                end
                local rangees = math.ceil(n / 2)
                hauteur, apres = rangees * HauteurBouton() + (rangees - 1) * 4, 0
            end
            r:SetHeight(hauteur)
            r:Show()
            yB = yB - hauteur - apres
        end
        bilan.hauteur = -yB + 6
        -- La liste s'arrete au-dessus du bilan, lui-meme au-dessus des
        -- boutons du bas quand il y en a.
        local function BasDeListe(avecBoutons)
            local bas = avecBoutons and (HauteurBouton() + 4) or 0
            bilan:ClearAllPoints()
            bilan:SetPoint("BOTTOMLEFT", cadre.zone, "BOTTOMLEFT", 0, bas)
            bilan:SetPoint("BOTTOMRIGHT", cadre.zone, "BOTTOMRIGHT", 0, bas)
            -- Le bilan : dans les quatre onglets (A rendre, prochain niveau,
            -- trajet), pour ne pas avoir a changer d'onglet.
            local avecBilan = not s.replie and not s.vuePerso and s.vue ~= "pvp"
            bilan:SetShown(avecBilan)
            local hauteurBilan = avecBilan and math.ceil(bilan.hauteur or 24) or -4
            bilan:SetHeight(hauteurBilan)
            cadre.defilement:SetPoint("BOTTOMRIGHT", cadre.zone, "BOTTOMRIGHT", 0, bas + hauteurBilan + 4)
        end
        pcall(PoserOngletsMembres, s.replie)
        pcall(PoserOngletsVues, s.replie, nParcours)
        if s.vuePerso and not s.replie and NS.groupe and NS.groupe.Etat(s.vuePerso) then
            cadre:SetHeight(math.min(math.max(s.hauteur or HAUTEUR, HAUTEUR_MINI), HauteurMaxi()))
            BasDeListe(false)
            local _, yFin = RendreVueMembre(moi, s.vuePerso, 0, 0)
            corps:SetHeight(math.max(yFin, 1))
            return
        end
        if s.vue == "favoris" and not s.replie then
            cadre:SetHeight(math.min(math.max(s.hauteur or HAUTEUR, HAUTEUR_MINI), HauteurMaxi()))
            BasDeListe(false)
            -- Le rond de la premiere quete deborde au-dessus de sa ligne : un
            -- peu d'air sous le filet, comme sous un titre de zone ailleurs.
            local _, yFin = RendreVueFavoris(moi, 0, 10)
            corps:SetHeight(math.max(yFin, 1))
            return
        end
        if s.vue == "pvp" and not s.replie and _G.PvPCoreAPI then
            cadre:SetHeight(math.min(math.max(s.hauteur or HAUTEUR, HAUTEUR_MINI), HauteurMaxi()))
            BasDeListe(false)
            local _, yFin = RendreVuePvp(0, 0)
            corps:SetHeight(math.max(yFin, 1))
            return
        end
        if s.vue == "saga" and not s.replie then
            cadre:SetHeight(math.min(math.max(s.hauteur or HAUTEUR, HAUTEUR_MINI), HauteurMaxi()))
            BasDeListe(false)
            local okS, _, yFin = pcall(RendreVueSaga, moi, 0, 0)
            if not okS then pcall(NS.base.NoterIncident, "suivi saga", _) yFin = 1 end
            corps:SetHeight(math.max(yFin or 1, 1))
            return
        end
        if s.vue == "parcours" and not s.replie then
            cadre:SetHeight(math.min(math.max(s.hauteur or HAUTEUR, HAUTEUR_MINI), HauteurMaxi()))
            BasDeListe(false)
            local _, yFin = RendreVueParcours(moi, 0, 0)
            corps:SetHeight(math.max(yFin, 1))
            return
        end
        if s.replie then
            -- Replie : la fenetre garde sa bordure entiere, avec une ligne de
            -- resume ; jamais un cadre coupe.
            TailleSuivi(cadre.resume)
            cadre.resume:SetText(string.format(L.TRACK_SUMMARY, total, nRendre))
            bilan:Hide()
            cadre:SetHeight(HAUTEUR_REPLIE)
            return
        end
        cadre:SetHeight(math.min(math.max(s.hauteur or HAUTEUR, HAUTEUR_MINI), HauteurMaxi()))

        -- Bouton "tout replier / tout deplier", en tete de liste.
        local unOuvert = false
        for _, id in ipairs(ids) do if s.depliees[id] then unOuvert = true break end end
        local tout = cadre.tout
        tout:SetText(unOuvert and L.TRACK_COLLAPSE_ALL or L.TRACK_EXPAND_ALL)
        tout:SetWidth((tout.GetTextWidth and tout:GetTextWidth() or 80) + 24)
        tout:SetScript("OnClick", function()
            for _, id in ipairs(ids) do s.depliees[id] = (not unOuvert) or nil end
            suivi.Rendre()
        end)
        tout:SetShown(#ids > 0)
        if cadre.trier.Rendre then cadre.trier.Rendre() end
        cadre.trier:SetShown(#ids > 1)
        -- Selections nettoyees : une quete rendue, abandonnee ou echouee n'y
        -- reste pas.
        for _, onglet in ipairs({ "quetes", "favoris" }) do
            local sel = Selection(onglet)
            for id in pairs(sel) do
                if not (quetes[id] and quetes[id].complete ~= -1) then sel[id] = nil end
            end
        end
        -- Plus de bouton Carte / Trajet ici : le bouton Guider du bilan fait tout.
        cadre.voirCarte:SetShown(false)
        cadre.voirCarte:SetText(L.TRACK_MAP_SHORT)
        cadre.voirCarte:SetWidth((cadre.voirCarte.GetTextWidth and cadre.voirCarte:GetTextWidth() or 80) + 24)
        -- Rangee du bas alignee sur toute la largeur : "Tout replier" et le
        -- bouton de carte a leur taille, le tri prend la place entre les deux.
        local voirCarte, trier = cadre.voirCarte, cadre.trier
        voirCarte:ClearAllPoints()
        voirCarte:SetPoint("BOTTOMRIGHT", cadre.zone, "BOTTOMRIGHT", 0, 0)
        trier:ClearAllPoints()
        trier:SetPoint("LEFT", tout, "RIGHT", 4, 0)
        if voirCarte:IsShown() then trier:SetPoint("RIGHT", voirCarte, "LEFT", -4, 0)
        else trier:SetPoint("RIGHT", cadre.zone, "RIGHT", 0, 0) end

        BasDeListe(#ids > 0)
        local index, y = 0, 0
        -- Suites en attente : la quete d'avant rendue, la suivante pas encore
        -- prise ; la suite reste visible, en tete.
        if not filtre and moi then
            local attente = ChainesEnAttente()
            local premiere = true
            for idS in pairs(attente) do
                if RendueSelonLeJeu(moi, idS) or quetes[idS] then
                    attente[idS] = nil
                elseif not dejaRendues[idS] then
                    if premiere then
                        premiere = false
                        index = index + 1
                        y = Poser(index, y, L.TRACK_CHAINS, { police = "GameFontNormal", couleur = { 1, 0.82, 0 }, uneLigne = true, apres = 2 })
                    end
                    index, y = RendreAvecChaine(moi, quetes, idS, index, y)
                end
            end
        end
        if #ids == 0 then
            index = index + 1
            y = Poser(index, y, filtre and L.TURNIN_NONE or L.TRACK_NONE, { couleur = { 0.6, 0.6, 0.6 } })
        end

        -- Rubriques : par zone, comme le journal du jeu (dans chaque zone, les
        -- quetes a rendre d'abord) ; ou par etat, a rendre puis en cours.
        local rubriques = {}
        if s.regroupement == "etat" then
            rubriques = { { cle = "rendre", titre = L.TRACK_SECTION_DONE, ids = {} },
                { cle = "cours", titre = L.TRACK_SECTION_ACTIVE, ids = {} } }
            for _, id in ipairs(ids) do
                table.insert(quetes[id].complete == true and rubriques[1].ids or rubriques[2].ids, id)
            end
        else
            -- Quetes de donjon ou de raid : une rubrique par instance, apres
            -- les zones ("Donjon : Les Mortemines").
            local parZone = {}
            for _, id in ipairs(ids) do
                local q = quetes[id]
                local zone, instance = q.zone or L.ZONE_OTHER, nil
                if q.instance then
                    instance = true
                    zone = string.format(q.genreInstance == "raid" and L.TRACK_RAID or L.TRACK_DUNGEON, q.instance)
                end
                if not parZone[zone] then
                    parZone[zone] = { cle = "z:" .. zone, titre = zone, ids = {}, instance = instance,
                        lieu = q.instance or q.zone }
                    table.insert(rubriques, parZone[zone])
                end
                table.insert(parZone[zone].ids, id)
            end
            -- La zone (ou l'instance) ou l'on se trouve d'abord, puis les zones
            -- par ordre alphabetique, puis les instances.
            local iciCourt = NomDeZoneCourt(NS.Appeler(NS.Lecture("GetRealZoneText")))
            local function EstIci(r)
                return iciCourt ~= nil and r.lieu ~= nil and NomDeZoneCourt(r.lieu) == iciCourt
            end
            table.sort(rubriques, function(a, b)
                local ia, ib = EstIci(a), EstIci(b)
                if ia ~= ib then return ia end
                if (a.instance == true) ~= (b.instance == true) then return not a.instance end
                return a.titre < b.titre
            end)
        end

        local parZoneBilan
        if s.regroupement ~= "etat" and NS.histoire and moi then
            local ok, liste = pcall(NS.histoire.Bilan, moi, true)
            if ok then
                parZoneBilan = {}
                for _, z in ipairs(liste) do parZoneBilan[z.nom] = z end
            end
        end
        -- La zone ou l'on se trouve : "Vous etes ici" sous son en-tete. Si
        -- aucune quete du journal n'y est, une ligne en tete de liste.
        local zoneIci = NS.Appeler(NS.Lecture("GetRealZoneText"))
        local zoneIciCourte = NomDeZoneCourt(zoneIci)
        -- Sous l'en-tete de zone : "Vous etes ici" (en vert, en tete) puis l'XP,
        -- sur une seule ligne ; l'en-tete garde le nom de zone seul.
        local function LigneZone(bilan, xpEnCours, ici)
            local morceaux = {}
            if ici then table.insert(morceaux, "|cff4fd16a" .. L.TRACK_HERE .. "|r") end
            if xpEnCours and xpEnCours > 0 then
                table.insert(morceaux, string.format(L.TRACK_LOG_XP, NS.ref.NombreLisible(xpEnCours)))
            end
            local reste = bilan and NS.histoire.XPRestante(moi, bilan) or 0
            if reste > 0 then table.insert(morceaux, string.format(L.TRACK_ZONE_XP, NS.ref.NombreLisible(reste))) end
            if #morceaux == 0 then return end
            index = index + 1
            y = Poser(index, y, table.concat(morceaux, "     "), { retrait = 18, couleur = { 0.8, 0.8, 0.8 },
                police = "GameFontNormalSmall", uneLigne = true, apres = 6 })
        end
        if s.regroupement ~= "etat" and zoneIci then
            local presente = false
            for _, rubrique in ipairs(rubriques) do
                if NomDeZoneCourt(rubrique.lieu or rubrique.titre) == zoneIciCourte then presente = true end
            end
            if not presente and not filtre then
                index = index + 1
                y = Poser(index, y, zoneIciCourte,
                    { police = "GameFontNormal", couleur = { 1, 0.82, 0 }, zone = true, apres = 2, uneLigne = true })
                LigneZone(parZoneBilan and parZoneBilan[zoneIci], 0, true)
                y = y + 4
            end
        end
        local premiereZone = 0
        for _, rubrique in ipairs(rubriques) do
            if #rubrique.ids > 0 then
                local fermee = s.sections[rubrique.cle] == true
                local cleRubrique = rubrique.cle
                -- Avancement de la zone (Mon histoire) : quetes rendues / possibles.
                local bilan = parZoneBilan and parZoneBilan[rubrique.titre]
                local droite, couleurDroite
                if bilan then
                    droite = string.format(L.TRACK_ZONE_PROGRESS, bilan.faites, bilan.total, bilan.pct)
                    couleurDroite = bilan.pct >= 100 and { 0.31, 0.82, 0.41 } or { 0.8, 0.8, 0.8 }
                end
                -- Nom de zone seul (sans le second nom), "Vous etes ici" a cote.
                local ici = s.regroupement ~= "etat" and zoneIciCourte ~= nil
                    and NomDeZoneCourt(rubrique.lieu or rubrique.titre) == zoneIciCourte
                index = index + 1
                premiereZone = premiereZone + 1
                y = Poser(index, y, NomDeZoneCourt(rubrique.titre) .. " (" .. #rubrique.ids .. ")", {
                    police = "GameFontNormal", couleur = { 1, 0.82, 0 }, zone = true, uneLigne = true,
                    separateur = premiereZone > 1 or index > 1,
                    droite = droite, couleurDroite = couleurDroite,
                    guider = moi.cle == NS.ClePersonnage() and { type = "quetes", params = { ids = rubrique.ids, suite = true } } or nil,
                    marqueTexture = fermee and "Interface\\Buttons\\UI-PlusButton-Up"
                        or "Interface\\Buttons\\UI-MinusButton-Up",
                    auClic = function()
                        s.sections[cleRubrique] = not s.sections[cleRubrique] or nil
                        suivi.Rendre()
                    end, apres = (s.regroupement ~= "etat") and 2 or 6 })
                if s.regroupement ~= "etat" then
                    local xpEnCours = 0
                    for _, id in ipairs(rubrique.ids) do
                        local r = quetes[id].recompenses
                        xpEnCours = xpEnCours + (r and tonumber(r.xp) or 0)
                    end
                    LigneZone(bilan, xpEnCours, ici)
                end
                if not fermee then
                    for _, id in ipairs(rubrique.ids) do
                        index, y = RendreAvecChaine(moi, quetes, id, index, y)
                    end
                end
                y = y + 4
            end
        end
        corps:SetHeight(math.max(y, 1))
    end)
    if not ok then NS.base.NoterIncident("suivi", souci) end
end

-- ---------------------------------------------------------------------------
-- Construction
-- ---------------------------------------------------------------------------

local SuiviRecolte, Fondre, MemeOpacite

-- Le suivi est tenu par son coin BAS gauche : deplie ou agrandi, il
-- s'ouvre vers le haut et son bas reste ou on l'a pose.
local function TenirParLeBas()
    local gauche, bas = cadre:GetLeft(), cadre:GetBottom()
    if not gauche or not bas then return end
    local s = Reglages()
    cadre:ClearAllPoints()
    cadre:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", gauche, bas)
    s.point, s.pointRelatif, s.x, s.y = "BOTTOMLEFT", "BOTTOMLEFT", gauche, bas
end

local function Enregistrer()
    local s = Reglages()
    if not (s.souder and SuiviRecolte() and s.ordre ~= "quetes") then
        TenirParLeBas()
    end
    -- Une hauteur trop petite (ancienne borne) n'est jamais gardee.
    if not s.replie and (cadre:GetHeight() or 0) >= HAUTEUR_MINI then s.hauteur = cadre:GetHeight() end
end

-- ---------------------------------------------------------------------------
-- Soudure au suivi de recolte de CraftCore
-- ---------------------------------------------------------------------------
-- Les deux suivis ont la meme largeur : soudes, celui des quetes se pose
-- juste sous celui de la recolte et le suit quand on le deplace. Rien n'est
-- change dans CraftCore : on s'accroche a sa fenetre telle qu'elle est.

SuiviRecolte = function()
    local cc = _G.CraftCoreSuivi
    if type(cc) == "table" and cc.GetObjectType then return cc end
    return nil
end

function suivi.CraftCorePresent()
    return type(CraftCoreDB) == "table" or SuiviRecolte() ~= nil
end

local function Soude()
    return Reglages().souder == true and SuiviRecolte() ~= nil
end

local function PlacerSelonReglages()
    local s = Reglages()
    cadre:ClearAllPoints()
    if s.point then
        cadre:SetPoint(s.point, UIParent, s.pointRelatif or s.point, s.x or 0, s.y or 0)
    else
        cadre:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -40, -240)
    end
    -- Ancienne position (haut, centre...) : convertie une fois par le bas.
    if s.point ~= "BOTTOMLEFT" then pcall(TenirParLeBas) end
end

-- Ecart entre les deux suivis soudes : bord contre bord, sans chevauchement.
local JOINT = 4

local function RecolteEnHaut() return Reglages().ordre ~= "quetes" end

-- La recolte rendue a sa propre place, notee dans CraftCore par sa fin de glisser.
local function LibererRecolte(cc)
    local gauche, haut = cc:GetLeft(), cc:GetTop()
    if not gauche or not haut then return end
    cc:ClearAllPoints()
    cc:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", gauche, haut)
    local fin = cc:GetScript("OnDragStop")
    if fin then pcall(fin, cc) end
end

-- Hauteur la plus grande possible pour le suivi des quetes : soude, la
-- recolte dessous doit rester entiere a l'ecran ; sinon le bas de l'ecran.
-- (Le cadre de la recolte est retenu a l'ecran par CraftCore : sans cette
-- borne, les quetes grandissaient par-dessus.)
HauteurMaxi = function()
    local maxi = 900
    if not cadre then return maxi end
    -- Tenu par le bas, il grandit vers le haut : la place, c'est du bas du
    -- suivi jusqu'en haut de l'ecran.
    local bas = cadre:GetBottom()
    local hautEcran = UIParent:GetTop()
    if not bas or not hautEcran then return maxi end
    hautEcran = hautEcran * (UIParent:GetEffectiveScale() or 1) / (cadre:GetEffectiveScale() or 1)
    return math.max(HAUTEUR_MINI, math.min(maxi, math.floor(hautEcran - bas)))
end

-- Ramene le suivi a la hauteur permise (sans toucher a la hauteur choisie,
-- qui revient d'elle-meme quand la place le permet).
local function Borner()
    if not cadre or Reglages().replie then return end
    local maxi = HauteurMaxi()
    if (cadre:GetHeight() or 0) > maxi + 0.5 then cadre:SetHeight(maxi) end
end

local function Placer()
    if not cadre then return end
    local cc = SuiviRecolte()
    if Reglages().souder and cc then
        if RecolteEnHaut() then
            -- Recolte en haut : les quetes dessous ; recolte masquee, a sa place.
            cadre:ClearAllPoints()
            if cc:IsShown() then
                cadre:SetPoint("TOPLEFT", cc, "BOTTOMLEFT", 0, -JOINT)
            else
                cadre:SetPoint("TOPLEFT", cc, "TOPLEFT", 0, 0)
            end
        else
            -- Quetes en haut : elles gardent leur place, la recolte dessous.
            PlacerSelonReglages()
            cc:ClearAllPoints()
            cc:SetPoint("TOPLEFT", cadre, "BOTTOMLEFT", 0, -JOINT)
            Borner()
        end
    else
        PlacerSelonReglages()
    end
end
suivi.Placer = Placer

-- La fenetre de recolte peut naitre apres la notre : on s'y accroche des
-- qu'elle existe, une seule fois.
local accrochee
local function Accrocher()
    local cc = SuiviRecolte()
    if not cc or accrochee == cc then return end
    accrochee = cc
    cc:HookScript("OnShow", Placer)
    cc:HookScript("OnHide", Placer)
    -- La recolte grandit (une ressource de plus) : les quetes se reduisent.
    cc:HookScript("OnSizeChanged", function() pcall(Borner) end)
    -- Quetes en haut : saisir la recolte deplace toute la colonne, par le haut.
    cc:HookScript("OnDragStart", function(self)
        if Reglages().souder and not RecolteEnHaut() and cadre then
            if NS.suite and NS.suite.Libre and not NS.suite.Libre("QuestCoreSuivi") then
                self:StopMovingOrSizing()
                return
            end
            self:StopMovingOrSizing()
            cadre:StartMoving()
            cadre.porteParRecolte = true
        end
    end)
    cc:HookScript("OnDragStop", function()
        if cadre and cadre.porteParRecolte then
            cadre.porteParRecolte = nil
            cadre:StopMovingOrSizing()
            Enregistrer()
        end
        Placer()
    end)
    Placer()
end

-- Position actuelle notee comme position propre, pour qu'un suivi dessoude
-- reste la ou il est.
local function NoterPositionAbsolue()
    local gauche, haut = cadre:GetLeft(), cadre:GetTop()
    if not gauche or not haut then return end
    local s = Reglages()
    s.point, s.pointRelatif, s.x, s.y = "TOPLEFT", "BOTTOMLEFT", gauche, haut
end

function suivi.Souder(oui)
    local s = Reglages()
    local cc = SuiviRecolte()
    if cadre and s.souder and not oui then
        NoterPositionAbsolue()
        if cc and not RecolteEnHaut() then LibererRecolte(cc) end
    end
    s.souder = oui and true or false
    Accrocher()
    Placer()
end

-- Ordre de la colonne : "recolte" (recolte en haut) ou "quetes".
function suivi.Ordre(ordre)
    local s = Reglages()
    local cc = SuiviRecolte()
    if cadre and s.souder and cc then
        if ordre == "quetes" and RecolteEnHaut() then
            -- Les quetes prennent la place du haut de la colonne.
            local gauche, haut = cc:GetLeft(), cc:GetTop()
            if gauche and haut then s.point, s.pointRelatif, s.x, s.y = "TOPLEFT", "BOTTOMLEFT", gauche, haut end
        elseif ordre ~= "quetes" and not RecolteEnHaut() then
            -- La recolte reprend la place du haut.
            local gauche, haut = cadre:GetLeft(), cadre:GetTop()
            if gauche and haut then
                cc:ClearAllPoints()
                cc:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", gauche, haut)
                local fin = cc:GetScript("OnDragStop")
                if fin then pcall(fin, cc) end
            end
        end
    end
    s.ordre = (ordre == "quetes") and "quetes" or "recolte"
    Placer()
end

-- Centre a l'ecran le suivi, ou la colonne des deux suivis s'ils sont soudes.
function suivi.Centrer()
    if not cadre then return end
    local cc = SuiviRecolte()
    if Soude() then
        local hauteur = cadre:GetHeight() or 0
        if cc:IsShown() then hauteur = hauteur + (cc:GetHeight() or 0) + JOINT end
        if RecolteEnHaut() then
            cc:ClearAllPoints()
            cc:SetPoint("TOP", UIParent, "CENTER", 0, hauteur / 2)
            -- Sa propre fin de glisser enregistre sa position dans CraftCore.
            local fin = cc:GetScript("OnDragStop")
            if fin then pcall(fin, cc) end
        else
            cadre:ClearAllPoints()
            cadre:SetPoint("TOP", UIParent, "CENTER", 0, hauteur / 2)
            local s = Reglages()
            local point, _, pointRelatif, x, y = cadre:GetPoint(1)
            s.point, s.pointRelatif, s.x, s.y = point, pointRelatif, x, y
        end
        Placer()
    else
        cadre:ClearAllPoints()
        cadre:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        local s = Reglages()
        local point, _, pointRelatif, x, y = cadre:GetPoint(1)
        s.point, s.pointRelatif, s.x, s.y = point, pointRelatif, x, y
    end
end

local function Construire()
    local s = Reglages()
    -- La meme fenetre que le suivi de recolte de CraftCore, a la meme largeur :
    -- l'une au-dessus de l'autre, elles forment une colonne harmonisee.
    cadre = NS.charte.Fenetre("QuestCoreSuivi", LARGEUR, s.hauteur or HAUTEUR,
        { portrait = false, strate = "MEDIUM", sansPied = true })
    cadre:HookScript("OnShow", function() if suivi.RangerQuestie then pcall(suivi.RangerQuestie) end end)
    cadre:HookScript("OnHide", function() if suivi.RangerQuestie then pcall(suivi.RangerQuestie) end end)
    -- Reglages de l'add-on, en haut a gauche : un clic les ouvre.
    local reglages = CreateFrame("Button", nil, cadre)
    reglages:SetSize(14, 14)
    reglages:SetPoint("TOPLEFT", cadre, "TOPLEFT", 19, -5)
    -- Au niveau du bouton de fermeture, au-dessus du cadre du jeu (sinon le
    -- bord du cadre le recouvre des que la fenetre est pleinement opaque).
    local fermer = cadre.fermer or cadre.CloseButton
    reglages:SetFrameLevel(math.max(cadre:GetFrameLevel() + 20, (fermer and fermer:GetFrameLevel() or 0) + 2))
    reglages:SetNormalTexture("Interface\\Buttons\\UI-OptionsButton")
    reglages:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    reglages:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(NS.L.OPEN_SETTINGS, 1, 1, 1)
        GameTooltip:Show()
    end)
    reglages:SetScript("OnLeave", function() GameTooltip:Hide() end)
    reglages:SetScript("OnClick", function() if NS.fenetre and NS.fenetre.OuvrirReglages then NS.fenetre.OuvrirReglages() end end)
    cadre.boutonReglages = reglages
    cadre:ClearAllPoints()
    if s.point then
        cadre:SetPoint(s.point, UIParent, s.pointRelatif or s.point, s.x or 0, s.y or 0)
    else
        cadre:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -40, -240)
    end
    cadre:SetResizable(true)
    if cadre.SetResizeBounds then
        cadre:SetResizeBounds(LARGEUR, HAUTEUR_MINI, LARGEUR, 900)
    elseif cadre.SetMinResize then
        cadre:SetMinResize(LARGEUR, 90)
        cadre:SetMaxResize(LARGEUR, 900)
    end
    -- Soude, on deplace la colonne entiere : c'est la recolte qui bouge.
    cadre:SetScript("OnDragStart", function(self)
        -- Ancre : ne bouge qu'en mode Edition du jeu.
        if NS.suite and NS.suite.Libre and not NS.suite.Libre("QuestCoreSuivi") then return end
        local cc = SuiviRecolte()
        if Soude() and RecolteEnHaut() then
            local debut = cc:GetScript("OnDragStart")
            if debut then pcall(debut, cc) else pcall(cc.StartMoving, cc) end
        else
            self:StartMoving()
        end
    end)
    cadre:SetScript("OnDragStop", function(self)
        local cc = SuiviRecolte()
        if Soude() and RecolteEnHaut() then
            local fin = cc:GetScript("OnDragStop")
            if fin then pcall(fin, cc) else pcall(cc.StopMovingOrSizing, cc) end
            Placer()
        else
            self:StopMovingOrSizing()
            Enregistrer()
            Placer()
        end
    end)
    -- Ancrage et mode Edition du jeu (voir la suite) : quand l'etat change,
    -- le rendu montre ou cache la poignee (pas pendant la construction).
    if NS.suite and NS.suite.Ancrable then
        pcall(NS.suite.Ancrable, "QuestCoreSuivi", cadre, L.TRACK_EDIT_LABEL, function()
            if cadre.replier then suivi.Rendre() end
        end)
    end
    cadre.fermer:SetScript("OnClick", function()
        Reglages().afficher = false
        cadre:Hide()
    end)

    -- Dans la barre de titre, a gauche de la croix : replier, ouvrir QuestCore.
    -- Au niveau de la croix : sinon la barre de titre les recouvre a pleine opacite.
    local niveauTitre = (cadre.fermer:GetFrameLevel() or cadre:GetFrameLevel()) + 1
    local replier = CreateFrame("Button", nil, cadre)
    replier:SetFrameLevel(niveauTitre)
    replier:SetSize(16, 16)
    replier:SetPoint("RIGHT", cadre.fermer, "LEFT", -2, 0)
    replier:SetHighlightTexture("Interface\\Buttons\\UI-PlusButton-Hilight", "ADD")
    replier:SetScript("OnClick", function()
        local r = Reglages()
        if not r.replie then Enregistrer() end
        r.replie = not r.replie
        suivi.Rendre()
    end)
    cadre.replier = replier

    -- Le cadenas de l'initiation : ferme, le suivi reste sur elle.
    local cadenas = CreateFrame("Button", nil, cadre)
    cadenas:SetFrameLevel(niveauTitre)
    cadenas:SetSize(22, 22)
    cadenas:SetPoint("RIGHT", replier, "LEFT", -2, 0)
    cadenas:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    cadenas:SetScript("OnClick", function(self)
        local r = Reglages()
        r.sagaVerrou = (r.sagaVerrou == false) and true or false
        suivi.Rendre()
        if self:IsMouseOver() and self:GetScript("OnEnter") then self:GetScript("OnEnter")(self) end
    end)
    cadenas:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(Reglages().sagaVerrou == false and L.SAGA_LOCK_OFF or L.SAGA_LOCK_ON, 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    cadenas:SetScript("OnLeave", function() GameTooltip:Hide() end)
    cadenas:Hide()
    cadre.cadenas = cadenas

    local ouvrir = CreateFrame("Button", nil, cadre)
    ouvrir:SetFrameLevel(niveauTitre)
    ouvrir:SetSize(16, 16)
    ouvrir:SetPoint("RIGHT", replier, "LEFT", -4, 0)
    ouvrir:SetNormalTexture("Interface\\Icons\\INV_Misc_Book_08")
    -- Icone carree : dans l'encadrement des icones de la suite.
    do
        local SI = NS.suite or _G.CoreSuite
        if SI and SI.HabillerIcone then pcall(SI.HabillerIcone, ouvrir, ouvrir:GetNormalTexture()) end
    end
    ouvrir:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    ouvrir:SetScript("OnClick", function() NS.fenetre.Basculer() end)
    ouvrir:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(L.TRACK_OPEN_TIP, 1, 1, 1)
        GameTooltip:Show()
    end)
    ouvrir:SetScript("OnLeave", function() GameTooltip:Hide() end)
    -- Pas de raccourci vers la fenetre dans le titre du suivi : retire.
    ouvrir:Hide()

    -- Ligne de resume, montree quand le suivi est replie.
    local resume = cadre:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    resume:SetPoint("LEFT", cadre.zone, "LEFT", 2, 0)
    resume:SetPoint("RIGHT", cadre.zone, "RIGHT", -2, 0)
    resume:SetJustifyH("LEFT")
    -- Une seule ligne, coupee au bord : jamais sur deux lignes.
    resume:SetWordWrap(false)
    resume:Hide()
    cadre.resume = resume

    -- Corps defilant a la molette, dans la zone de la charte.
    -- Entre la rangee d'onglets (en haut) et celle des boutons (en bas) :
    -- les deux restent en place, seule la liste defile.
    local defilement = CreateFrame("ScrollFrame", nil, cadre)
    defilement:SetPoint("TOPLEFT", cadre.zone, "TOPLEFT", 0, -HAUT_ONGLETS)
    defilement:SetPoint("BOTTOMRIGHT", cadre.zone, "BOTTOMRIGHT", 0, 0)
    defilement:EnableMouseWheel(true)
    defilement:SetScript("OnMouseWheel", function(self, sens)
        local maximum = math.max(0, (cadre.corps:GetHeight() or 0) - (self:GetHeight() or 0))
        local cible = math.max(0, math.min(maximum, (self:GetVerticalScroll() or 0) - sens * 24))
        self:SetVerticalScroll(cible)
    end)
    local corps = CreateFrame("Frame", nil, defilement)
    corps:SetSize(LARGEUR - 2 * NS.charte.MARGE - 10, 1)
    defilement:SetScrollChild(corps)
    cadre.defilement = defilement
    cadre.corps = corps

    -- En bas : Tout replier, puis Voir sur la carte, alignes a gauche ; la
    -- poignee reste seule dans le coin.
    local tout = CreateFrame("Button", nil, cadre, "UIPanelButtonTemplate")
    tout:SetHeight(HauteurBouton())
    tout:SetPoint("BOTTOMLEFT", cadre.zone, "BOTTOMLEFT", 0, 0)
    cadre.tout = tout

    -- Bilan de ce qu'il y a a rendre, au-dessus des boutons : un filet, puis
    -- "A rendre : 3 quetes   1 250 XP   2 po", dans tous les onglets.
    -- Bilan du bas : un petit tableau aligne (libelle, quetes, XP, argent),
    -- et de vrais boutons la ou l'on peut agir.
    local bilan = CreateFrame("Frame", nil, cadre)
    bilan:SetHeight(20)
    bilan.filet = bilan:CreateTexture(nil, "ARTWORK")
    bilan.filet:SetHeight(1)
    bilan.filet:SetPoint("TOPLEFT", bilan, "TOPLEFT", 0, 0)
    bilan.filet:SetPoint("TOPRIGHT", bilan, "TOPRIGHT", 0, 0)
    bilan.filet:SetColorTexture(0.8, 0.65, 0.35, 0.35)
    bilan.rangs = {}
    -- Rangs a la maniere du suivi : un titre en dore (avec une valeur a
    -- droite, comme le pourcentage d'une zone), une ligne de detail en petit,
    -- et une rangee de deux boutons de meme largeur.
    function bilan.Rang(self, rang)
        local r = self.rangs[rang]
        if r then return r end
        r = CreateFrame("Frame", nil, self)
        r:SetHeight(16)
        r.gauche = r:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        r.gauche:SetJustifyH("LEFT")
        r.gauche:SetWordWrap(false)
        r.droite = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        r.droite:SetPoint("RIGHT", r, "RIGHT", 0, 0)
        r.droite:SetJustifyH("RIGHT")
        r.boutons = {}
        function r.NouveauBouton(k)
            local b = CreateFrame("Button", nil, r, "UIPanelButtonTemplate")
            b:SetHeight(HauteurBouton())
            -- Guider, Itineraire detaille... : une fois clique, l'infobulle
            -- s'efface (et ne revient qu'en revenant sur le bouton).
            b:SetScript("OnClick", function(x)
                x.muet = true
                GameTooltip:Hide()
                if x.action then x.action() end
            end)
            b:SetScript("OnEnter", function(x)
                if not x.aide or x.muet then return end
                GameTooltip:SetOwner(x, "ANCHOR_TOP")
                GameTooltip:SetText(x:GetText() or "", 1, 0.82, 0)
                GameTooltip:AddLine(x.aide, 1, 1, 1, true)
                GameTooltip:Show()
            end)
            b:SetScript("OnLeave", function(x) x.muet = nil GameTooltip:Hide() end)
            r.boutons[k] = b
            return b
        end
        for k = 1, 2 do r.NouveauBouton(k) end
        self.rangs[rang] = r
        return r
    end
    cadre.bilan = bilan

    -- Tri : la liste deroulante de la suite, les cinq tris visibles d'un
    -- coup ; le tri en place est coche.
    local SuiteT = NS.suite or _G.CoreSuite
    local trier
    if SuiteT and SuiteT.ListeDeroulante then
        trier = SuiteT.ListeDeroulante(cadre, function()
            local o = {}
            for _, cle in ipairs(ORDRE_TRIS) do table.insert(o, { cle, L["TRACK_SORT_" .. cle] }) end
            return o
        end, function()
            local t = Reglages().tri
            return TRIS[t] and t or "difficulte"
        end, function(v)
            if TRIS[v] then Reglages().tri = v end
        end, function() suivi.Rendre() end)
        -- Toute la place entre les deux boutons du bas, a leur hauteur.
        local d = trier.bouton
        d:ClearAllPoints()
        d:SetPoint("LEFT", trier, "LEFT", 0, 0)
        d:SetPoint("RIGHT", trier, "RIGHT", 0, 0)
        d:SetHeight(HauteurBouton())
        d:HookScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(L.TRACK_SORT_TITLE, 1, 0.82, 0)
            for _, cle in ipairs(ORDRE_TRIS) do
                local choisi = (TRIS[Reglages().tri] and Reglages().tri or "difficulte") == cle
                GameTooltip:AddLine(L["TRACK_SORT_LONG_" .. cle], choisi and 1 or 0.8, choisi and 0.82 or 0.8, choisi and 0 or 0.8)
            end
            GameTooltip:Show()
        end)
        d:HookScript("OnLeave", function() GameTooltip:Hide() end)
        trier.Rendre()
    else
        -- Sans la liste de la suite (jamais attendu) : pas de tri a changer.
        trier = CreateFrame("Frame", nil, cadre)
    end
    trier:SetSize(96, HauteurBouton())
    trier:SetPoint("LEFT", tout, "RIGHT", 4, 0)
    cadre.trier = trier

    local voirCarte = CreateFrame("Button", nil, cadre, "UIPanelButtonTemplate")
    voirCarte:SetHeight(HauteurBouton())
    voirCarte:SetPoint("LEFT", trier, "RIGHT", 4, 0)
    voirCarte:SetText(L.TRACK_MAP_SHORT)
    voirCarte:SetWidth((voirCarte.GetTextWidth and voirCarte:GetTextWidth() or 80) + 24)
    -- La carte de QuestCore (le bouton reste cache : Guider fait tout).
    voirCarte:SetScript("OnClick", function()
        if NS.fenetre and NS.fenetre.OuvrirCarte then NS.fenetre.OuvrirCarte() end
    end)
    voirCarte:Hide()
    cadre.voirCarte = voirCarte

    -- Deux onglets en tete : toutes les quetes, ou un parcours seul.
    cadre.vues = {}
    local precedent
    -- Quatre onglets en boutons ronds, comme les filtres sous les cartes de la
    -- suite : l'icone du jeu et un compte a cote, le nom en infobulle. Celui
    -- qui est affiche est en couleur, les autres en gris.
    local largeurZone = LARGEUR - 2 * NS.charte.MARGE - 10
    -- Les parcours ont leur onglet lateral (Itineraire), en bas a gauche.
    -- Les onglets d'une rangee se partagent toute la largeur, quel que soit
    -- leur nombre : aucun ne deborde du cadre.
    local function OngletRond(rang, v, nombre)
        local pas = math.floor(largeurZone / (nombre or 3))
        local b = CreateFrame("Button", nil, cadre)
        b:SetSize(24, 24)
        b:SetPoint("TOPLEFT", cadre.zone, "TOPLEFT", (rang - 1) * pas + 2, 0)
        b.fond = b:CreateTexture(nil, "BACKGROUND")
        b.fond:SetSize(19, 19)
        b.fond:SetPoint("CENTER")
        b.fond:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
        b.image = b:CreateTexture(nil, "ARTWORK")
        b.image:SetPoint("CENTER")
        b.image:SetSize(16, 16)
        if not (v[3] and b.image.SetAtlas and pcall(b.image.SetAtlas, b.image, v[3]) and b.image:GetAtlas()) then
            b.image:SetTexture(v[4])
        end
        if v[5] and b.image.SetMask then pcall(b.image.SetMask, b.image, "Interface\\CharacterFrame\\TempPortraitAlphaMask") end
        b.anneau = b:CreateTexture(nil, "OVERLAY")
        b.anneau:SetSize(41, 41)
        b.anneau:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
        b.anneau:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
        b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight", "ADD")
        b.compte = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        b.compte:SetPoint("LEFT", b, "RIGHT", 4, 0)
        b.nom = v[2]
        -- Compte a cote de l'icone ; "choisi" : l'onglet affiche.
        function b.Compter(self, texte)
            TailleSuivi(self.compte)
            self.compte:SetText(tostring(texte or ""))
        end
        b.ongletPilote = 2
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
    for rang, v in ipairs({
        { "quetes", L.TRACK_TAB_QUESTS, "QuestNormal", "Interface\\GossipFrame\\AvailableQuestIcon" },
        { "rendre", L.TRACK_TAB_TURNIN, "QuestTurnin", "Interface\\GossipFrame\\ActiveQuestIcon" },
        -- Nouvelle saga (Core/Saga.lua) : la saga pas a pas, tant qu'il y en a une.
        { "saga", L.SAGA_TITLE, nil, "Interface\\Icons\\INV_Scroll_03", true } }) do
        local b = OngletRond(rang, v, 3)
        local cle = v[1]
        b:SetScript("OnClick", function()
            if cle ~= "saga" and RefusVerrou() then return end
            -- "A rendre" est le filtre partage avec la fenetre et la carte.
            -- Un onglet du haut ramene toujours a ses propres quetes.
            Reglages().vuePerso = nil
            Reglages().vueSaga = (cle == "saga") or nil
            if cle == "parcours" or cle == "favoris" or cle == "saga" then
                Reglages().vue = cle
                suivi.Rendre()
            else
                Reglages().vue = "quetes"
                NS.base.PoserFiltreARendre(cle == "rendre")
            end
        end)
        -- Double clic : l'onglet s'ouvre dans la fenetre de QuestCore.
        b:SetScript("OnDoubleClick", function()
            if NS.fenetre and NS.fenetre.OuvrirPage then
                NS.fenetre.OuvrirPage(cle == "saga" and "initiation" or cle)
            end
        end)
        b.vue = cle
        cadre.vues[cle] = b
    end
    -- Onglet Itineraire : trois sortes de trajets, comme les trois onglets
    -- des quetes. Divers (niveau, rendu, suites), recolte (la tournee de
    -- MapCore) et donjons (prerequis).
    cadre.vuesRoute = {}
    -- Deux rangees, une par onglet lateral, aux memes places que les
    -- onglets du suivi des quetes (trois places) : Itineraire (divers,
    -- donjons) ; Suites de quetes (classe, metiers, remarquables).
    for _, v in ipairs({
        { "divers", L.TRACK_ROUTE_MISC, nil, "Interface\\Icons\\INV_Misc_Map_01", true, rang = 1 },
        { "donjons", L.TRACK_ROUTE_DUNGEON, "Dungeon", "Interface\\Minimap\\Dungeon", rang = 2 },
        -- Classe et metiers : l'objectif permanent (Core/ClasseMetiers.lua).
        { "classe", L.PERM_CLASS, nil, "Interface\\Icons\\INV_Misc_Book_09", true, rang = 1 },
        { "metiers", L.PERM_PROFS, nil, "Interface\\Icons\\Trade_BlackSmithing", true, rang = 2 },
        -- Suites remarquables (Core/Remarquables.lua) : recompenses hors du commun.
        { "remarquables", L.NOTABLE_TITLE, nil, "Interface\\Icons\\INV_Misc_Bag_10", true, rang = 3 } }) do
        local b = OngletRond(v.rang, v, 3)
        local cle = v[1]
        b:SetScript("OnClick", function()
            Reglages().routeCategorie = cle
            suivi.Rendre()
        end)
        b:SetScript("OnDoubleClick", function()
            if NS.fenetre and NS.fenetre.OuvrirPage then
                NS.fenetre.OuvrirPage(cle == "divers" and "parcours" or cle)
            end
        end)
        b:Hide()
        cadre.vuesRoute[cle] = b
    end
    -- Filet sous les onglets, puis de l'air avant la liste.
    local filetHaut = cadre:CreateTexture(nil, "ARTWORK")
    filetHaut:SetHeight(1)
    filetHaut:SetPoint("TOPLEFT", cadre.zone, "TOPLEFT", 0, -HAUT_ONGLETS + 6)
    filetHaut:SetPoint("TOPRIGHT", cadre.zone, "TOPRIGHT", 0, -HAUT_ONGLETS + 6)
    filetHaut:SetColorTexture(0.8, 0.65, 0.35, 0.35)
    cadre.filetHaut = filetHaut

    -- Poignee du coin, celle des fenetres de discussion du jeu.
    local poignee = CreateFrame("Button", nil, cadre)
    poignee:SetSize(14, 14)
    poignee:SetPoint("BOTTOMRIGHT", cadre, "BOTTOMRIGHT", -4, 4)
    poignee:SetFrameLevel(cadre:GetFrameLevel() + 10)
    poignee:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    poignee:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    poignee:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    -- La taille reste toujours reglable, meme ancre : l'ancrage fige la place.
    poignee:SetScript("OnMouseDown", function()
        -- Vers le bas : pas plus bas que le bas de l'ecran.
        local haut = cadre:GetTop() or 900
        local maxi = math.max(HAUTEUR_MINI, math.min(900, math.floor(haut)))
        if cadre.SetResizeBounds then cadre:SetResizeBounds(LARGEUR, HAUTEUR_MINI, LARGEUR, maxi)
        elseif cadre.SetMaxResize then cadre:SetMaxResize(LARGEUR, maxi) end
        cadre:StartSizing("BOTTOMRIGHT")
    end)
    poignee:SetScript("OnMouseUp", function()
        cadre:StopMovingOrSizing()
        Enregistrer()
        Placer()
        suivi.Rendre()
    end)
    cadre.poignee = poignee

    -- La meme poignee en haut a gauche : agrandit vers le haut (le bas du
    -- suivi reste en place). Indispensable quand il est pose en bas d'ecran.
    local poigneeHaut = CreateFrame("Button", nil, cadre)
    poigneeHaut:SetSize(14, 14)
    poigneeHaut:SetPoint("TOPLEFT", cadre, "TOPLEFT", 4, -4)
    poigneeHaut:SetFrameLevel(cadre:GetFrameLevel() + 10)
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
        if cadre.SetResizeBounds then cadre:SetResizeBounds(LARGEUR, HAUTEUR_MINI, LARGEUR, maxi)
        elseif cadre.SetMaxResize then cadre:SetMaxResize(LARGEUR, maxi) end
        cadre:StartSizing("TOPLEFT")
    end)
    poigneeHaut:SetScript("OnMouseUp", poignee:GetScript("OnMouseUp"))
    cadre.poigneeHaut = poigneeHaut
end

-- ---------------------------------------------------------------------------
-- Visibilite : selon qu'on se deplace, qu'on combat, qu'on survole le suivi.
-- Le passage d'une opacite a l'autre est progressif.
-- ---------------------------------------------------------------------------

local function Cible(survole)
    local s = Reglages()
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
    if vitesse > 0 and not enVol then return s.alphaMouvement end
    if s.modeRepos == "survol" then return s.alphaMouvement end
    return s.alphaRepos
end

local cumul = 0
local guet = 0
-- Environ un tiers de seconde pour passer d'une opacite a l'autre.
Fondre = function(f, cible, pas)
    local actuel = f:GetAlpha() or 1
    if math.abs(actuel - cible) < 0.01 then return end
    local vitesse = 3 * pas
    if actuel < cible then actuel = math.min(cible, actuel + vitesse) else actuel = math.max(cible, actuel - vitesse) end
    f:SetAlpha(actuel)
end

-- Opacite de la recolte reglee par QuestCore : sa propre regle (estompee en
-- course) est mise de cote, et rendue des que l'option est coupee ou que le
-- suivi des quetes se ferme.
local reglePropre
MemeOpacite = function()
    local cc = SuiviRecolte()
    if not cc then return nil end
    if Reglages().memeOpacite and cadre and cadre:IsShown() then
        if not reglePropre then
            reglePropre = cc:GetScript("OnUpdate") or false
            cc:SetScript("OnUpdate", nil)
        end
        return cc
    end
    if reglePropre ~= nil then
        if reglePropre then cc:SetScript("OnUpdate", reglePropre) end
        reglePropre = nil
    end
    return nil
end
suivi.MemeOpacite = MemeOpacite

local function SurMiseAJour(_, ecoule)
    -- La fenetre de recolte de CraftCore peut apparaitre plus tard.
    guet = guet + (ecoule or 0)
    if guet > 1 then
        guet = 0
        if Reglages().souder and not accrochee then Accrocher() end
    end
    cumul = cumul + (ecoule or 0)
    if cumul < 0.05 then return end
    local pas = cumul
    cumul = 0
    -- Memes regles pour le suivi de recolte de CraftCore, si demande. Soudes,
    -- les deux suivis ne font qu'un au survol.
    local cc = MemeOpacite()
    local survol = cadre:IsMouseOver()
    local survolRecolte = cc and cc:IsShown() and cc:IsMouseOver()
    if Soude() then survol = survol or survolRecolte survolRecolte = survol end
    Fondre(cadre, Cible(survol), pas)
    if cc then Fondre(cc, Cible(survolRecolte), pas) end
end

-- Reapplique taille de texte et opacite apres un changement de reglage.
function suivi.Appliquer()
    if not cadre then return end
    cadre:SetAlpha(Cible())
    suivi.Rendre()
end

-- Suivi des quetes du jeu, masque sur demande. On le cache et on le recache
-- s'il revient ; rien n'est remplace. Jamais en combat.
local SUIVIS_DU_JEU = { "ObjectiveTrackerFrame", "QuestWatchFrame", "WatchFrame" }
local suivisAccroches = {}
-- Le jeu re-montre son suivi a chaque quete prise : il est recache a chaque
-- fois (OnShow), sans jamais le changer de parent ni de place. Le deplacer
-- dans un cadre cache le laissait « montre » mais invisible, et les add-ons
-- qui se calent sur lui (ShortestPathForever) lisaient un cadre sans place.
-- Cache pour de bon, il dit clairement qu'il est cache. En combat, il ne peut
-- pas etre cache (il contient des boutons d'objets proteges) : il devient
-- seulement transparent, et il est cache a la sortie du combat.
local enAttente, masquesParNous = {}, {}

local function MasquerSiDemande(f)
    if not Reglages().masquerNatif then return end
    if InCombatLockdown and InCombatLockdown() then
        pcall(f.SetAlpha, f, 0)
        enAttente[f] = true
        return
    end
    enAttente[f] = nil
    masquesParNous[f] = true
    pcall(f.Hide, f)
    pcall(f.SetAlpha, f, 1)
end

-- On ne rend au jeu que ce que nous avons cache nous-memes : sinon on ne
-- touche jamais au suivi du jeu (Show / Hide depuis un add-on le souille).
local function RendreAuJeu(f)
    if not masquesParNous[f] and not enAttente[f] then return end
    if InCombatLockdown and InCombatLockdown() then return end
    enAttente[f] = nil
    masquesParNous[f] = nil
    pcall(f.SetAlpha, f, 1)
    pcall(f.Show, f)
end

local veilleCombat
function suivi.AppliquerNatif()
    for _, nom in ipairs(SUIVIS_DU_JEU) do
        local f = _G[nom]
        if type(f) == "table" and f.Hide then
            if not suivisAccroches[f] and Reglages().masquerNatif then
                suivisAccroches[f] = true
                pcall(f.HookScript, f, "OnShow", MasquerSiDemande)
            end
            if Reglages().masquerNatif then MasquerSiDemande(f) else RendreAuJeu(f) end
        end
    end
    -- Un changement demande en combat s'applique a la sortie du combat.
    if not veilleCombat then
        veilleCombat = CreateFrame("Frame")
        veilleCombat:RegisterEvent("PLAYER_REGEN_ENABLED")
        veilleCombat:RegisterEvent("QUEST_ACCEPTED")
        veilleCombat:SetScript("OnEvent", function() pcall(suivi.AppliquerNatif) end)
    end
end

function suivi.MasquerNatif(oui)
    Reglages().masquerNatif = oui and true or false
    suivi.AppliquerNatif()
end

function suivi.Installer()
    if cadre then return end
    pcall(suivi.AppliquerNatif)
    Construire()
    Accrocher()
    Placer()
    cadre:SetScript("OnUpdate", SurMiseAJour)
    -- Suivi des quetes ferme : la recolte reprend sa propre regle d'opacite.
    cadre:HookScript("OnHide", function() pcall(MemeOpacite) end)
    if Reglages().afficher then cadre:Show() else cadre:Hide() end
    suivi.Rendre()
end

function suivi.Basculer()
    if not cadre then Construire() end
    local s = Reglages()
    s.afficher = not cadre:IsShown()
    cadre:SetShown(s.afficher)
    if s.afficher then suivi.Rendre() end
end

-- Montrer l'objectif Classe et metiers dans le suivi (son onglet de
-- l'itineraire), apres un clic sur Suivre dans ClassCore ou CraftCore.
function suivi.MontrerClasseMetiers(quoi)
    if not cadre then Construire() end
    local s = Reglages()
    s.vuePerso = nil
    if s.vue ~= "parcours" and s.vue ~= "pvp" then s.vueAvantItineraire = s.vue end
    s.vue = "parcours"
    s.routeCategorie = quoi == "metiers" and "metiers" or "classe"
    s.afficher = true
    cadre:Show()
    suivi.Rendre()
end

-- Montrer la saga dans le suivi : son onglet, en haut.
function suivi.MontrerSaga()
    if not cadre then Construire() end
    local s = Reglages()
    s.vuePerso = nil
    s.vue = "saga"
    s.vueSaga = true
    s.replie = nil
    s.afficher = true
    cadre:Show()
    suivi.Rendre()
end

-- Montrer les suites de quetes dans le suivi (onglet lateral Suites de
-- quetes, onglet rond voulu : classe, metiers, remarquables).
function suivi.MontrerSuites(categorie)
    if not cadre then Construire() end
    local s = Reglages()
    s.vuePerso = nil
    if s.vue ~= "parcours" and s.vue ~= "pvp" then s.vueAvantItineraire = s.vue end
    s.vue = "parcours"
    s.routeCategorie = categorie or "classe"
    s.derniereSuite = s.routeCategorie
    s.replie = nil
    s.afficher = true
    cadre:Show()
    suivi.Rendre()
end

-- Montrer un parcours dans le suivi : onglet Parcours, ce parcours deplie.
function suivi.MontrerParcours(idParcours)
    if not cadre then Construire() end
    local s = Reglages()
    s.vue = "parcours"
    s.parcoursChoisi = idParcours
    s.parcoursOuverts = type(s.parcoursOuverts) == "table" and s.parcoursOuverts or {}
    s.parcoursOuverts[idParcours] = true
    local pc = NS.parcours and NS.parcours.Trouver(NS.ClePersonnage(), idParcours)
    if pc then s.routeCategorie = CategorieDe(pc) end
    s.afficher = true
    cadre:Show()
    suivi.Rendre()
end

-- ---------------------------------------------------------------------------
-- Des etapes hors de portee qui reviennent a portee (vous avez monte de
-- niveau) : une question, comme les autres du suivi. Oui : le parcours
-- s'ouvre dans le suivi et dans QuestCore, son bouton Guider pret.
-- ---------------------------------------------------------------------------
local function VerifierPortee(niveau)
    local cle = NS.ClePersonnage()
    local moi = cle and NS.base.Perso(cle)
    if not (moi and NS.parcours and NS.parcours.HorsDePortee) then return end
    local vu = setmetatable({ niveau = tonumber(niveau) or moi.niveau }, { __index = moi })
    for _, pc in ipairs(NS.parcours.Liste(cle)) do
        local avant = type(pc.horsPorteeVus) == "table" and pc.horsPorteeVus or nil
        local maintenant, debloquees = {}, 0
        for _, id in ipairs(pc.etapes or {}) do
            if NS.parcours.HorsDePortee(vu, id) then maintenant[id] = true
            elseif avant and avant[id] and NS.parcours.EtatEtape(vu, id) ~= "faite"
                and NS.parcours.EtatEtape(vu, id) ~= "ecartee" then
                debloquees = debloquees + 1
            end
        end
        pc.horsPorteeVus = maintenant
        if debloquees > 0 then
            local idP, nom = pc.id, pc.nom
            Demander(string.format(L.ROUTE_UNLOCKED_ASK, tostring(nom or "?"), debloquees), function()
                suivi.MontrerParcours(idP)
                if NS.fenetre and NS.fenetre.OuvrirParcours then pcall(NS.fenetre.OuvrirParcours) end
            end)
        end
    end
end
do
    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_LEVEL_UP")
    f:RegisterEvent("PLAYER_LOGIN")
    f:SetScript("OnEvent", function(_, ev, niveau)
        local apres = _G.C_Timer and _G.C_Timer.After
        local function Faire()
            local ok, souci = pcall(VerifierPortee, ev == "PLAYER_LEVEL_UP" and niveau or nil)
            if not ok and NS.base and NS.base.NoterIncident then NS.base.NoterIncident("suivi, quetes a portee", souci) end
        end
        if apres then apres(ev == "PLAYER_LOGIN" and 12 or 3, Faire) else Faire() end
    end)
end

-- ---------------------------------------------------------------------------
-- Fond du suivi (gris, parchemin ou illustre), commun a la suite : pose
-- apres chaque rendu ; sur parchemin, les textes passent a l'encre.
-- ---------------------------------------------------------------------------

local RendreSansFond = suivi.Rendre
suivi.Rendre = function(...)
    RendreSansFond(...)
    if not cadre or not NS.charte.HabillerSuivi then return end
    local ok, souci = pcall(function()
        local parchemin = NS.charte.HabillerSuivi(cadre)
        cadre.corps.sansEchelle = true NS.charte.Encrer(cadre.corps, parchemin, false)
        if cadre.resume then NS.charte.EncrerTextes({ cadre.resume }, parchemin) end
        -- Le bilan du bas et les comptes des onglets ronds : a l'encre aussi.
        if cadre.bilan then NS.charte.Encrer(cadre.bilan, parchemin, false) end
        local comptes = {}
        for _, groupe in ipairs({ cadre.vues or {}, cadre.vuesRoute or {} }) do
            for _, b in pairs(groupe) do
                if type(b) == "table" and b.compte then table.insert(comptes, b.compte) end
            end
        end
        NS.charte.EncrerTextes(comptes, parchemin)
    end)
    if not ok then NS.base.NoterIncident("fond du suivi", souci) end
end
if NS.charte.SurFondDesSuivis then NS.charte.SurFondDesSuivis(function() suivi.Rendre() end) end

-- ---------------------------------------------------------------------------
-- Quete qui vient d'avancer : son bloc (titre, recompense, objectifs)
-- clignote doucement 4 secondes, puis se refige. S'il est hors de vue, la
-- liste defile jusqu'a lui.
-- ---------------------------------------------------------------------------

local DUREE_ECLAT = 4
local eclats = {}

local function Eclat(rang)
    local e = eclats[rang]
    if e then return e end
    e = cadre.corps:CreateTexture(nil, "BACKGROUND", nil, 1)
    e:SetTexture("Interface\\QuestFrame\\UI-QuestLogTitleHighlight")
    e:SetBlendMode("ADD")
    e:SetVertexColor(1, 0.82, 0)
    eclats[rang] = e
    return e
end

local animation
local function Animer()
    if animation then return end
    animation = CreateFrame("Frame")
    animation:SetScript("OnUpdate", function(self)
        local maintenant = NS.Appeler(GetTime) or 0
        local actifs = false
        for _, e in ipairs(eclats) do
            if e:IsShown() and e.depart then
                local t = maintenant - e.depart
                if t >= DUREE_ECLAT then
                    e:Hide()
                else
                    actifs = true
                    -- Deux pulsations par seconde, qui s'estompent a la fin.
                    local fin = math.min(1, (DUREE_ECLAT - t) / 0.6)
                    e:SetAlpha((0.18 + 0.32 * (0.5 + 0.5 * math.sin(t * math.pi * 4))) * fin)
                end
            end
        end
        if not actifs then self:Hide() end
    end)
end

local function EclairerAvancees()
    for _, e in ipairs(eclats) do e:Hide() end
    local avancees = NS.journal and NS.journal.avancees
    if not cadre or not cadre.corps or not avancees or Reglages().replie then return end
    local maintenant = NS.Appeler(GetTime) or 0
    local n, plusRecente, quand = 0, nil, -1
    for id, depart in pairs(avancees) do
        if maintenant - depart >= DUREE_ECLAT then
            avancees[id] = nil
        else
            local bloc = cadre.blocs and cadre.blocs[id]
            if bloc then
                n = n + 1
                local e = Eclat(n)
                e:ClearAllPoints()
                e:SetPoint("TOPLEFT", cadre.corps, "TOPLEFT", -2, -bloc.haut + 2)
                e:SetPoint("BOTTOMRIGHT", cadre.corps, "TOPRIGHT", 0, -bloc.bas)
                e.depart = depart
                e:Show()
                if depart > quand then plusRecente, quand = bloc, depart end
            end
        end
    end
    if n == 0 then return end
    Animer()
    animation:Show()
    -- Hors de vue : on defile jusqu'au bloc, une seule fois par avancee.
    local d = cadre.defilement
    if plusRecente and d and quand ~= cadre.dernierDefilement then
        cadre.dernierDefilement = quand
        local vue = d:GetHeight() or 0
        local haut = d:GetVerticalScroll() or 0
        if plusRecente.haut < haut or plusRecente.bas > haut + vue then
            local maximum = math.max(0, (cadre.corps:GetHeight() or 0) - vue)
            d:SetVerticalScroll(math.max(0, math.min(maximum, plusRecente.haut - 6)))
        end
    end
end

do
    local rendre = suivi.Rendre
    suivi.Rendre = function(...)
        if cadre then cadre.blocs = {} end
        rendre(...)
        local ok, souci = pcall(EclairerAvancees)
        if not ok then NS.base.NoterIncident("suivi, quete avancee", souci) end
    end
end

-- ---------------------------------------------------------------------------
-- Bandeau des quetes : quand un objectif avance, une ligne s'affiche quelques
-- secondes a l'ecran (titre de la quete, puis ce qui vient d'avancer) ; une
-- quete terminee s'affiche avec la coche du jeu, et s'annonce au groupe.
-- Place : en mode Edition du jeu, ou avec /qc bandeau, on le glisse ou l'on
-- veut ; la position est gardee.
-- ---------------------------------------------------------------------------

local bandeau = {}
NS.bandeau = bandeau
local DUREE_BANDEAU = 3.5
local MAX_LIGNES = 4
local cadreB, enPlacement
local lignesB = {}

local LARGEUR_BANDEAU = 380
-- Par defaut : centre, en haut, a moins d'un centimetre du bord.
local HAUT_DEFAUT = -30

local function ReglagesBandeau()
    local g = NS.base.ReglagesGeneraux()
    g.bandeau = type(g.bandeau) == "table" and g.bandeau or {}
    local r = g.bandeau
    if r.actif == nil then r.actif = true end
    if type(r.duree) ~= "number" then r.duree = DUREE_BANDEAU end
    if r.disparition ~= "net" then r.disparition = "fondu" end
    if type(r.fondu) ~= "number" then r.fondu = 0.5 end
    return r
end
bandeau.Reglages = ReglagesBandeau

-- Toujours accroche par son milieu haut : il reste centre quelle que soit
-- sa hauteur. x = ecart au milieu de l'ecran, y = ecart au haut.
local function PlacerCadre()
    local r = ReglagesBandeau()
    cadreB:ClearAllPoints()
    if r.point ~= "TOP" then r.point, r.x, r.y = "TOP", 0, HAUT_DEFAUT end
    cadreB:SetPoint("TOP", UIParent, "TOP", r.x or 0, r.y or HAUT_DEFAUT)
end

-- Aimantation : au milieu de l'ecran a 12 pixels pres, et a la grille du
-- mode Edition du jeu quand elle est affichee.
local function Aimanter(x, y)
    if math.abs(x) < 12 then x = 0 end
    local e = _G.EditModeManagerFrame
    local grille = e and e:IsShown() and e.Grid and e.Grid:IsShown()
    local pas = grille and tonumber(e.Grid.gridSpacing or (e.GetGridSpacing and e:GetGridSpacing()))
    if pas and pas > 0 then
        if x ~= 0 then x = math.floor(x / pas + 0.5) * pas end
        y = math.floor(y / pas + 0.5) * pas
    end
    return x, y
end

local function ConstruireBandeau()
    if cadreB then return cadreB end
    -- Meme habit que les cartes de la suite : bord dore, fond gris sombre.
    local ok, f = pcall(CreateFrame, "Frame", "QuestCoreBandeau", UIParent, "BackdropTemplate")
    cadreB = ok and f or CreateFrame("Frame", "QuestCoreBandeau", UIParent)
    if cadreB.SetBackdrop then
        cadreB:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
            insets = { left = 3, right = 3, top = 3, bottom = 3 } })
        cadreB:SetBackdropColor(0.09, 0.09, 0.09, 0.9)
        cadreB:SetBackdropBorderColor(0.75, 0.6, 0.35, 1)
    end
    cadreB:SetFrameStrata("HIGH")
    cadreB:SetSize(LARGEUR_BANDEAU, 40)
    cadreB:SetClampedToScreen(true)
    cadreB:SetMovable(true)
    cadreB:EnableMouse(false)
    cadreB:RegisterForDrag("LeftButton")
    cadreB:SetScript("OnDragStart", function(self) if enPlacement then self:StartMoving() end end)
    cadreB:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        -- Repasse en accroche par le milieu haut, puis aimante.
        local echelle = (self:GetEffectiveScale() or 1) / (UIParent:GetEffectiveScale() or 1)
        local cx = (self:GetCenter() or 0) * echelle
        local haut = (self:GetTop() or 0) * echelle
        local x = cx - (UIParent:GetWidth() or 0) / 2
        local y = haut - (UIParent:GetHeight() or 0)
        x, y = Aimanter(x, math.min(0, y))
        local r = ReglagesBandeau()
        if not self:GetCenter() then PlacerCadre() return end
        r.point, r.x, r.y = "TOP", math.floor(x + 0.5), math.floor(y + 0.5)
        PlacerCadre()
    end)
    cadreB.voile = cadreB:CreateTexture(nil, "OVERLAY")
    cadreB.voile:SetAllPoints()
    cadreB.voile:SetColorTexture(0.25, 0.6, 1, 0.22)
    cadreB.voile:Hide()
    cadreB:Hide()
    PlacerCadre()
    cadreB:SetScript("OnUpdate", function(self)
        if enPlacement then self:SetAlpha(1) return end
        local reste = (self.fin or 0) - (NS.Appeler(GetTime) or 0)
        if reste <= 0 then
            self:Hide()
            for _, l in ipairs(lignesB) do l.utile = false end
            return
        end
        -- Un haut fait : il clignote d'abord, reste fixe, puis part en fondu.
        local maintenant = NS.Appeler(GetTime) or 0
        if self.clignoteJusque and maintenant < self.clignoteJusque then
            self:SetAlpha(0.35 + 0.65 * math.abs(math.cos((self.clignoteJusque - maintenant) * math.pi * 2.5)))
            return
        end
        if self.fonduForce then self:SetAlpha(math.min(1, reste / self.fonduForce)) return end
        -- Disparition en fondu (sur la duree choisie) ou d'un coup.
        local r = ReglagesBandeau()
        if r.disparition == "fondu" and r.fondu > 0 then self:SetAlpha(math.min(1, reste / r.fondu))
        else self:SetAlpha(1) end
    end)
    return cadreB
end

local function LigneB(rang)
    local l = lignesB[rang]
    if l then return l end
    l = {}
    l.icone = cadreB:CreateTexture(nil, "ARTWORK")
    l.icone:SetSize(16, 16)
    l.titre = cadreB:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    l.titre:SetJustifyH("LEFT")
    l.detail = cadreB:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    l.detail:SetJustifyH("LEFT")
    -- Troisieme ligne, pour une quete terminee : recompense et niveau.
    l.detail2 = cadreB:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    l.detail2:SetJustifyH("LEFT")
    lignesB[rang] = l
    return l
end

local function Disposer()
    local y = -10
    for rang = 1, MAX_LIGNES do
        local l = lignesB[rang]
        if l and l.utile then
            l.icone:ClearAllPoints()
            l.icone:SetPoint("TOPLEFT", cadreB, "TOPLEFT", 10, y)
            l.titre:ClearAllPoints()
            l.titre:SetPoint("TOPLEFT", l.icone, "TOPRIGHT", 6, 0)
            l.titre:SetPoint("RIGHT", cadreB, "RIGHT", -10, 0)
            l.titre:SetWordWrap(false)
            l.titre:SetText(l.texteTitre)
            l.detail:ClearAllPoints()
            l.detail:SetPoint("TOPLEFT", l.titre, "BOTTOMLEFT", 0, -2)
            l.detail:SetPoint("RIGHT", cadreB, "RIGHT", -10, 0)
            l.detail:SetWordWrap(false)
            l.detail:SetText(l.texteDetail)
            local c = l.couleur
            l.detail:SetTextColor(c[1], c[2], c[3])
            l.icone:Show() l.titre:Show() l.detail:Show()
            if l.texteDetail2 then
                l.detail2:ClearAllPoints()
                l.detail2:SetPoint("TOPLEFT", l.detail, "BOTTOMLEFT", 0, -2)
                l.detail2:SetPoint("RIGHT", cadreB, "RIGHT", -10, 0)
                l.detail2:SetWordWrap(false)
                l.detail2:SetText(l.texteDetail2)
                l.detail2:SetTextColor(1, 0.82, 0)
                l.detail2:Show()
                y = y - 50
            else
                l.detail2:Hide()
                y = y - 36
            end
        elseif l then
            l.icone:Hide() l.titre:Hide() l.detail:Hide() l.detail2:Hide()
        end
    end
    cadreB:SetSize(LARGEUR_BANDEAU, -y + 2)
end

-- Icone de quete du jeu : coche (terminee) ou point d'interrogation gris.
local function PoserIcone(tex, terminee)
    tex:SetTexCoord(0, 1, 0, 1)
    if terminee then
        if not (tex.SetAtlas and pcall(tex.SetAtlas, tex, "QuestTurnin") and tex:GetAtlas()) then
            tex:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
        end
    else
        if not (tex.SetAtlas and pcall(tex.SetAtlas, tex, "QuestNormal") and tex:GetAtlas()) then
            tex:SetTexture("Interface\\GossipFrame\\AvailableQuestIcon")
        end
    end
end

local function Montrer(titre, detail, terminee, detail2, opts)
    ConstruireBandeau()
    -- Une ligne par quete : la meme quete remplace sa ligne.
    local cible
    for rang = 1, MAX_LIGNES do
        local l = lignesB[rang]
        if l and l.utile and l.texteTitre == titre then cible = l break end
    end
    if not cible then
        for rang = 1, MAX_LIGNES do
            local l = LigneB(rang)
            if not l.utile then cible = l break end
        end
    end
    if not cible then
        -- Plein : on decale, la plus ancienne s'en va.
        for rang = 1, MAX_LIGNES - 1 do
            local a, b = lignesB[rang], lignesB[rang + 1]
            a.texteTitre, a.texteDetail, a.couleur, a.terminee = b.texteTitre, b.texteDetail, b.couleur, b.terminee
            a.texteDetail2 = b.texteDetail2
            PoserIcone(a.icone, a.terminee)
        end
        cible = lignesB[MAX_LIGNES]
    end
    cible.utile = true
    cible.texteTitre, cible.texteDetail, cible.terminee = titre, detail, terminee
    cible.texteDetail2 = detail2
    cible.couleur = terminee and { 0.31, 0.82, 0.41 } or { 1, 1, 1 }
    PoserIcone(cible.icone, terminee)
    if type(opts) == "table" and opts.icone then
        cible.icone:SetTexture(opts.icone)
        pcall(cible.icone.SetTexCoord, cible.icone, 0.08, 0.92, 0.08, 0.92)
    end
    Disposer()
    local r = ReglagesBandeau()
    -- Le fondu s'ajoute au temps d'affichage plein.
    local maintenant = NS.Appeler(GetTime) or 0
    cadreB.fin = maintenant + r.duree + (r.disparition == "fondu" and r.fondu or 0)
    cadreB.clignoteJusque, cadreB.fonduForce = nil, nil
    if type(opts) == "table" and opts.clignote then
        -- 1,2 s de clignotement, l'affichage fixe, puis 1,5 s de fondu.
        cadreB.clignoteJusque = maintenant + 1.2
        cadreB.fonduForce = 1.5
        cadreB.fin = maintenant + 1.2 + math.max(3, r.duree) + 1.5
    end
    cadreB:SetAlpha(1)
    cadreB:Show()
end

-- Annonce au groupe (raid, groupe d'instance ou groupe), seulement si groupe.
local function AnnoncerAuGroupe(titre)
    local enGroupe = NS.Lecture("IsInGroup")
    if not (enGroupe and NS.Appeler(enGroupe)) then return end
    local canal = "PARTY"
    if NS.Appeler(NS.Lecture("IsInRaid")) then canal = "RAID" end
    local instance = _G.LE_PARTY_CATEGORY_INSTANCE
    local maison = _G.LE_PARTY_CATEGORY_HOME
    if instance and NS.Appeler(enGroupe, instance) and not (maison and NS.Appeler(enGroupe, maison)) then
        canal = "INSTANCE_CHAT"
    end
    local envoyer = NS.Lecture("C_ChatInfo.SendChatMessage", "SendChatMessage")
    if envoyer then NS.Appeler(envoyer, string.format(L.BANNER_PARTY, titre), canal) end
end

-- Quete terminee : ou la rendre, ce qu'elle rapporte, et l'XP qui manque
-- pour le niveau suivant au regard de tout ce qui est a rendre.
local function DetailsDeRendu(q, id)
    local receveurs = id and NS.ref.Receveurs(id) or {}
    local ligne1 = L.BANNER_DONE
    if receveurs[1] then ligne1 = ligne1 .. "   " .. string.format(NS.ref.RenduAUnObjet(id) and L.TRACK_FIND_OBJECT or L.TRACK_TURN_IN, SansSecondNom(receveurs[1])) end
    local morceaux = {}
    local r = q and q.recompenses or {}
    if (tonumber(r.xp) or 0) > 0 then table.insert(morceaux, NS.ref.NombreLisible(r.xp) .. " XP") end
    if (tonumber(r.argent) or 0) > 0 then table.insert(morceaux, NS.ref.TexteArgent(r.argent)) end
    local manque = (NS.Appeler(UnitXPMax, "player") or 0) - (NS.Appeler(UnitXP, "player") or 0)
    local total = 0
    local cle = NS.ClePersonnage()
    local p = cle and NS.base.Perso(cle)
    for _, x in pairs(p and p.quetes or {}) do
        if x.complete == true then total = total + (tonumber(x.recompenses and x.recompenses.xp) or 0) end
    end
    if manque > 0 and total > 0 then
        if total >= manque then
            table.insert(morceaux, "|cff4fd168" .. L.TRACK_BILAN_LEVEL .. "|r")
        else
            table.insert(morceaux, "|cffb3b3b3" .. string.format(L.BANNER_XP_MISSING, NS.ref.NombreLisible(manque - total)) .. "|r")
        end
    end
    return ligne1, #morceaux > 0 and table.concat(morceaux, "   ") or nil
end

function bandeau.Annoncer(q, textes, terminee, id)
    local titre = q and q.titre or "?"
    if terminee then AnnoncerAuGroupe(titre) end
    if not ReglagesBandeau().actif then return end
    if terminee then
        local ligne1, ligne2 = DetailsDeRendu(q, id)
        Montrer(titre, ligne1, true, ligne2)
    else
        Montrer(titre, table.concat(textes or {}, "   "), false)
    end
end

function bandeau.EnPlacement() return enPlacement == true end

-- Pour l'avancement des membres du groupe (voir Journal.lua).
function bandeau.Montrer(titre, detail, terminee, detail2, opts)
    if enPlacement or not ReglagesBandeau().actif then return end
    Montrer(titre, detail, terminee, detail2, opts)
end

-- Apercu depuis les Parametres : un exemple, avec les reglages en cours.
function bandeau.Apercu()
    if enPlacement then return end
    Montrer(L.BANNER_SAMPLE_TITLE, L.BANNER_SAMPLE_DETAIL, false)
end

function bandeau.Recentrer()
    local r = ReglagesBandeau()
    r.point, r.x, r.y = "TOP", 0, HAUT_DEFAUT
    if cadreB then PlacerCadre() end
end

-- Placement : montre un bandeau d'exemple, deplacable a la souris.
local function Placement(oui)
    ConstruireBandeau()
    enPlacement = oui
    cadreB:EnableMouse(oui)
    cadreB.voile:SetShown(oui)
    if oui then
        for _, l in ipairs(lignesB) do l.utile = false end
        local l = LigneB(1)
        l.utile, l.texteTitre, l.texteDetail, l.couleur, l.terminee = true, L.BANNER_PLACE, L.BANNER_PLACE_HELP, { 1, 1, 1 }, false
        PoserIcone(l.icone, false)
        Disposer()
        cadreB:Show()
    else
        cadreB:Hide()
        for _, l in ipairs(lignesB) do l.utile = false end
    end
end

function bandeau.Placer() Placement(not enPlacement) end

-- En mode Edition du jeu, le bandeau se montre et se deplace aussi.
do
    local e = _G.EditModeManagerFrame
    if e and e.HookScript then
        e:HookScript("OnShow", function() pcall(Placement, true) end)
        e:HookScript("OnHide", function() pcall(Placement, false) end)
    end
end

-- ---------------------------------------------------------------------------
-- Passer une etape d'un parcours (clic droit sur son numero) : elle sort du
-- parcours et de la selection.
function suivi.PasserEtape(idParcours, quete)
    local cle = NS.ClePersonnage()
    if not (cle and NS.parcours and NS.parcours.PasserEtape) then return end
    if NS.parcours.PasserEtape(cle, idParcours, quete) then
        Selection("quetes")[quete] = nil
        Selection("favoris")[quete] = nil
        RafraichirTrajet()
    end
end

-- ---------------------------------------------------------------------------
-- Questie : son suivi de quetes se range tant que le notre est affiche, au
-- meme endroit ; il revient quand on ferme le notre. Rien n'est change dans
-- les reglages de Questie.
-- ---------------------------------------------------------------------------
do
    local function NotreSuiviVisible() return cadre and cadre:IsShown() end
    local function SuiviQuestie() return _G.Questie_BaseFrame end
    local accroche = false

    local function Ranger()
        local q = SuiviQuestie()
        if not q then return end
        if not accroche then
            accroche = true
            q:HookScript("OnShow", function(self)
                if NotreSuiviVisible() and not NS.Appeler(InCombatLockdown) then self:Hide() end
            end)
        end
        if NotreSuiviVisible() then
            if q:IsShown() and not NS.Appeler(InCombatLockdown) then q:Hide() end
        else
            local profil = _G.Questie and _G.Questie.db and _G.Questie.db.profile
            if profil and profil.trackerEnabled and not q:IsShown() and not NS.Appeler(InCombatLockdown) then q:Show() end
        end
    end
    suivi.RangerQuestie = Ranger

    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_ENTERING_WORLD")
    f:SetScript("OnEvent", function()
        -- Questie construit son suivi un peu apres la connexion.
        local plusTard = NS.Lecture("C_Timer.After")
        if plusTard then
            plusTard(3, function() pcall(Ranger) end)
            plusTard(10, function() pcall(Ranger) end)
        end
    end)
end

-- Pour les raccourcis de la suite : montrer ou cacher le suivi des quetes.
if _G.QuestCoreAPI then _G.QuestCoreAPI.BasculerSuivi = function() suivi.Basculer() end end
