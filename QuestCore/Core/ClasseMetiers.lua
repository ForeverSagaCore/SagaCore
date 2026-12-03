local _, NS = ...

-- Classe et metiers : un objectif permanent, propre a chaque personnage,
-- qui suit toutes ses quetes de classe (les chaines de ClassCore) et toutes
-- les quetes des metiers qu'il a (QuestieDB : requiredSkill, ou le metier de
-- la quete dans zoneOrSort), dans l'ordre : par niveau, puis par chaine.
-- Chaque quete a un etat (faite, a rendre, en cours, a prendre, bloquee) et,
-- bloquee, la raison en une ligne (niveau, metier, quete d'avant). Le suivi
-- (onglet Classe et metiers de l'itineraire) le montre ; le guidage
-- (type "classeMetiers", Core/Guidage.lua) vise tout ce qui se fait
-- maintenant. Rien n'est jamais appele qui agisse : lecture seule.
--
-- Deux parties, posees chacune par son bouton : "classe" (ClassCore, onglet
-- Quetes de classe) et "metiers" (CraftCore, Monter mes metiers). Gardees
-- dans QuestCoreDB.permanents[personnage] ; retirees seulement par le joueur.

NS.classeMetiers = {}
local CM = NS.classeMetiers
local L = NS.L

local function Lire(...) return NS.ref.Lire(...) end
local function S() return NS.suite or _G.CoreSuite end

local function Bit(masque, rang)
    masque = tonumber(masque) or 0
    return math.floor(masque / 2 ^ (rang - 1)) % 2 == 1
end

-- ---------------------------------------------------------------------------
-- L'objectif : ce que le personnage connecte suit
-- ---------------------------------------------------------------------------

local function Fiche(creer)
    local cle = NS.ClePersonnage and NS.ClePersonnage()
    local d = QuestCoreDB
    if not cle or type(d) ~= "table" then return nil end
    if type(d.permanents) ~= "table" then
        if not creer then return nil end
        d.permanents = {}
    end
    local f = d.permanents[cle]
    if type(f) ~= "table" then
        if not creer then return nil end
        f = {}
        d.permanents[cle] = f
    end
    return f
end
-- Aussi pour les suites remarquables (Core/Remarquables.lua), gardees au
-- meme endroit.
CM.Fiche = Fiche

-- quoi : "classe", "metiers", ou nil (l'une ou l'autre).
function CM.Suivi(quoi)
    local f = Fiche(false)
    if not f then return false end
    if quoi then return f[quoi] == true end
    return f.classe == true or f.metiers == true
end

local cache
-- Les suites remarquables (Core/Remarquables.lua) lisent les memes quetes :
-- leur cache tombe avec celui-ci.
function CM.Invalider()
    cache = nil
    if NS.remarquables and NS.remarquables.Invalider then NS.remarquables.Invalider() end
end

-- Rafraichir ce qui montre l'objectif : la liste, le guidage, la carte, le suivi.
local function Rafraichir()
    CM.Invalider()
    local s = S()
    if s and s.Invalider then pcall(s.Invalider) end
    if NS.carte and NS.carte.Invalider then pcall(NS.carte.Invalider) end
    if NS.suivi and NS.suivi.Rendre then pcall(NS.suivi.Rendre) end
end
CM.Rafraichir = Rafraichir

-- Poser ou retirer une partie (quoi nil : les deux). Plus rien de suivi :
-- son guidage s'arrete (arret du joueur). Rend l'etat de la partie.
function CM.Suivre(quoi, oui)
    local f = Fiche(oui and true or false)
    if f then
        if quoi then f[quoi] = oui and true or nil
        else f.classe, f.metiers = oui and true or nil, oui and true or nil end
    end
    -- Le guidage d'une partie qui n'est plus suivie s'arrete (un guidage
    -- par onglet : la classe, ou les metiers).
    local g = NS.guidage
    if g and g.EstActif then
        for _, q in ipairs({ "classe", "metiers" }) do
            if not CM.Suivi(q) and g.EstActif("classeMetiers", { quoi = q }) then pcall(S().Arreter, "joueur") end
        end
        if not CM.Suivi() and g.EstActif("classeMetiers", {}) then pcall(S().Arreter, "joueur") end
    end
    Rafraichir()
    return quoi and CM.Suivi(quoi) or CM.Suivi()
end

-- ---------------------------------------------------------------------------
-- Les metiers du personnage connecte
-- ---------------------------------------------------------------------------

-- Le metier (identifiant de la ligne de competence) que donne le classement
-- d'une quete dans la base (zoneOrSort negatif) : constantes du jeu.
local METIER_DU_CLASSEMENT = { [-24] = 182, [-101] = 356, [-121] = 164, [-181] = 171, [-182] = 165,
    [-201] = 202, [-264] = 197, [-304] = 185, [-324] = 129, [-371] = 773, [-373] = 755 }
-- Fetes saisonnieres (classement de la base) : seulement pendant la fete.
local SAISONNIERES = { [-22] = true, [-364] = true, [-366] = true, [-369] = true, [-370] = true, [-374] = true,
    [-376] = true, [-1002] = true, [-1003] = true, [-1005] = true }
-- Cuisine, peche et secourisme apres les metiers principaux (comme CraftCore).
local SECONDAIRES = { [185] = 1, [356] = 2, [129] = 3 }

-- { { ligne, nom, rang } } : ceux que CraftCore a releves, sinon ceux que
-- donne le jeu (GetProfessions), sinon rien (on ne suppose pas un metier).
function CM.Metiers()
    local liste = {}
    local api = _G.CraftCoreAPI
    if api and api.MetiersDuPersonnage then
        local ok, l = pcall(api.MetiersDuPersonnage)
        if ok and type(l) == "table" then
            for _, m in ipairs(l) do
                if tonumber(m.ligne) then table.insert(liste, { ligne = tonumber(m.ligne), nom = m.nom, rang = tonumber(m.rang) or 0 }) end
            end
        end
    end
    if #liste == 0 then
        local metiers, info = NS.Lecture("GetProfessions"), NS.Lecture("GetProfessionInfo")
        if metiers and info then
            local ok, a, b, c, d, e, f = pcall(metiers)
            if ok then
                for _, index in pairs({ a, b, c, d, e, f }) do
                    local okI, nom, _, rang, _, _, _, ligne = pcall(info, index)
                    if okI and tonumber(ligne) then table.insert(liste, { ligne = tonumber(ligne), nom = nom, rang = tonumber(rang) or 0 }) end
                end
            end
        end
    end
    for _, m in ipairs(liste) do if type(m.nom) ~= "string" or m.nom == "" then m.nom = "#" .. m.ligne end end
    table.sort(liste, function(a, b)
        local sa, sb = SECONDAIRES[a.ligne] or 0, SECONDAIRES[b.ligne] or 0
        if sa ~= sb then return sa < sb end
        return a.nom < b.nom
    end)
    return liste
end

-- ---------------------------------------------------------------------------
-- L'index des quetes de metiers (toute la base, une fois, par lots)
-- Une quete de metier que le personnage n'a pas : jamais proposee (ni dans
-- Mon histoire, ni dans un itineraire). Le metier vient de la base
-- (requiredSkill) ou du classement de la quete.
local mesLignes, mesLignesQuand = nil, 0
function CM.MetierDeQuete(id)
    local rs = Lire("QuestDB", id, "requiredSkill")
    local metier = type(rs) == "table" and tonumber(rs[1]) or nil
    return metier or METIER_DU_CLASSEMENT[tonumber(Lire("QuestDB", id, "zoneOrSort")) or 0]
