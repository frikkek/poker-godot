"""Gera os baralhos em alta resolução.

Números, ases e versos são desenhados aqui. Rei, dama e valete vêm do baralho tradicional inglês de Dmitry Fomin (CC0,
Wikimedia Commons), recortados em tools/baralho/ e recoloridos para cada versão.

Saída: poker/assets/cards/<skin>/<código>.png (512x716) e poker/assets/cards/backs_hd/<cor>.png
Skins: hd_classic (creme, vermelho/preto), hd_neon (preto com azul neon), hd_4color (cada naipe uma cor).
Uso: python tools/gerar_cartas.py
"""
import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = os.path.join(os.path.dirname(__file__), "..", "poker", "assets", "cards")
W, H = 512, 716
S = 3                      # desenha em 3x e reduz (bordas lisas)
RANKS = "23456789TJQKA"
SUITS = "cdhs"
FONT_BOLD = "C:/Windows/Fonts/georgiab.ttf"
FONT_TITLE = "C:/Windows/Fonts/georgiaz.ttf"

SKINS = {
    "hd_classic": {"bg": (250, 246, 236), "edge": (205, 196, 178), "ink": {"c": (24, 24, 28), "s": (24, 24, 28), "h": (200, 24, 40), "d": (200, 24, 40)},
                   "trim": (190, 150, 60)},
    "hd_neon": {"bg": (14, 15, 20), "edge": (40, 140, 255), "ink": {"c": (235, 240, 255), "s": (235, 240, 255), "h": (40, 170, 255), "d": (40, 170, 255)},
                "trim": (40, 140, 255), "figura": [(18, 21, 32), (8, 34, 74), (20, 120, 215), (225, 238, 255), (70, 175, 255)], "glow": True},
    "hd_4color": {"bg": (250, 248, 242), "edge": (205, 200, 188), "ink": {"c": (20, 140, 60), "s": (24, 24, 28), "h": (210, 30, 45), "d": (25, 90, 210)},
                  "trim": (170, 140, 80)},
}


def pe(cx, cy, size, larg=0.21, topo=0.0):
    """Pé da espada e do pau: haste fina que abre em curva até a base."""
    lado = [(size * (0.035 + larg * t ** 2.6), cy + size * (topo + (0.5 - topo) * t)) for t in [k / 14 for k in range(15)]]
    return [(cx - w, y) for w, y in lado] + [(cx + w, y) for w, y in reversed(lado)]


def suit_poly(suit, cx, cy, size):
    """Polígono do naipe (lista de pontos) centrado em (cx, cy), altura ~size."""
    pts = []
    if suit == "h":
        for i in range(120):
            t = math.pi * 2 * i / 120
            x = 16 * math.sin(t) ** 3
            y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
            pts.append((cx + x * size / 34, cy - (y + 2.5) * size / 34))
        return [pts]
    if suit == "d":
        n = 60
        for i in range(n * 4):
            q, f = divmod(i, n)
            f /= n
            corners = [(0, -1), (0.72, 0), (0, 1), (-0.72, 0)]
            a, b = corners[q], corners[(q + 1) % 4]
            x = a[0] + (b[0] - a[0]) * f
            y = a[1] + (b[1] - a[1]) * f
            bend = 1 - 0.09 * math.sin(math.pi * f)          # lados levemente côncavos
            pts.append((cx + x * bend * size / 2, cy + y * bend * size / 2))
        return [pts]
    if suit == "s":
        for i in range(120):
            t = math.pi * 2 * i / 120
            x = 16 * math.sin(t) ** 3
            y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
            pts.append((cx + x * size / 36, cy + (y + 1.5) * size / 36 - size * 0.08))
        return [pts, pe(cx, cy, size, topo=0.1)]
    # paus: três círculos + haste
    r = size * 0.24
    polys = []
    for ox, oy in [(0, -0.26), (-0.27, 0.07), (0.27, 0.07)]:
        polys.append([(cx + ox * size + r * math.cos(a), cy + oy * size + r * math.sin(a)) for a in [k * math.pi / 30 for k in range(60)]])
    polys.append([(cx + size * 0.09 * math.cos(a), cy - size * 0.02 + size * 0.09 * math.sin(a)) for a in [k * math.pi / 15 for k in range(30)]])
    polys.append(pe(cx, cy, size))
    return polys


