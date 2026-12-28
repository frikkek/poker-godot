"""Texturas do Donos da Praça: tabuleiro (português e inglês), notas e carta. Tudo desenhado aqui; nomes, preços e cores vêm de donos_dados.gd.
Uso: python tools/gerar_tabuleiro_donos.py [tabuleiro|mesa|notas|carta]   Saída: poker/assets/donos/*.png
Vista de cima com -Z para cima: a casa 0 fica embaixo à direita e o jogo anda no sentido do relógio.
"""
import math
import os
import random
import re
import sys
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "poker")
SAI = os.path.join(RAIZ, "assets", "donos")
FONTE = os.path.join(RAIZ, "assets", "fontes", "LilitaOne-Regular.ttf")
TAM, LADO, CANTO, LOTE = 2048, 1.30, 0.20, 0.90 / 7
TINTA, CREME, OURO, BRANCO = (38, 26, 30), (252, 241, 214), (240, 184, 66), (255, 253, 245)
VERM, AZUL, VERDE, MARROM, CINZA = (214, 52, 48), (58, 112, 190), (74, 158, 76), (134, 82, 46), (150, 152, 160)

INGLES = {
    "Largada": "Start", "Carrinho de Pipoca": "Popcorn Cart", "Fofoca": "Gossip", "Banca do Jornal": "Corner Newsstand",
    "Ponto do Bonde": "Tram Stop", "Barraca do Caldo": "Soup Stall", "Barbearia do Bigode": "Mustache Barbers",
    "Sebo da Coruja": "Owl's Old Books", "Xilindró": "The Slammer", "Padaria do Sonho": "Sweet Dream Bakery",
    "Caixa-d'Água": "Water Tower", "Sorveteria Polar": "Polar Ice Cream", "Loja de Chapéus": "Hat Shop",
    "Balsa do Jacaré": "Gator Ferry", "Fliperama do Guaxinim": "Raccoon Arcade", "Estúdio do Sapo": "Frog Studio",
    "Rede na Sombra": "Shady Hammock", "Boteco da Sinuca": "Pool Hall Pub", "Cantina da Vó": "Grandma's Kitchen",
    "Cinema Pipoca": "Popcorn Cinema", "Balão do Tucano": "Toucan Balloon", "Circo do Macaco": "Monkey Circus",
    "Teatro da Gata": "Cat Theater", "Camburão": "Police Van", "Hotel Banheira": "Bathtub Hotel",
    "Vaga-lumes S.A.": "Fireflies Inc.", "Joalheria do Barão": "Baron's Jewels", "Trem da Meia-Noite": "Midnight Train",
    "Cassino do Leão": "Lion's Casino", "Taxa da Prefeitura": "City Hall Tax", "Palácio da Praça": "Palace on the Square",
    "Passou, recebeu!": "Pass and get paid!", "Visita não paga": "Visitors go free", "Aqui ninguém cobra": "Nobody pays here",
    "Direto pro Xilindró!": "Straight to the Slammer!", "Pague": "Pay", "Donos da Praça": "Lords of the Square"}


def dados():
    s = open(os.path.join(RAIZ, "scripts", "donos", "donos_dados.gd"), encoding="utf8").read()
    bloco = s[s.index("const TABULEIRO"):s.index("const CORES")]
    casas = []
    for m in re.finditer(r"\{(.*?)\}", bloco):
        c = {}
        for k, a, b in re.findall(r'"(\w+)":\s*(?:"([^"]*)"|(\d+))', m.group(1)):
            c[k] = a if a else int(b)
        casas.append(c)
    linha = s[s.index("const CORES"):s.index("const OBRA")]
    cores = [tuple(int(float(v) * 255) for v in t.split(",")) for t in re.findall(r"Color\(([^)]*)\)", linha)]
    assert len(casas) == 32 and len(cores) == 8
    return casas, cores


def esc(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c[:3])


def mis(a, b, t):
    return tuple(int(x + (y - x) * t) for x, y in zip(a, b))


def macio(pts, n=8):
    """Curva fechada passando pelos pontos."""
    r, q = [], len(pts)
    for i in range(q):
        p0, p1, p2, p3 = (pts[(i + k) % q] for k in (-1, 0, 1, 2))
        for j in range(n):
            t = j / n
            r.append(tuple(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3) for a, b, c, d in zip(p0, p1, p2, p3)))
    return r


class Des:
    """Desenho em unidades de 0 a 100 com contorno de tinta."""
    def __init__(self, px=900, uw=100, uh=100):
        self.k = px / uw
        self.im = Image.new("RGBA", (px, int(px * uh / uw)), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)

    def p(self, pts):
        return [(x * self.k, y * self.k) for x, y in pts]

    def lin(self, pts, c=TINTA, w=2.6):
        q = self.p(pts)
        self.d.line(q, fill=c, width=max(1, int(w * self.k)), joint="curve")
        r = w * self.k / 2
        for x, y in (q[0], q[-1]):
            self.d.ellipse([x - r, y - r, x + r, y + r], fill=c)

    def pol(self, pts, c, w=2.6, t=TINTA):
        self.d.polygon(self.p(pts), fill=c)
        if w:
            self.lin(list(pts) + [pts[0], pts[1]], t, w)

    def bol(self, pts, c, w=2.6):
        self.pol(macio(pts), c, w)

    def el(self, x, y, rx, ry=None, c=BRANCO, w=2.6, a=0):
        ry = rx if ry is None else ry
        ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a))
        pts = [(x + rx * math.cos(t) * ca - ry * math.sin(t) * sa, y + rx * math.cos(t) * sa + ry * math.sin(t) * ca) for t in [math.tau * i / 60 for i in range(60)]]
        self.pol(pts, c, w)

    def ret(self, x0, y0, x1, y1, c, r=2, w=2.6):
        pts = []
        for cx, cy, a in ((x1 - r, y0 + r, -90), (x1 - r, y1 - r, 0), (x0 + r, y1 - r, 90), (x0 + r, y0 + r, 180)):
            pts += [(cx + r * math.cos(math.radians(a + q)), cy + r * math.sin(math.radians(a + q))) for q in (0, 22, 45, 68, 90)]
        self.pol(pts, c, w)

    def arco(self, x, y, r, a0, a1, c=TINTA, w=2.6, ry=None):
        ry = ry or r
        self.lin([(x + r * math.cos(math.radians(a0 + (a1 - a0) * i / 24)), y + ry * math.sin(math.radians(a0 + (a1 - a0) * i / 24))) for i in range(25)], c, w)

    def olho(self, x, y, r=4, dx=0.0):
        self.el(x, y, r, r * 1.1, BRANCO, 1.6)
        self.el(x + dx, y + .3, r * .5, r * .6, TINTA, 0)
        self.el(x + dx - r * .2, y - r * .25, r * .18, None, BRANCO, 0)

    def txt(self, x, y, s, tam, c, w=0, t=TINTA):
        self.d.text((x * self.k, y * self.k), s, font=ImageFont.truetype(FONTE, int(tam * self.k)), fill=c, anchor="mm", stroke_width=int(w * self.k), stroke_fill=t)

    def pronto(self, vivo=True):
        """Volume: a borda de baixo escurece e a de cima clareia, só por dentro do desenho."""
        if vivo:
            a = self.im.getchannel("A")
            k = int(self.k * 5)
            for dx, dy, cor, f in ((-k, -k, (30, 10, 40), .3), (k, k, (255, 255, 235), .3)):
                fora = ImageChops.subtract(a, ImageChops.offset(a, dx, dy)).filter(ImageFilter.GaussianBlur(self.k * 1.8))
                fora = ImageChops.multiply(fora, a).point(lambda v: int(v * f))
                cam = Image.new("RGBA", self.im.size, cor + (0,))
                cam.putalpha(fora)
                self.im = Image.alpha_composite(self.im, cam)
        return self.im


# ---------- um desenho por casa ----------
def pipoca(d, x, y, s, n=9, semente=3):
    r = random.Random(semente)
    for i in range(n):
        a, q = r.random() * math.tau, r.random() ** .5
        px, py = x + math.cos(a) * q * s, y + math.sin(a) * q * s * .5
        for k in range(3):
            d.el(px + math.cos(k * 2.1 + i) * 2.6, py + math.sin(k * 2.1 + i) * 2.4, 3.6, None, BRANCO if k else (255, 232, 160), 1.4)


def toldinho(d, x0, x1, y0, y1, c, n=6):
    w = (x1 - x0) / n
    for i in range(n):
        a = x0 + i * w
        cor = c if i % 2 == 0 else BRANCO
        d.pol([(a, y0), (a + w, y0), (a + w, y1)] + [(a + w / 2 + w / 2 * math.cos(math.radians(q)), y1 + w * .45 * math.sin(math.radians(q))) for q in range(0, 181, 20)] + [(a, y1)], cor, 2)


def i_pipoca(d):
    for x in (30, 70):
        d.el(x, 84, 11, None, MARROM)
        d.el(x, 84, 5, None, OURO, 2)
    d.ret(18, 58, 82, 78, VERM)
    for x in (28, 46, 64):
        d.ret(x, 59.5, x + 9, 76.5, CREME, 1, 0)
    d.ret(24, 30, 76, 58, (190, 226, 238))
    pipoca(d, 50, 51, 20, 12)
    d.lin([(24, 58), (76, 58)])
    d.lin([(82, 62), (94, 54)], TINTA, 4)
    toldinho(d, 16, 84, 14, 26, OURO, 6)


