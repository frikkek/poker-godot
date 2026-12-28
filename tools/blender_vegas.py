"""A Praça da Sorte (os jogos): uma fachada para cada casinha, palmeira e chafariz.
Uso: "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_vegas.py [-- nome,nome]
A fachada tem 8,2 m; a frente fica em y = 0 virada para -Y (+Z no Godot) e a casa vai para trás (+Y, 7 m).
Entrada sem porta: 4,4 m de largura por 2,9 de altura, com uma janela aberta de cada lado.
"""
import math
import os
import random
import sys
import bpy
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from blender_ala import arco, espada, folha
from blender_cabecas import ball, clear, join, lathe, mat, ring, tube
from blender_estofados import caixa, malha
from blender_pavio import aceso, liso, metal
from blender_salao import exporta, novos

OURO = (.9, .62, .22)
VAO, ALT, L = 2.2, 2.9, 4.1          # meia largura e altura da entrada, meia largura da casa
JX0, JX1, JZ0, JZ1 = 2.75, 3.6, .9, 2.35   # janela


def pronto(nome):
    join(nome, novos(set()))
    exporta(nome)


def pedacos(alto=3.7):
    """Os retângulos de parede (x0, x1, z0, z1) que sobram em volta da entrada e das janelas."""
    r = [(-L, L, ALT, alto)]
    for s in (-1, 1):
        for x0, x1, z0, z1 in ((JX1, L, 0, ALT), (VAO, JX0, 0, ALT), (JX0, JX1, 0, JZ0), (JX0, JX1, JZ1, ALT)):
            r.append((min(s * x0, s * x1), max(s * x0, s * x1), z0, z1))
    return r


def parede(m, alto=3.7):
    for x0, x1, z0, z1 in pedacos(alto):
        caixa(m, (x1 - x0, .26, z1 - z0), ((x0 + x1) / 2, .13, (z0 + z1) / 2), 0)


def moldura(m, g=.09, y=-.03):
    """Batente da entrada e das janelas."""
    for s in (-1, 1):
        caixa(m, (g, .36, ALT), (s * (VAO + .005), .12, ALT / 2), .012)
        for x in (JX0, JX1):
            caixa(m, (g * .8, .36, JZ1 - JZ0), (s * x, .12, (JZ0 + JZ1) / 2), .01)
        caixa(m, (JX1 - JX0 + g * 2.4, .44, g), (s * (JX0 + JX1) / 2, .1, JZ0), .012)
        caixa(m, (JX1 - JX0 + g * 1.6, .38, g), (s * (JX0 + JX1) / 2, .11, JZ1), .012)
    caixa(m, (VAO * 2 + g * 2, .38, g * 1.3), (0, .11, ALT), .012)


def lampadas(m, pts, passo=.24, r=.036, y=-.1):
    """Lâmpadas de letreiro ao longo de uma linha (x, z)."""
    for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
        c = math.hypot(x1 - x0, z1 - z0)
        n = max(1, round(c / passo))
        for k in range(n):
            t = (k + .5) / n
            ball(m, (x0 + (x1 - x0) * t, y, z0 + (z1 - z0) * t), (r, r, r), seg=8)


def placa(m, pts, y0, y1):
    malha(m, [[(x, y0, z) for x, z in pts], [(x, y1, z) for x, z in pts]], True, True)
    for o in (bpy.context.scene.objects[-1],):
        for f in o.data.polygons:
            f.use_smooth = False


def toldo(cores, x0, x1, z, fundo=.95, queda=.42, listra=.3, onda=.12):
    """Toldo listrado com barra recortada."""
    n = max(2, round((x1 - x0) / listra))
    for k in range(n):
        a, b = x0 + (x1 - x0) * k / n, x0 + (x1 - x0) * (k + 1) / n
        m = cores[k % len(cores)]
        linhas = [[(a, .0, z), (b, .0, z)], [(a, -fundo * .5, z - queda * .38), (b, -fundo * .5, z - queda * .38)], [(a, -fundo, z - queda), (b, -fundo, z - queda)]]
        malha(m, linhas)
        malha(m, [[(x, y, w - .015) for x, y, w in reversed(l)] for l in linhas])
        bar = [[(a + (b - a) * i / 6, -fundo, z - queda) for i in range(7)], [(a + (b - a) * i / 6, -fundo - .01, z - queda - .1 - onda * math.sin(math.pi * i / 6)) for i in range(7)]]
        malha(m, bar)
        malha(m, [[(x, y + .012, w) for x, y, w in reversed(l)] for l in bar])


