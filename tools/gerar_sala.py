"""Texturas das salas de jogo (tudo desenhado por código): madeira, piso de tábuas, papel de parede,
tapetes e cartazes de cada jogo. Uso: python tools/gerar_sala.py  →  poker/assets/sala/*.png"""
import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "poker", "assets", "sala")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)
F = "C:/Windows/Fonts/"


def tile_noise(w, h, fx, fy, octaves=4):
    """Ruído sem emendas: soma de ondas com frequências inteiras (fx, fy = quantas repetem na imagem)."""
    y, x = np.mgrid[0:h, 0:w]
    out = np.zeros((h, w))
    for o in range(octaves):
        for _ in range(7):
            a, b = rng.integers(-fx * 2**o, fx * 2**o + 1), rng.integers(-fy * 2**o, fy * 2**o + 1)
            out += np.cos(2 * np.pi * (a * x / w + b * y / h) + rng.random() * 6.28) / 2**o
    out -= out.min()
    return out / out.max()


def grain(w, h, rings=26):
    """Veio de madeira ao longo de x, em tons de cinza claro (a cor vem do material)."""
    y = np.mgrid[0:h, 0:w][0] / h
    warp = tile_noise(w, h, 1, 3, 3)
    fine = tile_noise(w, h, 2, 90, 2)
    v = 0.5 + 0.5 * np.sin(2 * np.pi * (y * rings + warp * 5))
    return np.clip(0.62 + 0.22 * v**1.6 + 0.2 * fine, 0, 1)


def rgb(a, tint=(1, 1, 1)):
    return Image.fromarray((np.clip(np.stack([a * t for t in tint], -1), 0, 1) * 255).astype(np.uint8))


g = grain(1024, 512)
rgb(g, (1.0, 0.95, 0.9)).save(os.path.join(OUT, "madeira.png"))

# piso: 8 fileiras de tábuas, cada uma com um pedaço diferente do veio
n = 1024
fl = np.zeros((n, n, 3))
big = grain(2048, n, 60)
rows, rh = 8, n // 8
for r in range(rows):
    cuts = [0, int(n * (0.32 + 0.13 * (r % 3))), n] if r % 2 else [int(n * 0.14), int(n * 0.72), n + int(n * 0.14)]
    for a, b in zip(cuts[:-1], cuts[1:]):
        o, sh = rng.integers(0, 1000), rng.uniform(0.78, 1.05)
        for x0 in (0, -n):
            xa, xb = max(a + x0, 0), min(b + x0, n)
            if xb <= xa:
                continue
            t = big[r * rh:(r + 1) * rh, o:o + (xb - xa)] * sh
            fl[r * rh:(r + 1) * rh, xa:xb] = np.stack([t, t * 0.93, t * 0.86], -1)
            fl[r * rh:(r + 1) * rh, xa:xa + 3] *= 0.35
    fl[r * rh:r * rh + 3] *= 0.35
