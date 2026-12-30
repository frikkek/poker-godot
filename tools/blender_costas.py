"""Acessórios do Personalizar (costas e pescoço): mochila, asas, cesto de pães, escudo e fone.
Uso: blender -b --factory-startup -P tools/blender_costas.py [-- nomes]  → corpo_acess_<nome>.glb
Espaço do Blender: x = lado, z = altura, -y = para trás do boneco (vira +Z no Godot). Origem = encostado nas costas."""
import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Vector

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "poker", "assets", "models")
M = {}
T = math.tau


def mat(nome, cor):
    nome = "cor_" + nome
    if nome not in M:
        m = bpy.data.materials.new(nome)
        m.use_nodes = True
        m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*[c ** 2.2 for c in cor], 1)
        M[nome] = m
    return M[nome]


def poe(m, v, f, liso=True):
    me = bpy.data.meshes.new("p")
    me.from_pydata([tuple(p) for p in v], [], f)
    me.materials.append(m)
    o = bpy.data.objects.new("p", me)
    bpy.context.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=0.00005)
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    for p in me.polygons:
        p.use_smooth = liso
    o.select_set(False)
    return o


def aneis(m, L, tampa=True):
    n = len(L[0])
    f = [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for i in range(len(L) - 1) for k in range(n)]
    if tampa:
        f += [tuple(reversed(range(n))), tuple(range((len(L) - 1) * n, len(L) * n))]
    return poe(m, [p for a in L for p in a], f)


def fofo(m, c, meio, exp=(4, 4), n=32, h=18, forma=None):
    """Caixa almofadada (superelipsoide): meio = metade do tamanho; exp maior = mais quadrada."""
    s = lambda a, e: math.copysign(abs(a) ** (2 / e), a)
    L = []
    for i in range(1, h):
        b = -math.pi / 2 + math.pi * i / h
        r, z = abs(math.cos(b)) ** (2 / exp[1]), s(math.sin(b), exp[1])
        a = []
        for k in range(n):
            t = T * k / n
            p = Vector((s(math.cos(t), exp[0]) * r * meio[0], s(math.sin(t), exp[0]) * r * meio[1], z * meio[2]))
            a.append(Vector(c) + (forma(p) if forma else p))
        L.append(a)
    return aneis(m, L)


def cano(m, pts, r, n=10, chato=1.0, eixo=(1, 0, 0), volta=False, passos=4):
    """Tubo pelos pontos; chato < 1 vira fita, larga na direção do eixo."""
    P = [Vector(p) for p in pts]
    S = []
    q = len(P)
    for i in range(q if volta else q - 1):   # curva suave
        a, b, c, d = [P[(i + j) % q] if volta else P[max(0, min(q - 1, i + j))] for j in (-1, 0, 1, 2)]
        for t in [j / passos for j in range(passos)]:
            S.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    if not volta:
        S.append(P[-1])
    L = []
    for i, p in enumerate(S):
        t = (S[(i + 1) % len(S)] - S[i - 1]) if volta or 0 < i < len(S) - 1 else (S[1] - S[0] if i == 0 else S[-1] - S[-2])
        t.normalize()
        u = Vector(eixo) - t * t.dot(Vector(eixo))
        u.normalize()
        w = t.cross(u)
        L.append([p + u * math.cos(T * k / n) * r + w * math.sin(T * k / n) * r * chato for k in range(n)])
    if volta:
        L.append(L[0])
    return aneis(m, L, not volta)


def torno(m, prof, c, eixo="y", n=32):
    L = [[Vector((math.cos(T * k / n) * r, math.sin(T * k / n) * r, h)) for k in range(n)] for r, h in prof]
    g = {"z": Matrix.Identity(3), "y": Matrix.Rotation(math.pi / 2, 3, "X"), "x": Matrix.Rotation(math.pi / 2, 3, "Y")}[eixo]
    return aneis(m, [[g @ p + Vector(c) for p in a] for a in L])


