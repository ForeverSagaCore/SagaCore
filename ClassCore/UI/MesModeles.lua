local _, NS = ...

-- Mes modeles de talents : enregistrer la simulation (nom, activite),
-- l'exporter en code a copier, importer un code ou un lien de calculateur
-- (wowforevertalent, talentsforever, Warcraft Tavern), partager un modele
-- avec sa guilde ou son groupe (canal invisible des add-ons, sur clic du
-- joueur seulement) et garder ceux recus. Rien ne s'ajoute sans clic.
--
-- ClassCoreDB.mesModeles[classe] = { { nom, activite, code, quand } }
-- ClassCoreDB.modelesRecus[classe] = { { nom, activite, code, auteur, quand } }
-- code : l'ordre des points (voir Data/Modeles.lua).

NS.mesModeles = {}
local M = NS.mesModeles
local T = NS.T

local PREFIXE = "ClassCore"
local MAX_RECUS = 30
local LIEN_PROPOSER = "github.com/ForeverSagaCore/SagaCore/issues"

local function Ta() return NS.talents end

local function Base()
    ClassCoreDB = type(ClassCoreDB) == "table" and ClassCoreDB or {}
    return ClassCoreDB
end

local function Liste(cle, classe)
    local db = Base()
    db[cle] = type(db[cle]) == "table" and db[cle] or {}
    db[cle][classe or ""] = type(db[cle][classe or ""]) == "table" and db[cle][classe or ""] or {}
    return db[cle][classe or ""]
end

-- Les messages dans la discussion : le nom de l'add-on a sa couleur de famille.
local function Dire(texte)
    if NS.Dire then NS.Dire(texte) return end
    local S = NS.suite or _G.CoreSuite
    print(((S and S.Signe and S.Signe("ClassCore")) or "ClassCore") .. " " .. tostring(texte))
end

local function Propre(nom)
    nom = tostring(nom or ""):gsub("[|;\n\r]", " "):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
    if #nom > 40 then nom = nom:sub(1, 40) end
    return nom
end

local function CodeValide(code)
    return type(code) == "string" and #code > 0 and #code <= 160 and code:match("^[A-Ca-z0-9]+$") ~= nil
end

-- La cle d'un modele : ce qu'il est (son ordre de points, son nom), jamais
-- son rang dans la liste, qui change a chaque modele recu ou supprime.
function M.CleMes(e) return "mes|" .. tostring(e and e.code or "") .. "|" .. tostring(e and e.nom or "") end
function M.CleRecu(e) return "recu|" .. tostring(e and e.code or "") end

-- Reprise des anciennes cles ("mes:2", "recu:1") : le modele qui est a ce
-- rang aujourd'hui, celui que la page montrait comme suivi.
function M.CleAncienne(classe, genre, rang)
    if genre == "mes" then
        local e = Liste("mesModeles", classe)[rang]
        return e and M.CleMes(e) or nil
    elseif genre == "recu" then
        local e = Liste("modelesRecus", classe)[rang]
        return e and M.CleRecu(e) or nil
    end
    return nil
end

-- Pour Ta.Modeles : mes modeles puis ceux recus, chacun avec sa cle.
function M.Liste(classe)
    local l = {}
    for i, e in ipairs(Liste("mesModeles", classe)) do
        table.insert(l, { m = { code = e.code, nom = e.nom, activite = "mes", sousActivite = e.activite }, cle = M.CleMes(e), index = i })
    end
    for i, e in ipairs(Liste("modelesRecus", classe)) do
        table.insert(l, { m = { code = e.code, nom = e.nom, activite = "recus", auteur = e.auteur, sousActivite = e.activite }, cle = M.CleRecu(e), index = i })
    end
    return l
end

-- Le modele suivi de cette classe est-il celui-ci ?
local function EstSuivi(classe, cle)
    local ta = Ta()
    local c = ta and ta.choix and ta.choix[classe or ""]
    return type(c) == "table" and c.cle ~= nil and c.cle == cle
end

local function Rafraichir()
    -- La liste des modeles de la page est relue (un modele ajoute ou retire).
    local ta = Ta()
    if ta and ta.pageActive then ta.pageActive.cacheModeles = nil end
    local F = NS.fenetre
    if F and F.w and F.w.Rendre then pcall(F.w.Rendre) end
end

-- La simulation en cours : structure, classe, ordre des points.
local function Simulation()
    local ta = Ta()
    local s = ta and ta.sim and ta.sim.structure
    if not s then return nil end
    local suite = ta.OrdreSimulation(s)
    return s, ta.sim.classe, suite
