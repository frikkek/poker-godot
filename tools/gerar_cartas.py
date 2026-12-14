"""Gera os baralhos em alta resolução (arte própria, desenhada por código).

Saída: poker/assets/cards/<skin>/<código>.png (512x716) e poker/assets/cards/backs_hd/<cor>.png
Skins: hd_classic (creme, vermelho/preto), hd_neon (preto com azul neon), hd_4color (cada naipe uma cor).
Uso: python tools/gerar_cartas.py
"""
import math
import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = os.path.join(os.path.dirname(__file__), "..", "poker", "assets", "cards")
W, H = 512, 716
S = 2                      # desenha em 2x e reduz (bordas lisas)
RANKS = "23456789TJQKA"
SUITS = "cdhs"
FONT_BOLD = "C:/Windows/Fonts/georgiab.ttf"
FONT_TITLE = "C:/Windows/Fonts/georgiaz.ttf"

SKINS = {
    "hd_classic": {"bg": (250, 246, 236), "edge": (205, 196, 178), "ink": {"c": (24, 24, 28), "s": (24, 24, 28), "h": (200, 24, 40), "d": (200, 24, 40)},
                   "trim": (190, 150, 60), "panel": (244, 236, 214)},
    "hd_neon": {"bg": (14, 15, 20), "edge": (40, 140, 255), "ink": {"c": (235, 240, 255), "s": (235, 240, 255), "h": (40, 170, 255), "d": (40, 170, 255)},
                "trim": (40, 140, 255), "panel": (22, 26, 36), "glow": True},
    "hd_4color": {"bg": (250, 248, 242), "edge": (205, 200, 188), "ink": {"c": (20, 140, 60), "s": (24, 24, 28), "h": (210, 30, 45), "d": (25, 90, 210)},
                  "trim": (170, 140, 80), "panel": (242, 238, 226)},
}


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
        stem = [(cx, cy + size * 0.12), (cx - size * 0.2, cy + size * 0.5), (cx + size * 0.2, cy + size * 0.5)]
        return [pts, stem]
    # paus: três círculos + haste
    r = size * 0.24
    polys = []
    for ox, oy in [(0, -0.26), (-0.27, 0.07), (0.27, 0.07)]:
        polys.append([(cx + ox * size + r * math.cos(a), cy + oy * size + r * math.sin(a)) for a in [k * math.pi / 30 for k in range(60)]])
    polys.append([(cx - size * 0.07, cy), (cx + size * 0.07, cy), (cx + size * 0.2, cy + size * 0.5), (cx - size * 0.2, cy + size * 0.5)])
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
    font = ImageFont.truetype(FONT_BOLD, (66 if label != "10" else 56) * S)
    bb = d.textbbox((0, 0), label, font=font)
    d.text(((110 * S - (bb[2] - bb[0])) / 2 - bb[0], 6 * S - bb[1]), label, font=font, fill=color)
    draw_suit(d, suit, 55 * S, 120 * S, 52 * S, color)
    img.alpha_composite(tile, (16 * S, 18 * S))
    img.alpha_composite(tile.rotate(180), (W * S - 16 * S - 110 * S, H * S - 18 * S - 190 * S))


def pips(img, rank, suit, sk):
    n = int(rank) if rank != "T" else 10
    d = ImageDraw.Draw(img)
    x0, x1 = 160 * S, (W - 160) * S
    y0, y1 = 150 * S, (H - 150) * S
    size = 92 * S if n <= 3 else 84 * S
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
    trim = sk["trim"]
    d.ellipse((cx - 175 * S, cy - 175 * S, cx + 175 * S, cy + 175 * S), outline=trim, width=4 * S)
    d.ellipse((cx - 160 * S, cy - 160 * S, cx + 160 * S, cy + 160 * S), outline=trim, width=2 * S)
    for k in range(16):   # raios decorativos
        a = k * math.pi / 8
        d.line((cx + math.cos(a) * 160 * S, cy + math.sin(a) * 160 * S, cx + math.cos(a) * 175 * S, cy + math.sin(a) * 175 * S), fill=trim, width=3 * S)
    draw_suit(d, suit, cx, cy, 230 * S, sk["ink"][suit])