def i_jornal(d):
    d.ret(14, 34, 86, 90, (46, 110, 96))
    d.ret(22, 42, 78, 66, (30, 44, 52), 1)
    for i, c in enumerate((VERM, OURO, AZUL, BRANCO)):
        d.ret(25 + i * 13.3, 46, 35.5 + i * 13.3, 64, c, 1, 1.8)
        d.lin([(28 + i * 13.3, 50), (32.5 + i * 13.3, 50)], TINTA, 1.6)
        d.el(30.2 + i * 13.3, 57, 3, None, CREME, 1.2)
    toldinho(d, 8, 92, 16, 32, VERM, 7)
    d.pol([(28, 70), (74, 66), (77, 92), (31, 96)], BRANCO)
    d.lin([(34, 76), (70, 73)], TINTA, 4)
    d.pol([(36, 81), (50, 80), (51, 90), (37, 91)], CINZA, 1.2)
    for y in (80, 84.5, 89):
        d.lin([(55, y), (71, y - 1.4)], (110, 100, 100), 1.6)


def i_bonde(d):
    d.lin([(8, 92), (92, 92)], (90, 80, 80), 3)
    for x in (32, 68):
        d.el(x, 86, 7, None, CINZA)
    d.lin([(50, 18), (66, 5)], TINTA, 3)
    d.ret(12, 16, 88, 26, CREME, 4)
    d.ret(18, 26, 82, 60, (120, 70, 40), 1)
    for x in (22, 37, 52, 67):
        d.ret(x, 30, x + 11, 56, (255, 232, 160), 1, 2)
    d.ret(12, 56, 88, 82, OURO, 4)
    d.ret(12, 66, 88, 71, VERM, 0, 1.6)
    d.el(50, 62, 6, None, BRANCO, 2)
    d.ret(8, 80, 92, 86, MARROM, 1)


def i_caldo(d):
    for x in (36, 50, 64):
        d.lin([(x + 3 * math.sin(i * .7), 30 - i * 2.4) for i in range(10)], (170, 160, 168), 3.4)
    d.el(50, 46, 38, 10, CINZA)
    d.el(50, 45, 32, 7, (226, 140, 50), 2)
    for x, y in ((38, 44), (52, 47), (64, 43)):
        d.el(x, y, 3.6, 2, VERDE, 1.2)
    d.pol([(12, 47), (18, 80), (26, 88), (74, 88), (82, 80), (88, 47)] + [(50 + 38 * math.cos(math.radians(q)), 47 + 10 * math.sin(math.radians(q))) for q in range(0, 181, 15)], (120, 124, 134))
    d.arco(9, 60, 7, 90, 270, TINTA, 4)
    d.arco(91, 60, 7, -90, 90, TINTA, 4)
    d.lin([(66, 42), (90, 12)], MARROM, 6)
    d.lin([(28, 66), (72, 66)], (190, 194, 204), 4)


def i_barba(d):
    d.ret(37, 10, 63, 20, CINZA, 3)
    d.ret(40, 20, 60, 66, BRANCO, 0)
    for i in range(4):
        y = 24 + i * 11
        d.pol([(41.4, y + 7), (58.6, y - 2), (58.6, y + 3), (41.4, y + 12)], (VERM, AZUL)[i % 2], 0)
    d.lin([(40, 20), (40, 66)])
    d.lin([(60, 20), (60, 66)])
    d.ret(37, 60, 63, 68, CINZA, 3)
    for s in (-1, 1):
        d.bol([(50, 72), (50 + s * 14, 68), (50 + s * 30, 75), (50 + s * 41, 62), (50 + s * 44, 76), (50 + s * 30, 91), (50 + s * 12, 89), (50, 81)], (70, 40, 28))
        d.arco(50 + s * 20, 90, 18, -110 if s > 0 else -70, -70 if s > 0 else -110, (140, 92, 66), 2)


def i_coruja(d):
    for i, c in enumerate((VERM, VERDE, AZUL)):
        d.ret(14 + i * 3, 86 - i * 9, 88 - i * 4, 95 - i * 9, c, 1.5)
        d.ret(70, 88 - i * 9, 85 - i * 4, 93 - i * 9, CREME, 0, 0)
    d.bol([(50, 14), (72, 20), (78, 46), (68, 68), (50, 72), (32, 68), (22, 46), (28, 20)], (150, 98, 58))
    d.pol([(27, 26), (24, 6), (42, 17)], (150, 98, 58))
    d.pol([(73, 26), (76, 6), (58, 17)], (150, 98, 58))
    d.el(50, 56, 15, 14, (232, 200, 150), 0)
    for x, y in ((43, 53), (50, 50), (57, 53), (46, 60), (54, 60)):
        d.arco(x, y, 3, 0, 180, (150, 98, 58), 1.8)
    for s in (-1, 1):
        d.el(50 + s * 12, 32, 12, None, CREME)
        d.el(50 + s * 11, 33, 5.5, None, TINTA, 0)
        d.el(50 + s * 11 - 2, 31, 1.8, None, BRANCO, 0)
    d.pol([(45, 38), (55, 38), (50, 48)], OURO, 2)


def i_sonho(d):
    d.ret(8, 80, 92, 90, (190, 130, 74), 5)
    d.bol([(50, 22), (78, 28), (90, 50), (82, 74), (50, 80), (18, 74), (10, 50), (22, 28)], (226, 150, 64))
    d.bol([(50, 18), (78, 25), (88, 44), (76, 48), (66, 44), (54, 50), (42, 44), (28, 49), (12, 44), (22, 25)], BRANCO, 2)
    d.bol([(14, 58), (34, 54), (50, 60), (68, 54), (87, 58), (80, 68), (64, 65), (58, 78), (46, 66), (26, 69)], (255, 214, 92), 2)
    r = random.Random(4)
    for _ in range(16):
        d.el(24 + r.random() * 52, 25 + r.random() * 14, 1.1, None, (214, 190, 160), 0)


def i_agua(d):
    for a, b in ((28, 18), (72, 82)):
        d.lin([(a, 56), (b, 94)], MARROM, 5)
    d.lin([(24, 74), (74, 90)], MARROM, 3)
    d.lin([(76, 74), (26, 90)], MARROM, 3)
    d.ret(20, 28, 80, 60, (92, 170, 206), 3)
    for x in (32, 44, 56, 68):
        d.lin([(x, 30), (x, 58)], (60, 128, 168), 1.8)
    d.lin([(20, 36), (80, 36)], TINTA, 2.4)
    d.lin([(20, 53), (80, 53)], TINTA, 2.4)
    d.pol([(14, 29), (50, 6), (86, 29)], VERM)
    d.pol(gota(50, 46, 12), BRANCO, 2.2)


def gota(x, y, r):
    return [(x, y - r * 1.5)] + [(x + r * .8 * math.cos(math.radians(q)), y + r * .2 + r * .8 * math.sin(math.radians(q))) for q in range(-25, 206, 11)]


def i_sorvete(d):
    d.pol([(30, 52), (70, 52), (50, 97)], (226, 160, 84))
    for i in range(4):
        d.lin([(34 + i * 9, 55), (42 + i * 6, 74 - i * 5)], MARROM, 1.6)
        d.lin([(66 - i * 9, 55), (58 - i * 6, 74 - i * 5)], MARROM, 1.6)
    d.el(34, 42, 17, None, (255, 160, 190))
    d.el(66, 42, 17, None, (120, 208, 196))
    d.el(50, 27, 19, None, BRANCO)
    for s in (-1, 1):   # o urso polar é a bola de cima
        d.el(50 + s * 14, 12, 6, None, BRANCO)
        d.el(50 + s * 7, 24, 2.2, None, TINTA, 0)
    d.el(50, 32, 8, 6, (226, 232, 240), 1.6)
    d.el(50, 29.5, 3.4, 2.4, TINTA, 0)
    d.bol([(26, 54), (50, 50), (74, 54), (66, 62), (58, 56), (48, 66), (38, 57), (32, 62)], (255, 160, 190), 2)


def i_chapeu(d):
    d.lin([(50, 66), (50, 90)], MARROM, 7)
    d.ret(30, 88, 70, 95, MARROM, 3)
    d.el(50, 58, 43, 13, (226, 172, 82), 2.6)
    for r in (36, 29):
        d.arco(50, 58, r, 0, 180, (176, 120, 46), 1.6, r * .3)
    d.bol([(26, 56), (30, 26), (42, 17), (50, 22), (58, 17), (70, 26), (74, 56), (50, 63)], (240, 192, 100))
    d.bol([(26, 46), (50, 53), (74, 46), (74.5, 56), (50, 63), (25.5, 56)], VERM, 2)
    for x in (38, 50, 62):
        d.lin([(x, 26), (x - (50 - x) * .1, 44)], (196, 140, 58), 1.6)
    d.lin([(72, 50), (88, 26)], AZUL, 4)


def i_balsa(d):
    d.ret(24, 34, 58, 56, BRANCO, 1)
    for x in (30, 44):
        d.el(x + 4, 45, 4.5, None, (150, 214, 236), 2)
    toldinho(d, 20, 62, 22, 32, VERDE, 5)
    d.bol([(58, 48), (60, 36), (68, 32), (74, 38), (92, 42), (95, 49), (88, 53), (72, 54), (68, 62), (58, 62)], VERDE)
    d.olho(68, 35, 4.5, 1)
    for x in (76, 82, 88):
        d.pol([(x, 52.5), (x + 4, 52), (x + 2, 57)], BRANCO, 1)
    d.pol([(6, 56), (94, 60), (84, 80), (16, 80)], VERM)
    d.lin([(10, 64), (90, 67)], CREME, 3)
    for k in range(2):
        d.lin([(4 + i * 4, 82 + k * 8 + 3 * math.sin(i * 1.1 + k)) for i in range(24)], AZUL if k else (92, 176, 220), 5)


