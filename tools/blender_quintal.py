"""Quintal e praça em detalhe: árvore com folhas de verdade, bancos, cerca, poste, churrasqueira... Modelos próprios, feitos por código.
Uso: "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_quintal.py [-- nomes]
Saída: poker/assets/models/casa_<nome>.glb, mesmos tamanhos e origens dos antigos. Frente = -Y.
Nomes de material que o jogo troca por textura: madeira*, tecido*, pedra*, casca*, latao, couro... (materiais.gd).
"""
import math
import os
import random
import sys
import bpy
import bmesh
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from blender_cabecas import ball, blob, clear, lathe, link, mat, ring, tube, chain
from blender_estofados import almofada, caixa, grosso, malha, suave
from blender_casa import CR, LATAO, MAD, MAD2, salva
from blender_pavio import liso, metal
TAU = math.tau
CASCA, CASCA2 = (.36, .23, .14), (.27, .17, .11)


def parafuso(m, c, eixo="y", r=.011):
    """Cabeça de parafuso abaulada. eixo = para onde ela aponta."""
    rot = {"y": (90, 0, 0), "-y": (90, 0, 0), "+y": (-90, 0, 0), "z": (0, 0, 0), "x": (0, 90, 0), "-x": (0, -90, 0)}[eixo]
    lathe(m, [(r, 0), (r * 1.05, r * .25), (r * .75, r * .6), (0, r * .75)], c, rot, steps=10)


def tabua(m, size, c, rot=(0, 0, 0), gasto=.004, bevel=.007):
    """Tábua com quina macia e um empeno leve: cada uma sai um tiquinho diferente."""
    return caixa(m, [s - random.uniform(0, gasto) if i < 2 else s for i, s in enumerate(size)], [v + random.uniform(-gasto, gasto) * .3 for v in c], bevel, 2,
                 [r + random.uniform(-.25, .25) for r in rot])


def galho(m, pts, r0, r1, lados=12, casca=.12, n=6):
    """Tronco/galho torto que afina, com a casca em gomos."""
    P = [Vector(p) for p in suave(pts, n)]
    N, linhas = len(P), []
    x = Vector((1, .13, .07))
    for i, p in enumerate(P):
        d = (P[min(i + 1, N - 1)] - P[max(i - 1, 0)]).normalized()
        x = (x - d * x.dot(d)).normalized()
        y = d.cross(x)
        r = r0 + (r1 - r0) * i / (N - 1)
        linhas.append([tuple(p + (x * math.cos(a) + y * math.sin(a)) * r * (1 + casca * (math.sin(a * 5 + i * .35) * .6 + math.sin(a * 3 - i * .2) * .4))) for a in [TAU * k / lados for k in range(lados)]])
    return malha(m, linhas, True, True)


def fio(m, pts, r, lados=4):
    """Fio leve (poucos lados), para redes, anéis e tramas."""
    return grosso(m, pts, [r] * len(pts), lados)


def elo(m, R, r, deitado):
    """Elo leve de corrente (em pé, virado para um lado ou para o outro)."""
    pts = [(math.cos(TAU * i / 12) * R, 0, math.sin(TAU * i / 12) * R) if deitado else (0, math.cos(TAU * i / 12) * R, math.sin(TAU * i / 12) * R) for i in range(12)]
    n = Vector((0, 1, 0) if deitado else (1, 0, 0))
    return malha(m, [[tuple(Vector(p) * (1 + r * math.cos(a) / R) + n * r * math.sin(a)) for a in [TAU * k / 5 for k in range(5)]] for p in pts + pts[:1]], True)


def folhas(m, itens, centro, macio=.75):
    """Muitas folhas numa malha só. itens = (posição, para onde aponta, tamanho). A luz bate como numa copa redonda."""
    verts, faces, normais = [], [], []
    for p, d, t in itens:
        p, d = Vector(p), Vector(d).normalized()
        lado = d.cross(Vector((random.uniform(-.4, .4), random.uniform(-.4, .4), 1))).normalized()
        cima = lado.cross(d)
        b = len(verts)
        for f, l, h in ((0, 0, 0), (.33, .3, .06), (.7, .24, .02), (1, 0, -.12), (.7, -.24, .02), (.33, -.3, .06), (.5, 0, -.05)):
            verts.append(tuple(p + d * f * t + lado * l * t + cima * h * t))
        faces += [(b + 6, b, b + 1), (b + 6, b + 1, b + 2), (b + 6, b + 2, b + 3), (b + 6, b + 3, b + 4), (b + 6, b + 4, b + 5), (b + 6, b + 5, b)]
        fora = (p - Vector(centro)).normalized()
        normais += [tuple((fora * macio + cima * (1 - macio)).normalized())] * 7
    me = bpy.data.meshes.new("folhas")
    me.from_pydata(verts, [], faces)
    me.materials.append(m)
    m.use_backface_culling = False
    for q in me.polygons:
        q.use_smooth = True
    me.normals_split_custom_set_from_vertices(normais)
    o = bpy.data.objects.new("folhas", me)
    bpy.context.collection.objects.link(o)
    return o


def _copa(bolas, n, tam, claro=0.0):
    """Sorteia folhas na casca das bolas da copa (só do lado de fora)."""
    out = []
    peso = [r * r for _, r in bolas]
    while len(out) < n:
        c, r = random.choices(bolas, peso)[0]
        d = Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(claro, 1))).normalized()
        p = Vector(c) + d * r * random.uniform(.82, 1.06)
        if any((p - Vector(c2)).length < r2 * .78 for c2, r2 in bolas):
            continue
        out.append((p, d + Vector((random.uniform(-.7, .7), random.uniform(-.7, .7), random.uniform(-.75, .25))), random.uniform(.75, 1.25) * tam))
    return out


def arvore():
    random.seed(4)
    t = mat("casca", CASCA)
    galho(t, [(0, 0, -.1), (.03, .01, .35), (.05, .02, .8), (-.04, 0, 1.4), (.02, .03, 2.0), (.05, 0, 2.5)], .19, .07, 20, .1, 7)
    for k in range(7):   # raízes
        a = k * TAU / 7 + .2
        galho(t, [(math.cos(a) * .05, math.sin(a) * .05, .34), (math.cos(a) * .17, math.sin(a) * .17, .1), (math.cos(a) * .3, math.sin(a) * .3, .0), (math.cos(a + .2) * .46, math.sin(a + .2) * .46, -.07)], .075, .02, 10, .08, 4)
    bolas = [((0, 0, 2.85), .62)]
    for k, (a, z, l) in enumerate(((.4, 1.25, .8), (2.5, 1.5, .78), (4.4, 1.4, .8), (1.4, 1.8, .7), (3.5, 1.9, .7), (5.5, 1.8, .72))):
        c, s = math.cos(a), math.sin(a)
        galho(t, [(0, 0, z), (c * l * .4, s * l * .4, z + .22), (c * l * .75, s * l * .75, z + .55), (c * l, s * l, z + .95)], .07, .02, 10, .08, 4)
        galho(t, [(c * l * .55, s * l * .55, z + .36), (math.cos(a + .6) * l * .8, math.sin(a + .6) * l * .8, z + .6), (math.cos(a + .8) * l, math.sin(a + .8) * l, z + .85)], .03, .012, 8, .05, 3)
        bolas.append(((c * l * .92, s * l * .92, 2.35 + (k % 3) * .16), .47 + .05 * (k % 2)))
        bolas.append(((math.cos(a + .5) * .5, math.sin(a + .5) * .5, 2.8 + .1 * (k % 2)), .45))
    miolo = [(c, r * .84) for c, r in bolas]
    blob("p", liso("folha_miolo", (.12, .31, .1), 1), miolo, voxel=.09, it=2)
    for nome, cor, n in (("folha", (.17, .44, .14), 1500), ("folha2", (.29, .57, .18), 1100), ("folha3", (.4, .66, .24), 420)):
        folhas(liso(nome, cor, .8), _copa(bolas, n, .15, .6 if nome == "folha3" else .1), (0, 0, 2.45))


