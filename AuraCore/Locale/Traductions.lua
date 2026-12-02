local _, NS = ...

-- Langues d'AuraCore : francais et anglais dans le code (T(fr, en)), les
-- cinq autres ici, cherchees par le texte anglais. La langue est celle de la
-- suite (reglages generaux), sinon celle du jeu.

local TRAD = {}
NS.TRAD = TRAD

local CORRESPONDANCE = { esMX = "esES", zhTW = "zhCN", enGB = "enUS" }
local function Langue()
    local S = _G.CoreSuite
    if S and S.Langue then return S.Langue() end
    local code = (GetLocale and GetLocale()) or "enUS"
    return CORRESPONDANCE[code] or code
end

function NS.T(fr, en)
    local code = Langue()
    if code == "frFR" then return fr end
    local t = TRAD[code]
    return (t and t[en]) or en
end

TRAD.deDE = {
    ["beta"] = "Beta",
    ["Food"] = "Essen", ["Flask or elixir"] = "Fläschchen oder Elixier", ["Debuff"] = "Schwächung", ["Buff"] = "Stärkung",
    ["Potion"] = "Trank", ["In your bags : "] = "In deinen Taschen : ", ["Given by : "] = "Gewirkt von : ",
    ["Active"] = "Aktiv", ["Missing"] = "Fehlt", ["Active : "] = "Aktiv : ", ["State read before combat."] = "Zustand vor dem Kampf gelesen.",
    ["Balanced"] = "Ausgewogen", ["In a row"] = "Hintereinander", ["Reserved places"] = "Feste Plätze",
    ["Active icons spread over the whole free arc. Two icons : facing each other. They all move when one comes or goes."] = "Aktive Symbole verteilen sich über den ganzen freien Bogen. Zwei Symbole : einander gegenüber. Alle verschieben sich, wenn eines kommt oder geht.",
    ["Active icons follow one another, side by side, from the starting point. Nothing is reserved : your aspect only shows when active."] = "Aktive Symbole folgen nebeneinander ab dem Startpunkt. Nichts ist reserviert : dein Aspekt erscheint nur, wenn er aktiv ist.",
    ["What you put on yourself (aspect, aura, armour) has its own place, greyed when missing. Procs follow, each in its place."] = "Was du dir selbst gibst (Aspekt, Aura, Rüstung) hat einen festen Platz, grau wenn es fehlt. Procs folgen, jeder an seinem Platz.",
    ["Activate"] = "Aktivieren", ["Layout"] = "Anordnung", ["Top"] = "Oben", ["Right"] = "Rechts", ["Bottom"] = "Unten", ["Left"] = "Links",
    ["Clockwise"] = "Im Uhrzeigersinn", ["Counterclockwise"] = "Gegen den Uhrzeigersinn", ["Icon layout"] = "Anordnung der Symbole",
    ["How the icons outside the reserved quarters are placed : what you put on yourself and what procs."] = "Wie die Symbole außerhalb der reservierten Viertel angeordnet werden : was du dir selbst gibst und was auslöst.",
    ["Starting point"] = "Startpunkt", ["Direction"] = "Richtung", ["The ring"] = "Der Ring", ["Small"] = "Klein", ["Medium"] = "Mittel", ["Large"] = "Groß",
    ["Inside the icon"] = "Im Symbol", ["Outside the icon"] = "Außerhalb des Symbols", ["Hidden"] = "Ausgeblendet",
    ["Decreasing"] = "Abnehmend", ["Increasing"] = "Zunehmend", ["Top quarter"] = "Oberes Viertel", ["Right quarter"] = "Rechtes Viertel",
    ["Bottom quarter"] = "Unteres Viertel", ["Left quarter"] = "Linkes Viertel", ["The ring around your character"] = "Der Ring um deinen Charakter",
    ["Sixteen fixed places in a circle around your character. In colour what is active, in grey what is missing. Hover an icon to see what it is."] = "Sechzehn feste Plätze im Kreis um deinen Charakter. Farbig, was aktiv ist, grau, was fehlt. Fahre über ein Symbol, um zu sehen, was es ist.",
    ["Show the ring"] = "Ring anzeigen", ["Icon size"] = "Symbolgröße", ["Height on screen"] = "Höhe auf dem Bildschirm", ["Minimum radius"] = "Mindestradius",
    ["Ring opacity"] = "Deckkraft des Rings", ["Time left"] = "Restzeit", ["Duration circle"] = "Dauerkreis", ["Food, flask and potion"] = "Essen, Fläschchen und Trank",
    ["Their place"] = "Ihr Platz", ["Buffs your group can give"] = "Stärkungen deiner Gruppe",
    ["/auracore off hides everything, /auracore on shows it again."] = "/auracore off blendet alles aus, /auracore on zeigt es wieder.",
    ["Debuffs"] = "Schwächungen", ["Inside the ring"] = "Innerhalb des Rings", ["Outside the ring"] = "Außerhalb des Rings", ["Smaller"] = "Kleiner",
    ["Same as the ring"] = "Wie der Ring", ["Larger"] = "Größer", ["Top right"] = "Oben rechts", ["Bottom right"] = "Unten rechts",
    ["Bottom left"] = "Unten links", ["Top left"] = "Oben links",
    ["On their own circle, around or inside the ring, never touching it. The first one takes place 1, the next place 2, and so on."] = "Auf einem eigenen Kreis, um den Ring oder in ihm, ohne ihn je zu berühren. Die erste nimmt Platz 1, die nächste Platz 2 und so weiter.",
    ["Separate circle"] = "Eigener Kreis", ["Position"] = "Position", ["Ring shown"] = "Ring angezeigt", ["Layout of the other icons"] = "Anordnung der übrigen Symbole",
    ["The suite"] = "Die Suite", ["Get the complete suite on CurseForge :"] = "Die komplette Suite gibt es auf CurseForge :",
    ["Click the address, then Ctrl+C (Cmd+C on Mac) to copy it."] = "Klicke auf die Adresse und kopiere sie mit Strg+C (Cmd+C auf dem Mac).",
    ["AuraCore is part of Forever SagaCore, a suite of add-ons for WoW Forever : crafting and professions (CraftCore), quests and routes (QuestCore), map and services (MapCore), legacy (LegacyCore). Installed together, they share one window, the same settings and the same gamepad controls."] = "AuraCore gehört zu Forever SagaCore, einer Add-on-Suite für WoW Forever : Herstellung und Berufe (CraftCore), Quests und Routen (QuestCore), Karte und Dienste (MapCore), Vermächtnis (LegacyCore). Zusammen installiert teilen sie ein Fenster, dieselben Einstellungen und dieselbe Gamepad-Steuerung.",
    ["in combat"] = "im Kampf", ["out of combat"] = "außerhalb des Kampfes", ["not read yet"] = "noch nicht gelesen",
}

