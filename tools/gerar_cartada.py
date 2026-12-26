"""Desenha as cartas da Cartada Maluca (arte própria, por código): 4 cores vivas, número grande numa
faixa inclinada, índice nos cantos e ícones para as especiais (sem letras para decifrar).

Saída: poker/assets/cards/cartada/<código>.png (300x450) e verso.png. O "+" do código vira "P" no nome.
Uso: python tools/gerar_cartada.py
"""
import math
import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "poker", "assets", "cards", "cartada")
os.makedirs(OUT, exist_ok=True)
S = 3
W, H = 300 * S, 450 * S
FONT = "C:/Windows/Fonts/ariblk.ttf"
WHITE = (255, 253, 247)
INK = (22, 18, 24)
COL = {"r": (222, 38, 42), "y": (250, 190, 10), "g": (40, 160, 70), "b": (22, 100, 205)}
DARK = {k: tuple(int(c * 0.72) for c in v) for k, v in COL.items()}
ORDER = ["r", "y", "b", "g"]


def base(fill, dark):
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([0, 0, W - 1, H - 1], 34 * S, fill=(205, 200, 190))
    d.rounded_rectangle([2 * S, 2 * S, W - 2 * S, H - 2 * S], 33 * S, fill=WHITE)
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).rounded_rectangle([17 * S, 17 * S, W - 17 * S, H - 17 * S], 22 * S, fill=255)
    panel = Image.new("RGBA", (W, H), fill)
    pd = ImageDraw.Draw(panel)
    for i in range(H):   # degradê leve de cima para baixo
        t = i / H
        pd.line([(0, i), (W, i)], fill=tuple(int(fill[k] * (1 - t * 0.35) + dark[k] * t * 0.35) for k in range(3)))
    im.paste(panel, (0, 0), m)
    return im, m


