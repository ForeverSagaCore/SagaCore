local _, NS = ...

-- Ce que la base de reference (QuestieDB) dit des quetes, et ce qu'on en
-- deduit pour chaque personnage : prerequis, suites, donneurs, objets requis,
-- et qui peut fournir quoi a qui.

NS.ref = {}
local ref = NS.ref

-- Une base de Questie, ou a defaut la copie personnelle du compte (Memoire).
function ref.Base(entite)
    local e = _G[entite]
    if type(e) == "table" and type(e.Get) == "function" then return e end
    return NS.memoire and NS.memoire.Base and NS.memoire.Base(entite) or nil
end

function ref.Disponible()
    return ref.Base("QuestDB") ~= nil
end

local function Lire(entite, id, champ)
    local e = ref.Base(entite)
    if type(e) ~= "table" or type(e.Get) ~= "function" or not id then return nil end
    local ok, v = pcall(e.Get, id, champ)
    if ok then return v end
    return nil
end
ref.Lire = Lire

-- Les quetes que Questie retire de sa base (absentes du jeu, doublons,
-- evenements passes) : lues une fois dans sa liste noire, en lecture seule.
-- Sans elle, QuestCore proposerait une quete qu'aucun PNJ ne donne, et un
-- itineraire resterait bloque sur cette etape. Questie pas encore pret :
-- on relira au prochain appel.
local retirees
function ref.Retiree(id)
    if retirees == nil then
        local chargeur = _G.QuestieLoader
        local ok, module = pcall(function() return chargeur and chargeur:ImportModule("QuestieQuestBlacklist") end)
        if ok and type(module) == "table" and type(module.Load) == "function" then
            local ok2, liste = pcall(module.Load, module)
            if ok2 and type(liste) == "table" then
                local t = {}
                for qid, v in pairs(liste) do if v == true then t[qid] = true end end
                retirees = t
            end
        end
        if retirees == nil then return false end
    end
    return id ~= nil and retirees[id] == true
end

-- Nom d'une quete : celui du journal s'il est connu, sinon la base.
function ref.NomDeQuete(id, p)
    local q = p and p.quetes and p.quetes[id]
    if q and q.titre then return q.titre end
    return Lire("QuestDB", id, "name") or ("#" .. tostring(id))
end

-- Etat d'une quete pour un personnage : "faite", "en cours" ou "pas faite".
function ref.Etat(p, id)
    if not p or not id then return "pas faite" end
    if p.faites and p.faites[id] then return "faite" end
    if p.quetes and p.quetes[id] then return "en cours" end
    return "pas faite"
end

