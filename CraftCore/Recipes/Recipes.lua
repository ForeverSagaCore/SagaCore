local _, NS = ...

-- Catalogue des recettes.
--
-- Le releve en jeu a confirme que ce client donne, pour chaque recette, son
-- nom, l'objet produit, les quantites produites et chaque composant avec sa
-- quantite requise. Rien n'est donc devine ici.
--
-- Le catalogue est commun a tout le compte : une recette est la meme pour tout
-- le monde. Seul l'etat appris est propre a chaque personnage.

NS.recettes = {}
local recettes = NS.recettes

-- Note la forme reelle d'une reponse, une seule fois, pour qu'elle soit
-- constatee plutot que supposee. Meme patron que pour les conteneurs.
local function NoterForme(cle, reponse)
    local dec = NS.base.Decouverte()
    if not dec then return end
    dec.formes = dec.formes or {}
    if dec.formes[cle] then return end
    if type(reponse) ~= "table" then
        dec.formes[cle] = { genre = type(reponse) }
        return
    end
    local champs = {}
    for champ, valeur in pairs(reponse) do
        champs[tostring(champ)] = type(valeur)
    end
    dec.formes[cle] = { genre = "table", champs = champs }
end

local function Catalogue()
    local d = CraftCoreDB
    if type(d) ~= "table" then return nil end
    d.recettes = d.recettes or {}
    return d.recettes
end

-- Toutes les recettes connues du compte (pour retrouver qui produit quoi).
function recettes.Toutes() return Catalogue() or {} end

-- Composants d'une recette, lus dans son plan.
-- Famille d'un objet, telle que le client la rend. Elle servira a reconnaitre
-- les composants qui relevent d'une autre profession. On la releve telle
-- quelle, sans y plaquer de correspondance inventee.
local function FamilleDeLObjet(objet)
    local lecture = NS.jeu.infoObjetImmediate
    if not lecture or not objet then return nil, nil end
    local _, genre, sousGenre = NS.Appeler(lecture, objet)
    if type(genre) ~= "string" then return nil, nil end
    return genre, (type(sousGenre) == "string" and sousGenre or nil)
end

local function LireComposants(plan)
    local liste = {}
    if type(plan) ~= "table" or type(plan.reagentSlotSchematics) ~= "table" then return liste end
    for _, emplacement in ipairs(plan.reagentSlotSchematics) do
        local quantite = tonumber(emplacement.quantityRequired)
        local objet
        if type(emplacement.reagents) == "table" and emplacement.reagents[1] then
            objet = tonumber(emplacement.reagents[1].itemID)
        end
        if objet and quantite and quantite > 0 then
            local genre, sousGenre = FamilleDeLObjet(objet)
            table.insert(liste, { objet = objet, quantite = quantite, genre = genre, sousGenre = sousGenre })
        end
    end
    return liste
end

-- Familles rencontrees, cumulees pour pouvoir constater ce que ce client rend.
function recettes.NoterFamilles()
    local d = CraftCoreDB
    if type(d) ~= "table" then return end
    d.decouverte = d.decouverte or {}
    d.decouverte.familles = d.decouverte.familles or {}
    for _, recette in pairs(d.recettes or {}) do
        for _, composant in ipairs(recette.composants or {}) do
            if composant.genre then
                local cle = composant.genre .. " / " .. tostring(composant.sousGenre or "?")
                d.decouverte.familles[cle] = (d.decouverte.familles[cle] or 0) + 1
            end
        end
    end
end

-- Metier actuellement ouvert, si le client sait le dire. Sinon nil, et les
-- recettes sont enregistrees sans metier plutot qu'avec un metier invente.
local function LigneDeMetierCourante()
    local j = NS.jeu
    if j.infoMetierDeBase then
        local info = NS.Appeler(j.infoMetierDeBase)
        NoterForme("infoMetierDeBase", info)
        if type(info) == "table" then
            local ligne = tonumber(info.professionID) or tonumber(info.skillLineID) or tonumber(info.parentProfessionID)
            if ligne and ligne > 0 then
                -- Le client donne aussi le nom et le rang : on les retient, ils
                -- valent mieux qu'un libelle traduit de notre cote.
                -- Le metier est note sur le personnage qui l'a ouvert : un
                -- herboriste n'a pas a voir les onglets d'un forgeron.
                local fichePerso = NS.base.Personnage()
                if fichePerso then
                    fichePerso.metiers = fichePerso.metiers or {}
                    local sien = fichePerso.metiers[tostring(ligne)] or {}
                    if type(info.professionName) == "string" and info.professionName ~= "" then
                        sien.nom = info.professionName
                    end
                    sien.rang = tonumber(info.skillLevel) or sien.rang
                    sien.rangMax = tonumber(info.maxSkillLevel) or sien.rangMax
                    sien.vuLe = NS.Horodatage()
                    fichePerso.metiers[tostring(ligne)] = sien
                end

                local d = CraftCoreDB
                if type(d) == "table" then
                    d.metiers = d.metiers or {}
                    local fiche = d.metiers[tostring(ligne)] or {}
                    if type(info.professionName) == "string" and info.professionName ~= "" then
                        fiche.nom = info.professionName
                    end
                    fiche.rang = tonumber(info.skillLevel) or fiche.rang
                    fiche.rangMax = tonumber(info.maxSkillLevel) or fiche.rangMax
                    fiche.vuLe = NS.Horodatage()
                    d.metiers[tostring(ligne)] = fiche
                end
                return ligne
            end
        end
    end
    return nil
end

-- Nom du metier tel que le client l'a donne, ou nil s'il ne l'a jamais dit.
function recettes.NomDuMetier(ligne)
    local d = CraftCoreDB
    if type(d) ~= "table" or type(d.metiers) ~= "table" then return nil end
    local fiche = d.metiers[tostring(ligne)]
    return fiche and fiche.nom or nil
end

function recettes.RangDuMetier(ligne)
    local d = CraftCoreDB
    if type(d) ~= "table" or type(d.metiers) ~= "table" then return nil end
    local fiche = d.metiers[tostring(ligne)]
    if not fiche or not fiche.rang then return nil end
    return fiche.rang, fiche.rangMax
end

-- Metiers reellement rencontres dans le catalogue, pour qu'aucune recette
-- relevee ne devienne invisible faute d'onglet.
function recettes.MetiersRencontres()
    local d = CraftCoreDB
    if type(d) ~= "table" or type(d.recettes) ~= "table" then return {} end
    local vus = {}
    for _, recette in pairs(d.recettes) do
        local ligne = recettes.MetierDe(recette)
        if ligne and ligne > 0 then vus[ligne] = (vus[ligne] or 0) + 1 end
    end
    return vus
end

-- Une recette deja connue n'est jamais appauvrie par une lecture moins
-- complete : on complete, on n'ecrase pas.
local function Enregistrer(id, nouveau)
    local catalogue = Catalogue()
    if not catalogue then return end
    local cle = tostring(id)
    local ancien = catalogue[cle]
    if not ancien then
        catalogue[cle] = nouveau
        return
    end
    for champ, valeur in pairs(nouveau) do
        if valeur ~= nil then
            if champ == "composants" then
                -- On ne remplace la liste que si la nouvelle en contient.
                if type(valeur) == "table" and #valeur > 0 then ancien.composants = valeur end
            else
                ancien[champ] = valeur
            end
        end
    end
end

-- Combien de recettes le jeu sait lister hors fenetre de metier ouverte. On
-- compte seulement : parcourir une liste de plusieurs milliers d'entrees a la
-- connexion ferait tiquer le jeu.
function recettes.Sonder()
    local j = NS.jeu
    if not j.toutesLesRecettes then return nil end
    local liste = NS.Appeler(j.toutesLesRecettes)
    if type(liste) ~= "table" then return nil end
    local dec = NS.base.Decouverte()
    if dec then dec.catalogueCompletDisponible = #liste end
    return #liste
end

-- Comment s'apprend une recette non apprise : le texte du jeu lui-meme, celui
-- que montre la fenetre des metiers (formateur, butin, vendeur, quete...).
-- Lu seulement quand le metier est ouvert, le seul moment ou le jeu le donne.
local function SourceDe(id, info)
    local j = NS.jeu
    if not j.sourceRecette or type(info) ~= "table" or info.learned ~= false then return nil end
    local texte = NS.Appeler(j.sourceRecette, id)
    if type(texte) == "string" and texte ~= "" then return texte end
    return nil
end

-- Ce que le jeu dit de la difficulte d'une recette au rang actuel : couleur
-- (0 orange, 1 jaune, 2 vert, 3 gris), rang ou elle devient grise, points
-- gagnes. Une couleur vue a un rang donne borne le palier jaune : orange au
-- rang r, le jaune commence apres r ; jaune ou plus facile au rang r, il
-- commence au plus tard a r.
local function NoterDifficulte(id, info, rang)
    if type(info) ~= "table" then return end
    local catalogue = Catalogue()
    local recette = catalogue and catalogue[tostring(id)]
    if not recette then return end
    local gris = tonumber(info.maxTrivialLevel)
    if gris and gris > 0 then recette.gris = gris end
    local ups = tonumber(info.numSkillUps)
    if ups and ups > 0 then recette.points = ups end
    local couleur = tonumber(info.relativeDifficulty)
    if couleur and rang then
        if couleur == 0 then
            recette.jauneMin = math.max(recette.jauneMin or 0, rang + 1)
        elseif couleur >= 1 then
            recette.jauneMax = math.min(recette.jauneMax or 9999, rang)
        end
    end
end

-- Au dela de cette borne, on ne parcourt pas d'un seul coup : la lecture d'un
-- plan de recette n'est pas gratuite.
local MAX_PAR_PASSAGE = 400

-- Releve. `origine` dit d'ou vient la lecture, pour que la date affichee ait un
-- sens. Renvoie le nombre de recettes vues, ou nil si rien n'a repondu.
function recettes.Relever(origine)
    local j = NS.jeu
    if not j.infoRecette or not j.planRecette then return nil end

    -- Deux listes, et elles ne disent pas la meme chose. La liste filtree ne
    -- contient que ce que le personnage a appris, mais on sait de quel metier
    -- il s'agit. La liste complete contient aussi le non appris, mais sans
    -- dire a quel metier chaque recette appartient.
    local identifiants, complete
    if j.recettesFiltrees then
        local liste = NS.Appeler(j.recettesFiltrees)
        if type(liste) == "table" and #liste > 0 then identifiants = liste end
    end
    if j.toutesLesRecettes then
        local liste = NS.Appeler(j.toutesLesRecettes)
        if type(liste) == "table" and #liste > 0 then
            complete = liste
            local dec = NS.base.Decouverte()
            if dec then dec.catalogueCompletDisponible = #liste end
        end
    end
    if not identifiants then identifiants = complete end
    if not identifiants then return nil end

    local ligneDeMetier = LigneDeMetierCourante()
    local fiche = NS.base.Personnage()
    if fiche then fiche.recettesApprises = fiche.recettesApprises or {} end
    local rangActuel = fiche and type(fiche.metiers) == "table" and ligneDeMetier
        and fiche.metiers[tostring(ligneDeMetier)] and fiche.metiers[tostring(ligneDeMetier)].rang

    local vues = 0
    local borne = math.min(#identifiants, MAX_PAR_PASSAGE)
    if #identifiants > borne then
        local dec = NS.base.Decouverte()
        if dec then dec.releveBorne = #identifiants end
    end
    for rang = 1, borne do
        local id = identifiants[rang]
        local info = NS.Appeler(j.infoRecette, id)
        NoterForme("infoRecette", info)
        if type(info) == "table" then
            local plan = NS.Appeler(j.planRecette, id, false)
            NoterForme("planRecette", plan)
            local composants = LireComposants(plan)

            Enregistrer(id, {
                nom = info.name,
                metier = ligneDeMetier,
                categorie = tonumber(info.categoryID),
                objetProduit = type(plan) == "table" and tonumber(plan.outputItemID) or nil,
                quantiteMin = type(plan) == "table" and tonumber(plan.quantityMin) or nil,
                quantiteMax = type(plan) == "table" and tonumber(plan.quantityMax) or nil,
                composants = composants,
                vueLe = NS.Horodatage(),
                origine = origine,
                source = SourceDe(id, info),
            })

            if fiche and info.learned ~= nil then
                fiche.recettesApprises[tostring(id)] = info.learned and true or nil
            end
            if info.learned then NoterDifficulte(id, info, rangActuel) end
            vues = vues + 1
        end
    end

    -- Les recettes que seule la liste complete connait sont enregistrees sans
    -- metier : leur attribuer celui de la fenetre ouverte serait faux.
    if complete and complete ~= identifiants then
        local deja = {}
        for _, id in ipairs(identifiants) do deja[id] = true end
        local ajoutees = 0
        for _, id in ipairs(complete) do
            if not deja[id] and ajoutees < MAX_PAR_PASSAGE then
                local info = NS.Appeler(j.infoRecette, id)
                if type(info) == "table" then
                    local plan = NS.Appeler(j.planRecette, id, false)
                    Enregistrer(id, {
                        nom = info.name,
                        categorie = tonumber(info.categoryID),
                        objetProduit = type(plan) == "table" and tonumber(plan.outputItemID) or nil,
                        quantiteMin = type(plan) == "table" and tonumber(plan.quantityMin) or nil,
                        quantiteMax = type(plan) == "table" and tonumber(plan.quantityMax) or nil,
                        composants = LireComposants(plan),
                        vueLe = NS.Horodatage(),
                        origine = "liste complète",
                        source = SourceDe(id, info),
                    })
                    if fiche and info.learned ~= nil then
                        fiche.recettesApprises[tostring(id)] = info.learned and true or nil
                    end
                    -- Une recette apprise peut n'etre que dans la liste complete
                    -- (filtre de la fenetre du metier) : sa couleur compte aussi.
                    if info.learned then NoterDifficulte(id, info, rangActuel) end
                    ajoutees = ajoutees + 1
                    vues = vues + 1
                end
            end
        end
    end

    local d = CraftCoreDB
    if type(d) == "table" then
        d.recettesReleveLe = NS.Horodatage()
    end
    recettes.ReleverLesCategoriesDuMetier(ligneDeMetier)
    recettes.ApprendreLesCategories()
    recettes.NoterFamilles()
    return vues
end

-- Recettes connues du catalogue, pour un metier donne. Si le client n'a jamais
-- su dire a quel metier appartient une recette, elles sont toutes rendues
-- plutot qu'aucune.
-- Gardee quelques secondes (meme regle que les plans) : elle parcourt tout
-- le catalogue et etait demandee des dizaines de fois par rafraichissement.
local memoPour = {}
-- Change quand le catalogue des recettes change (releve d'un metier, recette
-- apprise), jamais avec les sacs.
recettes.versionRecettes = 0
local PourCalcul
function recettes.Pour(ligneDeMetier)
    local k = tostring(ligneDeMetier)
    local maintenant = NS.Appeler(_G.GetTime) or 0
    local m = memoPour[k]
    if not (m and m.catalogue == Catalogue() and m.version == recettes.versionRecettes and maintenant - m.quand < 60) then
        local liste, connu = PourCalcul(ligneDeMetier)
        m = { liste = liste, connu = connu, quand = maintenant, catalogue = Catalogue(), version = recettes.versionRecettes }
        memoPour[k] = m
    end
    local copie = {}
    for i, r in ipairs(m.liste) do copie[i] = r end
    return copie, m.connu
end
PourCalcul = function(ligneDeMetier)
    local catalogue = Catalogue()
    if not catalogue then return {}, false end
    local liste = {}
    local metierConnu = false
    for cle, recette in pairs(catalogue) do
        if recettes.MetierDe(recette) then metierConnu = true end
    end
    for cle, recette in pairs(catalogue) do
        if (not metierConnu) or (not ligneDeMetier) or recettes.MetierDe(recette) == ligneDeMetier then
            local copie = recette
            copie.id = tonumber(cle) or cle
            table.insert(liste, copie)
        end
    end
    table.sort(liste, function(a, b)
        local na, nb = a.nom or tostring(a.id), b.nom or tostring(b.id)
        if na == nb then return tostring(a.id) < tostring(b.id) end
        return na < nb
    end)
    return liste, metierConnu
end

-- Nature de la source, d'apres les mots du jeu lui-meme (ses chaines de
-- source, dans la langue du client) : rien de code en dur dans une langue.
-- Rend la cle d'un libelle court, ou nil si rien ne correspond.
local NATURES = {
    { globale = "TRAINER", cle = "RECIPES_HOW_TRAINER" },
    { globale = "BATTLE_PET_SOURCE_1", cle = "RECIPES_HOW_DROP" },
    { globale = "BATTLE_PET_SOURCE_3", cle = "RECIPES_HOW_VENDOR" },
    { globale = "BATTLE_PET_SOURCE_2", cle = "RECIPES_HOW_QUEST" },
    { globale = "BATTLE_PET_SOURCE_4", cle = "RECIPES_HOW_CRAFTED" },
    { globale = "BATTLE_PET_SOURCE_11", cle = "RECIPES_HOW_DISCOVERY" },
    { globale = "BATTLE_PET_SOURCE_6", cle = "RECIPES_HOW_ACHIEVEMENT" },
    { globale = "BATTLE_PET_SOURCE_7", cle = "RECIPES_HOW_EVENT" },
}

