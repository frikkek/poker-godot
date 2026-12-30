"""Pisos e tetos com relevo (cor + _n = mapa de relevo). Uso: python tools/gerar_pisos.py [nomes]
taco (espinha de peixe do salão), faixa e canto (marchetaria da borda), tabuas, tabuas_claras, xadrez (mármore), granilite, teto_salao (caixotões), teto_gesso, teto_tabuas."""
import os, sys
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "poker", "assets", "casa")
N = 1024


def gf(a, s, mode="reflect"):
    """desfoque gaussiano (pela transformada de Fourier); reflect = espelha as beiradas"""
    s = (s, s) if np.isscalar(s) else s
    h, w = a.shape
    if mode != "wrap":
        a = np.concatenate([np.concatenate([a, a[:, ::-1]], 1), np.concatenate([a[::-1], a[::-1, ::-1]], 1)], 0)
    fy, fx = np.fft.fftfreq(a.shape[0])[:, None], np.fft.rfftfreq(a.shape[1])[None]
    k = np.exp(-2 * np.pi ** 2 * ((fy * s[0]) ** 2 + (fx * s[1]) ** 2))
    return np.fft.irfft2(np.fft.rfft2(a) * k, a.shape)[:h, :w]


def ru(r, h, w, sy, sx, wrap=False):
    a = gf(r.standard_normal((h, w)), (sy, sx), mode="wrap" if wrap else "reflect")
    return (a - a.mean()) / (a.std() + 1e-9)


