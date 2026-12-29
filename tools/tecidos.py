"""Tecidos das roupas padrão (azulejos que se repetem, 6 cm cada). Uso: python tools/tecidos.py
Saída: poker/assets/roupas/<tecido>.png. O material "tec_<tecido>" dos modelos roupa_*.glb recebe a imagem no toon.gd.
"""
import math
import os
import random
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "poker", "assets", "roupas")
L, S = 256, 3   # lado final e quanto desenha maior
N = L * S


def base(c):
    i = Image.new("RGB", (N, N), c)
    return i, ImageDraw.Draw(i, "RGBA")


def salva(nome, i):
    i.resize((L, L), Image.LANCZOS).save(os.path.join(OUT, nome + ".png"), optimize=True)


def repete(d, f):
    """Desenha a figura também nos azulejos vizinhos, para a emenda sumir."""
    for ox in (-N, 0, N):
        for oy in (-N, 0, N):
            f(ox, oy)


def xadrez(nome, fundo, c1, c2, fio):
    i, d = base(fundo)
    for v in (0, 1):
        for a, b, c in ((0.08, 0.42, c1 + (120,)), (0.56, 0.68, c2 + (150,)), (0.8, 0.84, fio + (200,)), (0.24, 0.26, fio + (170,))):
            q = (a * N, 0, b * N, N) if v else (0, a * N, N, b * N)
            d.rectangle(q, fill=c)
    salva(nome, i)


def trico(nome, c, claro, escuro, n=6):
    """Malha: fileiras de pontos em V."""
    i, d = base(escuro)
    w = N / n
    h = w * 0.8
    linhas = round(N / h)
    h = N / linhas
    for r in range(-1, linhas + 1):
        for k in range(n):
            x, y = k * w, r * h
            for s in (0, 1):
                a = [(0.04, 0.0), (0.3, 0.0), (0.5, 0.62), (0.5, 1.12), (0.4, 1.12), (0.04, 0.42)]
                p = [(x + (q if not s else 1 - q) * w, y + z * h) for q, z in a]
                d.polygon(p, fill=c)
                d.line([p[0], p[5], p[4]], fill=claro, width=int(w * 0.05))
    salva(nome, i)


def bolinhas(nome, fundo, c, r=0.11):
    i, d = base(fundo)
    for x, y in ((0.25, 0.25), (0.75, 0.75)):
        d.ellipse([(x - r) * N, (y - r) * N, (x + r) * N, (y + r) * N], fill=c)
    salva(nome, i)


def listras(nome, fundo, c, faixas):
    i, d = base(fundo)
    for a, b in faixas:
        d.rectangle((a * N, 0, b * N, N), fill=c)
    salva(nome, i)


def argyle(nome, fundo, c1, c2, fio):
    i, d = base(fundo)

    def los(cx, cy, c):
        repete(d, lambda ox, oy: d.polygon([(cx * N + ox, (cy - 0.5) * N + oy), ((cx + 0.25) * N + ox, cy * N + oy), (cx * N + ox, (cy + 0.5) * N + oy), ((cx - 0.25) * N + ox, cy * N + oy)], fill=c))
    los(0.25, 0.5, c1)
    los(0.75, 0.5, c2)
    for k in range(48):   # pesponto cruzado
        t = k / 48
        if k % 2:
            continue
        for s in (1, -1):
            a, b = ((t * N) % N, (0.0 + s * 2 * t) % 1 * N), (((t + 1 / 60) * N) % N, (s * 2 * (t + 1 / 60)) % 1 * N)
            if abs(a[0] - b[0]) < N / 4 and abs(a[1] - b[1]) < N / 4:
                d.line([a, b], fill=fio, width=int(N * 0.012))
    salva(nome, i)


def jeans(nome, c):
    random.seed(4)
    i, d = base(c)
    for k in range(-40, 80):   # sarja
        x = k * N / 40
        d.line([(x, 0), (x + N, N)], fill=(255, 255, 255, 26), width=int(N * 0.007))
    for _ in range(1500):
        x, y = random.random() * N, random.random() * N
        d.line([(x, y), (x, y + N * 0.03)], fill=random.choice([(255, 255, 255, 34), (0, 0, 20, 34)]), width=S)
    salva(nome, i)