local function SansCodes(texte)
    texte = string.gsub(texte, "|c%x%x%x%x%x%x%x%x", "")
    texte = string.gsub(texte, "|cn[^:]*:", "")
    texte = string.gsub(texte, "|r", "")
    texte = string.gsub(texte, "|T.-|t", "")
    return texte
end

function recettes.NatureDeLaSource(source)
    if type(source) ~= "string" then return nil end
    local propre = string.lower(SansCodes(source))
    for _, nature in ipairs(NATURES) do
        local mot = _G[nature.globale]
        if type(mot) == "string" and mot ~= "" and string.find(propre, string.lower(mot), 1, true) then
            return nature.cle
        end
    end
    return nil
end

-- Texte de la source, sans les codes de couleur, ligne par ligne.
function recettes.LignesDeSource(source)
    local lignes = {}
    if type(source) ~= "string" then return lignes end
    local texte = string.gsub(SansCodes(source), "|n", "\n")
    for ligne in string.gmatch(texte, "[^\n]+") do
        ligne = string.gsub(ligne, "^%s+", "")
        if ligne ~= "" then table.insert(lignes, ligne) end
    end
    return lignes
end

function recettes.EstApprise(id)
    local fiche = NS.base.FicheAffichee()
    if not fiche then return false end
    if type(fiche.recettesApprises) == "table" and fiche.recettesApprises[tostring(id)] == true then return true end
    -- Le personnage connecte : le jeu sait s'il connait le sort de la recette
    -- (appris chez le formateur sans avoir rouvert le metier).
    if fiche.cle == (NS.ClePersonnage and NS.ClePersonnage()) then
        local connu = NS.Lecture("IsPlayerSpell") or NS.Lecture("C_SpellBook.IsSpellKnown") or NS.Lecture("IsSpellKnown")
        local n = tonumber(id)
        if connu and n and NS.Appeler(connu, n) == true then
            fiche.recettesApprises = type(fiche.recettesApprises) == "table" and fiche.recettesApprises or {}
            fiche.recettesApprises[tostring(id)] = true
            return true
        end
    end
    return false
end

-- Ce qui manque pour une recette, et si elle est realisable tout de suite.
-- `possede` compte tout ce que le compte detient, banque comprise.
-- `sousLaMain` ne compte que ce que le personnage connecte peut atteindre.
function recettes.Manques(recette)
    local manques = {}
    local realisableMaintenant = true
    for _, composant in ipairs(recette.composants or {}) do
        local possede = NS.inventaire.TotalPossede(composant.objet)
        local sousLaMain = NS.inventaire.DisponibleDansLesSacs(composant.objet)
        if sousLaMain < composant.quantite then realisableMaintenant = false end
        if possede < composant.quantite then
            table.insert(manques, {
                objet = composant.objet,
                manque = composant.quantite - possede,
            })
        end
    end
    if #(recette.composants or {}) == 0 then
        -- Aucun composant connu : on ne peut rien affirmer.
        return nil, false
    end
    return manques, realisableMaintenant
end

-- Combien d'exemplaires sont fabricables avec ce qui est possede, banque
-- comprise. Repond 0 si un composant manque, et nil si les composants ne sont
-- pas connus, ce qui n'est pas la meme chose que zero.
function recettes.CombienFabricables(recette)
    local composants = recette.composants
    if type(composants) ~= "table" or #composants == 0 then return nil end
    local possible
    for _, composant in ipairs(composants) do
        if not composant.quantite or composant.quantite <= 0 then return nil end
        local possede = NS.inventaire.TotalPossede(composant.objet)
        local fois = math.floor(possede / composant.quantite)
        if possible == nil or fois < possible then possible = fois end
    end
    return possible or 0
end

-- Objets lies a un metier : ceux qu'il consomme et ceux qu'il produit. Rien
-- d'autre, et surtout aucune famille devinee.
function recettes.ObjetsDuMetier(ligneDeMetier)
    local d = CraftCoreDB
    if type(d) ~= "table" or type(d.recettes) ~= "table" then return nil end
    if not ligneDeMetier then return nil end

    local lies = {}
    local trouve = false
    for _, recette in pairs(d.recettes) do
        if recettes.MetierDe(recette) == ligneDeMetier then
            trouve = true
            if recette.objetProduit then lies[tonumber(recette.objetProduit)] = true end
            for _, composant in ipairs(recette.composants or {}) do
                if composant.objet then lies[tonumber(composant.objet)] = true end
            end
        end
    end
    if not trouve then return nil end
    return lies
end

-- Correspondance categorie vers metier.
--
-- Elle n'est jamais devinee : elle s'apprend des recettes dont le client a
-- deja dit le metier, et des categories que le client declare pour le metier
-- ouvert quand il sait les donner. Une categorie inconnue reste inconnue.

local function TableDesCategories()
    local d = CraftCoreDB
    if type(d) ~= "table" then return nil end
    d.categoriesParMetier = d.categoriesParMetier or {}
    return d.categoriesParMetier
end

-- Apprend depuis les recettes dont le metier est connu.
function recettes.ApprendreLesCategories()
    local table_ = TableDesCategories()
    local d = CraftCoreDB
    if not table_ or type(d.recettes) ~= "table" then return 0 end
    local appris = 0
    for _, recette in pairs(d.recettes) do
        local metier, categorie = tonumber(recette.metier), tonumber(recette.categorie)
        if metier and metier > 0 and categorie then
            if table_[tostring(categorie)] == nil then
                table_[tostring(categorie)] = metier
                appris = appris + 1
            end
        end
    end
    return appris
end

-- Demande au client les categories du metier ouvert, quand il sait les donner.
function recettes.ReleverLesCategoriesDuMetier(ligneDeMetier)
    local j = NS.jeu
    if not ligneDeMetier or not j.categoriesDuMetier then return 0 end
    local liste = NS.Appeler(j.categoriesDuMetier)
    if type(liste) ~= "table" then return 0 end
    local table_ = TableDesCategories()
    if not table_ then return 0 end
    local appris = 0
    for _, categorie in ipairs(liste) do
        local id = tonumber(categorie)
        if id and table_[tostring(id)] == nil then
            table_[tostring(id)] = ligneDeMetier
            appris = appris + 1
        end
    end
    return appris
end

-- Metier d'une recette : celui que le client a dit, sinon celui que sa
-- categorie permet de deduire, sinon rien.
function recettes.MetierDe(recette)
    local metier = tonumber(recette.metier)
    if metier and metier > 0 then return metier end
    local table_ = TableDesCategories()
    local categorie = tonumber(recette.categorie)
    if table_ and categorie then
        local deduit = table_[tostring(categorie)]
        if deduit then return tonumber(deduit) end
    end
    return nil
end

-- Ce que le client dit d'une recette non apprise. On releve pour constater si
-- la source d'apprentissage y figure, avant d'afficher quoi que ce soit.
-- Borne a quelques recettes : lire une infobulle n'est pas gratuit.
local SONDAGES_MAX = 4

function recettes.SonderDesNonApprises()
    local d = CraftCoreDB
    if type(d) ~= "table" or type(d.recettes) ~= "table" then return 0 end
    d.decouverte = d.decouverte or {}
    -- Un sondage qui n'a rien obtenu ne compte pas : on recommencera quand le
    -- client aura charge les objets.
    if d.decouverte.sourcesSondees and d.decouverte.sourcesCompletes then return 0 end

    local j = NS.jeu
    local sondages = {}
    local faits = 0
    for cle, recette in pairs(d.recettes) do
        if faits >= SONDAGES_MAX then break end
        if not recettes.EstApprise(cle) then
            local entree = { id = tonumber(cle), nom = recette.nom }

            -- Le lien de la recette, s'il existe.
            if j.lienRecette then
                local lien = NS.Appeler(j.lienRecette, tonumber(cle))
                if type(lien) == "string" and lien ~= "" then
                    entree.lien = lien
                    local parLien = NS.Lecture("C_TooltipInfo.GetHyperlink")
                    -- Meme garde que partout ailleurs : sans l objet en memoire,
                    -- le client ne rend qu une ligne d attente.
                    if parLien and NS.objets.EstCharge(recette.objetProduit) then
                        local donnees = NS.Appeler(parLien, lien)
                        if type(donnees) == "table" and type(donnees.lines) == "table" then
                            entree.infobulleRecette = {}
                            for _, ligne in ipairs(donnees.lines) do
                                if type(ligne.leftText) == "string" and ligne.leftText ~= "" then
                                    table.insert(entree.infobulleRecette, ligne.leftText)
                                end
                            end
                        end
                    end
                end
            end

            -- L'objet produit, dont l'infobulle mentionne parfois la source.
            if recette.objetProduit and NS.objets.LignesDInfobulle then
                entree.infobulleObjet = NS.objets.LignesDInfobulle(recette.objetProduit)
            end

            table.insert(sondages, entree)
            faits = faits + 1
        end
    end

    local complet = false
    for _, entree in ipairs(sondages) do
        if entree.infobulleRecette or entree.infobulleObjet then complet = true end
    end
    d.decouverte.sourcesSondees = sondages
    d.decouverte.sourcesCompletes = complet or nil
    return faits
end

-- Metiers du personnage connecte, ceux dont il a ouvert la fenetre. Vide tant
-- qu'il n'en a ouvert aucun : on ne suppose pas ses metiers.
-- Niveau de chaque metier du personnage connecte, sans ouvrir les metiers.
-- Le jeu donne le niveau a tout moment ; seules les recettes demandent la
-- fenetre du metier. Deux lectures, selon ce que le client offre :
--   GetProfessions + GetProfessionInfo : identifiant, nom et niveau ;
--   GetSkillLineInfo : nom et niveau seulement, rapproche par le nom d'un
--   metier deja connu, jamais d'un identifiant invente.
function recettes.ReleverNiveaux()
    local fiche = NS.base.Personnage()
    if not fiche then return 0 end
    fiche.metiers = fiche.metiers or {}
    local notes = 0

    local function Noter(ligne, nom, rang, rangMax)
        rang, rangMax = tonumber(rang), tonumber(rangMax)
        if not ligne or not rang then return end
        local sien = fiche.metiers[tostring(ligne)] or {}
        if type(nom) == "string" and nom ~= "" then sien.nom = nom end
        sien.rang, sien.rangMax = rang, rangMax or sien.rangMax
        sien.niveauLuLe = NS.Horodatage()
        fiche.metiers[tostring(ligne)] = sien
        notes = notes + 1
    end

    local liste = NS.Lecture("GetProfessions")
    local info = NS.Lecture("GetProfessionInfo")
    if liste and info then
        local ok, a, b, c, d, e, f = pcall(liste)
        if ok then
            for _, index in pairs({ a, b, c, d, e, f }) do
                local okI, nom, _, rang, rangMax, _, _, ligne = pcall(info, index)
                if okI then Noter(tonumber(ligne), nom, rang, rangMax) end
            end
        end
        if notes > 0 then return notes end
    end

    local nombre = NS.Lecture("GetNumSkillLines")
    local ligneInfo = NS.Lecture("GetSkillLineInfo")
    if nombre and ligneInfo then
        local parNom = {}
        for cle, sien in pairs(fiche.metiers) do
            if type(sien) == "table" and sien.nom then parNom[sien.nom] = tonumber(cle) end
        end
        local ok, total = pcall(nombre)
        for i = 1, (ok and tonumber(total)) or 0 do
            local okI, nom, enTete, _, rang, _, _, rangMax = pcall(ligneInfo, i)
            if okI and not enTete and parNom[nom] then Noter(parNom[nom], nom, rang, rangMax) end
        end
    end
    return notes
end

-- Libelle d'un metier avec son niveau, pour les onglets et les infobulles.
-- Sans niveau connu, le nom seul.
function recettes.LibelleAvecNiveau(nom, rang, rangMax)
    if not rang then return nom or "" end
    if rangMax and rangMax > 0 then
        return string.format(NS.L.PROF_LEVEL, nom or "", rang, rangMax)
    end
    return string.format(NS.L.PROF_LEVEL_NOMAX, nom or "", rang)
