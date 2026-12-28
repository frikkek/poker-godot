"""Peças do Donos da Praça: tabuleiro, peões, andar e prédio, dado, notas, carta, plaquinha, martelo do leilão e a mesa.
Uso: "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_donos.py [-- nome,nome]
Antes: python tools/gerar_tabuleiro_donos.py (as texturas). Saída: poker/assets/models/donos_<nome>.glb
Metros do jogo, base em z = 0, frente em -Y (+Z no Godot). O material "cor" é sempre o que o jogo troca (dono, grupo ou jogador).
"""
import math
import os
import random
import sys
import bpy
import bmesh
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from blender_cabecas import OUT, ball, clear, join, lathe, link, mat, tube
from blender_estofados import caixa as caixa3, malha
from blender_pavio import aceso, liso, metal
from blender_salao import exporta

TEX = os.path.join(OUT, "..", "donos")
OURO, COR = (.93, .66, .22), (.86, .16, .18)


def cx(m, size, c, b=.0006, rot=(0, 0, 0)):
    """Caixinha de quina quebrada (barata)."""
    return caixa3(m, size, c, b, 1, rot)


def tudo():
    return set(bpy.context.scene.objects)


def desde(antes):
    return [o for o in bpy.context.scene.objects if o.type == "MESH" and o not in antes]


def move(objs, m):
    for o in objs:
        o.data.transform(m)


def reto(objs):
    for o in objs:
        for f in o.data.polygons:
            f.use_smooth = False


