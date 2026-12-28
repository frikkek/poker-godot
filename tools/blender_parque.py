"""Maquininhas de parque do salão: rampa de bolinhas, toupeiras, garra, martelo da força e o balcão de prêmios.
Uso: "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_parque.py [-- nome,nome]
Frente em -Y (+Z no Godot), chão em z = 0. As medidas da rampa são as mesmas do parque.gd.
"""
import math
import os
import random
import sys
import bpy
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from blender_cabecas import ball, blob, clear, join, lathe, mat, tube
from blender_estofados import caixa, malha
from blender_mobilia import grosso, suave
from blender_pavio import aceso, liso, metal
from blender_salao import exporta, novos

TAU = math.tau
CORES = ((1, .3, .25), (1, .8, .25), (.3, .85, 1), (.5, 1, .45))


def pecas():
    return dict(v=liso("laca", (.72, .06, .09), .22), c=liso("creme", (.98, .93, .8), .35), o=metal("ouro", (.95, .66, .25), .25),
                e=liso("escuro", (.05, .045, .06), .5), n=mat("madeira", (.55, .3, .14)), a=liso("azul", (.1, .22, .5), .3), f=metal("cromado", (.85, .87, .9), .18))


def lampadas(pts, passo=.075, r=.013):
    k = 0
    for (a, b) in zip(pts, pts[1:]):
        d = math.dist(a, b)
        n = max(1, round(d / passo))
        for i in range(n):
            t = (i + .5) / n
            ball(aceso("luz%d" % (k % 4), CORES[k % 4], 2.2), tuple(p + (q - p) * t for p, q in zip(a, b)), r, seg=10)
            k += 1


def letreiro(p, y, z, larg, alto, cor="v"):
    """Testeira recortada com lâmpadas em volta; o nome entra no Godot."""
    n = 24
    topo = [(-larg / 2 + larg * i / n, z + alto * (.72 + .28 * math.sin(math.pi * i / n) ** .6)) for i in range(n + 1)]
    cont = [(-larg / 2, z)] + topo + [(larg / 2, z)]
    for m, e, dy in ((p["o"], 1.0, 0), (p[cor], .94, -.014)):
        cz = z + alto / 2
        q = [(x * e, cz + (k - cz) * (e - .02 * (e < 1))) for x, k in cont]
        malha(m, [[(x, y + dy, k) for x, k in q], [(x, y + dy - .035, k) for x, k in q]], True, True)
    lampadas([(x * .965, y - .055, z + alto / 2 + (k - z - alto / 2) * .92) for x, k in cont + cont[:1]], .07, .011)


def estrela(m, x, y, z, r):
    pts = [(x + math.sin(TAU * k / 10) * r * (1 if k % 2 == 0 else .42), z + math.cos(TAU * k / 10) * r * (1 if k % 2 == 0 else .42)) for k in range(10)]
    malha(m, [[(a, y, b) for a, b in pts], [(a, y - .008, b) for a, b in pts]], True, True)


W = 1.19


def plano(u, w, h=0.0):
    return (u, .6 + .8 * w / W - .74 * h, .72 + .88 * w / W + .672 * h)


def anel(m, u, w, r, h=.045, g=.008):
    n = 40
    ps = [(u + math.cos(TAU * k / n) * r, w + math.sin(TAU * k / n) * r) for k in range(n)]
    pi = [(u + math.cos(TAU * k / n) * (r - g), w + math.sin(TAU * k / n) * (r - g)) for k in range(n)]
    malha(m, [[plano(a, b, 0) for a, b in ps], [plano(a, b, h) for a, b in ps], [plano(a, b, h) for a, b in pi], [plano(a, b, 0) for a, b in pi]], True)


def furo(p, u, w, r):
    n = 32
    ps = [(math.cos(TAU * k / n), math.sin(TAU * k / n)) for k in range(n)]
    malha(p["e"], [[plano(u + a * r, w + b * r, .003) for a, b in ps], [plano(u, w, .003)] * n], True)
    malha(p["o"], [[plano(u + a * (r + .012), w + b * (r + .012), .002) for a, b in ps], [plano(u + a * (r + .006), w + b * (r + .006), .008) for a, b in ps], [plano(u + a * r, w + b * r, .003) for a, b in ps]], True)


