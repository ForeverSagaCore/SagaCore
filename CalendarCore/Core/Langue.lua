local _, NS = ...

-- Langue de CalendarCore : francais et anglais dans le code (T(fr, en)). La
-- langue est celle de la suite (reglages generaux), sinon celle du jeu.

local function Langue()
    local S = _G.CoreSuite
    if S and S.Langue then return S.Langue() end
    return (GetLocale and GetLocale()) or "enUS"
end

function NS.T(fr, en)
    local code = Langue()
    if code == "frFR" then return fr end
    if _G.CoreSuiteT then return _G.CoreSuiteT(fr, en, code) end
    return en or fr
end