def mochila():
    """Mochila de escola: corpo mais largo embaixo, tampa que cai por cima com duas fivelas, bolso na frente, bolsos do lado, alça de mão."""
    az, es, am, me = mat("pano", (.16, .38, .72)), mat("pano_escuro", (.1, .22, .45)), mat("bolso", (.96, .68, .16)), mat("metal", (.85, .85, .88))
    gota = lambda p: Vector((p.x * (1.0 - .9 * p.z), p.y * (1.06 - 1.3 * p.z), p.z))
    fofo(az, (0, -.062, -.012), (.098, .060, .128), (4.2, 5), 40, 22, gota)
    fofo(es, (0, -.066, .070), (.101, .070, .058), (4.2, 3.4), 40, 14, lambda p: Vector((p.x * (1 - 1.2 * max(p.z, 0)), p.y * (1 - 1.5 * max(p.z, 0)), p.z)))   # tampa
    fofo(am, (0, -.128, -.066), (.068, .030, .050), (4.5, 5), 32, 16)
    cano(es, [(-.050, -.158, -.036), (0, -.1605, -.034), (.050, -.158, -.036)], .0032, 8)   # zíper do bolso
    fofo(me, (.046, -.160, -.043), (.0035, .003, .010), (3, 3), 10, 8)
    for s in (-1, 1):
        fofo(es, (.110 * s, -.060, -.078), (.022, .036, .044), (3.5, 4), 24, 12)
        cano(am, [(.046 * s, -.133, .066), (.046 * s, -.1385, .040), (.046 * s, -.137, .010), (.046 * s, -.131, -.012)], .009, 10, .30)   # tira da fivela
        aneis(me, [[Vector((.046 * s + math.copysign(abs(math.cos(a)) ** .5, math.cos(a)) * r, -.1385 - d, .012 + math.copysign(abs(math.sin(a)) ** .5, math.sin(a)) * r * .8)) for a in [T * k / 24 for k in range(24)]] for r, d in ((.0135, 0), (.0135, .005), (.0085, .005), (.0085, 0))], False)
    cano(es, [(-.026, -.020, .108), (-.022, -.030, .140), (0, -.033, .150), (.022, -.030, .140), (.026, -.020, .108)], .0065, 10)


def asas():
    """Uma asa de anjo (a direita do boneco; o jogo espelha): braço da asa e três fileiras de penas, as de baixo compridas."""
    br, cr, so = mat("pena", (.98, .98, 1)), mat("pena2", (.90, .92, .98)), mat("pena3", (.80, .84, .94))

    def pena(m, base, ang, comp, larg, y):
        n, L = 10, []
        d, l = Vector((math.cos(ang), 0, math.sin(ang))), Vector((-math.sin(ang), 0, math.cos(ang)))
        for i in range(n + 1):
            t = i / n
            w = larg * (math.sin(math.pi * min(1, .16 + t * .62)) if t < .7 else math.sin(math.pi * (.16 + .434)) * math.sqrt(max(0.0, 1 - ((t - .7) / .3) ** 2)))
            c = Vector(base) + d * comp * t + Vector((0, y - .010 * math.sin(math.pi * t), 0))
            w = max(w, .0006)
            L.append([c + l * math.cos(T * k / 10) * w + Vector((0, math.sin(T * k / 10) * .0045 * (1 - .5 * t), 0)) for k in range(10)])
        aneis(m, L)

    arco = lambda t: Vector((.02 + .30 * t, 0, .02 + .150 * math.sin(math.pi * min(1, t * .72 + .04)) + .02 * t))
    for i in range(11):
        t = i / 10
        pena(so, arco(t), math.radians(-88 + 62 * t ** 1.4), .150 + .085 * math.sin(math.pi * (.25 + .6 * t)), .021, .010)
    for i in range(10):
        t = i / 9.4
        pena(cr, arco(t), math.radians(-84 + 62 * t ** 1.4), .098 + .035 * math.sin(math.pi * (.2 + .6 * t)), .019, -.002)
    for i in range(9):
        t = i / 8.6
        pena(br, arco(t), math.radians(-80 + 62 * t ** 1.4), .058, .017, -.013)
    cano(br, [(-.03, .004, -.01), *[arco(k / 6) + Vector((0, -.004, .004)) for k in range(7)]], .0165, 12)