def i_flipe(d):
    d.pol([(24, 8), (76, 8), (80, 36), (86, 58), (82, 94), (18, 94), (14, 58), (20, 36)], (110, 62, 160))
    d.ret(26, 12, 74, 22, OURO, 2, 2)
    d.ret(25, 26, 75, 55, (20, 26, 44), 3)
    d.bol([(50, 33), (62, 35), (68, 44), (60, 51), (50, 53), (40, 51), (32, 44), (38, 35)], CINZA, 0)
    for s in (-1, 1):
        d.pol([(50 + s * 10, 35), (50 + s * 17, 28), (50 + s * 17, 40)], CINZA, 0)
        d.el(50 + s * 9, 42, 7, 5, (44, 44, 54), 0, s * 20)
        d.el(50 + s * 8.5, 42, 2.3, None, (150, 255, 170), 0)
    d.el(50, 49, 2.6, 2, TINTA, 0)
    d.pol([(17, 58), (83, 58), (88, 70), (12, 70)], (74, 40, 112))
    d.lin([(32, 64), (32, 56)], TINTA, 3.4)
    d.el(32, 54, 4.4, None, VERM, 2)
    for x, c in ((52, OURO), (62, VERDE), (72, AZUL)):
        d.el(x, 64, 3.8, 3, c, 1.8)
    d.ret(38, 76, 62, 88, (40, 24, 60), 1)
    d.lin([(50, 79), (50, 85)], OURO, 2.6)


def i_sapo(d):
    d.bol([(50, 26), (78, 32), (88, 54), (74, 74), (50, 78), (26, 74), (12, 54), (22, 32)], (110, 190, 74))
    d.bol([(50, 56), (80, 54), (72, 71), (50, 75), (28, 71), (20, 54)], (206, 232, 150), 0)
    for s in (-1, 1):
        d.el(50 + s * 19, 26, 12, None, (110, 190, 74))
        d.olho(50 + s * 19, 25, 7.5)
    d.arco(50, 34, 45, -180, 0, TINTA, 5, 32)
    for s in (-1, 1):
        d.ret(min(50 + s * 38, 50 + s * 52) + s * 2, 30, max(50 + s * 38, 50 + s * 52) + s * 2, 56, VERM, 5)
    d.arco(50, 46, 26, 20, 160, TINTA, 3, 14)
    d.lin([(50, 84), (50, 98)], TINTA, 5)
    d.ret(41, 64, 59, 88, CINZA, 8)
    for y in (71, 76, 81):
        d.lin([(44, y), (56, y)], (90, 92, 104), 1.6)


def i_sinuca(d):
    d.lin([(10, 90), (80, 8)], MARROM, 6)
    d.lin([(74, 15), (80, 8)], CREME, 6)
    d.pol([(56, 30), (88, 30), (85, 90), (59, 90)], (250, 190, 60))
    for x in (66, 77):
        d.lin([(x, 46), (x, 80)], (222, 146, 30), 3)
    d.arco(88, 58, 9, -90, 90, TINTA, 4, 14)
    for x, r in ((60, 7), (70, 9), (82, 8)):
        d.el(x, 29, r, None, BRANCO, 2.2)
    d.el(32, 68, 24, None, (30, 28, 34))
    d.el(32, 66, 11.5, None, BRANCO, 0)
    d.txt(32, 66, "8", 19, TINTA)
    d.arco(32, 68, 18, 195, 250, (150, 150, 164), 3)


def i_vo(d):
    d.el(50, 80, 42, 13, BRANCO)
    d.el(50, 78, 32, 8, (224, 232, 240), 1.6)
    r = random.Random(9)
    for i in range(16):
        x = 28 + i * 2.9
        d.arco(x, 66 + r.random() * 6, 8 + r.random() * 6, r.random() * 90, 180 + r.random() * 120, (240, 196, 92), 3.2, 8)
    d.bol([(32, 60), (50, 52), (68, 60), (64, 68), (56, 65), (48, 71), (38, 66)], VERM, 2)
    for x, y in ((42, 53), (56, 50), (51, 60)):
        d.el(x, y, 7, None, (140, 78, 46), 2.2)
    d.bol([(62, 48), (74, 40), (72, 52)], VERDE, 1.8)
    d.lin([(82, 22), (64, 58)], CINZA, 4.4)
    for k in (-1, 0, 1):
        d.lin([(66 + k * 4, 52 + k * 1.6), (62 + k * 4, 62 + k * 1.6)], CINZA, 2.2)
    d.el(26, 26, 14, 12, (224, 224, 232))   # o coque da vó
    d.el(40, 14, 7, None, (224, 224, 232))
    d.bol([(26, 20), (44, 18), (52, 30), (48, 44), (34, 46), (24, 36)], (240, 190, 150))
    d.bol([(24, 30), (26, 16), (42, 13), (52, 24), (40, 21), (32, 26)], (224, 224, 232), 2)
    for x in (35, 45):
        d.el(x, 31, 4.4, None, (210, 236, 246), 1.8)
    d.arco(40, 37, 6, 20, 160, TINTA, 2)


def i_cinema(d):
    d.pol([(8, 20), (76, 6), (79, 18), (11, 32)], (40, 38, 46))
    for i in range(4):
        x = 13 + i * 16.5
        d.pol([(x, 30.5 - i * 3.4), (x + 7, 29 - i * 3.4), (x + 11, 17.6 - i * 3.4), (x + 4, 19 - i * 3.4)], BRANCO, 0)
    d.ret(10, 32, 80, 72, (40, 38, 46), 2)
    d.pol([(34, 42), (34, 62), (52, 52)], OURO, 0)
    pipoca(d, 72, 52, 18, 13, 5)
    d.pol([(52, 56), (92, 56), (86, 95), (58, 95)], VERM)
    for a, b in ((60, 63.5), (74, 73.5)):
        d.pol([(a, 57.6), (a + 7, 57.6), (b + 5, 93.6), (b, 93.6)], BRANCO, 0)


def i_balao(d):
    d.el(50, 38, 36, 33, VERM)
    for r, c in ((24, OURO), (10, VERM)):
        d.el(50, 38, r, 33, c, 2)
    for s in (-1, 1):
        d.lin([(50 + s * 20, 64), (50 + s * 11, 80)], TINTA, 2)
    d.bol([(41, 80), (40, 68), (48, 61), (57, 64), (59, 80)], (30, 30, 38))
    d.bol([(43, 78), (45, 70), (53, 69), (56, 79)], BRANCO, 0)
    d.bol([(54, 63), (68, 60), (84, 67), (87, 77), (74, 73), (57, 72)], (250, 146, 30))
    d.el(83, 72, 3.6, 4.4, TINTA, 0, 30)
    d.olho(50, 67, 3.6, .8)
    d.ret(36, 79, 64, 95, (190, 126, 60), 3)
    d.lin([(37, 85), (63, 85)], MARROM, 1.6)
    d.lin([(37, 90), (63, 90)], MARROM, 1.6)


def i_circo(d):
    for i in range(6):
        a, b = 10 + i * 13.33, 10 + (i + 1) * 13.33
        d.pol([(50, 14), (a, 46), (b, 46)], VERM if i % 2 else CREME, 1.6)
        d.pol([(a, 46), (b, 46), (b - (b - 50) * .1, 92), (a - (a - 50) * .1, 92)], CREME if i % 2 else VERM, 1.6)
    d.lin([(50, 14), (50, 3)], TINTA, 2.4)
    d.pol([(50, 2), (66, 6), (50, 10)], OURO, 1.8)
    d.el(50, 68, 21, 20, (130, 80, 48))
    for s in (-1, 1):
        d.el(50 + s * 23, 66, 8, None, (130, 80, 48))
        d.el(50 + s * 23, 66, 4, None, (236, 186, 140), 0)
    d.bol([(50, 60), (60, 55), (66, 66), (63, 80), (50, 86), (37, 80), (34, 66), (40, 55)], (236, 186, 140), 0)
    for s in (-1, 1):
        d.olho(50 + s * 8, 64, 4.4)
    d.el(50, 74, 4, 3, VERM, 1.6)
    d.arco(50, 74, 9, 20, 160, TINTA, 2.4, 7)
    d.pol([(38, 50), (50, 30), (62, 50)], AZUL, 2.2)
    d.el(50, 29, 4, None, OURO, 1.8)