def imagem(nome, arq, r=.45):
    m = liso(nome, (1, 1, 1), r)
    t = m.node_tree.nodes.new("ShaderNodeTexImage")
    t.image = bpy.data.images.load(os.path.join(TEX, arq))
    m.node_tree.links.new(t.outputs["Color"], next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"])
    return m


def folha(m, pts, z, L, A, baixo=False):
    """Polígono deitado com a textura esticada em L x A. baixo = virado para o chão."""
    bm = bmesh.new()
    f = bm.faces.new([bm.verts.new((x, y, z)) for x, y in pts])
    f.normal_update()
    if (f.normal.z < 0) != baixo:
        f.normal_flip()
    uv = bm.loops.layers.uv.new()
    for l in f.loops:
        x, y = l.vert.co.x / L, l.vert.co.y / A
        l[uv].uv = ((-x if baixo else x) + .5, y + .5)
    return link("p", bm, m, False)


def redondo(L, A, r, n=6):
    pts = []
    for sx, sy, a in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        for i in range(n + 1):
            q = math.radians(a + 90 * i / n)
            pts.append((sx * (L / 2 - r) + r * math.cos(q), sy * (A / 2 - r) + r * math.sin(q)))
    return pts


def salva(nome):
    exporta("donos_" + nome)
    v = [o.matrix_world @ p.co for o in bpy.context.scene.objects if o.type == "MESH" for p in o.data.vertices]
    print("   ", nome, "tri", sum(len(p.vertices) - 2 for o in bpy.context.scene.objects if o.type == "MESH" for p in o.data.polygons),
          "x %.4f..%.4f y %.4f..%.4f z %.4f..%.4f" % tuple(f(p[i] for p in v) for i in range(3) for f in (min, max)))


def junta(nome, antes=frozenset(), eixo=(0, 0, 0)):
    return join(nome, desde(antes), eixo)


# ---------- tabuleiro ----------
def tabuleiro():
    clear()
    L, H, b = 1.30, .03, .003
    im = imagem("impresso", "tabuleiro.png", .38)
    ma, ou = liso("borda", (.2, .07, .05), .35), metal("ouro", OURO, .28)
    q4 = lambda q, z: [(sx * (L / 2 - q), sy * (L / 2 - q), z) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    folha(im, [p[:2] for p in q4(b, 0)], H, L, L)
    malha(ma, [q4(q, z) for q, z in ((.012, 0), (.001, .002), (.001, .0085), (.002, .0095), (.002, .0135))], True)   # madeira com friso
    malha(ou, [q4(q, z) for q, z in ((.002, .0135), (.0002, .0148), (.0002, .0192), (.002, .0205))], True)
    malha(ma, [q4(q, z) for q, z in ((.002, .0205), (0, .0215), (0, .0275), (.001, .0293), (b, H))], True)
    folha(ma, [p[:2] for p in q4(.012, 0)], 0, L, L, True)
    reto(desde(set()))
    for sx in (-1, 1):   # cantoneiras de latão
        for sy in (-1, 1):
            for k in (0, 1):
                f = lambda a, q: (sx * (L / 2 - a), sy * (L / 2 + q), .0145) if k == 0 else (sx * (L / 2 + q), sy * (L / 2 - a), .0145)
                cx(ou, (.05, .0022, .021) if k == 0 else (.0022, .05, .021), f(.0245, -.0005), .0008)
                for a in (.012, .038):
                    ball(ou, f(a, .0006), (.0026, .0011, .0026) if k == 0 else (.0011, .0026, .0026), seg=8)
    junta("mesa_impressa")
    antes = tudo()   # chafariz em relevo, no meio do sol
    pe, ag, az = liso("cantaria", (.88, .84, .75), .5), liso("agua", (.12, .56, .74), .08), liso("azulejo", (.1, .3, .62), .25)
    z = H
    lathe(pe, [(.076, z), (.076, z + .003), (.071, z + .0045), (.0705, z + .014), (.0735, z + .0155), (.0735, z + .0185), (.0725, z + .0195), (.0645, z + .0195), (.0635, z + .0185), (.0635, z + .009)], steps=48)
    lathe(ag, [(0, z + .0148), (.03, z + .0152), (.045, z + .0145), (.0637, z + .0148)], steps=48)
    for k in range(24):
        a = math.tau * k / 24
        cx(az if k % 2 else ou, (.0125, .0012, .0062), (math.sin(a) * .0712, -math.cos(a) * .0712, z + .0092), .0003, (0, 0, math.degrees(a)))
    lathe(pe, [(.017, z + .012), (.0165, z + .018), (.009, z + .021), (.0075, z + .03), (.0105, z + .034), (.03, z + .038), (.0345, z + .0415), (.034, z + .0432), (.031, z + .0428), (.029, z + .0408)], steps=32)
    lathe(ag, [(0, z + .042), (.031, z + .0418)], steps=32)
    lathe(pe, [(.006, z + .04), (.0045, z + .049), (.006, z + .053), (.0145, z + .056), (.0165, z + .0585), (.0155, z + .0596), (.0138, z + .058)], steps=24)
    lathe(ag, [(0, z + .0588), (.0146, z + .0588)], steps=24)
    lathe(ou, [(.004, z + .058), (.003, z + .062), (.0048, z + .0645), (.0026, z + .068), (0, z + .0725)], steps=16)
    for n, r0, r1, z0, z1, q in ((8, .0335, .044, z + .042, z + .0148, .0011), (6, .0158, .0225, z + .058, z + .042, .0008)):   # fios de água
        for k in range(n):
            a = math.tau * (k + .5) / n
            tube(ag, [(math.cos(a) * (r0 + (r1 - r0) * t ** .6), math.sin(a) * (r0 + (r1 - r0) * t ** .6), z0 + (z1 - z0) * t * t + .0025 * math.sin(math.pi * t)) for t in (0, .15, .3, .45, .6, .75, .9, 1)], q)
    am, lr = liso("amarelo", (1, .78, .1), .35), liso("laranja", (.96, .4, .05), .4)
    for a, g in ((.8, .7), (4.8, 4.2)):   # dois patinhos boiando
        x, y, c, s = math.cos(a) * .054, math.sin(a) * .054, math.cos(g), math.sin(g)
        ball(am, (x, y, z + .0168), (.0052, .0036, .0028), (0, 0, math.degrees(g)), seg=10)
        ball(am, (x + .003 * c, y + .003 * s, z + .0208), (.0025, .0025, .0025), seg=10)
        ball(lr, (x + .0058 * c, y + .0058 * s, z + .0204), (.0014, .0011, .0006), seg=6)
    junta("chafariz", antes)
    antes = tudo()   # árvores e postes dos canteiros
    tr, f1, f2 = liso("tronco", (.36, .2, .1), .8), liso("folha", (.2, .5, .18), .7), liso("folha_clara", (.36, .64, .22), .7)
    fe, lu = liso("ferro", (.05, .06, .07), .45), aceso("lampada", (1, .8, .45), 1.6)
    r = random.Random(3)
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * .402, sy * .402
            lathe(tr, [(.0055, H), (.0036, H + .006), (.0032, H + .02)], (x, y, 0), steps=8)
            for k in range(7):
                a = k * math.tau / 6
                q = .013 if k < 6 else 0
                bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=.0115 + r.random() * .002, location=(x + math.cos(a) * q, y + math.sin(a) * q, H + (.026 + r.random() * .004 if k < 6 else .037)))
                o = bpy.context.active_object
                bpy.ops.object.transform_apply()
                o.data.materials.append((f1, f2)[k % 2 if k < 6 else 1])
                for v in o.data.vertices:
                    v.co += Vector((r.random() - .5, r.random() - .5, r.random() - .5)) * .0022
                for f in o.data.polygons:
                    f.use_smooth = True
            for u, v in ((.334, .428), (.428, .334)):
                p = (sx * u, sy * v, 0)
                lathe(fe, [(.0042, H), (.0042, H + .002), (.0018, H + .004), (.0013, H + .03), (.003, H + .032), (.003, H + .0335)], p, steps=8)
                lathe(lu, [(.0026, H + .0335), (.0042, H + .038), (.0036, H + .042)], p, steps=8)
                lathe(fe, [(.0046, H + .0415), (.0022, H + .0445), (0, H + .047)], p, steps=8)
    junta("canteiros", antes)
    salva("tabuleiro")


# ---------- peões: miniaturas de coisas do próprio jogo (0,06 de altura) ----------
PEOES = {"leao": ("estatua", 0), "caca_niquel": ("caca_niquel", 180), "pato": ("pato", 180), "jukebox": ("jukebox", 180), "piano": ("casa_piano", 0), "banana": ("coisa_banana", 0)}


def importa(arq):
    """Traz um .glb do jogo numa peça só."""
    antes = tudo()
    bpy.ops.import_scene.gltf(filepath=os.path.join(OUT, arq + ".glb"))
    ms = desde(antes)
    bpy.ops.object.select_all(action="DESELECT")
    for o in ms:
        o.select_set(True)
        o.data = o.data.copy()
    bpy.context.view_layer.objects.active = ms[0]
    bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
    bpy.ops.object.transform_apply()
    o = join("mini", ms)
    for x in list(bpy.context.scene.objects):
        if x not in antes and x != o:
            bpy.data.objects.remove(x)
    return o


def fio(m, pts, r, lados=6):
    """Arame no plano x-z com poucos lados."""
    ls = []
    for i, p in enumerate(pts):
        a, b = Vector(pts[max(0, i - 1)]), Vector(pts[min(len(pts) - 1, i + 1)])
        t = (b - a).normalized()
        n = Vector((-t.z, 0, t.x))
        ls.append([Vector(p) + (n * math.cos(q) + Vector((0, 1, 0)) * math.sin(q)) * r for q in [math.tau * k / lados for k in range(lados)]])
    malha(m, ls, True, True)


def mini_jukebox():
    """A jukebox do salão refeita com poucas faces: a de verdade tem 168 mil triângulos e desmancha ao simplificar.
    Mesmo desenho e proporção (blender_salao.py), frente em +Y."""
    W, H = 1.1, 1.72
    cz = H - W / 2

    def arco(d, y, z0, n=14, k=2):
        r = W / 2 - d
        return [(-r, y, z0 + (cz - z0) * i / k) for i in range(k)] + [(-math.cos(math.pi * i / n) * r, y, cz + math.sin(math.pi * i / n) * r) for i in range(n + 1)] + [(r, y, z0 + (cz - z0) * i / k) for i in range(k - 1, -1, -1)]
    nog, cr, ou, pr = liso("nogueira", (.34, .15, .06), .35), metal("cromo", (.8, .82, .86), .18), metal("ouro", OURO, .25), liso("preto", (.02, .016, .02), .4)
    neon = [aceso("neon%d" % k, c, 1.5) for k, c in enumerate(((1, .25, .2), (1, .72, .15), (.25, .6, 1)))]
    papel, verm, rosa = aceso("papel", (1, .9, .68), .6), liso("veludinho", (.5, .06, .07), .8), liso("porco", (.95, .56, .55), .4)
    malha(nog, [arco(d, y, .1) for d, y in ((.03, -.3), (0, -.27), (0, .16), (.03, .22), (.08, .25))], True, True)
    for d, y, r, m in ((.055, .25, .046, neon[0]), (.145, .275, .04, neon[1]), (.215, .28, .026, neon[2])):
        fio(m, arco(d, y, .27, 10, 1), r, 5)
    fio(cr, arco(.1, .285, .27, 10, 1), .014, 3)
    for s in (-1, 1):   # luvas cromadas das colunas
        for z in (.25, cz - .05):
            caixa3(cr, (.25, .13, .07), (s * (W / 2 - .13), .25, z), 0, 1)
    jan = [(x * .82, .272, z) for x, y, z in arco(.14, 0, 1.0, 12, 1)]
    bm = bmesh.new()   # janela do toca-discos
    f = bm.faces.new([bm.verts.new((x, .262, z)) for x, _, z in jan])
    f.normal_update()
    if f.normal.y < 0:
        f.normal_flip()
    link("p", bm, papel, False)
    fio(cr, jan + jan[:1], .018, 4)
    inc = (-72, 0, 0)
    lathe(pr, [(.2, 0), (.2, .02), (0, .02)], (0, .27, 1.24), inc, steps=20)
    lathe(verm, [(.075, .021), (.07, .03), (0, .03)], (0, .27, 1.24), inc, steps=12)
    fio(cr, [(.25, .32, 1.45), (.24, .33, 1.35), (.13, .34, 1.27)], .014, 4)
    caixa3(cr, (.68, .07, .17), (0, .28, .885), .02, 1, (14, 0, 0))   # títulos
    for i in range(5):
        caixa3(papel, (.112, .02, .12), ((i - 2) * .124, .315, .885), 0, 1, (14, 0, 0))
    caixa3(cr, (.72, .13, .04), (0, .3, .775), .012, 1)
    for i in range(8):
        caixa3((papel, verm)[i % 2], (.062, .07, .035), ((i - 3.5) * .08, .32, .805), 0, 1)
    caixa3(verm, (.68, .04, .47), (0, .255, .49), .015, 1)   # grade com o porco no meio dos raios
    for x0, z0, x1, z1 in ((-.34, .255, .34, .255), (-.34, .725, .34, .725), (-.34, .255, -.34, .725), (.34, .255, .34, .725)):
        caixa3(cr, (abs(x1 - x0) + .035, .05, abs(z1 - z0) + .035), ((x0 + x1) / 2, .275, (z0 + z1) / 2), 0, 1)
    for k in range(12):
        a = math.tau * (k + .5) / 12
        f = min(.3 / max(abs(math.cos(a)), .01), .21 / max(abs(math.sin(a)), .01))
        caixa3(ou if k % 2 else cr, (f - .1, .03, .024), (math.cos(a) * (f + .1) / 2, .285, .49 + math.sin(a) * (f + .1) / 2), 0, 1, (0, -math.degrees(a), 0))
    ball(rosa, (0, .29, .49), (.125, .07, .115), seg=10)
    ball(rosa, (0, .355, .472), (.056, .03, .042), seg=8)
    for s in (-1, 1):
        ball(pr, (s * .02, .383, .472), (.01, .006, .015), seg=5)
        ball(pr, (s * .052, .348, .528), (.014, .01, .018), seg=5)
        lathe(rosa, [(.036, 0), (0, .075)], (s * .085, .3, .575), (0, s * 32, 0), steps=5)
    for z, sx, sy, m, al in ((.035, 1.22, .68, pr, .07), (.085, 1.2, .66, cr, .03), (.125, 1.16, .63, nog, .05)):
        caixa3(m, (sx, sy, al), (0, 0, z), .012, 1)
    for k in range(-2, 3):   # coroa
        a = k * .3
        caixa3(ou if k % 2 == 0 else cr, (.035, .04, .15), (math.sin(a) * .1, .27, H - .03 + math.cos(a) * .09), 0, 1, (0, math.degrees(a), 0))
    ball(neon[0], (0, .3, H - .03), (.045, .03, .045), seg=8)
    o = join("mini", desde(set()))
    print("    miniatura:", sum(len(p.vertices) - 2 for p in o.data.polygons), "tri")
    return o


def enxuga(o, faces):
    """Peça por peça: o miúdo que não se vê em 6 cm sai, e cada pedaço grande perde faces sem desmanchar."""
    tam = max(o.dimensions)
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.mesh.separate(type="LOOSE")
    ps = []
    for p in [q for q in bpy.context.scene.objects if q.type == "MESH"]:
        d = sorted(p.dimensions)
        if d[2] < tam * .03 or d[1] < tam * .005:
            bpy.data.objects.remove(p)
        else:
            ps.append((p, sum(f.area for f in p.data.polygons) ** .5))
    soma = sum(a for _, a in ps)
    for p, a in ps:
        alvo, tem = max(14, faces * a / soma), len(p.data.polygons)
        if tem > alvo:
            d = p.modifiers.new("d", "DECIMATE")
            d.ratio = alvo / tem
            bpy.context.view_layer.objects.active = p
            bpy.ops.object.modifier_apply(modifier="d")
    print("   ", len(ps), "pedaços")
    return join("mini", [p for p, _ in ps])


def peao(nome, faces=1750, alto=.06):
    clear()
    arq, giro = PEOES[nome]
    o = mini_jukebox() if nome == "jukebox" else importa(arq)
    for m in o.data.materials:   # o material "cor" é só o aro
        if m and m.name == "cor":
            m.name = "cor_da_peca"
    if nome == "banana":   # em pé, com o cabo para cima
        o.data.transform(Matrix.Rotation(math.pi / 2, 4, "Y") @ Matrix.Rotation(math.pi / 2, 4, "X"))
    o.data.transform(Matrix.Rotation(math.radians(giro), 4, "Z"))
    o.data.validate()
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=max(o.dimensions) * .0008)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.to_mesh(o.data)
    n = len(o.data.polygons)
    o = enxuga(o, faces) if nome in ("caca_niquel", "piano") else o
    if nome != "jukebox" and len(o.data.polygons) > faces * 1.15:
        d = o.modifiers.new("d", "DECIMATE")
        d.ratio = faces / len(o.data.polygons)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.modifier_apply(modifier="d")
    o.data.validate()
    v = [p.co for p in o.data.vertices]
    a = [min(p[i] for p in v) for i in range(3)]
    b = [max(p[i] for p in v) for i in range(3)]
    z0 = .0066
    k = min((alto - z0) / (b[2] - a[2]), .056 / max(b[0] - a[0], b[1] - a[1]))
    o.data.transform(Matrix.Translation((0, 0, z0)) @ Matrix.Scale(k, 4) @ Matrix.Translation((-(a[0] + b[0]) / 2, -(a[1] + b[1]) / 2, -a[2])))
    r = max(.0165, min(.021, .42 * k * max(b[0] - a[0], b[1] - a[1]) + .002))
    ou, cor = metal("latao_peao", OURO, .28), liso("cor", COR, .3)
    lathe(ou, [(0, 0), (r + .0006, 0), (r + .001, .0008), (r + .0002, .0014)], steps=30)
    lathe(cor, [(r - .0002, .0012), (r + .0005, .0016), (r + .0005, .0046), (r - .0002, .005)], steps=30)
    lathe(ou, [(r + .0001, .0048), (r - .0002, .0062), (r - .0012, .0069), (0, .0069)], steps=30)
    print("   de", n, "faces")
    junta("peao")
    salva("peao_" + nome)