Image.fromarray((np.clip(fl, 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, "piso.png"))


def ornament(d, cx, cy, s, c):
    """Arabesco simétrico do papel de parede."""
    for k in (1, 2, 3):   # flor-de-lis: três pétalas
        a = math.radians(-90 + (k - 2) * 48)
        L = s * (0.95 if k == 2 else 0.66)
        px, py = -math.sin(a), math.cos(a)
        pts = []
        for i in range(21):
            f = i / 20
            w = math.sin(math.pi * f) ** 0.8 * s * 0.17
            pts.append((cx + math.cos(a) * L * f + px * w, cy + math.sin(a) * L * f + py * w))
        for i in range(20, -1, -1):
            f = i / 20
            w = math.sin(math.pi * f) ** 0.8 * s * 0.17
            pts.append((cx + math.cos(a) * L * f - px * w, cy + math.sin(a) * L * f - py * w))
        d.polygon(pts, fill=c)
    for sd in (-1, 1):
        d.arc([cx - s * 0.32 + sd * s * 0.3, cy - s * 0.05, cx + s * 0.32 + sd * s * 0.3, cy + s * 0.5], 0, 360, fill=c, width=int(s * 0.07))
    d.ellipse([cx - s * 0.1, cy + s * 0.28, cx + s * 0.1, cy + s * 0.62], fill=c)


n = 1024
im = Image.new("L", (n, n), 150)
d = ImageDraw.Draw(im)
for i in range(3):
    for j in range(3):
        for ox, oy in ((0, 0), (0.5, 0.5)):
            ornament(d, (i + ox) * n / 2, (j + oy) * n / 2, n * 0.19, 205)
d2 = im.filter(ImageFilter.GaussianBlur(1.2)).resize((512, 512), Image.LANCZOS)
d2.convert("RGB").save(os.path.join(OUT, "papel.png"))


def rug(round_, w, h, name):
    S = 2
    im = Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cols = [(120, 22, 26), (222, 172, 70), (60, 14, 22), (222, 172, 70), (150, 34, 32), (222, 172, 70), (96, 18, 26)]
    ins = [0, 26, 34, 92, 100, 150, 156]
    for c, i in zip(cols, ins):
        i *= S
        (d.ellipse if round_ else d.rectangle)([i, i, w * S - 1 - i, h * S - 1 - i], fill=c)
    gold, dark = (232, 186, 90), (44, 10, 18)
    if round_:
        cx = w * S / 2
        for k in range(36):
            a = 2 * math.pi * k / 36
            r = cx - 63 * S
            x, y = cx + math.cos(a) * r, cx + math.sin(a) * r
            q = 15 * S
            d.polygon([(x + math.cos(a) * q, y + math.sin(a) * q), (x - math.sin(a) * q * .7, y + math.cos(a) * q * .7), (x - math.cos(a) * q, y - math.sin(a) * q), (x + math.sin(a) * q * .7, y - math.cos(a) * q * .7)], fill=gold)
        for k in range(16):
            a = 2 * math.pi * k / 16
            r = cx - 175 * S
            for i in range(24):
                f = i / 23
                ww = math.sin(math.pi * f) * 30 * S
                x, y = cx + math.cos(a) * r * (0.25 + 0.75 * f), cx + math.sin(a) * r * (0.25 + 0.75 * f)
                d.ellipse([x - ww / 2, y - ww / 2, x + ww / 2, y + ww / 2], fill=gold if k % 2 else dark)
    else:
        for k in range(int((w - 126) / 44) + 1):
            for y in (63, h - 63):
                x = 63 + k * (w - 126) / int((w - 126) / 44)
                d.polygon([((x - 15) * S, y * S), (x * S, (y - 20) * S), ((x + 15) * S, y * S), (x * S, (y + 20) * S)], fill=gold)
        for k in range(int((h - 126) / 44) + 1):
            for x in (63, w - 63):
                y = 63 + k * (h - 126) / int((h - 126) / 44)
                d.polygon([((x - 15) * S, y * S), (x * S, (y - 20) * S), ((x + 15) * S, y * S), (x * S, (y + 20) * S)], fill=gold)
        for i in range(-3, 4):
            for j in range(-1, 2):
                x, y = w / 2 + i * 118, h / 2 + j * 118
                d.polygon([((x - 46) * S, y * S), (x * S, (y - 46) * S), ((x + 46) * S, y * S), (x * S, (y + 46) * S)], fill=dark)
                d.polygon([((x - 24) * S, y * S), (x * S, (y - 24) * S), ((x + 24) * S, y * S), (x * S, (y + 24) * S)], fill=gold)
    im = im.resize((w, h), Image.LANCZOS)
    a = np.array(im).astype(float)
    a[..., :3] *= (0.86 + 0.14 * rng.random((h, w)))[..., None]
    Image.fromarray(a.astype(np.uint8)).save(os.path.join(OUT, name + ".png"), optimize=True)


rug(True, 1024, 1024, "tapete_redondo")
rug(False, 1152, 768, "tapete_reto")


# ---- cartazes estilo anos 30
def poster(name, title, sub, bg, ray, draw):
    w, h, S = 512, 704, 2
    im = Image.new("RGB", (w * S, h * S), bg)
    d = ImageDraw.Draw(im)
    cx, cy = w * S / 2, h * S * 0.44
    for k in range(0, 24, 2):
        a, b = 2 * math.pi * k / 24, 2 * math.pi * (k + 1) / 24
        R = 1400
        d.polygon([(cx, cy), (cx + math.cos(a) * R, cy + math.sin(a) * R), (cx + math.cos(b) * R, cy + math.sin(b) * R)], fill=ray)
    d.ellipse([cx - 185 * S, cy - 185 * S, cx + 185 * S, cy + 185 * S], fill=(244, 226, 186))
    d.ellipse([cx - 174 * S, cy - 174 * S, cx + 174 * S, cy + 174 * S], fill=bg)
    draw(d, cx, cy, S, im)
    d = ImageDraw.Draw(im)
    d.rectangle([0, h * S * 0.76, w * S, h * S], fill=(26, 18, 22))
    d.rectangle([0, h * S * 0.76, w * S, h * S * 0.77], fill=(226, 176, 80))
    size = 86
    f = ImageFont.truetype(F + "georgiaz.ttf", size * S)
    while f.getlength(title) > (w - 60) * S:
        size -= 3
        f = ImageFont.truetype(F + "georgiaz.ttf", size * S)
    d.text((cx, h * S * 0.855), title, font=f, fill=(240, 196, 96), anchor="mm")
    d.text((cx, h * S * 0.945), sub, font=ImageFont.truetype(F + "georgiab.ttf", 24 * S), fill=(236, 226, 204), anchor="mm")
    d.rectangle([8 * S, 8 * S, w * S - 8 * S, h * S - 8 * S], outline=(226, 176, 80), width=5 * S)
    im = im.resize((w, h), Image.LANCZOS)
    a = np.array(im).astype(float) * (0.9 + 0.1 * rng.random((h, w, 1)))
    Image.fromarray(a.astype(np.uint8)).save(os.path.join(OUT, "cartaz_%s.png" % name), optimize=True)


def tilted(im, cx, cy, ang, w, h, fn):
    lay = Image.new("RGBA", im.size, (0, 0, 0, 0))
    fn(ImageDraw.Draw(lay), cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2)
    lay = lay.rotate(ang, center=(cx, cy), resample=Image.BICUBIC)
    im.paste(lay, (0, 0), lay)


def card(txt, col):
    def fn(d, x0, y0, x1, y1):
        d.rounded_rectangle([x0, y0, x1, y1], 22, fill=(250, 246, 234), outline=(40, 30, 30), width=5)
        d.text((x0 + 34, y0 + 48), txt[0], font=ImageFont.truetype(F + "georgiab.ttf", 74), fill=col, anchor="mm")
        d.text(((x0 + x1) / 2, (y0 + y1) / 2 + 14), txt[1], font=ImageFont.truetype(F + "seguisym.ttf", 210), fill=col, anchor="mm")
    return fn


def p_poker(d, cx, cy, S, im):
    for k, (t, c) in enumerate([("A♠", (20, 20, 24)), ("A♥", (196, 28, 38)), ("A♣", (20, 20, 24)), ("A♦", (196, 28, 38))]):
        a = 27 - k * 18
        tilted(im, cx - math.sin(math.radians(a)) * 230, cy + 60 - math.cos(math.radians(a)) * 100, a, 190, 280, card(t, c))


def p_bj(d, cx, cy, S, im):
    tilted(im, cx - 75, cy, 12, 210, 310, card("A♠", (20, 20, 24)))
    tilted(im, cx + 85, cy + 10, -10, 210, 310, card("K♥", (196, 28, 38)))


def p_domino(d, cx, cy, S, im):
    def fn(a, b):
        def f(d, x0, y0, x1, y1):
            d.rounded_rectangle([x0, y0, x1, y1], 26, fill=(248, 242, 224), outline=(30, 24, 24), width=7)
            m = (y0 + y1) / 2
            d.line([x0 + 16, m, x1 - 16, m], fill=(30, 24, 24), width=6)
            P = {1: [(0, 0)], 3: [(-1, -1), (0, 0), (1, 1)], 5: [(-1, -1), (1, -1), (0, 0), (-1, 1), (1, 1)], 6: [(x, y) for x in (-1, 1) for y in (-1, 0, 1)]}
            for v, c in ((a, (y0 + m) / 2), (b, (y1 + m) / 2)):
                for px, py in P[v]:
                    X, Y = (x0 + x1) / 2 + px * 44, c + py * 44
                    d.ellipse([X - 17, Y - 17, X + 17, Y + 17], fill=(30, 24, 24))
        return f
    tilted(im, cx - 95, cy + 10, 16, 180, 350, fn(6, 6))
    tilted(im, cx + 100, cy, -14, 180, 350, fn(5, 3))


def p_roleta(d, cx, cy, S, im):
    r = 300
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(110, 58, 24))
    r = 268
    for k in range(37):
        c = (24, 130, 60) if k == 0 else ((190, 28, 32) if k % 2 else (22, 20, 22))
        d.pieslice([cx - r, cy - r, cx + r, cy + r], k * 360 / 37 - 90, (k + 1) * 360 / 37 - 90, fill=c, outline=(230, 190, 100))
    d.ellipse([cx - 165, cy - 165, cx + 165, cy + 165], fill=(150, 84, 34), outline=(230, 190, 100), width=8)
    for k in range(4):
        a = k * math.pi / 2 + 0.4
        d.line([cx, cy, cx + math.cos(a) * 130, cy + math.sin(a) * 130], fill=(236, 194, 96), width=20)
        d.ellipse([cx + math.cos(a) * 130 - 18, cy + math.sin(a) * 130 - 18, cx + math.cos(a) * 130 + 18, cy + math.sin(a) * 130 + 18], fill=(236, 194, 96))
    d.ellipse([cx - 46, cy - 46, cx + 46, cy + 46], fill=(250, 214, 120))
    d.ellipse([cx + 190, cy - 130, cx + 226, cy - 94], fill=(255, 255, 250))