end

-- ---------------------------------------------------------------------------
-- La fenetre de dialogue : une fenetre de la charte qui surgit au premier
-- plan (titre = l'add-on), un en-tete, une explication d'une ligne, un champ
-- de texte, une liste d'activites (facultative), deux boutons dans le pied.
-- Le double carre de la manette y entre, comme dans les autres petites
-- fenetres de la suite.
-- ---------------------------------------------------------------------------

local NOM_DIALOGUE = "ClassCoreDialogueModele"
local LARGEUR_DIALOGUE, HAUTEUR_DIALOGUE = 680, 196
local HAUTEUR_LIGNE = 20

local dlg
local function Dialogue()
    if dlg then return dlg end
    local charte = NS.charte
    local f
    if charte and charte.Fenetre then
        f = charte.Fenetre(NOM_DIALOGUE, LARGEUR_DIALOGUE, HAUTEUR_DIALOGUE, { portrait = false, surgit = true })
    else
        f = CreateFrame("Frame", NOM_DIALOGUE, UIParent)
        f:SetSize(LARGEUR_DIALOGUE, HAUTEUR_DIALOGUE)
        f:SetFrameStrata("FULLSCREEN_DIALOG")
        f:SetToplevel(true)
        f:EnableMouse(true)
        f.zone, f.pied = f, f
    end
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 120)
    if f.titre then f.titre:SetText("ClassCore") end
    local zone = f.zone or f
    local ecart = (charte and charte.ECART) or 8
    f.entete = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.entete:SetPoint("TOPLEFT", zone, "TOPLEFT", 0, 0)
    f.entete:SetPoint("RIGHT", zone, "RIGHT", 0, 0)
    f.entete:SetJustifyH("LEFT")
    f.entete:SetWordWrap(false)
    f.texte = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    f.texte:SetPoint("TOPLEFT", f.entete, "BOTTOMLEFT", 0, -ecart)
    f.texte:SetPoint("RIGHT", zone, "RIGHT", 0, 0)
    f.texte:SetJustifyH("LEFT")
    f.texte:SetWordWrap(false)
    f.champ = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
    f.champ:SetHeight(HAUTEUR_LIGNE + 2)
    -- Le cadre du champ deborde de 6 a gauche : il s'aligne sur les textes.
    f.champ:SetPoint("TOPLEFT", f.texte, "BOTTOMLEFT", 6, -ecart)
    f.champ:SetPoint("RIGHT", zone, "RIGHT", 0, 0)
    f.champ:SetAutoFocus(false)
    f.champ:SetMaxLetters(400)
    f.champ:SetScript("OnEscapePressed", function() f:Hide() end)
    f.champ:SetScript("OnEnterPressed", function() if f.ok:IsShown() and f.ok:IsEnabled() then f.ok:Click() end end)
    f.ligneActivite = CreateFrame("Frame", nil, f)
    f.ligneActivite:SetHeight(26)
    f.ligneActivite:SetPoint("TOPLEFT", f.champ, "BOTTOMLEFT", -6, -ecart)
    f.ligneActivite:SetPoint("RIGHT", zone, "RIGHT", 0, 0)
    f.libActivite = f.ligneActivite:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.libActivite:SetPoint("LEFT", f.ligneActivite, "LEFT", 0, 0)
    if charte and charte.BoutonDePied and f.pied ~= f then
        f.annuler = charte.BoutonDePied(f, T("Annuler", "Cancel"), 110)
        f.ok = charte.BoutonDePied(f, T("Valider", "OK"), 110, f.annuler)
    else
        f.annuler = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        f.annuler:SetSize(110, 22)
        f.annuler:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -12, 8)
        f.ok = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        f.ok:SetSize(110, 22)
        f.ok:SetPoint("RIGHT", f.annuler, "LEFT", -ecart, 0)
    end
    f.annuler:SetScript("OnClick", function() f:Hide() end)
    f:Hide()
    table.insert(UISpecialFrames, NOM_DIALOGUE)
    do local S = NS.suite or _G.CoreSuite if S and S.ToucheDEntree then pcall(S.ToucheDEntree, f, NOM_DIALOGUE) end end
    dlg = f
    return f
end

