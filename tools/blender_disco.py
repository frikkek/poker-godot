"""A discoteca do porão ("Toca do Grave"): cabine do DJ, caixas de som, globo, canhões de luz, treliça, sofá em U, mesa alta, balcão e queijo.
Uso: "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_disco.py [-- nome,nome]
Saída: poker/assets/models/disco_<nome>.glb. Base em z = 0; a frente é -Y (vira +Z no Godot).
Materiais que o jogo anima pelo nome (discoteca.gd): neon_a, neon_b, painel, tela, cone, lente, prato.
"""
import math
import os
import random
import sys
import bpy
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from blender_cabecas import ball, clear, join, lathe, mat, ring, tube
from blender_estofados import almofada, caixa, malha
from blender_mobilia import fio, grosso, suave
from blender_pavio import aceso, liso, metal
from blender_salao import exporta, novos

TAU = math.tau
PRETO, CROMO = (.045, .042, .055), (.85, .86, .9)


def pronto(nome):
    join(nome, novos(set()))
    exporta("disco_" + nome)


def disco_(m, r, prof, c, rot=(90, 0, 0), chanfro=.004, steps=40):
    lathe(m, [(0, 0), (r - chanfro, 0), (r, chanfro), (r, prof - chanfro), (r - chanfro, prof), (0, prof)], c, rot, steps=steps)