def fachada_poker():
    """Cassino antigo: vinho e ouro, coroamento em degraus todo de lâmpadas."""
    clear()
    vi, ou, md = liso("vinho", (.3, .035, .05), .5), metal("ouro", OURO, .28), mat("madeira", (.22, .08, .04))
    lu, nv = aceso("lampada", (1, .78, .42), 2.4), aceso("neon_v", (1, .12, .1), 1.6)
    parede(vi)
    moldura(ou)
    for s in (-1, 1):
        caixa(md, (.42, .06, .62), (s * 2.475, -.02, .42), .015)
        caixa(md, (.86, .06, .62), (s * 3.175, -.02, .42), .015)
        caixa(ou, (.3, .5, 6.1), (s * 3.95, .05, 3.05), .02)   # pilastras até em cima
        lampadas(lu, [(s * 3.95, .4), (s * 3.95, 5.9)], .26, y=-.22)
        lathe(ou, [(0, 6.1), (.2, 6.1), (.22, 6.18), (.1, 6.26), (.06, 6.34), (.13, 6.44), (.1, 6.58), (0, 6.66)], (s * 3.95, .05, 0), steps=20)
    deg = [(-3.8, 3.6), (-3.8, 5.0), (-2.9, 5.0), (-2.9, 5.6), (-2.0, 5.6), (-2.0, 6.2), (-1.1, 6.2)] + [(-1.1 * math.cos(a), 6.2 + .75 * math.sin(a)) for a in [math.pi * k / 16 for k in range(1, 16)]]
    deg += [(1.1, 6.2), (2.0, 6.2), (2.0, 5.6), (2.9, 5.6), (2.9, 5.0), (3.8, 5.0), (3.8, 3.6)]
    placa(vi, deg, -.02, .24)
    tube(ou, [(x, -.04, z) for x, z in deg], .05)
    lampadas(lu, [(x * .955, z - .13) for x, z in deg[1:-1]], .22)
    for k in range(-9, 10):   # raios dourados saindo do naipe
        a = math.pi / 2 + k * .17
        tube(ou, [(math.cos(a) * .95, -.035, 4.95 + math.sin(a) * .95), (math.cos(a) * 1.3, -.035, 4.95 + math.sin(a) * 1.3)], .018)
    for r, m in ((.85, ou), (.78, nv)):
        tube(m, [(math.cos(a) * r, -.06, 4.95 + math.sin(a) * r) for a in [math.tau * k / 40 for k in range(41)]], .03)
    pts = espada(0, 0, 3.0)
    zs = [z for _, z in pts]
    meio = (max(zs) + min(zs)) / 2
    k = 1.0 / (max(zs) - min(zs))
    tube(nv, [(x * k, -.07, 4.95 + (z - meio) * k) for x, z in pts], .035)
    caixa(ou, (8.2, .5, .12), (0, .02, 3.62), .03)
    toldo([liso("vinho_t", (.5, .03, .06), .8), liso("ouro_t", (.85, .6, .2), .7)], -2.35, 2.35, 3.5, 1.0, .35)
    pronto("fachada_poker")


def fachada_blackjack():
    """Pirâmide de cassino: pedra azul-noite, colunas inclinadas e quinas de neon."""
    clear()
    pe, az = liso("pedra", (.62, .48, .28), .7), liso("azul", (.03, .06, .2), .35)
    ou, ne = metal("ouro", OURO, .28), aceso("neon_a", (.25, .6, 1), 1.7)
    lu = aceso("lampada", (1, .8, .45), 2.2)
    for x0, x1, z0, z1 in pedacos(3.6):   # blocos de pedra
        nz = max(1, round((z1 - z0) / .48))
        for i in range(nz):
            h = (z1 - z0) / nz
            nx = max(1, round((x1 - x0) / .95))
            for k in range(nx):
                w = (x1 - x0) / nx
                caixa(pe, (w - .012, .28, h - .012), (x0 + w * (k + .5), .14, z0 + h * (i + .5)), .02, 1)
    moldura(ou, .08)
    for s in (-1, 1):   # colunas de papiro
        for x in (2.45, 3.88):
            lathe(az, [(0, 0), (.24, 0), (.24, .16), (.15, .2), (.17, .5), (.14, 2.5), (.13, 2.62)], (s * x, -.2, 0), steps=28)
            lathe(ou, [(.13, 2.6), (.16, 2.66), (.15, 2.75), (.24, 3.05), (.28, 3.22), (.26, 3.3), (0, 3.3)], (s * x, -.2, 0), steps=28)
            for z in (.55, .72, 2.3, 2.46):
                ring(ou, (s * x, -.2, z), .158, .018, (0, 0, 0))
    caixa(az, (8.3, .62, .3), (0, -.05, 3.48), .02)   # cornija
    caixa(ou, (8.4, .74, .09), (0, -.05, 3.68), .03)
    lampadas(lu, [(-4.0, 3.48), (4.0, 3.48)], .3, y=-.38)
    n, z0, z1, b = 9, 3.72, 7.55, 4.0   # pirâmide em degraus, em cima da casa
    for i in range(n):
        t = i / n
        r = b * (1 - t)
        h = (z1 - z0) / (n + 1)
        caixa(pe, (r * 2, r * 1.66, h - .01), (0, 3.5, z0 + h * (i + .5)), .03, 1)
    caixa(ne, (.1, .1, .1), (0, 3.5, z1 - .2), .01)
    h = (z1 - z0) / (n + 1)
    lathe(ou, [(.62, z0 + h * n), (0, z1 + .15)], (0, 3.5, 0), (0, 0, 45), steps=4)
    for sx in (-1, 1):
        for sy in (-1, 1):
            tube(ne, [(sx * b * 1.02, 3.5 + sy * b * .85, z0 + .06), (sx * .4, 3.5 + sy * .33, z0 + h * n)], .035)
    tube(ne, [(-b * 1.02, 3.5 - b * .85, z0 + .06), (b * 1.02, 3.5 - b * .85, z0 + .06)], .035)
    pronto("fachada_blackjack")