end
local mesNoms, mesPrincipaux = {}, 0
local function Relire()
    local maintenant = GetTime and GetTime() or 0
    if not mesLignes or maintenant - mesLignesQuand > 10 then
        mesLignes, mesLignesQuand, mesNoms = {}, maintenant, {}
        mesPrincipaux = 0
        for _, m in ipairs(CM.Metiers()) do
            mesLignes[m.ligne] = true
            if not SECONDAIRES[m.ligne] then mesPrincipaux = mesPrincipaux + 1 end
            if type(m.nom) == "string" and m.nom ~= "" and not m.nom:find("^#") then table.insert(mesNoms, m.nom:lower()) end
        end
    end
end
-- Forever : les quetes de camping (classement -666), une par metier
-- (« Introduction au camping : la forge »...), sans metier dans la base :
-- la sienne est celle dont le titre porte le nom d'un de vos metiers.
local CAMPING = -666
-- Les noms de metiers (francais et anglais) : une quete de camping qui en
-- nomme un que vous n'avez pas n'est pas pour vous.
-- Les metiers principaux (deux au plus par personnage) ; les secondaires
-- (peche, cuisine, secourisme) s'apprennent toujours en plus.
local NOMS_METIERS = { "alchimie", "alchemy", "forge", "blacksmithing", "enchantement", "enchanting",
    "ingénierie", "engineering", "herboristerie", "herbalism", "travail du cuir", "leatherworking",
    "dépeçage", "skinning", "couture", "tailoring", "minage", "mining" }
local function EstCamping(id)
    if tonumber(Lire("QuestDB", id, "zoneOrSort")) == CAMPING then return true end
    for _, t in ipairs({ NS.ref.NomDeQuete and NS.ref.NomDeQuete(id), Lire("QuestDB", id, "name") }) do
        if type(t) == "string" and t:lower():find("camping", 1, true) then return true end
    end
    return false