def royal_half(rank, suit, sk, w, h):
    """Metade de uma figura (J/Q/K): busto geométrico original. Espelhada depois (carta de duas cabeças)."""
    t = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(t)
    ink = sk["ink"][suit]
    trim = sk["trim"]
    dark = sk["ink"]["s"] if suit in "hd" else sk["ink"]["h"]
    skin = (240, 205, 170) if "glow" not in sk else (60, 70, 95)
    cx = w / 2
    # manto
    d.polygon([(cx - w * 0.42, h), (cx + w * 0.42, h), (cx + w * 0.3, h * 0.62), (cx - w * 0.3, h * 0.62)], fill=ink)
    d.polygon([(cx - w * 0.1, h), (cx + w * 0.1, h), (cx, h * 0.64)], fill=trim)
    for k in range(5):   # botões / bordado
        y = h * (0.7 + k * 0.06)
        d.ellipse((cx - 6 * S, y - 6 * S, cx + 6 * S, y + 6 * S), fill=sk["bg"])
    # gola
    d.polygon([(cx - w * 0.3, h * 0.62), (cx + w * 0.3, h * 0.62), (cx + w * 0.18, h * 0.55), (cx - w * 0.18, h * 0.55)], fill=trim)
    # cabeça
    hr = w * 0.15
    hy = h * 0.42
    d.ellipse((cx - hr, hy - hr * 1.1, cx + hr, hy + hr * 1.1), fill=skin, outline=dark, width=3 * S)
    d.ellipse((cx - hr * 0.45 - 6 * S, hy - 8 * S, cx - hr * 0.45 + 6 * S, hy + 4 * S), fill=dark)
    d.ellipse((cx + hr * 0.45 - 6 * S, hy - 8 * S, cx + hr * 0.45 + 6 * S, hy + 4 * S), fill=dark)
    d.arc((cx - hr * 0.4, hy, cx + hr * 0.4, hy + hr * 0.6), 20, 160, fill=dark, width=3 * S)
    top = hy - hr * 1.1
    if rank == "K":   # coroa com pontas e barba
        d.polygon([(cx - hr * 1.1, top + 8 * S), (cx + hr * 1.1, top + 8 * S), (cx + hr * 1.2, top - hr * 0.9), (cx + hr * 0.6, top - hr * 0.35),
                   (cx, top - hr * 1.1), (cx - hr * 0.6, top - hr * 0.35), (cx - hr * 1.2, top - hr * 0.9)], fill=trim, outline=dark)
        d.polygon([(cx - hr * 0.8, hy + hr * 0.5), (cx + hr * 0.8, hy + hr * 0.5), (cx, hy + hr * 1.6)], fill=dark)
    elif rank == "Q":   # tiara e cabelos longos
        d.ellipse((cx - hr * 1.25, top - hr * 0.1, cx + hr * 1.25, hy + hr * 1.3), outline=dark, width=10 * S)
        d.polygon([(cx - hr * 0.8, top + 6 * S), (cx + hr * 0.8, top + 6 * S), (cx + hr * 0.5, top - hr * 0.5), (cx, top - hr * 0.2), (cx - hr * 0.5, top - hr * 0.5)], fill=trim, outline=dark)
        d.ellipse((cx - 9 * S, top - hr * 0.35 - 9 * S, cx + 9 * S, top - hr * 0.35 + 9 * S), fill=ink)
    else:               # valete: chapéu com pena
        d.polygon([(cx - hr * 1.3, top + hr * 0.2), (cx + hr * 1.3, top + hr * 0.2), (cx + hr * 0.9, top - hr * 0.5), (cx - hr * 0.9, top - hr * 0.5)], fill=ink, outline=dark)
        d.polygon([(cx + hr * 0.6, top - hr * 0.4), (cx + hr * 1.8, top - hr * 1.5), (cx + hr * 1.0, top - hr * 0.3)], fill=trim)
    # naipe no ombro
    draw_suit(d, suit, cx - w * 0.3, h * 0.5, 50 * S, ink)
    return t


def figure(img, rank, suit, sk):
    d = ImageDraw.Draw(img)
    x0, y0, x1, y1 = 112 * S, 96 * S, (W - 112) * S, (H - 96) * S
    rounded(d, (x0, y0, x1, y1), 16 * S, fill=sk["panel"], outline=sk["trim"], width=4 * S)
    w, h = x1 - x0 - 16 * S, (y1 - y0) // 2 - 8 * S
    half = royal_half(rank, suit, sk, int(w), int(h))
    img.alpha_composite(half, (x0 + 8 * S, y0 + 8 * S))
    img.alpha_composite(half.rotate(180), (x0 + 8 * S, y0 + 8 * S + int(h)))
    d.line((x0 + 20 * S, (y0 + y1) / 2, x1 - 20 * S, (y0 + y1) / 2), fill=sk["trim"], width=3 * S)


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


def main():
    for name, sk in SKINS.items():
        folder = os.path.join(ROOT, name)
        os.makedirs(folder, exist_ok=True)
        for r in RANKS:
            for s in SUITS:
                make_face(r + s, sk).save(os.path.join(folder, r + s + ".png"), optimize=True)
        print("ok", name)
    backs = os.path.join(ROOT, "backs_hd")
    os.makedirs(backs, exist_ok=True)
    make_back((150, 20, 30), (250, 230, 200), (248, 244, 236)).save(os.path.join(backs, "red.png"))
    make_back((20, 40, 110), (230, 236, 250), (248, 244, 236)).save(os.path.join(backs, "blue.png"))
    make_back((12, 14, 20), (40, 150, 255), (12, 14, 20)).save(os.path.join(backs, "neon.png"))
    print("ok versos")


if __name__ == "__main__":
    main()