def fachada_roulette():
    """Templo: colunas de mármore, frontão e a roda dourada."""
    clear()
    ma, ou, te = liso("marmore", (.9, .87, .8), .35), metal("ouro", OURO, .26), liso("petroleo", (.03, .24, .24), .5)
    lu, vm, pr = aceso("lampada", (1, .85, .6), 2.0), liso("vermelho", (.6, .03, .04), .4), liso("preto", (.02, .02, .025), .4)
    parede(te)
    moldura(ma, .11)
    caixa(ma, (8.3, .5, .12), (0, -.12, .06) if False else (0, .12, 3.0), .02)
    for s in (-1, 1):
        for x in (2.48, 3.86):
            c = (s * x, -.32, 0)
            caixa(ma, (.62, .62, .14), (c[0], c[1], .07), .02)
            lathe(ma, [(0, .14), (.28, .14), (.3, .2), (.27, .26), (.23, .3)], c, steps=36)
            linhas = []
            for z in (.3, 1.2, 2.2, 2.85):
                r = .23 - .035 * z / 2.85
                linhas.append([(c[0] + math.cos(a) * r * (1 - .09 * abs(math.sin(a * 8)) ** .6), c[1] + math.sin(a) * r * (1 - .09 * abs(math.sin(a * 8)) ** .6), z) for a in [math.tau * k / 96 for k in range(96)]])
            malha(ma, linhas, True)
            lathe(ou, [(.18, 2.83), (.24, 2.87), (.24, 2.93), (.2, 2.96)], c, steps=36)
            for q in (-1, 1):   # volutas
                ring(ma, (c[0] + q * .22, c[1] - .2, 3.03), .085, .04, (90, 0, 0))
                ball(ma, (c[0] + q * .22, c[1] - .2, 3.03), (.05, .05, .05), seg=10)
            caixa(ma, (.66, .6, .12), (c[0], c[1], 3.15), .02)
    caixa(ma, (8.5, 1.0, .34), (0, -.14, 3.4), .02)
    caixa(ou, (8.56, 1.04, .05), (0, -.14, 3.26), .012)
    caixa(ma, (8.8, 1.2, .14), (0, -.14, 3.64), .03)
    for k in range(27):   # dentículos
        caixa(ma, (.14, .1, .12), (-4.03 + k * .31, -.67, 3.5), .01, 1)
    tri = [(-4.3, 3.71), (4.3, 3.71), (0, 5.75)]
    placa(te, tri, -.45, .3)
    for a, b in ((tri[0], tri[2]), (tri[2], tri[1])):
        c, g = math.dist(a, b), math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
        caixa(ma, (c + .2, 1.2, .16), ((a[0] + b[0]) / 2, -.14, (a[1] + b[1]) / 2 + .05), .03, rot=(0, -g, 0))
        lampadas(lu, [(a[0] * .9, a[1] - .12 if a[0] == 0 else a[1] + .1), (b[0] * .9, b[1] - .12 if b[0] == 0 else b[1] + .1)], .32, y=-.62)
    zc = 4.5   # a roda
    for k in range(18):
        a0, a1 = math.tau * k / 18, math.tau * (k + 1) / 18
        malha(vm if k % 2 else pr, [[(math.cos(a) * r, -.5, zc + math.sin(a) * r) for a in (a0, (a0 + a1) / 2, a1)] for r in (.32, .56)])
    for r in (.31, .57):
        ring(ou, (0, -.5, zc), r, .035)
    lathe(ou, [(0, -.1), (.3, -.02), (.3, .02), (0, .02)], (0, -.47, zc), (90, 0, 0), steps=28)
    for k in range(4):
        a = math.tau * k / 4 + .4
        tube(ou, [(0, -.58, zc), (math.cos(a) * .24, -.58, zc + math.sin(a) * .24)], .022)
        ball(ou, (math.cos(a) * .25, -.58, zc + math.sin(a) * .25), (.045,) * 3, seg=10)
    lathe(ma, [(3.3, 3.7), (3.3, 4.3), (3.45, 4.36), (3.45, 4.46), (3.2, 4.5)], (0, 3.7, 0), steps=48)   # cúpula atrás
    lathe(ou, [(3.2 * math.cos(math.pi / 2 * k / 10), 4.5 + 2.5 * math.sin(math.pi / 2 * k / 10)) for k in range(11)], (0, 3.7, 0), steps=48)
    lathe(ma, [(.3, 6.95), (.34, 7.05), (.26, 7.1), (.26, 7.4), (.36, 7.45), (0, 7.7)], (0, 3.7, 0), steps=24)
    pronto("fachada_roulette")