# ---------- dado ----------
PINOS = {1: [(0, 0)], 2: [(-1, -1), (1, 1)], 3: [(-1, -1), (0, 0), (1, 1)], 4: [(-1, -1), (1, 1), (-1, 1), (1, -1)],
         5: [(-1, -1), (1, 1), (-1, 1), (1, -1), (0, 0)], 6: [(-1, -1), (1, 1), (-1, 1), (1, -1), (-1, 0), (1, 0)]}
FACES = {1: ((0, 0, 1), (1, 0, 0)), 6: ((0, 0, -1), (1, 0, 0)), 2: ((0, -1, 0), (1, 0, 0)), 5: ((0, 1, 0), (1, 0, 0)), 3: ((1, 0, 0), (0, 1, 0)), 4: ((-1, 0, 0), (0, 1, 0))}


def dado():
    """Pontos cavados de verdade; o 1 é vermelho e maior."""
    clear()
    L, r, passo = .035, .0034, .0088
    c = caixa3(liso("marfim", (.95, .9, .78), .22), (L, L, L), (0, 0, 0), .0042, 4)
    mp, m1 = liso("ponto", (.05, .04, .06), .4), liso("ponto_1", (.78, .06, .08), .35)
    antes = tudo()
    for n, (nv, uv) in FACES.items():
        nv, uv = Vector(nv), Vector(uv)
        w = nv.cross(uv)
        for a, b in PINOS[n]:
            k = 1.5 if n == 1 else 1
            ball(m1 if n == 1 else mp, nv * (L / 2 + r * k * .45) + uv * a * passo + w * b * passo, (r * k,) * 3, seg=14)
    f = junta("furos", antes)
    md = c.modifiers.new("b", "BOOLEAN")
    md.operation, md.object, md.solver = "DIFFERENCE", f, "EXACT"
    md.material_mode = "TRANSFER"
    bpy.context.view_layer.objects.active = c
    bpy.ops.object.modifier_apply(modifier="b")
    bpy.data.objects.remove(f)
    for p in c.data.polygons:
        p.use_smooth = True
    c.data.set_sharp_from_angle(angle=math.radians(38))
    c.data.transform(Matrix.Translation((0, 0, L / 2)))
    c.name = "dado"
    salva("dado")