TRAD.esES = {
    ["beta"] = "beta",
    ["Food"] = "Comida", ["Flask or elixir"] = "Frasco o elixir", ["Debuff"] = "Perjuicio", ["Buff"] = "Beneficio",
    ["Potion"] = "Poción", ["In your bags : "] = "En tus bolsas : ", ["Given by : "] = "Lo da : ",
    ["Active"] = "Activo", ["Missing"] = "Falta", ["Active : "] = "Activo : ", ["State read before combat."] = "Estado leído antes del combate.",
    ["Balanced"] = "Equilibrada", ["In a row"] = "En fila", ["Reserved places"] = "Lugares reservados",
    ["Active icons spread over the whole free arc. Two icons : facing each other. They all move when one comes or goes."] = "Los iconos activos se reparten por todo el arco libre. Dos iconos : uno frente al otro. Todos se mueven cuando uno llega o se va.",
    ["Active icons follow one another, side by side, from the starting point. Nothing is reserved : your aspect only shows when active."] = "Los iconos activos se siguen, uno al lado del otro, desde el punto de partida. Nada está reservado : tu aspecto solo aparece si está activo.",
    ["What you put on yourself (aspect, aura, armour) has its own place, greyed when missing. Procs follow, each in its place."] = "Lo que te pones tú mismo (aspecto, aura, armadura) tiene su lugar, en gris si falta. Los procs siguen, cada uno en su sitio.",
    ["Activate"] = "Activar", ["Layout"] = "Disposición", ["Top"] = "Arriba", ["Right"] = "Derecha", ["Bottom"] = "Abajo", ["Left"] = "Izquierda",
    ["Clockwise"] = "Horario", ["Counterclockwise"] = "Antihorario", ["Icon layout"] = "Disposición de los iconos",
    ["How the icons outside the reserved quarters are placed : what you put on yourself and what procs."] = "Cómo se colocan los iconos fuera de los cuartos reservados : lo que te pones tú mismo y lo que se activa.",
    ["Starting point"] = "Punto de partida", ["Direction"] = "Sentido", ["The ring"] = "El anillo", ["Small"] = "Pequeño", ["Medium"] = "Mediano", ["Large"] = "Grande",
    ["Inside the icon"] = "Dentro del icono", ["Outside the icon"] = "Fuera del icono", ["Hidden"] = "Oculta",
    ["Decreasing"] = "Decreciente", ["Increasing"] = "Creciente", ["Top quarter"] = "Cuarto superior", ["Right quarter"] = "Cuarto derecho",
    ["Bottom quarter"] = "Cuarto inferior", ["Left quarter"] = "Cuarto izquierdo", ["The ring around your character"] = "El anillo alrededor de tu personaje",
    ["Sixteen fixed places in a circle around your character. In colour what is active, in grey what is missing. Hover an icon to see what it is."] = "Dieciséis lugares fijos en círculo alrededor de tu personaje. En color lo activo, en gris lo que falta. Pasa el ratón por un icono para ver qué es.",
    ["Show the ring"] = "Mostrar el anillo", ["Icon size"] = "Tamaño de los iconos", ["Height on screen"] = "Altura en pantalla", ["Minimum radius"] = "Radio mínimo",
    ["Ring opacity"] = "Opacidad del anillo", ["Time left"] = "Tiempo restante", ["Duration circle"] = "Círculo de duración", ["Food, flask and potion"] = "Comida, frasco y poción",
    ["Their place"] = "Su lugar", ["Buffs your group can give"] = "Beneficios de tu grupo",
    ["/auracore off hides everything, /auracore on shows it again."] = "/auracore off lo oculta todo, /auracore on lo vuelve a mostrar.",
    ["Debuffs"] = "Perjuicios", ["Inside the ring"] = "Dentro del anillo", ["Outside the ring"] = "Fuera del anillo", ["Smaller"] = "Más pequeños",
    ["Same as the ring"] = "Como el anillo", ["Larger"] = "Más grandes", ["Top right"] = "Arriba a la derecha", ["Bottom right"] = "Abajo a la derecha",
    ["Bottom left"] = "Abajo a la izquierda", ["Top left"] = "Arriba a la izquierda",
    ["On their own circle, around or inside the ring, never touching it. The first one takes place 1, the next place 2, and so on."] = "En su propio círculo, alrededor o dentro del anillo, sin tocarlo nunca. El primero ocupa el lugar 1, el siguiente el 2, y así sucesivamente.",
    ["Separate circle"] = "Círculo aparte", ["Position"] = "Posición", ["Ring shown"] = "Anillo visible", ["Layout of the other icons"] = "Disposición de los demás iconos",
    ["The suite"] = "La suite", ["Get the complete suite on CurseForge :"] = "Consigue la suite completa en CurseForge :",
    ["Click the address, then Ctrl+C (Cmd+C on Mac) to copy it."] = "Haz clic en la dirección y pulsa Ctrl+C (Cmd+C en Mac) para copiarla.",
    ["AuraCore is part of Forever SagaCore, a suite of add-ons for WoW Forever : crafting and professions (CraftCore), quests and routes (QuestCore), map and services (MapCore), legacy (LegacyCore). Installed together, they share one window, the same settings and the same gamepad controls."] = "AuraCore forma parte de Forever SagaCore, una suite de addons para WoW Forever : fabricación y profesiones (CraftCore), misiones y rutas (QuestCore), mapa y servicios (MapCore), legado (LegacyCore). Instalados juntos, comparten una ventana, los mismos ajustes y los mismos controles de mando.",
    ["in combat"] = "en combate", ["out of combat"] = "fuera de combate", ["not read yet"] = "aún no leído",
}