def brocado(nome, fundo, ouro):
    i, d = base(fundo)

    def flor(cx, cy, e, ox, oy):
        x, y = cx * N + ox, cy * N + oy
        for k in range(4):
            a = math.pi / 2 * k
            u, v = math.cos(a), math.sin(a)
            for s in (-1, 1):
                p = []
                for q in range(13):
                    t = q / 12
                    r = e * N * (0.05 + 0.2 * t)
                    lado = s * math.sin(t * math.pi) * e * N * 0.1
                    p.append((x + u * r - v * lado, y + v * r + u * lado))
                d.line(p, fill=ouro, width=int(N * 0.02))
            d.ellipse([x + u * e * N * 0.3 - N * 0.022, y + v * e * N * 0.3 - N * 0.022, x + u * e * N * 0.3 + N * 0.022, y + v * e * N * 0.3 + N * 0.022], fill=ouro)
        d.ellipse([x - N * 0.03, y - N * 0.03, x + N * 0.03, y + N * 0.03], fill=ouro)
    for cx, cy, e in ((0.25, 0.25, 0.95), (0.75, 0.75, 0.95), (0.75, 0.25, 0.42), (0.25, 0.75, 0.42)):
        repete(d, lambda ox, oy: flor(cx, cy, e, ox, oy))
    salva(nome, i)


def ceu(nome, fundo, c):
    """Estrelas e luas da vidente."""
    i, d = base(fundo)

    def estrela(x, y, r):
        repete(d, lambda ox, oy: d.polygon([(x * N + ox + math.sin(k * math.pi / 5) * r * N * (1 if k % 2 == 0 else 0.42), y * N + oy - math.cos(k * math.pi / 5) * r * N * (1 if k % 2 == 0 else 0.42)) for k in range(10)], fill=c))
    for x, y, r in ((0.22, 0.2, 0.1), (0.78, 0.7, 0.085), (0.5, 0.45, 0.035), (0.9, 0.12, 0.035), (0.1, 0.62, 0.03), (0.45, 0.9, 0.035)):
        estrela(x, y, r)
    for x, y in ((0.7, 0.3), (0.25, 0.78)):
        d.ellipse([(x - 0.09) * N, (y - 0.09) * N, (x + 0.09) * N, (y + 0.09) * N], fill=c)
        d.ellipse([(x - 0.045) * N, (y - 0.1) * N, (x + 0.12) * N, (y + 0.065) * N], fill=fundo)
    salva(nome, i)


def tweed(nome, c, claro, escuro):
    random.seed(9)
    i, d = base(c)
    w = N / 8
    for r in range(16):   # espinha de peixe
        for k in range(8):
            s = 1 if k % 2 else -1
            x, y = k * w, r * N / 16
            for oy in (0, -N, N):
                d.line([(x, y + oy), (x + w, y + oy + s * w)], fill=claro if r % 2 else escuro, width=int(N * 0.02))
    salva(nome, i)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    xadrez("xadrez_vermelho", (196, 44, 40), (120, 14, 20), (245, 228, 190), (40, 16, 18))
    xadrez("xadrez_creme", (238, 220, 180), (196, 150, 92), (120, 74, 40), (170, 52, 40))
    trico("trico_lilas", (176, 138, 208), (206, 176, 232), (128, 92, 164))
    trico("trico_marinho", (34, 48, 104), (62, 80, 146), (18, 26, 64))
    trico("trico_verde", (140, 186, 116), (178, 214, 152), (98, 142, 80), 5)
    bolinhas("bolinha_laranja", (238, 112, 58), (255, 244, 226))
    bolinhas("bolinha_rosa", (246, 160, 192), (255, 236, 244), 0.09)
    listras("listra_pijama", (252, 206, 72), (74, 132, 214), ((0.1, 0.2), (0.6, 0.7)))
    listras("listra_circo", (252, 240, 214), (214, 48, 44), ((0.0, 0.25), (0.5, 0.75)))
    listras("listra_mar", (244, 243, 236), (34, 56, 112), ((0.0, 0.28), (0.5, 0.78)))
    argyle("argyle", (32, 74, 140), (22, 50, 104), (222, 170, 62), (240, 232, 210))
    jeans("jeans", (62, 98, 158))
    jeans("jeans_escuro", (38, 54, 92))
    brocado("brocado", (138, 22, 34), (236, 182, 66))
    ceu("ceu", (22, 128, 128), (250, 214, 104))
    tweed("tweed", (122, 90, 60), (152, 118, 82), (92, 64, 42))
    print("ok", len(os.listdir(OUT)))


def felpa(nome, tracos, fundo, forca, seed):
    """Pelo curto de fleece/feltro: fiozinhos tortos em todas as direções sobre quase branco (multiplica a cor da pele)."""
    r = random.Random(seed)
    i, d = base((fundo,) * 3)
    for _ in range(tracos):
        x, y, a, c = r.random() * N, r.random() * N, r.random() * 6.283, r.uniform(10, 26) * S / 3
        k = 255 if r.random() < 0.5 else 0
        pts = [(x + math.cos(a + q * 0.5) * c * q / 2, y + math.sin(a + q * 0.5) * c * q / 2) for q in range(3)]
        repete(d, lambda ox, oy: d.line([(px + ox, py + oy) for px, py in pts], fill=(k, k, k, forca), width=S))
    salva(nome, i.filter(ImageFilter.GaussianBlur(1.2)))


felpa("pelucia", 9000, 240, 26, 5)
felpa("feltro", 7000, 222, 46, 8)
