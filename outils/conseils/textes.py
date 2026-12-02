# Conseils ecrits a la main, par nom anglais de quete (toutes les quetes de ce
# nom, toutes factions). Ordre : frFR, enUS, deDE, esES, itIT, ruRU, zhCN.
# Sources : guides de classe Icy Veins (Classic et Forever), recoupes avec la
# QuestieDB (donneurs, objectifs, lieux).
T = {}

def t(nom, *langues, quand=None):
    T.setdefault(nom, []).append((quand, langues))

t("Seeking the Kor Gem",
  "La Gemme de Kor corrompue tombe sur les nagas et les membres du Crépuscule des Profondeurs de Brassenoire (donjon, en groupe). Rapportez-la au donneur : il la purifie.",
  "The Corrupted Kor Gem drops from the naga and Twilight cultists in Blackfathom Deeps (dungeon, group). Bring it back to the quest giver : he cleanses it.",
  "Der verderbte Korjuwel fällt bei den Naga und Kultisten des Schattenhammers in der Tiefschwarzen Grotte (Dungeon, Gruppe). Bringt ihn zum Questgeber zurück : er reinigt ihn.",
  "La gema de Kor corrupta la sueltan los naga y los sectarios Crepusculares de las Cavernas de Brazanegra (mazmorra, en grupo). Llévala a quien dio la misión : la purifica.",
  "La gemma di Kor corrotta la lasciano i naga e i cultisti del Crepuscolo nelle Abissi di Fondocupo (spedizione, in gruppo). Riportala a chi ha dato la missione : la purifica.",
  "Осквернённый самоцвет Кор выпадает с наг и сектантов Сумеречного Молота в Непроглядной Пучине (подземелье, группа). Отнесите его тому, кто дал задание: он его очистит.",
  "腐化的考尔宝石由黑暗深渊的纳迦和暮光信徒掉落（地下城，需组队）。把它交给任务发布者：他会净化它。")

t("The Test of Righteousness",
  "Quatre éléments, dans n'importe quel ordre : le Bois de chêne sur les Sculpteurs gobelins des Mortemines ; la cargaison de minerai par la quête de Bailor Stonehand à Thelsamar ; le Marteau de Jordan dans les écuries du donjon d'Ombrecroc ; la Gemme de Kor purifiée par la quête « À la recherche de la gemme de Kor ».",
  "Four items, in any order : the oak lumber from Goblin Woodcarvers in the Deadmines ; the ore shipment through Bailor Stonehand's quest in Thelsamar ; Jordan's hammer in the stables of Shadowfang Keep ; the cleansed Kor Gem through « Seeking the Kor Gem ».",
  "Vier Gegenstände, in beliebiger Reihenfolge : das Eichenholz von den Goblin-Holzschnitzern in den Todesminen ; die Erzlieferung über Bailor Steinhands Quest in Thelsamar ; Jordans Hammer in den Ställen der Burg Schattenfang ; der gereinigte Korjuwel über « Auf der Suche nach dem Korjuwel ».",
  "Cuatro objetos, en cualquier orden : la madera de roble de los Tallistas goblin de las Minas de la Muerte ; el cargamento de mineral con la misión de Bailor Stonehand en Thelsamar ; el martillo de Jordan en los establos del Castillo de Colmillo Oscuro ; la gema de Kor purificada con « En busca de la gema de Kor ».",
  "Quattro oggetti, in qualsiasi ordine : il legno di quercia dagli Intagliatori goblin delle Miniere della Morte ; il carico di minerale con la missione di Bailor Stonehand a Thelsamar ; il martello di Jordan nelle stalle del Castello di Zannascura ; la gemma di Kor purificata con « Alla ricerca della gemma di Kor ».",
  "Четыре предмета, в любом порядке: дубовые доски с гоблинов-резчиков в Мертвых копях; партия руды через задание Бейлора Камнерука в Телсамаре; молот Джордана в конюшнях Крепости Темного Клыка; очищенный самоцвет Кор через задание «Поиски самоцвета Кор».",
  "四件物品，顺序不限：死亡矿井的地精木雕师掉落的橡木；塞尔萨玛的拜尔·石手任务给的矿石；影牙城堡马厩里的约丹之锤；“寻找考尔宝石”任务净化后的考尔宝石。",
  quand="objets")
t("The Test of Righteousness",
  "Jordan Stilwell attend devant les portes de Forgefer. Une fois tout remis, restez près de lui pendant qu'il forge : l'arme vous est donnée à la fin.",
  "Jordan Stilwell waits outside the gates of Ironforge. Once everything is handed in, stay near him while he forges : the weapon is given to you at the end.",
  "Jordan Stillbrunnen wartet vor den Toren von Eisenschmiede. Ist alles abgegeben, bleibt bei ihm, während er schmiedet : am Ende erhaltet Ihr die Waffe.",
  "Jordan Stilwell espera ante las puertas de Forjaz. Cuando lo entregues todo, quédate cerca mientras forja : al final te da el arma.",
  "Jordan Stilwell aspetta davanti alle porte di Forgiardente. Consegnato tutto, resta vicino a lui mentre forgia : alla fine ti dà l'arma.",
  "Джордан Стилвелл ждёт у ворот Стальгорна. Когда всё отдано, оставайтесь рядом, пока он куёт: в конце он отдаст оружие.",
  "约丹·斯迪威尔在铁炉堡大门外等候。交齐材料后待在他身边等他锻造：最后会把武器交给你。",
  quand="parler")

t("The Tome of Valor",
  "Le dernier volet se passe chez Daphne Stilwell, au sud de la Marche de l'Ouest : trois vagues de Défias l'attaquent. Restez près d'elle et protégez-la jusqu'au bout.",
  "The last part takes place at Daphne Stilwell's house, south of Westfall : three waves of Defias attack her. Stay close and protect her to the end.",
  "Der letzte Teil spielt bei Daphne Stillbrunnen im Süden von Westfall : drei Wellen Defias greifen sie an. Bleibt bei ihr und beschützt sie bis zum Schluss.",
  "La última parte ocurre en casa de Daphne Stilwell, al sur de Páramos de Poniente : tres oleadas de Defias la atacan. Quédate cerca y protégela hasta el final.",
  "L'ultima parte si svolge a casa di Daphne Stilwell, a sud di Marche Occidentali : tre ondate di Defias la attaccano. Restale vicino e proteggila fino alla fine.",
  "Последняя часть проходит у дома Дафны Стилвелл на юге Западного Края: на неё нападают три волны Братства Справедливости. Держитесь рядом и защищайте её до конца.",
  "最后一步在西部荒野南边达菲·斯迪威尔家：迪菲亚分三波来袭。待在她身边保护到底。")

t("The Tome of Divinity",
  "Plusieurs étapes : un tome en ville, 10 étoffes de lin à un tailleur, un symbole à utiliser sur un blessé allongé, puis un Défias (ou un espion Sombrefer) à vaincre pour un document. Suivez l'étape en cours.",
  "Several steps : a tome in town, 10 linen cloth for a tailor, a symbol to use on a wounded man lying down, then a Defias (or a Dark Iron spy) to defeat for a script. Follow the current step.",
  "Mehrere Schritte : ein Foliant in der Stadt, 10 Leinenstoff für einen Schneider, ein Symbol, das Ihr bei einem liegenden Verwundeten benutzt, dann ein Defias (oder ein Spion der Dunkeleisenzwerge) für ein Schriftstück. Folgt dem aktuellen Schritt.",
  "Varios pasos : un tomo en la ciudad, 10 paños de lino para un sastre, un símbolo que usar sobre un herido tendido, y luego un Defias (o un espía Hierro Negro) que derrotar para un escrito. Sigue el paso actual.",
  "Diverse tappe : un tomo in città, 10 pezze di lino per un sarto, un simbolo da usare su un ferito sdraiato, poi un Defias (o una spia Ferroscuro) da sconfiggere per uno scritto. Segui la tappa in corso.",
  "Несколько этапов: фолиант в городе, 10 кусков льняной ткани портному, символ, который нужно применить к лежащему раненому, затем победить разбойника (или шпиона Черного Железа) ради записки. Следуйте текущему этапу.",
  "分几步：城里的典籍、交给裁缝 10 块亚麻布、对躺着的伤者使用圣徽，然后击败一名迪菲亚（或黑铁间谍）取得文书。按当前步骤进行。")

t("The Symbol of Life",
  "Utilisez le Symbole de vie sur le blessé allongé (sur l'île du lac à l'est de la forêt d'Elwynn, ou au bord du lac à l'est de Dun Morogh), puis parlez-lui.",
  "Use the Symbol of Life on the wounded man lying down (on the lake island east of Elwynn Forest, or by the lake east of Dun Morogh), then talk to him.",
  "Benutzt das Symbol des Lebens bei dem liegenden Verwundeten (auf der Seeinsel im Osten des Waldes von Elwynn oder am See im Osten von Dun Morogh) und sprecht dann mit ihm.",
  "Usa el Símbolo de vida sobre el herido tendido (en la isla del lago al este del Bosque de Elwynn, o junto al lago al este de Dun Morogh) y luego háblale.",
  "Usa il Simbolo della vita sul ferito sdraiato (sull'isola del lago a est della Foresta di Elwynn, o sulla riva del lago a est di Dun Morogh), poi parlagli.",
  "Примените Символ жизни к лежащему раненому (на острове озера на востоке Элвиннского леса или у озера на востоке Дун Морога), затем поговорите с ним.",
  "对躺着的伤者使用生命圣徽（在艾尔文森林东部湖中小岛，或丹莫罗东部湖边），然后与他交谈。")

t("Emphasis on Sacrifice",
  "Achetez l'Encensoir d'exorcisme de Rohan (150 po) au Grand prêtre Rohan, dans la Salle mystique de Forgefer, puis revenez voir Grayson.",
  "Buy Rohan's Exorcism Censer (150 g) from High Priest Rohan in the Mystic Ward of Ironforge, then return to Grayson.",
  "Kauft Rohans Exorzismusräuchergefäß (150 G) bei Hohepriester Rohan im Mystikerviertel von Eisenschmiede und kehrt dann zu Grayson zurück.",
  "Compra el Incensario de exorcismo de Rohan (150 o) al sumo sacerdote Rohan, en la Sala Mística de Forjaz, y vuelve con Grayson.",
  "Compra l'Incensiere per esorcismi di Rohan (150 o) dal Sommo Sacerdote Rohan, nel Rione Mistico di Forgiardente, poi torna da Grayson.",
  "Купите кадило изгнания Рохана (150 з.) у верховного жреца Рохана в Палате Мистиков Стальгорна, затем вернитесь к Грейсону.",
  "在铁炉堡秘法区向大主教洛汉购买洛汉的驱邪香炉（150 金），然后回到格雷森那里。")

