"""Texturas da casa (azulejo, papel de parede, tijolo, piso xadrez, areia, painel do deserto, quadros). Tudo desenhado aqui.
  python tools/gerar_casa.py   ->  poker/assets/casa/*.png"""
import math
import os
import random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "poker", "assets", "casa")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(5)
random.seed(5)


def salva(nome, im):
    im.convert("RGB").save(os.path.join(OUT, nome + ".png"), optimize=True)


def grao(im, forca):
    a = np.asarray(im.convert("RGB")).astype(float)
    n = rng.normal(0, forca, a.shape[:2])[..., None]
    return Image.fromarray(np.clip(a + n, 0, 255).astype("uint8"))


def azulejo(nome, c1, c2, rejunte, n=4, xadrez=True):
    T = 512
    im = Image.new("RGB", (T, T), rejunte)
    d = ImageDraw.Draw(im)
    p = T // n
    for i in range(n):
        for j in range(n):
            c = np.array(c2 if xadrez and (i + j) % 2 else c1) + random.randint(-5, 5)
            d.rounded_rectangle((i * p + 3, j * p + 3, (i + 1) * p - 4, (j + 1) * p - 4), 7, fill=tuple(int(max(0, min(255, x))) for x in c))
            claro = tuple(int(min(255, x + 22)) for x in c)
            d.line((i * p + 9, j * p + 7, (i + 1) * p - 11, j * p + 7), fill=claro, width=3)
            d.line((i * p + 7, j * p + 9, i * p + 7, (j + 1) * p - 11), fill=claro, width=3)
    salva(nome, grao(im, 1.5))


