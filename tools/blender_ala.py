"""Peças do salão de jogos aberto: coluna, canteiro que divide as ilhas, corda de veludo, sofá redondo e um letreiro de neon por jogo.
Uso: "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_ala.py [-- nome,nome]
Frente em -Y (vira +Z no Godot), base em z = 0; os letreiros têm a origem no topo, onde penduram.
"""
import math
import os
import random
import sys
import bpy
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from blender_cabecas import OUT, ball, clear, join, lathe, mat, ring, tube
from blender_estofados import caixa, malha
from blender_pavio import aceso, liso, metal
from blender_salao import exporta, novos

OURO = (.9, .62, .22)
ALTO = 4.2


def tudo(nome):
    o = join(nome, novos(set()))
    if nome.startswith("letreiro"):   # os tubos saem lisos demais para uma placa vista de longe
        d = o.modifiers.new("d", "DECIMATE")
        d.ratio = .42
    exporta(nome)


def folha(m, p, giro, L, larg, cai):
    """Folha comprida que sobe e tomba."""
    d = Vector((math.cos(giro), math.sin(giro), 0))
    s = Vector((-d.y, d.x, 0))
    linhas = []
    for i in range(9):
        t = i / 8
        c = Vector(p) + d * (L * .62 * t) + Vector((0, 0, L * (t * .95 - cai * t * t)))
        w = larg * math.sin(math.pi * min(1, .12 + t * .88)) ** .8
        linhas.append([c - s * w + Vector((0, 0, w * .35)), c, c + s * w + Vector((0, 0, w * .35))])
    a = malha(m, linhas)
    b = malha(m, [list(reversed(l)) for l in linhas])   # o verso
    for o in (a, b):
        for f in o.data.polygons:
            f.use_smooth = True


def coluna():
    clear()
    md, ou, cr = mat("madeira", (.3, .12, .06)), metal("ouro", OURO, .26), liso("creme", (.93, .85, .7), .45)
    luz = aceso("luz_quente", (1, .72, .38), 2.2)
    caixa(md, (.62, .62, .16), (0, 0, .08), .02)
    caixa(ou, (.56, .56, .035), (0, 0, .175), .01)
    lathe(md, [(0, .19), (.27, .19), (.27, .5), (.245, .53), (0, .53)], steps=48)
    for z in (.205, .5):
        lathe(ou, [(.27, z - .012), (.283, z - .006), (.283, z + .006), (.27, z + .012)], steps=48)
    n = 16   # fuste canelado
    linhas = []
    for z in (.53, 1.4, 2.4, 3.2):
        r = .205 - .012 * (z - .53) / 2.6
        linhas.append([(math.cos(a) * r * (1 - .075 * abs(math.sin(a * n / 2)) ** .6), math.sin(a) * r * (1 - .075 * abs(math.sin(a * n / 2)) ** .6), z) for a in [2 * math.pi * k / 128 for k in range(128)]])
    malha(cr, linhas, True)
    for z, r in ((.56, .222), (1.15, .212), (1.19, .212), (3.16, .204)):
        lathe(ou, [(.18, z - .02), (r, z - .016), (r + .01, z), (r, z + .016), (.18, z + .02)], steps=48)
    lathe(luz, [(.15, 3.2), (.2, 3.21), (.2, 3.27), (.15, 3.28)], steps=48)   # gargantilha acesa
    for k in range(3):   # capitel em degraus, abrindo em leque
        r0, z0 = .21 + k * .085, 3.3 + k * .17
        lathe(md if k % 2 == 0 else cr, [(.12, z0 - .02), (r0, z0), (r0 + .06, z0 + .12), (r0 + .06, z0 + .15), (.12, z0 + .15)], steps=48)
        lathe(ou, [(r0 + .055, z0 + .125), (r0 + .072, z0 + .135), (r0 + .072, z0 + .15), (r0 + .055, z0 + .16)], steps=48)
    for k in range(8):   # leques dourados
        a = math.pi / 4 * k
        for g in (-.2, -.1, 0, .1, .2):
            tube(ou, [(math.cos(a) * .25, math.sin(a) * .25, 3.34), (math.cos(a + g) * .33, math.sin(a + g) * .33, 3.5), (math.cos(a + g * 1.5) * .455, math.sin(a + g * 1.5) * .455, 3.72)], .008)
    lathe(md, [(0, 3.8), (.45, 3.8), (.47, 3.86), (.47, ALTO), (0, ALTO)], steps=48)
    tudo("ala_coluna")


