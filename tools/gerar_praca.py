"""Texturas da Praça da Sorte: mosaico redondo do chão. Uso: python tools/gerar_praca.py"""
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
