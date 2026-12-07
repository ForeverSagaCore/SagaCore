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
-- La pastille : a gauche du nom de la cible, facile, a risque ou a
-- eviter seul. D'abord d'apres le niveau et le rang de la cible (elite,
-- rare, crane) ; puis d'apres ce que vos combats ont appris : pour chaque
-- ecart de niveau et rang, la vie perdue en moyenne et les morts. Rien n'est
-- lu en combat (le jeu le cache) : la vie se lit avant et apres.
--
-- Le cycle : vos sorts de combat par ordre de priorite, selon votre classe
-- et votre specialisation, lus de gauche a droite. Le prochain est le
-- premier pret et utile, cercle d'or ; un sort lance passe en recharge et se
-- rallume de lui-meme.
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
        if c.explication == nil then c.explication = true end
        if c.defensifs == nil then c.defensifs = true end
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
        { icone = "Interface\\COMMON\\Indicator-Green", couleur = { 0.31, 0.82, 0.41 },
          nom = function() return T("Facile seul", "Easy alone") end, court = function() return T("Facile", "Easy") end },
        { icone = "Interface\\COMMON\\Indicator-Yellow", couleur = { 1, 0.82, 0 },
          nom = function() return T("À risque seul", "Risky alone") end, court = function() return T("À risque", "Risky") end },
        { icone = "Interface\\COMMON\\Indicator-Red", couleur = { 0.95, 0.3, 0.25 },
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
        -- Une gemme de couleur du jeu (vert, jaune, rouge) et le niveau en
        -- clair, a sa couleur : pose au-dessus du nom de la cible, sans cadre.
        local p = CreateFrame("Frame", "AuraCorePastilleCible", UIParent)
        p:SetSize(120, 16)
        p:SetFrameStrata("LOW") -- sous toutes les fenetres
        p.icone = p:CreateTexture(nil, "ARTWORK")
        p.icone:SetSize(14, 14)
        p.icone:SetPoint("RIGHT", p, "RIGHT", 0, 0)
        p.texte = p:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        p.texte:SetPoint("RIGHT", p.icone, "LEFT", -3, 0)
        p.texte:SetShadowColor(0, 0, 0, 1)
        p.texte:SetShadowOffset(1, -1)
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
        p.texte:SetText(n.nom())
        p.texte:SetTextColor(n.couleur[1], n.couleur[2], n.couleur[3])
        p:ClearAllPoints()
        -- Toujours accrochee au portrait de la cible (cadre du jeu), jamais
        -- au milieu de l'ecran : sans portrait visible, pas de pastille.
        local tf = _G.TargetFrame
        local portrait = _G.TargetFramePortrait or (tf and (tf.portrait or tf.Portrait
            or (tf.TargetFrameContainer and tf.TargetFrameContainer.Portrait)))
        -- A gauche du bandeau du nom de la cible, a sa hauteur : une place
        -- toujours libre (au-dessus vont ses effets, en dessous la cible de
        -- la cible).
        local fond = _G.TargetFrameNameBackground or (tf and tf.nameBackground)
        local nom = _G.TargetFrameTextureFrameName or (tf and tf.name)
        if fond and fond.IsVisible and fond:IsVisible() then
            p:SetPoint("RIGHT", fond, "LEFT", -6, 0)
        elseif nom and nom.IsVisible and nom:IsVisible() then
            p:SetPoint("RIGHT", nom, "LEFT", -10, 0)
        elseif tf and tf:IsVisible() then
            p:SetPoint("RIGHT", tf, "LEFT", 0, 12)
        else
            p:Hide()
            return
        end
        p:SetWidth(14 + 3 + (p.texte:GetStringWidth() or 80) + 2)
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
    -- Les sorts au rang 1 (le rang 1 reste connu quand on monte de rang) ;
    -- un sort pas encore appris est saute. UN : le premier connu de la liste.
    -- Les priorites de combat de WoW Forever, par classe et specialisation
    -- (guides method.gg et icy-veins pour Forever, identifiants au rang 1).
    -- Seulement le combat : buffs longs, auras, benedictions, armures et gros
    -- cooldowns restent dans l'anneau. Regles (r) :
    --   "soi"     a garder sur vous (sceau) ; choix = un seul a la fois ;
    --   "cible"   a garder sur la cible (DoT, debuff), duree en secondes ;
    --   "temps"   a reposer quand sa duree est passee (totem) ;
    --   "execute" seulement quand la cible passe sous 20 % ;
    --   "type"    seulement contre mort-vivant ou demon ;
    --   combo = N : seulement avec N points de combo.
    -- Sans regle : des qu'il est pret (le jeu dit aussi quand un sort n'est
    -- pas utilisable : riposte, vengeance, ressources).
    -- Sur ce serveur, le Jugement ne consomme pas le sceau.
    local function SC(...) return { choix = { ... }, r = "soi" } end
    -- Paladin : le Sceau du croise s'ouvre le combat. Pose, puis juge : la
    -- cible prend plus de degats sacres (40 s sur Forever). Ensuite le sceau
    -- de degats. Il revient seulement quand la cible n'a plus ce jugement.
    local CROISE = { id = 21082, r = "soi", croise = true }
    local function DOT(id, duree) return { id = id, r = "cible", duree = duree } end
    local function TOTEM(id, duree) return { id = id, r = "temps", duree = duree } end
    local function EXEC(id) return { id = id, r = "execute" } end
    local function TYPE(id) return { id = id, r = "type" } end
    local function FIN(id, n) return { id = id, combo = n } end
    local function UN(...) return { choix = { ... } } end
    -- Portee : un tir seulement a distance (la cible ne vous colle pas), un
    -- coup de melee seulement au corps a corps.
    local function DIST(e) e = type(e) == "table" and e or { id = e } e.portee = "distance" return e end
    local function CAC(e) e = type(e) == "table" and e or { id = e } e.portee = "cac" return e end
    -- Chasseur : la marque, les tirs a distance, puis les pieges (chacun
    -- avec sa recharge : un seul se pose a la fois, mais tous se voient),
    -- puis le corps a corps quand la cible vous colle. Flèches multiples :
    -- seulement contre plusieurs cibles.
    local PIEGES = { 13795, 13813, 1499, 13809 }
    local CHASSE = {
        mono = { DOT(1130, 120), DIST(1310687), DIST(19434), DIST(3044), DIST(DOT(1978, 15)),
            13795, 13813, 1499, 13809, CAC(2973), CAC(1495), CAC(2974) },
        multi = { DIST(2643), 13813, 13795, 1499, 13809, DIST(1510), DIST(3044), CAC(2973), CAC(1495) },
    }
    local PRIO = {
        WARRIOR = {
            { cle = "armes", onglet = 1, role = "degats",
                mono = { DOT(772, 15), 7384, 12294, EXEC(5308), 1240193, 78 },
                multi = { DOT(772, 15), 12328, 7384, 12294, 1680, 845, 1240193 } },
            { cle = "fureur", onglet = 2, role = "degats",
                mono = { EXEC(5308), 7384, 23881, 1680, 78 },
                multi = { 1680, 23881, EXEC(5308), 845 } },
            { cle = "protection", onglet = 3, role = "tank",
                mono = { 2565, 6572, 23922, DOT(7386, 30), DOT(6343, 10), DOT(1160, 30), 78 },
                multi = { 2565, DOT(6343, 10), 6572, 23922, DOT(7386, 30), DOT(1160, 30), 845 } },
        },
        PALADIN = {
            { cle = "vindicte", onglet = 3, role = "degats",
                mono = { CROISE, 20271, SC(20154, 21084, 20375), EXEC(24275), UN(679, 678), TYPE(879), 26573 },
                multi = { CROISE, 20271, 26573, SC(20375, 20154, 21084), EXEC(24275), UN(679, 678), TYPE(879), TYPE(2812) } },
            { cle = "protection", onglet = 2, role = "tank",
                mono = { 20925, SC(1311649, 20154, 21084), 1311606, 20271, UN(679, 678), 26573 },
                multi = { 26573, 20925, SC(1311649, 20154, 21084), 20271, 1311606, UN(679, 678), TYPE(2812) } },
            { cle = "sacre", onglet = 1, role = "degats",
                mono = { CROISE, 20271, SC(20154, 21084), 20473, 1311606, EXEC(24275), UN(679, 678), TYPE(879), 26573 },
                multi = { CROISE, 20271, 26573, SC(20154, 21084), TYPE(2812), UN(679, 678) } },
        },
        HUNTER = {
            { cle = "betes", onglet = 1, role = "degats", mono = CHASSE.mono, multi = CHASSE.multi },
            { cle = "tir", onglet = 2, role = "degats", mono = CHASSE.mono, multi = CHASSE.multi },
            { cle = "survie", onglet = 3, role = "degats", mono = CHASSE.mono, multi = CHASSE.multi },
        },
        ROGUE = {
            { cle = "assassinat", onglet = 1, role = "degats",
                mono = { { id = 5171, r = "soi", combo = 1 }, 1329283, FIN(2098, 5), 399956, 1752 },
                multi = { { id = 5171, r = "soi", combo = 1 }, 1329283, FIN(2098, 5), 399956, 1752 } },
            { cle = "combat", onglet = 2, role = "degats",
                mono = { { id = 5171, r = "soi", combo = 1 }, 1329283, FIN(2098, 5), 1752 },
                multi = { { id = 5171, r = "soi", combo = 1 }, 1329283, FIN(2098, 5), 1752 } },
            { cle = "finesse", onglet = 3, role = "degats",
                mono = { { id = 5171, r = "soi", combo = 1 }, 1329283, FIN(2098, 5), 1752 },
                multi = { { id = 5171, r = "soi", combo = 1 }, 1329283, FIN(2098, 5), 1752 } },
        },
        PRIEST = {
            { cle = "ombre", onglet = 3, role = "degats",
                mono = { DOT(589, 18), DOT(2944, 24), 8092, 1309633, DOT(15286, 60), 15407, 585 },
                multi = { DOT(589, 18), DOT(2944, 24), 8092, 1309633, 15407, 585 } },
            { cle = "discipline", onglet = 1, role = "degats",
                mono = { DOT(589, 18), DOT(2944, 24), 8092, 1309633, 585 },
                multi = { DOT(589, 18), 8092, 585 } },
            { cle = "sacre", onglet = 2, role = "degats",
                mono = { DOT(589, 18), 8092, 1309633, 585 },
                multi = { DOT(589, 18), 8092, 585 } },
        },
        SHAMAN = {
            { cle = "elementaire", onglet = 1, role = "degats",
                mono = { TOTEM(3599, 30), DOT(8050, 12), 421, 403 },
                multi = { TOTEM(8190, 20), 408341, 421, 403 } },
            { cle = "amelioration", onglet = 2, role = "degats",
                mono = { DOT(8050, 12), TOTEM(3599, 30), 17364, 403, 8042, 408341 },
                multi = { 408341, DOT(8050, 12), TOTEM(8190, 20), 17364, 403, 8042 } },
        },
        MAGE = {
            { cle = "arcane", onglet = 1, role = "degats",
                mono = { 11366, 2136, 5143, 1326079, 400574, 133 },
                multi = { 2120, 1449 } },
            { cle = "feu", onglet = 2, role = "degats",
                mono = { DOT(2948, 30), 11366, 2136, 5143, 133 },
                multi = { 11113, 2120, 1449 } },
            { cle = "givre", onglet = 3, role = "degats",
                mono = { 1312002, 5143, 116, 2136, 133 },
                multi = { 2120, 10, 120, 1449 } },
        },
        WARLOCK = {
            { cle = "affliction", onglet = 1, role = "degats",
                mono = { DOT(980, 24), DOT(172, 18), DOT(18265, 30), DOT(348, 15), 1316697, 686 },
                multi = { DOT(172, 18), DOT(980, 24), 5740 } },
            { cle = "demonologie", onglet = 2, role = "degats",
                mono = { DOT(172, 18), DOT(348, 15), 6353, 686 },
                multi = { DOT(172, 18), DOT(980, 24), 5740, 1949 } },
            { cle = "destruction", onglet = 3, role = "degats",
                mono = { DOT(980, 24), DOT(348, 15), DOT(172, 18), 1293817, 17877, 412758, 686 },
                multi = { DOT(1225228, 24), DOT(172, 18), DOT(980, 24), 5740, 1949 } },
        },
        DRUID = {
            { cle = "equilibre", onglet = 1, role = "degats", formes = { 0, 31 },
                mono = { DOT(8921, 12), DOT(5570, 12), 2912, 5176 },
                multi = { DOT(5570, 12), DOT(8921, 12), 16914, 5176 } },
            { cle = "chat", onglet = 2, role = "degats", formes = { 1 },
                mono = { DOT(770, 40), FIN(1328618, 4), 1322605, { id = 1079, r = "cible", duree = 12, combo = 4 }, DOT(1822, 9), 5221, 1082 },
                multi = { 1322605, { id = 1079, r = "cible", duree = 12, combo = 4 }, DOT(1822, 9), 5221, 1082 } },
            { cle = "ours", onglet = 2, role = "tank", formes = { 5, 8 },
                mono = { DOT(1328617, 15), DOT(770, 40), 407995, DOT(99, 30), 6807 },
                multi = { DOT(770, 40), DOT(99, 30), 407995, 779, 6807 } },
        },
    }
    -- Pourquoi chaque sort, a cet endroit du cycle (ce que montre la ligne
    -- « Prochain » et l'infobulle).
    local POURQUOI = {
        [6673] = { "Cri de guerre : à garder sur vous et le groupe", "Battle Shout : keep it on you and your group" },
        [100] = { "Pour engager : de la rage tout de suite", "To open : rage right away" },
        [772] = { "Saignement : à poser dès le début", "Bleed : apply it right at the start" },
        [7384] = { "Dès qu'il s'allume, après une esquive de la cible", "As soon as it lights up, after the target dodges" },
        [12294] = { "Votre plus gros coup, dès qu'il est prêt", "Your biggest hit, as soon as it is ready" },
        [78] = { "Avec la rage en trop", "With the spare rage" },
        [5308] = { "Quand la cible passe sous 20 % de vie", "When the target drops below 20 % health" },
        [12292] = { "Avant les coups de zone : ils frappent une cible de plus", "Before area hits : they strike one more target" },
        [6343] = { "Frappe et ralentit tout ce qui est autour", "Hits and slows everything around" },
        [1160] = { "Réduit les dégâts de tout ce qui vous frappe", "Lowers the damage of everything hitting you" },
        [1680] = { "Frappe jusqu'à quatre cibles", "Hits up to four targets" },
        [845] = { "Avec la rage en trop, sur deux cibles", "With the spare rage, on two targets" },
        [7386] = { "Menace : à empiler jusqu'à cinq", "Threat : stack it up to five" },
        [2565] = { "Prépare Vengeance et encaisse mieux", "Sets up Revenge and soaks better" },
        [6572] = { "Dès qu'elle s'allume : beaucoup de menace", "As soon as it lights up : lots of threat" },
        [23922] = { "Gros coup de bouclier, dès qu'il est prêt", "Big shield hit, as soon as it is ready" },
        [19740] = { "Bénédiction : à garder sur vous", "Blessing : keep it on you" },
        [21082] = { "Sceau du croisé : à poser, puis Jugement : la cible prend plus de dégâts sacrés pendant 40 s ; passez ensuite à votre sceau de dégâts", "Seal of the Crusader : cast it, then Judgement : the target takes more holy damage for 40 s ; then switch to your damage seal" },
        [1311649] = { "Sceau de fureur : à garder sur vous en tank, son jugement provoque la cible", "Seal of Fury : keep it on you when tanking, its judgement taunts the target" },
        [20271] = { "Jugement : frappe la cible avec la puissance de votre sceau, qui reste sur vous ; avec le Sceau du croisé, la cible prend plus de dégâts sacrés ; à relancer dès sa recharge", "Judgement : strikes the target with your seal's power, the seal stays on you ; with the Seal of the Crusader, the target takes more holy damage ; cast again when ready" },
        [21084] = { "Sceau de piété : à garder sur vous, vos coups font plus de dégâts sacrés", "Seal of Righteousness : keep it on you, your hits deal extra holy damage" },
        [20375] = { "Sceau d'autorité : à garder sur vous, de gros coups sacrés avec une arme lente ; le meilleur seul ou contre plusieurs", "Seal of Command : keep it on you, big holy hits with a slow weapon ; best alone or against several" },
        [31801] = { "Sceau de vengeance : à garder sur vous en tank, des dégâts sacrés qui s'empilent sur la cible et tiennent la menace", "Seal of Vengeance : keep it on you when tanking, holy damage stacking on the target keeps threat" },
        [53736] = { "Sceau de corruption : à garder sur vous en tank, des dégâts sacrés qui s'empilent sur la cible et tiennent la menace", "Seal of Corruption : keep it on you when tanking, holy damage stacking on the target keeps threat" },
        [879] = { "Contre un mort-vivant ou un démon seulement", "Against an undead or a demon only" },
        [24275] = { "Quand la cible passe sous 20 % de vie", "When the target drops below 20 % health" },
        [26573] = { "Consécration : touche tout ce qui est autour de vous", "Consecration : hits everything around you" },
        [35395] = { "Inquisition (talent) : un coup d'arme sacré, dès qu'il est prêt", "Crusader Strike (talent) : a holy weapon strike, as soon as it is ready" },
        [20473] = { "Horion sacré (talent) : dégâts sacrés à distance, dès qu'il est prêt", "Holy Shock (talent) : ranged holy damage, as soon as it is ready" },
        [31935] = { "Bouclier du vengeur (talent) : rebondit sur plusieurs ennemis et prend leur attention", "Avenger's Shield (talent) : bounces between enemies and grabs their attention" },
        [2812] = { "Contre des morts-vivants ou des démons autour de vous", "Against undead or demons around you" },
        [25780] = { "Fureur vertueuse : plus de menace, à garder active", "Righteous Fury : more threat, keep it active" },
        [465] = { "Aura de dévotion : plus d'armure, à garder active", "Devotion Aura : more armour, keep it active" },
        [20925] = { "Bouclier sacré : bloque et renvoie des dégâts, dès qu'il est prêt", "Holy Shield : blocks and hits back, as soon as it is ready" },
        [13165] = { "Aspect du faucon : à garder actif", "Aspect of the Hawk : keep it active" },
        [1130] = { "Marque : la cible prend plus de dégâts à distance", "Mark : the target takes more ranged damage" },
        [1978] = { "Venin : dégâts dans le temps", "Sting : damage over time" },
        [19434] = { "Gros tir, avant que la cible n'arrive", "Big shot, before the target reaches you" },
        [3044] = { "Tir instantané, en courant ou entre deux tirs", "Instant shot, while moving or between shots" },
        [2643] = { "Touche plusieurs cibles", "Hits several targets" },
        [2973] = { "Au corps à corps, si la cible vous colle", "In melee, if the target sticks to you" },
        [2974] = { "Au corps à corps : la ralentit pour reprendre vos distances", "In melee : slows it so you can get back to range" },
        [13795] = { "Piège : brûle ce qui marche dessus (un piège à la fois)", "Trap : burns what steps on it (one trap at a time)" },
        [1499] = { "Piège : gèle la cible pour reprendre vos distances", "Trap : freezes the target so you can get back to range" },
        [13809] = { "Piège : ralentit tout ce qui passe", "Trap : slows everything that passes" },
        [1495] = { "Au corps à corps, après une esquive de la cible", "In melee, after the target dodges" },
        [13813] = { "Piège à poser au milieu du groupe d'ennemis", "Trap to drop in the middle of the enemies" },
        [1510] = { "Pluie de flèches sur la zone", "Rain of arrows on the area" },
        [1752] = { "Génère les points de combo", "Builds combo points" },
        [5171] = { "Avec 2 points : vous frappez plus vite", "With 2 points : you attack faster" },
        [2098] = { "Avec 5 points : le coup final", "With 5 points : the finishing blow" },
        [13877] = { "Vos coups touchent une cible de plus", "Your hits strike one more target" },
        [1243] = { "Endurance : à garder sur vous", "Fortitude : keep it on you" },
        [588] = { "Feu intérieur : à garder sur vous", "Inner Fire : keep it on you" },
        [17] = { "Bouclier avant d'encaisser", "Shield before taking hits" },
        [589] = { "Mot de l'ombre : Douleur, dégâts dans le temps", "Shadow Word : Pain, damage over time" },
        [8092] = { "Gros dégâts, dès qu'il est prêt", "Big damage, as soon as it is ready" },
        [15407] = { "Canalisé : dégâts et ralentit", "Channelled : damage and slow" },
        [585] = { "Pour finir la cible", "To finish the target" },
        [15237] = { "Touche tout ce qui est autour de vous", "Hits everything around you" },
        [8122] = { "Fait fuir ce qui vous entoure, en urgence", "Sends nearby enemies fleeing, in an emergency" },
        [324] = { "Bouclier de foudre : à garder sur vous", "Lightning Shield : keep it on you" },
        [3599] = { "Totem qui tire tout seul sur la cible", "Totem that shoots the target on its own" },
        [8050] = { "Horion de flammes : dégâts dans le temps", "Flame Shock : damage over time" },
        [17364] = { "Frappe et rend la cible sensible à la nature", "Strikes and makes the target weak to nature" },
        [8042] = { "Instantané, coupe un sort de la cible", "Instant, interrupts the target's spell" },
        [403] = { "Pour finir, avant que la cible n'arrive", "To finish, before the target reaches you" },
        [8190] = { "Totem qui brûle tout ce qui est autour", "Totem that burns everything around" },
        [1535] = { "Totem qui explose autour de lui", "Totem that explodes around itself" },
        [421] = { "Rebondit sur plusieurs cibles", "Bounces between several targets" },
        [168] = { "Armure : à garder sur vous", "Armour : keep it on you" },
        [1459] = { "Intelligence : à garder sur vous", "Intellect : keep it on you" },
        [116] = { "Votre sort principal : dégâts et ralentit", "Your main spell : damage and slow" },
        [2136] = { "Instantané, quand la cible arrive sur vous", "Instant, when the target reaches you" },
        [5143] = { "Pour finir la cible", "To finish the target" },
        [122] = { "Gèle ce qui vous entoure : reculez ensuite", "Freezes what surrounds you : step back afterwards" },
        [1449] = { "Touche tout ce qui est autour de vous", "Hits everything around you" },
        [120] = { "Ralentit tout ce qui est devant vous", "Slows everything in front of you" },
        [10] = { "Pluie de glace sur la zone", "Ice rain on the area" },
        [2120] = { "Flammes au sol sur la zone", "Flames on the ground in the area" },
        [687] = { "Peau ou armure démoniaque : à garder sur vous", "Demon skin or armour : keep it on you" },
        [980] = { "Malédiction : dégâts dans le temps", "Curse : damage over time" },
        [172] = { "Corruption : dégâts dans le temps", "Corruption : damage over time" },
        [348] = { "Immolation : dégâts tout de suite et dans le temps", "Immolate : damage now and over time" },
        [686] = { "Votre sort principal", "Your main spell" },
        [689] = { "Pour finir en reprenant de la vie", "To finish while getting health back" },
        [1949] = { "Brûle tout autour, et vous aussi", "Burns everything around, you included" },
        [5740] = { "Pluie de feu sur la zone", "Rain of fire on the area" },
        [1126] = { "Marque du fauve : à garder sur vous", "Mark of the Wild : keep it on you" },
        [467] = { "Épines : à garder sur vous", "Thorns : keep it on you" },
        [770] = { "Lucioles : moins d'armure pour la cible", "Faerie Fire : less armour for the target" },
        [8921] = { "Éclat lunaire : dégâts dans le temps", "Moonfire : damage over time" },
        [5176] = { "Votre sort principal", "Your main spell" },
        [2912] = { "Gros sort, avant que la cible n'arrive", "Big spell, before the target reaches you" },
        [16914] = { "Ouragan sur la zone", "Hurricane on the area" },
        [99] = { "Réduit les dégâts de tout ce qui vous frappe", "Lowers the damage of everything hitting you" },
        [16857] = { "Lucioles (farouche) : moins d'armure, de la menace", "Faerie Fire (Feral) : less armour, some threat" },
        [6807] = { "Mutiler : votre coup principal", "Maul : your main hit" },
        [779] = { "Balayage : touche tout ce qui est devant", "Swipe : hits everything in front" },
    }
    local function Pourquoi(id)
        local p = POURQUOI[id]
        return p and T(p[1], p[2]) or nil
    end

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

    local etat = { mode = nil, liste = {}, fait = {}, lance = {} }
    local cdBase = {} -- [nom] = recharge de base en secondes (lue hors combat)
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
    -- ---------------------------------------------------------------------
    -- Votre propre cycle : par classe et par mode, enregistre en lancant vos
    -- sorts dans l'ordre voulu, ou importe depuis un code partage (site,
    -- GitHub, un ami). Il remplace le cycle conseille quand vous le choisissez.
    -- Format du code (une ligne) :
    --   AURACORE1:CLASSE:mode=id,+id,id;mode=...
    -- « + » devant un id : a garder sur vous (aura, sceau, armure).
    -- ---------------------------------------------------------------------
    C.MODES = { "degats", "degatsMulti", "tank", "tankMulti" }
    function C.Persos()
        local r = C.Reglages()
        r.persos = type(r.persos) == "table" and r.persos or {}
        local cl = Classe() or "?"
        r.persos[cl] = type(r.persos[cl]) == "table" and r.persos[cl] or {}
        return r.persos[cl]
    end
    function C.Perso(mode)
        local t = C.Persos()
        t[mode] = type(t[mode]) == "table" and t[mode] or {}
        return t[mode]
    end
    function C.Exporter()
        local morceaux = {}
        for _, m in ipairs(C.MODES) do
            local ids = {}
            for _, e in ipairs(C.Perso(m)) do table.insert(ids, (e.entretien and "+" or "") .. tostring(e.id)) end
            if #ids > 0 then table.insert(morceaux, m .. "=" .. table.concat(ids, ",")) end
        end
        if #morceaux == 0 then return "" end
        return "AURACORE1:" .. (Classe() or "?") .. ":" .. table.concat(morceaux, ";")
    end
    -- Rend vrai, ou faux et la raison.
    function C.Importer(code)
        code = type(code) == "string" and code:gsub("%s", "") or ""
        local classe, corps = code:match("^AURACORE1:(%u+):(.+)$")
        if not classe then return false, T("Ce n'est pas un code de cycle AuraCore.", "This is not an AuraCore cycle code.") end
        if classe ~= Classe() then return false, T("Ce cycle est pour une autre classe.", "This cycle is for another class.") end
        local lu = {}
        for bloc in corps:gmatch("[^;]+") do
            local m, liste = bloc:match("^(%a+)=(.+)$")
            local valide = false
            for _, x in ipairs(C.MODES) do if x == m then valide = true end end
            if valide then
                local t = {}
                for e in liste:gmatch("[^,]+") do
                    local plus, id = e:match("^(%+?)(%d+)$")
                    id = tonumber(id)
                    if id and id > 0 and id < 10000000 then table.insert(t, { id = id, entretien = plus == "+" or nil }) end
                    if #t >= 12 then break end
                end
                if #t > 0 then lu[m] = t end
            end
        end
        if not next(lu) then return false, T("Aucun sort lisible dans ce code.", "No readable spell in this code.") end
        local persos = C.Persos()
        for m, t in pairs(lu) do persos[m] = t end
        -- Importer range le cycle ; le suivre reste le choix du joueur (la
        -- case « Utiliser mon cycle a la place du conseille »).
        return true
    end
    -- Le cycle conseille de ce mode, recopie dans le votre pour le retoucher.
    local ListeConseillee -- plus bas
    function C.CopierConseille(mode)
        local t = {}
        for _, e in ipairs(ListeConseillee(mode)) do
            e = type(e) == "table" and e or { id = e }
            local id = e.id
            if e.choix then for _, x in ipairs(e.choix) do if Connu(x) then id = x break end end end
            if id and Connu(id) then table.insert(t, { id = id, entretien = e.r == "soi" or nil }) end
        end
        C.Persos()[mode] = t
    end
    -- Enregistrement : chaque sort lance s'ajoute, dans l'ordre.
    -- Rien ne se perd sans retour : un enregistrement termine sans aucun
    -- sort rend le cycle d'avant ; un cycle efface se retablit (meme bouton)
    -- tant que rien d'autre n'a ete pose pour ce mode.
    C.enregistre = nil
    local avantEnregistrement, efface = nil, {}
    function C.Enregistrer(mode)
        avantEnregistrement = { mode = mode, liste = C.Persos()[mode] }
        C.enregistre = mode
        C.Persos()[mode] = {}
    end
    function C.Terminer()
        local a = avantEnregistrement
        avantEnregistrement = nil
        if a and C.enregistre == a.mode and #C.Perso(a.mode) == 0 and type(a.liste) == "table" then
            C.Persos()[a.mode] = a.liste
        end
        C.enregistre = nil
    end
    function C.Effacer(mode)
        C.Terminer()
        if #C.Perso(mode) > 0 then efface[mode] = C.Persos()[mode] end
        C.Persos()[mode] = {}
    end
    function C.PeutRetablir(mode)
        return type(efface[mode]) == "table" and #C.Perso(mode) == 0 and C.enregistre ~= mode
    end
    function C.Retablir(mode)
        if not C.PeutRetablir(mode) then return end
        C.Persos()[mode] = efface[mode]
        efface[mode] = nil
    end

    -- Une cible ou plusieurs : en combat, le changement ne compte qu'apres
    -- 3 secondes stables (la barre ne saute pas d'un mode a l'autre).
    local multiFige = { valeur = false, candidat = nil, depuis = 0 }
    local function Multi()
        local r = C.Reglages()
        if r.cibles == "multi" then return true end
        if r.cibles ~= "auto" then return false end
        local v = NombreDEnnemis() >= 3
        if not InCombatLockdown() then multiFige.valeur, multiFige.candidat = v, nil return v end
        if v == multiFige.valeur then multiFige.candidat = nil return v end
        if multiFige.candidat ~= v then multiFige.candidat, multiFige.depuis = v, GetTime() end
        if GetTime() - multiFige.depuis >= 3 then multiFige.valeur, multiFige.candidat = v, nil end
        return multiFige.valeur
    end
    local Specialisation -- plus bas
    ListeConseillee = function(mode)
        local role = (mode == "tank" or mode == "tankMulti") and "tank" or "degats"
        local spec = Specialisation(role)
        if not spec then return {} end
        if mode == "degatsMulti" or mode == "tankMulti" then return spec.multi or spec.mono or {} end
        return spec.mono or {}
    end
    local function Mode()
        local r = C.Reglages()
        local role = r.role == "auto" and roleHors or r.role
        local multi = Multi()
        local spec = Specialisation(role)
        local tank = spec and spec.role == "tank"
        local mode = tank and (multi and "tankMulti" or "tank") or (multi and "degatsMulti" or "degats")
        -- Votre cycle, s'il existe pour ce mode et que vous l'avez choisi.
        if r.persoActif then
            local perso = C.Perso(mode)
            if #perso > 0 then return mode, { [mode] = perso, perso = true } end
        end
        return mode, { [mode] = ListeConseillee(mode) }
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
        b:SetFrameStrata("LOW") -- sous toutes les fenetres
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
            b.glisse = true
            b:StartMoving()
        end
        b.poignee:SetScript("OnDragStart", Debut)
        b:SetScript("OnDragStart", Debut)
        local function Fin()
            b:StopMovingOrSizing()
            b.glisse, b.sig = nil, nil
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
            GameTooltip:SetText(Signe() .. "|cffffd100 : " .. T("Cycle de sorts", "Spell cycle") .. "|r  |cffff8800(" .. T("bêta", "beta") .. ")|r")
            GameTooltip:AddLine(T("Un ordre conseillé, des estimations : AuraCore ne lance rien à votre place.", "An advised order, estimates : AuraCore never casts anything for you."), 0.7, 0.7, 0.7, true)
            GameTooltip:AddLine(T("Glisser pour déplacer.", "Drag to move."), 1, 1, 1)
            GameTooltip:Show()
        end)
        b.poignee:SetScript("OnLeave", function() GameTooltip:Hide() end)
        local S = NS.suite or _G.CoreSuite
        if S and S.Ancrable then pcall(S.Ancrable, "AuraCoreCycle", b, "AuraCore : " .. T("Cycle de sorts", "Spell cycle")) end
        b.icones = {}
        -- Sous les icones : le prochain sort et pourquoi, en clair.
        b.conseil = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.conseil:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 4, -14)
        b.conseil:SetShadowColor(0, 0, 0, 1)
        b.conseil:SetWordWrap(false)
        -- Une ligne bornee : une raison trop longue est coupee, jamais
        -- etiree loin de la barre.
        b.conseil:SetWidth(360)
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
            if self.pourquoi then GameTooltip:AddLine(self.pourquoi, 1, 0.82, 0, true) end
            local e = self.etat
            GameTooltip:AddLine(Signe() .. " : " .. (self.prochain and T("le prochain à lancer", "the next one to cast")
                or e == "fait" and T("déjà en place (sur vous ou sur la cible) : à remettre quand il tombe", "already in place (on you or the target) : recast when it drops")
                or e == "recharge" and T("en recharge : il se rallume quand il est prêt", "on cooldown : it lights up again when ready")
                or e == "attente" and T("pas utile maintenant (cible, vie de la cible, ressources)", "not useful right now (target, target health, resources)")
                or T("prêt, après ceux de gauche", "ready, after those on the left")), 0.85, 0.85, 0.85, true)
            GameTooltip:AddLine(T("Lisez de gauche à droite : le premier sort en couleur, cerclé d'or, est le prochain. Une estimation : AuraCore ne lance rien à votre place.",
                "Read from left to right : the first coloured spell, ringed in gold, is the next. An estimate : AuraCore never casts anything for you."), 0.6, 0.6, 0.6, true)
            GameTooltip:AddLine(T("Glisser pour déplacer le cycle.", "Drag to move the cycle."), 0.6, 0.6, 0.6, true)
            GameTooltip:Show()
        end)
        f:SetScript("OnLeave", function() GameTooltip:Hide() end)
        b.icones[i] = f
        return f
    end

    -- Les entretiens deja actifs sur vous : lus quand le jeu le permet ;
    -- un entretien lance compte comme actif jusqu'a la fin du combat.
    local actifs = {}
    local auraIds = {} -- [nom] = identifiant de l'aura vue sur vous
    local function Actif(nom)
        if not nom then return false end
        -- Comme l'anneau : les buffs du personnage, un par un. Un nom cache
        -- (en combat) ne dit rien : on garde ce qu'on savait.
        local trouve = nil
        local CU = _G.C_UnitAuras
        if CU and CU.GetAuraDataByIndex then
            local lisible = true
            trouve = false
            for i = 1, 40 do
                local ok, a = pcall(CU.GetAuraDataByIndex, "player", i, "HELPFUL")
                -- Un echec de lecture ne dit rien : surtout ne pas conclure « absent ».
                if not ok then lisible = false break end
                if not a then break end
                if Secret(a.name) then lisible = false
                -- Le meme buff sous une autre forme compte aussi (Benediction de
                -- puissance superieure pour Benediction de puissance).
                elseif a.name == nom or (type(a.name) == "string" and a.name:find(nom, 1, true)) then
                    trouve = true
                    if a.auraInstanceID and not Secret(a.auraInstanceID) then auraIds[nom] = a.auraInstanceID end
                    break
                end
            end
            if not trouve and not lisible then trouve = nil end
        elseif _G.UnitBuff then
            trouve = false
            for i = 1, 40 do
                local okB, n = pcall(_G.UnitBuff, "player", i)
                if not okB or Secret(n) then trouve = nil break end
                if not n then break end
                if n == nom or (type(n) == "string" and n:find(nom, 1, true)) then trouve = true break end
            end
        end
        if trouve ~= nil then actifs[nom] = trouve or nil end
        return actifs[nom] == true
    end
    C.Actif = Actif
    function C.OublierActifs() actifs = {} end
    -- Un sort qui ne touche qu'un type de creature (Exorcisme, Colere divine :
    -- morts-vivants et demons) ne se propose que contre ce type. La
    -- description du sort dit les types vises, le jeu dit celui de la cible :
    -- valable pour toutes les classes et toutes les langues du jeu.
    local TYPES_VISES = {
        { "mort-vivant", "morts-vivants", "undead", "untot", "no-muerto", "no muerto", "non mort", "нежит", "亡灵" },
        { "démon", "demon", "dämon", "demonio", "демон", "恶魔" },
    }
    local descriptions = {}
    local function TypesDuSort(id)
        if descriptions[id] == nil then
            local d
            if _G.C_Spell and _G.C_Spell.GetSpellDescription then d = Lire(_G.C_Spell.GetSpellDescription, id) end
            if (type(d) ~= "string" or d == "") and _G.GetSpellDescription then d = Lire(_G.GetSpellDescription, id) end
            if type(d) ~= "string" or Secret(d) or d == "" then return nil end
            d = d:lower()
            local vises = {}
            for g, mots in ipairs(TYPES_VISES) do
                for _, m in ipairs(mots) do
                    if d:find(m, 1, true) then vises[g] = true break end
                end
            end
            descriptions[id] = next(vises) and vises or false
        end
        return descriptions[id] or nil
    end
    local function PourCetteCible(id)
        local vises = TypesDuSort(id)
        if not vises then return true end
        if not UnitExists("target") then return true end
        local t = Lire(UnitCreatureType, "target")
        if type(t) ~= "string" or Secret(t) or t == "" then return true end
        t = t:lower()
        for g, mots in ipairs(TYPES_VISES) do
            for _, m in ipairs(mots) do
                if t:find(m, 1, true) then return vises[g] == true end
            end
        end
        -- Bete, humanoide, elementaire... : le sort ne la touche pas.
        return false
    end

    -- Le type de la cible, parmi ceux que des sorts visent (1 morts-vivants,
    -- 2 demons), sinon nil.
    local function GroupeCible()
        if not UnitExists("target") then return nil end
        local t = Lire(UnitCreatureType, "target")
        if type(t) ~= "string" or Secret(t) or t == "" then return nil end
        t = t:lower()
        for g, mots in ipairs(TYPES_VISES) do
            for _, m in ipairs(mots) do if t:find(m, 1, true) then return g end end
        end
        return nil
    end
    local SortsContreLeType -- plus bas : les sorts de degats du grimoire qui visent un type
    local SortsDesTalents -- plus bas : les sorts actifs appris par les talents
    local AuCac -- plus bas : la cible est-elle au corps a corps ?

    -- -----------------------------------------------------------------------
    -- Le moteur du cycle
    -- -----------------------------------------------------------------------
    -- Une liste de priorites par classe et specialisation (PRIO), lue de
    -- gauche a droite : le prochain sort est le premier qui est a la fois
    -- pertinent (sa regle) et pret (sa recharge). Chaque sort garde sa place
    -- pendant tout le combat ; seul son etat change.
    -- Ce que l'add-on sait, et comment :
    --   recharge : lue au jeu quand il la montre ; sinon le dernier lancer et
    --              la vraie recharge apprise (talents compris) ;
    --   sur vous  : le sceau lu hors combat, suivi par ses identifiants
    --              d'aura (le jeu dit toujours quelle aura disparait) ;
    --   sur la cible : le dernier lancer et la duree du sort ;
    --   execution, ressources : ce que le jeu laisse lire (sort utilisable,
    --              vie de la cible, points de combo), sinon en attente.
    local cdReel = {}       -- [nom] = vraie recharge apprise (secondes)
    local attendAura        -- { nom, t } : le sort qui vient de partir
    local surCible = {}     -- [nom] = { t, guid }
    local CibleJugee        -- plus bas
    local function MoiPret(nom)
        return actifs[nom] == true
    end
    -- Specialisation : l'onglet de talents le plus rempli, parmi ceux du role.
    Specialisation = function(role)
        local def = PRIO[Classe() or ""]
        if not def then return nil end
        local points = {}
        -- Forever : les arbres du jeu par C_Traits (points depenses par arbre).
        pcall(function()
            local CT, CC = _G.C_Traits, _G.C_ClassTalents
            local config = CC and CC.GetActiveConfigID and CC.GetActiveConfigID()
            local info = config and CT and CT.GetConfigInfo and CT.GetConfigInfo(config)
            local arbre = type(info) == "table" and type(info.treeIDs) == "table" and info.treeIDs[1]
            local groupes = arbre and CT.GetGroupDisplayInfoByTreeID and CT.GetGroupDisplayInfoByTreeID(arbre)
            if type(groupes) ~= "table" or not CT.GetGroupCurrencyInfo then return end
            local ids, rang = {}, {}
            for i, g in ipairs(groupes) do if g.groupID then ids[#ids + 1] = g.groupID rang[g.groupID] = #ids end end
            local m = CT.GetGroupCurrencyInfo(config, ids)
            for _, gi in ipairs(type(m) == "table" and m or {}) do
                local c = type(gi.currencyInfos) == "table" and gi.currencyInfos[1]
                local k = rang[gi.traitNodeGroupID]
                if k and c and type(c.spent) == "number" and not Secret(c.spent) then points[k] = c.spent end
            end
        end)
        if not next(points) and _G.GetTalentTabInfo then
            for i = 1, 3 do
                local r = { pcall(_G.GetTalentTabInfo, i) }
                if r[1] then
                    local p = type(r[2]) == "number" and r[6] or r[4]
                    if type(p) == "number" and not Secret(p) then points[i] = p end
                end
            end
        end
        -- La forme du druide decide d'abord (chat, ours, selenien).
        local forme = _G.GetShapeshiftFormID and Lire(_G.GetShapeshiftFormID) or 0
        for _, s in ipairs(def) do
            if s.formes and s.role == role then
                for _, f in ipairs(s.formes) do if f == (forme or 0) then return s end end
            end
        end
        local choisie, meilleur
        for _, s in ipairs(def) do
            if s.role == role then
                local p = points[s.onglet] or 0
                if not choisie or p > meilleur then choisie, meilleur = s, p end
            end
        end
        if not choisie and role ~= "degats" then return Specialisation("degats") end
        return choisie
    end
    C.Specialisation = function() local r = C.Reglages() return Specialisation(r.role == "auto" and roleHors or r.role) end
    local function Entree(e)
        if type(e) ~= "table" then return { id = e } end
        return e
    end
    -- Le sceau (ou tout ce qui s'exclut) : celui deja sur vous, sinon le
    -- premier connu de la liste.
    local function Choisir(e)
        if not e.choix then return e.id end
        for _, id in ipairs(e.choix) do
            local nom = InfoSort(id)
            if nom and Connu(id) and Actif(nom) then return id end
        end
        for _, id in ipairs(e.choix) do if Connu(id) then return id end end
        return e.choix[#e.choix]
    end
    local exclusifs = {} -- [nom] = groupe (les sceaux : un seul a la fois)

    function C.Relire()
        local mode, cycles = Mode()
        if mode ~= etat.mode then etat.mode = mode end
        local liste, vus = {}, {}
        local perso = cycles ~= nil and cycles.perso
        for _, brut in ipairs((cycles and cycles[mode]) or {}) do
            local e = Entree(brut)
            local id = Choisir(e)
            local regle = e.r
            -- Votre cycle : « + » = a garder sur vous.
            if perso and e.entretien then regle = "soi" end
            local nom, icone = InfoSort(id)
            if nom and Connu(id) and not vus[nom] then
                vus[nom] = true
                if e.choix and regle == "soi" then
                    local groupe = {}
                    for _, x in ipairs(e.choix) do local n = InfoSort(x) if n then groupe[n] = true end end
                    for n in pairs(groupe) do exclusifs[n] = groupe end
                end
                if _G.GetSpellBaseCooldown and not InCombatLockdown() and not cdBase[nom] then
                    local ms = Lire(_G.GetSpellBaseCooldown, id)
                    if type(ms) == "number" then cdBase[nom] = ms / 1000 end
                end
                local generique = (regle == "soi" and T("À garder sur vous", "Keep it on you"))
                    or (regle == "cible" and T("À garder sur la cible : à remettre quand il tombe", "Keep it on the target : recast when it drops"))
                    or (regle == "temps" and T("À reposer quand il disparaît", "Recast when it ends"))
                    or (regle == "execute" and T("Quand la cible passe sous 20 % de vie", "When the target drops below 20 % health"))
                    or (e.combo and string.format(T("Avec %d points de combo", "With %d combo points"), e.combo))
                    or T("Dès qu'il est prêt", "As soon as it is ready")
                table.insert(liste, { id = id, nom = nom, icone = icone, cle = nom, regle = regle, portee = e.portee,
                    duree = e.duree, combo = e.combo, croise = e.croise, pourquoi = Pourquoi(id) or generique })
            end
        end
        -- Les sorts de votre grimoire faits pour un type de creature (Exorcisme,
        -- Colere divine) : apres ce que vous gardez sur vous, et seulement
        -- pertinents contre ce type.
        if SortsContreLeType then
            local apres = 0
            for i, x in ipairs(liste) do if x.regle == "soi" then apres = i end end
            for _, sp in ipairs(SortsContreLeType()) do
                local nom, icone = InfoSort(sp.id)
                if nom and not vus[nom] and GroupeCible() and sp.vises[GroupeCible()] then
                    vus[nom] = true
                    apres = apres + 1
                    table.insert(liste, apres, { id = sp.id, nom = nom, icone = icone, cle = nom, regle = "type",
                        pourquoi = Pourquoi(sp.id) or T("Fait pour ce type de créature : plus de dégâts contre elle", "Made for this creature type : more damage against it") })
                end
            end
        end
        -- Les sorts actifs de vos talents : tous, des qu'ils sont prets,
        -- juste apres ce que vous gardez sur vous ou sur la cible (sauf vos
        -- protections, qui ont leur rangee, et les sorts de soin).
        if SortsDesTalents and not perso then
            local apres = 0
            for i, x in ipairs(liste) do
                if x.regle == "soi" or x.regle == "cible" then apres = i else break end
            end
            for _, id in ipairs(SortsDesTalents()) do
                local nom, icone = InfoSort(id)
                if nom and not vus[nom] then
                    vus[nom] = true
                    apres = apres + 1
                    table.insert(liste, apres, { id = id, nom = nom, icone = icone, cle = nom,
                        pourquoi = Pourquoi(id) or T("Talent : dès qu'il est prêt", "Talent : as soon as it is ready") })
                end
            end
        end
        -- Le Sceau du croise et les sceaux de degats : un seul a la fois.
        local croise
        for _, x in ipairs(liste) do if x.croise then croise = x.nom end end
        if croise then
            local famille = { [croise] = true }
            for _, x in ipairs(liste) do
                if x.regle == "soi" and exclusifs[x.nom] then for n in pairs(exclusifs[x.nom]) do famille[n] = true end end
            end
            for n in pairs(famille) do exclusifs[n] = famille end
        end
        for _, x in ipairs(liste) do
            if x.regle == "type" then x.vise = true end
            if x.regle == "soi" then Actif(x.nom) end
        end
        etat.liste = liste
    end

    -- Ce que le jeu laisse lire de la cible.
    local function GuidCible() return UnitExists("target") and Lire(UnitGUID, "target") or nil end
    local function VieCible()
        if not UnitExists("target") then return nil end
        local v, m = Lire(UnitHealth, "target"), Lire(UnitHealthMax, "target")
        if type(v) == "number" and type(m) == "number" and m > 0 then return v / m end
        return nil
    end
    local function Combo()
        local n = _G.GetComboPoints and Lire(_G.GetComboPoints, "player", "target")
        if type(n) ~= "number" and _G.UnitPower then n = Lire(_G.UnitPower, "player", 4) end
        return type(n) == "number" and n or nil
    end
    -- Utilisable : vrai, faux (et pourquoi), ou nil (le jeu ne dit rien).
    local function Utilisable(x)
        local f = _G.C_Spell and _G.C_Spell.IsSpellUsable or _G.IsUsableSpell
        if not f then return nil end
        local ok, u, sansRessource = pcall(f, x.nom)
        if not ok or Secret(u) or Secret(sansRessource) or u == nil then return nil end
        return u and true or false, sansRessource and true or false
    end
    -- La recharge qui reste (secondes), le temps global ignore.
    local function Recharge(x, maintenant)
        if _G.C_Spell and _G.C_Spell.GetSpellCooldown then
            local ok, i = pcall(_G.C_Spell.GetSpellCooldown, x.nom)
            if ok and type(i) == "table" then
                local d, s = i.duration, i.startTime
                if type(d) == "number" and type(s) == "number" and not Secret(d) and not Secret(s) then
                    if s == 0 or d <= 1.5 then return 0 end
                    cdReel[x.nom] = d
                    return math.max(0, s + d - maintenant), s, d
                end
            end
        end
        local l = etat.lance[x.nom]
        local c = cdReel[x.nom] or cdBase[x.nom]
        if l and c and c > 1.5 and maintenant < l + c then return l + c - maintenant, l, c end
        return 0
    end
    -- La cible porte le jugement du croise (le votre ou celui d'un autre
    -- paladin) : lu sur elle quand le jeu le permet, sinon votre dernier
    -- Jugement sous le Sceau du croise (40 s sur Forever).
    local DUREE_CROISE = 40
    CibleJugee = function(maintenant)
        local nom = InfoSort(21183)
        local CU = _G.C_UnitAuras
        if nom and CU and CU.GetAuraDataByIndex then
            local lisible = true
            for i = 1, 40 do
                local ok, a = pcall(CU.GetAuraDataByIndex, "target", i, "HARMFUL")
                if not ok then lisible = false break end
                if not a then break end
                if Secret(a.name) then lisible = false
                elseif a.name == nom then return true end
            end
            if lisible then return false end
        end
        local s = surCible.__croise
        return s ~= nil and s.guid == GuidCible() and maintenant < s.t + DUREE_CROISE - 1.5
    end
    -- L'etat d'un sort : "pret", "recharge", "fait" (deja sur vous ou sur la
    -- cible), "attente" (sa regle n'est pas remplie, ou le jeu ne le permet
    -- pas encore) ; plus le temps qui reste quand on le connait.
    local function EtatDe(x, maintenant)
        local regle = x.regle
        if x.croise then
            -- Seulement contre une cible a frapper qui n'a pas encore le
            -- jugement du croise ; deja pose sur vous : au Jugement.
            if not (UnitExists("target") and Lire(UnitCanAttack, "player", "target")) then return "attente" end
            if CibleJugee(maintenant) or MoiPret(x.nom) then return "fait" end
        elseif regle == "soi" then
            if MoiPret(x.nom) then return "fait" end
        elseif regle == "cible" or regle == "temps" then
            local s = surCible[x.nom]
            local duree = x.duree or 12
            if s and (regle == "temps" or s.guid == GuidCible()) and maintenant < s.t + duree - 1.5 then
                return "fait", s.t + duree - maintenant, s.t, duree
            end
        elseif regle == "type" then
            -- Contre un mort-vivant ou un demon seulement (ce que la
            -- description du sort precise, si le jeu la donne).
            local g = GroupeCible()
            local vises = TypesDuSort(x.id)
            if not g or (vises and not vises[g]) then return "attente" end
        elseif regle == "execute" then
            local u = Utilisable(x)
            local v = VieCible()
            if u == false or (u == nil and not (v and v < 0.2)) then return "attente" end
        end
        if x.combo then
            local n = Combo()
            if not n or n < x.combo then return "attente" end
        end
        if x.portee and AuCac then
            local colle = AuCac()
            if colle ~= nil and ((x.portee == "cac") ~= colle) then return "attente" end
        end
        local reste, debut, duree = Recharge(x, maintenant)
        if reste > 0.25 then return "recharge", reste, debut, duree end
        -- Le jeu dit qu'il ne peut pas partir (ressource, riposte, vengeance) :
        -- en attente, il se rallumera de lui-meme.
        if Utilisable(x) == false then return "attente" end
        return "pret"
    end
    -- Les recharges defensives de chaque classe (rang 1), sur une rangee
    -- au-dessus du cycle : la ou vous regardez, avec leur recharge.
    local DEFENSIFS = {
        WARRIOR = { 871, 12975, 20230, 5246 },
        PALADIN = { 498, 642, 633, 1022, 853 },
        HUNTER = { 5384, 19263, 781 },
        ROGUE = { 5277, 1856, 2983, 1776 },
        PRIEST = { 17, 13908, 586, 8122 },
        SHAMAN = { 5730, 8177, 2484 },
        MAGE = { 11958, 11426, 1463, 122, 1953 },
        WARLOCK = { 6229, 6789, 5484 },
        DRUID = { 22812, 22842, 16689, 1850 },
    }
    -- Les sorts raciaux qui ont une recharge (connus seulement : chacun ne
    -- voit que ceux de sa race) : Forme de pierre, Ombrefuite, Volonte des
    -- Reprouves, Choc martial, Fureur sanguinaire, Berserker, Artiste de
    -- l'evasion, Perception.
    local RACIAUX = { 20594, 20580, 7744, 20549, 20572, 26297, 20554, 26296, 20589, 20600 }
    -- Au-dela de la liste : tout sort actif du grimoire (talents compris)
    -- qui protege, se reconnait a sa description (degats subis reduits,
    -- insensible, absorbe) et a une vraie recharge. Valable pour toutes
    -- les classes et toutes les langues du jeu.
    local MOTS_DEFENSIFS = {
        "dégâts subis", "insensible", "immunis", "invulnérab", "absorb",
        "damage taken", "immune", "invulnerab",
        "erlittenen schaden", "erleidet", "immun",
        "daño recibido", "inmune", "danni subiti", "assorb",
        "получаем", "неуязвим", "поглощ", "受到的伤害", "免疫", "吸收",
    }
    local scanDefensifs
    local function Texte(id)
        local d
        if _G.C_Spell and _G.C_Spell.GetSpellDescription then d = Lire(_G.C_Spell.GetSpellDescription, id) end
        if (not d or d == "") and _G.GetSpellDescription then d = Lire(_G.GetSpellDescription, id) end
        if type(d) ~= "string" or Secret(d) then return nil end
        return d:lower()
    end
    local function Protege(id)
        local d = Texte(id)
        if not d or d == "" then return false end
        for _, m in ipairs(MOTS_DEFENSIFS) do
            if d:find(m, 1, true) then return true end
        end
        return false
    end
    local function RechargeDeBase(id)
        if not _G.GetSpellBaseCooldown then return nil end
        local ms = Lire(_G.GetSpellBaseCooldown, id)
        return type(ms) == "number" and not Secret(ms) and ms or nil
    end
    local function SortsDuGrimoire()
        local ids = {}
        local livre = _G.C_SpellBook
        if livre and livre.GetNumSpellBookSkillLines and livre.GetSpellBookSkillLineInfo and livre.GetSpellBookItemInfo then
            local banque = _G.Enum and _G.Enum.SpellBookSpellBank and _G.Enum.SpellBookSpellBank.Player or 0
            local n = Lire(livre.GetNumSpellBookSkillLines) or 0
            for l = 1, n do
                local info = Lire(livre.GetSpellBookSkillLineInfo, l)
                if type(info) == "table" and not info.shouldHide and not info.offSpecID then
                    for k = (info.itemIndexOffset or 0) + 1, (info.itemIndexOffset or 0) + (info.numSpellBookItems or 0) do
                        local it = Lire(livre.GetSpellBookItemInfo, k, banque)
                        if type(it) == "table" and it.spellID and not it.isPassive and not it.isOffSpec then
                            table.insert(ids, it.spellID)
                        end
                    end
                end
            end
            if #ids > 0 then return ids end
        end
        if _G.GetNumSpellTabs and _G.GetSpellTabInfo and _G.GetSpellBookItemInfo then
            for t = 1, (Lire(_G.GetNumSpellTabs) or 0) do
                local _, _, debut, nombre = Lire(_G.GetSpellTabInfo, t)
                for k = (debut or 0) + 1, (debut or 0) + (nombre or 0) do
                    local genre, id = Lire(_G.GetSpellBookItemInfo, k, "spell")
                    local passif = _G.IsPassiveSpell and Lire(_G.IsPassiveSpell, k, "spell")
                    if (genre == "SPELL" or genre == 1) and id and not passif then table.insert(ids, id) end
                end
            end
        end
        return ids
    end
    -- Relu hors combat seulement (le jeu cache les textes en combat).
    local function ScannerDefensifs()
        if InCombatLockdown() then return end
        local trouves = {}
        for _, id in ipairs(SortsDuGrimoire()) do
            local aide = true
            if _G.C_Spell and _G.C_Spell.IsSpellHelpful then
                local h = Lire(_G.C_Spell.IsSpellHelpful, id)
                local m = _G.C_Spell.IsSpellHarmful and Lire(_G.C_Spell.IsSpellHarmful, id)
                if m and not h then aide = false end
            end
            local cd = RechargeDeBase(id)
            -- Une vraie recharge (30 s et plus) : pas les auras ni les benedictions.
            if aide and (cd == nil or cd >= 30000) and Protege(id) then table.insert(trouves, id) end
        end
        scanDefensifs = trouves
    end
    -- Les sorts de degats du grimoire qui visent un type de creature (la
    -- description dit le type et des degats) : releves hors combat, gardes.
    local MOTS_DEGATS = { "dégâts", "damage", "schaden", "daño", "danni", "урон", "伤害" }
    local typesGrimoire
    -- Les sorts connus d'avance (valables meme si le jeu n'a pas encore donne
    -- leur description) : Exorcisme et Colere divine contre morts-vivants et
    -- demons.
    local CONTRE_TYPES = { PALADIN = { 879, 2812 } }
    SortsContreLeType = function()
        if typesGrimoire then return typesGrimoire end
        local t, vus = {}, {}
        for _, id in ipairs(CONTRE_TYPES[Classe() or ""] or {}) do
            if Connu(id) then
                table.insert(t, { id = id, vises = { true, true } })
                local nom = InfoSort(id)
                if nom then vus[nom] = true end
            end
        end
        if InCombatLockdown() then return t end
        local complet = true
        for _, id in ipairs(SortsDuGrimoire()) do
            local d = Texte(id)
            if not d or d == "" then complet = false end
            local vises = d and TypesDuSort(id)
            local nom = InfoSort(id)
            if vises and not (nom and vus[nom]) then
                local degats = false
                for _, m in ipairs(MOTS_DEGATS) do if d:find(m, 1, true) then degats = true break end end
                if degats then table.insert(t, { id = id, vises = vises }) if nom then vus[nom] = true end end
            end
        end
        -- Garde seulement une lecture complete (le jeu charge les textes peu a peu).
        if complet then typesGrimoire = t end
        return t
    end
    C.ScannerDefensifs = function() scanDefensifs = nil typesGrimoire = nil end
    local function Defensifs()
        local liste, vus = {}, {}
        local function Ajouter(id)
            local nom, icone = InfoSort(id)
            if nom and not vus[nom] and Connu(id) then
                vus[nom] = true
                table.insert(liste, { id = id, nom = nom, icone = icone })
            end
        end
        for _, id in ipairs(DEFENSIFS[Classe() or ""] or {}) do Ajouter(id) end
        for _, id in ipairs(RACIAUX) do Ajouter(id) end
        if not scanDefensifs then pcall(ScannerDefensifs) end
        for _, id in ipairs(scanDefensifs or {}) do Ajouter(id) end
        return liste
    end
    -- La cible au corps a corps : un coup de melee connu est a portee (vrai),
    -- ou pas (faux) ; nil quand le jeu ne dit rien (alors on ne trie pas).
    local MELEE = { 2973, 1495, 2974 }
    AuCac = function()
        if not UnitExists("target") then return nil end
        local f = (_G.C_Spell and _G.C_Spell.IsSpellInRange) or _G.IsSpellInRange
        if not f then return nil end
        for _, id in ipairs(MELEE) do
            local nom = Connu(id) and InfoSort(id)
            if nom then
                local ok, r = pcall(f, nom, "target")
                if ok and r ~= nil and not Secret(r) then return r == true or r == 1 end
            end
        end
        return nil
    end
    -- Les sorts actifs appris par les talents (lus hors combat, gardes) : ni
    -- passifs, ni soins ou aides, ni vos protections.
    local talentsLus
    SortsDesTalents = function()
        if talentsLus or InCombatLockdown() then return talentsLus or {} end
        local t, vus = {}, {}
        local CT, TR = _G.C_ClassTalents, _G.C_Traits
        local config = CT and CT.GetActiveConfigID and Lire(CT.GetActiveConfigID)
        local info = config and TR and TR.GetConfigInfo and Lire(TR.GetConfigInfo, config)
        if type(info) ~= "table" then return t end
        local protections = {}
        for _, d in ipairs(Defensifs()) do protections[d.nom] = true end
        for _, arbre in ipairs(info.treeIDs or {}) do
            for _, noeud in ipairs(Lire(TR.GetTreeNodes, arbre) or {}) do
                local n = Lire(TR.GetNodeInfo, config, noeud)
                local entree = type(n) == "table" and (n.activeRank or 0) > 0 and n.activeEntry and n.activeEntry.entryID
                local e = entree and Lire(TR.GetEntryInfo, config, entree)
                local def = type(e) == "table" and e.definitionID and Lire(TR.GetDefinitionInfo, e.definitionID)
                local id = type(def) == "table" and (def.spellID or def.overriddenSpellID)
                if id and not vus[id] then
                    vus[id] = true
                    local passif = (_G.C_Spell and _G.C_Spell.IsSpellPassive and Lire(_G.C_Spell.IsSpellPassive, id))
                        or (_G.IsPassiveSpell and Lire(_G.IsPassiveSpell, id))
                    local aide = _G.C_Spell and _G.C_Spell.IsSpellHelpful and Lire(_G.C_Spell.IsSpellHelpful, id)
                    local nom = InfoSort(id)
                    if nom and not passif and not aide and not protections[nom] and Connu(id) then table.insert(t, id) end
                end
            end
        end
        talentsLus = t
        return t
    end
    local scannerAvant = C.ScannerDefensifs
    C.ScannerDefensifs = function() talentsLus = nil if scannerAvant then scannerAvant() end end

    -- La recharge d'un sort, comme les durees de l'anneau : le chiffre seul
    -- (sans unite), dans la meme petite police, a la place choisie dans les
    -- reglages de l'anneau (dans l'icone, dehors ou aucune), cercle degressif
    -- ou progressif. Valeurs cachees en combat : le cadre de recharge du jeu
    -- les affiche lui-meme, comme dans l'anneau.
    -- La police des chiffres : la meme fonction que l'anneau.
    local function PoliceChiffres(t) return NS.anneau.PoliceChiffres(t) end
    local function Court(reste)
        if reste >= 3600 then return tostring(math.floor(reste / 3600)) end
        if reste >= 60 then return tostring(math.floor(reste / 60)) end
        return tostring(math.max(0, math.floor(reste)))
    end
    local function PreparerRecharge(f)
        if f.duree then return end
        if not f.cd then
            local okC, cd = pcall(CreateFrame, "Cooldown", nil, f, "CooldownFrameTemplate")
            if okC and cd then
                f.cd = cd
                cd:SetAllPoints(f.t)
                if cd.SetSwipeTexture then pcall(cd.SetSwipeTexture, cd, "Interface\\Masks\\CircleMaskScalable") end
                if cd.SetDrawEdge then cd:SetDrawEdge(false) end
                cd:EnableMouse(false)
            end
        end
        local police = PoliceChiffres(TAILLE)
        if f.cd and f.cd.SetCountdownFont then pcall(f.cd.SetCountdownFont, f.cd, police) end
        f.dessus = CreateFrame("Frame", nil, f)
        f.dessus:SetAllPoints()
        f.dessus:SetFrameLevel(f:GetFrameLevel() + 5)
        f.dessus:EnableMouse(false)
        f.duree = f.dessus:CreateFontString(nil, "OVERLAY")
        f.duree:SetFontObject(_G[police] or NumberFontNormalSmall)
        -- Le rang et la coche restent lisibles au-dessus du cercle.
        if f.rang then f.rang:SetParent(f.dessus) end
        if f.coche then f.coche:SetParent(f.dessus) end
    end
    local function PoserRecharge(f, nom, estime)
        PreparerRecharge(f)
        local cd = f.cd
        f.duree:SetText("")
        if f.rang then f.rang:Show() end
        if not cd or not nom then return end
        local ra = NS.anneau and NS.anneau.Reglages and NS.anneau.Reglages() or {}
        local place = ra.dureePlace or "interieur"
        if place == "aucune" then cd:Clear() f.cdExp = nil return end
        if cd.SetReverse then cd:SetReverse(ra.remplissage == "progressif") end
        f.duree:ClearAllPoints()
        if place == "interieur" then f.duree:SetPoint("CENTER", f.t, "CENTER", 0, 0)
        else f.duree:SetPoint("TOP", f.t, "BOTTOM", 0, -4) end
        local debut, duree, gcd
        if _G.C_Spell and _G.C_Spell.GetSpellCooldown then
            local okI, i = pcall(_G.C_Spell.GetSpellCooldown, nom)
            if okI and type(i) == "table" then
                debut, duree = i.startTime, i.duration
                if i.isOnGCD == true then gcd = true end
            end
        elseif _G.GetSpellCooldown then
            local okI, d1, d2 = pcall(_G.GetSpellCooldown, nom)
            if okI then debut, duree = d1, d2 end
        end
        local lisible = type(debut) == "number" and type(duree) == "number" and not Secret(debut) and not Secret(duree)
        if lisible then
            -- Pas de recharge, ou le temps global (1,5 s) : rien a montrer.
            if debut == 0 or duree <= 1.5 or gcd then cd:Clear() f.cdExp = nil return end
            if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(true) end
            if f.cdExp ~= debut + duree then
                f.cdExp = debut + duree
                cd:Clear()
                pcall(cd.SetCooldown, cd, debut, duree)
            end
            f.duree:SetText(Court(debut + duree - GetTime()))
            -- Dehors, le chiffre prend la place du rang le temps de la recharge.
            if f.rang then f.rang:SetShown(place == "interieur") end
            return
        end
        f.cdExp = nil
        -- Valeurs cachees : notre estimation (dernier lancer + recharge de base).
        if estime and estime > 0.2 and estime < math.huge then
            cd:Clear()
            if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(true) end
            local fin = GetTime() + estime
            local base = cdBase[nom] or 1.5
            pcall(cd.SetCooldown, cd, fin - math.max(base, estime), math.max(base, estime))
            if estime > 1.6 then f.duree:SetText(Court(estime)) end
            if f.rang then f.rang:SetShown(place == "interieur" and estime <= 1.6) end
            return
        end
        if gcd or debut == nil then cd:Clear() return end
        if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(false) end
        pcall(cd.SetCooldown, cd, debut, duree)
    end
    local function IconeDefensive(b, i)
        b.defs = b.defs or {}
        local f = b.defs[i]
        if f then return f end
        local t = TAILLE
        f = CreateFrame("Frame", nil, b)
        f:SetSize(t, t)
        f.fond = f:CreateTexture(nil, "BACKGROUND")
        f.fond:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
        f.fond:SetPoint("CENTER")
        f.fond:SetSize(t * 19 / 24, t * 19 / 24)
        f.t = f:CreateTexture(nil, "ARTWORK")
        f.t:SetPoint("CENTER")
        f.t:SetSize(t * 16 / 24, t * 16 / 24)
        f.t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        if f.CreateMaskTexture then
            local m = f:CreateMaskTexture()
            if m then
                m:SetTexture("Interface\\Masks\\CircleMaskScalable", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
                m:SetAllPoints(f.t)
                f.t:AddMaskTexture(m)
            end
        end
        local okC, cd = pcall(CreateFrame, "Cooldown", nil, f, "CooldownFrameTemplate")
        if okC and cd then
            f.cd = cd
            cd:SetAllPoints(f.t)
            if cd.SetSwipeTexture then pcall(cd.SetSwipeTexture, cd, "Interface\\Masks\\CircleMaskScalable") end
            if cd.SetDrawEdge then cd:SetDrawEdge(false) end
            if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(false) end
            cd:EnableMouse(false)
        end
        f.bordure = f:CreateTexture(nil, "OVERLAY", nil, 1)
        f.bordure:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
        f.bordure:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
        f.bordure:SetSize(t * 41 / 24, t * 41 / 24)
        -- L'anneau dore du jeu, comme toutes les icones rondes de la suite.
        f.bordure:SetVertexColor(1, 1, 1)
        f:EnableMouse(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", function() local h = b:GetScript("OnDragStart") if h then h(b) end end)
        f:SetScript("OnDragStop", function() local h = b:GetScript("OnDragStop") if h then h(b) end end)
        f:SetScript("OnEnter", function(self)
            if not self.nom then return end
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(self.nom, 1, 1, 1)
            GameTooltip:AddLine(Signe() .. " : " .. T("recharge défensive, à lancer quand vous êtes en difficulté",
                "defensive cooldown, to cast when you are in trouble"), 0.85, 0.85, 0.85, true)
            GameTooltip:AddLine(T("Le cercle montre le temps de recharge restant.", "The circle shows the cooldown left."), 0.6, 0.6, 0.6, true)
            GameTooltip:Show()
        end)
        f:SetScript("OnLeave", function() GameTooltip:Hide() end)
        b.defs[i] = f
        return f
    end
    -- La disposition du cycle, choisie par le joueur : l'ordre de haut en
    -- bas du titre, des recharges defensives, des sorts et de la ligne
    -- « Prochain », et l'alignement. Les sorts restent le repere : ce qui
    -- vient avant eux s'empile au-dessus, ce qui vient apres, en dessous.
    local ORDRE_CYCLE = { "defensifs", "titre", "cycle", "conseil" }
    local ELEMENTS_CYCLE = { defensifs = true, titre = true, cycle = true, conseil = true }
    function C.OrdreCycle()
        local r = C.Reglages()
        local o, vus = {}, {}
        for _, e in ipairs(type(r.ordreCycle) == "table" and r.ordreCycle or {}) do
            if ELEMENTS_CYCLE[e] and not vus[e] then table.insert(o, e) vus[e] = true end
        end
        for _, e in ipairs(ORDRE_CYCLE) do if not vus[e] then table.insert(o, e) end end
        return o
    end
    function C.PlaceDansCycle(e)
        for i, x in ipairs(C.OrdreCycle()) do if x == e then return i end end
        return 1
    end
    function C.PlacerDansCycle(e, place)
        if not ELEMENTS_CYCLE[e] then return end
        local o = C.OrdreCycle()
        for i, x in ipairs(o) do if x == e then table.remove(o, i) break end end
        table.insert(o, math.max(1, math.min(#o + 1, tonumber(place) or 1)), e)
        C.Reglages().ordreCycle = o
    end
    local function Disposer(b, nDefs)
        local r = C.Reglages()
        local al = r.alignementCycle
        if al ~= "centre" and al ~= "droite" then al = "gauche" end
        local pt = (al == "centre" and "") or (al == "droite" and "RIGHT") or "LEFT"
        local dx = (al == "centre" and 0) or (al == "droite" and -4) or 4
        local justif = (al == "centre" and "CENTER") or (al == "droite" and "RIGHT") or "LEFT"
        local sDef = (tonumber(r.tailleDefensifs) or TAILLE) / (tonumber(r.tailleCycle) or TAILLE)
        local largeurDefs = nDefs > 0 and (nDefs * (TAILLE + 8) - 8) * sDef or 0
        local visible = {
            titre = r.titreCycle ~= false,
            conseil = r.explication ~= false and (b.conseil:GetText() or "") ~= "",
            defensifs = nDefs > 0,
        }
        b.titre:SetShown(visible.titre)
        local function Hauteur(e)
            if e == "defensifs" then return TAILLE * sDef + 6 end
            return 14
        end
        local function Poser(e, dessus, y)
            if e == "titre" or e == "conseil" then
                local fs = b[e]
                fs:ClearAllPoints()
                if dessus then fs:SetPoint("BOTTOM" .. pt, b, "TOP" .. pt, dx, y)
                else fs:SetPoint("TOP" .. pt, b, "BOTTOM" .. pt, dx, -y) end
                fs:SetJustifyH(justif)
            elseif e == "defensifs" then
                local l = b:GetWidth() or 0
                local x0 = (al == "centre" and (l - largeurDefs) / 2) or (al == "droite" and (l - largeurDefs - 4)) or 4
                for i = 1, nDefs do
                    local f = b.defs[i]
                    f:ClearAllPoints()
                    local x = x0 / sDef + (i - 1) * (TAILLE + 8)
                    if dessus then f:SetPoint("BOTTOMLEFT", b, "TOPLEFT", x, y / sDef)
                    else f:SetPoint("TOPLEFT", b, "BOTTOMLEFT", x, -y / sDef) end
                end
            end
        end
        local o = C.OrdreCycle()
        local ic = 1
        for i, e in ipairs(o) do if e == "cycle" then ic = i end end
        local y = 2
        for i = ic - 1, 1, -1 do
            local e = o[i]
            if visible[e] then Poser(e, true, y) y = y + Hauteur(e) + 4 end
        end
        y = 14
        for i = ic + 1, #o do
            local e = o[i]
            if visible[e] then Poser(e, false, y) y = y + Hauteur(e) + 4 end
        end
    end
    function C.DessinerDefensifs()
        local b = barre
        if not (b and b:IsShown()) then return end
        local liste = C.Reglages().defensifs and Defensifs() or {}
        for i, d in ipairs(liste) do
            local f = IconeDefensive(b, i)
            -- Leur taille a elles, reglee a part du cycle.
            local rr = C.Reglages()
            f:SetScale((tonumber(rr.tailleDefensifs) or TAILLE) / (tonumber(rr.tailleCycle) or TAILLE))
            f.t:SetTexture(d.icone)
            f.nom = d.nom
            PoserRecharge(f, d.nom)
            f:Show()
        end
        for i = #liste + 1, #(b.defs or {}) do b.defs[i]:Hide() end
        Disposer(b, #liste)
    end

    -- Les chiffres des recharges (cycle et defensifs) suivent le temps.
    function C.DessinerRecharges()
        local b = barre
        if not (b and b:IsShown()) then return end

        for _, f in ipairs(b.defs or {}) do if f:IsShown() and f.nom then pcall(PoserRecharge, f, f.nom) end end
    end
    function C.Dessiner()
        local b = ConstruireBarre()
        local r = C.Reglages()
        local enCombat = InCombatLockdown()
        local cible = UnitExists("target") and Lire(UnitCanAttack, "player", "target")
        -- Hors combat et sans cible : la barre revient le temps qu'une
        -- recharge defensive ou raciale tourne (un sort lance hors combat).
        local recharge = false
        if not (enCombat or cible) and r.defensifs ~= false then
            local maint = GetTime()
            for _, d in ipairs(Defensifs()) do
                local debut, duree
                if _G.C_Spell and _G.C_Spell.GetSpellCooldown then
                    local okI, i = pcall(_G.C_Spell.GetSpellCooldown, d.nom)
                    if okI and type(i) == "table" then debut, duree = i.startTime, i.duration end
                elseif _G.GetSpellCooldown then
                    local okC, a, b2 = pcall(_G.GetSpellCooldown, d.nom)
                    if okC then debut, duree = a, b2 end
                end
                if not Secret(debut) and not Secret(duree) and tonumber(debut) and tonumber(duree)
                    and duree > 1.5 and debut + duree > maint then recharge = true break end
            end
        end
        if not r.cycle or #etat.liste == 0 or not (enCombat or cible or recharge) then b:Hide() return end
        local maintenant = GetTime()
        local prochain
        for _, x in ipairs(etat.liste) do
            local okE, e, reste, debut, duree = pcall(EtatDe, x, maintenant)
            if not okE then e, reste = "pret", nil end
            x.etat, x.reste, x.debut, x.dureeCd = e, reste, debut, duree
            if not prochain and e == "pret" then prochain = x end
        end
        local n = #etat.liste
        -- La place et la taille ne bougent que si la liste change.
        local ech = (tonumber(r.tailleCycle) or TAILLE) / TAILLE
        local sig = table.concat((function() local t = {} for _, x in ipairs(etat.liste) do t[#t + 1] = x.nom end return t end)(), "|")
            .. "#" .. ech .. "#" .. tostring(r.cycleX) .. "#" .. tostring(r.cycleY) .. "#" .. tostring(r.hauteurCycle)
        if b.sig ~= sig and not b.glisse then
            b.sig = sig
            b:SetScale(ech)
            b:ClearAllPoints()
            if r.cycleX and r.cycleY then b:SetPoint("CENTER", UIParent, "CENTER", r.cycleX / ech, r.cycleY / ech)
            else b:SetPoint("CENTER", UIParent, "CENTER", 0, r.hauteurCycle / ech) end
            b:SetSize(n * (TAILLE + 8) + 8, TAILLE + 18)
            for i = 1, n do
                local f = Icone(i)
                f:SetScale(1)
                f:ClearAllPoints()
                f:SetPoint("LEFT", b, "LEFT", (i - 1) * (TAILLE + 8) + 4, -8)
            end
        end
        b.titre:SetText(Signe() .. "|cffffd100 : " .. (NOMS_MODES[etat.mode] and NOMS_MODES[etat.mode]() or "") .. "|r  |cffff8800(" .. T("bêta", "beta") .. ")|r")
        for i, x in ipairs(etat.liste) do
            local f = Icone(i)
            PreparerRecharge(f)
            f.t:SetTexture(x.icone)
            f.nom, f.pourquoi, f.etat, f.prochain = x.nom, x.pourquoi, x.etat, x == prochain
            local couleur = x.etat == "pret"
            f.t:SetDesaturated(not couleur)
            f:SetAlpha(couleur and 1 or (x.etat == "attente" and 0.35 or 0.55))
            f.coche:SetShown(x.etat == "fait" and x.regle == "soi")
            -- Le prochain : l'anneau dore du jeu ; les autres, anneau gris.
            if f.prochain then f.bordure:SetVertexColor(1, 0.82, 0) else f.bordure:SetVertexColor(0.55, 0.55, 0.55) end
            f.rang:SetText(i)
            -- Le temps qui reste (recharge, ou sur la cible) : cercle et chiffre.
            local cd = f.cd
            if cd then
                if x.reste and x.reste > 0.25 and x.debut and x.dureeCd then
                    if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(true) end
                    if f.cdExp ~= x.debut + x.dureeCd then
                        f.cdExp = x.debut + x.dureeCd
                        pcall(cd.SetCooldown, cd, x.debut, x.dureeCd)
                    end
                    f.duree:ClearAllPoints()
                    f.duree:SetPoint("CENTER", f.t, "CENTER", 0, 0)
                    f.duree:SetText(Court(x.reste))
                else
                    if f.cdExp then cd:Clear() f.cdExp = nil end
                    f.duree:SetText("")
                end
            end
            f:Show()
        end
        for i = n + 1, #b.icones do b.icones[i]:Hide() end
        if prochain and r.explication ~= false then
            b.conseil:SetText("|cffffd100" .. T("Prochain : ", "Next : ") .. "|r" .. prochain.nom .. (prochain.pourquoi and ("|cffb3b3b3 : " .. prochain.pourquoi .. "|r") or ""))
        else
            b.conseil:SetText("")
        end
        b.conseil:SetShown(r.explication ~= false)
        if b.boucle then b.boucle:Hide() end
        b:Show()
        pcall(C.DessinerDefensifs)
    end
    -- L'appui sur un bouton d'action dit quel sort part, quand le jeu cache
    -- l'identifiant du sort lance. Garde jusqu'au premier lancer ou echec.
    local appui = { id = nil, t = 0 }
    local function Appui(id)
        if type(id) == "number" and not Secret(id) then appui.id, appui.t = id, GetTime() end
    end
    if hooksecurefunc then
        pcall(hooksecurefunc, "UseAction", function(slot)
            local ok, genre, id = pcall(GetActionInfo, slot)
            if not ok or Secret(genre) or Secret(id) then return end
            if genre == "spell" then Appui(id)
            elseif genre == "macro" and GetMacroSpell then
                local okM, idM = pcall(GetMacroSpell, id)
                if okM then Appui(idM) end
            end
        end)
        if _G.CastSpellByID then pcall(hooksecurefunc, "CastSpellByID", function(id) Appui(id) end) end
    end
    C.AppuiEchoue = function() appui.id = nil end
    C.Appui = Appui
    local function Lance(idSort)
        if idSort == nil or Secret(idSort) then
            if appui.id and GetTime() - appui.t < 1.5 then idSort = appui.id else return end
        end
        appui.id = nil
        local nom = InfoSort(idSort)
        if not nom then return end
        -- Enregistrement de votre cycle : le sort s'ajoute ; s'il reste sur
        -- vous juste apres (aura, sceau), il devient « a garder ».
        if C.enregistre then
            local t = C.Perso(C.enregistre)
            local dernier = t[#t]
            if not (dernier and dernier.id == idSort) and #t < 12 then
                local e = { id = idSort }
                table.insert(t, e)
                if _G.C_Timer and _G.C_Timer.After then
                    _G.C_Timer.After(0.6, function() if Actif(nom) then e.entretien = true end end)
                end
            end
            if NS.fenetre and NS.fenetre.Redessiner then pcall(NS.fenetre.Redessiner) end
        end
        local maintenant = GetTime()
        etat.lance[nom] = maintenant
        -- Un Jugement sous le Sceau du croise : la cible le porte.
        local nomCroise = InfoSort(21082)
        if nomCroise and actifs[nomCroise] and nom == InfoSort(20271) then
            surCible.__croise = { t = maintenant, guid = GuidCible() }
        end
        for _, x in ipairs(etat.liste) do
            if x.nom == nom and x.regle == "soi" then
                -- Un seul sceau a la fois : les autres tombent.
                for autre in pairs(exclusifs[nom] or {}) do if autre ~= nom then actifs[autre] = nil auraIds[autre] = nil end end
                actifs[nom] = true
                attendAura = { nom = nom, t = maintenant }
            elseif x.nom == nom and (x.regle == "cible" or x.regle == "temps") then
                surCible[nom] = { t = maintenant, guid = GuidCible() }
            end
        end
        -- Un sceau hors de la liste (pose a la main) fait tomber ceux de la liste.
        if exclusifs[nom] then
            for autre in pairs(exclusifs[nom]) do if autre ~= nom then actifs[autre] = nil auraIds[autre] = nil end end
            actifs[nom] = true
        end
        C.Relire()
        C.Dessiner()
    end
    C.Lance = function(id) Lance(id) end
    -- Les auras sur vous : le jeu dit toujours lesquelles disparaissent (par
    -- leur identifiant), meme en combat.
    C.AurasChangees = function(info)
        if type(info) ~= "table" then return end
        if type(info.removedAuraInstanceIDs) == "table" then
            for _, idA in ipairs(info.removedAuraInstanceIDs) do
                if not Secret(idA) then
                    for nom, a in pairs(auraIds) do if a == idA then auraIds[nom] = nil actifs[nom] = nil end end
                end
            end
        end
        if attendAura and type(info.addedAuras) == "table" and GetTime() - attendAura.t < 1 then
            for _, a in ipairs(info.addedAuras) do
                local idA = type(a) == "table" and a.auraInstanceID
                if idA and not Secret(idA) and not Secret(a.isHelpful) and a.isHelpful ~= false then
                    auraIds[attendAura.nom] = idA
                    attendAura = nil
                    break
                end
            end
        end
    end

    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_TARGET_CHANGED", "UNIT_LEVEL", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
        "PLAYER_DEAD", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED", "SPELLS_CHANGED",
        "UPDATE_SHAPESHIFT_FORM", "UNIT_HEALTH", "UNIT_AURA", "SPELL_UPDATE_COOLDOWN", "CHARACTER_POINTS_CHANGED", "PLAYER_TALENT_UPDATE" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    -- Un seul redessin par image, quelle que soit la pluie d'evenements.
    local aRedessiner, aRelire = false, false
        local function Demander(relire)
        if relire then aRelire = true end
        aRedessiner = true
    end
    ev:SetScript("OnEvent", function(_, e, unite, a2, a3)
        local ok, souci = pcall(function()
            if e == "UNIT_HEALTH" then
                if unite == "player" and not InCombatLockdown() then vieHors = Vie() or vieHors end
                if unite == "target" then Demander(false) end
                return
            end
            if e == "UNIT_AURA" then
                if unite == "player" then
                    -- Hors combat, tout se relit ; en combat, ce que le jeu dit
                    -- des auras qui partent.
                    if not InCombatLockdown() then C.OublierActifs() Demander(true)
                    else pcall(C.AurasChangees, a2) Demander(false) end
                end
                return
            end
            if e == "UNIT_SPELLCAST_SUCCEEDED" then
                if unite == "player" then Lance(a3) pcall(C.DessinerDefensifs) end
                return
            end
            if e == "UNIT_SPELLCAST_FAILED" or e == "UNIT_SPELLCAST_INTERRUPTED" then
                if unite == "player" then C.AppuiEchoue() end
                return
            end
            if e == "SPELL_UPDATE_COOLDOWN" then pcall(C.DessinerDefensifs) pcall(C.DessinerRecharges) Demander(false) return end
            if e == "PLAYER_REGEN_DISABLED" then Debut() end
            -- Fin du combat : tout repart de zero pour le prochain.
            if e == "PLAYER_REGEN_ENABLED" then Fin(false) vieHors = Vie() RelireRole() C.OublierActifs() etat.lance = {} end
            if e == "PLAYER_DEAD" then Fin(true) etat.lance = {} C.OublierActifs() end
            if e == "PLAYER_LOGIN" or e == "SPELLS_CHANGED" or e == "UPDATE_SHAPESHIFT_FORM" or e == "CHARACTER_POINTS_CHANGED" or e == "PLAYER_TALENT_UPDATE" then
                if not InCombatLockdown() then RelireRole() vieHors = Vie() C.ScannerDefensifs() end
            end
            C.Relire()
            C.MettreAJourPastille()
            C.Dessiner()
        end)
        if not ok and NS.base and NS.base.NoterIncident then NS.base.NoterIncident("combat", souci) end
    end)
    -- Les recharges qui finissent font revenir leur sort : l'etat se relit
    -- 4 fois par seconde (la disposition, elle, ne bouge pas).
    local dernierChiffre, dernierMulti = 0, 0
    -- Jamais d'echec silencieux : une panne du cycle est signalee, une fois
    -- par souci different (la boucle tourne 4 fois par seconde).
    local dernierSouci
    local function Sur(fn)
        local ok, souci = pcall(fn)
        if not ok then
            if souci ~= dernierSouci and NS.base and NS.base.NoterIncident then NS.base.NoterIncident("cycle", souci) end
            dernierSouci = souci
        end
    end
    ev:SetScript("OnUpdate", function(_, ecoule)
        dernierChiffre = dernierChiffre + ecoule
        if aRelire then aRelire = false Sur(C.Relire) end
        if aRedessiner or dernierChiffre >= 0.25 then
            aRedessiner, dernierChiffre = false, 0
            Sur(C.Dessiner)
        end
        dernierMulti = dernierMulti + ecoule
        if dernierMulti < 1 then return end
        dernierMulti = 0
        if InCombatLockdown() and C.Reglages().cibles == "auto" then
            local avant = etat.mode
            Sur(C.Relire)
            if etat.mode ~= avant then Sur(C.Dessiner) end
        end
    end)
    -- La pastille et le cycle sont des cadres d'AuraCore : leurs infobulles
    -- le disent deja ; la suite les reconnait par leur nom.
end