# ---------- obras ----------
def janela(b, v, x, y, z, w, h, g):
    """Janela com moldura, vidro e caixilho numa parede; g = giro em volta de Z."""
    a = tudo()
    cx(v, (w, .0006, h), (0, 0, 0), 0)
    for s in (-1, 1):
        cx(b, (.0011, .0016, h + .001), (s * w / 2, 0, 0), 0)
    cx(b, (w + .003, .0022, .0011), (0, -.0003, h / 2), 0)
    cx(b, (w + .003, .0028, .001), (0, -.0005, -h / 2), 0)
    cx(b, (.0005, .0012, h), (0, 0, 0), 0)
    cx(b, (w, .0012, .0005), (0, 0, h * .12), 0)
    move(desde(a), Matrix.Rotation(math.radians(g), 4, "Z") @ Matrix.Translation((x, y, z)))


def andar():
    """Um andar de sobrado: janelas nos quatro lados, sacada de ferro na frente. O teto encosta no andar de cima."""
    clear()
    cor, br, vi, fe, ve = liso("cor", COR, .55), liso("branco", (.94, .91, .83), .5), aceso("janela", (1, .74, .36), .55), liso("ferro", (.06, .07, .08), .45), liso("veneziana", (.1, .32, .3), .5)
    A, H = .0315, .03
    cx(cor, (A, A, H - .004), (0, 0, H / 2 - .0002), 0)
    cx(br, (.0335, .0335, .0022), (0, 0, .0011), .0004)        # rodapé
    cx(br, (.0338, .0338, .0014), (0, 0, H - .0033), .0003)    # cornija em dois degraus
    cx(br, (.035, .035, .0026), (0, 0, H - .0013), .0006)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx(br, (.0032, .0032, H - .005), (sx * (A / 2 - .0009), sy * (A / 2 - .0009), H / 2 - .0004), .0003)
    y = -A / 2 - .0002
    janela(br, vi, 0, y, .0135, .0078, .0186, 0)     # porta da sacada
    for g in (0, 90, 180, 270):
        for x in ((-.0098, .0098) if g == 0 else (-.0068, .0068)):
            janela(br, vi, x, y, .0155, .0046, .0118, g)
            if g:   # venezianas abertas
                a = tudo()
                for s in (-1, 1):
                    cx(ve, (.0022, .001, .0118), (x + s * .0038, y - .0002, .0155), .0002)
                move(desde(a), Matrix.Rotation(math.radians(g), 4, "Z"))
    cx(br, (.0135, .0036, .0011), (0, -.0172, .0036), .0003)   # sacada
    for q in range(7):
        cx(fe, (.0005, .0005, .0062), (-.006 + q * .002, -.0186, .0072), 0)
    cx(fe, (.013, .0008, .0007), (0, -.0186, .0104), 0)
    for s in (-1, 1):
        cx(fe, (.0007, .0032, .0007), (s * .0062, -.0172, .0104), 0)
    fl, f2 = liso("flor", (.92, .3, .44), .6), liso("folha", (.2, .48, .16), .7)
    for s in (-1, 1):
        cx(f2, (.0032, .0014, .0014), (s * .0036, -.0194, .0092), 0)
        for q in (-1, 1):
            cx(fl, (.0011, .001, .001), (s * .0036 + q * .0008, -.0199, .0101), 0)
    junta("andar")
    salva("andar")


