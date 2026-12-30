"""Mobília do salão em detalhe: mesas do salão, luminárias, coluna, plantas, balcão, cortina. Modelos próprios, feitos por código.
Uso: "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_mobilia.py [-- nomes]
Saída: poker/assets/models/<nome>.glb, mesmos tamanhos e origens dos antigos (de blender_modelos.py).
Cores do feltro vêm do jogo pelo nome do material (feltro). Blender +Y vira -Z no Godot.
"""
import math
import os
import random
import sys
import bpy
import bmesh
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from blender_cabecas import ball, blob, clear, join, lathe, link, mat, ring, tube
from blender_estofados import almofada, caixa, grosso, malha, suave
from blender_itens import placa
from blender_moveis_casa import cena, gira, novos, almofadado
from blender_pavio import aceso, liso, metal
from blender_quintal import fio, folhas, galho, pedrinha
from blender_salao import exporta
TAU = math.tau
MADEIRA, ESCURA, COURO = (.58, .38, .25), (.4, .24, .16), (.38, .24, .18)
OURO = (.95, .82, .56)


def mats():
    return mat("madeira", MADEIRA), mat("madeira_escura", ESCURA), mat("couro", COURO), metal("latao", OURO, .25), mat("feltro", (.25, .58, .4))


def gomos(n, k):
    return lambda v: Vector((v.x * (1 + k * math.cos(math.atan2(v.y, v.x) * n)), v.y * (1 + k * math.cos(math.atan2(v.y, v.x) * n)), v.z))


# contornos fechados (x, y), no sentido anti-horário

def elipse(a, b, n=96):
    return [(math.cos(TAU * i / n) * a, math.sin(TAU * i / n) * b) for i in range(n)]


def quadrado(a, r, n=8):
    out = []
    for sx, sy, g in ((1, -1, -90), (1, 1, 0), (-1, 1, 90), (-1, -1, 180)):
        for k in range(n + 1):
            t = math.radians(g + 90 * k / n)
            out.append((sx * (a - r) + math.cos(t) * r, sy * (a - r) + math.sin(t) * r))
        ax, ay = out[-1]
    fim = []   # pontos no meio dos lados, para a tacha e o friso
    for i, p in enumerate(out):
        q = out[(i + 1) % len(out)]
        d = math.dist(p, q)
        m = max(1, int(d / .06))
        fim += [(p[0] + (q[0] - p[0]) * k / m, p[1] + (q[1] - p[1]) * k / m) for k in range(m)]
    return fim


def fora(cont, d):
    """Contorno empurrado d para fora."""
    n, out = len(cont), []
    for i, p in enumerate(cont):
        a, b = Vector(cont[i - 1]), Vector(cont[(i + 1) % n])
        t = (b - a).normalized()
        out.append((p[0] + t.y * d, p[1] - t.x * d))
    return out


def volta(m, cont, perfil, abre=None):
    """Perfil (quanto para fora, altura) corrido em volta do contorno. abre = (i0, i1) só um trecho."""
    ln = [[(x, y, z) for x, y in fora(cont, d)] for d, z in perfil]
    if abre:
        ln = [l[abre[0]:abre[1]] for l in ln]
    return malha(m, ln, abre is None)


def tampa(m, cont, z):
    bm = bmesh.new()
    f = bm.faces.new([bm.verts.new((x, y, z)) for x, y in cont])
    f.normal_update()
    if f.normal.z < 0:
        f.normal_flip()
    return link("p", bm, m, False)


def igual(cont, n, fecha=True):
    """n pontos à mesma distância no contorno, com a direção para fora."""
    P = [Vector(p) for p in cont] + ([Vector(cont[0])] if fecha else [])
    ac = [0]
    for a, b in zip(P, P[1:]):
        ac.append(ac[-1] + (b - a).length)
    out, j = [], 0
    for i in range(n):
        s = ac[-1] * i / (n if fecha else n - 1)
        while j < len(P) - 2 and ac[j + 1] < s:
            j += 1
        t = (P[j + 1] - P[j]).normalized()
        p = P[j] + t * (s - ac[j])
        out.append((p.x, p.y, t.y, -t.x))
    return out


def acolchoado(cont, z, r=.09, couro=None, la=None, abre=None, tachas=100):
    """Borda de couro gorda com costura e tachas de latão."""
    volta(couro, cont, [(-r * .98, z - .03), (-r, z - .012), (-r * .93, z + .02), (-r * .68, z + .046), (-r * .3, z + .063), (0, z + .069), (r * .32, z + .063), (r * .7, z + .044), (r * .95, z + .016), (r, z - .014), (r * .97, z - .04), (r * .85, z - .055)], abre)
    c2 = mat("costura", (.93, .82, .6))
    for d, h in ((-r * .42, .0585), (r * .42, .0575)):
        q = fora(cont, d)
        q = q[abre[0]:abre[1]] if abre else q + q[:1]
        k = [q[i] for i in range(0, len(q))]
        fio(c2, [(x, y, z + h + .001) for x, y in k], .0022, 5)
    e = fora(cont, r * .99)
    e = e[abre[0]:abre[1]] if abre else e
    for x, y, nx, ny in igual(e, tachas, abre is None):
        ball(la, (x, y, z - .028), .0062, seg=8)


def saia(cont, z1, z0, md, d2, la, painel=16, naipes=True):
    """Saia de madeira com frisos e almofadas entalhadas; naipes de latão no meio de cada uma."""
    volta(md, cont, [(-.05, z1), (.028, z1), (.036, z1 - .008), (.034, z1 - .018), (.02, z1 - .026), (.004, z1 - .03), (0, z1 - .036), (0, z0 + .03), (.008, z0 + .022), (.024, z0 + .014), (.026, z0 + .004), (.018, z0 - .004), (-.05, z0 - .006)])
    volta(la, cont, [(.0, z0 + .03), (.006, z0 + .034), (.007, z0 + .038), (0, z0 + .042)])
    zc, h = (z1 + z0) / 2 + .003, (z1 - z0) - .09
    per = sum(math.dist(a, b) for a, b in zip(cont, cont[1:] + cont[:1]))
    w = per / painel * .8
    if h < .02:
        return
    for i, (x, y, nx, ny) in enumerate(igual(cont, painel)):
        mt = Matrix.Translation((x, y, zc)) @ Matrix.Rotation(math.atan2(nx, -ny), 4, "Z")
        o = [malha(d2, [[(a * k, -e, b * k2) for a, b in ((-w / 2, 0), (-w / 2 + h / 2, -h / 2), (w / 2 - h / 2, -h / 2), (w / 2, 0), (w / 2 - h / 2, h / 2), (-w / 2 + h / 2, h / 2))] for k, k2, e in ((1, 1, -.004), (1, 1, .004), (.95, .72, .009))], True, True)]
        if naipes:
            o += naipe(la, i % 4, h * .52, .011)
        for q in o:
            q.data.transform(mt)


def naipe(m, k, t, y):
    """Naipe em relevo (0 ouros, 1 copas, 2 paus, 3 espadas), tamanho t, virado para -Y."""
    if k == 0:
        c = [(0, 1), (.7, 0), (0, -1), (-.7, 0)]
    elif k in (1, 3):
        c = []
        for i in range(24):
            a = TAU * i / 24
            x, z = 16 * math.sin(a) ** 3, 13 * math.cos(a) - 5 * math.cos(2 * a) - 2 * math.cos(3 * a) - math.cos(4 * a)
            c.append((x / 16 * .9, z / 16 * (1 if k == 1 else -1) + .05))
    else:
        c = None
    s = t / 2
    pl = lambda cc: malha(m, [[(x * s * f, -y + d, z * s * f) for x, z in cc] for f, d in ((1, 0), (1, -.002), (.8, -.0035))], True, True)
    if c is not None:
        o = [pl(c)]
    else:
        o = [ball(m, (dx * s, -y, dz * s), (s * .46, .004, s * .46), seg=10) for dx, dz in ((0, .5), (-.5, -.12), (.5, -.12))]
    if k in (2, 3):
        o.append(pl([(-.3, -1), (.3, -1), (.06, -.2), (-.06, -.2)]))
    return o