def p_cartada(d, cx, cy, S, im):
    base = os.path.join(OUT, "..", "cards", "cartada")
    for k, c in enumerate(["r7", "yS", "gV", "b9", "w4"]):
        a = 40 - k * 20
        i = Image.open(os.path.join(base, c + ".png")).resize((190, 285), Image.LANCZOS)
        lay = Image.new("RGBA", im.size, (0, 0, 0, 0))
        x, y = cx - math.sin(math.radians(a)) * 230, cy + 90 - math.cos(math.radians(a)) * 130
        lay.paste(i, (int(x - 95), int(y - 142)))
        lay = lay.rotate(a, center=(x, y), resample=Image.BICUBIC)
        im.paste(lay, (0, 0), lay)


def p_sinuca(d, cx, cy, S, im):
    for s in (-1, 1):
        d.line([cx - s * 330, cy + 290, cx + s * 300, cy - 280], fill=(60, 26, 14), width=26)
        d.line([cx - s * 10, cy + 2, cx + s * 300, cy - 280], fill=(222, 178, 112), width=16)
    r = 165
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(18, 18, 20))
    d.ellipse([cx - 78, cy - 82, cx + 78, cy + 74], fill=(250, 246, 236))
    d.text((cx, cy - 8), "8", font=ImageFont.truetype(F + "ariblk.ttf", 120), fill=(18, 18, 20), anchor="mm")
    d.ellipse([cx - 105, cy - 128, cx - 55, cy - 92], fill=(120, 120, 126))


