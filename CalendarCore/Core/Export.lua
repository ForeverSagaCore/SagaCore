local _, NS = ...

-- L'instantane pour le telephone : un seul export, filtre ici, dans le jeu,
-- a la deconnexion (et a chaque /reload). L'app Mac et la page web ne lisent
-- plus que lui. Il ne contient que ce qui sert en mobilite, champ par champ
-- (liste blanche) : jamais le nom d'un autre joueur, jamais de reglage ni
-- de journal technique, jamais le nom du compte.
--
--   SagaCoreTelephoneDB = { instantane = { format = 1, date, persos = { [cle] = {...} } }, agenda }
--   (fichier 00_Saga.lua ; sans l'add-on 00_Saga : CalendarCoreDB.instantane)

NS.export = {}
local E = NS.export

E.FORMAT = 1

local function Tab(t) return type(t) == "table" and t or nil end
local function Txt(v, max)
    if type(v) == "number" then v = tostring(v) end
    if type(v) ~= "string" then return nil end
    -- Les codes du jeu : pluriels (|4singulier:pluriel;), couleurs, liens.
    v = string.gsub(v, "|4[^:;]*:([^;]*);", "%1")
    v = string.gsub(v, "|c%x%x%x%x%x%x%x%x", "")
    v = string.gsub(v, "|r", "")
    v = string.gsub(v, "|H.-|h(.-)|h", "%1")
    v = string.gsub(v, "|", "/")
    if max and #v > max then v = string.sub(v, 1, max) end
    return v
end
-- « Marche de l'Ouest (Westfall) » devient « Marche de l'Ouest ».
local function Zone(v, max)
    local t = Txt(v, max)
    if not t then return nil end
    return (string.gsub(t, " %([^()]*%)$", ""))
end
local function Num(v) v = tonumber(v) return v end
local function Oui(v) return v == true or (type(v) == "number" and v > 0) or nil end

local function Quetes(p)
    local res = {}
    for cleQ, q in pairs(Tab(p.quetes) or {}) do
        local id = tonumber(cleQ)
        if id and Tab(q) then
            local objectifs = {}
            for _, o in ipairs(Tab(q.objectifs) or {}) do
                if Tab(o) then table.insert(objectifs, { texte = Txt(o.texte, 160) or "", fait = o.fait and true or nil }) end
            end
            res[id] = {
                titre = Txt(q.titre, 120), zone = Zone(q.zone, 80), niveau = Num(q.niveau),
                complete = (q.complete == -1 and -1) or Oui(q.complete), objectifs = objectifs,
            }
        end
    end
    return res
end

local function Itineraires(cle, p)
    local res = {}
    local parcours = Tab(QuestCoreDB) and Tab(QuestCoreDB.parcours) and Tab(QuestCoreDB.parcours[cle])
    local faites = Tab(p and p.faites) or {}
    for rang, c in ipairs(parcours or {}) do
        if Tab(c) then
            local etapes, nb = 0, 0
            for _, e in ipairs(Tab(c.etapes) or {}) do
                etapes = etapes + 1
                if faites[e] or faites[tostring(e)] then nb = nb + 1 end
            end
            table.insert(res, { id = Txt(c.uid or c.id, 60) or (cle .. "#" .. rang), nom = Txt(c.nom, 120),
                genre = Txt(c.genre, 20), etapes = etapes, faites = nb })
        end
    end
    return res
end

local function Compagnon(p)
    local c = Tab(p and p.compagnon)
    if not c then return nil, nil end
    local zones, suites = {}, {}
    for _, z in ipairs(Tab(c.zones) or {}) do
        if Tab(z) then
            table.insert(zones, { id = Num(z.id), nom = Zone(z.nom, 80), niveauMin = Num(z.niveauMin), niveauMax = Num(z.niveauMax),
                quetes = Num(z.quetes), ici = z.ici and true or nil })
        end
    end
    for _, s in ipairs(Tab(c.suites) or {}) do
        if Tab(s) then
            table.insert(suites, { id = Num(s.id), nom = Txt(s.nom, 120), premiere = Txt(s.premiere, 120), zone = Zone(s.zone, 80),
                etapes = Num(s.etapes), niveau = Num(s.niveau), ici = s.ici and true or nil })
        end
    end
    return zones, suites
end

local function Metiers(t)
    local res = {}
    for ligne, m in pairs(Tab(t) or {}) do
        if Tab(m) and tonumber(ligne) then
            res[tonumber(ligne)] = { nom = Txt(m.nom, 60), rang = Num(m.rang), rangMax = Num(m.rangMax) }
        end
    end
    return res
end

local function Recoltes(fiche)
    local c = Tab(fiche and fiche.compagnon)
    local res = {}
    for _, r in ipairs(Tab(c and c.recoltes) or {}) do
        if Tab(r) then
            local zones = {}
            for _, z in ipairs(Tab(r.zones) or {}) do table.insert(zones, Zone(z, 80)) end
            table.insert(res, { objet = Num(r.objet), nom = Txt(r.nom, 80), metier = Txt(r.metier, 60), rang = Num(r.rang),
                couleur = Txt(r.couleur, 10), zones = zones, ici = r.ici and true or nil,
                niveauMin = Num(r.niveauMin), niveauMax = Num(r.niveauMax) })
        end
    end
    return res
end

local function HautsFaits(g)
    local res = {}
    for k, h in pairs(Tab(g and g.hautsFaits) or {}) do
        if Tab(h) and type(k) == "string" then
            res[Txt(k, 80)] = { nom = Txt(h.nom, 120), pts = Num(h.pts), t = Num(h.t) }
        end
    end
    return res
end

local function Reputations(g)
    local res = {}
    local noms = Tab(GloryCoreDB) and Tab(GloryCoreDB.factions) or {}
    for id, r in pairs(Tab(g and g.reputationsDetail) or {}) do
        if Tab(r) and tonumber(id) then
            local f = Tab(noms[id]) or Tab(noms[tonumber(id)]) or Tab(noms[tostring(id)])
            res[tonumber(id)] = { nom = f and Txt(f.nom, 80), rang = Num(r[1]), valeur = Num(r[2]), mini = Num(r[3]), maxi = Num(r[4]) }
        end
    end
    return res
end

-- Le resume des points de GloryCore (obtenus, possibles, par categorie).
local function Gloire(r)
    if not Tab(r) then return nil end
    local cats = {}
    for cat, c in pairs(Tab(r.cats) or {}) do
        if type(cat) == "string" and Tab(c) then
            cats[Txt(cat, 30)] = { pts = Num(c.pts), possible = Num(c.possible), nombre = Num(c.nombre) }
        end
    end
    return { pts = Num(r.pts), possible = Num(r.possible), cats = cats }
end

-- Construit l'instantane a partir des sauvegardes des autres add-ons, deja
-- en memoire. Rien n'est lu ailleurs.
function E.Construire()
    local q = Tab(QuestCoreDB) and Tab(QuestCoreDB.persos) or {}
    local g = Tab(GloryCoreDB) and Tab(GloryCoreDB.persos) or {}
    local c = Tab(CraftCoreDB) and Tab(CraftCoreDB.personnages) or {}
    local m = Tab(MapCoreDB) and Tab(MapCoreDB.persos) or {}
    local l = Tab(LegacyCoreDB) and Tab(LegacyCoreDB.temps) or {}
    local resume = Tab(GloryCoreDB) and Tab(GloryCoreDB.resume) or {}
    local resumes = Tab(resume.persos) or {}
    local cles = {}
    for cle in pairs(q) do cles[cle] = true end
    for cle in pairs(g) do cles[cle] = true end
    local persos = {}
    for cle in pairs(cles) do
        if type(cle) == "string" and string.find(cle, " - ", 1, true) then
            local pq, pg, pc, pm, pl = Tab(q[cle]) or {}, Tab(g[cle]) or {}, Tab(c[cle]), Tab(m[cle]), Tab(l[cle])
            local nom, royaume = string.match(cle, "^(.-) %- (.+)$")
            local zones, suites = Compagnon(pq)
            local metiers = Metiers(pc and pc.metiers)
            if next(metiers) == nil then metiers = Metiers(pg.metiers) end
            persos[Txt(cle, 100)] = {
                nom = Txt(nom, 40), royaume = Txt(royaume, 60),
                classe = Txt(pq.classe or pg.classe, 20), faction = Txt(pq.faction or pg.faction, 20),
                niveau = Num(pq.niveau or pg.niveau),
                lieu = pm and { zone = Zone(pm.zone, 80), sousZone = Zone(pm.sousZone, 80), foyer = Zone(pm.foyer, 80) } or nil,
                tempsDeJeu = pl and Num(pl.total) or nil, vuLe = pl and Num(pl.quand) or nil,
                quetes = Quetes(pq), itineraires = Itineraires(cle, pq),
                zones = zones, suites = suites,
                metiers = metiers, recoltes = Recoltes(pc),
                hautsFaits = HautsFaits(pg), reputations = Reputations(pg),
                gloire = Gloire(resumes[cle]),
            }
        end
    end
    return { format = E.FORMAT, date = NS.Appeler(time), persos = persos, gloire = Gloire(resume.compte) }
end

-- Le fichier du telephone : celui de l'add-on 00_Saga quand il est la
-- (nom court, en tete du dossier), sinon CalendarCore.lua comme avant.
function E.Ecrire()
    local d = NS.agenda.Base()
    local tel = type(_G.SagaCoreTelephoneDB) == "table" and _G.SagaCoreTelephoneDB or nil
    if d.reglages.export == false then
        d.instantane = nil
        if tel then tel.instantane, tel.agenda = nil, nil end
        return
    end
    local ok, i = pcall(E.Construire)
    if not (ok and type(i) == "table") then NS.base.NoterIncident("export", i) return end
    if tel then
        tel.instantane, tel.agenda = i, d.agenda
        d.instantane = nil
    else
        d.instantane = i
    end
end
