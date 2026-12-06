local _, NS = ...

-- La fenetre de CalendarCore, comme celles de la suite (menu a gauche) :
-- Agenda (le mois du personnage choisi dans la bande du haut, puis le jour
-- choisi), Importer (le code de l'app ou de la page web, et celui a reprendre
-- de l'autre cote), Parametres.

NS.fenetre = {}
local F = NS.fenetre
local T = NS.T
local A = NS.agenda

local VERT = { 0.35, 0.85, 0.35 }

local ICONES = {
    craft = "Interface\\Icons\\Trade_BlackSmithing",
    farming = "Interface\\Icons\\Trade_Herbalism",
    metier = "Interface\\Icons\\INV_Misc_Book_11",
    zone = "Interface\\Icons\\INV_Misc_Map_01",
    quetes = "Interface\\Icons\\INV_Misc_Book_08",
}
local function NomDuType(t)
    if t == "craft" then return T("Session de craft", "Crafting session") end
    if t == "farming" then return T("Session de farming", "Farming session") end
    if t == "metier" then return T("Monter un métier", "Level a profession") end
    if t == "zone" then return T("Vider une zone", "Clear a zone") end
    return T("Suite de quêtes", "Quest chain")
end
F.NomDuType = NomDuType
-- L'objectif apres le titre, en gris : « jusqu'au rang 225 », « x40 ».
function F.TexteObjectif(a)
    local n = tonumber(a and a.objectif) or 0
    if n <= 0 then return "" end
    if a.type == "craft" or a.type == "metier" then
        return "  |cffb3b3b3" .. string.format(T("jusqu'au rang %d", "up to rank %d"), n) .. "|r"
    elseif a.type == "farming" then
        return "  |cffb3b3b3x" .. n .. "|r"
    end
    return ""
end
local function Duree(min)
    min = tonumber(min) or 0
    if min < 60 then return string.format("%d min", min) end
    if min % 60 == 0 then return string.format("%d h", min / 60) end
    return string.format("%d h %02d", math.floor(min / 60), min % 60)
end

-- Le personnage montre : celui choisi dans la bande, sinon le connecte.
local function PersoMontre()
    return F.persoChoisi or NS.ClePersonnage()
end
local function LibelleJour(debut, aujourdhui)
    if debut == aujourdhui then return T("Aujourd'hui", "Today") end
    if debut == A.DebutDuJour(aujourdhui + 36 * 3600) then return T("Demain", "Tomorrow") end
    local jours = { T("Dimanche", "Sunday"), T("Lundi", "Monday"), T("Mardi", "Tuesday"), T("Mercredi", "Wednesday"),
        T("Jeudi", "Thursday"), T("Vendredi", "Friday"), T("Samedi", "Saturday") }
    local d = date("*t", debut)
    return string.format("%s %d/%02d", jours[d.wday], d.day, d.month)
end

-- ---------------------------------------------------------------------------
-- Agenda : le mois en grille (lundi en premier), puis le jour choisi.
-- ---------------------------------------------------------------------------
local HAUT_CASE = 54
local PASTILLES_PAR_CASE, TAILLE_PASTILLE, PAS_PASTILLE = 4, 13, 21
local ECART_CASE = 6

-- Les tuiles de la suite (comme les cartes de GloryCore).
local BORD = { 0.55, 0.42, 0.2 }
local function SurParchemin() return NS.charte and NS.charte.Fond and NS.charte.Fond() == "parchemin" end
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
local OR = { 1, 0.82, 0 }
local GRIS = { 0.5, 0.5, 0.5 }
local function NomDuMois(m)
    local noms = { T("Janvier", "January"), T("Février", "February"), T("Mars", "March"), T("Avril", "April"),
        T("Mai", "May"), T("Juin", "June"), T("Juillet", "July"), T("Août", "August"),
        T("Septembre", "September"), T("Octobre", "October"), T("Novembre", "November"), T("Décembre", "December") }
    return noms[m] or ""
end
local function Midi(annee, mois, jour)
    return time({ year = annee, month = mois, day = jour, hour = 12 })
end

-- Une pastille d'activite : l'icone du type en rond, dans l'anneau d'or du
-- jeu (celui de la minicarte), comme les icones rondes de la suite.
local function Pastille(parent, taille)
    local p = CreateFrame("Frame", nil, parent)
    p:SetSize(taille, taille)
    p.icone = p:CreateTexture(nil, "ARTWORK")
    p.icone:SetSize(taille, taille)
    p.icone:SetPoint("CENTER")
    -- Le masque rond de la suite (CreateMaskTexture), qui rogne vraiment
    -- l'icone : rien ne depasse de l'anneau.
    local S = _G.CoreSuite
    if S and S.ArrondirSansBord then S.ArrondirSansBord(p.icone)
    elseif p.icone.SetMask then pcall(p.icone.SetMask, p.icone, "Interface\\CharacterFrame\\TempPortraitAlphaMask") end
    p.anneau = p:CreateTexture(nil, "OVERLAY")
    p.anneau:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    -- Geometrie du bouton de suivi de la minicarte : icone de 20 a (6, -6)
    -- dans un anneau de 54. L'icone remplit juste le trou de l'anneau.
    p.anneau:SetSize(taille * 2.7, taille * 2.7)
    p.anneau:SetPoint("TOPLEFT", p.icone, "TOPLEFT", -taille * 0.3, taille * 0.3)
    p.SetTexture = function(self, t) self.icone:SetTexture(t) end
    p.SetDesaturated = function(self, oui) self.icone:SetDesaturated(oui) end
    return p
end

-- Une ligne d'activite (pastille, heure, titre, duree, case Fait) : la
-- meme geometrie que les rangees de la page (O.Rangee : 24 de haut, 6
-- d'ecart), le retrait des textes et le bord droit des controles.
local HAUT_LIGNE, ECART_LIGNE = 24, 6
local function Ligne(page, zone, n)
    local l = page.lignes[n]
    if l then return l end
    local O = page.O
    l = CreateFrame("Frame", nil, zone)
    l:SetHeight(HAUT_LIGNE)
    l.icone = Pastille(l, 18)
    l.icone:SetPoint("LEFT", l, "LEFT", O.RETRAIT, 0)
    l.heure = l:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    l.heure:SetPoint("LEFT", l.icone, "RIGHT", 10, 0)
    l.heure:SetWidth(46)
    l.heure:SetJustifyH("LEFT")
    l.titre = l:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    l.titre:SetPoint("LEFT", l.heure, "RIGHT", 6, 0)
    l.titre:SetJustifyH("LEFT")
    l.titre:SetWordWrap(false)
    l.case = CreateFrame("CheckButton", nil, l, "UICheckButtonTemplate")
    l.case:SetSize(22, 22)
    l.case:SetPoint("RIGHT", l, "RIGHT", O.DROITE, 0)
    l.fait = l:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    l.fait:SetPoint("RIGHT", l.case, "LEFT", -2, 0)
    l.duree = l:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    l.duree:SetPoint("RIGHT", l.fait, "LEFT", -16, 0)
    l.duree:SetJustifyH("RIGHT")
    l.titre:SetPoint("RIGHT", l.duree, "LEFT", -10, 0)
    l.case:SetScript("OnClick", function(self)
        if self.id then A.Basculer(self.id) end
        if F.w then F.w.Rendre() end
    end)
    table.insert(page.focus, l.case)
    page.lignes[n] = l
    return l
end

local function PageAujourdhui()
    return { cle = "aujourdhui", icone = "Interface\\Icons\\Spell_Holy_BorrowedTime",
        libelle = function() return T("Agenda", "Schedule") end,
        construire = function(page, O)
            -- La grille en retrait, comme tout le corps, jusqu'au bord droit
            -- des controles : 7 colonnes, l'ecart des tuiles compris.
            local lc = math.floor((O.LARGEUR - 10 + O.DROITE - O.RETRAIT + ECART_CASE) / 7)
            -- Le titre de la page : le mois. Sur sa ligne, a droite, ses
            -- trois boutons (Mettre a jour l'app, mois precedent, suivant),
            -- cales sur le filet du titre : ils le suivent partout.
            page.tMois = O.Section()
            local filet = page.sections[#page.sections][2]
            local function Fleche(sens)
                local b = CreateFrame("Button", nil, page.cadre)
                b:SetSize(26, 26)
                local base = sens < 0 and "Interface\\Buttons\\UI-SpellbookIcon-PrevPage-" or "Interface\\Buttons\\UI-SpellbookIcon-NextPage-"
                b:SetNormalTexture(base .. "Up")
                b:SetPushedTexture(base .. "Down")
                b:SetDisabledTexture(base .. "Disabled")
                b:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
                b:SetScript("OnClick", function()
                    local m = F.mois
                    local mois, annee = m.mois + sens, m.annee
                    if mois < 1 then mois, annee = 12, annee - 1 elseif mois > 12 then mois, annee = 1, annee + 1 end
                    F.mois = { annee = annee, mois = mois }
                    local auj = date("*t")
                    if auj.year == annee and auj.month == mois then F.jour = A.DebutDuJour(time())
                    else F.jour = A.DebutDuJour(Midi(annee, mois, 1)) end
                    if F.w then F.w.Rendre() end
                end)
                table.insert(page.focus, b)
                return b
            end
            page.bPrec = Fleche(-1)
            page.bSuiv = Fleche(1)
            page.bSuiv:SetPoint("BOTTOMRIGHT", filet, "TOPRIGHT", O.DROITE, 0)
            page.bPrec:SetPoint("RIGHT", page.bSuiv, "LEFT", 0, 0)
            -- Mettre l'app a jour : le jeu n'ecrit ses sauvegardes qu'au
            -- rechargement ; un clic prepare les donnees et recharge
            -- l'interface (quelques secondes). Rien n'est envoye nulle part.
            page.bMaj = O.Bouton(page.cadre, 160, function()
                pcall(NS.export.Ecrire)
                -- La fenetre se rouvre apres le rechargement.
                A.Base().rouvrir = true
                if _G.ReloadUI then _G.ReloadUI() end
            end)
            page.bMaj:ClearAllPoints()
            page.bMaj:SetPoint("RIGHT", page.bPrec, "LEFT", -12, 0)
            -- La suite signe l'infobulle en bas (« Infos de CalendarCore »).
            page.bMaj:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                GameTooltip:SetText(T("Mettre à jour l'app", "Update the app"), 1, 0.82, 0)
                GameTooltip:AddLine(T("Prépare vos données pour l'app et la page web, puis recharge l'interface (quelques secondes). Rien n'est envoyé sur Internet.",
                    "Prepares your data for the app and the web page, then reloads the interface (a few seconds). Nothing is sent over the Internet."), 1, 1, 1, true)
                GameTooltip:Show()
            end)
            page.bMaj:SetScript("OnLeave", function() GameTooltip:Hide() end)
            -- Une explication d'une ligne sous le titre.
            page.intro = O.Detail(18)
            page.intro:SetWordWrap(false)
            -- Les jours de la semaine, centres sur leurs tuiles.
            local entete = CreateFrame("Frame", nil, page.cadre)
            entete:SetSize(lc * 7, 16)
            O.Placer(entete, 16, 6, O.RETRAIT)
            local noms = { T("Lun", "Mon"), T("Mar", "Tue"), T("Mer", "Wed"), T("Jeu", "Thu"), T("Ven", "Fri"), T("Sam", "Sat"), T("Dim", "Sun") }
            for i = 1, 7 do
                local f = entete:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
                f:SetPoint("TOPLEFT", entete, "TOPLEFT", (i - 1) * lc, 0)
                f:SetWidth(lc - ECART_CASE)
                f:SetJustifyH("CENTER")
                f:SetText(noms[i])
            end
            -- La grille : 6 semaines de 7 jours, en tuiles de la suite (les
            -- cartes de GloryCore : roche du jeu, liseré, lueur d'or).
            local grille = CreateFrame("Frame", nil, page.cadre)
            grille:SetSize(lc * 7, (HAUT_CASE + ECART_CASE) * 6)
            O.Placer(grille, (HAUT_CASE + ECART_CASE) * 6, 4, O.RETRAIT)
            page.cases = {}
            for r = 1, 6 do
                for c = 1, 7 do
                    local b = Tuile(grille)
                    b:SetSize(lc - ECART_CASE, HAUT_CASE)
                    b:SetPoint("TOPLEFT", grille, "TOPLEFT", (c - 1) * lc, -((r - 1) * (HAUT_CASE + ECART_CASE)))
                    -- Le numero du jour : le texte du corps, comme le reste.
                    b.num = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                    b.num:SetPoint("TOPLEFT", b, "TOPLEFT", 8, -7)
                    b.num.couleurPropre = true
                    b.marques = {}
                    -- Quatre places par case, des pastilles propres au
                    -- calendrier (plus petites que les icones des listes) :
                    -- jusqu'a quatre activites, sinon trois et « +N » a la
                    -- quatrieme place.
                    for i = 1, PASTILLES_PAR_CASE do
                        local m = Pastille(b, TAILLE_PASTILLE)
                        m:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -10 - (i - 1) * PAS_PASTILLE, 10)
                        b.marques[i] = m
                    end
                    b.plus = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                    b.plus:SetPoint("CENTER", b.marques[PASTILLES_PAR_CASE], "CENTER", 0, 0)
                    b.plus.couleurPropre = true
                    b:SetScript("OnClick", function(self)
                        if self.debut then F.jour = self.debut end
                        if F.w then F.w.Rendre() end
                    end)
                    table.insert(page.focus, b)
                    table.insert(page.cases, b)
                end
            end
            -- Le jour choisi.
            page.tJour = O.Section()
            page.dJour = O.Detail(18)
            page.dJour:SetWordWrap(false)
            page.zone = O.Rangee(20)
            page.yZone = page.y - 20
            page.lignes = {}
        end,
        rendre = function(page)
            local cle = PersoMontre()
            local maintenant = NS.Appeler(time) or 0
            local aujourdhui = A.DebutDuJour(maintenant)
            if not F.mois then
                local d = date("*t", maintenant)
                F.mois = { annee = d.year, mois = d.month }
            end
            F.jour = F.jour or aujourdhui
            local m = F.mois
            page.tMois:SetText(string.format("%s %d", NomDuMois(m.mois), m.annee))
            page.bMaj:SetText(T("Mettre à jour l'app", "Update the app"))

            -- Les activites du personnage, jour par jour, sur les 6 semaines.
            local premier = Midi(m.annee, m.mois, 1)
            local decalage = (date("*t", premier).wday + 5) % 7
            local debutGrille = A.DebutDuJour(premier - decalage * 86400)
            local finGrille = A.DebutDuJour(debutGrille + 42 * 86400 + 12 * 3600)
            local parJour, duMois, autres = {}, 0, 0
            for _, a in ipairs(A.Entre(debutGrille, finGrille)) do
                local j = A.DebutDuJour(a.date or 0)
                if a.perso == cle then
                    parJour[j] = parJour[j] or {}
                    table.insert(parJour[j], a)
                    if date("*t", j).month == m.mois then duMois = duMois + 1 end
                elseif date("*t", j).month == m.mois then
                    autres = autres + 1
                end
            end

            local j = debutGrille
            for _, b in ipairs(page.cases) do
                local d = date("*t", j)
                b.debut = j
                local duMoisCourant = d.month == m.mois
                -- Les jours des mois voisins ne s'affichent pas.
                b:SetShown(duMoisCourant)
                if duMoisCourant then
                    local liste = parJour[j] or {}
                    local faites = 0
                    for _, a in ipairs(liste) do if a.faite then faites = faites + 1 end end
                    b.num:SetText(d.day)
                    if #liste > 0 and faites == #liste then b.num:SetTextColor(VERT[1], VERT[2], VERT[3])
                    elseif j == aujourdhui then b.num:SetTextColor(OR[1], OR[2], OR[3])
                    elseif #liste > 0 then b.num:SetTextColor(1, 1, 1)
                    else b.num:SetTextColor(GRIS[1], GRIS[2], GRIS[3]) end
                    local montrees = (#liste > PASTILLES_PAR_CASE) and (PASTILLES_PAR_CASE - 1) or #liste
                    for i = 1, PASTILLES_PAR_CASE do
                        local a = (i <= montrees) and liste[i] or nil
                        if a then
                            b.marques[i]:SetTexture(ICONES[a.type] or ICONES.quetes)
                            b.marques[i]:SetDesaturated(a.faite and true or false)
                            b.marques[i]:Show()
                        else b.marques[i]:Hide() end
                    end
                    b.plus:SetText(#liste > PASTILLES_PAR_CASE and ("+" .. (#liste - montrees)) or "")
                    -- Vide : tuile legere ; le jour choisi : liseré d'or.
                    b.tuile = #liste == 0
                    b.actif = (j == F.jour) or nil
                    Teinter(b)
                end
                j = A.DebutDuJour(j + 36 * 3600)
            end

            -- Une ligne : le personnage est celui choisi dans la bande du haut
            -- (son nom y est, a sa couleur de classe).
            if duMois == 0 then
                page.intro:SetText(T("Rien de prévu ce mois-ci : préparez vos journées dans l'app ou la page web, puis importez le code.",
                    "Nothing planned this month : plan your days in the app or the web page, then import the code."))
            elseif autres > 0 then
                page.intro:SetText(string.format(T("%d activité(s) ce mois-ci pour ce personnage, %d pour vos autres personnages.",
                    "%d activity(ies) this month for this character, %d for your other characters."), duMois, autres))
            else
                page.intro:SetText(string.format(T("%d activité(s) ce mois-ci pour ce personnage. Choisissez un jour pour le détail.",
                    "%d activity(ies) this month for this character. Pick a day for the detail."), duMois))
            end

            -- Le detail du jour choisi.
            page.tJour:SetText(LibelleJour(F.jour, aujourdhui))
            local zone = page.zone
            for _, l in ipairs(page.lignes) do l:Hide() end
            local liste = parJour[F.jour]
            if not liste then
                liste = {}
                for _, a in ipairs(A.Entre(F.jour, A.DebutDuJour(F.jour + 36 * 3600))) do
                    if a.perso == cle then table.insert(liste, a) end
                end
            end
            local y = 0
            for n, a in ipairs(liste) do
                local l = Ligne(page, zone, n)
                l:ClearAllPoints()
                l:SetPoint("TOPLEFT", zone, "TOPLEFT", 0, -y)
                l:SetPoint("RIGHT", zone, "RIGHT", 0, 0)
                l.icone:SetTexture(ICONES[a.type] or ICONES.quetes)
                l.heure:SetText(date("%H:%M", a.date or 0))
                l.titre:SetText(((a.detail and a.detail ~= "") and a.detail or NomDuType(a.type)) .. F.TexteObjectif(a))
                l.duree:SetText(Duree(a.duree))
                l.fait:SetText(T("Fait", "Done"))
                l.case.id = a.id
                l.case:SetChecked(a.faite and true or false)
                if a.faite then l.titre:SetTextColor(VERT[1], VERT[2], VERT[3]) else l.titre:SetTextColor(1, 1, 1) end
                l:Show()
                y = y + HAUT_LIGNE + ECART_LIGNE
            end
            if #liste == 0 then
                page.dJour:SetText(T("Rien de prévu ce jour-là.", "Nothing planned that day."))
            else
                page.dJour:SetText(T("Cochez « Fait » quand c'est fait : l'app le saura.", "Tick « Done » when it is done : the app will know."))
            end
            zone:SetHeight(math.max(y, 20))
            page.hauteur = page.yZone + math.max(y, 20)
        end }
end

-- ---------------------------------------------------------------------------
-- Importer
-- ---------------------------------------------------------------------------
local function ChampCode(parent, largeur, lectureSeule)
    local e = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    e:SetSize(largeur, 22)
    e:SetAutoFocus(false)
    e:SetMaxLetters(0)
    e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    if lectureSeule then
        e:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
        e:SetScript("OnTextChanged", function(self, parUtilisateur)
            if parUtilisateur and self.texte then self:SetText(self.texte) self:HighlightText() end
        end)
    end
    return e
end

-- Une explication d'une ligne (jamais deux : le texte est court).
local function Explication(O)
    local t = O.Detail(18)
    t:SetWordWrap(false)
    return t
end
-- Le champ du jeu deborde de 5 a gauche de son cadre : son bord visible
-- tombe ainsi sur le retrait des textes.
local function XChamp(O) return O.RETRAIT + 5 end

local function PageImporter()
    return { cle = "importer", icone = "Interface\\Icons\\INV_Misc_Note_01",
        libelle = function() return T("Importer", "Import") end,
        construire = function(page, O)
            page.t1 = O.Section()
            page.intro = Explication(O)
            page.rCode = O.Rangee(28)
            page.eCode = ChampCode(page.rCode, O.LARGEUR - 160)
            page.eCode:SetPoint("LEFT", page.rCode, "LEFT", XChamp(O), 0)
            table.insert(page.focus, page.eCode)
            page.bImporter = O.Bouton(page.rCode, 100, function()
                local ok, message = A.Importer(page.eCode:GetText())
                page.resultat = message
                page.resultatOk = ok
                if ok then page.eCode:SetText("") end
                page.eCode:ClearFocus()
            end)
            page.bImporter:SetPoint("RIGHT", page.rCode, "RIGHT", O.DROITE, 0)
            page.eCode:SetScript("OnEnterPressed", function() page.bImporter:Click() end)
            -- Le resultat (accepte en vert, refuse en rouge) est un etat, pas
            -- une explication : texte du corps, qui garde sa couleur.
            page.dResultat = O.Texte(18)
            page.dResultat:SetWordWrap(false)
            page.dSansApp = Explication(O)
            page.t2 = O.Section()
            page.intro2 = Explication(O)
            page.rSortie = O.Rangee(28)
            page.eSortie = ChampCode(page.rSortie, O.LARGEUR - 10 + O.DROITE - XChamp(O), true)
            page.eSortie:SetPoint("LEFT", page.rSortie, "LEFT", XChamp(O), 0)
            table.insert(page.focus, page.eSortie)
            page.aide = Explication(O)
        end,
        rendre = function(page)
            page.t1:SetText(T("Recevoir l'agenda", "Receive the schedule"))
            page.intro:SetText(T("Collez le code de l'app ou de la page web (il commence par SCAL1) : chaque champ est vérifié.",
                "Paste the code from the app or the web page (it starts with SCAL1) : every field is checked."))
            page.rCode.nom:SetText("")
            page.bImporter:SetText(T("Importer", "Import"))
            -- Apres un import : son resultat, a sa couleur. Avant : la note
            -- sur l'app Mac, en explication.
            page.dResultat:SetShown(page.resultat ~= nil)
            page.dSansApp:SetShown(page.resultat == nil)
            if page.resultat then
                page.dResultat:SetText(page.resultat)
                if page.resultatOk then page.dResultat:SetTextColor(VERT[1], VERT[2], VERT[3]) else page.dResultat:SetTextColor(1, 0.4, 0.3) end
            else
                page.dSansApp:SetText(T("Avec l'app Mac, l'agenda arrive tout seul à la connexion : ce code ne sert que sans elle.",
                    "With the Mac app, the schedule arrives by itself at login : this code is only needed without it."))
            end
            page.t2:SetText(T("Renvoyer ce qui est fait", "Send back what is done"))
            page.intro2:SetText(T("Tout l'agenda avec vos « Fait », pour l'app ou la page web si elles ne lisent pas vos sauvegardes.",
                "The whole schedule with your « Done », for the app or the web page if they don't read your saved variables."))
            local code = A.Code()
            page.eSortie.texte = code
            page.eSortie:SetText(code)
            page.eSortie:SetCursorPosition(0)
            page.rSortie.nom:SetText("")
            page.aide:SetText(T("Cliquez dans le code, puis Ctrl+C (Cmd+C sur Mac) pour le copier.", "Click the code, then Ctrl+C (Cmd+C on Mac) to copy it."))
        end }
end

-- ---------------------------------------------------------------------------
-- Parametres
-- ---------------------------------------------------------------------------
local function PageReglages()
    local function R() return A.Reglages() end
    return { cle = "reglages", icone = "Interface\\Icons\\INV_Misc_Gear_01",
        libelle = function() return T("Paramètres", "Settings") end,
        construire = function(page, O)
            page.t1 = O.Section()
            page.intro = Explication(O)
            page.sRappel = O.Section()
            page.rRappel = O.Rangee()
            page.cRappel = O.Case(page.rRappel, function(oui) R().rappel = oui and true or false end)
            page.cRappel:SetPoint("RIGHT", page.rRappel, "RIGHT", O.DROITE, 0)
            page.dRappel = Explication(O)
            page.sExport = O.Section()
            page.rExport = O.Rangee()
            page.cExport = O.Case(page.rExport, function(oui) R().export = oui and true or false end)
            page.cExport:SetPoint("RIGHT", page.rExport, "RIGHT", O.DROITE, 0)
            page.dExport = Explication(O)
        end,
        rendre = function(page)
            page.t1:SetText(T("Paramètres de l'agenda", "Schedule settings"))
            page.intro:SetText(T("Rien ne part sur Internet : l'app Mac ou la page web lisent ses sauvegardes sur votre ordinateur.",
                "Nothing goes over the Internet : the Mac app or the web page read its saved variables on your computer."))
            page.sRappel:SetText(T("Rappel", "Reminder"))
            page.rRappel.nom:SetText(T("Rappeler le programme du jour à la connexion", "Remind today's plan at login"))
            page.cRappel:SetChecked(R().rappel ~= false)
            page.dRappel:SetText(T("Une ligne dans votre discussion (vous seul), s'il reste quelque chose à faire aujourd'hui.",
                "One line in your chat (only you), only if something is left to do today."))
            page.sExport:SetText(T("Données pour le téléphone", "Data for the phone"))
            page.rExport.nom:SetText(T("Préparer vos données pour l'app et la page web", "Prepare your data for the app and the web page"))
            page.cExport:SetChecked(R().export ~= false)
            page.dExport:SetText(T("À la déconnexion : personnages, quêtes, métiers, réputations, hauts faits. Jamais un autre joueur ni votre compte.",
                "At logout : characters, quests, professions, reputations, achievements. Never another player nor your account."))
        end }
end

-- La page de la suite complete (CalendarCore installe seul).
local ADRESSE_SUITE = "https://www.curseforge.com/projects/1817365"
local function PageSuite()
    return { cle = "suite", icone = "Interface\\Icons\\INV_Misc_Book_11",
        libelle = function() return T("La suite", "The suite") end,
        construire = function(page, O)
            page.t1 = O.Section()
            page.intro = Explication(O)
            page.rLien = O.Rangee(28)
            local e = ChampCode(page.rLien, 420, true)
            e:SetPoint("LEFT", page.rLien, "LEFT", XChamp(O), 0)
            e.texte = ADRESSE_SUITE
            e:SetText(ADRESSE_SUITE)
            e:SetCursorPosition(0)
            table.insert(page.focus, e)
        end,
        rendre = function(page)
            page.t1:SetText("Forever SagaCore")
            page.intro:SetText(T("Avec QuestCore, CraftCore et GloryCore, l'app et la page web montrent aussi vos quêtes, métiers et hauts faits.",
                "With QuestCore, CraftCore and GloryCore, the app and the web page also show your quests, professions and achievements."))
            page.rLien.nom:SetText("")
        end }
end

function F.Construire()
    local S = _G.CoreSuite
    if F.w or not (S and S.FenetreAPages) then return F.w end
    local pages = { PageAujourdhui(), PageImporter(), PageReglages() }
    if S.Seul and S.Seul() then table.insert(pages, PageSuite()) end
    F.w = S.FenetreAPages({
        nom = "CalendarCoreFenetre", cle = "CalendarCore", icone = "Interface\\Icons\\Spell_Holy_BorrowedTime",
        titre = function() return "CalendarCore" end,
        pages = pages,
        persoChoisi = function() return F.persoChoisi end,
        choisirPerso = function(cle) F.persoChoisi = cle end,
    })
    return F.w
end

function F.Ouvrir()
    local S = _G.CoreSuite
    if F.Construire() and S and S.Ouvrir then S.Ouvrir("CalendarCore") return true end
    return false
end