def i_gata(d):
    for s in (-1, 1):
        d.pol([(50 + s * 47, 6), (50 + s * 47, 92), (50 + s * 34, 92), (50 + s * 36, 54), (50 + s * 14, 14), (50, 12), (50, 6)], (176, 30, 48), 2.4)
        for k in (40, 43):
            d.lin([(50 + s * k, 16), (50 + s * k, 88)], (120, 14, 34), 1.6)
    d.lin([(6, 7), (94, 7)], OURO, 6)
    for s in (-1, 1):
        d.pol([(50 + s * 12, 34), (50 + s * 28, 18), (50 + s * 29, 48)], (84, 76, 92))
        d.pol([(50 + s * 18, 34), (50 + s * 25, 26), (50 + s * 25, 42)], (246, 160, 170), 0)
    d.bol([(50, 32), (72, 38), (80, 58), (68, 78), (50, 82), (32, 78), (20, 58), (28, 38)], (84, 76, 92))
    d.bol([(20, 52), (36, 46), (50, 52), (64, 46), (80, 52), (74, 64), (60, 66), (50, 60), (40, 66), (26, 64)], OURO, 2.2)
    for s in (-1, 1):
        d.el(50 + s * 14, 56, 6.4, 5, (150, 226, 120), 1.8)
        d.el(50 + s * 14, 56, 1.6, 4.4, TINTA, 0)
        for k in (-1, 1):
            d.lin([(50 + s * 18, 72 + k * 2), (50 + s * 36, 71 + k * 5)], BRANCO, 1.4)
    d.pol([(46, 67), (54, 67), (50, 72)], (246, 130, 150), 1.4)
    d.arco(45.5, 72, 4.5, 0, 180, BRANCO, 1.8)
    d.arco(54.5, 72, 4.5, 0, 180, BRANCO, 1.8)


def i_banheira(d):
    d.lin([(20, 50), (20, 16), (34, 12), (38, 22)], CINZA, 5)
    d.pol([(30, 22), (46, 22), (43, 30), (33, 30)], CINZA)
    for x, y in ((34, 36), (40, 40), (36, 44)):
        d.pol(gota(x, y, 2.4), (110, 190, 226), 1)
    for x in (24, 74):
        d.el(x, 88, 6, None, OURO)
    d.pol([(8, 52), (92, 52), (88, 74), (76, 86), (24, 86), (12, 74)], BRANCO)
    d.bol([(16, 66), (50, 70), (84, 66), (76, 80), (50, 82), (24, 80)], (214, 226, 238), 0)
    r = random.Random(2)
    for i in range(13):
        d.el(16 + i * 5.7, 47 - r.random() * 9, 5 + r.random() * 4, None, (232, 246, 252), 1.8)
    d.bol([(62, 40), (60, 26), (68, 18), (78, 22), (78, 34), (88, 34), (84, 46), (66, 47)], (255, 210, 60))
    d.pol([(61, 25), (52, 28), (61, 31)], (246, 130, 30), 2)
    d.el(67, 25, 2, None, TINTA, 0)
    d.ret(5, 48, 95, 56, BRANCO, 4)


def i_vaga(d):
    for s in (-1, 1):
        d.el(50 + s * 21, 40, 22, 9, (200, 232, 240), 2.2, s * -28)
    for r, a in ((30, 60), (24, 90), (18, 140)):
        cam = Image.new("RGBA", d.im.size, (0, 0, 0, 0))
        ImageDraw.Draw(cam).ellipse([v * d.k for v in (50 - r, 72 - r * .8, 50 + r, 72 + r * .8)], fill=(255, 230, 80, a))
        d.im.alpha_composite(cam)
    d.el(50, 70, 13, 19, (255, 226, 70))
    for y in (63, 71, 79):
        d.arco(50, y - 4, 12, 25, 155, (214, 160, 30), 2, 5)
    d.el(50, 46, 12, 13, (60, 50, 60))
    d.el(50, 29, 12, 11, VERM)
    for s in (-1, 1):
        d.olho(50 + s * 5, 27, 4.2)
        d.lin([(50 + s * 5, 19), (50 + s * 9, 9), (50 + s * 15, 7)], TINTA, 2.4)
    d.arco(50, 32, 4, 20, 160, TINTA, 2)
    d.pol([(83, 58), (76, 74), (82, 74), (78, 90), (92, 70), (85, 70), (89, 58)], OURO, 2)


def i_joia(d):
    c = (110, 216, 232)
    d.pol([(26, 34), (74, 34), (92, 54), (50, 96), (8, 54)], c)
    d.pol([(26, 34), (34, 54), (8, 54)], (190, 244, 250), 1.6)
    d.pol([(26, 34), (50, 34), (34, 54)], (150, 232, 244), 1.6)
    d.pol([(74, 34), (66, 54), (50, 34)], (220, 252, 255), 1.6)
    d.pol([(74, 34), (92, 54), (66, 54)], (90, 190, 214), 1.6)
    d.pol([(34, 54), (66, 54), (50, 96)], (160, 236, 246), 1.6)
    d.pol([(66, 54), (92, 54), (50, 96)], (70, 160, 190), 1.6)
    d.pol([(28, 28), (24, 8), (38, 18), (50, 3), (62, 18), (76, 8), (72, 28)], OURO)
    for x, q in ((36, VERM), (50, VERDE), (64, VERM)):
        d.el(x, 23, 2.8, None, q, 1.4)
    for x, y in ((14, 24), (88, 34), (84, 84)):
        d.pol([(x + (6 if i % 2 == 0 else 1.8) * math.cos(i * math.pi / 4), y + (6 if i % 2 == 0 else 1.8) * math.sin(i * math.pi / 4)) for i in range(8)], BRANCO, 1.4)


def i_trem(d):
    d.el(50, 46, 45, 43, (34, 40, 92))
    d.el(76, 22, 9, None, (255, 236, 170), 0)
    d.el(72, 20, 8, None, (34, 40, 92), 0)
    for x, y in ((22, 24), (34, 12), (14, 44), (88, 44)):
        d.el(x, y, 1.6, None, BRANCO, 0)
    d.pol([(30, 90), (70, 90), (84, 98), (16, 98)], (90, 74, 70), 2)
    d.ret(24, 26, 76, 82, (52, 92, 110), 14)
    d.ret(24, 58, 76, 66, OURO, 0, 1.8)
    for s in (-1, 1):
        d.ret(min(50 + s * 3, 50 + s * 20), 36, max(50 + s * 3, 50 + s * 20), 53, (255, 226, 140), 2)
        d.el(50 + s * 17, 74, 5, None, (255, 246, 190), 2)
    d.ret(42, 28, 58, 33, BRANCO, 1, 1.6)
    d.pol([(28, 82), (72, 82), (64, 92), (36, 92)], VERM)


def i_leao(d):
    d.pol([(50 + (45 if i % 2 else 37) * math.cos(math.tau * i / 28), 50 + (45 if i % 2 else 37) * math.sin(math.tau * i / 28)) for i in range(28)], (186, 88, 30))
    for s in (-1, 1):
        d.el(50 + s * 22, 26, 8, None, (244, 186, 84))
    d.bol([(50, 22), (70, 28), (76, 50), (66, 72), (50, 78), (34, 72), (24, 50), (30, 28)], (244, 186, 84))
    d.bol([(50, 56), (62, 54), (66, 66), (50, 74), (34, 66), (38, 54)], CREME, 0)
    for s in (-1, 1):
        d.pol([(50 + s * 5, 38), (50 + s * 22, 35), (50 + s * 21, 47), (50 + s * 8, 48)], TINTA, 2)
        d.lin([(50 + s * 10, 41), (50 + s * 16, 40)], (150, 170, 200), 2.4)
    d.lin([(44, 40), (56, 40)], TINTA, 3)
    d.pol([(44, 54), (56, 54), (50, 61)], (120, 60, 50), 2)
    d.arco(44, 62, 6, 0, 150, TINTA, 2.4)
    d.arco(56, 62, 6, 30, 180, TINTA, 2.4)
    d.el(78, 80, 16, None, VERM)
    for i in range(6):
        a = i * math.tau / 6
        d.lin([(78 + 12.5 * math.cos(a), 80 + 12.5 * math.sin(a)), (78 + 14 * math.cos(a), 80 + 14 * math.sin(a))], BRANCO, 4)
    d.el(78, 80, 9, None, BRANCO, 1.6)
    d.pol([(78, 74), (83, 80), (78, 86), (73, 80)], VERM, 0)


def i_taxa(d):
    d.pol([(16, 10), (70, 6), (76, 84), (68, 80), (60, 87), (50, 82), (40, 89), (30, 84), (22, 90)], BRANCO)
    d.lin([(26, 20), (62, 17)], TINTA, 4.4)
    for i, y in enumerate((30, 39, 48)):
        d.lin([(27, y), (48, y - 1.4)], (130, 120, 124), 2.4)
        d.lin([(58, y - 2), (65, y - 2.6)], VERM, 2.8)
    d.el(40, 66, 12, None, (214, 224, 250), 2)
    d.lin([(34, 66), (39, 71), (47, 60)], AZUL, 3.4)
    d.el(76, 40, 9, None, VERM)
    d.pol([(71, 46), (81, 46), (83, 62), (69, 62)], VERM)
    d.ret(58, 62, 94, 74, MARROM, 3)
    d.ret(61, 74, 91, 80, VERM, 1)


def i_palacio(d):
    d.ret(8, 84, 92, 94, (206, 196, 180), 1)
    d.ret(14, 50, 86, 85, (250, 226, 170), 1)
    for x in (19, 32, 61, 74):
        d.ret(x, 58, x + 8, 85, BRANCO, 1, 1.8)
    d.pol([(43, 85), (43, 68)] + [(50 + 7 * math.cos(math.radians(a)), 67 + 7 * math.sin(math.radians(a))) for a in range(180, 361, 20)] + [(57, 85)], (110, 60, 40), 2)
    d.pol([(8, 52), (50, 36), (92, 52)], (250, 226, 170))
    d.el(50, 46, 3.6, None, OURO, 1.6)
    d.pol([(30, 39)] + [(50 + 20 * math.cos(math.radians(a)), 34 + 20 * math.sin(math.radians(a))) for a in range(180, 361, 12)] + [(70, 39), (50, 33)], (70, 160, 144))
    for a in (225, 270, 315):
        d.lin([(50 + 3 * math.cos(math.radians(a)), 15), (50 + 13 * math.cos(math.radians(a)), 32)], (40, 118, 106), 1.8)
    d.lin([(50, 15), (50, 2)], TINTA, 2.4)
    d.pol([(50, 2), (68, 5), (50, 10)], VERM, 1.8)
    for x in (12, 88):
        d.el(x, 80, 8, 10, VERDE, 2)