TRAD.itIT = {
    ["beta"] = "beta",
    ["Food"] = "Cibo", ["Flask or elixir"] = "Tonico o elisir", ["Debuff"] = "Penalità", ["Buff"] = "Beneficio",
    ["Potion"] = "Pozione", ["In your bags : "] = "Nelle tue borse : ", ["Given by : "] = "Dato da : ",
    ["Active"] = "Attivo", ["Missing"] = "Mancante", ["Active : "] = "Attivo : ", ["State read before combat."] = "Stato letto prima del combattimento.",
    ["Balanced"] = "Equilibrata", ["In a row"] = "In fila", ["Reserved places"] = "Posti riservati",
    ["Active icons spread over the whole free arc. Two icons : facing each other. They all move when one comes or goes."] = "Le icone attive si distribuiscono su tutto l'arco libero. Due icone : una di fronte all'altra. Si spostano tutte quando una arriva o se ne va.",
    ["Active icons follow one another, side by side, from the starting point. Nothing is reserved : your aspect only shows when active."] = "Le icone attive si seguono, una accanto all'altra, dal punto di partenza. Niente è riservato : il tuo aspetto appare solo se attivo.",
    ["What you put on yourself (aspect, aura, armour) has its own place, greyed when missing. Procs follow, each in its place."] = "Ciò che ti applichi da solo (aspetto, aura, armatura) ha il suo posto, grigio se manca. I proc seguono, ognuno al suo posto.",
    ["Activate"] = "Attiva", ["Layout"] = "Disposizione", ["Top"] = "Alto", ["Right"] = "Destra", ["Bottom"] = "Basso", ["Left"] = "Sinistra",
    ["Clockwise"] = "Orario", ["Counterclockwise"] = "Antiorario", ["Icon layout"] = "Disposizione delle icone",
    ["How the icons outside the reserved quarters are placed : what you put on yourself and what procs."] = "Come si dispongono le icone fuori dai quarti riservati : ciò che ti applichi da solo e ciò che si attiva.",
    ["Starting point"] = "Punto di partenza", ["Direction"] = "Senso", ["The ring"] = "L'anello", ["Small"] = "Piccola", ["Medium"] = "Media", ["Large"] = "Grande",
    ["Inside the icon"] = "Nell'icona", ["Outside the icon"] = "Fuori dall'icona", ["Hidden"] = "Nascosta",
    ["Decreasing"] = "Decrescente", ["Increasing"] = "Crescente", ["Top quarter"] = "Quarto superiore", ["Right quarter"] = "Quarto destro",
    ["Bottom quarter"] = "Quarto inferiore", ["Left quarter"] = "Quarto sinistro", ["The ring around your character"] = "L'anello intorno al tuo personaggio",
    ["Sixteen fixed places in a circle around your character. In colour what is active, in grey what is missing. Hover an icon to see what it is."] = "Sedici posti fissi in cerchio intorno al tuo personaggio. A colori ciò che è attivo, in grigio ciò che manca. Passa il mouse su un'icona per vedere cos'è.",
    ["Show the ring"] = "Mostra l'anello", ["Icon size"] = "Dimensione delle icone", ["Height on screen"] = "Altezza sullo schermo", ["Minimum radius"] = "Raggio minimo",
    ["Ring opacity"] = "Opacità dell'anello", ["Time left"] = "Tempo restante", ["Duration circle"] = "Cerchio di durata", ["Food, flask and potion"] = "Cibo, tonico e pozione",
    ["Their place"] = "Il loro posto", ["Buffs your group can give"] = "Benefici del tuo gruppo",
    ["/auracore off hides everything, /auracore on shows it again."] = "/auracore off nasconde tutto, /auracore on lo mostra di nuovo.",
    ["Debuffs"] = "Penalità", ["Inside the ring"] = "Dentro l'anello", ["Outside the ring"] = "Fuori dall'anello", ["Smaller"] = "Più piccole",
    ["Same as the ring"] = "Come l'anello", ["Larger"] = "Più grandi", ["Top right"] = "In alto a destra", ["Bottom right"] = "In basso a destra",
    ["Bottom left"] = "In basso a sinistra", ["Top left"] = "In alto a sinistra",
    ["On their own circle, around or inside the ring, never touching it. The first one takes place 1, the next place 2, and so on."] = "Su un cerchio proprio, intorno o dentro l'anello, senza mai toccarlo. La prima prende il posto 1, la successiva il 2, e così via.",
    ["Separate circle"] = "Cerchio separato", ["Position"] = "Posizione", ["Ring shown"] = "Anello visibile", ["Layout of the other icons"] = "Disposizione delle altre icone",
    ["The suite"] = "La suite", ["Get the complete suite on CurseForge :"] = "Trova la suite completa su CurseForge :",
    ["Click the address, then Ctrl+C (Cmd+C on Mac) to copy it."] = "Clicca sull'indirizzo, poi Ctrl+C (Cmd+C su Mac) per copiarlo.",
    ["AuraCore is part of Forever SagaCore, a suite of add-ons for WoW Forever : crafting and professions (CraftCore), quests and routes (QuestCore), map and services (MapCore), legacy (LegacyCore). Installed together, they share one window, the same settings and the same gamepad controls."] = "AuraCore fa parte di Forever SagaCore, una suite di addon per WoW Forever : creazione e professioni (CraftCore), missioni e percorsi (QuestCore), mappa e servizi (MapCore), eredità (LegacyCore). Installati insieme, condividono una finestra, le stesse impostazioni e gli stessi comandi del controller.",
    ["in combat"] = "in combattimento", ["out of combat"] = "fuori combattimento", ["not read yet"] = "non ancora letto",
}

TRAD.ruRU = {
    ["beta"] = "бета",
    ["Food"] = "Еда", ["Flask or elixir"] = "Настой или эликсир", ["Debuff"] = "Отрицательный эффект", ["Buff"] = "Положительный эффект",
    ["Potion"] = "Зелье", ["In your bags : "] = "В сумках : ", ["Given by : "] = "Даёт : ",
    ["Active"] = "Активно", ["Missing"] = "Отсутствует", ["Active : "] = "Активно : ", ["State read before combat."] = "Состояние до начала боя.",
    ["Balanced"] = "Равномерно", ["In a row"] = "Подряд", ["Reserved places"] = "Закреплённые места",
    ["Active icons spread over the whole free arc. Two icons : facing each other. They all move when one comes or goes."] = "Активные значки распределяются по всей свободной дуге. Два значка : друг напротив друга. Все сдвигаются, когда один появляется или исчезает.",
    ["Active icons follow one another, side by side, from the starting point. Nothing is reserved : your aspect only shows when active."] = "Активные значки идут друг за другом от начальной точки. Ничего не закреплено : дух показан, только если он активен.",
    ["What you put on yourself (aspect, aura, armour) has its own place, greyed when missing. Procs follow, each in its place."] = "То, что вы накладываете на себя (дух, аура, доспех), имеет своё место, серое, если отсутствует. Срабатывания идут следом, каждое на своём месте.",
    ["Activate"] = "Включить", ["Layout"] = "Расположение", ["Top"] = "Сверху", ["Right"] = "Справа", ["Bottom"] = "Снизу", ["Left"] = "Слева",
    ["Clockwise"] = "По часовой", ["Counterclockwise"] = "Против часовой", ["Icon layout"] = "Расположение значков",
    ["How the icons outside the reserved quarters are placed : what you put on yourself and what procs."] = "Как располагаются значки вне закреплённых четвертей : то, что вы накладываете на себя, и срабатывания.",
    ["Starting point"] = "Начальная точка", ["Direction"] = "Направление", ["The ring"] = "Кольцо", ["Small"] = "Маленький", ["Medium"] = "Средний", ["Large"] = "Большой",
    ["Inside the icon"] = "Внутри значка", ["Outside the icon"] = "Снаружи значка", ["Hidden"] = "Скрыто",
    ["Decreasing"] = "Убывающий", ["Increasing"] = "Возрастающий", ["Top quarter"] = "Верхняя четверть", ["Right quarter"] = "Правая четверть",
    ["Bottom quarter"] = "Нижняя четверть", ["Left quarter"] = "Левая четверть", ["The ring around your character"] = "Кольцо вокруг персонажа",
    ["Sixteen fixed places in a circle around your character. In colour what is active, in grey what is missing. Hover an icon to see what it is."] = "Шестнадцать постоянных мест по кругу вокруг персонажа. Цветом показано активное, серым отсутствующее. Наведите на значок, чтобы узнать, что это.",
    ["Show the ring"] = "Показывать кольцо", ["Icon size"] = "Размер значков", ["Height on screen"] = "Высота на экране", ["Minimum radius"] = "Минимальный радиус",
    ["Ring opacity"] = "Прозрачность кольца", ["Time left"] = "Оставшееся время", ["Duration circle"] = "Круг длительности", ["Food, flask and potion"] = "Еда, настой и зелье",
    ["Their place"] = "Их место", ["Buffs your group can give"] = "Эффекты от группы",
    ["/auracore off hides everything, /auracore on shows it again."] = "/auracore off скрывает всё, /auracore on показывает снова.",
    ["Debuffs"] = "Отрицательные эффекты", ["Inside the ring"] = "Внутри кольца", ["Outside the ring"] = "Снаружи кольца", ["Smaller"] = "Меньше",
    ["Same as the ring"] = "Как у кольца", ["Larger"] = "Больше", ["Top right"] = "Сверху справа", ["Bottom right"] = "Снизу справа",
    ["Bottom left"] = "Снизу слева", ["Top left"] = "Сверху слева",
    ["On their own circle, around or inside the ring, never touching it. The first one takes place 1, the next place 2, and so on."] = "На отдельном круге, вокруг или внутри кольца, никогда его не касаясь. Первый занимает место 1, следующий место 2 и так далее.",
    ["Separate circle"] = "Отдельный круг", ["Position"] = "Положение", ["Ring shown"] = "Кольцо показано", ["Layout of the other icons"] = "Расположение остальных значков",
    ["The suite"] = "Набор", ["Get the complete suite on CurseForge :"] = "Полный набор на CurseForge :",
    ["Click the address, then Ctrl+C (Cmd+C on Mac) to copy it."] = "Нажмите на адрес, затем Ctrl+C (Cmd+C на Mac), чтобы скопировать его.",
    ["AuraCore is part of Forever SagaCore, a suite of add-ons for WoW Forever : crafting and professions (CraftCore), quests and routes (QuestCore), map and services (MapCore), legacy (LegacyCore). Installed together, they share one window, the same settings and the same gamepad controls."] = "AuraCore входит в Forever SagaCore, набор модификаций для WoW Forever : ремёсла и профессии (CraftCore), задания и маршруты (QuestCore), карта и услуги (MapCore), наследие (LegacyCore). Вместе они используют одно окно, общие настройки и одинаковое управление с геймпада.",
    ["in combat"] = "в бою", ["out of combat"] = "вне боя", ["not read yet"] = "ещё не прочитано",
}

