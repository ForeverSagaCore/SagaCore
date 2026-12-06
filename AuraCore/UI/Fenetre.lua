local _, NS = ...

-- La fenetre d'AuraCore, comme celles de la suite (menu a gauche,
-- parchemin). AuraCore embarque le socle de la suite : seul, il a la meme
-- fenetre, avec son seul onglet.

NS.fenetre = {}
local F = NS.fenetre

local T = NS.T
local function R() return NS.anneau.Reglages() end
local function Redessiner() pcall(NS.anneau.Dessiner) end
-- La fenetre se redessine (enregistrement d'un cycle en cours).
function F.Redessiner() if F.w and F.w.Rendre then pcall(F.w.Rendre) end end

-- Petite illustration des deux dispositions, avec le depart et le sens
-- choisis : cinq icones numerotees, dans l'ordre ou elles apparaissent.
-- Hauteur d'un panneau : titre, schema, une ligne de texte, bouton.
local HAUTEUR_SCHEMA = 204
local function Schema(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(588, HAUTEUR_SCHEMA)
    f.cas, f.boutons = {}, {}
    for i, cle in ipairs({ "equilibre", "suite", "reserve" }) do
        -- Un petit panneau encadre par cas : celui en place est lumineux,
        -- bordure doree ; les autres sont grises.
        local okB, c = pcall(CreateFrame, "Frame", nil, f, "BackdropTemplate")
        if not okB or not c then c = CreateFrame("Frame", nil, f) end
        c:SetSize(186, HAUTEUR_SCHEMA)
        c:SetPoint("TOPLEFT", (i - 1) * 201, 0)
        if c.SetBackdrop then
            c:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
                tile = true, tileSize = 16, edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
        end
        c.cle = cle
        c.titre = c:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        c.titre:SetPoint("TOP", 0, -12)
        c.centre = CreateFrame("Frame", nil, c)
        c.centre:SetSize(1, 1)
        c.centre:SetPoint("TOP", 0, -84)
        c.perso = c:CreateTexture(nil, "ARTWORK")
        c.perso:SetSize(14, 14)
        c.perso:SetPoint("CENTER", c.centre)
        c.perso:SetTexture("Interface\\Masks\\CircleMaskScalable")
        c.points = {}
        for n = 1, 5 do
            local p = CreateFrame("Frame", nil, c)
            p:SetSize(16, 16)
            p.rond = p:CreateTexture(nil, "ARTWORK")
            p.rond:SetAllPoints()
            p.rond:SetTexture("Interface\\Masks\\CircleMaskScalable")
            p.chiffre = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            p.chiffre:SetPoint("CENTER", 0, 0)
            c.points[n] = p
        end
        c.texte = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        c.texte:SetPoint("TOP", 0, -142)
        -- Une seule ligne, jamais deux : le texte est court.
        c.texte:SetWidth(170)
        c.texte:SetJustifyH("CENTER")
        c.texte:SetWordWrap(false)
        c.bouton = CreateFrame("Button", nil, c, "UIPanelButtonTemplate")
        c.bouton:SetSize(120, 22)
        c.bouton:SetPoint("BOTTOM", 0, 12)
        c.bouton:SetScript("OnClick", function() R().disposition = cle Redessiner() f.Rendre() end)
        f.boutons[i] = c.bouton
        f.cas[i] = c
    end
    local TITRES = {
        equilibre = function() return T("Équilibrée", "Balanced") end,
        suite = function() return T("À la suite", "In a row") end,
        reserve = function() return T("Places réservées", "Reserved places") end,
    }
    local TEXTES = {
        equilibre = function() return T("Réparties sur l'arc libre", "Spread over the free arc") end,
        suite = function() return T("Collées, depuis le départ", "Side by side from the start") end,
        reserve = function() return T("Chacune garde sa place", "Each keeps its own place") end,
    }
    function f.Rendre()
        local r = R()
        local depart = ({ haut = 90, droite = 0, bas = 270, gauche = 180 })[r.depart] or 90
        local signe = (r.sens == "antihoraire") and 1 or -1
        for _, c in ipairs(f.cas) do
            local choisi = r.disposition == c.cle
            c.titre:SetText(TITRES[c.cle]())
            c.texte:SetText(TEXTES[c.cle]())
            if c.SetBackdrop then
                c:SetBackdropColor(0.04, 0.04, 0.05, 0.92)
                if choisi then c:SetBackdropBorderColor(1, 0.82, 0, 1) else c:SetBackdropBorderColor(0.4, 0.4, 0.4, 1) end
            end
            -- Lumineux pour celui en place ; gris pour les autres.
            if choisi then c.titre:SetTextColor(1, 0.82, 0) c.texte:SetTextColor(1, 1, 1)
            else c.titre:SetTextColor(0.75, 0.75, 0.75) c.texte:SetTextColor(0.7, 0.7, 0.7) end
            c.perso:SetVertexColor(0.6, 0.6, 0.6, choisi and 0.9 or 0.4)
            local pas = (c.cle == "equilibre") and 72 or 34
            for n, p in ipairs(c.points) do
                local a = math.rad(depart + signe * (n - 1) * pas)
                p:ClearAllPoints()
                p:SetPoint("CENTER", c.centre, "CENTER", math.cos(a) * 42, math.sin(a) * 42)
                local manque = c.cle == "reserve" and n == 2
                if not choisi then
                    p.rond:SetVertexColor(0.4, 0.4, 0.4, manque and 0.4 or 0.8)
                elseif manque then
                    p.rond:SetVertexColor(0.45, 0.45, 0.45, 0.6)
                else
                    p.rond:SetVertexColor(0.85, 0.7, 0.35, 1)
                end
                if c.cle == "reserve" and n <= 3 then p.chiffre:SetText("")
                else p.chiffre:SetText(c.cle == "reserve" and (n - 3) or n) end
                p.chiffre:SetTextColor(choisi and 1 or 0.6, choisi and 1 or 0.6, choisi and 1 or 0.6)
            end
            c.bouton:SetText(choisi and T("Activée", "Active") or T("Activer", "Activate"))
            c.bouton:SetEnabled(not choisi)
        end
    end
    return f
end
F.Schema = Schema

-- L'explication d'une page : une seule ligne (jamais deux), police
-- d'explication de la suite ; un texte trop long est coupe, jamais replie.
local function Explication(O)
    local t = O.Detail(18)
    t:SetWordWrap(false)
    return t
end
-- L'ecart entre deux controles voisins d'une meme rangee : le meme partout.
local ECART_CONTROLES = 6
-- Une case a cocher calee au bord droit de sa rangee, comme les listes et
-- les valeurs (O.DROITE).
local function Case(O, rangee, auClic)
    local c = O.Case(rangee, auClic)
    c:SetPoint("RIGHT", rangee, "RIGHT", O.DROITE, 0)
    return c
end

-- La page de la suite complete (AuraCore installe seul).
local ADRESSE_SUITE = "https://www.curseforge.com/projects/1817365"
function F.PageSuite()
    return { cle = "suite", icone = "Interface\\Icons\\INV_Misc_Book_11",
        -- Sa propre rubrique du menu (au nom de l'add-on), jamais rangee sous
        -- la derniere rubrique des pages d'AuraCore.
        section = "AuraCore",
        libelle = function() return T("La suite", "The suite") end,
        construire = function(page, O)
            page.t1 = O.Section()
            page.intro = Explication(O)
            page.t2 = O.Texte(20)
            page.rLien = O.Rangee(28)
            local e = CreateFrame("EditBox", nil, page.rLien, "InputBoxTemplate")
            e:SetSize(420, 24)
            e:SetPoint("LEFT", page.rLien, "LEFT", O.RETRAIT + 5, 0)
            e:SetAutoFocus(false)
            e:SetText(ADRESSE_SUITE)
            e:SetCursorPosition(0)
            -- L'adresse ne se modifie pas : un clic la selectionne pour la copier.
            e:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
            e:SetScript("OnTextChanged", function(self, parUtilisateur)
                if parUtilisateur then self:SetText(ADRESSE_SUITE) self:HighlightText() end
            end)
            e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
            page.lien = e
            table.insert(page.focus, e)
            page.aide = Explication(O)
        end,
        rendre = function(page)
            page.t1:SetText("Forever SagaCore")
            page.intro:SetText(T("AuraCore fait partie de Forever SagaCore : installés ensemble, les add-ons partagent une fenêtre.",
                "AuraCore is part of Forever SagaCore : installed together, the add-ons share one window."))
            page.t2:SetText(T("Retrouvez la suite complète sur CurseForge :", "Get the complete suite on CurseForge :"))
            page.rLien.nom:SetText("")
            page.aide:SetText(T("Cliquez sur l'adresse, puis Ctrl+C (Cmd+C sur Mac) pour la copier.", "Click the address, then Ctrl+C (Cmd+C on Mac) to copy it."))
        end }
end

function F.Construire()
    local S = _G.CoreSuite
    if F.w or not (S and S.FenetreAPages) then return F.w end
    local pages = {
            { cle = "anneau", icone = "Interface\\Icons\\Spell_Holy_AuraOfLight",
              section = function() return T("Les buffs", "Buffs") end,
              libelle = function() return T("L'anneau", "The ring") end,
              construire = function(page, O)
                  local function Pct(v) return string.format("%d %%", math.floor(v * 100 + 0.5)) end
                  page.t1 = O.Section()
                  page.intro = Explication(O)
                  page.sAffichage = O.Section()
                  page.rVoir = O.Rangee()
                  page.cVoir = Case(O, page.rVoir, function(oui) R().cache = (not oui) or nil Redessiner() end)
                  page.rTaille = O.Rangee()
                  O.Liste(page.rTaille, function() return { { 24, T("Petite", "Small") }, { 30, T("Moyenne", "Medium") }, { 38, T("Grande", "Large") } } end,
                      function() return R().taille end, function(v) R().taille = v Redessiner() end)
                  page.rHauteur = O.Rangee()
                  O.Curseur(page.rHauteur, -400, 400, 10, function() return R().hauteur end, function(v) R().hauteur = v Redessiner() end, nil, true, 50)
                  page.rRayon = O.Rangee()
                  O.Curseur(page.rRayon, 50, 300, 10, function() return R().rayon end, function(v) R().rayon = v Redessiner() end, nil, true, 50)
                  page.rOpacite = O.Rangee()
                  O.Curseur(page.rOpacite, 0.1, 1, 0.1, function() return R().opaciteAnneau end, function(v) R().opaciteAnneau = v Redessiner() end, Pct, true, 0.5)
                  page.sDuree = O.Section()
                  page.rDuree = O.Rangee()
                  O.Liste(page.rDuree, function() return { { "interieur", T("Dans l'icône", "Inside the icon") }, { "exterieur", T("À l'extérieur de l'icône", "Outside the icon") }, { "aucune", T("Non affichée", "Hidden") } } end,
                      function() return R().dureePlace end, function(v) R().dureePlace = v Redessiner() end)
                  page.rRemplir = O.Rangee()
                  O.Liste(page.rRemplir, function() return { { "degressif", T("Dégressif", "Decreasing") }, { "progressif", T("Progressif", "Increasing") } } end,
                      function() return R().remplissage end, function(v) R().remplissage = v Redessiner() end)
                  page.sAbsents = O.Section()
                  page.rAbsDedans = O.Rangee()
                  O.Curseur(page.rAbsDedans, 0.1, 1, 0.05, function() return R().absentInterieur end, function(v) R().absentInterieur = v Redessiner() end, Pct, true, 0.25)
                  page.rAbsLie = O.Rangee()
                  page.cAbsLie = Case(O, page.rAbsLie, function(oui) R().absentLie = oui and true or nil Redessiner() end)
                  page.rAbsCercle = O.Rangee()
                  O.Curseur(page.rAbsCercle, 0.1, 1, 0.05, function() return R().absentCercle end, function(v) R().absentCercle = v Redessiner() end, Pct, true, 0.25)
              end,
              rendre = function(page)
                  page.t1:SetText(T("L'anneau autour du personnage", "The ring around your character"))
                  page.intro:SetText(T("Seize places fixes autour du personnage : en couleur ce qui est actif, en gris ce qui manque.",
                      "Sixteen fixed places around your character : in colour what is active, in grey what is missing."))
                  page.sAffichage:SetText(T("Affichage", "Display"))
                  page.sDuree:SetText(T("Durée restante", "Time left"))
                  page.sAbsents:SetText(T("Icônes absentes", "Missing icons"))
                  page.rVoir.nom:SetText(T("Afficher l'anneau", "Show the ring"))
                  page.cVoir:SetChecked(not R().cache)
                  page.rTaille.nom:SetText(T("Taille des icônes", "Icon size"))
                  page.rHauteur.nom:SetText(T("Hauteur à l'écran", "Height on screen"))
                  page.rRayon.nom:SetText(T("Rayon minimum", "Minimum radius"))
                  page.rOpacite.nom:SetText(T("Opacité de l'anneau", "Ring opacity"))
                  page.rDuree.nom:SetText(T("Où l'afficher", "Where to show it"))
                  page.rRemplir.nom:SetText(T("Cercle de durée", "Duration circle"))
                  page.rAbsDedans.nom:SetText(T("Absents : opacité de l'intérieur", "Missing : inner opacity"))
                  page.rAbsLie.nom:SetText(T("Cercle lié à l'intérieur", "Ring linked to the inside"))
                  page.cAbsLie:SetChecked(R().absentLie == true)
                  page.rAbsCercle.nom:SetText(T("Absents : opacité du cercle", "Missing : ring opacity"))
              end },
            { cle = "disposition", icone = "Interface\\Icons\\INV_Misc_Spyglass_02",
              libelle = function() return T("Disposition", "Layout") end,
              construire = function(page, O)
                  page.t1 = O.Section()
                  page.intro = Explication(O)
                  page.rSchema = O.Rangee(HAUTEUR_SCHEMA + 12)
                  page.schema = Schema(page.rSchema)
                  -- Au retrait de la page, comme tout le reste du contenu.
                  page.schema:SetPoint("TOPLEFT", page.rSchema, "TOPLEFT", O.RETRAIT, 0)
                  table.insert(page.controles, page.schema)
                  for _, b in ipairs(page.schema.boutons) do table.insert(page.focus, b) end
                  page.rDepart = O.Rangee()
                  O.Liste(page.rDepart, function() return { { "haut", T("Haut", "Top") }, { "droite", T("Droite", "Right") },
                      { "bas", T("Bas", "Bottom") }, { "gauche", T("Gauche", "Left") } } end,
                      function() return R().depart end, function(v) R().depart = v Redessiner() end)
                  page.rSens = O.Rangee()
                  O.Liste(page.rSens, function() return { { "horaire", T("Horaire", "Clockwise") }, { "antihoraire", T("Antihoraire", "Counterclockwise") } } end,
                      function() return R().sens end, function(v) R().sens = v Redessiner() end)
              end,
              rendre = function(page)
                  page.t1:SetText(T("Disposition des icônes", "Icon layout"))
                  page.intro:SetText(T("La place des icônes hors des quarts réservés : vos propres effets et ce qui se déclenche.",
                      "Where icons go outside the reserved quarters : your own effects and what procs."))
                  page.schema.Rendre()
                  page.rDepart.nom:SetText(T("Point de départ", "Starting point"))
                  page.rSens.nom:SetText(T("Sens", "Direction"))
              end },
            { cle = "petits", icone = "Interface\\Icons\\Spell_Holy_WordFortitude",
              libelle = function() return T("Buffs suivis", "Tracked buffs") end,
              construire = function(page, O)
                  page.t1 = O.Section()
                  page.intro = Explication(O)
                  page.lignes, page.classes, page.filets = {}, {}, {}
                  local derniere
                  for _, e in ipairs(NS.donnees.SUIVIS) do
                      if e.classe ~= derniere then
                          -- Entre deux classes : un filet et un vrai espace ; le
                          -- nom de la classe tout pres de son premier sort.
                          if derniere then
                              -- Couleur du filet des rubriques (selon le fond), posee au rendu.
                              local filet = page.cadre:CreateTexture(nil, "ARTWORK")
                              filet:SetSize(O.LARGEUR - 10, 1)
                              O.Placer(filet, 1, 10)
                              table.insert(page.filets, filet)
                          end
                          derniere = e.classe
                          local t = O.SousTitre(14)
                          t.classe = e.classe
                          -- La couleur de la classe telle que le jeu la definit.
                          t.couleurPropre = true
                          table.insert(page.classes, t)
                      end
                      local entree = e
                      local l = O.Rangee()
                      -- Icone carree dans le cadre des icones du jeu (comme ClassCore).
                      l.bord = CreateFrame("Frame", nil, l)
                      l.bord:SetSize(18, 18)
                      l.bord:SetPoint("LEFT", l, "LEFT", O.RETRAIT, 0)
                      l.icone = l.bord:CreateTexture(nil, "ARTWORK")
                      l.icone:SetPoint("TOPLEFT", l.bord, "TOPLEFT", 1, -1)
                      l.icone:SetPoint("BOTTOMRIGHT", l.bord, "BOTTOMRIGHT", -1, 1)
                      l.icone:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                      do local S = _G.CoreSuite if S and S.HabillerIcone then pcall(S.HabillerIcone, l.bord, l.icone) end end
                      l.nom:ClearAllPoints()
                      l.nom:SetPoint("LEFT", l.bord, "RIGHT", 8, 0)
                      l.case = Case(O, l, function(oui)
                          local r = R()
                          r.suivis = type(r.suivis) == "table" and r.suivis or {}
                          r.suivis[entree.cle] = oui and true or false
                          if NS.anneau.OublierEcartes then NS.anneau.OublierEcartes() end
                          Redessiner()
                      end)
                      l.e = e
                      table.insert(page.lignes, l)
                  end
              end,
              rendre = function(page)
                  page.t1:SetText(T("Les buffs que vous suivez", "The buffs you track"))
                  page.intro:SetText(T("Cochez ce que vous voulez voir ; les vrais buffs (cochés au départ) vont dans le quart du groupe.",
                      "Tick what you want to see ; real buffs (ticked by default) go in the group quarter."))
                  local parchemin = NS.charte and NS.charte.Fond and NS.charte.Fond() == "parchemin"
                  for _, filet in ipairs(page.filets) do
                      if parchemin then filet:SetColorTexture(0.14, 0.08, 0.03, 0.45) else filet:SetColorTexture(1, 0.82, 0, 0.25) end
                  end
                  local noms = _G.LOCALIZED_CLASS_NAMES_MALE or {}
                  local couleurs = _G.RAID_CLASS_COLORS or {}
                  for _, t in ipairs(page.classes) do
                      t:SetText(noms[t.classe] or t.classe)
                      local c = couleurs[t.classe]
                      if c then t:SetTextColor(c.r, c.g, c.b, 1) end
                  end
                  for _, l in ipairs(page.lignes) do
                      l.icone:SetTexture(NS.donnees.Icone(l.e.ids[1]))
                      local nom = NS.donnees.Nom(l.e.ids[1]) or "?"
                      if l.e.cle == "benediction" then nom = T("Bénédictions", "Blessings")
                      elseif l.e.cle == "auras" then nom = T("Auras de paladin", "Paladin auras")
                      elseif l.e.cle == "resistances" then nom = T("Totems de résistance", "Resistance totems") end
                      l.nom:SetText(nom)
                      l.case:SetChecked(NS.donnees.Choisi(l.e))
                  end
              end },
            { cle = "groupe", icone = "Interface\\Icons\\Spell_Holy_PrayerOfFortitude",
              libelle = function() return T("Buffs du groupe", "Group buffs") end,
              construire = function(page, O)
                  page.t1 = O.Section()
                  page.intro = Explication(O)
                  page.rGroupe = O.Rangee()
                  page.cGroupe = Case(O, page.rGroupe, function(oui) R().groupeVisibles = oui and true or false Redessiner() end)
                  page.rGroupePlace = O.Rangee()
                  O.Liste(page.rGroupePlace, function() return { { "haut", T("Quart du haut", "Top quarter") }, { "droite", T("Quart droit", "Right quarter") },
                      { "bas", T("Quart du bas", "Bottom quarter") }, { "gauche", T("Quart gauche", "Left quarter") } } end,
                      function() return R().groupePlace end, function(v) R().groupePlace = v Redessiner() end)
                  page.sDemande = O.Section()
                  page.rDemande = O.Rangee()
                  page.bDemande = O.Bouton(page.rDemande, 100, function() NS.demande.Envoyer() end)
                  page.bDemande:SetPoint("RIGHT", page.rDemande, "RIGHT", O.DROITE, 0)
                  page.apercu = O.Detail(44)
                  page.rBouton = O.Rangee()
                  page.cBouton = Case(O, page.rBouton, function(oui) R().boutonBuffsCache = (not oui) or nil pcall(NS.demande.MettreAJour) end)
                  page.bReplacer = O.Bouton(page.rBouton, 90, function() NS.demande.ReplacerBouton() end)
                  page.bReplacer:SetPoint("RIGHT", page.cBouton, "LEFT", -ECART_CONTROLES, 0)
              end,
              rendre = function(page)
                  page.t1:SetText(T("Les buffs que le groupe peut vous donner", "Buffs your group can give you"))
                  page.intro:SetText(T("Dans un quart de l'anneau : grisés s'ils manquent, en couleur s'ils sont actifs.",
                      "In a quarter of the ring : grey when missing, in colour when active."))
                  page.rGroupe.nom:SetText(T("Les afficher", "Show them"))
                  page.cGroupe:SetChecked(R().groupeVisibles ~= false)
                  page.rGroupePlace.nom:SetText(T("Leur quart de l'anneau", "Their quarter of the ring"))
                  page.sDemande:SetText(T("Demander les buffs", "Ask for buffs"))
                  page.rDemande.nom:SetText(T("Demander au groupe les buffs manquants", "Ask the group for missing buffs"))
                  page.bDemande:SetText(T("Demander", "Ask"))
                  page.apercu:SetText(NS.demande.Apercu())
                  page.rBouton.nom:SetText(T("Bouton au-dessus du portrait", "Button above the portrait"))
                  page.cBouton:SetChecked(not R().boutonBuffsCache)
                  page.bReplacer:SetText(T("Replacer", "Reset"))
              end },
            { cle = "nuisibles", icone = "Interface\\Icons\\Spell_Shadow_CurseOfTounges",
              section = function() return T("Les nuisibles", "Debuffs") end,
              libelle = function() return T("Nuisibles", "Debuffs") end,
              construire = function(page, O)
                  page.t1 = O.Section()
                  page.intro = Explication(O)
                  page.sCercle = O.Section()
                  page.rAPart = O.Rangee()
                  page.cAPart = Case(O, page.rAPart, function(oui) R().nuisiblesAPart = oui and true or false Redessiner() end)
                  page.rPlace = O.Rangee()
                  O.Liste(page.rPlace, function() return { { "dedans", T("À l'intérieur de l'anneau", "Inside the ring") }, { "dehors", T("À l'extérieur de l'anneau", "Outside the ring") } } end,
                      function() return R().nuisiblesPlace end, function(v) R().nuisiblesPlace = v Redessiner() end)
                  page.rTaille = O.Rangee()
                  O.Liste(page.rTaille, function() return { { "petite", T("Plus petites", "Smaller") }, { "meme", T("Comme l'anneau", "Same as the ring") }, { "grande", T("Plus grandes", "Larger") } } end,
                      function() return R().nuisiblesTaille end, function(v) R().nuisiblesTaille = v Redessiner() end)
                  page.sOrdre = O.Section()
                  page.rDepart = O.Rangee()
                  O.Liste(page.rDepart, function() return { { "haut", T("Haut", "Top") }, { "hautdroite", T("En haut à droite", "Top right") },
                      { "droite", T("Droite", "Right") }, { "basdroite", T("En bas à droite", "Bottom right") }, { "bas", T("Bas", "Bottom") },
                      { "basgauche", T("En bas à gauche", "Bottom left") }, { "gauche", T("Gauche", "Left") }, { "hautgauche", T("En haut à gauche", "Top left") } } end,
                      function() return R().nuisiblesDepart end, function(v) R().nuisiblesDepart = v Redessiner() end)
                  page.rSens = O.Rangee()
                  O.Liste(page.rSens, function() return { { "horaire", T("Horaire", "Clockwise") }, { "antihoraire", T("Antihoraire", "Counterclockwise") } } end,
                      function() return R().nuisiblesSens end, function(v) R().nuisiblesSens = v Redessiner() end)
                  page.sDureeN = O.Section()
                  page.rDuree = O.Rangee()
                  O.Liste(page.rDuree, function() return { { "interieur", T("Dans l'icône", "Inside the icon") }, { "exterieur", T("À l'extérieur de l'icône", "Outside the icon") }, { "aucune", T("Non affichée", "Hidden") } } end,
                      function() return R().nuisiblesDuree end, function(v) R().nuisiblesDuree = v Redessiner() end)
              end,
              rendre = function(page)
                  page.t1:SetText(T("Les effets nuisibles", "Debuffs"))
                  page.intro:SetText(T("Sur leur propre cercle, sans toucher l'anneau : le premier arrivé prend la place 1.",
                      "On their own circle, never touching the ring : the first one takes place 1."))
                  page.sCercle:SetText(T("Le cercle", "The circle"))
                  page.sOrdre:SetText(T("Ordre d'arrivée", "Arrival order"))
                  page.sDureeN:SetText(T("Durée restante", "Time left"))
                  page.rAPart.nom:SetText(T("Cercle à part", "Separate circle"))
                  page.cAPart:SetChecked(R().nuisiblesAPart ~= false)
                  page.rPlace.nom:SetText(T("Position", "Position"))
                  page.rTaille.nom:SetText(T("Taille des icônes", "Icon size"))
                  page.rDepart.nom:SetText(T("Point de départ", "Starting point"))
                  page.rSens.nom:SetText(T("Sens", "Direction"))
                  page.rDuree.nom:SetText(T("Où l'afficher", "Where to show it"))
              end },
            { cle = "conso", icone = "Interface\\Icons\\INV_Potion_54",
              section = function() return T("Les consommables", "Consumables") end,
              libelle = function() return T("Nourriture et potions", "Food and potions") end,
              construire = function(page, O)
                  page.t1 = O.Section()
                  page.intro = Explication(O)
                  page.rConso = O.Rangee()
                  page.cConso = Case(O, page.rConso, function(oui) R().consoVisibles = oui and true or false Redessiner() end)
                  page.rOu = O.Rangee()
                  O.Liste(page.rOu, function() return { { "portrait", T("Autour du portrait", "Around the portrait") }, { "anneau", T("Dans un quart de l'anneau", "In a quarter of the ring") } } end,
                      function() return R().consoPortrait == false and "anneau" or "portrait" end,
                      function(v) R().consoPortrait = (v == "portrait") Redessiner() end)
                  page.rTaille = O.Rangee()
                  O.Liste(page.rTaille, function() return { { 22, T("Petite", "Small") }, { 26, T("Moyenne", "Medium") }, { 32, T("Grande", "Large") } } end,
                      function() return R().consoTaille or 26 end, function(v) R().consoTaille = v Redessiner() end)
                  page.rQuart = O.Rangee()
                  page.lQuart = O.Liste(page.rQuart, function() return { { "haut", T("Quart du haut", "Top quarter") }, { "droite", T("Quart droit", "Right quarter") },
                      { "bas", T("Quart du bas", "Bottom quarter") }, { "gauche", T("Quart gauche", "Left quarter") } } end,
                      function() return R().consoPlace end, function(v) R().consoPlace = v Redessiner() end)
              end,
              rendre = function(page)
                  page.t1:SetText(T("Nourriture, flacon, élixir, potions", "Food, flask, elixir, potions"))
                  page.intro:SetText(T("Pris : anneau doré. Dans vos sacs : anneau gris. Aucun : gris. Le chiffre : combien il en reste.",
                      "Taken : golden ring. In your bags : grey ring. None : grey. The number : how many are left."))
                  page.rConso.nom:SetText(T("Les afficher", "Show them"))
                  page.cConso:SetChecked(R().consoVisibles ~= false)
                  page.rOu.nom:SetText(T("Où les placer", "Where to place them"))
                  page.rTaille.nom:SetText(T("Taille autour du portrait", "Size around the portrait"))
                  page.rQuart.nom:SetText(T("Quart de l'anneau (si dans l'anneau)", "Ring quarter (if in the ring)"))
                  -- Le quart n'a d'effet que dans l'anneau : grise autour du portrait.
                  local S = _G.CoreSuite
                  if S and S.ActiverListe then pcall(S.ActiverListe, page.lQuart, R().consoPortrait == false) end
              end },
            { cle = "cible", icone = "Interface\\Icons\\Ability_DualWield",
              section = function() return T("Le combat", "Combat") end,
              libelle = function() return T("Seul contre la cible", "Alone against the target") end,
              construire = function(page, O)
                  local function C() return NS.combat.Reglages() end
                  local function Maj() pcall(NS.combat.Relire) pcall(NS.combat.MettreAJourPastille) pcall(NS.combat.Dessiner) end
                  page.t1 = O.Section()
                  page.intro = Explication(O)
                  page.rPastille = O.Rangee()
                  page.cPastille = Case(O, page.rPastille, function(oui) C().pastille = oui and true or false Maj() end)
              end,
              rendre = function(page)
                  page.t1:SetText(T("Seul contre la cible", "Alone against the target"))
                  page.intro:SetText(T("Près du nom de la cible : facile, à risque ou à éviter seul, selon niveau, rang et combats passés.",
                      "Next to the target's name : easy, risky or avoid alone, from level, rank and past fights."))
                  page.rPastille.nom:SetText(T("Afficher la pastille", "Show the badge"))
                  page.cPastille:SetChecked(NS.combat.Reglages().pastille)
              end },
            { cle = "cycle", icone = "Interface\\Icons\\Spell_Holy_SealOfMight",
              libelle = function() return T("Cycle de sorts (bêta)", "Spell cycle (beta)") end,
              construire = function(page, O)
                  local function C() return NS.combat.Reglages() end
                  local function Maj() pcall(NS.combat.Relire) pcall(NS.combat.MettreAJourPastille) pcall(NS.combat.Dessiner) end
                  page.t1 = O.Section()
                  page.intro = Explication(O)
                  page.beta = Explication(O)
                  page.rCycle = O.Rangee()
                  page.cCycle = Case(O, page.rCycle, function(oui) C().cycle = oui and true or false Maj() end)
                  page.rTaille = O.Rangee()
                  O.Liste(page.rTaille, function() return { { 26, T("Petite", "Small") }, { 34, T("Moyenne", "Medium") }, { 42, T("Grande", "Large") } } end,
                      function() return C().tailleCycle or 34 end, function(v) C().tailleCycle = v Maj() end)
                  page.rExplication = O.Rangee()
                  page.cExplication = Case(O, page.rExplication, function(oui) C().explication = oui and true or false Maj() end)
                  page.rRole = O.Rangee()
                  O.Liste(page.rRole, function() return { { "auto", T("Selon la posture ou la forme", "From stance or form") },
                      { "degats", T("Dégâts", "Damage") }, { "tank", T("Tank", "Tank") } } end,
                      function() return C().role end, function(v) C().role = v Maj() end)
                  page.rCibles = O.Rangee()
                  O.Liste(page.rCibles, function() return { { "auto", T("Selon les ennemis autour", "From enemies around") },
                      { "mono", T("Une cible", "One target") }, { "multi", T("Plusieurs cibles", "Several targets") } } end,
                      function() return C().cibles end, function(v) C().cibles = v Maj() end)
                  page.rHauteur = O.Rangee()
                  O.Curseur(page.rHauteur, -500, 300, 10, function() return C().hauteurCycle end,
                      function(v) C().hauteurCycle = v C().cycleX, C().cycleY = nil, nil Maj() end, nil, true, 50)
                  -- La disposition : chaque element a sa place, de haut en bas.
                  page.sDispo = O.Section()
                  page.dDispo = Explication(O)
                  page.rTitre = O.Rangee()
                  page.cTitre = Case(O, page.rTitre, function(oui) C().titreCycle = oui and true or false Maj() end)
                  page.rAlign = O.Rangee()
                  O.Liste(page.rAlign, function() return { { "gauche", T("À gauche", "Left") }, { "centre", T("Au centre", "Centered") },
                      { "droite", T("À droite", "Right") } } end,
                      function() return C().alignementCycle or "gauche" end, function(v) C().alignementCycle = v Maj() end)
                  local function Places() return { { 1, T("1, tout en haut", "1, at the top") }, { 2, "2" }, { 3, "3" },
                      { 4, T("4, tout en bas", "4, at the bottom") } } end
                  page.places = {}
                  for _, e in ipairs({ "titre", "defensifs", "cycle", "conseil" }) do
                      local r = O.Rangee()
                      r.element = e
                      O.Liste(r, Places, function() return NS.combat.PlaceDansCycle(e) end,
                          function(v) NS.combat.PlacerDansCycle(e, v) Maj() end)
                      table.insert(page.places, r)
                  end
              end,
              rendre = function(page)
                  page.t1:SetText(T("Le cycle de sorts (bêta)", "The spell cycle (beta)"))
                  page.beta:SetText(T("Bêta : un ordre conseillé, des estimations ; AuraCore ne lance jamais un sort à votre place.",
                      "Beta : an advised order, estimates ; AuraCore never casts a spell for you."))
                  page.intro:SetText(T("Vos sorts par priorité, de gauche à droite : le prochain est le premier prêt, cerclé d'or.",
                      "Your spells by priority, from left to right : the next one is the first ready, circled in gold."))
                  page.rCycle.nom:SetText(T("Afficher le cycle", "Show the cycle"))
                  page.cCycle:SetChecked(NS.combat.Reglages().cycle)
                  page.rTaille.nom:SetText(T("Taille des icônes", "Icon size"))
                  page.rExplication.nom:SetText(T("Afficher la ligne « Prochain »", "Show the « Next » line"))
                  page.cExplication:SetChecked(NS.combat.Reglages().explication ~= false)
                  page.rRole.nom:SetText(T("Rôle", "Role"))
                  page.rCibles.nom:SetText(T("Cibles", "Targets"))
                  page.rHauteur.nom:SetText(T("Remettre sous l'anneau, à cette hauteur", "Put back under the ring, at this height"))
                  page.sDispo:SetText(T("Disposition", "Layout"))
                  page.dDispo:SetText(T("La place de chaque élément, de haut en bas, et leur alignement.",
                      "Where each element goes, from top to bottom, and how they are aligned."))
                  page.rTitre.nom:SetText(T("Afficher le titre du cycle", "Show the cycle title"))
                  page.cTitre:SetChecked(NS.combat.Reglages().titreCycle ~= false)
                  page.rAlign.nom:SetText(T("Alignement", "Alignment"))
                  local NOMS = {
                      titre = T("Place du titre", "Title position"),
                      defensifs = T("Place des recharges défensives", "Defensive cooldowns position"),
                      cycle = T("Place des sorts du cycle", "Cycle spells position"),
                      conseil = T("Place de la ligne « Prochain »", "« Next » line position"),
                  }
                  for _, r in ipairs(page.places) do r.nom:SetText(NOMS[r.element]) end
              end },
            { cle = "moncycle", icone = "Interface\\Icons\\INV_Misc_Note_02",
              libelle = function() return T("Mon cycle", "My cycle") end,
              construire = function(page, O)
                  local function C() return NS.combat.Reglages() end
                  local function Maj() pcall(NS.combat.Relire) pcall(NS.combat.Dessiner) end
                  page.mode = "degats"
                  page.t1 = O.Section()
                  page.intro = Explication(O)
                  page.rActif = O.Rangee()
                  page.cActif = Case(O, page.rActif, function(oui) C().persoActif = oui and true or nil Maj() end)
                  page.rMode = O.Rangee()
                  O.Liste(page.rMode, function() return { { "degats", T("Dégâts, une cible", "Damage, one target") },
                      { "degatsMulti", T("Dégâts, plusieurs cibles", "Damage, several targets") },
                      { "tank", T("Tank, une cible", "Tank, one target") }, { "tankMulti", T("Tank, plusieurs cibles", "Tank, several targets") } } end,
                      function() return page.mode end, function(v) page.mode = v end)
                  page.dSorts = Explication(O)
                  page.rActions = O.Rangee()
                  -- Effacer garde le cycle efface : le meme bouton le retablit
                  -- tant que rien d'autre n'a ete pose pour ce mode.
                  page.bEffacer = O.Bouton(page.rActions, 90, function()
                      if NS.combat.PeutRetablir(page.mode) then NS.combat.Retablir(page.mode) else NS.combat.Effacer(page.mode) end
                      Maj()
                  end)
                  page.bEffacer:SetPoint("RIGHT", page.rActions, "RIGHT", O.DROITE, 0)
                  page.bCopier = O.Bouton(page.rActions, 150, function() NS.combat.CopierConseille(page.mode) Maj() end)
                  page.bCopier:SetPoint("RIGHT", page.bEffacer, "LEFT", -ECART_CONTROLES, 0)
                  page.bEnreg = O.Bouton(page.rActions, 120, function()
                      if NS.combat.enregistre then NS.combat.Terminer() else NS.combat.Enregistrer(page.mode) end
                      Maj()
                  end)
                  page.bEnreg:SetPoint("RIGHT", page.bCopier, "LEFT", -ECART_CONTROLES, 0)
                  page.sPartage = O.Section()
                  page.dPartage = Explication(O)
                  page.rCode = O.Rangee()
                  page.code = ""
                  page.eCode = O.Saisie(page.rCode, 300, function(t) page.code = t end)
                  page.bImporter = O.Bouton(page.rCode, 86, function()
                      local ok, raison = NS.combat.Importer(page.eCode:GetText())
                      if not ok then page.message = raison
                      elseif NS.combat.Reglages().persoActif then page.message = T("Cycle importé et utilisé.", "Cycle imported and in use.")
                      else page.message = T("Cycle importé : cochez la première case de la page pour le suivre.", "Cycle imported : tick the first box of the page to follow it.") end
                      Maj()
                  end)
                  page.bImporter:SetPoint("RIGHT", page.rCode, "RIGHT", O.DROITE, 0)
                  -- Le code juste avant Importer : jamais l'un sur l'autre (le
                  -- cadre de saisie du jeu deborde de 6 a droite).
                  page.eCode:SetPoint("RIGHT", page.bImporter, "LEFT", -(ECART_CONTROLES + 6), 0)
                  -- Le resultat d'un import (refus compris) : en texte de corps,
                  -- bien lisible, jamais en explication estompee.
                  page.dMessage = O.Texte(18)
                  page.dMessage:SetWordWrap(false)
              end,
              rendre = function(page)
                  page.t1:SetText(T("Votre propre cycle", "Your own cycle"))
                  page.intro:SetText(T("Pour chaque mode : Enregistrer, lancez vos sorts dans l'ordre voulu, puis Terminer.",
                      "For each mode : Record, cast your spells in the order you want, then Finish."))
                  page.rActif.nom:SetText(T("Utiliser mon cycle à la place du conseillé", "Use my cycle instead of the advised one"))
                  page.cActif:SetChecked(NS.combat.Reglages().persoActif == true)
                  page.rMode.nom:SetText(T("Mode", "Mode"))
                  local morceaux = {}
                  for i, e in ipairs(NS.combat.Perso(page.mode)) do
                      local icone = (_G.C_Spell and _G.C_Spell.GetSpellTexture and _G.C_Spell.GetSpellTexture(e.id)) or "Interface\\Icons\\INV_Misc_QuestionMark"
                      table.insert(morceaux, i .. ". |T" .. tostring(icone) .. ":16|t" .. (e.entretien and "|cff9d9d9d*|r" or ""))
                  end
                  local enreg = NS.combat.enregistre == page.mode
                  page.dSorts:SetText((#morceaux > 0 and table.concat(morceaux, "   ") or T("Vide : le cycle conseillé est utilisé pour ce mode.", "Empty : the advised cycle is used for this mode."))
                      .. (enreg and ("   |cffff8800" .. T("Enregistrement en cours : lancez vos sorts.", "Recording : cast your spells.") .. "|r") or ""))
                  page.rActions.nom:SetText("")
                  page.bEnreg:SetText(enreg and T("Terminer", "Finish") or T("Enregistrer", "Record"))
                  page.bCopier:SetText(T("Partir du conseillé", "Start from advised"))
                  page.bEffacer:SetText(NS.combat.PeutRetablir(page.mode) and T("Rétablir", "Restore") or T("Effacer", "Clear"))
                  page.sPartage:SetText(T("Partager", "Share"))
                  page.dPartage:SetText(T("Copier : Ctrl+A puis Ctrl+C (Cmd sur Mac). Utiliser un code : collez-le, puis Importer.",
                      "Copy : Ctrl+A then Ctrl+C (Cmd on Mac). Use a code : paste it, then Import."))
                  page.rCode.nom:SetText(T("Code", "Code"))
                  if not page.eCode:HasFocus() then page.eCode:SetText(NS.combat.Exporter()) end
                  page.bImporter:SetText(T("Importer", "Import"))
                  page.dMessage:SetText(page.message or "")
              end },
            { cle = "defensifs", icone = "Interface\\Icons\\Spell_Holy_DivineProtection",
              libelle = function() return T("Recharges défensives", "Defensive cooldowns") end,
              construire = function(page, O)
                  local function C() return NS.combat.Reglages() end
                  local function Maj() pcall(NS.combat.Relire) pcall(NS.combat.MettreAJourPastille) pcall(NS.combat.Dessiner) end
                  page.t1 = O.Section()
                  page.intro = Explication(O)
                  page.rDefensifs = O.Rangee()
                  page.cDefensifs = Case(O, page.rDefensifs, function(oui) C().defensifs = oui and true or false Maj() end)
                  page.rTaille = O.Rangee()
                  O.Liste(page.rTaille, function() return { { 26, T("Petite", "Small") }, { 34, T("Moyenne", "Medium") }, { 42, T("Grande", "Large") } } end,
                      function() return C().tailleDefensifs or 34 end, function(v) C().tailleDefensifs = v Maj() end)
              end,
              rendre = function(page)
                  page.t1:SetText(T("Les recharges défensives", "Defensive cooldowns"))
                  page.intro:SetText(T("Près du cycle, avec leur recharge ; leur place se choisit dans Cycle de sorts, Disposition.",
                      "Next to the cycle, with their cooldown ; their position is set in Spell cycle, Layout."))
                  page.rDefensifs.nom:SetText(T("Afficher la rangée", "Show the row"))
                  page.cDefensifs:SetChecked(NS.combat.Reglages().defensifs ~= false)
                  page.rTaille.nom:SetText(T("Taille des icônes", "Icon size"))
              end },
    }
    -- Seul (sans la suite) : une page pour faire connaitre la suite complete.
    if S.Seul and S.Seul() then table.insert(pages, F.PageSuite()) end
    F.w = S.FenetreAPages({
        nom = "AuraCoreFenetre", cle = "AuraCore", icone = "Interface\\Icons\\Spell_Holy_AuraOfLight",
        titre = function() return "AuraCore |cffff8800(" .. T("bêta", "beta") .. ")|r" end,
        pages = pages,
    })
    return F.w
end

function F.Ouvrir()
    local S = _G.CoreSuite
    if F.Construire() and S and S.Ouvrir then S.Ouvrir("AuraCore") return true end
    return false
end

-- Reglages d'AuraCore dans Options, Add-ons, Forever SagaCore.
do
    local function Pct(v) return string.format("%d %%", math.floor(v * 100 + 0.5)) end
    local function Champ(cle, mini, maxi)
        return function() return R()[cle] end, function(v) R()[cle] = v Redessiner() end, 10, mini, maxi
    end
    _G.SagaCoreOptions = type(_G.SagaCoreOptions) == "table" and _G.SagaCoreOptions or {}
    _G.SagaCoreOptions.AuraCore = { titre = "AuraCore", ordre = 6, elements = function()
        local liste = {
            { "section", function() return T("L'anneau", "The ring") end },
            { "case", function() return T("Afficher l'anneau", "Show the ring") end,
              function() return not R().cache end, function(v) R().cache = (not v) or nil Redessiner() end },
            { "choix", function() return T("Taille des icônes", "Icon size") end,
              { { 24, function() return T("Petite", "Small") end }, { 30, function() return T("Moyenne", "Medium") end },
                { 38, function() return T("Grande", "Large") end } },
              function() return R().taille end, function(v) R().taille = v Redessiner() end },
            { "valeur", function() return T("Hauteur à l'écran", "Height on screen") end, Champ("hauteur", -400, 400) },
            { "valeur", function() return T("Rayon minimum", "Minimum radius") end, Champ("rayon", 50, 300) },
            { "choix", function() return T("Durée restante", "Time left") end,
              { { "interieur", function() return T("Dans l'icône", "Inside the icon") end }, { "exterieur", function() return T("À l'extérieur de l'icône", "Outside the icon") end }, { "aucune", function() return T("Non affichée", "Hidden") end } },
              function() return R().dureePlace end, function(v) R().dureePlace = v Redessiner() end },
            { "choix", function() return T("Cercle de durée", "Duration circle") end,
              { { "degressif", function() return T("Dégressif", "Decreasing") end }, { "progressif", function() return T("Progressif", "Increasing") end } },
              function() return R().remplissage end, function(v) R().remplissage = v Redessiner() end },
            { "case", function() return T("Nourriture, flacon, élixir et potions", "Food, flask, elixir and potions") end,
              function() return R().consoVisibles ~= false end, function(v) R().consoVisibles = v and true or false Redessiner() end },
            { "choix", function() return T("Quart de l'anneau (si dans l'anneau)", "Ring quarter (if in the ring)") end,
              { { "haut", function() return T("Quart du haut", "Top quarter") end }, { "droite", function() return T("Quart droit", "Right quarter") end },
                { "bas", function() return T("Quart du bas", "Bottom quarter") end }, { "gauche", function() return T("Quart gauche", "Left quarter") end } },
              function() return R().consoPlace end, function(v) R().consoPlace = v Redessiner() end },
            { "case", function() return T("Buffs que le groupe peut donner", "Buffs your group can give") end,
              function() return R().groupeVisibles ~= false end, function(v) R().groupeVisibles = v and true or false Redessiner() end },
            { "choix", function() return T("Leur quart de l'anneau", "Their quarter of the ring") end,
              { { "haut", function() return T("Quart du haut", "Top quarter") end }, { "droite", function() return T("Quart droit", "Right quarter") end },
                { "bas", function() return T("Quart du bas", "Bottom quarter") end }, { "gauche", function() return T("Quart gauche", "Left quarter") end } },
              function() return R().groupePlace end, function(v) R().groupePlace = v Redessiner() end },
            { "section", function() return T("Disposition des autres icônes", "Layout of the other icons") end },
            { "cadre", HAUTEUR_SCHEMA + 4, function(parent) local sc = Schema(parent) sc:SetPoint("TOP", 0, 0) return sc.Rendre end },
            { "choix", function() return T("Point de départ", "Starting point") end,
              { { "haut", function() return T("Haut", "Top") end }, { "droite", function() return T("Droite", "Right") end },
                { "bas", function() return T("Bas", "Bottom") end }, { "gauche", function() return T("Gauche", "Left") end } },
              function() return R().depart end, function(v) R().depart = v Redessiner() end },
            { "choix", function() return T("Sens", "Direction") end,
              { { "horaire", function() return T("Horaire", "Clockwise") end }, { "antihoraire", function() return T("Antihoraire", "Counterclockwise") end } },
              function() return R().sens end, function(v) R().sens = v Redessiner() end },
            { "valeur", function() return T("Opacité de l'anneau", "Ring opacity") end,
              function() return R().opaciteAnneau end, function(v) R().opaciteAnneau = v Redessiner() end, 0.1, 0.1, 1, Pct },
            -- Seul contre la cible, et cycle de sorts (AuraCore.lua).
            { "section", function() return T("Seul contre la cible", "Alone against the target") end },
            { "case", function() return T("Pastille près du nom de la cible : facile, à risque, à éviter", "Badge next to the target's name : easy, risky, avoid") end,
              function() return NS.combat.Reglages().pastille end, function(v) NS.combat.Reglages().pastille = v and true or false pcall(NS.combat.MettreAJourPastille) end },
            { "section", function() return T("Cycle de sorts", "Spell cycle") end },
            { "case", function() return T("Cycle affiché sous l'anneau", "Cycle shown under the ring") end,
              function() return NS.combat.Reglages().cycle end, function(v) NS.combat.Reglages().cycle = v and true or false pcall(NS.combat.Dessiner) end },
            { "case", function() return T("Ligne « Prochain »", "« Next » line") end,
              function() return NS.combat.Reglages().explication ~= false end, function(v) NS.combat.Reglages().explication = v and true or false pcall(NS.combat.Dessiner) end },
            { "case", function() return T("Recharges défensives près du cycle", "Defensive cooldowns next to the cycle") end,
              function() return NS.combat.Reglages().defensifs ~= false end, function(v) NS.combat.Reglages().defensifs = v and true or false pcall(NS.combat.Dessiner) end },
            { "case", function() return T("Titre du cycle", "Cycle title") end,
              function() return NS.combat.Reglages().titreCycle ~= false end, function(v) NS.combat.Reglages().titreCycle = v and true or false pcall(NS.combat.Dessiner) end },
            { "choix", function() return T("Alignement du cycle", "Cycle alignment") end,
              { { "gauche", function() return T("À gauche", "Left") end }, { "centre", function() return T("Au centre", "Centered") end },
                { "droite", function() return T("À droite", "Right") end } },
              function() return NS.combat.Reglages().alignementCycle or "gauche" end, function(v) NS.combat.Reglages().alignementCycle = v pcall(NS.combat.Dessiner) end },
            { "choix", function() return T("Rôle", "Role") end,
              { { "auto", function() return T("Selon la posture ou la forme", "From stance or form") end },
                { "degats", function() return T("Dégâts", "Damage") end }, { "tank", function() return T("Tank", "Tank") end } },
              function() return NS.combat.Reglages().role end, function(v) NS.combat.Reglages().role = v pcall(NS.combat.Relire) pcall(NS.combat.Dessiner) end },
            { "choix", function() return T("Cibles", "Targets") end,
              { { "auto", function() return T("Selon les ennemis autour", "From enemies around") end },
                { "mono", function() return T("Une cible", "One target") end }, { "multi", function() return T("Plusieurs cibles", "Several targets") end } },
              function() return NS.combat.Reglages().cibles end, function(v) NS.combat.Reglages().cibles = v pcall(NS.combat.Relire) pcall(NS.combat.Dessiner) end },
            { "valeur", function() return T("Hauteur du cycle à l'écran", "Cycle height on screen") end,
              function() return NS.combat.Reglages().hauteurCycle end, function(v) local r = NS.combat.Reglages() r.hauteurCycle = v r.cycleX, r.cycleY = nil, nil pcall(NS.combat.Dessiner) end, 10, -500, 300 },
        }
        return liste
    end }
end