def i_fofoca(d):
    d.bol([(12, 28), (34, 10), (68, 10), (90, 30), (86, 54), (60, 64), (44, 62), (24, 78), (26, 58), (12, 46)], (255, 226, 92))
    d.bol([(26, 36), (38, 27), (50, 32), (62, 27), (74, 36), (62, 50), (50, 53), (38, 50)], VERM, 2.4)
    d.bol([(32, 37), (50, 38), (68, 37), (58, 43), (50, 44), (42, 43)], BRANCO, 1.8)
    for i in range(3):   # a notícia correndo
        d.arco(58, 78, 9 + i * 8, -50, 50, (150, 70, 170), 3.6)
    d.bol([(38, 78), (48, 70), (56, 74), (56, 84), (48, 90), (40, 86)], (240, 190, 150), 2.2)


ICONES = {1: i_pipoca, 2: i_fofoca, 3: i_jornal, 4: i_bonde, 5: i_caldo, 6: i_barba, 7: i_coruja, 9: i_sonho, 10: i_agua, 11: i_sorvete,
          12: i_chapeu, 13: i_balsa, 14: i_flipe, 15: i_sapo, 17: i_sinuca, 18: i_fofoca, 19: i_vo, 20: i_cinema, 21: i_balao, 22: i_circo,
          23: i_gata, 25: i_banheira, 26: i_vaga, 27: i_joia, 28: i_trem, 29: i_leao, 30: i_taxa, 31: i_palacio}


# ---------- cantos (100 x 100; o nome vai embaixo) ----------
def c_largada(d):
    d.ret(0, 0, 100, 100, (92, 188, 176), 0, 0)
    for i in range(16):   # sol
        a = math.tau * i / 16
        d.pol([(50, 46), (50 + 90 * math.cos(a - .09), 46 + 90 * math.sin(a - .09)), (50 + 90 * math.cos(a + .09), 46 + 90 * math.sin(a + .09))], (116, 206, 190), 0)
    d.pol([(0, 74), (100, 74), (100, 100), (0, 100)], (208, 196, 172), 0)
    for i in range(12):
        for j in range(2):
            d.pol([(i * 8.4, 62 + j * 6), (i * 8.4 + 8.4, 62 + j * 6), (i * 8.4 + 8.4, 68 + j * 6), (i * 8.4, 68 + j * 6)], TINTA if (i + j) % 2 else BRANCO, 0)
    for x in (14, 86):
        d.ret(x - 4, 20, x + 4, 66, VERM, 1)
        for k in range(4):
            d.ret(x - 2.7, 24 + k * 11, x + 2.7, 29 + k * 11, CREME, 0, 0)
        d.el(x, 15, 5, None, OURO, 2)
    d.pol([(80, 34), (44, 34), (44, 24), (20, 41), (44, 58), (44, 48), (80, 48)], OURO, 3)
    for i in range(9):   # bandeirinhas
        x = 18 + i * 8
        y = 8 + 6 * math.sin(math.pi * i / 8)
        d.pol([(x - 3.4, y), (x + 3.4, y), (x + 3.4, y + 9), (x, y + 6), (x - 3.4, y + 9)], (VERM, OURO, AZUL, BRANCO)[i % 4], 1.4)
    d.lin([(18 + i * 8, 8 + 6 * math.sin(math.pi * i / 8)) for i in range(9)], TINTA, 1.4)


def c_xilindro(d):
    d.ret(0, 0, 100, 100, (196, 112, 78), 0, 0)
    for j in range(13):
        for i in range(-1, 9):
            x = i * 13 + (6.5 if j % 2 else 0)
            d.ret(x + .5, j * 6 + .5, x + 12.5, j * 6 + 5.5, esc((204, 104, 70), .88 + ((i * 7 + j * 5) % 5) * .05), .8, 0)
    d.pol([(18, 70), (18, 32)] + [(50 + 32 * math.cos(math.radians(a)), 32 + 24 * math.sin(math.radians(a))) for a in range(180, 361, 10)] + [(82, 32), (82, 70)], (232, 214, 180), 3)
    d.pol([(25, 65), (25, 33)] + [(50 + 25 * math.cos(math.radians(a)), 32 + 18 * math.sin(math.radians(a))) for a in range(180, 361, 10)] + [(75, 33), (75, 65)], (28, 22, 38), 2)
    for x in (41, 59):   # tem alguém aí dentro
        d.el(x, 38, 6.4, 7, (255, 240, 140), 0)
        d.el(x + 1.6, 39, 2.6, 3.4, TINTA, 0)
    d.arco(50, 58, 9, 205, 335, (255, 240, 140), 2, 6)
    for x in (32, 41, 50, 59, 68):
        y = 32 - 18 * math.sqrt(max(0, 1 - ((x - 50) / 25) ** 2))
        d.lin([(x, y), (x, 65)], TINTA, 5.4)
        d.lin([(x - .4, y + 1), (x - .4, 64)], (166, 172, 186), 3)
    d.lin([(24, 48), (76, 48)], TINTA, 5)
    d.lin([(25, 48), (75, 48)], (166, 172, 186), 2.6)
    for x in (41, 59):
        d.bol([(x - 5, 50), (x, 48), (x + 5, 50), (x + 4, 56), (x - 4, 56)], (150, 112, 82), 2)
    d.ret(44, 65, 56, 76, OURO, 2)
    d.arco(50, 66, 4, 180, 360, TINTA, 2.6)
    d.el(50, 69.6, 1.7, None, TINTA, 0)


def c_rede(d):
    d.ret(0, 0, 100, 100, (140, 214, 236), 0, 0)
    d.el(50, 20, 13, None, (255, 222, 90), 0)
    d.pol([(0, 44), (100, 44), (100, 62), (0, 62)], (46, 150, 190), 0)
    for i in range(6):
        d.lin([(6 + i * 17, 49 + i % 3 * 4), (14 + i * 17, 49 + i % 3 * 4)], (190, 236, 244), 1.6)
    d.pol(macio([(-10, 62), (20, 56), (50, 60), (80, 56), (110, 62), (110, 110), (-10, 110)]), (246, 216, 150), 0)
    d.el(50, 74, 30, 4, (214, 176, 110), 0)
    for s in (-1, 1):
        d.pol([(50 + s * 41, 80), (50 + s * 33, 80), (50 + s * 34, 46), (50 + s * 30, 16), (50 + s * 35, 15), (50 + s * 39, 46)], (160, 108, 62))
        for k in range(5):
            d.lin([(50 + s * (33 - k * .1), 26 + k * 10), (50 + s * 38.5, 25 + k * 10)], (110, 68, 38), 1.6)
        for a in (-150, -110, -60, -20, 25, 155):
            q = math.radians(a)
            x, y = 50 + s * 32, 14
            f = [(x + math.cos(q) * t, y + math.sin(q) * t * .7 + (t / 24) ** 2 * 11) for t in (0, 8, 16, 26)]
            d.bol([f[0], (f[1][0], f[1][1] - 4), (f[2][0], f[2][1] - 3), f[3], (f[2][0], f[2][1] + 3), (f[1][0], f[1][1] + 2)], VERDE, 2)
        for k in (-3, 3):
            d.el(50 + s * 32 + k, 19, 3.4, None, (120, 74, 40), 1.6)
    borda = [(20 + i * 5, 36 + 18 * math.sin(math.pi * i / 12)) for i in range(13)]
    fundo = [(20 + i * 5, 36 + 36 * math.sin(math.pi * i / 12) ** .8) for i in range(13)]
    d.pol([(x, y - 3 * math.sin(math.pi * (x - 20) / 60)) for x, y in borda] + fundo[::-1], (150, 40, 44), 2.4)
    d.bol([(46, 52), (56, 45), (67, 47), (70, 56), (56, 60), (44, 58)], (150, 104, 70), 2.2)   # capivara no cochilo
    d.lin([(66, 49), (74, 41)], (150, 104, 70), 5)
    d.bol([(30, 45), (36, 40), (44, 41), (49, 49), (46, 57), (36, 58), (29, 54)], (166, 116, 78), 2.4)
    d.el(44, 41.5, 3, None, (120, 80, 54), 1.8)
    d.el(31, 50, 3.6, 4.4, (112, 74, 50), 1.6)
    d.arco(39, 47, 3, 20, 160, TINTA, 2)
    for i in range(12):
        d.pol([borda[i], borda[i + 1], fundo[i + 1], fundo[i]], (VERM, OURO, BRANCO, AZUL)[i % 4], 0)
    d.lin(borda, TINTA, 2.4)
    d.lin(fundo, TINTA, 2.4)
    d.txt(50, 36, "z", 9, BRANCO, 1)
    d.txt(57, 27, "z", 12, BRANCO, 1)


