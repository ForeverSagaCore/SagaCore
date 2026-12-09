local _, NS = ...

-- GuildCore : la guilde dans la suite. L'agenda de la guilde, les bivouacs (les membres par
-- tranche de niveau, les compagnons a votre niveau), les membres par grade
-- ou par bivouac, et le grade de chaque bivouac.
--   /guildcore (ou /bivouac)  la fenetre

local T = NS.T
local Suite = _G.CoreSuite
if Suite and Suite.Annoncer then Suite.Annoncer("GuildCore") end

local cadre = CreateFrame("Frame")
cadre:RegisterEvent("PLAYER_LOGIN")
cadre:SetScript("OnEvent", function()
    -- La fenetre s'inscrit d'elle-meme dans la suite (Suite.FenetreAPages).
    if NS.fenetre then pcall(NS.fenetre.Construire) end
    if NS.bivouacs then
        NS.bivouacs.Actualiser()
        if C_Timer and C_Timer.After then C_Timer.After(8, function() pcall(NS.bivouacs.Bonjour) if NS.agenda then pcall(NS.agenda.Demander) end if NS.espaces then pcall(NS.espaces.EnvoyerFiche) end end) end
    end
end)

SLASH_GUILDCORE1 = "/guildcore"
SLASH_GUILDCORE2 = "/bivouac"
SlashCmdList.GUILDCORE = function()
    if NS.fenetre and NS.fenetre.Ouvrir and NS.fenetre.Ouvrir() then return end
    NS.Dire(T("La fenêtre n'est pas encore prête.", "The window is not ready yet."))
end