def fachada_cartada():
    """Circo: lona listrada, bandeirolas e barra recortada."""
    clear()
    cores = [liso("lona_v", (.75, .05, .07), .8), liso("lona_c", (.97, .88, .66), .8)]
    ou, lu = metal("ouro", OURO, .3), aceso("lampada", (1, .8, .4), 2.4)
    az = liso("azul", (.08, .25, .75), .5)
    for x0, x1, z0, z1 in pedacos(3.7):   # parede de tábuas listradas
        for k in range(20):
            a, b = max(x0, -L + k * .41), min(x1, -L + (k + 1) * .41)
            if b - a > .005:
                caixa(cores[k % 2], (b - a, .24, z1 - z0), ((a + b) / 2, .13, (z0 + z1) / 2), 0)
    moldura(az, .12)
    lampadas(lu, [(-VAO - .02, .3), (-VAO - .02, ALT + .02), (VAO + .02, ALT + .02), (VAO + .02, .3)], .24, .04, y=-.13)
    n, cy = 24, 3.5
    perf = [(4.75, 3.45), (4.45, 3.75), (3.2, 4.25), (2.0, 5.0), (1.0, 5.95), (.35, 6.8), (.12, 7.15)]
    for k in range(n):
        a = [math.tau * (k + i / 3) / n for i in range(4)]
        malha(cores[k % 2], [[(math.cos(q) * r, cy + math.sin(q) * r * .94, z) for q in a] for r, z in perf])
        malha(cores[(k + 1) % 2], [[(math.cos(q) * 4.76, cy + math.sin(q) * 4.76 * .94, z) for q in a] for z in (3.47,)] +
              [[(math.cos(q) * 4.78, cy + math.sin(q) * 4.78 * .94, 3.2 - .16 * math.sin(math.pi * i / 3)) for i, q in enumerate(a)]])
        q = a[0]
        tube(ou, [(math.cos(q) * (r + .01), cy + math.sin(q) * (r + .01) * .94, z + .015) for r, z in perf], .012)
    ring(ou, (0, cy, 7.15), .14, .05, (0, 0, 0))
    tube(ou, [(0, cy, 7.1), (0, cy, 7.75)], .03)
    ball(ou, (0, cy, 7.78), (.07,) * 3, seg=12)
    malha(az, [[(.02, cy, 7.72), (.02, cy, 7.4)], [(.35, cy + .05, 7.66), (.35, cy + .05, 7.44)], [(.7, cy, 7.56), (.7, cy, 7.52)]])
    malha(az, [[(.02, cy + .01, 7.4), (.02, cy + .01, 7.72)], [(.35, cy + .06, 7.44), (.35, cy + .06, 7.66)], [(.7, cy + .01, 7.52), (.7, cy + .01, 7.56)]])
    for s in (-1, 1):   # mastros da entrada
        lathe(ou, [(0, 0), (.16, 0), (.16, .12), (.07, .18), (.07, 3.5), (0, 3.5)], (s * 2.48, -.3, 0), steps=20)
        for k in range(12):
            z = .3 + k * .26
            tube(cores[0], [(s * 2.48 + math.cos(k * 1.1 + i * .37) * .075, -.3 + math.sin(k * 1.1 + i * .37) * .075, z + i * .087) for i in range(4)], .022)
        ball(ou, (s * 2.48, -.3, 3.6), (.13,) * 3, seg=16)
    pronto("fachada_cartada")