-- o = { titre, texte, valeur, selectionner, activite (valeur de depart, ou
-- nil : pas de liste), ok, annuler, auValider(texte, activite) }
local function Ouvrir(o)
    local f = Dialogue()
    f.entete:SetText(o.titre or "")
    f.texte:SetText(o.texte or "")
    f.champ:SetText(o.valeur or "")
    f.activite = o.activite
    if o.activite then
        f.libActivite:SetText(T("Activité", "Activity"))
        local S = _G.CoreSuite
        if S and S.ListeDeroulante and not f.liste then
            local ta = Ta()
            local options = {}
            for _, a in ipairs({ "solo", "donjons", "groupe", "jce", "jcj", "farm" }) do
                table.insert(options, { a, ta.ACTIVITES[a]() })
            end
            local okL, li = pcall(S.ListeDeroulante, f.ligneActivite, options,
                function() return f.activite end, function(v) f.activite = v end)
            if okL and li then
                li:SetPoint("RIGHT", f.ligneActivite, "RIGHT", 0, 0)
                f.liste = li
            end
        end
        if f.liste and f.liste.Rendre then pcall(f.liste.Rendre) end
        f.ligneActivite:Show()
    else
        f.ligneActivite:Hide()
    end
    f.ok:SetText(o.ok or T("Valider", "OK"))
    f.annuler:SetText(o.annuler or T("Annuler", "Cancel"))
    f.ok:SetShown(o.auValider ~= nil)
    f.ok:SetScript("OnClick", function()
        if o.auValider then
            local fermer = o.auValider(f.champ:GetText(), f.activite)
            if fermer ~= false then f:Hide() end
        end
    end)
    f:Show()
    f:Raise()
    f.champ:SetFocus()
    if o.selectionner then f.champ:HighlightText() end
end

-- ---------------------------------------------------------------------------
-- Enregistrer, supprimer, garder
-- ---------------------------------------------------------------------------

function M.Enregistrer(nomDeDepart, activiteDeDepart)
    local s, classe, suite = Simulation()
    if not s or #suite == 0 then Dire(T("Place d'abord des points dans la simulation.", "Place some points in the simulation first.")) return end
    local code = Ta().Coder(suite)
    if not code then Dire(T("Cet arbre ne peut pas s'enregistrer.", "This tree cannot be saved.")) return end
    Ouvrir({ titre = T("Enregistrer le modèle", "Save the build"),
        texte = T("Son nom et son activité. Il rejoint « Mes modèles », pour tous tes personnages de cette classe.",
            "Its name and activity. It joins « My builds », for all your characters of this class."),
        valeur = nomDeDepart or "", activite = activiteDeDepart or "solo", ok = T("Enregistrer", "Save"),
        auValider = function(texte, activite)
            local nom = Propre(texte)
            if nom == "" then Dire(T("Donne-lui un nom.", "Give it a name.")) return false end
            local l = Liste("mesModeles", classe)
            local e = { nom = nom, activite = activite or "solo", code = code, quand = time and time() or 0 }
            table.insert(l, e)
            -- Enregistre sur son clic : il devient le modele suivi.
            local ta = Ta()
            ta.choix[classe or ""] = { activite = "mes", cle = M.CleMes(e) }
            Dire(string.format(T("modèle « %s » enregistré.", "build « %s » saved."), nom))
            Rafraichir()
        end })
end

function M.Supprimer(m)
    local classe = Ta().sim.classe or (NS.fenetre and NS.fenetre.Profil() or {}).classe
    local cle = m.modele.activite == "recus" and "modelesRecus" or "mesModeles"
    local l = Liste(cle, classe)
    if m.index and l[m.index] then
        local e = l[m.index]
        local nom = e.nom
        local cleDuModele = cle == "modelesRecus" and M.CleRecu(e) or M.CleMes(e)
        table.remove(l, m.index)
        -- Le modele supprime n'est plus suivi ; le filtre d'activite reste.
        if EstSuivi(classe, cleDuModele) then
            local c = Ta().choix[classe or ""]
            c.cle = nil
            Ta().choix[classe or ""] = c
        end
        Dire(string.format(T("modèle « %s » supprimé.", "build « %s » deleted."), nom or "?"))
    end
    Rafraichir()
end

function M.Garder(m)
    local classe = Ta().sim.classe or (NS.fenetre and NS.fenetre.Profil() or {}).classe
    local recus = Liste("modelesRecus", classe)
    local e = m.index and recus[m.index]
    if not e then return end
    local l = Liste("mesModeles", classe)
    local garde = { nom = e.nom, activite = e.activite or "solo", code = e.code, auteur = e.auteur, quand = time and time() or 0 }
    table.insert(l, garde)
    table.remove(recus, m.index)
    -- Garde sur son clic : il reste le modele suivi, sous sa nouvelle cle.
    Ta().choix[classe or ""] = { activite = "mes", cle = M.CleMes(garde) }
    Dire(string.format(T("modèle « %s » gardé dans Mes modèles.", "build « %s » kept in My builds."), e.nom or "?"))
    Rafraichir()
