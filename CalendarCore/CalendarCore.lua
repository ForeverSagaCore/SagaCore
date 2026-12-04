local _, NS = ...

-- CalendarCore : demarrage, boite aux lettres, rappel du jour, export.
--   /agenda (ou /calendarcore)  la fenetre
--
-- La boite aux lettres : le fichier de l'add-on CalendarCoreInbox, que
-- l'app ou la page web reecrit avec le code SCAL1 de l'agenda. Le jeu le
-- relit a chaque /reload et a chaque connexion, meme lance : CalendarCore
-- fusionne le code dans l'agenda (un code deja recu ne refait rien).
-- L'ancienne boite (sa sauvegarde, ecrite jeu ferme) reste lue.

local T = NS.T
local A = NS.agenda

local function LireBoite()
    local code = _G.CalendarCoreInboxCode
    if type(code) == "string" and code ~= "" then
        local d = A.Base()
        if d.dernierCodeBoite ~= code then
            local ok, message = A.Importer(code)
            if ok then d.dernierCodeBoite = code end
            NS.Dire((ok and T("Agenda reçu : ", "Schedule received : ") or "") .. message)
        end
    end
    local boite = _G.CalendarCoreInboxDB
    if type(boite) ~= "table" or type(boite.code) ~= "string" or boite.code == "" then return end
    local ok, message = A.Importer(boite.code)
    _G.CalendarCoreInboxDB = {}
    NS.Dire((ok and T("Agenda reçu : ", "Schedule received : ") or "") .. message)
end

local function Rappel()
    if A.Reglages().rappel == false then return end
    local cle = NS.ClePersonnage()
    if not cle then return end
    local debut = A.DebutDuJour(NS.Appeler(time) or 0)
    local reste = {}
    for _, a in ipairs(A.Entre(debut, A.DebutDuJour(debut + 36 * 3600))) do
        if a.perso == cle and not a.faite then
            local titre = (a.detail and a.detail ~= "") and a.detail or NS.fenetre.NomDuType(a.type)
            table.insert(reste, date("%H:%M", a.date or 0) .. " " .. titre)
        end
    end
    if #reste > 0 then
        NS.Dire(T("Aujourd'hui : ", "Today : ") .. table.concat(reste, ", ") .. T(" (/agenda)", " (/agenda)"))
    end
end

local cadre = CreateFrame("Frame")
cadre:RegisterEvent("PLAYER_LOGIN")
cadre:RegisterEvent("PLAYER_LOGOUT")
cadre:SetScript("OnEvent", function(_, ev)
    if ev == "PLAYER_LOGIN" then
        A.Base()
        A.Oublier()
        if NS.fenetre then pcall(NS.fenetre.Construire) end
        local ok, souci = pcall(LireBoite)
        if not ok then NS.base.NoterIncident("boite", souci) end
        if C_Timer and C_Timer.After then C_Timer.After(6, function() pcall(Rappel) end) end
        -- Rechargee par « Mettre à jour l'app » : la fenetre se rouvre.
        local d = A.Base()
        if d.rouvrir then
            d.rouvrir = nil
            if C_Timer and C_Timer.After and NS.fenetre then
                C_Timer.After(0.5, function() pcall(NS.fenetre.Ouvrir) end)
            end
        end
    elseif ev == "PLAYER_LOGOUT" then
        NS.export.Ecrire()
    end
end)

SLASH_CALENDARCORE1 = "/agenda"
SLASH_CALENDARCORE2 = "/calendarcore"
SlashCmdList.CALENDARCORE = function()
    if NS.fenetre and NS.fenetre.Ouvrir and NS.fenetre.Ouvrir() then return end
    NS.Dire(T("La fenêtre n'est pas encore prête.", "The window is not ready yet."))
end
