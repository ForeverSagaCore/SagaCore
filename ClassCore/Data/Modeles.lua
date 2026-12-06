local _, NS = ...

-- Modeles de talents conseilles pour WoW Forever, d'apres les guides
-- publies pour Forever (sources ci-dessous). Deux formes :
--   code  : l'ordre des points (Warcraft Tavern). Une lettre change d'arbre
--           (A, B, C), chaque caractere suivant est un point dans la case de
--           la grille de l'arbre (4 colonnes, base 36 : 0 = rangee 1
--           colonne 1, 4 = rangee 2 colonne 1...).
--   rangs : les rangs finaux (wowforevertalent, talentsforever) : un chiffre
--           par talent de l'arbre, dans l'ordre du jeu (rangee puis
--           colonne), un arbre apres l'autre separes par "-". L'ordre des
--           points en est deduit (l'arbre principal d'abord, de haut en bas).
-- Un modele que l'arbre du jeu ne permet pas (talent change) n'est pas montre.
--
-- activite : "solo" (montee de niveau), "donjons" (donjons pendant la
-- montee), "jce" (raids et donjons au niveau 60), "jcj" (joueur contre
-- joueur). jusqua : niveau ou le modele s'arrete (modeles courts).
--
-- Sources : warcrafttavern.com/forever (guides de montee de niveau),
-- maxroll.gg, method.gg, icy-veins.com, wowhead.com (Forever), arbres
-- verifies sur timesaver.gg/tools/wow-forever/talent-calculator,
-- wowforevertalent.com/builds, talentsforever.com/hunter/builds,
-- timesaver.gg/guides/wow-forever (guides par specialisation et JcJ).