t("Exorcising Terrordale",
  "Au nord-ouest des Maleterres de l'Est, utilisez l'encensoir sur les taches vertes lumineuses de Terrordale : des esprits apparaissent. Tuez-en 25.",
  "In the northwest of the Eastern Plaguelands, use the censer on the glowing green spots around Terrordale : spirits appear. Kill 25.",
  "Im Nordwesten der Östlichen Pestländer benutzt Ihr das Räuchergefäß an den grün leuchtenden Stellen um Terrordale : Geister erscheinen. Tötet 25.",
  "Al noroeste de las Tierras de la Peste del Este, usa el incensario en las manchas verdes brillantes de Terrordale : aparecen espíritus. Mata 25.",
  "Nel nord-ovest delle Terre Infette Orientali, usa l'incensiere sulle chiazze verdi luminose di Terrordale : compaiono spiriti. Uccidine 25.",
  "На северо-западе Восточных Чумных земель примените кадило на светящиеся зелёные пятна вокруг Терродейла: появятся духи. Убейте 25.",
  "在东瘟疫之地西北，在恐怖谷周围发光的绿色地点使用香炉：会出现灵魂。消灭 25 个。")

for nom in ("The Work of Grimand Elmore", "Collection of Goods"):
    t(nom,
      "Grimand Elmore (quartier des Nains de Hurlevent) demande des matériaux de haut niveau : barres d'arcanite, étoffe runique, larmes d'Arthas, eau bénite de Stratholme et de l'or. Ce qui manque s'achète à l'hôtel des ventes.",
      "Grimand Elmore (Dwarven District of Stormwind) asks for high-level materials : arcanite bars, runecloth, Arthas' Tears, Stratholme holy water and gold. What you lack can be bought at the auction house.",
      "Grimand Elmore (Zwergendistrikt von Sturmwind) verlangt hochstufige Materialien : Arkanitbarren, Runenstoff, Arthas' Tränen, Weihwasser aus Stratholme und Gold. Was fehlt, gibt es im Auktionshaus.",
      "Grimand Elmore (Distrito de los Enanos de Ventormenta) pide materiales de alto nivel : barras de arcanita, paño rúnico, Lágrimas de Arthas, agua bendita de Stratholme y oro. Lo que falte se compra en la casa de subastas.",
      "Grimand Elmore (Quartiere dei Nani di Roccavento) chiede materiali di alto livello : barre di arcanite, tessuto runico, Lacrime di Arthas, acqua santa di Stratholme e oro. Ciò che manca si compra alla casa d'aste.",
      "Гриманд Элмор (Квартал дворфов в Штормграде) просит материалы высокого уровня: арканитовые слитки, рунную ткань, слезы Артаса, святую воду Стратхольма и золото. Недостающее можно купить на аукционе.",
      "格林德·埃尔默（暴风城矮人区）需要高级材料：奥金锭、符文布、阿尔萨斯之泪、斯坦索姆圣水和金币。缺少的可以在拍卖行购买。")

t("Ancient Equine Spirit",
  "Merideth Carlson (Austrivage) donne la nourriture contre un biscuit de manne enrichi et 50 po. À Hache-Tripes Ouest (en groupe), battez Tendris : l'esprit du cheval apparaît, donnez-lui la nourriture.",
  "Merideth Carlson (Southshore) gives the feed for an Enriched Manna Biscuit and 50 g. In Dire Maul West (group), defeat Tendris : the horse spirit appears, give it the feed.",
  "Merideth Carlson (Süderstade) gibt das Futter für einen angereicherten Mannakeks und 50 G. In Düsterbruch West (Gruppe) besiegt Ihr Tendris : der Pferdegeist erscheint, gebt ihm das Futter.",
  "Merideth Carlson (Costasur) da el pienso a cambio de una galleta de maná enriquecida y 50 o. En La Masacre Oeste (en grupo), derrota a Tendris : aparece el espíritu del caballo, dale el pienso.",
  "Merideth Carlson (Spiaggiasud) dà il foraggio in cambio di un biscotto di mana arricchito e 50 o. A Maglio Infausto Ovest (in gruppo), sconfiggi Tendris : appare lo spirito del cavallo, dagli il foraggio.",
  "Мередит Карлсон (Южнобережье) даст корм за обогащённое манное печенье и 50 з. В Забытом Городе (Запад, группа) победите Тендриса: появится дух коня, отдайте ему корм.",
  "梅里迪斯·卡尔森（南海镇）用一块强化魔法饼干和 50 金换给你饲料。在厄运之槌西区（组队）击败特迪斯：马的灵魂出现，把饲料给它。")

t("Judgment and Redemption",
  "À Scholomance (groupe de cinq), au sous-sol, utilisez le Scrutateur de divination : quatre vagues d'esprits, chacun se juge avec un sceau précis (Sagesse, Justice, Piété, Lumière) puis Jugement. Battez ensuite le chevalier de la mort qui arrive et rachetez l'âme du destrier.",
  "In Scholomance (five-player group), in the basement, use the Divination Scryer : four waves of spirits, each judged with a specific seal (Wisdom, Justice, Righteousness, Light) then Judgement. Then defeat the death knight who arrives and redeem the charger's soul.",
  "In Scholomance (Fünfergruppe), im Keller, benutzt Ihr den Wahrsagespiegel : vier Geisterwellen, jeder wird mit einem bestimmten Siegel (Weisheit, Gerechtigkeit, Rechtschaffenheit, Licht) und dann Richturteil gerichtet. Besiegt danach den Todesritter und erlöst die Seele des Streitrosses.",
  "En Scholomance (grupo de cinco), en el sótano, usa el Escrutador de adivinación : cuatro oleadas de espíritus, cada uno se juzga con un sello concreto (Sabiduría, Justicia, Rectitud, Luz) y luego Sentencia. Después derrota al caballero de la muerte y redime el alma del destrero.",
  "A Scholomance (gruppo da cinque), nel sotterraneo, usa lo Scrutatore divinatorio : quattro ondate di spiriti, ognuno si giudica con un sigillo preciso (Saggezza, Giustizia, Rettitudine, Luce) poi Giudizio. Poi sconfiggi il cavaliere della morte e redimi l'anima del destriero.",
  "В Некроситете (группа из пяти), в подвале, используйте Прорицательный кристалл: четыре волны духов, каждого судите нужной печатью (Мудрости, Справедливости, Праведности, Света), затем Правосудием. Затем убейте рыцаря смерти и искупите душу скакуна.",
  "在通灵学院（五人小队）地下室使用预言水晶：四波灵魂，每个都要用特定圣印（智慧、公正、正义、光明）再审判。然后击败出现的死亡骑士，救赎战马之魂。")

for nom in ("The Divination Scryer", "Again Into the Great Ossuary", "The Darkreaver Menace"):
    t(nom,
      "Au sous-sol de Scholomance (Grand ossuaire, en groupe), utilisez le Scrutateur de divination : des vagues d'esprits arrivent, puis le chevalier de la mort Darkreaver. Battez-le pour l'objet demandé.",
      "In the Scholomance basement (Great Ossuary, group), use the Divination Scryer : waves of spirits arrive, then the death knight Darkreaver. Defeat him for the required item.",
      "Im Keller von Scholomance (Großes Ossarium, Gruppe) benutzt Ihr den Wahrsagespiegel : Geisterwellen kommen, dann der Todesritter Darkreaver. Besiegt ihn für den verlangten Gegenstand.",
      "En el sótano de Scholomance (Gran Osario, en grupo), usa el Escrutador de adivinación : llegan oleadas de espíritus y luego el caballero de la muerte Darkreaver. Derrótalo para conseguir el objeto pedido.",
      "Nel sotterraneo di Scholomance (Grande Ossario, in gruppo), usa lo Scrutatore divinatorio : arrivano ondate di spiriti, poi il cavaliere della morte Darkreaver. Sconfiggilo per l'oggetto richiesto.",
      "В подвале Некроситета (Великий Склеп, группа) используйте Прорицательный кристалл: придут волны духов, затем рыцарь смерти Даркривер. Убейте его ради нужного предмета.",
      "在通灵学院地下室（大藏骨堂，组队）使用预言水晶：先来几波灵魂，然后是死亡骑士暗影收割者。击败他获得所需物品。")

t("Dispelling Evil",
  "Les Pierres du Fléau tombent sur les morts-vivants des Maleterres de l'Ouest ; rendez-les au Grand prêtre Thel'danis, à l'est du camp du Noroît.",
  "Scourgestones drop from the undead of the Western Plaguelands ; hand them to High Priest Thel'danis, east of Chillwind Camp.",
  "Geißelsteine fallen bei den Untoten der Westlichen Pestländer ; gebt sie Hohepriester Thel'danis östlich vom Lager Kaltwind.",
  "Las piedras de la Plaga las sueltan los no-muertos de las Tierras de la Peste del Oeste ; entrégalas al sumo sacerdote Thel'danis, al este del Campamento Vientohelado.",
  "Le pietre del Flagello le lasciano i non morti delle Terre Infette Occidentali ; consegnale al Sommo Sacerdote Thel'danis, a est di Campo Ventogelido.",
  "Камни Плети выпадают с нежити Западных Чумных земель; отдайте их верховному жрецу Тел'данису к востоку от лагеря Промозглого Ветра.",
  "天灾石由西瘟疫之地的亡灵掉落；交给冰风岗东边的大主教塞尔丹尼斯。")

for nom in ("Forging the Mightstone", "Voodoo Feathers"):
    t(nom,
      "Dans le Temple d'Atal'Hakkar (en groupe), les trolls morts-vivants des balcons autour de l'anneau central laissent chacun une plume : il les faut toutes.",
      "In the Temple of Atal'Hakkar (group), the undead trolls on the balconies around the central ring each drop a feather : you need them all.",
      "Im Tempel von Atal'Hakkar (Gruppe) lässt jeder untote Troll auf den Balkonen um den mittleren Ring eine Feder fallen : Ihr braucht alle.",
      "En el Templo de Atal'Hakkar (en grupo), cada trol no-muerto de los balcones alrededor del anillo central suelta una pluma : las necesitas todas.",
      "Nel Tempio di Atal'Hakkar (in gruppo), ogni troll non morto sulle balconate attorno all'anello centrale lascia una piuma : servono tutte.",
      "В Храме Атал'Хаккара (группа) каждый тролль-нежить на балконах вокруг центрального кольца роняет перо: нужны все.",
      "在阿塔哈卡神庙（组队），中央环形周围平台上的亡灵巨魔各掉落一根羽毛：全部都需要。")