def cabine():
    """2,6 m de largura: frente facetada com vãos de painel de LED, tampo, dois toca-discos, mixer, notebook e fone. Tampo a 0,98."""
    clear()
    pr, esc = liso("laca", PRETO, .22), liso("fosco", (.08, .075, .09), .7)
    cr, na, nb, pa = metal("cromo", CROMO, .18), aceso("neon_a", (1, .1, .6), 2.2), aceso("neon_b", (.1, .75, 1), 2.2), aceso("painel", (.5, .1, .9), 1.0)
    W = 1.3
    frente = [(-W, .28), (-W * .62, -.2), (-W * .22, -.36), (W * .22, -.36), (W * .62, -.2), (W, .28)]
    tr = lambda e, z: [(x * (1 + e / W), y - e, z) for x, y in frente] + [(W * (1 + e / W), .42, z), (-W * (1 + e / W), .42, z)]
    malha(pr, [tr(0, .1), tr(0, .9)], True, True)
    malha(esc, [tr(-.05, 0), tr(-.05, .1)], True, True)   # rodapé recuado
    malha(pr, [tr(.05, .9), tr(.065, .912), tr(.065, .965), tr(.05, .98)], True, True)
    for q in (.905, .12):
        tube(na if q > .5 else nb, [(x, y - .006, q) for x, y in frente], .011)
    for (x0, y0), (x1, y1) in zip(frente, frente[1:]):   # um painel de LED por face, com moldura
        d = (x1 - x0, y1 - y0)
        c = math.hypot(*d)
        u, n = (d[0] / c, d[1] / c), (d[1] / c, -d[0] / c)
        g = math.degrees(math.atan2(d[1], d[0]))
        mx, my = (x0 + x1) / 2, (y0 + y1) / 2
        caixa(cr, (c - .05, .02, .7), (mx + n[0] * .004, my + n[1] * .004, .51), .006, 2, (0, 0, g))
        a, b = .05, c - .05
        P = lambda t, z: (x0 + u[0] * t + n[0] * .0165, y0 + u[1] * t + n[1] * .0165, z)
        malha(pa, [[P(a + (b - a) * i / 8, z) for i in range(9)] for z in (.19, .51, .83)])
    # toca-discos
    for s in (-1, 1):
        cx = s * .62
        caixa(liso("deck", (.16, .16, .18), .35), (.46, .37, .07), (cx, .1, 1.02), .012, 3)
        lathe(cr, [(0, 0), (.152, 0), (.156, .006), (.152, .014), (0, .014)], (cx - .035, .1, 1.055), steps=56)
        lathe(liso("prato", (.03, .03, .035), .25), [(0, .02), (.05, .02), (.052, .019), (.148, .019), (.15, .014)], (cx - .035, .1, 1.055), steps=56)
        for r in (.07, .09, .11, .13):
            ring(liso("sulco", (.1, .1, .11), .3), (cx - .035, .1, 1.0745), r, .0008, (0, 0, 0))
        lathe(liso("selo%d" % (s > 0), ((1, .45, .1), (.2, .8, .7))[s > 0], .5), [(0, .0215), (.045, .0215), (.046, .02)], (cx - .035, .1, 1.055), steps=32)
        ball(cr, (cx - .035, .1, 1.079), (.004, .004, .008), seg=10)
        disco_(cr, .03, .03, (cx + .175, .235, 1.055), (0, 0, 0))   # braço
        tube(cr, [(cx + .175, .235, 1.09), (cx + .17, .12, 1.092), (cx + .12, .03, 1.088), (cx + .085, .015, 1.082)], .0055)
        caixa(pr, (.022, .035, .012), (cx + .075, .008, 1.08), .003, 2, (0, 0, 30))
        caixa(esc, (.022, .13, .006), (cx + .195, .02, 1.057), .001, 1)
        caixa(cr, (.028, .012, .012), (cx + .195, .01, 1.064), .002, 2)
        for q in range(3):
            disco_(aceso("luz_botao", (.2, 1, .5), 1.6), .009, .006, (cx - .19 + q * .03, -.055, 1.054), (0, 0, 0), .001, 14)
    # mixer
    caixa(liso("mixer", (.1, .1, .115), .4), (.34, .36, .08), (0, .1, 1.025), .01, 3)
    for i in range(4):
        x = -.12 + i * .08
        for j in range(3):
            lathe(cr if j else liso("botao%d" % (i % 2), ((1, .3, .3), (.3, .6, 1))[i % 2], .4), [(0, .02), (.008, .02), (.0095, .017), (.011, 0)], (x, .235 - j * .045, 1.065), steps=16)
        caixa(esc, (.012, .1, .003), (x, .03, 1.0655), .001, 1)
        caixa(cr, (.024, .012, .014), (x, .0 + .022 * ((i * 3) % 4), 1.072), .003, 2)
        for q in range(6):
            caixa(aceso("led_%s" % ("v" if q > 4 else "a" if q > 3 else "g"), ((1, .1, .05), (1, .7, .1), (.15, 1, .3))[0 if q > 4 else 1 if q > 3 else 2], 1.8), (.006, .009, .003), (x + .03, .13 + q * .013, 1.066), .0005, 1)
    caixa(cr, (.03, .012, .014), (.02, -.055, 1.072), .003, 2)
    # notebook num suporte
    for s in (-1, 1):
        tube(cr, [(s * .14, .39, .98), (s * .14, .36, 1.2), (s * .14, .24, 1.215)], .006)
    caixa(liso("note", (.6, .61, .65), .3), (.34, .23, .014), (0, .32, 1.222), .005, 3)
    caixa(liso("note", (.6, .61, .65), .3), (.34, .012, .225), (0, .2, 1.335), .005, 3, (14, 0, 0))
    malha(aceso("tela", (.2, .5, 1), 1.3), [[(x, .2075 + (z - 1.335) * -.25 , z) for x in (.155, -.155)] for z in (1.245, 1.43)])
    for r in range(4):
        for c in range(10):
            caixa(esc, (.024, .017, .003), (-.13 + c * .029, .29 + r * .022, 1.23), .001, 1)
    # fone pendurado no canto
    tube(pr, [(1.02 + math.cos(a) * .075, .1, 1.06 + math.sin(a) * .08) for a in [math.pi * i / 16 for i in range(17)]], .0085)
    for s in (-1, 1):
        lathe(pr, [(0, 0), (.036, 0), (.04, .008), (.036, .028), (0, .03)], (1.02 + s * .078, .1, 1.035), (0, 90 * s, 0), steps=28)
        ring(na, (1.02 + s * .105, .1, 1.035), .024, .003, (0, 90, 0))
    pronto("cabine")


