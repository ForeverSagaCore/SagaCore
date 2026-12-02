local _, NS = ...

-- AuraCore : demarrage et commande /auracore (reglages).

local T = NS.T
local cadre = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "UNIT_AURA", "SPELL_UPDATE_COOLDOWN", "GROUP_ROSTER_UPDATE", "BAG_UPDATE_DELAYED" }) do
    pcall(cadre.RegisterEvent, cadre, e)
end
cadre:SetScript("OnEvent", function(_, ev, unite)
    if ev == "PLAYER_LOGIN" and NS.fenetre then pcall(NS.fenetre.Construire) end
    if ev == "UNIT_AURA" and unite ~= "player" then return end
    pcall(NS.anneau.Dessiner)
end)

SLASH_AURACORE1 = "/auracore"
-- /auracore : les reglages ; /auracore off (ou on) : cacher ou montrer l'anneau ;
-- /auracore diag : ce que l'anneau a pu lire, en combat et hors combat.
SlashCmdList.AURACORE = function(arg)
    arg = (arg or ""):lower()
    if arg:match("diag") then
        local d = NS.anneau.Reglages().diag or {}
        for _, cle in ipairs({ "horsCombat", "combat" }) do
            local x = d[cle]
            local quand = cle == "combat" and T("en combat", "in combat") or T("hors combat", "out of combat")
            if x then
                NS.Dire(string.format("%s : api %d, %d / %d, %s%s", quand, x.api or 0, x.montres or 0, x.natifs or 0,
                    tostring(x.source), x.erreur and (", " .. tostring(x.erreur)) or ""))
            else
                NS.Dire(quand .. " : " .. T("pas encore relevé", "not read yet"))
            end
        end
        return
    end
    if arg:match("^buff") then NS.demande.Envoyer() return end
    if arg:match("^off") then NS.anneau.Reglages().cache = true pcall(NS.anneau.Dessiner) return end
    if arg:match("^on") then NS.anneau.Reglages().cache = nil pcall(NS.anneau.Dessiner) return end
    if NS.fenetre and NS.fenetre.Ouvrir then NS.fenetre.Ouvrir() end
end

