"""Monta o ícone do jogo: o porco de cartola, quatro ases em leque e uma ficha, no feltro vermelho.
Antes: tests/icone_shot.tscn -- <pasta>/ic_porco.png porco   e   ... <pasta>/ic_cartas.png cartas
Uso: python tools/gerar_icone.py <pasta>   ->  poker/icone.png e poker/icone.ico"""
import math, sys
from PIL import Image, ImageDraw, ImageFilter
P = sys.argv[1].rstrip('/\\') + '/'
N = 1024
img = Image.new('RGBA', (N, N), (0, 0, 0, 0))
# fundo com brilho no meio e raios
g = Image.new('RGB', (N, N))
px = g.load()
for y in range(N):
    for x in range(N):
        d = math.hypot(x - N / 2, y - N * .46) / (N * .72)
        r = 1 if int((math.atan2(y - N * .46, x - N / 2) + math.pi) / (math.pi / 9)) % 2 else .88
        f = max(0, 1 - d) * r
        px[x, y] = (int(70 + 175 * f), int(6 + 42 * f), int(18 + 34 * f))
mask = Image.new('L', (N, N), 0)
ImageDraw.Draw(mask).rounded_rectangle((16, 16, N - 16, N - 16), 210, fill=255)
img.paste(g, (0, 0), mask)
ImageDraw.Draw(img).rounded_rectangle((30, 30, N - 30, N - 30), 196, outline=(255, 199, 76, 255), width=30)


def corta(nome, lado, giro=0):
    i = Image.open(P + nome).convert('RGBA')
    i = i.crop(i.getbbox())
    i = i.resize((lado, int(i.height * lado / i.width)), Image.LANCZOS)
    return i.rotate(giro, expand=True, resample=Image.BICUBIC) if giro else i


def cola(i, cx, cy, borda, cor=(40, 8, 14, 255)):
    a = Image.new('L', (N, N), 0)
    a.paste(i.getchannel('A'), (int(cx - i.width / 2), int(cy - i.height / 2)))
    gordo = a.filter(ImageFilter.GaussianBlur(borda / 2)).point(lambda v: 255 if v > 18 else 0).filter(ImageFilter.GaussianBlur(1.5))
    som = Image.new('RGBA', (N, N), (0, 0, 0, 0))
    som.paste((0, 0, 0, 150), (0, 14), gordo.filter(ImageFilter.GaussianBlur(14)))
    som.putalpha(Image.composite(som.getchannel('A'), Image.new('L', (N, N), 0), mask))
    img.alpha_composite(som)
    c = Image.new('RGBA', (N, N), (0, 0, 0, 0))
    c.paste(cor, (0, 0), gordo)
    c.alpha_composite(i, (max(0, int(cx - i.width / 2)), max(0, int(cy - i.height / 2))))
    img.alpha_composite(c)


cola(corta('ic_cartas.png', 860), N / 2, 372, 14)
porco = Image.open(P + 'ic_porco.png').convert('RGBA')
corte = porco.crop((0, 0, 1024, 790))          # só cabeça e ombros
corte = corte.crop(corte.getbbox())
k = 660 / corte.width
corte = corte.resize((660, int(corte.height * k)), Image.LANCZOS)
cola(corte, N / 2 - 10, N - 44 - corte.height / 2, 16)
# ficha
f = Image.new('RGBA', (300, 300), (0, 0, 0, 0))
d = ImageDraw.Draw(f)
d.ellipse((4, 4, 296, 296), fill=(34, 96, 200, 255))
for a in range(0, 360, 60):
    d.pieslice((4, 4, 296, 296), a - 13, a + 13, fill=(250, 246, 235, 255))
d.ellipse((46, 46, 254, 254), fill=(250, 246, 235, 255))
d.ellipse((60, 60, 240, 240), fill=(34, 96, 200, 255))
d.polygon([(150, 88), (205, 150), (150, 212), (95, 150)], fill=(255, 199, 76, 255))
cola(f.resize((250, 250), Image.LANCZOS), 810, 806, 12)
# moldura por cima do que encostou na borda
ImageDraw.Draw(img).rounded_rectangle((30, 30, N - 30, N - 30), 196, outline=(255, 199, 76, 255), width=30)
img.putalpha(Image.composite(img.getchannel('A'), Image.new('L', (N, N), 0), mask))
img.resize((512, 512), Image.LANCZOS).save('poker/icone.png')
img.save('poker/icone.ico', sizes=[(s, s) for s in (16, 24, 32, 48, 64, 128, 256)])
