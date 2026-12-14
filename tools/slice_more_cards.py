"""Recorta as outras folhas de cartas do usuário em skins.

Uso: python tools/slice_more_cards.py
Gera poker/assets/cards/<skin>/<código>.png e prints/contato_<skin>.png
"""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
REF = ROOT / "referencias"
OUT = ROOT / "poker" / "assets" / "cards"
SIZE = (360, 504)
ORDER = "A23456789TJQK"


def save_sheet(skin, cards):
    tw, th = 90, 126
    sheet = Image.new("RGB", (tw * 13, th * 4), (20, 20, 20))
    for r, s in enumerate("hcds"):
        for c, rank in enumerate(ORDER):
            im = cards.get(rank + s)
            if im:
                sheet.paste(im.resize((tw, th)), (c * tw, r * th))
    sheet.save(ROOT / "prints" / f"contato_{skin}.png")


def write(skin, cards):
    d = OUT / skin
    d.mkdir(parents=True, exist_ok=True)
    for code, im in cards.items():
        im.save(d / f"{code}.png")
    save_sheet(skin, cards)
    print(skin, len(cards))


def padrao():
    """cartas_estilo_padrao.webp: 4 linhas (paus, espadas, copas, ouros), 13 cartas A..K cada."""
    img = Image.open(REF / "cartas_estilo_padrao.webp").convert("RGB")
    rows = [(47, 232), (250, 434), (452, 637), (658, 844)]
    x0, step, w = 30, 108.4, 105
    cards = {}
    for (y0, y1), suit in zip(rows, "cshd"):
        for k, rank in enumerate(ORDER):
            x = int(x0 + k * step)
            cards[rank + suit] = img.crop((x, y0, x + w, y1)).resize(SIZE, Image.LANCZOS)
    write("padrao", cards)


def cartoon():
    """cartas_estilo_cartoon_coringas.png: 4 quadros 5x3 (copas, ouros / paus, espadas)."""
    img = Image.open(REF / "cartas_estilo_cartoon_coringas.png").convert("RGB")
    left_x = [20, 90, 159, 229, 298]
    right_x = [388, 458, 527, 597, 666]
    top_y = [70, 157, 243]
    bot_y = [343, 428, 512]
    w, h = 54, 75
    grid = [("h", left_x, top_y), ("d", right_x, top_y), ("c", left_x, bot_y), ("s", right_x, bot_y)]
    ranks = ["A2345", "6789T", "JQK"]
    cards = {}
    for suit, xs, ys in grid:
        for row, rr in enumerate(ranks):
            for col, rank in enumerate(rr):
                x, y = xs[col], ys[row]
                cards[rank + suit] = img.crop((x, y, x + w, y + h)).resize(SIZE, Image.LANCZOS)
    write("cartoon", cards)


if __name__ == "__main__":
    (ROOT / "prints").mkdir(exist_ok=True)
    padrao()
    cartoon()