def pedestal_(h, md, d2, la, R=.5):
    """Pé central: urna com gomos e quatro pernas de voluta."""
    s = h / .67
    Z = lambda p: [(r, z * s) for r, z in p]
    lathe(d2, Z([(0, .67), (.34, .67), (.35, .655), (.33, .64), (.22, .62), (.17, .6)]), steps=48)
    lathe(md, Z([(.15, .605), (.135, .575), (.15, .54), (.19, .47), (.205, .4), (.18, .32), (.13, .26), (.11, .23)]), steps=84, warp=gomos(12, .045))
    for z, r in ((.6, .165), (.235, .125)):
        lathe(la, Z([(r * .75, z - .011), (r, z - .007), (r * 1.03, z), (r, z + .007), (r * .75, z + .011)]), steps=44)
    lathe(d2, Z([(.11, .23), (.15, .215), (.185, .19), (.185, .16), (.15, .135), (0, .13)]), steps=44)
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        c, q = math.cos(a), math.sin(a)
        P = suave([(c * r * R / .5, q * r * R / .5, z * s) for r, z in ((.1, .175), (.2, .21), (.32, .185), (.42, .1), (.49, .055))], 7)
        n = len(P) - 1
        grosso(md, P, [(.044 - .02 * i / n, .058 - .03 * i / n) for i in range(n + 1)], 16)
        ball(la, (c * .52 * R / .5, q * .52 * R / .5, .03), .031, seg=18)
        for g in (-.6, 0, .6):
            b = a + g
            fio(la, suave([(c * .475 * R / .5, q * .475 * R / .5, .066), (c * .51 * R / .5 + math.cos(b) * .02, q * .51 * R / .5 + math.sin(b) * .02, .064), (c * .52 * R / .5 + math.cos(b) * .034, q * .52 * R / .5 + math.sin(b) * .034, .026)], 4), .0075, 8)


def fichas(cores, x, y, z, n, r=.027):
    """Pilha de fichas com as marcas brancas na borda."""
    w = liso("ficha_marca", (.96, .95, .9), .5)
    m = cores
    for i in range(n):
        dx, dy = random.uniform(-.0015, .0015), random.uniform(-.0015, .0015)
        lathe(m, [(0, 0), (r * .96, 0), (r, .0008), (r, .0052), (r * .96, .006), (0, .006)], (x + dx, y + dy, z + i * .0061), steps=22)
        g = random.uniform(0, TAU)
        for k in range(6):
            a = g + TAU * k / 6
            caixa(w, (.0012, .0085, .0046), (x + dx + math.cos(a) * r, y + dy + math.sin(a) * r, z + i * .0061 + .003), 0, 1, (0, 0, math.degrees(a)))


CORES = [("ficha_0", (.85, .1, .1)), ("ficha_1", (.12, .28, .8)), ("ficha_2", (.1, .5, .22)), ("ficha_3", (.06, .06, .07)), ("ficha_4", (.93, .7, .15))]


def cartas(x, y, z, n, g=0.0, cor=(.7, .1, .12)):
    antes = cena()
    placa_ = lambda m, w, h, e, zz: caixa(m, (w, h, e), (0, 0, zz), .0005, 1)
    placa_(mat("papel", (.97, .96, .92)), .062, .088, n * .0006, n * .0003)
    placa_(liso("baralho", cor, .5), .056, .082, .0004, n * .0006 + .0002)
    gira(novos(antes), Matrix.Translation((x, y, z)) @ Matrix.Rotation(g, 4, "Z"))


# ---------------------------------------------------------------- mesas do salão

def mesa_poker():
    random.seed(2)
    md, d2, co, la, fe = mats()
    cl = mat("madeira_clara", (.77, .58, .38))
    ct = elipse(1.3, 1.0)
    tampa(fe, elipse(1.2, .9), .845)
    volta(cl, ct, [(-.13, .842), (-.125, .85), (-.12, .853), (-.045, .853), (-.04, .848), (-.04, .83)])   # pista das fichas
    volta(la, ct, [(-.134, .844), (-.13, .849), (-.124, .849), (-.122, .844)])
    acolchoado(fora(ct, .055), .862, .095, co, la, tachas=120)
    saia(fora(ct, .055), .81, .655, md, d2, la, 20)
    volta(mat("linha", (.98, .9, .58)), elipse(1.0, .7), [(0, .8455), (.004, .8465), (.009, .8465), (.013, .8455)])
    for i in range(6):   # porta-copos embutidos
        a = TAU * i / 6 + math.pi / 6
        x, y = math.cos(a) * 1.355, math.sin(a) * 1.055
        lathe(la, [(.036, .9), (.037, .934), (.045, .937), (.05, .933), (.05, .92)], (x, y, 0), steps=28)
        lathe(liso("fundo_copo", (.06, .05, .045), .6), [(0, .905), (.036, .905), (.0365, .932)], (x, y, 0), steps=24)
        for k in range(3):
            fichas(liso(*CORES[(i + k) % 5], .45), math.cos(a + .25 + k * .055) * 1.205, math.sin(a + .25 + k * .055) * .905, .853, 4 + (i * 3 + k * 5) % 6, .026)
        cartas(math.cos(a) * .98, math.sin(a) * .68, .846, 2, a + math.pi / 2 + .1)
    for k in range(5):   # cartas do meio, botão e pote
        cartas(-.16 + k * .08, .02, .846, 2, 0, (.96, .95, .9) if k < 3 else (.7, .1, .12))
    for k, (x, y, n) in enumerate(((-.05, -.17, 7), (.02, -.2, 5), (.06, -.14, 9), (-.1, -.22, 3))):
        fichas(liso(*CORES[k], .45), x, y, .846, n)
    lathe(liso("dealer", (.96, .95, .9), .3), [(0, 0), (.034, 0), (.036, .004), (.034, .009), (0, .009)], (.45, -.45, .846), steps=28)
    pedestal_(.67, md, d2, la, .62)
    exporta("mesa_poker")


def mesa_domino():
    random.seed(5)
    md, d2, co, la, fe = mats()
    ct = quadrado(.73, .1)
    tampa(fe, quadrado(.67, .06), .845)
    acolchoado(ct, .845, .07, co, la, tachas=96)
    saia(ct, .8, .67, md, d2, la, 12, True)
    for x in (-1, 1):   # cantoneiras e pernas torneadas
        for y in (-1, 1):
            X, Y = .625 * x, .625 * y
            caixa(md, (.13, .13, .13), (X, Y, .635), .012, 3)
            for q in ((0, -1), (0, 1), (1, 0), (-1, 0)):
                ball(la, (X + q[0] * .066, Y + q[1] * .066, .635), (.018, .018, .018), seg=12)
            lathe(md, [(.05, .57), (.062, .56), (.062, .545), (.04, .53), (.036, .515), (.05, .49), (.06, .45), (.056, .38), (.04, .25), (.031, .15), (.029, .12)], (X, Y, 0), steps=48, warp=gomos(10, .04))
            for z, r in ((.53, .044), (.115, .036)):
                lathe(la, [(r * .7, z - .009), (r, z - .006), (r, z + .006), (r * .7, z + .009)], (X, Y, 0), steps=28)
            lathe(d2, [(.028, .11), (.042, .09), (.052, .06), (.05, .03), (.036, .012), (.03, 0), (0, 0)], (X, Y, 0), steps=28)
    # partida começada: pedras de dominó
    mf, pt = liso("marfim", (.97, .94, .85), .3), liso("preto", (.05, .05, .055), .5)
    PINO = {0: [], 1: [(0, 0)], 2: [(-1, -1), (1, 1)], 3: [(-1, -1), (0, 0), (1, 1)], 4: [(-1, -1), (1, 1), (-1, 1), (1, -1)], 5: [(-1, -1), (1, 1), (-1, 1), (1, -1), (0, 0)], 6: [(-1, -1), (-1, 0), (-1, 1), (1, -1), (1, 0), (1, 1)]}
    def pedra(x, y, g, a, b, pe=False):
        antes = cena()
        caixa(mf, (.05, .1, .013), (0, 0, .0065), .0035, 3)
        caixa(pt, (.04, .0016, .0006), (0, 0, .0131), 0)
        for v, s in ((a, 1), (b, -1)):
            for px, py in PINO[v]:
                lathe(pt, [(0, .0004), (.0045, .0002), (.005, 0)], (px * .013, s * .025 + py * .013, .013), steps=10)
        m = Matrix.Translation((x, y, .846)) @ Matrix.Rotation(math.radians(g), 4, "Z")
        if pe:
            m = Matrix.Translation((x, y, .896)) @ Matrix.Rotation(math.radians(g), 4, "Z") @ Matrix.Rotation(math.radians(82), 4, "X")
        gira(novos(antes), m)
    x = -.31
    for a, b in ((6, 4), (4, 4), (4, 2), (2, 5), (5, 5), (5, 1), (1, 3)):
        if a == b:
            pedra(x + .026, 0, 0, a, b)
            x += .054
        else:
            pedra(x + .051, 0, 90, a, b)
            x += .104
    pedra(x - .078, .078, 0, 6, 3)
    for k in range(4):
        for i in range(5):
            u = -.13 + i * .057
            X, Y, g = ((u, -.5, 180), (.5, u, 270), (u, .5, 0), (-.5, u, 90))[k]
            pedra(X, Y, g, (i * 2 + k) % 7, (i + k * 3) % 7, True)
    exporta("mesa_domino")


