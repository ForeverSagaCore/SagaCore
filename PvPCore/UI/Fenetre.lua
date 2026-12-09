local _, NS = ...

-- La fenetre de PvPCore, comme celles de la suite (menu a gauche). Seul,
-- PvPCore a la meme fenetre, avec une page pour faire connaitre la suite.

NS.fenetre = {}
local F = NS.fenetre
local T = NS.T
local function R() return NS.carte.Reglages() end
local function Pct(v) return string.format("%d %%", math.floor((tonumber(v) or 0) * 100 + 0.5)) end

-- ---------------------------------------------------------------------------
-- Le gabarit des zones disposees a chaque rendu (rubriques des pages Honneur
-- et Parties, lignes de la page Macros) : les memes mesures que les outils
-- de la fenetre (O.Section, O.Rangee, O.Detail), un seul code pour toutes.
-- ---------------------------------------------------------------------------
F.TITRE, F.ENTRE_SECTIONS = 34, 8     -- comme O.Section
F.LIGNE, F.ECART = 24, 6              -- comme O.Rangee
F.DETAIL, F.ECART_DETAIL = 18, 2      -- comme O.Detail sur une ligne
F.VALEURS = 340                       -- largeur de la colonne des valeurs, a droite

-- Le titre de section numero n de la zone, a y (avec l'ecart entre deux
-- sections) ; rend le y suivant.
function F.TitreDeZone(page, n, y, texte)
    page.titres = page.titres or {}
    local t = page.titres[n]
    if not t then
        t = { fs = page.zone:CreateFontString(nil, "OVERLAY", "GameFontNormal"), filet = page.zone:CreateTexture(nil, "ARTWORK") }
        t.fs:SetJustifyH("LEFT")
        t.fs:SetWordWrap(false)
        page.titres[n] = t
    end
    if y > 0 then y = y + F.ENTRE_SECTIONS end
    t.fs:ClearAllPoints()
    local ch = NS.charte or {}
    t.fs:SetPoint("TOPLEFT", page.zone, "TOPLEFT", ch.TITRE_X or 2, -(y + (ch.TITRE_Y or 4)))
    t.fs:SetText(texte)
    t.filet:ClearAllPoints()
    t.filet:SetPoint("TOPLEFT", t.fs, "TOPLEFT", 0, -22)
    t.filet:SetSize(page.O.LARGEUR - 10, 1)
    if NS.charte and NS.charte.TitreDeSection then pcall(NS.charte.TitreDeSection, t.fs, t.filet)
    else t.filet:SetColorTexture(0.8, 0.65, 0.35, 0.35) end
    t.fs:Show() t.filet:Show()
    return y + F.TITRE
end

-- L'explication numero n de la zone (une ligne, police d'explication).
function F.DetailDeZone(page, n, y, texte)
    page.details = page.details or {}
    local d = page.details[n]
    if not d then
        d = page.zone:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        d:SetJustifyH("LEFT")
        d:SetWordWrap(false)
        page.details[n] = d
    end
    y = y + F.ECART_DETAIL
    d:ClearAllPoints()
    d:SetPoint("TOPLEFT", page.zone, "TOPLEFT", page.O.RETRAIT, -y)
    d:SetPoint("RIGHT", page.zone, "RIGHT", -10, 0)
    d:SetText(texte)
    d:Show()
    return y + F.DETAIL
end

-- La ligne numero n de la zone : libelle a gauche (nom), un nom de
-- personnage eventuel juste apres (perso), une valeur a droite (valeur).
function F.LigneDeZone(page, n)
    page.lignes = page.lignes or {}
    local l = page.lignes[n]
    if l then return l end
    l = CreateFrame("Frame", nil, page.zone)
    l:SetHeight(F.LIGNE)
    l.nom = l:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    l.nom:SetJustifyH("LEFT")
    l.nom:SetWordWrap(false)
    l.perso = l:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    l.perso:SetJustifyH("LEFT")
    l.perso:SetWordWrap(false)
    l.valeur = l:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    l.valeur:SetJustifyH("RIGHT")
    l.valeur:SetWordWrap(false)
    l.valeur:SetPoint("RIGHT", l, "RIGHT", -10, 0)
    l.valeur:SetWidth(F.VALEURS)
    page.lignes[n] = l
    return l