t("Great Bear Spirit",
  "Allez voir l'Esprit du Grand Ours dans Reflet-de-Lune (sa place est sur la carte) et écoutez-le jusqu'au bout de la conversation.",
  "Visit the Great Bear Spirit in Moonglade (its place is on the map) and listen to it until the end of the conversation.",
  "Besucht den Großen Bärengeist auf der Mondlichtung (sein Platz ist auf der Karte) und hört ihm bis zum Ende des Gesprächs zu.",
  "Visita al Gran Espíritu del Oso en el Claro de la Luna (su lugar está en el mapa) y escúchalo hasta el final de la conversación.",
  "Vai dal Grande Spirito dell'Orso a Radura Lunare (il suo posto è sulla mappa) e ascoltalo fino alla fine del dialogo.",
  "Найдите Духа Великого Медведя на Лунной поляне (место на карте) и выслушайте его до конца разговора.",
  "去月光林地找熊之巨灵（位置在地图上），把对话听完。")

t("Body and Heart",
  "Utilisez la poussière lunaire sur la pierre des séléniens (grotte à l'est d'Auberdine en Sombrivage, ou grotte à l'ouest du camp Taurajo dans les Tarides) : un esprit d'ours apparaît. Battez-le, puis parlez à son esprit.",
  "Use the lunar dust on the Moonkin Stone (cave east of Auberdine in Darkshore, or cave west of Camp Taurajo in the Barrens) : a bear spirit appears. Defeat it, then talk to its spirit.",
  "Benutzt den Mondstaub am Mondkinstein (Höhle östlich von Auberdine in der Dunkelküste oder Höhle westlich vom Camp Taurajo im Brachland) : ein Bärengeist erscheint. Besiegt ihn und sprecht dann mit seinem Geist.",
  "Usa el polvo lunar en la piedra de lechúcico (cueva al este de Auberdine en Costa Oscura, o cueva al oeste del Campamento Taurajo en Los Baldíos) : aparece un espíritu de oso. Derrótalo y luego habla con su espíritu.",
  "Usa la polvere lunare sulla pietra dei lunagufi (grotta a est di Auberdine nella Costa Oscura, o grotta a ovest di Campo Taurajo nelle Savane) : appare uno spirito d'orso. Sconfiggilo, poi parla con il suo spirito.",
  "Примените лунную пыль на камень лунного совуха (пещера к востоку от Аубердина на Темных берегах или пещера к западу от лагеря Таурахо в Степях): появится дух медведя. Победите его, затем поговорите с его духом.",
  "在枭兽石上使用月尘（黑海岸奥伯丁以东的洞穴，或贫瘠之地陶拉祖营地以西的洞穴）：熊灵出现。击败它，再与它的灵魂交谈。")

t("Trial of the Lake",
  "Le Colifichet repose au fond du grand lac de Reflet-de-Lune (sa place change) : plongez et remontez respirer. Portez-le ensuite au sanctuaire de Remulos, à l'ouest du lac.",
  "The Shrine Bauble lies at the bottom of the large lake in Moonglade (its place varies) : dive and come up for air. Then take it to the Shrine of Remulos, west of the lake.",
  "Die Schreinkugel liegt am Grund des großen Sees der Mondlichtung (ihr Platz wechselt) : taucht und holt zwischendurch Luft. Bringt sie dann zum Schrein des Remulos westlich des Sees.",
  "El abalorio yace en el fondo del gran lago del Claro de la Luna (su lugar cambia) : bucea y sube a respirar. Después llévalo al santuario de Remulos, al oeste del lago.",
  "Il ninnolo giace sul fondo del grande lago di Radura Lunare (il suo posto cambia) : immergiti e risali a respirare. Poi portalo al santuario di Remulos, a ovest del lago.",
  "Безделушка лежит на дне большого озера Лунной поляны (место меняется): ныряйте и всплывайте за воздухом. Затем отнесите её к святилищу Ремула к западу от озера.",
  "圣物饰品在月光林地大湖湖底（位置会变）：潜下去，记得上来换气。然后把它带到湖西边的雷姆洛斯神殿。")

t("Trial of the Sea Lion",
  "Deux moitiés, dans des coffres sous l'eau. Alliance : nord de Sombrivage entre deux gros rochers (49, 11), et loin au large de l'ouest de la Marche de l'Ouest, à l'ouest d'une épave (18, 33). Horde : étang au nord des Tarides (57, 8), et loin au large de la forêt des Pins-Argentés (30, 29).",
  "Two halves, in chests under water. Alliance : northern Darkshore between two large rocks (49, 11), and far off western Westfall, west of a wreck (18, 33). Horde : pond in the northern Barrens (57, 8), and far out off Silverpine Forest (30, 29).",
  "Zwei Hälften, in Truhen unter Wasser. Allianz : nördliche Dunkelküste zwischen zwei großen Felsen (49, 11) und weit vor dem westlichen Westfall, westlich eines Wracks (18, 33). Horde : Teich im nördlichen Brachland (57, 8) und weit draußen vor dem Silberwald (30, 29).",
  "Dos mitades, en cofres bajo el agua. Alianza : norte de Costa Oscura entre dos grandes rocas (49, 11), y mar adentro al oeste de Páramos de Poniente, al oeste de un pecio (18, 33). Horda : estanque al norte de Los Baldíos (57, 8), y mar adentro frente al Bosque de Argénteos (30, 29).",
  "Due metà, in forzieri sott'acqua. Alleanza : nord della Costa Oscura tra due grandi rocce (49, 11), e al largo a ovest delle Marche Occidentali, a ovest di un relitto (18, 33). Orda : stagno a nord delle Savane (57, 8), e al largo della Selva Pinargento (30, 29).",
  "Две половинки, в сундуках под водой. Альянс: север Темных берегов между двумя большими камнями (49, 11) и далеко в море к западу от Западного Края, к западу от затонувшего корабля (18, 33). Орда: пруд на севере Степей (57, 8) и далеко в море у Серебряного бора (30, 29).",
  "两半吊坠，都在水下箱子里。联盟：黑海岸北部两块大岩石之间（49, 11），以及西部荒野西边远海、沉船以西（18, 33）。部落：贫瘠之地北部池塘（57, 8），以及银松森林外远海（30, 29）。")

t("Gathering the Cure",
  "Remplissez l'échantillonneur à la source indiquée sur la carte (chutes en Sombrivage, ou pic au nord-ouest de la Croisée), puis apportez-le au guérisseur de la quête.",
  "Fill the sampler at the spring shown on the map (falls in Darkshore, or the peak northwest of the Crossroads), then bring it to the quest's healer.",
  "Füllt das Probenfläschchen an der Quelle auf der Karte (Wasserfälle in der Dunkelküste oder Gipfel nordwestlich des Wegekreuzes) und bringt es dem Heiler der Quest.",
  "Llena el muestreador en el manantial que indica el mapa (cascadas en Costa Oscura, o el pico al noroeste del Cruce) y llévalo al sanador de la misión.",
  "Riempi il campionatore alla fonte indicata sulla mappa (cascate nella Costa Oscura, o il picco a nord-ovest del Crocevia), poi portalo al guaritore della missione.",
  "Наполните пробник у источника, указанного на карте (водопады на Темных берегах или пик к северо-западу от Перекрестка), затем отнесите целителю из задания.",
  "在地图标示的水源装满采样瓶（黑海岸的瀑布，或十字路口西北的山峰），然后交给任务中的治疗者。")

t("Curing the Sick",
  "Utilisez le baume curatif sur les cerfs malades (Sombrivage) ou les gazelles malades (Tarides) : chacun soigné compte.",
  "Use the curative salve on the sickly deer (Darkshore) or sickly gazelles (Barrens) : each one cured counts.",
  "Benutzt die Heilsalbe an kranken Hirschen (Dunkelküste) oder kranken Gazellen (Brachland) : jedes geheilte Tier zählt.",
  "Usa el bálsamo curativo en los ciervos enfermos (Costa Oscura) o las gacelas enfermas (Los Baldíos) : cada uno curado cuenta.",
  "Usa l'unguento curativo sui cervi malati (Costa Oscura) o sulle gazzelle malate (Savane) : ogni animale curato conta.",
  "Примените целебную мазь к больным оленям (Темные берега) или больным газелям (Степи): каждый вылеченный засчитывается.",
  "对生病的鹿（黑海岸）或生病的瞪羚（贫瘠之地）使用治疗药膏：每治好一只都算数。")

t("The Great Cat Spirit",
  "Les trois reliques sont dans la tanière de Hurlorage, à l'est de Reflet-de-Lune ; le donneur est au sud de la zone (44, 73).",
  "The three relics are in the Stormrage Barrow Dens, east of Moonglade ; the quest giver is in the south of the zone (44, 73).",
  "Die drei Relikte liegen in den Sturmgrimm-Grabhügeln im Osten der Mondlichtung ; der Questgeber steht im Süden der Zone (44, 73).",
  "Las tres reliquias están en las Guaridas Tumulares de Tempestira, al este del Claro de la Luna ; quien da la misión está al sur de la zona (44, 73).",
  "Le tre reliquie sono nelle Tane di Grancollera, a est di Radura Lunare ; chi dà la missione è a sud della zona (44, 73).",
  "Три реликвии лежат в Курганах Бури к востоку от Лунной поляны; дающий задание стоит на юге зоны (44, 73).",
  "三件遗物在月光林地东边的怒风兽穴；任务发布者在该区域南部（44, 73）。")

t("Taming the Beast",
  "Utilisez la Baguette d'apprivoisement sur la bête demandée, loin des autres monstres : elle vous attaque pendant les 10 secondes de canalisation, ne bougez pas. Un Trait de choc à distance avant aide ; Pistage des bêtes la montre sur la mini-carte.",
  "Use the Taming Rod on the required beast, away from other monsters : it attacks you during the 10 second channel, do not move. A Concussive Shot from range first helps ; Track Beasts shows it on the minimap.",
  "Benutzt die Zähmungsrute an dem verlangten Tier, fern von anderen Monstern : es greift Euch während der 10 Sekunden Kanalisierung an, bewegt Euch nicht. Vorher ein Erschütternder Schuss aus der Ferne hilft ; Wildtiere aufspüren zeigt es auf der Minikarte.",
  "Usa la Vara de doma sobre la bestia pedida, lejos de otros monstruos : te ataca durante los 10 segundos de canalización, no te muevas. Antes, un Disparo conmocionante a distancia ayuda ; Rastrear bestias la muestra en el minimapa.",
  "Usa la Verga per addomesticare sulla bestia richiesta, lontano da altri mostri : ti attacca durante i 10 secondi di incanalamento, non muoverti. Prima un Tiro stordente a distanza aiuta ; Traccia bestie la mostra sulla minimappa.",
  "Используйте жезл приручения на нужном звере вдали от других монстров: он атакует вас 10 секунд, пока идёт канал, не двигайтесь. Сначала помогает Контузящий выстрел издалека; Выслеживание зверей показывает его на миникарте.",
  "在远离其他怪物的地方对指定野兽使用驯兽棒：引导 10 秒期间它会攻击你，不要移动。先在远处用震荡射击有帮助；追踪野兽会在小地图上显示它。")