def mesa_cartada():
    random.seed(6)
    md, d2, co, la, fe = mats()
    ct = elipse(1.18, 1.18)
    tampa(fe, elipse(1.1, 1.1), .845)
    acolchoado(ct, .862, .09, co, la, tachas=110)
    saia(ct, .81, .665, md, d2, la, 20, False)
    cols = [liso("cor_cartada_%d" % i, c, .45) for i, c in enumerate(((.98, .72, .3), (.72, .42, .86), (.3, .76, .8), (.92, .35, .4)))]
    for i in range(20):   # joias coloridas na saia
        x, y, nx, ny = igual(ct, 20)[i]
        ball(la, (x + nx * .008, y + ny * .008, .7405), (.02, .02, .02), seg=14)
        ball(cols[i % 4], (x + nx * .018, y + ny * .018, .7405), .0145, seg=12)
    volta(la, elipse(1.0, 1.0), [(0, .8455), (.003, .8465), (.007, .8465), (.01, .8455)])
    for i in range(4):   # roda das quatro cores no feltro
        a0, a1 = math.pi / 2 * i + .06, math.pi / 2 * (i + 1) - .06
        n = 20
        malha(cols[i], [[(math.cos(a0 + (a1 - a0) * k / n) * r, math.sin(a0 + (a1 - a0) * k / n) * r, .8465) for k in range(n + 1)] for r in (.52, .575)])
        b = (a0 + a1) / 2
        malha(cols[i], [[(math.cos(b + s * .06) * r, math.sin(b + s * .06) * r, .8465) for s, r in ((-1, .6), (0, .66), (1, .6))], [(math.cos(b) * .6, math.sin(b) * .6, .8465)] * 3])
    w = liso("carta_branca", (.97, .96, .93), .45)
    def carta(x, y, z, g, c, pe=False, lado=0):
        antes = cena()
        for m, a, b, h in ((w, .066, .1, .0012), (cols[c], .056, .09, .0016)):
            cont = quadrado(.5, .12, 4)
            malha(m, [[(p[0] * a, p[1] * b, zz) for p in cont] for zz in (0, h)], True, True)
        o = lathe(w, [(0, .0019), (.022, .0018)], steps=22, warp=lambda v: Vector((v.x * .8 + v.y * .35, v.y * 1.25, v.z)))
        m = Matrix.Translation((x, y, z)) @ Matrix.Rotation(g, 4, "Z")
        if pe:
            m = m @ Matrix.Rotation(math.radians(72), 4, "X") @ Matrix.Rotation(lado, 4, "Z") @ Matrix.Translation((0, .05, 0))
        gira(novos(antes), m)
    for i in range(6):
        carta(-.1 + random.uniform(-.01, .01), random.uniform(-.01, .01), .846 + i * .0017, random.uniform(-.5, .5), i % 4)
    for i in range(16):
        carta(.1, 0, .846 + i * .0017, .02 * (i % 3), 3)
    for k in range(8):
        a = TAU * k / 8
        for i in range(4):
            carta(math.cos(a) * .86, math.sin(a) * .86, .85 + i * .0012, a + math.pi / 2 + math.pi, (i + k) % 4, True, (i - 1.5) * -.22)
    pedestal_(.67, md, d2, la, .66)
    exporta("mesa_cartada")


def mesa_blackjack():
    """Meia-lua: jogadores no lado curvo (-Y no Blender = +Z no Godot), banca no lado reto."""
    random.seed(8)
    md, d2, co, la, fe = mats()
    cl = mat("madeira_clara", (.77, .58, .38))
    rx, ry, cy = 1.3, 1.05, .35
    N = 72
    arco = lambda k, n=N: [(math.cos(math.pi + math.pi * i / n) * (rx + k), cy + math.sin(math.pi + math.pi * i / n) * (ry + k)) for i in range(n + 1)]
    def D(k):   # meia-lua fechada com a banca reta
        a = arco(k)
        return a + [(a[-1][0], cy + .1), (a[0][0], cy + .1)]
    tampa(fe, D(-.02), .84)
    faixa = lambda m, prof: malha(m, [[(x, y, z) for x, y in arco(d)] for d, z in prof])
    faixa(co, [(-.055, .83), (-.056, .85), (-.05, .88), (-.03, .905), (0, .92), (.03, .925), (.065, .917), (.09, .895), (.1, .865), (.095, .835), (.08, .815)])
    for d, h in ((0, .9205), (.055, .9205)):
        fio(mat("costura", (.93, .82, .6)), [(x, y, h) for x, y in arco(d)], .0022, 5)
    for x, y, nx, ny in igual(arco(.0985), 80, False):
        ball(la, (x, y, .84), .0062, seg=8)
    faixa(md, [(.0, .815), (.085, .815), (.092, .806), (.088, .796), (.072, .788), (.06, .782), (.06, .71), (.07, .7), (.084, .692), (.086, .682), (.076, .674), (0, .672)])
    faixa(la, [(.06, .712), (.066, .716), (.066, .722), (.06, .726)])
    for i, (x, y, nx, ny) in enumerate(igual(arco(.06), 15, False)):   # naipes na saia
        if 0 < i < 14:
            mt = Matrix.Translation((x, y, .754)) @ Matrix.Rotation(math.atan2(nx, -ny), 4, "Z")
            for q in [malha(d2, [[(a * k, e, b * k) for a, b in ((-.085, 0), (-.06, -.022), (.06, -.022), (.085, 0), (.06, .022), (-.06, .022))] for k, e in ((1, .004), (1, -.004), (.9, -.009))], True, True)] + naipe(la, i % 4, .034, .0095):
                q.data.transform(mt)
    # lado da banca: régua de madeira com friso
    malha(md, [[(x, y, z) for y, z in ((cy + .02, .84), (cy + .02, .885), (cy + .028, .895), (cy + .09, .9), (cy + .112, .89), (cy + .115, .87), (cy + .1, .85), (cy + .1, .69), (cy + .11, .672), (cy + .02, .672))] for x in (-1.375, 1.375)], True, True)
    tube(la, [(-1.36, cy + .021, .87), (1.36, cy + .021, .87)], .004)
    # bandeja de fichas: calhas com as pilhas deitadas
    caixa(d2, (.72, .17, .012), (0, cy - .1, .848), .004)
    for s in (-1, 1):
        caixa(d2, (.72, .012, .04), (0, cy - .1 + .083 * s, .862), .004)
    w = liso("ficha_marca", (.96, .95, .9), .5)
    for i in range(11):
        caixa(d2, (.006, .16, .034), (-.352 + i * .0704, cy - .1, .858), .002, 1)
    for i in range(10):
        m = liso(*CORES[i % 5], .45)
        n = 18 - (i * 5) % 7
        for k in range(n):
            lathe(m, [(0, -.0033), (.027, -.0033), (.028, 0), (.027, .0033), (0, .0033)], (-.317 + i * .0704, cy - .17 + k * .0072, .882), (90, 0, 0), steps=16)
            for q in range(3):
                a = .5 + q * 1.05 + k * .01
                caixa(w, (.007, .0045, .0012), (-.317 + i * .0704 + math.cos(a) * .028, cy - .17 + k * .0072, .882 + math.sin(a) * .028), 0, 1, (0, 90 - math.degrees(a), 0))
    # sapato de cartas e descarte
    sp = mat("sapato", (.28, .24, .22))
    malha(sp, [[(x, cy - .1 + y, z) for y, z in ((-.13, .842), (.1, .842), (.1, .955), (.07, .96), (-.05, .925), (-.13, .868))] for x in (.49, .505, .605, .62)], True, True)
    caixa(la, (.09, .004, .02), (.555, cy - .2, .87), .002, 1, (-35, 0, 0))
    caixa(mat("papel", (.97, .96, .92)), (.075, .05, .008), (.555, cy - .235, .853), .001, 1, (12, 0, 0))
    ac = mat("acrilico", (.6, .75, .85))
    for x, y, a, b in ((-.6, cy - .02, .09, .005), (-.647, cy - .08, .005, .12), (-.553, cy - .08, .005, .12)):
        caixa(ac, (a, b, .07), (x, y, .877), .002, 1)
    cartas(-.6, cy - .08, .842, 26)
    ou = liso("linha", (.98, .9, .58), .4)
    for q in range(5):   # lugares: círculo de aposta, cartas e fichas
        a = math.pi + math.pi * (q + .5) / 5
        c, s = math.cos(a), math.sin(a)
        for r in (.066, .078):
            lathe(ou, [(r - .003, .8405), (r - .0015, .842), (r + .0015, .842), (r + .003, .8405)], (c * rx * .72, cy + s * ry * .72, 0), steps=40)
        fichas(liso(*CORES[(q * 2) % 5], .45), c * rx * .72, cy + s * ry * .72, .842, 3 + q % 3)
        for e in (0, 1):
            cartas(c * rx * .5 + e * .024, cy + s * ry * .5 - e * .018, .842 + e * .0014, 2, a + math.pi / 2, (.96, .95, .9))
    A = [(math.cos(math.pi + math.pi * t) * rx * .36, cy + math.sin(math.pi + math.pi * t) * ry * .36, .8415) for t in [.12 + .76 * i / 30 for i in range(31)]]
    fio(ou, A, .003, 5)
    fio(ou, [(x * 1.12, cy + (y - cy) * 1.12, z) for x, y, z in A], .003, 5)
    for x, y in ((-.92, cy - .28), (.92, cy - .28), (-.45, cy - .78), (.45, cy - .78), (-.7, cy + .04), (.7, cy + .04)):
        lathe(md, [(.06, .675), (.07, .66), (.07, .635), (.045, .62), (.04, .605), (.055, .58), (.068, .53), (.064, .45), (.045, .3), (.034, .19), (.032, .16)], (x, y, 0), steps=48, warp=gomos(10, .04))
        for z, r in ((.62, .05), (.155, .04)):
            lathe(la, [(r * .7, z - .01), (r, z - .006), (r, z + .006), (r * .7, z + .01)], (x, y, 0), steps=28)
        lathe(d2, [(.03, .15), (.046, .125), (.058, .085), (.055, .045), (.038, .02), (.034, 0), (0, 0)], (x, y, 0), steps=28)
    exporta("mesa_blackjack")