def telhado():
    """Telhado de telha de barro para fechar o último andar (peça a mais)."""
    clear()
    t1, t2, br = liso("telha", (.72, .27, .13), .75), liso("telha_escura", (.55, .18, .08), .8), liso("branco", (.94, .91, .83), .5)
    R, H, n = .0188, .0112, 9
    cx(br, (.0335, .0335, .0014), (0, 0, .0007), .0003)
    z = lambda y: .0012 + (H - .0012) * (1 + y / R)
    for g in range(4):
        a = tudo()
        malha(t2, [[(-R, -R, .0012), (R, -R, .0012)], [(-.0002, 0, H), (.0002, 0, H)]])
        for k in range(n):   # fiadas de telha, cortadas na quina
            x = -R + (k + .5) * 2 * R / n
            if R - abs(x) > .002:
                malha(t1, [[(x + math.cos(q) * .0019, y - .0004, z(y) + math.sin(q) * .0017) for q in [math.pi * i / 4 for i in range(5)]] for y in (-R, -abs(x))])
        tube(t2, [(-R, -R, .0018), (-R * .5, -R * .5, .0018 + (H - .0012) * .5), (0, 0, H + .0006)], .0011)
        o = desde(a)
        for p in o:   # tudo olhando para fora
            for f in p.data.polygons:
                if len(p.data.polygons) < 12 and f.normal.z < 0:
                    f.flip()
        move(o, Matrix.Rotation(g * math.pi / 2, 4, "Z"))
    ball(t2, (0, 0, H + .0008), (.0022, .0022, .0018), seg=10)
    junta("telhado")
    salva("telhado")


def predio():
    """Prédio de cinema antigo em degraus, com letreiro de estrela e lâmpadas."""
    clear()
    cor, br, vi, ou = liso("cor", COR, .4), liso("creme", (.93, .87, .72), .45), aceso("janela", (1, .74, .36), .8), metal("ouro", OURO, .28)
    lu, ne, es = aceso("lampada", (1, .82, .45), 2.4), aceso("neon", (1, .25, .3), 2.0), liso("noite", (.05, .06, .12), .3)
    cx(br, (.045, .045, .003), (0, 0, .0015), .0007)
    cx(es, (.0405, .0405, .013), (0, 0, .0092), .0004)         # térreo envidraçado
    for g in range(4):
        a = tudo()
        for k in range(4):
            cx(br, (.0026, .0022, .013), (-.018 + k * .012, -.0205, .0092), .0004)
        for k in range(3):
            cx(vi, (.0078, .0004, .0088), (-.012 + k * .012, -.0204, .0085), 0)
        move(desde(a), Matrix.Rotation(g * math.pi / 2, 4, "Z"))
    cx(cor, (.045, .045, .0028), (0, 0, .0168), .0007)
    cx(ou, (.0444, .0444, .0011), (0, 0, .0187), .0003)
    cx(cor, (.026, .009, .0024), (0, -.0235, .0165), .0006)    # marquise da entrada
    for k in range(9):
        ball(lu, (-.0112 + k * .0028, -.0281, .0165), (.0008,) * 3, seg=6)
    for L, z0, z1, na, nc in ((.036, .0190, .0660, 5, 5), (.029, .0660, .0940, 3, 4), (.021, .0940, .1080, 1, 3)):
        cx(br, (L, L, z1 - z0), (0, 0, (z0 + z1) / 2), .0008)
        cx(ou, (L + .0016, L + .0016, .0013), (0, 0, z1 - .0004), .0004)
        pas, h = L / (nc + .4), (z1 - z0 - .002) / na
        for g in range(4):
            a = tudo()
            for k in range(nc + 1):   # pilastras na cor do grupo
                cx(cor, (.0017, .0016, z1 - z0 - .001), ((k - nc / 2) * pas, -L / 2 - .0002, (z0 + z1) / 2), 0)
            for i in range(na):
                for k in range(nc):
                    cx(vi if (i * 3 + k * 5 + g) % 7 else es, (pas - .0028, .0005, h * .58), ((k - (nc - 1) / 2) * pas, -L / 2 - .0001, z0 + h * (i + .52)), 0)
            move(desde(a), Matrix.Rotation(g * math.pi / 2, 4, "Z"))
    for sx in (-1, 1):   # pináculos de ouro nos degraus
        for sy in (-1, 1):
            for q, w in ((.0163, .066), (.0126, .094)):
                lathe(ou, [(.0012, w), (.0008, w + .0015), (.0017, w + .0032), (0, w + .0058)], (sx * q, sy * q, 0), steps=8)
    for x in (-.007, .007):   # letreiro no alto
        for y in (-.003, .003):
            cx(ou, (.0008, .0008, .007), (x, y, .1105), 0)
    cx(cor, (.036, .005, .0245), (0, 0, .1255), .0014)
    for f in (-1, 1):
        a = tudo()
        cx(es, (.0325, .0006, .021), (0, -.0026, .1255), .0002)
        bm = bmesh.new()
        c = bm.verts.new((0, -.0048, .1253))
        vs = [bm.verts.new((math.sin(math.pi * k / 5) * q, -.0033, .1253 + math.cos(math.pi * k / 5) * q)) for k in range(10) for q in (.0088 if k % 2 == 0 else .0037,)]
        for k in range(10):
            q = bm.faces.new((c, vs[k], vs[(k + 1) % 10]))
            q.normal_update()
            if q.normal.y > 0:
                q.normal_flip()
        link("p", bm, ne, False)
        for s in (-1, 1):
            for k in range(3):
                cx(lu, (.0036 - k * .0008, .0006, .0011), (s * .0123, -.0031, .1253 + (k - 1) * .0036), 0)
        for k in range(10):
            for w in (.1151, .1359):
                ball(lu, (-.01575 + k * .0035, -.003, w), (.0007,) * 3, seg=6)
        for k in range(1, 6):
            for s in (-1, 1):
                ball(lu, (s * .01575, -.003, .1151 + k * .00347), (.0007,) * 3, seg=6)
        move(desde(a), Matrix.Rotation(0 if f < 0 else math.pi, 4, "Z"))
    lathe(ou, [(.0022, .1376), (.001, .1384), (0, .14)], steps=8)
    junta("predio")
    salva("predio")


