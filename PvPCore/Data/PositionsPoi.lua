local _, NS = ...

-- Les positions des points d'interet des champs de bataille, sur la carte
-- du jeu (0 a 1, repere de la carte uiMap), par identifiant de point
-- (areaPoiID rendu par C_AreaPoiInfo.GetAreaPOIForMap).
-- En champ de bataille, le client 12.x rend la position secrete
-- (position:GetXY() leve une erreur) : on prend alors celle-ci.
-- Source : fichiers du client Forever (wowf 1.60.1.71139), AreaPOI.db2
-- (position monde) converti par UiMapAssignment.db2 (rectangle monde de la
-- carte -> 0 a 1). Le Goulet des Chanteguerres (1460) n'a aucun point
-- d'interet dans ces fichiers (ses drapeaux ne sont pas des lieux).
-- L'icone, l'etat et le nom viennent toujours du jeu.

NS.positionsPoi = {
    -- Bassin Arathi (carte 1461, MapID 529)
    [1461] = {
        [1609] = { 0.3830, 0.2796 }, -- Ecuries
        [1610] = { 0.3831, 0.2791 }, -- Ecuries
        [1611] = { 0.3830, 0.2791 }, -- Ecuries
        [1612] = { 0.3830, 0.2791 }, -- Ecuries
        [1613] = { 0.3831, 0.2791 }, -- Ecuries
        [1614] = { 0.4816, 0.4436 }, -- Forge
        [1615] = { 0.4816, 0.4438 }, -- Forge
        [1616] = { 0.4817, 0.4436 }, -- Forge
        [1617] = { 0.4818, 0.4436 }, -- Forge
        [1618] = { 0.4814, 0.4438 }, -- Forge
        [1619] = { 0.3850, 0.5938 }, -- Scierie
        [1620] = { 0.3851, 0.5938 }, -- Scierie
        [1621] = { 0.3850, 0.5941 }, -- Scierie
        [1622] = { 0.3850, 0.5941 }, -- Scierie
        [1623] = { 0.3850, 0.5941 }, -- Scierie
        [1624] = { 0.5898, 0.2819 }, -- Mine d'or
        [1625] = { 0.5896, 0.2821 }, -- Mine d'or
        [1626] = { 0.5896, 0.2818 }, -- Mine d'or
        [1627] = { 0.5896, 0.2821 }, -- Mine d'or
        [1628] = { 0.5897, 0.2820 }, -- Mine d'or
        [1629] = { 0.5876, 0.5843 }, -- Ferme
        [1630] = { 0.5875, 0.5845 }, -- Ferme
        [1631] = { 0.5875, 0.5846 }, -- Ferme
        [1632] = { 0.5874, 0.5845 }, -- Ferme
        [1633] = { 0.5876, 0.5846 }, -- Ferme
    },
    -- Vallee d'Alterac (carte 1459, MapID 30)
    [1459] = {
        [1099] = { 0.4983, 0.1032 }, -- Mine de Gouffrefer
        [1100] = { 0.4894, 0.3836 }, -- Avant-poste de Gitepierre
        [1101] = { 0.4601, 0.5746 }, -- Garnison de Glace-sang
        [1102] = { 0.4665, 0.7194 }, -- Mine de Froide-dent
        [1103] = { 0.4735, 0.8688 }, -- Donjon Loup-de-Givre
        [1208] = { 0.4925, 0.1481 }, -- Cimetiere Foudrepique
        [1209] = { 0.4469, 0.4560 }, -- Cimetiere des neiges
        [1210] = { 0.4929, 0.7677 }, -- Cimetiere Loup-de-Givre
        [1249] = { 0.4394, 0.1819 }, -- Fortin sud de Dun Baldar
        [1250] = { 0.4506, 0.1477 }, -- Fortin nord de Dun Baldar
        [1251] = { 0.5053, 0.3073 }, -- Fortin de l'Aile de glace
        [1252] = { 0.4849, 0.5832 }, -- Tour de Glace-sang
        [1254] = { 0.5023, 0.6535 }, -- Tour de la halte
        [1255] = { 0.4925, 0.8453 }, -- Tour Loup-de-Givre orientale
        [1328] = { 0.4249, 0.1389 }, -- Dun Baldar
        [1347] = { 0.5275, 0.4409 }, -- Fortin de Gitepierre
        [1348] = { 0.4248, 0.1576 }, -- Poste de secours Foudrepique
        [1349] = { 0.5161, 0.5723 }, -- Cimetiere de Glace-sang
        [1350] = { 0.5184, 0.3609 }, -- Cimetiere de Gitepierre
        [1351] = { 0.4926, 0.8851 }, -- Hutte de guerison Loup-de-Givre
        [1352] = { 0.4528, 0.1442 }, -- Fortin nord de Dun Baldar
        [1353] = { 0.4527, 0.1441 }, -- Fortin nord de Dun Baldar
        [1354] = { 0.4527, 0.1441 }, -- Fortin nord de Dun Baldar
        [1355] = { 0.4412, 0.1867 }, -- Fortin sud de Dun Baldar
        [1356] = { 0.4412, 0.1867 }, -- Fortin sud de Dun Baldar
        [1357] = { 0.4412, 0.1868 }, -- Fortin sud de Dun Baldar
        [1358] = { 0.4660, 0.7199 }, -- Mine de Froide-dent
        [1359] = { 0.4659, 0.7200 }, -- Mine de Froide-dent
        [1362] = { 0.4927, 0.8448 }, -- Tour Loup-de-Givre orientale
        [1363] = { 0.4928, 0.8449 }, -- Tour Loup-de-Givre orientale
        [1364] = { 0.4929, 0.8449 }, -- Tour Loup-de-Givre orientale
        [1368] = { 0.4929, 0.7678 }, -- Cimetiere Loup-de-Givre
        [1369] = { 0.4929, 0.7678 }, -- Cimetiere Loup-de-Givre
        [1370] = { 0.4929, 0.7678 }, -- Cimetiere Loup-de-Givre
        [1371] = { 0.4925, 0.8851 }, -- Hutte de guerison Loup-de-Givre
        [1372] = { 0.4926, 0.8850 }, -- Hutte de guerison Loup-de-Givre
        [1373] = { 0.4926, 0.8851 }, -- Hutte de guerison Loup-de-Givre
        [1374] = { 0.5160, 0.5723 }, -- Cimetiere de Glace-sang
        [1375] = { 0.5160, 0.5723 }, -- Cimetiere de Glace-sang
        [1376] = { 0.5160, 0.5723 }, -- Cimetiere de Glace-sang
        [1377] = { 0.4844, 0.5826 }, -- Tour de Glace-sang
        [1378] = { 0.4844, 0.5825 }, -- Tour de Glace-sang
        [1379] = { 0.4844, 0.5826 }, -- Tour de Glace-sang
        [1380] = { 0.5072, 0.3102 }, -- Fortin de l'Aile de glace
        [1381] = { 0.5072, 0.3103 }, -- Fortin de l'Aile de glace
        [1382] = { 0.5072, 0.3102 }, -- Fortin de l'Aile de glace
        [1383] = { 0.4982, 0.1004 }, -- Mine de Gouffrefer
        [1384] = { 0.4983, 0.1005 }, -- Mine de Gouffrefer
        [1386] = { 0.4469, 0.4561 }, -- Cimetiere des neiges
        [1387] = { 0.4469, 0.4561 }, -- Cimetiere des neiges
        [1388] = { 0.4469, 0.4561 }, -- Cimetiere des neiges
        [1389] = { 0.5275, 0.4409 }, -- Fortin de Gitepierre
        [1390] = { 0.5275, 0.4409 }, -- Fortin de Gitepierre
        [1391] = { 0.5275, 0.4410 }, -- Fortin de Gitepierre
        [1392] = { 0.5184, 0.3609 }, -- Cimetiere de Gitepierre
        [1393] = { 0.5184, 0.3609 }, -- Cimetiere de Gitepierre
        [1394] = { 0.5184, 0.3609 }, -- Cimetiere de Gitepierre
        [1395] = { 0.4245, 0.1571 }, -- Poste de secours Foudrepique
        [1396] = { 0.4246, 0.1573 }, -- Poste de secours Foudrepique
        [1397] = { 0.4246, 0.1574 }, -- Poste de secours Foudrepique
        [1398] = { 0.4925, 0.1482 }, -- Cimetiere Foudrepique
        [1399] = { 0.4925, 0.1482 }, -- Cimetiere Foudrepique
        [1400] = { 0.4924, 0.1483 }, -- Cimetiere Foudrepique
        [1405] = { 0.5025, 0.6530 }, -- Tour de la halte
        [1406] = { 0.5025, 0.6529 }, -- Tour de la halte
        [1407] = { 0.5025, 0.6530 }, -- Tour de la halte
        [1527] = { 0.4833, 0.8437 }, -- Tour Loup-de-Givre occidentale
        [1528] = { 0.4833, 0.8437 }, -- Tour Loup-de-Givre occidentale
        [1529] = { 0.4832, 0.8437 }, -- Tour Loup-de-Givre occidentale
        [1530] = { 0.4833, 0.8437 }, -- Tour Loup-de-Givre occidentale
        [1568] = { 0.5279, 0.8926 }, -- Caverne des Follepattes
        [1569] = { 0.4059, 0.2865 }, -- Caverne de l'Aile de glace
        [1682] = { 0.4470, 0.4561 }, -- Cimetiere des neiges
    },
}

-- La position d'un point : celle du jeu si elle est lisible, sinon la table.
-- Lecture seule ; jamais d'erreur (pcall), jamais de valeur secrete rendue.
local function Lisible(v)
    if _G.issecretvalue and _G.issecretvalue(v) then return nil end
    return tonumber(v)
end
function NS.PositionPoi(carte, id, poi)
    if type(poi) == "table" and type(poi.position) == "table" then
        local pos = poi.position
        local ok, x, y = pcall(function() if pos.GetXY then return pos:GetXY() end return pos.x, pos.y end)
        x, y = ok and Lisible(x), ok and Lisible(y)
        if x and y and not (x == 0 and y == 0) then return x, y end
    end
    local t = NS.positionsPoi[tonumber(carte) or 0]
    local p = t and t[tonumber(id) or 0]
    if p then return p[1], p[2] end
    return nil
end