def arbusto():
    random.seed(8)
    t = mat("casca", CASCA)
    bolas = [((random.uniform(-.42, .42), random.uniform(-.16, .16), random.uniform(.16, .36)), random.uniform(.17, .24)) for _ in range(13)]
    for k in range(7):
        x = -.3 + k * .1
        galho(t, [(x * .4, 0, -.09), (x * .8, random.uniform(-.08, .08), .1), (x * 1.3, random.uniform(-.1, .1), .3)], .018, .008, 7, .05, 3)
    blob("p", liso("folha_miolo", (.12, .31, .1), 1), [(c, r * .82) for c, r in bolas], voxel=.05, it=2)
    for nome, cor, n in (("folha", (.17, .43, .15), 620), ("folha2", (.29, .56, .19), 420)):
        folhas(liso(nome, cor, .8), _copa(bolas, n, .085, .3), (0, 0, .15))
    fl = [mat("flor0", (.95, .32, .45)), mat("flor1", (.99, .9, .8))]
    mi = mat("miolo", (1, .78, .2))
    for k, (p, d, _) in enumerate(_copa(bolas, 17, .1, .9)):   # florzinhas de cinco pétalas
        n = (p - Vector((0, 0, .1))).normalized()
        q = Vector((0, 0, 1)).rotation_difference(n).to_matrix()
        c = p + n * .035
        for i in range(5):
            a = i * TAU / 5
            o = ball(fl[k % 2], (0, 0, 0), (.021, .013, .005), seg=8)
            o.data.transform(Matrix.Translation(c + q @ Vector((math.cos(a) * .021, math.sin(a) * .021, .004))) @ (q @ Matrix.Rotation(a, 3, "Z")).to_4x4())
        ball(mi, tuple(c + n * .006), .0095, seg=8)


def cerca():
    random.seed(3)
    d, p = mat("madeira_clara", (.74, .55, .37)), metal("prego", (.42, .42, .45), .5)
    for i in range(8):
        x, h = -.875 + i * .25, random.uniform(-.025, .012)
        torto = random.uniform(-.008, .008)
        cont = [(-.094, 0), (.094, 0), (.096, .6), (.092, 1.06), (.072, 1.13), (.03, 1.2), (0, 1.255), (-.03, 1.2), (-.072, 1.13), (-.092, 1.06), (-.096, .6)]
        e = lambda k, y: [(x + a * k + torto * z, y, z * (1 + h * .8) if z else 0) for a, z in cont]
        malha(d, [e(.93, -.017), e(1, -.011), e(1, .011), e(.93, .017)], True, True)
        for z in (.3, .9):
            for s in (-1, 1):
                parafuso(p, (x + .04 * s, -.0155, z + .015 * s), "-y", .008)
    for z in (.3, .9):
        tabua(d, (2.0, .035, .095), (0, .035, z), bevel=.01)


def banco_praca():
    random.seed(5)
    d, f, g = mat("madeira", MAD2), metal("ferro", (.12, .13, .15), .45), metal("prego", (.6, .58, .52), .4)
    for i in range(5):   # assento acompanhando a curva
        y = -.215 + i * .086
        tabua(d, (1.5, .074, .03), (0, y, .432 - .012 * math.sin(math.pi * i / 4)), (0, 0, 0), bevel=.011)
        for s in (-1, 1):
            parafuso(g, (.6 * s, y, .447 - .012 * math.sin(math.pi * i / 4)), "z", .01)
    for i in range(4):
        z = .54 + i * .092
        tabua(d, (1.5, .026, .078), (0, .185 + i * .026, z), (-15, 0, 0), bevel=.01)
        for s in (-1, 1):
            parafuso(g, (.6 * s, .17 + i * .026, z), "-y", .01)
    for s in (-1, 1):   # lateral de ferro fundido, com volutas
        x = .6 * s
        g1 = lambda pts, r0, r1: grosso(f, suave([(x, y, z) for y, z in pts], 6), [(r0 + (r1 - r0) * i / ((len(pts) - 1) * 6)) for i in range((len(pts) - 1) * 6 + 1)], 12)
        g1([(-.2, .41), (-.235, .3), (-.2, .17), (-.24, .06), (-.29, .015)], .02, .024)
        g1([(.17, .41), (.2, .28), (.17, .16), (.23, .06), (.3, .015)], .02, .024)
        g1([(-.25, .405), (-.1, .392), (.08, .392), (.17, .42), (.215, .56), (.255, .72), (.29, .87)], .019, .014)
        g1([(.235, .66), (.1, .675), (-.1, .66), (-.22, .645), (-.272, .6), (-.255, .55), (-.215, .56), (-.215, .592)], .017, .012)
        g1([(-.24, .41), (-.21, .48), (-.17, .55), (-.18, .635)], .013, .011)
        for sy, cy in ((1, -.09), (-1, .06)):   # rococó entre os pés
            g1([(cy + math.cos(a) * r * sy, .27 + math.sin(a) * r) for a, r in [(k * .75, .012 + k * .0085) for k in range(10)]], .006, .01)
        g1([(-.2, .17), (-.06, .16), (.04, .16), (.17, .16)], .011, .011)
        for y in (-.29, .3):
            ball(f, (x, y, .012), (.028, .036, .014), seg=12)