# ---------- papel ----------
def nota(v=100, nome=None):
    """Papel de duas faces com uma barriguinha leve."""
    clear()
    L, A, n = .075, .035, 14
    onda = lambda t, j: .0005 + .0016 * math.sin(math.pi * t) ** 2 + .0007 * math.sin(t * 7 + j) * t * (1 - t) * 4
    for lado, m in ((1, imagem("nota_frente", "nota_%d.png" % v, .7)), (-1, imagem("nota_verso", "nota_%d_verso.png" % v, .7))):
        bm = bmesh.new()
        uv = bm.loops.layers.uv.new()
        g = [[bm.verts.new((-L / 2 + L * i / n, y, onda(i / n, j) + lado * .00012)) for i in range(n + 1)] for j, y in enumerate((-A / 2, 0, A / 2))]
        for j in range(2):
            for i in range(n):
                q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)][::lado]
                f = bm.faces.new([g[b][a] for a, b in q])
                for l, (a, b) in zip(f.loops, q):
                    l[uv].uv = (a / n if lado > 0 else 1 - a / n, b / 2)
        link("p", bm, m)
    junta("nota")
    salva(nome or "nota_%d" % v)


def maco(v=100):
    """Maço com cinta: cada folha um tantinho torta."""
    clear()
    fr, ve = imagem("nota_frente", "nota_%d.png" % v, .7), imagem("nota_verso", "nota_%d_verso.png" % v, .7)
    p1, p2 = liso("papel", (.9, .88, .76), .8), liso("papel_b", (.62, .74, .56), .8)
    r = random.Random(4)
    n, H, b = 16, .0128, .0003
    for k in range(n):
        h = H / n
        cx((p1, p2)[k % 2], (.075 - r.random() * .0006, .035 - r.random() * .0005, h * .94), (r.uniform(-.0004, .0004), r.uniform(-.0003, .0003), b + h * (k + .5)), 0, (0, 0, r.uniform(-1.1, 1.1) * (0 < k < n - 1)))
    q = [(-.0375, -.0175), (.0375, -.0175), (.0375, .0175), (-.0375, .0175)]
    folha(fr, q, b + H + .0001, .075, .035)
    folha(ve, q, b - .0001, .075, .035, True)
    cor, ou = liso("cor", COR, .6), metal("ouro", OURO, .3)
    T = b + H
    perf = [(-.0182, b + .0004), (-.0182, T - .0004), (-.0172, T + .0005), (.0172, T + .0005), (.0182, T - .0004), (.0182, b + .0004), (.0172, 0), (-.0172, 0)]
    antes = tudo()
    malha(cor, [[(x, a, c) for a, c in perf] for x in (.0125, .0225)], True)
    reto(desde(antes))
    lathe(ou, [(.0042, T + .0004), (.0042, T + .001), (.0034, T + .0013), (0, T + .0013)], (.0175, 0, 0), steps=20)
    junta("maco")
    salva("maco")


def carta():
    clear()
    L, A, H = .062, .09, .0007
    p = redondo(L, A, .004)
    folha(imagem("frente", "carta_frente.png", .5), p, H, L, A)
    folha(imagem("verso", "carta_verso.png", .5), p, 0, L, A, True)
    malha(liso("papel", (.95, .92, .84), .8), [[(x, y, z) for x, y in p] for z in (0, H)], True)
    junta("carta")
    salva("carta")


# ---------- plaquinha, martelo e mesa ----------
def placa():
    """Plaquinha de dono fincada na casa: esmalte na cor do jogador, moldura de ouro e uma chave dos dois lados."""
    clear()
    cor, ou, md, br = liso("cor", COR, .18), metal("ouro", OURO, .28), liso("poste", (.3, .14, .07), .5), liso("creme", (.96, .92, .8), .35)
    lathe(ou, [(0, 0), (.0072, 0), (.0076, .0008), (.007, .0018), (.0032, .0026), (.002, .0036), (.002, .004)], steps=20)
    lathe(md, [(.0015, .0035), (.0013, .0195)], steps=10)

    def forma(k, y):
        pts = [(-.0135, .0), (.0135, .0), (.0135, .0125)] + [(.0135 * math.cos(math.radians(a)), .0125 + .0045 * math.sin(math.radians(a))) for a in range(15, 166, 15)] + [(-.0135, .0125)]
        return [(x * k, y, .0265 + (z - .0085) * k) for x, z in pts]
    antes = tudo()
    malha(ou, [forma(.93, -.0014), forma(1, -.001), forma(1, .001), forma(.93, .0014)], True, True)
    for s in (-1, 1):
        malha(cor, [forma(.9, s * .0013), forma(.9, s * .0019), forma(.86, s * .0021)], True, True)
    reto(desde(antes))
    for s in (-1, 1):
        f, X = s * .0024, lambda x: x * -s
        tube(br, [(X(-.0052) + math.cos(a) * .003, f, .0265 + math.sin(a) * .003) for a in [math.tau * k / 9 for k in range(10)]], .0009)
        cx(br, (.0104, .0015, .0017), (X(.003), f, .0265), .0004)
        for x, h in ((.0052, .003), (.0076, .0036)):
            cx(br, (.0015, .0014, h), (X(x), f, .0265 - h / 2), .0003)
        for x in (-.0104, .0104):
            ball(ou, (x, s * .0021, .0313), (.0008, .0005, .0008), seg=8)
    ball(ou, (0, 0, .0364), (.0016,) * 3, seg=10)
    junta("placa")
    salva("placa")


