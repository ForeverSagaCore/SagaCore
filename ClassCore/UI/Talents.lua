local _, NS = ...

-- Les talents, dans ClassCore : les trois arbres cote a cote sur le
-- parchemin, chaque talent a sa place, avec les cadres, chiffres et fleches
-- de la fenetre de talents du jeu. En haut a droite, une liste : Principale,
-- Secondaire (une fois debloquee), Simulation (un essai sur le meme arbre).
-- Dessous : les modeles conseilles qui vont a l'arbre du jeu.
--
-- WoW Forever donne les talents par le systeme des traits (C_Traits), comme
-- l'interface du jeu (Blizzard_PlayerSpells, version camelot).

NS.talents = {}
local Ta = NS.talents
local T = NS.T
local function Signe()
    local S = NS.suite or _G.CoreSuite
    return (S and S.Signe and S.Signe("ClassCore")) or "ClassCore"
end

local BOUTON = 40
local ICONE = 36
-- Mise en page : les constantes de la charte et des outils de page (O).
local CH = NS.charte or {}
local ECART = CH.ECART or 8                  -- entre deux boutons voisins
local ESPACE_SECTION = CH.ESPACE_SECTION or 14
local HAUTEUR_LIGNE = 20                     -- une ligne de texte (comme CraftCore et QuestCore)
local HAUTEUR_RANGEE = 24                    -- une rangee de reglage (O.Rangee)
local ECART_RANGEE = 6                       -- entre deux rangees (O.Rangee)
local HAUTEUR_CONTROLE = CH.HAUTEUR_BOUTON or 22
local LARGEUR_LISTE = 200                    -- une liste deroulante de la suite
-- Une liste sur une ligne de titre : centree sur le titre, elle finit au-dessus
-- de son filet (la liste fait 26 de haut, le filet est 22 sous le titre).
local HAUSSE_TITRE = 5
local JAUNE = { 1, 0.82, 0 }
local VERT = { 0.12, 1, 0.12 }
local GRIS = { 0.5, 0.5, 0.5 }
local BLANC = { 1, 1, 1 }

local function Pc(f, ...)
    if type(f) ~= "function" then return nil end
    local r = { pcall(f, ...) }
    if not r[1] then return nil end
    return unpack(r, 2, 20)
end

local function Atlas(nom)
    local C = _G.C_Texture
    if not (C and C.GetAtlasInfo) then return false end
    local ok, info = pcall(C.GetAtlasInfo, nom)
    return ok and info ~= nil
end

local function NomSort(id)
    if not id then return nil end
    local CSp = _G.C_Spell
    local n = CSp and Pc(CSp.GetSpellName, id)
    if not n and _G.GetSpellInfo then n = Pc(_G.GetSpellInfo, id) end
    return n
end

local function IconeSort(id)
    if not id then return nil end
    local CSp = _G.C_Spell
    local i = CSp and Pc(CSp.GetSpellTexture, id)
    if not i and _G.GetSpellTexture then i = Pc(_G.GetSpellTexture, id) end
    return i
end

-- ---------------------------------------------------------------------------
-- Lecture : une structure { v = 2, arbres = { { nom, icone, points, talents } },
-- aretes = { { de, vers } }, restants, largeur, hauteur }. Chaque talent :
-- { id (noeud), nom, icone, sort, x, y (position du jeu), arbre, rangee,
--   colonne, rang, max }.
-- ---------------------------------------------------------------------------

-- Valeurs proches regroupees (a 15 points pres : une meme rangee ou
-- colonne du jeu), puis la premiere et le pas le plus petit entre groupes.
local function Grille(valeurs)
    local tri = {}
    for v in pairs(valeurs) do table.insert(tri, v) end
    table.sort(tri)
    local groupes = {}
    for _, v in ipairs(tri) do
        if #groupes == 0 or v - groupes[#groupes] >= 15 then table.insert(groupes, v) end
    end
    local pas
    for i = 2, #groupes do
        local d = groupes[i] - groupes[i - 1]
        if not pas or d < pas then pas = d end
    end
    return groupes[1] or 0, pas or 60
end

function Ta.NombreDeGroupes()
    local n = Pc(_G.GetNumSpecGroups)
    return tonumber(n) or 1
end

function Ta.GroupeActif()
    local CS = _G.C_SpecializationInfo
    return tonumber(CS and Pc(CS.GetActiveSpecGroup)) or 1
end

local function ConfigDuGroupe(groupe)
    local CS, CC = _G.C_SpecializationInfo, _G.C_ClassTalents
    if groupe == Ta.GroupeActif() and CC then
        local c = Pc(CC.GetActiveConfigID)
        if c then return c end
    end
    return CS and Pc(CS.GetCombatConfigIDForSpecGroup, groupe) or nil
end

function Ta.Lire(groupe)
    groupe = groupe or Ta.GroupeActif()
    local CT = _G.C_Traits
    if type(CT) ~= "table" or not CT.GetTreeNodes or not CT.GetNodeInfo then return nil end
    local config = ConfigDuGroupe(groupe)
    if not config then return nil end
    local info = Pc(CT.GetConfigInfo, config)
    local arbreID = type(info) == "table" and type(info.treeIDs) == "table" and info.treeIDs[1]
    if not arbreID then return nil end

    local s = { v = 2, arbres = {}, aretes = {} }
    local parGroupe, groupes = {}, {}
    local affichages = Pc(CT.GetGroupDisplayInfoByTreeID, arbreID)
    for _, d in ipairs(type(affichages) == "table" and affichages or {}) do
        if d.groupID then
            local a = { nom = d.displayName, icone = d.icon, points = 0, talents = {} }
            table.insert(s.arbres, a)
            a.rangArbre = #s.arbres
            parGroupe[d.groupID] = a
            table.insert(groupes, d.groupID)
        end
    end
    if #groupes > 0 and CT.GetGroupCurrencyInfo then
        local monnaies = Pc(CT.GetGroupCurrencyInfo, config, groupes)
        for _, gi in ipairs(type(monnaies) == "table" and monnaies or {}) do
            local a = parGroupe[gi.traitNodeGroupID]
            local c = a and type(gi.currencyInfos) == "table" and gi.currencyInfos[1]
            if c then a.points = tonumber(c.spent) or 0 end
        end
    end
    local seul
    if #s.arbres == 0 then
        seul = { nom = "", points = 0, talents = {}, rangArbre = 1 }
        table.insert(s.arbres, seul)
    end
    if CT.GetTreeCurrencyInfo then
        local m = Pc(CT.GetTreeCurrencyInfo, config, arbreID, false)
        local c = type(m) == "table" and m[1]
        if type(c) == "table" then s.restants = tonumber(c.quantity) end
    end

    local noeuds = Pc(CT.GetTreeNodes, arbreID)
    local xs, ys = {}, {}
    for _, id in ipairs(type(noeuds) == "table" and noeuds or {}) do
        local ni = Pc(CT.GetNodeInfo, config, id)
        if type(ni) == "table" and (ni.ID or 0) ~= 0 and ni.isVisible ~= false and ni.posX and ni.posY then
            local a = seul
            for _, g in ipairs(type(ni.groupIDs) == "table" and ni.groupIDs or {}) do
                if parGroupe[g] then a = parGroupe[g] break end
            end
            if a then
                local entree = (type(ni.activeEntry) == "table" and ni.activeEntry.entryID)
                    or (type(ni.entryIDs) == "table" and ni.entryIDs[1])
                local ei = entree and Pc(CT.GetEntryInfo, config, entree)
                local di = type(ei) == "table" and ei.definitionID and Pc(CT.GetDefinitionInfo, ei.definitionID)
                local sort = type(di) == "table" and (di.spellID or di.overriddenSpellID) or nil
                local nom = (type(di) == "table" and di.overrideName) or NomSort(sort)
                local t = { id = id, nom = nom or "?", icone = (type(di) == "table" and di.overrideIcon) or IconeSort(sort),
                    sort = sort, x = ni.posX / 10, y = ni.posY / 10, arbre = a.rangArbre,
                    rang = tonumber(ni.currentRank or ni.ranksPurchased) or 0, max = tonumber(ni.maxRanks) or 1 }
                table.insert(a.talents, t)
                xs[t.x] = true
                ys[t.y] = true
                for _, e in ipairs(type(ni.visibleEdges) == "table" and ni.visibleEdges or {}) do
                    if e.targetNode then table.insert(s.aretes, { de = id, vers = e.targetNode }) end
                end
            end
        end
    end
    -- Rangees et colonnes de la grille du jeu (4 colonnes par arbre). Les
    -- noeuds isoles, loin de leur arbre (noeuds techniques du jeu), sont
    -- ecartes : ils ne sont pas des talents a placer.
    local _, pasX = Grille(xs)
    local _, pasY = Grille(ys)
    local pas = math.max(pasX, pasY)
    for _, a in ipairs(s.arbres) do
        local gardes = {}
        for _, t in ipairs(a.talents) do
            local proche = false
            for _, u in ipairs(a.talents) do
                if u ~= t and math.sqrt((u.x - t.x) ^ 2 + (u.y - t.y) ^ 2) <= 2.3 * pas then proche = true break end
            end
            if proche then table.insert(gardes, t) end
        end
        a.talents = gardes
    end
    local y0
    for _, a in ipairs(s.arbres) do for _, t in ipairs(a.talents) do if not y0 or t.y < y0 then y0 = t.y end end end
    y0 = y0 or 0
    for _, a in ipairs(s.arbres) do
        local x0
        for _, t in ipairs(a.talents) do if not x0 or t.x < x0 then x0 = t.x end end
        for _, t in ipairs(a.talents) do
            t.colonne = math.floor((t.x - (x0 or 0)) / pasX + 0.5) + 1
            t.rangee = math.floor((t.y - y0) / pasY + 0.5) + 1
        end
        table.sort(a.talents, function(p, q) if p.rangee ~= q.rangee then return p.rangee < q.rangee end return p.colonne < q.colonne end)
        if a.points == 0 then for _, t in ipairs(a.talents) do a.points = a.points + (t.rang or 0) end end
    end
    for i = #s.arbres, 1, -1 do if #s.arbres[i].talents == 0 then table.remove(s.arbres, i) end end
    if #s.arbres == 0 then return nil end
    for k, a in ipairs(s.arbres) do
        a.rangArbre = k
        for _, t in ipairs(a.talents) do t.arbre = k end
    end
    return s