def divisoria():
    clear()
    random.seed(3)
    md, me, ou = mat("madeira", (.33, .15, .07)), mat("madeira_escura", (.17, .08, .045)), metal("ouro", OURO, .28)
    terra = liso("terra", (.1, .06, .04), .95)
    verdes = [liso("folha%d" % k, c, .55) for k, c in enumerate(((.1, .33, .12), (.16, .45, .16), (.3, .52, .2)))]
    L, P, H = 1.8, .36, .72
    caixa(me, (L - .06, P - .06, .08), (0, 0, .04), .01, 1)
    for s in (-1, 1):
        caixa(md, (L, .035, H - .06), (0, s * (P / 2 - .018), .06 + (H - .06) / 2), .008, 1)
        caixa(md, (.035, P, H - .06), (s * (L / 2 - .018), 0, .06 + (H - .06) / 2), .008, 1)
        for k in range(4):   # almofadas com filete dourado
            x = (k - 1.5) * .43
            caixa(me, (.36, .02, .44), (x, s * (P / 2 + .002), .4), .008, 1)
            for q in ((.36, .012, 0, .22), (.36, .012, 0, -.22)):
                caixa(ou, (q[0], .012, q[1]), (x, s * (P / 2 + .012), .4 + q[3]), .003, 1)
            for q in (-.18, .18):
                caixa(ou, (.012, .012, .45), (x + q, s * (P / 2 + .012), .4), .003, 1)
            ball(ou, (x, s * (P / 2 + .012), .4), .018, seg=14)
    caixa(ou, (L + .05, P + .05, .03), (0, 0, H - .005), .012, 1)
    caixa(terra, (L - .08, P - .08, .02), (0, 0, H + .012), .004, 1)
    for k in range(46):
        x = -L / 2 + .09 + (L - .18) * ((k * .618) % 1)
        y = random.uniform(-.09, .09)
        folha(verdes[k % 3], (x, y, H), random.uniform(0, math.tau), random.uniform(.26, .5), random.uniform(.022, .04), random.uniform(.35, .75))
    tudo("ala_divisoria")


def corda():
    clear()
    ou, ve = metal("ouro", OURO, .22), mat("veludo", (.5, .03, .07))
    X = .75
    for s in (-1, 1):
        lathe(ou, [(0, 0), (.16, 0), (.165, .012), (.15, .028), (.06, .045), (.032, .07), (.022, .1), (.02, .4), (.024, .42), (.02, .44), (.02, .8), (.03, .815), (.034, .84), (.02, .855), (.022, .87), (0, .87)], (s * X, 0, 0), steps=36)
        ball(ou, (s * X, 0, .9), .04, seg=24)
        tube(ou, [(s * X, 0, .83), (s * (X - .045), 0, .84), (s * (X - .06), 0, .81), (s * (X - .05), 0, .79)], .008)
    pts = [(x * (X - .06), 0, .8 - .24 * (1 - x * x)) for x in [-1 + k / 10 for k in range(21)]]
    tube(ve, pts, .026)
    for s in (-1, 1):
        lathe(ou, [(0, 0), (.03, 0), (.032, .05), (0, .05)], (s * (X - .1), 0, .755), (0, s * 55, 0), steps=20)
    tudo("ala_corda")