def martelo():
    """Martelo do leiloeiro ("martelo", com o eixo na ponta do cabo) deitado sobre a base de bater ("base_martelo")."""
    clear()
    md, m2, ou, fe = liso("jacaranda", (.27, .09, .05), .25), liso("jacaranda_claro", (.5, .22, .1), .28), metal("ouro", OURO, .25), liso("pano_verde", (.1, .3, .18), .95)
    lathe(fe, [(0, 0), (.04, 0), (.04, .002)], steps=48)
    lathe(md, [(.04, .0018), (.0425, .0025), (.0435, .005), (.0425, .0075), (.0385, .0088), (.0375, .011), (.0385, .0132), (.0395, .0155), (.0385, .018), (.036, .0192), (.031, .0194), (.030, .0188), (0, .0188)], steps=56)
    lathe(ou, [(.0379, .0095), (.0388, .0102), (.0388, .0118), (.0379, .0125)], steps=56)
    lathe(m2, [(.0295, .0187), (.0285, .0197), (0, .02)], steps=48)
    junta("base_martelo")
    antes = tudo()
    zc = .02 + .0208
    cab = [(0, -.036), (.0125, -.036), (.0165, -.0345), (.0195, -.031), (.0205, -.027), (.0195, -.0235), (.017, -.022), (.0165, -.02), (.0178, -.0185), (.0178, -.0165), (.0162, -.015), (.0172, -.009), (.0176, 0)]
    cab = cab + [(r, -y) for r, y in reversed(cab[:-1])]
    c = (0, 0, zc)
    lathe(md, cab, c, (0, 90, 0), steps=40)
    for s in (-1, 1):
        lathe(ou, [(.0162, -.0022), (.0184, -.0018), (.0188, 0), (.0184, .0018), (.0162, .0022)], (s * .0125, 0, zc), (0, 90, 0), steps=40)
        lathe(m2, [(.0126, 0), (.011, .0006), (0, .0008)], (s * .036, 0, zc), (0, s * 90, 0), steps=28)
    ca = [(.0068, .012), (.0092, .0165), (.0098, .02), (.008, .023), (.0055, .0255), (.0052, .034), (.0062, .058), (.0082, .088), (.0094, .112), (.0088, .13), (.0066, .139), (.0074, .143), (.0104, .148), (.0118, .1545), (.0104, .161), (.006, .1645), (0, .1655)]
    lathe(md, ca, c, (90, 0, 0), steps=28)
    lathe(ou, [(.0084, .0168), (.0106, .0176), (.0106, .0198), (.0084, .0206)], c, (90, 0, 0), steps=28)
    lathe(ou, [(.006, .1385), (.0082, .1392), (.0082, .1416), (.0066, .1424)], c, (90, 0, 0), steps=28)
    ang = math.asin((zc - .0121) / .1545)   # o cabo desce até encostar na mesa
    move(desde(antes), Matrix.Translation(c) @ Matrix.Rotation(ang, 4, "X") @ Matrix.Translation(Vector(c) * -1))
    junta("martelo", antes, (0, -.1545 * math.cos(ang), .0121))
    salva("martelo")


def hexagono(a, n=6, m=0):
    """Contorno de hexágono de cantos redondos; a = do centro ao meio do lado. Um lado fica na frente. m = pontos iguais no contorno."""
    c = max(.012, .085 - (.98 - a))
    d, pts = (a - c) / math.cos(math.pi / 6), []
    for k in range(6):
        g = math.radians(-60 + k * 60)
        for i in range(n + 1):
            q = g + math.radians(-30 + 60 * i / n)
            pts.append((math.cos(g) * d + math.cos(q) * c, math.sin(g) * d + math.sin(q) * c))
    if not m:
        return pts
    ac = [0]
    for p, q in zip(pts, pts[1:] + pts[:1]):
        ac.append(ac[-1] + math.dist(p, q))
    r, i = [], 0
    for k in range(m):
        s = ac[-1] * k / m
        while ac[i + 1] < s:
            i += 1
        t = (s - ac[i]) / (ac[i + 1] - ac[i])
        p, q = pts[i], pts[(i + 1) % len(pts)]
        r.append((p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t))
    return r