def poste():
    f, l, g = metal("ferro", (.1, .12, .13), .42), mat("lampada", (1, .9, .65)), metal("latao", LATAO, .3)
    gomo = lambda n, k: (lambda v: Vector((v.x * (1 + k * math.cos(math.atan2(v.y, v.x) * n)), v.y * (1 + k * math.cos(math.atan2(v.y, v.x) * n)), v.z)))
    lathe(f, [(0, 0), (.18, 0), (.18, .035), (.165, .045), (.165, .075), (.15, .085)], steps=8)
    lathe(f, [(.14, .08), (.145, .11), (.12, .15), (.1, .2), (.105, .32), (.085, .42), (.062, .47)], steps=48, warp=gomo(12, .035))
    for z, r in ((.47, .075), (.51, .062), (1.45, .053), (2.18, .055)):
        lathe(f, [(r * .7, z - .022), (r, z - .014), (r * 1.08, z), (r, z + .014), (r * .7, z + .022)], steps=28)
    lathe(f, [(.05, .46), (.046, 1.0), (.042, 1.6), (.037, 2.3)], steps=48, warp=gomo(10, .05))
    # travessa para a escada e folhas de ferro
    tube(f, [(-.2, 0, 2.18), (.2, 0, 2.18)], .013)
    for s in (-1, 1):
        ball(f, (.2 * s, 0, 2.18), .021, seg=12)
        grosso(f, suave([(.045 * s, 0, 2.02), (.1 * s, 0, 2.05), (.13 * s, 0, 2.11), (.1 * s, 0, 2.155), (.075 * s, 0, 2.125)], 6), [.011 - .0002 * i for i in range(25)], 8)
    lathe(f, [(.036, 2.28), (.05, 2.32), (.06, 2.36), (.1, 2.4), (.125, 2.43), (.13, 2.45), (.12, 2.46), (0, 2.46)], steps=6)
    lathe(l, [(.0, 2.47), (.1, 2.47), (.15, 2.76), (0, 2.76)], steps=6)
    ball(mat("lampada_miolo", (1, .97, .85)), (0, 0, 2.6), (.045, .045, .07), seg=16)
    for k in range(6):   # armação do lampião
        a = k * TAU / 6
        tube(f, [(math.cos(a) * .105, math.sin(a) * .105, 2.46), (math.cos(a) * .156, math.sin(a) * .156, 2.77)], .009)
        a2 = a + TAU / 6
        for r, z in ((.105, 2.465), (.156, 2.77), (.131, 2.617)):
            tube(f, [(math.cos(a) * r, math.sin(a) * r, z), (math.cos(a2) * r, math.sin(a2) * r, z)], .008 if z != 2.617 else .0045)
        ball(g, (math.cos(a) * .172, math.sin(a) * .172, 2.79), .014, seg=10)
    lathe(f, [(.15, 2.765), (.18, 2.775), (.175, 2.795), (.12, 2.85), (.06, 2.885), (.055, 2.9), (0, 2.9)], steps=6)
    lathe(f, [(.045, 2.89), (.05, 2.92), (.03, 2.945), (.012, 2.96)], steps=20)
    lathe(g, [(.012, 2.95), (.022, 2.968), (.018, 2.99), (.006, 3.01), (0, 3.02)], steps=16)


def tronco_banco():
    random.seed(12)
    t, c, c2 = mat("casca", CASCA), mat("madeira_corte", (.8, .6, .38)), mat("anel", (.6, .4, .22))
    fase = [random.uniform(0, TAU) for _ in range(4)]
    raio = lambda a, x: .2 * (1 + .035 * math.sin(a * 2 + fase[0]) + .025 * math.sin(a * 5 + fase[1] + x * 2) + .018 * math.sin(a * 11 + fase[2] + x * 3)) + .008 * math.sin(x * 7 + fase[3])
    n = 72
    linha = lambda x, k=1.0: [(x, math.cos(a) * raio(a, x) * k, .21 + math.sin(a) * raio(a, x) * k * (.96 if math.sin(a) > 0 else 1)) for a in [TAU * i / n for i in range(n)]]
    malha(t, [linha(-.6, .955)] + [linha(-.594 + 1.188 * i / 22) for i in range(23)] + [linha(.6, .955)], True)
    for s in (-1, 1):
        x = .6 * s
        malha(c, [linha(x, .955), linha(x + .004 * s, .93), linha(x + .004 * s, .02)], True, True)
        for k in range(1, 8):   # anéis de crescimento, meio fora do centro
            r = k * .116
            pts = linha(x + .0045 * s, r)
            fio(c2, [(p[0], p[1] + .012 * (1 - r), p[2]) for p in pts[::3] + pts[:1]], .0016)
        for k in range(5):   # rachaduras
            a = k * 1.35 + .3 * s
            tube(mat("fresta", (.2, .11, .06)), [(x + .005 * s, math.cos(a) * .05, .21 + math.sin(a) * .05), (x + .005 * s, math.cos(a + .04) * .15, .21 + math.sin(a + .04) * .15)], .0018)
    galho(t, [(-.25, -.15, .3), (-.27, -.22, .36), (-.27, -.24, .38)], .04, .033, 12, .06, 3)   # toco de galho
    lathe(c, [(0, .002), (.03, .001), (.031, -.004)], (-.27, -.2425, .382), (48, 0, 0), steps=14)
    v, v2 = mat("musgo", (.3, .45, .16)), mat("musgo2", (.42, .55, .22))
    for k in range(26):
        a, x = random.uniform(1.9, 3.4), random.uniform(-.5, .5)
        r = raio(a, x)
        ball(v if k % 2 else v2, (x, math.cos(a) * r, .21 + math.sin(a) * r), (random.uniform(.02, .05), .014, random.uniform(.012, .026)), seg=8)


