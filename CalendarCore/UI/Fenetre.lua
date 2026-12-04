local _, NS = ...

-- La fenetre de CalendarCore, comme celles de la suite (menu a gauche) :
-- Aujourd'hui (la semaine du personnage choisi dans la bande du haut),
-- Importer (le code de l'app ou de la page web, et celui a reprendre de
-- l'autre cote), Parametres.

NS.fenetre = {}
local F = NS.fenetre
local T = NS.T
local A = NS.agenda

local VERT = { 0.35, 0.85, 0.35 }
local JOURS = 8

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
local function CouleurClasse(cle)
    local p = type(QuestCoreDB) == "table" and type(QuestCoreDB.persos) == "table" and QuestCoreDB.persos[cle]
    local classe = type(p) == "table" and p.classe
    local c = classe and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classe]
    if c then return c.r, c.g, c.b end
    return 1, 0.82, 0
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
-- Aujourd'hui
-- ---------------------------------------------------------------------------
local function PageAujourdhui()
    return { cle = "aujourdhui", icone = "Interface\\Icons\\Spell_Holy_BorrowedTime",
        libelle = function() return T("Aujourd'hui", "Today") end,
        construire = function(page, O)
            page.t1 = O.Section()
            page.intro = O.Detail(40)
            page.zone = O.Rangee(20)
            page.yZone = page.y - 20
            page.titres, page.lignes = {}, {}
        end,
        rendre = function(page)
            local cle = PersoMontre()
            local nom = cle and string.match(cle, "^(.-) %- ") or cle or ""
            page.t1:SetText(T("La semaine de ", "The week of ") .. nom)
            local zone = page.zone
            local largeur = zone:GetWidth() or 500
            for _, t in ipairs(page.titres) do t.fs:Hide() t.filet:Hide() end
            for _, l in ipairs(page.lignes) do l:Hide() end
            local aujourdhui = A.DebutDuJour(NS.Appeler(time) or 0)
            local y, nT, nL, total, autres = 0, 0, 0, 0, 0
            local debut = aujourdhui
            for _ = 1, JOURS do
                local fin = A.DebutDuJour(debut + 36 * 3600)
                local liste = {}
                for _, a in ipairs(A.Entre(debut, fin)) do
                    if a.perso == cle then table.insert(liste, a) else autres = autres + 1 end
                end
                if #liste > 0 then
                    if nT > 0 then y = y + 8 end
                    nT = nT + 1
                    local t = page.titres[nT]
                    if not t then
                        t = { fs = zone:CreateFontString(nil, "OVERLAY", "GameFontNormal"), filet = zone:CreateTexture(nil, "ARTWORK") }
                        t.fs:SetJustifyH("LEFT")
                        page.titres[nT] = t
                    end
                    t.fs:ClearAllPoints()
                    t.fs:SetPoint("TOPLEFT", zone, "TOPLEFT", 0, -y)
                    t.fs:SetText(LibelleJour(debut, aujourdhui))
                    t.filet:ClearAllPoints()
                    t.filet:SetPoint("TOPLEFT", t.fs, "TOPLEFT", 0, -22)
                    t.filet:SetSize(largeur, 1)
                    if NS.charte and NS.charte.TitreDeSection then pcall(NS.charte.TitreDeSection, t.fs, t.filet)
                    else t.filet:SetColorTexture(0.8, 0.65, 0.35, 0.35) end
                    t.fs:Show() t.filet:Show()
                    y = y + 34
                    for _, a in ipairs(liste) do
                        nL = nL + 1
                        total = total + 1
                        local l = page.lignes[nL]
                        if not l then
                            l = CreateFrame("Frame", nil, zone)
                            l:SetHeight(24)
                            l.icone = l:CreateTexture(nil, "ARTWORK")
                            l.icone:SetSize(20, 20)
                            l.icone:SetPoint("LEFT", l, "LEFT", 16, 0)
                            l.icone:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                            l.heure = l:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                            l.heure:SetPoint("LEFT", l.icone, "RIGHT", 8, 0)
                            l.heure:SetWidth(46)
                            l.heure:SetJustifyH("LEFT")
                            l.titre = l:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                            l.titre:SetPoint("LEFT", l.heure, "RIGHT", 6, 0)
                            l.titre:SetJustifyH("LEFT")
                            l.titre:SetWordWrap(false)
                            l.case = CreateFrame("CheckButton", nil, l, "UICheckButtonTemplate")
                            l.case:SetSize(22, 22)
                            l.case:SetPoint("RIGHT", l, "RIGHT", -8, 0)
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
                            page.lignes[nL] = l
                        end
                        l:ClearAllPoints()
                        l:SetPoint("TOPLEFT", zone, "TOPLEFT", 0, -y)
                        l:SetPoint("RIGHT", zone, "RIGHT", 0, 0)
                        l.icone:SetTexture(ICONES[a.type] or ICONES.quetes)
                        l.heure:SetText(date("%H:%M", a.date or 0))
                        local titre = (a.detail and a.detail ~= "") and a.detail or NomDuType(a.type)
                        l.titre:SetText(titre)
                        l.duree:SetText(Duree(a.duree))
                        l.fait:SetText(T("Fait", "Done"))
                        l.case.id = a.id
                        l.case:SetChecked(a.faite and true or false)
                        if a.faite then l.titre:SetTextColor(VERT[1], VERT[2], VERT[3])
                        else l.titre:SetTextColor(1, 1, 1) end
                        l:Show()
                        y = y + 26
                    end
                end
                debut = fin
            end
            if total == 0 then
                page.intro:SetText(T("Rien de prévu pour ce personnage cette semaine. Préparez votre journée dans l'app iPhone ou la page web, puis importez le code (page Importer).",
                    "Nothing planned for this character this week. Plan your day in the iPhone app or the web page, then import the code (Import page)."))
            elseif autres > 0 then
                page.intro:SetText(string.format(T("Cochez « Fait » quand c'est fait : l'app le saura. Vos autres personnages ont %d activité(s) cette semaine (bande du haut).",
                    "Tick « Done » when it is done : the app will know. Your other characters have %d activity(ies) this week (top band)."), autres))
            else
                page.intro:SetText(T("Cochez « Fait » quand c'est fait : l'app le saura.", "Tick « Done » when it is done : the app will know."))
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

local function PageImporter()
    return { cle = "importer", icone = "Interface\\Icons\\INV_Misc_Note_01",
        libelle = function() return T("Importer", "Import") end,
        construire = function(page, O)
            page.t1 = O.Section()
            page.intro = O.Detail(40)
            page.rCode = O.Rangee(28)
            page.eCode = ChampCode(page.rCode, O.LARGEUR - 160)
            page.eCode:SetPoint("LEFT", page.rCode, "LEFT", 22, 0)
            table.insert(page.focus, page.eCode)
            page.bImporter = O.Bouton(page.rCode, 100, function()
                local ok, message = A.Importer(page.eCode:GetText())
                page.resultat = message
                page.resultatOk = ok
                if ok then page.eCode:SetText("") end
                page.eCode:ClearFocus()
            end)
            page.bImporter:SetPoint("RIGHT", page.rCode, "RIGHT", -10, 0)
            page.eCode:SetScript("OnEnterPressed", function() page.bImporter:Click() end)
            page.dResultat = O.Detail(28)
            page.t2 = O.Section()
            page.intro2 = O.Detail(40)
            page.rSortie = O.Rangee(28)
            page.eSortie = ChampCode(page.rSortie, O.LARGEUR - 50, true)
            page.eSortie:SetPoint("LEFT", page.rSortie, "LEFT", 22, 0)
            table.insert(page.focus, page.eSortie)
            page.aide = O.Detail(28)
        end,
        rendre = function(page)
            page.t1:SetText(T("Recevoir l'agenda", "Receive the schedule"))
            page.intro:SetText(T("Collez le code copié dans l'app iPhone ou la page web (il commence par SCAL1), puis Importer. Rien n'est exécuté : chaque champ est vérifié.",
                "Paste the code copied in the iPhone app or the web page (it starts with SCAL1), then Import. Nothing is run : every field is checked."))
            page.rCode.nom:SetText("")
            page.bImporter:SetText(T("Importer", "Import"))
            if page.resultat then
                page.dResultat:SetText(page.resultat)
                if page.resultatOk then page.dResultat:SetTextColor(VERT[1], VERT[2], VERT[3]) else page.dResultat:SetTextColor(1, 0.4, 0.3) end
            else
                page.dResultat:SetText(T("Avec l'app Mac, l'agenda arrive tout seul à la connexion : ce code ne sert que sans elle.",
                    "With the Mac app, the schedule arrives by itself at login : this code is only needed without it."))
                page.dResultat:SetTextColor(0.6, 0.6, 0.6)
            end
            page.t2:SetText(T("Renvoyer ce qui est fait", "Send back what is done"))
            page.intro2:SetText(T("Le code de tout l'agenda, avec vos « Fait » : à coller dans l'app ou la page web si elles ne lisent pas vos sauvegardes.",
                "The code of the whole schedule, with your « Done » : paste it in the app or the web page if they don't read your saved variables."))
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
            page.intro = O.Detail(40)
            page.sRappel = O.Section()
            page.rRappel = O.Rangee()
            page.cRappel = O.Case(page.rRappel, function(oui) R().rappel = oui and true or false end)
            page.cRappel:SetPoint("RIGHT", page.rRappel, "RIGHT", -8, 0)
            page.dRappel = O.Detail(28)
            page.sExport = O.Section()
            page.rExport = O.Rangee()
            page.cExport = O.Case(page.rExport, function(oui) R().export = oui and true or false end)
            page.cExport:SetPoint("RIGHT", page.rExport, "RIGHT", -8, 0)
            page.dExport = O.Detail(44)
        end,
        rendre = function(page)
            page.t1:SetText(T("Paramètres de l'agenda", "Schedule settings"))
            page.intro:SetText(T("CalendarCore n'envoie rien sur Internet : il écrit seulement dans ses sauvegardes, que l'app Mac ou la page web lisent sur votre ordinateur.",
                "CalendarCore sends nothing over the Internet : it only writes to its saved variables, which the Mac app or the web page read on your computer."))
            page.sRappel:SetText(T("Rappel", "Reminder"))
            page.rRappel.nom:SetText(T("Rappeler le programme du jour à la connexion", "Remind today's plan at login"))
            page.cRappel:SetChecked(R().rappel ~= false)
            page.dRappel:SetText(T("Une ligne dans votre discussion (vous seul), seulement s'il reste quelque chose à faire aujourd'hui.",
                "One line in your chat (only you), only if something is left to do today."))
            page.sExport:SetText(T("Données pour le téléphone", "Data for the phone"))
            page.rExport.nom:SetText(T("Préparer vos données pour l'app et la page web", "Prepare your data for the app and the web page"))
            page.cExport:SetChecked(R().export ~= false)
            page.dExport:SetText(T("À la déconnexion : personnages, lieu, quêtes en cours, itinéraires, métiers, récoltes, réputations, hauts faits. Jamais le nom d'un autre joueur ni celui de votre compte.",
                "At logout : characters, location, current quests, routes, professions, gathering, reputations, achievements. Never another player's name nor your account's."))
        end }
end

-- La page de la suite complete (CalendarCore installe seul).
local ADRESSE_SUITE = "https://www.curseforge.com/projects/1817365"
local function PageSuite()
    return { cle = "suite", icone = "Interface\\Icons\\INV_Misc_Book_11",
        libelle = function() return T("La suite", "The suite") end,
        construire = function(page, O)
            page.t1 = O.Section()
            page.intro = O.Detail(70)
            page.rLien = O.Rangee(28)
            local e = ChampCode(page.rLien, 420, true)
            e:SetPoint("LEFT", page.rLien, "LEFT", 6, 0)
            e.texte = ADRESSE_SUITE
            e:SetText(ADRESSE_SUITE)
            e:SetCursorPosition(0)
            table.insert(page.focus, e)
        end,
        rendre = function(page)
            page.t1:SetText("Forever SagaCore")
            page.intro:SetText(T("CalendarCore fait partie de Forever SagaCore. Avec QuestCore, CraftCore et GloryCore, l'app et la page web montrent vos quêtes, vos métiers et vos hauts faits.",
                "CalendarCore is part of Forever SagaCore. With QuestCore, CraftCore and GloryCore, the app and the web page show your quests, professions and achievements."))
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