def fachada_domino():
    """Casa colonial de cidade pequena: caiada, janelas azuis e telha de barro."""
    clear()
    cal, az = liso("cal", (.95, .84, .58), .9), liso("azul", (.07, .24, .55), .55)
    md, fl = mat("madeira", (.3, .15, .07)), liso("folha", (.1, .32, .08), .8)
    tel = [liso("telha_%d" % i, c, .85) for i, c in enumerate(((.62, .22, .1), (.7, .28, .13), (.52, .17, .08)))]
    lu = aceso("lampada", (1, .75, .4), 2.4)
    parede(cal, 3.4)
    moldura(az, .13)
    for s in (-1, 1):
        for x0, x1 in ((VAO + .06, JX0 - .05), (JX0 - .05, JX1 + .05), (JX1 + .05, L)):
            caixa(az, (x1 - x0, .04, .55), (s * (x0 + x1) / 2, -.01, .275), .005)
        caixa(az, (.24, .36, 3.4), (s * 4.0, .1, 1.7), .02)
        for x, g in ((JX0 - .22, 1), (JX1 + .2, -1)):   # folhas de janela abertas
            caixa(az, (.36, .05, 1.45), (s * x, -.06, 1.62), .012)
            for k in range(8):
                caixa(az, (.27, .03, .09), (s * x, -.1, 1.1 + k * .15), .008, 1, rot=(28, 0, 0))
        caixa(md, (1.05, .26, .2), (s * 3.175, -.2, .74), .02)   # floreira
        rnd = random.Random(5 + s)
        for k in range(14):
            p = (s * 3.175 + rnd.uniform(-.45, .45), -.2 + rnd.uniform(-.1, .08), .88 + rnd.uniform(0, .12))
            ball(fl, p, (.1, .08, .08), seg=8)
            if k % 2:
                ball(liso("flor", (.9, .12, .25), .6), (p[0], p[1] - .06, p[2] + .06), (.045,) * 3, seg=8)
        caixa(md, (.06, .34, .06), (s * 2.42, -.2, 2.72), .01)   # lampião
        lathe(md, [(0, 2.66), (.1, 2.6), (.11, 2.57), (0, 2.57)], (s * 2.42, -.34, 0), steps=6)
        lathe(lu, [(0, 2.57), (.075, 2.56), (.055, 2.33), (0, 2.32)], (s * 2.42, -.34, 0), steps=6)
    for k in range(12):   # cachorros do beiral
        caixa(md, (.1, .8, .12), (-3.85 + k * .7, -.3, 3.42), .015, 1)
    caixa(md, (8.9, .06, .1), (0, -.72, 3.42), .01)
    rnd = random.Random(2)
    y0, z0, y1, z1 = -.85, 3.42, 3.5, 5.35   # água da frente; a de trás é igual
    comp, ang = math.hypot(y1 - y0, z1 - z0), math.atan2(z1 - z0, y1 - y0)
    malha(tel[2], [[(-4.45, y0, z0 - .02), (4.45, y0, z0 - .02)], [(-4.45, y1, z1 - .02), (4.45, y1, z1 - .02)]])
    malha(tel[2], [[(4.45, 7.85, z0 - .02), (-4.45, 7.85, z0 - .02)], [(4.45, y1, z1 - .02), (-4.45, y1, z1 - .02)]])
    malha(md, [[(4.45, y0, z0 - .05), (-4.45, y0, z0 - .05)], [(4.45, y1, z1 - .05), (-4.45, y1, z1 - .05)]])
    fil = 9
    for c in range(32):
        x = -4.34 + c * .28
        for f in range(fil):
            a, b = comp * f / fil - .03, comp * (f + 1) / fil + .04
            pts = []
            for t, r in ((a, .13), (b, .105)):
                yy, zz = y0 + math.cos(ang) * t, z0 + math.sin(ang) * t + (.05 if t == a else .015)
                pts.append([(x + math.cos(q) * r, yy, zz + math.sin(q) * r) for q in [math.pi * i / 5 for i in range(6)]])
            malha(rnd.choice(tel), pts)
    for k in range(20):   # cumeeira
        ball(tel[k % 3], (-4.3 + k * .453, y1, z1 + .03), (.27, .17, .13), seg=10)
    for s in (-1, 1):   # empenas
        malha(cal, [[(s * 4.08, .1, 3.35), (s * 4.08, 6.9, 3.35)], [(s * 4.08, 3.5, 5.2), (s * 4.08, 3.5, 5.2001)]])
    pronto("fachada_domino")