def cesto():
    """Cesto de vime de padaria, com três baguetes, um pão redondo e alças de couro."""
    vi, v2, pa, co, mi = mat("vime", (.78, .56, .28)), mat("vime2", (.60, .40, .18)), mat("pao", (.86, .56, .22)), mat("couro", (.36, .20, .10)), mat("miolo", (.98, .88, .66))
    N = 48
    raio = lambda h: .080 + .16 * (h + .12) * .16 + .012 * (h + .12) / .2
    def pt(a, h, r):
        return Vector((math.cos(a) * r * 1.18, -.075 + math.sin(a) * r * .84, h))
    for j in range(11):   # fieiras de vime: sobem e descem em volta das varas
        h = -.125 + .019 * j
        L = [pt(T * k / N, h, raio(h) + .0045 * math.sin(math.pi * k / 2 + math.pi * j + .8)) for k in range(N)]
        cano(vi if j % 2 else v2, L, .0098, 6, 1.0, (0, 0, 1), True, 2)
    aneis(v2, [[pt(T * k / N, h, r) for k in range(N)] for h, r in ((-.128, .084), (-.128, .05), (.07, .06), (.075, .088), (-.12, .078))])
    cano(v2, [pt(T * k / 24, .086, .101) for k in range(24)], .0135, 10, 1.0, (0, 0, 1), True)
    for x, y, gx, gy, c in ((-.045, -.070, -.20, .05, .27), (.008, -.092, .05, -.12, .30), (.052, -.062, .26, .06, .25)):
        d = Vector((math.sin(gx), math.sin(gy), 1)).normalized()
        b = Vector((x, y, -.02))
        cano(pa, [b + d * c * t for t in (0, .3, .6, .85, .96)], .0245, 14)
        fofo(pa, b + d * c * .96, (.0243, .0243, .026), (2, 2), 16, 12)
        for q in range(4):   # cortes da casca
            p = b + d * c * (.50 + .13 * q)
            fofo(mi, p + Vector((0, -.0215, 0)), (.0165, .0052, .0058), (2, 2), 12, 8, lambda v: Matrix.Rotation(.55, 3, "Y") @ v)


def escudo():
    """Escudo redondo de madeira: tábuas, aro de ferro com rebites, bossa no meio e um naipe de espadas pintado."""
    m1, m2, fe, cl, ve = mat("madeira", (.58, .34, .16)), mat("madeira2", (.48, .27, .12)), mat("ferro", (.42, .44, .50)), mat("ferro_claro", (.72, .74, .80)), mat("tinta", (.72, .10, .12))
    R, y0 = .168, -.030
    cv = lambda x, z: y0 - .032 * (1 - (x * x + z * z) / (R * R))
    for i in range(7):   # tábuas de cima a baixo, com vão entre elas
        a, b = -R + 2 * R * i / 7 + .0014, -R + 2 * R * (i + 1) / 7 - .0014
        v, f, n = [], [], 14
        for j in range(n + 1):
            for x in (a, (a + b) / 2, b):
                h = math.sqrt(max(0, (R - .006) ** 2 - x * x))
                z = -h + 2 * h * j / n
                v += [(x, cv(x, z), z), (x, cv(x, z) + .013, z)]
        for j in range(n):
            q = j * 6
            f += [(q, q + 2, q + 8, q + 6), (q + 2, q + 4, q + 10, q + 8), (q + 1, q + 7, q + 9, q + 3), (q + 3, q + 9, q + 11, q + 5), (q, q + 6, q + 7, q + 1), (q + 4, q + 5, q + 11, q + 10)]
        poe(m1 if i % 2 else m2, v, f, False)
    torno(fe, [(R - .016, .024), (R - .016, .040), (R - .010, .044), (R + .003, .042), (R + .006, .032), (R + .003, .014), (R - .012, .012), (R - .016, .024)], (0, 0, 0), "y", 56)
    for k in range(16):
        fofo(cl, (math.cos(T * k / 16) * (R - .005), -.044, math.sin(T * k / 16) * (R - .005)), (.0058, .004, .0058), (2, 2), 10, 8)
    s = []   # faixa pintada em volta da bossa
    aneis(ve, [[Vector((math.cos(T * k / 48) * r, cv(r, 0) - d, math.sin(T * k / 48) * r)) for k in range(48)] for r, d in ((.112, .0), (.112, .0022), (.095, .0022), (.095, .0))], False)
    torno(fe, [(.062, .056), (.062, .064), (.050, .068), (.044, .070)], (0, 0, 0), "y", 40)
    torno(cl, [(.045, .066), (.042, .078), (.034, .090), (.020, .099), (.006, .102)], (0, 0, 0), "y", 40)


