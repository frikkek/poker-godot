"""Texturas da Praça da Sorte: mosaico redondo do chão e a cidade acesa ao fundo. Uso: python tools/gerar_praca.py"""
import math, random
import numpy as np
from PIL import Image, ImageDraw
D = "poker/assets/casa/"
random.seed(8); np.random.seed(8)
# mosaico: calçada portuguesa em anéis, com ondas e raios
T = 2048; R = 10.35   # metros até a borda
y, x = np.mgrid[0:T, 0:T]; x = (x + .5 - T / 2) / (T / 2) * R; y = (y + .5 - T / 2) / (T / 2) * R
r, a = np.hypot(x, y), np.arctan2(x, y)
anel = np.floor(r / .09); n = np.maximum(6, np.round(2 * np.pi * (anel + .5)))   # pedrinhas em volta
setor = np.floor((a + np.pi) / (2 * np.pi) * n)
rc = (anel + .5) * .09; ac = (setor + .5) / n * 2 * np.pi - np.pi   # o centro de cada pedrinha decide a cor
B, P, V, O = (214, 206, 190), (48, 46, 48), (150, 52, 40), (206, 158, 74)
cor = np.zeros((T, T, 3)) + B
def pinta(m, c): cor[m] = c
onda = np.floor((rc + .3 * np.sin(ac * 16)) / .62) % 2 == 1
pinta(onda & (rc > 4.3) & (rc < 9.3), P)
raio = np.abs((ac / (2 * np.pi) * 16) % 1 - .5) * 2   # estrela em volta do chafariz
pinta((rc < 3.9), V); pinta((rc < 1.9 + 2.0 * raio), O); pinta((rc < 1.7 + 1.5 * raio), P)
for q0, q1, c in ((3.9, 4.06, P), (4.06, 4.3, O), (9.3, 9.46, O), (9.46, 9.9, V), (9.9, 10.2, P)): pinta((rc >= q0) & (rc < q1), c)
g = np.random.normal(1, .07, (400, 1200)); cor *= g[anel.astype(int) % 400, setor.astype(int) % 1200][..., None]
junta = (np.minimum(r / .09 % 1, 1 - r / .09 % 1) < .07) | (np.minimum((a + np.pi) / (2 * np.pi) * n % 1, 1 - (a + np.pi) / (2 * np.pi) * n % 1) < .07)
cor[junta] *= .68
im = np.dstack([np.clip(cor, 0, 255), np.where(r < 10.3, 255, 0)]).astype("uint8")
Image.fromarray(im, "RGBA").save(D + "mosaico.png")
W, H = 4096, 768
c = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(c)
for cam, (cor, hmin, hmax) in enumerate((((38, 26, 62), 330, 720), ((26, 18, 44), 180, 520))):
    x = 0
    while x < W:
        w = random.randint(90, 210); h = random.randint(hmin, hmax); x1 = min(W, x + w)
        d.rectangle((x, H - h, x1, H), fill=cor + (255,))
        t = random.random()
        if t < .25: d.polygon([(x, H - h), ((x + x1) // 2, H - h - 60), (x1, H - h)], fill=cor + (255,))
        elif t < .45: d.pieslice((x, H - h - 40, x1, H - h + 40), 180, 360, fill=cor + (255,))
        jc = random.choice([(255, 206, 120), (255, 180, 96), (170, 205, 255), (255, 226, 170)])
        for yy in range(H - h + 16, H - 6, 20):
            for xx in range(x + 9, x1 - 12, 17):
                if random.random() < .42:
                    k = random.uniform(.45, 1); d.rectangle((xx, yy, xx + 8, yy + 11), fill=tuple(int(v * k) for v in jc) + (255,))
        if random.random() < .5:
            nc = random.choice([(255, 50, 120), (60, 220, 255), (255, 170, 40), (150, 90, 255), (90, 255, 150)])
            for q in (x + 2, x1 - 5): d.rectangle((q, H - h, q + 3, H), fill=nc + (255,))
            d.rectangle((x, H - h, x1, H - h + 5), fill=nc + (255,))
        x = x1 + random.choice([0, 0, 14])
c.save(D + "cidade.png")
