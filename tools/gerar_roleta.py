"""Pano de apostas da roleta (fundo transparente: a cor do feltro é a que o jogador escolheu nas Opções).
Uso: python tools/gerar_roleta.py  →  poker/assets/sala/pano_roleta.png
Medidas em casas: 14 colunas (0, 12 de números, 2:1) x 3 linhas + dúzias + apostas de fora (0,8 casa cada)."""
import os
from PIL import Image, ImageDraw, ImageFont

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "poker", "assets", "sala", "pano_roleta.png")
C, S = 128, 2          # pixels por casa (final) e reforço para suavizar
c = C * S
COLS, ROWS = 14, 4.6
W, H = int(COLS * c), int(ROWS * c)
PAD = 8 * S
REDS = {1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36}
RED, BLACK, GREEN, INK = (178, 22, 26, 255), (18, 18, 21, 255), (20, 120, 52, 255), (244, 236, 214, 255)
im = Image.new("RGBA", (W + 2 * PAD, H + 2 * PAD), (244, 236, 214, 0))
d = ImageDraw.Draw(im)
LW = 4 * S
big = ImageFont.truetype("C:/Windows/Fonts/timesbd.ttf", int(c * 0.54))
med = ImageFont.truetype("C:/Windows/Fonts/timesbd.ttf", int(c * 0.38))


def rect(x0, y0, x1, y1, fill=None):
    d.rectangle([PAD + x0 * c, PAD + y0 * c, PAD + x1 * c, PAD + y1 * c], outline=INK, width=LW, fill=fill)


def text(x, y, t, f=big, rot=0):
    if rot:
        t2 = Image.new("RGBA", (c * 3, c), (244, 236, 214, 0))
        ImageDraw.Draw(t2).text((c * 1.5, c / 2), t, font=f, fill=INK, anchor="mm")
        t2 = t2.rotate(rot, expand=True)
        im.alpha_composite(t2, (int(PAD + x * c - t2.width / 2), int(PAD + y * c - t2.height / 2)))
    else:
        d.text((PAD + x * c, PAD + y * c), t, font=f, fill=INK, anchor="mm")


# zero com a ponta arredondada
d.rounded_rectangle([PAD, PAD, PAD + 1.6 * c, PAD + 3 * c], radius=int(c * 0.8), fill=GREEN, outline=INK, width=LW)
d.rectangle([PAD + c, PAD - LW, PAD + 1.7 * c, PAD + 3 * c + LW], fill=(244, 236, 214, 0))
d.rectangle([PAD + 0.7 * c, PAD + LW, PAD + c, PAD + 3 * c - LW], fill=GREEN)
d.line([PAD + 0.8 * c, PAD + LW / 2, PAD + c, PAD + LW / 2], fill=INK, width=LW)
text(0.52, 1.5, "0")
for n in range(1, 37):
    x, y = 1 + (n - 1) // 3, 2 - (n - 1) % 3
    rect(x, y, x + 1, y + 1)
    q = c * 0.09
    d.ellipse([PAD + x * c + q, PAD + y * c + q * 0.8, PAD + (x + 1) * c - q, PAD + (y + 1) * c - q * 0.8], fill=RED if n in REDS else BLACK)
    text(x + 0.5, y + 0.49, str(n))
for y in range(3):
    rect(13, y, 14, y + 1)
    text(13.5, y + 0.5, "2:1", med)
for k, t in enumerate(["1ª DÚZIA", "2ª DÚZIA", "3ª DÚZIA"]):
    rect(1 + k * 4, 3, 5 + k * 4, 3.8)
    text(3 + k * 4, 3.4, t, med)
for k, t in enumerate(["1-18", "PAR", "", "", "ÍMPAR", "19-36"]):
    x = 1 + k * 2
    rect(x, 3.8, x + 2, 4.6)
    if t:
        text(x + 1, 4.2, t, med)
    else:
        cx, cy = PAD + (x + 1) * c, PAD + 4.2 * c
        d.polygon([(cx - c * 0.72, cy), (cx, cy - c * 0.3), (cx + c * 0.72, cy), (cx, cy + c * 0.3)], fill=RED if k == 2 else BLACK, outline=INK, width=2 * S)
im = im.resize((im.width // S, im.height // S), Image.LANCZOS)
im.save(OUT, optimize=True)
print(im.size)