NS.MODELES = {
    HUNTER = {
        { activite = "solo", code = "A1111144222889aaeeeeehjjaammmmmpB222226666655555eeeee" },
        { activite = "solo", code = "B222226666655555eeeeed88ggiiimmpmmmA11111B99999000444b" },
        { activite = "solo", code = "C111115522299988dddddjggiimmmmmhhpB222226666655555edb" },
        { activite = "jce", code = "A11111442B2222266666dA22aaaaaeeeee9fjjhmmmmmpBee44499ee" },
        { activite = "jce", rangs = "5-3053552011523051-5" },
        { activite = "jce", rangs = "5-005005001-500230230250222151" },
        { activite = "jcj", rangs = "5-3453552011523151-" },
        -- Maitrise des betes JcJ 31/20/0 (timesaver.gg)
        -- https://timesaver.gg/guides/wow-forever/hunter/beast-mastery/pvp
        { activite = "jcj", rangs = "5320001505101251-00530520014-" },
        -- Survie JcJ 0/21/30 (timesaver.gg, meme build sur skill-capped.com)
        -- https://timesaver.gg/guides/wow-forever/hunter/survival/pvp
        { activite = "jcj", rangs = "-05500500014001-50302013104120215" },
    },
    MAGE = {
        { activite = "solo", code = "A1111177666b6699feeeC222A9hiiiiimmm4p4B1111122222b44444" },
        { activite = "solo", code = "C222B2222244444a8881e1111hhhbbmmmccpcA111117766666BfffA4" },
        { activite = "solo", code = "A1111177C1111122555a4444dfff4iihggmmmmmp2A66666CgB11111A9" },
        -- Arcanes niveau 60 donjons et raids 31/17/3 (Warcraft Tavern)
        -- https://www.warcrafttavern.com/forever/guides/arcane-mage/
        { activite = "jce", code = "A111117766666b4feee9h99iiiiimmmpC222B222221144444a11e1" },
        -- Feu niveau 60 18/31/2 (Warcraft Tavern)
        -- https://www.warcrafttavern.com/forever/guides/fire-mage/
        { activite = "jce", code = "B111112222244444a888ehhhcccmmmpfC22A111116666699977eee" },
        -- Givre/Arcanes niveau 60 18/2/31 (Warcraft Tavern)
        -- https://www.warcrafttavern.com/forever/guides/frost-mage/
        { activite = "jce", code = "C2221111155544444adfffhii888ccmpA111117766666999eeeB11" },
        -- Arcanes JcJ 32/16/3 (timesaver.gg)
        -- https://timesaver.gg/guides/wow-forever/mage/arcane/pvp
        { activite = "jcj", rangs = "050205203100311531-525000012001-003" },
        -- Feu JcJ 16/32/3 (timesaver.gg, meme points que le build raid)
        -- https://timesaver.gg/tools/wow-forever/talent-calculator/mage
        { activite = "jcj", rangs = "0502052001001-55500001230133031-003" },
        -- Givre JcJ 17/0/34 (timesaver.gg)
        -- https://timesaver.gg/tools/wow-forever/talent-calculator/mage
        { activite = "jcj", rangs = "203204220002--050530300121331241" },
    },
    DRUID = {
        { activite = "solo", code = "B1111144555a99bbedffchccjjkkkkkqpC22222A222227766B22222" },
        { activite = "solo", code = "C2222255544444aafaaabhhhgdddddeeepA2222266111a11C11111" },
        { activite = "donjons", rangs = "0000000000000000-5500010000000000000-0000000000000000", jusqua = 20 },
        { activite = "jce", rangs = "5532220115501351-00000000000000000000-5050000000000000" },
        { activite = "jcj", rangs = "3302213100521251-00000000000000000000-5053002022100000" },
        -- Equilibre montee de niveau 31/0/13, coeur de 44 points (timesaver.gg)
        -- https://timesaver.gg/guides/wow-forever/druid/balance
        { activite = "solo", rangs = "5532220115001301--5053" },
        -- Farouche hybride chat/ours 9/37/5 (Warcraft Tavern)
        -- https://www.warcrafttavern.com/forever/guides/feral-druid/
        { activite = "jce", code = "B111114455588899abbcccdeffhjjkkkkkpqC22222A222227766B77" },
        -- Restauration 13/0/38 (Warcraft Tavern)
        -- https://www.warcrafttavern.com/forever/guides/restoration-druid/
        { activite = "jce", code = "C222221111155544444aaaaabfeeehhhgmmmmmpA222226677444a" },
        -- Farouche JcJ 9/32/10 (timesaver.gg)
        -- https://timesaver.gg/guides/wow-forever/druid/feral/pvp
        { activite = "jcj", rangs = "050022-5023030212310112501-055" },
        -- Restauration JcJ 21/0/30 (timesaver.gg, meme build sur skill-capped.com)
        -- https://timesaver.gg/guides/wow-forever/druid/restoration/pvp
        { activite = "jcj", rangs = "4532220110001--505330010311305" },
    },
    SHAMAN = {
        { activite = "solo", code = "A222226667787111ccdddhiiigm" },
        { activite = "solo", code = "B1111155566a8887edddddiihhm" },
        { activite = "solo", code = "C1111144422a8882eccccicdddd" },
        -- Elementaire 35/5/11 (Warcraft Tavern)
        -- https://www.warcrafttavern.com/forever/guides/elemental-shaman/
        { activite = "jce", code = "A222226667787111ccfddhiiigmmmmmpC2222244466aAgB11111A11d" },
        -- Amelioration standard 12/35/4 (Warcraft Tavern)
        -- https://www.warcrafttavern.com/forever/guides/enhancement-shaman/
        { activite = "jce", code = "B1111155522a8882edffdiidddmhhmmpmmgA222224447787C2222B2" },
        -- Restauration 0/10/41 (Warcraft Tavern)
        -- https://www.warcrafttavern.com/forever/guides/restoration-shaman/
        { activite = "jce", code = "C2222244411a8881eddddidccccchhhpB11111C99911mmmmmB22222" },
        -- Elementaire JcJ 32/11/8 (timesaver.gg)
        -- https://timesaver.gg/guides/wow-forever/shaman/elemental/pvp
        { activite = "jcj", rangs = "5500331023001351-05500001-053" },
        -- Amelioration JcJ 11/35/5 (timesaver.gg, meme build sur skill-capped.com)
        -- https://timesaver.gg/tools/wow-forever/talent-calculator/shaman
        { activite = "jcj", rangs = "0505001-054030310051212251-05" },
        -- Restauration JcJ 0/17/34 (timesaver.gg)
        -- https://timesaver.gg/tools/wow-forever/talent-calculator/shaman
        { activite = "jcj", rangs = "-2552000100002-5330003315013151" },
    },
    ROGUE = {
        { activite = "solo", code = "A1122222777aa444eeeeehgggggmmmcpccccC22222AdB0002244466" },
        { activite = "solo", code = "A11B11000555669688bdeeffhggiiiiimmpmmmbfA22277722aa444" },
        { activite = "solo", code = "A11B11C2222266655aaa59d8881ih11cmmmmmpB000A22222777aa444" },
        { activite = "solo", code = "A11C0001155544aaa98d8877iffh2mm222p21A222227779B000AaaCcc", variante = "saignement" },
        -- Assassinat niveau 60 (Warcraft Tavern)
        -- https://www.warcrafttavern.com/forever/guides/assassination-rogue/
        { activite = "jce", code = "A222227774448aaaaa99eeeeeccccchmmmmmpB11000444C22B66A5B6A5" },
        -- Combat niveau 60, Expose Armor ameliore 16/35/0 (Warcraft Tavern)
        -- https://www.warcrafttavern.com/forever/guides/combat-rogue/
        { activite = "jce", code = "B1100066677bb885eefffhdggiiiiimmmmmpA2222277755aa444d" },
        -- Finesse niveau 60, Embuscade 11/8/32 (Warcraft Tavern)
        -- https://www.warcrafttavern.com/forever/guides/subtlety-rogue/
        { activite = "jce", code = "C22222555666111888daaaihccmmmmmp9B00011666A2222277755a" },
        -- Assassinat JcJ 31/19/1 (timesaver.gg)
        -- https://timesaver.gg/guides/wow-forever/rogue/assassination/pvp
        { activite = "jcj", rangs = "00530311231251031-32030302020103-001" },
        -- Combat JcJ 16/35/0 (timesaver.gg)
        -- https://timesaver.gg/guides/wow-forever/rogue/combat/pvp
        { activite = "jcj", rangs = "00530320201-3200132202012321551-" },
        -- Finesse JcJ 16/7/28 (timesaver.gg, meme build sur skill-capped.com)
        -- https://timesaver.gg/guides/wow-forever/rogue/subtlety/pvp
        { activite = "jcj", rangs = "30502021201-3200002-0232132313211211" },
    },
    WARLOCK = {
        { activite = "solo", rangs = "25522323035201351-0050020000000000000-0000000000000000" },
        { activite = "jce", rangs = "15522320035201351-2050003001000000000-0000000000000000" },
        { activite = "jce", rangs = "00000000000000000-0051203231220001351-2550305000000000" },
        { activite = "jcj", rangs = "02530013104211250-2050203221201001000-0000000000000000" },
        -- Demonologie montee de niveau 20/31/0 (Warcraft Tavern)
        -- https://www.warcrafttavern.com/forever/guides/warlock-leveling/
        { activite = "solo", code = "A001111122222666bbbccB233333666778889aaefffhiiimmmmmp" },
        -- Destruction montee de niveau 17/3/31 (Warcraft Tavern)
        -- https://www.warcrafttavern.com/forever/guides/warlock-leveling/
        { activite = "solo", code = "A001111122222abbbcB111C2222255566666999adddehiiimmmmmp" },
        -- Destruction raid, Sayaad 14/4/33 (Warcraft Tavern)
        -- https://www.warcrafttavern.com/forever/guides/destruction-warlock/
        { activite = "jce", code = "A0011111222abbbB3333C222225556666699999adddehiiimmmmmp" },
        -- Demonologie JcJ 20/31/0 (timesaver.gg)
        -- https://timesaver.gg/tools/wow-forever/talent-calculator/warlock
        { activite = "jcj", rangs = "0052030313021-0050233201201131151-" },
        -- Destruction JcJ 0/21/30 (timesaver.gg)
        -- https://timesaver.gg/tools/wow-forever/talent-calculator/warlock
        { activite = "jcj", rangs = "-0050203201221201-205005513310005" },
    },
    PRIEST = {
        { activite = "solo", rangs = "525035031333011001-00000000000000000-00552201000000000" },
        -- Discipline (Maxroll, timesaver.gg) 23/0/7, jusqu'au niveau 39
        { activite = "solo", rangs = "025012031330011100-00000000000000000-00502000000000000", jusqua = 39 },
        -- Ombre (Maxroll, timesaver.gg) 17/0/34
        { activite = "solo", rangs = "025003031030000000-00000000000000000-40502201251312051" },
        -- Discipline soins (Maxroll, timesaver.gg) 36/15/0
        { activite = "donjons", rangs = "525012031330011531-32505000000000000-00000000000000000" },
        -- Sacre (Icy Veins, timesaver.gg) 14/32/5
        { activite = "donjons", rangs = "023005001030000000-33205101032021531-00502000000000000" },
        { activite = "donjons", rangs = "005203000100000000-00000000000000000-00000000000000000", jusqua = 20 },
        -- Sacre montee de niveau 14/32/5 (timesaver.gg)
        -- https://timesaver.gg/guides/wow-forever/priest/holy
        { activite = "solo", rangs = "02300500103-33205101032021531-005" },
        -- Discipline raid 31/20/0 (timesaver.gg)
        -- https://timesaver.gg/guides/wow-forever/priest/discipline
        { activite = "jce", rangs = "005005031330011531-0350501303" },
        -- Sacre raid 17/34/0 (timesaver.gg)
        -- https://timesaver.gg/guides/wow-forever/priest/holy
        { activite = "jce", rangs = "00500503103-23505003030121531" },
        -- Ombre raid 15/3/33 (timesaver.gg)
        -- https://timesaver.gg/guides/wow-forever/priest/shadow
        { activite = "jce", rangs = "00530400003-3-50042201251302051" },
        -- Discipline JcJ 31/20/0 (timesaver.gg)
        -- https://timesaver.gg/guides/wow-forever/priest/discipline/pvp
        { activite = "jcj", rangs = "005005031330011531-035050030301-" },
        -- Sacre JcJ 19/32/0 (timesaver.gg)
        -- https://timesaver.gg/guides/wow-forever/priest/holy/pvp
        { activite = "jcj", rangs = "00500502033001-03505003030121531-" },
        -- Ombre JcJ 18/0/33 (timesaver.gg, meme build sur skill-capped.com)
        -- https://timesaver.gg/guides/wow-forever/priest/shadow/pvp
        { activite = "jcj", rangs = "00530323101--35032221011311251" },
    },
    WARRIOR = {
        -- Protection (Maxroll, timesaver.gg) 10/10/31
        { activite = "solo", rangs = "05320000000000000-050500000000000000-250433120001001351" },
        -- Fureur (Maxroll, timesaver.gg) 19/32/0
        { activite = "solo", rangs = "05303213002000000-050500355000120231-000000000000000000" },
        -- Armes (Method, timesaver.gg) 34/15/2
        { activite = "solo", rangs = "05323213130215201-055000050000000000-200000000000000000" },
        -- Armes raid et donjons 32/17/2 (timesaver.gg)
        -- https://timesaver.gg/guides/wow-forever/warrior/arms
        { activite = "jce", rangs = "30303213132215201-05500005002-2" },
        -- Fureur raid 17/34/0 (timesaver.gg)
        -- https://timesaver.gg/guides/wow-forever/warrior/fury
        { activite = "jce", rangs = "30303213002-050530045122100231" },
        -- Protection raid 4/15/32 (timesaver.gg)
        -- https://timesaver.gg/guides/wow-forever/warrior/protection
        { activite = "jce", rangs = "04-05050005-050530120301021351" },
        -- Armes JcJ 35/16/0 (timesaver.gg, meme build sur skill-capped.com)
        -- https://timesaver.gg/guides/wow-forever/warrior/arms/pvp
        { activite = "jcj", rangs = "02313213132215231-05500105" },
        -- Fureur JcJ 17/34/0 (timesaver.gg)
        -- https://timesaver.gg/guides/wow-forever/warrior/fury/pvp
        { activite = "jcj", rangs = "30303213002-050530045122100231-" },
        -- Protection JcJ 4/15/32 (timesaver.gg)
        -- https://timesaver.gg/guides/wow-forever/warrior/protection/pvp
        { activite = "jcj", rangs = "04-05050005-050530120301021351" },
    },
    PALADIN = {
        -- Vindicte (Maxroll, timesaver.gg) 12/8/31
        { activite = "solo", rangs = "05025000000000000-50300000000000000-15233001201301351" },
        -- Protection (Maxroll, timesaver.gg) 7/31/13
        { activite = "solo", rangs = "05020000000000000-55022102013001531-53030000200000000" },
        -- Protection tank (Wowhead, timesaver.gg) 0/32/19
        { activite = "donjons", rangs = "00000000000000000-05322102313001531-05233300201000000" },
        -- Sacre (Wowhead, timesaver.gg) 34/5/12
        { activite = "donjons", rangs = "50320015222121251-50000000000000000-05230000200000000" },
        -- Sacre (Maxroll, timesaver.gg) 31/8/12
        { activite = "donjons", rangs = "50302215102101251-50021000000000000-05032000200000000" },
        { activite = "donjons", rangs = "00000000000000000-05302001000000000-00000000000000000", jusqua = 20 },
        -- Sacre montee de niveau, quetes 34/5/12 (timesaver.gg)
        -- https://timesaver.gg/guides/wow-forever/paladin/holy/talents
        { activite = "solo", rangs = "50320015222121251-5-052300002" },
        -- Sacre raid 31/7/13 (timesaver.gg)
        -- https://timesaver.gg/guides/wow-forever/paladin/holy/talents
        { activite = "jce", rangs = "50320115022101251-50002-050330002" },
        -- Protection raid 0/35/16 (timesaver.gg)
        -- https://timesaver.gg/guides/wow-forever/paladin/protection
        { activite = "jce", rangs = "-05302102313501531-50233000201" },
        -- Vindicte raid et donjons 12/8/31 (timesaver.gg)
        -- https://timesaver.gg/guides/wow-forever/paladin/retribution
        { activite = "jce", rangs = "050050002-503-05233011201301351" },
        -- Sacre JcJ 31/7/13 (timesaver.gg)
        -- https://timesaver.gg/guides/wow-forever/paladin/holy/pvp
        { activite = "jcj", rangs = "50320115022101251-50002-050330002" },
        -- Protection JcJ 0/35/16 (timesaver.gg)
        -- https://timesaver.gg/guides/wow-forever/paladin/protection/pvp
        { activite = "jcj", rangs = "-05302102313501531-50233000201" },
        -- Vindicte JcJ 12/8/31 (timesaver.gg)
        -- https://timesaver.gg/guides/wow-forever/paladin/retribution/pvp
        { activite = "jcj", rangs = "050050002-503-05233011201301351" },
    },
}