end

-- Pose une ligne a y : niveau 1 au retrait de la page, niveau 2 un retrait
-- de plus ; finNom : ou s'arrete le libelle, depuis le bord droit (jamais
-- sur deux lignes). Rend le y suivant.
function F.PoserLigne(page, l, y, niveau, finNom)
    local retrait = page.O.RETRAIT * math.max(1, tonumber(niveau) or 1)
    l:ClearAllPoints()
    l:SetPoint("TOPLEFT", page.zone, "TOPLEFT", 0, -y)
    l:SetPoint("RIGHT", page.zone, "RIGHT", 0, 0)
    l.nom:ClearAllPoints()
    l.nom:SetPoint("LEFT", l, "LEFT", retrait, 0)
    l.nom:SetPoint("RIGHT", l, "RIGHT", -(finNom or (F.VALEURS + 20)), 0)
    l:Show()
    return y + F.LIGNE + F.ECART
end

-- Des rubriques ({ titre, lignes }) disposees dans une zone de page : un
-- titre de section par rubrique, puis ses lignes ({ texte, droite, couleur,
-- niveau, perso = { nom, classe, repli } }). Disposees a chaque ouverture : aucun
-- trou quand une rubrique manque.
local function RendreRubriques(page, rubriques)
    for _, t in ipairs(page.titres) do t.fs:Hide() t.filet:Hide() end
    for _, l in ipairs(page.lignes) do l:Hide() end
    local y, nT, nL = 0, 0, 0
    for _, x in ipairs(rubriques) do
        nT = nT + 1
        y = F.TitreDeZone(page, nT, y, x.titre)
        for _, e in ipairs(x.lignes) do
            nL = nL + 1
            local l = F.LigneDeZone(page, nL)
            local suivant = F.PoserLigne(page, l, y, e.niveau)
            l.nom:SetText(e.texte or "")
            l.valeur:SetText(e.droite or "")
            local c = e.couleur or { 1, 1, 1 }
            l.nom:SetTextColor(c[1], c[2], c[3])
            -- Un nom de personnage : a la couleur de sa classe, police des
            -- noms de la suite, juste apres son libelle.
            local p = e.perso
            if p and type(p.nom) == "string" then
                local vide = (e.texte or "") == ""
                if not vide then
                    -- Libelle a sa largeur naturelle (il suit sa police).
                    l.nom:ClearAllPoints()
                    l.nom:SetPoint("LEFT", l, "LEFT", page.O.RETRAIT * math.max(1, tonumber(e.niveau) or 1), 0)
                end
                l.perso:ClearAllPoints()
                l.perso:SetPoint("LEFT", l.nom, vide and "LEFT" or "RIGHT", vide and 0 or 4, 0)
                l.perso:SetPoint("RIGHT", l, "RIGHT", -(F.VALEURS + 20), 0)
                l.perso:SetText(p.nom)
                local k = p.classe or p.repli or c
                l.perso:SetTextColor(k[1], k[2], k[3])
                l.perso.couleurPropre = p.classe and true or nil
                l.perso.nomDePerso = p.classe and true or nil
                l.perso:Show()
            else
                l.perso.couleurPropre, l.perso.nomDePerso = nil, nil
                l.perso:SetText("")
                l.perso:Hide()
            end
            y = suivant
        end
    end
    return y
end

-- Une page de rubriques (honneur, parties), lues a l'ouverture de la page.
local function PageRubriques(cle, icone, libelle, titre, intro, rubriques)
    return { cle = cle, icone = icone, libelle = libelle,
        construire = function(page, O)
            page.t1 = O.Section()
            -- L'explication de la page : une seule ligne.
            page.intro = O.Detail(F.DETAIL)
            page.intro:SetWordWrap(false)
            page.zone = O.Rangee(20)
            -- Haut de la zone : la page prend la hauteur de ses rubriques.
            page.yZone = page.y - 20
            page.titres, page.lignes = {}, {}
        end,
        rendre = function(page)
            page.t1:SetText(titre())
            page.intro:SetText(intro())
            local h = RendreRubriques(page, rubriques())
            page.zone:SetHeight(math.max(h, 20))
            page.hauteur = page.yZone + math.max(h, 20)
        end }