t("Stave of the Ancients",
  "Chacun des quatre démons doit être battu seul : si un autre joueur vous aide, la rencontre échoue.",
  "Each of the four demons must be defeated alone : if another player helps you, the encounter fails.",
  "Jeder der vier Dämonen muss allein besiegt werden : hilft Euch ein anderer Spieler, scheitert die Begegnung.",
  "Cada uno de los cuatro demonios debe derrotarse en solitario : si otro jugador te ayuda, el encuentro falla.",
  "Ognuno dei quattro demoni va sconfitto da solo : se un altro giocatore ti aiuta, lo scontro fallisce.",
  "Каждого из четырёх демонов нужно победить в одиночку: если другой игрок поможет, встреча сорвётся.",
  "四个恶魔都必须单独击败：如有其他玩家帮忙，战斗就会失败。")

t("The Binding",
  "Utilisez l'objet remis (collier, glyphes ou runes) sur le cercle d'invocation indiqué : le démon apparaît, battez-le seul pour le lier.",
  "Use the item you were given (choker, glyphs or runes) on the summoning circle shown : the demon appears, defeat it alone to bind it.",
  "Benutzt den erhaltenen Gegenstand (Halsband, Glyphen oder Runen) am angezeigten Beschwörungskreis : der Dämon erscheint, besiegt ihn allein, um ihn zu binden.",
  "Usa el objeto recibido (gargantilla, glifos o runas) en el círculo de invocación indicado : aparece el demonio, derrótalo en solitario para atarlo.",
  "Usa l'oggetto ricevuto (girocollo, glifi o rune) sul cerchio di evocazione indicato : appare il demone, sconfiggilo da solo per vincolarlo.",
  "Используйте полученный предмет (ожерелье, глифы или руны) на указанном круге призыва: появится демон, победите его в одиночку, чтобы подчинить.",
  "在指定的召唤法阵上使用得到的物品（项圈、符印或符文）：恶魔出现，独自击败它以完成束缚。")

t("Dreadsteed of Xoroth",
  "À Hache-Tripes Ouest (en groupe), posez la Cloche, la Roue et la Bougie sur le cercle du rituel et gardez-les actives pendant que des démons arrivent ; battez ensuite le Destrier de l'effroi, puis parlez à son esprit.",
  "In Dire Maul West (group), place the Bell, the Wheel and the Candle on the ritual circle and keep them active while demons arrive ; then defeat the Dreadsteed and talk to its spirit.",
  "In Düsterbruch West (Gruppe) stellt Ihr Glocke, Rad und Kerze auf den Ritualkreis und haltet sie aktiv, während Dämonen kommen ; besiegt danach das Schreckensross und sprecht mit seinem Geist.",
  "En La Masacre Oeste (en grupo), coloca la Campana, la Rueda y la Vela en el círculo del ritual y mantenlas activas mientras llegan demonios ; luego derrota al Corcel nefasto y habla con su espíritu.",
  "A Maglio Infausto Ovest (in gruppo), poni la Campana, la Ruota e la Candela sul cerchio del rituale e tienile attive mentre arrivano demoni ; poi sconfiggi il Destriero del terrore e parla con il suo spirito.",
  "В Забытом Городе (Запад, группа) поставьте Колокол, Колесо и Свечу на круг ритуала и поддерживайте их, пока идут демоны; затем победите Коня ужаса и поговорите с его духом.",
  "在厄运之槌西区（组队）把钟、轮和蜡烛放在仪式法阵上，并在恶魔来袭时保持它们激活；然后击败恐惧战马，再与它的灵魂交谈。")

t("Beat Bartleby",
  "Battez Bartleby : il se rend avant de mourir. Reparlez-lui ensuite pour la suite.",
  "Beat Bartleby : he gives up before dying. Then talk to him again for the next step.",
  "Verprügelt Bartleby : er gibt auf, bevor er stirbt. Sprecht danach erneut mit ihm.",
  "Derrota a Bartleby : se rinde antes de morir. Luego vuelve a hablar con él.",
  "Batti Bartleby : si arrende prima di morire. Poi parlagli di nuovo.",
  "Побейте Бартлби: он сдастся, не умирая. Затем снова поговорите с ним.",
  "打败巴特莱比：他会在死前投降。然后再与他交谈。")

t("The Islander",
  "Klannoc Macleod vous attend sur l'île de la Querelle, dans les Tarides (68, 48).",
  "Klannoc Macleod waits for you on Fray Island, in the Barrens (68, 48).",
  "Klannoc Macleod erwartet Euch auf der Insel des Zwists im Brachland (68, 48).",
  "Klannoc Macleod te espera en la Isla de la Reyerta, en Los Baldíos (68, 48).",
  "Klannoc Macleod ti aspetta sull'Isola della Rissa, nelle Savane (68, 48).",
  "Кланнок Маклауд ждёт вас на острове Драки в Степях (68, 48).",
  "克拉努克·麦克劳德在贫瘠之地的斗殴岛等你（68, 48）。")

t("The Affray",
  "Parlez à Klannoc Macleod puis entrez dans l'arène : plusieurs vagues arrivent, puis Big Will (niveau 33). Éloignez-vous des spectateurs pour souffler entre deux vagues ; Cri démoralisant aide.",
  "Talk to Klannoc Macleod then step into the arena : several waves arrive, then Big Will (level 33). Move away from the spectators to rest between waves ; Demoralizing Shout helps.",
  "Sprecht mit Klannoc Macleod und betretet dann die Arena : mehrere Wellen kommen, dann Big Will (Stufe 33). Entfernt Euch zwischen den Wellen von den Zuschauern, um zu verschnaufen ; Demoralisierungsruf hilft.",
  "Habla con Klannoc Macleod y entra en la arena : llegan varias oleadas y luego Big Will (nivel 33). Aléjate de los espectadores para descansar entre oleadas ; Grito desmoralizador ayuda.",
  "Parla con Klannoc Macleod poi entra nell'arena : arrivano diverse ondate, poi Big Will (livello 33). Allontanati dagli spettatori per riprendere fiato tra un'ondata e l'altra ; Urlo demoralizzante aiuta.",
  "Поговорите с Кланноком Маклаудом и войдите на арену: придут несколько волн, затем Большой Уилл (33 ур.). Между волнами отходите от зрителей, чтобы передохнуть; помогает Деморализующий крик.",
  "与克拉努克·麦克劳德交谈后进入竞技场：先来几波敌人，然后是大威尔（33 级）。两波之间离开观众休息；挫志怒吼有用。")

t("The Windwatcher",
  "Bath'rah le Guetteur-du-vent est dans les montagnes d'Alterac (80, 65).",
  "Bath'rah the Windwatcher is in the Alterac Mountains (80, 65).",
  "Bath'rah der Windbeobachter ist im Alteracgebirge (80, 65).",
  "Bath'rah el Vigía del Viento está en las Montañas de Alterac (80, 65).",
  "Bath'rah l'Osservavento è nei Monti d'Alterac (80, 65).",
  "Бат'ра Наблюдающий за Ветром находится в Альтеракских горах (80, 65).",
  "观风者巴斯拉在奥特兰克山脉（80, 65）。")

for nom in ("Cyclonian", "The Summoning"):
    t(nom,
      "Cyclonian est un élémentaire élite de niveau 40 : très difficile seul avant le niveau 40, venez avec des amis (ou des familiers d'ingénieur).",
      "Cyclonian is a level 40 elite elemental : very hard alone before level 40, come with friends (or engineering pets).",
      "Cyclonian ist ein Elite-Elementar der Stufe 40 : allein vor Stufe 40 sehr schwer, kommt mit Freunden (oder Ingenieursbegleitern).",
      "Cyclonian es un elemental élite de nivel 40 : muy difícil en solitario antes del nivel 40, ven con amigos (o mascotas de ingeniería).",
      "Cyclonian è un elementale élite di livello 40 : molto difficile da solo prima del livello 40, vieni con amici (o creature d'ingegneria).",
      "Циклониан: элитный элементаль 40 уровня: в одиночку до 40 уровня очень тяжело, берите друзей (или питомцев инженера).",
      "旋风是 40 级精英元素：40 级前单人非常困难，带上朋友（或工程学宠物）。")

t("Whirlwind Weapon",
  "Choisissez l'arme : la Hache tourbillon est la plus recherchée.",
  "Choose your weapon : the Whirlwind Axe is the most sought after.",
  "Wählt Eure Waffe : die Wirbelwindaxt ist die begehrteste.",
  "Elige el arma : el Hacha de torbellino es la más buscada.",
  "Scegli l'arma : l'Ascia del turbine è la più ambita.",
  "Выберите оружие: Топор Вихря ценится больше всего.",
  "选择武器：旋风斧最受欢迎。")

t("Mathias and the Defias",
  "Montez Vol à la tire et Crochetage (75) avant de partir. L'agent Kearnen est camouflé près d'un grand arbre au sud-est de la Marche de l'Ouest, juste au sud de la route du Bois de la Pénombre.",
  "Train Pick Pocket and Lockpicking (75) before leaving. Agent Kearnen is stealthed by a large tree in southeastern Westfall, just south of the road to Duskwood.",
  "Lernt Taschendiebstahl und bringt Schlossknacken auf 75, bevor Ihr aufbrecht. Agent Kearnen steht getarnt an einem großen Baum im Südosten von Westfall, südlich der Straße nach Dämmerwald.",
  "Aprende Robar y sube Forzar cerraduras a 75 antes de salir. El agente Kearnen está en sigilo junto a un gran árbol al sureste de Páramos de Poniente, al sur del camino a Bosque del Ocaso.",
  "Impara Borseggiare e porta Scassinare a 75 prima di partire. L'agente Kearnen è furtivo accanto a un grande albero a sud-est delle Marche Occidentali, a sud della strada per Boscovespro.",
  "Перед выходом выучите Обшаривание карманов и поднимите Взлом замков до 75. Агент Кирнен скрыт у большого дерева на юго-востоке Западного Края, к югу от дороги на Сумеречный лес.",
  "出发前学会偷窃并把开锁练到 75。科尔南特工潜行在西部荒野东南的一棵大树旁，暮色森林大路以南。")