def caixa_som():
    """Pilha de som: dois graves embaixo e a cabeça com corneta em cima (0,84 x 0,66 x 2,05)."""
    clear()
    pr, tela = liso("caixa_preta", (.055, .052, .06), .6), liso("tela_metal", (.13, .13, .14), .5)
    cr, bo, na = metal("cromo", CROMO, .2), liso("borracha", (.03, .03, .035), .5), aceso("neon_a", (1, .1, .6), 2.0)
    co = liso("cone", (.1, .1, .115), .45)
    def alto(x, z, r, y):
        lathe(cr, [(r * 1.0, 0), (r * 1.1, .004), (r * 1.1, .014), (r * 1.02, .018)], (x, y, z), (90, 0, 0), steps=48)
        for k in range(8):
            a = TAU * k / 8 + .2
            ball(cr, (x + math.cos(a) * r * 1.05, y - .018, z + math.sin(a) * r * 1.05), (.006, .004, .006), seg=8)
        lathe(bo, [(r * 1.0, .006), (r * .94, .02), (r * .86, .02), (r * .82, .008)], (x, y, z), (90, 0, 0), steps=48)
        lathe(co, [(r * .83, .008), (r * .5, -.035), (r * .3, -.05), (r * .3, -.045), (r * .22, -.02), (0, -.012)], (x, y, z), (90, 0, 0), steps=48)
    for z0, h in ((.02, .72), (.75, .72)):
        caixa(pr, (.84, .62, h - .02), (0, .02, z0 + h / 2), .022, 3)
        ring(na, (0, -.3, z0 + h / 2), .305, .008, (90, 0, 0))
        alto(0, z0 + h / 2, .265, -.292)
        for s in (-1, 1):
            for w in (-1, 1):
                caixa(cr, (.07, .07, .07), (s * .392, -.262, z0 + h / 2 + w * (h / 2 - .048)), .02, 3)
            caixa(bo, (.02, .16, .06), (s * .42, .02, z0 + h * .7), .008, 2)
    caixa(pr, (.8, .5, .56), (0, .06, 1.76), .02, 3)
    for s in (-1, 1):
        alto(s * .25, 1.64, .115, -.192)
    L = []   # corneta
    for t in range(9):
        k = t / 8
        w, h, y = .04 + .3 * k ** 1.6, .02 + .085 * k ** 1.6, -.02 - .175 * k
        L.append([(math.copysign(abs(math.cos(a)) ** .35, math.cos(a)) * w, y, 1.9 + math.copysign(abs(math.sin(a)) ** .35, math.sin(a)) * h) for a in [TAU * i / 40 for i in range(40)]])
    malha(bo, L, True)
    tube(na, [(x, -.197, z) for x, _, z in L[-1]] + [(L[-1][0][0], -.197, L[-1][0][2])], .006)
    for i in range(2):
        caixa(cr, (.16, .004, .03), (0, -.192, 1.53), .002, 1)
    pronto("caixa_som")


def globo():
    """Globo espelhado de 0,8 m: cada espelhinho é uma face de verdade, virada um tiquinho para um lado. Centro na origem."""
    clear()
    random.seed(4)
    R, es = .4, metal("espelho", (.95, .95, 1), .06)
    ball(liso("miolo_globo", (.08, .08, .1), .5), (0, 0, 0), R * .985, seg=32)
    n = 26
    q = []
    for i in range(n):
        f0, f1 = math.pi * (i + .06) / n - math.pi / 2, math.pi * (i + .94) / n - math.pi / 2
        m = max(4, round(TAU * R * math.cos((f0 + f1) / 2) / (math.pi * R / n)))
        for k in range(m):
            a0, a1 = TAU * (k + .06) / m, TAU * (k + .94) / m
            e = [random.uniform(-.0035, .0035) for _ in range(2)]
            q.append([(math.cos(a) * math.cos(f) * (R + e[0] * s + e[1] * t), math.sin(a) * math.cos(f) * (R + e[0] * s + e[1] * t), math.sin(f) * (R + e[0] * s + e[1] * t)) for a, f, s, t in ((a0, f0, -1, -1), (a1, f0, 1, -1), (a1, f1, 1, 1), (a0, f1, -1, 1))])
    me = bpy.data.meshes.new("e")
    me.from_pydata([v for f in q for v in f], [], [tuple(range(i * 4, i * 4 + 4)) for i in range(len(q))])
    o = bpy.data.objects.new("e", me)
    bpy.context.collection.objects.link(o)
    me.materials.append(es)
    cr = metal("cromo", CROMO, .2)
    lathe(cr, [(0, .39), (.06, .392), (.062, .41), (.02, .43), (.012, .47), (0, .47)], steps=24)
    pronto("globo")