def draw_suit(d, suit, cx, cy, size, color):
    for p in suit_poly(suit, cx, cy, size):
        d.polygon(p, fill=color)


PIPS = {   # posições (x, y) em fração da área central
    2: [(0.5, 0.0), (0.5, 1.0)],
    3: [(0.5, 0.0), (0.5, 0.5), (0.5, 1.0)],
    4: [(0, 0), (1, 0), (0, 1), (1, 1)],
    5: [(0, 0), (1, 0), (0.5, 0.5), (0, 1), (1, 1)],
    6: [(0, 0), (1, 0), (0, 0.5), (1, 0.5), (0, 1), (1, 1)],
    7: [(0, 0), (1, 0), (0.5, 0.25), (0, 0.5), (1, 0.5), (0, 1), (1, 1)],
    8: [(0, 0), (1, 0), (0.5, 0.25), (0, 0.5), (1, 0.5), (0.5, 0.75), (0, 1), (1, 1)],
    9: [(0, 0), (1, 0), (0, 1 / 3), (1, 1 / 3), (0.5, 0.5), (0, 2 / 3), (1, 2 / 3), (0, 1), (1, 1)],
    10: [(0, 0), (1, 0), (0.5, 1 / 6), (0, 1 / 3), (1, 1 / 3), (0, 2 / 3), (1, 2 / 3), (0.5, 5 / 6), (0, 1), (1, 1)],
}


def rounded(d, box, r, **kw):
    d.rounded_rectangle(box, radius=r, **kw)


def base_card(sk):
    img = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    rounded(d, (0, 0, W * S - 1, H * S - 1), 34 * S, fill=sk["bg"])
    rounded(d, (6 * S, 6 * S, W * S - 7 * S, H * S - 7 * S), 30 * S, outline=sk["edge"], width=3 * S)
    return img, d