def pedrinha(m, c, r, v=.03):
    """Pedra de rio: bola amassada."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1)
    f = [Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0, 1))).normalized() for _ in range(7)]
    for q in bm.verts:
        d = q.co.normalized()
        k = 1 - sum(max(0, d.dot(x) - .72) * .55 for x in f) + .03 * math.sin(d.x * 5 + d.y * 4)
        q.co = Vector((d.x * r[0], d.y * r[1], d.z * r[2])) * k
    bm.transform(Matrix.Translation(c) @ Matrix.Rotation(random.uniform(0, TAU), 4, "Z"))
    return link("p", bm, m)


def fogueira():
    random.seed(6)
    ps = [mat("pedra", (.52, .5, .47)), mat("pedra2", (.42, .4, .39)), mat("pedra3", (.6, .55, .48))]
    t, c = mat("casca", CASCA2), mat("madeira_corte", (.78, .57, .35))
    for k in range(13):
        a = k * TAU / 13
        pedrinha(ps[k % 3], (math.cos(a) * .53, math.sin(a) * .53, .06), (random.uniform(.11, .135), random.uniform(.09, .115), random.uniform(.085, .12)))
        if k % 2:
            pedrinha(ps[(k + 1) % 3], (math.cos(a + .2) * .64, math.sin(a + .2) * .64, .02), (.05, .045, .04))
    for k in range(7):   # lenha em pirâmide, com as pontas cortadas
        a = k * TAU / 7 + .3
        p0, p1 = Vector((math.cos(a) * .37, math.sin(a) * .37, .045)), Vector((math.cos(a + .5) * .045, math.sin(a + .5) * .045, .36 + .03 * (k % 2)))
        m = (p0 + p1) / 2 + Vector((random.uniform(-.015, .015), random.uniform(-.015, .015), .01))
        r = random.uniform(.036, .047)
        galho(t, [p0, m, p1], r, r * .85, 12, .07, 5)
        d = (p1 - p0).normalized()
        for p, s in ((p0, -1), (p1, 1)):
            e = Vector((0, 0, 1)).rotation_difference(d * s).to_euler()
            lathe(c, [(0, .003), (r * .72, .002), (r * .8, -.003)], tuple(p), [math.degrees(x) for x in e], steps=14)
    cz = mat("cinza", (.16, .14, .13))
    lathe(cz, [(0, .035), (.2, .03), (.38, .012), (.46, 0)], steps=30, warp=lambda v: v + Vector((0, 0, .008 * math.sin(v.x * 40) * math.sin(v.y * 35))))
    for k in range(26):
        a, r = random.uniform(0, TAU), random.uniform(.05, .38)
        pedrinha(mat("carvao", (.05, .045, .045)), (math.cos(a) * r, math.sin(a) * r, .035), (random.uniform(.015, .03),) * 3)


def espreguicadeira():
    random.seed(7)
    d, p, w, g = mat("madeira", MAD2), mat("tecido_listra", (.2, .55, .75)), mat("tecido_branco", (.96, .95, .9)), metal("latao", LATAO, .3)
    ang = math.radians(40)
    for s in (-1, 1):
        x = .32 * s
        tabua(d, (.045, 1.7, .07), (x, 0, .27), bevel=.014)
        for y in (-.72, .42):
            grosso(d, [(x, y, .25), (x, y, .12), (x, y - .01, 0)], [(.026, .03), (.022, .026), (.017, .02)], 14)
            parafuso(g, (x + .024 * s, y, .27), "x" if s > 0 else "-x", .012)
        tabua(d, (.04, .82, .05), (.275 * s, .58, .505), (40, 0, 0), bevel=.012)   # encosto
        tube(d, [(.275 * s, .66, .55), (.3 * s, .8, .28)], .014)
        # rodas atrás
        o = [lathe(d, [(.0, -.016), (.075, -.016), (.082, -.01), (.082, .01), (.075, .016), (0, .016)], (.37 * s, .74, .085), (0, 90, 0), steps=28),
             lathe(liso("borracha", (.05, .05, .055), .8), [(.081, -.014), (.09, -.008), (.09, .008), (.081, .014)], (.37 * s, .74, .09), (0, 90, 0), steps=28)]
        ball(g, (.388 * s, .74, .088), .013, seg=10)
        tabua(d, (.035, .05, .24), (x, .74, .16), bevel=.01)
        # braço
        grosso(d, suave([(x * 1.06, -.12, .27), (x * 1.06, -.14, .42), (x * 1.06, -.1, .47)], 5), [.017] * 11, 10)
        tabua(d, (.06, .44, .022), (x * 1.06, .08, .478), bevel=.01)
    tube(metal("ferro", (.3, .3, .32), .4), [(-.37, .74, .088), (.37, .74, .088)], .011)
    for i in range(13):   # ripas
        tabua(d, (.6, .055, .016), (0, -.78 + i * .087, .306), bevel=.005)
    # colchonete listrado: gomos costurados, assento e encosto
    def gomos(y0, y1, n, f, L=.57):
        for i in range(n):
            a, b = y0 + (y1 - y0) * i / n, y0 + (y1 - y0) * (i + 1) / n
            linhas = []
            for j in range(9):
                t = TAU * j / 9
                yy, zz = (a + b) / 2 + math.cos(t) * (b - a) / 2 * .99, .045 + math.sin(t) * .036
                linhas.append([f(-L / 2 + L * u / 10 , yy, zz * (1 - .25 * abs(u / 5 - 1) ** 6)) for u in range(11)])
            malha(p if i % 2 == 0 else w, linhas + linhas[:1])
            for s in (-1, 1):
                q = [f(L / 2 * s, (a + b) / 2 + math.cos(TAU * j / 9) * (b - a) / 2 * .99, (.045 + math.sin(TAU * j / 9) * .036) * .75) for j in range(9)]
                malha(p if i % 2 == 0 else w, [q, [tuple(sum(v[e] for v in q) / 9 + (.006 * s if e == 0 else 0) for e in range(3))] * 9], True)
    gomos(-.83, .32, 10, lambda x, y, z: (x, y, z + .3))
    gomos(0, .78, 7, lambda x, y, z: (x, .3 + y * math.cos(ang) - z * math.sin(ang), .305 + y * math.sin(ang) + z * math.cos(ang)))
    almofada(w, p, (.42, .2, .09), (0, .86, .8), .02, 4)
    o = bpy.context.scene.objects
    # inclina a almofadinha
    for q in list(o)[-2:]:
        q.data.transform(Matrix.Translation((0, .80, .82)) @ Matrix.Rotation(ang, 4, "X") @ Matrix.Translation((0, -.86, -.8)))


def guarda_sol():
    f, a, b, g = mat("madeira", MAD2), mat("tecido_a", (.88, .22, .2)), mat("tecido_b", (.97, .94, .86)), metal("latao", LATAO, .3)
    lathe(mat("pedra", (.55, .53, .5)), [(0, 0), (.235, 0), (.24, .012), (.24, .05), (.225, .065), (.08, .085), (.045, .12), (.04, .16), (0, .16)], steps=40)
    lathe(g, [(.036, .14), (.041, .145), (.041, .2), (.036, .205), (.024, .206)], steps=24)
    tube(g, [(.035, 0, .175), (.075, 0, .175)], .006)
    ball(g, (.08, 0, .175), .015, seg=12)
    lathe(f, [(.022, .1), (.022, 1.18)], steps=16)
    lathe(g, [(.022, 1.16), (.027, 1.165), (.027, 1.25), (.022, 1.255)], steps=20)
    lathe(f, [(.02, 1.24), (.02, 2.3)], steps=16)
    n, sg = 8, 8
    perfil = lambda t: 2.3 - .4 * t ** 1.7
    def ponto(k, j, t, dz=0.0):   # pano caído entre as varetas
        u = j / 6
        an = TAU * (k + u) / n
        vao = math.sin(math.pi * u)
        r = 1.13 * t * (1 - .055 * vao * t)
        return (math.cos(an) * r, math.sin(an) * r, perfil(t) - .035 * vao * t + dz)
    for k in range(n):
        m = a if k % 2 else b
        ln = [[ponto(k, j, .04 + .96 * i / sg) for j in range(7)] for i in range(sg + 1)]
        malha(m, ln)
        malha(m, [[(x, y, z - .005) for x, y, z in reversed(l)] for l in ln])
        # babado em ondas
        N = 24
        borda = lambda i, dz: tuple(Vector(ponto(k, i * 6 / N, 1)) + Vector((0, 0, dz)))
        cima, baixo = [borda(i, 0) for i in range(N + 1)], [borda(i, -.075 - .03 * abs(math.sin(math.pi * 3 * i / N))) for i in range(N + 1)]
        malha(m, [cima, baixo])
        malha(m, [[(x * .997, y * .997, z) for x, y, z in reversed(l)] for l in (cima, baixo)])
        fio(b if k % 2 else a, baixo, .005, 5)
        an = TAU * k / n
        tube(f, [(math.cos(an) * r, math.sin(an) * r, perfil(r / 1.13) - .014) for r in (.03, .4, .8, 1.13)], .007)   # varetas
        tube(f, [(math.cos(an) * .03, math.sin(an) * .03, 1.8), (math.cos(an) * .58, math.sin(an) * .58, perfil(.51) - .02)], .006)
        ball(g, (math.cos(an) * 1.14, math.sin(an) * 1.14, perfil(1) - .005), .013, seg=10)
    for z in (1.8, 2.24):
        lathe(g, [(.02, z - .03), (.038, z - .02), (.038, z + .02), (.02, z + .03)], steps=20)
    lathe(b, [(.18, perfil(.16) + .018), (.1, 2.305), (0, 2.32)], steps=24)
    lathe(f, [(.022, 2.3), (.03, 2.325), (.016, 2.345), (.02, 2.36), (.01, 2.378), (0, 2.38)], steps=16)


def gol():
    w, r, g = liso("esmalte", (.95, .95, .95), .35), mat("rede", (.88, .9, .92)), metal("ferro", (.45, .46, .5), .4)
    L, H, P = 1.3, 1.5, .75
    tube(w, [(-L, 0, H), (L, 0, H)], .045)
    for s in (-1, 1):
        ball(w, (L * s, 0, H), .046)
        tube(w, [(L * s, 0, 0), (L * s, 0, H)], .045)
        lathe(g, [(0, 0), (.085, 0), (.085, .012), (.05, .02), (.047, .06)], (L * s, 0, 0), steps=24)
        lathe(mat("faixa", (.85, .15, .15)), [(.0465, .5), (.0465, .62)], (L * s, 0, 0), steps=24)
        tube(w, [(L * s, 0, H), (L * s, .16, H - .02), (L * s, .24, H - .12), (L * s, P, .02)], .02)
        tube(w, [(L * s, P, .02), (L * s, 0, .02)], .02)
        ball(w, (L * s, P, .02), .021, seg=12)
        for y in (.3, .62):   # grampos no chão
            ring(g, (L * s, y, .02), .026, .005, (90, 0, 0))
    tube(w, [(-L, P, .02), (L, P, .02)], .02)
    # rede de losangos, com barriga
    def fundo(u, v):
        y, z = P * v, H - (H - .02) * v
        b = math.sin(math.pi * u) * math.sin(math.pi * v)
        return (-L + 2 * L * u, y + .1 * b, z - .05 * b)
    nu, nv = 20, 13
    for i in range(-nv, nu):
        for sg in (1, -1):
            pts = []
            for j in range(nv + 1):
                u = i + j if sg > 0 else nu - (i + j)
                if 0 <= u <= nu:
                    pts.append(fundo(u / nu, j / nv))
            if len(pts) > 1:
                fio(r, pts, .0045)
    for s in (-1, 1):
        for i in range(1, 11):
            z = H * i / 11
            y = P * (1 - z / H)
            fio(r, [(L * s, 0, z), (L * s + .02 * s, y / 2, z - .01), (L * s, y, z)], .0045)
            y = P * i / 11
            fio(r, [(L * s, y, .02), (L * s + .015 * s, y, H * (1 - y / P) / 2), (L * s, y, H * (1 - y / P))], .0045)


def churrasqueira():
    random.seed(9)
    k, a, d = liso("esmalte_preto", (.035, .035, .04), .22), metal("cromado", CR, .2), mat("madeira", MAD2)
    lathe(k, [(0, .55), (.1, .552), (.2, .58), (.3, .655), (.35, .75), (.365, .82), (.378, .826), (.378, .836), (.36, .838), (.34, .8), (.29, .69), (0, .62)], steps=56)
    lathe(a, [(.366, .8), (.373, .803), (.375, .81), (.37, .816)], steps=56)
    for q in range(3):   # pés com ponteira e prateleira de arame embaixo
        t = q * TAU / 3 + .5
        c, s = math.cos(t), math.sin(t)
        tube(a, [(c * .2, s * .2, .62), (c * .38, s * .38, 0.02)], .014)
        lathe(k, [(0, 0), (.02, 0), (.02, .04), (.014, .045)], (c * .38, s * .38, 0), steps=16)
        tube(a, [(c * .33, s * .33, .18), (math.cos(t + TAU / 3) * .33, math.sin(t + TAU / 3) * .33, .18)], .006)
    for i in range(7):
        t = i / 7 * TAU
        tube(a, [(0, 0, .18), (math.cos(t) * .17, math.sin(t) * .17, .18)], .004)
    lathe(a, [(0, .3), (.09, .302), (.12, .325), (.125, .33), (.09, .31), (0, .308)], steps=32)   # cinzeiro
    tube(a, [(0, 0, .3), (0, 0, .56)], .006)
    for s in (-1, 1):   # alças de madeira
        y = .375 * s
        tube(a, [(-.09, y, .77), (-.09, y + .05 * s, .775), (-.07, y + .05 * s, .775)], .007)
        tube(a, [(.09, y, .77), (.09, y + .05 * s, .775), (.07, y + .05 * s, .775)], .007)
        lathe(d, [(0, -.075), (.013, -.075), (.017, -.03), (.017, .03), (.013, .075), (0, .075)], (0, y + .05 * s, .775), (0, 90, 0), steps=16)
    # brasa e carvão
    for i in range(46):
        an, r = random.uniform(0, TAU), math.sqrt(random.random()) * .27
        pedrinha(mat("carvao", (.05, .045, .045)) if i % 3 else mat("brasa", (1, .32, .06)), (math.cos(an) * r, math.sin(an) * r, .73), (random.uniform(.022, .036),) * 3)
    ring(a, (0, 0, .842), .345, .007, (0, 0, 0))
    for i in range(21):
        x = -.32 + i * .032
        y = math.sqrt(max(0, .345 ** 2 - x * x))
        tube(a, [(x, -y, .842), (x, y, .842)], .0035)
    for y in (-.12, .12):
        tube(a, [(-.32, y, .836), (.32, y, .836)], .005)
    # bifes com gordura e marca da grelha, linguiças e milho
    c, go, mc = mat("carne", (.45, .19, .11)), mat("gordura", (.93, .8, .62)), mat("marca", (.13, .06, .04))
    for x, y, g in ((-.14, .1, 20), (.02, -.15, -12)):
        mt = Matrix.Translation((x, y, .862)) @ Matrix.Rotation(math.radians(g), 4, "Z")
        for m, k2, h in ((c, 1, .014), (go, 1.07, .011)):
            cont = [(math.cos(t) * .085 * k2 * (1 + .12 * math.cos(2 * t + .6)), math.sin(t) * .06 * k2 * (1 + .1 * math.sin(3 * t))) for t in [TAU * i / 28 for i in range(28)]]
            o = malha(m, [[(p[0] * f, p[1] * f, z) for p in cont] for f, z in ((.9, -h), (1, -h * .6), (1, h * .6), (.9, h))], True, True)
            o.data.transform(mt)
        for i in range(4):
            o = caixa(mc, (.008, .085 - abs(i - 1.5) * .012, .003), (-.045 + i * .03, 0, .0145), .001, 1)
            o.data.transform(mt)
    for i in range(3):
        y = .02 + i * .047
        tube(mat("linguica", (.68, .24, .13)), [(.09, y, .868), (.15, y + .01, .872), (.22, y, .868)], .019)
        for x, s in ((.085, -1), (.225, 1)):
            ball(mat("linguica", (.68, .24, .13)), (x, y, .868), .017, seg=12)
    lathe(mat("milho", (1, .78, .2)), [(0, -.075), (.014, -.072), (.022, -.04), (.024, 0), (.021, .045), (.01, .075), (0, .078)], (-.12, -.06, .868), (0, 90, -25), steps=30,
          warp=lambda v: Vector((v.x * (1 + .06 * math.cos(math.atan2(v.y, v.x) * 10)), v.y * (1 + .06 * math.cos(math.atan2(v.y, v.x) * 10)), v.z)))
    # mesinha lateral de ripas
    for i in range(5):
        tabua(d, (.42, .078, .02), (.66, -.17 + i * .086, .8), bevel=.006)
    for s in (-1, 1):
        tabua(d, (.4, .02, .05), (.66, .165 * s, .765), bevel=.005)
        grosso(d, [(.83, .165 * s, .78), (.84, .17 * s, .4), (.855, .175 * s, 0)], [.02, .017, .013], 12)
    tabua(d, (.02, .34, .035), (.843, 0, .3), bevel=.005)
    caixa(a, (.2, .05, .012), (.44, 0, .785), .004)
    # molhos, tábua, garfo e pegador
    for m, x, y in ((mat("molho", (.8, .12, .1)), .6, .12), (mat("molho2", (.95, .75, .15)), .69, .13)):
        lathe(m, [(0, .81), (.028, .81), (.031, .82), (.031, .9), (.024, .925), (.012, .94), (.012, .95), (.007, .975), (.003, .99), (0, .99)], (x, y, 0), steps=22)
        lathe(mat("tecido_branco", (.96, .95, .9)), [(.0315, .84), (.0318, .885)], (x, y, 0), steps=22)
    tabua(mat("madeira_corte", (.8, .6, .38)), (.24, .15, .016), (.7, -.07, .819), (0, 0, 6), bevel=.006)
    lathe(mat("pao", (.88, .6, .3)), [(0, .828), (.045, .828), (.05, .84), (.04, .862), (.02, .872), (0, .874)], (.65, -.08, 0), steps=24)
    tube(a, [(.74, -.13, .832), (.77, .0, .832)], .005)
    tube(d, [(.73, -.17, .835), (.74, -.12, .834)], .009)


def mesa_piquenique():
    random.seed(10)
    d, g = mat("madeira", MAD2), metal("prego", (.5, .5, .52), .45)
    for i in range(6):
        y = -.335 + i * .134
        tabua(d, (1.7, .122, .036), (0, y, .68), bevel=.012)
        for q in (-1, 1):
            for e in (-.03, .03):
                parafuso(g, (.62 * q, y + e, .697), "z", .0095)
    for s in (-1, 1):
        for i in range(2):
            y = (.61 + i * .138) * s
            tabua(d, (1.7, .126, .034), (0, y, .4), bevel=.012)
            for q in (-1, 1):
                parafuso(g, (.62 * q, y, .417), "z", .0095)
        for q in (-1, 1):
            tabua(d, (.045, .1, .8), (.62 * q, .42 * s, .33), (32 * s, 0, 0), bevel=.012)
            parafuso(g, (.645 * q, .47 * s, .36), "x" if q > 0 else "-x", .014)
            parafuso(g, (.645 * q, .24 * s, .62), "x" if q > 0 else "-x", .014)
    for q in (-1, 1):
        tabua(d, (.045, 1.5, .09), (.575 * q, 0, .355), bevel=.014)
        tabua(d, (.045, .74, .075), (.575 * q, 0, .625), bevel=.014)
        tabua(d, (.62, .045, .07), (.29 * q, 0, .49), (0, 27 * q, 0), bevel=.01)
    # toalhinha xadrez com cesta de pão e limonada
    v, w = mat("tecido_a", (.85, .2, .18)), mat("tecido_b", (.97, .95, .9))
    for i in range(10):
        for j in range(6):
            caixa(v if (i + j) % 2 else w, (.06, .06, .003), (-.27 + i * .06, -.15 + j * .06, .7), 0)
    ce = mat("madeira_vime", (.72, .5, .26))
    for z in range(7):
        r = .115 + z * .004
        fio(ce, [(-.12 + math.cos(t) * r * (1 + .02 * (-1) ** (i + z)), .0 + math.sin(t) * r * .78 * (1 + .02 * (-1) ** (i + z)), .708 + z * .013) for i, t in enumerate([TAU * i / 40 for i in range(41)])], .0075, 6)
    lathe(ce, [(0, .705), (.115, .705)], (-.12, 0, 0), steps=24, warp=lambda q: Vector((q.x, q.y * .78, q.z)))
    tube(ce, suave([(-.12, -.09, .78), (-.12, -.07, .9), (-.12, 0, .94), (-.12, .07, .9), (-.12, .09, .78)], 5), .008)
    for x, y, an in ((-.16, .0, 20), (-.08, .02, -15), (-.12, -.03, 60)):
        blob("p", mat("pao", (.86, .57, .27)), [((x + math.cos(math.radians(an)) * e, y + math.sin(math.radians(an)) * e, .785), (.035, .03, .026)) for e in (-.03, 0, .03)], voxel=.008, it=2)
    vd = mat("limonada", (.98, .9, .5))
    lathe(vd, [(0, .705), (.05, .705), (.055, .72), (.05, .83), (.042, .86), (.05, .89), (.046, .89), (.038, .86), (0, .85)], (.14, .03, 0), steps=28)
    tube(vd, suave([(.19, .03, .85), (.225, .03, .83), (.22, .03, .77), (.192, .03, .745)], 5), .008)
    for x, y in ((.1, -.09), (.2, -.08)):
        lathe(vd, [(0, .705), (.024, .705), (.029, .775), (.026, .775), (0, .765)], (x, y, 0), steps=18)


def balanco():
    random.seed(2)
    f, d, c, g = liso("ferro_vermelho", (.8, .2, .15), .35), mat("madeira", MAD2), metal("corrente", (.6, .6, .62), .35), metal("ferro", (.3, .3, .33), .4)
    am = liso("tinta_amarela", (1, .78, .2), .4)
    for s in (-1, 1):
        for q in (-1, 1):
            a, b = Vector((1.2 * s, .75 * q, 0)), Vector((1.05 * s, 0, 2.1))
            tube(f, [tuple(a), tuple(b)], .04)
            e = [math.degrees(x) for x in Vector((0, 0, 1)).rotation_difference((b - a).normalized()).to_euler()]
            for t in (.1, .16):   # faixas pintadas
                lathe(am, [(.0412, -.03), (.0412, .03)], tuple(a.lerp(b, t)), e, steps=24)
            lathe(g, [(0, 0), (.08, 0), (.08, .012), (.045, .02), (.043, .07)], (a.x, a.y, 0), steps=20)
        a, b = Vector((1.2 * s, .75, 0)).lerp(Vector((1.05 * s, 0, 2.1)), .32), Vector((1.2 * s, -.75, 0)).lerp(Vector((1.05 * s, 0, 2.1)), .32)
        tube(f, [tuple(a), tuple(b)], .025)
        ball(f, (1.05 * s, 0, 2.1), .075)
        ball(am, (1.12 * s, 0, 2.1), .045)
    tube(f, [(-1.05, 0, 2.1), (1.05, 0, 2.1)], .045)
    for x in (-.5, .5):
        for s in (-1, 1):
            lathe(g, [(.045, -.022), (.053, -.018), (.053, .018), (.045, .022)], (x + .19 * s, 0, 2.1), (0, 90, 0), steps=20)
        antes = list(bpy.context.scene.objects)
        n = 12   # assento curvo de borracha e madeira
        seat = [[(x - .22 + .44 * i / n, y, .42 + dz + .035 * (abs(i / n * 2 - 1) ** 2.2)) for i in range(n + 1)] for y, dz in ((-.1, -.012), (-.105, 0), (-.1, .012), (.1, .012), (.105, 0), (.1, -.012), (-.1, -.012))]
        malha(d, seat)
        for s in (-1, 1):
            caixa(g, (.012, .2, .035), (x + .222 * s, 0, .455), .004)
            tube(g, suave([(x + .2 * s, -.085, .46), (x + .195 * s, -.05, .56), (x + .19 * s, 0, .61), (x + .195 * s, .05, .56), (x + .2 * s, .085, .46)], 5), .006)
            z, k = .63, 0
            while z < 2.05:   # elos da corrente
                o = elo(c, .014, .0036, k % 2)
                o.data.transform(Matrix.Translation((x + .19 * s, 0, z)) @ Matrix.Diagonal((1, 1, 1.55, 1)))
                z += .0335
                k += 1
        from blender_cabecas import join as junta
        junta("X_Assento%d" % (0 if x < 0 else 1), [o for o in bpy.context.scene.objects if o not in antes], (x, 0, 2.08))


def cacto():
    random.seed(4)
    g, s = mat("cacto", (.2, .5, .22)), mat("espinho", (.96, .93, .74))
    g2 = mat("cacto2", (.13, .38, .17))
    def braco(pts, r, gomos, n=8):
        """Coluna com gomos fundos e ponta redonda; espinhos nas quinas."""
        P = [Vector(p) for p in suave(pts, n)]
        N, lados, linhas = len(P), gomos * 4, []
        x = Vector((1, .11, 0))
        comp = [0.0]
        for a, b in zip(P, P[1:]):
            comp.append(comp[-1] + (b - a).length)
        quadros = []
        for i, p in enumerate(P):
            d = (P[min(i + 1, N - 1)] - P[max(i - 1, 0)]).normalized()
            x = (x - d * x.dot(d)).normalized()
            y = d.cross(x)
            quadros.append((p, x.copy(), y.copy()))
            rr = r * (1 - .1 * i / N)
            linhas.append([tuple(p + (x * math.cos(a) + y * math.sin(a)) * rr * (.86 + .2 * abs(math.cos(a * gomos / 2)) ** .8)) for a in [TAU * k / lados for k in range(lados)]])
        p, xx, yy = quadros[-1]
        d = xx.cross(yy)
        for j in range(1, 7):   # ponta
            t = math.pi / 2 * j / 6
            rr = r * .9 * math.cos(t)
            linhas.append([tuple(p + d * math.sin(t) * r * .95 + (xx * math.cos(a) + yy * math.sin(a)) * max(rr, .001) * (.86 + .2 * abs(math.cos(a * gomos / 2)) ** .8)) for a in [TAU * k / lados for k in range(lados)]])
        malha(g, linhas, True)
        prox = .05
        for i in range(1, N):
            if comp[i] < prox:
                continue
            prox = comp[i] + .055
            p, xx, yy = quadros[i]
            for k in range(gomos):
                a = TAU * k / gomos
                n0 = xx * math.cos(a) + yy * math.sin(a)
                q = p + n0 * r * (1 - .1 * i / N) * 1.05
                ball(s, tuple(q), .0055, seg=6)
                for e in range(4):
                    v = (n0 + Vector((random.uniform(-.7, .7), random.uniform(-.7, .7), random.uniform(-.5, .8)))).normalized() * random.uniform(.022, .038)
                    malha(s, [[tuple(q + u * .0016) for u in (Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1)))], [tuple(q + v)] * 3], True)
    braco([(0, 0, 0), (0, 0, .5), (.01, 0, .95), (0, 0, 1.32)], .155, 13, 9)
    braco([(.08, 0, .5), (.24, 0, .5), (.35, 0, .58), (.385, 0, .74), (.385, 0, .98)], .085, 9, 6)
    braco([(-.08, 0, .72), (-.22, 0, .72), (-.32, 0, .79), (-.35, 0, .92), (-.35, 0, 1.1)], .075, 9, 6)
    ro, r2, mi = mat("flor", (1, .35, .55)), mat("flor_clara", (1, .65, .75)), mat("miolo", (1, .85, .2))
    for (x, z, e) in ((0, 1.455, 1), (.385, 1.062, .6), (-.35, 1.172, .5)):
        for v, m, n in ((1, ro, 9), (.7, r2, 7)):
            for k in range(n):
                a = TAU * k / n + v
                o = ball(m, (0, 0, 0), (.036 * e, .013 * e, .006 * e), seg=8)
                o.data.transform(Matrix.Translation((x, 0, z + .004)) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Rotation(-(.25 + (1 - v) * 1.6), 4, "Y") @ Matrix.Translation((.032 * e, 0, 0)))
        ball(mi, (x, 0, z + .012), .013 * e, seg=10)
    random.seed(1)
    for k in range(9):
        a = TAU * k / 9
        pedrinha(mat("pedra3", (.62, .55, .45)), (math.cos(a) * .19, math.sin(a) * .19, .01), (.04, .035, .028))


def feno():
    random.seed(8)
    c = [mat("feno", (.86, .68, .28)), mat("feno2", (.97, .83, .45)), mat("feno3", (.72, .54, .2))]
    X, Y, Z = .4, .225, .21
    bm = bmesh.new()   # miolo: fardo estufado, apertado pelas cordas
    bmesh.ops.create_cube(bm, size=2)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=15, use_grid_fill=True)
    aperto = lambda x: 1 - .055 * sum(math.exp(-((x - q) / .035) ** 2) for q in (-.22, .22))
    for v in bm.verts:
        x, y, z = v.co
        k = (abs(x) ** 9 + abs(y) ** 9 + abs(z) ** 9) ** (-1 / 9)
        x, y, z = x * k * X, y * k * Y, z * k * Z
        e = aperto(x) * (1 + .012 * math.sin(x * 60 + z * 25) + .01 * random.uniform(-1, 1))
        v.co = (x, y * e, Z + z * e)
    link("p", bm, c[0])
    verts, faces, idx = [], [], []
    for i in range(1900):   # palha solta: fitas de verdade por toda a volta
        f = random.choices((0, 1, 2, 3, 4), (22, 22, 24, 9, 9))[0]
        u, w = random.uniform(-1, 1), random.uniform(-1, 1)
        x = u * X * .98
        e = aperto(x)
        if f < 2:
            s = 1 if f else -1
            p, n, t = Vector((x, Y * s * e, Z + w * Z * .97 * e)), Vector((0, s, 0)), Vector((1, 0, random.gauss(0, .3)))
        elif f == 2:
            p, n, t = Vector((x, w * Y * .97 * e, 2 * Z * (1 - (1 - e) / 2))), Vector((0, 0, 1)), Vector((1, random.gauss(0, .4), 0))
        else:
            s = 1 if f == 3 else -1
            p, n, t = Vector((X * s, u * Y * .95, Z + w * Z * .95)), Vector((s, 0, 0)), Vector((random.gauss(0, .3), random.gauss(0, 1), random.gauss(0, 1)))
        t = (t.normalized() * random.choice((-1, 1)) + n * random.uniform(-.02, .28 if random.random() < .25 else .07)).normalized()
        l, a = random.uniform(.05, .13), t.cross(n).normalized() * .0028
        b = len(verts)
        p = p - t * l * .5 + n * .003
        for q, h in ((0, 0), (.5, .006), (1, .003)):
            verts += [tuple(p + t * l * q + n * h + a), tuple(p + t * l * q + n * h - a)]
        faces += [(b, b + 1, b + 3, b + 2), (b + 2, b + 3, b + 5, b + 4)]
        idx += [i % 3] * 2
    me = bpy.data.meshes.new("palha")
    me.from_pydata(verts, [], faces)
    for m in c:
        me.materials.append(m)
        m.use_backface_culling = False
    for q, i in zip(me.polygons, idx):
        q.material_index = i
    o = bpy.data.objects.new("palha", me)
    bpy.context.collection.objects.link(o)
    co = mat("corda", (.5, .3, .15))
    for x in (-.22, .22):   # cordas torcidas
        volta = [(x, math.copysign(min(abs(math.cos(t)) ** .22, 1), math.cos(t)) * (Y * .955 + .004), Z + math.copysign(min(abs(math.sin(t)) ** .22, 1), math.sin(t)) * (Z * .955 + .004)) for t in [TAU * i / 60 for i in range(61)]]
        for k in range(2):
            fio(co, [(p[0] + math.cos(i * 1.1 + k * math.pi) * .005, p[1] + math.sin(i * 1.1 + k * math.pi) * .004, p[2] + math.sin(i * 1.1 + k * math.pi) * .004) for i, p in enumerate(volta)], .006, 5)
        ball(co, (x, -Y * .98, Z + .06), (.02, .014, .016), seg=10)
        for s in (-1, 1):
            tube(co, [(x, -Y * .98, Z + .06), (x + .02 * s, -Y - .012, Z + .03), (x + .03 * s, -Y - .008, Z - .01)], .005)


def barril():
    random.seed(1)
    d, d2, a = mat("madeira", MAD2), mat("madeira2", (.5, .29, .15)), metal("ferro", (.27, .27, .3), .45)
    perf = lambda z: .19 + .052 * math.sin(math.pi * z / .7) ** .85
    n = 20
    for k in range(n):   # aduelas separadas, cada uma num tom
        a0, a1 = TAU * (k + .025) / n, TAU * (k + .975) / n
        linhas = []
        dr = random.uniform(-.0012, .0012)
        for i in range(13):
            z = .7 * i / 12
            r = perf(z) + dr
            am = [a0, a0 + .012] + [a0 + (a1 - a0) * j / 4 for j in (1, 2, 3)] + [a1 - .012, a1]
            fora = [(math.cos(t) * (r - (.004 if j in (0, 6) else 0)), math.sin(t) * (r - (.004 if j in (0, 6) else 0)), z) for j, t in enumerate(am)]
            linhas.append(fora + [(math.cos(t) * (r - .022), math.sin(t) * (r - .022), z) for t in reversed(am)])
        malha(d if k % 3 else d2, linhas, True, True)
    for z, s in ((.672, 1), (.028, -1)):   # tampas de tábuas
        for i in range(6):
            x = -.14 + i * .056
            h = math.sqrt(max(.0, .168 ** 2 - (abs(x) + .026) ** 2))
            h2 = math.sqrt(max(.0, .168 ** 2 - max(0, abs(x) - .026) ** 2))
            sg = 1 if x > 0 else -1
            cont = [(x - .0268, -(h if sg < 0 else h2)), (x + .0268, -(h2 if sg < 0 else h)), (x + .0268, (h2 if sg < 0 else h)), (x - .0268, (h if sg < 0 else h2))]
            malha(d2 if i % 2 else d, [[(p, q, z - .008) for p, q in cont], [(p, q, z + .008) for p, q in cont]], True, True)
    for z in (.055, .19, .51, .645):
        r = perf(z)
        e = (perf(z + .018) - perf(z - .018)) / 2
        lathe(a, [(r - e - .002, z - .019), (r - e + .0065, z - .019), (r - e + .008, z - .016), (r + e + .008, z + .016), (r + e + .0065, z + .019), (r + e - .002, z + .019)], steps=48)
        for q in range(2):
            t = -math.pi / 2 + (q - .5) * .11 + z
            ball(a, (math.cos(t) * (r + .009), math.sin(t) * (r + .009), z), .006, seg=8)
    lathe(mat("rolha", (.72, .53, .34)), [(0, .03), (.018, .03), (.021, .0), (.021, -.01)], (0, -perf(.35), .35), (90, 0, 0), steps=18)
    lathe(a, [(.021, 0), (.03, .001), (.031, .006), (.021, .006)], (0, -perf(.35), .35), (90, 0, 0), steps=24)


def caixote():
    random.seed(3)
    d, d2, g = mat("madeira", MAD2), mat("madeira2", (.52, .31, .16)), metal("prego", (.4, .4, .42), .5)
    caixa(mat("fresta", (.12, .07, .04)), (.545, .545, .545), (0, 0, .29), 0)
    def lado(mt):
        for i in range(4):
            o = tabua(d if (i + k) % 3 else d2, (.555, .018, .13), (0, -.284, .087 + i * .1355), bevel=.005)
            o.data.transform(mt)
        for s in (-1, 1):
            o = [tabua(d2, (.07, .02, .585), (.262 * s, -.302, .29), bevel=.006)]
            o += [parafuso_(g, (.262 * s + e * .015, -.3125, .087 + i * .1355)) for i in range(4) for e in (-1, 1)]
            for q in o:
                q.data.transform(mt)
        for z in (.033, .547):
            o = tabua(d2, (.45, .02, .066), (0, -.302, z), bevel=.006)
            o.data.transform(mt)
        o = tabua(d2, (.6, .018, .065), (0, -.301, .29), (0, 44, 0), bevel=.006)
        o.data.transform(mt)
    def parafuso_(m, c):
        return lathe(m, [(.007, 0), (.007, .002), (0, .004)], c, (90, 0, 0), steps=8)
    for k in range(4):
        lado(Matrix.Rotation(k * math.pi / 2, 4, "Z"))
    for z in (.012, .575):
        for i in range(4):
            tabua(d if i % 3 else d2, (.6, .145, .022), (0, -.227 + i * .1515, z), bevel=.006)
        for i in range(4):
            for s in (-1, 1):
                parafuso(g, (.262 * s, -.227 + i * .1515, z + .011), "z", .008)


TUDO = {f.__name__: f for f in (arvore, arbusto, cerca, banco_praca, poste, tronco_banco, fogueira, espreguicadeira, guarda_sol, gol, churrasqueira, mesa_piquenique, balanco, cacto, feno, barril, caixote)}
if __name__ == "__main__":
    quais = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for n, f in TUDO.items():
        if not quais or n in quais:
            clear()
            f()
            salva(n)