def pe_mesa():
    """Pé central das mesas do jogo (1 de altura; a largura e a altura são escaladas)."""
    md, d2, co, la, fe = mats()
    lathe(d2, [(0, 1), (.33, 1), (.342, .985), (.335, .965), (.27, .945), (.21, .92), (.18, .895)], steps=60)
    lathe(la, [(.33, .955), (.344, .96), (.344, .97), (.33, .975)], steps=60)
    lathe(md, [(.165, .9), (.15, .86), (.16, .81), (.2, .72), (.225, .62), (.215, .52), (.17, .42), (.135, .36), (.125, .33)], steps=96, warp=gomos(12, .05))
    for z, r in ((.895, .178), (.335, .14)):
        lathe(la, [(r * .75, z - .016), (r, z - .01), (r * 1.03, z), (r, z + .01), (r * .75, z + .016)], steps=48)
    lathe(d2, [(.12, .335), (.16, .31), (.2, .275), (.2, .235), (.17, .21), (.17, .18), (.3, .13), (.42, .1), (.5, .075), (.525, .055), (.53, .035), (.52, .02), (.5, .01), (0, .01)], steps=72)
    lathe(la, [(.49, .076), (.505, .082), (.515, .076), (.52, .064)], steps=72)
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        c, s = math.cos(a), math.sin(a)
        P = suave([(c * r, s * r, z) for r, z in ((.13, .24), (.22, .27), (.33, .2), (.42, .12), (.47, .07))], 6)
        grosso(md, P, [(.04 - .0009 * i, .052 - .0014 * i) for i in range(len(P))], 14)
        ball(la, (c * .47, s * .47, .035), (.05, .05, .036), seg=18)
    exporta("pe_mesa")


def perna():
    """Perna torneada com gomos (1 de altura, bem larga: o jogo estreita)."""
    md, d2, co, la, fe = mats()
    lathe(md, [(0, 1), (.4, 1), (.42, .99), (.42, .93), (.4, .915), (.3, .9), (.25, .88), (.27, .85), (.36, .81), (.41, .75), (.41, .68), (.35, .5), (.28, .33), (.235, .24)], steps=80, warp=lambda v: gomos(10, .045)(v) if .24 < v.z < .83 else v)
    for z, r in ((.892, .31), (.23, .285)):
        lathe(la, [(r * .7, z - .016), (r, z - .011), (r * 1.03, z), (r, z + .011), (r * .7, z + .016)], steps=44)
    lathe(d2, [(.22, .225), (.3, .2), (.38, .15), (.4, .1), (.36, .055), (.26, .03)], steps=44)
    lathe(la, [(.24, .04), (.27, .03), (.27, 0), (0, 0)], steps=36)
    exporta("perna")


# ---------------------------------------------------------------- luzes

def cupula(m, bo, z0, z1, r0, r1, n=72, franja=True):
    """Cúpula plissada com viés e franja."""
    pl = lambda r, z, k: [(math.cos(TAU * i / n) * (r + (k if i % 2 else -k)), math.sin(TAU * i / n) * (r + (k if i % 2 else -k)), z) for i in range(n)]
    meio = (r0 * .45 + r1 * .55) * .97
    e = .0045 * r0 / .3
    malha(m, [pl(r0, z0, e), pl(meio, (z0 + z1) / 2, e), pl(r1, z1, e * .8)], True)
    malha(m, [pl(r1 - .004, z1, e * .8), pl(meio - .004, (z0 + z1) / 2, e), pl(r0 - .004, z0, e)], True)
    for r, z in ((r0, z0), (r1, z1)):
        lathe(bo, [(r - .008, z - .012), (r + .007, z - .01), (r + .008, z + .01), (r - .008, z + .012)], steps=56)
    if franja:
        for i in range(90):
            a = TAU * i / 90
            fio(bo, [(math.cos(a) * r0, math.sin(a) * r0, z0 - .008), (math.cos(a) * (r0 + .002), math.sin(a) * (r0 + .002), z0 - .05)], .0035, 4)


def luminaria():
    md, d2, co, la, fe = mats()
    ac, bo = aceso("cupula_acesa", (1, .84, .62), .25), mat("tecido_borda", (.78, .52, .28))
    lathe(la, [(0, 0), (.17, 0), (.18, .008), (.178, .02), (.15, .03), (.14, .036), (.1, .045), (.06, .06), (.035, .085), (.03, .1)], steps=56)
    lathe(d2, [(.09, .047), (.1, .052), (.09, .062), (.055, .072)], steps=48)
    lathe(la, [(.02, .09), (.03, .11), (.024, .14), (.014, .17), (.0125, .5), (.0125, .72)], steps=48, warp=gomos(8, .06))
    lathe(d2, [(.013, .7), (.028, .73), (.034, .78), (.026, .83), (.013, .86)], steps=28)
    for z in (.7, .86, 1.3):
        lathe(la, [(.012, z - .012), (.022, z - .006), (.022, z + .006), (.012, z + .012)], steps=24)
    lathe(la, [(.0115, .85), (.0115, 1.5)], steps=18)
    for s in (-1, 1):   # dois braços em S com bocais
        fio(la, suave([(0, 0, 1.36), (.05 * s, 0, 1.34), (.1 * s, 0, 1.38), (.11 * s, 0, 1.46), (.09 * s, 0, 1.53)], 6), .007, 10)
        lathe(la, [(.01, 0), (.018, .01), (.018, .05), (0, .055)], (.09 * s, 0, 1.52), steps=18)
        ball(aceso("cristal", (1, .94, .82), .9), (.09 * s, 0, 1.62), (.03, .03, .042), seg=18)
        fio(la, [(.03 * s, .0, 1.46), (.034 * s, .0, 1.3)], .0015, 5)
        ball(la, (.034 * s, 0, 1.29), .008, seg=10)
    tube(la, [(0, 0, 1.48), (0, 0, 1.87)], .005)
    for k in range(3):
        a = TAU * k / 3
        fio(la, [(math.cos(a) * .184, math.sin(a) * .184, 1.84), (0, 0, 1.835)], .003, 6)
    cupula(ac, bo, 1.53, 1.845, .305, .185)
    lathe(la, [(0, 1.84), (.014, 1.845), (.01, 1.86), (.018, 1.875), (.01, 1.89), (0, 1.895)], steps=16)
    exporta("luminaria")


