local _, NS = ...

-- Parcours : une suite de quetes a faire dans un ordre, comme un projet de
-- CraftCore. Deux genres :
--   "suite"      toute la chaine d'une quete : prerequis manquants, la quete,
--                puis ses suites jusqu'a la derniere, dans l'ordre ;
--   "selection"  des quetes choisies une a une, dans l'ordre voulu.
-- Chaque personnage a ses parcours, gardes a part (QuestCoreDB.parcours).

NS.parcours = {}
local parcours = NS.parcours

local Lire = function(...) return NS.ref.Lire(...) end
local MAX_ETAPES = 40

-- ---------------------------------------------------------------------------
-- Rangement
-- ---------------------------------------------------------------------------

-- Parcours qui n'ont plus lieu d'etre, retires d'eux-memes (personnage
-- connecte seulement) : un parcours vers un niveau deja atteint. Les
-- anciennes tournees de rendu (genre "rendu") disparaissent : rendre les
-- quetes terminees est un objectif de guidage, sans parcours enregistre.
-- Trajet de donjon : il suit tout seul (NS.donjons.MettreAJourKit, le meme
-- modele que la fenetre du donjon) : ce qui se debloque s'y ajoute a sa
-- place, une etape retiree a la main n'y revient pas. Au plus toutes les 5 s.
local derniereCompletion = 0
local function CompleterKits(p, liste)
    local maintenant = (GetTime and GetTime()) or 0
    if maintenant - derniereCompletion < 5 and maintenant >= derniereCompletion then return end
    derniereCompletion = maintenant
    local D = NS.donjons
    if not (D and D.DuKit and D.MettreAJourKit) then return end
    for _, pc in ipairs(liste) do
        if pc.genre == "kit" and type(pc.etapes) == "table" then
            local d = D.DuKit(p, pc)
            if d then D.MettreAJourKit(p, d, pc) end
        end
    end
end

local function Nettoyer(cle, liste)
    if cle ~= NS.ClePersonnage() then return end
    local pP = NS.base.Perso(cle)
    if pP then pcall(CompleterKits, pP, liste) end
    local niveau = tonumber(NS.Appeler(UnitLevel, "player")) or 0
    local p = NS.base.Perso(cle)
    for i = #liste, 1, -1 do
        local pc = liste[i]
        local vise = pc.genre == "progression" and (pc.niveauVise or tonumber(string.match(tostring(pc.nom), "(%d+)")))
        if (vise and niveau >= vise) or pc.genre == "rendu" then table.remove(liste, i) end
    end
end

-- Anciens noms des kits ("Prerequis : X", "Avant d'y aller : X") : ils
-- contiennent les quetes du donjon (chacune dit si elle se fait dedans) et
-- leurs prerequis, d'ou le nom "Quetes du donjon : X".
local ANCIENS_KITS = { "^Prérequis : (.+)$", "^Prerequisites: (.+)$", "^Voraussetzungen: (.+)$", "^Requisitos: (.+)$",
    "^Prerequisiti: (.+)$", "^Предварительные задания: (.+)$", "^前置任务：(.+)$",
    -- "Avant d'y aller" laissait croire que tout se faisait avant le donjon.
    "^Avant d'y aller : (.+)$", "^Before you go : (.+)$", "^Vor dem Besuch: (.+)$", "^Antes de ir: (.+)$",
    "^Prima di andare: (.+)$", "^Перед походом: (.+)$", "^出发前：(.+)$" }
local function Renommer(liste)
    for _, pc in ipairs(liste) do
        if pc.genre == "kit" and type(pc.nom) == "string" then
            for _, motif in ipairs(ANCIENS_KITS) do
                local nom = pc.nom:match(motif)
                if nom then pc.nom = string.format(NS.L.DUNGEON_KIT_NAME, nom) break end
            end
        end
    end
end

-- Identifiant unique d'un parcours, jamais reutilise (l'id d'ordre peut
-- l'etre apres une suppression) : c'est lui que guide un objectif.
local function NouvelUid()
    local t = tonumber(NS.Appeler(time)) or 0
    return string.format("p%d:%d", t, math.random(1000, 9999))
end
local function PoserUids(liste)
    for _, pc in ipairs(liste) do
        if type(pc) == "table" and type(pc.uid) ~= "string" then pc.uid = NouvelUid() end
    end
end

function parcours.Liste(cle)
    local d = QuestCoreDB
    if type(d) ~= "table" or not cle then return {} end
    d.parcours = d.parcours or {}
    d.parcours[cle] = d.parcours[cle] or {}
    pcall(Renommer, d.parcours[cle])
    pcall(Nettoyer, cle, d.parcours[cle])
    pcall(PoserUids, d.parcours[cle])
    return d.parcours[cle]