end

function recettes.MetiersDuPersonnage()
    local fiche = NS.base.FicheAffichee()
    if not fiche or type(fiche.metiers) ~= "table" then return {} end
    local liste = {}
    for cle, sien in pairs(fiche.metiers) do
        local ligne = tonumber(cle)
        if ligne and ligne > 0 then
            table.insert(liste, { ligne = ligne, nom = sien.nom, rang = sien.rang, rangMax = sien.rangMax })
        end
    end
    -- Toujours le meme ordre, pour tous les personnages : les metiers
    -- principaux d'abord (par nom), puis cuisine, peche et secourisme.
    local SECONDAIRES = { [185] = 1, [356] = 2, [129] = 3 }
    table.sort(liste, function(a, b)
        local sa, sb = SECONDAIRES[tonumber(a.ligne) or 0] or 0, SECONDAIRES[tonumber(b.ligne) or 0] or 0
        if sa ~= sb then return sa < sb end
        return (a.nom or "") < (b.nom or "")
    end)
    return liste
end

-- Combien d'exemplaires avec ce que le personnage a reellement sous la main.
-- Distinct du compte total : ce qui dort chez un autre personnage ne se
-- fabrique pas tant qu'on ne l'a pas rapatrie.
function recettes.CombienFabricablesAPortee(recette)
    local composants = recette.composants
    if type(composants) ~= "table" or #composants == 0 then return nil end
    local possible
    for _, composant in ipairs(composants) do
        if not composant.quantite or composant.quantite <= 0 then return nil end
        local possede = NS.inventaire.APortee(composant.objet)
        local fois = math.floor(possede / composant.quantite)
        if possible == nil or fois < possible then possible = fois end
    end
    return possible or 0
end


-- ===========================================================================
-- Comment s'apprend une recette non apprise
-- ===========================================================================
--
-- Deux sources, dans cet ordre :
--   1. ce que le jeu dit lui-meme, releve a l'ouverture du metier ;
--   2. la base de donnees du jeu, extraite de QuestieDB pour WoW Forever (les
--      plans, patrons, formules et recettes, avec leurs vendeurs, ce qui les
--      laisse tomber et les quetes qui les donnent). Les noms sont ceux du
--      client francais, les zones sont traduites par le jeu au moment de
--      l'affichage.
-- Une recette sans plan connu s'apprend en general chez le formateur.
-- Donnees dans Recipes/Sources.lua.

local SOURCES = NS.donnees.SOURCES

local function Cle(texte)
    if type(texte) ~= "string" then return nil end
    texte = string.lower(texte)
    texte = string.gsub(texte, "\226\128\153", "'")
    texte = string.gsub(texte, "\194\160", " ")
    return texte
end

local function Zone(id)
    if not id or id == 0 then return nil end
    local lecture = NS.Lecture("C_Map.GetAreaInfo")
    if not lecture then return nil end
    local ok, nom = pcall(lecture, id)
    if ok and type(nom) == "string" and nom ~= "" then return nom end
    return nil
end

local function AvecZone(entree)
    local nom, zone = entree[1], Zone(entree[2])
    return zone and (nom .. " (" .. zone .. ")") or nom
end

-- L'objet « plan » d'une recette (Recette : ..., Formule : ...) dans la base
-- QuestieDB, par son nom apres les deux-points. Index lu une fois.
local indexPlans
function recettes.ObjetDuPlan(recette)
    if type(recette) ~= "table" or type(recette.nom) ~= "string" then return nil end
    if not indexPlans then
        local base = _G.ItemDB
        if not (type(base) == "table" and base.GetAllIds and base.Get) then return nil end
        local ok, ids = pcall(base.GetAllIds)
        if not ok or type(ids) ~= "table" then return nil end
        indexPlans = {}
        for _, id in ipairs(ids) do
            local okN, nom = pcall(base.Get, id, "name")
            if okN and type(nom) == "string" and string.find(nom, ":", 1, true) then
                local apres = Cle(string.match(nom, ":%s*(.+)$"))
                if apres and not indexPlans[apres] then indexPlans[apres] = id end
            end
        end
    end
    return indexPlans[Cle(recette.nom) or ""]
end

-- Un marchand vend-il le plan, a guider sur ce continent ? Rend l'objet.
function recettes.PlanGuidable(recette)
    local id = recettes.ObjetDuPlan(recette)
    local m = NS.marchands
    if id and m and m.Localisable and m.Localisable(id) and m.PlusProche and m.PlusProche(id) then return id end
    return nil
end

-- Le plan (recette, formule, patron...) d'une recette deja en possession :
-- dans les sacs, la banque ou le courrier d'un personnage du meme camp.
-- Cherche par le nom (« Recette : Potion de ... »). Rend l'identifiant de
-- l'objet et un texte court (« 1 en banque », « Thrall 1 »), ou nil.
local planCache = {}
function recettes.PlanPossede(recette)
    if type(recette) ~= "table" or type(recette.nom) ~= "string" then return nil end
    local cherche = Cle(recette.nom)
    if not cherche or cherche == "" then return nil end
    local inv = NS.inventaire
    local base = NS.base
    if not (inv and base and base.TousLesPersonnages and base.StocksDe) then return nil end
    local trouve = planCache[cherche]
    if not trouve then
        local id = recettes.ObjetDuPlan(recette)
        if id and inv.TotalPossede and (inv.TotalPossede(id) or 0) > 0 then trouve = id end
    end
    if not trouve then
        for _, fiche in ipairs(base.TousLesPersonnages()) do
            for id in pairs(base.StocksDe(fiche) or {}) do
                local nom = Cle(inv.NomDObjet(id))
                -- « Prefixe : nom de la recette », le nom exact apres les deux-points.
                if nom and string.find(nom, ":", 1, true) then
                    local apres = string.match(nom, ":%s*(.+)$")
                    if apres == cherche then trouve = tonumber(id) break end
                end
            end
            if trouve then break end
        end
        if trouve then planCache[cherche] = trouve end
    end
    if not trouve then return nil end
    local ok, texte = pcall(inv.TexteOuEst, trouve)
    if not ok or type(texte) ~= "string" or texte == "" then planCache[cherche] = nil return nil end
    return trouve, texte
end

-- Tous les plans (recettes, formules, patrons...) en main sur le compte :
-- sacs, banque, courrier de chaque personnage du meme camp. Index par nom
-- de recette (apres les deux-points), refait a chaque releve des sacs : un
-- plan vendu ou jete en sort aussitot.
local indexEnMain, versionEnMain
function recettes.PlansEnMain()
    local v = recettes.VersionDesPlans and recettes.VersionDesPlans() or 0
    if indexEnMain and versionEnMain == v then return indexEnMain end
    local t = {}
    local inv, base = NS.inventaire, NS.base
    if inv and inv.NomDObjet and base and base.TousLesPersonnages and base.StocksDe then
        for _, fiche in ipairs(base.TousLesPersonnages()) do
            for id, ligne in pairs(base.StocksDe(fiche) or {}) do
                local n = type(ligne) == "table" and tonumber(ligne.total) or tonumber(ligne) or 0
                if n > 0 then
                    local okN, nom = pcall(inv.NomDObjet, id)
                    nom = okN and Cle(nom) or nil
                    if nom and string.find(nom, ":", 1, true) then
                        local apres = string.match(nom, ":%s*(.+)$")
                        if apres and not t[apres] then t[apres] = tonumber(id) end
                    end
                end
            end
        end
    end
    indexEnMain, versionEnMain = t, v
    return t
end
function recettes.EnMain(recette)
    if type(recette) ~= "table" or type(recette.nom) ~= "string" then return false end
    return recettes.PlansEnMain()[Cle(recette.nom) or ""] ~= nil
end

-- Les recettes d'un metier pas encore apprises dont le plan est en main :
-- leur signature (ids tries). Change des qu'un plan arrive ou disparait.
function recettes.SignatureEnMain(ligneDeMetier)
    local ids = {}
    for _, r in ipairs(recettes.Pour(tonumber(ligneDeMetier)) or {}) do
        if not recettes.EstApprise(r.id) and recettes.EnMain(r) then table.insert(ids, tostring(r.id)) end
    end
    table.sort(ids)
    return table.concat(ids, ",")
end

-- Rend la cle du libelle court et les lignes a montrer au survol.
-- Rien n'est devine : formateur seulement si la base du jeu d'origine le dit
-- (avec le rang) ou si la liste d'un formateur l'a montree ; sinon marchand,
-- quete ou butin d'apres la base ; sinon inconnue.
local D = NS.donnees
local function NomPnj(id)
    local m = NS.marchands
    local ok, nom = pcall(function() return m and m.Lire and m.Lire("NpcDB", id, "name") end)
    if ok and type(nom) == "string" and nom ~= "" then return nom end
    return D.NOMS_PNJ and D.NOMS_PNJ[id] or tostring(id)
end
local function NomQuete(id)
    local m = NS.marchands
    local ok, nom = pcall(function() return m and m.Lire and m.Lire("QuestDB", id, "name") end)
    if ok and type(nom) == "string" and nom ~= "" then return nom end
    return D.NOMS_QUETES and D.NOMS_QUETES[id] or tostring(id)
end
function recettes.CommentApprendre(recette)
    local L = NS.L
    if type(recette) ~= "table" then return nil, {} end
    if recette.source then
        local lignes = recettes.LignesDeSource(recette.source)
        if #lignes > 0 then return recettes.NatureDeLaSource(recette.source), lignes end
    end
    -- Recette d'un patron du camp (commerce des caisses) : chez son vendeur,
    -- jamais chez un maitre.
    if NS.commerce and NS.commerce.TexteVendeur then
        local okV, texte = pcall(NS.commerce.TexteVendeur, recette)
        if okV and texte then return "RECIPES_HOW_VENDOR", { string.format(L.RECIPES_SRC_CAMP or "%s", texte) } end
    end
    local id = tonumber(recette.id)
    -- Vue dans la liste d'un formateur, ou formateur d'apres la base du jeu.
    local A = NS.avisRang
    local vu = A and A.VuChezUnFormateur and A.VuChezUnFormateur(recette)
    if vu or (id and D.FORMATEUR and D.FORMATEUR[id]) then
        return "RECIPES_HOW_TRAINER", { L.RECIPES_HOW_TRAINER_SURE }
    end
    local donnee = SOURCES[Cle(recette.nom) or ""]
    if not donnee and recette.objetProduit then
        local info = NS.objets.Info(recette.objetProduit)
        donnee = info and SOURCES[Cle(info.nom) or ""]
    end
    -- Une entree vide (nom connu, sources pas relevees) ne dit rien.
    if donnee and not (donnee.v or donnee.q or donnee.d or donnee.o) then donnee = nil end
    if not donnee and id and D.OBJET_RECETTE and D.OBJET_RECETTE[id] then
        -- La base du jeu d'origine : un objet l'enseigne.
        local lignes, nature = {}, nil
        local noms = {}
        for k, pnj in ipairs(D.VENDEURS and D.VENDEURS[id] or {}) do
            if k > 4 then break end
            table.insert(noms, NomPnj(pnj))
        end
        if #noms > 0 then
            table.insert(lignes, string.format(L.RECIPES_SRC_VENDOR, table.concat(noms, ", ")))
            nature = "RECIPES_HOW_VENDOR"
        end
        for k, q in ipairs(D.QUETES and D.QUETES[id] or {}) do
            if k > 3 then break end
            table.insert(lignes, string.format(L.RECIPES_SRC_QUEST, NomQuete(q)))
            nature = nature or "RECIPES_HOW_QUEST"
        end
        if not nature then
            table.insert(lignes, L.RECIPES_SRC_ITEM_DROP)
            nature = "RECIPES_HOW_DROP"
        end
        return nature, lignes
    end
    if not donnee then
        if id and D.QUETES and D.QUETES[id] then
            local lignes = {}
            for k, q in ipairs(D.QUETES[id]) do
                if k > 3 then break end
                table.insert(lignes, string.format(L.RECIPES_SRC_QUEST, NomQuete(q)))
            end
            return "RECIPES_HOW_QUEST", lignes
        end
        -- Le formateur du palier a ete releve et ne l'enseigne pas : ce
        -- n'est pas une recette de formateur (quete, butin, marchand).
        if A and A.PasChezLeFormateur then
            local okP, pas = pcall(A.PasChezLeFormateur, recette)
            if okP and pas then return "RECIPES_HOW_ELSEWHERE", { L.RECIPES_HOW_ELSEWHERE_TIP } end
        end
        return "RECIPES_HOW_UNKNOWN_SHORT", { L.RECIPES_HOW_UNKNOWN }
    end
    local lignes, nature = {}, nil
    for _, v in ipairs(donnee.v or {}) do
        table.insert(lignes, string.format(L.RECIPES_SRC_VENDOR, AvecZone(v)))
        nature = nature or "RECIPES_HOW_VENDOR"
    end
    for _, q in ipairs(donnee.q or {}) do
        table.insert(lignes, string.format(L.RECIPES_SRC_QUEST, q))
        nature = nature or "RECIPES_HOW_QUEST"
    end
    if donnee.d then
        local noms = {}
        for rang, d in ipairs(donnee.d) do
            if rang > 4 then break end
            table.insert(noms, AvecZone(d))
        end
        table.insert(lignes, string.format(L.RECIPES_SRC_DROP, table.concat(noms, ", ")))
        nature = nature or "RECIPES_HOW_DROP"
    end
    if donnee.o then
        table.insert(lignes, L.RECIPES_SRC_WORLD)
        nature = nature or "RECIPES_HOW_DROP"
    end
    table.insert(lignes, L.RECIPES_SRC_ORIGIN)
    return nature, lignes
end


-- ===========================================================================
-- Progression d'un metier
-- ===========================================================================
--
-- Simule la montee d'un metier, recette par recette, avec ce que possedent
-- tous les personnages du meme camp. Seules comptent les recettes apprises
-- par le personnage affiche et oranges au rang simule : elles font gagner un
-- point a coup sur. A chaque pas, on prend celle qui consomme le moins de
-- composants de recolte, puis celle qui cessera la premiere d'etre orange.
--
-- Les composants vendus partout par les marchands (epices, fioles, fils,
-- teintures, flux...) ne limitent rien : ils sont comptes a part, a acheter.
-- Liste tiree de QuestieDB : les objets vendus par au moins vingt marchands.
--
-- Le palier orange/jaune n'est pas donne par le jeu pour les rangs futurs.
-- Il est estime : le jeu donne le rang ou la recette devient grise, et le
-- jaune commence en general quarante points plus tot. Chaque ouverture du
-- metier recale l'estimation sur les couleurs reellement vues.

local VENDUS_PARTOUT = NS.donnees.VENDUS_PARTOUT