def mesa():
    """Mesa hexagonal para seis (0,98 m do centro ao meio do lado): calçada da praça no tampo, borda entalhada com um nicho de notas e uma
    plaquinha por lado, pé central torneado com seis garras, que saem na direção dos cantos.
    "lugar_0" a "lugar_5": as plaquinhas; a 0 fica na frente (+Z no Godot) e as outras seguem de 60 em 60 graus para +X."""
    clear()
    md, m2, la = mat("madeira", (.36, .15, .07)), mat("madeira_escura", (.2, .08, .04)), metal("latao", OURO, .3)
    R, T = .98, .76
    hx = lambda a, z: [(x, y, z) for x, y in hexagono(a)]
    folha(imagem("impresso_mesa", "mesa.png", .6), hexagono(.876), T - .001, 2.04, 2.04)
    malha(la, [hx(a, z) for a, z in ((.8735, T - .003), (.874, T - .0004), (.8755, T), (.879, T), (.8805, T - .0006))], True)
    # borda: anel fechado, com os nichos cavados
    perf = [(.88, T - .04), (.88, T - .002), (.882, T), (R - .014, T), (R - .006, T - .002), (R - .001, T - .008), (R, T - .016), (R - .002, T - .024), (R - .01, T - .03), (R - .018, T - .033), (R - .03, T - .04)]
    aro = malha(md, [hx(*p) for p in perf + perf[:1]], True)
    bm = bmesh.new()
    bm.from_mesh(aro.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(aro.data)
    bm.free()
    gira = lambda k: Matrix.Rotation(math.radians(k * 60), 4, "Z")
    antes = tudo()
    fe = mat("feltro_vinho", (.34, .05, .07))
    for k in range(6):
        c = caixa3(fe, (.34, .044, .05), (0, -.909, T - .015 + .025), .006, 2)
        c.data.transform(gira(k))
    f = junta("nichos", antes)
    b = aro.modifiers.new("b", "BOOLEAN")
    b.operation, b.object, b.solver, b.material_mode = "DIFFERENCE", f, "EXACT", "TRANSFER"
    bpy.context.view_layer.objects.active = aro
    bpy.ops.object.modifier_apply(modifier="b")
    bpy.data.objects.remove(f)
    for p in aro.data.polygons:
        p.use_smooth = True
    aro.data.set_sharp_from_angle(angle=math.radians(32))
    for k in range(6):   # filete de latão em volta do nicho
        a = tudo()
        q = redondo(.345, .049, .008, 3)
        malha(la, [[(x * e, -.909 + y * f, z) for x, y in q] for e, f, z in ((.985, .90, T - .001), (.988, .92, T + .0007), (1.0, 1.0, T + .0007), (1.005, 1.03, T - .001))], True)
        move(desde(a), gira(k))
    m = 54 * 4   # gomos entalhados embaixo da borda
    malha(md, [[(x * (1 - e * (i % 4 == 0) / r), y * (1 - e * (i % 4 == 0) / r), z) for i, (x, y) in enumerate(hexagono(r, 6, m))] for r, z, e in ((R - .018, T - .033, 0), (R - .01, T - .043, .007), (R - .012, T - .055, .009), (R - .03, T - .067, .004), (R - .048, T - .069, 0))], True)
    malha(la, [hx(a, z) for a, z in ((R - .048, T - .068), (R - .044, T - .072), (R - .048, T - .077))], True)
    malha(m2, [hx(a, z) for a, z in ((R - .048, T - .076), (R - .054, T - .08), (R - .088, T - .084), (.55, T - .09), (.3, T - .1))], True)
    lathe(md, [(.32, T - .095), (.325, T - .108), (.3, T - .122), (.235, T - .132), (.2, T - .148), (.165, T - .172), (.13, T - .2), (.118, T - .222), (.14, T - .234), (.146, T - .248), (.138, T - .26), (.112, T - .268)], steps=48)
    lathe(la, [(.111, T - .266), (.121, T - .271), (.123, T - .279), (.121, T - .287), (.111, T - .292)], steps=40)
    # balaústre bojudo com caneluras
    m = 24 * 4
    malha(md, [[(math.cos(math.tau * k / m) * (r - e * (k % 4 == 0)), math.sin(math.tau * k / m) * (r - e * (k % 4 == 0)), z) for k in range(m)] for r, z, e in ((.108, .47, 0), (.128, .45, .006), (.15, .415, .011), (.158, .375, .013), (.148, .33, .011), (.122, .29, .007), (.106, .265, 0))], True)
    lathe(la, [(.105, .267), (.116, .262), (.118, .254), (.116, .246), (.105, .241)], steps=40)
    lathe(md, [(.106, .243), (.13, .236), (.142, .224), (.142, .205), (.158, .196), (.165, .18), (.165, .1), (.155, .088), (.12, .082), (.085, .066), (.04, .052), (0, .048)], steps=48)
    ball(la, (0, 0, .046), (.04, .04, .022), seg=16)
    eixo = [(.13, .15, .034, .05), (.2, .158, .033, .048), (.28, .146, .031, .042), (.36, .112, .029, .036), (.43, .076, .028, .031), (.495, .053, .029, .028), (.55, .047, .03, .026), (.585, .046, .026, .02)]
    for g in range(6):   # garras: (distância, altura, meia largura, meia espessura)
        a = tudo()
        malha(md, [[(math.cos(q) * w * (1 - .12 * abs(math.cos(2 * q)) ** 3), -d - math.sin(q) * h * .35, z + math.sin(q) * h) for q in [math.tau * k / 14 for k in range(14)]] for d, z, w, h in eixo], True, True)
        ball(la, (0, -.548, .03), (.036, .05, .03), seg=12)      # ponteira de latão
        ball(la, (0, -.548, .0075), (.026, .032, .0075), seg=8)
        for s in (-1, 1):   # voluta onde a garra nasce
            lathe(la, [(.024, 0), (.024, .004), (.016, .007), (.013, .004), (.008, .008), (0, .01)], (s * .031, -.185, .172), (0, s * 90, 0), steps=12)
        ball(la, (0, -.1665, .142 + .002), (.013, .006, .013), seg=10)
        move(desde(a), Matrix.Rotation(math.radians(30 + g * 60), 4, "Z"))
    for x, y in hexagono(R - .056, 6, 36):   # tachas de latão
        ball(la, (x, y, T - .083), (.006, .006, .005), seg=6)
    junta("mesa")
    cor = liso("cor", COR, .2)
    for k in range(6):   # plaquinha esmaltada de cada lugar
        antes = tudo()
        y = -.9525
        malha(la, [[(x, y + w, z) for x, w in redondo(L, A, .006, 4)] for L, A, z in ((.128, .023, T - .001), (.128, .023, T + .001), (.126, .021, T + .0018), (.120, .015, T + .0018), (.119, .014, T + .001))], True)
        malha(cor, [[(x, y + w, z) for x, w in redondo(L, A, .005, 4)] for L, A, z in ((.1195, .0145, T + .0002), (.1185, .0135, T + .0014), (.112, .0085, T + .0019))], True, True)
        for s in (-1, 1):
            ball(la, (s * .071, y, T + .0004), (.0032, .0032, .0016), seg=8)
        move(desde(antes), gira(k))
        junta("lugar_%d" % k, antes)
    salva("mesa")


if __name__ == "__main__":
    fila = {"tabuleiro": tabuleiro, "andar": andar, "telhado": telhado, "predio": predio, "dado": dado, "nota": lambda: nota(100, "nota"), "maco": maco, "carta": carta, "placa": placa, "martelo": martelo, "mesa": mesa}
    fila.update({"peao_" + k: (lambda k=k: peao(k)) for k in PEOES})
    fila.update({"nota_%d" % v: (lambda v=v: nota(v)) for v in (5, 10, 50, 100, 500)})
    for nome in (sys.argv[sys.argv.index("--") + 1].split(",") if "--" in sys.argv else fila):
        fila[nome]()