def c_camburao(d):
    d.ret(0, 0, 100, 100, (44, 50, 98), 0, 0)
    for i in range(10):
        a = math.radians(-172 + i * 19)
        d.pol([(50, 24), (50 + 90 * math.cos(a - .07), 24 + 90 * math.sin(a - .07)), (50 + 90 * math.cos(a + .07), 24 + 90 * math.sin(a + .07))], (200, 60, 70) if i % 2 else (70, 110, 200), 0)
    for x, h in ((0, 34), (17, 22), (34, 30), (60, 26), (76, 38), (90, 24)):
        d.ret(x, 60 - h, x + 15, 66, (30, 34, 70), 0, 0)
        for k in range(3):
            d.ret(x + 3 + (k % 2) * 6, 63 - h + k * 7, x + 6 + (k % 2) * 6, 66.5 - h + k * 7, (255, 220, 120), 0, 0)
    d.pol([(0, 66), (100, 66), (100, 100), (0, 100)], (74, 72, 84), 0)
    for i in range(5):
        d.ret(3 + i * 21, 75, 14 + i * 21, 77, OURO, 0, 0)
    d.ret(32, 22, 92, 66, (246, 246, 250), 5)
    d.pol([(33, 36), (18, 37), (10, 50), (8, 66), (33, 66)], (246, 246, 250))
    d.pol([(30, 39), (19, 40), (14, 50), (30, 50)], (160, 214, 236), 2)
    d.ret(33.3, 47, 90.7, 55, AZUL, 0, 0)
    d.ret(48, 28, 84, 43, (28, 22, 38), 2)
    d.el(60, 36, 4, None, (255, 240, 140), 0)
    d.el(71, 36, 4, None, (255, 240, 140), 0)
    d.el(61, 36.6, 1.8, None, TINTA, 0)
    d.el(72, 36.6, 1.8, None, TINTA, 0)
    for x in (54, 60, 66, 72, 78):
        d.lin([(x, 28), (x, 43)], (166, 172, 186), 2.6)
    d.ret(44, 15, 54, 22, VERM, 2)
    d.ret(55, 15, 65, 22, AZUL, 2)
    d.el(11, 58, 3, None, (255, 236, 150), 1.6)
    d.lin([(5, 66), (94, 66)], TINTA, 4)
    for x in (24, 76):
        d.el(x, 67, 9.5, None, (40, 38, 46))
        d.el(x, 67, 4.4, None, CINZA, 1.8)


CANTOS = {0: (c_largada, "Passou, recebeu!", (190, 52, 44)), 8: (c_xilindro, "Visita não paga", (86, 48, 40)),
          16: (c_rede, "Aqui ninguém cobra", (30, 108, 96)), 24: (c_camburao, "Direto pro Xilindró!", (36, 44, 104))}


# ---------- montagem ----------
def fonte(t):
    return ImageFont.truetype(FONTE, max(6, int(t)))


def cabe(txt, larg, alt, maior, linhas=3):
    """A quebra de linhas que deixa a letra maior, sem largar "do" sozinho."""
    pal = txt.replace("-", "- ").split(" ")   # palavra com hífen também pode quebrar
    melhor = None
    for m in range(1 << (len(pal) - 1)):
        ls, atual = [], pal[0]
        for i, p in enumerate(pal[1:]):
            if m >> i & 1:
                ls.append(atual)
                atual = p
            else:
                atual += ("" if atual.endswith("-") else " ") + p
        ls.append(atual)
        if len(ls) > linhas:
            continue
        w = max(fonte(200).getlength(l) for l in ls) / 200
        t = min(maior, larg / w, alt / (len(ls) * .93))
        nota = t * (.7 if any(len(l) <= 3 for l in ls) else 1) - len(ls) * .4
        if melhor is None or nota > melhor[0]:
            melhor = (nota, t, ls)
    return melhor[1], melhor[2]


def escreve(d, cx, cy, txt, larg, alt, maior, cor, linhas=3, borda=0, cb=TINTA):
    t, ls = cabe(txt, larg, alt, maior, linhas)
    for i, l in enumerate(ls):
        d.text((cx, cy + (i - (len(ls) - 1) / 2) * t * .93), l, font=fonte(t), fill=cor, anchor="mm", stroke_width=int(borda), stroke_fill=cb)


def icone(f, tam):
    d = Des(900)
    f(d)
    im = d.pronto()
    fundo = im.getchannel("A").filter(ImageFilter.MaxFilter(15)).filter(ImageFilter.GaussianBlur(3)).point(lambda v: min(255, v * 2))
    r = Image.new("RGBA", im.size, BRANCO + (0,))
    r.putalpha(fundo)
    return Image.alpha_composite(r, im).resize((tam, tam), Image.LANCZOS)


def casa(i, c, cores, en, w, h):
    """Um lote em pé (a borda do tabuleiro é embaixo), 4x maior que na textura."""
    S = 4
    W, H = w * S, h * S
    u = W / 202.6
    im = Image.new("RGB", (W, H), TINTA)
    d = ImageDraw.Draw(im)
    tr = (lambda s: INGLES[s]) if en else (lambda s: s)
    tipo = c["tipo"]
    cor = cores[c["grupo"]] if tipo == "lote" else {"transporte": (62, 78, 98), "servico": (32, 132, 132), "fofoca": (142, 70, 168), "taxa": (112, 116, 92)}[tipo]
    esc_ = esc(cor, .55)
    R = lambda a, b, e, f, cc, r=0, **k: d.rounded_rectangle([a * u, b * u, e * u, f * u], r * u, fill=cc, **k)
    R(2, 2, 200.6, 313, cor, 9)
    # raios finos no fundo, para não ficar chapado
    cam = Image.new("L", (W, H), 0)
    cd = ImageDraw.Draw(cam)
    for k in range(20):
        a = math.tau * k / 20
        cd.polygon([(101 * u, 112 * u)] + [((101 + 260 * math.cos(a + q)) * u, (112 + 260 * math.sin(a + q)) * u) for q in (-.075, .075)], fill=46)
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).rounded_rectangle([2 * u, 2 * u, 200.6 * u, 313 * u], 9 * u, fill=255)
    im.paste(Image.new("RGB", (W, H), BRANCO), (0, 0), ImageChops.multiply(cam, m))
    d = ImageDraw.Draw(im)
    if tipo == "lote":   # toldo da lojinha
        n = 7
        lw = 198.6 / n
        for q in range(n):
            a = 2 + q * lw
            cc = esc(cor, .8) if q % 2 == 0 else BRANCO
            d.rounded_rectangle([a * u, 2 * u, (a + lw) * u, 38 * u], 8 * u if q in (0, n - 1) else 0, fill=cc)
            d.rectangle([a * u, 14 * u, (a + lw) * u, 38 * u], fill=cc)
            d.pieslice([a * u, 24 * u, (a + lw) * u, 52 * u], 0, 180, fill=cc)
            d.arc([a * u, 24 * u, (a + lw) * u, 52 * u], 0, 180, fill=TINTA, width=int(2.4 * u))
        R(2, 2, 200.6, 9, esc_, 4)
    elif tipo == "transporte":   # trilho
        R(2, 14, 200.6, 34, (40, 50, 64))
        for q in range(9):
            R(8 + q * 22, 10, 16 + q * 22, 38, (150, 104, 66), 2)
        for y in (15, 29):
            R(2, y, 200.6, y + 4, (206, 212, 222))
    elif tipo == "servico":   # cano
        R(2, 14, 200.6, 34, (120, 206, 200))
        R(2, 17, 200.6, 21, (216, 248, 244))
        for x in (30, 95, 160):
            R(x, 10, x + 12, 38, (18, 88, 92), 3)
    elif tipo == "fofoca":   # três pontinhos
        for q in range(9):
            d.ellipse([(10 + q * 21) * u, 16 * u, (24 + q * 21) * u, 30 * u], fill=((255, 226, 92), (240, 150, 200), BRANCO)[q % 3])
    else:   # carimbo
        for q in range(12):
            d.polygon([(x * u, y * u) for x, y in ((q * 17, 10), (q * 17 + 9, 10), (q * 17 + 1, 36), (q * 17 - 8, 36))], fill=(224, 206, 150))
        d.rectangle([0, 0, 2 * u, H], fill=TINTA)
        d.rectangle([200.6 * u, 0, W, H], fill=TINTA)
    cx, cy, r = 101.3, 112, 63   # medalhão
    if tipo == "lote":
        d.ellipse([(cx - r - 3) * u, (cy - r - 3) * u, (cx + r + 3) * u, (cy + r + 3) * u], fill=esc_)
        d.ellipse([(cx - r) * u, (cy - r) * u, (cx + r) * u, (cy + r) * u], fill=OURO)
        d.ellipse([(cx - r + 4) * u, (cy - r + 4) * u, (cx + r - 4) * u, (cy + r - 4) * u], fill=mis(CREME, cor, .1))
    else:
        for q, cc in ((r + 8, esc_), (r + 5, OURO), (r + 1, mis(CREME, cor, .12))):
            d.regular_polygon((cx * u, cy * u, q * u), 8, 22.5, fill=cc)
    t = int(116 * u)
    ic = icone(ICONES[i], t)
    im.paste(ic, (int(cx * u - t / 2), int(cy * u - t / 2)), ic)
    d = ImageDraw.Draw(im)
    preco = str(c.get("preco", c.get("valor", "")))
    fim = 272 if preco else 306
    R(7, 180, 195.6, fim + 3, esc_, 9)
    R(7, 179, 195.6, fim, CREME, 9)
    escreve(d, cx * u, (179 + fim) / 2 * u, tr(c["nome"]), 178 * u, (fim - 179 - 6) * u, 50 * u, TINTA)
    if preco:
        s = preco if "preco" in c else tr("Pague") + " " + preco
        f = fonte(38 * u)
        lt = f.getlength(s) / u
        nota = 0 if "valor" in c else 34
        x0 = cx - (lt + nota) / 2
        if nota:   # notinha antes do preço
            R(x0, 283, x0 + 27, 302, esc_, 3)
            R(x0 + 1.5, 284.5, x0 + 25.5, 300.5, (176, 226, 150), 2)
            d.ellipse([(x0 + 8.5) * u, 287 * u, (x0 + 18.5) * u, 298 * u], fill=(60, 130, 66))
        d.text(((x0 + nota) * u, 293 * u), s, font=f, fill=BRANCO, anchor="lm", stroke_width=int(3 * u), stroke_fill=esc_)
    return im.resize((w, h), Image.LANCZOS)