def sofa():
    """Sofá redondo capitonê com um canteiro alto no meio."""
    clear()
    random.seed(9)
    ve, vv = mat("veludo", (.42, .05, .1)), mat("veludo_vivo", (.75, .5, .2))
    md, ou = mat("madeira", (.3, .13, .06)), metal("ouro", OURO, .28)
    terra = liso("terra", (.1, .06, .04), .95)
    verdes = [liso("folha%d" % k, c, .55) for k, c in enumerate(((.1, .33, .12), (.16, .45, .16), (.3, .52, .2)))]
    n = 16
    lathe(md, [(0, .02), (.92, .02), (.94, .05), (.94, .12), (0, .12)], steps=64)
    lathe(ou, [(.94, .06), (.952, .065), (.952, .085), (.94, .09)], steps=64)

    def volta(perfil, m, gomo, passos=192):
        linhas = []
        for i, (r, z) in enumerate(perfil):
            linhas.append([(math.cos(a) * (r + gomo[i] * (abs(math.cos(a * n / 2)) ** .5 - 1)), math.sin(a) * (r + gomo[i] * (abs(math.cos(a * n / 2)) ** .5 - 1)), z) for a in [2 * math.pi * k / passos for k in range(passos)]])
        malha(m, linhas, True)
    volta([(.9, .12), (.98, .15), (1.0, .24), (.99, .33), (.95, .38), (.86, .405), (.74, .41), (.62, .4), (.56, .38)], ve, [0, .02, .03, .025, .015, .01, .008, .004, 0])
    volta([(.58, .36), (.6, .44), (.585, .58), (.55, .72), (.52, .8), (.47, .84), (.41, .84), (.38, .8)], ve, [0, .02, .04, .045, .035, .02, .01, 0])
    for k in range(n):   # botões
        a = 2 * math.pi * (k + .5) / n
        for r, z in ((.548, .58),):
            ball(vv, (math.cos(a) * r, math.sin(a) * r, z), .016, seg=12)
    lathe(vv, [(.985, .335), (.998, .345), (.985, .36), (.97, .35)], steps=64)
    lathe(md, [(.4, .78), (.41, .88), (.43, .96), (.43, 1.0), (.36, 1.0), (.36, .94), (0, .94)], steps=48)
    lathe(ou, [(.43, .965), (.442, .975), (.442, .99), (.43, 1.0)], steps=48)
    lathe(terra, [(.36, .95), (0, .97)], steps=32)
    for k in range(34):   # palmeira baixinha
        a = k * 2.39996
        folha(verdes[k % 3], (math.cos(a) * .12, math.sin(a) * .12, .95), a + random.uniform(-.2, .2), random.uniform(.7, 1.35), random.uniform(.045, .07), random.uniform(.3, .8))
    tudo("ala_sofa")


# ---------------------------------------------------------------- letreiros

def arco(cx, cz, r, a0, a1, n=24):
    return [(cx + math.cos(math.radians(a0 + (a1 - a0) * k / n)) * r, cz + math.sin(math.radians(a0 + (a1 - a0) * k / n)) * r) for k in range(n + 1)]