def canhao():
    """Cabeça móvel: a base e o garfo num modelo (canhao_base) e a cabeça noutro, com a lente em -Y e o eixo na origem."""
    clear()
    pr, cr = liso("canhao", (.07, .07, .085), .4), metal("cromo", CROMO, .2)
    caixa(pr, (.26, .26, .09), (0, 0, .3), .016, 3)
    caixa(aceso("tela", (.2, .5, 1), 1.0), (.09, .004, .03), (0, -.131, .3), .001, 1)
    lathe(cr, [(.1, .25), (.105, .238), (.095, .232), (0, .232)], steps=32)
    caixa(pr, (.27, .11, .04), (0, 0, .21), .014, 3)
    for s in (-1, 1):
        grosso(pr, [(s * .125, 0, .21), (s * .132, 0, .1), (s * .13, 0, 0)], [.03, .034, .032], 14)
        disco_(cr, .022, .012, (s * .158, 0, 0), (0, 90 * s, 0), .002, 20)
    pronto("canhao_base")
    clear()
    pr, cr = liso("canhao", (.07, .07, .085), .4), metal("cromo", CROMO, .2)
    lathe(pr, [(0, .15), (.05, .148), (.075, .13), (.085, .08), (.086, -.06), (.094, -.075), (.094, -.12), (.086, -.125), (.08, -.11), (.0, -.1)], rot=(-90, 0, 0), steps=40)
    for k in range(5):
        ring(liso("aleta", (.12, .12, .14), .5), (0, .03 + k * .02, 0), .086 - .002 * k, .0035, (90, 0, 0))
    lathe(aceso("lente", (1, 1, 1), 3.0), [(0, -.118), (.04, -.115), (.072, -.106), (.079, -.1)], rot=(-90, 0, 0), steps=32)
    ring(cr, (0, -.122, 0), .083, .005, (90, 0, 0))
    pronto("canhao")


def trelica():
    """Treliça quadrada de alumínio, 2 m (ao longo de X), centro na origem."""
    clear()
    cr, h = metal("aluminio", (.72, .73, .77), .3), .13
    for y in (-h, h):
        for z in (-h, h):
            tube(cr, [(-1, y, z), (1, y, z)], .02)
    n = 6
    for k in range(n):
        a, b = -1 + 2 * k / n, -1 + 2 * (k + 1) / n
        s = 1 if k % 2 else -1
        for f in (-h, h):
            tube(cr, [(a, f, -h * s), (b, f, h * s)], .009)
            tube(cr, [(a, -h * s, f), (b, h * s, f)], .009)
    for x in (-.985, .985):
        for y in (-h, h):
            tube(cr, [(x, y, -h), (x, y, h)], .012)
            tube(cr, [(x, -h, y), (x, h, y)], .012)
    pronto("trelica")