def luminaria_mesa():
    """Pendente de bilhar/poker: vidro verde em gomos por fora, claro por dentro, corrente e florão."""
    md, d2, co, la, fe = mats()
    vd, ac = liso("vidro_verde", (.1, .42, .24), .12), aceso("cupula_acesa", (1, .84, .62), .3)
    g = lambda v: Vector((v.x * (1 + .018 * abs(math.cos(math.atan2(v.y, v.x) * 8))), v.y * (1 + .018 * abs(math.cos(math.atan2(v.y, v.x) * 8))), v.z))
    lathe(vd, [(.07, .295), (.11, .262), (.17, .205), (.25, .135), (.33, .075), (.4, .032), (.443, .005), (.452, -.015)], steps=96, warp=g)
    lathe(ac, [(.44, -.012), (.4, .02), (.32, .062), (.24, .12), (.16, .19), (.09, .245)], steps=64)
    lathe(la, [(.44, -.022), (.456, -.026), (.466, -.018), (.466, .0), (.456, .006), (.446, .0)], steps=80, warp=g)
    lathe(la, [(.072, .28), (.082, .292), (.08, .305), (.05, .318), (.03, .335), (.028, .36), (.012, .375), (0, .375)], steps=36)
    for k in range(8):
        a = TAU * k / 8
        fio(la, [(math.cos(a) * r * 1.02, math.sin(a) * r * 1.02, z + .002) for r, z in ((.075, .295), (.11, .264), (.17, .207), (.25, .137), (.33, .077), (.4, .034), (.45, .0))], .0042, 6)
        ball(la, (math.cos(a) * .467, math.sin(a) * .467, -.01), .0095, seg=10)
    ball(aceso("cristal", (1, .94, .82), .9), (0, 0, .13), (.045, .045, .06), seg=20)
    lathe(la, [(0, .27), (.022, .27), (.022, .185), (.03, .18), (0, .18)], steps=20)
    from blender_quintal import elo
    z, k = .39, 0
    while z < 1.66:
        o = elo(la, .013, .0032, k % 2)
        o.data.transform(Matrix.Translation((0, 0, z)) @ Matrix.Diagonal((1, 1, 1.5, 1)))
        z += .0315
        k += 1
    lathe(la, [(.008, 1.655), (.02, 1.665), (.05, 1.69), (.06, 1.71), (.06, 1.72), (0, 1.72)], steps=32)
    exporta("luminaria_mesa")


def lustre():
    """Lustre de cristal: braços em S com velas, colares de contas e pingentes."""
    md, d2, co, la, fe = mats()
    cr, vl = liso("cristal_claro", (.93, .95, 1), .05), liso("vela", (.98, .95, .86), .5)
    ch = aceso("cristal", (1, .9, .68), 1.0)
    from blender_quintal import elo
    z, k = .56, 0
    while z < .98:
        o = elo(la, .015, .0036, k % 2)
        o.data.transform(Matrix.Translation((0, 0, z)) @ Matrix.Diagonal((1, 1, 1.5, 1)))
        z += .0365
        k += 1
    lathe(la, [(.0, .55), (.02, .54), (.05, .52), (.055, .505), (.03, .49), (.02, .46), (.022, .4), (.045, .36), (.055, .32), (.04, .28), (.022, .25), (.022, .15), (.05, .1), (.075, .05), (.08, .01), (.06, -.04), (.03, -.07), (.018, -.09), (.024, -.1), (0, -.115)], steps=44)
    ball(cr, (0, 0, -.165), (.045, .045, .055), seg=16)
    ball(la, (0, 0, -.225), .012, seg=10)
    pontos = []
    for r, zb, n, s in ((.55, .0, 10, 1), (.33, .2, 6, .8)):
        for i in range(n):
            a = TAU * i / n + (.3 if n == 6 else 0)
            c, q = math.cos(a), math.sin(a)
            P = suave([(c * d * r, q * d * r, zb + h * s) for d, h in ((.12, .03), (.35, -.075), (.68, -.085), (.95, -.03), (1, .02))], 6)
            grosso(la, P, [.0115 - .0001 * k for k in range(len(P))], 10)
            grosso(la, suave([(c * d * r, q * d * r, zb + h * s) for d, h in ((.5, -.085), (.42, -.03), (.52, .01), (.6, -.03))], 5), [.0075 - .0003 * k for k in range(16)], 8)
            x, y, z0 = c * r, q * r, zb + .02 * s
            lathe(la, [(.008, 0), (.03, .008), (.04, .02), (.036, .021), (.012, .014), (.014, .03)], (x, y, z0), steps=22)
            lathe(vl, [(.0115, .02), (.012, .075), (.009, .08), (0, .079)], (x, y, z0), steps=14)
            lathe(ch, [(0, .078), (.006, .084), (.0095, .096), (.006, .116), (0, .134)], (x, y, z0), steps=12)
            for k in range(3):
                b = TAU * k / 3 + a
                X, Y = x + math.cos(b) * .034, y + math.sin(b) * .034
                ball(cr, (X, Y, z0 + .003), .006, seg=6)
                lathe(cr, [(0, -.045), (.008, -.033), (.0045, -.012), (0, -.004)], (X, Y, z0), steps=6)
            pontos.append((n, i, x, y, z0))
    def colar(A, B, cai, n):
        A, B = Vector(A), Vector(B)
        for k in range(n + 1):
            t = k / n
            p = A.lerp(B, t) - Vector((0, 0, cai * 4 * t * (1 - t)))
            ball(cr, tuple(p), .0085 if k % 2 else .0065, seg=6)
    for n in (10, 6):
        L = [p for p in pontos if p[0] == n]
        for i, p in enumerate(L):
            q = L[(i + 1) % len(L)]
            colar(p[2:], q[2:], .09, 11)
            m = (Vector(p[2:]) + Vector(q[2:])) / 2
            lathe(cr, [(0, -.06), (.012, -.04), (.006, -.012), (0, 0)], (m.x, m.y, m.z - .098), steps=6)
            a = math.atan2(p[3], p[2])
            topo = (math.cos(a) * .05, math.sin(a) * .05, .5 if n == 6 else .34)
            colar(p[2:], topo, .05, 16 if n == 10 else 12)
    exporta("lustre")


# ---------------------------------------------------------------- outros

def vaso_planta():
    """Planta de folhas largas (tipo figueira) num vaso de barro com relevo e prato."""
    random.seed(11)
    v, v2, t = mat("pedra_vaso", (.88, .6, .46)), mat("pedra_vaso2", (.72, .44, .32)), liso("terra", (.16, .1, .07), .95)
    lathe(v2, [(0, 0), (.2, 0), (.235, .02), (.25, .04), (.24, .043), (.19, .025), (0, .025)], steps=48)
    lathe(v, [(0, .025), (.15, .025), (.165, .035), (.19, .12), (.215, .22), (.232, .32), (.238, .355), (.262, .36), (.27, .37), (.272, .41), (.262, .425), (.24, .425), (.232, .415), (.228, .37)], steps=56)
    for i in range(24):   # grega em relevo
        a = TAU * i / 24
        o = caixa(v2, (.012, .034, .034), (.222, 0, .255), .003, 1, (45, 0, 0))
        o.data.transform(Matrix.Rotation(a, 4, "Z") @ Matrix.Rotation(-.0, 4, "Y"))
    for z, r in ((.21, .2145), (.3, .2305)):
        lathe(v2, [(r, z - .006), (r + .006, z - .003), (r + .006, z + .003), (r, z + .006)], steps=56)
    lathe(t, [(0, .392), (.12, .388), (.232, .38)], steps=28, warp=lambda q: q + Vector((0, 0, .006 * math.sin(q.x * 50) * math.cos(q.y * 45))))
    for _ in range(18):
        a, r = random.uniform(0, TAU), random.uniform(.05, .21)
        pedrinha(mat("pedra", (.7, .68, .62)), (math.cos(a) * r, math.sin(a) * r, .392), (random.uniform(.01, .018),) * 3)
    ca, vd, v3, nv = mat("casca", (.45, .33, .22)), liso("folha", (.12, .4, .16), .38), liso("folha2", (.2, .52, .2), .38), liso("nervura", (.5, .72, .36), .5)
    def folha(p, d, L, m):
        """Folha larga e lustrosa, com nervura e ondinha."""
        p, d = Vector(p), Vector(d).normalized()
        lado = d.cross(Vector((0, 0, 1))).normalized()
        cima = lado.cross(d)
        n, W = 10, L * .3
        linhas, meio = [], []
        for i in range(n + 1):
            u = i / n
            w = W * math.sin(math.pi * u ** .75) ** .75 * (1 - .12 * u) + .001
            q = p + d * L * u * (1 - .1 * u) + Vector((0, 0, -1)) * L * .42 * u ** 2.2
            l = []
            for j in range(7):
                s = j / 3 - 1
                l.append(tuple(q + lado * s * w + cima * (w * .32 * abs(s) ** 1.3 + .006 * math.sin(i * 1.9 + j) * abs(s))))
            linhas.append(l)
            meio.append(tuple(q + cima * .002))
        malha(m, linhas)
        malha(m, [[tuple(Vector(a) - cima * .003) for a in reversed(l)] for l in linhas])
        fio(nv, meio, .0025, 5)
        for i in range(2, n, 2):
            for s in (0, 6):
                a, b = Vector(meio[i]), Vector(linhas[min(i + 1, n)][s])
                fio(nv, [a, a.lerp(b, .5) + cima * .001, a.lerp(b, .9) + cima * .0025], .0011, 4)
    for (x, y, h, tx, ty) in ((0, 0, .98, .03, .02), (.06, .04, .78, .12, .06), (-.06, .02, .68, -.11, .05), (.0, -.06, .6, .02, -.13)):
        P = suave([(x, y, .37), (x + tx * .3, y + ty * .3, .37 + h * .4), (x + tx * .6, y + ty * .7, .37 + h * .7), (x + tx, y + ty, .37 + h * .85)], 6)
        grosso(ca, P, [.014 - .0005 * i for i in range(len(P))], 9)
        n = int(h * 13)
        for k in range(n):
            u = .3 + .7 * k / (n - 1)
            q = P[min(int(u * (len(P) - 1)), len(P) - 1)]
            a = k * 2.4 + x * 20
            sobe = .15 + u * .9
            d = Vector((math.cos(a), math.sin(a), sobe))
            q2 = Vector(q) + d.normalized() * .06
            fio(vd, [tuple(q), tuple(q2)], .0045, 6)
            folha(q2, d, random.uniform(.2, .3) * (1.1 - .25 * u), vd if k % 3 else v3)
        folha(P[-1], (tx, ty, 1.5), .2, v3)
    exporta("vaso_planta")


