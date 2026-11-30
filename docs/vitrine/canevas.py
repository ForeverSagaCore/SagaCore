from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageEnhance
X = "/tmp/claude-0/-home-claude/d5968e04-1900-5168-a38c-2c29721eac69/scratchpad/xcode/SagaCore Companion/iPhone/"
J = X + "Jeu.xcassets/"
FRIZ = X + "frizqt__.ttf"; MORPH = X + "morpheus.ttf"
W, H = 3840, 2160
ENCRE = (52, 30, 12); ENCRE2 = (92, 62, 34); OR = (246, 210, 122)
FAMILLES = {"quetes": (196, 150, 40), "artisanat": (176, 96, 40), "outils": (110, 120, 135)}
LOGO = Image.open('embleme_detoure.png').convert('RGBA')
def P(f, t): return ImageFont.truetype(f, t)

def fond():
    return Image.open('parchemin_clair.png').convert('RGB').resize((W, H), Image.LANCZOS).convert('RGBA')

def detourer(img, r=14):
    # Coins des cadres du jeu : arrondis, pas de pointe de decor qui depasse.
    img = img.convert('RGBA')
    m = Image.new('L', img.size, 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, img.width - 1, img.height - 1], r, fill=255)
    a = Image.composite(img.getchannel('A'), Image.new('L', img.size, 0), m)
    img.putalpha(a); return img

