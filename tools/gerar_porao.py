"""Texturas do porão do Pavio Curto: tijolo com fuligem, cimento manchado e o pano gasto da mesa com riscos de giz.
Tudo desenhado por código. Uso: python tools/gerar_porao.py  →  poker/assets/sala/porao_*.png"""
import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "poker", "assets", "sala")
rng = np.random.default_rng(31)


def ruido(n, f, oit=5):
    """Ruído sem emendas (nuvem), 0 a 1."""
    out = np.zeros((n, n))
    for o in range(oit):
        k = f * 2**o
        g = rng.random((k, k))
        g = np.pad(g, 2, mode="wrap")
        im = Image.fromarray((g * 255).astype(np.uint8)).resize(((k + 4) * n // k, (k + 4) * n // k), Image.BICUBIC)
        a = np.asarray(im, float) / 255
        p = 2 * n // k
        out += a[p:p + n, p:p + n] / 1.7**o
    out -= out.min()
    return out / out.max()


def normal(h, forca, nome):
    dx, dy = (np.roll(h, 1, 1) - np.roll(h, -1, 1)) * forca, (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * forca
    v = np.stack([dx, -dy * -1, np.ones_like(h)], -1)
    v /= np.linalg.norm(v, axis=-1, keepdims=True)
    Image.fromarray(((v * .5 + .5) * 255).astype(np.uint8)).save(os.path.join(OUT, nome))


def salva(rgb, nome):
    Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, nome))


def mist(a, b, k):
    return a + (np.asarray(b) - a) * k[..., None]


def tijolo(n=1024, col=5, fil=14):
    y, x = np.mgrid[0:n, 0:n] / n
    torto = (ruido(n, 6, 3) - .5) * .012
    fy = (y + torto) * fil
    f = np.floor(fy).astype(int) % fil
    fx = (x + torto) * col + (f % 2) * .5
    c = np.floor(fx).astype(int) % col
    bx, by = np.abs(fx % 1 - .5) * 2, np.abs(fy % 1 - .5) * 2
    d = np.minimum((1 - bx) / col * 2, (1 - by) / fil * 2)     # distância até a massa
    fino, nuvem, mancha = ruido(n, 32, 4), ruido(n, 5, 5), ruido(n, 3, 4)
    d += (fino - .5) * .012
    k = np.clip((d - .012) / .012, 0, 1)
    tom = rng.random((fil, col))[f, c]
    cru = rng.random((fil, col))[f, c]
    cor = np.stack([.42 + .2 * tom, .17 + .1 * tom, .12 + .06 * tom], -1)
    cor = np.where((cru > .86)[..., None], cor * .45, cor)              # uns queimados
    cor *= (.68 + .5 * fino)[..., None]
    massa = np.array([.34, .3, .26]) * (.6 + .6 * fino)[..., None]
    a = massa + (cor - massa) * k[..., None]
    a = mist(a, [.05, .045, .04], np.clip((mancha - .52) * 2.6, 0, .8))   # fuligem
    a = mist(a, [.2, .25, .15], np.clip((nuvem - .66) * 2.2, 0, .45))      # limo
    salva(a, "porao_tijolo.png")
    normal(k * (.75 + .25 * tom) + fino * .3, 3.2, "porao_tijolo_n.png")


def cimento(n=1024):
    a, b, fino = ruido(n, 3, 6), ruido(n, 5, 5), ruido(n, 48, 3)
    v = .3 + .16 * a + .1 * fino
    c = np.stack([v, v * .94, v * .85], -1)
    c = mist(c, [.07, .055, .045], np.clip((b - .6) * 3.2, 0, .85))          # óleo e pólvora
    fenda = np.abs(ruido(n, 4, 5) - .5)
    r = np.clip(1 - fenda / .006, 0, 1) * (ruido(n, 3, 2) > .5)
    c = mist(c, [.04, .035, .03], r * .9)
    salva(c, "porao_piso.png")
    normal(fino * .35 + a * .6 - r * .6, 2.4, "porao_piso_n.png")


def pano(n=1536):
    """Uma vista de cima da mesa: cada lado tem a fileira das ferraduras e a caixa dos truques, tudo riscado de giz."""
    S = n / 1.8                                    # o pano mede 1,8 m
    giz = Image.new("L", (n, n), 0)
    d = ImageDraw.Draw(giz)

    def pt(x, z, q):
        for _ in range(q):
            x, z = -z, x
        return (n / 2 + x * S, n / 2 + z * S)

    def linha(ps, q, w=6, forca=225):
        ps = [pt(x, z, q) for x, z in ps]
        for (x0, y0), (x1, y1) in zip(ps, ps[1:]):
            m = max(2, int(math.hypot(x1 - x0, y1 - y0) / 7))
            ant = None
            for k in range(m + 1):   # à mão: treme um pouquinho
                p = (x0 + (x1 - x0) * k / m + rng.normal(0, .8), y0 + (y1 - y0) * k / m + rng.normal(0, .8))
                if ant:
                    d.line([ant, p], fill=int(forca * rng.uniform(.72, 1)), width=max(2, int(w + rng.normal(0, .8))))
                ant = p

    def caixa(x0, z0, x1, z1, q, **k):
        linha([(x0, z0), (x1, z0 + .003), (x1 - .002, z1), (x0, z1 - .002), (x0, z0)], q, **k)

    def roda(cx, cz, r, q, a0=0, a1=360, **k):
        linha([(cx + math.cos(math.radians(a)) * r, cz + math.sin(math.radians(a)) * r) for a in np.linspace(a0, a1, max(8, int((a1 - a0) / 7)))], q, **k)

    roda(0, 0, .33, 0, w=8)
    roda(0, 0, .43, 0, w=6)
    for k in range(8):
        a = math.radians(k * 45)
        linha([(math.cos(a) * .34, math.sin(a) * .34), (math.cos(a) * .425, math.sin(a) * .425)], 0, w=5)
    for q in range(4):
        caixa(-.225, .455, .225, .585, q, w=6)             # ferraduras
        for x in (-.1125, 0, .1125):
            linha([(x, .46), (x, .58)], q, w=4, forca=170)
        caixa(-.55, .64, .55, .86, q, w=7)                  # truques
        for k in range(1, 8):
            x = -.55 + k * .1375
            linha([(x, .645), (x, .672)], q, w=4, forca=190)
            linha([(x, .83), (x, .855)], q, w=4, forca=190)
        linha([(.32, .32), (.6, .6)], q, w=6)             # diagonal até o canto
    # rabiscos dos cantos (um em cada)
    c = .72
    roda(c, c, .065, 0, w=7); linha([(c + .045, c - .05), (c + .075, c - .085), (c + .11, c - .075)], 0, w=6)      # bomba
    for a in range(0, 360, 60):
        r = math.radians(a)
        linha([(c + .125 + math.cos(r) * .012, c - .075 + math.sin(r) * .012), (c + .125 + math.cos(r) * .03, c - .075 + math.sin(r) * .03)], 0, w=4)
    roda(c, c - .01, .07, 1, 150, 390, w=7)                                                                   # caveirinha de bicho
    linha([(c - .06, c + .024), (c - .035, c + .07), (c + .035, c + .07), (c + .06, c + .024)], 1, w=7)
    roda(c - .027, c - .005, .015, 1, w=7); roda(c + .027, c - .005, .015, 1, w=7)
    for x in (-.015, 0, .015):
        linha([(c + x, c + .048), (c + x, c + .068)], 1, w=4)
    linha([(c - .07, c - .04), (c - .09, c - .105), (c - .035, c - .078)], 1, w=6); linha([(c + .07, c - .04), (c + .09, c - .105), (c + .035, c - .078)], 1, w=6)
    for g in range(3):                                                                                        # contagem de quem perdeu
        for k in range(4 if g < 2 else 2):
            linha([(c - .09 + g * .07 + k * .013, c - .035), (c - .092 + g * .07 + k * .013, c + .03)], 2, w=5)
        if g < 2:
            linha([(c - .1 + g * .07, c + .025), (c - .04 + g * .07, c - .03)], 2, w=5)
    roda(c, c, .075, 3, w=6); roda(c, c, .045, 3, w=6); roda(c, c, .014, 3, w=8)                                # alvo
    linha([(c - .1, c), (c + .1, c)], 3, w=4); linha([(c, c - .1), (c, c + .1)], 3, w=4)
    giz = giz.filter(ImageFilter.GaussianBlur(1.0))
    g = np.asarray(giz, float) / 255

    fino, nuvem, pui = ruido(n, 64, 3), ruido(n, 4, 6), ruido(n, 7, 5)
    y, x = np.mgrid[0:n, 0:n]
    trama = .5 + .25 * np.sin(x * 1.9) + .25 * np.sin(y * 1.9)
    v = (.72 + .3 * nuvem) * (.82 + .14 * trama + .16 * fino)
    a = np.stack([.2 * v, .27 * v, .16 * v], -1)
    a = mist(a, [.33, .27, .17], np.clip((pui - .6) * 2.4, 0, .6) * (.4 + .6 * fino))         # puído, aparece o forro
    a = mist(a, [.05, .04, .035], np.clip((ruido(n, 5, 5) - .62) * 3.5, 0, .7))                 # manchas
    for _ in range(9):                                                                    # queimados de pólvora
        cx, cy, r = rng.uniform(.12, .88) * n, rng.uniform(.12, .88) * n, rng.uniform(18, 60)
        q = np.clip(1 - np.hypot(x - cx, y - cy) / r + (fino - .5) * .5, 0, 1)
        a = mist(a, [.03, .024, .02], np.clip(q * 1.6, 0, .92))
    for _ in range(4):                                                                    # marca de copo
        cx, cy, r = rng.uniform(.15, .85) * n, rng.uniform(.15, .85) * n, .038 * S
        q = np.clip(1 - np.abs(np.hypot(x - cx, y - cy) - r) / 5, 0, 1) * np.clip(pui * 1.7 - .35, 0, 1)
        a = mist(a, [.09, .05, .03], q * .7)
    a = mist(a, [.86, .83, .72], g * np.clip(.35 + .9 * fino, 0, .92))
    borda = np.minimum(np.minimum(x, n - x), np.minimum(y, n - y)) / n
    a *= (np.clip(.5 + borda * 14, 0, 1))[..., None]
    salva(a, "porao_pano.png")


tijolo(); cimento(); pano()