end

local function PageHonneur()
    return PageRubriques("honneur", "Interface\\Icons\\INV_BannerPVP_02",
        function() return T("Honneur", "Honour") end,
        function() return T("Votre JcJ", "Your PvP") end,
        function() return T("Rang, honneur du jour, objectif de la semaine, cibles du jour, files d'attente, partie en cours et quêtes JcJ.",
            "Rank, today's honour and weekly goal, today's targets, queues, current battleground and PvP quests.") end,
        function() return NS.honneur.Rubriques() end)
end

local function PageParties()
    return PageRubriques("parties", "Interface\\Icons\\INV_Misc_Note_02",
        function() return T("Parties", "Matches") end,
        function() return T("Vos parties", "Your matches") end,
        function() return T("Chaque partie terminée : issue, durée, victoires honorables (VH), coups de grâce (CG) et honneur gagné.",
            "Each finished match : result, length, honourable kills (HK), killing blows (KB) and honour gained.") end,
        function() return NS.parties.Rubriques() end)
end

-- Les reglages du suivi : objectif de la semaine, infobulle, resume.
local function PageReglages()
    local function V() return NS.victoires end
    return { cle = "reglages", icone = "Interface\\Icons\\INV_Misc_Gear_01",
        libelle = function() return T("Réglages", "Settings") end,
        construire = function(page, O)
            page.t1 = O.Section()
            -- L'explication de la page : une seule ligne.
            page.intro = O.Detail(F.DETAIL)
            page.intro:SetWordWrap(false)
            page.sObjectif = O.Section()
            page.rObjectif = O.Rangee()
            -- La valeur entre fleches simples (1) et doubles (5), comme la suite.
            O.Curseur(page.rObjectif, 0, 999, 1, function() return V().Objectif() end,
                function(v) V().PoserObjectif(v) end, function(v) return tostring(math.floor(v)) end, true, 5)
            page.dObjectif = O.Detail(F.DETAIL)
            page.sInfobulle = O.Section()
            page.rInfobulle = O.Rangee()
            page.cInfobulle = O.Case(page.rInfobulle, function(oui) V().Reglages().infobulle = oui and true or false end)
            page.cInfobulle:SetPoint("RIGHT", page.rInfobulle, "RIGHT", -10, 0)
            page.dInfobulle = O.Detail(F.DETAIL)
            page.sFiles = O.Section()
            page.rFiles = O.Rangee()
            page.cFiles = O.Case(page.rFiles, function(oui) V().Reglages().files = oui and true or false end)
            page.cFiles:SetPoint("RIGHT", page.rFiles, "RIGHT", -10, 0)
            page.dFiles = O.Detail(F.DETAIL)
            page.sFin = O.Section()
            page.rResume = O.Rangee()
            page.cResume = O.Case(page.rResume, function(oui) V().Reglages().resume = oui and true or false end)
            page.cResume:SetPoint("RIGHT", page.rResume, "RIGHT", -10, 0)
            for _, d in ipairs({ page.dObjectif, page.dInfobulle, page.dFiles }) do d:SetWordWrap(false) end
        end,
        rendre = function(page)
            page.t1:SetText(T("Réglages du suivi JcJ", "PvP tracking settings"))
            page.intro:SetText(T("Ce que PvPCore suit pour vous : honneur du jour, rendement de chaque cible et résultat de vos parties.",
                "What PvPCore tracks for you : today's honour, returns of each target and the result of your matches."))
            page.sObjectif:SetText(T("Objectif de la semaine", "Weekly goal"))
            page.rObjectif.nom:SetText(T("Honneur visé, en milliers (0 : aucun)", "Target honour, in thousands (0 : none)"))
            page.dObjectif:SetText(T("Suivi en page Honneur et dans l'onglet JcJ du suivi des quêtes, avec les 15 victoires pour être classé.",
                "Shown on the Honour page and in the quest tracker's PvP tab, with the 15 kills to be ranked."))
            page.sInfobulle:SetText(T("Victoires honorables", "Honourable kills"))
            page.rInfobulle.nom:SetText(T("Victoires du jour dans l'infobulle des adversaires", "Today's kills in enemy player tooltips"))
            page.cInfobulle:SetChecked(V().Reglages().infobulle ~= false)
            page.dInfobulle:SetText(T("Même cible le même jour : 100, 75, 50, 25 puis 0 % de l'honneur.",
                "Same target on the same day : 100, 75, 50, 25 then 0 % of the honour."))
            page.sFiles:SetText(T("Files d'attente", "Queues"))
            page.rFiles.nom:SetText(T("Avertir quand un champ de bataille est prêt", "Warn when a battleground is ready"))
            page.cFiles:SetChecked(V().Reglages().files ~= false)
            page.dFiles:SetText(T("Le temps pour entrer dans votre discussion, puis un rappel sonore 15 secondes avant la fin.",
                "The time left to enter in your chat, then a sound 15 seconds before it runs out."))
            page.sFin:SetText(T("Fin de partie", "End of match"))
            page.rResume.nom:SetText(T("Résumé de la partie dans votre discussion (vous seul)", "Match summary in your chat (only you)"))
            page.cResume:SetChecked(V().Reglages().resume ~= false)
        end }