end

local function NouvelId(liste)
    local maxi = 0
    for _, pc in ipairs(liste) do maxi = math.max(maxi, pc.id or 0) end
    return maxi + 1
end

function parcours.Trouver(cle, id)
    for rang, pc in ipairs(parcours.Liste(cle)) do
        if pc.id == id then return pc, rang end
    end
    return nil
end

function parcours.TrouverUid(cle, uid)
    if not uid then return nil end
    for rang, pc in ipairs(parcours.Liste(cle)) do
        if pc.uid == uid then return pc, rang end
    end
    return nil
end

-- Passer une etape : elle sort du parcours et n'y revient plus d'elle-meme
-- (ni l'ajustement en route, ni le recalcul du trajet de niveau).
function parcours.PasserEtape(cle, idParcours, quete)
    local pc = parcours.Trouver(cle, idParcours)
    if not pc then return false end
    for rang = #pc.etapes, 1, -1 do
        if pc.etapes[rang] == quete then table.remove(pc.etapes, rang) end
    end
    pc.ignorees = pc.ignorees or {}
    pc.ignorees[quete] = true
    if pc.vus then pc.vus[quete] = true end
    if NS.Trace then NS.Trace("etape passee : " .. tostring(quete)) end
    return true
end

-- Remettre une etape retiree (case cochee de nouveau).
function parcours.RemettreEtape(cle, idParcours, quete)
    local pc = parcours.Trouver(cle, idParcours)
    if not pc then return false end
    if pc.ignorees then pc.ignorees[quete] = nil end
    for _, id in ipairs(pc.etapes) do if id == quete then return true end end
    table.insert(pc.etapes, quete)
    return true
end

function parcours.Supprimer(cle, id)
    local liste = parcours.Liste(cle)
    local _, rang = parcours.Trouver(cle, id)
    if rang then table.remove(liste, rang) end
end

-- Un parcours dont toutes les etapes sont faites n'a plus rien a montrer :
-- il disparait tout seul, rien a gerer a la main. Seulement quand
-- l'historique des quetes rendues est connu (sinon rien ne parait fait).
-- Rend les identifiants retires.
function parcours.Nettoyer(cle, p)
    local retires = {}
    if not (p and type(p.faites) == "table" and next(p.faites)) then return retires end
    local liste = parcours.Liste(cle)
    for i = #liste, 1, -1 do
        local pc = liste[i]
        -- Trajet de donjon : ce qui vient de se debloquer y entre d'abord.
        if pc.genre == "kit" and NS.donjons and NS.donjons.DuKit and cle == (NS.ClePersonnage and NS.ClePersonnage()) then
            pcall(function() NS.donjons.MettreAJourKit(p, NS.donjons.DuKit(p, pc), pc) end)
        end
        local total = type(pc.etapes) == "table" and #pc.etapes or 0
        -- La saga garde son trajet : il compte pour son avancement.
        if total > 0 and pc.genre ~= "saga" then
            local faites = parcours.Avancement(p, pc)
            if faites >= total then
                table.insert(retires, pc.id)
                table.remove(liste, i)
            end
        end
    end
    return retires
end

-- ---------------------------------------------------------------------------
-- Ce que le personnage peut prendre
-- ---------------------------------------------------------------------------

local function RaceAdmise(p, id)
    local masque = tonumber(Lire("QuestDB", id, "requiredRaces"))
    if not masque or masque == 0 or not p or not p.race then return true end
    if not bit or not bit.band then return true end
    return bit.band(masque, 2 ^ (p.race - 1)) ~= 0
end

parcours.RaceAdmise = RaceAdmise

-- La classe du personnage est-elle admise (masque de la base) ?
local CLASSES = { WARRIOR = 1, PALADIN = 2, HUNTER = 3, ROGUE = 4, PRIEST = 5, DEATHKNIGHT = 6, SHAMAN = 7,
    MAGE = 8, WARLOCK = 9, MONK = 10, DRUID = 11 }
function parcours.ClasseAdmise(p, id)
    local masque = tonumber(Lire("QuestDB", id, "requiredClasses"))
    local rang = p and CLASSES[p.classe]
    if not masque or masque == 0 or not rang or not bit or not bit.band then return true end
    return bit.band(masque, 2 ^ (rang - 1)) ~= 0
end

local function Faite(p, id) return p and p.faites and p.faites[id] == true end
local function EnCours(p, id) return p and p.quetes and p.quetes[id] ~= nil end

-- Les prerequis de la quete sont-ils remplis pour ce personnage ?
function parcours.PrerequisRemplis(p, id)
    local groupe, une = NS.ref.Prerequis(id)
    for _, pre in ipairs(groupe) do
        if not Faite(p, pre) then return false end
    end
    if #une > 0 then
        local ok = false
        for _, pre in ipairs(une) do if Faite(p, pre) then ok = true break end end
        if not ok then return false end
    end
    return true
end

-- Une quete pas encore prise que ce personnage peut prendre maintenant.
function parcours.Fermee(p, id)
    for _, autre in ipairs(Lire("QuestDB", id, "exclusiveTo") or {}) do
        if Faite(p, autre) or EnCours(p, autre) then return true end
    end
    local maxi = tonumber(Lire("QuestDB", id, "requiredMaxLevel")) or 0
    return maxi > 0 and p ~= nil and p.niveau ~= nil and p.niveau > maxi
end

function parcours.Prenable(p, id)
    if Faite(p, id) or EnCours(p, id) then return false end
    -- Retiree du jeu (liste noire de Questie) : jamais proposee.
    if NS.ref.Retiree and NS.ref.Retiree(id) then return false end
    if not RaceAdmise(p, id) then return false end
    local niveau = tonumber(Lire("QuestDB", id, "requiredLevel")) or 0
    if p and p.niveau and niveau > p.niveau then return false end
    -- Fermee pour toujours : son alternative est prise ou faite, ou le
    -- niveau maximum est depasse.
    if parcours.Fermee(p, id) then return false end
    -- Le donneur ne la propose pas (on lui a parle, rien) : pas a ce niveau.
    if p and type(p.nonProposees) == "table" and p.nonProposees[id] then return false end
    return parcours.PrerequisRemplis(p, id)
end

-- ---------------------------------------------------------------------------
-- Toute la suite d'une quete
-- ---------------------------------------------------------------------------

-- Ajoute a `liste`, avant elle, les prerequis de la quete encore utiles.
local function Avant(p, id, liste, vus, profondeur)
    if not id or vus[id] or profondeur > 25 or #liste >= MAX_ETAPES then return end
    vus[id] = true
    -- Une quete faite garde sa place, mais ce qui la precede est forcement fait.
    if not Faite(p, id) then
        local groupe, une = NS.ref.Prerequis(id)
        for _, pre in ipairs(groupe) do Avant(p, pre, liste, vus, profondeur + 1) end
        if #une > 0 then
            local choisie
            for _, pre in ipairs(une) do
                if Faite(p, pre) or EnCours(p, pre) then choisie = pre break end
            end
            if not choisie then
                for _, pre in ipairs(une) do
                    if RaceAdmise(p, pre) then choisie = pre break end
                end
            end
            if choisie then Avant(p, choisie, liste, vus, profondeur + 1) end
        end
    end
    table.insert(liste, id)
end

-- Le jeu fait foi : une quete qu'il dit rendue l'est, meme si le dernier
-- releve ne la connait pas encore (personnage connecte seulement).
function parcours.RendueSelonLeJeu(p, c)
    if Faite(p, c) then return true end
    if not (p and p.cle ~= nil and p.cle == NS.ClePersonnage()) then return false end
    local f = NS.Lecture("C_QuestLog.IsQuestFlaggedCompleted", "IsQuestFlaggedCompleted")
    if not f then return false end
    local ok, oui = pcall(f, c)
    return ok and oui == true
end
local ecartsNotes = {}

-- Une suite d'apres QuestieDB, confrontee au jeu avant d'etre utilisee
-- (suivi, fenetre, guidage) : numeros valides, sans doublon ; et ce que le
-- jeu sait (journal, quetes rendues) l'emporte. Une quete placee avant une
-- quete prise ou rendue est derriere vous : si la base la croit a faire,
-- elle sort de la suite, et l'ecart est note dans le journal d'incidents.
function parcours.Suite(p, id)
    local liste, vus = {}, {}
    Avant(p, id, liste, vus, 0)
    local suivante = tonumber(Lire("QuestDB", id, "nextQuestInChain"))
    local garde = 0
    while suivante and suivante > 0 and not vus[suivante] and garde < 30 and #liste < MAX_ETAPES do
        Avant(p, suivante, liste, vus, 0)
        suivante = tonumber(Lire("QuestDB", suivante, "nextQuestInChain"))
        garde = garde + 1
    end
    local propre, deja = {}, {}
    for _, c in ipairs(liste) do
        c = tonumber(c)
        if c and c > 0 and not deja[c] then deja[c] = true table.insert(propre, c) end
    end
    local function Sure(c) return EnCours(p, c) or parcours.RendueSelonLeJeu(p, c) end
    local dernier = 0
    for k, c in ipairs(propre) do if Sure(c) then dernier = k end end
    local res = {}
    for k, c in ipairs(propre) do
        if k < dernier and not Sure(c) and c ~= id then
            if not ecartsNotes[c] and NS.base and NS.base.NoterIncident then
                ecartsNotes[c] = true
                NS.base.NoterIncident("suite " .. tostring(c), "QuestieDB contredit par le jeu : placee avant une quete deja prise ou rendue", true)
            end
        else
            table.insert(res, c)
        end
    end
    return res
end

-- Le chemin faisable des maintenant jusqu'a une quete : ses prerequis pas
-- encore faits (a prendre, en cours ou a rendre), dans l'ordre, puis elle.
-- nil si un maillon demande un niveau plus haut ou n'est pas pour sa race,
-- sauf avec `tout` : le chemin entier, faisable ou non.
function parcours.CheminVers(p, id, tout)
    local liste, vus = {}, {}
    Avant(p, id, liste, vus, 0)
    local res = {}
    for _, q in ipairs(liste) do
        if not Faite(p, q) then
            if not tout then
                if not RaceAdmise(p, q) then return nil end
                local niveau = tonumber(Lire("QuestDB", q, "requiredLevel")) or 0
                if p and p.niveau and niveau > p.niveau and not EnCours(p, q) then return nil end
            end
            table.insert(res, q)
        end
    end
    return res
end

function parcours.CreerSuite(cle, p, id)
    local etapes = parcours.Suite(p, id)
    if #etapes == 0 then return nil end
    local liste = parcours.Liste(cle)
    local derniere = etapes[#etapes]
    local pc = { id = NouvelId(liste), uid = NouvelUid(), genre = "suite", carte = true, etapes = etapes,
        nom = NS.ref.NomDeQuete(derniere, p) }
    table.insert(liste, pc)
    return pc
end

function parcours.CreerSelection(cle, p, premiere)
    local liste = parcours.Liste(cle)
    local pc = { id = NouvelId(liste), uid = NouvelUid(), genre = "selection", carte = true, etapes = { premiere },
        nom = string.format(NS.L.ROUTE_DEFAULT_NAME, NouvelId(liste)) }
    table.insert(liste, pc)
    return pc
end

-- Trajet de donjon : ses quetes dans l'ordre donne (celui de
-- NS.donjons.Preparation). Un trajet du meme donjon (ou du meme nom) deja la
-- est remplace : un seul trajet par donjon.
function parcours.CreerKit(cle, ids, nom, zone)
    if type(ids) ~= "table" or #ids == 0 then return nil end
    local liste = parcours.Liste(cle)
    -- Le trajet deja la pour ce donjon est repris tel quel (meme trajet, memes
    -- etapes faites en tete, memes etapes retirees) : seules les etapes du
    -- moment s'y ajoutent. Jamais d'avancement perdu.
    local p = NS.base and NS.base.Perso and NS.base.Perso(cle)
    local garde
    for i = #liste, 1, -1 do
        local x = liste[i]
        if x.genre == "kit" and (x.nom == nom or (zone and x.donjon == zone)) then
            if not garde and type(x.etapes) == "table" then garde = x else table.remove(liste, i) end
        end
    end
    if garde then
        local etapes, deja, ignorees = {}, {}, garde.ignorees or {}
        for _, id in ipairs(garde.etapes) do
            if not deja[id] and p and parcours.EtatEtape(p, id) == "faite" then
                table.insert(etapes, id)
                deja[id] = true
            end
        end
        for _, id in ipairs(ids) do
            if not deja[id] and not ignorees[id] then table.insert(etapes, id) deja[id] = true end
        end
        for i = #garde.etapes, 1, -1 do garde.etapes[i] = nil end
        for i, id in ipairs(etapes) do garde.etapes[i] = id end
        garde.nom, garde.donjon = nom, zone or garde.donjon
        garde.uid = garde.uid or NouvelUid()
        return garde
    end
    local etapes = {}
    for _, id in ipairs(ids) do table.insert(etapes, id) end
    local pc = { id = NouvelId(liste), uid = NouvelUid(), genre = "kit", carte = true, etapes = etapes, nom = nom, donjon = zone }
    table.insert(liste, pc)
    return pc
end

-- Itineraire de toute une zone (Mon histoire) : TOUTES ses quetes qui
-- restent (grises comprises, sans limite), chacune precedee de ce qu'il faut
-- faire avant (suites dans l'ordre), les plus basses d'abord ; le guidage
-- les fait ensuite dans l'ordre le plus court. Jamais une quete qu'on ne peut plus prendre. Un seul
-- itineraire par zone : le precedent est remplace. Le creer ne lance aucun
-- guidage : il rejoint les itineraires, le guidage en cours continue.
function parcours.CreerZone(cle, p, zone, nomZone, ids)
    if type(ids) ~= "table" or #ids == 0 then return nil end
    local tries = {}
    for _, id in ipairs(ids) do
        if (not (NS.histoire and NS.histoire.Retiree and NS.histoire.Retiree(id)) or (p.quetes and p.quetes[id]))
            and not parcours.Fermee(p, id)
            -- Une quete de la chance (carte au tresor lachee au hasard) et ses
            -- suites n'entrent pas : on ne tue pas des monstres pour un butin rare.
            and not (NS.disponibles and NS.disponibles.AttendLaChance and NS.disponibles.AttendLaChance(p, id))
            and not (NS.classeMetiers and NS.classeMetiers.PasPourMoi and NS.classeMetiers.PasPourMoi(id) and not (p.quetes and p.quetes[id])) then
            -- Une quete de metier (peche, cuisine...) passe en dernier : elle ne
            -- bloque jamais le reste de la zone.
            local rs = NS.ref.Lire("QuestDB", id, "requiredSkill")
            table.insert(tries, { id = id, niveau = tonumber(NS.ref.Lire("QuestDB", id, "questLevel")) or 0,
                metier = type(rs) == "table" and rs[1] ~= nil })
        end
    end
    table.sort(tries, function(a, b)
        if (a.metier or false) ~= (b.metier or false) then return not a.metier end
        if a.niveau ~= b.niveau then return a.niveau < b.niveau end
        return a.id < b.id
    end)
    local etapes, vues = {}, {}
    for _, t in ipairs(tries) do
        local chemin = parcours.Suite(p, t.id)
        if #chemin == 0 then chemin = { t.id } end
        for _, id in ipairs(chemin) do
            if not vues[id] and not Faite(p, id) then vues[id] = true table.insert(etapes, id) end
            if id == t.id then break end
        end
        if not vues[t.id] and not Faite(p, t.id) then vues[t.id] = true table.insert(etapes, t.id) end
    end
    if #etapes == 0 then return nil end
    -- L'itineraire de cette zone deja la est repris (meme itineraire, meme
    -- guidage s'il est guide, memes etapes retirees) ; ses etapes sont
    -- remises a jour. Un seul itineraire par zone.
    local liste = parcours.Liste(cle)
    local garde
    for i = #liste, 1, -1 do
        if liste[i].genre == "zone" and liste[i].zone == zone then
            if not garde then garde = liste[i] else table.remove(liste, i) end
        end
    end
    local nom = string.format(NS.L.ROUTE_ZONE_NAME, tostring(nomZone or zone))
    if garde then
        local ignorees = type(garde.ignorees) == "table" and garde.ignorees or {}
        for i = #garde.etapes, 1, -1 do garde.etapes[i] = nil end
        for _, id in ipairs(etapes) do if not ignorees[id] then table.insert(garde.etapes, id) end end
        garde.nom = nom
        garde.uid = garde.uid or NouvelUid()
        return garde
    end
    local pc = { id = NouvelId(liste), uid = NouvelUid(), genre = "zone", carte = true, etapes = etapes, nom = nom, zone = zone }
    table.insert(liste, pc)
    return pc
end

-- Nouvelle saga (Core/Saga.lua) : le trajet de la zone de depart, dans
-- l'ordre des etudes. Une seule saga par personnage : la precedente part.
function parcours.CreerSaga(cle, ids, nom)
    if type(ids) ~= "table" or #ids == 0 then return nil end
    local liste = parcours.Liste(cle)
    for i = #liste, 1, -1 do
        if liste[i].genre == "saga" then table.remove(liste, i) end
    end
    local etapes, vues = {}, {}
    for _, id in ipairs(ids) do
        id = tonumber(id)
        if id and not vues[id] then vues[id] = true table.insert(etapes, id) end
    end
    local pc = { id = NouvelId(liste), uid = NouvelUid(), genre = "saga", carte = true, etapes = etapes, nom = nom }
    table.insert(liste, pc)
    return pc
end

function parcours.Ajouter(cle, idParcours, quete)
    local pc = parcours.Trouver(cle, idParcours)
    if not pc then return end
    for _, e in ipairs(pc.etapes) do if e == quete then return end end
    table.insert(pc.etapes, quete)
end

function parcours.Deplacer(cle, idParcours, rang, sens)
    local pc = parcours.Trouver(cle, idParcours)
    if not pc then return end
    local cible = rang + sens
    if cible < 1 or cible > #pc.etapes then return end
    pc.etapes[rang], pc.etapes[cible] = pc.etapes[cible], pc.etapes[rang]
end

function parcours.Retirer(cle, idParcours, rang)
    local pc = parcours.Trouver(cle, idParcours)
    if pc then table.remove(pc.etapes, rang) end
end

-- ---------------------------------------------------------------------------
-- Avancement
-- ---------------------------------------------------------------------------

-- Etat d'une etape : "faite", "rendre", "cours", "prendre" (disponible
-- maintenant) ou "attente" (pas encore prenable).
-- Ecartee : le donneur ne la propose pas (on lui a parle), ou c'est une
-- quete d'un metier que vous ne pouvez pas apprendre. Elle compte comme
-- faite pour l'itineraire et n'est plus montree.
-- Derriere moi : pas faite, pas prise, mais la quete vers laquelle elle
-- mene (sa suite, ou celle qu'elle annonce) est deja prise ou faite. Le jeu
-- ne la propose plus : elle compte comme reglee, jamais comme a faire.
local function Depassee(p, id, profondeur)
    if not p or (profondeur or 0) > 4 then return false end
    local suites = {}
    local suivante = tonumber(Lire("QuestDB", id, "nextQuestInChain"))
    if suivante and suivante > 0 and suivante ~= id then table.insert(suites, suivante) end
    local annonce = tonumber(Lire("QuestDB", id, "breadcrumbForQuestId"))
    if annonce and annonce > 0 then table.insert(suites, annonce) end
    for _, s in ipairs(suites) do
        if Faite(p, s) or EnCours(p, s) or Depassee(p, s, (profondeur or 0) + 1) then return true end
    end
    return false
end
function parcours.Depassee(p, id)
    if Faite(p, id) or EnCours(p, id) then return false end
    local ok, oui = pcall(Depassee, p, id, 0)
    return ok and oui or false
end

function parcours.Ecartee(p, id)
    if p and p.quetes and p.quetes[id] then return false end
    if p and type(p.nonProposees) == "table" and p.nonProposees[id] then return true end
    if parcours.Depassee(p, id) then return true end
    -- Retiree du jeu : elle ne se fera jamais, elle compte comme reglee.
    if NS.ref and NS.ref.Retiree and NS.ref.Retiree(id) then return true end
    local CMq = NS.classeMetiers
    return CMq and CMq.PasPourMoi and CMq.PasPourMoi(id) or false
end
local function Reglee(p, id) return Faite(p, id) or parcours.Ecartee(p, id) end

function parcours.EtatEtape(p, id)
    if Faite(p, id) then return "faite" end
    local q = p and p.quetes and p.quetes[id]
    if q then return (q.complete == true) and "rendre" or "cours" end
    if parcours.Ecartee(p, id) then return "ecartee" end
    if parcours.Prenable(p, id) then return "prendre" end
    return "attente"
end

-- Hors de portee a votre niveau : pas encore prise ni faite, et le niveau
-- la bloque (niveau requis, ou quete bien au-dessus du votre), elle-meme ou
-- la quete d'avant qui lui manque. Elle reviendra a portee en montant.
local function HorsDePortee(p, id, profondeur)
    if not p or not id or (profondeur or 0) > 6 then return false end
    if Faite(p, id) or (p.quetes and p.quetes[id]) or parcours.Ecartee(p, id) then return false end
    local niveau = tonumber(p.niveau)
    if not niveau then return false end
    local requis = tonumber(Lire("QuestDB", id, "requiredLevel")) or 0
    if requis > niveau then return true end
    local niveauQ = tonumber(Lire("QuestDB", id, "questLevel")) or 0
    local ecart = NS.disponibles and NS.disponibles.ECART_PLUS_TARD or 3
    if niveauQ > niveau + ecart then return true end
    local g = NS.guidage
    local manque = g and g.PrerequisManquant and g.PrerequisManquant(p, id)
    if manque and manque ~= id then return HorsDePortee(p, manque, (profondeur or 0) + 1) end
    return false
end
function parcours.HorsDePortee(p, id)
    local ok, oui = pcall(HorsDePortee, p, id, 0)
    return ok and oui or false
end

-- faites, total, pourcentage ; puis le nombre d'etapes hors de portee, et
-- vrai quand tout ce qui se fait a votre niveau est fait (le reste attend).
function parcours.Avancement(p, pc)
    local faites, hors = 0, 0
    for _, id in ipairs(pc.etapes) do
        if Reglee(p, id) then faites = faites + 1
        elseif parcours.HorsDePortee(p, id) then hors = hors + 1 end
    end
    local total = #pc.etapes
    local pct = total > 0 and math.floor(faites * 100 / total + 0.5) or 0
    return faites, total, pct, hors, hors > 0 and faites + hors >= total
end

-- Le compte du guidage (« Etape X sur Y ») avance a chaque geste, pas
-- seulement quand une quete est rendue : chaque quete compte trois gestes,
-- la prendre, la faire, la rendre. Une quete prise compte donc deja.
local GESTES = { faite = 3, ecartee = 3, rendre = 2, cours = 1, prendre = 0, attente = 0 }
function parcours.AvancementGestes(p, pc)
    local fait = 0
    for _, id in ipairs(pc.etapes or {}) do fait = fait + (GESTES[parcours.EtatEtape(p, id)] or 0) end
    return fait, 3 * #(pc.etapes or {})
end

-- Premiere etape pas encore faite : la prochaine chose a faire.
function parcours.Prochaine(p, pc)
    for rang, id in ipairs(pc.etapes) do
        if not Reglee(p, id) then return rang, id end
    end
    return nil
end

-- Pour la carte : etapes a montrer, { [quete] = numero }, des parcours
-- affiches du personnage. Une etape faite n'a rien a montrer ; une etape pas
-- encore prenable est montree en retrait, chez son donneur.
-- Pendant le guidage d'un objectif de QuestCore, seules ses etapes sont
-- montrees, numerotees dans l'ordre vise : pas de conflit de numeros ni de
-- pointilles avec un parcours.
function parcours.EtapesSurCarte(cle, p)
    local numeros = {}
    local g = NS.guidage
    local objectif = g and g.Objectif and g.Objectif()
    local uidGuide = objectif and objectif.type == "parcours" and objectif.params.uid or nil
    if objectif and not uidGuide then
        local etapes = g.Etapes and g.Etapes() or {}
        local rang = 0
        for _, e in ipairs(etapes) do
            if e.id and not numeros[e.id] then
                rang = rang + 1
                numeros[e.id] = { numero = rang, etat = parcours.EtatEtape(p, e.id), parcours = objectif.libelle, idParcours = "objectif" }
            end
        end
        return numeros
    end
    local liste = {}
    for _, pc in ipairs(parcours.Liste(cle)) do
        if uidGuide then
            if pc.uid == uidGuide then table.insert(liste, pc) end
        else
            table.insert(liste, pc)
        end
    end
    for _, pc in ipairs(liste) do
        if pc.carte or pc.uid == uidGuide then
            -- Numerotees dans l'ordre de ce qui reste a faire : 1, 2, 3...
            local rang = 0
            for _, id in ipairs(pc.etapes) do
                local e = parcours.EtatEtape(p, id)
                if e ~= "faite" then
                    rang = rang + 1
                    if not numeros[id] then
                        numeros[id] = { numero = rang, etat = e, parcours = pc.nom, idParcours = pc.id }
                    end
                end
            end
        end
    end
    return numeros
end

-- ---------------------------------------------------------------------------
-- Le jeu fait foi : un donneur a qui l'on parle et qui ne propose pas une
-- quete que la base lui attribue (deja faite, metier pas assez avance,
-- condition propre au serveur...) : elle n'est plus visee a ce niveau.
-- Seulement quand le jeu donne la liste exacte de ce que le PNJ propose.
-- ---------------------------------------------------------------------------
do
    local function PnjParle(unite)
        local guid = _G.UnitGUID and _G.UnitGUID(unite or "npc")
        if type(guid) ~= "string" or (_G.issecretvalue and _G.issecretvalue(guid)) then return nil end
        local genre, id = guid:match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)")
        if genre == "Creature" then return tonumber(id) end
        return nil
    end
    local function Grise(id, p)
        local niveau = tonumber(NS.ref.Lire("QuestDB", id, "questLevel")) or 0
        if niveau <= 0 or not (NS.ref.CouleurDeNiveau and p.niveau) then return false end
        local r, v, b = NS.ref.CouleurDeNiveau(niveau, p.niveau)
        return r == 0.5 and v == 0.5 and b == 0.5
    end
    local derniereFenetre = 0
    local function Noter(proposees, grisesVisibles, unite)
        derniereFenetre = GetTime and GetTime() or 0
        local pnj = PnjParle(unite)
        local cle = NS.ClePersonnage and NS.ClePersonnage()
        local p = cle and NS.base and NS.base.PersoParCle and NS.base.PersoParCle(cle)
        if not (pnj and p) then return end
        p.nonProposees = type(p.nonProposees) == "table" and p.nonProposees or {}
        -- Les quetes que ce PNJ donne d'apres la base : celles de la base du
        -- PNJ, et celles des itineraires dont il est le donneur.
        local donne, vu = {}, {}
        local function Ajouter(id) if id and not vu[id] then vu[id] = true table.insert(donne, id) end end
        local depuisPnj = NS.ref.Lire("NpcDB", pnj, "questStarts")
        for _, id in ipairs(type(depuisPnj) == "table" and depuisPnj or {}) do Ajouter(id) end
        for _, pc in ipairs(parcours.Liste(cle) or {}) do
            for _, id in ipairs(pc.etapes or {}) do
                local debut = NS.ref.Lire("QuestDB", id, "startedBy")
                for _, x in ipairs(type(debut) == "table" and type(debut[1]) == "table" and debut[1] or {}) do
                    if x == pnj then Ajouter(id) end
                end
            end
        end
        local change = false
        for _, id in ipairs(donne) do
            if not proposees[id] and not Faite(p, id) and not EnCours(p, id) and not p.nonProposees[id] then
                p.nonProposees[id] = p.niveau
                change = true
            elseif proposees[id] and p.nonProposees[id] then
                p.nonProposees[id] = nil
                change = true
            end
        end
        if change then
            -- Le guidage se recalcule tout de suite (le plan sans ces quetes).
            local S = NS.suite or _G.CoreSuite
            if S and S.Invalider then pcall(S.Invalider) end
            if NS.suivi and NS.suivi.Rendre then pcall(NS.suivi.Rendre) end
        end
    end
    local f = CreateFrame("Frame")
    for _, ev in ipairs({ "GOSSIP_SHOW", "QUEST_GREETING", "QUEST_DETAIL", "PLAYER_TARGET_CHANGED",
        "MERCHANT_SHOW", "TRAINER_SHOW", "TAXIMAP_OPENED", "BANKFRAME_OPENED" }) do pcall(f.RegisterEvent, f, ev) end
    f:SetScript("OnEvent", function(_, ev)
        pcall(function()
            if ev ~= "PLAYER_TARGET_CHANGED" then derniereFenetre = GetTime and GetTime() or 0 end
            if ev == "MERCHANT_SHOW" or ev == "TRAINER_SHOW" or ev == "TAXIMAP_OPENED" or ev == "BANKFRAME_OPENED" then return end
            -- Un PNJ qui n'a rien a dire n'ouvre aucune fenetre : on lui parle
            -- (il devient la cible, on est tout pres) et rien ne s'ouvre. Ses
            -- quetes d'itineraire ne sont pas proposees.
            if ev == "PLAYER_TARGET_CHANGED" then
                local pnj = PnjParle("target")
                if not pnj or not (_G.C_Timer and _G.C_Timer.After) then return end
                local depuis = GetTime and GetTime() or 0
                _G.C_Timer.After(2.5, function()
                    pcall(function()
                        if PnjParle("target") ~= pnj or derniereFenetre >= depuis then return end
                        local pres = _G.CheckInteractDistance and _G.CheckInteractDistance("target", 3)
                        if not pres then return end
                        Noter({}, false, "target")
                    end)
                end)
                return
            end
            local proposees = {}
            if ev == "GOSSIP_SHOW" then
                local G = _G.C_GossipInfo
                if not (G and G.GetAvailableQuests) then return end
                local ok, liste = pcall(G.GetAvailableQuests)
                if not ok or type(liste) ~= "table" then return end
                local grises = false
                for _, q in ipairs(liste) do
                    if q.questID then proposees[q.questID] = true end
                    if q.isTrivial then grises = true end
                end
                Noter(proposees, grises)
            elseif ev == "QUEST_GREETING" then
                -- PNJ a quetes sans dialogue : la liste de ses quetes, si le jeu
                -- donne leur identifiant.
                local n = _G.GetNumAvailableQuests and _G.GetNumAvailableQuests() or 0
                local info = _G.GetAvailableQuestInfo
                if not info then return end
                local grises = false
                for i = 1, n do
                    local ok, trivial, _, _, _, id = pcall(info, i)
                    if not ok or not id then return end
                    proposees[id] = true
                    if trivial then grises = true end
                end
                Noter(proposees, grises)
            elseif ev == "QUEST_DETAIL" then
                -- Une quete proposee directement : elle, au moins, l'est.
                local id = _G.GetQuestID and _G.GetQuestID()
                local cle = NS.ClePersonnage and NS.ClePersonnage()
                local p = cle and NS.base.PersoParCle(cle)
                if p and type(p.nonProposees) == "table" and id then p.nonProposees[id] = nil end
            end
        end)
    end)
end