def parque_bolas():
    clear()
    p = pecas()
    lona = liso("pista", (.16, .42, .3), .75)
    for s in (-1, 1):   # laterais
        malha(p["v"], [[(s * .4, y, z) for y, z in Q] for Q in ()] or [[(s * x, y, z) for y, z in ((-1.5, .06), (-1.5, .8), (.2, .86), (.5, 1.02), (1.5, 1.7), (1.5, .06))] for x in (.36, .43)], True, True)
        tube(p["o"], suave([(s * .395, -1.5, .82), (s * .395, .2, .88), (s * .395, .5, 1.04), (s * .395, 1.48, 1.72)], 4), .014)
        for y in (-1.1, -.4, .3):
            estrela(p["o"], 0, 0, 0, .001)
            malha(p["c"], [[(s * .432, y + math.cos(t) * r, .42 + math.sin(t) * r) for t in [TAU * k / 28 for k in range(28)]] for r in (.17, .155)], True)
            malha(p["a"], [[(s * .4315, y + math.cos(t) * r, .42 + math.sin(t) * r) for t in [TAU * k / 28 for k in range(28)]] for r in (.15, .001)], True)
            malha(p["o"], [[(s * (.433 + d), y + math.sin(TAU * k / 10) * .1 * (1 if k % 2 == 0 else .42), .42 + math.cos(TAU * k / 10) * .1 * (1 if k % 2 == 0 else .42)) for k in range(10)] for d in (0, .008)], True, True)
        for y in (.5, 1.46):   # armação da tela
            tube(p["f"], [(s * .39, y, .98 if y < 1 else 1.6), (s * .39, y, 2.05)], .012)
        tube(p["f"], [(s * .39, .5, 2.05), (s * .39, 1.46, 2.05)], .012)
        for k in range(9):
            tube(p["f"], [(s * .39, .5 + k * .12, .98 + max(0, k - .2) * .075), (s * .39, .5 + k * .12, 2.05)], .0028)
        for k in range(7):
            z = 1.15 + k * .14
            tube(p["f"], [(s * .39, .5, z), (s * .39, min(1.46, .5 + (z - .98) / .66), z) if z < 1.6 else (s * .39, 1.46, z)], .0028)
    malha(lona, [[(x, y, z) for x in (-.36, .36)] for y, z in [(-1.35, .70), (.25, .75)] + [(.25 + .2 * k / 8, .75 + .18 * (k / 8) ** 1.7) for k in range(1, 9)]])
    malha(p["o"], [[(x, y, z) for x in (-.36, .36)] for y, z in ((.44, .932), (.46, .94), (.475, .925), (.475, .6))])
    for x in (-.2, 0, .2):   # setas na pista
        malha(p["c"], [[(x - .035, -.1 + abs(x) * .3, .7405), (x, .0 + abs(x) * .3, .7435), (x + .035, -.1 + abs(x) * .3, .7405)], [(x - .035, -.14 + abs(x) * .3, .7395), (x, -.04 + abs(x) * .3, .7425), (x + .035, -.14 + abs(x) * .3, .7395)]])
    caixa(p["v"], (.8, .06, .74), (0, -1.47, .43), .01)
    lathe(p["e"], [(0, 0), (.11, 0), (.11, .006)], (0, -1.505, .52), (90, 0, 0), steps=28)   # boca das moedas/bolas
    lathe(p["o"], [(.11, 0), (.125, .004), (.125, .012), (.11, .014)], (0, -1.505, .52), (90, 0, 0), steps=28)
    caixa(p["e"], (.09, .012, .11), (.27, -1.503, .56), .004)
    caixa(p["o"], (.012, .02, .05), (.27, -1.508, .575), .002)
    for k, c in enumerate(CORES[:3]):   # fileiras de luz no lado de frente
        ball(aceso("luz%d" % k, c, 2.2), (-.3 + k * .07, -1.503, .62), (.02, .012, .02), seg=14)
    # painel dos furos
    malha(liso("painel", (.95, .83, .55), .45), [[plano(u, w) for u in (-.36, .36)] for w in (-.05, W + .03)])
    for u, w, r in ((0, .47, .28), (0, .47, .115), (0, .7, .1), (0, .92, .085), (-.25, 1.05, .072), (.25, 1.05, .072)):
        anel(p["v"] if r > .2 else p["a"] if r > .08 else p["o"], u, w, r)
    for u, w, r in ((0, .25, .05), (0, .43, .05), (0, .67, .05), (0, .895, .05), (-.25, 1.04, .05), (.25, 1.04, .05)):
        furo(p, u, w, r)
    malha(p["e"], [[plano(u, w, .004) for u in (-.36, .36)] for w in (-.05, .07)])
    caixa(p["v"], (.86, .08, 1.0), (0, 1.47, 1.95), .012)
    caixa(p["e"], (.44, .012, .17), (0, 1.424, 1.82), .004)   # placar
    letreiro(p, 1.43, 2.02, .84, .4)
    pronto("parque_bolas")