end

-- Les rangs d'une structure : { [id] = rang }.
function Ta.Rangs(s)
    local r = {}
    for _, a in ipairs(s and s.arbres or {}) do for _, t in ipairs(a.talents) do r[t.id] = t.rang or 0 end end
    return r
end

local function Base()
    ClassCoreDB = type(ClassCoreDB) == "table" and ClassCoreDB or {}
    return ClassCoreDB
end

-- Releve du personnage connecte (ses deux specialisations) et de l'arbre de
-- sa classe (pour le simulateur, depuis n'importe quel personnage).
function Ta.Releve()
    local cle = NS.ClePersonnage()
    if not cle then return end
    local s1 = Ta.Lire(1)
    if not s1 then return end
    local db = Base()
    db.persos = type(db.persos) == "table" and db.persos or {}
    local p = db.persos[cle] or {}
    db.persos[cle] = p
    p.talents = { v = 2, groupes = { s1, Ta.NombreDeGroupes() > 1 and Ta.Lire(2) or nil }, actif = Ta.GroupeActif() }
    local classe = NS.etat and NS.etat.Classe and NS.etat.Classe()
    if classe then
        db.arbresClasse = type(db.arbresClasse) == "table" and db.arbresClasse or {}
        db.arbresClasse[classe] = s1
    end
end

-- La structure montree pour un profil et un groupe (1 principale, 2 secondaire).
function Ta.Structure(profil, groupe)
    if not profil then return nil end
    if profil.connecte then return Ta.Lire(groupe) end
    local p = NS.quetes.Persos()[profil.cle or ""]
    local tt = type(p) == "table" and p.talents
    if type(tt) == "table" and tt.v == 2 and type(tt.groupes) == "table" then return tt.groupes[groupe or 1] end
    return nil
end

function Ta.GroupesDuProfil(profil)
    if not profil then return 1 end
    if profil.connecte then return Ta.NombreDeGroupes() end
    local p = NS.quetes.Persos()[profil.cle or ""]
    local tt = type(p) == "table" and p.talents
    return (type(tt) == "table" and type(tt.groupes) == "table" and tt.groupes[2]) and 2 or 1
end

-- L'arbre d'une classe, sans les rangs d'un personnage (simulateur).
function Ta.ArbreDeClasse(classe, profil)
    if profil and profil.connecte and profil.classe == classe then
        local s = Ta.Lire(1)
        if s then return s end
    end
    local db = Base()
    return type(db.arbresClasse) == "table" and db.arbresClasse[classe or ""] or nil
end

-- ---------------------------------------------------------------------------
-- Regles : 5 points par rangee dans l'arbre, les fleches demandent le talent
-- de depart au maximum.
-- ---------------------------------------------------------------------------

local function Index(s)
    if s._index then return s._index, s._pre end
    local idx, pre = {}, {}
    for _, a in ipairs(s.arbres) do for _, t in ipairs(a.talents) do idx[t.id] = t end end
    for _, e in ipairs(s.aretes or {}) do
        pre[e.vers] = pre[e.vers] or {}
        table.insert(pre[e.vers], e.de)
    end
    s._index, s._pre = idx, pre
    return idx, pre
end

local function PointsAvant(s, rangs, k, rangee)
    local n = 0
    for _, t in ipairs(s.arbres[k] and s.arbres[k].talents or {}) do
        if t.rangee < rangee then n = n + (rangs[t.id] or 0) end
    end
    return n
end

function Ta.Ouvert(s, rangs, t)
    if PointsAvant(s, rangs, t.arbre, t.rangee) < (t.rangee - 1) * 5 then return false end
    local idx, pre = Index(s)
    for _, de in ipairs(pre[t.id] or {}) do
        local src = idx[de]
        if src and (rangs[de] or 0) < (src.max or 1) then return false end
    end
    return true
end

function Ta.Depenses(s, rangs)
    local n, parArbre = 0, {}
    for k, a in ipairs(s.arbres) do
        parArbre[k] = 0
        for _, t in ipairs(a.talents) do
            parArbre[k] = parArbre[k] + (rangs[t.id] or 0)
            n = n + (rangs[t.id] or 0)
        end
    end
    return n, parArbre
end

local function Valide(s, rangs)
    for _, a in ipairs(s.arbres) do
        for _, t in ipairs(a.talents) do
            if (rangs[t.id] or 0) > 0 and not Ta.Ouvert(s, rangs, t) then return false end
        end
    end
    return true
end

function Ta.Ajouter(s, rangs, t, budget)
    if (rangs[t.id] or 0) >= (t.max or 1) then return false end
    if budget and Ta.Depenses(s, rangs) >= budget then return false end
    if not Ta.Ouvert(s, rangs, t) then return false end
    rangs[t.id] = (rangs[t.id] or 0) + 1
    return true
end

function Ta.Retirer(s, rangs, t)
    if (rangs[t.id] or 0) <= 0 then return false end
    rangs[t.id] = rangs[t.id] - 1
    if not Valide(s, rangs) then rangs[t.id] = rangs[t.id] + 1 return false end
    return true
end

-- ---------------------------------------------------------------------------
-- Modeles conseilles (Data/Modeles.lua)
-- ---------------------------------------------------------------------------

-- La suite des talents d'un code, ou nil si l'arbre du jeu ne le permet pas.
function Ta.Decoder(s, code)
    if not (s and type(code) == "string") then return nil end
    local parCase = {}
    for _, a in ipairs(s.arbres) do
        for _, t in ipairs(a.talents) do parCase[a.rangArbre .. ":" .. t.rangee .. ":" .. t.colonne] = t end
    end
    -- Les points du code, dans l'ordre.
    local arbre, liste, ignores = 1, {}, 0
    for c in code:gmatch(".") do
        local k = ({ A = 1, B = 2, C = 3 })[c]
        if k then arbre = k
        else
            local i = tonumber(c, 36)
            if not i then return nil, "caractere " .. c end
            local case = arbre .. ":" .. (math.floor(i / 4) + 1) .. ":" .. (i % 4 + 1)
            local t = parCase[case]
            -- Une case que l'arbre de Forever n'a plus : ce point est ignore,
            -- le reste du modele est garde (modele adapte).
            if t then table.insert(liste, t) else ignores = ignores + 1 end
        end
    end
    -- L'ordre conseille, rendu possible : un point qui ne peut pas encore se
    -- placer (rangee pas ouverte, fleche) attend son tour, sans changer
    -- l'ordre des autres.
    local rangs, suite, place = {}, {}, {}
    local avance = true
    while avance do
        avance = false
        for i, t in ipairs(liste) do
            if not place[i] and Ta.Ajouter(s, rangs, t) then
                place[i] = true
                table.insert(suite, t)
                avance = true
                break
            end
        end
    end
    -- Les points qui ne peuvent jamais se placer sont ignores eux aussi.
    ignores = ignores + (#liste - #suite)
    if #suite == 0 then return nil, "aucun point" end
    return suite, rangs, ignores
end

-- Rangs finaux (un chiffre par talent, rangee puis colonne, arbres separes
-- par "-") : l'ordre des points en est deduit, l'arbre principal d'abord,
-- de haut en bas, chaque point des que sa rangee et ses fleches le permettent.
function Ta.DecoderRangs(s, code)
    if not (s and type(code) == "string") then return nil end
    local morceaux = {}
    for m in (code .. "-"):gmatch("([^-]*)-") do table.insert(morceaux, m) end
    local voulu, total, ignores = {}, {}, 0
    for k, chiffres in ipairs(morceaux) do
        local a = s.arbres[k]
        if chiffres ~= "" and not a then return nil, "arbre " .. k end
        total[k] = 0
        if a then
            for i = 1, #chiffres do
                local r = tonumber(chiffres:sub(i, i)) or 0
                local t = a.talents[i]
                -- Talent absent ou rang trop haut dans l'arbre de Forever :
                -- le surplus est ignore (modele adapte).
                if not t then ignores = ignores + r r = 0
                elseif r > (t.max or 1) then ignores = ignores + r - (t.max or 1) r = t.max or 1 end
                if t and r > 0 then voulu[t.id] = r total[k] = total[k] + r end
            end
        end
    end
    local ordre = {}
    for k in ipairs(s.arbres) do table.insert(ordre, k) end
    table.sort(ordre, function(x, y) if (total[x] or 0) ~= (total[y] or 0) then return (total[x] or 0) > (total[y] or 0) end return x < y end)
    local rangs, suite = {}, {}
    local reste = 0
    for _, n in pairs(voulu) do reste = reste + n end
    while reste > 0 do
        local pose = false
        for _, k in ipairs(ordre) do
            for _, t in ipairs(s.arbres[k].talents) do
                if (rangs[t.id] or 0) < (voulu[t.id] or 0) and Ta.Ajouter(s, rangs, t) then
                    table.insert(suite, t)
                    reste = reste - 1
                    pose = true
                    break
                end
            end
            if pose then break end
        end
        if not pose then ignores = ignores + reste break end
    end
    if #suite == 0 then return nil, "aucun point" end
    return suite, rangs, ignores
end

local ACTIVITES = {
    solo = function() return T("Montée de niveau", "Levelling") end,
    donjons = function() return T("Donjons en montée", "Dungeons while levelling") end,
    groupe = function() return T("Montée en groupe", "Group levelling") end,
    jce = function() return T("Raids et donjons (60)", "Raids and dungeons (60)") end,
    jcj = function() return T("JcJ", "PvP") end,
    farm = function() return T("Farm", "Farming") end,
    mes = function() return T("Mes modèles", "My builds") end,
    recus = function() return T("Modèles reçus", "Received builds") end,
}
local ORDRE_ACTIVITES = { "solo", "donjons", "groupe", "jce", "jcj", "farm", "mes", "recus" }
Ta.ACTIVITES, Ta.ORDRE_ACTIVITES = ACTIVITES, ORDRE_ACTIVITES

-- La cle d'un talent dans la grille (arbre:rangee:colonne), stable d'une
-- lecture a l'autre.
function Ta.CleTalent(t) return t.arbre .. ":" .. t.rangee .. ":" .. t.colonne end

-- L'ordre des points en code (une lettre par changement d'arbre, un
-- caractere par point : la case de la grille de 4 colonnes, en base 36).
function Ta.Coder(suite)
    local morceaux, arbre = {}, nil
    for _, t in ipairs(suite or {}) do
        local i = (t.rangee - 1) * 4 + (t.colonne - 1)
        if t.colonne > 4 or i > 35 then return nil end
        if t.arbre ~= arbre then arbre = t.arbre table.insert(morceaux, ({ "A", "B", "C" })[arbre] or "A") end
        table.insert(morceaux, string.sub("0123456789abcdefghijklmnopqrstuvwxyz", i + 1, i + 1))
    end
    return table.concat(morceaux)
end

-- L'ordre des points de la simulation : celui des clics, complete (s'il en
-- manque) par l'arbre principal d'abord, de haut en bas.
function Ta.OrdreSimulation(s)
    if not s then return {} end
    local idx = {}
    for _, a in ipairs(s.arbres) do for _, t in ipairs(a.talents) do idx[Ta.CleTalent(t)] = t end end
    local rangs, suite = {}, {}
    for _, cle in ipairs(Ta.sim.ordre or {}) do
        local t = idx[cle]
        if t and (rangs[t.id] or 0) < (Ta.sim.rangs[t.id] or 0) and Ta.Ajouter(s, rangs, t) then table.insert(suite, t) end
    end
    local reste = 0
    for _, a in ipairs(s.arbres) do for _, t in ipairs(a.talents) do reste = reste + math.max(0, (Ta.sim.rangs[t.id] or 0) - (rangs[t.id] or 0)) end end
    while reste > 0 do
        local pose = false
        for _, a in ipairs(s.arbres) do
            for _, t in ipairs(a.talents) do
                if (rangs[t.id] or 0) < (Ta.sim.rangs[t.id] or 0) and Ta.Ajouter(s, rangs, t) then
                    table.insert(suite, t) reste = reste - 1 pose = true break
                end
            end
            if pose then break end
        end
        if not pose then break end
    end
    return suite