-- Prerequis : { groupe = { toutes requises }, une = { l'une suffit } }.
function ref.Prerequis(id)
    local groupe = Lire("QuestDB", id, "preQuestGroup")
    local une = Lire("QuestDB", id, "preQuestSingle")
    return type(groupe) == "table" and groupe or {}, type(une) == "table" and une or {}
end

-- Suites : la suivante de la chaine et les quetes que celle-ci debloque.
function ref.Suites(id)
    local liste, vus = {}, {}
    local suivante = Lire("QuestDB", id, "nextQuestInChain")
    if type(suivante) == "number" and suivante > 0 and not ref.Retiree(suivante) then
        table.insert(liste, suivante) vus[suivante] = true
    end
    for _, enfant in ipairs(Lire("QuestDB", id, "childQuests") or {}) do
        if not vus[enfant] and not ref.Retiree(enfant) then table.insert(liste, enfant) vus[enfant] = true end
    end
    return liste
end

-- Nom d'une zone (AreaTable) par le jeu.
local function NomDeZone(idZone)
    if type(idZone) ~= "number" or idZone <= 0 then return nil end
    local info = NS.Appeler(NS.Lecture("C_Map.GetAreaInfo"), idZone)
    return type(info) == "string" and info or nil
end
ref.NomDeZone = NomDeZone

-- "Nom (Zone)" des PNJ ou objets qui donnent / reprennent une quete.
local function Acteurs(liste)
    local noms = {}
    if type(liste) ~= "table" then return noms end
    for _, idPnj in ipairs(liste[1] or {}) do
        local nom = Lire("NpcDB", idPnj, "name")
        if nom then
            local zone = NomDeZone(Lire("NpcDB", idPnj, "zoneID"))
            table.insert(noms, zone and (nom .. " (" .. zone .. ")") or nom)
        end
    end
    -- Un objet du monde (coffre, tonneau...) : sa zone et l'endroit exact,
    -- sinon personne ne sait ou le chercher.
    for _, idObjet in ipairs(liste[2] or {}) do
        local nom = Lire("ObjectDB", idObjet, "name")
        if nom then
            local lieux = Lire("ObjectDB", idObjet, "spawns")
            local zone, x, y, n = nil, nil, nil, 0
            for idZone, pts in pairs(type(lieux) == "table" and lieux or {}) do
                for _, pt in ipairs(type(pts) == "table" and pts or {}) do
                    n = n + 1
                    if n == 1 then zone, x, y = idZone, tonumber(pt[1]), tonumber(pt[2]) end
                end
            end
            local nomZone = NomDeZone(zone or Lire("ObjectDB", idObjet, "zoneID"))
            if nomZone and x and y and n <= 3 then
                table.insert(noms, string.format("%s (%s %.0f, %.0f)", nom, nomZone, x, y))
            elseif nomZone then
                table.insert(noms, nom .. " (" .. nomZone .. ")")
            else
                table.insert(noms, nom)
            end
        end
    end
    for _, idObjetSac in ipairs(liste[3] or {}) do
        local nom = Lire("ItemDB", idObjetSac, "name")
        if nom then table.insert(noms, nom) end
    end
    return noms
end

function ref.Donneurs(id) return Acteurs(Lire("QuestDB", id, "startedBy")) end

-- Une quete qui commence avec un objet (une carte, une lettre...) : quel
-- objet, et qui le laisse (monstres ou objets du monde, avec leur zone).
-- { objet = nom, par = "noms (zone)" } ou nil.
function ref.DepartParObjet(id)
    local debut = Lire("QuestDB", id, "startedBy")
    if type(debut) ~= "table" or (type(debut[1]) == "table" and debut[1][1]) or (type(debut[2]) == "table" and debut[2][1]) then return nil end
    local objet = type(debut[3]) == "table" and debut[3][1]
    if not objet then return nil end
    local noms, vus, zones = {}, {}, {}
    local function Ajouter(base, idx)
        local nom = Lire(base, idx, "name")
        if nom and not vus[nom] and #noms < 4 then
            vus[nom] = true
            table.insert(noms, nom)
            local z = NomDeZone(Lire(base, idx, "zoneID"))
            if z and not zones[z] then zones[z] = true zones[#zones + 1] = z end
        end
    end
    for _, pnj in ipairs(Lire("ItemDB", objet, "npcDrops") or {}) do Ajouter("NpcDB", pnj) end
    for _, o in ipairs(Lire("ItemDB", objet, "objectDrops") or {}) do Ajouter("ObjectDB", o) end
    local par = #noms > 0 and table.concat(noms, ", ") or nil
    if par and zones[1] then par = par .. " (" .. table.concat(zones, ", ") .. ")" end
    return { objet = Lire("ItemDB", objet, "name") or "?", par = par }
end

-- Les lignes a montrer pour une quete lancee par un objet.
function ref.LignesDepartParObjet(id)
    local d = ref.DepartParObjet(id)
    if not d then return nil end
    local L = NS.L
    local t = { string.format(L.STARTS_WITH_ITEM, d.objet) }
    if d.par then table.insert(t, string.format(L.ITEM_DROPPED_BY, d.par)) end
    table.insert(t, L.ITEM_OPEN_TO_START)
    return t
end

-- Ou se fait une quete en cours : les creatures qui laissent ses objets, les
-- creatures a tuer, les objets a utiliser, chacun avec sa zone. Sans
-- objectif localise (parler a quelqu'un...), celui qui la reprend.
-- Rend { texte, parQui } ou nil ; parQui : true si c'est le receveur.
local function NomEtZone(entite, id)
    local nom = Lire(entite, id, "name")
    if not nom then return nil end
    local zone
    if entite == "NpcDB" or entite == "ObjectDB" then
        zone = NomDeZone(Lire(entite, id, "zoneID"))
        if not zone then
            local spawns = Lire(entite, id, "spawns")
            for z in pairs(type(spawns) == "table" and spawns or {}) do zone = NomDeZone(z) if zone then break end end
        end
    end
    return zone and (nom .. " (" .. zone .. ")") or nom
end
function ref.OuSeFait(id)
    local noms, vus = {}, {}
    local function Ajouter(t) if t and not vus[t] and #noms < 2 then vus[t] = true table.insert(noms, t) end end
    local o = Lire("QuestDB", id, "objectives")
    if type(o) == "table" then
        for _, it in ipairs(type(o[3]) == "table" and o[3] or {}) do
            for _, pnj in ipairs(Lire("ItemDB", it[1], "npcDrops") or {}) do Ajouter(NomEtZone("NpcDB", pnj)) end
            for _, ob in ipairs(Lire("ItemDB", it[1], "objectDrops") or {}) do Ajouter(NomEtZone("ObjectDB", ob)) end
        end
        for _, pnj in ipairs(type(o[1]) == "table" and o[1] or {}) do Ajouter(NomEtZone("NpcDB", pnj[1])) end
        for _, ob in ipairs(type(o[2]) == "table" and o[2] or {}) do Ajouter(NomEtZone("ObjectDB", ob[1])) end
    end
    if #noms > 0 then return table.concat(noms, ", "), false end
    local fin = ref.Receveurs(id)
    if fin[1] then return fin[1], true end
    return nil
end
function ref.Receveurs(id) return Acteurs(Lire("QuestDB", id, "finishedBy")) end
-- Rendue a un objet du monde (pas a un personnage) : on ne « rend » pas, on
-- le trouve et on le fouille.
function ref.RenduAUnObjet(id)
    local fin = Lire("QuestDB", id, "finishedBy")
    return type(fin) == "table" and not (type(fin[1]) == "table" and fin[1][1]) and type(fin[2]) == "table" and fin[2][1] ~= nil
end

-- Objets a rapporter pour une quete en cours d'un personnage :
-- { objet, requis, n } ; les objectifs "objet" du journal, dans l'ordre de la
-- base (c'est l'ordre du jeu).
function ref.ObjetsRequis(p, id)
    local resultat = {}
    local objectifs = Lire("QuestDB", id, "objectives")
    local objets = type(objectifs) == "table" and objectifs[3] or nil
    if type(objets) ~= "table" or #objets == 0 then return resultat end
    local q = p and p.quetes and p.quetes[id]
    local duJournal = {}
    for _, o in ipairs(q and q.objectifs or {}) do
        if o.type == "item" then table.insert(duJournal, o) end
    end
    for rang, ligne in ipairs(objets) do
        local objet, requis = ligne[1], tonumber(ligne[3]) or 1
        local o = duJournal[rang]
        table.insert(resultat, { objet = objet, requis = (o and o.requis > 0) and o.requis or requis,
            n = o and o.n or 0 })
    end
    return resultat
end

-- Objets d'une quete en cours qu'aucun monstre ni objet du monde ne donne
-- (d'apres la base) : a fabriquer, echanger ou acheter.
-- { objet (peut manquer), nom, manque }.
function ref.ObjetsAObtenir(p, id)
    local res = {}
    local q = p and p.quetes and p.quetes[id]
    if type(q) ~= "table" or q.complete == true then return res end
    local base = ref.ObjetsRequis(p, id)
    local rang = 0
    for _, o in ipairs(q.objectifs or {}) do
        if o.type == "item" then
            rang = rang + 1
            local requis, n = tonumber(o.requis) or 0, tonumber(o.n) or 0
            if not o.fait and requis > n then
                local objet = tonumber(o.objet) or (base[rang] and tonumber(base[rang].objet))
                local nom = type(o.texte) == "string" and (o.texte:match("^%s*(.-)%s*:%s*%d+%s*/%s*%d+%s*$") or o.texte) or nil
                if objet then nom = Lire("ItemDB", objet, "name") or nom end
                local tombe = false
                if objet then
                    local pnj, obj = Lire("ItemDB", objet, "npcDrops"), Lire("ItemDB", objet, "objectDrops")
                    tombe = (type(pnj) == "table" and #pnj > 0) or (type(obj) == "table" and #obj > 0)
                end
                if not tombe and (objet or nom) then
                    table.insert(res, { objet = objet, nom = nom, manque = requis - n })
                end
            end
        end
    end
    return res
end

-- Sous le but de la quete : comment obtenir ces objets (CraftCore sait qui en
-- a, qui sait les fabriquer, et leur prix au dernier releve de l'hotel des
-- ventes).
function ref.LignesObtenir(tt, p, id)
    local liste = ref.ObjetsAObtenir(p, id)
    local api = _G.CraftCoreAPI
    if #liste == 0 or not (api and api.LignesObtenir) then return end
    tt:AddLine(" ")
    tt:AddLine("QuestCore", 1, 0.82, 0)
    for _, o in ipairs(liste) do
        tt:AddLine(string.format(NS.L.QUEST_OBTAIN_ITEM, o.nom or "?", o.manque), 1, 1, 1)
        local ok, lignes = pcall(api.LignesObtenir, o.objet, o.nom, o.manque)
        for _, l in ipairs(ok and type(lignes) == "table" and lignes or {}) do
            tt:AddLine("  " .. tostring(l[1]), l[2] or 1, l[3] or 1, l[4] or 1)
        end
    end
end

-- Infobulle d'un itineraire de toute une zone : son nom, son avancement, puis
-- ce que CraftCore sait de la zone pour ce personnage (herbes et minerais a
-- sa portee, composants qui manquent a ses projets suivis). Une ligne par
-- information, jamais sur deux lignes. Sans CraftCore : nom et avancement.
function ref.InfobulleDeZone(tt, p, pc)
    local L = NS.L
    tt:SetText(tostring(pc.nom or "?"), 1, 0.82, 0)
    local faites, total, pct = NS.parcours.Avancement(p, pc)
    tt:AddLine(string.format(L.ROUTE_PROGRESS, faites, total, pct), 1, 1, 1)
    local api = _G.CraftCoreAPI
    local carte = pc.zone and NS.carte and NS.carte.CarteDeZone and NS.carte.CarteDeZone(pc.zone)
    -- Seulement pour le personnage connecte (ses metiers, ses projets).
    if not (api and carte and p and p.cle == NS.ClePersonnage()) then return end
    local function Icone(icone) return icone and string.format("|T%s:14:14|t ", tostring(icone)) or "" end
    local okR, recoltes = pcall(api.RecoltesDeZone or function() return {} end, carte)
    if okR and type(recoltes) == "table" and #recoltes > 0 then
        tt:AddLine(" ")
        tt:AddLine(L.ROUTE_TIP_GATHER, 1, 0.82, 0)
        for _, r in ipairs(recoltes) do
            local c = type(r.couleur) == "table" and r.couleur or { 1, 1, 1 }
            tt:AddDoubleLine(Icone(r.icone) .. tostring(r.nom), string.format(L.ROUTE_TIP_RANK, r.requis or 0),
                c[1], c[2], c[3], 0.6, 0.6, 0.6)
        end
    end
    local okC, composants = pcall(api.ComposantsDeZone or function() return {} end, carte, pc.zone)
    if okC and type(composants) == "table" and #composants > 0 then
        tt:AddLine(" ")
        tt:AddLine(L.ROUTE_TIP_PROJECTS, 1, 0.82, 0)
        local SOURCES = { recolte = L.ROUTE_TIP_SRC_GATHER, butin = L.ROUTE_TIP_SRC_LOOT, marchand = L.ROUTE_TIP_SRC_VENDOR }
        for _, c in ipairs(composants) do
            tt:AddDoubleLine(Icone(c.icone) .. tostring(c.nom),
                string.format(L.ROUTE_TIP_NEED, SOURCES[c.source] or "", c.manque or 0), 1, 1, 1, 1, 0.82, 0)
        end
    end
end

-- Couleur de difficulte d'une quete pour un niveau de personnage, comme le
-- journal du jeu : rouge, orange, jaune, vert, gris.
function ref.CouleurDeNiveau(niveauQuete, niveauPerso)
    niveauQuete, niveauPerso = tonumber(niveauQuete) or 0, tonumber(niveauPerso) or 0
    if niveauQuete <= 0 or niveauPerso <= 0 then return 1, 0.82, 0 end
    local ecart = niveauQuete - niveauPerso
    if ecart >= 5 then return 1, 0.1, 0.1 end
    if ecart >= 3 then return 1, 0.5, 0.25 end
    if ecart >= -2 then return 1, 1, 0 end
    local vert
    if niveauPerso <= 5 then vert = 5
    elseif niveauPerso <= 39 then vert = math.floor(niveauPerso / 10) + 5
    elseif niveauPerso <= 59 then vert = math.floor(niveauPerso / 5) + 1
    else vert = 9 end
    if -ecart <= vert then return 0.25, 0.75, 0.25 end
    return 0.5, 0.5, 0.5
end

-- ---------------------------------------------------------------------------
-- Qui peut fournir quoi. Les stocks viennent de CraftCore s'il est actif
-- (sacs et banque de chaque personnage).
-- ---------------------------------------------------------------------------

function ref.StocksDisponibles()
    return type(_G.CraftCoreDB) == "table" and type(_G.CraftCoreDB.personnages) == "table"
end

-- Sacs et banque d'un personnage pour un objet.
function ref.Detenu(cle, objet)
    if not ref.StocksDisponibles() then return 0, 0 end
    local fiche = _G.CraftCoreDB.personnages[cle]
    local ligne = fiche and type(fiche.stocks) == "table" and fiche.stocks[tostring(objet)]
    if type(ligne) ~= "table" then return 0, 0 end
    local conteneurs = type(fiche.conteneurs) == "table" and fiche.conteneurs or {}
    local sacs, banque = 0, 0
    for idConteneur, quantite in pairs(ligne.parConteneur or {}) do
        local c = conteneurs[idConteneur]
        if c and c.source == "banque" then banque = banque + (tonumber(quantite) or 0)
        else sacs = sacs + (tonumber(quantite) or 0) end
    end
    return sacs, banque
end

-- Un objet lie ne s'envoie pas : seuls les objets non lies (ou lies quand
-- equipes) comptent. Inconnu du client : on le garde, avec le doute.
function ref.Envoyable(objet)
    local info = NS.Lecture("C_Item.GetItemInfo", "GetItemInfo")
    local r = { NS.Appeler(info, objet) }
    local lien = r[14]
    if lien == 1 or lien == 4 then return false end
    return true
end

function ref.NomDObjet(objet)
    local info = NS.Lecture("C_Item.GetItemInfo", "GetItemInfo")
    local nom = NS.Appeler(info, objet)
    return nom or Lire("ItemDB", objet, "name") or ("#" .. tostring(objet))
end

function ref.IconeDObjet(objet)
    local icone = NS.Appeler(NS.Lecture("C_Item.GetItemIconByID", "GetItemIcon"), objet)
    return icone or "Interface\\Icons\\INV_Misc_QuestionMark"
end

local function MemeCamp(a, b)
    return not a.faction or not b.faction or a.faction == b.faction
end

-- Besoins de toutes les quetes en cours, personnage par personnage :
-- { cle, quete, objet, manque, n, requis }.
function ref.Besoins()
    local liste = {}
    for _, p in ipairs(NS.base.Persos()) do
        for id, q in pairs(p.quetes or {}) do
            if q.complete ~= true then
                for _, r in ipairs(ref.ObjetsRequis(p, id)) do
                    if r.requis - r.n > 0 then
                        table.insert(liste, { cle = p.cle, perso = p, quete = id, objet = r.objet,
                            manque = r.requis - r.n, n = r.n, requis = r.requis })
                    end
                end
            end
        end
    end
    return liste
end

-- Ce que `p` detient et qui manque a la quete d'un autre personnage du camp.
function ref.CePeutFournir(p)
    local liste = {}
    for _, b in ipairs(ref.Besoins()) do
        if b.cle ~= p.cle and MemeCamp(p, b.perso) then
            local sacs, banque = ref.Detenu(p.cle, b.objet)
            if sacs + banque > 0 and ref.Envoyable(b.objet) then
                b.sacs, b.banque = sacs, banque
                table.insert(liste, b)
            end
        end
    end
    return liste
end

-- Les personnages dont on connait les stocks (CraftCore), avec leur camp.
local function Detenteurs()
    local liste = {}
    if not ref.StocksDisponibles() then return liste end
    for cle, fiche in pairs(_G.CraftCoreDB.personnages) do
        if type(fiche) == "table" then table.insert(liste, { cle = cle, faction = fiche.faction }) end
    end
    return liste
end

-- Ce qui manque aux quetes de `p` et qu'un autre personnage du camp detient.
function ref.CeQuOnPeutLuiFournir(p)
    local liste = {}
    for _, b in ipairs(ref.Besoins()) do
        if b.cle == p.cle then
            for _, autre in ipairs(Detenteurs()) do
                if autre.cle ~= p.cle and MemeCamp(p, autre) then
                    local sacs, banque = ref.Detenu(autre.cle, b.objet)
                    if sacs + banque > 0 and ref.Envoyable(b.objet) then
                        table.insert(liste, { cle = autre.cle, objet = b.objet, quete = b.quete,
                            sacs = sacs, banque = banque, manque = b.manque, n = b.n, requis = b.requis })
                    end
                end
            end
        end
    end
    return liste
end

-- ---------------------------------------------------------------------------
-- Recompenses : texte de l'argent, et bloc d'infobulle.
-- ---------------------------------------------------------------------------

function ref.TexteArgent(cuivre)
    cuivre = tonumber(cuivre) or 0
    local jeu = NS.Lecture("GetCoinTextureString", "C_CurrencyInfo.GetCoinTextureString")
    local texte = jeu and NS.Appeler(jeu, cuivre)
    if texte then return texte end
    local po, pa, pc = math.floor(cuivre / 10000), math.floor(cuivre / 100) % 100, cuivre % 100
    local morceaux = {}
    if po > 0 then table.insert(morceaux, po .. " po") end
    if pa > 0 then table.insert(morceaux, pa .. " pa") end
    if pc > 0 or #morceaux == 0 then table.insert(morceaux, pc .. " pc") end
    return table.concat(morceaux, " ")
end

-- 12450 -> "12 450".
function ref.NombreLisible(n)
    n = math.floor(tonumber(n) or 0)
    -- Toujours groupe par milliers (la fonction du jeu ne le fait pas en
    -- francais dans ce client).
    local texte = tostring(n)
    while true do
        local suite, k = texte:gsub("^(-?%d+)(%d%d%d)", "%1 %2")
        texte = suite
        if k == 0 then break end
    end
    return texte
end

-- "1 po 20 pa, 450 XP" : ce que rapporte une quete, ou nil.
function ref.ResumeRecompenses(q)
    local r = q and q.recompenses
    if not r then return nil end
    local morceaux = {}
    if (r.argent or 0) > 0 then table.insert(morceaux, ref.TexteArgent(r.argent)) end
    if (r.xp or 0) > 0 then table.insert(morceaux, string.format(NS.L.REWARD_XP, r.xp)) end
    if #morceaux == 0 then return nil end
    return table.concat(morceaux, "   ")
end

local function LigneObjet(tt, o)
    local nom = ref.NomDObjet(o.objet)
    local icone = ref.IconeDObjet(o.objet)
    local qualite = select(3, NS.Appeler(NS.Lecture("C_Item.GetItemInfo", "GetItemInfo"), o.objet))
    local r, g, b = 1, 1, 1
    local couleur = qualite and _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[qualite]
    if couleur then r, g, b = couleur.r, couleur.g, couleur.b end
    tt:AddLine(string.format("  |T%s:16|t %s%s", tostring(icone), nom, (o.n or 1) > 1 and (" x" .. o.n) or ""), r, g, b)
end

-- Qui, dans le groupe, a aussi cette quete : le jeu le dit pour tous ; ou
-- il en est, seulement pour ceux qui ont QuestCore (ils l'envoient).
function ref.LigneGroupe(tt, id)
    local L = NS.L
    local n = (_G.GetNumGroupMembers and _G.GetNumGroupMembers()) or 0
    if n == 0 then return end
    local raid = _G.IsInRaid and _G.IsInRaid()
    local CQ = _G.C_QuestLog
    local function Secret(v) return _G.issecretvalue and _G.issecretvalue(v) end
    local avance = {}
    for _, m in ipairs(NS.groupe and NS.groupe.Membres and NS.groupe.Membres(id) or {}) do
        local fait, total = 0, 0
        for _, ob in ipairs(m.objs or {}) do
            if (ob.r or 0) > 0 then fait = fait + math.min(ob.n or 0, ob.r) total = total + ob.r end
        end
        avance[m.nom] = (m.etat == 1) and 100 or (total > 0 and math.floor(fait * 100 / total) or nil)
    end
    local lignes = {}
    for i = 1, n do
        local unite = raid and ("raid" .. i) or ("party" .. i)
        if UnitExists(unite) and not UnitIsUnit(unite, "player") then
            local oui = false
            if CQ and CQ.IsUnitOnQuest then
                local ok, r = pcall(CQ.IsUnitOnQuest, unite, id)
                oui = ok and not Secret(r) and r == true
            end
            if not oui and _G.GetQuestLogIndexByID and _G.IsUnitOnQuest then
                local okI, index = pcall(_G.GetQuestLogIndexByID, id)
                if okI and tonumber(index) and index > 0 then
                    local ok, r = pcall(_G.IsUnitOnQuest, index, unite)
                    oui = ok and not Secret(r) and (r == true or r == 1)
                end
            end
            if oui then
                local nom = UnitName(unite) or "?"
                local _, classe = UnitClass(unite)
                local c = classe and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[classe]
                local teinte = c and string.format("|cff%02x%02x%02x", c.r * 255, c.g * 255, c.b * 255) or "|cffffffff"
                local pct = avance[nom]
                table.insert(lignes, teinte .. nom .. "|r" .. (pct and ("  |cffbbbbbb" .. pct .. " %|r") or ""))
            end
        end
    end
    if #lignes == 0 then return end
    tt:AddLine(" ")
    tt:AddLine(L.TRACK_GROUP_HAS, 1, 0.82, 0)
    for _, l in ipairs(lignes) do tt:AddLine("  " .. l, 1, 1, 1) end
end

-- Quete qui se fait dans une instance : laquelle, et si elle s'y prend.
function ref.LigneDonjon(tt, id)
    local d = NS.donjons and NS.donjons.DeQuete and NS.donjons.DeQuete(id)
    if not d then return end
    local L = NS.L
    tt:AddLine(ref.IconeDonjon() .. " " .. string.format(L.DUNGEON_QUEST_TIP, d.nom or "?"), 0.78, 0.6, 1, true)
    if NS.donjons.SePrendDedans(id) then tt:AddLine(L.DUNGEON_PICKUP_INSIDE, 0.78, 0.6, 1, true) end
end

-- Icone des quetes de donjon : celle de l'entree de donjon sur la carte.
-- Taille 0 : a la hauteur du texte, pour ne pas decaler la ligne.
local iconeDonjon
-- taille : en pixels (sinon la hauteur du texte), pour qu'une ligne en
-- petite police montre la meme icone que le suivi.
function ref.IconeDonjon(taille)
    if iconeDonjon == nil then
        local ct = _G.C_Texture
        local ok, info = false, nil
        if ct and ct.GetAtlasInfo then ok, info = pcall(ct.GetAtlasInfo, "Dungeon") end
        iconeDonjon = (ok and info) and true or false
    end
    local t = tonumber(taille) or 0
    if iconeDonjon then return "|A:Dungeon:" .. t .. ":" .. t .. "|a" end
    return "|TInterface\\Icons\\INV_Misc_Key_14:" .. t .. "|t"
end

-- Sous le titre d'une infobulle de QuestCore : qui donne l'information.
function ref.SigneQuestCore(tt)
    local S = NS.suite or _G.CoreSuite
    if S and S.Signe then tt:AddLine(string.format(NS.L.INFO_BY, S.Signe("QuestCore")), 0.6, 0.6, 0.6) end
end

-- Infobulle d'une quete : titre, niveau, puis les recompenses connues.
function ref.InfobulleDeQuete(tt, q, id, p)
    local L = NS.L
    tt:AddLine(q.titre or ref.NomDeQuete(id, p), 1, 0.82, 0)
    ref.SigneQuestCore(tt)
    if q.niveau and q.niveau > 0 then tt:AddLine(string.format(L.LEVEL, q.niveau), 0.7, 0.7, 0.7) end
    -- Qui donne la quete, comme pour les quetes pas encore prises.
    local donneurs = ref.Donneurs(id)
    local parObjet = ref.LignesDepartParObjet(id)
    if parObjet then
        for _, l in ipairs(parObjet) do tt:AddLine(l, 0.8, 0.8, 0.8, true) end
    elseif #donneurs > 0 then tt:AddLine(string.format(L.GIVEN_BY, table.concat(donneurs, ", ")), 0.8, 0.8, 0.8, true) end
    ref.LigneDonjon(tt, id)
    pcall(ref.LigneGroupe, tt, id)
    local r = q.recompenses
    -- Ce qu'il faut faire (texte du journal), puis le recit, en entier.
    if r and r.but then
        tt:AddLine(" ")
        tt:AddLine(L.QUEST_GOAL, 1, 0.82, 0)
        tt:AddLine(r.but, 1, 1, 1, true)
    end
    pcall(ref.LignesObtenir, tt, p, id)
    if r and r.description then
        tt:AddLine(" ")
        tt:AddLine(L.QUEST_TEXT, 1, 0.82, 0)
        tt:AddLine(r.description, 0.8, 0.8, 0.8, true)
    end
    -- Comment faire : sous l'objectif et la description du jeu.
    if NS.explications then pcall(NS.explications.Infobulle, tt, id) end
    if not r then
        tt:AddLine(L.REWARD_UNKNOWN, 0.6, 0.6, 0.6, true)
        return
    end
    local resume = ref.ResumeRecompenses(q)
    if resume or #r.objets > 0 or #r.choix > 0 then
        tt:AddLine(" ")
        tt:AddLine(L.REWARDS, 1, 0.82, 0)
        if resume then tt:AddLine("  " .. resume, 1, 1, 1) end
        for _, o in ipairs(r.objets) do LigneObjet(tt, o) end
        if #r.choix > 0 then
            tt:AddLine(L.REWARD_CHOICE, 1, 0.82, 0)
            for _, o in ipairs(r.choix) do LigneObjet(tt, o) end
        end
    else
        tt:AddLine(L.REWARD_NONE, 0.6, 0.6, 0.6)
    end
end


-- ---------------------------------------------------------------------------
-- Recompenses connues de la base, pour une quete pas encore prise :
-- experience (table d'XP de QuestieDB, reduite comme le jeu le fait quand le
-- personnage depasse le niveau de la quete) et objets (index inverse des
-- objets "donnes par une quete", construit en arriere-plan au demarrage).
-- L'argent n'est pas dans la base : il reste inconnu tant que la quete
-- n'est pas dans le journal.
-- ---------------------------------------------------------------------------

local tableXP
local function TableXP()
    if tableXP ~= nil then return tableXP end
    tableXP = false
    local lib = _G.LibQuestieDB
    local mod = lib and lib.Support and lib.Support.Get and lib.Support.Get("QuestXP")
    if mod and type(mod.db) == "table" then tableXP = mod.db end
    return tableXP
end

-- XP habituelle d'une quete de chaque niveau : la mediane des quetes connues
-- de ce niveau (calculee une fois). Sert aux quetes que la base ne connait
-- pas encore (contenu propre a Forever, jamais releve).
local medianes
local function MedianeDuNiveau(niveau)
    if not medianes then
        medianes = {}
        local parNiveau = {}
        for _, e in pairs(TableXP() or {}) do
            local n, x = type(e) == "table" and tonumber(e[1]), type(e) == "table" and tonumber(e[2])
            if n and x and x > 0 then parNiveau[n] = parNiveau[n] or {} table.insert(parNiveau[n], x) end
        end
        for n, liste in pairs(parNiveau) do
            table.sort(liste)
            medianes[n] = liste[math.floor((#liste + 1) / 2)]
        end
    end
    return medianes[niveau]
end

-- Deuxieme valeur : vrai quand l'XP est estimee (quete absente de la base).
function ref.XPDeLaBase(id, niveauPerso)
    local t = TableXP()
    local e = t and t[id]
    local estimee = false
    if type(e) ~= "table" or not tonumber(e[2]) then
        local niveau = tonumber(Lire("QuestDB", id, "questLevel"))
        local m = niveau and niveau > 0 and MedianeDuNiveau(niveau)
        if not m then return nil end
        e, estimee = { niveau, m }, true
    end
    local xp, niveauQuete = tonumber(e[2]), tonumber(e[1]) or 0
    local ecart = (tonumber(niveauPerso) or 0) - niveauQuete
    if ecart > 5 then
        local facteurs = { [6] = 0.8, [7] = 0.6, [8] = 0.4, [9] = 0.2 }
        xp = xp * (facteurs[ecart] or 0.1)
    end
    return math.floor(xp / 5 + 0.5) * 5, estimee
end

local objetsParQuete, indexPret = {}, false
function ref.ObjetsDeLaBase(id) return indexPret and objetsParQuete[id] or nil end
function ref.IndexPret() return indexPret end

-- Construit l'index peu a peu, quelques centaines d'objets par image.
function ref.ConstruireIndexRecompenses()
    local base = _G.ItemDB
    if indexPret or not (base and base.GetAllIds) then return end
    local ok, ids = pcall(base.GetAllIds)
    if not ok or type(ids) ~= "table" then return end
    local rang, cadre = 1, CreateFrame("Frame")
    cadre:SetScript("OnUpdate", function(self)
        local fin = math.min(#ids, rang + 400)
        for i = rang, fin do
            local objet = ids[i]
            local quetes = Lire("ItemDB", objet, "questRewards")
            if type(quetes) == "table" then
                for _, q in ipairs(quetes) do
                    objetsParQuete[q] = objetsParQuete[q] or {}
                    table.insert(objetsParQuete[q], objet)
                end
            end
        end
        rang = fin + 1
        if rang > #ids then
            indexPret = true
            self:SetScript("OnUpdate", nil)
        end
    end)
end

-- Objets demandes par les quetes (objectifs "objet" de la base) : pour
-- signaler dans CraftCore les fabrications qui servent a une quete. Construit
-- peu a peu, une seule fois.
local quetesParObjet, indexObjetsPret, indexObjetsLance = {}, false, false
-- Tous les liens objet -> quete : { q, role }, role = "objectif", "requis",
-- "fourni" ou "commence" ; et la liste des objets lies, pour la recherche.
local liensParObjet, objetsLies = {}, {}
local function Lier(objet, q, role)
    if not objet or objet <= 0 then return end
    local liens = liensParObjet[objet]
    if not liens then
        liens = {}
        liensParObjet[objet] = liens
        table.insert(objetsLies, objet)
    end
    for _, l in ipairs(liens) do if l.q == q and l.role == role then return end end
    table.insert(liens, { q = q, role = role })
end
function ref.ConstruireIndexObjetsDeQuetes()
    local base = _G.QuestDB
    if indexObjetsLance or not (base and base.GetAllIds) then return end
    local ok, ids = pcall(base.GetAllIds)
    if not ok or type(ids) ~= "table" then return end
    indexObjetsLance = true
    local rang, cadre = 1, CreateFrame("Frame")
    cadre:SetScript("OnUpdate", function(self)
        local fin = math.min(#ids, rang + 300)
        for i = rang, fin do
            local q = ids[i]
            local o = Lire("QuestDB", q, "objectives")
            for _, it in ipairs(type(o) == "table" and type(o[3]) == "table" and o[3] or {}) do
                local objet = tonumber(it[1])
                if objet then
                    quetesParObjet[objet] = quetesParObjet[objet] or {}
                    table.insert(quetesParObjet[objet], q)
                    Lier(objet, q, "objectif")
                end
            end
            -- Les autres liens d'un objet avec une quete : objet a avoir sur
            -- soi, objet remis par le donneur, objet qui commence la quete.
            for _, objet in ipairs(type(Lire("QuestDB", q, "requiredSourceItems")) == "table"
                    and Lire("QuestDB", q, "requiredSourceItems") or {}) do
                Lier(tonumber(objet), q, "requis")
            end
            Lier(tonumber(Lire("QuestDB", q, "sourceItemId")), q, "fourni")
            local par = Lire("QuestDB", q, "startedBy")
            for _, objet in ipairs(type(par) == "table" and type(par[3]) == "table" and par[3] or {}) do
                Lier(tonumber(objet), q, "commence")
            end
        end
        rang = fin + 1
        if rang > #ids then
            indexObjetsPret = true
            self:SetScript("OnUpdate", nil)
        end
    end)
end

-- Les quetes qui demandent cet objet, toutes : { id, nom, niveau, faite }.
function ref.QuetesDemandant(objet)
    local res = {}
    if not indexObjetsPret then pcall(ref.ConstruireIndexObjetsDeQuetes) return res end
    local cle = NS.ClePersonnage and NS.ClePersonnage()
    local p = cle and NS.base.Perso(cle)
    for _, q in ipairs(quetesParObjet[tonumber(objet) or 0] or {}) do
        -- Toutes les quetes du jeu, pas seulement celles du personnage : un
        -- objet fabrique peut servir a d'autres joueurs (et se vendre).
        local retiree = NS.histoire and NS.histoire.Retiree and NS.histoire.Retiree(q)
        if not retiree then
            table.insert(res, { id = q, nom = ref.NomDeQuete(q, p), niveau = tonumber(Lire("QuestDB", q, "questLevel")) or 0,
                faite = p and p.faites and p.faites[q] and true or false })
        end
    end
    table.sort(res, function(a, b) if a.niveau ~= b.niveau then return a.niveau < b.niveau end return a.id < b.id end)
    return res
end

function ref.IndexObjetsPret()
    if not indexObjetsPret then pcall(ref.ConstruireIndexObjetsDeQuetes) end
    return indexObjetsPret
end

-- Les quetes liees a un objet, quel que soit le lien, pour un personnage :
-- { id, nom, niveau, role, etat ("faite", "en cours", "pas faite"), autres }
-- ; autres = les autres objets demandes par la meme quete.
function ref.QuetesDeLObjet(objet, p)
    local res = {}
    objet = tonumber(objet)
    if not objet or not ref.IndexObjetsPret() then return res end
    for _, l in ipairs(liensParObjet[objet] or {}) do
        local retiree = (NS.histoire and NS.histoire.Retiree and NS.histoire.Retiree(l.q)) or ref.Retiree(l.q)
        -- Seulement les quetes que ce personnage peut faire (camp, race, classe).
        local permise = not (p and NS.histoire and NS.histoire.PourCePerso) or NS.histoire.PourCePerso(p, l.q)
        if not retiree and permise then
            local autres = {}
            local o = Lire("QuestDB", l.q, "objectives")
            for _, it in ipairs(type(o) == "table" and type(o[3]) == "table" and o[3] or {}) do
                local x = tonumber(it[1])
                if x and x ~= objet then table.insert(autres, x) end
            end
            local requis = Lire("QuestDB", l.q, "requiredSourceItems")
            for _, x in ipairs(type(requis) == "table" and requis or {}) do
                x = tonumber(x)
                if x and x ~= objet then table.insert(autres, x) end
            end
            table.insert(res, { id = l.q, nom = ref.NomDeQuete(l.q, p), role = l.role, autres = autres,
                niveau = tonumber(Lire("QuestDB", l.q, "questLevel")) or 0, etat = ref.Etat(p, l.q) })
        end
    end
    -- D'abord les quetes en cours, puis celles a faire, enfin les faites.
    local rang = { ["en cours"] = 1, ["pas faite"] = 2, faite = 3 }
    table.sort(res, function(a, b)
        if rang[a.etat] ~= rang[b.etat] then return (rang[a.etat] or 2) < (rang[b.etat] or 2) end
        if a.niveau ~= b.niveau then return a.niveau < b.niveau end
        return a.id < b.id
    end)
    return res
end

-- Pour comparer des noms sans tenir compte des majuscules ni des accents.
local function Simplifier(texte)
    texte = string.lower(tostring(texte or ""))
    local accents = { ["à"]="a", ["â"]="a", ["ä"]="a", ["á"]="a", ["ç"]="c", ["é"]="e", ["è"]="e", ["ê"]="e",
        ["ë"]="e", ["î"]="i", ["ï"]="i", ["í"]="i", ["ô"]="o", ["ö"]="o", ["ó"]="o", ["ù"]="u", ["û"]="u",
        ["ü"]="u", ["ú"]="u", ["ñ"]="n", ["ß"]="ss", ["À"]="a", ["É"]="e", ["È"]="e", ["Ê"]="e" }
    texte = texte:gsub("[\195\197][\128-\191]", function(c) return accents[c] end)
    return texte
end
ref.Simplifier = Simplifier

-- Objets lies a une quete dont le nom contient tous les mots tapes.
local nomsSimplifies = {}
function ref.ChercherObjets(texte)
    local res = {}
    if not ref.IndexObjetsPret() then return res end
    local mots = {}
    for mot in string.gmatch(Simplifier(texte), "%S+") do table.insert(mots, mot) end
    if #mots == 0 then return res end
    for _, objet in ipairs(objetsLies) do
        local nom = nomsSimplifies[objet]
        if not nom then
            local vrai = NS.Appeler(NS.Lecture("C_Item.GetItemInfo", "GetItemInfo"), objet)
            nom = Simplifier(vrai or Lire("ItemDB", objet, "name") or "")
            -- Le nom du jeu (dans la langue du joueur) seulement une fois connu.
            if vrai then nomsSimplifies[objet] = nom end
        end
        local garde = nom ~= ""
        for _, mot in ipairs(mots) do
            if not string.find(nom, mot, 1, true) then garde = false break end
        end
        if garde then table.insert(res, objet) end
    end
    table.sort(res, function(a, b) return ref.NomDObjet(a) < ref.NomDObjet(b) end)
    return res
end

-- Les objets des sacs du personnage connecte qui servent a une quete.
function ref.ObjetsDeQueteDesSacs()
    local res, vus = {}, {}
    if not ref.IndexObjetsPret() then return res end
    local nombre = NS.Lecture("C_Container.GetContainerNumSlots", "GetContainerNumSlots")
    local idEn = NS.Lecture("C_Container.GetContainerItemID", "GetContainerItemID")
    for sac = 0, (_G.NUM_BAG_SLOTS or 4) do
        for case = 1, (tonumber(NS.Appeler(nombre, sac)) or 0) do
            local objet = tonumber(NS.Appeler(idEn, sac, case))
            if objet and not vus[objet] and liensParObjet[objet] then
                vus[objet] = true
                table.insert(res, objet)
            end
        end
    end
    table.sort(res, function(a, b) return ref.NomDObjet(a) < ref.NomDObjet(b) end)
    return res
end

-- Infobulle d'une quete pas encore prise : niveau, donneur, recompenses de la base.
function ref.InfobulleDeLaBase(tt, id, p)
    local L = NS.L
    tt:AddLine(ref.NomDeQuete(id, p), 1, 0.82, 0)
    ref.SigneQuestCore(tt)
    local niveau = Lire("QuestDB", id, "questLevel")
    if niveau then tt:AddLine(string.format(L.LEVEL, niveau), 0.7, 0.7, 0.7) end
    local donneurs = ref.Donneurs(id)
    local parObjet = ref.LignesDepartParObjet(id)
    if parObjet then
        for _, l in ipairs(parObjet) do tt:AddLine(l, 0.8, 0.8, 0.8, true) end
    elseif #donneurs > 0 then tt:AddLine(string.format(L.GIVEN_BY, table.concat(donneurs, ", ")), 0.8, 0.8, 0.8, true) end
    ref.LigneDonjon(tt, id)
    if NS.explications then pcall(NS.explications.Infobulle, tt, id) end
    local xp, estimee = ref.XPDeLaBase(id, p and p.niveau)
    local objets = ref.ObjetsDeLaBase(id)
    if xp or objets then
        tt:AddLine(" ")
        tt:AddLine(L.REWARDS, 1, 0.82, 0)
        if xp and xp > 0 then
            tt:AddLine("  " .. (estimee and string.format(L.REWARD_XP_ESTIMATED, xp) or string.format(L.REWARD_XP, xp)), 1, 1, 1)
        end
        for _, objet in ipairs(objets or {}) do LigneObjet(tt, { objet = objet, n = 1 }) end
        tt:AddLine(L.REWARD_BASE_NOTE, 0.6, 0.6, 0.6, true)
    end
end


-- ---------------------------------------------------------------------------
-- Lier et partager une quete depuis nos fenetres, comme dans le journal du
-- jeu : Maj+clic sur une quete la lie dans la discussion (canal en cours :
-- dire, groupe, raid, canal 1...) ; Ctrl+clic la partage avec le groupe si
-- elle est dans le journal. Toute ligne dont l'infobulle est celle d'une
-- quete en profite, sans rien changer a son clic normal.
-- ---------------------------------------------------------------------------
NS.lien = NS.lien or {}
local lien = NS.lien
local survolee = nil -- { id =, cadre = }

function lien.IndexJournal(id)
    id = tonumber(id)
    if not id then return nil end
    local indexDe = NS.Lecture("GetQuestLogIndexByID")
    if indexDe then
        local ok, i = pcall(indexDe, id)
        if ok and i and i > 0 then return i end
    end
    local titre = NS.Lecture("GetQuestLogTitle")
    if not titre then return nil end
    for i = 1, 40 do
        local t = { pcall(titre, i) }
        if not t[1] or t[2] == nil then break end
        if tonumber(t[9]) == id then return i end
    end
    return nil
end

function lien.Lien(id, p)
    id = tonumber(id)
    if not id then return nil end
    -- Le lien de Questie s'il est la (lien du jeu si la quete est au journal).
    local QL = _G.QuestieLoader and _G.QuestieLoader.ImportModule
    if QL then
        local ok, mod = pcall(QL, _G.QuestieLoader, "QuestieLink")
        if ok and mod and mod.GetNativeQuestLinkStringById then
            local okL, l = pcall(mod.GetNativeQuestLinkStringById, id)
            if okL and type(l) == "string" and l ~= "" then return l end
        end
    end
    local i = lien.IndexJournal(id)
    local lienJeu = NS.Lecture("GetQuestLink")
    if i and lienJeu then
        local okL, l = pcall(lienJeu, i)
        if okL and type(l) == "string" and l ~= "" then return l end
    end
    local nom = ref.NomDeQuete and ref.NomDeQuete(id, p)
    if type(nom) ~= "string" or nom == "" then return nil end
    return "[" .. nom .. "]"
end

function lien.PeutPartager(id)
    if not NS.Appeler(NS.Lecture("IsInGroup")) then return false end
    return lien.IndexJournal(id) ~= nil
end

function lien.Partager(id)
    local i = lien.IndexJournal(id)
    if not i then return false end
    NS.Appeler(NS.Lecture("SelectQuestLogEntry"), i)
    NS.Appeler(NS.Lecture("QuestLogPushQuest"))
    return true
end

function lien.Inserer(texte)
    if not texte then return false end
    local actif = NS.Lecture("ChatEdit_GetActiveWindow")
    local inserer = NS.Lecture("ChatEdit_InsertLink")
    if actif and actif() and inserer then
        inserer(texte)
        return true
    end
    -- Pas de saisie ouverte : on l'ouvre, le lien deja dedans.
    local ouvrir = NS.Lecture("ChatFrame_OpenChat")
    if ouvrir then ouvrir(texte) return true end
    return false
end

-- Appele par l'infobulle d'une quete : retient la quete sous la souris et
-- ajoute les deux aides en bas.
function lien.Survol(tt, id, p)
    id = tonumber(id)
    if not id or not tt then return end
    local cadre = tt.GetOwner and tt:GetOwner()
    survolee = { id = id, cadre = cadre, p = p }
    local L = NS.L
    if not (L.QUEST_LINK_HINT) then return end
    tt:AddLine(" ")
    tt:AddLine(L.QUEST_LINK_HINT, 0.6, 0.6, 0.6)
    if lien.PeutPartager(id) then tt:AddLine(L.QUEST_SHARE_HINT, 0.6, 0.6, 0.6) end
end

-- Au clic d'une ligne : vrai si le clic etait pour lier ou partager.
function lien.Clic(cadre)
    if not survolee or survolee.cadre ~= cadre then return false end
    -- L'infobulle de cette quete doit etre encore la (ligne recyclee sinon).
    local tt = _G.GameTooltip
    if not (tt and tt:IsShown() and tt:GetOwner() == cadre) then return false end
    local maj = NS.Appeler(NS.Lecture("IsShiftKeyDown"))
    local ctrl = NS.Appeler(NS.Lecture("IsControlKeyDown"))
    if maj then
        lien.Inserer(lien.Lien(survolee.id, survolee.p))
        return true
    end
    if ctrl and lien.PeutPartager(survolee.id) then
        lien.Partager(survolee.id)
        return true
    end
    return false
end

-- Un clic de ligne qui passe d'abord par lier / partager.
function lien.Envelopper(auClic)
    if not auClic then return nil end
    return function(self, ...)
        if lien.Clic(self) then return end
        return auClic(self, ...)
    end
end

do
    local avantQ, avantB = ref.InfobulleDeQuete, ref.InfobulleDeLaBase
    ref.InfobulleDeQuete = function(tt, q, id, p)
        avantQ(tt, q, id, p)
        pcall(lien.Survol, tt, id, p)
    end
    ref.InfobulleDeLaBase = function(tt, id, p)
        avantB(tt, id, p)
        pcall(lien.Survol, tt, id, p)
    end
end