-- ---------------------------------------------------------------------------
-- Seul contre la cible, et cycle de sorts.
--
-- La pastille : au-dessus du portrait de la cible, facile, a risque ou a
-- eviter seul. D'abord d'apres le niveau et le rang de la cible (elite,
-- rare, crane) ; puis d'apres ce que vos combats ont appris : pour chaque
-- ecart de niveau et rang, la vie perdue en moyenne et les morts. Rien n'est
-- lu en combat (le jeu le cache) : la vie se lit avant et apres.
--
-- Le cycle : l'ordre conseille de vos sorts (degats ou tank, une cible ou
-- plusieurs), en icones sous l'anneau. Un sort lance est coche ; le suivant
-- est mis en avant ; le cycle repart quand tout est fait. Pas de calcul de
-- mana : le jeu la cache en combat, elle reste a votre main.
-- ---------------------------------------------------------------------------
do
    local T = NS.T
    local C = {}
    NS.combat = C

    local function Secret(v) return _G.issecretvalue and _G.issecretvalue(v) end
    local function Lire(fn, ...)
        local r = { pcall(fn, ...) }
        if not r[1] then return nil end
        for i = 2, #r do if Secret(r[i]) then return nil end end
        return unpack(r, 2, #r)
    end
    function C.Reglages()
        AuraCoreDB = type(AuraCoreDB) == "table" and AuraCoreDB or {}
        local r = AuraCoreDB
        r.combat = type(r.combat) == "table" and r.combat or {}
        local c = r.combat
        if c.pastille == nil then c.pastille = true end
        if c.cycle == nil then c.cycle = true end
        c.role = c.role or "auto"
        c.cibles = c.cibles or "auto"
        c.hauteurCycle = c.hauteurCycle or -230
        c.appris = type(c.appris) == "table" and c.appris or {}
        return c
    end
    local function Signe()
        local S = NS.suite or _G.CoreSuite
        return (S and S.Signe) and S.Signe("AuraCore") or "AuraCore"
    end

    -- -----------------------------------------------------------------------
    -- La pastille
    -- -----------------------------------------------------------------------
    local NIVEAUX = {
        { icone = "Interface\\RaidFrame\\ReadyCheck-Ready", couleur = { 0.31, 0.82, 0.41 },
          nom = function() return T("Facile seul", "Easy alone") end, court = function() return T("Facile", "Easy") end },
        { icone = "Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew", couleur = { 1, 0.6, 0.1 },
          nom = function() return T("À risque seul", "Risky alone") end, court = function() return T("À risque", "Risky") end },
        { icone = "Interface\\TargetingFrame\\UI-TargetingFrame-Skull", couleur = { 0.9, 0.25, 0.2 },
          nom = function() return T("À éviter seul", "Avoid alone") end, court = function() return T("À éviter", "Avoid") end },
    }

    local function Appris()
        local cle = NS.ClePersonnage() or "?"
        local a = C.Reglages().appris
        a[cle] = type(a[cle]) == "table" and a[cle] or {}
        return a[cle]
    end
    -- Ce qu'on sait de la cible : ecart de niveau, rang, et la case d'appris.
    local function LireCible()
        if not UnitExists("target") then return nil end
        if Lire(UnitIsPlayer, "target") then return nil end
        if not Lire(UnitCanAttack, "player", "target") then return nil end
        if Lire(UnitIsDead, "target") then return nil end
        local nv, moi = Lire(UnitLevel, "target"), Lire(UnitLevel, "player")
        local rang = Lire(UnitClassification, "target") or "normal"
        if not (nv and moi) then return nil end
        local ecart = nv == -1 and 99 or (nv - moi)
        local elite = rang == "elite" or rang == "rareelite" or rang == "worldboss"
        local cle = (ecart >= 99 and "crane") or (math.max(-6, math.min(6, ecart)) .. (elite and "e" or ""))
        return { ecart = ecart, elite = elite, rang = rang, cle = cle, nom = Lire(UnitName, "target") }
    end
    function C.Evaluer(c)
        if not c then return nil end
        local niveau, raisons = 1, {}
        if c.ecart >= 99 or c.rang == "worldboss" then niveau = 3
        elseif c.elite then niveau = (c.ecart <= -4) and 2 or 3
        elseif c.ecart >= 3 then niveau = 3
        elseif c.ecart == 2 then niveau = 2 end
        if c.ecart < 99 then
            table.insert(raisons, string.format(T("Niveau : %s par rapport à vous", "Level : %s compared to you"),
                (c.ecart > 0 and "+" or "") .. c.ecart))
        else
            table.insert(raisons, T("Niveau inconnu (crâne) : bien plus fort que vous", "Unknown level (skull) : far stronger than you"))
        end
        if c.elite then table.insert(raisons, T("Élite : fait pour un groupe", "Elite : made for a group")) end
        local s = Appris()[c.cle]
        if type(s) == "table" and (s.n or 0) >= 3 then
            local morts = (s.morts or 0) / s.n
            local perte = (s.perte or 0) / s.n
            if morts >= 0.25 or perte >= 0.75 then niveau = math.min(3, niveau + 1)
            elseif perte >= 0.5 then niveau = math.max(niveau, 2)
            elseif perte < 0.3 and (s.morts or 0) == 0 and niveau == 2 and not c.elite then niveau = 1 end
            table.insert(raisons, string.format(T("Appris sur %d combats : %d %% de vie perdue en moyenne, %d mort(s)",
                "Learned from %d fights : %d %% health lost on average, %d death(s)"), s.n, math.floor(perte * 100 + 0.5), s.morts or 0))
        else
            table.insert(raisons, string.format(T("Pas encore assez de combats appris contre ce genre de cible (%d sur 3)",
                "Not enough fights learned against this kind of target yet (%d of 3)"), type(s) == "table" and (s.n or 0) or 0))
        end
        return niveau, raisons
    end

    local pastille
    local function Construire()
        if pastille then return pastille end
        -- Proportions des pastilles de l'anneau (bouton 24 : fond 19, icone
        -- 16, anneau 41 pose en haut a gauche) : l'icone tombe au centre.
        local t = 24
        local p = CreateFrame("Frame", "AuraCorePastilleCible", UIParent)
        p:SetSize(t, t)
        p:SetFrameStrata("MEDIUM")
        p.fond = p:CreateTexture(nil, "BACKGROUND")
        p.fond:SetSize(t * 19 / 24, t * 19 / 24)
        p.fond:SetPoint("CENTER")
        p.fond:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
        p.fond:SetVertexColor(0, 0, 0, 0.85)
        p.icone = p:CreateTexture(nil, "ARTWORK")
        p.icone:SetSize(t * 13 / 24, t * 13 / 24)
        p.icone:SetPoint("CENTER")
        p.anneau = p:CreateTexture(nil, "OVERLAY")
        p.anneau:SetSize(t * 41 / 24, t * 41 / 24)
        p.anneau:SetPoint("TOPLEFT", p, "TOPLEFT", 0, 0)
        p.anneau:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
        p.texte = p:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        p.texte:SetPoint("RIGHT", p, "LEFT", -3, 0)
        p.texte:SetShadowColor(0, 0, 0, 1)
        p:EnableMouse(true)
        p:SetScript("OnEnter", function(self)
            if not self.niveau then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(Signe() .. "|cffffd100 : " .. T("Seul contre cette cible", "Alone against this target") .. "|r")
            local n = NIVEAUX[self.niveau]
            GameTooltip:AddLine(n.nom(), n.couleur[1], n.couleur[2], n.couleur[3])
            for _, r in ipairs(self.raisons or {}) do GameTooltip:AddLine("  " .. r, 0.85, 0.85, 0.85, true) end
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(T("Estimation : chaque combat la rend plus juste. Le jeu cache la vie en combat ; elle est lue avant et après.",
                "Estimate : each fight makes it more accurate. The game hides health in combat ; it is read before and after."), 0.6, 0.6, 0.6, true)
            GameTooltip:Show()
        end)
        p:SetScript("OnLeave", function() GameTooltip:Hide() end)
        p:Hide()
        pastille = p
        return p
    end
    function C.MettreAJourPastille()
        local p = Construire()
        if not C.Reglages().pastille then p:Hide() return end
        local c = LireCible()
        if not c then
            -- En combat la cible ne se relit pas toujours : on garde ce qui
            -- etait montre pour elle.
            if not (InCombatLockdown() and p:IsShown() and UnitExists("target")) then p:Hide() end
            return
        end
        local niveau, raisons = C.Evaluer(c)
        p.niveau, p.raisons, p.cle = niveau, raisons, c.cle
        local n = NIVEAUX[niveau]
        p.icone:SetTexture(n.icone)
        p.texte:SetText(n.court())
        p.texte:SetTextColor(n.couleur[1], n.couleur[2], n.couleur[3])
        p:ClearAllPoints()
        -- Toujours accrochee au portrait de la cible (cadre du jeu), jamais
        -- au milieu de l'ecran : sans portrait visible, pas de pastille.
        local tf = _G.TargetFrame
        local portrait = _G.TargetFramePortrait or (tf and (tf.portrait or tf.Portrait
            or (tf.TargetFrameContainer and tf.TargetFrameContainer.Portrait)))
        -- A gauche des barres de la cible, a la hauteur de son nom : loin du
        -- dragon d'elite et du portrait.
        local nom = tf and (_G.TargetFrameTextureFrameName or tf.name or (tf.TargetFrameContent and tf.TargetFrameContent.TargetFrameContentMain
            and tf.TargetFrameContent.TargetFrameContentMain.Name))
        if tf and tf:IsVisible() then
            if nom and nom.GetLeft and nom:GetLeft() then
                p:SetPoint("RIGHT", nom, "LEFT", -8, 0)
            else
                p:SetPoint("RIGHT", tf, "LEFT", 4, 8)
            end
        elseif portrait and portrait.IsVisible and portrait:IsVisible() then
            p:SetPoint("RIGHT", portrait, "LEFT", -150, 0)
        else
            p:Hide()
            return
        end
        p:Show()
    end

    -- Apprendre : la vie avant le combat et apres, la duree, et si l'on est
    -- mort, rangees par ecart de niveau et rang de la cible du debut.
    local combat, vieHors = nil, nil
    local function Vie()
        local v, m = Lire(UnitHealth, "player"), Lire(UnitHealthMax, "player")
        if v and m and m > 0 then return v / m end
        return nil
    end
    local function Debut()
        local c = LireCible()
        combat = { cle = c and c.cle, vie = vieHors or 1, debut = GetTime and GetTime() or 0 }
    end
    local function Fin(mort)
        if not (combat and combat.cle) then combat = nil return end
        local s = Appris()[combat.cle]
        if type(s) ~= "table" then s = { n = 0, morts = 0, perte = 0 } Appris()[combat.cle] = s end
        local apres = mort and 0 or (Vie() or combat.vie)
        s.n = (s.n or 0) + 1
        if mort then s.morts = (s.morts or 0) + 1 end
        s.perte = (s.perte or 0) + math.max(0, math.min(1, combat.vie - apres))
        combat = nil
    end

    -- -----------------------------------------------------------------------
    -- Le cycle
    -- -----------------------------------------------------------------------
    -- Les sorts au rang 1 (le rang 1 reste connu quand on monte de rang),
    -- dans l'ordre conseille ; un sort pas encore appris est saute.
    local CYCLES = {
        WARRIOR = { degats = { 100, 772, 12294, 7384, 78 }, degatsMulti = { 6343, 1160, 12292, 845, 1680 },
                    tank = { 7386, 6572, 23922, 2565, 78 }, tankMulti = { 6343, 1160, 6572, 845, 7386 } },
        PALADIN = { degats = { 21082, 20271, 21084, 879, 24275 }, degatsMulti = { 21084, 26573, 20271, 2812 },
                    tank = { 25780, 21084, 20271, 20925, 26573 }, tankMulti = { 25780, 26573, 20925, 21084, 20271 } },
        HUNTER = { degats = { 1130, 1978, 19434, 3044, 2973 }, degatsMulti = { 1130, 13813, 2643, 1510 } },
        ROGUE = { degats = { 1752, 5171, 1752, 2098 }, degatsMulti = { 13877, 1752, 5171, 2098 } },
        PRIEST = { degats = { 589, 8092, 15407, 585 }, degatsMulti = { 589, 15237, 8122 } },
        SHAMAN = { degats = { 3599, 8050, 17364, 403, 8042 }, degatsMulti = { 8190, 1535, 421, 8050 } },
        MAGE = { degats = { 116, 2136, 133, 5143 }, degatsMulti = { 122, 120, 1449, 10, 2120 } },
        WARLOCK = { degats = { 980, 172, 348, 686, 689 }, degatsMulti = { 980, 172, 1949, 5740 } },
        DRUID = { degats = { 770, 8921, 5176, 2912 }, degatsMulti = { 770, 8921, 16914 },
                  tank = { 99, 6807, 779, 6807 }, tankMulti = { 99, 779, 6807, 779 } },
    }
    local function InfoSort(id)
        if _G.C_Spell and _G.C_Spell.GetSpellInfo then
            local ok, i = pcall(_G.C_Spell.GetSpellInfo, id)
            if ok and type(i) == "table" and not Secret(i.name) then return i.name, i.iconID end
        end
        if _G.GetSpellInfo then
            local nom, _, icone = Lire(_G.GetSpellInfo, id)
            return nom, icone
        end
        return nil
    end
    local function Connu(id)
        if _G.IsPlayerSpell and Lire(_G.IsPlayerSpell, id) then return true end
        if _G.IsSpellKnown and Lire(_G.IsSpellKnown, id) then return true end
        local nom = InfoSort(id)
        if nom and _G.GetSpellInfo then
            -- Un rang superieur connu : le sort l'est (le nom suffit).
            local n2 = Lire(_G.GetSpellInfo, nom)
            if n2 then return true end
        end
        return false
    end

    local etat = { mode = nil, liste = {}, fait = {} }
    local function Classe() local _, c = UnitClass("player") return c end
    -- Tank ou degats : le reglage ; en auto, la posture, la forme ou la
    -- Fureur vertueuse relevees hors combat.
    local roleHors = "degats"
    local function RelireRole()
        local c = Classe()
        local role = "degats"
        local forme = _G.GetShapeshiftFormID and Lire(_G.GetShapeshiftFormID)
        if c == "WARRIOR" and forme == 18 then role = "tank" end
        if c == "DRUID" and (forme == 5 or forme == 8) then role = "tank" end
        if c == "PALADIN" and _G.AuraUtil and _G.AuraUtil.FindAuraByName then
            local nomRF = InfoSort(25780)
            if nomRF and Lire(_G.AuraUtil.FindAuraByName, nomRF, "player") then role = "tank" end
        end
        roleHors = role
    end
    -- Une cible ou plusieurs : le reglage ; en auto, les ennemis en combat
    -- autour de vous (plaques de nom), quand le jeu les laisse lire.
    local function NombreDEnnemis()
        local n = 0
        local liste = _G.C_NamePlate and _G.C_NamePlate.GetNamePlates and Lire(_G.C_NamePlate.GetNamePlates)
        for _, plaque in ipairs(type(liste) == "table" and liste or {}) do
            local u = plaque.namePlateUnitToken
            if u and Lire(UnitCanAttack, "player", u) and Lire(UnitAffectingCombat, u) then n = n + 1 end
        end
        return n
    end
    local function Mode()
        local r = C.Reglages()
        local role = r.role == "auto" and roleHors or r.role
        local multi = r.cibles == "multi" or (r.cibles == "auto" and NombreDEnnemis() >= 3)
        local cycles = CYCLES[Classe() or ""] or {}
        if role == "tank" and cycles.tank then
            return multi and "tankMulti" or "tank", cycles
        end
        return multi and "degatsMulti" or "degats", cycles
    end
    local NOMS_MODES = {
        degats = function() return T("Dégâts, une cible", "Damage, one target") end,
        degatsMulti = function() return T("Dégâts, plusieurs cibles", "Damage, several targets") end,
        tank = function() return T("Tank, une cible", "Tank, one target") end,
        tankMulti = function() return T("Tank, plusieurs cibles", "Tank, several targets") end,
    }

    local barre
    local TAILLE = 34
    local function ConstruireBarre()
        if barre then return barre end
        local b = CreateFrame("Frame", "AuraCoreCycle", UIParent)
        b:SetSize(TAILLE * 6, TAILLE + 18)
        b:SetMovable(true)
        -- Tout le bloc se glisse a la souris (titre ou icones).
        b:EnableMouse(true)
        b:RegisterForDrag("LeftButton")
        b:SetClampedToScreen(true)
        -- La poignee : le titre. On le glisse a la souris ; la place est
        -- gardee (le reglage de hauteur la remet sous l'anneau).
        b.poignee = CreateFrame("Button", nil, b)
        b.poignee:SetPoint("BOTTOMLEFT", b, "TOPLEFT", 0, 0)
        b.poignee:SetPoint("BOTTOMRIGHT", b, "TOPRIGHT", 0, 0)
        b.poignee:SetHeight(16)
        b.poignee:RegisterForDrag("LeftButton")
        b.titre = b.poignee:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        b.titre:SetPoint("BOTTOM", b, "TOP", 0, 2)
        b.titre:SetShadowColor(0, 0, 0, 1)
        local function Debut()
            local S = NS.suite or _G.CoreSuite
            if S and S.Libre and not S.Libre("AuraCoreCycle") then return end
            b:StartMoving()
        end
        b.poignee:SetScript("OnDragStart", Debut)
        b:SetScript("OnDragStart", Debut)
        local function Fin()
            b:StopMovingOrSizing()
            local x, y = b:GetCenter()
            local ux, uy = UIParent:GetCenter()
            local e = b:GetEffectiveScale() / UIParent:GetEffectiveScale()
            if x and ux then
                local r = C.Reglages()
                r.cycleX, r.cycleY = math.floor(x * e - ux + 0.5), math.floor(y * e - uy + 0.5)
            end
            pcall(C.Dessiner)
        end
        b.poignee:SetScript("OnDragStop", Fin)
        b:SetScript("OnDragStop", Fin)
        b.poignee:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(Signe() .. "|cffffd100 : " .. T("Cycle de sorts", "Spell cycle") .. "|r")
            GameTooltip:AddLine(T("Glisser pour déplacer.", "Drag to move."), 1, 1, 1)
            GameTooltip:Show()
        end)
        b.poignee:SetScript("OnLeave", function() GameTooltip:Hide() end)
        local S = NS.suite or _G.CoreSuite
        if S and S.Ancrable then pcall(S.Ancrable, "AuraCoreCycle", b, "AuraCore : " .. T("Cycle de sorts", "Spell cycle")) end
        b.icones = {}
        b:Hide()
        barre = b
        return b
    end
    -- Une icone du cycle : la meme pastille ronde que l'anneau (fond sombre,
    -- icone ronde, anneau dore du jeu), gris quand le sort est deja lance.
    local function Icone(i)
        local b = ConstruireBarre()
        local f = b.icones[i]
        if f then return f end
        f = CreateFrame("Frame", nil, b)
        f:SetSize(TAILLE, TAILLE)
        f.fond = f:CreateTexture(nil, "BACKGROUND")
        f.fond:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
        f.fond:SetPoint("CENTER")
        f.fond:SetSize(TAILLE * 19 / 24, TAILLE * 19 / 24)
        f.t = f:CreateTexture(nil, "ARTWORK")
        f.t:SetPoint("CENTER")
        f.t:SetSize(TAILLE * 16 / 24, TAILLE * 16 / 24)
        f.t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        if f.CreateMaskTexture then
            local m = f:CreateMaskTexture()
            if m then
                m:SetTexture("Interface\\Masks\\CircleMaskScalable", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
                m:SetAllPoints(f.t)
                f.t:AddMaskTexture(m)
            end
        end
        f.bordure = f:CreateTexture(nil, "OVERLAY", nil, 1)
        f.bordure:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
        f.bordure:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
        f.bordure:SetSize(TAILLE * 41 / 24, TAILLE * 41 / 24)
        f.coche = f:CreateTexture(nil, "OVERLAY", nil, 7)
        f.coche:SetSize(14, 14)
        f.coche:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 2, -2)
        f.coche:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
        f.rang = f:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
        f.rang:SetPoint("TOP", f, "BOTTOM", 0, -1)
        f:EnableMouse(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", function() local h = b:GetScript("OnDragStart") if h then h(b) end end)
        f:SetScript("OnDragStop", function() local h = b:GetScript("OnDragStop") if h then h(b) end end)
        f:SetScript("OnEnter", function(self)
            if not self.nom then return end
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(self.nom, 1, 1, 1)
            GameTooltip:AddLine(Signe() .. " : " .. (self.fait and T("déjà lancé dans ce cycle", "already cast in this cycle")
                or (self.prochain and T("le prochain à lancer", "the next one to cast") or T("à lancer ensuite", "to cast later"))), 0.85, 0.85, 0.85, true)
            GameTooltip:AddLine(T("Le cycle repart quand tous ses sorts ont été lancés. La mana reste à votre main : le jeu la cache en combat.",
                "The cycle starts again once all its spells are cast. Mana is up to you : the game hides it in combat."), 0.6, 0.6, 0.6, true)
            GameTooltip:AddLine(T("Glisser pour déplacer le cycle.", "Drag to move the cycle."), 0.6, 0.6, 0.6, true)
            GameTooltip:Show()
        end)
        f:SetScript("OnLeave", function() GameTooltip:Hide() end)
        b.icones[i] = f
        return f
    end

    function C.Relire()
        local mode, cycles = Mode()
        if mode ~= etat.mode then etat.mode, etat.fait = mode, {} end
        local liste, vus = {}, {}
        for _, id in ipairs(cycles[mode] or {}) do
            local nom, icone = InfoSort(id)
            if nom and Connu(id) then
                -- Un meme sort deux fois dans l'ordre : deux places.
                local k = nom .. "#" .. ((vus[nom] or 0) + 1)
                vus[nom] = (vus[nom] or 0) + 1
                table.insert(liste, { id = id, nom = nom, icone = icone, cle = k })
            end
        end
        etat.liste = liste
    end
    function C.Dessiner()
        local b = ConstruireBarre()
        local r = C.Reglages()
        local enCombat = InCombatLockdown()
        local cible = UnitExists("target") and Lire(UnitCanAttack, "player", "target")
        if not r.cycle or #etat.liste == 0 or not (enCombat or cible) then b:Hide() return end
        local prochain
        for _, s in ipairs(etat.liste) do if not etat.fait[s.cle] then prochain = s.cle break end end
        if not prochain then etat.fait = {} prochain = etat.liste[1].cle end
        local n = #etat.liste
        b:SetSize(n * (TAILLE + 8), TAILLE + 18)
        b:ClearAllPoints()
        if r.cycleX and r.cycleY then b:SetPoint("CENTER", UIParent, "CENTER", r.cycleX, r.cycleY)
        else b:SetPoint("CENTER", UIParent, "CENTER", 0, r.hauteurCycle) end
        b.titre:SetText(Signe() .. "|cffffd100 : " .. (NOMS_MODES[etat.mode] and NOMS_MODES[etat.mode]() or "") .. "|r")
        for i, s in ipairs(etat.liste) do
            local f = Icone(i)
            f:ClearAllPoints()
            f:SetPoint("LEFT", b, "LEFT", (i - 1) * (TAILLE + 8) + 4, -8)
            f.t:SetTexture(s.icone)
            f.nom, f.fait, f.prochain = s.nom, etat.fait[s.cle] == true, s.cle == prochain
            f.t:SetDesaturated(f.fait)
            f:SetAlpha(f.fait and 0.45 or 1)
            f.coche:SetShown(f.fait)
            -- Le prochain : plus grand, anneau dore vif ; les autres, anneau terne.
            f:SetScale(1)
            f.bordure:SetVertexColor(f.prochain and 1 or 0.7, f.prochain and 0.85 or 0.7, f.prochain and 0.3 or 0.7)
            f.rang:SetText(i)
            f:Show()
        end
        for i = n + 1, #b.icones do b.icones[i]:Hide() end
        -- Apres le dernier : une fleche qui dit que le cycle recommence.
        if not b.boucle then
            b.boucle = CreateFrame("Frame", nil, b)
            b.boucle:SetSize(18, 18)
            b.boucle.t = b.boucle:CreateTexture(nil, "ARTWORK")
            b.boucle.t:SetAllPoints()
            b.boucle.t:SetTexture("Interface\\Buttons\\UI-RefreshButton")
            b.boucle.texte = b.boucle:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            b.boucle.texte:SetPoint("TOP", b.boucle, "BOTTOM", 0, -3)
            b.boucle:EnableMouse(true)
            b.boucle:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                GameTooltip:SetText(Signe() .. " : " .. T("le cycle recommence au premier", "the cycle starts again at the first"), 1, 1, 1)
                GameTooltip:AddLine(T("Dès que tous les sorts sont lancés, tout redevient à faire, dans le même ordre.",
                    "As soon as every spell is cast, everything is to do again, in the same order."), 0.7, 0.7, 0.7, true)
                GameTooltip:Show()
            end)
            b.boucle:SetScript("OnLeave", function() GameTooltip:Hide() end)
        end
        b.boucle:ClearAllPoints()
        b.boucle:SetPoint("LEFT", b, "LEFT", n * (TAILLE + 8) + 6, -8)
        b.boucle.texte:SetText(T("puis 1", "then 1"))
        b.boucle:Show()
        b:SetSize(n * (TAILLE + 8) + 34, TAILLE + 18)
        b:Show()
    end
    -- Un sort lance : sa premiere place pas encore faite est cochee.
    local function Lance(idSort)
        if idSort == nil or Secret(idSort) then return end
        local nom = InfoSort(idSort)
        if not nom then return end
        for _, s in ipairs(etat.liste) do
            if s.nom == nom and not etat.fait[s.cle] then etat.fait[s.cle] = true break end
        end
        local reste = false
        for _, s in ipairs(etat.liste) do if not etat.fait[s.cle] then reste = true end end
        if not reste then etat.fait = {} end
        C.Dessiner()
    end

    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_TARGET_CHANGED", "UNIT_LEVEL", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
        "PLAYER_DEAD", "UNIT_SPELLCAST_SUCCEEDED", "SPELLS_CHANGED", "UPDATE_SHAPESHIFT_FORM", "UNIT_HEALTH" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    local dernierMulti = 0
    ev:SetScript("OnEvent", function(_, e, unite, _, idSort)
        local ok, souci = pcall(function()
            if e == "UNIT_HEALTH" then
                if unite == "player" and not InCombatLockdown() then vieHors = Vie() or vieHors end
                return
            end
            if e == "UNIT_SPELLCAST_SUCCEEDED" then
                if unite == "player" then Lance(idSort) end
                return
            end
            if e == "PLAYER_REGEN_DISABLED" then Debut() etat.fait = {} end
            if e == "PLAYER_REGEN_ENABLED" then Fin(false) vieHors = Vie() RelireRole() end
            if e == "PLAYER_DEAD" then Fin(true) end
            if e == "PLAYER_LOGIN" or e == "SPELLS_CHANGED" or e == "UPDATE_SHAPESHIFT_FORM" then
                if not InCombatLockdown() then RelireRole() vieHors = Vie() end
            end
            C.Relire()
            C.MettreAJourPastille()
            C.Dessiner()
        end)
        if not ok and NS.base and NS.base.NoterIncident then NS.base.NoterIncident("combat", souci) end
    end)
    -- En combat : une cible ou plusieurs se relit chaque seconde.
    ev:SetScript("OnUpdate", function(_, ecoule)
        dernierMulti = dernierMulti + ecoule
        if dernierMulti < 1 then return end
        dernierMulti = 0
        if InCombatLockdown() and C.Reglages().cibles == "auto" then
            local avant = etat.mode
            pcall(C.Relire)
            if etat.mode ~= avant then pcall(C.Dessiner) end
        end
    end)
    -- La pastille et le cycle sont des cadres d'AuraCore : leurs infobulles
    -- le disent deja ; la suite les reconnait par leur nom.
end
