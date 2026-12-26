"""Texturas das 15 bolas de sinuca (512x256, enroladas na esfera): cor, faixa e número dos dois lados.
Uso: python tools/gerar_bolas.py  →  poker/assets/bolas/1.png ... 15.png"""
import os
from PIL import Image, ImageDraw, ImageFont
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "poker", "assets", "bolas")
os.makedirs(OUT, exist_ok=True)
COL = [(245, 190, 20), (25, 60, 190), (215, 30, 30), (90, 35, 140), (240, 110, 20), (15, 120, 60), (125, 20, 35), (18, 18, 20)]
W, H, S = 512, 256, 3
f = ImageFont.truetype("C:/Windows/Fonts/ariblk.ttf", 44 * S)
for b in range(1, 16):
    c = COL[(b - 1) % 8]
    im = Image.new("RGB", (W * S, H * S), (248, 244, 232) if b > 8 else c)
    d = ImageDraw.Draw(im)
    if b > 8:
        d.rectangle([0, 66 * S, W * S, 190 * S], fill=c)
    for u in (0.25, 0.75):
        x, y, r = W * S * u, H * S / 2, 40 * S
        d.ellipse([x - r, y - r, x + r, y + r], fill=(250, 247, 238))
        d.text((x, y - 2 * S), str(b), font=f, fill=(20, 18, 20), anchor="mm")
        if b in (6, 9):
            d.rectangle([x - 13 * S, y + 22 * S, x + 13 * S, y + 26 * S], fill=(20, 18, 20))
    im.resize((W, H), Image.LANCZOS).save(os.path.join(OUT, "%d.png" % b), optimize=True)