TRAD.zhCN = {
    ["beta"] = "测试版",
    ["Food"] = "食物", ["Flask or elixir"] = "合剂或药剂", ["Debuff"] = "减益效果", ["Buff"] = "增益效果",
    ["Potion"] = "药水", ["In your bags : "] = "背包中 : ", ["Given by : "] = "来源 : ",
    ["Active"] = "生效中", ["Missing"] = "缺少", ["Active : "] = "生效中 : ", ["State read before combat."] = "战斗前读取的状态。",
    ["Balanced"] = "均匀分布", ["In a row"] = "依次排列", ["Reserved places"] = "固定位置",
    ["Active icons spread over the whole free arc. Two icons : facing each other. They all move when one comes or goes."] = "生效的图标分布在整个空闲弧线上。两个图标 : 彼此相对。有图标出现或消失时全部移动。",
    ["Active icons follow one another, side by side, from the starting point. Nothing is reserved : your aspect only shows when active."] = "生效的图标从起点开始依次相邻排列。没有固定位置 : 守护只在生效时显示。",
    ["What you put on yourself (aspect, aura, armour) has its own place, greyed when missing. Procs follow, each in its place."] = "你给自己施加的效果（守护、光环、护甲）有固定位置，缺少时显示为灰色。触发效果随后，各占其位。",
    ["Activate"] = "启用", ["Layout"] = "布局", ["Top"] = "上", ["Right"] = "右", ["Bottom"] = "下", ["Left"] = "左",
    ["Clockwise"] = "顺时针", ["Counterclockwise"] = "逆时针", ["Icon layout"] = "图标布局",
    ["How the icons outside the reserved quarters are placed : what you put on yourself and what procs."] = "固定四分区以外的图标如何排列 : 你给自己施加的效果和触发效果。",
    ["Starting point"] = "起点", ["Direction"] = "方向", ["The ring"] = "圆环", ["Small"] = "小", ["Medium"] = "中", ["Large"] = "大",
    ["Inside the icon"] = "图标内", ["Outside the icon"] = "图标外", ["Hidden"] = "隐藏",
    ["Decreasing"] = "递减", ["Increasing"] = "递增", ["Top quarter"] = "上四分区", ["Right quarter"] = "右四分区",
    ["Bottom quarter"] = "下四分区", ["Left quarter"] = "左四分区", ["The ring around your character"] = "角色周围的圆环",
    ["Sixteen fixed places in a circle around your character. In colour what is active, in grey what is missing. Hover an icon to see what it is."] = "角色周围一圈十六个固定位置。彩色表示生效，灰色表示缺少。将鼠标移到图标上查看详情。",
    ["Show the ring"] = "显示圆环", ["Icon size"] = "图标大小", ["Height on screen"] = "屏幕高度", ["Minimum radius"] = "最小半径",
    ["Ring opacity"] = "圆环透明度", ["Time left"] = "剩余时间", ["Duration circle"] = "持续时间圈", ["Food, flask and potion"] = "食物、合剂和药水",
    ["Their place"] = "位置", ["Buffs your group can give"] = "队伍可提供的增益",
    ["/auracore off hides everything, /auracore on shows it again."] = "/auracore off 隐藏全部，/auracore on 重新显示。",
    ["Debuffs"] = "减益效果", ["Inside the ring"] = "圆环内", ["Outside the ring"] = "圆环外", ["Smaller"] = "较小",
    ["Same as the ring"] = "与圆环相同", ["Larger"] = "较大", ["Top right"] = "右上", ["Bottom right"] = "右下",
    ["Bottom left"] = "左下", ["Top left"] = "左上",
    ["On their own circle, around or inside the ring, never touching it. The first one takes place 1, the next place 2, and so on."] = "位于单独的圆圈上，在圆环外侧或内侧，绝不相碰。第一个占据位置 1，下一个位置 2，依此类推。",
    ["Separate circle"] = "单独圆圈", ["Position"] = "位置", ["Ring shown"] = "显示圆环", ["Layout of the other icons"] = "其他图标的布局",
    ["The suite"] = "整套插件", ["Get the complete suite on CurseForge :"] = "在 CurseForge 获取完整套件 :",
    ["Click the address, then Ctrl+C (Cmd+C on Mac) to copy it."] = "点击地址，然后按 Ctrl+C（Mac 上为 Cmd+C）复制。",
    ["AuraCore is part of Forever SagaCore, a suite of add-ons for WoW Forever : crafting and professions (CraftCore), quests and routes (QuestCore), map and services (MapCore), legacy (LegacyCore). Installed together, they share one window, the same settings and the same gamepad controls."] = "AuraCore 是 Forever SagaCore 的一部分，这是一套 WoW Forever 插件 : 制造与专业（CraftCore）、任务与路线（QuestCore）、地图与服务（MapCore）、传承（LegacyCore）。一起安装时，它们共用一个窗口、相同的设置和相同的手柄操作。",
    ["in combat"] = "战斗中", ["out of combat"] = "非战斗", ["not read yet"] = "尚未读取",
}