end
function CM.PasPourMoi(id)
    Relire()
    if EstCamping(id) then
        -- Le titre (dans la langue du jeu et en anglais) nomme le metier.
        local titres = {}
        for _, t in ipairs({ NS.ref.NomDeQuete and NS.ref.NomDeQuete(id), Lire("QuestDB", id, "name") }) do
            if type(t) == "string" then table.insert(titres, t:lower()) end
        end
        local metierNomme = false
        for _, t in ipairs(titres) do
            for _, nom in ipairs(mesNoms) do
                if t:find(nom, 1, true) then return false end
            end
            for _, nom in ipairs(NOMS_METIERS) do
                if t:find(nom, 1, true) then metierNomme = true end
            end
        end
        -- Un metier principal nomme qui n'est pas le votre, alors que vous en
        -- avez deja deux : pas pour vous. Moins de deux metiers (debut de
        -- l'aventure, ou metiers illisibles) : ces quetes servent justement a
        -- en choisir un, elles restent toutes. Les secondaires restent toujours.
        if metierNomme and mesPrincipaux >= 2 then return true end
        return false
    end
    -- Une quete qui demande un rang dans un metier (requiredSkill) : seulement
    -- si vous l'avez. Une quete simplement rangee dans un metier : comme le
    -- camping, elle reste tant que vous pouvez encore apprendre ce metier.
    local rs = Lire("QuestDB", id, "requiredSkill")
    local exige = type(rs) == "table" and tonumber(rs[1]) or nil
    if exige then return not mesLignes[exige] end
    local metier = CM.MetierDeQuete(id)
    if not metier or mesLignes[metier] then return false end
    if SECONDAIRES[metier] then return false end
    return mesPrincipaux >= 2
end

-- ---------------------------------------------------------------------------

local index, indexPret, indexEnCours = nil, false, false

local function Liste(v)
    local r = {}
    for _, x in ipairs(type(v) == "table" and v or {}) do if tonumber(x) then table.insert(r, tonumber(x)) end end
    return r
end

local function Noter(id)
    local rs = Lire("QuestDB", id, "requiredSkill")
    local metier = type(rs) == "table" and tonumber(rs[1]) or nil
    local rang = type(rs) == "table" and tonumber(rs[2]) or 0
    if not metier then metier = METIER_DU_CLASSEMENT[tonumber(Lire("QuestDB", id, "zoneOrSort")) or 0] end
    if not metier then return end
    -- Les quetes a repeter (drapeau 1) ne font pas une suite.
    if Bit(Lire("QuestDB", id, "specialFlags"), 1) then return end
    index[id] = { id = id, metier = metier, rang = rang or 0 }
end

-- synchrone : tout de suite (essais) ; sinon 400 quetes par image.
function CM.Indexer(synchrone)
    if indexPret or indexEnCours then return indexPret end
    local base = _G.QuestDB
    if not (type(base) == "table" and base.GetAllIds) then return false end
    local ok, ids = pcall(base.GetAllIds)
    if not ok or type(ids) ~= "table" then return false end
    index = {}
    if synchrone then
        for _, id in ipairs(ids) do Noter(id) end
        indexPret = true
        return true
    end
    indexEnCours = true
    local rang, cadre = 1, CreateFrame("Frame")
    cadre:SetScript("OnUpdate", function(self)
        local fin = math.min(#ids, rang + 400)
        for i = rang, fin do Noter(ids[i]) end
        rang = fin + 1
        if rang > #ids then
            self:SetScript("OnUpdate", nil)
            indexEnCours, indexPret = false, true
            Rafraichir()
        end
    end)
    return false
end

-- ---------------------------------------------------------------------------
-- L'etat d'une quete, et la raison quand elle est bloquee
-- ---------------------------------------------------------------------------

local function NiveauDe(moi)
    local n = tonumber(moi and moi.niveau) or 0
    return math.max(n, tonumber(NS.Appeler(UnitLevel, "player")) or 0)
end

local function Titre(id, moi) return NS.ref.NomDeQuete(id, moi) end

local function Admise(moi, id)
    local P = NS.parcours
    return P.RaceAdmise(moi, id) and P.ClasseAdmise(moi, id)
end

-- Plus prenable : retiree du jeu (liste noire, aucun donneur), ou au-dessus
-- de son niveau maximum. Faite ou au journal, elle reste.
local function HorsDeJeu(moi, id)
    if (moi.faites and moi.faites[id]) or (moi.quetes and moi.quetes[id]) then return false end
    if NS.ref.Retiree and NS.ref.Retiree(id) then return true end
    if NS.histoire and NS.histoire.Retiree and NS.histoire.Retiree(id) then return true end
    local maxi = tonumber(Lire("QuestDB", id, "requiredMaxLevel")) or 0
    return maxi > 0 and NiveauDe(moi) > maxi
end

-- Parmi `ids`, les quetes de ce personnage : sa race et sa classe, encore
-- dans le jeu, et pas fermees par une autre deja faite (exclusiveTo).
function CM.Miennes(moi, ids)
    local r = {}
    for _, id in ipairs(ids) do
        if Admise(moi, id) and not HorsDeJeu(moi, id) then table.insert(r, id) end
    end
    local faites = moi.faites or {}
    for i = #r, 1, -1 do
        local id = r[i]
        if not faites[id] then
            for _, x in ipairs(Liste(Lire("QuestDB", id, "exclusiveTo"))) do
                if faites[x] then table.remove(r, i) break end
            end
        end
    end
    return r
end

-- Le prerequis qui manque : celui du guidage ; parmi « l'une suffit », la
-- premiere que ce personnage peut faire.
local function Manque(moi, id)
    local g = NS.guidage
    local x = g and g.PrerequisManquant and g.PrerequisManquant(moi, id)
    if not x then return nil end
    local _, une = NS.ref.Prerequis(id)
    for _, u in ipairs(une) do
        if u == x then
            for _, v in ipairs(une) do if Admise(moi, v) and not HorsDeJeu(moi, v) then return v end end
            break
        end
    end
    return x
end

-- etat, code, texte (une ligne), niveau de deblocage.
--   etat : "faite", "rendre", "cours", "prendre", "bloquee" ;
--   code (bloquee) : "echouee", "niveau", "metier", "apres", "inconnu" ;
--   code (prendre) : "objet" (lancee par un objet : ou le ramasser).
-- metiers : { [ligne] = { nom, rang } }.
function CM.Etat(moi, id, metiers)
    if moi.faites and moi.faites[id] then return "faite" end
    local q = moi.quetes and moi.quetes[id]
    if q then
        if q.complete == -1 then return "bloquee", "echouee", L.ZONE_WHY_FAILED end
        return (q.complete == true) and "rendre" or "cours"
    end
    if SAISONNIERES[tonumber(Lire("QuestDB", id, "zoneOrSort")) or 0] then return "bloquee", "saison", L.PERM_WHY_SEASON end
    -- Le niveau et le rang de metier qui manquent : les deux dits ensemble,
    -- pour savoir d'un coup a partir de quand elle se debloque.
    local requis = tonumber(Lire("QuestDB", id, "requiredLevel")) or 0
    local f = index and index[id]
    local m = f and metiers and metiers[f.metier]
    local rangManque = f and f.rang > 0 and m and (m.rang or 0) < f.rang
    if requis > NiveauDe(moi) then
        if rangManque then return "bloquee", "niveau", string.format(L.PERM_WHY_LEVEL_SKILL, requis, m.nom, f.rang), requis end
        return "bloquee", "niveau", string.format(L.ZONE_WHY_LEVEL, requis), requis
    end
    if f and f.rang > 0 and not m then return "bloquee", "metier", L.PERM_WHY_PROF end
    if rangManque then return "bloquee", "metier", string.format(L.PERM_WHY_SKILL, m.nom, f.rang) end
    local manque = Manque(moi, id)
    if manque then return "bloquee", "apres", string.format(L.ZONE_WHY_AFTER, Titre(manque, moi)) end
    local niveauAvant = moi.niveau
    moi.niveau = NiveauDe(moi)
    local prenable = NS.parcours.Prenable(moi, id)
    moi.niveau = niveauAvant
    if not prenable then return "bloquee", "inconnu", L.ZONE_WHY_UNKNOWN end
    local debut = Lire("QuestDB", id, "startedBy")
    local parPnj = type(debut) == "table" and ((type(debut[1]) == "table" and #debut[1] > 0) or (type(debut[2]) == "table" and #debut[2] > 0))
    if not parPnj and type(debut) == "table" and type(debut[3]) == "table" and #debut[3] > 0 then
        local _, pnj, conteneur = NS.pages.SourceDObjet(id)
        local texte = (pnj and string.format(L.PAGES_ITEM_ON, pnj)) or (conteneur and string.format(L.PAGES_ITEM_IN, conteneur))
            or L.PAGES_ITEM_UNKNOWN
        return "prendre", "objet", texte
    end
    return "prendre"
end

-- ---------------------------------------------------------------------------
-- Les chaines
-- ---------------------------------------------------------------------------

-- Union-find sur des identifiants.
local function Ensembles()
    local parent = {}
    local E = {}
    function E.Racine(x)
        while parent[x] and parent[x] ~= x do x = parent[x] end
        return x
    end
    function E.Ajouter(x) parent[x] = parent[x] or x end
    function E.Unir(a, b)
        if not (parent[a] and parent[b]) then return end
        local ra, rb = E.Racine(a), E.Racine(b)
        if ra ~= rb then if ra < rb then parent[rb] = ra else parent[ra] = rb end end
    end
    return E
end

-- Les memes quetes donnees par plusieurs PNJ (exclusiveTo : faire l'une
-- ferme les autres) ne font qu'une etape : { [id] = groupe }, groupe = { ids }.
local function Alternatives(ids)
    local E = Ensembles()
    local dans = {}
    for _, id in ipairs(ids) do E.Ajouter(id) dans[id] = true end
    for _, id in ipairs(ids) do
        for _, x in ipairs(Liste(Lire("QuestDB", id, "exclusiveTo"))) do if dans[x] then E.Unir(id, x) end end
    end
    local groupes, de = {}, {}
    for _, id in ipairs(ids) do
        local r = E.Racine(id)
        groupes[r] = groupes[r] or {}
        table.insert(groupes[r], id)
        de[id] = groupes[r]
    end
    return de
end

local RANG_ETAT = { faite = 1, rendre = 2, cours = 3, prendre = 4, bloquee = 5 }

local function Requis(id) return tonumber(Lire("QuestDB", id, "requiredLevel")) or 0 end
local function Nom(id) return tostring(Lire("QuestDB", id, "name") or id) end

-- L'ordre d'une chaine : chaque quete apres ses prerequis et apres celle
-- dont elle est la suite (nextQuestInChain), dans la chaine ; puis par
-- niveau requis.
local function Ordonner(ids)
    local dans, avant = {}, {}
    for _, id in ipairs(ids) do dans[id] = true avant[id] = {} end
    for _, id in ipairs(ids) do
        local groupe, une = NS.ref.Prerequis(id)
        for _, x in ipairs(groupe) do if dans[x] then table.insert(avant[id], x) end end
        for _, x in ipairs(une) do if dans[x] then table.insert(avant[id], x) end end
        local suivante = tonumber(Lire("QuestDB", id, "nextQuestInChain"))
        if suivante and dans[suivante] and suivante ~= id then table.insert(avant[suivante], id) end
    end
    local prof = {}
    local function Profondeur(id, vus)
        if prof[id] then return prof[id] end
        if vus[id] then return 0 end
        vus[id] = true
        local d = 0
        for _, x in ipairs(avant[id]) do d = math.max(d, Profondeur(x, vus) + 1) end
        vus[id] = nil
        prof[id] = d
        return d
    end
    for _, id in ipairs(ids) do Profondeur(id, {}) end
    local tries = {}
    for _, id in ipairs(ids) do table.insert(tries, id) end
    table.sort(tries, function(a, b)
        if prof[a] ~= prof[b] then return prof[a] < prof[b] end
        if Requis(a) ~= Requis(b) then return Requis(a) < Requis(b) end
        return a < b
    end)
    return tries
end

-- Une etape (une quete, ou ses alternatives) : l'etat de la plus avancee.
-- `equivalentes` : { [nom:niveau] = chaine } des quetes faites de la
-- section ; une autre version d'une quete deja faite (meme nom, meme niveau
-- requis, dans une autre chaine : un autre point de depart) compte faite.
local function Etape(moi, groupe, metiers, equivalentes, chaine)
    local meilleure
    for _, id in ipairs(groupe) do
        local etat, code, texte, niveau = CM.Etat(moi, id, metiers)
        local e = { id = id, etat = etat, code = code, texte = texte, niveau = niveau }
        if not meilleure or RANG_ETAT[etat] < RANG_ETAT[meilleure.etat] then meilleure = e end
    end
    -- Une quete d'approche (elle mene a une autre) dont la suite est deja
    -- prise ou faite : son role est rempli, elle ne se prend plus.
    if meilleure.etat == "prendre" or meilleure.etat == "bloquee" then
        for _, champ in ipairs({ "nextQuestInChain", "breadcrumbForQuestId" }) do
            local x = tonumber(Lire("QuestDB", meilleure.id, champ))
            if x and x > 0 and ((moi.faites and moi.faites[x]) or (moi.quetes and moi.quetes[x])) then
                meilleure.etat, meilleure.code, meilleure.texte, meilleure.niveau = "faite", "passee", nil, nil
                break
            end
        end
    end
    if equivalentes and (meilleure.etat == "prendre" or meilleure.etat == "bloquee") then
        local ch = equivalentes[Nom(meilleure.id) .. ":" .. Requis(meilleure.id)]
        if ch and ch ~= chaine then
            meilleure.etat, meilleure.code, meilleure.texte, meilleure.niveau = "faite", "equivalente", nil, nil
        end
    end
    meilleure.alternatives = groupe
    meilleure.nom = Titre(meilleure.id, moi)
    meilleure.niveauQuete = tonumber(Lire("QuestDB", meilleure.id, "questLevel")) or 0
    return meilleure
end

-- Les etapes d'une chaine, alternatives reunies, dans l'ordre de la chaine.
local function EtapesDe(moi, ids, metiers, equivalentes, chaine)
    local de = Alternatives(ids)
    local vus, etapes = {}, {}
    for _, id in ipairs(Ordonner(ids)) do
        local g = de[id]
        if not vus[g] then
            vus[g] = true
            table.insert(etapes, Etape(moi, g, metiers, equivalentes, chaine))
        end
    end
    return etapes
end

-- Les quetes faites d'une section : { [nom:niveau] = chaine }.
local function Equivalentes(moi, chaines)
    local t = {}
    for _, c in ipairs(chaines) do
        for _, id in ipairs(c.ids) do
            if moi.faites and moi.faites[id] then t[Nom(id) .. ":" .. Requis(id)] = c.cle end
        end
    end
    return t
end

local function Bilan(c)
    c.faites, c.total = 0, #c.etapes
    for _, e in ipairs(c.etapes) do if e.etat == "faite" then c.faites = c.faites + 1 end end
    c.finie = c.total > 0 and c.faites >= c.total
    return c
end

-- Des chaines { cle, ids, niveau, rangTri } en etapes, par niveau puis par
-- chaine.
local function Chaines(moi, liste, metiers)
    table.sort(liste, function(a, b)
        if a.niveau ~= b.niveau then return a.niveau < b.niveau end
        if (a.rangTri or 0) ~= (b.rangTri or 0) then return (a.rangTri or 0) < (b.rangTri or 0) end
        return a.premiere < b.premiere
    end)
    local equivalentes = Equivalentes(moi, liste)
    local res = {}
    for _, c in ipairs(liste) do
        local ch = Bilan({ titre = c.titre, pourquoi = c.pourquoi, cle = c.cle,
            etapes = EtapesDe(moi, c.ids, metiers, equivalentes, c.cle) })
        -- Une chaine qui n'est faite que d'autres versions de quetes deja
        -- faites (un autre point de depart) n'est pas celle du personnage.
        local autre = ch.total > 0
        for _, e in ipairs(ch.etapes) do if e.code ~= "equivalente" and e.code ~= "passee" then autre = false end end
        if ch.total > 0 and not autre then
            ch.titre = ch.titre or ch.etapes[#ch.etapes].nom
            table.insert(res, ch)
        end
    end
    return res
end
-- Aussi pour les suites remarquables : memes etapes, memes etats.
CM.Chaines = Chaines

-- Les quetes de classe : les chaines de ClassCore, par niveau puis par chaine.
local function SectionClasse(moi, metiers)
    local s = { cle = "classe", titre = L.PERM_CLASS, chaines = {} }
    local api = _G.ClassCoreAPI
    if not (api and api.QuetesDeClasse) then s.vide = L.PERM_CLASS_NEED return s end
    local ok, chaines, raison = pcall(api.QuetesDeClasse)
    if not ok or type(chaines) ~= "table" then
        s.vide = (raison == "base") and L.NO_DB or L.PERM_READING
        s.attente = true
        return s
    end
    -- Une quete de classe d'un metier que le personnage n'a pas n'est pas
    -- la sienne (metiers connus seulement ; sinon elle reste, bloquee).
    local avecMetiers = next(metiers) ~= nil
    local liste = {}
    for _, c in ipairs(chaines) do
        local ids = {}
        for _, id in ipairs(type(c.ids) == "table" and c.ids or {}) do
            local f = index and index[id]
            if not (avecMetiers and f and not metiers[f.metier]) then table.insert(ids, id) end
        end
        if #ids > 0 then
            local premiere = tonumber(c.cle) or ids[1]
            table.insert(liste, { titre = c.titre, niveau = tonumber(c.niveau) or 0, premiere = premiere, cle = "c" .. premiere, ids = ids })
        end
    end
    s.chaines = Chaines(moi, liste, metiers)
    if #s.chaines == 0 then s.vide = L.PERM_CLASS_NONE end
    return s
end

-- Les quetes d'un metier : celles de l'index pour ce metier, pour ce
-- personnage, reunies en chaines (prerequis et suites) ; les chaines par
-- niveau requis, puis rang de metier.
local function SectionMetier(moi, m, metiers)
    local s = { cle = "m" .. m.ligne, titre = string.format(L.PERM_PROF_TITLE, m.nom, m.rang or 0), chaines = {} }
    local candidates = {}
    for id, f in pairs(index or {}) do
        if f.metier == m.ligne then table.insert(candidates, id) end
    end
    -- Une quete fermee par une autre deja faite n'est plus a faire.
    local ids = CM.Miennes(moi, candidates)
    local miennes = {}
    for _, id in ipairs(ids) do miennes[id] = index[id] end
    table.sort(ids)
    local E = Ensembles()
    for _, id in ipairs(ids) do E.Ajouter(id) end
    for _, id in ipairs(ids) do
        local groupe, une = NS.ref.Prerequis(id)
        for _, x in ipairs(groupe) do if miennes[x] then E.Unir(id, x) end end
        for _, x in ipairs(une) do if miennes[x] then E.Unir(id, x) end end
        local suivante = tonumber(Lire("QuestDB", id, "nextQuestInChain"))
        if suivante and miennes[suivante] then E.Unir(id, suivante) end
        for _, x in ipairs(Liste(Lire("QuestDB", id, "exclusiveTo"))) do if miennes[x] then E.Unir(id, x) end end
    end
    local groupes = {}
    for _, id in ipairs(ids) do
        local r = E.Racine(id)
        groupes[r] = groupes[r] or {}
        table.insert(groupes[r], id)
    end
    local liste = {}
    for r, g in pairs(groupes) do
        local niveau, rang = 99, 9999
        for _, id in ipairs(g) do
            niveau = math.min(niveau, Requis(id))
            rang = math.min(rang, miennes[id].rang or 0)
        end
        table.insert(liste, { cle = "m" .. m.ligne .. ":" .. r, ids = g, niveau = niveau, rangTri = rang, premiere = r })
    end
    s.chaines = Chaines(moi, liste, metiers)
    if #s.chaines == 0 then s.vide = L.PERM_PROF_NONE end
    return s
end

-- Tout l'objectif du personnage : { sections = { { cle, titre, vide, chaines =
-- { { titre, cle, etapes, faites, total, finie } } } }, maintenant, fait,
-- total, attendre }. Gardee une seconde (le suivi se redessine souvent).
function CM.Tout(moi)
    if not moi then return { sections = {}, maintenant = 0, fait = 0, total = 0 } end
    local t = (GetTime and GetTime()) or 0
    if cache and cache.moi == moi and t - cache.t < 1 and t >= cache.t then return cache.r end
    local metiersListe = CM.Metiers()
    local metiers = {}
    for _, m in ipairs(metiersListe) do metiers[m.ligne] = m end
    CM.Indexer()
    local r = { sections = {}, maintenant = 0, fait = 0, total = 0, metiers = metiers }
    if CM.Suivi("classe") then table.insert(r.sections, SectionClasse(moi, metiers)) end
    if CM.Suivi("metiers") then
        if not indexPret then
            table.insert(r.sections, { cle = "metiers", titre = L.PERM_PROFS, chaines = {}, vide = L.PERM_READING, attente = true })
        elseif #metiersListe == 0 then
            table.insert(r.sections, { cle = "metiers", titre = L.PERM_PROFS, chaines = {}, vide = L.PERM_PROF_UNKNOWN })
        else
            for _, m in ipairs(metiersListe) do table.insert(r.sections, SectionMetier(moi, m, metiers)) end
        end
    end
    CM.Totaliser(r)
    cache = { moi = moi, t = t, r = r }
    return r
end

-- Ce qui se fait maintenant, et ce qui se debloquera le plus tot : les
-- comptes de chaque section et de tout l'objectif `r`.
function CM.Totaliser(r)
    r.maintenant, r.fait, r.total = 0, 0, 0
    for _, s in ipairs(r.sections) do
        if s.attente then r.attente = true end
        s.faites, s.total = 0, 0
        for _, c in ipairs(s.chaines) do
            s.faites, s.total = s.faites + c.faites, s.total + c.total
            for _, e in ipairs(c.etapes) do
                r.total = r.total + 1
                if e.etat == "faite" then r.fait = r.fait + 1
                elseif e.etat ~= "bloquee" then r.maintenant = r.maintenant + 1
                elseif e.code ~= "echouee" and e.code ~= "saison" then
                    local cle = e.niveau or 1e6
                    if not r.attendre or cle < r.attendre.cle then
                        r.attendre = { id = e.id, texte = e.nom .. " : " .. tostring(e.texte or ""), cle = cle }
                    end
                end
            end
        end
    end
    return r
end

-- Pour le guidage : les quetes a viser maintenant (en cours, a rendre, a
-- prendre ; toutes les alternatives d'une etape a prendre, la plus proche
-- l'emporte), le compte fait / total, et ce qu'on attend sinon.
function CM.AGuider(moi, quoi)
    -- Un onglet, un guidage : la classe, ou les metiers, jamais melanges.
    return CM.Viser(moi, CM.Tout(moi), function(s) return not quoi or (quoi == "classe") == (s.cle == "classe") end)
end

-- Les quetes a viser dans l'objectif `r` (CM.Tout, ou celui des suites
-- remarquables), sections retenues par `garder` (toutes sans lui).
function CM.Viser(moi, r, garder)
    local ids, vus = {}, {}
    local function Ajouter(id) if not vus[id] then vus[id] = true table.insert(ids, id) end end
    local fait, total, attendre = 0, 0, nil
    for _, s in ipairs(r.sections) do
      if not garder or garder(s) then
        for _, c in ipairs(s.chaines) do
            for _, e in ipairs(c.etapes) do
                total = total + 1
                if e.etat == "faite" then fait = fait + 1
                elseif e.etat == "bloquee" and e.code ~= "echouee" and e.code ~= "saison" then
                    local cle = e.niveau or 1e6
                    if not attendre or cle < attendre.cle then
                        attendre = { id = e.id, texte = e.nom .. " : " .. tostring(e.texte or ""), cle = cle }
                    end
                end
            end
        end
      end
    end
    for _, s in ipairs(r.sections) do
      if not garder or garder(s) then
        for _, c in ipairs(s.chaines) do
            for _, e in ipairs(c.etapes) do
                if e.etat == "cours" or e.etat == "rendre" then Ajouter(e.id)
                elseif e.etat == "prendre" then
                    for _, a in ipairs(e.alternatives or { e.id }) do
                        if a == e.id or CM.Etat(moi, a, r.metiers or {}) == "prendre" then Ajouter(a) end
                    end
                end
            end
        end
      end
    end
    return { ids = ids, fait = fait, total = total, attendre = attendre, attente = r.attente,
        toutFait = total > 0 and fait >= total and not r.attente }
end

-- ---------------------------------------------------------------------------
-- Ce que montrent le suivi et la fenetre (memes chiffres, memes groupes)
-- ---------------------------------------------------------------------------
-- Logique pure, partagee par l'onglet du suivi (UI/Suivi.lua) et la page
-- de la fenetre (UI/Fenetre.lua) : les deux disent exactement la meme chose.
-- Elle vaut pour toute donnee de la meme forme que CM.Tout (les suites
-- remarquables aussi).

-- Les parties d'un onglet : "classe" la classe seule, "metiers" tout le
-- reste (chaque metier) ; une autre sorte (suites remarquables) : tout.
function CM.DansOnglet(sec, quoi)
    if quoi ~= "classe" and quoi ~= "metiers" then return true end
    return (quoi == "classe") == (sec.cle == "classe")
end

-- L'avancement d'une partie, comme celui d'un itineraire (« 18 % ») : un
-- pourcentage, pour ne pas se lire comme un nombre de quetes. 100 % : tout
-- est fait, jamais avant.
function CM.Pourcent(f, tot)
    if not tot or tot <= 0 then return 0 end
    local pct = math.floor(f * 100 / tot + 0.5)
    if f < tot then pct = math.min(pct, 99) end
    return pct
end

-- Compte d'un onglet : faisables maintenant, faites, total. Le premier est
-- le chiffre de l'onglet rond, et celui de « A faire maintenant (N) ».
function CM.Compter(tout, quoi)
    local n, f, tot = 0, 0, 0
    for _, sec in ipairs(tout and tout.sections or {}) do
        if CM.DansOnglet(sec, quoi) then
            for _, c in ipairs(sec.chaines or {}) do
                for _, e in ipairs(c.etapes or {}) do
                    tot = tot + 1
                    if e.etat == "faite" then f = f + 1 elseif e.etat ~= "bloquee" then n = n + 1 end
                end
            end
        end
    end
    return n, f, tot
end

-- Ce qu'une suite montre, comme les suites du journal : finie (« Deja
-- fait »), toutes ses quetes ; sinon, les quetes faites ne se montrent plus.
-- Celles qui se font maintenant sont deroulees (etat, raison, longue-vue) ;
-- a defaut (« Plus tard »), la premiere qui reste, avec ce qui la bloque.
-- Les autres suivent en gris. Le numero reste la place de la quete dans la
-- suite (deux faites : la suite commence a 3).
-- Rend { { e, rang, suivante } } et le nombre de quetes deroulees.
function CM.LignesDeSuite(c)
    local plusieurs = #c.etapes > 1
    local faisable = false
    for _, e in ipairs(c.etapes) do
        if e.etat ~= "faite" and e.etat ~= "bloquee" then faisable = true end
    end
    local lignes, deroulees, tete = {}, 0, false
    for n, e in ipairs(c.etapes) do
        if c.finie or e.etat ~= "faite" then
            local enEntier = c.finie or e.etat ~= "bloquee" or (not faisable and not tete)
            if e.etat ~= "faite" and enEntier then tete = true end
            if enEntier then deroulees = deroulees + 1 end
            table.insert(lignes, { e = e, rang = plusieurs and n or nil, suivante = not enEntier })
        end
    end
    return lignes, deroulees