def fone():
    """Fone de ouvido grande pousado no pescoço: arco almofadado atrás e as duas conchas na frente. Origem = centro do pescoço."""
    pr, ve, cz, es = mat("plastico", (.13, .13, .16)), mat("concha", (.86, .16, .18)), mat("metal", (.78, .79, .83)), mat("espuma", (.24, .24, .28))
    arco = lambda a, r: (math.sin(a) * r * 1.04, -math.cos(a) * r * .98, .012 - .020 * (1 - math.cos(a)))
    cano(pr, [arco(-2.05 + 4.1 * k / 14, .122) for k in range(15)], .0115, 14, 1.35, (0, 0, 1))
    cano(es, [arco(-1.0 + 2.0 * k / 10, .115) for k in range(11)], .0120, 14, 1.0, (0, 0, 1))
    for s in (-1, 1):
        c = Vector((.082 * s, .098, -.034))
        d = Vector((.50 * s, .86, .06)).normalized()   # concha virada para a frente e para fora
        g = Vector((0, 0, 1)).rotation_difference(d).to_matrix()
        for m, prof in ((es, [(.020, -.016), (.036, -.018), (.042, -.010), (.040, -.001), (.03, 0)]), (pr, [(.030, -.002), (.0395, -.001), (.0405, .007), (.037, .013), (.02, .014)]), (ve, [(.033, .012), (.034, .016), (.030, .021), (.016, .024), (.002, .0245)]), (cz, [(.0125, .022), (.0125, .0262), (.010, .0275), (.001, .0277)])):
            aneis(m, [[g @ Vector((math.cos(T * k / 32) * r, math.sin(T * k / 32) * r, h)) + c for k in range(32)] for r, h in prof])
        cano(cz, [arco(2.05 * s, .122), Vector(arco(2.05 * s, .122)) * .6 + c * .4 + Vector((.008 * s, .006, .012)), c + d * .008 + Vector((.012 * s, 0, .036))], .0052, 10)


def alcas(cor=("pano_escuro", (.1, .22, .45))):
    """As duas alças: saem de cima, passam no ombro, descem pelo peito e voltam por baixo do braço. Estas esticam com o corpo."""
    for s in (-1, 1):
        cano(mat(*cor), [(.050 * s, -.016, .108), (.064 * s, .022, .150), (.076 * s, .085, .168), (.083 * s, .160, .148), (.088 * s, .222, .085), (.096 * s, .244, .0), (.108 * s, .226, -.066), (.126 * s, .160, -.098), (.122 * s, .070, -.100), (.088 * s, -.02, -.098)], .0155, 12, .34)


def alcas_couro():
    alcas(("couro", (.36, .20, .10)))


ALL = {f.__name__: f for f in (mochila, asas, cesto, escudo, fone, alcas, alcas_couro)}
for nome in (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ALL):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    M.clear()
    ALL[nome]()
    obs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.object.join()
    o = bpy.context.object
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "corpo_acess_%s.glb" % nome), export_format="GLB", export_apply=True, export_yup=True)
    print("ok", nome, len(o.data.polygons), "faces")