def poser(c, img, x, y):
    a = img.getchannel('A')
    sh = Image.new('RGBA', (img.width + 160, img.height + 160), (0, 0, 0, 0))
    ombre = Image.new('RGBA', img.size, (40, 22, 8, 150)); ombre.putalpha(a.point(lambda v: v * 150 // 255))
    sh.alpha_composite(ombre, (80, 100)); sh = sh.filter(ImageFilter.GaussianBlur(30))
    c.alpha_composite(sh, (x - 80, y - 80)); c.alpha_composite(img, (x, y))

def badge(c, x, y, n, r=34):
    d = ImageDraw.Draw(c)
    d.ellipse([x - r - 4, y - r - 4, x + r + 4, y + r + 4], fill=(60, 40, 12))
    d.ellipse([x - r, y - r, x + r, y + r], fill=(22, 18, 14), outline=OR, width=6)
    d.text((x, y + 2), str(n), font=P(FRIZ, int(r * 1.15)), fill=OR, anchor="mm")

ECART = 70   # distance fixe entre le bord de la fenetre et l'accolade
def accolade(c, x, y1, y2, cote, n):
    """Une accolade fine le long des elements concernes, a ECART du bord,
    la pastille au milieu, cote exterieur. cote = -1 : a gauche ; 1 : a droite."""
    d = ImageDraw.Draw(c); col = (120, 80, 36); e = 5
    xa = x + cote * ECART
    d.line([(xa, y1), (xa, y2)], fill=col, width=e)
    d.line([(xa, y1), (xa - cote * 22, y1)], fill=col, width=e)
    d.line([(xa, y2), (xa - cote * 22, y2)], fill=col, width=e)
    ym = (y1 + y2) // 2
    d.line([(xa, ym), (xa + cote * 26, ym)], fill=col, width=e)
    badge(c, xa + cote * 66, ym, n)

def legende(c, x, y, n, titre, texte, larg=900):
    badge(c, x + 34, y + 34, n)
    d = ImageDraw.Draw(c)
    d.text((x + 100, y - 4), titre, font=P(FRIZ, 64), fill=ENCRE)
    d.text((x + 102, y + 78), texte, font=P(FRIZ, 44), fill=ENCRE2)

def pied(c, famille, icone, titre, sous):
    d = ImageDraw.Draw(c)
    y = H - 300
    d.line([(160, y - 80), (W - 160, y - 80)], fill=(150, 110, 60), width=3)
    col = FAMILLES[famille]
    r = 70; cx, cy = 230, y + 110
    i = Image.open(icone).convert('RGBA').resize((2 * r, 2 * r), Image.LANCZOS)
    m = Image.new('L', i.size, 0); ImageDraw.Draw(m).ellipse([0, 0, 2 * r - 1, 2 * r - 1], fill=255); i.putalpha(m)
    d.ellipse([cx - r - 12, cy - r - 12, cx + r + 12, cy + r + 12], fill=col)
    c.alpha_composite(i, (cx - r, cy - r))
    d.text((360, y + 10), titre, font=P(FRIZ, 110), fill=ENCRE)
    d.text((364, y + 150), sous, font=P(FRIZ, 56), fill=ENCRE2)
    l = LOGO.copy(); l.thumbnail((250, 250), Image.LANCZOS)
    c.alpha_composite(l, (W - l.width - 140, H - l.height - 55))

def macrocore():
    src = Image.open('macro.png')
    fen = src.crop((22, 2, 738, 822))
    fen = ImageEnhance.Brightness(fen).enhance(1.55); fen = ImageEnhance.Contrast(fen).enhance(1.1)
    k = 1650 / fen.height; fen = fen.resize((int(fen.width * k), 1650), Image.LANCZOS)
    fen = detourer(fen, 22)
    c = fond(); x0, y0 = 360, 90
    poser(c, fen, x0, y0)
    s = lambda px, py: (x0 + int(px * k), y0 + int(py * k))
    g = x0
    accolade(c, g, s(0, 330)[1], s(0, 388)[1], -1, 1)
    accolade(c, g, s(0, 482)[1], s(0, 612)[1], -1, 2)
    accolade(c, g, s(0, 708)[1], s(0, 765)[1], -1, 3)
    legende(c, 2000, 420, 1, "Prendre la main sur une fenêtre", "La manette pilote la fenêtre choisie")
    legende(c, 2000, 820, 2, "Ouvrir toute la suite", "Chaque add-on a son bouton, toujours au même endroit")
    legende(c, 2000, 1220, 3, "Guider en un geste", "Quêtes, récoltes, rendus : la flèche part")
    pied(c, "outils", 'embleme_detoure.png', "Toute la suite sous la main", "MacroCore : chaque fenêtre et chaque guidage à portée de manette")
    c.convert('RGB').save('canevas_macrocore.png')

def fabrications():
    src = Image.open('fab.png').convert('RGBA')
    # Les deux panneaux a leur vraie place l'un contre l'autre (comme en jeu) :
    # on garde l'ensemble et on efface seulement ce qui n'est pas a eux.
    ox, oy = 8, 130
    tout = src.crop((ox, oy, 1412, 1638))
    m = Image.new('L', tout.size, 0); dm = ImageDraw.Draw(m)
    dm.rounded_rectangle([12 - ox, 162 - oy, 716 - ox, 892 - oy], 14, fill=255)
    dm.rounded_rectangle([724 - ox, 135 - oy, 1410 - ox, 1636 - oy], 14, fill=255)
    tout.putalpha(m)
    k = 1640 / tout.height
    tout = tout.resize((int(tout.width * k), 1640), Image.LANCZOS)
    c = fond(); x0, y0 = 260, 50
    poser(c, tout, x0, y0)
    s = lambda px, py: (x0 + int((px - ox) * k), y0 + int((py - oy) * k))
    gauche = s(12, 0)[0]; droite = s(1410, 0)[0]
    accolade(c, gauche, s(0, 545)[1], s(0, 715)[1], -1, 1)     # composants et totaux
    accolade(c, droite, s(0, 445)[1], s(0, 915)[1], 1, 2)      # banque, banquier, courrier
    accolade(c, droite, s(0, 945)[1], s(0, 1525)[1], 1, 3)     # fabrications dans l'ordre
    lx = droite + ECART + 200
    legende(c, lx, 330, 1, "Le total d'entrée", "Tout ce qu'il faut, dès le départ")
    legende(c, lx, 730, 2, "Vos banquiers mis à profit", "Sortir, envoyer, relever")
    legende(c, lx, 1130, 3, "Les étapes dans l'ordre", "Récolter, fabriquer, monter")
    pied(c, "artisanat", J + "icone_inv_misc_gear_01.imageset/icone_inv_misc_gear_01.png",
         "Du rang 83 au rang 125, sans rien oublier", "CraftCore : chaque composant, chaque banquier, chaque fabrication dans l'ordre")
    c.convert('RGB').save('canevas_fabrications.png')

macrocore(); fabrications()