def pronto(nome):
    join("Maquina", novos(set()))
    exporta(nome)


FUROS = ((-.29, .13), (0, .13), (.29, .13), (-.155, -.13), (.155, -.13))


def parque_toupeira():
    clear()
    p = pecas()
    g = liso("grama", (.3, .62, .24), .8)
    malha(p["a"], [[(x * a, y * b, z) for x, y in ((-.5, -.4), (.5, -.4), (.5, .4), (-.5, .4))] for z, a, b in ((.03, .94, .92), (.06, .97, .95), (.78, 1, 1), (.8, 1.02, 1.02), (.9, 1.02, 1.02))], True, True)
    for s in (-1, 1):
        for y in (-.2, .1):
            lathe(p["e"], [(0, 0), (.03, 0), (.03, .03), (0, .03)], (.42 * s, y * 1.4, 0), steps=16)
    malha(g, [[(x, y, .905) for x in (-.48, .48)] for y in (-.38, .38)])
    random.seed(6)
    for k in range(130):   # tufos de grama fora dos furos
        x, y = random.uniform(-.46, .46), random.uniform(-.36, .36)
        if all(math.dist((x, y), f) > .115 for f in FUROS):
            for q in range(3):
                tube(liso("capim", (.22, .5, .18), .8), [(x + q * .006, y, .904), (x + q * .01 + random.uniform(-.01, .01), y + random.uniform(-.01, .01), .904 + random.uniform(.015, .03))], .002)
    for x, y in FUROS:
        lathe(p["e"], [(0, .908), (.082, .908)], (x, y, 0), steps=32)
        lathe(mat("terra", (.42, .26, .14)), [(.082, .9), (.084, .925), (.098, .93), (.115, .915), (.122, .903)], (x, y, 0), steps=32, warp=lambda v: v * 1.0)
    caixa(p["c"], (.9, .012, .34), (0, -.408, .48), .01)
    for k in range(3):   # toupeiras pintadas na frente
        x = -.28 + k * .28
        malha(liso("pelo", (.4, .28, .2), .7), [[(x + math.cos(t) * r * .8, -.4155, .46 + math.sin(t) * r) for t in [TAU * i / 28 for i in range(28)]] for r in (.1, .001)], True)
        malha(liso("nariz", (1, .5, .55), .4), [[(x + math.cos(t) * r, -.418, .47 + math.sin(t) * r * .8) for t in [TAU * i / 20 for i in range(20)]] for r in (.026, .001)], True)
        for s in (-1, 1):
            malha(p["e"], [[(x + s * .032 + math.cos(t) * r, -.4175, .505 + math.sin(t) * r) for t in [TAU * i / 14 for i in range(14)]] for r in (.011, .0005)], True)
    caixa(p["a"], (1.02, .1, 1.0), (0, .42, 1.35), .015)
    malha(liso("ceu", (.45, .75, .95), .5), [[(x, .365, z) for x in (-.46, .46)] for z in (.95, 1.5)])
    for x, r in ((-.3, .2), (.1, .28), (.42, .16)):
        malha(g, [[(max(-.46, min(.46, x + math.cos(math.pi * k / 18) * r * q)), .361, .95 + math.sin(math.pi * k / 18) * r * q * .8) for k in range(19)] for q in (1, .001)])
    caixa(p["e"], (.44, .012, .17), (0, .364, 1.62), .004)
    letreiro(p, .37, 1.74, 1.0, .4, "a")
    tube(p["o"], [(-.51, -.4, .895), (.51, -.4, .895)], .014)
    pronto("parque_toupeira")