def sofa():
    """Sofá curvo de camarote (arco de 150 graus, raio 1,15 no assento), assento a 0,42; aberto para -Y."""
    clear()
    ve, vv, esc = mat("veludo", (.3, .06, .42)), mat("veludo_vivo", (.75, .2, .75)), liso("laca", PRETO, .3)
    na, A0, A1 = aceso("neon_b", (.1, .75, 1), 2.0), math.radians(15), math.radians(165)
    def arco(m, perfil, n=60, a0=A0, a1=A1, tampas=True):
        malha(m, [[(math.cos(a) * r, math.sin(a) * r, z) for r, z in perfil] for a in [a0 + (a1 - a0) * i / n for i in range(n + 1)]], True, tampas)
    arco(esc, [(.92, .03), (1.5, .03), (1.5, .26), (.92, .26)])
    arco(esc, [(1.36, .26), (1.52, .26), (1.55, .9), (1.44, .9)])
    tube(na, [(math.cos(a) * .905, math.sin(a) * .905, .07) for a in [A0 + (A1 - A0) * i / 60 for i in range(61)]], .012)
    tube(na, [(math.cos(a) * 1.5, math.sin(a) * 1.5, .925) for a in [A0 + (A1 - A0) * i / 60 for i in range(61)]], .01)
    N = 5
    for k in range(N):   # almofadas com gomos no encosto
        a0, a1 = A0 + (A1 - A0) * (k + .012) / N, A0 + (A1 - A0) * (k + .988) / N
        arco(ve, [(.88, .27), (.862, .33), (.872, .385), (.92, .418), (1.1, .43), (1.3, .422), (1.36, .4), (1.36, .27)], 14, a0, a1)
        tube(vv, [(math.cos(a) * .872, math.sin(a) * .872, .392) for a in [a0 + (a1 - a0) * i / 14 for i in range(15)]], .006)
        for g in range(4):
            b0, b1 = a0 + (a1 - a0) * (g + .03) / 4, a0 + (a1 - a0) * (g + .97) / 4
            L = []
            for i in range(9):
                t = i / 8
                fofo = .055 * (1 - (2 * t - 1) ** 4) ** .5
                a = b0 + (b1 - b0) * t
                L.append([(math.cos(a) * r, math.sin(a) * r, z) for r, z in ((1.38, .42), (1.335 - fofo, .47), (1.33 - fofo, .62), (1.355 - fofo, .78), (1.4 - fofo * .6, .87), (1.45, .895), (1.47, .85), (1.44, .43))])
            malha(ve, L, True, True)
    pronto("sofa")


def mesa_alta():
    """Mesinha redonda de balada com tampo aceso (0,62 de altura, raio 0,34)."""
    clear()
    cr, na = metal("cromo", CROMO, .18), aceso("neon_a", (1, .1, .6), 1.8)
    lathe(cr, [(0, 0), (.24, 0), (.25, .008), (.23, .02), (.05, .04), (.034, .07), (.03, .3), (.034, .53), (.09, .575), (0, .575)], steps=48)
    lathe(liso("laca", PRETO, .15), [(0, .575), (.33, .575), (.345, .585), (.345, .605), (.335, .618), (0, .62)], steps=64)
    ring(na, (0, 0, .595), .347, .007, (0, 0, 0))
    ring(na, (0, 0, .05), .06, .006, (0, 0, 0))
    pronto("mesa_alta")


