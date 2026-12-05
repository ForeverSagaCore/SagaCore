-- Le fichier du telephone. Son nom commence par 00 pour arriver en tete du
-- dossier SavedVariables, et il est court pour rester lisible sur iPhone :
--   SavedVariables/00_Saga.lua
-- CalendarCore y ecrit, a la deconnexion et a chaque /reload :
--   SagaCoreTelephoneDB = { instantane = {...}, agenda = {...} }
-- Cet add-on ne fait rien d'autre : il donne seulement son nom au fichier.
SagaCoreTelephoneDB = {}