t("Klaven's Tower",
  "Volez la clé de la tour sur un Drone défias difforme, montez au sommet, assommez Klaven Mortwake et ouvrez le coffre à côté de lui (Crochetage 75). Rentrez avec la Pierre de foyer.",
  "Pick pocket the tower key from a Malformed Defias Drone, climb to the top, sap Klaven Mortwake and open the chest next to him (Lockpicking 75). Leave with your Hearthstone.",
  "Stehlt den Turmschlüssel einer missgebildeten Defiasdrohne, steigt nach oben, kopfnusst Klaven Mortwake und öffnet die Truhe neben ihm (Schlossknacken 75). Geht per Ruhestein.",
  "Roba la llave de la torre a un Zángano Defias deforme, sube a la cima, aplica Porrazo a Klaven Mortwake y abre el cofre junto a él (Forzar cerraduras 75). Sal con la piedra de hogar.",
  "Borseggia la chiave della torre a un Fuco Defias deforme, sali in cima, tramortisci Klaven Mortwake e apri il forziere accanto a lui (Scassinare 75). Esci con la Pietra del Ritorno.",
  "Украдите ключ от башни у Изувеченного трутня Братства, поднимитесь наверх, ошеломите Клавена Мортвейка и откройте сундук рядом с ним (Взлом замков 75). Уходите через камень возвращения.",
  "从畸形的迪菲亚雄蜂身上偷取塔楼钥匙，爬到塔顶，闷棍克拉文·莫特维克并打开他旁边的箱子（开锁 75）。用炉石离开。")

t("The Touch of Zanzil",
  "Le Toucher de Zanzil se soigne chez Doc Mixilpixil avec les objets demandés, ou se dissipe par un druide, un chaman ou un paladin.",
  "The Touch of Zanzil is cured by Doc Mixilpixil with the requested items, or dispelled by a druid, shaman or paladin.",
  "Die Berührung von Zanzil heilt Doc Mixilpixil mit den verlangten Gegenständen, oder ein Druide, Schamane oder Paladin entfernt sie.",
  "El Toque de Zanzil lo cura el Doc Mixilpixil con los objetos pedidos, o lo disipa un druida, chamán o paladín.",
  "Il Tocco di Zanzil lo cura Doc Mixilpixil con gli oggetti richiesti, oppure lo dissolve un druido, sciamano o paladino.",
  "Касание Занзила лечит Док Миксилпиксил нужными предметами, или его снимает друид, шаман или паладин.",
  "赞吉尔之触可由米克斯皮克斯医生用所需物品治愈，或由德鲁伊、萨满或圣骑士驱散。")

t("The Shattered Salute",
  "Ciblez Shenthul (Faille de l'Ombre, Orgrimmar) et faites /saluer. Si rien ne se passe, abandonnez puis reprenez la quête.",
  "Target Shenthul (Cleft of Shadow, Orgrimmar) and type /salute. If nothing happens, abandon and take the quest again.",
  "Nehmt Shenthul (Kluft der Schatten, Orgrimmar) ins Ziel und gebt /salutieren ein. Passiert nichts, brecht die Quest ab und nehmt sie erneut an.",
  "Selecciona a Shenthul (Hendidura de Sombra, Orgrimmar) y escribe /saludar. Si no pasa nada, abandona la misión y vuelve a aceptarla.",
  "Seleziona Shenthul (Fenditura dell'Ombra, Orgrimmar) e scrivi /saluta. Se non succede nulla, abbandona la missione e riprendila.",
  "Возьмите в цель Шентула (Расселина Теней, Оргриммар) и введите /салют. Если ничего не происходит, откажитесь от задания и возьмите заново.",
  "选中申苏尔（暗影裂口，奥格瑞玛）并输入 /敬礼。如果没有反应，放弃任务再重新接。")

t("Deep Cover",
  "Au nord de l'étang du nord des Tarides, tirez deux fois avec le pistolet de signalisation à distance, puis /saluer le contremaître Fizzule pour qu'il devienne amical.",
  "North of the pond in the northern Barrens, fire the flare gun twice from a distance, then /salute Taskmaster Fizzule so he becomes friendly.",
  "Nördlich des Teichs im nördlichen Brachland feuert Ihr die Leuchtpistole zweimal aus der Ferne ab und /salutiert dann vor Zuchtmeister Fizzule, damit er freundlich wird.",
  "Al norte del estanque del norte de Los Baldíos, dispara dos veces la pistola de bengalas a distancia y luego /saludar al capataz Fizzule para que se vuelva amistoso.",
  "A nord dello stagno nel nord delle Savane, spara due volte con la pistola lanciarazzi da lontano, poi /saluta il caposquadra Fizzule perché diventi amichevole.",
  "К северу от пруда на севере Степей дважды выстрелите из ракетницы издалека, затем отдайте /салют надсмотрщику Физзулу, чтобы он стал дружелюбным.",
  "在贫瘠之地北部池塘以北，从远处发射两次信号枪，然后对监工菲祖勒 /敬礼，让他变为友善。")

t("Mission: Possible But Not Probable",
  "Volez la clé de la tour sur le contremaître Silixiz, videz la tour, battez Gallywix (élite, niveau 23) et ouvrez le coffre qu'il gardait (Crochetage 75).",
  "Pick pocket the tower key from Foreman Silixiz, clear the tower, defeat Gallywix (elite, level 23) and open the lockbox he guarded (Lockpicking 75).",
  "Stehlt den Turmschlüssel von Vorarbeiter Silixiz, räumt den Turm, besiegt Gallywix (Elite, Stufe 23) und öffnet die Kassette, die er bewachte (Schlossknacken 75).",
  "Roba la llave de la torre al capataz Silixiz, limpia la torre, derrota a Gallywix (élite, nivel 23) y abre la caja que guardaba (Forzar cerraduras 75).",
  "Borseggia la chiave della torre al caposquadra Silixiz, ripulisci la torre, sconfiggi Gallywix (élite, livello 23) e apri la cassetta che custodiva (Scassinare 75).",
  "Украдите ключ от башни у мастера Силиксиза, зачистите башню, убейте Галливикса (элита, 23 ур.) и откройте его сундучок (Взлом замков 75).",
  "从工头希利克斯身上偷取塔楼钥匙，清理塔楼，击败加里维克斯（精英，23 级），打开他守护的锁箱（开锁 75）。")

t("Hinott's Assistance",
  "Serge Hinott (Moulin-de-Tarren) prépare le remède : attendez qu'il ait fini, puis reparlez-lui.",
  "Serge Hinott (Tarren Mill) prepares the cure : wait until he is done, then talk to him again.",
  "Serge Hinott (Tarrens Mühle) bereitet das Heilmittel zu : wartet, bis er fertig ist, und sprecht dann erneut mit ihm.",
  "Serge Hinott (Molino Tarren) prepara la cura : espera a que termine y vuelve a hablarle.",
  "Serge Hinott (Mulino di Tarren) prepara la cura : aspetta che abbia finito, poi parlagli di nuovo.",
  "Серж Хинотт (Мельница Таррен) готовит лекарство: дождитесь окончания и снова поговорите с ним.",
  "瑟吉·希诺特（塔伦米尔）正在调制解药：等他做完再与他交谈。")

for nom in ("Seek out SI: 7", "Snatch and Grab"):
    t(nom,
      "Volez à la tire le calendrier sur le Maître des quais défias, au petit ponton au sud de Comté-de-l'Or (camouflage). Évitez son feu de camp : il brise le camouflage.",
      "Pick pocket the schedule from the Defias Dockmaster, at the small pier south of Goldshire (stealth). Avoid his campfire : it breaks stealth.",
      "Stehlt den Fahrplan vom Defias-Hafenmeister am kleinen Steg südlich von Goldhain (Verstohlenheit). Meidet sein Lagerfeuer : es bricht die Verstohlenheit.",
      "Roba el horario al Capitán del muelle Defias, en el pequeño embarcadero al sur de Villadorada (sigilo). Evita su fogata : rompe el sigilo.",
      "Borseggia l'orario al Capo dei moli Defias, al piccolo pontile a sud di Borgodoro (furtività). Evita il suo fuoco : rompe la furtività.",
      "Украдите расписание у портового начальника Братства у маленькой пристани к югу от Златоземья (незаметность). Избегайте его костра: он снимает незаметность.",
      "潜行偷窃闪金镇以南小码头的迪菲亚码头主管身上的时刻表。避开他的篝火：会打破潜行。")

t("The Apple Falls",
  "Volez à la tire le journal de Sethir l'Ancien (camouflage). Beaucoup de monstres autour : attendez le niveau 11 ou 12.",
  "Pick pocket Sethir the Ancient's journal (stealth). Many monsters around : wait until level 11 or 12.",
  "Stehlt Sethir dem Uralten sein Tagebuch (Verstohlenheit). Viele Monster ringsum : wartet bis Stufe 11 oder 12.",
  "Roba el diario de Sethir el Anciano (sigilo). Hay muchos monstruos alrededor : espera al nivel 11 o 12.",
  "Borseggia il diario di Sethir l'Antico (furtività). Molti mostri intorno : aspetta il livello 11 o 12.",
  "Украдите дневник Сетира Древнего (незаметность). Вокруг много монстров: дождитесь 11 или 12 уровня.",
  "潜行偷窃古树塞瑟尔的日记。周围怪物很多：等到 11 或 12 级。")

t("Mirror Lake",
  "Remplissez le flacon au lac Miroir, dans la forêt d'Elwynn (28.6, 61.4).",
  "Fill the flask at Mirror Lake, in Elwynn Forest (28.6, 61.4).",
  "Füllt die Flasche am Spiegelsee im Wald von Elwynn (28.6, 61.4).",
  "Llena el frasco en el Lago Espejo, en el Bosque de Elwynn (28.6, 61.4).",
  "Riempi la fiaschetta al Lago Specchio, nella Foresta di Elwynn (28.6, 61.4).",
  "Наполните флягу у Зеркального озера в Элвиннском лесу (28.6, 61.4).",
  "在艾尔文森林的镜湖装满瓶子（28.6, 61.4）。")