def balcao():
    """Balcão da balada (2,4 m): frente em ripas acesas, tampo a 0,96 e a prateleira das garrafas atrás é outra peça."""
    clear()
    pr, na, nb, cr = liso("laca", PRETO, .18), aceso("neon_a", (1, .1, .6), 2.0), aceso("neon_b", (.1, .75, 1), 2.0), metal("cromo", CROMO, .18)
    caixa(pr, (2.4, .5, .86), (0, 0, .49), .02, 3)
    caixa(liso("fosco", (.08, .075, .09), .7), (2.3, .44, .08), (0, .01, .04), .005, 1)
    caixa(pr, (2.56, .66, .06), (0, -.02, .945), .02, 4)
    tube(na, [(-1.27, -.35, .945), (1.27, -.35, .945)], .009)
    for k in range(24):
        x = -1.15 + k * .1
        L = [[(x + dx, y, z) for dx, y in ((-.036, -.25), (-.02, -.285), (.02, -.285), (.036, -.25))] for z in (.12, .16, .82, .86)]
        malha(liso("ripa", (.13, .1, .17), .3), L)
        caixa(nb, (.008, .004, .66), (x + .05, -.252, .49), .001, 1)
    tube(cr, [(-1.2, -.42, .16), (1.2, -.42, .16)], .018)
    for x in (-1.0, 0, 1.0):
        tube(cr, [(x, -.27, .16), (x, -.42, .16)], .012)
    pronto("balcao")
    clear()   # prateleira de parede: três andares de acrílico aceso sobre espelho
    pr, na, nb, cr = liso("laca", PRETO, .18), aceso("neon_a", (1, .1, .6), 2.0), aceso("neon_b", (.1, .75, 1), 2.0), metal("cromo", CROMO, .18)
    caixa(pr, (2.4, .05, 1.5), (0, .02, .75), .01, 2)
    malha(metal("espelho", (.7, .72, .8), .08), [[(x, -.0065, z) for x in (-1.14, 1.14)] for z in (.06, 1.44)])
    for k, z in enumerate((.12, .58, 1.04)):
        caixa(nb if k % 2 else na, (2.24, .2, .022), (0, -.105, z), .004, 2)
    for x in (-1.15, 0, 1.15):
        caixa(cr, (.02, .2, 1.4), (x, -.105, .74), .004, 1)
    pronto("prateleira")


def queijo():
    """Palquinho redondo aceso para dançar em cima (raio 0,75, 0,3 de altura), com degrau e guarda-corpo baixo atrás."""
    clear()
    pr, cr, nb, na = liso("laca", PRETO, .2), metal("cromo", CROMO, .18), aceso("neon_b", (.1, .75, 1), 1.6), aceso("neon_a", (1, .1, .6), 2.0)
    lathe(pr, [(0, 0), (.72, 0), (.75, .02), (.75, .07), (.73, .08), (.73, .24), (.75, .25), (.75, .285), (.735, .3), (.66, .3)], steps=72)
    lathe(aceso("painel", (.5, .1, .9), 1.0), [(0, .3), (.66, .3)], steps=72)
    ring(cr, (0, 0, .3), .662, .008, (0, 0, 0))
    for k in range(40):
        a = TAU * k / 40
        ball(na if k % 2 else nb, (math.cos(a) * .733, math.sin(a) * .733, .16), (.022, .022, .022), seg=10)
    c = [(math.cos(a) * .69, math.sin(a) * .69) for a in [math.radians(20 + 140 * i / 24) for i in range(25)]]
    tube(cr, [(x, y, .98) for x, y in c], .02)
    tube(cr, [(x, y, .64) for x, y in c], .009)
    for i in (0, 8, 16, 24):
        tube(cr, [(c[i][0], c[i][1], .3), (c[i][0], c[i][1], .98)], .016)
    pronto("queijo")


def fumaca():
    """Máquina de fumaça de chão."""
    clear()
    pr, cr = liso("canhao", (.07, .07, .085), .4), metal("cromo", CROMO, .25)
    caixa(pr, (.22, .34, .17), (0, 0, .115), .016, 3)
    for k in range(6):
        caixa(liso("fosco", (.02, .02, .025), .7), (.15, .004, .006), (0, .171, .08 + k * .014), .001, 1)
    lathe(cr, [(.016, 0), (.026, .02), (.024, .05), (.013, .055), (.011, .0)], (0, -.17, .13), (90, 0, 0), steps=24)
    tube(cr, [(-.11, 0, .19), (-.1, 0, .27), (.1, 0, .27), (.11, 0, .19)], .009)
    for x in (-.08, .08):
        for y in (-.12, .12):
            disco_(pr, .018, .03, (x, y, 0), (0, 0, 0), .002, 14)
    pronto("fumaca")


TUDO = {f.__name__.rstrip("_"): f for f in (cabine, caixa_som, globo, canhao, trelica, sofa, mesa_alta, balcao, queijo, fumaca)}
if __name__ == "__main__":
    quais = " ".join(sys.argv[sys.argv.index("--") + 1:]).replace(",", " ").split() if "--" in sys.argv else []
    for k, f in TUDO.items():
        if not quais or k in quais:
            f()