def parque_toupeirinha():
    clear()
    pe, na, cl = liso("pelo", (.4, .28, .2), .75), liso("nariz", (1, .5, .55), .35), liso("barriga", (.72, .55, .42), .75)
    lathe(pe, [(0, 0), (.062, 0), (.066, .05), (.063, .1), (.05, .14), (.028, .162), (0, .168)], steps=32)
    lathe(cl, [(0, 0), (.045, 0), (.047, .05), (.036, .085), (0, .1)], (0, -.023, 0), steps=24)
    ball(na, (0, -.068, .108), (.018, .014, .013), seg=16)
    ball(cl, (0, -.054, .098), (.032, .02, .02), seg=18)
    caixa(liso("dente", (1, 1, .95), .3), (.016, .006, .014), (0, -.07, .084), .002)
    for s in (-1, 1):
        ball(liso("olho", (.02, .02, .03), .1), (s * .024, -.05, .13), .0085, seg=12)
        ball(liso("branco", (1, 1, 1), .1), (s * .024 + .003, -.0575, .133), .0028, seg=8)
        ball(na, (s * .06, -.035, .055), (.016, .012, .018), (0, 0, 0), seg=14)
        for k in range(3):
            tube(mat("bigode", (.15, .1, .08)), [(s * .02, -.066, .1 + k * .005), (s * .055, -.07, .092 + k * .012)], .0012)
    lathe(liso("capacete", (1, .8, .12), .25), [(.068, .138), (.056, .137), (.05, .16), (.03, .182), (0, .19)], (0, .004, 0), steps=32)
    ball(aceso("farol", (1, .95, .6), 2.5), (0, -.05, .158), (.012, .008, .012), seg=14)
    pronto("parque_toupeirinha")


def parque_marreta():
    """Marreta fofa: a mão pega em (0, 0, 0) e o cabo sobe até a cabeça em z = .3."""
    clear()
    lathe(liso("cabo", (1, .8, .2), .4), [(0, -.07), (.014, -.07), (.017, -.05), (.0125, -.03), (.0125, .3), (0, .3)], steps=18)
    lathe(liso("cabeca", (.88, .12, .14), .35), [(0, -.085), (.045, -.085), (.056, -.075), (.058, -.045), (.05, -.035), (.05, .035), (.058, .045), (.056, .075), (.045, .085), (0, .085)], (0, 0, .33), (90, 0, 0), steps=32)
    for s in (-1, 1):
        lathe(liso("creme", (.98, .93, .8), .35), [(.051, -.006), (.053, 0), (.051, .006)], (0, s * .028, .33), (90, 0, 0), steps=32)
    pronto("parque_marreta")