-- Seul contre la cible, et cycle de sorts
TRAD.deDE["Easy alone"] = "Leicht allein"
TRAD.deDE["Easy"] = "Leicht"
TRAD.deDE["Risky alone"] = "Riskant allein"
TRAD.deDE["Risky"] = "Riskant"
TRAD.deDE["Avoid alone"] = "Allein meiden"
TRAD.deDE["Avoid"] = "Meiden"
TRAD.deDE["Level : %s compared to you"] = "Stufe : %s im Vergleich zu dir"
TRAD.deDE["Unknown level (skull) : far stronger than you"] = "Unbekannte Stufe (Totenkopf) : viel stärker als du"
TRAD.deDE["Elite : made for a group"] = "Elite : für eine Gruppe gedacht"
TRAD.deDE["Learned from %d fights : %d %% health lost on average, %d death(s)"] = "Aus %d Kämpfen gelernt : im Schnitt %d %% Gesundheit verloren, %d Tod/Tode"
TRAD.deDE["Not enough fights learned against this kind of target yet (%d of 3)"] = "Noch nicht genug Kämpfe gegen diese Art Ziel gelernt (%d von 3)"
TRAD.deDE["Alone against this target"] = "Allein gegen dieses Ziel"
TRAD.deDE["Estimate : each fight makes it more accurate. The game hides health in combat ; it is read before and after."] = "Schätzung : jeder Kampf macht sie genauer. Das Spiel verbirgt die Gesundheit im Kampf ; sie wird vorher und nachher gelesen."
TRAD.deDE["Damage, one target"] = "Schaden, ein Ziel"
TRAD.deDE["Damage, several targets"] = "Schaden, mehrere Ziele"
TRAD.deDE["Tank, one target"] = "Tank, ein Ziel"
TRAD.deDE["Tank, several targets"] = "Tank, mehrere Ziele"
TRAD.deDE["already cast in this cycle"] = "in diesem Zyklus schon gewirkt"
TRAD.deDE["the next one to cast"] = "als Nächstes wirken"
TRAD.deDE["to cast later"] = "später wirken"
TRAD.deDE["The cycle starts again once all its spells are cast. Mana is up to you : the game hides it in combat."] = "Der Zyklus beginnt neu, sobald alle Zauber gewirkt sind. Das Mana liegt bei dir : das Spiel verbirgt es im Kampf."
TRAD.deDE["Alone against the target"] = "Allein gegen das Ziel"
TRAD.deDE["Badge above the target : easy, risky, avoid"] = "Plakette über dem Ziel : leicht, riskant, meiden"
TRAD.deDE["Spell cycle"] = "Zauberzyklus"
TRAD.deDE["Cycle shown under the ring"] = "Zyklus unter dem Ring anzeigen"
TRAD.deDE["Role"] = "Rolle"
TRAD.deDE["From stance or form"] = "Nach Haltung oder Gestalt"
TRAD.deDE["Damage"] = "Schaden"
TRAD.deDE["Tank"] = "Tank"
TRAD.deDE["Targets"] = "Ziele"
TRAD.deDE["From enemies around"] = "Nach Gegnern ringsum"
TRAD.deDE["One target"] = "Ein Ziel"
TRAD.deDE["Several targets"] = "Mehrere Ziele"
TRAD.deDE["Cycle height on screen"] = "Höhe des Zyklus auf dem Bildschirm"
TRAD.esES["Easy alone"] = "Fácil en solitario"
TRAD.esES["Easy"] = "Fácil"
TRAD.esES["Risky alone"] = "Arriesgado en solitario"
TRAD.esES["Risky"] = "Arriesgado"
TRAD.esES["Avoid alone"] = "Evitar en solitario"
TRAD.esES["Avoid"] = "Evitar"
TRAD.esES["Level : %s compared to you"] = "Nivel : %s respecto a ti"
TRAD.esES["Unknown level (skull) : far stronger than you"] = "Nivel desconocido (calavera) : mucho más fuerte que tú"
TRAD.esES["Elite : made for a group"] = "Élite : pensado para un grupo"
TRAD.esES["Learned from %d fights : %d %% health lost on average, %d death(s)"] = "Aprendido en %d combates : %d %% de salud perdida de media, %d muerte(s)"
TRAD.esES["Not enough fights learned against this kind of target yet (%d of 3)"] = "Aún no hay bastantes combates aprendidos contra este tipo de objetivo (%d de 3)"
TRAD.esES["Alone against this target"] = "Solo contra este objetivo"
TRAD.esES["Estimate : each fight makes it more accurate. The game hides health in combat ; it is read before and after."] = "Estimación : cada combate la afina. El juego oculta la salud en combate ; se lee antes y después."
TRAD.esES["Damage, one target"] = "Daño, un objetivo"
TRAD.esES["Damage, several targets"] = "Daño, varios objetivos"
TRAD.esES["Tank, one target"] = "Tanque, un objetivo"
TRAD.esES["Tank, several targets"] = "Tanque, varios objetivos"
TRAD.esES["already cast in this cycle"] = "ya lanzado en este ciclo"
TRAD.esES["the next one to cast"] = "el siguiente que lanzar"
TRAD.esES["to cast later"] = "para lanzar después"
TRAD.esES["The cycle starts again once all its spells are cast. Mana is up to you : the game hides it in combat."] = "El ciclo vuelve a empezar cuando se han lanzado todos sus hechizos. El maná queda a tu cargo : el juego lo oculta en combate."
TRAD.esES["Alone against the target"] = "Solo contra el objetivo"
TRAD.esES["Badge above the target : easy, risky, avoid"] = "Distintivo sobre el objetivo : fácil, arriesgado, evitar"
TRAD.esES["Spell cycle"] = "Ciclo de hechizos"
TRAD.esES["Cycle shown under the ring"] = "Ciclo mostrado bajo el anillo"
TRAD.esES["Role"] = "Rol"
TRAD.esES["From stance or form"] = "Según la actitud o la forma"
TRAD.esES["Damage"] = "Daño"
TRAD.esES["Tank"] = "Tanque"
TRAD.esES["Targets"] = "Objetivos"
TRAD.esES["From enemies around"] = "Según los enemigos cercanos"
TRAD.esES["One target"] = "Un objetivo"
TRAD.esES["Several targets"] = "Varios objetivos"
TRAD.esES["Cycle height on screen"] = "Altura del ciclo en pantalla"
TRAD.itIT["Easy alone"] = "Facile da solo"
TRAD.itIT["Easy"] = "Facile"
TRAD.itIT["Risky alone"] = "Rischioso da solo"
TRAD.itIT["Risky"] = "Rischioso"
TRAD.itIT["Avoid alone"] = "Da evitare da solo"
TRAD.itIT["Avoid"] = "Da evitare"
TRAD.itIT["Level : %s compared to you"] = "Livello : %s rispetto a te"
TRAD.itIT["Unknown level (skull) : far stronger than you"] = "Livello sconosciuto (teschio) : molto più forte di te"
TRAD.itIT["Elite : made for a group"] = "Élite : pensato per un gruppo"
TRAD.itIT["Learned from %d fights : %d %% health lost on average, %d death(s)"] = "Appreso da %d combattimenti : %d %% di salute persa in media, %d morte/i"
TRAD.itIT["Not enough fights learned against this kind of target yet (%d of 3)"] = "Non ancora abbastanza combattimenti appresi contro questo tipo di bersaglio (%d su 3)"
TRAD.itIT["Alone against this target"] = "Da solo contro questo bersaglio"
TRAD.itIT["Estimate : each fight makes it more accurate. The game hides health in combat ; it is read before and after."] = "Stima : ogni combattimento la rende più precisa. Il gioco nasconde la salute in combattimento ; viene letta prima e dopo."
TRAD.itIT["Damage, one target"] = "Danni, un bersaglio"
TRAD.itIT["Damage, several targets"] = "Danni, più bersagli"
TRAD.itIT["Tank, one target"] = "Tank, un bersaglio"
TRAD.itIT["Tank, several targets"] = "Tank, più bersagli"
TRAD.itIT["already cast in this cycle"] = "già lanciato in questo ciclo"
TRAD.itIT["the next one to cast"] = "il prossimo da lanciare"
TRAD.itIT["to cast later"] = "da lanciare dopo"
TRAD.itIT["The cycle starts again once all its spells are cast. Mana is up to you : the game hides it in combat."] = "Il ciclo riparte quando tutti i suoi incantesimi sono stati lanciati. Il mana è affar tuo : il gioco lo nasconde in combattimento."
TRAD.itIT["Alone against the target"] = "Da solo contro il bersaglio"
TRAD.itIT["Badge above the target : easy, risky, avoid"] = "Contrassegno sopra il bersaglio : facile, rischioso, da evitare"
TRAD.itIT["Spell cycle"] = "Ciclo di incantesimi"
TRAD.itIT["Cycle shown under the ring"] = "Ciclo mostrato sotto l'anello"
TRAD.itIT["Role"] = "Ruolo"
TRAD.itIT["From stance or form"] = "Secondo la postura o la forma"
TRAD.itIT["Damage"] = "Danni"
TRAD.itIT["Tank"] = "Tank"
TRAD.itIT["Targets"] = "Bersagli"
TRAD.itIT["From enemies around"] = "Secondo i nemici intorno"
TRAD.itIT["One target"] = "Un bersaglio"
TRAD.itIT["Several targets"] = "Più bersagli"
TRAD.itIT["Cycle height on screen"] = "Altezza del ciclo sullo schermo"
TRAD.ruRU["Easy alone"] = "Легко в одиночку"
TRAD.ruRU["Easy"] = "Легко"
TRAD.ruRU["Risky alone"] = "Рискованно в одиночку"
TRAD.ruRU["Risky"] = "Рискованно"
TRAD.ruRU["Avoid alone"] = "Избегать в одиночку"
TRAD.ruRU["Avoid"] = "Избегать"
TRAD.ruRU["Level : %s compared to you"] = "Уровень: %s относительно вас"
TRAD.ruRU["Unknown level (skull) : far stronger than you"] = "Неизвестный уровень (череп): намного сильнее вас"
TRAD.ruRU["Elite : made for a group"] = "Элита: рассчитано на группу"
TRAD.ruRU["Learned from %d fights : %d %% health lost on average, %d death(s)"] = "Изучено по %d боям: в среднем потеряно %d %% здоровья, смертей: %d"
TRAD.ruRU["Not enough fights learned against this kind of target yet (%d of 3)"] = "Пока мало изученных боёв против такой цели (%d из 3)"
TRAD.ruRU["Alone against this target"] = "Один против этой цели"
TRAD.ruRU["Estimate : each fight makes it more accurate. The game hides health in combat ; it is read before and after."] = "Оценка: каждый бой уточняет её. Игра скрывает здоровье в бою; оно читается до и после."
TRAD.ruRU["Damage, one target"] = "Урон, одна цель"
TRAD.ruRU["Damage, several targets"] = "Урон, несколько целей"
TRAD.ruRU["Tank, one target"] = "Танк, одна цель"
TRAD.ruRU["Tank, several targets"] = "Танк, несколько целей"
TRAD.ruRU["already cast in this cycle"] = "уже применено в этом цикле"
TRAD.ruRU["the next one to cast"] = "следующее заклинание"
TRAD.ruRU["to cast later"] = "применить позже"
TRAD.ruRU["The cycle starts again once all its spells are cast. Mana is up to you : the game hides it in combat."] = "Цикл начинается заново, когда все его заклинания применены. Мана на вас: игра скрывает её в бою."
TRAD.ruRU["Alone against the target"] = "Один против цели"
TRAD.ruRU["Badge above the target : easy, risky, avoid"] = "Значок над целью: легко, рискованно, избегать"
TRAD.ruRU["Spell cycle"] = "Цикл заклинаний"
TRAD.ruRU["Cycle shown under the ring"] = "Показывать цикл под кольцом"
TRAD.ruRU["Role"] = "Роль"
TRAD.ruRU["From stance or form"] = "По стойке или облику"
TRAD.ruRU["Damage"] = "Урон"
TRAD.ruRU["Tank"] = "Танк"
TRAD.ruRU["Targets"] = "Цели"
TRAD.ruRU["From enemies around"] = "По врагам вокруг"
TRAD.ruRU["One target"] = "Одна цель"
TRAD.ruRU["Several targets"] = "Несколько целей"
TRAD.ruRU["Cycle height on screen"] = "Высота цикла на экране"
TRAD.zhCN["Easy alone"] = "单人轻松"
TRAD.zhCN["Easy"] = "轻松"
TRAD.zhCN["Risky alone"] = "单人有风险"
TRAD.zhCN["Risky"] = "有风险"
TRAD.zhCN["Avoid alone"] = "单人应避开"
TRAD.zhCN["Avoid"] = "避开"
TRAD.zhCN["Level : %s compared to you"] = "等级：比你 %s"
TRAD.zhCN["Unknown level (skull) : far stronger than you"] = "未知等级（骷髅）：远强于你"
TRAD.zhCN["Elite : made for a group"] = "精英：适合团队"
TRAD.zhCN["Learned from %d fights : %d %% health lost on average, %d death(s)"] = "从 %d 场战斗中学习：平均损失 %d %% 生命，死亡 %d 次"
TRAD.zhCN["Not enough fights learned against this kind of target yet (%d of 3)"] = "针对此类目标学习的战斗还不够（%d / 3）"
TRAD.zhCN["Alone against this target"] = "单挑此目标"
TRAD.zhCN["Estimate : each fight makes it more accurate. The game hides health in combat ; it is read before and after."] = "估计：每场战斗都会让它更准确。游戏在战斗中隐藏生命值；在战斗前后读取。"
TRAD.zhCN["Damage, one target"] = "伤害，单目标"
TRAD.zhCN["Damage, several targets"] = "伤害，多目标"
TRAD.zhCN["Tank, one target"] = "坦克，单目标"
TRAD.zhCN["Tank, several targets"] = "坦克，多目标"
TRAD.zhCN["already cast in this cycle"] = "本轮已施放"
TRAD.zhCN["the next one to cast"] = "下一个施放"
TRAD.zhCN["to cast later"] = "稍后施放"
TRAD.zhCN["The cycle starts again once all its spells are cast. Mana is up to you : the game hides it in combat."] = "所有法术施放完后循环重新开始。法力由你自己掌握：游戏在战斗中隐藏它。"
TRAD.zhCN["Alone against the target"] = "单挑目标"
TRAD.zhCN["Badge above the target : easy, risky, avoid"] = "目标上方的标记：轻松、有风险、避开"
TRAD.zhCN["Spell cycle"] = "法术循环"
TRAD.zhCN["Cycle shown under the ring"] = "在光环下方显示循环"
TRAD.zhCN["Role"] = "职责"
TRAD.zhCN["From stance or form"] = "根据姿态或形态"
TRAD.zhCN["Damage"] = "伤害"
TRAD.zhCN["Tank"] = "坦克"
TRAD.zhCN["Targets"] = "目标"
TRAD.zhCN["From enemies around"] = "根据周围敌人"
TRAD.zhCN["One target"] = "单目标"
TRAD.zhCN["Several targets"] = "多目标"
TRAD.zhCN["Cycle height on screen"] = "循环在屏幕上的高度"
TRAD.deDE["the cycle starts again at the first"] = "der Zyklus beginnt wieder beim ersten"
TRAD.deDE["As soon as every spell is cast, everything is to do again, in the same order."] = "Sobald alle Zauber gewirkt sind, ist alles wieder zu tun, in derselben Reihenfolge."
TRAD.deDE["then 1"] = "dann 1"
TRAD.deDE["Drag to move."] = "Ziehen zum Verschieben."
TRAD.deDE["Drag to move the cycle."] = "Ziehen, um den Zyklus zu verschieben."
TRAD.esES["the cycle starts again at the first"] = "el ciclo vuelve al primero"
TRAD.esES["As soon as every spell is cast, everything is to do again, in the same order."] = "En cuanto se lanzan todos los hechizos, todo vuelve a estar por hacer, en el mismo orden."
TRAD.esES["then 1"] = "luego 1"
TRAD.esES["Drag to move."] = "Arrastrar para mover."
TRAD.esES["Drag to move the cycle."] = "Arrastrar para mover el ciclo."
TRAD.itIT["the cycle starts again at the first"] = "il ciclo riparte dal primo"
TRAD.itIT["As soon as every spell is cast, everything is to do again, in the same order."] = "Appena tutti gli incantesimi sono lanciati, tutto torna da fare, nello stesso ordine."
TRAD.itIT["then 1"] = "poi 1"
TRAD.itIT["Drag to move."] = "Trascina per spostare."
TRAD.itIT["Drag to move the cycle."] = "Trascina per spostare il ciclo."
TRAD.ruRU["the cycle starts again at the first"] = "цикл начинается снова с первого"
TRAD.ruRU["As soon as every spell is cast, everything is to do again, in the same order."] = "Как только все заклинания применены, всё снова нужно сделать в том же порядке."
TRAD.ruRU["then 1"] = "затем 1"
TRAD.ruRU["Drag to move."] = "Перетащите, чтобы переместить."
TRAD.ruRU["Drag to move the cycle."] = "Перетащите, чтобы переместить цикл."
TRAD.zhCN["the cycle starts again at the first"] = "循环从第一个重新开始"
TRAD.zhCN["As soon as every spell is cast, everything is to do again, in the same order."] = "所有法术施放完后，一切按相同顺序重新开始。"
TRAD.zhCN["then 1"] = "然后 1"
TRAD.zhCN["Drag to move."] = "拖动以移动。"
TRAD.zhCN["Drag to move the cycle."] = "拖动以移动循环。"
TRAD.deDE["Combat"] = "Kampf"
TRAD.deDE["Two aids, next to the target and under the ring. The game hides health and mana in combat : they are read before and after."] = "Zwei Hilfen, neben dem Ziel und unter dem Ring. Das Spiel verbirgt Gesundheit und Mana im Kampf : sie werden vorher und nachher gelesen."
TRAD.deDE["Left of the target's bars : easy, risky or avoid alone, from its level, its rank and your past fights."] = "Links der Leisten des Ziels : leicht, riskant oder allein meiden, nach Stufe, Rang und deinen bisherigen Kämpfen."
TRAD.deDE["Show the badge"] = "Plakette anzeigen"
TRAD.deDE["Your spells in the advised order. A cast spell is ticked, the cycle starts again after the last one. Drag it with the mouse to place it."] = "Deine Zauber in der empfohlenen Reihenfolge. Ein gewirkter Zauber wird abgehakt, nach dem letzten beginnt der Zyklus neu. Mit der Maus verschieben."
TRAD.deDE["Show the cycle"] = "Zyklus anzeigen"
TRAD.deDE["Put back under the ring, at this height"] = "Unter den Ring zurücksetzen, auf diese Höhe"
TRAD.esES["Combat"] = "Combate"
TRAD.esES["Two aids, next to the target and under the ring. The game hides health and mana in combat : they are read before and after."] = "Dos ayudas, junto al objetivo y bajo el anillo. El juego oculta la salud y el maná en combate : se leen antes y después."
TRAD.esES["Left of the target's bars : easy, risky or avoid alone, from its level, its rank and your past fights."] = "A la izquierda de las barras del objetivo : fácil, arriesgado o evitar en solitario, según su nivel, su rango y tus combates pasados."
TRAD.esES["Show the badge"] = "Mostrar el distintivo"
TRAD.esES["Your spells in the advised order. A cast spell is ticked, the cycle starts again after the last one. Drag it with the mouse to place it."] = "Tus hechizos en el orden aconsejado. Un hechizo lanzado se marca, el ciclo vuelve a empezar tras el último. Arrástralo con el ratón para colocarlo."
TRAD.esES["Show the cycle"] = "Mostrar el ciclo"
TRAD.esES["Put back under the ring, at this height"] = "Volver a ponerlo bajo el anillo, a esta altura"
TRAD.itIT["Combat"] = "Combattimento"
TRAD.itIT["Two aids, next to the target and under the ring. The game hides health and mana in combat : they are read before and after."] = "Due aiuti, accanto al bersaglio e sotto l'anello. Il gioco nasconde salute e mana in combattimento : si leggono prima e dopo."
TRAD.itIT["Left of the target's bars : easy, risky or avoid alone, from its level, its rank and your past fights."] = "A sinistra delle barre del bersaglio : facile, rischioso o da evitare da solo, secondo livello, rango e combattimenti passati."
TRAD.itIT["Show the badge"] = "Mostra il contrassegno"
TRAD.itIT["Your spells in the advised order. A cast spell is ticked, the cycle starts again after the last one. Drag it with the mouse to place it."] = "I tuoi incantesimi nell'ordine consigliato. Un incantesimo lanciato si spunta, il ciclo riparte dopo l'ultimo. Trascinalo con il mouse per posizionarlo."
TRAD.itIT["Show the cycle"] = "Mostra il ciclo"
TRAD.itIT["Put back under the ring, at this height"] = "Rimetti sotto l'anello, a questa altezza"
TRAD.ruRU["Combat"] = "Бой"
TRAD.ruRU["Two aids, next to the target and under the ring. The game hides health and mana in combat : they are read before and after."] = "Две подсказки: рядом с целью и под кольцом. Игра скрывает здоровье и ману в бою: они читаются до и после."
TRAD.ruRU["Left of the target's bars : easy, risky or avoid alone, from its level, its rank and your past fights."] = "Слева от полос цели: легко, рискованно или избегать в одиночку, по уровню, рангу и вашим прошлым боям."
TRAD.ruRU["Show the badge"] = "Показывать значок"
TRAD.ruRU["Your spells in the advised order. A cast spell is ticked, the cycle starts again after the last one. Drag it with the mouse to place it."] = "Ваши заклинания в рекомендуемом порядке. Применённое отмечается, после последнего цикл начинается снова. Перетащите мышью, чтобы разместить."
TRAD.ruRU["Show the cycle"] = "Показывать цикл"
TRAD.ruRU["Put back under the ring, at this height"] = "Вернуть под кольцо, на эту высоту"
TRAD.zhCN["Combat"] = "战斗"
TRAD.zhCN["Two aids, next to the target and under the ring. The game hides health and mana in combat : they are read before and after."] = "两个辅助：目标旁和光环下方。游戏在战斗中隐藏生命和法力：在战斗前后读取。"
TRAD.zhCN["Left of the target's bars : easy, risky or avoid alone, from its level, its rank and your past fights."] = "在目标血条左侧：根据等级、等级类型和你过去的战斗，显示单人轻松、有风险或应避开。"
TRAD.zhCN["Show the badge"] = "显示标记"
TRAD.zhCN["Your spells in the advised order. A cast spell is ticked, the cycle starts again after the last one. Drag it with the mouse to place it."] = "按建议顺序显示你的法术。施放后打勾，最后一个之后循环重新开始。用鼠标拖动放置。"
TRAD.zhCN["Show the cycle"] = "显示循环"
TRAD.zhCN["Put back under the ring, at this height"] = "放回光环下方的此高度"
TRAD.deDE["Next : "] = "Als Nächstes : "
TRAD.deDE["Click : restart the cycle now."] = "Klick : den Zyklus jetzt neu starten."
TRAD.deDE["As soon as every spell is cast, everything is to do again, in the same order. What is already active on you (buff, aura, armour) is no longer asked."] = "Sobald alle Zauber gewirkt sind, ist alles wieder zu tun, in derselben Reihenfolge. Was schon auf dir aktiv ist (Stärkung, Aura, Rüstung), wird nicht mehr verlangt."
TRAD.esES["Next : "] = "Siguiente : "
TRAD.esES["Click : restart the cycle now."] = "Clic : reiniciar el ciclo ahora."
TRAD.esES["As soon as every spell is cast, everything is to do again, in the same order. What is already active on you (buff, aura, armour) is no longer asked."] = "En cuanto se lanzan todos los hechizos, todo vuelve a estar por hacer, en el mismo orden. Lo que ya está activo en ti (beneficio, aura, armadura) ya no se pide."
TRAD.itIT["Next : "] = "Prossimo : "
TRAD.itIT["Click : restart the cycle now."] = "Clic : ricomincia il ciclo ora."
TRAD.itIT["As soon as every spell is cast, everything is to do again, in the same order. What is already active on you (buff, aura, armour) is no longer asked."] = "Appena tutti gli incantesimi sono lanciati, tutto torna da fare, nello stesso ordine. Ciò che è già attivo su di te (beneficio, aura, armatura) non viene più chiesto."
TRAD.ruRU["Next : "] = "Следующее: "
TRAD.ruRU["Click : restart the cycle now."] = "Щелчок: начать цикл заново."
TRAD.ruRU["As soon as every spell is cast, everything is to do again, in the same order. What is already active on you (buff, aura, armour) is no longer asked."] = "Как только все заклинания применены, всё снова нужно сделать в том же порядке. То, что уже активно на вас (бафф, аура, доспех), больше не предлагается."
TRAD.zhCN["Next : "] = "下一个："
TRAD.zhCN["Click : restart the cycle now."] = "点击：立即重新开始循环。"
TRAD.zhCN["As soon as every spell is cast, everything is to do again, in the same order. What is already active on you (buff, aura, armour) is no longer asked."] = "所有法术施放完后，按相同顺序重新开始。你身上已生效的（增益、光环、护甲）不再提示。"
TRAD.deDE["« Next » line under the cycle"] = "Zeile « Als Nächstes » unter dem Zyklus"
TRAD.esES["« Next » line under the cycle"] = "Línea « Siguiente » bajo el ciclo"
TRAD.itIT["« Next » line under the cycle"] = "Riga « Prossimo » sotto il ciclo"
TRAD.ruRU["« Next » line under the cycle"] = "Строка «Следующее» под циклом"
TRAD.zhCN["« Next » line under the cycle"] = "循环下方的“下一个”行"
TRAD.deDE["Defensive cooldowns above the cycle"] = "Defensive Abklingzeiten über dem Zyklus"
TRAD.deDE["defensive cooldown, to cast when you are in trouble"] = "defensive Abklingzeit, zu wirken, wenn du in Not bist"
TRAD.deDE["The circle shows the cooldown left."] = "Der Kreis zeigt die verbleibende Abklingzeit."
TRAD.esES["Defensive cooldowns above the cycle"] = "Reutilizaciones defensivas sobre el ciclo"
TRAD.esES["defensive cooldown, to cast when you are in trouble"] = "reutilización defensiva, para cuando estés en apuros"
TRAD.esES["The circle shows the cooldown left."] = "El círculo muestra el tiempo de reutilización restante."
TRAD.itIT["Defensive cooldowns above the cycle"] = "Recuperi difensivi sopra il ciclo"
TRAD.itIT["defensive cooldown, to cast when you are in trouble"] = "recupero difensivo, da usare quando sei in difficoltà"
TRAD.itIT["The circle shows the cooldown left."] = "Il cerchio mostra il tempo di recupero rimanente."
TRAD.ruRU["Defensive cooldowns above the cycle"] = "Защитные способности над циклом"
TRAD.ruRU["defensive cooldown, to cast when you are in trouble"] = "защитная способность, применяйте, когда вам тяжело"
TRAD.ruRU["The circle shows the cooldown left."] = "Круг показывает оставшееся время восстановления."
TRAD.zhCN["Defensive cooldowns above the cycle"] = "循环上方的防御冷却"
TRAD.zhCN["defensive cooldown, to cast when you are in trouble"] = "防御技能，陷入困境时施放"
TRAD.zhCN["The circle shows the cooldown left."] = "圆圈显示剩余冷却时间。"