def neon(m, pts, r=.017, y=-.075, solto=None):
    """Tubo de vidro dos dois lados da placa, com os suportes."""
    pr = liso("preto", (.03, .025, .035), .5)
    for s in (1, -1):
        tube(m, [(x, y * s, z) for x, z in pts], r)
        for k in range(0, len(pts), max(2, len(pts) // 4)):
            x, z = pts[k]
            tube(pr, [(x, .02 * -s, z), (x, y * s, z)], .006)


def gira(pts, a, cx=0, cz=0):
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
    return [(cx + (x - cx) * c - (z - cz) * s, cz + (x - cx) * s + (z - cz) * c) for x, z in pts]


def carta(cx, cz, L=.34, A=.5, r=.05, a=0, piv=None):
    p = arco(cx + L / 2 - r, cz + A / 2 - r, r, 0, 90, 5) + arco(cx - L / 2 + r, cz + A / 2 - r, r, 90, 180, 5) + arco(cx - L / 2 + r, cz - A / 2 + r, r, 180, 270, 5) + arco(cx + L / 2 - r, cz - A / 2 + r, r, 270, 360, 5)
    p.append(p[0])
    piv = piv or (cx, cz)
    return gira(p, a, *piv)


def espada(cx, cz, k=1.0):
    d = [(0, .2), (.06, .11), (.15, .03), (.165, -.05), (.12, -.1), (.06, -.095), (.025, -.05), (.03, -.13), (.07, -.18), (-.07, -.18)]
    d += [(-x, z) for x, z in reversed(d[1:9])] + [(0, .2)]
    return [(cx + x * k, cz + z * k) for x, z in d]


def estrela(cx, cz, R, r):
    p = [(cx + math.sin(math.pi * k / 5) * (R if k % 2 == 0 else r), cz + math.cos(math.pi * k / 5) * (R if k % 2 == 0 else r)) for k in range(11)]
    out = []
    for a, b in zip(p, p[1:]):   # quinas vivas
        out += [a, ((a[0] * 3 + b[0]) / 4, (a[1] * 3 + b[1]) / 4), ((a[0] + b[0] * 3) / 4, (a[1] + b[1] * 3) / 4)]
    return out + [p[-1]]


def fundo(contorno, cor=(.05, .035, .06), borda=True):
    """Placa recortada (contorno fechado x, z), com cantoneira dourada e os cabos."""
    import bmesh
    from blender_cabecas import link
    bm = bmesh.new()
    f = bm.faces.new([bm.verts.new((x, -.02, z)) for x, z in contorno])
    g = bmesh.ops.extrude_face_region(bm, geom=[f])
    bmesh.ops.translate(bm, vec=(0, .04, 0), verts=[v for v in g["geom"] if isinstance(v, bmesh.types.BMVert)])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    link("p", bm, liso("placa", cor, .45), False)
    if borda:
        tube(metal("ouro", OURO, .3), [(x, 0, z) for x, z in list(contorno) + [contorno[0]]], .026)


def cabos(xs, z):
    cr = metal("cabo", (.35, .33, .32), .4)
    for x in xs:
        tube(cr, [(x, 0, z), (x, 0, z / 2), (x, 0, 0)], .009)
        lathe(cr, [(0, -.03), (.05, -.03), (.055, 0), (0, 0)], (x, 0, 0), steps=20)


CZ = -1.0   # centro da placa, abaixo do teto


def desloca(pts):
    return [(x, z + CZ) for x, z in pts]


def letreiro_poker():
    clear()
    v, o, a = aceso("neon_a", (1, .16, .14), 1.15), aceso("neon_b", (1, .72, .25), 1.15), aceso("neon_c", (1, .75, .5), 1.15)
    fundo(desloca(arco(0, 0, .62, 0, 360, 48)[:-1]))
    neon(o, desloca(arco(0, 0, .56, 0, 360, 48)), .02)
    neon(a, desloca(carta(-.13, 0, a=16)))
    neon(a, desloca(carta(.14, .01, a=-14)))
    neon(v, desloca(gira(espada(.14, .01, .8), -14, .14, .01)), .019)
    cabos((-.3, .3), CZ + .55)
    tudo("letreiro_poker")


def letreiro_domino():
    clear()
    a, o = aceso("neon_a", (1, .95, .85), 1.15), aceso("neon_b", (1, .62, .12), 1.15)
    v = aceso("neon_c", (.25, 1, .45), 1.15)
    for cx, giro, pin in ((-.36, 14, (3, 5)), (.36, -14, (6, 2))):
        p = desloca(carta(cx, 0, .5, .96, .07, giro))
        fundo(p[:-1])
        neon(a, desloca(carta(cx, 0, .43, .89, .06, giro)), .018)
        neon(v, desloca(gira([(cx - .17, 0), (cx - .08, 0), (cx + .08, 0), (cx + .17, 0)], giro, cx, 0)))
        for meio, n in ((.22, pin[0]), (-.22, pin[1])):
            pos = {2: [(-1, 1), (1, -1)], 3: [(-1, 1), (0, 0), (1, -1)], 5: [(-1, 1), (1, 1), (0, 0), (-1, -1), (1, -1)], 6: [(-1, 1), (1, 1), (-1, 0), (1, 0), (-1, -1), (1, -1)]}[n]
            for x, z in pos:
                (px, pz), = gira([(cx + x * .11, meio + z * .12)], giro, cx, 0)
                neon(o, desloca(arco(px, pz, .032, 0, 360, 12)), .014)
    cabos((-.47, .47), CZ + .46)
    tudo("letreiro_domino")


def letreiro_blackjack():
    clear()
    az, o, b = aceso("neon_a", (.3, .55, 1), 1.15), aceso("neon_b", (1, .72, .25), 1.15), aceso("neon_c", (1, .95, .9), 1.15)
    los = [(0, .66), (.78, 0), (0, -.66), (-.78, 0)]
    borda = []
    for p, q in zip(los, los[1:] + los[:1]):
        borda += [(p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t) for t in (0, .02, .25, .5, .75, .98)]
    fundo(desloca(borda))
    k = [(x * .88, z * .88) for x, z in los]
    pts = []
    for p, q in zip(k, k[1:] + k[:1]):
        pts += [(p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t) for t in (0, .02, .25, .5, .75, .98)]
    neon(az, desloca(pts + [k[0]]), .02)
    dois = arco(-.16, .12, .13, 165, -30, 14) + [(-.12, -.08), (-.22, -.17), (-.29, -.24), (-.28, -.25), (-.2, -.25), (-.03, -.25)]
    neon(o, desloca(dois), .024)
    neon(o, desloca([(.08, .15), (.16, .2), (.2, .25), (.205, .25), (.205, .1), (.205, -.1), (.205, -.25)]), .024)
    for x in (-.5, .5):
        neon(b, desloca(espada(x, 0, .42)), .013)
    cabos((-.2, .2), CZ + .5)
    tudo("letreiro_blackjack")


def letreiro_roulette():
    clear()
    t, v, o = aceso("neon_a", (.2, 1, .85), 1.15), aceso("neon_b", (1, .2, .18), 1.15), aceso("neon_c", (1, .78, .3), 1.15)
    fundo(desloca(arco(0, 0, .66, 0, 360, 48)[:-1]))
    neon(t, desloca(arco(0, 0, .6, 0, 360, 48)), .02)
    neon(o, desloca(arco(0, 0, .34, 0, 360, 36)), .016)
    for k in range(12):
        a = 30 * k + 15
        neon(v if k % 2 else t, desloca([(math.cos(math.radians(a)) * r, math.sin(math.radians(a)) * r) for r in (.37, .42, .5, .56)]), .014)
    for k in range(4):
        a = math.radians(90 * k + 45)
        neon(o, desloca([(0, 0), (math.cos(a) * .1, math.sin(a) * .1), (math.cos(a) * .26, math.sin(a) * .26)]), .017)
        neon(o, desloca(arco(math.cos(a) * .285, math.sin(a) * .285, .025, 0, 360, 10)), .012)
    for s in (-1, 1):
        ball(aceso("bolinha", (1, 1, 1), 1.15), (.33, .07 * s, CZ + .33), .05, seg=20)
    cabos((-.3, .3), CZ + .59)
    tudo("letreiro_roulette")


def letreiro_cartada():
    clear()
    cores = [aceso("neon_a", (1, .2, .3), 1.15), aceso("neon_b", (1, .8, .15), 1.15), aceso("neon_c", (.2, .85, 1), 1.15), aceso("neon_d", (.35, 1, .4), 1.15)]
    rx = aceso("neon_e", (.8, .4, 1), 1.15)
    fundo(desloca([(x * 1.32, z) for x, z in arco(0, .02, .62, 0, 360, 48)[:-1]]))
    neon(rx, desloca([(x * 1.35, z) for x, z in arco(0, .02, .555, 0, 360, 48)]), .02)
    for k in range(4):
        neon(cores[k], desloca(carta(0, .04, .27, .44, .045, 36 - 24 * k, (0, -.5))), .017)
    for k in range(4):
        (x, z), = gira([(0, .06)], 36 - 24 * k, 0, -.5)
        neon(cores[k], desloca(estrela(x, z, .07, .03)), .011)
    cabos((-.4, .4), CZ + .56)
    tudo("letreiro_cartada")


def letreiro_sinuca():
    clear()
    b, v, o = aceso("neon_a", (1, .97, .92), 1.15), aceso("neon_b", (.45, 1, .35), 1.15), aceso("neon_c", (1, .55, .15), 1.15)
    tri = [(0, .7), (.74, -.52), (-.74, -.52)]
    c = []
    for i in range(3):   # triângulo de cantos redondos
        p, a, q = Vector(tri[i]), Vector(tri[i - 1]), Vector(tri[(i + 1) % 3])
        e, s = p + (a - p).normalized() * .16, p + (q - p).normalized() * .16
        for t in [k / 6 for k in range(7)]:
            c.append(tuple(e.lerp(p, t).lerp(p.lerp(s, t), t)))
    fundo(desloca(c))
    k = [(x * .9, z * .9 - .012) for x, z in c]
    neon(v, desloca(k + [k[0]]), .02)
    neon(b, desloca(arco(0, -.12, .25, 0, 360, 36)), .02)
    neon(b, desloca(arco(0, -.055, .06, 0, 360, 16)), .017)
    neon(b, desloca(arco(0, -.19, .075, 0, 360, 16)), .017)
    for s in (-1, 1):
        neon(o, desloca([(s * -.5, -.42), (s * -.3, -.4 + .02), (s * .0, -.41), (s * .3, -.42), (s * .5, -.42)] if False else [(s * .27, -.36), (s * .33, -.1), (s * .2, .22), (s * .06, .42)]), .014)
    cabos((-.09, .09), CZ + .56)
    tudo("letreiro_sinuca")


def letreiro_donos():
    """Uma casinha de neon com uma chave dentro."""
    clear()
    v, o, a = aceso("neon_a", (.3, 1, .5), 1.15), aceso("neon_b", (1, .75, .25), 1.15), aceso("neon_c", (1, .25, .2), 1.15)
    casa = [(-.56, -.55), (.56, -.55), (.56, .1), (.72, .1), (0, .68), (-.72, .1), (-.56, .1)]
    borda = []
    for p, q in zip(casa, casa[1:] + casa[:1]):
        borda += [(p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t) for t in (0, .03, .35, .65, .97)]
    fundo(desloca([(x * 1.1, z * 1.1) for x, z in borda]))
    neon(v, desloca([(-.5, .1), (-.5, -.2), (-.5, -.5), (0, -.5), (.5, -.5), (.5, -.2), (.5, .1)]), .022)
    neon(a, desloca([(-.7, .08), (-.35, .36), (0, .64), (.35, .36), (.7, .08)]), .024)
    neon(o, desloca(arco(-.2, -.13, .13, 0, 360, 28)), .022)
    neon(o, desloca([(-.07, -.13), (.1, -.13), (.33, -.13)]), .022)
    for x, h in ((.2, .1), (.31, .14)):
        neon(o, desloca([(x, -.13), (x, -.13 - h / 2), (x, -.13 - h)]), .02)
    cabos((-.3, .3), CZ + .3)
    tudo("letreiro_donos")


def cripta():
    """A entrada do mata-mata: cripta de pedra com porta de ferro entreaberta e uma luz verde lá dentro. Frente em -Y."""
    clear()
    import random
    rnd = random.Random(11)
    pd = [liso("pedra_%d" % i, c, .95) for i, c in enumerate(((.33, .34, .38), (.27, .28, .33), (.38, .38, .4)))]
    fe, mu, os_ = liso("ferro", (.05, .05, .06), .5), liso("musgo", (.16, .3, .1), .95), liso("osso", (.88, .84, .7), .6)
    vd, lu = aceso("luz_verde", (.12, .75, .3), .5), aceso("chama", (.45, 1, .5), 2.6)
    esc = liso("breu", (.01, .02, .015), 1)
    for s in (-1, 1):   # paredes de blocos
        for f in range(9):
            z = .17 + f * .31
            for q in range(2):
                w = .42 if (f + q) % 2 else .5
                x = .98 + q * .47
                caixa(rnd.choice(pd), (w - .02, .7 + rnd.uniform(-.03, .05), .295), (s * (x + (0 if f % 2 else .02)), rnd.uniform(-.015, .015), z), .03)
        caixa(pd[1], (1.15, .95, .22), (s * 1.2, 0, .11), .04)
        caixa(pd[2], (1.12, .9, .14), (s * 1.2, 0, 2.9), .04)
        for k in range(7):   # musgo escorrendo
            ball(mu, (s * rnd.uniform(.8, 1.6), -.36, rnd.uniform(2.3, 2.88)), (rnd.uniform(.06, .14), .03, rnd.uniform(.05, .16)), seg=10)
    n = 9
    for k in range(n):   # arco
        a = math.pi * (k + .5) / n
        caixa(pd[k % 3], (.42, .72, .3), (math.cos(a) * .92, 0, 2.05 + math.sin(a) * .92), .03, 2, rot=(0, 90 - math.degrees(a) + 90, 0))
    malha(pd[1], [[(-1.75, y, 2.97), (1.75, y, 2.97)] if q == 0 else [(-.02, y, 3.95), (.02, y, 3.95)] for q, y in ((0, -.42), (1, -.42), (1, .42), (0, .42))], False)
    malha(pd[2], [[(-1.75, -.42, 2.97), (1.75, -.42, 2.97)], [(-1.75, .42, 2.97), (1.75, .42, 2.97)]])
    for s in (-1, 1):   # beiral do frontão
        caixa(pd[0], (2.1, 1.0, .13), (s * .88, 0, 3.47), .03, 2, rot=(0, s * 29.5, 0))
    # caveira de desenho com dois revólveres cruzados
    ball(os_, (0, -.44, 3.42), (.2, .12, .19), seg=28)
    caixa(os_, (.2, .14, .12), (0, -.45, 3.26), .04, 3)
    for s in (-1, 1):
        ball(esc, (s * .075, -.55, 3.43), (.055, .03, .06), seg=16)
        ball(lu, (s * .075, -.575, 3.425), (.018, .01, .018), seg=8)
        caixa(esc, (.012, .02, .08), (s * .035, -.525, 3.25), .003, 1)
        caixa(fe, (.62, .05, .07), (s * .42, -.43, 3.2), .012, 2, rot=(0, s * 24, 0))
        caixa(fe, (.1, .06, .24), (s * .68, -.43, 2.99), .02, 2, rot=(0, s * -18, 0))
    ball(esc, (0, -.56, 3.355), (.022, .015, .03), seg=10)
    # lá dentro: degraus que descem na luz verde
    malha(vd, [[(-.72, .34, 0), (.72, .34, 0)], [(-.72, .34, 2.05), (.72, .34, 2.05)], [(-.4, .34, 2.6), (.4, .34, 2.6)]])
    malha(esc, [[(-.3, .33, .0), (.3, .33, .0)], [(-.24, .33, 1.5), (.24, .33, 1.5)], [(-.1, .33, 1.85), (.1, .33, 1.85)]])
    for k in range(4):
        caixa(pd[k % 3], (1.5, .16, .05 + k * .001), (0, -.32 + k * .16, .03), .01)
    # portões de ferro abertos
    for s in (-1, 1):
        for k in range(6):
            d = k * .115
            x, y = s * (.7 - d * .45), -.36 - d * .9
            h = 1.95 + .12 * math.sin(k / 5 * math.pi)
            tube(fe, [(x, y, .08), (x, y, h)], .016)
            lathe(fe, [(0, h + .13), (.03, h + .03), (0, h)], (x, y, 0), steps=8)
        for z in (.25, 1.1, 1.8):
            tube(fe, [(s * .7, -.36, z), (s * (.7 - .575 * .45), -.36 - .575 * .9, z)], .02)
    for s in (-1, 1):   # lampiões de chama verde
        tube(fe, [(s * 1.2, -.36, 2.3), (s * 1.2, -.62, 2.38), (s * 1.2, -.66, 2.25)], .018)
        lathe(fe, [(0, 2.27), (.05, 2.25), (.1, 2.18), (.1, 2.165), (0, 2.165)], (s * 1.2, -.66, 0), steps=6)
        lathe(lu, [(0, 2.16), (.06, 2.15), (.075, 2.0), (.05, 1.92), (0, 1.92)], (s * 1.2, -.66, 0), steps=12)
        lathe(fe, [(.0, 1.93), (.085, 1.92), (.06, 1.88), (0, 1.86)], (s * 1.2, -.66, 0), steps=6)
    tudo("ala_cripta")


if __name__ == "__main__":
    tds = ["coluna", "divisoria", "corda", "sofa", "cripta"] + ["letreiro_" + j for j in ("poker", "domino", "blackjack", "roulette", "cartada", "sinuca", "donos")]
    for nome in (sys.argv[sys.argv.index("--") + 1].split(",") if "--" in sys.argv else tds):
        globals()[nome]()