end

-- La cle d'un modele conseille : son activite et son ordre de points, la
-- meme d'une version a l'autre (jamais son rang dans la liste, qui change
-- quand un modele s'ajoute).
function Ta.CleStandard(m)
    return "std|" .. tostring(m and m.activite or "") .. "|" .. tostring(m and (m.code or m.rangs) or "")
end

-- { { nom, icone, suite, rangs, repartition, modele } } pour une structure.
function Ta.Modeles(classe, s)
    local liste = {}
    if not s then return liste end
    local diag = {}
    local sources = {}
    for _, m in ipairs(NS.MODELES and NS.MODELES[classe or ""] or {}) do table.insert(sources, { m = m, cle = Ta.CleStandard(m) }) end
    for _, e in ipairs(NS.mesModeles and NS.mesModeles.Liste(classe) or {}) do table.insert(sources, e) end
    for _, src in ipairs(sources) do
        local m = src.m
        local suite, rangs, ignores
        if m.code then suite, rangs, ignores = Ta.Decoder(s, m.code) else suite, rangs, ignores = Ta.DecoderRangs(s, m.rangs) end
        if not suite and src.cle:sub(1, 4) == "std|" then table.insert(diag, tostring(m.code or m.rangs):sub(1, 14) .. " : " .. tostring(rangs)) end
        if suite then
            local _, parArbre = Ta.Depenses(s, rangs)
            local rep, principal, maxi = {}, 1, -1
            for k = 1, #s.arbres do
                table.insert(rep, tostring(parArbre[k] or 0))
                if (parArbre[k] or 0) > maxi then principal, maxi = k, parArbre[k] or 0 end
            end
            local a = s.arbres[principal] or s.arbres[1]
            local nom = m.nom or a.nom or ""
            if m.variante == "saignement" then nom = nom .. " " .. T("(saignements)", "(bleeds)") end
            if m.jusqua then nom = nom .. " " .. string.format(T("(jusqu'au niveau %d)", "(up to level %d)"), m.jusqua) end
            if m.auteur and m.activite == "recus" then nom = nom .. " " .. string.format(T("(de %s)", "(from %s)"), m.auteur) end
            if type(ignores) == "number" and ignores > 0 then nom = nom .. " " .. T("(adapté)", "(adapted)") end
            table.insert(liste, { nom = nom, icone = a.icone, suite = suite, rangs = rangs, arbre = principal, ignores = ignores,
                repartition = table.concat(rep, "/"), modele = m, cle = src.cle, index = src.index })
        end
    end
    -- Ce qui n'a pas pu se lire, garde pour corriger (sauvegardes).
    if #diag > 0 then
        local db = Base()
        db.diagModeles = type(db.diagModeles) == "table" and db.diagModeles or {}
        local grille = {}
        for _, a in ipairs(s.arbres) do
            for _, t in ipairs(a.talents) do table.insert(grille, a.rangArbre .. ":" .. t.rangee .. ":" .. t.colonne .. "=" .. tostring(t.nom) .. "/" .. tostring(t.max)) end
        end
        db.diagModeles[classe or "?"] = { echecs = diag, grille = table.concat(grille, ", ") }
    end
    return liste
end

-- Le prochain talent du modele pour des rangs donnes, ou nil (suivi complet).
function Ta.Prochain(modele, rangs)
    local vus = {}
    for _, t in ipairs(modele.suite) do
        vus[t.id] = (vus[t.id] or 0) + 1
        if vus[t.id] > (rangs[t.id] or 0) then return t end
    end
    return nil
end


-- ---------------------------------------------------------------------------
-- Les arbres, sur le parchemin : un titre par arbre (comme les rubriques de
-- la suite), puis ses talents a leur place, avec les cadres, chiffres et
-- fleches de la fenetre de talents du jeu.
-- ---------------------------------------------------------------------------

local function Police(fs, nom, repli)
    local o = _G[nom]
    if o then fs:SetFontObject(o) else fs:SetFontObject(repli) end
    fs.couleurPropre = true
end

local PAS = 56        -- ecart entre deux talents, comme dans le jeu
local HAUT_TITRE = 34 -- titre de l'arbre et son filet

local function Grille2(page)
    if page.grille then return page.grille end
    local g = CreateFrame("Frame", nil, page.zone)
    g:SetPoint("TOPLEFT", page.zone, "TOPLEFT", 0, 0)
    g.boutons, g.lignes, g.pointes, g.titres = {}, {}, {}, {}
    page.grille = g
    return g
end

local function TitreArbre(page, g, i)
    local t = g.titres[i]
    if t then return t end
    t = { fs = page.zone:CreateFontString(nil, "OVERLAY", "GameFontNormal"), filet = page.zone:CreateTexture(nil, "ARTWORK"),
          droite = page.zone:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall") }
    t.fs:SetJustifyH("LEFT") t.fs:SetWordWrap(false)
    t.droite:SetJustifyH("RIGHT") t.droite:SetWordWrap(false)
    g.titres[i] = t
    return t
end

local function BoutonTalent(g, i)
    local b = g.boutons[i]
    if b then return b end
    b = CreateFrame("Button", nil, g)
    b:SetSize(BOUTON, BOUTON)
    pcall(b.RegisterForClicks, b, "LeftButtonUp", "RightButtonUp")
    b.icone = b:CreateTexture(nil, "BACKGROUND", nil, 1)
    b.icone:SetSize(ICONE, ICONE)
    b.icone:SetPoint("CENTER")
    b.voile = b:CreateTexture(nil, "BORDER", nil, 1)
    b.voile:SetSize(ICONE, ICONE)
    b.voile:SetPoint("CENTER")
    b.voile:SetColorTexture(0, 0, 0, 1)
    b.bord = b:CreateTexture(nil, "ARTWORK")
    b.bord:SetPoint("CENTER")
    b.survol = b:CreateTexture(nil, "HIGHLIGHT")
    b.survol:SetPoint("CENTER")
    b.survol:SetBlendMode("ADD")
    b.survol:SetAlpha(0.5)
    b:SetHighlightTexture(b.survol)
    b.chiffre = b:CreateFontString(nil, "OVERLAY")
    Police(b.chiffre, "SystemFont16_Shadow_ThickOutline", "NumberFontNormal")
    b.chiffre:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 2, 3)
    b:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        local ok = false
        if self.t and self.t.sort and GameTooltip.SetSpellByID then ok = pcall(GameTooltip.SetSpellByID, GameTooltip, self.t.sort) end
        if not ok or GameTooltip:NumLines() == 0 then GameTooltip:AddLine(self.t and self.t.nom or "") end
        GameTooltip:AddLine(string.format(T("Rang %d sur %d", "Rank %d of %d"), self.rang or 0, self.t and self.t.max or 1), 1, 1, 1)
        if self.vise and self.vise > 0 then
            GameTooltip:AddLine(string.format(T("Votre modèle vise le rang %d.", "Your build aims for rank %d."), self.vise), 1, 0.82, 0)
        elseif self.vise and (self.rang or 0) > 0 then
            GameTooltip:AddLine(T("Hors de votre modèle.", "Off your build."), 1, 0.5, 0.25)
        end
        if self.aide then GameTooltip:AddLine(self.aide, 0.6, 0.6, 0.6) end
        if self.conseille then GameTooltip:AddLine(Signe() .. " : " .. T("le prochain point conseillé par votre modèle", "the next point suggested by your build"), 1, 1, 1, true) end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    b:SetScript("OnClick", function(self, souris) if self.auClic then self.auClic(self.t, souris == "RightButton") end end)
    g.boutons[i] = b
    return b
end

local ART = {
    max = "talents-node-square-yellow",
    ouvert = "talents-node-square-green",
    ferme = "talents-node-square-gray",
}

local function Habiller(b, etat)
    local atlas = ART[etat]
    if Atlas(atlas) then
        b.bord:SetAtlas(atlas, true)
        b.survol:SetAtlas(atlas, true)
    else
        b.bord:SetTexture("Interface\\Buttons\\UI-Quickslot2")
        b.bord:SetSize(64, 64)
        b.survol:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
        b.survol:SetSize(ICONE, ICONE)
    end
    local ferme = etat == "ferme"
    b.icone:SetDesaturated(ferme)
    b.voile:SetShown(ferme)
    b.voile:SetAlpha(ferme and 0.55 or 0)
end

-- Dessine une structure dans la zone de la page. o = { auClic, aide }.
-- Rend la hauteur occupee.
local function Dessiner(page, s, rangs, o)
    o = o or {}
    local zone = page.zone
    local g = Grille2(page)
    for _, b in ipairs(g.boutons) do b:Hide() end
    for _, l in ipairs(g.lignes) do l:Hide() end
    for _, a in ipairs(g.pointes) do a:Hide() end
    for _, t in ipairs(g.titres) do t.fs:Hide() t.filet:Hide() t.droite:Hide() end
    if not s or #s.arbres == 0 then g:Hide() return 0 end

    local largeur = (zone:GetWidth() or 780)
    local nA = #s.arbres
    local colonneL = math.floor(largeur / nA)
    local maxRangee, maxCol = 1, 4
    for _, a in ipairs(s.arbres) do
        for _, t in ipairs(a.talents) do
            maxRangee = math.max(maxRangee, t.rangee or 1)
            maxCol = math.max(maxCol, t.colonne or 1)
        end
    end
    -- Le pas du jeu, reduit seulement si les arbres ne tiennent pas.
    local pas = math.min(PAS, math.floor((colonneL - 24 - BOUTON) / math.max(maxCol - 1, 1)))
    -- Un peu plus petit que le jeu : l'arbre entier reste lisible.
    local k = math.min(0.8, pas / PAS)
    g:SetScale(k)
    local hauteur = HAUT_TITRE + 10 + (maxRangee - 1) * PAS * k + BOUTON * k + 12
    g:SetSize(largeur / k, hauteur / k)
    g:ClearAllPoints()
    g:SetPoint("TOPLEFT", zone, "TOPLEFT", 0, 0)

    local _, parArbre = Ta.Depenses(s, rangs)
    local parId, n = {}, 0
    for i, a in ipairs(s.arbres) do
        local x0 = (i - 1) * colonneL
        -- Le titre de l'arbre et ses points, comme une rubrique.
        local t = TitreArbre(page, g, i)
        t.fs:ClearAllPoints()
        t.fs:SetPoint("TOPLEFT", zone, "TOPLEFT", x0, 0)
        t.fs:SetWidth(colonneL - 90)
        t.fs:SetText(a.nom or "")
        t.droite:ClearAllPoints()
        t.droite:SetPoint("TOPRIGHT", zone, "TOPLEFT", x0 + colonneL - 16, -3)
        t.droite:SetWidth(80)
        local pts = parArbre[i] or 0
        t.droite:SetText(string.format(pts > 1 and T("%d points", "%d points") or T("%d point", "%d point"), pts))
        t.filet:ClearAllPoints()
        t.filet:SetPoint("TOPLEFT", t.fs, "TOPLEFT", 0, -22)
        t.filet:SetSize(colonneL - 16, 1)
        if NS.charte and NS.charte.TitreDeSection then pcall(NS.charte.TitreDeSection, t.fs, t.filet) end
        t.fs:Show() t.filet:Show() t.droite:Show()
        -- Les talents, centres dans la colonne de l'arbre.
        local largeurGrille = (maxCol - 1) * PAS * k + BOUTON * k
        local xg = x0 + math.floor((colonneL - 16 - largeurGrille) / 2)
        for _, ta in ipairs(a.talents) do
            n = n + 1
            local b = BoutonTalent(g, n)
            b:ClearAllPoints()
            local x = (xg + BOUTON * k / 2 + (ta.colonne - 1) * PAS * k) / k
            local y = (HAUT_TITRE + 10 + BOUTON * k / 2 + (ta.rangee - 1) * PAS * k) / k
            b:SetPoint("CENTER", g, "TOPLEFT", x, -y)
            b.t, b.rang, b.auClic, b.aide = ta, rangs[ta.id] or 0, o.auClic, o.aide
            b.icone:SetTexture(ta.icone or "Interface\\Icons\\INV_Misc_QuestionMark")
            local r = rangs[ta.id] or 0
            local etat = (r >= (ta.max or 1)) and "max" or (Ta.Ouvert(s, rangs, ta) and "ouvert" or "ferme")
            b.etat = etat
            Habiller(b, etat)
            -- Un seul code partout : le rang sur le maximum, dore au maximum,
            -- vert quand un point peut s'ajouter, blanc sinon ; rien sur un
            -- talent verrouille sans point. Jamais de transparence.
            b:SetAlpha(1)
            if etat == "ferme" and r == 0 then b.chiffre:SetText("")
            else
                b.chiffre:SetText(r .. "/" .. (ta.max or 1))
                local c = etat == "max" and JAUNE or (etat == "ouvert" and VERT or BLANC)
                b.chiffre:SetTextColor(c[1], c[2], c[3])
            end
            -- Le modele vise : une pastille du jeu au coin, verte quand il
            -- veut encore des points ici, rouge pour des points hors modele.
            local vise = o.cible and (o.cible[ta.id] or 0) or nil
            if not b.pastille then
                b.pastille = b:CreateTexture(nil, "OVERLAY", nil, 7)
                b.pastille:SetSize(14, 14)
                b.pastille:SetPoint("CENTER", b, "TOPLEFT", 4, -4)
            end
            if vise and vise > r then
                b.pastille:SetTexture("Interface\\COMMON\\Indicator-Green")
                b.pastille:Show()
            elseif vise and r > vise then
                b.pastille:SetTexture("Interface\\COMMON\\Indicator-Red")
                b.pastille:Show()
            else
                b.pastille:Hide()
            end
            b.vise = vise
            -- Le talent conseille : le halo dore du jeu.
            if not b.halo then
                b.halo = b:CreateTexture(nil, "OVERLAY", nil, 6)
                b.halo:SetPoint("CENTER")
                b.halo:SetSize(BOUTON * 1.5, BOUTON * 1.5)
                b.halo:SetTexture("Interface\\Buttons\\CheckButtonHilight")
                b.halo:SetBlendMode("ADD")
                b.halo:SetVertexColor(1, 0.82, 0)
            end
            -- Le halo pulse, comme dans la fenetre de talents du jeu.
            if not b.pulse and b.halo.CreateAnimationGroup then
                local ag = b.halo:CreateAnimationGroup()
                ag:SetLooping("BOUNCE")
                local a = ag:CreateAnimation("Alpha")
                a:SetFromAlpha(1) a:SetToAlpha(0.35) a:SetDuration(0.8)
                b.pulse = ag
            end
            local conseille = o.conseille ~= nil and o.conseille == ta.id
            b.halo:SetShown(conseille)
            if b.pulse then if conseille then b.pulse:Play() else b.pulse:Stop() end end
            b.conseille = o.conseille ~= nil and o.conseille == ta.id
            b:Show()
            parId[ta.id] = b
        end
    end

    -- Les fleches du jeu : jaunes une fois le depart au maximum, grises sinon.
    local nl = 0
    for _, e in ipairs(s.aretes or {}) do
        local b1, b2 = parId[e.de], parId[e.vers]
        if b1 and b2 and g.CreateLine then
            nl = nl + 1
            local l = g.lignes[nl]
            if not l then
                l = g:CreateLine(nil, "BORDER", nil, 2)
                if l then l:SetThickness(6) end
                g.lignes[nl] = l
            end
            local pt = g.pointes[nl]
            if not pt then
                pt = g:CreateTexture(nil, "BORDER", nil, 3)
                g.pointes[nl] = pt
            end
            if l then
                local actif = (b1.rang or 0) >= (b1.t.max or 1)
                local style = actif and "yellow" or (b2.etat == "ferme" and "locked" or "gray")
                if Atlas("talents-arrow-line-" .. style) then
                    l:SetAtlas("talents-arrow-line-" .. style)
                    pt:SetAtlas("talents-arrow-head-" .. style, true)
                else
                    local c = actif and JAUNE or GRIS
                    l:SetColorTexture(c[1], c[2], c[3], 1)
                    pt:SetColorTexture(c[1], c[2], c[3], 1)
                    pt:SetSize(10, 10)
                end
                local dc = (b1.t.colonne or 1) - (b2.t.colonne or 1)
                local dr = (b2.t.rangee or 1) - (b1.t.rangee or 1)
                local angle = math.atan2(dr, dc) -- de la fin vers le depart (haut positif)
                local dx, dy = math.cos(angle) * (BOUTON / 2 + 2), math.sin(angle) * (BOUTON / 2 + 2)
                l:SetStartPoint("CENTER", b1)
                l:SetEndPoint("CENTER", b2, dx, dy)
                pt:ClearAllPoints()
                pt:SetPoint("CENTER", b2, "CENTER", dx, dy)
                pt:SetRotation(angle - math.pi / 2)
                l:Show() pt:Show()
            end
        end
    end
    g:Show()
    return hauteur
end

-- ---------------------------------------------------------------------------
-- Les modeles, sous les arbres (lignes communes de ClassCore)
-- ---------------------------------------------------------------------------

Ta.sim = Ta.sim or { niveau = 60, rangs = {} }

local function Sous(page)
    if page.sous then return page.sous end
    local z = CreateFrame("Frame", nil, page.cadre)
    z:SetSize(page.zone:GetWidth() or 780, 20)
    page.sous = { zone = z }
    return page.sous
end

local function ChargerModele(m, classe)
    local budget = math.max(0, (Ta.sim.niveau or 60) - 9)
    Ta.sim.classe, Ta.sim.rangs, Ta.sim.ordre = classe, {}, {}
    for i, t in ipairs(m.suite) do
        if i > budget then break end
        Ta.sim.rangs[t.id] = (Ta.sim.rangs[t.id] or 0) + 1
        table.insert(Ta.sim.ordre, Ta.CleTalent(t))
    end
end
Ta.ChargerModele = ChargerModele

-- Les modeles conseilles : une rubrique, deux listes sur sa ligne de titre
-- (l'activite, puis la specialisation) et le modele choisi dessous. Choisir
-- charge le modele dans la simulation.
-- Le modele suivi, garde par classe (il survit au rechargement).
Ta.choix = setmetatable({}, { __index = function(_, k)
    local db = Base()
    db.choixModeles = type(db.choixModeles) == "table" and db.choixModeles or {}
    return db.choixModeles[k]
end, __newindex = function(_, k, v)
    local db = Base()
    db.choixModeles = type(db.choixModeles) == "table" and db.choixModeles or {}
    db.choixModeles[k] = v
end })

local function ModelesDispo(page, s, classe)
    page.cacheModeles = page.cacheModeles or {}
    local cle = tostring(classe) .. ":" .. tostring(s)
    if page.cacheModeles.cle ~= cle then page.cacheModeles = { cle = cle, liste = Ta.Modeles(classe, s) } end
    return page.cacheModeles.liste
end

-- Les anciennes cles ("std:3", "mes:2", "recu:1" : le rang dans une liste)
-- deviennent la cle stable du modele qu'elles designaient a cet instant.
-- Une cle qui ne designe plus rien est oubliee : aucun modele n'est alors
-- suivi, rien n'est choisi a la place du joueur.
local function MigrerChoix(classe)
    local c = Ta.choix[classe or ""]
    if type(c) ~= "table" or type(c.cle) ~= "string" then return end
    local genre, rang = c.cle:match("^(%a+):(%d+)$")
    if not genre then return end
    rang = tonumber(rang)
    local nouvelle
    if genre == "std" then
        local m = NS.MODELES and NS.MODELES[classe or ""] and NS.MODELES[classe or ""][rang]
        nouvelle = m and Ta.CleStandard(m) or nil
    elseif (genre == "mes" or genre == "recu") and NS.mesModeles and NS.mesModeles.CleAncienne then
        nouvelle = NS.mesModeles.CleAncienne(classe, genre, rang)
    end
    c.cle = nouvelle
    Ta.choix[classe or ""] = c
end
Ta.MigrerChoix = MigrerChoix

-- Le modele suivi : seulement celui que le joueur a choisi. Sans choix, aucun
-- modele (ni halo, ni prochain point).
local function ModeleChoisi(page, s, classe)
    local liste = ModelesDispo(page, s, classe)
    MigrerChoix(classe)
    local c = Ta.choix[classe or ""]
    local cle = type(c) == "table" and c.cle or nil
    if not cle then return nil, liste end
    for _, m in ipairs(liste) do if m.cle == cle then return m, liste end end
    return nil, liste
end

-- Le filtre d'activite de la liste des modeles : celui du joueur s'il a
-- encore des modeles, sinon aucun (tous les modeles).
local function FiltreActivite(liste, classe)
    local c = Ta.choix[classe or ""]
    local act = type(c) == "table" and c.activite or nil
    if not act then return nil end
    for _, m in ipairs(liste or {}) do if m.modele.activite == act then return act end end
    return nil
end

local function BlocModele(page, s, classe, rangs, simulation)
    local m, liste = ModeleChoisi(page, s, classe)
    if #liste == 0 then return nil end
    local titre = T("Modèle suivi", "Followed build")
    if not m then
        return { titre = titre, vide = T("Aucun : choisissez un modèle dans la liste à droite.", "None : pick a build in the list on the right.") }, nil
    end
    local droite
    if not simulation then
        local t = Ta.Prochain(m, rangs)
        droite = t and string.format(T("Prochain point : %s", "Next point : %s"), t.nom)
            or T("Modèle terminé : choisissez-en un plus long", "Build finished : pick a longer one")
    end
    return { titre = titre, lignes = { { icone = m.icone,
        texte = m.nom .. "  (" .. m.repartition .. ")", droite = droite, largeurDroite = 260,
        infobulle = function(tt)
            tt:AddLine(m.nom .. "  (" .. m.repartition .. ")")
            tt:AddLine(T("Un ordre de points conseillé, du premier au dernier. Quand vous avez un point à placer, le talent conseillé brille dans la fenêtre de talents du jeu et sur l'arbre ci-dessus.",
                "A suggested point order, first to last. When you have a point to place, the suggested talent glows in the game's talent window and on the tree above."), 1, 1, 1, true)
            tt:AddLine(T("« Essayer » le place dans la simulation, sans rien apprendre.", "« Try » places it in the simulation, nothing is learned."), 0.7, 0.7, 0.7, true)
        end,
        bouton = { texte = T("Essayer", "Try"), action = function()
            ChargerModele(m, classe)
            page.mode = "simulation"
        end } } } }, m
end

local function RendreSous(page, y, blocs)
    local sous = Sous(page)
    sous.zone:ClearAllPoints()
    sous.zone:SetPoint("TOPLEFT", page.zone, "TOPLEFT", 0, -y)
    sous.zone:SetWidth(page.zone:GetWidth() or 780)
    local F = NS.fenetre
    local h = (F and F.RendreBlocs) and F.RendreBlocs(sous, blocs or {}) or 0
    sous.zone:SetHeight(math.max(h, 1))
    return h
end

-- ---------------------------------------------------------------------------
-- La page Talents : une liste en haut a droite (Principale, Secondaire
-- quand elle est debloquee, Simulation). La simulation se fait sur le meme
-- arbre : clic pour un point, clic droit pour le retirer.
-- ---------------------------------------------------------------------------

-- Moins de points (niveau baisse) : les derniers talents partent, du haut de l'arbre.
local function Ajuster(s, budget)
    local garde = 0
    while Ta.Depenses(s, Ta.sim.rangs) > budget and garde < 200 do
        garde = garde + 1
        local retire = false
        for k = #s.arbres, 1, -1 do
            local liste = s.arbres[k].talents
            for i = #liste, 1, -1 do
                if Ta.Retirer(s, Ta.sim.rangs, liste[i]) then retire = true break end
            end
            if retire then break end
        end
        if not retire then break end
    end
end

-- Les prochains points d'un modele a partir de rangs donnes : n au plus,
-- chacun ouvert a son tour (palier et prerequis respectes, sinon la liste
-- s'arrete). { { t, rang, niveau } }, le niveau ou ce point se gagne.
function Ta.Prochains(modele, s, rangs, n, niveauPerso)
    local copie = {}
    for k, v in pairs(rangs or {}) do copie[k] = v end
    local depenses = Ta.Depenses(s, copie)
    local parId = {}
    for _, a in ipairs(s.arbres) do for _, t in ipairs(a.talents) do parId[t.id] = t end end
    local vus, liste = {}, {}
    for _, t in ipairs(modele.suite) do
        vus[t.id] = (vus[t.id] or 0) + 1
        if vus[t.id] > (copie[t.id] or 0) then
            local vrai = parId[t.id] or t
            if not Ta.Ouvert(s, copie, vrai) then break end
            copie[t.id] = (copie[t.id] or 0) + 1
            depenses = depenses + 1
            -- Le point numero N se gagne au niveau N + 9 ; deja gagne s'il
            -- en reste a placer.
            table.insert(liste, { t = vrai, rang = copie[t.id], niveau = math.max(depenses + 9, 10) })
            if #liste >= (n or 5) then break end
        end
    end
    return liste
end

local function NiveauDuProfil(p)
    if p.connecte and UnitLevel then
        local ok, n = pcall(UnitLevel, "player")
        if ok and type(n) == "number" and n > 0 then return n end
    end
    return tonumber(p.niveau) or 60
end

-- Le modele vise sous forme de rangs (l'arbre complet a atteindre).
local function Cible(m)
    if not m then return nil end
    local c = {}
    for _, t in ipairs(m.suite or {}) do c[t.id] = (c[t.id] or 0) + 1 end
    return c
end

-- Mes points hors du modele : ceux au-dela de ce qu'il veut.
local function HorsModele(s, rangs, cible)
    local n = 0
    for _, a in ipairs(s.arbres) do
        for _, t in ipairs(a.talents) do
            n = n + math.max(0, (rangs[t.id] or 0) - (cible[t.id] or 0))
        end
    end
    return n
end

local function Sous2(page, k)
    page.sousZones = page.sousZones or {}
    local z = page.sousZones[k]
    if not z then
        z = { zone = CreateFrame("Frame", nil, page.cadre) }
        page.sousZones[k] = z
    end
    return z
end

-- Rend des blocs de lignes a y (dans la zone de la page) ; leur hauteur.
local function Blocs(page, k, y, blocs)
    local sous = Sous2(page, k)
    sous.zone:ClearAllPoints()
    sous.zone:SetPoint("TOPLEFT", page.zone, "TOPLEFT", 0, -y)
    sous.zone:SetWidth(page.zone:GetWidth() or 780)
    sous.zone:SetHeight(1)
    local F = NS.fenetre
    local h = (F and F.RendreBlocs and blocs and #blocs > 0) and F.RendreBlocs(sous, blocs) or 0
    if not blocs or #blocs == 0 then F.RendreBlocs(sous, {}) end
    sous.zone:SetHeight(math.max(h, 1))
    return h
end

local function Poser(page, objet, y)
    objet:ClearAllPoints()
    objet:SetPoint("TOPLEFT", page.zone, "TOPLEFT", 0, -y)
end

function Ta.Page()
    local F = NS.fenetre
    return { cle = "talents", icone = "Interface\\Icons\\INV_Misc_Book_07",
        libelle = function() return T("Talents", "Talents") end,
        construire = function(page, O)
            Ta.pageActive = page
            page.t1 = O.Section()
            -- Une seule explication sous le titre : ou j'en suis.
            page.yIntro = page.y
            page.intro = O.Detail(HAUTEUR_LIGNE)
            page.intro:SetWordWrap(false)
            page.yAvant = page.y
            local function Contexte()
                local p = NS.fenetre.Profil() or {}
                local s = page.onglet == "simulation" and Ta.sim.structure or Ta.Structure(p, page.mode == "secondaire" and 2 or 1) or Ta.sim.structure
                return p, s
            end
            -- Deux onglets dans le parchemin : mes talents (le vrai), et la
            -- simulation (un arbre a part, pour essayer et preparer des modeles).
            page.ongletsZone = CreateFrame("Frame", nil, page.cadre)
            page.ongletsZone:SetSize(O.LARGEUR - 10, 30)
            page.onglets = {}
            for i, def in ipairs({ { "talents", T("Mes talents", "My talents") }, { "simulation", T("Simulation", "Simulation") } }) do
                local ok, o = pcall(CreateFrame, "Button", nil, page.ongletsZone, "PanelTopTabButtonTemplate")
                if not ok or not o then ok, o = pcall(CreateFrame, "Button", nil, page.ongletsZone, "PanelTabButtonTemplate") end
                if not ok or not o then o = CreateFrame("Button", nil, page.ongletsZone, "UIPanelButtonTemplate") end
                o:SetHeight(28)
                o.cle, o.libelle = def[1], def[2]
                o:SetScript("OnClick", function(self)
                    page.onglet = self.cle
                    if self.cle == "simulation" and not Ta.sim.niveau then Ta.sim.niveau = 60 end
                    if NS.fenetre.w then NS.fenetre.w.Rendre() end
                end)
                -- A la manette, LT / RT changent d'onglet : la croix ne s'y arrete pas.
                o.horsNavigation = true
                page.onglets[i] = o
            end
            page.changerOnglet = function(sens)
                local liste = { "talents", "simulation" }
                local rang = (page.onglet == "simulation") and 2 or 1
                rang = math.max(1, math.min(#liste, rang + sens))
                page.onglet = liste[rang]
                if page.onglet == "simulation" and not Ta.sim.niveau then Ta.sim.niveau = 60 end
            end
            -- La specialisation montree (seulement avec la double specialisation).
            page.rSpec = O.Rangee(HAUTEUR_RANGEE)
            page.choix = O.Segments(page.rSpec, function()
                return { { "principale", T("Principale", "Primary") }, { "secondaire", T("Secondaire", "Secondary") } }
            end, function() return page.mode == "secondaire" and "secondaire" or "principale" end,
            function(v) page.mode = v end)
            -- Le modele vise : l'activite, puis le modele, chacun sur sa rangee.
            page.rActivite = O.Rangee(HAUTEUR_RANGEE)
            page.choixActivite = O.Segments(page.rActivite, function()
                local p, s = Contexte()
                local l, vus = { { "", T("Toutes les activités", "All activities") } }, {}
                for _, m in ipairs(s and ModelesDispo(page, s, p.classe) or {}) do vus[m.modele.activite] = true end
                for _, a in ipairs(ORDRE_ACTIVITES) do
                    if vus[a] then table.insert(l, { a, ACTIVITES[a]() }) end
                end
                return l
            end, function()
                local p, s = Contexte()
                return FiltreActivite(s and ModelesDispo(page, s, p.classe) or {}, p.classe) or ""
            end, function(v)
                local p, s = Contexte()
                local c = Ta.choix[p.classe or ""] or {}
                c.activite = (v ~= "" and v) or nil
                -- Le modele vise le reste s'il est dans la nouvelle activite
                -- (en simulation, le modele suivi en vrai ne bouge pas).
                if c.activite and c.cle and page.onglet ~= "simulation" then
                    local garde = false
                    for _, m in ipairs(s and ModelesDispo(page, s, p.classe) or {}) do
                        if m.cle == c.cle and m.modele.activite == c.activite then garde = true end
                    end
                    if not garde then c.cle = nil end
                end
                Ta.choix[p.classe or ""] = c
                Ta.MettreEnAvant()
            end)
            page.rSpe = O.Rangee(HAUTEUR_RANGEE)
            page.choixSpe = O.Segments(page.rSpe, function()
                local p, s = Contexte()
                local liste = s and ModelesDispo(page, s, p.classe) or {}
                local filtre = FiltreActivite(liste, p.classe)
                local l = { { "", T("Aucun modèle", "No build") } }
                for _, m in ipairs(liste) do
                    if filtre == nil then
                        -- Toutes les activites : l'activite dit lequel est lequel.
                        local a = ACTIVITES[m.modele.activite]
                        table.insert(l, { m.cle, m.nom .. "  " .. m.repartition .. (a and ("  |cff999999" .. a() .. "|r") or "") })
                    elseif m.modele.activite == filtre then
                        table.insert(l, { m.cle, m.nom .. "  " .. m.repartition })
                    end
                end
                return l
            end, function()
                local p, s = Contexte()
                if page.onglet == "simulation" then return Ta.sim.modele or "" end
                local m = s and ModeleChoisi(page, s, p.classe)
                return m and m.cle or ""
            end, function(v)
                local p, s = Contexte()
                if page.onglet == "simulation" then
                    -- En simulation : le modele se charge sur l'arbre d'essai.
                    Ta.sim.modele = (v ~= "" and v) or nil
                    for _, m in ipairs(s and ModelesDispo(page, s, p.classe) or {}) do
                        if m.cle == v then ChargerModele(m, p.classe) Ta.sim.modele = v end
                    end
                    if v == "" then Ta.sim.rangs, Ta.sim.ordre = {}, {} end
                    return
                end
                local c = Ta.choix[p.classe or ""] or {}
                c.cle = (v ~= "" and v) or nil
                Ta.choix[p.classe or ""] = c
                Ta.MettreEnAvant()
            end)
            -- Essai seulement : le niveau, repartir de, mes modeles.
            page.rNiveau = O.Rangee(HAUTEUR_RANGEE)
            O.Curseur(page.rNiveau, 10, 60, 1, function() return Ta.sim.niveau or 60 end, function(v)
                Ta.sim.niveau = math.floor(tonumber(v) or 60)
                if Ta.sim.structure then Ajuster(Ta.sim.structure, Ta.sim.niveau - 9) end
            end, nil, nil, 5)
            -- L'essai : trois actions sur une rangee, importer sur une autre.
            page.rPoints = O.Rangee(HAUTEUR_RANGEE)
            page.exporter = O.Bouton(page.rPoints, 90, function() if NS.mesModeles then NS.mesModeles.Exporter() end end)
            page.exporter:SetPoint("RIGHT", page.rPoints, "RIGHT", -10, 0)
            page.enregistrer = O.Bouton(page.rPoints, 90, function() if NS.mesModeles then NS.mesModeles.Enregistrer() end end)
            page.enregistrer:SetPoint("RIGHT", page.exporter, "LEFT", -ECART, 0)
            page.vider = O.Bouton(page.rPoints, 90, function() Ta.sim.rangs = {} Ta.sim.ordre = {} Ta.sim.modele = nil end)
            page.vider:SetPoint("RIGHT", page.enregistrer, "LEFT", -ECART, 0)
            page.rMes = O.Rangee(HAUTEUR_RANGEE)
            page.importer = O.Bouton(page.rMes, 90, function() if NS.mesModeles then NS.mesModeles.Importer() end end)
            page.importer:SetPoint("RIGHT", page.rMes, "RIGHT", -10, 0)
            page.rChoisi = O.Rangee(HAUTEUR_RANGEE)
            page.supprimer = O.Bouton(page.rChoisi, 90, function() if NS.mesModeles and page.modeleChoisi then NS.mesModeles.Supprimer(page.modeleChoisi) end end)
            page.supprimer:SetPoint("RIGHT", page.rChoisi, "RIGHT", -10, 0)
            page.partager = O.Bouton(page.rChoisi, 90, function()
                if not (NS.mesModeles and page.modeleChoisi) then return end
                if page.modeleChoisi.modele.activite == "recus" then NS.mesModeles.Garder(page.modeleChoisi)
                else NS.mesModeles.Partager(page.modeleChoisi) end
            end)
            page.partager:SetPoint("RIGHT", page.supprimer, "LEFT", -ECART, 0)
            page.zone = O.Rangee(HAUTEUR_LIGNE)
            -- La legende, sous les arbres.
            page.legende = page.cadre:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            page.legende:SetJustifyH("LEFT")
            page.legende:SetWordWrap(false)
        end,
        rendre = function(page)
            F = NS.fenetre
            local p = F.Profil() or {}
            page.t1:SetText(T("Talents", "Talents"))
            local groupes = Ta.GroupesDuProfil(p)
            if page.mode == "secondaire" and groupes < 2 then page.mode = "principale" end
            page.mode = page.mode or "principale"
            if page.mode == "simulation" then page.mode, page.onglet = "principale", "simulation" end
            page.onglet = page.onglet or "talents"
            local simulation = page.onglet == "simulation"
            local niveau = NiveauDuProfil(p)

            -- Haut de page : l'explication, puis la specialisation (double
            -- specialisation seulement), puis la zone des arbres.
            -- Comme les onglets de CraftCore : le titre, son explication, puis
            -- les onglets ; le contenu de l'onglet commence dessous.
            page.intro:ClearAllPoints()
            page.intro:SetPoint("TOPLEFT", page.cadre, "TOPLEFT", 16, -(page.yIntro or page.yAvant))
            local yO = (page.yIntro or page.yAvant) + HAUTEUR_LIGNE + 6
            page.ongletsZone:ClearAllPoints()
            page.ongletsZone:SetPoint("TOPLEFT", page.cadre, "TOPLEFT", 0, -yO)
            page.ongletsZone:SetHeight(28)
            -- Onglets tous de la meme largeur, celle du libelle le plus long :
            -- jamais coupes.
            local mesure = page.mesureOnglet or page.ongletsZone:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            page.mesureOnglet = mesure
            mesure:Hide()
            local largeurO = 0
            for _, o in ipairs(page.onglets) do
                mesure:SetText(o.libelle)
                largeurO = math.max(largeurO, mesure:GetStringWidth() or 80)
            end
            largeurO = math.floor(largeurO + 44)
            local precedent
            for _, o in ipairs(page.onglets) do
                o:SetText(o.libelle)
                o:ClearAllPoints()
                if precedent then o:SetPoint("LEFT", precedent, "RIGHT", 2, 0) else o:SetPoint("TOPLEFT", page.ongletsZone, "TOPLEFT", 4, 0) end
                precedent = o
                local actif = o.cle == page.onglet
                if actif then
                    if _G.PanelTemplates_SelectTab then pcall(_G.PanelTemplates_SelectTab, o) end
                    o:SetAlpha(1)
                else
                    if _G.PanelTemplates_DeselectTab then pcall(_G.PanelTemplates_DeselectTab, o) end
                    o:SetAlpha(0.75)
                end
                -- Apres le jeu (qui retaille ses onglets au plus juste) : notre
                -- largeur, et le libelle en entier.
                o:SetWidth(largeurO)
                local fs = o.GetFontString and o:GetFontString()
                if fs then
                    fs:SetWidth(largeurO - 16) fs:SetWordWrap(false)
                    fs:ClearAllPoints()
                    fs:SetPoint("CENTER", o, "BOTTOM", 0, actif and 15 or 11)
                end
            end
            local y = yO + 36
            local avecSpec = groupes > 1 and not simulation
            page.rSpec:SetShown(avecSpec)
            if avecSpec then
                page.rSpec:ClearAllPoints()
                page.rSpec:SetPoint("TOPLEFT", page.cadre, "TOPLEFT", 0, -y)
                page.rSpec.nom:SetText(T("Spécialisation montrée", "Specialisation shown"))
                y = y + HAUTEUR_RANGEE + ECART_RANGEE
            end
            page.zone:ClearAllPoints()
            page.zone:SetPoint("TOPLEFT", page.cadre, "TOPLEFT", 0, -y)
            local yZone = y

            -- Les arbres : les miens, ou ceux de l'essai.
            local s, rangs, o
            if simulation then
                local classe = p.classe
                if Ta.sim.classe ~= classe then Ta.sim.classe, Ta.sim.rangs = classe, {} end
                s = Ta.ArbreDeClasse(classe, p)
                Ta.sim.structure = s
                rangs = Ta.sim.rangs
                local budget = math.max(0, (Ta.sim.niveau or 60) - 9)
                o = { aide = T("Clic : un point. Clic droit : le retirer.", "Click : one point. Right-click : remove it."),
                    auClic = function(t, droit)
                        if not s then return end
                        if droit then Ta.Retirer(s, Ta.sim.rangs, t)
                        elseif Ta.Ajouter(s, Ta.sim.rangs, t, budget) then
                            Ta.sim.ordre = Ta.sim.ordre or {}
                            table.insert(Ta.sim.ordre, Ta.CleTalent(t))
                        end
                        if F.w then F.w.Rendre() end
                    end }
            else
                s = Ta.Structure(p, page.mode == "secondaire" and 2 or 1)
                rangs = Ta.Rangs(s)
                o = {}
            end
            local m = s and ModeleChoisi(page, s, p.classe)
            -- En simulation, le modele est celui qu'on essaie (charge depuis
            -- la liste), pas celui que je suis en vrai.
            if simulation then
                m = nil
                for _, x in ipairs(s and ModelesDispo(page, s, p.classe) or {}) do if x.cle == Ta.sim.modele then m = x end end
            end
            local cible = Cible(m)
            o.cible = cible
            local prochains = (s and m) and Ta.Prochains(m, s, rangs, 5) or {}
            local restants = (not simulation and s and s.restants) or 0
            -- Le halo : le prochain point du modele, quand un point attend.
            if not simulation and restants > 0 and prochains[1] then o.conseille = prochains[1].t.id end

            -- L'explication sous le titre : ou j'en suis.
            if simulation then
                page.intro:SetText(s and T("Un essai, rien n'est appris. Clic : un point. Clic droit : le retirer.",
                    "A trial, nothing is learned. Click : one point. Right-click : remove it.")
                    or T("Connectez une fois un personnage de cette classe pour relever son arbre.", "Log in a character of this class once to read its tree."))
            elseif s then
                local places = Ta.Depenses(s, rangs)
                if restants > 0 then
                    page.intro:SetText(string.format(restants > 1 and T("Niveau %d : %d points placés, %d à placer.", "Level %d : %d points placed, %d to place.")
                        or T("Niveau %d : %d points placés, %d à placer.", "Level %d : %d points placed, %d to place."), niveau, places, restants))
                else
                    page.intro:SetText(string.format(T("Niveau %d : %d points placés.", "Level %d : %d points placed."), niveau, places))
                end
            else
                page.intro:SetText(p.connecte and T("Le jeu ne donne pas encore les talents de ce personnage.", "The game does not give this character's talents yet.")
                    or T("Connectez ce personnage une fois pour relever ses talents.", "Log in this character once to read its talents."))
            end

            local h = Dessiner(page, s, rangs, o)
            y = h
            -- La legende, une ligne, mots colores comme ce qu'ils decrivent.
            if s then
                local function Pastille(nom) return "|TInterface\\COMMON\\Indicator-" .. nom .. ":12:12|t" end
                page.legende:SetText("|cff20ff20" .. T("Vert", "Green") .. "|r " .. T("possible maintenant", "possible now")
                    .. "   |cffffd100" .. T("Doré", "Gold") .. "|r " .. T("au maximum", "maxed")
                    .. "   " .. T("Gris : verrouillé", "Grey : locked")
                    .. (cible and ("   " .. Pastille("Green") .. " " .. T("voulu par le modèle", "wanted by the build")
                        .. "   " .. Pastille("Red") .. " " .. T("hors du modèle", "off the build")) or ""))
                page.legende:ClearAllPoints()
                page.legende:SetPoint("TOPLEFT", page.zone, "TOPLEFT", 0, -y)
                page.legende:Show()
                y = y + HAUTEUR_LIGNE
            else
                page.legende:Hide()
            end

            -- 1. Maintenant (mes talents) ou l'essai (simulation).
            local blocs1 = {}
            if s and not simulation then
                local b = { titre = T("À faire maintenant", "To do now"), lignes = {} }
                if restants > 0 and m then
                    for k = 1, math.min(restants, #prochains) do
                        local e = prochains[k]
                        local arbre = s.arbres[e.t.arbre or 0] or {}
                        table.insert(b.lignes, { icone = e.t.icone,
                            texte = string.format(T("%s, rang %d sur %d", "%s, rank %d of %d"), e.t.nom or "", e.rang, e.t.max or 1),
                            couleur = VERT, droite = arbre.nom,
                            infobulle = function(tt)
                                tt:AddLine(e.t.nom or "")
                                tt:AddLine(T("Le point conseillé par votre modèle. Il brille aussi dans la fenêtre de talents du jeu.",
                                    "The point suggested by your build. It also glows in the game's talent window."), 1, 1, 1, true)
                            end })
                    end
                    if #b.lignes == 0 then b.vide = T("Le modèle ne peut pas continuer : vos talents s'en écartent trop.", "The build cannot go on : your talents differ too much.") end
                elseif restants > 0 then
                    b.vide = string.format(restants > 1 and T("%d points à placer : choisissez un modèle plus bas.", "%d points to place : pick a build below.")
                        or T("%d point à placer : choisissez un modèle plus bas.", "%d point to place : pick a build below."), restants)
                elseif m and prochains[1] then
                    b.vide = string.format(T("Prochain point au niveau %d : %s.", "Next point at level %d : %s."), math.max(niveau + 1, prochains[1].niveau), prochains[1].t.nom or "")
                elseif m then
                    b.vide = T("Vos talents ont atteint ce modèle.", "Your talents have reached this build.")
                else
                    b.vide = T("Tous vos points sont placés.", "All your points are placed.")
                end
                table.insert(blocs1, b)
            elseif simulation then
                local budget = math.max(0, (Ta.sim.niveau or 60) - 9)
                local depenses = s and Ta.Depenses(s, rangs) or 0
                table.insert(blocs1, { titre = T("Simulation", "Simulation"), droite = string.format(T("%d points placés sur %d : niveau %d requis", "%d points placed of %d : level %d needed"),
                        depenses, budget, depenses > 0 and depenses + 9 or 10) })
            end
            y = y + ESPACE_SECTION
            local hB = Blocs(page, 1, y, blocs1)
            y = y + hB

            -- Simulation : le niveau, les trois actions, importer.
            page.rNiveau:SetShown(simulation)
            page.rPoints:SetShown(simulation)
            page.rMes:SetShown(simulation)
            if simulation then
                Poser(page, page.rNiveau, y)
                page.rNiveau.nom:SetText(T("Niveau du personnage", "Character level"))
                y = y + HAUTEUR_RANGEE + ECART_RANGEE
                Poser(page, page.rPoints, y)
                page.rPoints.nom:SetText(T("Cet essai", "This trial"))
                page.vider:SetText(T("Effacer", "Clear"))
                page.enregistrer:SetText(T("Enregistrer", "Save"))
                page.exporter:SetText(T("Exporter", "Export"))
                page.vider:SetEnabled(s ~= nil)
                page.enregistrer:SetEnabled(s ~= nil)
                page.exporter:SetEnabled(s ~= nil)
                y = y + HAUTEUR_RANGEE + ECART_RANGEE
                Poser(page, page.rMes, y)
                page.rMes.nom:SetText(T("Un modèle partagé (code ou lien)", "A shared build (code or link)"))
                page.importer:SetText(T("Importer", "Import"))
                page.importer:SetEnabled(s ~= nil)
                y = y + HAUTEUR_RANGEE
            end

            -- 2. Mon modele : le titre, puis l'activite et le modele.
            local liste = s and ModelesDispo(page, s, p.classe) or {}
            local avecModeles = #liste > 0
            local hT = Blocs(page, 2, y + ESPACE_SECTION, avecModeles and { { titre = simulation and T("Partir d'un modèle", "Start from a build") or T("Mon modèle", "My build") } } or nil)
            y = y + (avecModeles and (ESPACE_SECTION + hT) or 0)
            page.rActivite:SetShown(avecModeles)
            page.rSpe:SetShown(avecModeles)
            if avecModeles then
                Poser(page, page.rActivite, y)
                page.rActivite.nom:SetText(T("Activité", "Activity"))
                y = y + HAUTEUR_RANGEE + ECART_RANGEE
                Poser(page, page.rSpe, y)
                page.rSpe.nom:SetText(T("Modèle à atteindre", "Build to reach"))
                y = y + HAUTEUR_RANGEE
            end
            page.modeleChoisi = m
            local avecChoisi = m ~= nil and (m.modele.activite == "mes" or m.modele.activite == "recus")
            page.rChoisi:SetShown(avecChoisi)
            if avecChoisi then
                y = y + ECART_RANGEE
                Poser(page, page.rChoisi, y)
                page.rChoisi.nom:SetText(string.format(T("Le modèle « %s »", "The build « %s »"), m.modele.nom or m.nom))
                local recu = m.modele.activite == "recus"
                page.partager:SetText(recu and T("Garder", "Keep") or T("Partager", "Share"))
                page.supprimer:SetText(T("Supprimer", "Delete"))
                page.partager:SetEnabled(recu or (NS.mesModeles and NS.mesModeles.CanalDePartage() ~= nil) or false)
                y = y + HAUTEUR_RANGEE
            end

            -- 3. L'ecart, les prochains points, et l'essai.
            local blocs3 = {}
            if s and m then
                local hors = HorsModele(s, rangs, cible)
                local etat = { lignes = { hors > 0
                    and { texte = string.format(hors > 1 and T("%d de vos points ne sont pas dans ce modèle.", "%d of your points are not in this build.")
                        or T("%d de vos points n'est pas dans ce modèle.", "%d of your points is not in this build."), hors), couleur = { 1, 0.5, 0.25 } }
                    or { texte = T("Vos talents suivent ce modèle.", "Your talents follow this build."), couleur = VERT } } }
                table.insert(blocs3, etat)
                local b = { titre = T("Prochains points", "Next points"), lignes = {} }
                for _, e in ipairs(prochains) do
                    local maintenant = not simulation and e.niveau <= niveau
                    table.insert(b.lignes, { icone = e.t.icone,
                        texte = string.format(T("%s, rang %d sur %d", "%s, rank %d of %d"), e.t.nom or "", e.rang, e.t.max or 1),
                        droite = maintenant and T("Maintenant", "Now") or string.format(T("Niveau %d", "Level %d"), e.niveau),
                        couleurDroite = maintenant and VERT or nil })
                end
                local total = #(m.suite or {})
                if #b.lignes == 0 then b.vide = T("Plus rien à placer pour ce modèle.", "Nothing left to place for this build.") end
                b.droite = string.format(T("Modèle complet au niveau %d", "Build complete at level %d"), math.min(60, total + 9))
                table.insert(blocs3, b)
            end
            if #blocs3 > 0 then y = y + ESPACE_SECTION end
            local h3 = Blocs(page, 3, y, blocs3)
            y = y + h3
            page.zone:SetHeight(math.max(y, HAUTEUR_LIGNE))
            page.hauteur = yZone + math.max(y, HAUTEUR_LIGNE)
        end }
end

-- L'ancienne page a part n'existe plus : tout est sur la page Talents.
function Ta.PageSimulateur() return nil end

do
    local f = CreateFrame("Frame")
    for _, ev in ipairs({ "PLAYER_LOGIN", "CHARACTER_POINTS_CHANGED", "PLAYER_TALENT_UPDATE", "ACTIVE_TALENT_GROUP_CHANGED",
        "TRAIT_CONFIG_UPDATED", "TRAIT_CONFIG_LIST_UPDATED", "TRAIT_TREE_CURRENCY_INFO_UPDATED" }) do
        pcall(f.RegisterEvent, f, ev)
    end
    local attente = 0
    f:SetScript("OnEvent", function() attente = 2 end)
    f:SetScript("OnUpdate", function(_, e)
        if attente <= 0 then return end
        attente = attente - (e or 0)
        if attente <= 0 then pcall(Ta.Releve) if NS.fenetre and NS.fenetre.Actualiser then NS.fenetre.Actualiser() end end
    end)
end

-- ---------------------------------------------------------------------------
-- Dans la fenetre de talents du jeu : quand un point attend, le talent
-- conseille par votre modele brille (un halo a nous, pose par-dessus ; rien
-- n'est appris ni modifie a votre place).
-- ---------------------------------------------------------------------------
local halo
local function FenetreTalentsDuJeu()
    local f = _G.PlayerSpellsFrame
    local tf = f and f.TalentsFrame
    if tf and tf.GetTalentButtonByNodeID then return tf, f end
    local c = _G.ClassTalentFrame
    tf = c and c.TalentsTab
    if tf and tf.GetTalentButtonByNodeID then return tf, c end
    return nil
end
local function Halo()
    if halo then return halo end
    halo = CreateFrame("Frame", nil, UIParent)
    halo:EnableMouse(false)
    halo.t = halo:CreateTexture(nil, "OVERLAY")
    halo.t:SetAllPoints()
    halo.t:SetTexture("Interface\\Buttons\\CheckButtonHilight")
    halo.t:SetBlendMode("ADD")
    halo.t:SetVertexColor(1, 0.82, 0)
    halo.texte = halo:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    halo.texte:SetPoint("BOTTOM", halo, "TOP", 0, 0)
    halo.texte:SetShadowColor(0, 0, 0, 1)
    local a = halo:CreateAnimationGroup()
    local al = a:CreateAnimation("Alpha")
    al:SetFromAlpha(1) al:SetToAlpha(0.35) al:SetDuration(0.8)
    a:SetLooping("BOUNCE")
    a:Play()
    halo:Hide()
    return halo
end
function Ta.MettreEnAvant()
    if NS.fenetre and NS.fenetre.Actualiser then pcall(NS.fenetre.Actualiser) end
    local ok = pcall(function()
        local h = Halo()
        h:Hide()
        local tf, cadre = FenetreTalentsDuJeu()
        if not (tf and cadre and cadre:IsShown()) then return end
        local s = Ta.Lire and Ta.Lire()
        if not s or (s.restants or 0) <= 0 then return end
        local _, classe = UnitClass("player")
        local m = ModeleChoisi({}, s, classe)
        local t = m and Ta.Prochain(m, Ta.Rangs(s))
        if not t then return end
        local b = tf:GetTalentButtonByNodeID(t.id)
        if not (b and b:IsVisible()) then return end
        -- Le halo reste a nous (sous UIParent) : il est seulement pose sur le
        -- bouton du jeu, jamais rattache a lui.
        h:SetFrameStrata((cadre.GetFrameStrata and cadre:GetFrameStrata()) or "HIGH")
        h:SetFrameLevel(math.min(9000, ((cadre.GetFrameLevel and cadre:GetFrameLevel()) or 1) + 500))
        h:ClearAllPoints()
        h:SetPoint("CENTER", b, "CENTER", 0, 0)
        local w = (b:GetWidth() or 40) * 1.6
        h:SetSize(w, w)
        h.texte:SetText(Signe() .. "|cffffffff : " .. T("conseillé", "suggested") .. "|r")
        h:Show()
    end)
    return ok
end
do
    local f = CreateFrame("Frame")
    for _, ev in ipairs({ "ADDON_LOADED", "PLAYER_LEVEL_UP", "CHARACTER_POINTS_CHANGED", "PLAYER_TALENT_UPDATE",
        "TRAIT_CONFIG_UPDATED", "TRAIT_TREE_CURRENCY_INFO_UPDATED", "TRAIT_NODE_CHANGED" }) do
        pcall(f.RegisterEvent, f, ev)
    end
    local accroche = false
    local function Accrocher()
        if accroche then return end
        local _, cadre = FenetreTalentsDuJeu()
        if not cadre then return end
        accroche = true
        cadre:HookScript("OnShow", function() C_Timer.After(0.2, Ta.MettreEnAvant) end)
        cadre:HookScript("OnHide", function() if halo then halo:Hide() end end)
    end
    f:SetScript("OnEvent", function(_, e)
        Accrocher()
        if C_Timer and C_Timer.After then C_Timer.After(0.3, Ta.MettreEnAvant) end
    end)
end