def salva(nome, cor, alt, forca):
    """cor 0..1, alt = altura em pontos"""
    Image.fromarray((np.clip(cor, 0, 1) * 255 + 0.5).astype("uint8")).save("%s/%s.png" % (OUT, nome), optimize=True)
    dx = (np.roll(alt, -1, 1) - np.roll(alt, 1, 1)) * forca
    dy = (np.roll(alt, -1, 0) - np.roll(alt, 1, 0)) * forca
    n = np.dstack([-dx, dy, np.ones_like(dx)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    Image.fromarray(((n * 0.5 + 0.5) * 255 + 0.5).astype("uint8")).save("%s/%s_n.png" % (OUT, nome), optimize=True)
    print("ok", nome)


def tabua(r, comp, larg, cor, no=0.35):
    """uma tábua deitada (comp na horizontal): veio comprido, desenho em chama, às vezes um nó, beirada chanfrada"""
    c = np.array(cor) * r.uniform(0.82, 1.14) * (1 + np.array([0.03, 0, -0.04]) * r.uniform(-1, 1))
    y, x = np.mgrid[0:larg, 0:comp].astype(float)
    onda = ru(r, larg, comp, larg * 0.3, comp * 0.16)
    v = (y / larg - r.uniform(0.2, 0.8)) * r.uniform(2.6, 4.2) + onda * 0.35
    noz = np.zeros_like(v)
    if r.random() < no and comp > 150:
        cx, cy, t = r.uniform(0.2, 0.8) * comp, r.uniform(0.3, 0.7) * larg, larg * r.uniform(0.07, 0.12)
        d = np.hypot((x - cx) / 2.0, y - cy) / t
        v += 1.8 * np.exp(-d * 0.45)
        noz = np.exp(-(d / 0.9) ** 4)
    anel = np.abs(np.sin(v * np.pi * 1.5)) ** 3
    fio = ru(r, larg, comp, 0.7, 26)
    k = 1 - 0.15 * anel + 0.035 * fio + 0.045 * onda - 0.5 * noz
    b = np.minimum(np.minimum(x, comp - 1 - x), np.minimum(y, larg - 1 - y))
    ch = np.clip(b / 4.0, 0, 1)
    k *= 0.42 + 0.58 * np.clip(b / 2.2, 0, 1)
    k *= 1 + 0.10 * (1 - np.clip(b / 7.0, 0, 1)) * (b > 2.5)      # quina gasta, mais clara
    return c[None, None] * k[..., None], ch * 6 - anel * 0.5 + fio * 0.12 - noz * 1.5


def taco():
    """espinha de peixe de verdade: cada taco encosta de topo no vizinho"""
    r = np.random.default_rng(3)
    u, L = 64, 4
    cor, alt = np.zeros((N, N, 3)), np.zeros((N, N))
    tons = [(0.50, 0.285, 0.145), (0.43, 0.235, 0.115), (0.56, 0.335, 0.175), (0.47, 0.25, 0.12)]
    for j in range(16):
        for k in range(2):
            i = (j + 8 * k) % 16                      # deitado
            c, a = tabua(r, u * L, u, tons[r.integers(4)], 0.12)
            xs = (np.arange(u * L) + i * u) % N
            cor[np.ix_(np.arange(j * u, j * u + u), xs)] = c
            alt[np.ix_(np.arange(j * u, j * u + u), xs)] = a
            # em pé: coluna i, linhas em que (i - j) mod 8 está em 4..7
            c, a = tabua(r, u * L, u, tons[r.integers(4)], 0.12)
            ys = (np.arange(u * L) + (j - 7 + 8 * k) * u) % N
            cor[np.ix_(ys, np.arange(j * u, j * u + u))] = c.transpose(1, 0, 2) * 0.93
            alt[np.ix_(ys, np.arange(j * u, j * u + u))] = a.T
    salva("taco", cor, alt, 0.22)


def tabuas(nome, base, seed, n=8):
    r = np.random.default_rng(seed)
    u = N // n
    cor, alt = np.zeros((N, N, 3)), np.zeros((N, N))
    for j in range(n):
        ini = (j * 397 + 90) % N
        corte = int(N * r.uniform(0.42, 0.6))
        for de, comp in ((ini, corte), (ini + corte, N - corte)):
            c, a = tabua(r, comp, u, base, 0.55)
            for px in (16, comp - 17):               # dois pregos em cada ponta
                for py in (u // 4, 3 * u // 4):
                    yy, xx = np.mgrid[0:u, 0:comp]
                    d = np.hypot(xx - px, yy - py)
                    c = np.where((d < 5)[..., None], np.array([0.16, 0.12, 0.1]) + 0.12 * (yy < py)[..., None], c)
                    a = a - 2.0 * (np.abs(d - 5) < 1.2)
            xs = (np.arange(comp) + de) % N
            cor[np.ix_(np.arange(j * u, j * u + u), xs)] = c
            alt[np.ix_(np.arange(j * u, j * u + u), xs)] = a
    salva(nome, cor, alt, 0.2)


def marmore(r, h, w, base, veio, forca, graos=2):
    a = ru(r, h, w, 46, 46) * 0.9 + ru(r, h, w, 15, 15) * 0.32 + ru(r, h, w, 5, 5) * 0.1
    y, x = np.mgrid[0:h, 0:w] / float(max(h, w))
    t = r.uniform(0, np.pi)
    v = np.zeros((h, w))
    for k in range(graos):
        s = np.abs(np.sin((x * np.cos(t + k) + y * np.sin(t + k)) * r.uniform(5, 8) + a * (0.9 + 0.5 * k) + k * 2))
        v = np.maximum(v, np.clip(1 - s / (0.10 - 0.03 * k), 0, 1) ** 1.3 * (1 - 0.35 * k))
    nuv = ru(r, h, w, 60, 60)
    c = np.array(base)[None, None] * (1 + 0.035 * nuv)[..., None]
    return c * (1 - (v * forca)[..., None]) + np.array(veio)[None, None] * (v * forca)[..., None]


def xadrez():
    r = np.random.default_rng(8)
    n = 4
    u = N // n
    cor, alt = np.zeros((N, N, 3)), np.zeros((N, N))
    y, x = np.mgrid[0:u, 0:u]
    b = np.minimum(np.minimum(x, u - 1 - x), np.minimum(y, u - 1 - y)).astype(float)
    for i in range(n):
        for j in range(n):
            c = marmore(r, u, u, (0.93, 0.905, 0.86), (0.60, 0.56, 0.52), 0.55) if (i + j) % 2 == 0 else marmore(r, u, u, (0.105, 0.12, 0.15), (0.55, 0.52, 0.47), 0.5)
            c *= r.uniform(0.95, 1.04)
            c = np.where((b < 3)[..., None], np.array([0.36, 0.34, 0.31]), c * (1 + 0.12 * ((b >= 3) & (b < 7)))[..., None])
            cor[i * u:i * u + u, j * u:j * u + u] = c
            alt[i * u:i * u + u, j * u:j * u + u] = np.clip((b - 2) / 5, 0, 1) * 5
    salva("xadrez", cor, alt, 0.2)


def granilite():
    r = np.random.default_rng(12)
    cor = np.ones((N, N, 3)) * np.array([0.085, 0.075, 0.115])[None, None] * (1 + 0.06 * ru(r, N, N, 30, 30, True))[..., None]
    pal = [(0.62, 0.58, 0.66), (0.42, 0.18, 0.5), (0.1, 0.5, 0.56), (0.78, 0.6, 0.3), (0.3, 0.28, 0.36), (0.66, 0.24, 0.42)]
    for k in range(2300):
        t = r.uniform(3, 8) if k % 9 else r.uniform(10, 17)
        cx, cy = r.uniform(0, N, 2)
        m = int(t) + 2
        yy, xx = np.mgrid[-m:m + 1, -m:m + 1]
        d = np.ones(yy.shape) * -1e9
        for a in np.sort(r.uniform(0, 2 * np.pi, 6)):   # caquinho de lados retos
            d = np.maximum(d, xx * np.cos(a) + yy * np.sin(a) - t * r.uniform(0.55, 0.95))
        dentro = (d < 0) & (np.hypot(xx, yy) < t)
        Y, X = (yy + int(cy)) % N, (xx + int(cx)) % N
        cor[Y[dentro], X[dentro]] = np.array(pal[r.integers(6)]) * r.uniform(0.7, 1.1)
    y, x = np.mgrid[0:N, 0:N] % 512
    b = np.minimum(np.minimum(x, 511 - x), np.minimum(y, 511 - y)).astype(float)
    cor = np.where((b < 4)[..., None], np.array([0.72, 0.53, 0.22]), cor)    # junta de latão
    salva("granilite", cor, np.clip(b - 3, 0, 1) * 1.5, 0.2)


def perfil(b, passos):
    """moldura em degraus: (distância da beira, altura) ligados com curva macia"""
    d, h = zip(*passos)
    return np.interp(b, d, h)


def leque(x, y, raio):
    """sol déco: raios em cunha dentro de meio círculo; devolve máscara"""
    d, a = np.hypot(x, y), np.arctan2(y, x)
    raios = np.abs(((a / np.pi * 9) % 1) - 0.5) < 0.27
    return ((d < raio) & (d > raio * 0.36) & raios) | (d < raio * 0.26) | (np.abs(d - raio * 1.08) < raio * 0.035)


def teto_salao():
    """caixotão de madeira escura com frisos dourados e uma estrela déco no meio"""
    r = np.random.default_rng(5)
    y, x = np.mgrid[0:N, 0:N].astype(float)
    b = np.minimum(np.minimum(x, N - 1 - x), np.minimum(y, N - 1 - y))
    X, Y = x - N / 2 + .5, y - N / 2 + .5
    alt = perfil(b, [(0, 34), (70, 34), (84, 26), (112, 26), (124, 16), (150, 16), (165, 4), (520, 4)])
    fibra = np.where(np.abs(X) > np.abs(Y), ru(r, N, N, 40, 1.2), ru(r, N, N, 1.2, 40))
    mad = np.array([0.27, 0.125, 0.06])[None, None] * (1 + 0.09 * fibra)[..., None]
    fundo = np.array([0.33, 0.05, 0.06])[None, None] * (1 + 0.05 * ru(r, N, N, 3, 3))[..., None]
    cor = np.where((b < 165)[..., None], mad, fundo)
    ouro = np.array([0.86, 0.62, 0.24])
    d, a = np.hypot(X, Y), np.arctan2(Y, X)
    m = (np.abs(b - 118) < 5) | (np.abs(b - 158) < 6) | (np.abs(b - 77) < 3)
    m |= np.abs(np.abs(X) + np.abs(Y) - 318) < 4
    pet = np.abs(np.cos(a * 4)) ** 0.7                                    # estrela de oito pontas
    m |= (d < 60 + 165 * pet) & (d > 40 + 150 * pet)
    m |= (d < 52) | (np.abs(d - 76) < 5)
    for sx in (-1, 1):
        for sy in (-1, 1):
            m |= leque(-(X * sx - 330), -(Y * sy - 330), 112) & (np.abs(X) < 334) & (np.abs(Y) < 334) & (X * sx > 0) & (Y * sy > 0)
    alt = alt + gf(m.astype(float), 1.6) * 5
    som = 1 - 0.45 * np.exp(-np.clip(b - 165, 0, 999) / 26) * (b > 165)      # sombra no fundo do caixotão
    cor = np.where(m[..., None], ouro * (1 + 0.06 * fibra)[..., None], cor) * som[..., None]
    cor *= (0.8 + 0.2 * np.clip(b / 5, 0, 1))[..., None]
    salva("teto_salao", cor, gf(alt, 1.5), 0.3)


def teto_gesso():
    """forro claro em placas com moldura de gesso"""
    r = np.random.default_rng(6)
    y, x = np.mgrid[0:N, 0:N].astype(float)
    b = np.minimum(np.minimum(x, N - 1 - x), np.minimum(y, N - 1 - y))
    X, Y = np.abs(x - N / 2 + .5), np.abs(y - N / 2 + .5)
    alt = perfil(b, [(0, 14), (54, 14), (64, 20), (78, 20), (90, 8), (104, 8), (112, 2), (520, 2)])
    q = np.abs(np.maximum(X, Y) - 330) - 9                                  # friso de dentro, com canto recortado
    canto = np.hypot(X - 330, Y - 330)
    fr = np.where(canto < 78, np.abs(canto - 70) - 9, q)
    alt = alt + np.clip(-fr / 4, 0, 1) * 7
    d, a = np.hypot(X, Y), np.arctan2(Y, X)
    alt = alt + np.clip((118 + 22 * np.abs(np.cos(a * 4)) - d) / 8, 0, 1) * 6 + np.clip((62 + 10 * np.cos(a * 8) - d) / 7, 0, 1) * 7
    alt = gf(alt, 2.2)
    dy, dx = np.gradient(alt)
    k = 0.965 + 0.012 * ru(r, N, N, 9, 9, True) - np.clip(np.hypot(dx, dy) * 0.12, 0, 0.13)
    salva("teto_gesso", k[..., None] * np.array([1.0, 0.985, 0.95]), alt, 0.28)


def borda():
    """faixa de marchetaria (repete na horizontal) e o canto quadrado"""
    r = np.random.default_rng(9)
    esc, cla, mog = np.array([0.13, 0.065, 0.04]), np.array([0.80, 0.58, 0.33]), np.array([0.46, 0.17, 0.09])
    ouro = np.array([0.90, 0.67, 0.26])

    def cores(m_cla, m_mog, m_ouro, b, w):
        f = ru(r, *m_cla.shape, 1.0, 30)
        c = np.where(m_cla[..., None], cla, np.where(m_mog[..., None], mog, esc)) * (1 + 0.06 * f)[..., None]
        c = np.where(m_ouro[..., None], ouro, c)
        return c * (0.6 + 0.4 * np.clip(b / 3, 0, 1))[..., None]

    H, W = 256, 512
    y, x = np.mgrid[0:H, 0:W].astype(float)
    by = np.minimum(y, H - 1 - y)
    u, v = (x % 128) - 64, y - 128
    los = np.abs(u) / 60 + np.abs(v) / 74
    fil = (np.abs(by - 22) < 5) | (np.abs(by - 44) < 2.5)
    c = cores((los < 1) & (los > 0.72) | (by < 14), (los < 0.62) | ((los > 1.0) & (by > 50)), fil | (los < 0.2) | (np.abs(los - 0.67) < 0.05), by, W)
    salva("faixa", c, np.zeros((H, W)) + np.clip(by / 4, 0, 1) * 3 - fil * 1.0, 0.2)
    y, x = np.mgrid[0:H, 0:H].astype(float)
    b = np.minimum(np.minimum(x, H - 1 - x), np.minimum(y, H - 1 - y))
    X, Y = x - 127.5, y - 127.5
    d, a = np.hypot(X, Y), np.arctan2(Y, X)
    est = d < 26 + 58 * np.abs(np.cos(a * 2)) ** 1.5
    fil = (np.abs(b - 22) < 5) | (np.abs(b - 44) < 2.5)
    c = cores((b < 14) | est & (np.sin(a * 8) > 0), est | ((b > 50) & (d > 92)), fil | (d < 13) | (np.abs(d - 88) < 3), b, H)
    salva("canto", c, np.clip(b / 4, 0, 1) * 3 - fil * 1.0, 0.2)


T = {"taco": taco, "borda": borda, "tabuas": lambda: tabuas("tabuas", (0.50, 0.32, 0.19), 21), "tabuas_claras": lambda: tabuas("tabuas_claras", (0.72, 0.525, 0.335), 22),
     "teto_tabuas": lambda: tabuas("teto_tabuas", (0.30, 0.185, 0.115), 23, 6), "xadrez": xadrez, "granilite": granilite, "teto_salao": teto_salao, "teto_gesso": teto_gesso}
if __name__ == "__main__":
    for n in sys.argv[1:] or T:
        T[n]()