def band(im, clip, colors):
    """Losango arredondado inclinado no meio da carta (a nossa marca), branco ou com as 4 cores."""
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    cx, cy = W / 2, H / 2
    rw, rh = 98 * S, 158 * S
    d.rounded_rectangle([cx - rw, cy - rh, cx + rw, cy + rh], 74 * S, fill=WHITE)
    if colors:
        inner = Image.new("L", (W, H), 0)
        ImageDraw.Draw(inner).rounded_rectangle([cx - rw + 9 * S, cy - rh + 9 * S, cx + rw - 9 * S, cy + rh - 9 * S], 66 * S, fill=255)
        quad = Image.new("RGBA", (W, H))
        q = ImageDraw.Draw(quad)
        for k, c in enumerate(ORDER):
            x0, y0 = (0, W / 2)[k % 2], (0, H / 2)[k // 2]
            q.rectangle([x0, y0, x0 + W / 2, y0 + H / 2], fill=COL[c])
        layer.paste(quad, (0, 0), inner)
    sheared = layer.transform((W, H), Image.AFFINE, (1, 0.34, -0.34 * cy, 0, 1, 0), Image.BICUBIC)
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sh.paste((0, 0, 0, 90), (5 * S, 7 * S), sheared.getchannel("A"))
    im.alpha_composite(sh.filter(ImageFilter.GaussianBlur(5 * S)))
    im.alpha_composite(sheared)


def text(im, s, size, cx, cy, fill, stroke, sw, shadow=0, slant=0.16):
    f = ImageFont.truetype(FONT, int(size * S))
    layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    if shadow:
        d.text((cx + shadow * S, cy + shadow * S), s, font=f, fill=INK, anchor="mm", stroke_width=int(sw * S), stroke_fill=INK)
    d.text((cx, cy), s, font=f, fill=fill, anchor="mm", stroke_width=int(sw * S), stroke_fill=stroke)
    im.alpha_composite(layer.transform(im.size, Image.AFFINE, (1, slant, -slant * cy, 0, 1, 0), Image.BICUBIC))


def pula(size, color, line=INK):
    n = int(size * S)
    im = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    def ring(w, c, pad):
        d.ellipse([pad, pad, n - pad, n - pad], outline=c, width=int(w))
        r = n / 2 - pad - w / 2
        a = math.radians(45)
        d.line([(n / 2 - r * math.cos(a), n / 2 + r * math.sin(a)), (n / 2 + r * math.cos(a), n / 2 - r * math.sin(a))], fill=c, width=int(w))
    ring(n * 0.2, line, 0)
    ring(n * 0.2 - 8 * S * size / 130, color, 4 * S * size / 130)
    return im


def volta(size, color, line=INK):
    n = int(size * S)
    im = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    def arrow(flip):
        pts = [(0.16, 0.44), (0.16, 0.30), (0.30, 0.17), (0.56, 0.17), (0.56, 0.02), (0.90, 0.28), (0.56, 0.54), (0.56, 0.38), (0.38, 0.38), (0.32, 0.44)]
        if flip:
            pts = [(1 - x, 1 - y) for x, y in pts]
        return [(x * n, y * n) for x, y in pts]
    d = ImageDraw.Draw(im)
    for f in (False, True):
        p = arrow(f)
        d.line(p + [p[0], p[1]], fill=line, width=int(n * 0.07), joint="curve")
        d.polygon(p, fill=color)
    return im


def cartinhas(size, cols, line=INK):
    n = int(size * S)
    im = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    k = len(cols)
    cw, ch = n * (0.42 if k == 2 else 0.36), n * (0.6 if k == 2 else 0.5)
    spots = [(0.36, 0.60), (0.64, 0.40)] if k == 2 else [(0.24, 0.64), (0.42, 0.36), (0.58, 0.66), (0.76, 0.38)]
    for c, (px, py) in zip(cols, spots):
        one = Image.new("RGBA", (n, n), (0, 0, 0, 0))
        d = ImageDraw.Draw(one)
        x0, y0 = px * n - cw / 2, py * n - ch / 2
        d.rounded_rectangle([x0, y0, x0 + cw, y0 + ch], n * 0.06, fill=line)
        e = n * 0.022
        d.rounded_rectangle([x0 + e, y0 + e, x0 + cw - e, y0 + ch - e], n * 0.045, fill=WHITE)
        e = n * 0.055
        d.rounded_rectangle([x0 + e, y0 + e, x0 + cw - e, y0 + ch - e], n * 0.03, fill=c)
        im.alpha_composite(one.rotate(-12, center=(px * n, py * n), resample=Image.BICUBIC))
    return im


def roda(size):
    n = int(size * S)
    im = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse([0, 0, n - 1, n - 1], fill=WHITE)
    e = n * 0.1
    for k, c in enumerate(["y", "g", "b", "r"]):
        d.pieslice([e, e, n - e, n - e], -90 + k * 90, k * 90, fill=COL[c])
    return im


def center(im, icon, cx, cy):
    im.alpha_composite(icon, (int(cx - icon.width / 2), int(cy - icon.height / 2)))


def corners(im, draw):
    """Desenha o índice no canto de cima e repete de cabeça para baixo no outro canto."""
    layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
    draw(layer, 57 * S, 62 * S)
    im.alpha_composite(layer)
    im.alpha_composite(layer.rotate(180))


def save(im, name):
    im.resize((W // S, H // S), Image.LANCZOS).save(os.path.join(OUT, name + ".png"), optimize=True)


for c in COL:
    for v in list("0123456789") + ["S", "V", "+"]:
        im, m = base(COL[c], DARK[c])
        band(im, m, False)
        cx, cy = W / 2, H / 2
        if v.isdigit():
            text(im, v, 205, cx, cy - 12 * S, COL[c], INK, 5, shadow=7)
            if v in "69":   # risquinho para não confundir 6 com 9
                ImageDraw.Draw(im).rounded_rectangle([cx - 44 * S, cy + 98 * S, cx + 44 * S, cy + 109 * S], 5 * S, fill=INK)
            corners(im, lambda l, x, y: text(l, v, 56, x, y - 3 * S, WHITE, INK, 2.5, shadow=2))
        elif v == "S":
            center(im, pula(170, COL[c]), cx, cy)
            corners(im, lambda l, x, y: center(l, pula(50, WHITE), x, y))
        elif v == "V":
            center(im, volta(200, COL[c]), cx, cy)
            corners(im, lambda l, x, y: center(l, volta(58, WHITE), x, y))
        else:
            center(im, cartinhas(215, [COL[c]] * 2), cx, cy)
            corners(im, lambda l, x, y: text(l, "+2", 46, x + 8 * S, y - 3 * S, WHITE, INK, 2.5, shadow=2))
        save(im, c + ("P" if v == "+" else v))

BLACK, BLACK2 = (30, 26, 34), (10, 8, 14)
im, m = base(BLACK, BLACK2)
band(im, m, True)
corners(im, lambda l, x, y: center(l, roda(52), x, y))
save(im, "wC")
im, m = base(BLACK, BLACK2)
band(im, m, False)
center(im, cartinhas(230, [COL[c] for c in ["g", "b", "r", "y"]]), W / 2, H / 2)
corners(im, lambda l, x, y: text(l, "+4", 46, x + 8 * S, y - 3 * S, WHITE, INK, 2.5, shadow=2))
save(im, "w4")
im, m = base(BLACK, BLACK2)   # verso
band(im, m, True)
t = Image.new("RGBA", (W, H), (0, 0, 0, 0))
text(t, "CARTADA", 45, W / 2, H / 2 - 24 * S, WHITE, INK, 4, shadow=4)
text(t, "MALUCA", 45, W / 2, H / 2 + 28 * S, (255, 205, 40), INK, 4, shadow=4)
im.alpha_composite(t.rotate(16, resample=Image.BICUBIC))
save(im, "verso")

names = ["r7", "y6", "g3", "b0", "rS", "yV", "gP", "b9", "wC", "w4", "verso", "bS"]
sheet = Image.new("RGB", (6 * 310, 2 * 460), (25, 60, 40))
for i, nme in enumerate(names):
    c = Image.open(os.path.join(OUT, nme + ".png"))
    sheet.paste(c, (5 + (i % 6) * 310, 5 + (i // 6) * 460), c)
sheet.save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "prints", "cartada_cartas.png"))
print(len(os.listdir(OUT)), "arquivos")