def canto(i, c, en, w):
    f, frase, cor = CANTOS[i]
    d = Des(w * 4)
    f(d)
    im = d.pronto(False).convert("RGB")
    W = w * 4
    u = W / 100
    q = ImageDraw.Draw(im)
    tr = (lambda s: INGLES[s]) if en else (lambda s: s)
    q.rounded_rectangle([4 * u, 77 * u, 96 * u, 97 * u], 4 * u, fill=cor, outline=OURO, width=int(1.1 * u))
    escreve(q, 50 * u, 83.8 * u, tr(c["nome"]), 84 * u, 13 * u, 13.5 * u, BRANCO, 1)
    escreve(q, 50 * u, 92.8 * u, tr(frase), 84 * u, 7 * u, 6.6 * u, (255, 226, 150), 1)
    r = Image.new("RGB", (W, W), TINTA)
    m = Image.new("L", (W, W), 0)
    ImageDraw.Draw(m).rounded_rectangle([.8 * u, .8 * u, 99.2 * u, 99.2 * u], 4 * u, fill=255)
    r.paste(im, (0, 0), m)
    return r.resize((w, w), Image.LANCZOS)


def praca(n, en):
    """A Praça da Sorte vista de cima: ondas de calçada portuguesa em volta do sol, letreiro na roda e canteiros nos cantos."""
    S = 2
    N = n * S
    k = N / .90   # pixels por metro
    y, x = np.mgrid[0:N, 0:N].astype(np.float32)
    x, y = (x - N / 2 + .5) / k, (y - N / 2 + .5) / k
    rng = np.random.default_rng(7)
    sorteio = rng.random(1 << 16)
    r = np.hypot(x, y)
    T = .0062
    kr = np.floor(r / T)
    rc = (kr + .5) * T
    nn = np.maximum(6, np.round(math.tau * rc / T))
    at = (np.arctan2(y, x) / math.tau) % 1.0 * nn
    j = np.floor(at)
    ac = (j + .5) / nn * math.tau
    fr, fa = r / T - kr, at - j
    ids = ((kr * 911 + j * 37) % 65536).astype(int)
    junta = np.minimum(np.minimum(fr, 1 - fr), np.minimum(fa, 1 - fa)) < .08
    CL, ES, VE, OU, AZ = (232, 224, 204), (52, 48, 56), (176, 46, 40), (232, 176, 70), (36, 104, 110)
    cor = np.zeros((N, N, 3), np.float32)
    # chão de fora, em leques
    qx, qy = np.floor(x / T), np.floor(y / T)
    gx, gy = (qx + .5) * T, (qy + .5) * T
    L = .13
    ln = np.floor(gy / (L / 2))
    melhor = np.zeros((N, N), bool)
    feito = np.zeros((N, N), bool)
    for dl in (1, 0, -1):   # o leque de baixo cobre o de cima
        l2 = ln + dl
        des = np.where(l2 % 2 == 0, 0, L / 2)
        cx = np.round((gx - des) / L) * L + des
        q = np.hypot(gx - cx, gy - (l2 + 1) * L / 2)
        dentro = (q < L / 2 * 1.02) & ~feito
        melhor |= dentro & ((q > L / 2 * .88) | (np.abs(q - L * .27) < L * .035) | (q < L * .09))
        feito |= dentro
    fora = np.where(melhor[..., None], (150, 128, 108), (222, 208, 182)).astype(np.float32)
    j2 = np.minimum(np.minimum(x / T - qx, 1 - x / T + qx), np.minimum(y / T - qy, 1 - y / T + qy)) < .08
    id2 = ((qx * 131 + qy * 977) % 65536).astype(int)
    R = .415
    def pinta(mask, c):
        cor[mask] = c
    pinta(r >= 0, CL)
    onda = np.floor((rc + .0125 * np.sin(ac * 16 + np.floor(rc / .0496) * 0)) / .0235) % 2 == 0
    pinta(onda & (rc > .155) & (rc < .335), ES)
    raio = np.abs(((ac * 16 / math.tau) % 1) - .5) * 2   # 0 no meio da ponta
    pinta(rc < .155, AZ)
    pinta((rc < .150 - .062 * raio), OU)
    pinta((rc < .132 - .062 * raio), VE)
    for a, b, c in ((.150, .162, OU), (.144, .150, ES), (.331, .343, OU), (.343, .403, VE), (.403, .410, OU), (.410, .417, ES)):
        pinta((rc >= a) & (rc < b), c)
    disco = r < .417
    ids = np.where(disco, ids, id2)
    jj = np.where(disco, junta, j2)
    cor = np.where(disco[..., None], cor, fora)
    # canteiros
    grama = np.zeros((N, N), bool)
    for sx in (-1, 1):
        for sy in (-1, 1):
            q = np.hypot(gx - sx * .45, gy - sy * .45)
            for lim, c in ((.150, ES), (.144, OU), (.138, (238, 230, 214))):
                m = (q < lim) & ~disco & (np.hypot(gx, gy) > .428)
                cor[m] = c
            m = (np.hypot(x - sx * .45, y - sy * .45) < .130) & (r > .437) & (np.abs(x) < .444) & (np.abs(y) < .444)
            grama |= m
    brilho = .87 + .2 * sorteio[ids]
    cor *= np.where(jj, .62, brilho)[..., None]
    ruido = rng.random((N // 6 + 1, N // 6 + 1)).repeat(6, 0).repeat(6, 1)[:N, :N]
    cor = np.where(grama[..., None], np.array((92, 158, 70), np.float32) * (.86 + .26 * ruido)[..., None], cor)
    im = Image.fromarray(np.clip(cor, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    rr = random.Random(5)
    for sx in (-1, 1):   # flores, árvores vistas de cima e bancos
        for sy in (-1, 1):
            px = lambda a, b: ((a * sx + .45) * k, (b * sy + .45) * k)
            for _ in range(46):
                a, q = rr.random() * math.pi / 2, .035 + rr.random() * .088
                fx, fy = .444 - q * math.cos(a) * .96, .444 - q * math.sin(a) * .96
                if math.hypot(fx, fy) < .447:
                    continue
                X, Y = px(fx, fy)
                c = rr.choice((VERM, OURO, (240, 130, 180), BRANCO, (150, 100, 210)))
                for z in range(5):
                    d.ellipse([X + 6 * math.cos(z * 1.257) - 5, Y + 6 * math.sin(z * 1.257) - 5, X + 6 * math.cos(z * 1.257) + 5, Y + 6 * math.sin(z * 1.257) + 5], fill=c)
                d.ellipse([X - 4, Y - 4, X + 4, Y + 4], fill=(120, 70, 20) if c == OURO else (255, 220, 90))
            X, Y = px(.402, .402)
            for dx, q, c in ((8, 74, (56, 104, 48)), (0, 70, (48, 122, 56)), (0, 60, (66, 146, 66))):
                d.polygon([(X + dx + (q + 6 * math.sin(z * 1.3)) * math.cos(math.tau * z / 40), Y + dx + (q + 6 * math.sin(z * 1.3)) * math.sin(math.tau * z / 40)) for z in range(40)], fill=c)
    # letreiro na roda vermelha, com a base das letras para a borda
    tx = (INGLES["Donos da Praça"] if en else "Donos da Praça").upper()
    f = fonte(.047 * k)
    rm = .373 * k
    passo = lambda s: (f.getlength(s) + .003 * k) / rm
    for lado in range(4):
        a = -sum(passo(q) for q in tx) / 2
        for ch in tx:
            m = a + passo(ch) / 2
            a += passo(ch)
            g = Image.new("L", (int(.08 * k),) * 2, 0)
            ImageDraw.Draw(g).text((g.width / 2, g.height * .5 + .0165 * k), ch, font=f, fill=255, anchor="ms")
            b = Image.new("L", g.size, 0)
            ImageDraw.Draw(b).text((g.width / 2, g.height * .5 + .0165 * k), ch, font=f, fill=255, anchor="ms", stroke_width=int(.004 * k), stroke_fill=255)
            ang = lado * math.pi / 2 + m
            cx, cy = N / 2 + rm * math.sin(ang), N / 2 + rm * math.cos(ang)
            giro = math.degrees(ang)
            for q, c in ((b, (92, 16, 24)), (g, (255, 214, 110))):
                q = q.rotate(giro, Image.BICUBIC)
                im.paste(c, (int(cx - q.width / 2), int(cy - q.height / 2)), q)
        ang = lado * math.pi / 2 + math.pi / 4
        X, Y = N / 2 + rm * math.sin(ang), N / 2 + rm * math.cos(ang)
        for q, c in ((.026, (92, 16, 24)), (.021, (255, 214, 110))):
            d.polygon([(X + q * k * (1 if z % 2 == 0 else .42) * math.cos(z * math.pi / 5 + math.pi / 2 - ang), Y + q * k * (1 if z % 2 == 0 else .42) * math.sin(z * math.pi / 5 + math.pi / 2 - ang)) for z in range(10)], fill=c)
    return im.resize((n, n), Image.LANCZOS)


def tabuleiro(en):
    casas, cores = dados()
    im = Image.new("RGB", (TAM, TAM), TINTA)
    e = TAM / LADO
    c0 = round(CANTO * e)
    marcas = [round((CANTO + LOTE * k) * e) for k in range(8)]
    m = marcas[7] - marcas[0]
    im.paste(praca(m, en), (c0, c0))
    d = ImageDraw.Draw(im)
    d.rectangle([c0, c0, TAM - c0 - 1, TAM - c0 - 1], outline=TINTA, width=4)
    for i, c in enumerate(casas):
        lado, k = divmod(i, 8)
        if k == 0:
            t = canto(i, c, en, c0)
            x, y = ((TAM - c0, TAM - c0), (0, TAM - c0), (0, 0), (TAM - c0, 0))[lado]
        else:
            a, b = marcas[7 - k], marcas[8 - k]   # distância da ponta esquerda, vista por quem senta nesse lado
            t = casa(i, c, cores, en, b - a, c0)
            x, y = ((a, TAM - c0), (0, a), (TAM - b, 0), (TAM - c0, TAM - b))[lado]
        im.paste(t.rotate(-90 * lado, expand=True), (x, y))
    im.save(os.path.join(SAI, "tabuleiro_en.png" if en else "tabuleiro.png"), optimize=True)


def mesa():
    """Tampo da mesa hexagonal (textura de 2,04 m): a calçada da praça em fiadas paralelas aos lados, em tons calmos, para o
    tabuleiro, as notas e as placas aparecerem. O pano de pedra acaba a 0,875 m do centro (meio de cada lado)."""
    N = 4096
    k = N / 2.04
    y, x = np.mgrid[0:N, 0:N].astype(np.float32)
    x, y = (x - N / 2 + .5) / k, (y - N / 2 + .5) / k      # y para baixo = +Z do jogo
    sorteio = np.random.default_rng(11).random(1 << 16)
    T = .0125
    lado = np.round(np.arctan2(x, y) / (math.pi / 3)) % 6
    g = lado * math.pi / 3
    h, u = x * np.sin(g) + y * np.cos(g), x * np.cos(g) - y * np.sin(g)
    kh, ku = np.floor(h / T), np.floor(u / T + .5)
    hc, uc = (kh + .5) * T, ku * T
    fh, fu = h / T - kh, u / T + .5 - ku
    cor = np.empty((N, N, 3), np.float32)
    cor[:] = (30, 74, 78)
    cor[np.floor((hc + .02 * np.cos(uc * math.tau / .2)) / .047) % 2 == 0] = (44, 100, 102)
    ouro, verm = (206, 156, 62), (122, 34, 34)
    for a, b, c in ((.7875, .8, ouro), (.8, .8625, verm), (.8625, 2, ouro)):
        cor[(hc >= a) & (hc < b)] = c
    cor[(np.abs(((uc / .125 + .5) % 1) - .5) * 2 * .055 + np.abs(hc - .83125) < .029) & (hc >= .8) & (hc < .8625)] = (224, 190, 110)
    junta = np.minimum(np.minimum(fh, 1 - fh), np.minimum(fu, 1 - fu)) < .07
    cor *= np.where(junta, .6, .88 + .2 * sorteio[((kh * 911 + ku * 37 + lado * 5077) % 65536).astype(int)])[..., None]
    Image.fromarray(np.clip(cor, 0, 255).astype(np.uint8)).resize((TAM, TAM), Image.LANCZOS).save(os.path.join(SAI, "mesa.png"), optimize=True)


# ---------- notas e carta ----------
NOTAS = {5: ((196, 128, 74), i_sapo), 10: ((74, 146, 196), i_coruja), 50: ((206, 84, 130), i_gata), 100: ((78, 150, 84), i_circo), 500: ((222, 150, 40), i_leao)}


def guilhoche(d, cx, cy, r, cor, w, a=9, b=.32):
    for f in range(3):
        d.line([(cx + r * (1 - b * f * .5) * (1 + b * .4 * math.sin(a * t + f)) * math.cos(t), cy + r * (1 - b * f * .5) * (1 + b * .4 * math.sin(a * t + f)) * math.sin(t)) for t in [math.tau * i / 240 for i in range(241)]], fill=cor, width=w)


def nota(v, cor, bicho):
    W, H = 2250, 1050
    for verso in (False, True):
        im = Image.new("RGB", (W, H), mis(CREME, cor, .45))
        d = ImageDraw.Draw(im)
        for i in range(60):   # ondas finas
            d.line([(x, i * 19 - 20 + 26 * math.sin(x / 130 + i * .32)) for x in range(0, W + 30, 30)], fill=mis(CREME, cor, .62), width=5)
        d.rounded_rectangle([45, 45, W - 45, H - 45], 60, outline=esc(cor, .72), width=26)
        d.rounded_rectangle([90, 90, W - 90, H - 90], 40, outline=cor, width=9)
        for x in (300, W - 300):
            guilhoche(d, x, H / 2, 330, mis(CREME, cor, .75), 7, 11)
        d.ellipse([W / 2 - 385, H / 2 - 385, W / 2 + 385, H / 2 + 385], fill=esc(cor, .72))
        d.ellipse([W / 2 - 355, H / 2 - 355, W / 2 + 355, H / 2 + 355], fill=mis(CREME, cor, .2))
        if verso:
            for q in range(6):   # o chafariz da praça, de cima
                rr = 330 - q * 52
                d.regular_polygon((W / 2, H / 2, rr), 16, q * 11, fill=(cor, CREME, esc(cor, .72))[q % 3])
        else:
            ic = icone(bicho, 600)
            im.paste(ic, (W // 2 - 300, H // 2 - 300), ic)
            d = ImageDraw.Draw(im)
        for x in (300, W - 300):
            d.text((x, H / 2), str(v), font=fonte(330 if v < 100 else 250), fill=esc(cor, .42), anchor="mm", stroke_width=20, stroke_fill=CREME)
        im.resize((768, 358), Image.LANCZOS).save(os.path.join(SAI, "nota_%d%s.png" % (v, "_verso" if verso else "")), optimize=True)


def carta():
    W, H = 1240, 1800   # 0,062 x 0,09
    roxo, am = (142, 70, 168), (255, 226, 92)
    im = Image.new("RGB", (W, H), roxo)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([50, 50, W - 50, H - 50], 80, fill=CREME)
    d.rounded_rectangle([78, 78, W - 78, H - 78], 60, outline=am, width=14)
    ic = icone(i_fofoca, 520)
    d.pieslice([W / 2 - 480, -390, W / 2 + 480, 610], 0, 180, fill=roxo)
    d.rectangle([W / 2 - 480, 50, W / 2 + 480, 112], fill=roxo)
    im.paste(ic, (W // 2 - 260, 60), ic)
    d = ImageDraw.Draw(im)
    for x in range(170, W - 160, 60):
        d.ellipse([x - 9, H - 175, x + 9, H - 157], fill=roxo)
    im.resize((620, 900), Image.LANCZOS).save(os.path.join(SAI, "carta_frente.png"), optimize=True)
    im = Image.new("RGB", (W, H), CREME)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([50, 50, W - 50, H - 50], 80, fill=roxo)
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).rounded_rectangle([90, 90, W - 90, H - 90], 55, fill=255)
    p = Image.new("RGB", (W, H), roxo)
    pd = ImageDraw.Draw(p)
    for j in range(24):   # balõezinhos de conversa
        for i in range(12):
            x, y = i * 120 + (60 if j % 2 else 0), j * 82
            c = ((168, 98, 194), (116, 50, 142))[(i + j) % 2]
            pd.ellipse([x - 38, y - 27, x + 38, y + 27], fill=c)
            pd.polygon([(x - 24, y + 14), (x - 34, y + 42), (x - 2, y + 24)], fill=c)
    im.paste(p, (0, 0), m)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([90, 90, W - 90, H - 90], 55, outline=am, width=14)
    d.ellipse([W / 2 - 400, H / 2 - 400, W / 2 + 400, H / 2 + 400], fill=am)
    d.ellipse([W / 2 - 370, H / 2 - 370, W / 2 + 370, H / 2 + 370], fill=CREME)
    ic = icone(i_fofoca, 640)
    im.paste(ic, (W // 2 - 320, H // 2 - 320), ic)
    im.resize((620, 900), Image.LANCZOS).save(os.path.join(SAI, "carta_verso.png"), optimize=True)


if __name__ == "__main__":
    os.makedirs(SAI, exist_ok=True)
    oque = sys.argv[1:] or ["tabuleiro", "mesa", "notas", "carta"]
    if "tabuleiro" in oque:
        tabuleiro(False)
        tabuleiro(True)
    if "mesa" in oque:
        mesa()
    if "notas" in oque:
        for v, (c, b) in NOTAS.items():
            nota(v, c, b)
    if "carta" in oque:
        carta()
    print("ok", sorted(os.listdir(SAI)))