end

-- Les suites d'une partie en trois groupes : a faire maintenant (une quete
-- faisable), plus tard (par niveau de deblocage) et deja fait (finies).
function CM.Grouper(sec)
    local maintenant, plusTard, faites = {}, {}, {}
    for _, c in ipairs(sec.chaines or {}) do
        local faisable, cle = false, nil
        for _, e in ipairs(c.etapes or {}) do
            if e.etat ~= "faite" and e.etat ~= "bloquee" then faisable = true end
            if e.etat == "bloquee" then cle = math.min(cle or 1e6, e.niveau or e.niveauQuete or 1e6) end
        end
        c.cleTri = cle or 0
        if c.finie then table.insert(faites, c)
        elseif faisable then table.insert(maintenant, c)
        else table.insert(plusTard, c) end
    end
    table.sort(plusTard, function(x, y2) return x.cleTri < y2.cleTri end)
    return maintenant, plusTard, faites
end

-- Le suivi se tient a jour : une quete prise, rendue, un niveau, un metier.
do
    local f = CreateFrame("Frame")
    for _, ev in ipairs({ "QUEST_ACCEPTED", "QUEST_TURNED_IN", "QUEST_REMOVED", "PLAYER_LEVEL_UP", "SKILL_LINES_CHANGED" }) do
        pcall(f.RegisterEvent, f, ev)
    end
    f:SetScript("OnEvent", function() cache = nil end)