end

-- ---------------------------------------------------------------------------
-- Exporter, importer
-- ---------------------------------------------------------------------------

-- Code d'echange : CCM1;CLASSE;activite;nom;ordre
local function CodeEchange(classe, activite, nom, code)
    return "CCM1;" .. tostring(classe) .. ";" .. tostring(activite or "solo") .. ";" .. Propre(nom) .. ";" .. code
end

function M.Exporter()
    local s, classe, suite = Simulation()
    if not s or #suite == 0 then Dire(T("Place d'abord des points dans la simulation.", "Place some points in the simulation first.")) return end
    local code = Ta().Coder(suite)
    if not code then Dire(T("Cet arbre ne peut pas s'exporter.", "This tree cannot be exported.")) return end
    local c = Ta().choix[classe or ""] or {}
    local nom, activite = T("Mon modèle", "My build"), c.activite
    -- Le modele choisi, s'il est exactement la simulation : son nom et son activite.
    local choisi = Ta().pageActive and Ta().pageActive.modeleChoisi
    if choisi and choisi.modele and choisi.modele.code == code then
        nom = choisi.modele.nom or nom
        activite = choisi.modele.sousActivite or activite
    end
    if activite == "mes" or activite == "recus" or not activite then activite = "solo" end
    Ouvrir({ titre = T("Exporter la simulation", "Export the simulation"),
        texte = string.format(T("Copie ce code (Ctrl+C, Cmd+C sur Mac). Le proposer à tous : %s",
            "Copy this code (Ctrl+C, Cmd+C on Mac). Suggest it to everyone : %s"), LIEN_PROPOSER),
        valeur = CodeEchange(classe, activite, nom, code), selectionner = true,
        annuler = T("Fermer", "Close") })
end

local CLASSES = { warrior = "WARRIOR", paladin = "PALADIN", hunter = "HUNTER", rogue = "ROGUE", priest = "PRIEST",
    shaman = "SHAMAN", mage = "MAGE", warlock = "WARLOCK", druid = "DRUID" }