for nom in ("Investigate the Blue Recluse", "Investigate the Alchemist Shop"):
    t(nom,
      "Lisez l'Incantation dans la taverne (ou la boutique) : des créatures apparaissent. Utilisez un coffret sur chacune pendant qu'elle est étourdie ; il en faut 3.",
      "Read the Cantation in the tavern (or the shop) : creatures appear. Use a coffer on each one while it is stunned ; you need 3.",
      "Lest die Beschwörungsformel in der Taverne (oder dem Laden) : Kreaturen erscheinen. Benutzt an jeder, solange sie betäubt ist, eine Schatulle ; Ihr braucht 3.",
      "Lee el Ensalmo en la taberna (o la tienda) : aparecen criaturas. Usa un cofre sobre cada una mientras está aturdida ; necesitas 3.",
      "Leggi l'Incantesimo nella taverna (o nel negozio) : compaiono creature. Usa uno scrigno su ognuna mentre è stordita ; ne servono 3.",
      "Прочтите заклинание в таверне (или лавке): появятся существа. Пока каждое оглушено, примените к нему шкатулку; нужно 3.",
      "在酒馆（或店铺）里阅读咒文：会出现怪物。在每只被击晕时对它使用匣子；需要 3 个。")

t("Ur's Treatise on Shadow Magic",
  "Le livre est au sommet de la tour de Rougecrête (79, 49) ; inutile de battre l'élite du dernier étage. Gnolls et chiens brûlent le mana : métamorphosez les gnolls et tuez les chiens d'abord.",
  "The book is at the top of the Redridge tower (79, 49) ; no need to kill the elite on the top floor. Gnolls and dogs burn mana : polymorph the gnolls and kill the dogs first.",
  "Das Buch liegt oben im Turm im Rotkammgebirge (79, 49) ; den Elite im obersten Stock müsst Ihr nicht besiegen. Gnolle und Hunde verbrennen Mana : verwandelt die Gnolle und tötet zuerst die Hunde.",
  "El libro está en lo alto de la torre de las Montañas Crestagrana (79, 49) ; no hace falta matar al élite del último piso. Gnolls y perros queman maná : polimorfa a los gnolls y mata primero a los perros.",
  "Il libro è in cima alla torre dei Monti Crinalerosso (79, 49) ; non serve uccidere l'élite dell'ultimo piano. Gnoll e cani bruciano mana : trasforma gli gnoll e uccidi prima i cani.",
  "Книга на вершине башни в Красногорье (79, 49); элиту на верхнем этаже убивать не нужно. Гноллы и собаки сжигают ману: превращайте гноллов и убивайте собак первыми.",
  "书在赤脊山塔楼顶层（79, 49）；不必击杀顶层的精英。豺狼人和狗会燃烧法力：先变形豺狼人，先杀狗。")

t("Pristine Spider Silk",
  "Les bébés veuves noires à l'est du cimetière de Raven Hill (nord-ouest du Bois de la Pénombre) en laissent bien plus que les recluses du cimetière.",
  "Black Widow Hatchlings just east of Raven Hill Cemetery (northwest Duskwood) drop far more than the recluses in the cemetery.",
  "Schwarze-Witwen-Jungtiere östlich des Friedhofs von Rabenflucht (nordwestlicher Dämmerwald) lassen viel mehr fallen als die Einsiedlerspinnen auf dem Friedhof.",
  "Las crías de viuda negra al este del Cementerio de Cuervo (noroeste de Bosque del Ocaso) sueltan mucho más que las reclusas del cementerio.",
  "I piccoli di vedova nera a est del Cimitero di Colle dei Corvi (nord-ovest di Boscovespro) ne lasciano molti più dei ragni eremiti del cimitero.",
  "Детёныши черной вдовы к востоку от кладбища Вороньего Холма (северо-запад Сумеречного леса) роняют гораздо больше, чем пауки на самом кладбище.",
  "暮色森林西北乌鸦岭墓地以东的黑寡妇幼蛛掉落远多于墓地里的隐士蛛。")

t("Waters of Xavian",
  "Remontez la rivière au nord du pont de Bois-Brisé (Orneval) jusqu'à la cascade nord (75, 41), passez dessous et utilisez la fiole contre la paroi.",
  "Swim up the river north of the Splintertree bridge (Ashenvale) to the northern waterfall (75, 41), go under it and use the flask against the rock wall.",
  "Schwimmt den Fluss nördlich der Brücke von Splitterholz (Eschental) hinauf bis zum nördlichen Wasserfall (75, 41), taucht darunter und benutzt die Phiole an der Felswand.",
  "Remonta el río al norte del puente de Hachazo (Vallefresno) hasta la cascada norte (75, 41), pasa por debajo y usa el frasco contra la pared de roca.",
  "Risali il fiume a nord del ponte di Scheggialbero (Valtetra) fino alla cascata nord (75, 41), passaci sotto e usa la fiala contro la parete.",
  "Плывите вверх по реке к северу от моста у Расщепленного Дерева (Ясеневый лес) до северного водопада (75, 41), заплывите под него и примените флягу у скалы.",
  "从碎木岗哨（灰谷）北边的桥沿河向上游到北边的瀑布（75, 41），游到瀑布下，对着岩壁使用瓶子。")

t("Laughing Sisters",
  "Les dryades près de la retraite de Bois-de-Raie (Orneval, 58, 58) résistent aux éléments : les Arcanes marchent mieux. Évitez la tour blanche au nord-est.",
  "The dryads near Raynewood Retreat (Ashenvale, 58, 58) resist the elements : Arcane works better. Avoid the white tower to the northeast.",
  "Die Dryaden beim Rabenholzrefugium (Eschental, 58, 58) widerstehen den Elementen : Arkan wirkt besser. Meidet den weißen Turm im Nordosten.",
  "Las dríades cerca del Refugio Bosque Raynewood (Vallefresno, 58, 58) resisten los elementos : Arcano funciona mejor. Evita la torre blanca al noreste.",
  "Le driadi vicino al Rifugio di Boscoraggiante (Valtetra, 58, 58) resistono agli elementi : l'Arcano funziona meglio. Evita la torre bianca a nord-est.",
  "Дриады у Приюта Рейнвуд (Ясеневый лес, 58, 58) сопротивляются стихиям: лучше работает тайная магия. Избегайте белой башни на северо-востоке.",
  "灰谷雷恩伍德避难所附近（58, 58）的树妖抵抗元素：奥术更好用。避开东北的白塔。")

t("Get the Scoop",
  "Ciblez « Plucky » Johnson, le petit poulet gris près de la rampe de la tour (Mille pointes, 79, 75), faites /beckon puis parlez-lui.",
  "Target « Plucky » Johnson, the small grey chicken near the tower ramp (Thousand Needles, 79, 75), use /beckon then talk to him.",
  "Nehmt « Plucky » Johnson ins Ziel, das kleine graue Huhn bei der Turmrampe (Tausend Nadeln, 79, 75), nutzt /beckon und sprecht dann mit ihm.",
  "Selecciona a « Plucky » Johnson, el pollito gris junto a la rampa de la torre (Las Mil Agujas, 79, 75), usa /beckon y háblale.",
  "Seleziona « Plucky » Johnson, il pulcino grigio vicino alla rampa della torre (Millepicchi, 79, 75), usa /beckon poi parlagli.",
  "Возьмите в цель «Плаки» Джонсона, серую курочку у пандуса башни (Тысяча Игл, 79, 75), используйте /beckon и поговорите с ним.",
  "选中塔楼坡道旁的小灰鸡“小勇敢”约翰逊（千针石林，79, 75），使用 /beckon，然后与他交谈。")

t("Rituals of Power",
  "Le livre est sur une étagère à gauche, au début du grand couloir de la Bibliothèque du Monastère écarlate (en groupe).",
  "The book is on a shelf on the left, at the start of the long hall of the Scarlet Monastery Library (group).",
  "Das Buch steht links in einem Regal am Anfang des langen Gangs der Bibliothek des Scharlachroten Klosters (Gruppe).",
  "El libro está en una estantería a la izquierda, al principio del gran pasillo de la Biblioteca del Monasterio Escarlata (en grupo).",
  "Il libro è su uno scaffale a sinistra, all'inizio del lungo corridoio della Biblioteca del Monastero Scarlatto (in gruppo).",
  "Книга на полке слева в начале длинного зала Библиотеки Монастыря Алого ордена (группа).",
  "书在血色修道院图书馆长廊开头左侧的书架上（组队）。")

t("Items of Power",
  "Le jade s'achète à l'hôtel des ventes. Tuez des trolls Witherbark (Hautes-terres d'Arathi, vers 65, 65) pour 10 bâtons-totems, puis au Cercle du lien extérieur (52, 50) tirez les trois élémentaires un par un, montez sur la pierre du milieu et utilisez les bâtons : la foudre frappe, ramassez la ronce.",
  "Buy the jade at the auction house. Kill Witherbark trolls (Arathi Highlands, around 65, 65) for 10 totem sticks, then at the Circle of Outer Binding (52, 50) pull the three elementals one by one, stand on the middle stone and use the sticks : lightning strikes, loot the bramble.",
  "Kauft die Jade im Auktionshaus. Tötet Trolle der Bleichborken (Arathihochland, um 65, 65) für 10 Totemstöcke, zieht dann am Äußeren Bannkreis (52, 50) die drei Elementare einzeln, stellt Euch auf den mittleren Stein und benutzt die Stöcke : der Blitz schlägt ein, nehmt den Dornenzweig.",
  "Compra el jade en la casa de subastas. Mata trols Secacorteza (Tierras Altas de Arathi, hacia 65, 65) para 10 palos de tótem, luego en el Círculo de Vínculo Exterior (52, 50) atrae a los tres elementales uno a uno, súbete a la piedra central y usa los palos : cae el rayo, recoge la zarza.",
  "Compra la giada alla casa d'aste. Uccidi troll Scorzasecca (Altopiani d'Arathi, verso 65, 65) per 10 bastoni-totem, poi al Cerchio del Vincolo Esterno (52, 50) attira i tre elementali uno alla volta, sali sulla pietra centrale e usa i bastoni : cade il fulmine, raccogli il rovo.",
  "Нефрит купите на аукционе. Убивайте троллей Сухокожих (Арати, около 65, 65) ради 10 тотемных палок, затем у Внешнего круга связывания (52, 50) выманивайте трёх элементалей по одному, встаньте на центральный камень и используйте палки: ударит молния, заберите колючку.",
  "玉石在拍卖行购买。在阿拉希高地（约 65, 65）击杀枯木巨魔获取 10 根图腾棒，然后在外围束缚法阵（52, 50）逐个拉出三只元素，站上中间的石头使用图腾棒：闪电落下后拾取荆棘。")