def fachada_sinuca():
    """Boteco de tijolo com toldo verde e lampiões."""
    clear()
    tj = [liso("tijolo_%d" % i, c, .9) for i, c in enumerate(((.42, .13, .08), (.5, .18, .1), (.35, .1, .07), (.46, .2, .13)))]
    ar, md, ou = liso("argamassa", (.5, .43, .36), .95), mat("madeira", (.2, .09, .045)), metal("ouro", OURO, .3)
    lu, ve = aceso("lampada", (1, .75, .4), 2.4), liso("lona_verde", (.04, .26, .12), .8)
    rnd = random.Random(4)

    def tijolos(x0, x1, z0, z1, y=0.0):
        caixa(ar, (x1 - x0, .22, z1 - z0), ((x0 + x1) / 2, y + .14, (z0 + z1) / 2), 0)
        n = max(1, round((z1 - z0) / .1))
        h = (z1 - z0) / n
        for i in range(n):
            x = x0 - (.14 if i % 2 else 0)
            while x < x1 - .01:
                a, b = max(x, x0), min(x + .28, x1)
                if b - a > .03:
                    caixa(rnd.choice(tj), (b - a - .014, .05, h - .014), ((a + b) / 2, y + .02 - rnd.random() * .008, z0 + h * (i + .5)), 0)
                x += .28
    for p in pedacos(3.7):
        tijolos(*p)
    tijolos(-4.1, 4.1, 3.7, 4.6)
    tijolos(-2.2, 2.2, 4.6, 5.3)
    moldura(md, .13)
    for x0, x1, z in ((-4.2, 4.2, 4.6), (-2.3, 2.3, 5.3)):
        caixa(ar, (x1 - x0, .46, .12), ((x0 + x1) / 2, .12, z + .06), .02)
    for s in (-1, 1):
        for k in range(1, 3):   # grade da janela
            caixa(md, (.04, .06, JZ1 - JZ0), (s * (JX0 + (JX1 - JX0) * k / 3), .1, (JZ0 + JZ1) / 2), .006, 1)
        caixa(md, (.05, .5, .05), (s * 3.9, -.25, 2.75), .01)
        lathe(ou, [(0, 2.72), (.05, 2.7), (.17, 2.55), (.17, 2.53), (0, 2.6)], (s * 3.9, -.46, 0), steps=20)
        ball(lu, (s * 3.9, -.46, 2.52), (.07,) * 3, seg=12)
    toldo([ve, liso("lona_c", (.92, .86, .7), .8)], -3.75, 3.75, 3.6, 1.05, .5, .34)
    # triângulo de bolas no alto
    cores = [(.9, .65, .05), (.05, .12, .55), (.65, .04, .04), (.2, .05, .3), (.8, .28, .05), (.02, .3, .14)]
    k = 0
    for i in range(3):
        for j in range(i + 1):
            ball(liso("bola_%d" % k, cores[k], .15), ((j - i / 2) * .34, -.1, 5.12 - i * .295), (.165,) * 3, seg=20)
            k += 1
    lathe(tj[0], [(0, 3.6), (.34, 3.6), (.34, 5.9), (.42, 5.95), (.42, 6.1), (.3, 6.12)], (2.9, 4.5, 0), (0, 0, 45), steps=4)
    pronto("fachada_sinuca")