end

local function PageCarte()
    return { cle = "carte", icone = "Interface\\Icons\\INV_Misc_Map_01",
        libelle = function() return T("La carte", "The map") end,
        construire = function(page, O)
            page.t1 = O.Section()
            -- L'explication de la page : une seule ligne.
            page.intro = O.Detail(F.DETAIL)
            page.intro:SetWordWrap(false)
            page.sAffichage = O.Section()
            page.rVoir = O.Rangee()
            page.cVoir = O.Case(page.rVoir, function(oui) R().affichee = oui and true or false end)
            page.cVoir:SetPoint("RIGHT", page.rVoir, "RIGHT", -10, 0)
            page.rPartout = O.Rangee()
            page.cPartout = O.Case(page.rPartout, function(oui) R().partout = oui and true or false end)
            page.cPartout:SetPoint("RIGHT", page.rPartout, "RIGHT", -10, 0)
            page.rVerrou = O.Rangee()
            page.cVerrou = O.Case(page.rVerrou, function(oui) R().verrouillee = oui and true or false end)
            page.cVerrou:SetPoint("RIGHT", page.rVerrou, "RIGHT", -10, 0)
            page.rTaille = O.Rangee()
            O.Curseur(page.rTaille, 150, 600, 10, function() return R().taille end, function(v) R().taille = v end, nil, true, 50)
            page.rCentre = O.Rangee()
            page.bCentre = O.Bouton(page.rCentre, 120, function() NS.carte.Recentrer() end)
            page.bCentre:SetPoint("RIGHT", page.rCentre, "RIGHT", -10, 0)
            page.sTransparence = O.Section()
            page.rMarche = O.Rangee()
            O.Curseur(page.rMarche, 0, 1, 0.05, function() return R().alphaMarche end, function(v) R().alphaMarche = v end, Pct, true, 0.25)
            page.rArret = O.Rangee()
            O.Curseur(page.rArret, 0, 1, 0.05, function() return R().alphaArret end, function(v) R().alphaArret = v end, Pct, true, 0.25)
            page.sSous = O.Section()
            page.rObjectifs = O.Rangee()
            page.cObjectifs = O.Case(page.rObjectifs, function(oui) R().objectifs = oui and true or false end)
            page.cObjectifs:SetPoint("RIGHT", page.rObjectifs, "RIGHT", -10, 0)
            page.rPorteurs = O.Rangee()
            page.cPorteurs = O.Case(page.rPorteurs, function(oui) R().porteurs = oui and true or false end)
            page.cPorteurs:SetPoint("RIGHT", page.rPorteurs, "RIGHT", -10, 0)
            page.rMinuteurs = O.Rangee()
            page.cMinuteurs = O.Case(page.rMinuteurs, function(oui) R().minuteurs = oui and true or false end)
            page.cMinuteurs:SetPoint("RIGHT", page.rMinuteurs, "RIGHT", -10, 0)
            page.sAnnonces = O.Section()
            page.rClic = O.Rangee()
            page.cClic = O.Case(page.rClic, function(oui) R().clic = oui and true or false end)
            page.cClic:SetPoint("RIGHT", page.rClic, "RIGHT", -10, 0)
            page.dClic = O.Detail(F.DETAIL)
            page.dClic:SetWordWrap(false)
            page.aide = O.Detail(F.DETAIL)
            page.aide:SetWordWrap(false)
        end,
        rendre = function(page)
            page.t1:SetText(T("La carte de champ de bataille", "The battleground map"))
            page.sAnnonces:SetText(T("Annonces", "Calls"))
            page.rClic.nom:SetText(T("Clic sur une base ou une tour pour annoncer", "Click a base or tower to make a call"))
            page.cClic:SetChecked(R().clic ~= false)
            page.dClic:SetText(T("Une liste s'ouvre : Inc 1, 2, 3, 5+ ou dégagé. Rien ne part sans votre choix. Carte verrouillée : pas de clic.",
                "A list opens : Inc 1, 2, 3, 5+ or clear. Nothing is sent until you pick. Locked map : no click."))
            page.intro:SetText(T("Une petite carte à placer où vous voulez : votre groupe en couleur de classe, vous en flèche, bases et tours.",
                "A small map you place anywhere : your group in class colour, you as an arrow, bases and towers."))
            page.sAffichage:SetText(T("Affichage", "Display"))
            page.rVoir.nom:SetText(T("Afficher la carte en champ de bataille", "Show the map in battlegrounds"))
            page.cVoir:SetChecked(R().affichee ~= false)
            page.rPartout.nom:SetText(T("L'afficher aussi hors des champs de bataille", "Also show it outside battlegrounds"))
            page.cPartout:SetChecked(R().partout == true)
            page.rVerrou.nom:SetText(T("Verrouiller (les clics passent au travers)", "Lock (clicks go through)"))
            page.cVerrou:SetChecked(R().verrouillee == true)
            page.rTaille.nom:SetText(T("Largeur", "Width"))
            page.rCentre.nom:SetText(T("Position", "Position"))
            page.bCentre:SetText(T("Recentrer", "Recenter"))
            page.sTransparence:SetText(T("Transparence", "Transparency"))
            page.rMarche.nom:SetText(T("Opacité en mouvement", "Opacity while moving"))
            page.rArret.nom:SetText(T("Opacité à l'arrêt", "Opacity when stopped"))
            page.sSous:SetText(T("Sous la carte", "Below the map"))
            page.rObjectifs.nom:SetText(T("Objectifs et fin estimée des ressources", "Objectives and estimated end of resources"))
            page.cObjectifs:SetChecked(R().objectifs ~= false)
            page.rPorteurs.nom:SetText(T("Porteurs de drapeau", "Flag carriers"))
            page.cPorteurs:SetChecked(R().porteurs ~= false)
            page.rMinuteurs.nom:SetText(T("Minuteurs : début de partie, bases et tours", "Timers : match start, bases and towers"))
            page.cMinuteurs:SetChecked(R().minuteurs ~= false)
            page.aide:SetText(T("Raccourcis (Options, Raccourcis, PvPCore) : carte visible ou cachée ; un second appui revient au réglage.",
                "Key bindings (Options, Key Bindings, PvPCore) : map shown or hidden ; press again to go back to settings."))
        end }