-- Un code ou un lien : { classe, activite, nom, code (ordre) } ou { classe, rangs }.
local function Lire(texte)
    texte = tostring(texte or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if texte == "" then return nil end
    local classe, activite, nom, code = texte:match("^CCM1;(%u+);(%w+);([^;]*);([%w]+)$")
    if classe then return { classe = classe, activite = activite, nom = nom, code = code } end
    local bas = texte:lower()
    -- Warcraft Tavern : .../talent-calculator/<classe>#?t=<ordre>
    local cl, ordre = texte:match("talent%-calculator/(%a+)#%?t=([%w]+)")
    if cl then return { classe = CLASSES[cl:lower()], code = ordre } end
    -- talentsforever : .../<classe>/<niveau>/<rangs>-<version>
    cl, code = bas:match("talentsforever%.com/(%a+)/%d+/([%d%-]+)")
    if cl then
        local rangs = code:match("^(.*)%-%d+$") or code
        return { classe = CLASSES[cl], rangs = rangs }
    end
    -- wowforevertalent : ...~<classe>~<niveau>~<rangs>
    cl, code = bas:match("~(%a+)~%d+~([%d%-]+)")
    if cl then return { classe = CLASSES[cl], rangs = code } end
    if texte:match("^[%d%-]+$") then return { rangs = texte } end
    if texte:match("^[A-C][%w]+$") then return { code = texte } end
    return nil
end

function M.Importer()
    local s, classe = Simulation()
    if not s then Dire(T("Ouvre la simulation d'abord.", "Open the simulation first.")) return end
    Ouvrir({ titre = T("Importer un modèle", "Import a build"),
        texte = T("Colle un code ClassCore ou un lien wowforevertalent, talentsforever, Warcraft Tavern (Ctrl+V).",
            "Paste a ClassCore code or a wowforevertalent, talentsforever, Warcraft Tavern link (Ctrl+V)."),
        valeur = "", ok = T("Importer", "Import"),
        auValider = function(texte)
            local e = Lire(texte)
            if not e then Dire(T("code ou lien non reconnu.", "code or link not recognised.")) return false end
            if e.classe and e.classe ~= classe then
                Dire(T("ce modèle est pour une autre classe : ouvre un personnage de cette classe.", "this build is for another class : open a character of that class."))
                return false
            end
            local ta = Ta()
            local suite, raison
            if e.code then suite, raison = ta.Decoder(s, e.code) else suite, raison = ta.DecoderRangs(s, e.rangs) end
            if not suite then
                Dire(string.format(T("ce modèle ne va pas à l'arbre du jeu (%s).", "this build does not fit the game's tree (%s)."), tostring(raison)))
                return false
            end
            ta.ChargerModele({ suite = suite }, classe)
            if ta.pageActive then ta.pageActive.onglet = "simulation" end
            Rafraichir()
            -- Puis l'enregistrer, nom et activite deja remplis s'ils sont connus.
            M.Enregistrer(e.nom or T("Modèle importé", "Imported build"), e.activite)
            return false
        end })
end

-- ---------------------------------------------------------------------------
-- Partage en jeu (guilde, sinon groupe), sur clic du joueur
-- ---------------------------------------------------------------------------

function M.CanalDePartage()
    if IsInGuild and IsInGuild() then return "GUILD" end
    if IsInRaid and IsInRaid() then return "RAID" end
    if IsInGroup and IsInGroup() then return "PARTY" end
    return nil
end

local function Envoyer(message, canal)
    local C = _G.C_ChatInfo
    local envoyer = C and C.SendAddonMessage or _G.SendAddonMessage
    if not envoyer then return false end
    return pcall(envoyer, PREFIXE, message, canal)
end

function M.Partager(m)
    local canal = M.CanalDePartage()
    if not canal then Dire(T("ni guilde ni groupe : personne avec qui partager.", "no guild nor group : nobody to share with.")) return end
    local code = m.modele.code
    if not CodeValide(code) then Dire(T("ce modèle ne peut pas être partagé.", "this build cannot be shared.")) return end
    local classe = Ta().sim.classe or (NS.fenetre and NS.fenetre.Profil() or {}).classe
    local message = "M1;" .. tostring(classe) .. ";" .. tostring(m.modele.sousActivite or "solo") .. ";" .. Propre(m.modele.nom) .. ";" .. code
    if #message > 250 then Dire(T("modèle trop long pour être partagé.", "build too long to share.")) return end
    local ok, envoye = Envoyer(message, canal)
    if ok and envoye ~= false then
        local qui = canal == "GUILD" and T("ta guilde", "your guild") or T("ton groupe", "your group")
        Dire(string.format(T("modèle « %s » partagé avec %s.", "build « %s » shared with %s."), m.modele.nom or "?", qui))
    else
        Dire(T("le partage n'a pas pu partir, réessaie dans un instant.", "the build could not be sent, try again in a moment."))
        if NS.base and NS.base.NoterIncident then NS.base.NoterIncident("partage", envoye) end
    end
end

do
    local f = CreateFrame("Frame")
    local C = _G.C_ChatInfo
    if C and C.RegisterAddonMessagePrefix then pcall(C.RegisterAddonMessagePrefix, PREFIXE)
    elseif _G.RegisterAddonMessagePrefix then pcall(_G.RegisterAddonMessagePrefix, PREFIXE) end
    f:RegisterEvent("CHAT_MSG_ADDON")
    f:SetScript("OnEvent", function(_, _, prefixe, message, _, auteur)
        if prefixe ~= PREFIXE or type(message) ~= "string" then return end
        local classe, activite, nom, code = message:match("^M1;(%u+);(%w+);([^;]*);([%w]+)$")
        if not classe or not CodeValide(code) then return end
        local moi = UnitName and UnitName("player")
        local court = tostring(auteur or "?"):match("^([^%-]+)") or "?"
        if moi and court == moi then return end
        local l = Liste("modelesRecus", classe)
        for _, e in ipairs(l) do if e.code == code then return end end
        table.insert(l, 1, { nom = Propre(nom), activite = activite, code = code, auteur = court, quand = time and time() or 0 })
        Dire(string.format(T("modèle de talents « %s » reçu de %s : page Talents, Modèles reçus.", "talent build « %s » received from %s : Talents page, Received builds."), Propre(nom), court))
        -- Au-dela de la limite : le plus ancien part, jamais le modele suivi,
        -- et le joueur le sait.
        local i = #l
        while #l > MAX_RECUS and i >= 1 do
            if EstSuivi(classe, M.CleRecu(l[i])) then i = i - 1
            else
                local parti = table.remove(l, i)
                Dire(string.format(T("modèle reçu « %s » retiré (%d au plus).", "received build « %s » removed (%d at most)."), tostring(parti and parti.nom or "?"), MAX_RECUS))
                i = math.min(i, #l)
            end
        end
        Rafraichir()
    end)
end