def coluna():
    """Coluna de 4,2 m: base ática, fuste canelado de mármore vinho e capitel com folhas e volutas douradas."""
    md, d2, co, la, fe = mats()
    mb, vi = mat("marmore", (.95, .94, .92)), mat("marmore_vinho", (.66, .31, .31))
    caixa(mb, (.84, .84, .1), (0, 0, .05), .012, 3)
    lathe(mb, [(.41, .1), (.42, .115), (.42, .145), (.405, .16), (.36, .165), (.345, .18), (.35, .2), (.37, .21), (.375, .225), (.365, .245), (.33, .255), (.31, .27), (0, .27)], steps=64)
    lathe(la, [(.31, .268), (.325, .275), (.325, .295), (.305, .302), (.28, .31)], steps=64)
    n = 20
    can = lambda v: Vector((v.x * k_(v), v.y * k_(v), v.z))
    k_ = lambda v: 1 - .075 * max(0, math.cos(math.atan2(v.y, v.x) * n)) ** .7
    lathe(vi, [(.283, .305), (.272, .33)], steps=64)
    lathe(vi, [(.27, .335), (.272, .9), (.27, 1.6), (.262, 2.4), (.252, 3.1), (.246, 3.5)], steps=n * 8, warp=can)
    for i in range(n):   # filetes dourados no terço de baixo das caneluras
        a = TAU * i / n
        c, s = math.cos(a), math.sin(a)
        fio(la, [(c * .259, s * .259, .36), (c * .259, s * .259, 1.3)], .0095, 8)
        ball(la, (c * .259, s * .259, 1.305), .0105, seg=8)
    lathe(la, [(.24, 3.5), (.262, 3.505), (.27, 3.52), (.262, 3.535), (.245, 3.54), (.24, 3.56)], steps=64)
    lathe(la, [(.235, 3.55), (.24, 3.7), (.265, 3.85), (.31, 3.95), (.33, 3.97), (0, 3.97)], steps=48)
    def acanto(a, z, h, w, joga):
        c, s = math.cos(a), math.sin(a)
        linhas = []
        for i in range(9):
            u = i / 8
            r = .238 + .03 * u + joga * max(0, u - .45) ** 1.6 * 2.2
            zz = z + h * (u if u < .85 else .85 - (u - .85) * 1.6)
            ww = w * (math.sin(math.pi * min(u * .8 + .18, 1)) ** .6) * (1 + .14 * math.cos(i * math.pi))
            l = []
            for j in range(7):
                q = j / 3 - 1
                rr = r + .016 * (1 - q * q) - .01 * (abs(j - 3) % 2)
                l.append((c * rr - s * q * ww, s * rr + c * q * ww, zz))
            linhas.append(l)
        malha(la, linhas)
        malha(la, [[(x * .985, y * .985, zz - .003) for x, y, zz in reversed(l)] for l in linhas])
    for i in range(10):
        acanto(TAU * i / 10, 3.55, .2, .072, .12)
    for i in range(10):
        acanto(TAU * (i + .5) / 10, 3.56, .33, .07, .15)
    for k in range(4):   # volutas nos cantos
        a = math.pi / 4 + k * math.pi / 2
        c, s = math.cos(a), math.sin(a)
        P = [(.25, 3.72), (.3, 3.87), (.38, 3.97), (.45, 3.97)] + [(.44 + math.cos(t) * .055 * (1 - i / 14), 3.925 + math.sin(t) * .055 * (1 - i / 14)) for i, t in enumerate([1.3 - j * .62 for j in range(12)])]
        grosso(la, suave([(c * r, s * r, z) for r, z in P], 3), [.02 - .0002 * i for i in range((len(P) - 1) * 3 + 1)], 10)
        ball(la, (c * .44, s * .44, 3.925), .02, seg=12)
    for k in range(4):
        a = k * math.pi / 2
        c, s = math.cos(a), math.sin(a)
        for i in range(6):   # flor no meio de cada lado
            b = TAU * i / 6
            ball(la, (c * .345 - s * math.cos(b) * .03, s * .345 + c * math.cos(b) * .03, 4.0 + math.sin(b) * .03), .019, seg=10)
        ball(la, (c * .36, s * .36, 4.0), .016, seg=10)
    lado = lambda d, z: [(x * (1 - .13 * (1 - (min(abs(x), abs(y)) / .46) ** 2)) * (1 + d), y * (1 - .13 * (1 - (min(abs(x), abs(y)) / .46) ** 2)) * (1 + d), z) for x, y in quadrado(.46, .03, 3)]
    malha(la, [lado(-.05, 3.965), lado(-.02, 3.985), lado(-.02, 4.03), lado(0, 4.045), lado(0, 4.09)], True, True)
    malha(mb, [lado(.0, 4.09), lado(.02, 4.1), lado(.02, 4.19), lado(0, 4.2)], True, True)
    exporta("coluna")


def mesinha():
    random.seed(3)
    md, d2, co, la, fe = mats()
    mb = mat("marmore", (.95, .94, .92))
    lathe(mb, [(0, .497), (.49, .497), (.51, .502), (.52, .512), (.52, .52), (.51, .53), (0, .53)], steps=72)
    lathe(la, [(.5, .478), (.512, .478), (.516, .484), (.512, .499), (.48, .499), (.47, .485)], steps=72)
    lathe(la, [(0, .48), (.14, .48), (.15, .47), (.09, .455), (.05, .43), (.035, .4), (.028, .36), (.045, .34), (.05, .325), (.035, .31), (.026, .29), (.026, .2), (.04, .17), (.06, .15), (.06, .13), (.03, .11), (0, .105)], steps=40)
    for k in range(3):
        a = TAU * k / 3 + math.pi / 6
        c, s = math.cos(a), math.sin(a)
        P = suave([(c * r, s * r, z) for r, z in ((.03, .15), (.11, .17), (.2, .11), (.26, .04), (.3, .025))], 7)
        grosso(la, P, [(.02 - .0003 * i, .026 - .0005 * i) for i in range(len(P))], 14)
        ball(la, (c * .305, s * .305, .021), .021, seg=14)
        fio(la, suave([(c * .03, s * .03, .33), (c * .16, s * .16, .37), (c * .3, s * .3, .42), (c * .42, s * .42, .48)], 5), .0085, 8)
        grosso(la, suave([(c * r, s * r, z) for r, z in ((.2, .383), (.23, .345), (.2, .325), (.18, .345), (.2, .357))], 4), [.006] * 17, 8)
    # baralho aberto (copos e amendoim são itens de pegar: blender_coisas.py)
    cartas(-.1, -.15, .53, 28, .3)
    for i in range(5):
        cartas(.08 + i * .028, -.22 + i * .006, .53 + i * .0013, 2, .35 - i * .16, (.96, .95, .9))
    exporta("mesinha")


