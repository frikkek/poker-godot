"""Móveis de dentro da casa em detalhe (quartos, banheiro, cozinha, sala). Modelos próprios, feitos por código.
Uso: "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_moveis_casa.py [-- nomes]
Saída: poker/assets/models/casa_<nome>.glb, mesmos tamanhos e origens dos antigos. Frente = -Y.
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
from blender_casa import BR, CR, LATAO, MAD, MAD2, oval, salva, solto
from blender_itens import placa, texto
from blender_pavio import aceso, liso, metal
from blender_quintal import fio, folhas, galho, parafuso, pedrinha, tabua
TAU = math.tau


def cena():
    return list(bpy.context.scene.objects)


def novos(antes):
    return [o for o in bpy.context.scene.objects if o not in antes]


def gira(objs, m):
    for o in objs:
        o.data.transform(m)
    return objs


def almofadado(m, w, h, c, fundo=.012, m2=None, arco=0.0, moldura=.055, esp=.022):
    """Porta/gaveta de marcenaria: travessas em volta, bisel e almofada saltada no meio. c = centro da face da frente (-Y)."""
    x0, y, z0 = c
    a, b = w / 2, h / 2
    topo = lambda x, k: k + arco * (1 - (x / a) ** 2) - arco if arco else k
    def cont(d, n=10):
        aa, bb = a - d, b - d
        return [(-aa, -bb), (aa, -bb)] + [(aa - 2 * aa * i / n, topo(aa - 2 * aa * i / n, bb)) for i in range(n + 1)]
    niveis = [(0, esp), (0, .003), (.003, 0), (moldura * .82, 0), (moldura, .004), (moldura + .003, fundo), (moldura + .012, fundo)]
    malha(m, [[(x0 + p, y + d, z0 + q) for p, q in cont(e)] for e, d in niveis], True)
    e = moldura + .012
    malha(m2 or m, [[(x0 + p, y + d, z0 + q) for p, q in cont(e2)] for e2, d in ((e, fundo), (e + .004, fundo - .001), (min(e + .03, a * .8), .002), (min(e + .034, a * .82), .001))], True, True)


def pegador(m, c, r=.014, base=True):
    """Puxador redondo de latão com espelho."""
    if base:
        lathe(m, [(0, 0), (r * 1.35, 0), (r * 1.3, .003), (r * .7, .005)], c, (90, 0, 0), steps=20)
    lathe(m, [(r * .45, .003), (r * .4, .012), (r * .95, .018), (r * 1.05, .024), (r * .8, .031), (0, .034)], c, (90, 0, 0), steps=20)


def alca(m, c, w=.09, em_pe=False, r=.0055):
    """Alça curva com duas rosetas."""
    x, y, z = c
    p = (lambda t: (x, y, z + t)) if em_pe else (lambda t: (x + t, y, z))
    for s in (-1, 1):
        lathe(m, [(0, 0), (.012, 0), (.011, .004), (0, .005)], p(w / 2 * s), (90, 0, 0), steps=16)
    f = lambda t, k: tuple(Vector(p(t)) + Vector((0, -k, 0)))
    grosso(m, suave([f(-w / 2, 0), f(-w / 2, .02), f(-w * .3, .032), f(0, .034), f(w * .3, .032), f(w / 2, .02), f(w / 2, 0)], 4), [r] * 25, 10)


def moldura(m, L, P, z, perfil, y=0.0):
    """Cornija/rodapé em volta de um móvel L x P. perfil = (quanto sai, altura)."""
    return malha(m, [[(sx * (L / 2 + d), y + sy * (P / 2 + d), z + h) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for d, h in perfil], True, True)


CORNIJA = [(-.004, 0), (.004, 0), (.004, .01), (.012, .016), (.016, .028), (.03, .04), (.034, .05), (.034, .064), (.026, .07)]
RODAPE = [(.0, 0), (.016, 0), (.018, .006), (.018, .045), (.012, .055), (.004, .062), (0, .064)]


def plano(o):
    """Tira o sombreamento macio (quinas vivas de marcenaria)."""
    for p in o.data.polygons:
        p.use_smooth = False
    return o


def bola_cristal(*a, **k):
    return ball(*a, **k)


# ---------------------------------------------------------------- quarto

def cama(cor=(.2, .4, .75)):
    random.seed(2)
    d, d2, lt = mat("madeira", MAD2), mat("madeira2", (.5, .29, .15)), metal("latao", LATAO, .28)
    c, c2, w = mat("tecido_colcha", cor), mat("tecido_colcha2", tuple(min(1, x * 1.3 + .12) for x in cor)), mat("tecido_lencol", (.97, .96, .93))
    for s in (-1, 1):
        tabua(d, (.045, 1.86, .15), (.565 * s, 0, .23), bevel=.012)
        caixa(d2, (.012, 1.7, .05), (.59 * s, 0, .23), .005)
    for y, h, alto in ((.96, .95, True), (-.96, .5, False)):
        f = lambda x, z, y=y: (x, y, z)
        topo = lambda x: h + .13 * math.cos(x / .57 * math.pi / 2) ** 1.3 if True else 0
        n = 26
        xs = [-.555 + 1.11 * i / n for i in range(n + 1)]
        for e, m, dz, k in ((.02, d2, 0, 1), ):
            cont = [(x, topo(x) - .015) for x in xs] + [(.555, .12), (-.555, .12)]
            malha(m, [[(x * q, y + v, z) for x, z in cont] for q, v in ((1, -e * .7), (1, e * .7))], True, True)
        # corrimão grosso em cima e travessa embaixo
        grosso(d, [(x, y, topo(x)) for x in xs], [(.036, .026)] * len(xs), 14)
        tabua(d, (1.12, .05, .07), (0, y, .16), bevel=.012)
        lado = -1
        # almofadas arqueadas
        for k in range(3):
            x = (k - 1) * .345
            z0, z1 = .22, topo(x) - .1
            almofadado(d, .31, z1 - z0, (x, y - .034, (z0 + z1) / 2), .008, None, .03, .04, .02)
        if alto:
            for sx in (-1, 1):   # entalhe: raminho
                grosso(lt, suave([(0, y - .04, topo(0) - .055), (.05 * sx, y - .04, topo(0) - .04), (.1 * sx, y - .04, topo(0) - .06), (.14 * sx, y - .04, topo(0) - .05)], 5), [.006 - .0003 * i for i in range(16)], 8)
            ball(lt, (0, y - .04, topo(0) - .052), .014, seg=12)
        for s in (-1, 1):   # colunas torneadas
            lathe(d, [(0, 0), (.036, 0), (.046, .02), (.046, .045), (.034, .06), (.038, .1), (.05, .12), (.05, .3), (.04, .32), (.044, .34), (.034, .36), (.03, h * .7), (.036, h - .06), (.05, h - .04), (.05, h - .02), (.034, h)], (.6 * s, y, 0), steps=28)
            lathe(d2, [(.03, h), (.024, h + .012), (.046, h + .035), (.055, h + .065), (.044, h + .095), (.018, h + .11), (.012, h + .12), (0, h + .122)], (.6 * s, y, 0), steps=28)
    # colchão com botões e vivo
    almofada(w, w, (1.08, 1.82, .2), (0, 0, .36), .02)
    # lençol de baixo caindo + colcha com dobras de verdade
    def pano(m, x_w, y0, y1, z, cai, esp, seed, listra=None):
        random.seed(seed)
        ny, nx = 44, 60
        ph = [random.uniform(0, TAU) for _ in range(4)]
        linhas = []
        for j in range(ny + 1):
            y = y0 + (y1 - y0) * j / ny
            l = []
            for i in range(nx + 1):
                s = (i / nx * 2 - 1) * (x_w + cai)
                a = abs(s)
                sg = 1 if s > 0 else -1
                r = .05
                fofo = .012 * math.sin(y * 9 + ph[0]) * math.sin(s * 7 + ph[1]) + .006 * math.sin(y * 21 + s * 9 + ph[2])
                if a < x_w - r:
                    x, zz = s, z + .035 * (1 - (a / x_w) ** 4) + fofo
                else:
                    t = min((a - x_w + r) / (r * 1.57), 1)
                    x = sg * (x_w - r + r * math.sin(t * math.pi / 2))
                    zz = z - r + r * math.cos(t * math.pi / 2)
                    q = max(0, a - x_w + r - r * 1.57)
                    k = q / cai
                    x += sg * k * (.022 + .02 * math.sin(y * 26 + ph[3] + sg))
                    zz -= q
                l.append((x, y, zz))
            linhas.append(l)
        malha(m, linhas)
        malha(m, [[(p[0] * .985, p[1], p[2] - esp) for p in l] for l in linhas])
        return linhas
    pano(w, .575, -.86, .5, .49, .12, .01, 5)
    col = pano(c, .59, -.9, .36, .502, .2, .012, 7)
    for i in range(6, 61, 6):   # costura do matelassê
        fio(c2, [(p[0], p[1], p[2] + .0015) for p in [l[i] for l in col[1:-1]]], .0035, 4)
    for j in range(4, 44, 6):
        fio(c2, [(p[0], p[1], p[2] + .0015) for p in col[j][1:-1]], .0035, 4)
    for l in (col[0], ):
        fio(c2, l, .008, 6)
    for i in (0, 60):
        fio(c2, [l[i] for l in col], .008, 6)
    dobra = pano(c2, .597, .14, .4, .52, .19, .012, 9)   # beira dobrada
    fio(c, dobra[0], .007, 6)
    for s in (-1, 1):   # travesseiros amassados, com babado
        antes = cena()
        almofada(w, c2, (.5, .33, .13), (0, 0, 0), .055, 3.6)
        gira(novos(antes), Matrix.Translation((.27 * s, .7, .54)) @ Matrix.Rotation(math.radians(18), 4, "X") @ Matrix.Rotation(math.radians(-4 * s), 4, "Z"))
    antes = cena()
    almofada(c, c2, (.3, .22, .1), (0, 0, 0), .045, 3.4)
    gira(novos(antes), Matrix.Translation((.02, .5, .585)) @ Matrix.Rotation(math.radians(32), 4, "X"))


def criado_mudo():
    d, d2, lt = mat("madeira", MAD2), mat("madeira2", (.45, .25, .12)), metal("latao", LATAO, .28)
    caixa(d, (.4, .345, .36), (0, .004, .275), .006)
    moldura(d2, .4, .345, .09, RODAPE, .004)
    malha(d2, [[(sx * (.2 + e), .0 + sy * (.176 + e), z) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for e, z in ((0, .452), (.016, .46), (.022, .47), (.034, .476), (.036, .484), (.034, .496), (.03, .5))], True, True)
    for z in (.2, .365):
        almofadado(d, .345, .145, (0, -.186, z), .006, d2, 0, .022, .014)
        alca(lt, (0, -.181, z), .09)
    for sx in (-1, 1):
        lathe(d2, [(.013, .15), (.013, .16), (.017, .18), (.012, .2), (.014, .3), (.012, .4), (.017, .42), (.013, .44)], (.196 * sx, -.166, 0), steps=16)
        for sy in (-1, 1):   # pés cabriolé
            grosso(d2, suave([(.17 * sx, .14 * sy, .1), (.19 * sx, .158 * sy, .07), (.18 * sx, .15 * sy, .035), (.195 * sx, .165 * sy, .008)], 5), [(.026 - .0009 * i,) * 2 for i in range(16)], 12)
    # livro com marcador
    antes = cena()
    caixa(mat("livro_capa", (.55, .12, .14)), (.12, .16, .003), (0, 0, .0015), .001)
    caixa(mat("papel", (.96, .93, .85)), (.112, .15, .02), (.002, 0, .013), .001)
    caixa(mat("livro_capa", (.55, .12, .14)), (.12, .16, .003), (0, 0, .0245), .001)
    caixa(mat("livro_capa", (.55, .12, .14)), (.004, .16, .026), (-.06, 0, .013), .001)
    caixa(lt, (.07, .002, .0005), (0, .03, .0265), 0)
    caixa(lt, (.05, .002, .0005), (0, .02, .0265), 0)
    gira(novos(antes), Matrix.Translation((.1, -.06, .5)) @ Matrix.Rotation(.35, 4, "Z"))


def abajur():
    lt, ce = metal("latao", LATAO, .28), liso("ceramica", (.13, .47, .52), .18)
    gomo = lambda v: Vector((v.x * (1 + .025 * math.cos(math.atan2(v.y, v.x) * 12)), v.y * (1 + .025 * math.cos(math.atan2(v.y, v.x) * 12)), v.z))
    lathe(lt, [(0, 0), (.062, 0), (.064, .006), (.055, .012), (.034, .018), (.03, .024)], steps=32)
    lathe(ce, [(.026, .022), (.034, .03), (.052, .055), (.06, .085), (.054, .115), (.036, .14), (.02, .155), (.018, .165)], steps=72, warp=gomo)
    for z, r in ((.026, .031), (.164, .021)):
        lathe(lt, [(r * .7, z - .004), (r, z - .002), (r, z + .002), (r * .7, z + .004)], steps=28)
    lathe(lt, [(.008, .16), (.008, .2), (.014, .203), (.014, .235), (.006, .24)], steps=16)
    ball(mat("lampada", (1, .95, .8)), (0, 0, .262), (.021, .021, .028), seg=16)
    cu, bo = mat("cupula", (1, .88, .68)), mat("tecido_borda", (.75, .5, .25))
    n = 64   # cúpula plissada
    pl = lambda r, z, k=.0022: [(math.cos(TAU * i / n) * (r + (k if i % 2 else -k)), math.sin(TAU * i / n) * (r + (k if i % 2 else -k)), z) for i in range(n)]
    malha(cu, [pl(.12, .2), pl(.1, .28), pl(.073, .355)], True)
    malha(cu, [pl(.0715, .355), pl(.0985, .28), pl(.1185, .2)], True)
    for r, z in ((.12, .2), (.073, .356)):
        lathe(bo, [(r - .003, z - .005), (r + .003, z - .004), (r + .003, z + .004), (r - .003, z + .005)], steps=48)
    for i in range(36):   # franja de bolinhas
        a = TAU * i / 36
        ball(bo, (math.cos(a) * .12, math.sin(a) * .12, .188), .0038, seg=6)
    for k in range(3):
        a = TAU * k / 3
        fio(lt, [(math.cos(a) * .072, math.sin(a) * .072, .35), (0, 0, .345)], .0015)
    lathe(lt, [(0, .335), (.006, .34), (.004, .348), (.007, .354), (.004, .36), (0, .361)], steps=12)
    fio(lt, [(.012, 0, .23), (.03, 0, .215), (.031, 0, .18)], .001)
    ball(lt, (.031, 0, .177), .004, seg=8)


def guarda_roupa():
    d, d2, lt = mat("madeira", MAD), mat("madeira2", MAD2), metal("latao", LATAO, .28)
    L, P = 1.2, .5
    caixa(d, (L, P - .03, 1.68), (0, .012, .94), .006)
    moldura(d, L, P, .06, RODAPE)
    moldura(d, L, P, 1.755, [(a, h * .9) for a, h in CORNIJA])
    # frontão entalhado
    n = 20
    cont = [(-.42 + .84 * i / n, 1.82 + .1 * math.cos((i / n - .5) * math.pi) ** 1.5) for i in range(n + 1)]
    malha(d, [[(x, y, z) for x, z in cont + [(.42, 1.81), (-.42, 1.81)]] for y in (-.27, -.245)], True, True)
    grosso(d2, [(x, -.262, z) for x, z in cont], [(.014, .018)] * (n + 1), 10)
    for s in (-1, 1):
        grosso(lt, suave([(.02 * s, -.276, 1.86), (.09 * s, -.276, 1.875), (.15 * s, -.276, 1.85), (.22 * s, -.276, 1.855), (.2 * s, -.276, 1.84)], 5), [.008 - .0003 * i for i in range(21)], 8)
    ball(lt, (0, -.276, 1.862), (.02, .012, .02), seg=14)
    for s in (-1, 1):
        x = .287 * s
        almofadado(d2, .545, .5, (x, -.268, 1.475), .009, None, .05, .06)
        almofadado(d2, .545, .56, (x, -.268, .925), .009, None, 0, .06)
        almofadado(d2, .545, .24, (x, -.268, .5), .008, None, 0, .035)
        almofadado(d2, .545, .22, (x, -.268, .25), .008, None, 0, .035)
        alca(lt, (.045 * s, -.268, 1.19), .13, True, .007)
        for z in (.5, .25):
            for q in (-1, 1):
                pegador(lt, (x + .13 * q, -.262, z), .012)
        lathe(d, [(.018, .15), (.024, .17), (.024, .2), (.016, .22), (.02, .6), (.022, 1.0), (.016, 1.66), (.024, 1.68), (.024, 1.72), (.018, 1.74)], (.592 * s, -.252, 0), steps=20)
        for z in (.75, 1.1, 1.3, 1.65):
            lathe(lt, [(0, -.022), (.006, -.022), (.006, .022), (0, .022)], (.562 * s, -.27, z), steps=10)
    for s in (-1, 1):
        for y in (-.21, .21):
            lathe(d, [(.03, 0), (.045, .015), (.045, .04), (.03, .06)], (.58 * s, y, .0), steps=20)


# ---------------------------------------------------------------- portas

def porta():
    """Folha de porta com seis almofadas dos dois lados, dobradiças e maçaneta com espelho (dobradiça em x = 0)."""
    d, g = mat("madeira", MAD2), metal("latao", LATAO, .28)
    caixa(d, (.9, .012, 1.9), (.45, 0, .955), .003)
    frente = cena()
    for z, h, ar in ((.42, .62, 0), (1.12, .6, 0), (1.655, .3, .04)):
        for x in (.255, .645):
            almofadado(d, .36, h, (x, -.0245, z), .012, None, ar, .035, .02)
    for x, w in ((.0375, .075), (.45, .03), (.8625, .075)):
        caixa(d, (w, .05, 1.9), (x, 0, .955), .003)
    for z, w in ((.055, .1), (.77, .08), (1.4625, .085), (1.855, .1)):
        caixa(d, (.9, .0498, w), (.45, 0, z), .002)
    meia = novos(frente)[:]
    for o in [q for q in meia if q.data.vertices and max(v.co.y for v in q.data.vertices) < .02]:   # o outro lado
        me = o.data.copy()
        me.transform(Matrix.Diagonal((1, -1, 1, 1)))
        me.flip_normals()
        b = bpy.data.objects.new("p", me)
        bpy.context.collection.objects.link(b)
    for s in (-1, 1):
        rx = 90 * -s
        placa_ = [(0, 0), (.026, 0), (.026, .003), (0, .004)]
        o = placa(g, .052, .2, .006, .02, (.835, .028 * s, .9), .0015)
        lathe(g, [(.02, 0), (.021, .005), (.011, .01), (.01, .026), (.022, .032), (.031, .042), (.031, .054), (.02, .062), (0, .064)], (.835, .03 * s, .93), (-90 * s, 0, 0), steps=28)
        lathe(mat("fresta", (.05, .03, .02)), [(0, .0), (.005, 0), (.005, .001), (0, .001)], (.835, .0315 * s, .85), (-90 * s, 0, 0), steps=12)
        caixa(mat("fresta", (.05, .03, .02)), (.004, .001, .012), (.835, .0315 * s, .843), 0)
        for z in (.815, .985):
            parafuso(g, (.835, .031 * s, z), "-y" if s < 0 else "+y", .005)
    for z in (.25, .95, 1.68):
        lathe(g, [(0, -.045), (.009, -.045), (.009, .045), (0, .045)], (.004, -.029, z), steps=14)
        for e in (-.05, .05):
            ball(g, (.004, -.029, z + e), .007, seg=10)
        caixa(g, (.05, .002, .085), (.03, -.0255, z), .001)


def portinhola():
    """Porta vai-e-vem de saloon (dobradiça em x = 0): moldura curva, venezianas e dobradiças de mola."""
    d, d2, g = mat("madeira", MAD2), mat("madeira2", (.47, .27, .13)), metal("latao", LATAO, .28)
    topo, base = (lambda x: 1.18 + .065 * math.cos(x / .7 * math.pi)), (lambda x: .42 - .045 * math.cos(x / .7 * math.pi))
    n = 24
    xs = [.7 * i / n for i in range(n + 1)]
    for f, s in ((topo, -1), (base, 1)):   # travessas curvas
        malha(d, [[(x, y, f(x) + a * s) for x in xs] for a, y in ((0, -.018), (.0, .018), (.006, .024), (.09, .024), (.096, .018), (.096, -.018), (.09, -.024), (.006, -.024), (0, -.018))])
        grosso(d2, [(x, 0, f(x)) for x in xs], [(.012, .03)] * len(xs), 10)
    for x in (.04, .66):
        z0, z1 = base(x), topo(x)
        caixa(d, (.08, .05, z1 - z0 + .01), (x, 0, (z0 + z1) / 2), .008, 2)
    zc = .8
    caixa(d, (.6, .046, .06), (.35, 0, zc), .006, 2)
    for i in range(16):
        z = .53 + i * .0355
        if abs(z - zc) < .045:
            continue
        x0, x1 = .075, .625
        if z < max(topo(.075), topo(.625)) - .1 and z > .5:
            caixa(d2, (.56, .046, .009), (.35, 0, z), .003, 2, (34, 0, 0))
    for y in (-.03, .03):   # estrela de latão no meio
        s = -1 if y < 0 else 1
        pts = [(math.sin(TAU * k / 10) * (.034 if k % 2 == 0 else .014), math.cos(TAU * k / 10) * (.034 if k % 2 == 0 else .014)) for k in range(10)]
        malha(g, [[(.35 + a, y * .75, zc + b) for a, b in pts], [(.35 + a, y, zc + b) for a, b in pts], [(.35 + a * .3, y * 1.2, zc + b * .3) for a, b in pts]], True, True)
    for z in (.55, 1.05):
        lathe(g, [(0, -.05), (.012, -.05), (.012, .05), (0, .05)], (-.0, 0, z), steps=16)
        for k in range(7):
            lathe(g, [(.012, -.003), (.0145, 0), (.012, .003)], (0, 0, z - .036 + k * .012), steps=16)
        for s in (-1, 1):
            caixa(g, (.06, .003, .07), (.035, .0255 * s, z), .001)


# ---------------------------------------------------------------- cozinha

def tampo(m, L, P, z, e=.04, y=0.0):
    """Tampo com borda boleada."""
    return malha(m, [[(sx * (L / 2 - d), y + sy * (P / 2 - d), z + h) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for d, h in ((.012, -e / 2), (.003, -e / 2 + .004), (0, -e / 4), (0, e / 5), (.003, e / 2 - .005), (.01, e / 2))], True, True)


def armario():
    random.seed(4)
    d, d2, lt = mat("madeira", MAD2), liso("porta", (.92, .88, .76), .45), metal("latao", LATAO, .28)
    caixa(d, (1.8, .28, .5), (0, .008, .28), .004)
    moldura(d, 1.79, .29, .5, [(a * .6, h * .75) for a, h in CORNIJA])
    moldura(d, 1.79, .29, .0, [(0, 0), (.006, .002), (.006, .02), (0, .03)])
    for i in range(4):
        x = -.675 + i * .45
        almofadado(d2, .425, .455, (x, -.155, .268), .009, d2, .035, .055, .02)
        pegador(lt, (x + (.175 if i % 2 == 0 else -.175), -.155, .1), .012)
        for z in (.11, .42):
            lathe(lt, [(0, -.018), (.005, -.018), (.005, .018), (0, .018)], (x + (-.214 if i % 2 == 0 else .214), -.156, z), steps=10)


def bancada():
    random.seed(4)
    d, t, a, lt = mat("madeira", MAD2), mat("marmore", (.35, .36, .38)), metal("cromado", CR, .2), metal("latao", LATAO, .28)
    d2 = liso("porta", (.92, .88, .76), .45)
    caixa(d, (1.8, .49, .61), (0, .025, .375), .004)
    caixa(mat("escuro", (.09, .09, .1)), (1.76, .44, .07), (0, .04, .035), 0)
    tampo(t, 1.84, .56, .7)
    for i in range(4):
        x = -.675 + i * .45
        almofadado(d2, .425, .4, (x, -.243, .29), .009, d2, 0, .055)
        almofadado(d2, .425, .135, (x, -.243, .585), .007, d2, 0, .028)
        alca(lt, (x, -.243, .585), .1)
        pegador(lt, (x + (.17 if i % 2 == 0 else -.17), -.243, .44), .012)
    # cuba de inox com ralo e escorredor
    inox = metal("inox", (.72, .73, .76), .3)
    oval(inox, [(.205, .7205), (.2, .727), (.182, .727), (.172, .72), (.166, .717), (0, .7165)], (.45, -.01, 0), 1, .87)
    lathe(a, [(0, .7175), (.022, .7175), (.026, .7195), (.03, .718)], (.45, -.01, 0), steps=24)
    for k in range(6):
        caixa(mat("escuro", (.09, .09, .1)), (.003, .018, .0006), (.45 - .0125 + k * .005, -.01, .7182), 0)
    lathe(a, [(0, .72), (.035, .72), (.035, .726), (.02, .735), (.016, .75)], (.45, .2, 0), steps=28)
    grosso(a, suave([(.45, .2, .74), (.45, .2, .88), (.45, .19, .96), (.45, .14, .995), (.45, .085, .97), (.45, .065, .915)], 7), [.012] * 36, 16)
    lathe(a, [(.0125, 0), (.0155, .002), (.0155, .016), (.013, .018)], (.45, .064, .905), steps=20)
    for s in (-1, 1):
        lathe(a, [(.018, .72), (.015, .75), (.011, .755), (.011, .765)], (.45 + .085 * s, .2, 0), steps=20)
        for k in range(2):
            tube(a, [(.45 + .085 * s - .024 * math.cos(k * math.pi / 2 + .4), .2 - .024 * math.sin(k * math.pi / 2 + .4), .768), (.45 + .085 * s + .024 * math.cos(k * math.pi / 2 + .4), .2 + .024 * math.sin(k * math.pi / 2 + .4), .768)], .005)
    # tábua com pão fatiado, faca, e potes
    tb = mat("madeira_tabua", (.72, .5, .29))
    tabua(tb, (.4, .25, .02), (-.45, -.03, .731), bevel=.008)
    ps, mi = mat("pao", (.78, .47, .2)), mat("pao_miolo", (.97, .87, .66))
    perfil = [(-.045, .0), (-.05, .022), (-.044, .05), (-.022, .064), (0, .067), (.022, .064), (.044, .05), (.05, .022), (.045, 0)]
    malha(ps, [[(x, .02 + p * k, .742 + q * k) for p, q in perfil] for x, k in ((-.6, .5), (-.592, .82), (-.575, .97), (-.55, 1), (-.4, 1), (-.4, .93))], True, True)
    for i, (x, g) in enumerate(((-.385, 6), (-.362, 22), (-.33, 38))):
        antes = cena()
        for m, k, e in ((ps, 1, .006), (mi, .9, .0066)):
            malha(m, [[(v, p * k, .001 + q * k + (1 - k) * .02) for p, q in perfil] for v in (-e, e)], True, True)
        gira(novos(antes), Matrix.Translation((x, .02, .742)) @ Matrix.Rotation(math.radians(g), 4, "Y"))
    malha(a, [[(-.52, -.115, .7435), (-.36, -.12, .7435), (-.345, -.108, .7435), (-.52, -.093, .7435)], [(-.52, -.113, .7455), (-.36, -.118, .7455), (-.35, -.108, .7455), (-.52, -.094, .7455)]], True, True)
    grosso(d, [(-.52, -.104, .746), (-.57, -.106, .747), (-.61, -.11, .747)], [(.007, .01), (.008, .012), (.007, .011)], 10)
    for k, (c, h, r) in enumerate((((.86, .3, .22), .15, .052), ((.95, .77, .35), .12, .046), ((.35, .6, .55), .095, .04))):
        x = -.05 + k * .105
        lathe(liso("pote%d" % k, c, .2), [(0, .72), (r * .92, .72), (r, .728), (r, .72 + h), (r * .9, .722 + h)], (x, .16, 0), steps=32)
        lathe(d, [(r * .9, .72 + h), (r * 1.02, .722 + h), (r * 1.02, .735 + h), (r * .8, .742 + h), (0, .743 + h)], (x, .16, 0), steps=32)
        ball(d, (x, .16, .75 + h), .011, seg=12)
        placa(mat("rotulo", (.98, .95, .87)), r * .9, .028, .003, .004, (x, .16 - r - .0005, .72 + h * .5), .0005)


def fogao():
    w, k, a = liso("esmalte", (.95, .93, .87), .2), liso("escuro", (.07, .07, .08), .35), metal("cromado", CR, .2)
    fe = metal("ferro", (.12, .12, .13), .55)
    placa(w, .66, .62, .53, .03, (0, .005, .38), .012)
    caixa(k, (.6, .48, .06), (0, .02, .03), .004)
    for sx in (-1, 1):
        for sy in (-1, 1):
            lathe(a, [(.022, 0), (.024, .01), (.016, .02), (.016, .06)], (.28 * sx, .02 + .2 * sy, 0), steps=16)
    tampo(w, .67, .55, .7, .03)
    caixa(k, (.6, .47, .008), (0, -.005, .717), .003)
    # espaldar com relógio
    placa(w, .66, .22, .045, .02, (0, .255, .81), .012, .06)
    lathe(a, [(0, 0), (.045, 0), (.046, .006), (.04, .009)], (0, .232, .825), (90, 0, 0), steps=36)
    lathe(mat("papel", (.98, .97, .93)), [(0, .0065), (.039, .0065)], (0, .232, .825), (90, 0, 0), steps=36)
    for q in range(12):
        an = TAU * q / 12
        caixa(k, (.002, .001, .007), (math.sin(an) * .033, .225, .825 + math.cos(an) * .033), 0, 1, (0, math.degrees(an), 0))
    for an, l in ((.9, .02), (2.6, .029)):
        caixa(k, (.0026, .001, l), (math.sin(an) * l / 2, .2245, .825 + math.cos(an) * l / 2), 0, 1, (0, math.degrees(an), 0))
    for s in (-1, 1):
        for q in range(4):
            caixa(a, (.11, .003, .004), (.19 * s, .231, .8 + q * .015), .001)
    # forno
    placa(a, .56, .43, .012, .02, (0, -.264, .335), .003)
    placa(w, .545, .415, .02, .016, (0, -.268, .335), .006)
    placa(a, .42, .25, .008, .02, (0, -.278, .325), .002)
    placa(liso("vidro_forno", (.03, .028, .03), .08), .4, .23, .006, .016, (0, -.2815, .325), .002)
    for z in (.27, .33, .39):   # grelha lá dentro
        caixa(metal("inox", (.35, .33, .32), .4), (.36, .001, .003), (0, -.2848, z), 0)
    alca_ = [(-.22, -.28, .505), (-.22, -.315, .51), (.22, -.315, .51), (.22, -.28, .505)]
    tube(a, [alca_[1], alca_[2]], .0115)
    for s in (-1, 1):
        lathe(a, [(.014, 0), (.012, .035), (.013, .04)], (.2 * s, -.276, .51), (90, 0, 0), steps=16)
        ball(a, (.22 * s, -.315, .51), .013, seg=12)
    placa(w, .6, .07, .02, .012, (0, -.268, .125 - .06), .005)
    placa(a, .62, .085, .008, .012, (0, -.263, .625), .003)
    placa(w, .61, .075, .012, .01, (0, -.267, .625), .004)
    v = liso("botao_fogao", (.82, .1, .09), .25)
    for i in range(5):
        x = -.23 + i * .115
        lathe(a, [(0, 0), (.029, 0), (.029, .003), (.022, .005)], (x, -.273, .628), (90, 0, 0), steps=28)
        lathe(v, [(.021, .003), (.021, .018), (.018, .022), (0, .023)], (x, -.273, .628), (90, 0, 0), steps=28)
        caixa(v, (.009, .012, .038), (x, -.298, .628), .003, 2, (0, (0, 30, 0, -40, 0)[i], 0))
        caixa(mat("papel", (.98, .97, .93)), (.0025, .001, .01), (x + math.sin(math.radians((0, 30, 0, -40, 0)[i])) * .012, -.3045, .628 + math.cos(math.radians((0, 30, 0, -40, 0)[i])) * .012), 0, 1, (0, (0, 30, 0, -40, 0)[i], 0))
    for sx in (-1, 1):   # bocas e grelhas de ferro
        for sy in (-1, 1):
            x, y = .15 * sx, .12 * sy - .005
            lathe(a, [(.062, .7205), (.06, .7245), (.045, .7225), (.03, .7215), (0, .7215)], (x, y, 0), steps=32)
            lathe(fe, [(.0, .728), (.034, .728), (.038, .732), (.038, .738), (.03, .744), (0, .745)], (x, y, 0), steps=36, warp=lambda q, x=x, y=y: q)
            for q in range(18):
                an = TAU * q / 18
                caixa(k, (.006, .002, .004), (x + math.cos(an) * .0382, y + math.sin(an) * .0382, .734), 0, 1, (0, 0, math.degrees(an)))
            for q in range(4):
                an = q * math.pi / 2 + math.pi / 4
                c, s = math.cos(an), math.sin(an)
                grosso(fe, [(x + c * .028, y + s * .028, .756), (x + c * .1, y + s * .1, .756), (x + c * .108, y + s * .108, .748), (x + c * .11, y + s * .11, .721)], [(.0055, .0075)] * 4, 8)
        caixa(fe, (.235, .009, .008), (.15 * sx, -.215 + .0, .748), .002)
        caixa(fe, (.235, .009, .008), (.15 * sx, .205, .748), .002)
        for q in (-1, 1):
            caixa(fe, (.009, .425, .008), (.15 * sx + .113 * q, -.005, .748), .002)
    # panela com tampa e chaleira
    p = liso("panela", (.88, .42, .1), .18)
    X, Y = -.15, .115
    lathe(p, [(0, .762), (.095, .762), (.104, .768), (.108, .785), (.108, .862)], (X, Y, 0), steps=44)
    lathe(a, [(.107, .86), (.112, .862), (.112, .869), (.107, .871)], (X, Y, 0), steps=44)
    lathe(p, [(.107, .87), (.1, .882), (.06, .898), (.02, .905), (0, .906)], (X, Y, 0), steps=44)
    lathe(k, [(.008, .904), (.007, .914), (.018, .92), (.02, .928), (.012, .934), (0, .935)], (X, Y, 0), steps=20)
    for s in (-1, 1):
        grosso(p, suave([(X + .104 * s, Y - .032, .845), (X + .135 * s, Y - .026, .85), (X + .142 * s, Y, .851), (X + .135 * s, Y + .026, .85), (X + .104 * s, Y + .032, .845)], 5), [(.008, .005)] * 21, 10)
    ch, X, Y = liso("chaleira", (.16, .5, .7), .15), .15, -.125
    lathe(ch, [(0, .762), (.085, .762), (.094, .768), (.097, .785), (.09, .815), (.07, .845), (.045, .862), (.04, .866)], (X, Y, 0), steps=44)
    lathe(ch, [(.043, .866), (.04, .874), (.02, .882), (0, .883)], (X, Y, 0), steps=32)
    ball(k, (X, Y, .892), .0125, seg=14)
    grosso(ch, suave([(X - .075, Y, .8), (X - .115, Y, .82), (X - .13, Y, .855), (X - .15, Y, .87)], 5), [.021 - .0008 * i for i in range(16)], 14)
    grosso(a, suave([(X + .075, Y, .84), (X + .085, Y, .9), (X + .05, Y, .95), (X, Y, .96), (X - .05, Y, .95), (X - .062, Y, .895), (X - .052, Y, .855)], 5), [.0045] * 31, 8)
    grosso(k, suave([(X + .052, Y, .949), (X, Y, .961), (X - .05, Y, .95)], 6), [.0105] * 13, 12)
    # pano de prato pendurado na alça do forno
    pn, pl = mat("tecido_prato", (.97, .95, .9)), mat("tecido_prato2", (.85, .25, .2))
    onda = lambda i: .004 * math.sin(i * 1.7)
    for m, z0, z1 in ((pn, .505, .37), (pl, .37, .355), (pn, .355, .345), (pl, .345, .33), (pn, .33, .315)):
        malha(m, [[(.04 + .13 * i / 12, -.33 + onda(i) * (1 + (.52 - z) * 8), z) for i in range(13)] for z in (z0, z1)])
    malha(pn, [[(.04 + .13 * i / 12, -.315 - math.cos(t) * .0145 + onda(i) * .5 * math.cos(t), .51 + math.sin(t) * .0145) for i in range(13)] for t in [math.pi * j / 8 for j in range(9)]])
    malha(pn, [[(.04 + .13 * i / 12, -.3, z) for i in range(13)] for z in (.51, .42)])


def geladeira():
    c, a, dk = liso("esmalte_verde", (.45, .8, .72), .2), metal("cromado", CR, .18), liso("escuro", (.08, .08, .09), .6)
    w = liso("louca", BR, .3)
    # caixa oca (as portas são peças separadas)
    for s in (-1, 1):
        caixa(c, (.05, .56, 1.5), (.335 * s, .03, .8), .02, 5)
        caixa(w, (.008, .5, 1.4), (.306 * s, .03, .8), .002)
    malha(c, [[(sx * (.36 - d), .03 + sy * (.29 - d), z) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for d, z in ((.0, 1.51), (0, 1.55), (.012, 1.572), (.04, 1.583), (.09, 1.586))], True, True)
    caixa(c, (.72, .56, .08), (0, .03, .09), .02, 4)
    caixa(w, (.66, .02, 1.44), (0, .28, .8), 0)
    caixa(w, (.62, .5, .02), (0, .03, 1.115), .004)
    # prateleiras de grade, gaveta de legumes
    for z in (.36, .65, .92):
        for y in (-.2, .04, .26):
            tube(a, [(-.3, y, z), (.3, y, z)], .005)
        for i in range(19):
            fio(a, [(-.29 + i * .0322, -.2, z + .004), (-.29 + i * .0322, .26, z + .004)], .0022, 5)
    gv = liso("gaveta", (.8, .93, .95), .15)
    for s in (-1, 1):
        placa(gv, .3, .17, .02, .015, (.155 * s, -.19, .225), .004)
        caixa(gv, (.29, .38, .01), (.155 * s, .0, .145), .002)
        caixa(a, (.12, .012, .012), (.155 * s, -.205, .27), .003)
    ball(aceso("luz_geladeira", (1, .95, .8), 1.2), (0, .26, 1.05), (.03, .015, .03), seg=14)
    # comida
    le, vd = liso("leite", (.96, .97, 1), .15), liso("legume", (.3, .6, .2), .4)
    random.seed(5)
    lathe(le, [(0, 0), (.042, 0), (.045, .006), (.045, .12), (.036, .15), (.021, .17), (.02, .195), (.024, .2), (.024, .208), (0, .21)], (-.2, .02, .655), steps=28)
    lathe(mat("rotulo", (.3, .5, .85)), [(.0455, .04), (.0458, .09)], (-.2, .02, .655), steps=28)
    for x, z in ((.04, .655), (.12, .655)):   # refrigerantes
        lathe(liso("lata_verm", (.8, .12, .1), .25), [(0, 0), (.026, 0), (.032, .008), (.032, .1), (.026, .108), (0, .106)], (x, .0, z), steps=24)
        lathe(a, [(.0265, .106), (.028, .109), (.024, .11), (.022, .106), (0, .106)], (x, 0, z), steps=24)
    for q in range(6):   # ovos na bandeja
        ball(liso("ovo", (.95, .84, .7), .5), (.18 + (q % 3) * .045, -.12 + (q // 3) * .05, .69), (.019, .019, .025), seg=12)
    caixa(mat("tecido_bandeja", (.6, .62, .6)), (.15, .11, .02), (.225, -.095, .668), .005)
    # bolo com cobertura e morangos, queijo, frutas
    lathe(liso("bolo", (.55, .3, .16), .8), [(0, 0), (.105, 0), (.105, .07), (0, .07)], (.13, .02, .372), steps=40)
    lathe(liso("cobertura", (.97, .62, .72), .3), [(.106, .05), (.111, .058), (.111, .07), (.1, .079), (0, .08)], (.13, .02, .372), steps=40, warp=lambda v: v + Vector((0, 0, -.01 * max(0, math.sin(math.atan2(v.y, v.x) * 9)) if v.z < .068 else 0)))
    for q in range(8):
        an = TAU * q / 8
        ball(liso("morango", (.9, .1, .1), .3), (.13 + math.cos(an) * .08, .02 + math.sin(an) * .08, .463), (.013, .013, .016), seg=10)
    lathe(a, [(0, .366), (.13, .366), (.135, .372), (0, .371)], (.13, .02, 0), steps=36)
    qj = liso("queijo", (1, .8, .25), .5)
    malha(qj, [[(-.26 + p[0], -.02 + p[1], .366 + h) for p in ((0, -.08), (.17, -.02), (.0, .06))] for h in (0, .075)], True, True)
    for x, y, z, r in ((-.2, -.075, .41, .011), (-.15, -.058, .395, .008), (-.23, -.09, .385, .008), (-.18, -.07, .43, .006)):
        ball(liso("queijo2", (.85, .62, .12), .6), (x, y, z), (r, r * .5, r), seg=10)
    for q in range(5):
        ball(liso("fruta%d" % (q % 2), (.9, .2, .15) if q % 2 else (1, .6, .1), .35), (-.12 + q * .06, .0 + .05 * (q % 2), .962), .036, seg=16)
    blob("p", vd, [((.2 + math.cos(k * 1.3) * .035, .05 + math.sin(k * 1.3) * .035, .97 + .01 * (k % 3)), .032) for k in range(8)], voxel=.008, it=1)
    for sx in (-1, 1):
        for sy in (-1, 1):
            lathe(a, [(.02, 0), (.026, .01), (.018, .02), (.018, .06), (0, .06)], (.28 * sx, .03 + .2 * sy, 0), steps=16)
    for i in range(12):
        caixa(dk, (.03, .012, .03), (-.26 + i * .047, -.253, .085), .003)
    # portas abauladas, borracha, puxador grosso e emblema
    for nome, z0, z1 in (("PortaBaixo", .13, 1.1), ("PortaCima", 1.125, 1.52)):
        cima = nome[5] == "C"
        antes = cena()
        n, zc, h = 14, (z0 + z1) / 2, (z1 - z0) / 2
        def cont(d, y):
            r, pts = .045, []
            for sx, sz, a0 in ((1, -1, -90), (1, 1, 0), (-1, 1, 90), (-1, -1, 180)):
                for k in range(8):
                    t = math.radians(a0 + k * 90 / 7)
                    x, z = sx * (.36 - r) + math.cos(t) * r, sz * (h - r) + math.sin(t) * r
                    x, z = x * (1 - d / .36), z * (1 - d / h)
                    pts.append((x, y - .022 * (1 - (x / .36) ** 2), zc + z))
            return pts
        malha(c, [cont(.004, -.25), cont(0, -.262), cont(0, -.29), cont(.004, -.302), cont(.014, -.311), cont(.03, -.315), cont(.18, -.318)], True, True)
        malha(liso("borracha", (.85, .87, .86), .8), [cont(.02, -.252), cont(.014, -.244), cont(.03, -.242)], True)
        malha(w, [[(p[0], -.246, p[2]) for p in cont(.03, 0)], [(p[0], -.24, p[2]) for p in cont(.045, 0)]], True, True)
        z2, z3 = (z0 + .07, z0 + .25) if cima else (z1 - .32, z1 - .08)
        x = .285
        grosso(a, suave([(x, -.312, z2), (x, -.345, z2 + .025), (x, -.366, (z2 + z3) / 2), (x, -.345, z3 - .025), (x, -.312, z3)], 7), [(.011, .016)] * 29, 14)
        for z in (z2, z3):
            ball(a, (x, -.316, z), (.021, .01, .026), seg=14)
        fio(a, cont(.055, -.3165)[:0] or [(-.3, -.3225, z0 + .05), (0, -.3445, z0 + .05), (.3, -.3225, z0 + .05)], .004, 8)
        fio(a, [(-.3, -.3225, z0 + .062), (0, -.3445, z0 + .062), (.3, -.3225, z0 + .062)], .004, 8)
        if cima:
            texto(a, "Porcolar", .06, (-.09, -.3425, zc + .1), (90, 0, 0))
        else:   # ímãs e bilhete
            ball(liso("ima", (.9, .2, .2), .3), (-.1, -.341, .9), (.016, .006, .016), seg=12)
            placa(mat("papel", (.98, .95, .7)), .1, .11, .002, .003, (-.1, -.3415, .85), .0004)
            for q in range(4):
                caixa(mat("tinta", (.2, .25, .5)), (.07 - .015 * (q % 2), .0006, .003), (-.1, -.343, .88 - q * .018), 0)
            malha(liso("ima2", (1, .8, .2), .3), [[(.05 + math.sin(TAU * k / 10) * r * (1 if k % 2 == 0 else .45), y, .95 + math.cos(TAU * k / 10) * r * (1 if k % 2 == 0 else .45)) for k in range(10)] for r, y in ((.024, -.338), (.024, -.345), (.016, -.349))], True, True)
        solto(nome, novos(antes), (-.35, -.25, z0))


def mesa_jantar():
    random.seed(3)
    d, d2, lt = mat("madeira", MAD2), mat("madeira2", (.5, .29, .15)), metal("latao", LATAO, .28)
    oval(d, [(0, .555), (.5, .555), (.545, .562), (.565, .57), (.575, .582), (.575, .59), (.568, .6), (.555, .605), (0, .605)], (0, 0, 0), 1.35, 1)
    oval(d2, [(.5, .6052), (.5, .6062), (.488, .6062), (.488, .6052)], (0, 0, 0), 1.35, 1)
    oval(d2, [(.42, .5), (.44, .5), (.445, .51), (.445, .555), (.42, .555)], (0, 0, 0), 1.35, 1)
    lathe(d2, [(0, .1), (.07, .1), (.09, .12), (.09, .15), (.07, .165), (.06, .18), (.075, .21), (.1, .26), (.1, .3), (.075, .34), (.05, .37), (.045, .43), (.06, .45), (.06, .47), (.1, .52), (.16, .545), (.16, .556)], steps=40)
    for z, r in ((.17, .072), (.36, .058), (.46, .063)):
        lathe(lt, [(r * .8, z - .006), (r * 1.03, z - .003), (r * 1.03, z + .003), (r * .8, z + .006)], steps=32)
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4
        c, s = math.cos(a) * 1.12, math.sin(a) * .95
        grosso(d2, suave([(c * .05, s * .05, .14), (c * .16, s * .16, .175), (c * .29, s * .29, .13), (c * .4, s * .4, .05), (c * .47, s * .47, .028)], 6), [(.034 - .0006 * i, .045 - .0009 * i) for i in range(25)], 14)
        ball(lt, (c * .49, s * .49, .026), (.03, .03, .028), seg=16)
    # caminho de mesa com franja
    t, t2 = mat("tecido_mesa", (.93, .9, .8)), mat("tecido_mesa2", (.72, .25, .2))
    xs = [-.7 + 1.4 * i / 40 for i in range(41)]
    for m, y0, y1, z in ((t, -.13, .13, .608), (t2, -.115, -.1, .6086), (t2, .1, .115, .6086)):
        malha(m, [[(x, y, z + .0012 * math.sin(x * 23 + y * 9)) for x in xs] for y in (y0, y1)])
    for s in (-1, 1):
        for i in range(27):
            fio(t, [(.7 * s, -.125 + i * .0096, .609), (.72 * s, -.125 + i * .0096 + random.uniform(-.002, .002), .608)], .0018)
    # fruteira
    ce = liso("ceramica", (.95, .93, .85), .2)
    lathe(ce, [(0, .609), (.06, .609), (.062, .615), (.045, .622), (.045, .628), (.09, .64), (.15, .665), (.176, .69), (.18, .694), (.172, .694), (.14, .675), (.08, .65), (0, .645)], steps=48)
    lathe(liso("friso_azul", (.2, .4, .7), .2), [(.1505, .6645), (.163, .674)], steps=48)
    cb = mat("casca", (.3, .18, .1))
    vf = liso("folha", (.25, .5, .15), .6)
    def maca(x, y, z, c, r=.042):
        lathe(c, [(0, .72 * r), (r * .3, .92 * r), (r * .62, .88 * r), (r * .95, .4 * r), (r, 0), (r * .85, -.55 * r), (r * .5, -.88 * r), (r * .2, -.92 * r), (0, -.8 * r)], (x, y, z), (random.uniform(-20, 20), random.uniform(-20, 20), 0), steps=26)
        fio(cb, [(x, y, z + r * .7), (x + .004, y, z + r * 1.25)], .0022, 5)
        folhas(vf, [((x + .003, y, z + r * 1.1), (1, .4, .4), .028)], (x, y, z))
    vm, vd = liso("fruta_0", (.85, .1, .08), .25), liso("fruta_2", (.5, .75, .2), .25)
    maca(.055, .03, .7, vm); maca(-.02, -.065, .698, vd); maca(-.01, .0, .742, vm)
    for x, y in ((-.07, .035), (.0, .085)):
        ball(liso("fruta_1", (1, .55, .06), .55), (x, y, .7), .043, seg=24)
        ball(vf, (x, y - .02, .737), .005, seg=8)
    bn, pt = liso("banana", (1, .84, .18), .45), mat("casca", (.3, .18, .1))
    for k in range(3):
        o = [grosso(bn, suave([(.03 + k * .012, -.11 + k * .012, .7), (.09 + k * .012, -.08 + k * .012, .728), (.13 + k * .008, -.01 + k * .01, .736), (.125 + k * .006, .065, .712)], 5), [.006 + .0125 * math.sin(math.pi * (i + 1) / 17) ** .5 for i in range(16)], 10)]
        ball(pt, (.03 + k * .012, -.11 + k * .012, .7), .0075, seg=8)
    ru = liso("uva", (.4, .12, .4), .2)
    for k in range(26):
        t2_ = k / 26
        ball(ru, (-.1 + random.uniform(-.03, .03) * (1 - t2_ * .5), -.06 - t2_ * .075, .712 - t2_ * .035 + random.uniform(-.01, .012)), .0125, seg=10)


def cadeira():
    d, t, lt = mat("madeira", MAD), mat("tecido_assento", (.8, .25, .2)), metal("latao", LATAO, .28)
    almofada(t, mat("tecido_vivo", (.95, .75, .4)), (.4, .385, .065), (0, 0, .36), .024)
    malha(d, [[(sx * (.21 - e) * (1 if sy < 0 else .94), sy * (.2 - e), z) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for e, z in ((.012, .298), (.004, .302), (0, .31), (0, .334), (.006, .342))], True, True)
    for i in range(16):
        ball(lt, (-.188 + i * .025, -.203, .336), .0045, seg=8)
    for sx in (-1, 1):
        lathe(d, [(.012, 0), (.017, .005), (.019, .02), (.013, .035), (.017, .05), (.023, .12), (.018, .17), (.024, .18), (.024, .19), (.016, .2), (.021, .26), (.024, .27), (.024, .305), (0, .305)], (.17 * sx, -.16, 0), steps=24)
        grosso(d, suave([(.185 * sx, .215, 0), (.172 * sx, .175, .16), (.168 * sx, .165, .32), (.17 * sx, .185, .55), (.176 * sx, .225, .8)], 7), [(.017, .019)] * 29, 14)
        lathe(d, [(.018, 0), (.024, .008), (.022, .024), (.01, .034), (.012, .04), (0, .046)], (.176 * sx, .226, .795), (-9, 0, 0), steps=20)
        tube(d, [(.172 * sx, -.155, .13), (.176 * sx, .185, .13)], .0095)
        lathe(d, [(.0, -.05), (.009, -.05), (.014, 0), (.009, .05), (0, .05)], (.174 * sx, .015, .13), (90, 0, 0), steps=14)
    tube(d, [(-.17, .015, .13), (.17, .015, .13)], .0095)
    # encosto: travessa entalhada, fusos e trave de baixo
    n = 18
    y_ = lambda z: .165 + max(0, z - .32) ** 1.35 * .17
    cont_b, cont_c = [], []
    for i in range(n + 1):
        u = i / n * 2 - 1
        cont_b.append((u * .172, .69 + .018 * math.cos(u * math.pi)))
        cont_c.append((u * .172, .785 + .05 * math.cos(u * math.pi / 2) ** 2 + .008 * math.cos(u * math.pi * 3)))
    fr = lambda dy: [(x, y_(z) + dy + .018 * (1 - (x / .172) ** 2), z) for x, z in cont_b + cont_c[::-1]]
    malha(d, [fr(-.012), fr(.012)], True, True)
    tube(d, [(-.165, y_(.47), .47), (0, y_(.47) + .018, .47), (.165, y_(.47), .47)], .013)
    for k in range(5):
        x = -.112 + k * .056
        c = .018 * (1 - (x / .172) ** 2)
        P = suave([(x, y_(.47) + c, .47), (x, y_(.53) + c, .53), (x, y_(.58) + c, .58), (x, y_(.63) + c, .63), (x, y_(.7) + c, .7)], 5)
        grosso(d, P, [.006 + .0065 * math.sin(math.pi * i / 20) ** 2 for i in range(21)], 12)
    for s in (-1, 1):
        grosso(lt, suave([(.0, y_(.77) + .003, .765), (.03 * s, y_(.77) + .003, .775), (.055 * s, y_(.77) + .001, .76), (.08 * s, y_(.77), .765)], 5), [.0045 - .0002 * i for i in range(16)], 8)


# ---------------------------------------------------------------- sala

def lareira():
    random.seed(2)
    ts = [mat("pedra_tijolo%d" % k, c) for k, c in enumerate(((.62, .29, .2), (.53, .23, .16), (.68, .35, .24), (.45, .2, .15)))]
    d, d2, k, lt = mat("madeira", MAD), mat("madeira2", (.27, .13, .06)), liso("escuro", (.035, .03, .03), .95), metal("latao", LATAO, .28)
    ar, fe = mat("argamassa", (.7, .66, .6)), metal("ferro", (.12, .12, .13), .5)
    pd = [mat("pedra", (.52, .5, .48)), mat("pedra2", (.45, .43, .42))]
    # soleira de lajes
    x = -.85
    for w in (.44, .38, .46, .42):
        caixa(pd[int(w * 100) // 2 % 2], (w - .008, .7, .07), (x + w / 2, -.05, .035), .014, 3)
        x += w
    # boca: fundo e laterais queimadas
    caixa(k, (.9, .04, .85), (0, .19, .45), 0)
    for s in (-1, 1):
        caixa(k, (.03, .3, .8), (.425 * s, .05, .45), 0)
    caixa(ar, (.36, .31, 1.06), (-.62, .035, .6), 0)
    caixa(ar, (.36, .31, 1.06), (.62, .035, .6), 0)
    caixa(ar, (.9, .31, .2), (0, .035, 1.02), 0)
    arco = lambda x: .72 + .1 * math.sqrt(max(0, 1 - (x / .46) ** 2)) if abs(x) < .46 else 0
    for lin in range(13):
        z = .105 + lin * .08
        x = -.77 + (.085 if lin % 2 else 0)
        while x < .78:
            if abs(x) > .455 or z - .035 > arco(x) + .11:
                f = random.uniform(0, .014)
                caixa(random.choice(ts), (.16 if abs(x) + .08 < .81 else .1, .34 + f, .069), (x, .03, z), .009, 2, (0, random.uniform(-.7, .7), 0))
            x += .17
    n = 13   # arco de tijolos em pé, com a pedra-chave
    for i in range(n):
        t = math.pi * (i + .5) / n
        cx, cz = math.cos(t) * .5, .7 + math.sin(t) * .16
        an = math.degrees(math.atan2(math.sin(t) * .5, math.cos(t) * .16))
        if i == n // 2:
            malha(pd[0], [[(a, -.165 + y, .8 + b) for a, b in ((-.035, 0), (.035, 0), (.055, .15), (-.055, .15))] for y in (.33, 0, -.012)], True, True)
        else:
            caixa(random.choice(ts), (.12, .355, .075), (cx, .025, cz + .01), .009, 2, (0, -an, 0))
    # consolo de madeira com cornija, dentículos e consoles
    moldura(d, 1.66, .34, 1.09, [(a * 1.3, h * .75) for a, h in CORNIJA], .02)
    malha(d, [[(sx * (.925 - e), -.01 + sy * (.23 - e), z) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for e, z in ((.02, 1.14), (.004, 1.15), (0, 1.16), (0, 1.195), (.006, 1.21), (.014, 1.215))], True, True)
    for i in range(27):
        caixa(d2, (.034, .02, .028), (-.78 + i * .06, -.176, 1.1), .003)
    for s in (-1, 1):
        grosso(d, suave([(.66 * s, -.15, .86), (.66 * s, -.17, .93), (.66 * s, -.16, 1.0), (.66 * s, -.2, 1.07), (.66 * s, -.21, 1.12)], 6), [(.05, .022 + .0014 * i) for i in range(25)], 14)
        ball(lt, (.66 * s, -.185, .95), (.022, .014, .022), seg=14)
    # cão de ferro, lenha e brasas
    for s in (-1, 1):
        x = .2 * s
        tube(fe, [(x, -.1, .125), (x, .14, .125)], .011)
        grosso(fe, suave([(x - .05, -.12, .07), (x - .015, -.12, .12), (x, -.12, .19), (x, -.12, .24)], 5), [.012] * 16, 10)
        grosso(fe, suave([(x + .05, -.12, .07), (x + .015, -.12, .12), (x, -.12, .16)], 5), [.012] * 11, 10)
        ball(lt, (x, -.12, .26), .024, seg=16)
    cs, ct = mat("casca", (.36, .22, .13)), mat("madeira_corte", (.78, .57, .35))
    for (a, b, r) in (((-.27, .04, .175), (.27, -.02, .18), .045), ((-.25, -.05, .172), (.25, .08, .175), .04), ((-.2, .0, .25), (.22, .03, .245), .04)):
        A, B = Vector(a), Vector(b)
        galho(cs, [A, A.lerp(B, .5) + Vector((0, .01, .008)), B], r, r * .92, 14, .06, 5)
        for p, s in ((A, -1), (B, 1)):
            e = Vector((0, 0, 1)).rotation_difference((B - A).normalized() * s).to_euler()
            lathe(ct, [(0, .003), (r * .7, .002), (r * .8, -.004)], tuple(p), [math.degrees(v) for v in e], steps=16)
    for i in range(34):
        pedrinha(liso("brasa", (1, .3, .06), .9) if i % 4 == 0 else k, (random.uniform(-.27, .27), random.uniform(-.08, .12), .085), (random.uniform(.015, .03),) * 3)
    # enfeites do consolo: castiçal, relógio, vaso com flores, livros e porta-retrato
    lathe(lt, [(0, 0), (.045, 0), (.047, .005), (.03, .014), (.012, .02), (.01, .05), (.017, .06), (.01, .07), (.012, .1), (.024, .11), (.024, .125), (.018, .125), (0, .11)], (-.72, -.02, 1.215), steps=28)
    lathe(liso("vela", (.98, .94, .82), .4), [(.014, .11), (.0145, .19), (.012, .2), (.006, .196), (0, .195)], (-.72, -.02, 1.215), steps=18)
    fio(k, [(-.72, -.02, 1.41), (-.718, -.02, 1.425)], .0015)
    malha(d2, [[(x, y, z) for x, z in [(-.16, 1.215), (.16, 1.215), (.16, 1.235), (.12, 1.245)] + [(.105 * math.cos(math.pi * i / 16), 1.29 + .105 * math.sin(math.pi * i / 16)) for i in range(17)] + [(-.12, 1.245), (-.16, 1.235)]] for y in (-.07, .04)], True, True)
    lathe(lt, [(0, 0), (.078, 0), (.08, .006), (.07, .01)], (0, -.07, 1.305), (90, 0, 0), steps=40)
    lathe(mat("papel", (.97, .95, .87)), [(0, .0075), (.069, .0075)], (0, -.07, 1.305), (90, 0, 0), steps=40)
    for q in range(12):
        an = TAU * q / 12
        caixa(k, (.003, .001, .011), (math.sin(an) * .058, -.078, 1.305 + math.cos(an) * .058), 0, 1, (0, math.degrees(an), 0))
    for an, l in ((-1.05, .034), (.95, .052)):
        caixa(k, (.0045, .001, l), (math.sin(an) * l / 2, -.0785, 1.305 + math.cos(an) * l / 2), 0, 1, (0, math.degrees(an), 0))
    vs = liso("ceramica", (.18, .42, .68), .15)
    lathe(vs, [(0, 0), (.042, 0), (.045, .006), (.06, .04), (.075, .09), (.065, .13), (.036, .165), (.032, .185), (.048, .2), (.043, .2), (.028, .18), (0, .17)], (.66, 0, 1.215), steps=36)
    lathe(liso("friso_branco", (.95, .95, .92), .2), [(.0725, .072), (.0768, .09), (.0732, .108)], (.66, 0, 1.215), steps=36)
    cl = [liso("flor%d" % q, c, .6) for q, c in enumerate(((.95, .75, .2), (.92, .35, .4), (.96, .94, .9)))]
    vd = liso("folha", (.22, .48, .17), .7)
    it = []
    for q in range(9):
        a, h, r = q * 2.4, random.uniform(.3, .4), random.uniform(.03, .09)
        p = (.66 + math.cos(a) * r, math.sin(a) * r, 1.215 + h)
        fio(vd, suave([(.66, 0, 1.4), (.66 + math.cos(a) * r * .6, math.sin(a) * r * .6, 1.215 + h * .8), p], 4), .0025, 5)
        it += [((.66 + math.cos(a) * r * .5, math.sin(a) * r * .5, 1.2 + h * .8), (math.cos(a + 1), math.sin(a + 1), .5), .06), ((.66 + math.cos(a) * r * .7, math.sin(a) * r * .7, 1.2 + h * .88), (math.cos(a - 1), math.sin(a - 1), .4), .05)]
        for e in range(8):
            b = TAU * e / 8
            o = ball(cl[q % 3], (0, 0, 0), (.015, .008, .003), seg=8)
            o.data.transform(Matrix.Translation(p) @ Vector((0, 0, 1)).rotation_difference(Vector((math.cos(a) * .6, math.sin(a) * .6 - .4, .7)).normalized()).to_matrix().to_4x4() @ Matrix.Rotation(b, 4, "Z") @ Matrix.Translation((.018, 0, .003)))
        ball(liso("miolo", (.5, .3, .1), .8), p, .0085, seg=8)
    folhas(vd, it, (.66, 0, 1.3))
    x = -.52
    for q, (w, h, c) in enumerate(((.035, .2, (.5, .12, .12)), (.028, .175, (.14, .3, .4)), (.04, .19, (.18, .36, .2)))):
        m = liso("livro%d" % q, c, .6)
        caixa(m, (w, .14, h), (x + w / 2, .02, 1.215 + h / 2), .004, 2)
        for z in (.25, .75):
            caixa(lt, (w + .001, .002, .004), (x + w / 2, -.0505, 1.215 + h * z), 0)
        x += w + .002
    antes = cena()
    placa(lt, .15, .19, .014, .008, (0, 0, .095), .004)
    placa(mat("papel", (.97, .95, .87)), .125, .165, .004, .003, (0, -.0075, .095), .001)
    placa(liso("foto_ceu", (.5, .72, .85), .6), .1, .125, .002, .002, (0, -.0105, .1), .0004)
    ball(liso("foto_porco", (.95, .62, .62), .6), (0, -.011, .09), (.03, .003, .032), seg=16)
    for s in (-1, 1):
        ball(liso("foto_porco", (.95, .62, .62), .6), (.02 * s, -.0112, .122), (.009, .002, .011), seg=10)
        ball(k, (.011 * s, -.0142, .098), .0032, seg=8)
    ball(liso("foto_focinho", (.85, .45, .48), .6), (0, -.0135, .086), (.012, .002, .009), seg=12)
    gira(novos(antes), Matrix.Translation((.38, .02, 1.215)) @ Matrix.Rotation(-.25, 4, "Z") @ Matrix.Rotation(-.16, 4, "X"))


def estante_titulos():
    """A da sala de música: a prateleira da altura dos olhos fica livre para os livros de verdade (livros_estante.gd)."""
    estante_livros(True)


def estante_livros(livre=False):
    random.seed(9)
    d, d2, lt = mat("madeira", MAD), mat("madeira2", (.27, .13, .06)), metal("latao", LATAO, .28)
    L, H, P = 1.3, 1.9, .32
    caixa(d2, (L - .02, .018, H - .04), (0, P / 2 - .01, H / 2), 0)
    for s in (-1, 1):
        caixa(d, (.05, P, H - .06), (s * (L / 2 - .025), 0, H / 2 - .02), .006)
        for k in range(4):   # caneluras na frente
            caixa(d2, (.0035, .004, H - .3), (s * (L / 2 - .025) - .012 + k * .008, -P / 2 - .0005, H / 2), .001, 1)
        malha(d, [[(s * (L / 2 + .0005 * 0 + dd), y, z) for y, z in ((-.12, .15), (.12, .15), (.12, 1.7), (-.12, 1.7))] for dd in (0, .006)], True, True)
    moldura(d, L, P, 0, [(a, h * 1.1) for a, h in RODAPE])
    moldura(d, L, P, H - .06, [(a * 1.35, h * 1.4) for a, h in CORNIJA])
    n = 16   # sanefa recortada
    cont = [(-.6 + 1.2 * i / n, 1.8 - .035 * abs(math.cos(math.pi * 2 * i / n))) for i in range(n + 1)]
    malha(d, [[(x, y, z) for x, z in cont + [(.6, 1.845), (-.6, 1.845)]] for y in (-.158, -.142)], True, True)
    cores = [liso("livro%d" % k, c, .55) for k, c in enumerate(((.55, .11, .1), (.1, .24, .42), (.13, .34, .2), (.66, .46, .13), (.33, .15, .37), (.8, .74, .6), (.2, .14, .11)))]
    pp = mat("papel", (.96, .92, .82))
    def livro(x, z, w, h, prof, inclina=0.0, m=None):
        antes = cena()
        m = m or random.choice(cores)
        n = 7   # capa com lombada redonda
        lomb = [(w / 2 * math.cos(math.pi + math.pi * i / (n - 1)), -.006 * math.sin(math.pi * i / (n - 1))) for i in range(n)]
        cont = [(a, b) for a, b in lomb] + [(w / 2, prof), (w / 2 - .003, prof), (w / 2 - .003, .004), (-w / 2 + .003, .004), (-w / 2 + .003, prof), (-w / 2, prof)]
        malha(m, [[(a, b, q) for a, b in cont] for q in (0, h)], True, True)
        caixa(pp, (w - .006, prof - .008, h - .012), (0, prof / 2, h / 2), 0)
        est = random.random()
        for q in ((.16, .22, .8) if est < .5 else (.12, .88)):
            caixa(lt, (w * .8, .0015, .0035), (0, -.0062, h * q), 0)
        if est > .35 and w > .03:
            caixa(lt if est < .7 else pp, (w * .5, .0015, h * .2), (0, -.0062, h * .6), 0)
        gira(novos(antes), Matrix.Translation((x, -.12 + random.uniform(0, .02), z)) @ Matrix.Rotation(inclina, 4, "Y"))
    enfeites = {1: "globo", 2: "coruja", 3: "planta"}
    for q in range(5):
        z = .085 + q * .35
        caixa(d, (L - .08, P - .02, .03), (0, 0, z), .005)
        z += .015
        x, fim = -L / 2 + .065, L / 2 - .065
        vazio = {1: (.18, .44), 2: (-.5, -.26), 3: (.28, .52), 4: (-.1, .14)}.get(q)
        if livre and q == 3:
            continue
        while x < fim - .03:
            if vazio and x + .03 > vazio[0] and x < vazio[1]:
                x = vazio[1]
                continue
            w, h = random.uniform(.024, .052), random.uniform(.2, .285)
            if vazio and x < vazio[0] and x + w > vazio[0]:
                x = vazio[1]
                continue
            if x + w > fim:
                break
            livro(x + w / 2, z, w, h, .2)
            x += w + .0015
        if vazio:
            cx = sum(vazio) / 2
            if q == 1:   # globo
                lathe(lt, [(0, 0), (.05, 0), (.045, .01), (.012, .018), (.01, .05)], (cx, -.03, z), steps=24)
                ball(liso("mar", (.2, .45, .65), .3), (cx, -.03, z + .13), .072, seg=28)
                blob("p", liso("terra", (.45, .6, .28), .7), [((cx + math.cos(a) * math.cos(b) * .066, -.03 + math.sin(a) * math.cos(b) * .066, z + .13 + math.sin(b) * .066), .018 + .008 * (k % 3)) for k, (a, b) in enumerate([(random.uniform(0, TAU), random.uniform(-1, 1)) for _ in range(22)])], voxel=.004, it=1)
                fio(lt, [(cx + math.cos(t) * .084, -.03, z + .13 + math.sin(t) * .084) for t in [-1.6 + 3.2 * i / 20 for i in range(21)]], .004, 8)
            elif q == 2:   # três livros deitados com xícara
                for e in range(3):
                    caixa(cores[(e * 2 + 1) % 7], (.2 - e * .015, .15, .036), (cx, -.03, z + .018 + e * .037), .004, 2, (0, 0, e * 7 - 6))
                    caixa(pp, (.19 - e * .015, .146, .028), (cx + .008, -.032, z + .018 + e * .037), 0, 1, (0, 0, e * 7 - 6))
                xi = liso("ceramica", (.95, .93, .85), .2)
                lathe(xi, [(0, 0), (.022, 0), (.034, .03), (.036, .05), (.033, .05), (.03, .03), (0, .01)], (cx, -.03, z + .112), steps=24)
                fio(xi, suave([(cx + .034, -.03, z + .15), (cx + .053, -.03, z + .148), (cx + .05, -.03, z + .13), (cx + .031, -.03, z + .128)], 4), .004, 8)
            elif q == 3:   # plantinha pendurada
                lathe(liso("vaso_barro", (.72, .36, .2), .8), [(0, 0), (.038, 0), (.05, .07), (.054, .072), (.054, .088), (.046, .088), (.044, .075), (0, .072)], (cx, -.05, z), steps=28)
                it = []
                for e in range(9):
                    a = TAU * e / 9
                    c, s = math.cos(a), math.sin(a) * .7
                    l = random.uniform(.6, 1.1) if s < .2 else .45
                    pts = suave([(cx + c * .02, -.05 + s * .02, z + .08), (cx + c * .06, -.05 + s * .06, z + .125), (cx + c * .09, -.05 + s * .1, z + .07 * l), (cx + c * .1, -.05 + s * .12, z + .1 - .13 * l)], 4)
                    fio(mat("folha", (.24, .5, .2)), pts, .002, 4)
                    it += [(p, (c + random.uniform(-.6, .6), s + random.uniform(-.6, .6), -.2), .034) for p in pts[2:]]
                folhas(liso("folha", (.24, .5, .2), .7), it, (cx, -.05, z + .02))
            else:   # ampulheta
                for e in (0, .16):
                    lathe(d2, [(0, 0), (.05, 0), (.052, .006), (.05, .014), (0, .014)], (cx, -.04, z + e), steps=24)
                lathe(liso("vidro_claro", (.75, .88, .92), .08), [(.036, .014), (.04, .04), (.03, .065), (.006, .086), (.03, .108), (.04, .134), (.036, .16)], (cx, -.04, z), steps=28)
                lathe(mat("areia", (.93, .75, .42)), [(0, .062), (.034, .036), (.036, .016), (0, .016)], (cx, -.04, z), steps=20)
                for e in range(3):
                    a = TAU * e / 3 + .5
                    tube(lt, [(cx + math.cos(a) * .045, -.04 + math.sin(a) * .045, z + .01), (cx + math.cos(a) * .045, -.04 + math.sin(a) * .045, z + .165)], .0035)


def banco_piano():
    k, c, lt = liso("laca", (.03, .026, .03), .15), mat("couro_banco", (.08, .07, .08)), metal("latao", LATAO, .28)
    from blender_estofados import almofada as al
    nx, ny = 5, 3   # assento capitonê
    N, M = 60, 34
    linhas = []
    for j in range(M + 1):
        v = j / M * 2 - 1
        l = []
        for i in range(N + 1):
            u = i / N * 2 - 1
            bx, by = (u + 1) / 2 * nx * 2, (v + 1) / 2 * ny * 2
            s = abs(math.sin((bx + by) * math.pi / 2) * math.sin((bx - by) * math.pi / 2))
            borda = (1 - abs(u) ** 10) * (1 - abs(v) ** 10)
            l.append((u * .33, v * .16, .345 + .05 * borda ** .5 + .022 * s ** .6 * borda))
        linhas.append(l)
    malha(c, linhas)
    for j in range(1, ny * 2):
        for i in range(1, nx * 2):
            if (i + j) % 2 == 0:
                ball(c, ((i / nx - 1) * .33, (j / ny - 1) * .16, .398), (.0085, .0085, .005), seg=10)
    al(c, c, (.665, .325, .05), (0, 0, .35), .0)
    malha(k, [[(sx * (.34 - e), sy * (.17 - e), z) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for e, z in ((.012, .268), (.002, .274), (0, .285), (0, .318), (.006, .326))], True, True)
    for i in range(30):
        for s in (-1, 1):
            ball(lt, (-.319 + i * .022, .164 * s, .333), .0045, seg=8)
    for sx in (-1, 1):
        lathe(lt, [(.0, 0), (.02, 0), (.022, .01), (.022, .025), (.012, .03)], (.345 * sx, 0, .297), (0, 90 * sx, 0), steps=24)   # regulagem
        for sy in (-1, 1):
            x, y = .295 * sx, .13 * sy
            lathe(k, [(.017, .018), (.022, .03), (.018, .045), (.024, .06), (.03, .13), (.03, .2), (.02, .225), (.03, .235), (.03, .275), (0, .275)], (x, y, 0), steps=24, warp=lambda v: Vector((v.x * (1 + .05 * math.cos(math.atan2(v.y, v.x) * 8)), v.y * (1 + .05 * math.cos(math.atan2(v.y, v.x) * 8)), v.z)) if .06 < v.z < .21 else v)
            lathe(lt, [(0, 0), (.013, 0), (.019, .01), (.018, .02), (0, .024)], (x, y, 0), steps=20)
    for sy in (-1, 1):
        tube(k, [(-.295, .13 * sy, .11), (.295, .13 * sy, .11)], .009)


def mesa_russa():
    random.seed(4)
    d, d2, f, g = mat("madeira", MAD), mat("madeira2", (.25, .12, .06)), mat("feltro", (.35, .08, .1)), metal("latao", LATAO, .28)
    lathe(d, [(.6, .5), (.66, .5), (.69, .51), (.7, .555), (.735, .56), (.755, .572), (.762, .588), (.755, .604), (.72, .614), (.68, .614), (.66, .608), (.64, .6)], steps=72)
    lathe(f, [(0, .6), (.645, .6)], steps=72)
    lathe(g, [(.642, .6), (.644, .6035), (.65, .6035), (.652, .6)], steps=72)
    for r in (.2, .23):
        lathe(g, [(r, .6005), (r + .003, .602), (r + .006, .6005)], steps=56)
    for k in range(6):   # copinhos embutidos e naipes
        a = TAU * k / 6
        c, s = math.cos(a), math.sin(a)
        lathe(g, [(.0, .609), (.028, .609), (.03, .6165), (.036, .6165), (.036, .612)], (c * .705, s * .705, 0), steps=20)
        for q in range(3):
            b = a + TAU / 12 + (q - 1) * .12
            ball(g, (math.cos(b) * .708, math.sin(b) * .708, .614), .006, seg=8)
        malha(g, [[(c * .44 + p[0] * .03, s * .44 + p[1] * .03, .6012) for p in ((0, 1.3), (.8, 0), (0, -1.3), (-.8, 0))]] + [[(c * .44, s * .44, .6014)] * 4], True)
    for k in range(24):
        a = TAU * k / 24
        caixa(d2, (.012, .05, .03), (math.cos(a) * .693, math.sin(a) * .693, .535), .004, 2, (0, 0, math.degrees(a)))
    lathe(d2, [(0, .5), (.3, .5), (.3, .485), (.22, .475), (.13, .455), (.1, .43)], steps=40)
    gomo = lambda v: Vector((v.x * (1 + .045 * math.cos(math.atan2(v.y, v.x) * 10)), v.y * (1 + .045 * math.cos(math.atan2(v.y, v.x) * 10)), v.z))
    lathe(d, [(.095, .44), (.085, .41), (.1, .36), (.13, .3), (.13, .25), (.1, .2), (.08, .17)], steps=80, warp=gomo)
    for z, r in ((.435, .105), (.18, .098)):
        lathe(g, [(r * .8, z - .008), (r, z - .005), (r, z + .005), (r * .8, z + .008)], steps=36)
    lathe(d2, [(.09, .17), (.11, .15), (.12, .12), (.1, .1), (0, .1)], steps=36)
    for k in range(4):
        a = k * math.pi / 2 + .4
        c, s = math.cos(a), math.sin(a)
        grosso(d, suave([(c * .05, s * .05, .13), (c * .15, s * .15, .14), (c * .25, s * .25, .09), (c * .32, s * .32, .03)], 6), [(.032 - .0007 * i, .042 - .0012 * i) for i in range(19)], 14)
        ball(g, (c * .335, s * .335, .024), .025, seg=16)


# ---------------------------------------------------------------- banheiro

def privada():
    w, a, d, lt = liso("louca", BR, .12), metal("cromado", CR, .18), mat("madeira", MAD2), metal("latao", LATAO, .28)
    dy = lambda v: -.0
    # bacia: pé com degraus, bojo e aro
    def aro(k, z, y=0.0, n=48):   # planta em ovo
        return [(math.cos(t) * .18 * k, y + (math.sin(t) * (.235 if math.sin(t) < 0 else .19)) * k, z) for t in [TAU * i / n for i in range(n)]]
    malha(w, [aro(.66, 0, .03), aro(.68, .012, .03), aro(.66, .03, .03), aro(.58, .045, .03), aro(.54, .1, .035), aro(.55, .16, .03), aro(.66, .22, .02), aro(.85, .28, .005), aro(.97, .325), aro(1.01, .35), aro(1.02, .365), aro(1.0, .378), aro(.95, .382), aro(.78, .38), aro(.74, .37), aro(.72, .34), aro(.6, .27, -.01), aro(.4, .22, -.02), aro(.25, .21, -.02)], True, True)
    malha(liso("agua", (.5, .8, .92), .05), [aro(.55, .255, -.012), aro(.01, .255, -.012)], True)
    for s in (-1, 1):
        lathe(a, [(.012, 0), (.012, .008), (.006, .014), (0, .015)], (.105 * s, .06, .028), steps=12)
    # assento de madeira aberto em ovo
    malha(d, [aro(.76, .384), aro(1.0, .384), aro(1.04, .39), aro(1.05, .4), aro(1.02, .408), aro(.98, .411), aro(.8, .411), aro(.75, .407), aro(.73, .398), aro(.76, .384)], True)
    # caixa e tampa da caixa
    malha(w, [[(sx * (.18 + e), .283 + sy * (.085 + e * .7), z) for sx, sy in ((-1, -1), (-.5, -1.06), (0, -1.08), (.5, -1.06), (1, -1), (1, 1), (-1, 1))] for e, z in ((-.03, .38), (-.012, .386), (0, .4), (.004, .5), (.006, .64), (.004, .648))], True, True)
    malha(w, [[(sx * (.187 + e), .283 + sy * (.093 + e), z) for sx, sy in ((-1, -1), (-.5, -1.06), (0, -1.08), (.5, -1.06), (1, -1), (1, 1), (-1, 1))] for e, z in ((-.004, .65), (.006, .653), (.01, .66), (.008, .672), (-.004, .681), (-.03, .685))], True, True)
    malha(w, [aro(.5, .36, .11), aro(.52, .3, .12), aro(.5, .2, .1)], True)
    caixa(w, (.2, .16, .13), (0, .23, .31), .03, 4)
    lathe(a, [(0, .684), (.028, .684), (.029, .69), (.022, .694), (.02, .691), (0, .691)], (0, .283, 0), steps=28)
    caixa(a, (.0015, .038, .001), (0, .283, .6915), 0)
    for s in (-1, 1):
        lathe(a, [(0, -.018), (.011, -.018), (.011, .018), (0, .018)], (.075 * s, .14, .405), (0, 90, 0), steps=16)
    # tampa de madeira levantada
    n = 40
    tp = lambda k, y: [(math.cos(t) * .18 * k, y, .62 - .0 + math.sin(t) * .2 * k * (1.06 if math.sin(t) > 0 else 1)) for t in [TAU * i / n for i in range(n)]]
    antes = cena()
    malha(d, [tp(.94, -.012), tp(1.01, -.01), tp(1.04, -.002), tp(1.03, .008), tp(.98, .012)], True, True)
    malha(d, [tp(.8, -.0125), tp(.78, -.017), tp(.7, -.018)], True, True)
    gira(novos(antes), Matrix.Translation((0, .14, .41)) @ Matrix.Rotation(math.radians(-7), 4, "X") @ Matrix.Translation((0, -.014, -.41)))
    # cano de água
    fio(a, suave([(.15, .33, .0), (.15, .33, .14), (.16, .32, .24), (.14, .3, .385)], 5), .006, 10)
    lathe(a, [(.012, .1), (.018, .105), (.018, .13), (.012, .135)], (.15, .33, 0), steps=14)
    gira([o for o in cena() if o.type == "MESH"], Matrix.Diagonal((1, 1, .92, 1)))   # assento na altura certa para sentar


def pia():
    w, a, d, t = liso("louca", BR, .12), metal("cromado", CR, .18), mat("madeira", MAD), mat("marmore", (.93, .91, .89))
    d2, lt = mat("madeira2", MAD2), metal("latao", LATAO, .28)
    caixa(d, (1.0, .4, .49), (0, .035, .315), .005)
    moldura(d, 1.0, .4, .06, [(a_, h * .7) for a_, h in RODAPE], .035)
    for s in (-1, 1):
        almofadado(d2, .4, .4, (.225 * s, -.185, .335), .009, None, .03, .055)
        pegador(lt, (.052 * s, -.185, .34), .013)
        lathe(d2, [(.014, .11), (.02, .125), (.02, .145), (.013, .16), (.016, .3), (.013, .5), (.02, .515), (.02, .535), (.014, .55)], (.475 * s, -.172, 0), steps=20)
        for y in (-.13, .19):
            lathe(d, [(.018, 0), (.03, .012), (.036, .035), (.026, .06), (0, .06)], (.46 * s, y, 0), steps=20)
    tampo(t, 1.06, .48, .58, .04, .02)
    caixa(t, (1.04, .02, .09), (0, .25, .645), .005)
    for s in (-1, 1):
        x = .25 * s
        oval(w, [(.12, .598), (.13, .605), (.155, .635), (.172, .665), (.178, .674), (.172, .68), (.162, .674), (.148, .655), (.12, .628), (.07, .614), (0, .611)], (x, -.005, 0), 1, .92)
        lathe(a, [(0, .6125), (.013, .6125), (.016, .6145), (.019, .612)], (x, -.005, 0), steps=20)
        lathe(a, [(.026, .6), (.026, .606), (.016, .615), (.013, .625)], (x, .19, 0), steps=24)
        grosso(a, suave([(x, .19, .61), (x, .19, .72), (x, .18, .785), (x, .135, .805), (x, .098, .78), (x, .09, .745)], 6), [.0125 - .00012 * i for i in range(31)], 16)
        lathe(a, [(.0095, 0), (.0125, .002), (.0125, .012), (.01, .014)], (x, .0895, .735), steps=16)
        for q in (-1, 1):
            lathe(a, [(.021, .6), (.02, .606), (.012, .614), (.01, .636), (.016, .64), (.016, .65), (0, .652)], (x + .07 * q, .19, 0), steps=20)
            for e in range(4):
                b = e * math.pi / 2 + .5
                tube(a, [(x + .07 * q, .19, .645), (x + .07 * q + math.cos(b) * .024, .19 + math.sin(b) * .024, .645)], .0042)
                ball(a, (x + .07 * q + math.cos(b) * .025, .19 + math.sin(b) * .025, .645), .0062, seg=8)
            ball(liso("ponto%d" % (q > 0), (.85, .15, .12) if q > 0 else (.15, .35, .8), .3), (x + .07 * q, .19, .653), (.007, .007, .003), seg=10)
    # saboneteira, sabonete, copo com escovas, pasta e vidro de sabão
    lathe(w, [(0, .6), (.045, .6), (.055, .61), (.052, .612), (.04, .605), (0, .605)], (0, -.09, 0), steps=28, warp=lambda v: Vector((v.x * 1.2, v.y * .85, v.z)))
    almofada(liso("sabao", (.96, .56, .74), .35), liso("sabao", (.96, .56, .74), .35), (.072, .046, .026), (0, -.09, .62), .004, 3)
    for k in range(5):
        ball(liso("espuma", (1, 1, 1), .2), (.02 + .009 * math.cos(k * 1.3), -.08 + .009 * math.sin(k * 1.3), .635), .004 + .0015 * (k % 2), seg=8)
    cp = liso("copo", (.35, .75, .85), .1)
    lathe(cp, [(0, .6), (.03, .6), (.032, .604), (.036, .69), (.0335, .69), (.029, .607), (0, .606)], (0, .13, 0), steps=28)
    for k, c in enumerate(((.95, .2, .25), (.2, .7, .3), (.98, .7, .15))):
        b = k * TAU / 3 + .5
        p0, p1 = Vector((math.cos(b) * .008, .13 + math.sin(b) * .008, .61)), Vector((math.cos(b) * .034, .13 + math.sin(b) * .03, .775))
        grosso(liso("escova%d" % k, c, .25), [p0, p0.lerp(p1, .5), p0.lerp(p1, .8), p1], [.004, .005, .0032, .0045], 10)
        for e in range(4):
            q = p0.lerp(p1, .86 + e * .045)
            caixa(w, (.007, .013, .005), (q.x - math.cos(b) * .001, q.y - .009, q.z), .001, 1)
    grosso(liso("pasta", (.97, .97, .98), .3), [(.07, .1, .606), (.09, .06, .609), (.115, .01, .612)], [(.018, .002), (.017, .008), (.012, .011)], 14)
    lathe(liso("pasta_tampa", (.15, .45, .8), .3), [(0, 0), (.011, 0), (.009, .016), (0, .017)], (.115, .01, .612), (82, 0, 28), steps=16)


def banheira():
    w, a, g = liso("louca", BR, .1), metal("cromado", CR, .18), metal("latao", LATAO, .25)
    sobe = lambda v: Vector((v.x, v.y, v.z + (.055 * (abs(v.x) / .78) ** 3 if v.z > .3 else 0)))
    lathe(w, [(0, .11), (.17, .11), (.24, .14), (.285, .21), (.32, .33), (.342, .46), (.352, .49), (.37, .497), (.382, .51), (.38, .525), (.366, .532), (.35, .525), (.336, .5), (.31, .36), (.27, .24), (.21, .18), (0, .165)], steps=72,
          warp=lambda v: sobe(Vector((v.x * 2.05, v.y, v.z))))
    lathe(liso("agua", (.42, .76, .93), .04), [(0, .412), (.1, .413), (.2, .411), (.318, .412)], steps=56, warp=lambda v: Vector((v.x * 2.05, v.y, v.z)))
    random.seed(3)
    esp = liso("espuma", (1, 1, 1), .3)
    blob("p", esp, [((random.uniform(-.55, .4), random.uniform(-.2, .2), .412 + random.uniform(0, .035)), random.uniform(.028, .07)) for _ in range(70)], voxel=.012, it=2)
    for _ in range(46):
        ball(liso("bolha", (.93, .97, 1), .05), (random.uniform(-.55, .45), random.uniform(-.22, .22), .43 + random.uniform(0, .055)), random.uniform(.007, .018), seg=10)
    for sx in (-1, 1):   # pés de garra com bola
        for sy in (-1, 1):
            x, y = .5 * sx, .17 * sy
            grosso(g, suave([(x * .9, y * .9, .19), (x * 1.04, y * 1.18, .17), (x * 1.12, y * 1.38, .11), (x * 1.08, y * 1.36, .06)], 6), [(.036 - .0011 * i, .026 - .0005 * i) for i in range(19)], 14)
            ball(liso("ceramica_pe", (.95, .95, .93), .1), (x * 1.09, y * 1.4, .028), .028, seg=18)
            for e in (-.7, 0, .7):
                b = math.atan2(sy, sx) + e
                grosso(g, suave([(x * 1.08, y * 1.36, .068), (x * 1.09 + math.cos(b) * .024, y * 1.4 + math.sin(b) * .024, .055), (x * 1.09 + math.cos(b) * .033, y * 1.4 + math.sin(b) * .033, .02)], 4), [.0095 - .0006 * i for i in range(9)], 8)
            ball(g, (x * 1.0, y * 1.12, .2), (.03, .024, .022), seg=14)
    # torneira de coluna com chuveirinho de telefone
    for s in (-1, 1):
        y = .055 * s
        lathe(a, [(0, 0), (.03, 0), (.03, .006), (.014, .014), (.0115, .02)], (.83, y, 0), steps=20)
        tube(a, [(.83, y, 0), (.83, y, .66)], .0115)
        for z in (.2, .5):
            lathe(a, [(.011, -.01), (.017, -.006), (.017, .006), (.011, .01)], (.83, y, z), steps=16)
        lathe(a, [(.018, 0), (.014, .012), (.01, .022)], (.83, y + .012 * s, .67), (-90 * s, 0, 0), steps=16)
        for e in range(4):
            b = e * math.pi / 2 + .6
            tube(a, [(.83, y + .034 * s, .67), (.83 + math.cos(b) * .027, y + .034 * s, .67 + math.sin(b) * .027)], .0045)
            ball(w, (.83 + math.cos(b) * .029, y + .034 * s, .67 + math.sin(b) * .029), .0075, seg=8)
    tube(a, [(.83, -.075, .67), (.83, .075, .67)], .019)
    grosso(a, suave([(.83, 0, .67), (.79, 0, .685), (.73, 0, .69), (.695, 0, .665), (.69, 0, .635)], 6), [.0165 - .0001 * i for i in range(25)], 16)
    tube(a, [(.83, 0, .68), (.83, 0, .78)], .009)
    for s in (-1, 1):
        fio(a, suave([(.83, 0, .765), (.83, .025 * s, .775), (.83, .035 * s, .8)], 4), .005, 8)
    grosso(w, [(.83, -.075, .805), (.83, .0, .812), (.83, .07, .807)], [.011, .013, .011], 14)
    lathe(a, [(.0, .0), (.034, 0), (.036, .006), (.016, .022), (.01, .03)], (.815, -.1, .79), (0, 50, 0), steps=24)
    fio(a, [(.83 + .0 + math.sin(i * .16) * .02, .078 - .03 * math.sin(i / 40 * math.pi) * 1.4 + i * .0004, .8 - .3 * math.sin(i / 40 * math.pi) + i * -.003) for i in range(41)], .0055, 6)
    # patinho
    y, b2 = liso("pato", (1, .82, .1), .25), liso("bico", (1, .42, .08), .3)
    blob("p", y, [((-.2, -.06, .45), (.056, .042, .034)), ((-.16, -.06, .498), .031), ((-.175, -.06, .47), .025), ((-.255, -.06, .47), (.018, .018, .014)), ((-.27, -.06, .485), (.01, .012, .01))], voxel=.004, it=3)
    for s in (-1, 1):
        ball(y, (-.21, -.06 + .04 * s, .46), (.032, .01, .02), seg=16)
        ball(liso("preto", (.03, .03, .03), .1), (-.14, -.06 + .017 * s, .507), .0048, seg=8)
        ball(b2, (-.126, -.06, .4945 + .003 * s), (.016, .013, .004), seg=12)
    # toalha na beirada
    tt, tl = mat("tecido_toalha", (.95, .55, .45)), mat("tecido_toalha2", (.98, .92, .85))
    X = [.18 + .24 * i / 14 for i in range(15)]
    cai = [(-.318, .3), (-.325, .4), (-.342, .5), (-.352, .54), (-.37, .551), (-.388, .54), (-.395, .5), (-.4, .4), (-.402, .28), (-.402, .2)]
    malha(tt, [[(x, yy - (.006 * math.sin(i * 1.1) if zz < .45 and yy < -.37 else 0), zz) for i, x in enumerate(X)] for yy, zz in cai])
    malha(tl, [[(x, -.404 - .006 * math.sin(i * 1.1), zz) for i, x in enumerate(X)] for zz in (.26, .235)])
    for i in range(28):
        fio(tl, [(.182 + i * .0088, -.402, .2), (.182 + i * .0088, -.403, .182)], .002)


def chuveiro():
    a, w, v, lt = metal("cromado", CR, .18), liso("louca", BR, .15), mat("vidro", (.7, .9, .95)), metal("latao", LATAO, .28)
    malha(w, [[(sx * (.5 - e), sy * (.5 - e), z) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for e, z in ((0, 0), (0, .055), (.006, .066), (.016, .07), (.045, .07), (.055, .064), (.065, .045), (.1, .042), (.4, .036))], True, True)
    for i in range(5):   # frisos antiderrapantes
        for s in (-1, 1):
            caixa(liso("louca2", (.86, .87, .9), .5), (.5, .012, .003), (0, s * (.12 + i * .055), .044), .001, 1)
    lathe(a, [(0, .038), (.034, .038), (.04, .041), (.046, .038)], steps=28)
    for k in range(9):
        b = TAU * k / 8
        lathe(liso("escuro", (.05, .05, .06), .5), [(0, .0405), (.005, .0405)], (math.cos(b) * .022 * (k < 8), math.sin(b) * .022 * (k < 8), 0), steps=8)
    # coluna, chuveirão, chuveirinho com mangueira
    tube(a, [(0, .46, .75), (0, .46, 1.58)], .0125)
    grosso(a, suave([(0, .46, 1.56), (0, .455, 1.65), (0, .4, 1.7), (0, .27, 1.705), (0, .16, 1.7), (0, .135, 1.67)], 6), [.0125] * 31, 14)
    lathe(a, [(0, .034), (.016, .034), (.022, .022), (.1, .012), (.108, .006), (.106, 0), (0, -.001)], (0, .13, 1.63), (10, 0, 0), steps=44)
    for r, n in ((.03, 8), (.06, 14), (.088, 20)):
        for k in range(n):
            b = TAU * k / n
            y, z = .13 + math.sin(b) * r, 1.6275 + math.sin(b) * r * .176
            ball(liso("bico_agua", (.2, .22, .25), .6), (math.cos(b) * r, y, z), .0035, seg=6)
    for z in (.8, 1.5):
        lathe(a, [(.026, 0), (.026, .006), (.012, .012), (.012, .035)], (0, .495, z), (90, 0, 0), steps=20)
    lathe(a, [(0, -.16), (.024, -.16), (.026, -.15), (.026, .15), (.024, .16), (0, .16)], (0, .465, .8), (0, 90, 0), steps=24)
    for s in (-1, 1):
        lathe(a, [(.026, .158), (.031, .163), (.031, .196), (.026, .204), (0, .206)], (0, .465, .8), (0, 90 * s, 0), steps=24, warp=lambda q: Vector((q.x * (1 + .05 * math.cos(math.atan2(q.y, q.x) * 8)), q.y * (1 + .05 * math.cos(math.atan2(q.y, q.x) * 8)), q.z)))
        lathe(liso("ponto%d" % (s > 0), (.85, .15, .12) if s > 0 else (.15, .35, .8), .3), [(0, .001), (.012, 0)], (.206 * s, .465, .8), (0, 90 * s, 0), steps=16)
    grosso(a, [(.05, .43, 1.18), (.06, .4, 1.27), (.065, .385, 1.33)], [.011, .013, .012], 14)
    lathe(a, [(0, .02), (.014, .018), (.036, .004), (.036, -.004), (0, -.005)], (.066, .366, 1.35), (55, 0, 0), steps=28)
    lathe(a, [(.0125, -.02), (.021, -.016), (.021, .016), (.0125, .02)], (0, .46, 1.23), steps=18)
    tube(a, [(.01, .45, 1.23), (.05, .425, 1.23)], .009)
    fio(a, suave([(.05, .432, 1.18), (.07, .42, 1.0), (.12, .41, .68), (.16, .41, .52), (.13, .42, .5), (.06, .44, .62), (.02, .455, .775)], 8), .0065, 8)
    # vidro com moldura e puxador
    caixa(v, (.01, .95, 1.62), (-.49, 0, .9), .002)
    for y in (-.485, .485):
        caixa(a, (.028, .028, 1.68), (-.49, y, .9), .008, 3)
    for z in (.085, 1.73):
        caixa(a, (.028, .98, .028), (-.49, 0, z), .008, 3)
    for s in (-1, 1):
        grosso(a, suave([(-.49 + .005 * s, -.36, .85), (-.49 + .045 * s, -.36, .87), (-.49 + .05 * s, -.36, .97), (-.49 + .045 * s, -.36, 1.07), (-.49 + .005 * s, -.36, 1.09)], 5), [.008] * 21, 10)
    # cesto de arame com xampus, sabonete e bucha
    for z in (.94, .985):
        q = [(.18, .485), (.18, .385), (.42, .385), (.42, .485), (.18, .485)]
        for (x0, y0), (x1, y1) in zip(q, q[1:]):
            tube(a, [(x0, y0, z), (x1, y1, z)], .004)
    for i in range(13):
        x = .18 + i * .02
        fio(a, [(x, .485, .94), (x, .385, .94), (x, .385, .985)], .002, 5)
    for k, c in enumerate(((1, .45, .6), (.3, .75, .5), (.4, .55, .95))):
        x = .212 + k * .058
        m = liso("xampu%d" % k, c, .15)
        lathe(m, [(0, 0), (.022, 0), (.0245, .005), (.0255, .07 + k * .01), (.02, .092 + k * .01), (.01, .1 + k * .01)], (x, .435, .944), steps=24)
        lathe(w, [(.01, .1 + k * .01), (.012, .101 + k * .01), (.012, .122 + k * .01), (0, .123 + k * .01)], (x, .435, .944), steps=16)
        placa(w, .03, .035, .002, .004, (x, .4095, .985), .0005)
    blob("p", liso("bucha", (1, .8, .3), .9), [((.385 + math.cos(k * 2.1) * .018, .435 + math.sin(k * 2.1) * .018, .965 + (k % 3) * .008), .016) for k in range(9)], voxel=.0035, it=1)


TUDO = {f.__name__: f for f in (cama, criado_mudo, abajur, guarda_roupa, porta, portinhola, armario, bancada, fogao, geladeira, mesa_jantar, cadeira, lareira, estante_livros, estante_titulos, banco_piano, mesa_russa, privada, pia, banheira, chuveiro)}
if __name__ == "__main__":
    quais = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for n, f in TUDO.items():
        if not quais or n in quais:
            clear()
            f()
            salva(n)
            if n == "cama":
                clear()
                cama((.85, .35, .5))
                salva("cama_rosa")