local CHANCE_MINIMUM = 0.5   -- en dessous, trop de composants pour un point
local PAS_MAX = 600

function recettes.EstVenduPartout(objet)
    return VENDUS_PARTOUT[tonumber(objet) or 0] == true or VENDUS_PARTOUT[tonumber(objet) or 0] == 1
end

-- Ecart entre le rang gris et le debut du jaune, appris par metier sur les
-- recettes dont le jeu a montre le passage orange -> jaune. A defaut, 25 :
-- la valeur la plus courante.
local ECART_PAR_DEFAUT = 25
local ecartsAppris, ecartsLe

local function EcartDuMetier(ligneMetier)
    local maintenant = NS.Horodatage()
    if not ecartsAppris or ecartsLe ~= maintenant then
        ecartsAppris, ecartsLe = {}, maintenant
        local valeurs = {}
        for _, r in pairs(Catalogue() or {}) do
            if type(r) == "table" and r.gris and r.jauneMin and r.jauneMax and r.jauneMax - r.jauneMin <= 2 then
                local m = tostring(r.metier or "?")
                valeurs[m] = valeurs[m] or {}
                table.insert(valeurs[m], r.gris - r.jauneMax)
            end
        end
        for m, liste in pairs(valeurs) do
            table.sort(liste)
            ecartsAppris[m] = liste[math.floor((#liste + 1) / 2)]
        end
    end
    return ecartsAppris[tostring(ligneMetier or "?")] or ECART_PAR_DEFAUT
end

-- Rang ou la recette cesse d'etre orange, estime ; nil si rien n'est connu.
-- Rangs de couleur connus d'une recette (table du jeu d'origine) : orange
-- (rang requis pour l'apprendre), jaune, vert, gris. nil si inconnus.
local niveauxLus = {}
function recettes.Niveaux(recette)
    if type(recette) ~= "table" then return nil end
    local cle = tonumber(recette.objetProduit) or tonumber(recette.id)
    if not cle then return nil end
    local n = niveauxLus[cle]
    if n == nil then
        local brut = NS.donnees and NS.donnees.NIVEAUX and NS.donnees.NIVEAUX[cle]
        local o, j, v, g, m
        if type(brut) == "string" then o, j, v, g, m = string.match(brut, "^(%d+)/(%d+)/(%d+)/(%d+)/?(%d*)$") end
        n = o and { orange = tonumber(o), jaune = tonumber(j), vert = tonumber(v), gris = tonumber(g),
            metier = tonumber(m) } or false
        niveauxLus[cle] = n
    end
    return n or nil
end

-- Rang requis pour apprendre une recette (son rang orange), si connu.
function recettes.RangRequis(recette)
    local n = recettes.Niveaux(recette)
    return n and n.orange or nil
end

function recettes.FinDuOrange(recette)
    -- Connue de la table du jeu : le debut du jaune, exact.
    local niv = recettes.Niveaux(recette)
    if niv and niv.jaune > niv.orange then return niv.jaune end
    local estime
    if recette.gris then estime = recette.gris - EcartDuMetier(recette.metier or recettes.MetierDe(recette)) end
    if recette.jauneMin then estime = math.max(estime or recette.jauneMin, recette.jauneMin) end
    if recette.jauneMax then estime = math.min(estime or recette.jauneMax, recette.jauneMax) end
    return estime
end

-- Chance de gagner un point a un rang : 1 en orange ; en jaune et en vert,
-- elle baisse jusqu'a 0 au gris, comme dans le jeu.
function recettes.ChanceDePoint(recette, rang)
    local niv = recettes.Niveaux(recette)
    if niv and niv.gris > niv.jaune then
        -- Couleurs connues : rouge sous le rang requis (pas faisable), orange
        -- sur, puis la chance baisse jusqu'au gris.
        if niv.orange and rang < niv.orange then return 0 end
        if rang < niv.jaune then return 1 end
        if rang >= niv.gris then return 0 end
        return (niv.gris - rang) / (niv.gris - niv.jaune)
    end
    local fin = recettes.FinDuOrange(recette)
    if not fin then return 0 end
    -- Orange seulement d'apres une estimation (le jeu n'a jamais montre ou
    -- elle passe au jaune) : tres probable, mais pas compte comme sur.
    if rang < fin then return (recette.jauneMin or recette.jauneMax) and 1 or 0.95 end
    local gris = recette.gris
    if not gris or rang >= gris or gris <= fin then return 0 end
    return (gris - rang) / (gris - fin)
end

-- `objectif` : rang vise, ou nil pour aller aussi loin que les stocks le
-- permettent. Sans objectif, une recette ne se fait que si tous ses
-- composants de recolte sont la ; avec un objectif, ce qui manque est compte.
-- Ce que les rangs vises du personnage prennent dans ses stocks, objet par
-- objet : la banque le propose a la sortie, comme pour un projet.
-- Trois rangs vises possibles par metier, cumulables :
--   sur      : ce que les composants du compte donnent a coup sur (suit les stocks)
--   recettes : ce que les recettes connues permettent (suit les recettes)
--   choix    : un rang fixe, choisi aux fleches
-- Les anciens formats (un nombre, ou une liste de rangs) sont oublies.
-- Rien de regle : rien n'est vise, c'est le joueur qui choisit.
local function Emplacements(fiche, cle)
    local v = type(fiche) == "table" and type(fiche.objectifsProgression) == "table"
        and fiche.objectifsProgression[tostring(cle)]
    if type(v) == "table" and (v.sur ~= nil or v.recettes ~= nil or v.choix ~= nil) then
        -- Un seul a la fois (d'anciens reglages en cumulaient) : le rang
        -- choisi, sinon les recettes, sinon l'assure.
        local choix = tonumber(v.choix)
        local recettesV = (not choix) and v.recettes == true
        return { sur = (not choix) and (not recettesV) and v.sur == true, recettes = recettesV, choix = choix,
            valeur = tonumber(v.valeur) }
    end
    -- Rien de regle, ou un ancien format (rangs empiles) : rien n'est vise
    -- tant que le joueur n'a rien coche.
    return { sur = false, recettes = false }
end
recettes.Emplacements = Emplacements

function recettes.PoserEmplacement(fiche, cle, nom, valeur)
    if type(fiche) ~= "table" then return end
    local e = Emplacements(fiche, cle)
    -- Un seul rang vise a la fois par metier : en choisir un retire les autres.
    if valeur then e.sur, e.recettes, e.choix = false, false, nil end
    if nom == "choix" then e.choix = tonumber(valeur) else e[nom] = valeur and true or false end
    -- Le rang assure ou atteignable est fige au moment du choix : il ne
    -- bouge plus tout seul ensuite (stocks, recette apprise).
    e.valeur = nil
    if valeur and (nom == "sur" or nom == "recettes") then
        local sur, rec = recettes.Cibles(fiche, cle)
        e.valeur = (nom == "sur") and sur or rec
    end
    fiche.objectifsProgression = type(fiche.objectifsProgression) == "table" and fiche.objectifsProgression or {}
    -- Garde aussi les cases decochees : sinon le rang assure revient d'office.
    fiche.objectifsProgression[tostring(cle)] = { sur = e.sur, recettes = e.recettes, choix = e.choix, valeur = e.valeur }
    -- Nouvel objectif : son plan sera fige a son premier calcul.
    if type(fiche.plansFiges) == "table" then fiche.plansFiges[tostring(cle)] = nil end
    if type(fiche.visees) == "table" then fiche.visees[tostring(cle)] = nil end
    if recettes.OublierPlans then recettes.OublierPlans() end
end

-- Les metiers qui se montent (ceux qui fabriquent), pour les rangs vises.
local RECOLTE_SEULE = { [182] = true, [356] = true, [393] = true }
function recettes.MetiersVises(fiche)
    local t = {}
    if type(fiche) ~= "table" or type(fiche.metiers) ~= "table" then return t end
    for cle, sien in pairs(fiche.metiers) do
        local ligne = tonumber(cle)
        if ligne and type(sien) == "table" and sien.rang and not RECOLTE_SEULE[ligne]
            and #(recettes.Pour(ligne) or {}) > 0 then
            table.insert(t, tostring(cle))
        end
    end
    table.sort(t)
    return t
end

-- Rang assure par les stocks, et rang atteignable avec les recettes. Garde
-- deux secondes : le suivi et la page les demandent souvent.
local cibles = {}
function recettes.Cibles(fiche, cle)
    local sien = type(fiche) == "table" and type(fiche.metiers) == "table" and fiche.metiers[tostring(cle)]
    if type(sien) ~= "table" or not sien.rang then return nil, nil end
    local rang, rangMax = sien.rang, sien.rangMax
    local maintenant = (GetTime and GetTime()) or 0
    local k = tostring(fiche) .. ":" .. tostring(cle)
    local c = cibles[k]
    if c and c.rang == rang and maintenant - c.quand < 2 then return c.sur, c.recettes, c.probable end
    local okS, planS = pcall(recettes.Progression, tonumber(cle), rang, rangMax, nil)
    local sur = okS and planS and rang + (planS.pointsSurs or 0) or rang
    -- Avec les points probables (recettes jaunes, comptees en moyenne).
    local probable = okS and planS and planS.atteint or rang
    local okR, planR = pcall(recettes.Progression, tonumber(cle), rang, rangMax, rangMax or (rang + 75))
    local rec = okR and planR and planR.atteint or rang
    cibles[k] = { rang = rang, quand = maintenant, sur = sur, recettes = rec, probable = probable }
    return sur, rec, probable
end

-- Les rangs vises, tries : les rangs assure et atteignable seulement s'ils
-- sont au-dessus du rang actuel ; le rang choisi toujours (atteint, il
-- s'annonce puis s'efface).
function recettes.RangsVises(fiche, cle)
    local e = Emplacements(fiche, cle)
    local sien = type(fiche) == "table" and type(fiche.metiers) == "table" and fiche.metiers[tostring(cle)]
    local rang = type(sien) == "table" and sien.rang or 0
    local t, vus = {}, {}
    local function Ajouter(r)
        if r and not vus[r] then vus[r] = true table.insert(t, r) end
    end
    if e.sur or e.recettes then
        -- Le rang assure ou atteignable est fige des qu'il est connu : il ne
        -- suit plus les stocks (sinon chaque achat deplacait l'objectif et
        -- son plan). Atteint, le suivant est fige a son tour.
        if not e.valeur or e.valeur <= rang then
            local sur, rec = recettes.Cibles(fiche, cle)
            local v = e.sur and sur or rec
            if v and v > rang and type(fiche) == "table" then
                fiche.objectifsProgression = type(fiche.objectifsProgression) == "table" and fiche.objectifsProgression or {}
                fiche.objectifsProgression[tostring(cle)] = { sur = e.sur, recettes = e.recettes, choix = e.choix, valeur = v }
                e.valeur = v
            end
        end
        if e.valeur and e.valeur > rang then Ajouter(e.valeur) end
    end
    Ajouter(e.choix)
    table.sort(t)
    return t
end

-- Ne plus viser un rang (depuis le suivi) : l'emplacement qui le donne.
function recettes.Viser(fiche, cle, rang, oui)
    rang = tonumber(rang)
    if not rang or oui then return end
    local e = Emplacements(fiche, cle)
    if e.choix == rang then recettes.PoserEmplacement(fiche, cle, "choix", nil) end
    if e.sur and e.valeur == rang then recettes.PoserEmplacement(fiche, cle, "sur", nil) end
    if e.recettes and e.valeur == rang then recettes.PoserEmplacement(fiche, cle, "recettes", nil) end
end

-- ---------------------------------------------------------------------------
-- Rang vise : le plan fige.
--
-- Le plan d'un rang vise est calcule UNE fois, quand l'objectif est pose (ou
-- a son premier affichage), avec le stock du moment, puis enregistre tel quel
-- dans la fiche : ses etapes, dans l'ordre, et pour chacune la recette, le
-- nombre de fabrications prevu (marge de chance comprise) et ses composants.
-- Les fabrications intermediaires (huile de feu, barres) sont des etapes
-- comme les autres. Le total des composants est donc connu des le depart.
--
-- Ensuite, rien n'est recalcule. L'avancement se lit :
--   - au rang reel du metier (une etape est faite quand son rang est atteint) ;
--   - aux fabrications reussies, comptees une a une ;
--   - aux recettes apprises.
-- Une etape faite le reste. Ce qu'il reste a reunir = ce que demandent les
-- etapes pas encore faites, moins ce que le compte possede : acheter ou
-- fabriquer ne peut que le faire baisser.
-- Seule exception, dite clairement : la malchance au-dela de la marge prevue
-- (environ une fois sur vingt) ajoute un rattrapage visible a l'etape.
--
-- fiche.visees[metier][vise .. ":" .. (apprendre and 1 or 0)] = {
--   version, vise, apprendre, rangDepart, rangMax, creeLe, atteint, arret,
--   estime, probable, rangSur, pointsSurs, pointsProbables, refus,
--   etapes = { { genre = "apprendre"|"inter"|"fab", recette = id, fois,
--     moyenne, de, a, probable, rangRequis, objet, comps = { {objet, q} } } },
--   faites = { [i] = n }, finies = { [i] = true }, totaux = { [objet] = n } }
-- ---------------------------------------------------------------------------

local VERSION_VISEE = 3
local memoPlans, versionPlans = {}, 0
function recettes.OublierPlans() versionPlans = versionPlans + 1 memoPlans = {} end
function recettes.VersionDesPlans() return versionPlans end

local function Visees(fiche, cle)
    fiche.visees = type(fiche.visees) == "table" and fiche.visees or {}
    local t = fiche.visees[tostring(cle)]
    if type(t) ~= "table" then t = {} fiche.visees[tostring(cle)] = t end
    return t
end
local function CleVisee(vise, apprendre) return tostring(vise) .. ":" .. (apprendre and "1" or "0") end

-- Le stock de tout ce qui peut servir au metier, intermediaires compris
-- (minerai d'une barre d'une autre barre...), a l'instant.
function recettes.PhotoDuStock(cle)
    local photo = {}
    local function Noter(objet)
        if objet and photo[objet] == nil then photo[objet] = NS.inventaire.TotalPossede(objet) or 0 return true end
    end
    for _, r in ipairs((recettes.Pour(tonumber(cle)))) do
        for _, c in ipairs(type(r.composants) == "table" and r.composants or {}) do Noter(c.objet) end
    end
    local producteurs = {}
    for _, r in pairs(Catalogue() or {}) do
        if type(r) == "table" and r.objetProduit and type(r.composants) == "table" then producteurs[r.objetProduit] = r end
    end
    for _ = 1, 5 do
        local nouveau = false
        for objet in pairs(photo) do
            local r = producteurs[objet]
            if r then for _, c in ipairs(r.composants) do if Noter(c.objet) then nouveau = true end end end
        end
        if not nouveau then break end
    end
    return photo
end

local function Producteurs()
    local p = {}
    for _, r in pairs(Catalogue() or {}) do
        if type(r) == "table" and r.objetProduit and type(r.composants) == "table" and #r.composants > 0
            and recettes.EstApprise(r.id) then
            p[r.objetProduit] = p[r.objetProduit] or r
        end
    end
    return p
end

local function Comps(r)
    local t = {}
    for _, c in ipairs(type(r) == "table" and type(r.composants) == "table" and r.composants or {}) do
        if c.objet then table.insert(t, { tonumber(c.objet) or c.objet, tonumber(c.quantite) or 1 }) end
    end
    return t
end

-- Fige un plan (resultat de recettes.Progression) : etapes explicites.
local function Figer(fiche, cle, vise, apprendre, rang, rangMax, plan, apercu)
    local V = { version = VERSION_VISEE, vise = vise, apprendre = apprendre and true or false, rangDepart = rang,
        enMain = recettes.SignatureEnMain(cle),
        rangMax = rangMax, creeLe = NS.Appeler(_G.time) or 0, atteint = plan.atteint, arret = plan.arret,
        estime = plan.estime, probable = plan.probable, rangSur = plan.rangSur, pointsSurs = plan.pointsSurs,
        pointsProbables = plan.pointsProbables, etapes = {}, faites = {}, finies = {}, totaux = {} }
    -- 1. Les intermediaires, le plus profond d'abord (barre de cuivre avant bronze).
    local producteurs = Producteurs()
    local inter = {}
    for objet, fois in pairs(plan.intermediaires or {}) do
        local r = producteurs[objet]
        if r and fois > 0 then
            table.insert(inter, { genre = "inter", recette = tonumber(r.id) or r.id, objet = objet, fois = fois,
                parFois = math.max(1, tonumber(r.quantiteMin) or 1), comps = Comps(r),
                profondeur = (plan.profondeurs or {})[objet] or 0 })
        end
    end
    table.sort(inter, function(a, b)
        if a.profondeur ~= b.profondeur then return a.profondeur > b.profondeur end
        return tostring(a.objet) < tostring(b.objet)
    end)
    for _, e in ipairs(inter) do table.insert(V.etapes, e) end
    -- 2. Les recettes a apprendre et les fabrications, dans l'ordre du plan.
    for _, etape in ipairs(plan.etapes or {}) do
        local r = etape.recette
        if type(r) == "table" and r.id then
            if etape.apprendre then
                table.insert(V.etapes, { genre = "apprendre", recette = tonumber(r.id) or r.id, de = etape.de,
                    rangRequis = etape.rangRequis, enMain = etape.enMain and true or nil })
            else
                table.insert(V.etapes, { genre = "fab", recette = tonumber(r.id) or r.id, fois = etape.fois,
                    moyenne = etape.moyenne, de = etape.de, a = etape.a, probable = etape.probable and true or false,
                    objet = r.objetProduit, comps = Comps(r) })
            end
        end
    end
    -- 3. Le total, des le depart : tout ce que demandent toutes les etapes
    --    (ce qu'une etape intermediaire produit n'est pas compte deux fois).
    local produit = {}
    for _, e in ipairs(V.etapes) do
        if e.genre == "inter" then produit[e.objet] = (produit[e.objet] or 0) + (e.fois or 0) * (e.parFois or 1) end
    end
    for _, e in ipairs(V.etapes) do
        for _, c in ipairs(e.comps or {}) do V.totaux[c[1]] = (V.totaux[c[1]] or 0) + c[2] * (e.fois or 0) end
    end
    for objet, n in pairs(produit) do
        V.totaux[objet] = math.max(0, (V.totaux[objet] or 0) - n)
        if V.totaux[objet] == 0 then V.totaux[objet] = nil end
    end
    -- Un apercu (guide, recettes a apprendre) n'est jamais enregistre.
    if apercu then V.refus = {} return V end
    local t = Visees(fiche, cle)
    local ancien = t[CleVisee(vise, apprendre)]
    V.refus = type(ancien) == "table" and type(ancien.refus) == "table" and ancien.refus or {}
    t[CleVisee(vise, apprendre)] = V
    recettes.OublierPlans()
    return V
end

local echecs = {}
local function Construire(fiche, cle, vise, apprendre, rang, rangMax, apercu)
    -- Un calcul qui a echoue n'est retente qu'apres 30 secondes.
    local k = tostring(fiche.cle) .. ":" .. tostring(cle) .. ":" .. CleVisee(vise, apprendre)
    local maintenant = NS.Appeler(_G.GetTime) or 0
    if echecs[k] and maintenant - echecs[k] < 30 then return nil end
    local photo = recettes.PhotoDuStock(cle)
    -- D'abord sans aller chercher de recette loin (marchand, quete) : le
    -- formateur et ce qu'on connait. Le voyage seulement si c'est le seul
    -- moyen d'atteindre le rang vise (il reste propose a cote sinon).
    local ok, plan = pcall(recettes.Progression, tonumber(cle), rang, rangMax, vise, nil, apprendre, nil, photo,
        { sansVoyage = true })
    if not (ok and type(plan) == "table") or (plan.atteint or 0) < math.min(vise, rangMax or vise) then
        local okV, avec = pcall(recettes.Progression, tonumber(cle), rang, rangMax, vise, nil, apprendre, nil, photo)
        if okV and type(avec) == "table" and (avec.atteint or 0) > ((ok and type(plan) == "table" and plan.atteint) or 0) then
            ok, plan = true, avec
        end
    end
    if not (ok and type(plan) == "table") then echecs[k] = maintenant return nil end
    echecs[k] = nil
    return Figer(fiche, cle, vise, apprendre, rang, rangMax, plan, apercu)
end

-- L'etat d'un plan fige au rang actuel : ce qu'il reste de chaque etape, et
-- ce qu'il reste a reunir. Rend un plan au format de recettes.Progression,
-- pour tous les ecrans (suivi, guide, courrier, hotel des ventes, marchand).
local function Etat(V, rang)
    local cat = Catalogue() or {}
    local plan = { etapes = {}, achats = {}, manques = {}, utilises = {}, intermediaires = {}, profondeurs = {},
        aApprendre = {}, atteint = math.max(rang, V.atteint or rang), arret = V.arret, estime = V.estime,
        probable = V.probable, rangSur = V.rangSur, pointsSurs = V.pointsSurs, pointsProbables = V.pointsProbables,
        totaux = V.totaux, fige = V, depart = V.rangDepart }
    local besoin, production = {}, {}
    local rattrapage = false
    -- Une etape intermediaire est finie quand ce qu'elle nourrit l'est.
    local finFab = true
    for i = #V.etapes, 1, -1 do
        local e = V.etapes[i]
        if e.genre == "fab" and not (V.finies[i] or (rang > (tonumber(e.a) or 0))) then finFab = false end
        if e.genre == "inter" and finFab then V.finies[i] = true end
    end
    -- Une etape de montee est faite quand son rang est atteint ; une etape
    -- qui tient dans un seul rang (de == a) demande en plus une fabrication.
    local function FabFinie(i, e)
        local de, a = tonumber(e.de) or 0, tonumber(e.a) or 0
        if rang > a then return true end
        if rang == a then return a > de or (tonumber(V.faites[i]) or 0) >= 1 end
        return false
    end
    -- Ce que les etapes de montee restantes demandent de chaque objet produit
    -- par une etape intermediaire : un intermediaire achete reduit d'autant
    -- ce qu'il reste a fondre (et ses matieres).
    local besoinProduit = {}
    for i, e in ipairs(V.etapes) do
        if e.genre == "fab" and not (V.finies[i] or FabFinie(i, e)) then
            local reste = math.max(0, (e.fois or 0) - (tonumber(V.faites[i]) or 0))
            -- Le meme reste que l'etape elle-meme (il suit le rang).
            local de, a = tonumber(e.de) or rang, tonumber(e.a) or rang
            if rang > de and a > de then reste = math.min(reste, math.ceil((e.fois or 0) * (a - rang) / (a - de))) end
            for _, c in ipairs(e.comps or {}) do besoinProduit[c[1]] = (besoinProduit[c[1]] or 0) + c[2] * reste end
        end
    end
    for i, e in ipairs(V.etapes) do
        local r = cat[e.recette] or cat[tostring(e.recette)]
        local recette = type(r) == "table" and r or { nom = tostring(e.recette), composants = {} }
        recette.id = e.recette
        local reste = 0
        if e.genre == "apprendre" then
            if V.finies[i] or recettes.EstApprise(e.recette) then V.finies[i] = true end
            local copie = { apprendre = true, recette = recette, fois = 0, de = e.de, a = e.de,
                rangRequis = e.rangRequis, faite = V.finies[i] or false, enMain = e.enMain }
            -- Le plan en main a disparu (vendu, jete) avant d'etre appris.
            if e.enMain and not copie.faite and not recettes.EnMain(recette) then copie.perdu = true end
            table.insert(plan.etapes, copie)
            if not copie.faite then table.insert(plan.aApprendre, copie) end
        else
            local faites = tonumber(V.faites[i]) or 0
            local surplus
            if e.genre == "fab" then
                if not V.finies[i] and FabFinie(i, e) then V.finies[i] = true end
                if not V.finies[i] then
                    reste = math.max(0, (e.fois or 0) - faites)
                    -- Le rang avance plus vite que prevu (bonne chance, ou
                    -- fabrications faites avant le suivi) : le reste suit le rang.
                    local de, a = tonumber(e.de) or rang, tonumber(e.a) or rang
                    if rang > de and a > de then
                        reste = math.min(reste, math.ceil((e.fois or 0) * (a - rang) / (a - de)))
                    end
                    if reste <= 0 then
                        -- Malchance au-dela de la marge : un rattrapage, dit.
                        local chance = 0.5
                        local okC, c = pcall(recettes.ChanceDePoint, recette, rang)
                        if okC and tonumber(c) and c > 0 then chance = c end
                        surplus = math.ceil((a - rang) / math.max(0.1, chance))
                        reste = surplus
                        rattrapage = true
                    end
                end
            else
                if not V.finies[i] and faites >= (e.fois or 0) then V.finies[i] = true end
                if not V.finies[i] then
                    -- Ce qu'il reste a fondre : ce que demandent les etapes
                    -- restantes, moins ce qu'on a deja. Pas plafonne par le plan
                    -- de depart : des barres fondues ont pu servir ailleurs.
                    local manqueProduit = math.max(0, (besoinProduit[e.objet] or 0) - (NS.inventaire.TotalPossede(e.objet) or 0))
                    reste = math.ceil(manqueProduit / (e.parFois or 1))
                end
                if reste > 0 then
                    plan.intermediaires[e.objet] = (plan.intermediaires[e.objet] or 0) + reste
                    production[e.objet] = (production[e.objet] or 0) + reste * (e.parFois or 1)
                    plan.profondeurs[e.objet] = e.profondeur
                end
            end
            for _, c in ipairs(e.comps or {}) do besoin[c[1]] = (besoin[c[1]] or 0) + c[2] * reste end
            if e.genre == "fab" then
                table.insert(plan.etapes, { recette = recette, fois = reste, foisPrevues = e.fois, moyenne = e.moyenne,
                    de = e.de, a = e.a, probable = e.probable, faite = V.finies[i] or false, rattrapage = surplus,
                    faites = faites })
            end
        end
    end
    plan.rattrapage = rattrapage
    for objet, n in pairs(besoin) do
        if n > 0 then
            if recettes.EstVenduPartout(objet) then
                plan.achats[objet] = n
            else
                local a = NS.inventaire.TotalPossede(objet) or 0
                plan.utilises[objet] = math.min(n, a)
                local m = n - a - (production[objet] or 0)
                if m > 0 then plan.manques[objet] = m end
            end
        end
    end
    return plan
end
recettes.EtatDuPlan = Etat

-- Un meilleur plan, seulement propose (recette apprise depuis) : cherche une
-- fois par session et par plan, puis apres chaque recette apprise.
local autres, autresVus, recetteApprise = {}, {}, false
-- Le plan fige demande-t-il d'aller chercher une recette (marchand, quete) ?
local function AvecVoyage(V)
    local cat = recettes.Toutes()
    for i, e in ipairs(V.etapes or {}) do
        if e.genre == "apprendre" and not e.enMain and not (V.finies and V.finies[i]) and not recettes.EstApprise(e.recette) then
            local r = cat[e.recette] or cat[tostring(e.recette)]
            local ok, nature = pcall(recettes.CommentApprendre, r)
            if type(r) == "table" and ok and nature and nature ~= "RECIPES_HOW_TRAINER" and not recettes.EnMain(r) then
                return true
            end
        end
    end
    return false
end
recettes.PlanAvecVoyage = AvecVoyage
-- Les autres plans possibles, seulement proposes : { plan, nom }. Cherches
-- apres une recette apprise, quand les plans en main changent, ou quand le
-- plan fige demande d'aller chercher une recette loin (marchand, quete) :
-- alors le meme rang sans voyage, et le meilleur plan en comptant le voyage.
local function Autre(fiche, cle, V, rang, rangMax)
    local sigMain = recettes.SignatureEnMain(cle)
    local mainChangee = sigMain ~= (V.enMain or "")
    local voyageFige = AvecVoyage(V)
    if not recetteApprise and not mainChangee and not voyageFige then return nil end
    local k = tostring(fiche.cle) .. ":" .. tostring(cle) .. ":" .. CleVisee(V.vise, V.apprendre) .. ":" .. sigMain
        .. ":" .. tostring(voyageFige)
    if autresVus[k] then return autres[k] end
    autresVus[k] = true
    autres[k] = nil
    if fiche ~= (NS.base.Personnage and NS.base.Personnage()) then return nil end
    local actuel = Etat(V, rang)
    local function Somme(t) local n = 0 for _, q in pairs(t or {}) do n = n + q end return n end
    local function Fois(etapes) local n = 0 for _, e in ipairs(etapes or {}) do if not e.apprendre then n = n + (e.fois or 0) end end return n end
    local mA = Somme(actuel.manques)
    local perdu = false
    for _, e in ipairs(actuel.etapes or {}) do if e.perdu then perdu = true break end end
    local ids = {}
    for _, e in ipairs(V.etapes) do ids[tostring(e.recette)] = true end
    local photo = recettes.PhotoDuStock(cle)
    local liste, vues = {}, { [recettes.SignatureDuPlan(actuel)] = true }
    local function Garder(plan, nom)
        if type(plan) ~= "table" or (plan.atteint or 0) < math.min(V.vise, V.atteint or V.vise) then return end
        local sig = recettes.SignatureDuPlan(plan)
        if vues[sig] then return end
        vues[sig] = true
        table.insert(liste, { plan = plan, nom = nom })
    end
    -- Le meilleur plan, voyage compte.
    local ok, libre = pcall(recettes.Progression, tonumber(cle), rang, rangMax, V.vise, nil, V.apprendre, nil, photo)
    if ok and type(libre) == "table" then
        local nouvelle = false
        for id in pairs(recettes.IdsDuPlan(libre)) do if not ids[id] then nouvelle = true break end end
        local mL = Somme(libre.manques)
        if perdu or voyageFige or (nouvelle and (mL < mA or (mL == mA and Fois(libre.etapes) < Fois(actuel.etapes))
            or (libre.pointsSurs or 0) > (actuel.pointsSurs or 0))) then
            Garder(libre, (libre.voyages or 0) == 0 and "SANS_VOYAGE" or "MEILLEUR")
        end
    end
    -- Le meme rang sans aucun voyage (formateur et recettes connues).
    if voyageFige then
        local okS, sans = pcall(recettes.Progression, tonumber(cle), rang, rangMax, V.vise, nil, V.apprendre, nil, photo,
            { sansVoyage = true })
        if okS then Garder(sans, "SANS_VOYAGE") end
    end
    if #liste == 0 then return nil end
    autres[k] = liste
    return liste
end

-- Les plans des rangs vises d'un metier. Rend { { vise, de, plan, autre } }.
-- Toujours avec les recettes apprises de CETTE fiche (pas celles du
-- personnage affiche dans la fenetre).
local apercus = {}
local PlansVisesDe
function recettes.PlansVises(fiche, cle, rang, rangMax, liste, apprendreTout)
    if type(fiche) ~= "table" or not rang then return {} end
    local affichee = NS.base.FicheAffichee and NS.base.FicheAffichee()
    if fiche.cle and affichee ~= fiche and NS.base.AvecPersonnage then
        local ok, res = pcall(NS.base.AvecPersonnage, fiche.cle, PlansVisesDe, fiche, cle, rang, rangMax, liste, apprendreTout)
        return ok and res or {}
    end
    return PlansVisesDe(fiche, cle, rang, rangMax, liste, apprendreTout)
end
PlansVisesDe = function(fiche, cle, rang, rangMax, liste, apprendreTout)
    local e = Emplacements(fiche, cle)
    local vises = liste or recettes.RangsVises(fiche, cle)
    local k = table.concat({ tostring(fiche.cle), tostring(cle), tostring(rang), tostring(apprendreTout),
        table.concat(vises, ","), tostring(e.choix) }, ":")
    local m = memoPlans[k]
    local maintenant = NS.Appeler(_G.GetTime) or 0
    if m and maintenant - m.quand < 5 then return m.res end
    local res, gardes = {}, {}
    for _, vise in ipairs(vises) do
        if vise > rang then
            -- Un seul plan par rang vise, partout (fenetre, suivi, courrier,
            -- hotel des ventes) : il peut toujours passer par des recettes a
            -- apprendre, seulement d'origine sure, et seulement si besoin.
            local apprendre = true
            -- Un apercu du guide (liste donnee, recettes a apprendre) n'est
            -- jamais enregistre : garde le temps de la session seulement.
            local apercu = liste ~= nil and apprendreTout and true or false
            local t = Visees(fiche, cle)
            local cv = CleVisee(vise, apprendre)
            local V = apercu and apercus[tostring(fiche.cle) .. ":" .. tostring(cle) .. ":" .. cv .. ":" .. tostring(rang)] or t[cv]
            -- Le plafond du metier a monte (formateur) et le plan s'y arretait :
            -- le meme objectif continue, son plan est complete.
            if type(V) == "table" and tonumber(rangMax) and tonumber(V.rangMax) and rangMax > V.rangMax
                and (V.atteint or 0) < vise then
                V = nil
            end
            if type(V) ~= "table" or V.version ~= VERSION_VISEE or type(V.etapes) ~= "table" then
                V = Construire(fiche, cle, vise, apprendre, rang, rangMax, apercu)
                if V and apercu then apercus[tostring(fiche.cle) .. ":" .. tostring(cle) .. ":" .. cv .. ":" .. tostring(rang)] = V end
            end
            if V then
                gardes[cv] = true
                local plan = Etat(V, rang)
                local autresP = (not apercu) and Autre(fiche, cle, V, rang, rangMax) or nil
                table.insert(res, { vise = vise, de = rang, plan = plan, autres = autresP,
                    autre = autresP and autresP[1] and autresP[1].plan or nil })
            end
        end
    end
    -- Les plans d'un rang qui n'est plus vise s'effacent (vrais objectifs
    -- seulement, pas les apercus du guide).
    if not liste and not apprendreTout then
        local t = Visees(fiche, cle)
        for cv, V in pairs(t) do
            if type(V) ~= "table" or not gardes[cv] then t[cv] = nil end
        end
    end
    memoPlans[k] = { res = res, quand = maintenant }
    return res
end

-- Les fabrications reussies avancent les etapes ; le rang est relu a chaque
-- point gagne ; une recette apprise fait chercher un meilleur plan (propose).
do
    local f = CreateFrame("Frame")
    if not (f.RegisterUnitEvent and pcall(f.RegisterUnitEvent, f, "UNIT_SPELLCAST_SUCCEEDED", "player")) then
        pcall(f.RegisterEvent, f, "UNIT_SPELLCAST_SUCCEEDED")
    end
    for _, ev in ipairs({ "CHAT_MSG_SKILL", "NEW_RECIPE_LEARNED", "BAG_UPDATE_DELAYED",
        "PLAYERBANKSLOTS_CHANGED", "MAIL_INBOX_UPDATE", "SKILL_LINES_CHANGED", "TRADE_SKILL_LIST_UPDATE",
        "LEARNED_SPELL_IN_TAB", "PLAYER_LEVEL_UP" }) do
        pcall(f.RegisterEvent, f, ev)
    end
    f:SetScript("OnEvent", function(_, ev, unite, _, sort)
        if ev == "UNIT_SPELLCAST_SUCCEEDED" then
            if unite ~= "player" or not tonumber(sort) then return end
            local fiche = NS.base.Personnage and NS.base.Personnage()
            if type(fiche) ~= "table" or type(fiche.visees) ~= "table" then return end
            local compte = false
            for _, t in pairs(fiche.visees) do
                for _, V in pairs(type(t) == "table" and t or {}) do
                    if type(V) == "table" and type(V.etapes) == "table" then
                        -- La premiere etape de cette recette pas encore
                        -- remplie ; sinon la derniere (fabrications en plus).
                        local cible, derniere
                        for i, e in ipairs(V.etapes) do
                            if e.genre ~= "apprendre" and not V.finies[i] and tonumber(e.recette) == tonumber(sort) then
                                derniere = i
                                if not cible and (tonumber(V.faites[i]) or 0) < (e.fois or 0) then cible = i end
                            end
                        end
                        cible = cible or derniere
                        if cible then
                            V.faites[cible] = (tonumber(V.faites[cible]) or 0) + 1
                            compte = true
                        end
                    end
                end
            end
            if compte then recettes.OublierPlans() end
            return
        end
        if ev == "CHAT_MSG_SKILL" and recettes.ReleverNiveaux then pcall(recettes.ReleverNiveaux) end
        if ev == "NEW_RECIPE_LEARNED" then autresVus = {} recetteApprise = true end
        if ev == "NEW_RECIPE_LEARNED" or ev == "TRADE_SKILL_LIST_UPDATE" or ev == "LEARNED_SPELL_IN_TAB" then
            recettes.versionRecettes = recettes.versionRecettes + 1
        end
        recettes.OublierPlans()
        -- Le releve des sacs suit l'evenement de peu : on oublie encore apres.
        local apres = _G.C_Timer and _G.C_Timer.After
        if apres then apres(1, recettes.OublierPlans) end
    end)
end

-- Compatibilite : le plan fige d'un rang (pour les refus de la proposition).
function recettes.IdsDuPlan(plan)
    local ids = {}
    for _, etape in ipairs(plan and plan.etapes or {}) do
        local r = etape.recette
        local id = type(r) == "table" and r.id or r
        if id then ids[tostring(id)] = true end
    end
    return ids
end
function recettes.PlanFige(fiche, cle, vise)
    if type(fiche) ~= "table" then return nil end
    local t = Visees(fiche, cle)
    return t[CleVisee(vise, false)] or t[CleVisee(vise, true)]
end
-- Changer de plan (choix du joueur dans la proposition) : le nouveau est fige.
function recettes.FigerPlan(fiche, cle, vise, plan)
    if type(fiche) ~= "table" or type(plan) ~= "table" then return end
    local ancien = recettes.PlanFige(fiche, cle, vise)
    local apprendre = type(ancien) == "table" and ancien.apprendre or false
    local sien = type(fiche.metiers) == "table" and fiche.metiers[tostring(cle)] or {}
    Figer(fiche, cle, vise, apprendre, sien.rang or plan.depart or 0, sien.rangMax, plan)
    autresVus, autres = {}, {}
end
-- Refaire le plan d'un rang vise a partir d'aujourd'hui (sur demande).
function recettes.RefaireLePlan(fiche, cle, vise)
    if type(fiche) ~= "table" then return end
    local t = Visees(fiche, cle)
    for cv, V in pairs(t) do if type(V) == "table" and V.vise == vise then t[cv] = nil end end
    recettes.OublierPlans()
end

-- La signature d'un plan propose : ses recettes, triees.
function recettes.SignatureDuPlan(plan)
    local t = {}
    for id in pairs(recettes.IdsDuPlan(plan)) do table.insert(t, id) end
    table.sort(t)
    return table.concat(t, ",")
end

function recettes.BesoinsDesObjectifs(fiche)
    local besoins = {}
    fiche = fiche or (NS.base and NS.base.Personnage and NS.base.Personnage())
    if type(fiche) ~= "table" then return besoins end
    for _, cle in ipairs(recettes.MetiersVises(fiche)) do
        local sien = type(fiche.metiers) == "table" and fiche.metiers[tostring(cle)]
        if type(sien) == "table" and sien.rang then
            for _, seg in ipairs(recettes.PlansVises(fiche, cle, sien.rang, sien.rangMax)) do
                for objet, n in pairs(seg.plan.utilises or {}) do besoins[objet] = (besoins[objet] or 0) + n end
                for objet, n in pairs(seg.plan.achats or {}) do besoins[objet] = (besoins[objet] or 0) + n end
            end
        end
    end
    return besoins
end

-- Les points qu'une recette peut encore faire gagner a partir d'un rang :
-- surs (orange), probables (jaune), peu probables (vert). Depuis le rang
-- requis si on ne l'a pas encore atteint. nil si ses couleurs sont inconnues.
function recettes.PointsPossibles(recette, rang)
    local n = recettes.Niveaux(recette)
    if not (n and n.orange and n.jaune and n.gris) then return nil end
    local vert = n.vert or math.floor((n.jaune + n.gris) / 2)
    local depart = math.max(tonumber(rang) or 0, n.orange)
    return {
        surs = math.max(0, n.jaune - depart),
        probables = math.max(0, vert - math.max(depart, n.jaune)),
        peu = math.max(0, n.gris - math.max(depart, vert)),
    }
end

-- D'ou vient une recette pas apprise, pour la page Mes recettes :
-- { genre = "formateur" | "caisses" | "vendeur" | "quete" | "butin" | "enMain"
--   | "autre", lignes = { textes complets }, apprenable = vrai si on peut
--   l'apprendre maintenant, rangRequis }.
-- Apprenable : rang du metier atteint, et une source ou l'on va l'apprendre
-- (formateur, vendeur, quete, patron du camp achetable, plan deja en main).
-- Un butin n'est jamais « apprenable » : il faut d'abord le trouver.
local function Court(texte)
    if type(texte) ~= "string" then return nil end
    local apres = texte:match(":%s*(.+)$") or texte
    apres = apres:gsub("%s*%b()%s*$", "")
    return apres
end
function recettes.Origine(recette)
    local res = recettes.OrigineBrute(recette)
    if not res.court then res.court = Court(res.lignes[1]) end
    return res
end
function recettes.OrigineBrute(recette)
    local L = NS.L
    local res = { genre = "autre", lignes = {}, apprenable = false }
    if type(recette) ~= "table" then return res end
    local ligne = recettes.MetierDe(recette)
    local fiche = NS.base and NS.base.FicheAffichee and NS.base.FicheAffichee()
    local sien = type(fiche) == "table" and type(fiche.metiers) == "table" and fiche.metiers[tostring(ligne)] or {}
    local rang = tonumber(sien.rang) or 0
    res.rangRequis = recettes.RangRequis(recette)
    local rangOk = (res.rangRequis or 0) <= rang

    if recettes.EnMain(recette) then
        res.genre = "enMain"
        res.apprenable = rangOk
        table.insert(res.lignes, L.ORIGIN_IN_HAND)
        return res
    end

    -- Patron du camp : achete avec la faveur marchande des caisses.
    local C = NS.commerce
    local objet = C and C.PatronDeRecette and select(2, pcall(C.PatronDeRecette, recette))
    if objet and type(fiche) == "table" then
        res.genre = "caisses"
        local okP, liste = pcall(C.Patrons, fiche, tonumber(ligne))
        local e
        for _, x in ipairs(okP and liste or {}) do if x.objet == objet then e = x break end end
        local okV, chez = pcall(C.TexteVendeur, recette)
        table.insert(res.lignes, string.format(L.ORIGIN_CRATES, okV and chez or "?"))
        if e then
            if e.prix then
                table.insert(res.lignes, string.format(e.estime and L.ORIGIN_CRATES_PRICE_EST or L.ORIGIN_CRATES_PRICE, e.prix))
                res.court = string.format(L.ORIGIN_CRATES_SHORT, e.prix)
            end
            if (e.palier or 4) > 4 then table.insert(res.lignes, string.format(L.ORIGIN_CRATES_REP, C.NomDuPalier(e.palier))) end
            if (e.rang or 0) > 0 then res.rangRequis = math.max(res.rangRequis or 0, e.rang) end
            res.apprenable = e.etat == "achetable"
        end
        return res
    end

    local nature, lignes = recettes.CommentApprendre(recette)
    if nature == "RECIPES_HOW_TRAINER" then
        res.genre = "formateur"
        res.apprenable = rangOk
        local okF, maitres = pcall(NS.avisRang and NS.avisRang.FormateursPour or function() return {} end, recette)
        for k, m in ipairs(okF and maitres or {}) do
            if k > 4 then break end
            if k == 1 then res.court = m.nom end
            table.insert(res.lignes, string.format(L.ORIGIN_TRAINER, m.nom, m.zone or "?"))
        end
        if #res.lignes == 0 then table.insert(res.lignes, L.ORIGIN_TRAINER_ANY) end
        return res
    end
    if nature == "RECIPES_HOW_VENDOR" then res.genre = "vendeur" res.apprenable = rangOk
    elseif nature == "RECIPES_HOW_QUEST" then res.genre = "quete" res.apprenable = rangOk
    elseif nature == "RECIPES_HOW_DROP" then res.genre = "butin" end
    for _, t in ipairs(lignes or {}) do table.insert(res.lignes, t) end
    if #res.lignes == 0 then table.insert(res.lignes, L.RECIPES_HOW_UNKNOWN) end
    return res
end

-- `apprendre` : le parcours peut passer par des recettes pas encore apprises
-- (chez le formateur, un vendeur, une quete), des que le rang requis est
-- atteint en chemin. Jamais celles qui ne tombent que sur des monstres.
local APPRENABLES = { RECIPES_HOW_TRAINER = true, RECIPES_HOW_VENDOR = true, RECIPES_HOW_QUEST = true }
-- stockDeChoix : le stock tel qu'il etait quand le plan a ete choisi (fige).
-- Il decide seul quelles recettes passent en premier (ce qu'on avait deja) ;
-- le stock du moment ne fait que reduire ce qui manque. Sans lui, chaque
-- achat changeait le plan et le besoin grandissait (8 sur 11, puis 11 sur 14).
-- options.sansVoyage : seulement les recettes connues, en main, du camp ou
-- du formateur (aucune recette a aller chercher chez un marchand ou par une
-- quete). Sans cette option, une telle recette compte le voyage comme un vrai
-- cout : VOYAGE composants de plus a reunir, tant qu'elle n'est pas apprise.
local VOYAGE = 12
function recettes.Progression(ligneDeMetier, rangDepart, rangMax, objectif, dejaPris, apprendre, limite, stockDeChoix, options)
    options = options or {}
    local resultat = { depart = rangDepart, atteint = rangDepart, etapes = {}, achats = {}, manques = {},
        estime = false, arret = nil, aApprendre = {}, voyages = 0 }
    local voyage = {}
    if not ligneDeMetier or not rangDepart then resultat.arret = "inconnu" return resultat end

    local candidates, apprise, requis, enMain = {}, {}, {}, {}
    -- Les patrons du camp (commerce des caisses), achetes avec la faveur
    -- marchande : toujours dans le plan des que la reputation et le niveau
    -- du personnage les permettent, meme sans « apprendre » (les caisses
    -- rapportent la faveur). Le rang requis est celui du patron.
    local duCamp = {}
    if NS.commerce and NS.commerce.Patrons and NS.base and NS.base.Personnage then
        local fiche = NS.base.Personnage()
        local niveau = tonumber(NS.Appeler(UnitLevel, "player")) or 0
        if type(fiche) == "table" then
            local okP, liste = pcall(NS.commerce.Patrons, fiche, tonumber(ligneDeMetier))
            for _, e in ipairs(okP and liste or {}) do
                if e.recette and (e.etat == "achetable" or e.etat == "rang" or e.etat == "faveur")
                    and (tonumber(e.niveau) or 0) <= niveau then
                    duCamp[tostring(e.recette)] = e
                end
            end
        end
    end
    for _, recette in ipairs((recettes.Pour(ligneDeMetier))) do
        -- `limite` : seulement les recettes du plan deja choisi (plan fige).
        if type(recette.composants) == "table" and #recette.composants > 0 and recettes.FinDuOrange(recette)
            and (not limite or limite[tostring(recette.id)]) then
            if recettes.EstApprise(recette.id) then
                apprise[recette.id] = true
                table.insert(candidates, recette)
            elseif recettes.EnMain(recette) then
                -- Le plan est deja en main (sacs, banque, courrier, autre
                -- personnage) : la recette s'apprend tout de suite, quelle
                -- que soit sa source, des que son rang est atteint.
                requis[recette.id] = recettes.RangRequis(recette) or rangDepart
                enMain[recette.id] = true
                table.insert(candidates, recette)
            elseif duCamp[tostring(recette.id)] then
                local e = duCamp[tostring(recette.id)]
                requis[recette.id] = math.max(tonumber(e.rang) or 0, recettes.RangRequis(recette) or 0)
                table.insert(candidates, recette)
            elseif apprendre then
                local rangR = recettes.RangRequis(recette)
                local nature = rangR and recettes.CommentApprendre and recettes.CommentApprendre(recette)
                if rangR and APPRENABLES[nature or ""]
                    and not (options.sansVoyage and nature ~= "RECIPES_HOW_TRAINER") then
                    requis[recette.id] = rangR
                    if nature ~= "RECIPES_HOW_TRAINER" then voyage[recette.id] = true end
                    table.insert(candidates, recette)
                end
            end
        end
    end

    local stock = {}
    local function Stock(objet)
        if stock[objet] == nil then
            stock[objet] = math.max(0, (NS.inventaire.TotalPossede(objet) or 0) - (dejaPris and dejaPris[objet] or 0))
        end
        return stock[objet]
    end

    -- Composants qu'on fabrique soi-meme (le silex a aiguiser brut, fait de
    -- pierre brute) : une recette apprise qui les produit. Ce qui en manque se
    -- fabrique d'abord, avec ses propres composants.
    resultat.intermediaires = {}
    -- Ce que le plan prend dans le stock du compte, objet par objet : le
    -- guide dit ensuite ce qu'il faut aller chercher en banque ou ailleurs.
    resultat.utilises = {}
    local function Utiliser(objet, n)
        if n > 0 then resultat.utilises[objet] = (resultat.utilises[objet] or 0) + n end
    end
    local producteurs = {}
    for _, r in pairs(Catalogue() or {}) do
        if type(r) == "table" and r.objetProduit and type(r.composants) == "table" and #r.composants > 0
            and recettes.EstApprise(r.id) then
            producteurs[r.objetProduit] = producteurs[r.objetProduit] or r
        end
    end
    -- Combien de cet objet on peut encore fabriquer avec le stock.
    local function Fabricables(objet)
        local r = producteurs[objet]
        if not r then return 0 end
        local n
        for _, c in ipairs(r.composants) do
            if not recettes.EstVenduPartout(c.objet) and c.objet ~= objet then
                local k = math.floor(Stock(c.objet) / math.max(1, c.quantite))
                n = n and math.min(n, k) or k
            end
        end
        return (n or 0) * math.max(1, tonumber(r.quantiteMin) or 1)
    end
    local function Disponible(objet) return Stock(objet) + Fabricables(objet) end
    -- Le stock qui decide du choix des recettes.
    local stockC = {}
    local function StockC(objet)
        if not stockDeChoix then return Stock(objet) end
        if stockC[objet] == nil then
            stockC[objet] = math.max(0, (tonumber(stockDeChoix[objet]) or 0) - (dejaPris and dejaPris[objet] or 0))
        end
        return stockC[objet]
    end
    local function DisponibleChoix(objet)
        if not stockDeChoix then return Disponible(objet) end
        local r = producteurs[objet]
        local n
        if r then
            for _, c in ipairs(r.composants) do
                if not recettes.EstVenduPartout(c.objet) and c.objet ~= objet then
                    local k = math.floor(StockC(c.objet) / math.max(1, c.quantite))
                    n = n and math.min(n, k) or k
                end
            end
        end
        return StockC(objet) + (n or 0) * math.max(1, tonumber(r and r.quantiteMin) or 1)
    end
    local function PrendreChoix(objet, quantite)
        if stockDeChoix then stockC[objet] = math.max(0, StockC(objet) - quantite) end
    end
    -- Prend `quantite` d'un composant : le stock d'abord, puis ce qu'on
    -- fabrique, puis le reste manque.
    local function Prendre(objet, quantite, profondeur)
        profondeur = profondeur or 0
        local dispo = Stock(objet)
        local pris = math.min(dispo, quantite)
        stock[objet] = dispo - pris
        Utiliser(objet, pris)
        local reste = quantite - pris
        local r = producteurs[objet]
        if reste > 0 and r and profondeur < 5 then
            local parFois = math.max(1, tonumber(r.quantiteMin) or 1)
            local fois = math.ceil(reste / parFois)
            resultat.intermediaires[objet] = (resultat.intermediaires[objet] or 0) + fois
            -- Plus c'est profond, plus ca se fabrique tot (barre de cuivre avant bronze).
            resultat.profondeurs = resultat.profondeurs or {}
            resultat.profondeurs[objet] = math.max(resultat.profondeurs[objet] or 0, profondeur)
            for _, c in ipairs(r.composants) do
                local besoin = c.quantite * fois
                if recettes.EstVenduPartout(c.objet) then
                    resultat.achats[c.objet] = (resultat.achats[c.objet] or 0) + besoin
                elseif c.objet ~= objet then
                    -- Un composant qu'on fabrique aussi (barre de cuivre pour la
                    -- barre de bronze) : on remonte jusqu'a ce qui se recolte
                    -- (le minerai), au lieu de demander la barre a la recolte.
                    Prendre(c.objet, besoin, profondeur + 1)
                end
            end
            return
        end
        if reste > 0 then resultat.manques[objet] = (resultat.manques[objet] or 0) + reste end
    end

    -- Une fabrication a la fois. Les recettes oranges donnent un point sur ;
    -- les jaunes, un point probable (la chance du jeu, comptee en moyenne).
    local plafond = objectif and math.min(objectif, rangMax or objectif) or (rangMax or 9999)
    local progres, pas = rangDepart, 0
    -- 1. Une fabrication a la fois, la moins couteuse par point (voir plus bas).
    local derniere
    local choix = {}
    local apprise0 = {}
    for id in pairs(apprise) do apprise0[id] = true end
    resultat.pointsSurs, resultat.pointsProbables = 0, 0
    while math.floor(progres) < plafond and pas < PAS_MAX do
        pas = pas + 1
        local rang = math.floor(progres)
        local meilleur, meilleurScore, meilleureChance
        for _, recette in ipairs(candidates) do
            local chance = recettes.ChanceDePoint(recette, rang)
            -- Pas encore apprise : seulement une fois le rang requis atteint.
            if not apprise[recette.id] and (requis[recette.id] or 9999) > rang then chance = 0 end
            if chance >= CHANCE_MINIMUM then
                local recolte, manque = 0, 0
                for _, comp in ipairs(recette.composants) do
                    if not recettes.EstVenduPartout(comp.objet) then
                        recolte = recolte + comp.quantite
                        -- Une unite hors de portee (metier trop bas, zones trop
                        -- hautes) compte bien plus qu'une a recolter tout pres.
                        local N = NS.noeudsJeu
                        local cout = N and N.CoutDUneUnite and N.CoutDUneUnite(comp.objet) or 1
                        manque = manque + math.max(0, comp.quantite - DisponibleChoix(comp.objet)) * cout
                    end
                end
                -- Une recette a aller chercher (marchand, quete) : le voyage
                -- compte comme des composants a reunir, tant qu'elle n'est pas
                -- apprise. Une recette du formateur passe donc devant, sauf si
                -- l'autre fait vraiment gagner beaucoup.
                if objectif or manque == 0 then
                    -- Le cout d'un point : ce qu'il reste a reunir pour une
                    -- fabrication (chaque unite pesee : 0 dans les sacs, 1 a
                    -- recolter tout pres, plus a l'hotel des ventes, beaucoup
                    -- hors de portee), plus l'apprentissage, divise par la
                    -- chance du point. Ce qu'on a deja passe donc devant tout
                    -- (meme une recette jaune), puis ce qui se recolte a portee.
                    -- A cout egal : la recette qui use le moins de composants
                    -- par point, puis la plus sure.
                    local apprentissage = 0
                    if not apprise[recette.id] then apprentissage = voyage[recette.id] and VOYAGE or 1 end
                    local score = (manque + apprentissage) / chance + 0.01 * recolte / chance + 0.001 * (1 - chance)
                    if not meilleurScore or score < meilleurScore then
                        meilleur, meilleurScore, meilleureChance = recette, score, chance
                    end
                end
            end
        end
        if not meilleur then
            resultat.arret = (#candidates == 0) and "aucuneRecette" or "plusRien"
            break
        end
        -- Le choix est retenu ; les composants pris servent aux choix suivants.
        apprise[meilleur.id] = true
        for _, comp in ipairs(meilleur.composants) do
            if not recettes.EstVenduPartout(comp.objet) then
                Prendre(comp.objet, comp.quantite)
                PrendreChoix(comp.objet, comp.quantite)
            end
        end
        local rangAvant = math.floor(progres)
        progres = progres + (meilleur.points or 1) * meilleureChance
        if rangMax then progres = math.min(progres, rangMax) end
        local gagne = math.floor(progres) - rangAvant
        if derniere and derniere.recette == meilleur then
            derniere.points = derniere.points + gagne
        else
            derniere = { recette = meilleur, points = gagne }
            table.insert(choix, derniere)
        end
    end
    local atteint = math.floor(progres)

    -- 2. Une recette = une seule etape. Une recette coupee en deux par une
    --    autre (œil de chat, defense, puis encore œil de chat) est regroupee :
    --    la premiere partie rejoint la seconde, ou l'inverse, si la recette
    --    garde au moins une chance sur deux a chaque rang (et son rang requis).
    local function Valide(liste)
        local rang = rangDepart
        for _, seg in ipairs(liste) do
            if seg.points > 0 then
                local r = seg.recette
                if not apprise0[r.id] and (requis[r.id] or 0) > rang then return false end
                for k = rang, rang + seg.points - 1 do
                    if recettes.ChanceDePoint(r, k) < CHANCE_MINIMUM then return false end
                end
                rang = rang + seg.points
            end
        end
        return true
    end
    local function Fabrications(r, de, points)
        local p, n, variance = de, 0, 0
        local garde = 0
        while math.floor(p) < de + points and garde < 2000 do
            garde = garde + 1
            local c = recettes.ChanceDePoint(r, math.floor(p))
            if c <= 0 then c = CHANCE_MINIMUM end
            p = p + (r.points or 1) * c
            n = n + 1
            if c < 1 then variance = variance + (1 - c) / c end
        end
        return n, variance
    end
    local function Total(liste)
        local rang, n = rangDepart, 0
        for _, seg in ipairs(liste) do n = n + Fabrications(seg.recette, rang, seg.points) rang = rang + seg.points end
        return n
    end
    local change = true
    local tours = 0
    while change and tours < 50 do
        change, tours = false, tours + 1
        for i = 1, #choix do
            for k = i + 2, #choix do
                if choix[i].recette == choix[k].recette then
                    local options = {}
                    -- La premiere partie rejoint la seconde.
                    local a = {}
                    for j, seg in ipairs(choix) do
                        if j == k then table.insert(a, { recette = seg.recette, points = seg.points + choix[i].points })
                        elseif j ~= i then table.insert(a, seg) end
                    end
                    if Valide(a) then table.insert(options, a) end
                    -- La seconde rejoint la premiere.
                    local b = {}
                    for j, seg in ipairs(choix) do
                        if j == i then table.insert(b, { recette = seg.recette, points = seg.points + choix[k].points })
                        elseif j ~= k then table.insert(b, seg) end
                    end
                    if Valide(b) then table.insert(options, b) end
                    if #options > 0 then
                        table.sort(options, function(x, y) return Total(x) < Total(y) end)
                        choix = options[1]
                        -- Deux voisines de la meme recette se rejoignent.
                        local fondu = {}
                        for _, seg in ipairs(choix) do
                            local d = fondu[#fondu]
                            if d and d.recette == seg.recette then d.points = d.points + seg.points
                            else table.insert(fondu, { recette = seg.recette, points = seg.points }) end
                        end
                        choix = fondu
                        change = true
                        break
                    end
                end
            end
            if change then break end
        end
    end

    -- 3. Les etapes : apprendre juste avant le premier usage, puis fabriquer.
    --    Une etape jaune prevoit assez de fabrications pour atteindre son rang
    --    19 fois sur 20, pas seulement en moyenne.
    local rang = rangDepart
    local encoreSur = true
    resultat.rangSur = rangDepart
    for _, seg in ipairs(choix) do
        local r = seg.recette
        if seg.points > 0 or #choix == 1 then
            if not apprise0[r.id] then
                local etapeA = { apprendre = true, recette = r, fois = 0, de = rang, a = rang, rangRequis = requis[r.id],
                    enMain = enMain[r.id] or nil, voyage = voyage[r.id] or nil }
                if voyage[r.id] then resultat.voyages = resultat.voyages + 1 end
                table.insert(resultat.etapes, etapeA)
                table.insert(resultat.aApprendre, etapeA)
                apprise0[r.id] = true
            end
            local n, variance = Fabrications(r, rang, seg.points)
            local probable = variance > 0
            local e = { recette = r, fois = n, de = rang, a = rang + seg.points, probable = probable, variance = variance }
            if probable then
                encoreSur = false
                resultat.pointsProbables = resultat.pointsProbables + seg.points
                if objectif then
                    e.moyenne = n
                    e.fois = math.ceil(n + 1.645 * math.sqrt(variance))
                    resultat.probable = true
                end
            else
                resultat.pointsSurs = resultat.pointsSurs + seg.points
            end
            if encoreSur then resultat.rangSur = e.a end
            if not (r.jauneMin and r.jauneMax) and not recettes.Niveaux(r) then resultat.estime = true end
            table.insert(resultat.etapes, e)
            rang = e.a
        end
    end

    -- 4. Les composants, recomptes sur les etapes finales : ce qui est pris
    --    dans le stock, ce qui se fabrique avant, ce qui s'achete, ce qui manque.
    stock = {}
    resultat.utilises, resultat.manques, resultat.achats, resultat.intermediaires, resultat.profondeurs = {}, {}, {}, {}, {}
    for _, e in ipairs(resultat.etapes) do
        if not e.apprendre then
            for _, comp in ipairs(e.recette.composants) do
                local n = comp.quantite * e.fois
                if recettes.EstVenduPartout(comp.objet) then
                    resultat.achats[comp.objet] = (resultat.achats[comp.objet] or 0) + n
                else
                    Prendre(comp.objet, n)
                end
            end
        end
    end
    if atteint >= plafond and not resultat.arret then
        resultat.arret = (rangMax and atteint >= rangMax and (not objectif or objectif > rangMax)) and "plafond" or "objectif"
    end
    resultat.atteint = math.max(rang, rangDepart)
    return resultat
end


-- ===========================================================================
-- Fabriquer depuis CraftCore
-- ===========================================================================
--
-- Le jeu ne fabrique que pour le metier ouvert, sur le personnage connecte,
-- et seulement sur un vrai clic (souris ou manette). Donc :
--   metier deja ouvert : on lance la fabrication tout de suite ;
--   sinon : on demande au jeu de l'ouvrir, et on le dit ; le clic suivant
--   fabrique (le premier clic a servi a ouvrir, le jeu n'en accepte qu'un).
-- Les conditions restent celles du jeu (feu de camp, enclume, composants
-- dans les sacs) : s'il refuse, c'est son propre message qui s'affiche.
-- Chaque essai est note dans la decouverte, pour verifier ce que le client
-- accepte reellement.

local function MetierOuvert()
    local j = NS.jeu
    if not j.infoMetierDeBase then return nil end
    local info = NS.Appeler(j.infoMetierDeBase)
    if type(info) ~= "table" then return nil end
    local ligne = tonumber(info.professionID) or tonumber(info.skillLineID) or tonumber(info.parentProfessionID)
    return (ligne and ligne > 0) and ligne or nil
end

local function FenetreDuJeuVisible()
    for _, nom in ipairs({ "ProfessionsFrame", "TradeSkillFrame" }) do
        local f = _G[nom]
        if f and f.IsShown and f:IsShown() then return nom end
    end
    return nil
end

local function Noter(essai)
    local dec = NS.base.Decouverte and NS.base.Decouverte()
    if not dec then return end
    dec.essaisFabrication = dec.essaisFabrication or {}
    table.insert(dec.essaisFabrication, essai)
    while #dec.essaisFabrication > 10 do table.remove(dec.essaisFabrication, 1) end
end

-- Rend "fabrique", "ouverture", "impossible" ou "refus", et un detail.
-- Le metier de la recette est-il deja ouvert ? Alors un clic sur le bouton
-- lance la fabrication (sinon, le premier clic ouvre le metier).
function recettes.PretALancer(recette)
    local ligne = recettes.MetierDe and recettes.MetierDe(recette)
    return ligne ~= nil and MetierOuvert() == ligne
end

function recettes.Fabriquer(recette, nombre)
    local j = NS.jeu
    nombre = math.max(1, tonumber(nombre) or 1)
    local ligne = recettes.MetierDe and recettes.MetierDe(recette)
    local essai = { quand = NS.Horodatage(), recette = recette and recette.id, metier = ligne, nombre = nombre,
        fabriquerExiste = j.fabriquer ~= nil, ouvrirExiste = j.ouvrirMetier ~= nil,
        ouvertAvant = MetierOuvert(), fenetreAvant = FenetreDuJeuVisible() }
    -- Enchantement (aucun objet fabrique) : le metier s'ouvre comme pour le
    -- reste, puis l'objet a enchanter se choisit (voir Actions, Enchanter).
    if not recette or not j.fabriquer then
        essai.resultat = "impossible"
        Noter(essai)
        return "impossible"
    end
    if essai.ouvertAvant ~= ligne then
        if not j.ouvrirMetier or not ligne then
            essai.resultat = "impossible"
            Noter(essai)
            return "impossible"
        end
        local ok, souci = pcall(j.ouvrirMetier, ligne)
        essai.ouverture = ok and "ok" or tostring(souci)
        essai.ouvertApres = MetierOuvert()
        essai.fenetreApres = FenetreDuJeuVisible()
        essai.resultat = "ouverture"
        Noter(essai)
        return "ouverture"
    end
    if not recette.objetProduit then
        if ligne ~= 333 then essai.resultat = "impossible" Noter(essai) return "impossible" end
        essai.resultat = "enchantement"
        Noter(essai)
        return "enchantement"
    end
    local ok, souci = pcall(j.fabriquer, tonumber(recette.id) or recette.id, nombre)
    essai.fabrication = ok and "ok" or tostring(souci)
    essai.resultat = ok and "fabrique" or "refus"
    Noter(essai)
    return essai.resultat, souci
end


-- ===========================================================================
-- Recette apprise, et actualisation de tous les metiers
-- ===========================================================================

-- Note une recette que le jeu vient d'annoncer comme apprise.
function recettes.NoterApprise(id)
    id = tonumber(id)
    if not id then return end
    local fiche = NS.base.Personnage()
    if fiche then
        fiche.recettesApprises = fiche.recettesApprises or {}
        fiche.recettesApprises[tostring(id)] = true
    end
    local catalogue = Catalogue()
    if catalogue and not catalogue[tostring(id)] and NS.jeu.infoRecette then
        local info = NS.Appeler(NS.jeu.infoRecette, id)
        if type(info) == "table" and info.name then
            local plan = NS.jeu.planRecette and NS.Appeler(NS.jeu.planRecette, id, false)
            Enregistrer(id, {
                nom = info.name,
                categorie = tonumber(info.categoryID),
                objetProduit = type(plan) == "table" and tonumber(plan.outputItemID) or nil,
                composants = LireComposants(plan),
                vueLe = NS.Horodatage(),
                origine = "apprise",
            })
        end
    end
end

-- Une recette apprise chez le formateur ou dans un livre : le jeu l'annonce
-- dans la discussion (« Vous avez appris comment creer un nouvel objet : X »).
-- Sur ce client, ni le grimoire ni NEW_RECIPE_LEARNED ne le disent toujours :
-- on la note aussitot, par son nom, sans attendre la fenetre du metier.
do
    local modele = _G.ERR_LEARN_RECIPE_S
    local motif = type(modele) == "string" and ("^" .. modele:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%%%s", "(.+)") .. "$") or nil
    local f = CreateFrame("Frame")
    if motif then f:RegisterEvent("CHAT_MSG_SYSTEM") end
    f:SetScript("OnEvent", function(_, _, message)
        if type(message) ~= "string" or (_G.issecretvalue and _G.issecretvalue(message)) then return end
        local nom = message:match(motif)
        if not nom then return end
        nom = nom:gsub("%.$", "")
        local ok, toutes = pcall(recettes.Toutes)
        local trouve = false
        for id, r in pairs(ok and type(toutes) == "table" and toutes or {}) do
            if type(r) == "table" and r.nom == nom then
                pcall(recettes.NoterApprise, id)
                trouve = true
            end
        end
        if trouve then
            if NS.ecran and NS.ecran.Actualiser then pcall(NS.ecran.Actualiser) end
            if NS.suivi and NS.suivi.Dessiner then pcall(NS.suivi.Dessiner) end
        end
    end)
end

-- Metiers de recolte : rien a fabriquer, inutile de les ouvrir.
local SANS_RECETTES = { [182] = true, [393] = true, [356] = true }

local actualisationEnCours = false

-- Relit un metier : l'ouvre, le relit, le referme. Appele depuis un vrai
-- clic (double clic sur son onglet) : le jeu n'accepte d'ouvrir un metier que
-- sur une action du joueur. Si la fenetre du metier etait deja ouverte, elle
-- reste ouverte. Rend false si ce n'est pas possible maintenant.
function recettes.ActualiserMetier(ligne, fin)
    local j = NS.jeu
    ligne = tonumber(ligne)
    if actualisationEnCours or not ligne or SANS_RECETTES[ligne] then return false end
    local enCombat = NS.Lecture("InCombatLockdown")
    if enCombat and enCombat() then return false end
    if not j.ouvrirMetier then return false end
    pcall(recettes.ReleverNiveaux)
    local dejaOuvert = MetierOuvert() == ligne
    if not dejaOuvert then
        local ok = pcall(j.ouvrirMetier, ligne)
        if not ok then return false end
    end
    actualisationEnCours = true
    local function Lire()
        pcall(recettes.Relever, "actualisation")
        if not dejaOuvert and j.fermerMetier then pcall(j.fermerMetier) end
        actualisationEnCours = false
        if fin then pcall(fin) end
    end
    local plusTard = NS.Lecture("C_Timer.After")
    if plusTard then NS.Appeler(plusTard, 1, Lire) else Lire() end
    return true
end


-- ===========================================================================
-- Palier de progression d'une recette, pour le personnage affiche
-- ===========================================================================
-- Meme regle partout (Recettes, Equipement) : orange point sur, jaune point
-- probable, vert peu probable, gris plus rien. Couleurs de difficulte du jeu.

recettes.COULEURS_PALIER = {
    sur = { 1, 0.5, 0.25 }, probable = { 1, 1, 0 }, peu = { 0.25, 0.75, 0.25 }, rien = { 0.5, 0.5, 0.5 },
}

function recettes.Palier(recette)
    if type(recette) ~= "table" or not recettes.FinDuOrange(recette) then return nil end
    local ligneMetier = recette.metier or recettes.MetierDe(recette)
    local fiche = NS.base.FicheAffichee()
    local sien = fiche and type(fiche.metiers) == "table" and ligneMetier and fiche.metiers[tostring(ligneMetier)]
    if not sien or not sien.rang then return nil end
    local chance = recettes.ChanceDePoint(recette, sien.rang)
    if chance >= 1 then return "sur" end
    if chance >= 0.5 then return "probable" end
    if chance > 0 then return "peu" end
    return "rien"
end

-- La coche du jeu teintee, a inserer dans un texte (legendes).
function recettes.CocheTexte(palier)
    local c = recettes.COULEURS_PALIER[palier] or recettes.COULEURS_PALIER.rien
    return string.format("|TInterface\\Buttons\\UI-CheckBox-Check:14:14:0:0:32:32:0:32:0:32:%d:%d:%d|t",
        math.floor(c[1] * 255), math.floor(c[2] * 255), math.floor(c[3] * 255))
end

-- Legende complete des paliers.
function recettes.LegendeDesPaliers()
    return string.format(NS.L.RECIPES_LEGEND, recettes.CocheTexte("sur"), recettes.CocheTexte("probable"),
        recettes.CocheTexte("peu"))
end


-- Pour le suivi des quetes de metiers (QuestCore) : les metiers du personnage
-- connecte et leur niveau, tels que CraftCore les a releves. Lecture seule.
-- { { ligne = identifiant du metier, nom, rang, rangMax } }.
_G.CraftCoreAPI = _G.CraftCoreAPI or {}
_G.CraftCoreAPI.MetiersDuPersonnage = function()
    local fiche = NS.base.Personnage()
    local liste = {}
    if not fiche or fiche.temporaire or type(fiche.metiers) ~= "table" then return liste end
    for cle, sien in pairs(fiche.metiers) do
        local ligne = tonumber(cle)
        if ligne and ligne > 0 and type(sien) == "table" and tonumber(sien.rang) then
            table.insert(liste, { ligne = ligne, nom = sien.nom, rang = tonumber(sien.rang), rangMax = tonumber(sien.rangMax) })
        end
    end
    return liste
end