end

-- Une quete de classe ou de metier qui devient prenable (un niveau, une
-- quete rendue, un rang de metier) : le joueur est prevenu tout de suite,
-- au centre de l'ecran et dans la discussion, avec son nom. Il n'a plus
-- qu'a cliquer sur Guider dans l'onglet Classe et metiers. Lecture seule.
do
    local connues
    local function Prenables(moi)
        local ok, r = pcall(CM.Tout, moi)
        local t = {}
        if not ok or type(r) ~= "table" then return nil end
        if r.attente then return nil end
        for _, sec in ipairs(r.sections or {}) do
            for _, c in ipairs(sec.chaines or {}) do
                for _, e in ipairs(c.etapes or {}) do
                    if e.etat == "prendre" then t[e.id] = e.nom end
                end
            end
        end
        return t
    end
    local function Verifier()
        if not CM.Suivi() then connues = nil return end
        local moi = NS.base and NS.base.Perso and NS.base.Perso(NS.ClePersonnage())
        if not moi then return end
        cache = nil
        local maintenant = Prenables(moi)
        if not maintenant then return end
        if connues then
            for id, nom in pairs(maintenant) do
                if not connues[id] then
                    local texte = string.format(L.PERM_UNLOCKED, tostring(nom))
                    if _G.UIErrorsFrame and _G.UIErrorsFrame.AddMessage then
                        pcall(_G.UIErrorsFrame.AddMessage, _G.UIErrorsFrame, texte, 1, 0.82, 0)
                    end
                    if _G.DEFAULT_CHAT_FRAME then
                        pcall(_G.DEFAULT_CHAT_FRAME.AddMessage, _G.DEFAULT_CHAT_FRAME, "|cffffd100QuestCore|r : " .. texte)
                    end
                    if _G.PlaySound and _G.SOUNDKIT and _G.SOUNDKIT.UI_QUEST_ROLLING_FORWARD_01 then
                        pcall(_G.PlaySound, _G.SOUNDKIT.UI_QUEST_ROLLING_FORWARD_01)
                    end
                end
            end
        end
        connues = maintenant
        if NS.suivi and NS.suivi.Rendre then pcall(NS.suivi.Rendre) end
    end
    local f = CreateFrame("Frame")
    for _, ev in ipairs({ "PLAYER_ENTERING_WORLD", "QUEST_TURNED_IN", "PLAYER_LEVEL_UP", "SKILL_LINES_CHANGED" }) do
        pcall(f.RegisterEvent, f, ev)
    end
    -- Le niveau et les quetes rendues sont relus par le jeu un instant
    -- apres l'evenement : on verifie deux secondes plus tard.
    f:SetScript("OnEvent", function()
        if C_Timer and C_Timer.After then C_Timer.After(2, function() pcall(Verifier) end) end
    end)
end

-- Pour ClassCore et CraftCore (leurs boutons Suivre / Ne plus suivre).
_G.QuestCoreAPI = _G.QuestCoreAPI or {}
local api = _G.QuestCoreAPI
api.SuiviPermanent = function(quoi) return CM.Suivi(quoi) end
-- Poser : le suivi montre aussitot l'onglet Classe et metiers.
api.SuivrePermanent = function(quoi, oui)
    local r = CM.Suivre(quoi, oui)
    if oui and NS.suivi and NS.suivi.MontrerClasseMetiers then pcall(NS.suivi.MontrerClasseMetiers, quoi) end
    return r
end
api.BasculerPermanent = function(quoi) return api.SuivrePermanent(quoi, not CM.Suivi(quoi)) end
api.ActualiserSuivi = function() Rafraichir() end