def palmeira():
    clear()
    tr, fo = liso("tronco", (.34, .22, .13), .95), liso("folha", (.09, .34, .1), .7)
    n = 26
    linhas = []
    for i in range(n * 2 + 1):   # anéis do tronco
        t = i / (n * 2)
        r = .17 - .07 * t + (.018 if i % 2 else 0) + .1 * max(0, .08 - t) / .08
        cx = .55 * t * t
        linhas.append([(cx + math.cos(a) * r, math.sin(a) * r, t * 4.6) for a in [math.tau * k / 14 for k in range(14)]])
    malha(tr, linhas, True)
    rnd = random.Random(3)
    for k in range(13):
        g = math.tau * k / 13 + rnd.uniform(-.12, .12)
        c, q = 2.0 + rnd.uniform(-.2, .2), (.1 if k % 3 == 0 else 1.05 + rnd.uniform(-.1, .25))
        d, s = (math.cos(g), math.sin(g)), (-math.sin(g), math.cos(g))
        eixo = [(.55 + d[0] * c * t * .85, d[1] * c * t * .85, 4.55 + c * (.62 * t - q * t * t)) for t in [i / 14 for i in range(15)]]
        tube(fo, eixo, .018)
        for i in range(1, 15):   # folíolos dos dois lados
            t = i / 14
            w = .52 * math.sin(math.pi * min(1, .16 + t * .8)) ** .7
            x, y, z = eixo[i]
            for l in (-1, 1):
                p = (x + s[0] * l * w + d[0] * .16, y + s[1] * l * w + d[1] * .16, z - w * .45)
                a, b = (x - d[0] * .045, y - d[1] * .045, z), (x + d[0] * .045, y + d[1] * .045, z)
                malha(fo, [[a, b], [p, (p[0] + d[0] * .008, p[1] + d[1] * .008, p[2])]])
                malha(fo, [[(b[0], b[1], b[2] - .004), (a[0], a[1], a[2] - .004)], [(p[0] + d[0] * .008, p[1] + d[1] * .008, p[2] - .004), (p[0], p[1], p[2] - .004)]])
    for k in range(5):
        a = k * 1.26
        ball(liso("coco", (.2, .3, .08), .5), (.55 + math.cos(a) * .17, math.sin(a) * .17, 4.42), (.12, .12, .14), seg=12)
    pronto("vegas_palmeira")


def chafariz():
    clear()
    ma, ou = liso("marmore", (.86, .82, .74), .4), metal("ouro", OURO, .28)
    ag = aceso("agua", (.12, .55, .75), .75)
    lu = aceso("lampada", (1, .85, .6), 2.2)
    lathe(ma, [(0, 0), (1.62, 0), (1.62, .1), (1.52, .14), (1.52, .38), (1.64, .42), (1.64, .52), (1.4, .54), (1.4, .2), (0, .2)], steps=64)
    lathe(ag, [(0, .42), (1.41, .42)], steps=48)
    lathe(ou, [(1.645, .45), (1.665, .47), (1.645, .49)], steps=64)
    lathe(ma, [(0, .2), (.42, .2), (.4, .5), (.2, .6), (.16, .95), (.22, 1.05), (.75, 1.2), (.85, 1.3), (.8, 1.34), (.7, 1.26), (0, 1.24)], steps=48)
    lathe(ag, [(0, 1.29), (.75, 1.29)], steps=40)
    lathe(ma, [(0, 1.24), (.14, 1.24), (.1, 1.5), (.14, 1.62), (.42, 1.72), (.48, 1.8), (.44, 1.83), (.36, 1.77), (0, 1.76)], steps=40)
    lathe(ag, [(0, 1.79), (.4, 1.79)], steps=32)
    lathe(ou, [(0, 1.76), (.1, 1.77), (.07, 1.86), (.12, 1.96), (.08, 2.1), (0, 2.22)], steps=24)
    for k in range(12):
        a = math.tau * k / 12
        ball(lu, (math.cos(a) * 1.3, math.sin(a) * 1.3, .43), (.05, .05, .03), seg=8)
    pronto("vegas_chafariz")


