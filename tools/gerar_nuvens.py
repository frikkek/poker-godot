"""Ruído que emenda nas bordas para as nuvens do céu: R = nuvem fofa, G = detalhe fino, B = manchas largas (Via Láctea e crateras).
Uso: python tools/gerar_nuvens.py → poker/assets/casa/nuvens.png"""
import numpy as np
from PIL import Image
N = 512
rng = np.random.default_rng(7)


def camada(c):
    g = rng.random((c, c)) * 2 * np.pi
    x = np.arange(N) * c / N
    X, Y = np.meshgrid(x, x)
    x0, y0 = X.astype(int), Y.astype(int)
    fx, fy = X - x0, Y - y0
    s = lambda t: t * t * t * (t * (t * 6 - 15) + 10)
    def p(i, j, dx, dy):
        a = g[(y0 + j) % c, (x0 + i) % c]
        return np.cos(a) * dx + np.sin(a) * dy
    a = p(0, 0, fx, fy) * (1 - s(fx)) + p(1, 0, fx - 1, fy) * s(fx)
    b = p(0, 1, fx, fy - 1) * (1 - s(fx)) + p(1, 1, fx - 1, fy - 1) * s(fx)
    return a * (1 - s(fy)) + b * s(fy)


def fbm(c, n, fofo=False, k=0.5):
    out, a = np.zeros((N, N)), 1.0
    for i in range(n):
        v = camada(c * 2 ** i)
        out += a * (0.5 - np.abs(v) * 1.6 if fofo and i else v)   # dobra = beirada de couve-flor
        a *= k
    out -= np.percentile(out, 1)
    return np.clip(out / np.percentile(out, 99), 0, 1)


im = np.stack([fbm(4, 6, True), fbm(12, 5, True), fbm(3, 5)], -1)
Image.fromarray((im * 255).astype(np.uint8)).save("poker/assets/casa/nuvens.png")