def parque_garra():
    clear()
    p = pecas()
    vd = liso("vidro", (.8, .92, 1), .04)
    h = .475
    malha(p["v"], [[(x * a, y * a, z) for x, y in ((-h, -h), (h, -h), (h, h), (-h, h))] for z, a in ((.03, .95), (.08, .98), (.8, 1), (.84, 1.02))], True, True)
    malha(liso("fundo", (.98, .75, .85), .7), [[(x, y, .846) for x in (-.45, .45)] for y in (-.45, .45)])
    for x in (-1, 1):
        for y in (-1, 1):
            caixa(p["o"], (.035, .035, .9), (x * .455, y * .455, 1.29), .008)
    for q in ((0, -1), (-1, 0), (1, 0)):
        if q[0] == 0:
            malha(vd, [[(x, -.455, z) for x in (-.44, .44)] for z in (.85, 1.72)])
        else:
            malha(vd, [[(q[0] * .455, y, z) for y in (-.44, .44)] for z in (.85, 1.72)])
    malha(p["a"], [[(x, .45, z) for x in (-.45, .45)] for z in (.84, 1.74)])
    for k in range(9):
        estrela(p["o"], -.32 + (k % 3) * .32, .447, 1.02 + (k // 3) * .26, .045)
    caixa(p["v"], (.97, .97, .1), (0, 0, 1.77), .02)
    lampadas([(-.46, -.47, 1.735), (.46, -.47, 1.735)], .08, .011)
    for s in (-1, 1):   # trilhos
        tube(p["f"], [(s * .42, -.42, 1.69), (s * .42, .42, 1.69)], .009)
    # calha do prêmio: canto da frente à esquerda
    for a, b in (((-.45, -.15), (-.15, -.15)), ((-.15, -.15), (-.15, -.45))):
        malha(vd, [[(a[0], a[1], z), (b[0], b[1], z)] for z in (.846, 1.0)])
        tube(p["f"], [(*a, 1.0), (*b, 1.0)], .006)
    malha(p["e"], [[(x, y, .85) for x in (-.45, -.155)] for y in (-.45, -.155)])
    caixa(p["e"], (.27, .012, .24), (-.29, -.476, .42), .006)
    malha(p["o"], [[(-.29 + sx * a, -.484, .42 + sz * b) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for a, b in ((.155, .14), (.135, .12))], True)
    # painel com alavanca e botão
    malha(p["c"], [[(x, y, z) for x in (-.06, .42)] for y, z in ((-.476, .8), (-.6, .76), (-.6, .72), (-.476, .66))])
    for x in (-.06, .42):
        malha(p["o"], [[(x + d, y, z) for y, z in ((-.476, .8), (-.6, .76), (-.6, .72), (-.476, .66))] for d in (-.006, .006)], True, True)
    tube(p["f"], [(.08, -.54, .78), (.085, -.545, .86)], .008)
    ball(liso("bolota", (.05, .05, .06), .15), (.086, -.547, .872), .024, seg=18)
    lathe(aceso("luz0", CORES[0], 1.4), [(0, .022), (.028, .02), (.032, 0)], (.29, -.545, .778), (18, 0, 0), steps=24)
    letreiro(p, -.44, 1.82, .92, .36)
    pronto("parque_garra")


def parque_garra_mao():
    """A garra: a origem é o topo do cabo; três dedos com o eixo no lugar (Dedo0..2)."""
    clear()
    p = pecas()
    lathe(p["f"], [(0, 0), (.02, 0), (.045, -.01), (.05, -.03), (.05, -.06), (.03, -.075), (.02, -.1), (0, -.1)], steps=32)
    lathe(p["v"], [(.0505, -.05), (.053, -.045), (.053, -.036), (.0505, -.032)], steps=32)
    join("Cabeca", novos(set()))
    for k in range(3):
        antes = set(bpy.context.scene.objects)
        a = TAU * k / 3
        c, s = math.cos(a), math.sin(a)
        grosso(p["f"], suave([(c * r, s * r, z) for r, z in ((.03, -.07), (.075, -.095), (.085, -.15), (.05, -.2), (.028, -.205))], 5), [(.006, .013)] * 21, 10)
        ball(p["o"], (c * .03, s * .03, -.07), .011, seg=12)
        o = join("Dedo%d" % k, novos(antes))
        bpy.context.scene.cursor.location = (c * .03, s * .03, -.07)
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
        bpy.context.scene.cursor.location = (0, 0, 0)
    exporta("parque_garra_mao")


def parque_forca():
    clear()
    p = pecas()
    malha(p["n"], [[(x * a, .1 + y * b, z) for x, y in ((-.45, -.55), (.45, -.55), (.45, .4), (-.45, .4))] for z, a, b in ((0, 1, 1), (.09, 1, 1), (.11, .97, .97))], True, True)
    for x in (-.4, .4):
        for y in (-.4, .45):
            ball(p["o"], (x, y, .112), (.018, .018, .008), seg=12)
    lathe(liso("borracha", (.08, .08, .09), .7), [(0, .17), (.12, .17), (.13, .16), (.13, .12), (.15, .11)], (0, -.25, 0), steps=36)
    lathe(p["v"], [(0, .173), (.07, .173), (.075, .17)], (0, -.25, 0), steps=32)
    for s in (-1, 1):
        caixa(p["v"], (.07, .12, 2.75), (.15 * s, .34, 1.48), .015)
        tube(p["f"], [(.05 * s, .3, .15), (.05 * s, .3, 2.75)], .008)
        tube(p["n"], [(.16 * s, .38, 1.5), (.4 * s, .46, .1)], .022)
    malha(p["c"], [[(x, .33, z) for x in (-.115, .115)] for z in (.15, 2.8)])
    for k in range(10):   # degraus coloridos
        c = (.2 + k * .08, .85 - k * .07, .25)
        z = .42 + k * .235
        malha(liso("faixa%d" % k, c, .4), [[(x, .3275, z + d) for x in (-.112, .112)] for d in (-.05, .05)])
        for s in (-1, 1):
            ball(aceso("luz%d" % (k % 4), CORES[k % 4], 2.0), (.15 * s, .275, z), .017, seg=12)
    # sino
    lathe(p["o"], [(.02, .115), (.04, .11), (.07, .085), (.082, .03), (.1, 0), (.105, -.008), (.095, -.008), (.075, .03)], (0, .29, 2.84), steps=40)
    ball(p["f"], (0, .29, 2.835), .02, seg=14)
    caixa(p["v"], (.44, .16, .06), (0, .34, 2.99), .015)
    estrela(aceso("luz1", CORES[1], 2.2), 0, .25, 3.09, .1)
    pronto("parque_forca")


def parque_marretona():
    """Marreta de madeira: mãos no cabo em z = 0 e z = .2, cabeça em z = .62."""
    clear()
    p = pecas()
    lathe(p["n"], [(0, -.1), (.019, -.1), (.021, -.08), (.0165, -.04), (.0165, .7), (0, .7)], steps=20)
    lathe(mat("madeira_clara", (.78, .55, .3)), [(0, -.15), (.075, -.15), (.085, -.135), (.088, 0), (.085, .135), (.075, .15), (0, .15)], (0, 0, .62), (90, 0, 0), steps=36)
    for s in (-1, 1):
        lathe(p["f"], [(.086, -.012), (.091, -.01), (.091, .01), (.086, .012)], (0, s * .1, .62), (90, 0, 0), steps=36)
    pronto("parque_marretona")


def parque_balcao():
    clear()
    p = pecas()
    vd = liso("vidro", (.8, .92, 1), .04)
    n = 40   # balcão: base com tecido plissado e tampo de madeira
    malha(p["v"], [[(-.95 + 1.9 * k / n, -.42 - (.012 if k % 2 else 0), z) for k in range(n + 1)] for z in (.06, .8)])
    for s in (-1, 1):
        caixa(p["n"], (.06, .5, .86), (.95 * s, -.2, .43), .01)
    caixa(p["n"], (2.04, .58, .05), (0, -.2, .87), .015, 3)
    tube(p["o"], [(-.98, -.47, .845), (.98, -.47, .845)], .012)
    lampadas([(-.93, -.455, .78), (.93, -.455, .78)], .1, .012)
    # estante
    caixa(p["a"], (1.96, .05, 2.0), (0, .5, 1.0), .01)
    for z in (1.0, 1.42, 1.84):
        caixa(p["n"], (1.9, .28, .035), (0, .35, z), .008)
    for s in (-1, 1):
        caixa(p["n"], (.05, .3, 2.2), (.96 * s, .35, 1.1), .01)
    # toldo listrado
    k2 = 14
    for k in range(k2):
        a, b = -1.02 + 2.04 * k / k2, -1.02 + 2.04 * (k + 1) / k2
        malha(p["v"] if k % 2 else p["c"], [[(x, y, z) for x in (a, b)] for y, z in ((.45, 2.42), (.1, 2.38), (-.45, 2.18))])
        malha(p["v"] if k % 2 else p["c"], [[(a + (b - a) * i / 8, -.452, 2.18 - (0 if q == 0 else .03 + .07 * math.sin(math.pi * i / 8))) for i in range(9)] for q in (0, 1)])
    for s in (-1, 1):
        tube(p["o"], [(.97 * s, -.42, .9), (.97 * s, -.42, 2.2)], .018)
    pronto("parque_balcao")


TUDO = {f.__name__: f for f in (parque_bolas, parque_toupeira, parque_toupeirinha, parque_marreta, parque_garra, parque_garra_mao, parque_forca, parque_marretona, parque_balcao)}
if __name__ == "__main__":
    quais = " ".join(sys.argv[sys.argv.index("--") + 1:]).replace(",", " ").split() if "--" in sys.argv else []
    for k, f in TUDO.items():
        if not quais or k in quais:
            f()
