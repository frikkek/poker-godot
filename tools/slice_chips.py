"""Recorta as fichas da referência do usuário (fichas_valores_5_a_200.webp) em PNGs redondos.

Uso: python tools/slice_chips.py
Gera poker/assets/chips/<valor>.png (fundo transparente fora do círculo).
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "referencias" / "fichas_valores_5_a_200.webp"
OUT = ROOT / "poker" / "assets" / "chips"
SIZE = 256

# Ordem na imagem: em cima 20, 50, 5; embaixo 200, 100, 10.
LAYOUT = [[20, 50, 5], [200, 100, 10]]
FIXED = {50: (1002, 500, 288), 100: (995, 1237, 288)}


def main():
    img = Image.open(SRC).convert("RGB")
    w, h = img.size
    a = np.asarray(img).astype(int)
    # fundo é branco/cinza-claro: ficha = pixels mais escuros ou saturados
    sat = a.max(axis=2) - a.min(axis=2)
    mask = (a.mean(axis=2) < 200) | (sat > 40)
    OUT.mkdir(parents=True, exist_ok=True)
    sheet = Image.new("RGBA", (SIZE * 3, SIZE * 2), (30, 30, 30, 255))
    # as fichas ocupam ~5% a 75% da altura; divide em 2 linhas x 3 colunas
    top, bottom = int(h * 0.05), int(h * 0.76)
    for r, row in enumerate(LAYOUT):
        y0 = top + (bottom - top) * r // 2
        y1 = top + (bottom - top) * (r + 1) // 2
        for c, value in enumerate(row):
            x0, x1 = w * c // 3, w * (c + 1) // 3
            m = mask[y0:y1, x0:x1]
            ys, xs = np.nonzero(m)
            # caixa da ficha = região grande do miolo (ignora pequenos logos)
            cy, cx = np.median(ys), np.median(xs)
            rad = 0.5 * (np.percentile(xs, 99) - np.percentile(xs, 1))
            box = (int(x0 + cx - rad), int(y0 + cy - rad), int(x0 + cx + rad), int(y0 + cy + rad))
            if value in FIXED:   # a sombra branca atrapalha a detecção destas: centro medido à mão
                fx, fy, fr = FIXED[value]
                box = (fx - fr, fy - fr, fx + fr, fy + fr)
            chip = img.crop(box).resize((SIZE, SIZE), Image.LANCZOS).convert("RGBA")
            circle = Image.new("L", (SIZE, SIZE), 0)
            ImageDraw.Draw(circle).ellipse((2, 2, SIZE - 3, SIZE - 3), fill=255)
            chip.putalpha(circle)
            chip.save(OUT / f"{value}.png")
            sheet.paste(chip, (c * SIZE, r * SIZE), chip)
            print(value, box)
    (ROOT / "prints").mkdir(exist_ok=True)
    sheet.save(ROOT / "prints" / "contato_fichas.png")


if __name__ == "__main__":
    main()