t("The Infernal Orb",
  "Les Invocateurs de la Lame ardente au sud de la Désolace (50, 77) laissent l'orbe : tuez leur diablotin d'abord, et attention aux Vierges du Néant qui vont par deux.",
  "Burning Blade Summoners in southern Desolace (50, 77) drop the orb : kill their imp first, and watch out for Nether Maidens, which come in pairs.",
  "Beschwörer der Brennenden Klinge im Süden von Desolace (50, 77) lassen die Kugel fallen : tötet zuerst ihren Wichtel und achtet auf die Nethermaiden, die zu zweit kommen.",
  "Los Invocadores del Filo Ardiente al sur de Desolace (50, 77) sueltan el orbe : mata primero a su diablillo y cuidado con las Doncellas abisales, que van en pareja.",
  "Gli Evocatori della Lama Ardente nel sud di Desolanda (50, 77) lasciano il globo : uccidi prima il loro imp e attenzione alle Fanciulle del Fatuo, che vanno in coppia.",
  "Призыватели Пылающего Клинка на юге Пустошей (50, 77) роняют сферу: сначала убейте их беса и остерегайтесь дев Пустоты, которые ходят парами.",
  "凄凉之地南部（50, 77）的燃刃召唤者掉落宝珠：先杀它们的小鬼，小心成对出现的虚空少女。")

t("The Exorcism",
  "Un démon élite de niveau 40 apparaît dans le jardin : vous avez 3 minutes. Préparez-vous (gemme de mana, potions), tirez de loin, kitez avec Nova de givre et Transfert, puis rentrez rendre la quête avant la fin du temps. Si ça tourne mal, abandonnez et reprenez-la.",
  "A level 40 elite demon appears in the garden : you have 3 minutes. Prepare (mana gem, potions), pull from range, kite with Frost Nova and Blink, then go inside to turn in before time runs out. If it goes badly, abandon and take it again.",
  "Ein Elite-Dämon der Stufe 40 erscheint im Garten : Ihr habt 3 Minuten. Bereitet Euch vor (Manaedelstein, Tränke), greift aus der Ferne an, lauft mit Frostnova und Blinzeln davon und gebt die Quest drinnen ab, bevor die Zeit abläuft. Läuft es schlecht, brecht ab und nehmt sie erneut an.",
  "Un demonio élite de nivel 40 aparece en el jardín : tienes 3 minutos. Prepárate (gema de maná, pociones), atácalo a distancia, aléjalo con Nova de Escarcha y Traslación y entra a entregar la misión antes de que acabe el tiempo. Si va mal, abandónala y vuelve a aceptarla.",
  "Un demone élite di livello 40 appare nel giardino : hai 3 minuti. Preparati (gemma di mana, pozioni), attacca da lontano, tienilo a distanza con Nova del Gelo e Traslazione, poi entra a consegnare prima che scada il tempo. Se va male, abbandona e riprendi la missione.",
  "В саду появится элитный демон 40 уровня: у вас 3 минуты. Подготовьтесь (самоцвет маны, зелья), атакуйте издалека, уходите Кольцом льда и Скачком, затем сдайте задание в доме до конца времени. Если что-то пошло не так, откажитесь и возьмите заново.",
  "花园里会出现一个 40 级精英恶魔：你有 3 分钟。准备好（法力宝石、药水），远程开怪，用冰霜新星和闪现放风筝，然后在时间结束前进屋交任务。情况不妙就放弃后重新接。")

t("Power in Uldaman",
  "La Sentinelle d'obsidienne est derrière la première porte d'Uldaman (entrée arrière, Terres ingrates 67, 44). Elle renvoie les sorts ciblés : Cône de froid, Explosion des arcanes ou baguette. Groupe conseillé.",
  "The Obsidian Sentinel is behind the first door of Uldaman (back entrance, Badlands 67, 44). It reflects targeted spells : use Cone of Cold, Arcane Explosion or your wand. Group recommended.",
  "Der Obsidianwächter steht hinter der ersten Tür von Uldaman (Hintereingang, Ödland 67, 44). Er reflektiert gezielte Zauber : Kältekegel, Arkane Explosion oder Zauberstab. Gruppe empfohlen.",
  "El Centinela de obsidiana está tras la primera puerta de Uldaman (entrada trasera, Tierras Inhóspitas 67, 44). Refleja los hechizos con objetivo : usa Cono de frío, Deflagración Arcana o tu varita. Se recomienda grupo.",
  "La Sentinella d'Ossidiana è dietro la prima porta di Uldaman (ingresso posteriore, Maleterre 67, 44). Riflette gli incantesimi mirati : usa Cono di Gelo, Esplosione Arcana o la bacchetta. Gruppo consigliato.",
  "Обсидиановый страж за первой дверью Ульдамана (задний вход, Бесплодные земли 67, 44). Он отражает направленные заклинания: Конус холода, Чародейский взрыв или жезл. Лучше группой.",
  "黑曜石哨兵在奥达曼第一道门后（后门入口，荒芜之地 67, 44）。它会反射指向性法术：用冰锥术、魔爆术或魔杖。建议组队。")

t("Mana Surges",
  "Vous avez 10 minutes pour tuer 12 Surtensions de mana devant la hutte : Atténuation de la magie, puis une à la fois avec Boule de feu de loin.",
  "You have 10 minutes to kill 12 Mana Surges outside the hut : Dampen Magic, then one at a time with Fireball from range.",
  "Ihr habt 10 Minuten, um 12 Manawogen vor der Hütte zu töten : Magie dämpfen, dann eine nach der anderen mit Feuerball aus der Ferne.",
  "Tienes 10 minutos para matar 12 Oleadas de maná fuera de la cabaña : Amortiguar magia, y luego una a una con Bola de Fuego a distancia.",
  "Hai 10 minuti per uccidere 12 Ondate di Mana fuori dalla capanna : Smorza Magia, poi una alla volta con Palla di Fuoco da lontano.",
  "У вас 10 минут, чтобы убить 12 всплесков маны у хижины: Ослабление магии, затем по одному Огненным шаром издалека.",
  "你有 10 分钟在小屋外杀死 12 个法力涌动：先上魔法抑制，再远程用火球术逐个击杀。")

t("Magecraft",
  "Sanath Lim-yo (Azshara, 28, 50) vous téléporte en haut de la falaise, jusqu'à la tour de l'archimage Xylem.",
  "Sanath Lim-yo (Azshara, 28, 50) teleports you to the clifftop, up to Archmage Xylem's tower.",
  "Sanath Lim-yo (Azshara, 28, 50) teleportiert Euch auf die Klippe bis zum Turm von Erzmagier Xylem.",
  "Sanath Lim-yo (Azshara, 28, 50) te teletransporta a lo alto del acantilado, hasta la torre del archimago Xylem.",
  "Sanath Lim-yo (Azshara, 28, 50) ti teletrasporta in cima alla scogliera, fino alla torre dell'Arcimago Xylem.",
  "Санат Лим-йо (Азшара, 28, 50) телепортирует вас на вершину утёса, к башне верховного мага Ксилема.",
  "萨纳斯·林约（艾萨拉，28, 50）会把你传送到悬崖顶上，大法师希尔莱姆的塔。")

t("Magic Dust",
  "Les Récupérateurs et Arpenteurs elfes de sang du camp thalassien (Azshara, 55, 28) laissent la poussière : restez sur le haut du camp et tirez-les un par un.",
  "Blood elf Reclaimers and Surveyors at the Thalassian Base Camp (Azshara, 55, 28) drop the dust : stay on the upper level and pull them one at a time.",
  "Blutelfische Rückgewinner und Vermesser im Thalassischen Basislager (Azshara, 55, 28) lassen den Staub fallen : bleibt oben und zieht sie einzeln.",
  "Los Reclamadores y Agrimensores elfos de sangre del Campamento Thalassiano (Azshara, 55, 28) sueltan el polvo : quédate arriba y atráelos uno a uno.",
  "I Recuperatori e Agrimensori elfi del sangue del Campo Base Thalassiano (Azshara, 55, 28) lasciano la polvere : resta in alto e attirali uno alla volta.",
  "Пыль роняют эльфы крови, мелиораторы и топографы из Талассийского лагеря (Азшара, 55, 28): держитесь наверху и выманивайте по одному.",
  "萨拉斯营地（艾萨拉，55, 28）的血精灵开垦者和勘测员掉落魔尘：待在营地上层，逐个拉怪。")

t("The Siren's Coral",
  "Les Sirènes Fouette-bile des ruines d'Eldarath (Azshara, 36, 55) ou de la plage du Sud (46, 65) laissent le corail.",
  "Spitelash Sirens in the Ruins of Eldarath (Azshara, 36, 55) or on Southridge Beach (46, 65) drop the coral.",
  "Sirenen der Peitschennarben in den Ruinen von Eldarath (Azshara, 36, 55) oder am Südkammstrand (46, 65) lassen die Koralle fallen.",
  "Las Sirenas Latigoscuro de las Ruinas de Eldarath (Azshara, 36, 55) o de la Playa Crestasur (46, 65) sueltan el coral.",
  "Le Sirene Frustarabbia delle Rovine di Eldarath (Azshara, 36, 55) o della Spiaggia Crestasud (46, 65) lasciano il corallo.",
  "Коралл роняют сирены Хлещущего Хвоста в руинах Эльдарата (Азшара, 36, 55) или на пляже Южного Хребта (46, 65).",
  "埃达拉斯废墟（艾萨拉，36, 55）或南山海滩（46, 65）的鞭笞者海妖掉落珊瑚。")

t("Destroy Morphaz",
  "Morphaz est un dragon vert du Temple d'Atal'Hakkar (en groupe), lié à un second dragon. Prenez les autres quêtes du temple avant d'y aller.",
  "Morphaz is a green dragon in the Temple of Atal'Hakkar (group), linked to a second dragon. Pick up the temple's other quests before going.",
  "Morphaz ist ein grüner Drache im Tempel von Atal'Hakkar (Gruppe), verbunden mit einem zweiten Drachen. Nehmt vorher die anderen Quests des Tempels an.",
  "Morphaz es un dragón verde del Templo de Atal'Hakkar (en grupo), unido a un segundo dragón. Recoge antes las demás misiones del templo.",
  "Morphaz è un drago verde nel Tempio di Atal'Hakkar (in gruppo), legato a un secondo drago. Prendi prima le altre missioni del tempio.",
  "Морфаз: зелёный дракон в Храме Атал'Хаккара (группа), связанный со вторым драконом. Перед походом возьмите другие задания храма.",
  "摩弗拉斯是阿塔哈卡神庙里的绿龙（组队），与另一条龙相连。去之前先接神庙的其他任务。")