def banqueta():
    md, d2, co, la, fe = mats()
    ve = mat("veludo", (.75, .22, .3))
    n, m = 64, 14   # assento capitonê em gomos
    ln = []
    for i in range(m + 1):
        u = i / m
        r = .205 * math.sin(u * math.pi / 2) ** .8
        ln.append([(math.cos(a) * r * (1 + .012 * math.cos(a * 12) * u), math.sin(a) * r * (1 + .012 * math.cos(a * 12) * u), .8 + .055 * (1 - u ** 3.2) - .012 * abs(math.sin(a * 6)) ** 6 * math.sin(u * math.pi) - .012 * math.exp(-(u / .12) ** 2)) for a in [TAU * j / n for j in range(n)]])
    malha(ve, ln, True)
    lathe(ve, [(.2, .803), (.21, .79), (.21, .775), (.2, .762)], steps=48)
    ball(la, (0, 0, .842), (.014, .014, .007), seg=14)
    lathe(la, [(.18, .74), (.2, .742), (.216, .75), (.22, .762), (.216, .774), (.2, .778)], steps=56)
    for i in range(32):
        a = TAU * i / 32
        ball(la, (math.cos(a) * .213, math.sin(a) * .213, .787), .0055, seg=8)
    lathe(la, [(.18, .745), (.09, .735), (.05, .715), (.032, .69), (.028, .65), (.04, .635), (.04, .62), (.026, .605), (.023, .5), (.023, .33), (.036, .315), (.036, .285), (.023, .27), (.023, .16), (.036, .12), (.055, .085), (.1, .055), (.17, .038), (.205, .03), (.22, .018), (.22, .004), (.215, 0), (0, 0)], steps=48)
    ring(la, (0, 0, .3), .152, .0115, (0, 0, 0))
    for k in range(4):
        a = TAU * k / 4 + .4
        grosso(la, suave([(math.cos(a) * r, math.sin(a) * r, z) for r, z in ((.03, .3), (.07, .325), (.11, .315), (.15, .3))], 5), [.0075] * 16, 8)
    lathe(liso("borracha", (.04, .04, .045), .8), [(.205, 0), (.212, -.0005), (.217, .003)], steps=48)
    exporta("banqueta")


def balcao():
    """Balcão do bar de 6 m: painéis de couro capitonê, pilastras, tampo com borda e apoio de pé."""
    md, d2, co, la, fe = mats()
    tp = mat("tampo", (.32, .25, .22))
    L = 6.0
    caixa(md, (.8, L, .98), (-.02, 0, .51), .01, 2)
    malha(tp, [[(x, s * (L / 2 + .1), z) for x, z in ((-.47, 1.025), (.59, 1.025), (.605, 1.03), (.605, 1.042), (.625, 1.05), (.63, 1.065), (.625, 1.082), (.61, 1.092), (-.45, 1.095), (-.47, 1.085))] for s in (-1, 1)], True, True)
    fio(la, [(.606, -L / 2 - .09, 1.036), (.606, L / 2 + .09, 1.036)], .0055, 8)
    vol = lambda m, p: malha(m, [[(.38 + x, s * (L / 2 + .012), z) for x, z in p] for s in (-1, 1)], True, True)
    vol(d2, [(0, .02), (.075, .02), (.08, .03), (.08, .11), (.065, .125), (.05, .135), (0, .14)])
    vol(md, [(0, .94), (.055, .94), (.065, .95), (.075, .97), (.1, .985), (.11, 1.005), (.11, 1.026), (0, 1.026)])
    vol(la, [(.05, .925), (.058, .925), (.06, .932), (.058, .94), (.05, .94)])
    n = 9
    P = L / n
    for i in range(n):   # painel de couro em losangos, com botões
        y0 = -L / 2 + P * (i + .5)
        w, z0, z1 = P - .15, .17, .9
        nx, nz = 24, 30
        ln = []
        for j in range(nz + 1):
            v = j / nz
            l = []
            for k in range(nx + 1):
                u = k / nx
                bx, bz = u * 4, v * 6
                g = abs(math.sin((bx + bz) * math.pi / 2) * math.sin((bx - bz) * math.pi / 2)) ** .55
                bo = min(1, min(u, 1 - u) * 9) ** .5 * min(1, min(v, 1 - v) * 11) ** .5
                l.append((.4 + (.028 + .034 * g) * bo, y0 + (u - .5) * w, z0 + (z1 - z0) * v))
            ln.append(l)
        malha(co, ln)
        for bx in range(1, 4):
            for bz in range(1, 6):
                if (bx + bz) % 2 == 0:
                    ball(la, (.4295, y0 + (bx / 4 - .5) * w, z0 + (z1 - z0) * bz / 6), (.008, .011, .011), seg=10)
        q = [(y0 - w / 2 - .01, z0 - .01), (y0 + w / 2 + .01, z0 - .01), (y0 + w / 2 + .01, z1 + .01), (y0 - w / 2 - .01, z1 + .01)]
        malha(la, [[(.4 + d, a + (0 if e == 0 else (e if a < y0 else -e)), b + (0 if e == 0 else (e if b < .5 else -e))) for a, b in q] for e, d in ((0, 0), (0, .014), (.012, .014), (.012, 0))], True)
    for i in range(n + 1):   # pilastras caneladas com capitel
        y = max(-L / 2 + .055, min(L / 2 - .055, -L / 2 + P * i))
        caixa(md, (.05, .1, .8), (.42, y, .53), .006, 2)
        for k in range(3):
            grosso(d2, [(.4455, y - .026 + k * .026, .2), (.4455, y - .026 + k * .026, .84)], [.0075, .0075], 8)
        caixa(d2, (.07, .12, .035), (.42, y, .905), .008, 2)
        caixa(d2, (.07, .12, .05), (.42, y, .16), .008, 2)
        ball(la, (.449, y, .872), (.01, .018, .018), seg=12)
    tube(la, [(.62, -L / 2, .18), (.62, L / 2, .18)], .024)
    for s in (-1, 1):
        ball(la, (.62, s * L / 2, .18), .034, seg=18)
    for i in range(6):
        y = -L / 2 + .33 + i * (L - .66) / 5
        grosso(la, suave([(.45, y, .1), (.53, y, .085), (.6, y, .11), (.62, y, .16)], 5), [.013] * 16, 10)
        lathe(la, [(.026, -.02), (.031, -.014), (.031, .014), (.026, .02)], (.62, y, .18), (90, 0, 0), steps=20)
        lathe(la, [(0, 0), (.03, 0), (.028, .008), (.014, .012)], (.455, y, .1), (0, 90, 0), steps=20)
    exporta("balcao")


def cortina():
    """Painel de veludo 4 x 4 m: pregas fundas presas por abraçadeira, bandô em ondas com franja, borlas e varão."""
    random.seed(7)
    md, d2, co, la, fe = mats()
    ve, v2 = mat("veludo", (.68, .13, .2)), mat("veludo_escuro", (.52, .08, .14))
    fr = mat("tecido_franja", (.95, .75, .36))
    W, H = 4.0, 3.9
    NX, NZ = 170, 30
    def pano(m, prof):
        ln = []
        for j in range(NZ + 1):
            z = H * j / NZ
            l = []
            for i in range(NX + 1):
                x = -W / 2 + W * i / NX
                u = x * 11.5 + .55 * math.sin(x * 2.3)
                o = math.sin(u) * .075 + math.sin(u * .5 + 1.3) * .03 + math.sin(u * 3) * .008
                ab = .7 + .3 * (1 - z / H) + .06 * math.sin(z * 2 + x)
                chao = max(0, .14 - z) * .7
                l.append((x + .015 * math.sin(u * 2) * ab, o * ab + chao + prof, z))
            ln.append(l)
        return ln
    a = pano(ve, 0)
    malha(ve, a)
    malha(ve, [[(x, y - .012, z) for x, y, z in reversed(l)] for l in a])
    for j, r in ((1, .014), (2, .008)):   # galão dourado na barra
        fio(fr, [(x, y + .008, z + .06) for x, y, z in a[j][::2]], r, 6)
    # bandô: gomos drapeados sobrepostos
    n = 4
    for k in range(n):
        x0, w = -W / 2 + W / n * k, W / n
        ln = []
        for j in range(13):
            v = j / 12
            l = []
            for i in range(25):
                u = i / 24
                cai = (.12 + .5 * v) * 4 * u * (1 - u)
                pr = .035 * math.sin(v * 7 * math.pi) * math.sin(math.pi * u) ** .5
                l.append((x0 + w * (.5 + (u - .5) * 1.04), .15 + .11 * math.sin(math.pi * u) * (.5 + .5 * v) + pr, H + .03 - cai * .95 - .14 * v))
            ln.append(l)
        malha(ve if k % 2 else v2, ln)
        malha(ve if k % 2 else v2, [[(x, y - .012, z) for x, y, z in reversed(l)] for l in ln])
        b = ln[-1]
        fio(fr, b, .014, 8)
        for i in range(24):
            for e in (0, .5):
                p = Vector(b[i]).lerp(Vector(b[i + 1]), e)
                fio(fr, [tuple(p), (p.x + .002, p.y + .004, p.z - .085)], .0055, 4)
    for k in range(n + 1):   # caudas e borlas entre os gomos
        x = -W / 2 + W / n * k
        x = max(-W / 2 + .05, min(W / 2 - .05, x))
        ln = [[(x + (i / 10 - .5) * (.12 + .16 * v), .27 + .035 * math.cos(i / 10 * 5 * math.pi), H + .03 - .66 * v - .05 * abs(i / 10 - .5) * v) for i in range(11)] for v in (0, .3, .6, 1)]
        malha(v2, ln)
        malha(v2, [[(a_, b_ - .01, c_) for a_, b_, c_ in reversed(l)] for l in ln])
        fio(fr, ln[-1], .01, 6)
        fio(fr, [(x, .31, H), (x, .33, H - .2)], .007, 6)
        lathe(fr, [(0, 0), (.02, -.005), (.028, -.025), (.018, -.045), (.026, -.055), (.036, -.16), (0, -.165)], (x, .33, H - .19), steps=24, warp=lambda v: v if v.z > -.05 else gomos(12, .05)(v))
        ball(la, (x, .3, H + .02), .035, seg=16)
    lathe(la, [(.034, -W / 2 - .1), (.034, W / 2 + .1)], (0, .1, H + .05), (0, 90, 0), steps=24)
    for s in (-1, 1):
        lathe(la, [(.034, 0), (.05, .008), (.05, .02), (.03, .03), (.028, .04), (.055, .07), (.062, .1), (.05, .13), (.02, .15), (.014, .16), (0, .165)], (s * (W / 2 + .06), .1, H + .05), (0, 90 * s, 0), steps=28)
    exporta("cortina")


