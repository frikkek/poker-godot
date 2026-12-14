"""Recorta as cartas das imagens de referência do usuário em arquivos separados para o Godot.

Uso: python tools/slice_cards.py
Gera:
  poker/assets/cards/classic/<código>.png  (ex.: As.png = Ás de espadas, Th.png = 10 de copas)
  poker/assets/cards/backs/red.png e blue.png
  prints/contato_cartas.png (folha de conferência)
"""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
REF = ROOT / "referencias"
OUT = ROOT / "poker" / "assets" / "cards"
SIZE = (360, 504)   # tamanho final de cada carta (proporção 5:7)

# Grade da folha "cartas_estilo_classico_ilustrado.webp" (1480x1480), medida na imagem.
# Uma faixa por naipe, de cima para baixo: copas, paus, ouros, espadas.
SUITS = ["h", "c", "d", "s"]
BAND = 358                       # altura de cada faixa
BIG_COLS = [(37, 255), (278, 497), (519, 739), (761, 980)]           # A K Q J
BIG_ROW = (33, 372)
SMALL_TOP_COLS = [(1005, 1112), (1121, 1228), (1237, 1342), (1353, 1460)]   # 10 9 8 7
SMALL_TOP_ROW = (43, 205)
SMALL_BOT_COLS = [(1007, 1089), (1098, 1180), (1192, 1274), (1285, 1366), (1378, 1460)]  # 6 5 4 3 2
SMALL_BOT_ROW = (222, 345)
BAND_SMALL = 365


def crop(img, x0, x1, y0, y1, inset=2):
    return img.crop((x0 + inset, y0 + inset, x1 - inset, y1 - inset)).resize(SIZE, Image.LANCZOS)


def classic_faces():
    img = Image.open(REF / "cartas_estilo_classico_ilustrado.webp").convert("RGB")
    out = OUT / "classic"
    out.mkdir(parents=True, exist_ok=True)
    cards = {}
    for b, suit in enumerate(SUITS):
        for rank, (x0, x1) in zip("AKQJ", BIG_COLS):
            cards[rank + suit] = crop(img, x0, x1, BIG_ROW[0] + BAND * b, BIG_ROW[1] + BAND * b)
        for rank, (x0, x1) in zip("T987", SMALL_TOP_COLS):
            cards[rank + suit] = crop(img, x0, x1, SMALL_TOP_ROW[0] + BAND_SMALL * b, SMALL_TOP_ROW[1] + BAND_SMALL * b)
        for rank, (x0, x1) in zip("65432", SMALL_BOT_COLS):
            cards[rank + suit] = crop(img, x0, x1, SMALL_BOT_ROW[0] + BAND_SMALL * b, SMALL_BOT_ROW[1] + BAND_SMALL * b)
    for code, im in cards.items():
        im.save(out / f"{code}.png")
    print(f"frentes salvas: {len(cards)}")
    return cards


def backs():
    """Versos vermelho e azul da referência floral (sem marca d'água)."""
    img = Image.open(REF / "verso_floral_vermelho_azul.png").convert("RGB")
    w, h = img.size
    # dois cartões lado a lado sobre fundo cinza-escuro: acha as colunas/linhas claras (borda branca)
    px = img.load()
    def is_card(x, y):
        r, g, b = px[x, y]
        return abs(r - g) > 40 or abs(g - b) > 40 or (r > 200 and g > 200 and b > 200)
    cols = [x for x in range(w) if sum(is_card(x, y) for y in range(0, h, 4)) > h // 8]
    rows = [y for y in range(h) if sum(is_card(x, y) for x in range(0, w, 4)) > w // 8]
    # separa as duas cartas pela maior lacuna entre colunas
    gaps = [(cols[i + 1] - cols[i], i) for i in range(len(cols) - 1)]
    _, gi = max(gaps)
    left = (cols[0], cols[gi] + 1)
    right = (cols[gi + 1], cols[-1] + 1)
    y0, y1 = rows[0], rows[-1] + 1
    out = OUT / "backs"
    out.mkdir(parents=True, exist_ok=True)
    red = img.crop((left[0], y0, left[1], y1)).resize(SIZE, Image.LANCZOS)
    blue = img.crop((right[0], y0, right[1], y1)).resize(SIZE, Image.LANCZOS)
    red.save(out / "red.png")
    blue.save(out / "blue.png")
    print("versos salvos: red.png, blue.png")
    return [red, blue]


def contact_sheet(cards, bk):
    order = [r + s for s in SUITS for r in "AKQJT98765432"]
    tw, th = 120, 168
    sheet = Image.new("RGB", (tw * 13, th * 4 + th), (20, 20, 20))
    for i, code in enumerate(order):
        sheet.paste(cards[code].resize((tw, th)), ((i % 13) * tw, (i // 13) * th))
    for i, im in enumerate(bk):
        sheet.paste(im.resize((tw, th)), (i * tw, th * 4))
    (ROOT / "prints").mkdir(exist_ok=True)
    sheet.save(ROOT / "prints" / "contato_cartas.png")


if __name__ == "__main__":
    c = classic_faces()
    b = backs()
    contact_sheet(c, b)