end

-- La page de la suite complete (PvPCore installe seul).
local ADRESSE_SUITE = "https://www.curseforge.com/projects/1817365"
local function PageSuite()
    -- Les add-ons de la suite, une ligne chacun (nom a sa couleur de famille).
    local ADDONS = {
        { "CraftCore", "Fabrications et métiers", "Crafting and professions" },
        { "QuestCore", "Quêtes et trajets", "Quests and routes" },
        { "MapCore", "Carte et services", "Map and services" },
        { "LegacyCore", "Héritage", "Legacy" },
    }
    return { cle = "suite", icone = "Interface\\Icons\\INV_Misc_Book_11",
        libelle = function() return T("La suite", "The suite") end,
        construire = function(page, O)
            page.t1 = O.Section()
            page.intro = O.Detail(F.DETAIL)
            page.intro:SetWordWrap(false)
            page.sAddons = O.Section()
            page.rAddons = {}
            for i = 1, #ADDONS do
                local r = O.Rangee()
                r.valeur = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                r.valeur:SetPoint("RIGHT", r, "RIGHT", O.DROITE, 0)
                r.valeur:SetJustifyH("RIGHT")
                page.rAddons[i] = r
            end
            page.sLien = O.Section()
            page.rLien = O.Rangee(28)
            local e = CreateFrame("EditBox", nil, page.rLien, "InputBoxTemplate")
            e:SetSize(420, 24)
            -- Comme tout controle : cale a droite, le libelle a gauche.
            e:SetPoint("RIGHT", page.rLien, "RIGHT", O.DROITE, 0)
            e:SetAutoFocus(false)
            e:SetText(ADRESSE_SUITE)
            e:SetCursorPosition(0)
            e:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
            e:SetScript("OnTextChanged", function(self, parUtilisateur)
                if parUtilisateur then self:SetText(ADRESSE_SUITE) self:HighlightText() end
            end)
            e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
            table.insert(page.focus, e)
            page.aide = O.Detail(F.DETAIL)
            page.aide:SetWordWrap(false)
        end,
        rendre = function(page)
            local S = _G.CoreSuite
            page.t1:SetText("Forever SagaCore")
            page.intro:SetText(T("Installés ensemble, les add-ons de la suite partagent la même fenêtre, les réglages et la manette.",
                "Installed together, the suite's add-ons share one window, the same settings and gamepad controls."))
            page.sAddons:SetText(T("Les add-ons de la suite", "The suite's add-ons"))
            for i, a in ipairs(ADDONS) do
                local r = page.rAddons[i]
                r.nom:SetText((S and S.Signe) and S.Signe(a[1]) or a[1])
                r.valeur:SetText(T(a[2], a[3]))
            end
            page.sLien:SetText("CurseForge")
            page.rLien.nom:SetText(T("La suite complète", "The complete suite"))
            page.aide:SetText(T("Cliquez sur l'adresse, puis Ctrl+C (Cmd+C sur Mac) pour la copier.", "Click the address, then Ctrl+C (Cmd+C on Mac) to copy it."))
        end }
end

function F.Construire()
    local S = _G.CoreSuite
    if F.w or not (S and S.FenetreAPages) then return F.w end
    local pages = { PageHonneur(), PageParties(), NS.pageMacros.Page(), PageCarte(), PageReglages() }
    if S.Seul and S.Seul() then table.insert(pages, PageSuite()) end
    F.w = S.FenetreAPages({
        nom = "PvPCoreFenetre", cle = "PvPCore", icone = "Interface\\Icons\\INV_BannerPVP_02",
        titre = function() return "PvPCore" end,
        pages = pages,
    })
    return F.w
end

function F.Ouvrir()
    local S = _G.CoreSuite
    if F.Construire() and S and S.Ouvrir then S.Ouvrir("PvPCore") return true end
    return false
end

-- En champ de bataille, la page Honneur se tient a jour (une fois par
-- seconde, seulement quand elle est affichee).
local veille, attente = CreateFrame("Frame"), 1
veille:SetScript("OnUpdate", function(_, ecoule)
    attente = attente - (ecoule or 0)
    if attente > 0 then return end
    attente = 1
    local w = F.w
    if w and w.cadre and w.cadre:IsShown() and w.page == "honneur" and NS.honneur.EnChamp() then pcall(w.Rendre) end
end)