def jogo_mesa_domino():
    """Mesa de dentro do jogo de dominó: pano de 1,44 m com friso, borda baixa de couro (as mãos descansam nela), saia e pernas."""
    md, d2, co, la, fe = mats()
    T, A = .76, .72   # altura do pano e metade do lado (domino_main.gd)
    ct = quadrado(A + .055, .075)
    tampa(fe, quadrado(A + .02, .05), T)
    for r, w in ((.6, .0035), (.58, .0016)):   # friso bordado no pano
        q = quadrado(r, .09)
        malha(liso("bordado", (.93, .8, .45), .7), [[(x, y, T + .0006) for x, y in fora(q, d)] for d in (w, 0)], True)
    volta(co, ct, [(-.056, T - .02), (-.057, T + .004), (-.05, T + .017), (-.034, T + .026), (-.008, T + .03), (.02, T + .027), (.044, T + .016), (.057, T - .004), (.056, T - .028), (.046, T - .044)])
    for d, h in ((-.03, .0278), (.03, .0232)):
        q = fora(ct, d)
        fio(mat("costura", (.93, .82, .6)), [(x, y, T + h + .0012) for x, y in q + q[:1]], .0018, 5)
    for x, y, nx, ny in igual(fora(ct, .0565), 104):
        ball(la, (x, y, T - .017), .0055, seg=8)
    saia(ct, T - .035, T - .165, md, d2, la, 12, True)
    for x in (-1, 1):
        for y in (-1, 1):
            X, Y = .69 * x, .69 * y
            caixa(md, (.12, .12, .13), (X, Y, T - .19), .012, 3)
            for q in ((0, -1), (0, 1), (1, 0), (-1, 0)):
                ball(la, (X + q[0] * .061, Y + q[1] * .061, T - .19), (.016, .016, .016), seg=12)
            lathe(md, [(.046, .52), (.058, .505), (.058, .49), (.038, .475), (.034, .462), (.048, .44), (.057, .4), (.053, .33), (.038, .22), (.03, .15), (.028, .12)], (X, Y, 0), steps=48, warp=gomos(10, .04))
            for z, r in ((.478, .042), (.115, .035)):
                lathe(la, [(r * .7, z - .009), (r, z - .006), (r, z + .006), (r * .7, z + .009)], (X, Y, 0), steps=28)
            lathe(d2, [(.028, .11), (.042, .09), (.052, .06), (.05, .03), (.036, .012), (.03, 0), (0, 0)], (X, Y, 0), steps=28)
    exporta("jogo_mesa_domino")


def jogo_mesa_poker():
    """A mesa de dentro do poker: o mesmo desenho da do salão, com o pano (1,40 x 0,80) e a borda baixa nas medidas de main.gd."""
    md, d2, co, la, fe = mats()
    T, A, B = .64, 1.4, .8
    cl = mat("madeira_clara", (.77, .58, .38))
    tampa(fe, elipse(A + .02, B + .02), T)
    ct = elipse(A + .1, B + .1)
    volta(cl, ct, [(-.185, T + .0004), (-.183, T + .0016), (-.1, T + .0016)])   # pista de madeira rente ao pano
    volta(la, ct, [(-.19, T + .0004), (-.189, T + .0024), (-.184, T + .0024), (-.183, T + .0004)])
    volta(co, ct, [(-.104, T - .02), (-.106, T + .002), (-.097, T + .014), (-.072, T + .021), (-.03, T + .0245), (.02, T + .025), (.06, T + .02), (.09, T + .008), (.104, T - .012), (.104, T - .036), (.09, T - .055), (.06, T - .062)])
    for d, h in ((-.07, .0212), (.055, .0212)):
        q = fora(ct, d)
        fio(mat("costura", (.93, .82, .6)), [(x, y, T + h + .001) for x, y in q + q[:1]], .0019, 5)
    for x, y, nx, ny in igual(fora(ct, .105), 132):
        ball(la, (x, y, T - .024), .0058, seg=8)
    volta(mat("linha", (.98, .9, .58)), elipse(A * .62, B * .55), [(0, T + .0004), (.003, T + .0014), (.008, T + .0014), (.011, T + .0004)])
    for i in range(8):   # porta-copos entre os lugares
        a = TAU * (i + .5) / 8
        x, y = math.cos(a) * (A + .1), math.sin(a) * (B + .1)
        lathe(la, [(.034, T + .012), (.035, T + .0265), (.042, T + .029), (.047, T + .026), (.047, T + .015)], (x, y, 0), steps=28)
        lathe(liso("fundo_copo", (.06, .05, .045), .6), [(0, T + .0255), (.0345, T + .0255), (.035, T + .027)], (x, y, 0), steps=24)
    saia(fora(ct, .03), T - .055, T - .19, md, d2, la, 20)
    pedestal_(T - .185, md, d2, la, .56)
    exporta("jogo_mesa_poker")


def jogo_mesa_blackjack():
    """A mesa de dentro do blackjack: oval de 1,50 x 1,05 com a borda gorda, os lugares bordados e a bandeja da banca (blackjack_main.gd)."""
    md, d2, co, la, fe = mats()
    T, A, B = .64, 1.5, 1.05
    cl = mat("madeira_clara", (.77, .58, .38))
    tampa(fe, elipse(A, B), T)
    ct = elipse(A + .035, B + .035)
    volta(cl, ct, [(-.112, T + .0004), (-.11, T + .0016), (-.08, T + .0016)])
    volta(la, ct, [(-.117, T + .0004), (-.116, T + .0024), (-.111, T + .0024), (-.11, T + .0004)])
    acolchoado(ct, T + .015, .092, co, la, tachas=130)
    saia(fora(ct, .035), T - .035, T - .18, md, d2, la, 20)
    ou = liso("linha", (.98, .9, .58), .4)
    for k, w in ((.44, .0032), (.52, .0032)):   # arcos bordados em volta dos dizeres
        fio(ou, [(math.cos(t) * A * k, -math.sin(t) * B * k, T + .0012) for t in [.35 + (math.pi - .7) * i / 40 for i in range(41)]], w, 5)
    pedestal_(T - .175, md, d2, la, .62)
    exporta("jogo_mesa_blackjack")


def plafon():
    """Luz de teto: vidro leitoso em gomos com aro e florão de latão (z = 0 no teto, desce)."""
    md, d2, co, la, fe = mats()
    lathe(la, [(0, 0), (.24, 0), (.25, -.008), (.25, -.02), (.235, -.032), (.22, -.036), (.2, -.034)], steps=56)
    lathe(aceso("vidro_leitoso", (1, .93, .8), .55), [(.215, -.03), (.225, -.055), (.21, -.095), (.165, -.13), (.09, -.152), (0, -.158)], steps=96, warp=gomos(16, .012))
    lathe(la, [(0, -.154), (.03, -.156), (.032, -.163), (.014, -.17), (.018, -.182), (.01, -.194), (0, -.196)], steps=24)
    for k in range(3):
        a = TAU * k / 3
        lathe(la, [(.0, .012), (.012, .01), (.014, 0), (0, -.012)], (math.cos(a) * .238, math.sin(a) * .238, -.045), steps=12)
    exporta("casa_plafon")


TUDO = {f.__name__: f for f in (jogo_mesa_poker, jogo_mesa_blackjack, mesa_poker, mesa_domino, mesa_cartada, mesa_blackjack, pe_mesa, perna, luminaria, luminaria_mesa, lustre, vaso_planta, coluna, mesinha, banqueta, balcao, cortina, plafon, jogo_mesa_domino)}
if __name__ == "__main__":
    quais = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for n, f in TUDO.items():
        if not quais or n in quais:
            clear()
            f()