for nom in ("Fire Sapta", "Call of Fire"):
    t(nom,
      "Le dernier geste se fait en hauteur : buvez le Sapta de feu près de la pierre des esprits, battez l'élémentaire de feu qui apparaît, puis utilisez le brasier tout proche avec ce qu'il laisse.",
      "The last step happens up high : drink the Fire Sapta near the spirit rock, defeat the fire elemental that appears, then use the nearby brazier with what it drops.",
      "Der letzte Schritt findet oben statt : trinkt das Feuersapta beim Geisterfelsen, besiegt den erscheinenden Feuerelementar und benutzt dann mit seiner Beute die nahe Kohlenpfanne.",
      "El último paso es en lo alto : bebe la Sapta de fuego junto a la roca de los espíritus, derrota al elemental de fuego que aparece y usa el brasero cercano con lo que suelta.",
      "L'ultimo passo si fa in alto : bevi la Sapta del fuoco vicino alla roccia degli spiriti, sconfiggi l'elementale del fuoco che appare, poi usa il braciere vicino con ciò che lascia.",
      "Последний шаг наверху: выпейте Сапту огня у камня духов, победите появившегося огненного элементаля и используйте ближайшую жаровню с тем, что он оставит.",
      "最后一步在高处：在灵魂之石旁喝下火焰精华，击败出现的火元素，然后用它掉落的东西点燃附近的火盆。")

t("Call of Water",
  "Une longue suite d'allers-retours entre plusieurs zones, qui finit par un Manifestation de l'eau à battre : faites-la au fil de vos autres quêtes.",
  "A long chain of trips between several zones, ending with a Manifestation of Water to defeat : do it alongside your other quests.",
  "Eine lange Reihe von Wegen zwischen mehreren Zonen, am Ende besiegt Ihr eine Manifestation des Wassers : erledigt sie neben Euren anderen Quests.",
  "Una larga cadena de viajes entre varias zonas, que termina con una Manifestación de agua que derrotar : hazla junto a tus otras misiones.",
  "Una lunga catena di viaggi tra più zone, che finisce con una Manifestazione dell'Acqua da sconfiggere : falla insieme alle altre missioni.",
  "Длинная цепочка поездок по нескольким зонам, в конце нужно победить Проявление воды: выполняйте её вместе с другими заданиями.",
  "在多个区域间往返的长任务链，最后要击败水之显形：和其他任务一起顺路做。")

t("The Tempest's Weapons",
  "Difficile : sous le pic de Sombrenuée (Mille pointes), quatre vagues élites (certaines insensibles à la Nature), puis deux chefs. Venez en groupe ou à un niveau plus élevé.",
  "Hard : beneath Darkcloud Pinnacle (Thousand Needles), four elite waves (some immune to Nature), then two bosses. Come in a group or at a higher level.",
  "Schwer : unter dem Dunkelwolkengipfel (Tausend Nadeln) vier Elite-Wellen (einige immun gegen Natur), dann zwei Bosse. Kommt in einer Gruppe oder auf höherer Stufe.",
  "Difícil : bajo el Pináculo Nubenegra (Las Mil Agujas), cuatro oleadas élite (algunas inmunes a Naturaleza) y luego dos jefes. Ven en grupo o con más nivel.",
  "Difficile : sotto il Picco Nubescura (Millepicchi), quattro ondate élite (alcune immuni alla Natura), poi due capi. Vieni in gruppo o a un livello più alto.",
  "Сложно: под Пиком Темного Облака (Тысяча Игл) четыре элитные волны (некоторые невосприимчивы к природе), затем два босса. Приходите группой или на более высоком уровне.",
  "困难：在千针石林黑云峰下有四波精英（部分免疫自然），然后两个首领。组队或等级更高再来。")

t("Seeking Strahad",
  "Strahad Farsan est à Ratchet.",
  "Strahad Farsan is in Ratchet.",
  "Strahad Farsan ist in Ratschet.",
  "Strahad Farsan está en Trinquete.",
  "Strahad Farsan è a Porto Paranco.",
  "Страхад Фарсан находится в Кабестане.",
  "斯特哈德·法尔萨在棘齿城。")

t("Mage-tastic Gizmonitor",
  "Le petit coffre est dans la hutte de droite, au nord de Gnomeregan (Dun Morogh, 27, 36). Dangereux seul au niveau 10 : lépreux et patrouilles ; la Métamorphose aide à ramasser en combat ou à fuir.",
  "The small chest is in the hut on the right, north of Gnomeregan (Dun Morogh, 27, 36). Dangerous alone at level 10 : lepers and patrols ; Polymorph helps to loot in combat or to escape.",
  "Die kleine Truhe steht in der rechten Hütte nördlich von Gnomeregan (Dun Morogh, 27, 36). Allein auf Stufe 10 gefährlich : Lepragnome und Patrouillen ; Verwandlung hilft beim Plündern im Kampf oder zur Flucht.",
  "El cofre pequeño está en la cabaña de la derecha, al norte de Gnomeregan (Dun Morogh, 27, 36). Peligroso en solitario a nivel 10 : leprosos y patrullas ; Polimorfia ayuda a saquear en combate o a huir.",
  "Il piccolo forziere è nella capanna a destra, a nord di Gnomeregan (Dun Morogh, 27, 36). Pericoloso da solo al livello 10 : lebbrosi e pattuglie ; Metamorfosi aiuta a raccogliere in combattimento o a fuggire.",
  "Маленький сундук в хижине справа, к северу от Гномрегана (Дун Морог, 27, 36). Одному на 10 уровне опасно: прокаженные и патрули; Превращение помогает забрать в бою или уйти.",
  "小箱子在诺莫瑞根北边右侧的小屋里（丹莫罗，27, 36）。10 级单人很危险：麻风侏儒和巡逻；变形术可帮你在战斗中拾取或逃跑。")

t("Gathering Materials",
  "Les gemmes tombent sur les humains de Dalaran autour d'Ambermill (forêt des Pins-Argentés), ou sont dans les caisses de la Ligue des mineurs de la mine de Rivargent (nord du Loch Modan).",
  "The gems drop from Dalaran humans around Ambermill (Silverpine Forest), or are in the Miners' League crates of Silver Stream Mine (northern Loch Modan).",
  "Die Edelsteine fallen bei den Menschen von Dalaran um Ambermühle (Silberwald) oder liegen in den Kisten der Forscherliga in der Silberbachmine (nördliches Loch Modan).",
  "Las gemas las sueltan los humanos de Dalaran alrededor de Molino Ámbar (Bosque de Argénteos), o están en las cajas de la Liga de Mineros de la Mina Arroyoplata (norte de Loch Modan).",
  "Le gemme le lasciano gli umani di Dalaran attorno a Mulino d'Ambra (Selva Pinargento), oppure sono nelle casse della Lega dei Minatori nella Miniera di Fiumargento (nord di Loch Modan).",
  "Самоцветы падают с людей Даларана у Янтарной мельницы (Серебряный бор) или лежат в ящиках Лиги шахтёров в руднике Серебряного Ручья (север Лок Модана).",
  "宝石由银松森林琥珀磨坊附近的达拉然人类掉落，或在洛克莫丹北部银溪矿洞的矿工联盟箱子里。")

t("Boughs in the Wind",
  "L'objet est en 48.5, 68.2 sur l'île de Zéphyr ; la baguette mérite d'être faite tôt.",
  "The item is at 48.5, 68.2 on Zephyr's Isle ; the wand is worth getting early.",
  "Der Gegenstand liegt bei 48.5, 68.2 auf der Zephyrinsel ; der Zauberstab lohnt sich früh.",
  "El objeto está en 48.5, 68.2 en la Isla de Céfiro ; la varita merece hacerse pronto.",
  "L'oggetto è a 48.5, 68.2 sull'Isola di Zefiro ; la bacchetta conviene farla presto.",
  "Предмет находится в 48.5, 68.2 на острове Зефира; жезл стоит получить пораньше.",
  "物品在西风岛 48.5, 68.2；这根魔杖值得尽早拿到。")

t("Strength and Mercy",
  "La grotte est vers le centre de l'île de Zéphyr (53, 64) : entrez par le nord et battez Ur'endra.",
  "The cave is near the center of Zephyr's Isle (53, 64) : enter from the north and defeat Ur'endra.",
  "Die Höhle liegt nahe der Mitte der Zephyrinsel (53, 64) : betretet sie von Norden und besiegt Ur'endra.",
  "La cueva está cerca del centro de la Isla de Céfiro (53, 64) : entra por el norte y derrota a Ur'endra.",
  "La grotta è vicino al centro dell'Isola di Zefiro (53, 64) : entra da nord e sconfiggi Ur'endra.",
  "Пещера у центра острова Зефира (53, 64): входите с севера и победите Ур'эндру.",
  "洞穴在西风岛中部附近（53, 64）：从北面进入，击败乌恩德拉。")

t("Fragmented Magic",
  "Métamorphosez une naga Fouette-bile dans les ruines d'Eldarath : le mouton se divise en clones de 150 points de vie. Tuez-en 50 avec Nova de givre et Explosion des arcanes.",
  "Polymorph a Spitelash naga in the Ruins of Eldarath : the sheep splits into clones with 150 health. Kill 50 of them with Frost Nova and Arcane Explosion.",
  "Verwandelt einen Naga der Peitschennarben in den Ruinen von Eldarath : das Schaf teilt sich in Klone mit 150 Gesundheit. Tötet 50 mit Frostnova und Arkaner Explosion.",
  "Polimorfa a una naga Latigoscuro en las Ruinas de Eldarath : la oveja se divide en clones de 150 de salud. Mata 50 con Nova de Escarcha y Deflagración Arcana.",
  "Trasforma una naga Frustarabbia nelle Rovine di Eldarath : la pecora si divide in cloni da 150 punti vita. Uccidine 50 con Nova del Gelo ed Esplosione Arcana.",
  "Превратите нагу Хлещущего Хвоста в руинах Эльдарата: овца распадётся на клонов по 150 здоровья. Убейте 50 Кольцом льда и Чародейским взрывом.",
  "在埃达拉斯废墟变形一只鞭笞者纳迦：绵羊会分裂成 150 生命的复制体。用冰霜新星和魔爆术杀死 50 个。")