def p_pavio(d, cx, cy, S, im):
    i = Image.open(os.path.join(OUT, "..", "icons", "item_pavio_escopeta.png")).convert("RGBA").resize((620, 620), Image.LANCZOS).rotate(24, resample=Image.BICUBIC, expand=True)
    pts = []
    for k in range(28):   # estouro atrás do cano
        a, q = 2 * math.pi * k / 28, 330 if k % 2 else 205
        pts.append((cx + math.cos(a) * q, cy + math.sin(a) * q))
    d.polygon(pts, fill=(250, 190, 60))
    d.ellipse([cx - 180, cy - 180, cx + 180, cy + 180], fill=(252, 226, 150))
    im.paste(i, (int(cx - i.width / 2), int(cy - i.height / 2)), i)


poster("poker", "POKER", "Noite de blefe no POR-CARIA", (126, 24, 30), (150, 40, 38), p_poker)
poster("blackjack", "BLACKJACK", "Vinte e um ou nada", (18, 74, 52), (28, 96, 66), p_bj)
poster("domino", "DOMINÓ", "Quem bate, bate com gosto", (70, 40, 92), (92, 56, 114), p_domino)
poster("roleta", "ROLETA", "Faites vos jeux, sô!", (22, 38, 88), (36, 56, 114), p_roleta)
poster("cartada", "CARTADA", "Ficou com uma? Avisa!", (40, 30, 48), (60, 46, 70), p_cartada)
poster("sinuca", "SINUCA", "Bola oito na caçapa do canto", (20, 84, 46), (32, 108, 60), p_sinuca)
def p_donos(d, cx, cy, S, im):
    for x, h, c in ((-150, 210, (232, 184, 60)), (0, 330, (196, 52, 40)), (150, 250, (60, 120, 190))):   # três casas e a do meio com a chave
        x0, x1, y1 = cx + x - 78, cx + x + 78, cy + 190
        d.rectangle([x0, y1 - h, x1, y1], fill=c)
        d.polygon([(x0 - 22, y1 - h), (x1 + 22, y1 - h), (cx + x, y1 - h - 96)], fill=(40, 26, 30))
        for a in (-38, 38):
            for b in range(int(h // 86)):
                d.rectangle([cx + x + a - 18, y1 - h + 26 + b * 80, cx + x + a + 18, y1 - h + 72 + b * 80], fill=(252, 226, 150))
    d.rectangle([cx - 250, cy + 190, cx + 250, cy + 206], fill=(236, 194, 96))
    k = (250, 206, 96)
    d.ellipse([cx - 215, cy + 90, cx - 95, cy + 210], outline=(40, 26, 30), width=44)
    d.line([cx - 100, cy + 150, cx + 215, cy + 150], fill=(40, 26, 30), width=42)
    d.ellipse([cx - 209, cy + 96, cx - 101, cy + 204], outline=k, width=30)
    d.line([cx - 104, cy + 150, cx + 208, cy + 150], fill=k, width=28)
    for x, h in ((140, 52), (194, 66)):
        d.rectangle([cx + x - 12, cy + 150, cx + x + 12, cy + 150 + h], fill=k)


poster("donos", "DONOS DA PRAÇA", "Parou na minha? Paga o aluguel", (24, 74, 70), (32, 94, 88), p_donos)
poster("pavio", "PAVIO CURTO", "Cheio ou seco? Só tem um jeito de saber", (92, 40, 16), (120, 56, 22), p_pavio)
sh = Image.new("RGB", (6 * 300, 410 + 400), (20, 20, 20))
for i, p in enumerate(["poker", "blackjack", "domino", "roleta", "cartada", "sinuca"]):
    sh.paste(Image.open(os.path.join(OUT, "cartaz_%s.png" % p)).resize((290, 399)), (5 + i * 300, 5))
for i, p in enumerate(["madeira", "piso", "papel", "tapete_redondo", "tapete_reto"]):
    sh.paste(Image.open(os.path.join(OUT, p + ".png")).convert("RGB").resize((350, 390)), (5 + i * 358, 414))
sh.save(os.path.join(OUT, "..", "..", "..", "prints", "texturas_sala.png"))
print("ok")
