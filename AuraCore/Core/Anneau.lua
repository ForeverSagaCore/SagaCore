local _, NS = ...

-- AuraCore : un cercle de 16 places fixes autour du personnage (voir plus
-- bas l'ordre des places). Rien n'est lu en combat : l'anneau recopie ce que
-- le jeu donne a ses propres icones ; les places reservees gardent l'etat
-- releve juste avant le combat.

NS.anneau = {}
local A = NS.anneau
local D = NS.donnees

-- Valeurs reconnues des reglages a choix (une valeur absente ou inconnue
-- reprend le defaut ; une valeur reconnue n'est jamais touchee).
local VALIDE = {
    dureePlace = { interieur = true, exterieur = true, aucune = true },
    disposition = { equilibre = true, suite = true, reserve = true },
}

local function Reglages()
    AuraCoreDB = type(AuraCoreDB) == "table" and AuraCoreDB or {}
    local r = AuraCoreDB
    r.taille = tonumber(r.taille) or 30
    r.hauteur = tonumber(r.hauteur) or -30
    r.rayon = tonumber(r.rayon) or 110
    -- Opacite generale de l'anneau : pleine par defaut.
    r.opaciteAnneau = tonumber(r.opaciteAnneau) or 1
    -- Nourriture, flacon, potion : visibles, dans le quart du bas par defaut.
    if r.consoVisibles == nil then r.consoVisibles = true end
    r.consoPlace = r.consoPlace or "bas"
    -- Nourriture, flacon, elixir, potions : autour du portrait du personnage,
    -- en plus petit, pour laisser le cercle aux ameliorations du combat.
    if r.consoPortrait == nil then r.consoPortrait = true end
    -- Duree restante : a l'exterieur de l'icone (ou dedans) ; cercle de
    -- recharge degressif (ou progressif).
    -- Reprise des anciennes versions : seule une valeur absente ou invalide
    -- prend le defaut, jamais un choix deja fait par le joueur.
    if not VALIDE.dureePlace[r.dureePlace] then r.dureePlace = "interieur" end
    r.duree2 = true
    r.remplissage = r.remplissage or "degressif"
    -- Effets nuisibles sur leur propre cercle (dedans), depart en bas.
    if r.nuisiblesAPart == nil then r.nuisiblesAPart = true end
    r.nuisiblesPlace = r.nuisiblesPlace or "dedans"
    r.nuisiblesDepart = r.nuisiblesDepart or "bas"
    r.nuisiblesSens = r.nuisiblesSens or "horaire"
    r.nuisiblesTaille = r.nuisiblesTaille or "meme"
    r.nuisiblesDuree = r.nuisiblesDuree or "interieur"
    -- Buffs de groupe a part, dans le quart droit par defaut.
    if r.groupeVisibles == nil then r.groupeVisibles = true end
    r.groupePlace = r.groupePlace or "droite"
    -- La disposition reservee (celle des 16 places) par defaut ; le choix
    -- deja fait par le joueur est garde tel quel.
    if not VALIDE.disposition[r.disposition] then r.disposition = "reserve" end
    r.disposition3 = true
    r.depart = r.depart or "haut"
    r.sens = r.sens or "horaire"
    -- Places absentes : interieur estompe, cercle net (reglables, lies ou non).
    r.absentInterieur = tonumber(r.absentInterieur) or 0.45
    r.absentCercle = tonumber(r.absentCercle) or 1
    return r
end
A.Reglages = Reglages

-- Opacite d'une place absente : l'interieur (fond et icone) d'un cote, le
-- cercle dore de l'autre ; lies, le cercle suit l'interieur.
function A.Opacite(p, absent)
    local r = Reglages()
    p:SetAlpha(1)
    local dedans = absent and r.absentInterieur or 1
    local cercle = absent and (r.absentLie and r.absentInterieur or r.absentCercle) or 1
    p.icone:SetAlpha(dedans)
    if p.fond then p.fond:SetAlpha(dedans) end
    p.bordure:SetAlpha(cercle)
end

local T = NS.T

local function Secret(v) return _G.issecretvalue and _G.issecretvalue(v) end

-- ---------------------------------------------------------------------------
-- Pastilles rondes
-- ---------------------------------------------------------------------------

local racine = CreateFrame("Frame", "AuraCoreAnneau", UIParent)
racine:SetSize(1, 1)
racine:SetFrameStrata("LOW")
racine:EnableMouse(false)
A.racine = racine

local Bulle -- plus bas

-- La police des chiffres d'une icone ronde (anneau, cycle, recharges) : une
-- seule fonction pour tout AuraCore. Un tiers de la hauteur de l'icone,
-- dedans comme dehors, pour que le chiffre tienne dans l'image.
function A.PoliceChiffres(t)
    local taille = math.max(8, math.floor((tonumber(t) or 24) / 3 + 0.5))
    local nom = "AuraCoreChiffres" .. taille
    if not _G[nom] and CreateFont then
        local f = CreateFont(nom)
        local fichier, _, drapeaux = (NumberFontNormal or GameFontHighlight):GetFont()
        f:SetFont(fichier, taille, drapeaux or "OUTLINE")
    end
    return _G[nom] and nom or "NumberFontNormalSmall"
end

local function Pastille(parent)
    local p = CreateFrame("Frame", nil, parent)
    -- La souris montre l'infobulle, mais les clics passent au travers
    -- (on peut toujours cliquer le monde derriere).
    p:EnableMouse(true)
    if p.SetMouseClickEnabled then p:SetMouseClickEnabled(false) end
    p:SetScript("OnEnter", function(self) pcall(Bulle, self) end)
    p:SetScript("OnLeave", function() GameTooltip:Hide() end)
    -- Meme habillage que les onglets ronds des suivis : fond sombre, icone
    -- ronde, anneau dore du jeu (gris et epais quand absent).
    p.fond = p:CreateTexture(nil, "BACKGROUND")
    p.fond:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    p.fond:SetPoint("CENTER")
    p.bordure = p:CreateTexture(nil, "OVERLAY", nil, 1)
    p.bordure:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    p.bordure:SetPoint("TOPLEFT", p, "TOPLEFT", 0, 0)
    p.icone = p:CreateTexture(nil, "ARTWORK")
    p.icone:SetPoint("CENTER")
    p.icone:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    if p.CreateMaskTexture then
        local m = p:CreateMaskTexture()
        if m then
            m:SetTexture("Interface\\Masks\\CircleMaskScalable", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
            m:SetAllPoints(p.icone)
            p.icone:AddMaskTexture(m)
        end
    end
    local ok, cd = pcall(CreateFrame, "Cooldown", nil, p, "CooldownFrameTemplate")
    if ok and cd then
        p.recharge = cd
        cd:SetAllPoints(p.icone)
        if cd.SetSwipeTexture then pcall(cd.SetSwipeTexture, cd, "Interface\\Masks\\CircleMaskScalable") end
        if cd.SetDrawEdge then cd:SetDrawEdge(false) end
        if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(false) end
        -- Chiffres du jeu un peu plus petits, pour tenir dans l'icone.
        if cd.SetCountdownFont then pcall(cd.SetCountdownFont, cd, "NumberFontNormalSmall") end
        cd:EnableMouse(false)
    end
    -- Chiffres au-dessus du cercle de recharge (sinon il les assombrit).
    p.dessus = CreateFrame("Frame", nil, p)
    p.dessus:SetAllPoints()
    p.dessus:SetFrameLevel(p:GetFrameLevel() + 5)
    p.dessus:EnableMouse(false)
    p.compte = p.dessus:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    p.compte:SetPoint("BOTTOMRIGHT", 2, -2)
    -- La duree, sans unite : au centre de l'icone ou a l'exterieur.
    p.duree = p.dessus:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    p.duree:SetPoint("CENTER", p, "CENTER", 0, 0)
    -- Proportions des onglets des suivis (bouton 24 : fond 19, icone 16,
    -- anneau 41 pose en haut a gauche).
    function p.Taille(self, t)
        self:SetSize(t, t)
        -- Chiffres proportionnes a l'icone : plus petits dedans (ils doivent
        -- tenir dans l'image), un peu plus grands dehors.
        if self.tailleChiffres ~= t then
            self.tailleChiffres = t
            local nom = A.PoliceChiffres(t)
            if nom then
                self.duree:SetFontObject(_G[nom])
                if self.recharge and self.recharge.SetCountdownFont then pcall(self.recharge.SetCountdownFont, self.recharge, nom) end
            end
        end
        self.fond:SetSize(t * 19 / 24, t * 19 / 24)
        self.icone:SetSize(t * 16 / 24, t * 16 / 24)
        self.bordure:SetSize(t * 41 / 24, t * 41 / 24)
    end
    p:Hide()
    return p
end

-- Etat d'une pastille : actif (anneau dore), absent (gris), nuisible (rouge).
local function Cercler(p, etat)
    if etat == "absent" then
        p.bordure:SetDesaturated(true)
        p.bordure:SetVertexColor(0.75, 0.75, 0.75, 1)
        p.icone:SetDesaturated(true)
    elseif etat == "dispo" then
        -- Dans les sacs, pas encore pris : l'objet en couleur, l'anneau
        -- gris (l'anneau dore est pour ce qui est actif sur vous).
        p.bordure:SetDesaturated(true)
        p.bordure:SetVertexColor(0.75, 0.75, 0.75, 1)
        p.icone:SetDesaturated(false)
    elseif etat == "nuisible" then
        p.bordure:SetDesaturated(false)
        p.bordure:SetVertexColor(1, 0.25, 0.2, 1)
        p.icone:SetDesaturated(false)
    else
        p.bordure:SetDesaturated(false)
        p.bordure:SetVertexColor(1, 1, 1, 1)
        p.icone:SetDesaturated(false)
    end
end

-- Pour le bouton des buffs : la meme pastille que celles de l'anneau.
A.Pastille, A.Cercler = function(parent) return Pastille(parent) end, function(p, etat) return Cercler(p, etat) end

local anneau = {}
local function Prendre(liste, i, parent)
    liste[i] = liste[i] or Pastille(parent)
    return liste[i]
end

-- ---------------------------------------------------------------------------
-- 1. L'anneau : tous les buffs, sans les lire
-- ---------------------------------------------------------------------------

-- Duree restante sans unite : 57 qui ne bouge pas, ce sont des minutes.
local function Court(reste)
    if reste >= 3600 then return tostring(math.floor(reste / 3600)) end
    if reste >= 60 then return tostring(math.floor(reste / 60)) end
    return tostring(math.max(0, math.floor(reste)))
end

local function PoserRecharge(p, expiration, duree, place, idAura)
    -- Le chiffre seul (sans unite), dans l'icone ou a l'exterieur selon le
    -- reglage. Valeurs secretes (combat) : le cercle et les chiffres du jeu
    -- (dans l'icone), sinon rendre faux pour recopier le texte du jeu.
    local r = Reglages()
    place = place or r.dureePlace
    -- Sans duree : ni chiffre ni cercle.
    if place == "aucune" then
        if p.recharge then p.recharge:Clear() end
        p.cdExp, p.cdDur = nil, nil
        return true
    end
    local dedans = place == "interieur"
    local lisible = type(expiration) == "number" and not Secret(expiration) and not Secret(duree)
    if lisible and expiration > 0 then p.duree:SetText(Court(expiration - GetTime())) end
    if not p.recharge then return lisible end
    if p.recharge.SetReverse then p.recharge:SetReverse(r.remplissage == "progressif") end
    if lisible then
        -- Meme duree que la derniere fois : on ne relance pas le cercle (il
        -- resterait desynchronise de son chiffre).
        if p.cdExp == expiration and p.cdDur == duree and p.cdJeu == false then return true end
        p.cdExp, p.cdDur, p.cdJeu = expiration, duree, false
        p.recharge:Clear()
        if p.recharge.SetHideCountdownNumbers then p.recharge:SetHideCountdownNumbers(true) end
        if duree and duree > 0 and expiration > 0 then
            if p.recharge.SetCooldownFromExpirationTime then
                pcall(p.recharge.SetCooldownFromExpirationTime, p.recharge, expiration, duree)
            else
                pcall(p.recharge.SetCooldown, p.recharge, expiration - duree, duree)
            end
        end
        return true
    end
    -- Valeurs secretes : on confie la duree au cadre de recharge du jeu, qui
    -- sait l'afficher sans qu'on la lise (objet de duree de l'aura, ou
    -- expiration secrete).
    p.cdExp, p.cdDur, p.cdJeu = nil, nil, true
    local pose = false
    local C = _G.C_UnitAuras
    if idAura ~= nil and C and C.GetAuraDuration and p.recharge.SetCooldownFromDurationObject then
        pose = pcall(function()
            local objet = C.GetAuraDuration("player", idAura)
            if objet == nil then error("rien") end
            p.recharge:SetCooldownFromDurationObject(objet)
        end)
    end
    if not pose and expiration ~= nil and duree ~= nil and p.recharge.SetCooldownFromExpirationTime then
        pose = pcall(p.recharge.SetCooldownFromExpirationTime, p.recharge, expiration, duree)
    end
    if p.recharge.SetHideCountdownNumbers then p.recharge:SetHideCountdownNumbers(not (pose and dedans)) end
    -- Chiffres du jeu dans l'icone : fait. Sinon, le texte du jeu (Recopier).
    return pose and dedans
end

-- Seulement ce qui compte en combat : les pistages (herbes, minerais,
-- betes...) n'ont rien a faire dans l'anneau. Reconnus hors combat par leur
-- sort ; leur numero d'aura est retenu pour les ecarter aussi en combat.
local PISTAGES = {
    [2383] = true, [2580] = true, [2481] = true, [1494] = true, [19883] = true, [19884] = true,
    [19885] = true, [19880] = true, [19878] = true, [19882] = true, [19879] = true, [5225] = true,
    [5502] = true, [5500] = true, [43308] = true,
}
local exclus, iconesExclues = {}, {}
-- Un petit sort choisi ou retire : on oublie ce qui avait ete ecarte.
function A.OublierEcartes() exclus, iconesExclues = {}, {} end
-- Sort ecarte de l'anneau : pistage, ou petit sort non choisi.
local function EcarteParSort(sort)
    if PISTAGES[sort] then return true end
    for _, p in ipairs(D.SUIVIS) do
        if not D.Choisi(p) then for _, id in ipairs(p.ids) do if id == sort then return true end end end
    end
    return false
end

local function Exclu(id, icone)
    if id ~= nil and not Secret(id) and exclus[id] then return true end
    if icone ~= nil and not Secret(icone) and iconesExclues[icone] then return true end
    return false
end

-- Source 1 : ce que l'interface de programmation du jeu donne aux add-ons :
-- les ameliorations, puis les ameliorations nuisibles.
local function DepuisLeJeu()
    local liste, erreur = {}, nil
    local C = _G.C_UnitAuras
    if not (C and C.GetAuraDataByIndex) then return liste, "absent" end
    -- Pistage lance en combat : la liste ne dit plus quel sort c'est. On le
    -- demande directement par son sort ; ce que le jeu laisse lire (numero
    -- d'aura, icone) suffit a l'ecarter tout de suite.
    -- Les petits sorts non choisis s'ecartent de la meme facon.
    local ecartes = {}
    for sort in pairs(PISTAGES) do ecartes[sort] = true end
    for _, p in ipairs(D.SUIVIS) do
        if not D.Choisi(p) then for _, id in ipairs(p.ids) do ecartes[id] = true end end
    end
    -- En combat, le jeu interdit la liste : on recopie alors ses boutons,
    -- reconnus a leur image. Les images de ces sorts sont connues d'avance :
    -- un pistage lance en combat est ecarte quand meme.
    for sort in pairs(ecartes) do
        local icone = D.Icone(sort)
        if icone and icone ~= "Interface\\Icons\\INV_Misc_QuestionMark" and not Secret(icone) then iconesExclues[icone] = true end
    end
    if C.GetPlayerAuraBySpellID then
        for sort in pairs(ecartes) do
            local ok, a = pcall(C.GetPlayerAuraBySpellID, sort)
            if ok and type(a) == "table" then
                if a.auraInstanceID ~= nil and not Secret(a.auraInstanceID) then exclus[a.auraInstanceID] = true end
                if a.icon ~= nil and not Secret(a.icon) then iconesExclues[a.icon] = true end
            end
        end
    end
    for _, filtre in ipairs({ "HELPFUL", "HARMFUL" }) do
        for i = 1, 40 do
            local ok, a = pcall(C.GetAuraDataByIndex, "player", i, filtre)
            if not ok then erreur = tostring(a) break end
            if type(a) ~= "table" then break end
            local sort = a.spellId
            if sort ~= nil and not Secret(sort) and ecartes[sort] then
                if a.auraInstanceID ~= nil and not Secret(a.auraInstanceID) then exclus[a.auraInstanceID] = true end
                if a.icon ~= nil and not Secret(a.icon) then iconesExclues[a.icon] = true end
            elseif not Exclu(a.auraInstanceID, a.icon) then
                table.insert(liste, { index = i, id = a.auraInstanceID, icone = a.icon,
                    nom = (not Secret(a.name)) and a.name or nil, nuisible = filtre == "HARMFUL",
                    compte = a.applications, expiration = a.expirationTime, duree = a.duration })
            end
        end
        if erreur then break end
    end
    return liste, erreur
end

-- Source 2 : les boutons du cadre des ameliorations du jeu, tels qu'il les
-- affiche. On ne lit rien : on recopie l'icone, la duree et le nombre de
-- charges, tels quels, dans nos pastilles.
-- Un bouton n'est pris qu'une fois : le cadre des effets nuisibles du jeu
-- peut redonner les memes boutons que celui des ameliorations.
local function BoutonsDe(cadre, prefixe, liste, nuisible, pris)
    local avant = #liste
    local function Prendre(b)
        if pris[b] then return end
        local ok, vu = pcall(b.IsShown, b)
        if ok and vu == true then pris[b] = true table.insert(liste, b) b.suiteNuisible = nuisible end
    end
    if cadre and type(cadre.auraFrames) == "table" then
        for _, b in ipairs(cadre.auraFrames) do Prendre(b) end
    end
    if #liste == avant then
        for i = 1, 40 do
            local b = _G[prefixe .. i]
            if b then Prendre(b) end
        end
    end
end
local function BoutonsDuJeu()
    local liste, pris = {}, {}
    BoutonsDe(_G.BuffFrame, "BuffButton", liste, false, pris)
    local nAmeliorations = #liste
    BoutonsDe(_G.DebuffFrame, "DebuffButton", liste, true, pris)
    return liste, nAmeliorations
end

local function Champ(b, cle)
    return b[cle] or (b.GetName and b:GetName() and _G[b:GetName() .. cle]) or nil
end

local function DepuisLeCadreDuJeu()
    local liste = {}
    local rangAmelioration = 0
    for _, b in ipairs((BoutonsDuJeu())) do
        local e = { bouton = b }
        local icone = Champ(b, "Icon") or Champ(b, "icon")
        if icone and icone.GetTexture then
            local ok, t = pcall(icone.GetTexture, icone)
            if ok then e.icone = t end
        end
        local info = b.buttonInfo
        if type(info) == "table" then
            e.expiration, e.duree, e.id, e.index = info.expirationTime, info.duration, info.auraInstanceID, info.index
        end
        e.texteDuree = Champ(b, "Duration") or Champ(b, "duration")
        e.texteCompte = Champ(b, "Count") or Champ(b, "count")
        e.nuisible = b.suiteNuisible
        -- Un emplacement vide du cadre du jeu (pas d'image, ou image cachee)
        -- ne donne pas de cercle vide dans l'anneau.
        local vide = (e.icone == nil)
        if not vide and icone and icone.IsShown then
            local okV, vu = pcall(icone.IsShown, icone)
            if okV and vu == false then vide = true end
        end
        if not vide and not e.nuisible then rangAmelioration = rangAmelioration + 1 e.position = rangAmelioration end
        if not vide and not Exclu(e.id, e.icone) then table.insert(liste, e) end
    end
    return liste
end

local function Recopier(fs, source, chiffreSeul)
    fs:SetText("")
    if not (source and source.GetText) then return end
    local okv, vu = pcall(source.IsShown, source)
    if okv and vu == false then return end
    local ok, t = pcall(source.GetText, source)
    if ok and t ~= nil then
        pcall(fs.SetText, fs, t)
        -- Le chiffre seul, sans l'unite (si le jeu le laisse lire).
        if chiffreSeul then
            pcall(function()
                local n = t:match("%d+")
                if n then fs:SetText(n) end
            end)
        end
    end
end

local function Diag()
    local r = Reglages()
    r.diag = type(r.diag) == "table" and r.diag or {}
    return r.diag
end

-- ---------------------------------------------------------------------------
-- Les 16 places du cercle, toujours dans le meme ordre (depuis le point de
-- depart, dans le sens choisi) :
--   1. ce que le personnage se met lui-meme (un aspect, une aura, une
--      armure...) : une place par famille ; la derniere activee y reste,
--      grisee quand elle manque ;
--   2. nourriture, flacon ou elixir, potion (avec sa recharge) ;
--   3. les buffs que les classes du groupe peuvent donner ;
--   4. puis tout le reste a la file (procs, buffs recus, effets nuisibles en
--      rouge), chacun garde sa place tant qu'il est la.
-- Actif : en couleur ; absent : gris. Les places reservees sont relevees
-- hors combat (en combat, le jeu ne dit plus quel buff est lequel).
-- ---------------------------------------------------------------------------

local PLACES = 16

-- Les consommables autour du portrait du personnage : nourriture, flacon,
-- elixir, potions, sur un arc qui va de la gauche (juste au-dessus du
-- niveau) au haut du portrait, sans aller sur la droite (nom et barres).
-- L'ecart se calcule sur l'anneau de chaque icone (plus large que l'image) :
-- l'arc s'eloigne du portrait plutot que de serrer les icones.
-- Lecture : sur vous, anneau dore et le temps dans l'icone ; dans les sacs,
-- en couleur, anneau gris, « x14 » a l'exterieur de l'arc ; aucun, gris.
local portrait = { cadre = nil, p = {} }
local function PortraitJoueur()
    local pf = _G.PlayerFrame
    local c = pf and pf.PlayerFrameContainer
    return (c and c.PlayerPortrait) or _G.PlayerPortrait or pf
end
local DessinerPortrait
local StylerReserve -- plus bas
DessinerPortrait = function(liste, r)
    if not portrait.cadre then
        portrait.cadre = CreateFrame("Frame", "AuraCoreConsommables", UIParent)
        portrait.cadre:SetSize(1, 1)
        -- Avec le portrait, sous toutes les fenetres (jamais par-dessus).
        portrait.cadre:SetFrameStrata((_G.PlayerFrame and _G.PlayerFrame:GetFrameStrata()) or "LOW")
    end
    local cadre = portrait.cadre
    local ancre = PortraitJoueur()
    local n = #liste
    if not ancre or n == 0 or r.cache then cadre:Hide() return end
    cadre:ClearAllPoints()
    cadre:SetPoint("CENTER", ancre, "CENTER", 0, 0)
    cadre:SetFrameLevel(((_G.PlayerFrame and _G.PlayerFrame:GetFrameLevel()) or 1) + 10)
    cadre:Show()
    -- Taille reglee dans la fenetre (Consommables), sinon d'apres l'anneau.
    local t = tonumber(r.consoTaille) or math.max(24, math.floor((r.taille or 30) * 0.85 + 0.5))
    local w = (ancre.GetWidth and ancre:GetWidth()) or 60
    if not w or w <= 0 or w > 200 then w = 60 end
    local anneauIcone = t * 1.3           -- l'anneau dore autour de l'image
    local rayonPortrait = w / 2 * 1.12    -- le cadre dore du portrait
    local DE, A_ = 200, 60                -- de la gauche au haut
    local pas = n > 1 and math.min(40, (DE - A_) / (n - 1)) or 0
    -- Assez loin pour ne pas toucher le portrait, et pour que deux voisines
    -- ne se touchent pas (corde >= anneau + 4).
    local rayon = rayonPortrait + anneauIcone / 2 + 3
    if n > 1 then
        local besoin = (anneauIcone + 4) / (2 * math.sin(math.rad(pas) / 2))
        if besoin > rayon then rayon = besoin end
    end
    local debut = (n > 1) and (DE - (DE - A_ - pas * (n - 1)) / 2) or 130
    for i, e in ipairs(liste) do
        local p = portrait.p[i]
        if not p then p = Pastille(cadre) portrait.p[i] = p end
        p:SetParent(cadre)
        StylerReserve(p, e, r)
        p:Taille(t)
        local a = math.rad(debut - (i - 1) * pas)
        p:ClearAllPoints()
        p:SetPoint("CENTER", cadre, "CENTER", math.cos(a) * rayon, math.sin(a) * rayon)
        p.duree:ClearAllPoints()
        p.duree:SetPoint("CENTER", p, "CENTER", 0, 0)
        p.duree:SetTextColor(1, 1, 1)
        -- Le stock a l'exterieur de l'arc, dans l'axe de l'icone : jamais sur
        -- une voisine, jamais avec le temps.
        p.compte:SetFontObject("GameFontHighlightSmall")
        p.compte:ClearAllPoints()
        -- Colle a l'anneau, cote exterieur ; toujours affiche, meme x0, meme
        -- quand l'effet est sur vous (le temps est dans l'icone).
        local loin = anneauIcone / 2 + 3
        p.compte:SetPoint("CENTER", p, "CENTER", math.cos(a) * loin, math.sin(a) * loin)
        p.compte:SetText("x" .. tostring(tonumber(e.compte) or 0))
        local c = (tonumber(e.compte) or 0) > 0
        p.compte:SetTextColor(c and 1 or 0.6, c and 1 or 0.6, c and 1 or 0.6)
        A.Opacite(p, p.absent)
        p:Show()
    end
    for i = n + 1, #portrait.p do portrait.p[i]:Hide() end
end
local DessinerNuisibles -- plus bas
local reservees = {}     -- etat des places reservees (releve hors combat)
local placesFile = {}    -- [cle d'aura] = rang dans la file (place fixe)
local premierDessin = true

StylerReserve = function(p, e, r)
    p.aura, p.colonne = nil, e
    pcall(p.icone.SetTexture, p.icone, e.icone)
    -- Nourriture, flacon, potion : combien il en reste dans les sacs, meme un seul.
    -- Un seul chiffre par icone : sur vous, le temps restant ; dans les sacs,
    -- combien il en reste (le detail est dans l'infobulle).
    local seuil = e.conso and 0 or 1
    local montrerCompte = not (e.conso and e.actif)
    p.compte:SetText(montrerCompte and e.compte and e.compte > seuil and e.compte or "")
    p.duree:SetText("")
    p.icone:SetVertexColor(1, 1, 1)
    Cercler(p, e.actif and "actif" or (e.dispo and "dispo" or "absent"))
    -- Place active avec une duree (nourriture, flacon, buff recu...) : la
    -- duree restante, comme les autres icones. Sinon, pas de cercle.
    local avecDuree = e.actif and not e.potion and type(e.expiration) == "number" and e.expiration > 0
    if avecDuree then
        PoserRecharge(p, e.expiration, e.duree)
    elseif not e.potion and p.recharge then
        p.recharge:Clear()
        p.cdExp, p.cdDur = nil, nil
    end
    -- Potion : sa recharge tourne une fois bue.
    if e.potion and p.recharge then
        local f = (C_Container and C_Container.GetItemCooldown) or _G.GetItemCooldown
        if f then
            local ok, debut, duree = pcall(f, e.potion)
            if ok and type(debut) == "number" and type(duree) == "number" and duree > 0 then
                PoserRecharge(p, debut + duree, duree)
            end
        end
    end
    p.absent = not e.actif and not e.dispo
end

local indexDes = {}
local temps = {}   -- [nom] = { expiration, duree } (releve hors combat)
local function MesBuffs()
    indexDes = {}
    local t, ids = {}, {}
    temps = {}
    local C = _G.C_UnitAuras
    for i = 1, 40 do
        if not (C and C.GetAuraDataByIndex) then break end
        local ok, a = pcall(C.GetAuraDataByIndex, "player", i, "HELPFUL")
        if not ok or not a then break end
        local nom = a.name
        if nom and not Secret(nom) then
            t[nom] = a.icon or true
            indexDes[nom] = i
            if a.auraInstanceID ~= nil and not Secret(a.auraInstanceID) then ids[nom] = a.auraInstanceID end
            if not Secret(a.expirationTime) and not Secret(a.duration) then temps[nom] = { a.expirationTime, a.duration } end
        end
    end
    return t, ids
end

local function Premier(liste, buffs)
    for _, id in ipairs(liste) do
        local nom = D.Nom(id)
        if nom and buffs[nom] then return buffs[nom], id, nom end
    end
    return nil, liste[1], nil
end

-- Le personnage connait-il ce sort (un des rangs) ?
local function Connu(liste)
    for _, id in ipairs(liste) do
        local nom = D.Nom(id)
        if nom and _G.GetSpellInfo then
            local ok, n = pcall(_G.GetSpellInfo, nom)
            if ok and n then return true end
        end
        if _G.IsPlayerSpell and _G.IsPlayerSpell(id) then return true end
    end
    return false
end

local function Compter(objet)
    local f = (C_Item and C_Item.GetItemCount) or _G.GetItemCount
    if not f then return 0 end
    local ok, n = pcall(f, objet)
    return ok and tonumber(n) or 0
end

local ORDRE_CLASSES = { "PRIEST", "MAGE", "DRUID", "PALADIN", "WARRIOR", "HUNTER", "SHAMAN", "WARLOCK", "ROGUE" }
local function ClassesDuGroupe()
    local classes = {}
    local _, moi = UnitClass("player")
    if moi then classes[moi] = true end
    local raid = _G.IsInRaid and _G.IsInRaid()
    for i = 1, (_G.GetNumGroupMembers and _G.GetNumGroupMembers()) or 0 do
        local unite = raid and ("raid" .. i) or ("party" .. i)
        if UnitExists(unite) then
            local _, c = UnitClass(unite)
            if c then classes[c] = true end
        end
    end
    return classes, moi
end

local function Relever()
    local r = Reglages()
    r.derniers = type(r.derniers) == "table" and r.derniers or {}
    local buffs, ids = MesBuffs()
    reservees = {}
    local function Noter(nom)
        local e = reservees[#reservees]
        if e and nom then
            e.idAura = ids[nom]
            local d = temps[nom]
            if d then e.expiration, e.duree = d[1], d[2] end
        end
    end
    local classes, moi = ClassesDuGroupe()
    -- 1. Ce que le personnage se met lui-meme : la derniere activee reste.
    for g, famille in ipairs((moi and D.SOI[moi]) or {}) do
        if Connu(famille) then
            local b, id, nom = Premier(famille, buffs)
            local cle = moi .. g
            if nom then r.derniers[cle] = id end
            local montre = (nom and id) or r.derniers[cle] or famille[1]
            table.insert(reservees, { icone = (type(b) ~= "boolean" and b) or D.Icone(montre), actif = nom ~= nil,
                sort = montre, classe = moi, nom = nom, index = nom and indexDes[nom], soi = true })
            Noter(nom)
        end
    end
    -- 2. Nourriture, flacon ou elixir, potion.
    -- Trois etats, partout pareils : actif sur vous (anneau dore, temps
    -- restant), dans les sacs mais pas pris (couleur, anneau gris, nombre),
    -- rien dans les sacs (gris).
    local function DansLesSacs(objet)
        local n = Compter(objet)
        if n <= 0 then return nil end
        local icone = (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(objet)) or (_G.GetItemIcon and _G.GetItemIcon(objet))
        return n, icone
    end
    local b, id, nom = Premier(D.NOURRITURE, buffs)
    -- La nourriture garde toujours le symbole du jeu pour « nourriture »
    -- (l'assiette), pas l'image d'un plat : on la reconnait d'un coup d'oeil.
    local eN = { icone = "Interface\\Icons\\Spell_Misc_Food", actif = nom ~= nil,
        titre = T("Nourriture", "Food"), nom = nom, index = nom and indexDes[nom], conso = true }
    -- (Pas « a and f() » : en Lua, cela ne garde que la premiere valeur, et
    -- le total etait perdu.)
    local objetN, nN
    if D.NourritureDesSacs then objetN, nN = D.NourritureDesSacs() end
    if objetN then
        eN.objet, eN.compte = objetN, nN
        if not eN.actif then
            local _, ic = DansLesSacs(objetN)
            eN.dispo = true
        end
    end
    table.insert(reservees, eN)
    Noter(nom)
    -- Flacon et elixir, chacun sa place : un flacon dure deux heures et
    -- reste apres la mort ; un elixir dure moins longtemps et tombe a la
    -- mort. Chaque objet appris dans les sacs est range par son nom.
    local function Place(genre, connus, titre, iconeVide)
        local bb, _, nn = Premier(connus, buffs)
        local apprises = D.ConsoApprises and D.ConsoApprises() or {}
        local actifs = {}
        if nn then table.insert(actifs, nn) end
        for effet, objet in pairs(apprises) do
            if buffs[effet] and D.GenreConso(objet) == genre and effet ~= nn then
                table.insert(actifs, effet)
                if not nn then bb, nn = buffs[effet], effet end
            end
        end
        local e = { icone = (type(bb) ~= "boolean" and bb) or iconeVide, actif = nn ~= nil,
            titre = titre, nom = nn, actifs = actifs, index = nn and indexDes[nn], conso = true }
        local total, meilleur, icM = 0, nil, nil
        for _, objet in pairs(apprises) do
            if D.GenreConso(objet) == genre then
                local n, ic = DansLesSacs(objet)
                if n then
                    total = total + n
                    if not meilleur then meilleur, icM = objet, ic end
                end
            end
        end
        if meilleur then
            e.objet, e.compte = meilleur, total
            if not e.actif then e.dispo, e.icone = true, icM or e.icone end
        end
        table.insert(reservees, e)
        Noter(nn)
    end
    Place("flacon", D.FLACONS, T("Flacon", "Flask"), "Interface\\Icons\\INV_Potion_62")
    Place("elixir", D.ELIXIRS, T("Élixir", "Elixir"), "Interface\\Icons\\INV_Potion_97")
    -- Les potions se boivent en combat, une a la fois (recharge commune de
    -- deux minutes) : une place pour les soins, une pour le mana si la
    -- classe en a.
    local function Potion(liste, titre, iconeVide)
        for _, objet in ipairs(liste) do
            local n, ic = DansLesSacs(objet)
            if n then
                table.insert(reservees, { icone = ic, dispo = true, compte = n, potion = objet, conso = true, titre = titre })
                return
            end
        end
        table.insert(reservees, { icone = iconeVide, actif = false, potion = liste[#liste], compte = 0, conso = true, titre = titre })
    end
    Potion(D.POTIONS_SOINS, T("Potion de soins", "Healing potion"), "Interface\\Icons\\INV_Potion_51")
    local okM, maxMana = pcall(UnitPowerMax, "player", 0)
    if okM and type(maxMana) == "number" and not Secret(maxMana) and maxMana > 0 then
        Potion(D.POTIONS_MANA, T("Potion de mana", "Mana potion"), "Interface\\Icons\\INV_Potion_76")
    end
    -- 3. Les vrais buffs de groupe : ceux que les classes du groupe peuvent
    -- donner (gris s'ils manquent), et ceux qu'on a recus d'un passant.
    for _, classe in ipairs(ORDRE_CLASSES) do
        local recu = false
        for _, alternatives in ipairs(D.GROUPE[classe] or {}) do
            if select(3, Premier(alternatives, buffs)) then recu = true end
        end
        if classes[classe] or recu then
            for _, alternatives in ipairs(D.GROUPE[classe] or {}) do
                if D.Choisi(alternatives) and (classe ~= moi or Connu(alternatives)) and (classes[classe] or select(3, Premier(alternatives, buffs))) then
                    local bb, idd, nn = Premier(alternatives, buffs)
                    table.insert(reservees, { icone = (type(bb) ~= "boolean" and bb) or D.Icone(idd), actif = nn ~= nil,
                        sort = idd, classe = classe, nom = nn, index = nn and indexDes[nn], groupe = true })
                    Noter(nn)
                end
            end
        end
    end
end

-- Une icone qui vient d'arriver dans la file clignote deux fois.
local function Signaler(p)
    if not p.signal then
        p.signal = p:CreateAnimationGroup()
        p.signal:SetLooping("BOUNCE")
        local a = p.signal:CreateAnimation("Alpha")
        a:SetFromAlpha(1)
        a:SetToAlpha(0.25)
        a:SetDuration(0.25)
    end
    p.signal:Stop()
    p.signal:Play()
    if C_Timer and C_Timer.After then C_Timer.After(1, function() if p.signal then p.signal:Stop() end end) end
end

-- Cle d'une aura dans la file : son numero, sinon son image (en combat,
-- le numero est cache). Jamais son rang : un proc qui arrive decalerait
-- tous les suivants, qui clignoteraient comme s'ils venaient d'arriver.
local function CleAura(e, i)
    if e.id ~= nil and not Secret(e.id) then return "id" .. tostring(e.id) end
    if e.icone ~= nil and not Secret(e.icone) then return "ic" .. tostring(e.icone) end
    return "rang" .. i
end

-- Le cercle des effets nuisibles, concentrique : dedans ou dehors, depart
-- sur un des huit points (cardinaux et diagonales), dans un sens ou dans
-- l'autre. Le premier arrive prend la place 1, le suivant la 2, et ainsi de
-- suite (sans trou : quand un effet part, les suivants avancent).
local nuisibles = {}
local ordreNuisibles = {}
local DEPARTS = { haut = 90, hautdroite = 45, droite = 0, basdroite = 315, bas = 270, basgauche = 225, gauche = 180, hautgauche = 135 }
local ECHELLES = { petite = 0.8, meme = 1, grande = 1.25 }
DessinerNuisibles = function(r, presents, rayonPrincipal, tPrincipal)
    local t = math.floor(tPrincipal * (ECHELLES[r.nuisiblesTaille] or 1) + 0.5)
    local dehors = r.nuisiblesPlace == "dehors"
    -- Jamais de contact entre les deux cercles : demi-anneau de chacun, plus
    -- un espace, plus la place des chiffres ecrits entre les deux.
    local ecart = tPrincipal * 0.55 + t * 0.55 + 10
    if dehors and r.dureePlace == "exterieur" then ecart = ecart + tPrincipal / 3 + 10 end
    if not dehors and r.nuisiblesDuree == "exterieur" then ecart = ecart + t / 3 + 10 end
    local rayon = dehors and (rayonPrincipal + ecart) or (rayonPrincipal - ecart)
    -- Ordre d'arrivee : ceux deja la gardent leur rang, les nouveaux a la fin.
    local la = {}
    for _, x in ipairs(presents) do la[x.cle] = x.e end
    local garde = {}
    for _, cle in ipairs(ordreNuisibles) do if la[cle] then table.insert(garde, cle) la[cle .. "#vu"] = true end end
    local neufs = {}
    for _, x in ipairs(presents) do if not la[x.cle .. "#vu"] then table.insert(garde, x.cle) neufs[x.cle] = true end end
    ordreNuisibles = garde
    local depart = DEPARTS[r.nuisiblesDepart] or 270
    local signe = (r.nuisiblesSens == "antihoraire") and 1 or -1
    -- Autant de places que le cercle en contient sans que les icones se
    -- touchent (un cercle interieur trop petit en a moins).
    local places = (rayon > 0) and math.floor(2 * math.pi * rayon / (t * 1.1 + 6)) or 0
    if places < 1 then places = (rayon > 0) and 1 or 0 end
    local pas = 360 / places
    local n = 0
    for rang, cle in ipairs(ordreNuisibles) do
        if rang > places then break end
        local e = la[cle]
        n = n + 1
        local p = Prendre(nuisibles, n, racine)
        p.aura, p.colonne, p.absent = e, nil, false
        pcall(p.icone.SetTexture, p.icone, e.icone)
        Cercler(p, "nuisible")
        p.icone:SetVertexColor(1, 1, 1)
        p.compte:SetText("")
        p.duree:SetText("")
        if e.bouton then
            Recopier(p.compte, e.texteCompte)
            if not PoserRecharge(p, e.expiration, e.duree, r.nuisiblesDuree, e.id) then Recopier(p.duree, e.texteDuree, true) end
        else
            pcall(function() if not Secret(e.compte) and (e.compte or 0) > 1 then p.compte:SetText(e.compte) end end)
            PoserRecharge(p, e.expiration, e.duree, r.nuisiblesDuree, e.id)
        end
        local a = math.rad(depart + signe * (rang - 1) * pas)
        p:Taille(t)
        p:ClearAllPoints()
        p:SetPoint("CENTER", racine, "CENTER", math.cos(a) * rayon, math.sin(a) * rayon)
        local ecartTexte = (r.nuisiblesDuree == "interieur") and 0 or (t * 0.5 + 9)
        p.duree:ClearAllPoints()
        p.duree:SetPoint("CENTER", p, "CENTER", math.cos(a) * ecartTexte, math.sin(a) * ecartTexte)
        p.duree:SetTextColor(1, 1, 1)
        p:SetAlpha(1)
        p:Show()
        if neufs[cle] and not premierDessin then Signaler(p) end
    end
    for i = n + 1, #nuisibles do nuisibles[i]:Hide() end
end

local function DessinerAnneau(r)
    local t = r.taille
    -- Les 16 places tiennent toujours : le cercle s'agrandit si la taille des
    -- icones l'exige, a partir du rayon minimum choisi.
    local rayon = math.max(r.rayon, (PLACES * (t * 1.1 + 6)) / (2 * math.pi))
    local depart = ({ haut = 90, droite = 0, bas = 270, gauche = 180 })[r.depart] or 90
    local signe = (r.sens == "antihoraire") and 1 or -1
    local pas = 360 / PLACES
    -- Les 16 angles, depuis le point de depart, dans le sens choisi.
    local angles = {}
    for k = 0, PLACES - 1 do angles[k + 1] = (depart + signe * k * pas) % 360 end
    -- Quarts reserves (haut, droite, bas ou gauche) : nourriture, flacon et
    -- potion d'un cote, buffs de groupe d'un autre, chacun ses trois places,
    -- dans le sens de lecture. Le reste prend les autres places.
    local DIR = { haut = 90, droite = 0, bas = 270, gauche = 180 }
    -- Les n places les plus proches du centre du quart (3 par defaut ; plus
    -- s'il y a plus de vrais buffs de groupe a poser).
    local function Quart(place, n)
        local q = DIR[place] or 270
        local function Ecart(a) return math.abs(((a - q + 180) % 360) - 180) end
        local tries = {}
        for _, a in ipairs(angles) do table.insert(tries, a) end
        table.sort(tries, function(x, y) return Ecart(x) < Ecart(y) end)
        local l = {}
        for k = 1, math.min(n or 3, #tries) do table.insert(l, tries[k]) end
        table.sort(l, function(x, y)
            local rx, ry = math.rad(x), math.rad(y)
            if place == "droite" or place == "gauche" then return math.sin(rx) > math.sin(ry) end
            return math.cos(rx) < math.cos(ry)
        end)
        return l
    end
    local pris = {}
    local nConso = 0
    for _, e in ipairs(reservees) do if e.conso then nConso = nConso + 1 end end
    local placesConso = (r.consoVisibles and not r.consoPortrait) and Quart(r.consoPlace, math.max(3, nConso)) or {}
    for _, a in ipairs(placesConso) do pris[a] = true end
    local placesGroupe = {}
    if r.groupeVisibles then
        local nGroupe = 0
        for _, e in ipairs(reservees) do if e.groupe then nGroupe = nGroupe + 1 end end
        for _, a in ipairs(Quart(r.groupePlace, math.max(3, math.min(5, nGroupe)))) do
            if not pris[a] then table.insert(placesGroupe, a) pris[a] = true end
        end
    end
    local autres = {}
    for _, a in ipairs(angles) do if not pris[a] then table.insert(autres, a) end end
    local function Poser(p, angle)
        local a = math.rad(angle)
        p:Taille(t)
        p:ClearAllPoints()
        p:SetPoint("CENTER", racine, "CENTER", math.cos(a) * rayon, math.sin(a) * rayon)
        -- La duree restante : en blanc, a l'exterieur du cercle, dans l'axe
        -- de l'icone (au-dessus en haut, en dessous en bas...).
        local ecart = (r.dureePlace == "interieur") and 0 or (t * 0.5 + 9)
        p.duree:ClearAllPoints()
        p.duree:SetPoint("CENTER", p, "CENTER", math.cos(a) * ecart, math.sin(a) * ecart)
        p.duree:SetTextColor(1, 1, 1)
        A.Opacite(p, p.absent)
        p:Show()
    end
    -- Disposition du reste : "reserve" (sa place a ce qu'on se met soi-meme,
    -- grisee si elle manque, puis la file), "suite" (chacun a la file, a
    -- place fixe), "equilibre" (repartis sur tout l'arc, ils bougent).
    local dispo = r.disposition or "reserve"
    local montrees, dejaNoms, dejaIds, dejaIcones = {}, {}, {}, {}
    -- La liste des ameliorations, lue d'abord : en combat, elle dit aussi
    -- (par leur image) quelles places reservees sont actives.
    local liste, source = {}, "jeu"
    local api, erreur = DepuisLeJeu()
    liste = api
    if #api == 0 then
        local natifs = DepuisLeCadreDuJeu()
        if #natifs > 0 then liste, source = natifs, "cadre" end
    end
    local enCombatR = InCombatLockdown and InCombatLockdown() or false
    -- Hors combat : pour chaque amelioration, dans l'ordre du jeu, si elle a
    -- deja sa place (reservee) ou si elle est ecartee (pistage, petit sort).
    -- En combat, le jeu cache tout (nom, numero, image) : ses boutons sont
    -- dans le meme ordre, les nouveaux (procs) a la suite. Le bouton n se
    -- cache donc si l'amelioration n l'etait avant le combat.
    local n, iConso, iGroupe, iAutre = 0, 0, 0, 0
    local enTrop, autourPortrait = {}, {}
    for _, e in ipairs(reservees) do
        local angle
        if e.conso then
            if r.consoVisibles and r.consoPortrait then
                -- Autour du portrait : hors du cercle, mais jamais en double dedans.
                table.insert(autourPortrait, e)
                if e.nom then dejaNoms[e.nom] = true end
                if e.idAura then dejaIds[e.idAura] = true end
                if e.icone ~= nil and type(e.icone) ~= "boolean" then dejaIcones[e.icone] = true end
            elseif r.consoVisibles then iConso = iConso + 1 angle = placesConso[iConso] end
        elseif e.groupe then
            if r.groupeVisibles then
                iGroupe = iGroupe + 1
                angle = placesGroupe[iGroupe]
                if not angle then table.insert(enTrop, e) end
            elseif dispo == "reserve" then
                table.insert(enTrop, e)
            end
        elseif e.soi and dispo == "reserve" then
            iAutre = iAutre + 1
            angle = autres[iAutre]
        end
        if angle then
            n = n + 1
            local p = Prendre(anneau, n, racine)
            StylerReserve(p, e, r)
            Poser(p, angle)
            if e.nom then dejaNoms[e.nom] = true end
            if e.idAura then dejaIds[e.idAura] = true end
            if e.icone ~= nil and type(e.icone) ~= "boolean" then dejaIcones[e.icone] = true end
        end
    end
    pcall(DessinerPortrait, autourPortrait, r)
    -- Buffs de groupe sans place dans leur quart : a la suite, apres le soi.
    for _, e in ipairs(enTrop) do
        iAutre = iAutre + 1
        local angle = autres[iAutre]
        if angle then
            n = n + 1
            local p = Prendre(anneau, n, racine)
            StylerReserve(p, e, r)
            Poser(p, angle)
            if e.nom then dejaNoms[e.nom] = true end
            if e.idAura then dejaIds[e.idAura] = true end
            if e.icone ~= nil and type(e.icone) ~= "boolean" then dejaIcones[e.icone] = true end
        end
    end
    -- Seulement ce qui a vraiment une place (dejaNoms) : en disposition
    -- "suite" ou "equilibre", un aspect n'a pas de place reservee, il est
    -- dans la file et ne doit pas etre cache en combat.
    if not enCombatR and source == "jeu" then
        local masque = {}
        local C = _G.C_UnitAuras
        for i = 1, 40 do
            local ok, a = pcall(C.GetAuraDataByIndex, "player", i, "HELPFUL")
            if not ok or type(a) ~= "table" then break end
            local nom = (not Secret(a.name)) and a.name or nil
            local sort = (not Secret(a.spellId)) and a.spellId or nil
            masque[i] = (nom and dejaNoms[nom]) or (sort and EcarteParSort(sort)) or false
        end
        A.masqueAvantCombat = masque
    end
    local debutFile = n
    local anglesFile = {}
    for i = iAutre + 1, #autres do table.insert(anglesFile, autres[i]) end
    -- La file : tout le reste, sans les pistages ni ce qui a deja sa place.
    local d = Diag()
    local enCombat = InCombatLockdown and InCombatLockdown() or false
    local boutons, nAm = BoutonsDuJeu()
    local nNuis = 0
    for _, e in ipairs(liste) do if e.nuisible then nNuis = nNuis + 1 end end
    if nNuis > 0 then d.derniersNuisibles = { combat = enCombat, n = nNuis, aPart = r.nuisiblesAPart } end
    d[enCombat and "combat" or "horsCombat"] = { api = #api, erreur = erreur, source = source, montres = #liste,
        natifs = #boutons, natifsAmeliorations = nAm, cadreHorsCombat = (not enCombat) and #DepuisLeCadreDuJeu() or nil }
    d.pire = nil
    -- Petits sorts des autres non choisis : ni dans la file, ni ailleurs.
    for _, p in ipairs(D.SUIVIS) do
        if not D.Choisi(p) then
            for _, id in ipairs(p.ids) do
                local nom = D.Nom(id)
                if nom then dejaNoms[nom] = true end
            end
        end
    end
    local libres = #anglesFile
    local vus, aPlacer = {}, {}
    -- Effets nuisibles : sur leur propre cercle, si l'option est cochee.
    local aPart = r.nuisiblesAPart and {} or nil
    -- Doublons : deja a sa place (par nom, numero ou image), ou deux fois le
    -- meme bouton recopie du jeu (meme image, sans numero lisible).
    local imagesVues = {}
    for i, e in ipairs(liste) do
        local ic = (e.icone ~= nil and not Secret(e.icone)) and e.icone or nil
        local idLisible = e.id ~= nil and not Secret(e.id)
        local masque = A.masqueAvantCombat
        local deja = (e.nom and dejaNoms[e.nom]) or (idLisible and dejaIds[e.id])
            or (enCombatR and e.position and masque and masque[e.position])
            or (ic and not e.nuisible and dejaIcones[ic])
            or (ic and not idLisible and imagesVues[ic])
        if ic then imagesVues[ic] = true end
        if not deja and aPart and e.nuisible then
            table.insert(aPart, { cle = CleAura(e, i), e = e })
            deja = true
        end
        if not deja then
            local cle = CleAura(e, i)
            vus[cle] = e
            if not placesFile[cle] then table.insert(aPlacer, cle) end
        end
    end
    -- Ceux qui sont partis liberent leur place ; les nouveaux prennent la
    -- premiere place libre ; les autres ne bougent pas.
    local prises = {}
    for cle, rang in pairs(placesFile) do
        if vus[cle] and rang <= libres then prises[rang] = cle else placesFile[cle] = nil end
    end
    local nouveaux = {}
    for _, cle in ipairs(aPlacer) do
        for rang = 1, libres do
            if not prises[rang] then
                prises[rang], placesFile[cle] = cle, rang
                nouveaux[cle] = true
                break
            end
        end
    end
    -- Equilibree : les presents se repartissent sur toutes les places libres.
    if dispo == "equilibre" then
        local presents = {}
        for rang = 1, libres do if prises[rang] then table.insert(presents, prises[rang]) end end
        local nb = #presents
        local neuf = {}
        for i, cle in ipairs(presents) do
            local rang = math.floor((i - 1) * libres / nb) + 1
            neuf[rang] = cle
            placesFile[cle] = rang
        end
        prises = neuf
    end
    local maxi = 0
    for rang = 1, libres do
        local cle = prises[rang]
        local p = Prendre(anneau, debutFile + rang, racine)
        if cle then
            local e = vus[cle]
            p.aura, p.colonne, p.absent = e, nil, false
            pcall(p.icone.SetTexture, p.icone, e.icone)
            Cercler(p, e.nuisible and "nuisible" or "actif")
            p.icone:SetVertexColor(1, 1, 1)
            p.compte:SetText("")
            p.duree:SetText("")
            if e.bouton then
                Recopier(p.compte, e.texteCompte)
                if not PoserRecharge(p, e.expiration, e.duree, nil, e.id) then Recopier(p.duree, e.texteDuree, true) end
            else
                pcall(function() if not Secret(e.compte) and (e.compte or 0) > 1 then p.compte:SetText(e.compte) end end)
                PoserRecharge(p, e.expiration, e.duree, nil, e.id)
            end
            Poser(p, anglesFile[rang])
            if nouveaux[cle] and not premierDessin then Signaler(p) end
            maxi = debutFile + rang
        else
            p:Hide()
        end
    end
    for i = debutFile + libres + 1, #anneau do anneau[i]:Hide() end
    DessinerNuisibles(r, aPart or {}, rayon, t)
    premierDessin = false
end

-- ---------------------------------------------------------------------------
-- Infobulles
-- ---------------------------------------------------------------------------

local function BulleDAura(id, index, nuisible)
    local G = GameTooltip
    local filtre = nuisible and "HARMFUL" or "HELPFUL"
    local parId = nuisible and G.SetUnitDebuffByAuraInstanceID or G.SetUnitBuffByAuraInstanceID
    if id ~= nil and parId then
        if pcall(parId, G, "player", id, filtre) then return true end
    end
    if index ~= nil and G.SetUnitAura then
        if pcall(G.SetUnitAura, G, "player", index, filtre) then return true end
    end
    return false
end

Bulle = function(p)
    local G = GameTooltip
    G:SetOwner(p, "ANCHOR_RIGHT")
    local a, e = p.aura, p.colonne
    if a then
        local index = a.index
        if index == nil and a.bouton and a.bouton.GetID then index = a.bouton:GetID() end
        if not BulleDAura(a.id, index, a.nuisible) then
            G:SetText(a.nuisible and T("Amélioration nuisible", "Debuff") or T("Amélioration", "Buff"), 1, 0.82, 0)
        end
    elseif e then
        local vert, gris = { 0.3, 1, 0.3 }, { 0.6, 0.6, 0.6 }
        if e.potion then
            if (e.compte or 0) == 0 or not pcall(G.SetItemByID, G, e.potion) then G:SetText(e.titre or T("Potion", "Potion"), 1, 0.82, 0) end
            if (e.compte or 0) > 0 then
                G:AddLine(T("Dans vos sacs : ", "In your bags : ") .. tostring(e.compte), unpack(vert))
            else
                G:AddLine(T("Aucune dans vos sacs", "None in your bags"), unpack(gris))
            end
            if p.cdExp and p.cdExp > GetTime() then
                G:AddLine(T("Bue : utilisable de nouveau quand le cercle est plein.", "Drunk : usable again when the circle is full."), 1, 1, 1, true)
            end
        elseif e.sort then
            if not pcall(G.SetSpellByID, G, e.sort) then G:SetText(D.Nom(e.sort) or "?", 1, 0.82, 0) end
            local classe = (_G.LOCALIZED_CLASS_NAMES_MALE and _G.LOCALIZED_CLASS_NAMES_MALE[e.classe]) or e.classe
            G:AddLine(T("Donné par : ", "Given by : ") .. tostring(classe), 1, 1, 1)
            if e.actif then G:AddLine(T("Actif", "Active"), unpack(vert)) else G:AddLine(T("Absent", "Missing"), unpack(gris)) end
        else
            G:SetText(e.titre or "", 1, 0.82, 0)
            local nomObjet = e.objet and ((_G.C_Item and _G.C_Item.GetItemNameByID and _G.C_Item.GetItemNameByID(e.objet))
                or (_G.GetItemInfo and _G.GetItemInfo(e.objet))) or nil
            if e.actif then
                for _, n in ipairs(e.actifs or { e.nom }) do
                    G:AddLine(T("Sur vous : ", "On you : ") .. tostring(n or ""), unpack(vert))
                end
                G:AddLine(T("Le cercle montre le temps qu'il reste.", "The circle shows the time left."), 0.7, 0.7, 0.7, true)
            elseif e.dispo then
                G:AddLine(T("Pas pris : il y en a dans vos sacs", "Not taken : some in your bags"), 1, 0.82, 0)
            else
                G:AddLine(T("Pas pris, et aucun dans vos sacs", "Not taken, and none in your bags"), unpack(gris))
            end
            if (e.compte or 0) > 0 then
                G:AddLine(T("Dans vos sacs : ", "In your bags : ") .. tostring(e.compte) .. (nomObjet and ("  " .. nomObjet) or ""), 1, 1, 1)
            end
        end
        if InCombatLockdown and InCombatLockdown() and not e.potion then
            G:AddLine(T("État relevé avant le combat.", "State read before combat."), 0.6, 0.6, 0.6)
        end
    end
    -- Toute infobulle de l'anneau dit qu'elle vient d'AuraCore (le nom a la
    -- couleur de sa famille, comme partout dans la suite).
    local S = NS.suite or _G.CoreSuite
    if S and S.InfosDe then G:AddLine(S.InfosDe("AuraCore"), 0.6, 0.6, 0.6) end
    G:Show()
end

-- ---------------------------------------------------------------------------
-- Dessin
-- ---------------------------------------------------------------------------

-- Initiation de QuestCore : l'anneau n'apparait qu'une fois AuraCore utile.
local function SuiteVerrou(addon)
    local S = _G.CoreSuite
    if not (S and S.Verrou) then return false end
    local ok, v = pcall(S.Verrou, addon)
    return ok and v == true
end
function A.Dessiner()
    local r = Reglages()
    racine:ClearAllPoints()
    racine:SetPoint("CENTER", UIParent, "CENTER", 0, r.hauteur)
    if r.cache or SuiteVerrou("AuraCore") then
        racine:Hide()
        if portrait.cadre then portrait.cadre:Hide() end
        return
    end
    racine:Show()
    -- Opacite generale de l'anneau (moins intrusif) ; les absents restent gris.
    racine:SetAlpha(r.opaciteAnneau)
    if not (InCombatLockdown and InCombatLockdown()) then pcall(Relever) end
    DessinerAnneau(r)
end

local attente = 0
racine:SetScript("OnUpdate", function(_, ecoule)
    attente = attente - (ecoule or 0)
    if attente > 0 then return end
    attente = 0.25
    local ok, souci = pcall(A.Dessiner)
    if not ok then
        -- Jamais d'echec silencieux : signale une fois par souci different.
        if souci ~= A.dernierSouci and NS.base and NS.base.NoterIncident then NS.base.NoterIncident("anneau", souci) end
        A.dernierSouci = souci
    end
end)

-- Pour l'initiation de QuestCore : AuraCore ne s'ouvre a un debutant que
-- quand il lui sert (un buff a poser sur les autres, un consommable dans
-- les sacs). Lecture seule, aucune action protegee.
_G.AuraCoreAPI = _G.AuraCoreAPI or {}
-- Un vrai buff de sa classe, a lancer sur les autres, est-il connu ?
-- Rend vrai et le nom du sort.
_G.AuraCoreAPI.BuffConnu = function()
    local _, classe = UnitClass("player")
    for _, e in ipairs(D.GROUPE[classe] or {}) do
        if Connu(e.ids or {}) then return true, D.Nom((e.ids or {})[1]) end
    end
    return false
end
-- Une nourriture, une potion, un elixir ou un flacon dans les sacs ?
_G.AuraCoreAPI.ConsommableDansLesSacs = function()
    local ok, objet = pcall(D.NourritureDesSacs)
    if ok and objet then return true end
    for _, id in ipairs(D.POTIONS or {}) do if Compter(id) > 0 then return true end end
    local C = _G.C_Container
    local nbCases = (C and C.GetContainerNumSlots) or _G.GetContainerNumSlots
    local idDe = (C and C.GetContainerItemID) or _G.GetContainerItemID
    local info = (_G.C_Item and _G.C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant
    if not (nbCases and idDe and info) then return false end
    -- Consommables (classe 0) : potion 1, elixir 2, flacon 3, nourriture 5.
    local SOUS = { [1] = true, [2] = true, [3] = true, [5] = true }
    for sac = 0, 4 do
        local okN, n = pcall(nbCases, sac)
        for case = 1, (okN and tonumber(n)) or 0 do
            local okI, id = pcall(idDe, sac, case)
            if okI and id then
                local okT, _, _, _, _, _, classeO, sousO = pcall(info, id)
                if okT and classeO == 0 and SOUS[sousO] then return true end
            end
        end
    end
    return false
end
