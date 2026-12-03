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
    -- Les sorts au rang 1 (le rang 1 reste connu quand on monte de rang),
    -- dans l'ordre conseille ; un sort pas encore appris est saute.
    -- Chaque etape : le sort au rang 1, et B pour un entretien (buff, aura,
    -- armure) : il n'est demande que s'il manque.
    local function B(id) return { id = id, entretien = true } end
    -- Ce qu'on garde sur soi ET qui fait partie du combat (le sceau du
    -- paladin) : dans le cycle. Les autres B() (benedictions, auras, armures,
    -- cris, aspects) restent dans l'anneau, jamais dans le cycle.
    local function S(id) return { id = id, entretien = true, cycle = true } end
    -- Un choix selon ce que vous connaissez : le premier sort appris de la
    -- liste (le meilleur d'abord, le plus courant en dernier).
    local function UN(...) return { choix = { ... } } end
    local CYCLES = {
        WARRIOR = {
            degats = { B(6673), 100, 772, 7384, 12294, 78, 5308, 78 },
            degatsMulti = { B(6673), 12292, 6343, 1160, 1680, 845, 845 },
            tank = { B(6673), 7386, 2565, 6572, 23922, 7386, 78 },
            tankMulti = { B(6673), 6343, 1160, 6572, 845, 7386, 845 } },
        PALADIN = {
            -- Sur ce serveur, le jugement ne consomme pas le sceau : le sceau se
            -- pose une fois et reste (a entretenir), le jugement se relance a
            -- chaque recharge.
            -- Le sceau change selon ce que vous faites (le premier que vous
            -- connaissez) :
            --   seul, une cible : Autorite (talent, arme lente), sinon Piete ;
            --   plusieurs cibles : Autorite (touche aussi les voisins), sinon Piete ;
            --   tank, une cible : Vengeance ou Corruption (degats qui s'empilent,
            --   la menace tient), sinon Piete ;
            --   tank, plusieurs cibles : Piete (menace egale sur tous).
            -- Les sorts que vous ne connaissez pas encore (talents, niveau)
            -- n'apparaissent pas : le cycle grandit avec vous.
            degats = { UN(S(20375), S(21084)), 20271, 35395, 26573, 879, 20473, 24275 },
            degatsMulti = { UN(S(20375), S(21084)), 26573, 20271, 2812, 35395 },
            tank = { UN(S(31801), S(53736), S(21084)), 20271, 20925, 26573, 31935, 35395 },
            tankMulti = { S(21084), 26573, 20925, 31935, 20271, 2812 } },
        HUNTER = {
            degats = { B(13165), 1130, 1978, 19434, 3044, 2643, 2973, 1495 },
            degatsMulti = { B(13165), 1130, 13813, 2643, 1510, 2643 } },
        ROGUE = {
            degats = { 1752, 1752, 5171, 1752, 1752, 1752, 2098 },
            degatsMulti = { 13877, 1752, 1752, 5171, 1752, 1752, 2098 } },
        PRIEST = {
            degats = { B(1243), B(588), 17, 589, 8092, 15407, 585, 8092 },
            degatsMulti = { B(1243), B(588), 17, 15237, 589, 8122, 15237 } },
        SHAMAN = {
            degats = { B(324), 3599, 8050, 17364, 8042, 403, 403 },
            degatsMulti = { B(324), 8190, 1535, 421, 8050, 421 } },
        MAGE = {
            degats = { B(168), B(1459), 116, 116, 2136, 116, 5143 },
            degatsMulti = { B(168), B(1459), 122, 1449, 1449, 120, 10, 2120 } },
        WARLOCK = {
            degats = { B(687), 980, 172, 348, 686, 686, 689 },
            degatsMulti = { B(687), 980, 172, 1949, 5740 } },
        DRUID = {
            degats = { B(1126), B(467), 770, 8921, 5176, 5176, 2912 },
            degatsMulti = { B(1126), B(467), 770, 8921, 16914 },
            tank = { 99, 16857, 6807, 6807, 779, 6807 },
            tankMulti = { 99, 779, 779, 6807, 779, 16857 } },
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
        [21082] = { "Sceau du croisé : à garder sur vous", "Seal of the Crusader : keep it on you" },
        [20271] = { "Jugement : frappe la cible avec la puissance de votre sceau, qui reste sur vous ; à relancer dès sa recharge", "Judgement : strikes the target with your seal's power, the seal stays on you ; cast again when ready" },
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
        [1495] = { "Après une esquive de la cible", "After the target dodges" },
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
        C.Reglages().persoActif = true
        return true
    end
    -- Le cycle conseille de ce mode, recopie dans le votre pour le retoucher.
    function C.CopierConseille(mode)
        local t = {}
        for _, e in ipairs((CYCLES[Classe() or ""] or {})[mode] or {}) do
            if type(e) == "table" and e.choix then
                local retenu
                for _, x in ipairs(e.choix) do
                    local idx = type(x) == "table" and x.id or x
                    if Connu(idx) then retenu = x break end
                end
                e = retenu or e.choix[#e.choix]
            end
            local id = type(e) == "table" and e.id or e
            local hors = type(e) == "table" and e.entretien and not e.cycle
            if Connu(id) and not hors then table.insert(t, { id = id, entretien = type(e) == "table" and e.entretien or nil }) end
        end
        C.Persos()[mode] = t
    end
    -- Enregistrement : chaque sort lance s'ajoute, dans l'ordre.
    C.enregistre = nil
    function C.Enregistrer(mode) C.enregistre = mode C.Persos()[mode] = {} end
    function C.Terminer() C.enregistre = nil end

    local function Mode()
        local r = C.Reglages()
        local role = r.role == "auto" and roleHors or r.role
        local multi = r.cibles == "multi" or (r.cibles == "auto" and NombreDEnnemis() >= 3)
        local cycles = CYCLES[Classe() or ""] or {}
        local mode
        if role == "tank" and cycles.tank then mode = multi and "tankMulti" or "tank"
        else mode = multi and "degatsMulti" or "degats" end
        -- Votre cycle, s'il existe pour ce mode et que vous l'avez choisi.
        if r.persoActif then
            local perso = C.Perso(mode)
            if #perso > 0 then return mode, { [mode] = perso } end
        end
        return mode, cycles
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
            GameTooltip:AddLine(Signe() .. " : " .. (self.dejaLa and T("déjà actif sur vous : à remettre seulement s'il disparaît", "already active on you : recast only if it drops")
                or self.fait and T("déjà lancé dans ce cycle", "already cast in this cycle")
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

    -- Les entretiens deja actifs sur vous : lus quand le jeu le permet ;
    -- un entretien lance compte comme actif jusqu'a la fin du combat.
    local actifs = {}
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
                if not ok or not a then break end
                if Secret(a.name) then lisible = false
                -- Le meme buff sous une autre forme compte aussi (Benediction de
                -- puissance superieure pour Benediction de puissance).
                elseif a.name == nom or (type(a.name) == "string" and a.name:find(nom, 1, true)) then trouve = true break end
            end
            if not trouve and not lisible then trouve = nil end
        elseif _G.UnitBuff then
            trouve = false
            for i = 1, 40 do
                local n = Lire(_G.UnitBuff, "player", i)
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

    function C.Relire()
        local mode, cycles = Mode()
        if mode ~= etat.mode then etat.mode, etat.fait = mode, {} end
        local liste, vus = {}, {}
        local perso = cycles ~= (CYCLES[Classe() or ""] or {})
        for _, e in ipairs(cycles[mode] or {}) do
            -- Un choix : le premier sort connu de la liste.
            if type(e) == "table" and e.choix then
                local retenu
                for _, x in ipairs(e.choix) do
                    local idx = type(x) == "table" and x.id or x
                    if Connu(idx) then retenu = x break end
                end
                e = retenu or e.choix[#e.choix]
            end
            local id = type(e) == "table" and e.id or e
            local entretien = type(e) == "table" and e.entretien or false
            -- Le cycle, c'est le combat : buffs, auras et benedictions vont a
            -- l'anneau (sauf le sceau, qui fait partie du combat).
            -- Votre propre cycle garde tout ce que vous y avez mis.
            local horsCycle = entretien and not (type(e) == "table" and e.cycle) and not perso
            local nom, icone = InfoSort(id)
            if nom and not horsCycle and Connu(id) and PourCetteCible(id) and not vus[nom] then
                -- Une liste de priorites : chaque sort une seule fois.
                local k = nom .. "#1"
                vus[nom] = 1
                -- Sa recharge de base, lue hors combat (le jeu la cache en combat).
                if _G.GetSpellBaseCooldown and not InCombatLockdown() then
                    local ms = Lire(_G.GetSpellBaseCooldown, id)
                    if type(ms) == "number" and not Secret(ms) then cdBase[nom] = ms / 1000 end
                end
                table.insert(liste, { id = id, nom = nom, icone = icone, cle = k, entretien = entretien, pourquoi = Pourquoi(id),
                    actif = entretien and Actif(nom) or nil })
            end
        end
        -- Contre un mort-vivant ou un demon : les sorts de degats de votre
        -- grimoire faits pour lui entrent dans le cycle, juste apres ce qu'on
        -- garde sur soi (Exorcisme, Colere divine...).
        local g = GroupeCible()
        if g and SortsContreLeType then
            local apres = 0
            for i, x in ipairs(liste) do if x.entretien then apres = i end end
            local deja = {}
            for _, x in ipairs(liste) do deja[x.nom] = true end
            for _, sp in ipairs(SortsContreLeType()) do
                if sp.vises[g] then
                    local nom, icone = InfoSort(sp.id)
                    if nom and not deja[nom] then
                        deja[nom] = true
                        apres = apres + 1
                        table.insert(liste, apres, { id = sp.id, nom = nom, icone = icone, cle = nom .. "#1",
                            pourquoi = Pourquoi(sp.id) or T("Fait pour ce type de créature : plus de dégâts contre elle", "Made for this creature type : more damage against it") })
                    end
                end
            end
        end
        etat.liste = liste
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
        if not scanDefensifs then pcall(ScannerDefensifs) end
        for _, id in ipairs(scanDefensifs or {}) do Ajouter(id) end
        return liste
    end
    -- La recharge d'un sort, comme les durees de l'anneau : le chiffre seul
    -- (sans unite), dans la meme petite police, a la place choisie dans les
    -- reglages de l'anneau (dans l'icone, dehors ou aucune), cercle degressif
    -- ou progressif. Valeurs cachees en combat : le cadre de recharge du jeu
    -- les affiche lui-meme, comme dans l'anneau.
    local function PoliceChiffres(t)
        local taille = math.max(8, math.floor(t / 3 + 0.5))
        local nom = "AuraCoreChiffres" .. taille
        if not _G[nom] and CreateFont then
            local f = CreateFont(nom)
            local fichier, _, drapeaux = (NumberFontNormal or GameFontHighlight):GetFont()
            f:SetFont(fichier, taille, drapeaux or "OUTLINE")
        end
        return _G[nom] and nom or "NumberFontNormalSmall"
    end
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
        f.bordure:SetVertexColor(0.55, 0.75, 1)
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
    function C.DessinerDefensifs()
        local b = barre
        if not (b and b:IsShown()) then return end
        local liste = C.Reglages().defensifs and Defensifs() or {}
        for i, d in ipairs(liste) do
            local f = IconeDefensive(b, i)
            -- Leur taille a elles, reglee a part du cycle.
            local rr = C.Reglages()
            f:SetScale((tonumber(rr.tailleDefensifs) or TAILLE) / (tonumber(rr.tailleCycle) or TAILLE))
            f:ClearAllPoints()
            f:SetPoint("BOTTOMLEFT", b, "TOPLEFT", (i - 1) * (TAILLE + 8) + 4, 22)
            f.t:SetTexture(d.icone)
            f.nom = d.nom
            PoserRecharge(f, d.nom)
            f:Show()
        end
        for i = #liste + 1, #(b.defs or {}) do b.defs[i]:Hide() end
    end

    -- Les chiffres des recharges (cycle et defensifs) suivent le temps.
    function C.DessinerRecharges()
        local b = barre
        if not (b and b:IsShown()) then return end
        for _, f in ipairs(b.icones or {}) do
            if f:IsShown() and f.nom then pcall(PoserRecharge, f, f.nom, f.estimeFin and (f.estimeFin - GetTime()) or nil) end
        end
        for _, f in ipairs(b.defs or {}) do if f:IsShown() and f.nom then pcall(PoserRecharge, f, f.nom) end end
    end
    function C.Dessiner()
        local b = ConstruireBarre()
        local r = C.Reglages()
        local enCombat = InCombatLockdown()
        local cible = UnitExists("target") and Lire(UnitCanAttack, "player", "target")
        if not r.cycle or #etat.liste == 0 or not (enCombat or cible) then b:Hide() return end
        -- Une liste de priorites, pas une boucle : le prochain sort est le
        -- premier pret dans l'ordre (ce qu'on garde sur soi s'il manque, sinon
        -- le premier sort dont la recharge est finie). Un sort lance passe en
        -- recharge ; des qu'il est de nouveau pret, il redevient le prochain.
        local maintenant = GetTime()
        local function Reste(x)
            if x.entretien then return (x.actif or actifs[x.nom]) and math.huge or 0 end
            local debut, duree
            if _G.C_Spell and _G.C_Spell.GetSpellCooldown then
                local okI, i = pcall(_G.C_Spell.GetSpellCooldown, x.nom)
                if okI and type(i) == "table" then debut, duree = i.startTime, i.duration end
            end
            if type(debut) == "number" and type(duree) == "number" and not Secret(debut) and not Secret(duree) then
                if debut == 0 or duree <= 1.5 then return 0 end
                return math.max(0, debut + duree - maintenant)
            end
            -- Valeurs cachees (en combat) : d'apres le dernier lancer et la recharge de base.
            local l, c = etat.lance[x.nom], cdBase[x.nom]
            if l and c and c > 1.5 then return math.max(0, l + c - maintenant) end
            -- Recharge inconnue : grise au moins le temps global apres le lancer.
            if l and maintenant - l < 1.5 then return 1.5 - (maintenant - l) end
            return 0
        end
        local prochain, plusTot
        for _, x in ipairs(etat.liste) do
            x.reste = Reste(x)
            if not prochain and x.reste <= 0.2 then prochain = x.cle end
            if x.reste < math.huge and (not plusTot or x.reste < plusTot.reste) then plusTot = x end
        end
        if not prochain and plusTot then prochain = plusTot.cle end
        local n = #etat.liste
        b:SetSize(n * (TAILLE + 8), TAILLE + 18)
        -- Taille du cycle reglee dans la fenetre : toute la barre a l'echelle
        -- (la place a l'ecran ne bouge pas).
        local ech = (tonumber(r.tailleCycle) or TAILLE) / TAILLE
        b:SetScale(ech)
        b:ClearAllPoints()
        if r.cycleX and r.cycleY then b:SetPoint("CENTER", UIParent, "CENTER", r.cycleX / ech, r.cycleY / ech)
        else b:SetPoint("CENTER", UIParent, "CENTER", 0, r.hauteurCycle / ech) end
        b.titre:SetText(Signe() .. "|cffffd100 : " .. (NOMS_MODES[etat.mode] and NOMS_MODES[etat.mode]() or "") .. "|r  |cffff8800(" .. T("bêta", "beta") .. ")|r")
        for i, s in ipairs(etat.liste) do
            local f = Icone(i)
            f:ClearAllPoints()
            f:SetPoint("LEFT", b, "LEFT", (i - 1) * (TAILLE + 8) + 4, -8)
            f.t:SetTexture(s.icone)
            local dejaLa = s.entretien and (s.actif or actifs[s.nom]) and true or false
            -- En attente : deja sur vous, ou en recharge.
            local attente = dejaLa or ((s.reste or 0) > 0.2)
            f.nom, f.fait, f.prochain, f.pourquoi = s.nom, attente, s.cle == prochain, s.pourquoi
            f.dejaLa = dejaLa
            if f.prochain and C.Reglages().explication then
                b.conseil:SetText("|cffffd100" .. T("Prochain : ", "Next : ") .. "|r" .. s.nom .. (s.pourquoi and ("|cffb3b3b3 : " .. s.pourquoi .. "|r") or ""))
            end
            f.t:SetDesaturated(f.fait)
            f:SetAlpha(f.fait and 0.45 or 1)
            -- La coche : seulement ce qui est deja sur vous.
            f.coche:SetShown(dejaLa)
            -- Le prochain : plus grand, anneau dore vif ; les autres, anneau terne.
            -- Le prochain ressort : plus grand, anneau dore ; ce qui attend
            -- est plus petit et gris, avec son temps restant.
            local ech = f.prochain and 1.3 or (attente and 0.85 or 1)
            f:SetScale(ech)
            f:ClearAllPoints()
            f:SetPoint("CENTER", b, "LEFT", ((i - 1) * (TAILLE + 8) + 4 + TAILLE / 2) / ech, -8 / ech)
            f.bordure:SetVertexColor(f.prochain and 1 or 0.6, f.prochain and 0.82 or 0.6, f.prochain and 0.2 or 0.6)
            f.rang:SetText(i)
            f:Show()
            local est = (not dejaLa) and s.reste or nil
            f.estimeFin = (est and est > 0.2 and est < math.huge) and (GetTime() + est) or nil
            pcall(PoserRecharge, f, s.nom, est)
        end
        for i = n + 1, #b.icones do b.icones[i]:Hide() end
        b.conseil:SetShown(r.explication ~= false)
        -- Apres le dernier : une fleche qui dit que le cycle recommence.
        if not b.boucle then
            b.boucle = CreateFrame("Button", nil, b)
            b.boucle:SetScript("OnClick", function() etat.fait = {} pcall(C.Relire) pcall(C.Dessiner) end)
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
                GameTooltip:AddLine(T("Dès que tous les sorts sont lancés, tout redevient à faire, dans le même ordre. Ce qui est déjà actif sur vous (buff, aura, armure) n'est plus demandé.",
                    "As soon as every spell is cast, everything is to do again, in the same order. What is already active on you (buff, aura, armour) is no longer asked."), 0.7, 0.7, 0.7, true)
                GameTooltip:AddLine(T("Clic : recommencer le cycle maintenant.", "Click : restart the cycle now."), 1, 1, 1, true)
                GameTooltip:Show()
            end)
            b.boucle:SetScript("OnLeave", function() GameTooltip:Hide() end)
        end
        -- Plus de « puis 1 » : les sorts reviennent d'eux-memes quand ils sont prets.
        b.boucle:Hide()
        -- La rangee des recharges defensives, au-dessus du titre.
        b.titre:ClearAllPoints()
        b.titre:SetPoint("BOTTOMLEFT", b, "TOPLEFT", 4, 2)
        b:SetSize(n * (TAILLE + 8) + 34, TAILLE + 18)
        b:Show()
        pcall(C.DessinerDefensifs)
    end
    -- Un sort lance : sa premiere place pas encore faite est cochee.
    -- L'appui sur un bouton d'action dit quel sort part, meme quand le jeu
    -- cache l'identifiant du sort lance en combat.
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
    local function Lance(idSort)
        if idSort == nil or Secret(idSort) then
            if appui.id and GetTime() - appui.t < 2 then idSort = appui.id else return end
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
        -- Le sort part en recharge ; ce qu'on garde sur soi est note actif.
        etat.lance[nom] = GetTime()
        for _, x in ipairs(etat.liste) do
            if x.nom == nom and x.entretien then actifs[nom] = true end
        end
        C.Dessiner()
    end

    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_TARGET_CHANGED", "UNIT_LEVEL", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
        "PLAYER_DEAD", "UNIT_SPELLCAST_SUCCEEDED", "SPELLS_CHANGED", "UPDATE_SHAPESHIFT_FORM", "UNIT_HEALTH", "UNIT_AURA", "SPELL_UPDATE_COOLDOWN" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    local dernierMulti = 0
    ev:SetScript("OnEvent", function(_, e, unite, _, idSort)
        local ok, souci = pcall(function()
            if e == "UNIT_HEALTH" then
                if unite == "player" and not InCombatLockdown() then vieHors = Vie() or vieHors end
                return
            end
            if e == "UNIT_AURA" then
                -- Un buff tombe ou revient hors combat : le cycle se relit.
                -- Hors combat on relit tout ; en combat, seulement ce que le jeu
                -- laisse lire (un buff tombe : il redevient a faire).
                if unite == "player" then
                    if not InCombatLockdown() then C.OublierActifs() end
                    C.Relire() C.Dessiner()
                end
                return
            end
            if e == "UNIT_SPELLCAST_SUCCEEDED" then
                if unite == "player" then Lance(idSort) pcall(C.DessinerDefensifs) end
                return
            end
            if e == "SPELL_UPDATE_COOLDOWN" then pcall(C.DessinerDefensifs) pcall(C.DessinerRecharges) return end
            if e == "PLAYER_REGEN_DISABLED" then Debut() etat.fait = {} end
            -- Fin du combat : le cycle repart de zero pour le prochain.
            if e == "PLAYER_REGEN_ENABLED" then Fin(false) vieHors = Vie() RelireRole() C.OublierActifs() etat.fait = {} etat.lance = {} end
            if e == "PLAYER_DEAD" then Fin(true) end
            if e == "PLAYER_LOGIN" or e == "SPELLS_CHANGED" or e == "UPDATE_SHAPESHIFT_FORM" then
                if not InCombatLockdown() then RelireRole() vieHors = Vie() C.ScannerDefensifs() end
            end
            C.Relire()
            C.MettreAJourPastille()
            C.Dessiner()
        end)
        if not ok and NS.base and NS.base.NoterIncident then NS.base.NoterIncident("combat", souci) end
    end)
    -- En combat : une cible ou plusieurs se relit chaque seconde.
    local dernierChiffre = 0
    ev:SetScript("OnUpdate", function(_, ecoule)
        dernierChiffre = dernierChiffre + ecoule
        -- Les recharges qui finissent font revenir leur sort : on redessine.
        if dernierChiffre >= 0.5 then dernierChiffre = 0 pcall(C.Dessiner) end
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