def corner(img, rank, suit, sk):
    """Índice do canto (valor + naipe), em cima à esquerda e girado embaixo à direita."""
    color = sk["ink"][suit]
    tile = Image.new("RGBA", (110 * S, 190 * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(tile)
    label = "10" if rank == "T" else rank
    font = ImageFont.truetype(FONT_BOLD, 74 * S)
    bb = d.textbbox((0, 0), label, font=font)
    letra = Image.new("RGBA", (bb[2] - bb[0], bb[3] - bb[1]), (0, 0, 0, 0))
    ImageDraw.Draw(letra).text((-bb[0], -bb[1]), label, font=font, fill=color)
    alt = 54 * S   # todos com a mesma altura e no máximo 48 de largura
    letra = letra.resize((min(42 * S if label != "10" else 50 * S, letra.width * alt // letra.height), alt), Image.LANCZOS)
    tile.alpha_composite(letra, ((110 * S - letra.width) // 2, 6 * S))
    draw_suit(d, suit, 55 * S, 90 * S, 40 * S, color)
    v = tile.crop((14 * S, 0, 110 * S, 190 * S))
    img.paste(v, (0, 22 * S), v)
    v = tile.rotate(180).crop((0, 0, 96 * S, 190 * S))
    img.paste(v, (W * S - 96 * S, H * S - 22 * S - 190 * S), v)


def pips(img, rank, suit, sk):
    n = int(rank) if rank != "T" else 10
    d = ImageDraw.Draw(img)
    x0, x1 = 152 * S, (W - 152) * S
    y0, y1 = 118 * S, (H - 118) * S
    size = 118 * S if n <= 3 else 104 * S
    for fx, fy in PIPS[n]:
        cx = x0 + (x1 - x0) * fx
        cy = y0 + (y1 - y0) * fy
        if fy > 0.5:   # metade de baixo: naipe de cabeça para baixo
            t = Image.new("RGBA", (int(size * 1.3), int(size * 1.3)), (0, 0, 0, 0))
            draw_suit(ImageDraw.Draw(t), suit, t.width / 2, t.height / 2, size, sk["ink"][suit])
            t = t.rotate(180)
            img.alpha_composite(t, (int(cx - t.width / 2), int(cy - t.height / 2)))
        else:
            draw_suit(d, suit, cx, cy, size, sk["ink"][suit])


def ace(img, suit, sk):
    d = ImageDraw.Draw(img)
    cx, cy = W * S / 2, H * S / 2
    ink = sk["ink"][suit]
    if suit != "s":
        draw_suit(d, suit, cx, cy, 190 * S, ink)
        return
    # ás de espadas: o tradicional grandão, com filete e ramos por dentro
    draw_suit(d, suit, cx, cy, 380 * S, ink)
    d.polygon(suit_poly(suit, cx, cy - 6 * S, 322 * S)[0], fill=sk["bg"])
    d.polygon(suit_poly(suit, cx, cy - 7 * S, 306 * S)[0], fill=ink)
    d.polygon(pe(cx, cy, 380 * S, topo=0.17), fill=ink)
    for lado in (-1, 1):
        for k in range(7):
            t = k / 6
            x, y = cx + lado * (18 + 74 * math.sin(t * 2.2)) * S, cy + (52 - 150 * t) * S
            f = Image.new("RGBA", (40 * S, 40 * S), (0, 0, 0, 0))
            ImageDraw.Draw(f).ellipse((5 * S, 14 * S, 35 * S, 26 * S), fill=sk["trim"])
            f = f.rotate(90 - lado * (58 - 60 * t), Image.BICUBIC)
            img.alpha_composite(f, (int(x - 20 * S), int(y - 20 * S)))
    draw_suit(d, "d", cx, cy - 26 * S, 74 * S, sk["trim"])
    draw_suit(d, "d", cx, cy - 26 * S, 46 * S, ink)


# cores do original: branco, preto, vermelho, amarelo, azul (as novas ficam em "figura" de cada versão)
ORIG = np.array([(255, 255, 255), (0, 0, 0), (255, 85, 85), (255, 255, 85), (85, 85, 170)], float)


def figure(img, rank, suit, sk):
    """Rei, dama ou valete tradicional, com o fundo e as tintas desta versão do baralho."""
    f = Image.open(os.path.join(os.path.dirname(__file__), "baralho", rank + suit + ".png")).convert("RGB")
    ink = sk["ink"][suit]
    marca = Image.new("RGB", f.size)
    if ink not in [(24, 24, 28), (200, 24, 40)]:   # naipe grande do canto com a cor desta versão
        antes = np.asarray(f).astype(int)
        for x, y in [(126, 130), (f.width - 126, f.height - 130)]:
            ImageDraw.floodfill(f, (x, y), (0, 255, 0), thresh=150)
        marca = Image.fromarray(((np.asarray(f) == (0, 255, 0)).all(-1) * 255).astype("uint8"))
        f = Image.fromarray(antes.astype("uint8"))
    a = np.asarray(f).astype(float)
    novas = np.array(sk.get("figura") or [sk["bg"], (22, 20, 26), (204, 26, 40), (246, 194, 58), (34, 56, 140)], float)
    peso = 1.0 / (((a[:, :, None, :] - ORIG) ** 2).sum(-1) + 40.0) ** 2
    a = (peso[..., None] * novas).sum(2) / peso.sum(2)[..., None]
    f = Image.fromarray(a.clip(0, 255).astype("uint8"))
    if marca.mode == "L":
        f.paste(Image.new("RGB", f.size, ink), (0, 0), marca)
    h = 580 * S
    w = f.width * h // f.height
    x0, y0 = (W * S - w) // 2, (H * S - h) // 2
    f = f.resize((w, h), Image.LANCZOS)
    img.paste(f, (x0, y0))
    m = 3 * S
    ImageDraw.Draw(img).rectangle((x0 - m, y0 - m, x0 + w + m, y0 + h + m), outline=sk["trim"], width=m + S)


def finish(img, sk):
    out = img.resize((W, H), Image.LANCZOS)
    if sk.get("glow"):
        glow = out.filter(ImageFilter.GaussianBlur(4))
        out = Image.alpha_composite(glow, out)
    return out


def make_face(code, sk):
    rank, suit = code[0], code[1]
    img, d = base_card(sk)
    corner(img, rank, suit, sk)
    if rank == "A":
        ace(img, suit, sk)
    elif rank in "JQK":
        figure(img, rank, suit, sk)
    else:
        pips(img, rank, suit, sk)
    return finish(img, sk)


def make_back(base, ink, border):
    img = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    rounded(d, (0, 0, W * S - 1, H * S - 1), 34 * S, fill=border)
    m = 26 * S
    rounded(d, (m, m, W * S - m, H * S - m), 20 * S, fill=base)
    # treliça de losangos
    step = 44 * S
    for k in range(-30, 60):
        x = k * step
        d.line((x, m, x + (H * S), H * S - m), fill=ink + (90,), width=2 * S)
        d.line((x, H * S - m, x + (H * S), m), fill=ink + (90,), width=2 * S)
    # recorta a treliça para dentro da moldura
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((m, m, W * S - m, H * S - m), radius=20 * S, fill=255)
    inner = Image.new("RGBA", img.size, (0, 0, 0, 0))
    inner.paste(img, (0, 0), mask)
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(out).rounded_rectangle((0, 0, W * S - 1, H * S - 1), radius=34 * S, fill=border)
    out.alpha_composite(inner)
    d = ImageDraw.Draw(out)
    rounded(d, (m + 10 * S, m + 10 * S, W * S - m - 10 * S, H * S - m - 10 * S), 16 * S, outline=ink, width=4 * S)
    # medalhão central com os 4 naipes
    cx, cy = W * S / 2, H * S / 2
    d.ellipse((cx - 120 * S, cy - 120 * S, cx + 120 * S, cy + 120 * S), fill=base, outline=ink, width=6 * S)
    d.ellipse((cx - 104 * S, cy - 104 * S, cx + 104 * S, cy + 104 * S), outline=ink, width=2 * S)
    for i, s in enumerate("shdc"):
        a = -math.pi / 2 + i * math.pi / 2
        draw_suit(d, s, cx + math.cos(a) * 52 * S, cy + math.sin(a) * 52 * S, 58 * S, ink)
    return out.resize((W, H), Image.LANCZOS)


def versao(name):
    sk = SKINS[name]
    if sk:
        folder = os.path.join(ROOT, name)
        os.makedirs(folder, exist_ok=True)
        for r in RANKS:
            for s in SUITS:
                make_face(r + s, sk).save(os.path.join(folder, r + s + ".png"), optimize=True)
        print("ok", name)


def main():
    from multiprocessing import Pool
    with Pool(len(SKINS)) as p:
        p.map(versao, SKINS)
    backs = os.path.join(ROOT, "backs_hd")
    os.makedirs(backs, exist_ok=True)
    make_back((150, 20, 30), (250, 230, 200), (248, 244, 236)).save(os.path.join(backs, "red.png"))
    make_back((20, 40, 110), (230, 236, 250), (248, 244, 236)).save(os.path.join(backs, "blue.png"))
    make_back((12, 14, 20), (40, 150, 255), (12, 14, 20)).save(os.path.join(backs, "neon.png"))
    print("ok versos")


if __name__ == "__main__":
    main()