def papel(nome, fundo, listra, flor=None, n=8):
    T = 512
    im = Image.new("RGB", (T, T), fundo)
    d = ImageDraw.Draw(im)
    p = T // n
    for i in range(0, n, 2):
        d.rectangle((i * p, 0, (i + 1) * p, T), fill=listra)
        for x in (i * p + 4, (i + 1) * p - 4):
            d.line((x, 0, x, T), fill=tuple(int((a + b) / 2) + 14 for a, b in zip(fundo, listra)), width=2)
    if flor:
        for i in range(n // 2):
            for j in range(4):
                x, y = (2 * i + 1.5) * p, (j + (0.5 if i % 2 else 0)) * T / 4 + 32
                for dy in (0, -T, T):
                    for k in range(5):
                        a = k * 2 * math.pi / 5
                        cx, cy = x + math.cos(a) * 9, y + dy + math.sin(a) * 9
                        d.ellipse((cx - 7, cy - 7, cx + 7, cy + 7), fill=flor)
                    d.ellipse((x - 5, y + dy - 5, x + 5, y + dy + 5), fill=(250, 220, 120))
    salva(nome, grao(im, 2.5))


def tijolo():
    T = 512
    im = Image.new("RGB", (T, T), (78, 66, 60))
    d = ImageDraw.Draw(im)
    h, w = T // 12, T // 4
    for l in range(12):
        for c in range(-1, 5):
            x = c * w + (w // 2 if l % 2 else 0)
            b = random.Random(l * 31 + c % 4).randint(-16, 16)
            cor = (124 + b, 58 + b // 2, 44 + b // 2)
            d.rounded_rectangle((x + 3, l * h + 3, x + w - 4, (l + 1) * h - 3), 4, fill=cor)
    a = np.asarray(im).astype(float)
    n = np.asarray(Image.fromarray((rng.random((64, 64)) * 255).astype("uint8")).resize((T, T), Image.BICUBIC)).astype(float)
    salva("tijolo", grao(Image.fromarray(np.clip(a + (n[..., None] - 127) * 0.12, 0, 255).astype("uint8")), 5))


def tabuas(nome, base, n=8):
    T = 512
    a = np.zeros((T, T, 3))
    y = np.arange(T)
    p = T // n
    for i in range(n):
        b = random.uniform(0.85, 1.12)
        f = random.uniform(0, 9)
        for x in range(i * p, (i + 1) * p):
            u = x - i * p
            v = 1 + 0.05 * np.sin(u * 0.55 + 2.2 * np.sin(2 * np.pi * y / T + f) + f) + 0.03 * np.sin(u * 1.7 + 1.3 * np.sin(4 * np.pi * y / T))
            if u < 3:
                v = v * 0.45
            a[:, x] = np.outer(v * b, base)
        corte = random.randint(0, T - 1)
        a[corte:corte + 3, i * p:(i + 1) * p] *= 0.5
    salva(nome, grao(Image.fromarray(np.clip(a, 0, 255).astype("uint8")), 4))


def areia():
    T = 512
    y, x = np.mgrid[0:T, 0:T] / T * 2 * np.pi
    v = 0.5 + 0.12 * np.sin(5 * y + 1.5 * np.sin(x) + 0.7 * np.sin(3 * x)) + 0.05 * np.sin(13 * y + 2 * np.sin(2 * x))
    a = np.stack([150 + 80 * v, 112 + 66 * v, 66 + 46 * v], -1)
    im = grao(Image.fromarray(np.clip(a, 0, 255).astype("uint8")), 9)
    salva("areia", im)


def deserto():
    """Painel pintado de fim de tarde no deserto: sol, mesas de pedra, cactos."""
    W, H = 2048, 640
    y = np.linspace(0, 1, H)[:, None]
    cs = [(0, (58, 42, 98)), (0.3, (196, 82, 98)), (0.55, (250, 150, 78)), (0.75, (255, 214, 130))]
    a = np.zeros((H, W, 3))
    for k in range(3):
        a[..., k] = np.interp(y, [c[0] for c in cs], [c[1][k] for c in cs])
    im = Image.fromarray(a.astype("uint8"))
    d = ImageDraw.Draw(im, "RGBA")
    for r, al in ((150, 40), (115, 60), (84, 255)):
        d.ellipse((1330 - r, 330 - r, 1330 + r, 330 + r), fill=(255, 238, 170, al))
    for _ in range(9):   # nuvens compridas
        x, yy, w = random.randint(0, W), random.randint(60, 270), random.randint(120, 330)
        for k in range(5):
            d.ellipse((x + k * w / 6, yy + random.randint(-8, 8), x + k * w / 6 + w / 3, yy + 20 + random.randint(0, 8)), fill=(255, 190, 160, 70))
    for cam, (cor, base) in enumerate((((150, 76, 92), 440), ((128, 54, 54), 485), ((96, 38, 34), 535))):
        x = random.randint(-120, 0)
        while x < W:   # mesas de pedra
            w, h = random.randint(130, 300), random.randint(60, 190 - cam * 30)
            p = [(x, base + 60), (x + w * .1, base - h * .55), (x + w * .17, base - h * .6), (x + w * .2, base - h), (x + w * .8, base - h + random.randint(-6, 6)), (x + w * .83, base - h * .62), (x + w * .92, base - h * .55), (x + w, base + 60)]
            d.polygon(p, fill=cor)
            for q in range(3):
                yy = base - h * (0.85 - q * 0.22)
                d.line((x + w * (.2 if q == 0 else .16), yy, x + w * .82, yy), fill=tuple(int(c * 0.82) for c in cor), width=5)
            d.polygon([p[3], (x + w * .33, base - h), (x + w * .28, base + 60), p[0]], fill=tuple(int(min(255, c * 1.22)) for c in cor))
            x += w + random.randint(10, 260)
        d.rectangle((0, base + 20, W, H), fill=cor)
    d.rectangle((0, 548, W, H), fill=(196, 128, 70))
    for _ in range(26):   # cactos
        x, b = random.randint(0, W), random.randint(550, 630)
        h = (b - 480) * 0.75
        c = (44, 74, 50)
        w = h * 0.12
        d.rounded_rectangle((x - w, b - h, x + w, b), w, fill=c)
        for s, k in ((-1, .45), (1, .62)):
            d.line((x, b - h * k, x + s * h * .3, b - h * k), fill=c, width=int(w * 1.5))
            d.rounded_rectangle((x + s * h * .3 - w * .75, b - h * k - h * .3, x + s * h * .3 + w * .75, b - h * k + w * .7), w * .7, fill=c)
    salva("deserto", im.filter(ImageFilter.GaussianBlur(0.8)))


def quadros():
    """Cartazes e quadrinhos bobos."""
    def base(cor, w=256, h=320):
        im = Image.new("RGB", (w, h), cor)
        return im, ImageDraw.Draw(im)
    im, d = base((246, 226, 180))   # laranja com chapéu
    d.ellipse((58, 120, 198, 260), fill=(245, 150, 40))
    d.ellipse((90, 170, 104, 190), fill=(30, 20, 20)); d.ellipse((150, 170, 164, 190), fill=(30, 20, 20))
    d.arc((100, 180, 156, 226), 20, 160, fill=(30, 20, 20), width=5)
    d.rectangle((70, 112, 186, 126), fill=(40, 40, 60)); d.rectangle((92, 50, 164, 116), fill=(40, 40, 60)); d.rectangle((92, 96, 164, 110), fill=(190, 40, 50))
    salva("quadro_0", im)
    im, d = base((60, 110, 150))   # barquinho
    d.rectangle((0, 210, 256, 320), fill=(30, 70, 110))
    d.polygon([(60, 210), (200, 210), (176, 246), (84, 246)], fill=(170, 80, 50)); d.polygon([(126, 90), (126, 200), (56, 200)], fill=(250, 245, 230)); d.polygon([(134, 110), (134, 200), (190, 200)], fill=(235, 190, 90))
    for k in range(5):
        d.arc((k * 54 - 10, 240 + (k % 2) * 24, k * 54 + 50, 276 + (k % 2) * 24), 200, 340, fill=(140, 190, 220), width=4)
    salva("quadro_1", im)
    im, d = base((30, 28, 44))   # noite com patinho astronauta
    for _ in range(60):
        x, y = random.randint(0, 255), random.randint(0, 319); d.ellipse((x, y, x + 2, y + 2), fill=(255, 250, 210))
    d.ellipse((150, 30, 220, 100), fill=(245, 235, 190)); d.ellipse((136, 24, 200, 88), fill=(30, 28, 44))
    d.ellipse((60, 190, 200, 280), fill=(250, 205, 60)); d.ellipse((130, 130, 200, 200), fill=(250, 205, 60)); d.polygon([(196, 158), (226, 168), (196, 178)], fill=(245, 130, 40)); d.ellipse((166, 150, 176, 162), fill=(20, 20, 20))
    d.ellipse((118, 118, 214, 212), outline=(200, 230, 255), width=5)
    salva("quadro_2", im)
    im, d = base((235, 205, 145))   # procurado
    from PIL import ImageFont
    f = lambda t: ImageFont.truetype("C:/Windows/Fonts/rockb.ttf" if os.path.exists("C:/Windows/Fonts/rockb.ttf") else "C:/Windows/Fonts/arialbd.ttf", t)
    d.text((128, 34), "PROCURADO", font=f(34), fill=(70, 35, 20), anchor="mm")
    d.rectangle((52, 62, 204, 226), outline=(70, 35, 20), width=4)
    d.ellipse((86, 96, 170, 196), fill=(235, 130, 50)); d.polygon([(88, 124), (92, 80), (116, 104)], fill=(235, 130, 50)); d.polygon([(168, 124), (164, 80), (140, 104)], fill=(235, 130, 50))
    d.rectangle((84, 126, 172, 150), fill=(30, 25, 30)); d.ellipse((100, 131, 114, 145), fill="white"); d.ellipse((142, 131, 156, 145), fill="white"); d.ellipse((118, 156, 138, 170), fill=(30, 25, 30))
    d.text((128, 250), "RAPOSA RUBRA", font=f(24), fill=(70, 35, 20), anchor="mm"); d.text((128, 286), "5000 fichas", font=f(24), fill=(150, 40, 30), anchor="mm")
    salva("quadro_3", grao(im, 5))


azulejo("azulejo_branco", (232, 238, 240), (222, 231, 236), (176, 190, 196), 6)
azulejo("azulejo_menta", (150, 205, 192), (232, 238, 232), (120, 150, 146), 4)
azulejo("xadrez", (236, 232, 222), (44, 48, 56), (120, 118, 112), 4)
papel("papel_verde", (34, 72, 58), (28, 60, 49), None)
papel("papel_creme", (232, 214, 178), (222, 200, 160), None)
papel("papel_azul", (72, 108, 150), (62, 96, 138), (214, 224, 236))
papel("papel_rosa", (236, 190, 190), (228, 176, 178), (250, 246, 238))
tijolo()
tabuas("tabuas", (128, 82, 48))
tabuas("tabuas_claras", (178, 130, 84))
areia()
deserto()
quadros()


def damasco(nome, fundo, fio, n=4):   # papel de parede com medalhões e filete
    T = 512
    im = Image.new("RGB", (T, T), fundo)
    d = ImageDraw.Draw(im)
    p = T / n
    for i in range(-1, n + 1):
        for j in range(-1, n + 1):
            cx, cy = (i + 0.5 + (0.5 if j % 2 else 0)) * p, (j + 0.5) * p
            for k in range(8):
                a = k * math.pi / 4
                r = p * (0.2 if k % 2 else 0.3)
                x, y = cx + math.cos(a) * r, cy + math.sin(a) * r
                d.ellipse((x - 9, y - 9, x + 9, y + 9), outline=fio, width=3)
            d.ellipse((cx - p * 0.16, cy - p * 0.2, cx + p * 0.16, cy + p * 0.2), outline=fio, width=4)
            d.polygon([(cx, cy - p * 0.12), (cx + p * 0.08, cy), (cx, cy + p * 0.12), (cx - p * 0.08, cy)], fill=fio)
    salva(nome, grao(im, 2.5))


def mancha(nome, c, forca, fios=0, claro=None):   # grama e terra
    T = 512
    a = np.zeros((T, T, 3)) + np.array(c, float)
    for q, f in ((8, 1.0), (32, 0.6), (128, 0.4)):
        g = rng.random((q, q))
        g = np.pad(g, 1, mode="wrap")
        b = np.asarray(Image.fromarray((g * 255).astype("uint8")).resize((T + 2 * T // q, T + 2 * T // q), Image.BICUBIC)).astype(float)
        b = b[T // q:T // q + T, T // q:T // q + T]
        a += (b[..., None] - 127) / 127 * forca * f
    im = Image.fromarray(np.clip(a, 0, 255).astype("uint8"))
    d = ImageDraw.Draw(im)
    for _ in range(fios):
        x, y, h, i = random.randrange(T), random.randrange(T), random.randint(7, 18), random.randint(-5, 5)
        k = random.randint(-22, 34)
        cor = tuple(max(0, min(255, int(v + k))) for v in (claro or c))
        for dx in (0, -T, T):
            for dy in (0, -T, T):
                d.line((x + dx, y + dy, x + i + dx, y - h + dy), fill=cor, width=2)
    salva(nome, im)


def pedras(nome, cor, rejunte, n=7):
    T = 512
    pts = [((i + 0.5 + random.uniform(-0.32, 0.32)) * T / n, (j + 0.5 + random.uniform(-0.32, 0.32)) * T / n) for i in range(n) for j in range(n)]
    yy, xx = np.mgrid[0:T, 0:T]
    d1, d2, qual = np.full((T, T), 1e9), np.full((T, T), 1e9), np.zeros((T, T), int)
    for k, (x, y) in enumerate(pts):
        dx, dy = np.abs(xx - x), np.abs(yy - y)
        r = np.hypot(np.minimum(dx, T - dx), np.minimum(dy, T - dy))
        m = r < d1
        d2 = np.where(m, d1, np.minimum(d2, r)); qual = np.where(m, k, qual); d1 = np.where(m, r, d1)
    tom = np.array([random.uniform(-20, 20) for _ in pts])[qual]
    a = np.array(cor, float) + tom[..., None]
    k = np.clip((d2 - d1) / 7, 0, 1)[..., None]
    a = a * k + np.array(rejunte, float) * (1 - k) - np.clip(12 - (d2 - d1), 0, 12)[..., None]
    salva(nome, grao(Image.fromarray(np.clip(a, 0, 255).astype("uint8")), 5))


def carpete(nome, fundo, a1, a2):   # carpete de cassino
    T = 512
    im = Image.new("RGB", (T, T), fundo)
    d = ImageDraw.Draw(im)
    for i in range(3):
        for j in range(3):
            x, y = i * T / 2, j * T / 2
            for r, cor in ((118, a1), (96, fundo), (70, a2), (48, fundo), (20, a1)):
                d.ellipse((x - r, y - r, x + r, y + r), fill=cor)
            x, y = x + T / 4, y + T / 4
            d.polygon([(x, y - 60), (x + 60, y), (x, y + 60), (x - 60, y)], fill=a2)
            d.polygon([(x, y - 38), (x + 38, y), (x, y + 38), (x - 38, y)], fill=fundo)
    salva(nome, grao(im, 6))


damasco("papel_vinho", (86, 18, 26), (128, 48, 40))
damasco("papel_noite", (24, 32, 66), (58, 76, 128))
damasco("papel_petroleo", (18, 66, 74), (44, 112, 116))
damasco("papel_roxo", (62, 30, 82), (110, 66, 134))
damasco("papel_oliva", (74, 80, 40), (118, 122, 70))
damasco("papel_mostarda", (158, 106, 36), (196, 146, 66))
mancha("grama", (62, 112, 48), 16, 5200, (72, 128, 52))
pedras("pedras", (150, 142, 130), (84, 92, 66))
carpete("carpete", (92, 20, 30), (176, 122, 44), (40, 24, 58))
print(sum(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT)) // 1024, "KB")