def fachada_donos():
    """Imobiliária de brinquedo: casinha verde e creme com chaminé, tijolinhos, uma chave dourada e casinhas na platibanda."""
    clear()
    ver, cr, vm = liso("verde", (.1, .42, .24), .6), liso("creme", (.96, .9, .74), .6), liso("telhado", (.78, .13, .1), .5)
    ou, esc, lu = metal("ouro", OURO, .3), liso("escuro", (.06, .08, .1), .4), aceso("lampada", (1, .78, .42), 2.4)
    vid = aceso("janelinha", (1, .85, .45), 1.3)
    parede(ver, 3.7)
    for k in range(13):   # ripas da parede
        z = .62 + k * .235
        for s in (-1, 1):
            if z > ALT or z < JZ0 - .05 or z > JZ1 + .1:
                caixa(ver, (L - VAO - .12, .05, .2), (s * (L + VAO) / 2, -.012, z), .012, 1, rot=(4, 0, 0))
            else:
                caixa(ver, (JX0 - VAO - .1, .05, .2), (s * (JX0 + VAO) / 2, -.012, z), .012, 1, rot=(4, 0, 0))
                caixa(ver, (L - JX1 - .06, .05, .2), (s * (L + JX1) / 2, -.012, z), .012, 1, rot=(4, 0, 0))
    moldura(cr, .15)
    for s in (-1, 1):
        caixa(cr, (.26, .4, 3.75), (s * 3.98, .08, 1.875), .03)
        for k in range(9):   # quinas de pedra
            caixa(cr, (.36 if k % 2 else .3, .46, .3), (s * 3.96, .07, .2 + k * .42), .03)
        caixa(cr, (JX1 - JX0 + .06, .03, .05), (s * 3.175, .08, 1.62), .005)
        caixa(cr, (.05, .03, JZ1 - JZ0), (s * 3.175, .08, 1.62), .005)
        # vitrine com plaquinhas de venda
        for q, c in enumerate((vm, ou, ver)):
            caixa(c, (.2, .02, .15), (s * 3.175 + (q - 1) * .25, .04, 1.05 + .02 * q), .008)
        lathe(ou, [(0, 2.74), (.05, 2.72), (.16, 2.58), (.16, 2.56), (0, 2.62)], (s * 2.48, -.42, 0), steps=20)
        ball(lu, (s * 2.48, -.42, 2.55), (.065,) * 3, seg=12)
        tube(ou, [(s * 2.48, -.05, 2.8), (s * 2.48, -.3, 2.86), (s * 2.48, -.42, 2.72)], .018)
    toldo([vm, cr], -2.55, 2.55, 3.42, .85, .4, .3)
    caixa(cr, (8.5, .5, .16), (0, .05, 3.76), .03)
    caixa(ou, (8.55, .54, .04), (0, .05, 3.86), .01)
    lampadas(lu, [(-4.15, 3.76), (4.15, 3.76)], .34, .04, -.22)
    # telhado de duas águas de frente, com telhas em degrau
    A, B = 3.9, 6.15   # base e cume
    placa(cr, [(-3.0, A), (3.0, A), (0, B - .1)], -.02, .3)
    for s in (-1, 1):
        for f in range(9):
            t0, t1 = f / 9 - .015, (f + 1) / 9 + .03
            p0 = (s * 3.25 * (1 - t0), A - .12 + (B - A + .12) * t0)
            p1 = (s * 3.25 * (1 - t1), A - .12 + (B - A + .12) * t1)
            for m, d, y0, y1 in ((vm, .07 if f % 2 else .055, -.26, .5),):
                n = (math.sin(math.atan2(B - A, 3.25)) * s, math.cos(math.atan2(B - A, 3.25)))
                placa(m, [p0, p1, (p1[0] + n[0] * .04, p1[1] + n[1] * .04), (p0[0] + n[0] * (d + .05), p0[1] + n[1] * (d + .05))], y0, y1)
        tube(cr, [(s * 3.2, -.27, A - .1), (0, -.27, B - .02)], .05)
    ball(ou, (0, -.1, B + .16), (.13,) * 3, seg=18)
    # chave dourada no meio do frontão
    lathe(ou, [(.2, -.05), (.3, -.05), (.33, 0), (.3, .05), (.2, .05), (.17, 0), (.2, -.05)], (-.62, -.12, 4.72), (90, 0, 0), steps=36)
    tube(ou, [(-.32, -.12, 4.72), (.82, -.12, 4.72)], .06)
    for x, h in ((.52, .24), (.74, .3)):
        caixa(ou, (.1, .1, h), (x, -.12, 4.72 - h / 2), .015)
    for x in (-.24, -.14):
        lathe(ou, [(.09, -.03), (.09, .03), (0, .03)], (x, -.12, 4.72), (0, 90, 0), steps=18)
    # chaminé
    caixa(vm, (.5, .5, 1.5), (1.95, 1.4, 5.3), .02)
    caixa(cr, (.64, .64, .14), (1.95, 1.4, 6.05), .03)
    # fila de casinhas de brinquedo em cada lado
    for s in (-1, 1):
        caixa(cr, (1.0, .5, .1), (s * 3.62, .05, 3.94), .02)
        for q, (c, h) in enumerate((((.95, .75, .15), .42), ((.15, .45, .85), .6))):
            x = s * (3.4 + q * .45)
            m = liso("casinha_%d" % q, c, .4)
            caixa(m, (.36, .34, h), (x, 0, 3.98 + h / 2), .02)
            placa(vm, [(x - .23, 3.98 + h), (x + .23, 3.98 + h), (x, 4.22 + h)], -.2, .2)
            for a in (-.08, .08):
                for b in range(1 + (h > .5)):
                    caixa(vid, (.07, .02, .1), (x + a, -.175, 4.16 + b * .22), .004)
    pronto("fachada_donos")


if __name__ == "__main__":
    tds = ["fachada_" + j for j in ("poker", "blackjack", "roulette", "cartada", "domino", "sinuca", "donos")] + ["palmeira", "chafariz"]
    for nome in (sys.argv[sys.argv.index("--") + 1].split(",") if "--" in sys.argv else tds):
        globals()[nome]()
