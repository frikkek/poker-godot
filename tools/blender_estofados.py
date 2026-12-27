"""Sofá, poltrona, caça-níquel e dado (Blender sem janela):
  "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_estofados.py -- [sofa poltrona cadeira caca_niquel dado cama_elastica]
Saída: poker/assets/models/<nome>.glb. Modelos próprios, feitos por código. Frente dos estofados = -Y; do caça-níquel = +Y.
"""
import math
import os
import sys
import bpy
import bmesh
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_cabecas as C
from blender_cabecas import lathe, mat, ball, tube, ring, blob, join, clear, link, numero

OUT = C.OUT
GOLD = (1, 0.76, 0.25)
LATAO, MADEIRA = (0.95, 0.83, 0.57), (0.36, 0.18, 0.09)


def save(name, objs=None):
    objs = objs or [o for o in bpy.context.scene.objects if o.type == "MESH" and o.parent is None]
    join(name, list(objs))
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", export_apply=True, export_yup=True)
    print("ok", name, sum(len(o.data.polygons) for o in bpy.context.scene.objects if o.type == "MESH"), "faces")


def malha(m, linhas, fecha_u=False, tampas=False):
    """Superfície a partir de linhas de pontos (todas do mesmo tamanho)."""
    bm = bmesh.new()
    vs = [[bm.verts.new(p) for p in l] for l in linhas]
    n = len(linhas[0])
    for a, b in zip(vs, vs[1:]):
        for i in range(n if fecha_u else n - 1):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], b[j], b[i]))
    if tampas:
        bm.faces.new(vs[0][::-1])
        bm.faces.new(vs[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return link("p", bm, m)


def caixa(m, size, c, bevel=0.01, seg=3, rot=(0, 0, 0)):
    from mathutils import Euler
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1, matrix=Matrix.Diagonal((*size, 1)))
    if bevel:
        bmesh.ops.bevel(bm, geom=bm.edges[:] + bm.verts[:], offset=min(bevel, min(size) * 0.45), segments=seg, affect="EDGES", profile=0.5)
    bm.transform(Matrix.Translation(c) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4())
    return link("p", bm, m, False)


def almofada(m, vivo, size, c, fofo=0.03, n=5.0):
    """Almofada estufada, com o vivo (cordãozinho) na costura."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=2)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=13, use_grid_fill=True)
    sx, sy, sz = (s / 2 for s in size)
    for v in bm.verts:
        x, y, z = v.co
        k = (abs(x) ** n + abs(y) ** n + abs(z) ** 2.6) ** (-1 / n)
        x, y, z = x * k, y * k, z * k
        puff = max(0.0, (1 - x * x) * (1 - y * y))
        v.co = (x * sx, y * sy, z * sz + (1 if z > 0 else -0.3) * fofo * puff ** 0.6 * abs(z) ** 0.5)
    bm.transform(Matrix.Translation(c))
    link("p", bm, m)
    pts = []
    for i in range(49):
        a = i / 48 * 2 * math.pi
        ca, sa = math.cos(a), math.sin(a)
        k = (abs(ca) ** n + abs(sa) ** n) ** (-1 / n)
        pts.append((c[0] + ca * k * (sx + 0.002), c[1] + sa * k * (sy + 0.002), c[2]))
    tube(vivo, pts, 0.006)


def encosto(m, bot, L, z0, topo, y0, esp, casas, curva=0.05, abraca=0.0, reto=True):
    """Encosto capitonê: gomos em losango, botões no fundo, rolo em cima. y0 = frente do encosto, na altura do assento."""
    nx, nf = casas * 14, 34
    filas = 2.0
    linhas, botoes = [], []

    def ponto(u, s):   # u -1..1; s 0..1 na frente, 1..2 rolo, 2..3 costas
        zt = topo + curva * (math.cos(u * math.pi / 2) - 0.35)
        x, inclina = u * L / 2, 0.09
        fr = -abraca * abs(u) ** 2.2
        r = esp * 0.62
        zc = zt - r
        if s <= 1:
            z = z0 + (zc - z0) * s
            p, q = u * casas / 2 + s * filas / 2, u * casas / 2 - s * filas / 2
            g = (abs(math.sin(math.pi * p)) * abs(math.sin(math.pi * q))) ** 0.42
            fim = min(1, (1 - abs(u)) * 9) * min(1, s * 6) * min(1, (1 - s) * 5 + 0.25)
            y = y0 + inclina * s - 0.055 * g * fim - 0.01
        elif s <= 2:
            a = math.pi * (s - 1) * 1.08
            y, z = y0 + inclina - 0.01 + r - math.cos(a) * r, zc + math.sin(a) * r
        else:
            t = s - 2
            y, z = y0 + inclina * (1 if reto else 1 - t) - 0.01 + 2 * r * (1 - 0.12 * t), zc + (z0 - zc) * t
        return (x, y + fr, z)
    ss = [i / nf for i in range(nf + 1)] + [1 + (i + 1) / 14 for i in range(14)] + [2.33, 2.66, 3.0]
    for i in range(nx + 1):
        u = -1 + 2 * i / nx
        linhas.append([ponto(u, s) for s in ss])
    malha(m, linhas)
    for lado in (linhas[0], linhas[-1]):   # laterais fechadas
        if reto:
            malha(m, [lado, [(p[0], y0 + 0.1, z0 + (topo - z0) * 0.5) for p in lado]])
        else:   # encosto fino e inclinado: cada altura fecha com a de trás
            meio = [(p[0], y0 + 0.09 * max(0.0, min(1.0, (p[2] - z0) / (topo - z0))) - abraca + esp * 0.6, p[2]) for p in lado]
            malha(m, [lado, meio])
    for a in range(-casas * 2, casas * 2 + 1):   # botões nos cruzamentos das costuras
        for b in range(-4, 5):
            u, s = (a + b) / casas, (a - b) / filas
            if abs(u) < 0.95 and 0.1 < s < 0.98:
                x, y, z = ponto(u, s)
                ball(bot, (x, y - 0.004, z), (0.013, 0.008, 0.013), seg=10)


def braco(m, tacha, lado, x, y0, y1, z0, alto, r):
    """Braço enrolado: perfil que sobe e vira um rolo para fora; frente com disco e tachinhas."""
    perfil = [(-0.075, z0), (-0.08, alto - r * 1.3)]
    for i in range(23):
        a = math.radians(195 - i * 13.2)
        perfil.append((0.035 + math.cos(a) * r, alto + math.sin(a) * r * 0.95))
    perfil += [(0.06, alto - r * 1.25), (0.07, z0)]
    linhas = []
    n = 14
    for i in range(n + 1):
        t = i / n
        k = 1 - 0.10 * max(0, 1 - t * 6) ** 2 - 0.10 * max(0, 1 - (1 - t) * 6) ** 2   # pontas arredondadas
        cx, cz = 0.0, (z0 + alto) / 2
        linhas.append([(x + lado * (cx + (px - cx) * k), y0 + (y1 - y0) * t, cz + (pz - cz) * k) for px, pz in perfil])
    malha(m, linhas, True, True)
    cx = x + lado * 0.035
    lathe(m, [(0, 0.02), (r * 0.5, 0.017), (r * 0.72, 0.004), (r * 0.76, -0.01)], (cx, y0 - 0.002, alto), (90, 0, 0), steps=28)
    for i in range(16):
        a = i / 16 * 2 * math.pi
        ball(tacha, (cx + math.cos(a) * r * 0.82, y0 - 0.004, alto + math.sin(a) * r * 0.8), 0.0075, seg=8)
    for i in range(5):
        for s in (-1, 1):
            ball(tacha, (x + lado * (0.055 * s - 0.003), y0 - 0.003, z0 + 0.03 + i * (alto - r - z0 - 0.04) / 5), 0.0075, seg=8)


def pe(m, latao, x, y, h=0.13):
    lathe(m, [(0, h + 0.02), (0.042, h + 0.02), (0.045, h - 0.01), (0.03, h - 0.03), (0.036, h * 0.55), (0.024, 0.03), (0.0, 0.03)], (x, y, 0), steps=20)
    lathe(latao, [(0.0, 0.034), (0.026, 0.034), (0.029, 0.02), (0.022, 0.0), (0, 0)], (x, y, 0), steps=20)


def estofado(name, tecido, cor, L, lugares, casas, topo, curva, abraca):
    clear()
    t = mat(tecido, cor)
    v = mat(tecido + "_vivo", tuple(c * 0.62 for c in cor))
    lt, md = mat("latao", LATAO), mat("madeira", MADEIRA)
    P = 0.84
    caixa(t, (L + 0.06, P - 0.06, 0.19), (0, 0.0, 0.235), 0.045, 5)
    caixa(md, (L + 0.09, P - 0.02, 0.05), (0, 0.0, 0.145), 0.018, 3)
    n = int(L / 0.05)
    for i in range(n + 1):   # tachinhas na barra da frente
        ball(lt, (-L / 2 + L * i / n, -P / 2 + 0.024, 0.178), 0.0075, seg=8)
    w = L / lugares
    for k in range(lugares):
        almofada(t, v, (w - 0.008, 0.66, 0.15), (-L / 2 + w * (k + 0.5), -0.075, 0.405), 0.045)
    encosto(t, lt, L + 0.06, 0.3, topo, 0.235, 0.15, casas, curva, abraca)
    for s in (-1, 1):
        braco(t, lt, s, s * (L / 2 + 0.075), -P / 2 + 0.01, P / 2 - 0.02, 0.16, 0.62, 0.105)
        for y in (-1, 1):
            pe(md, lt, s * (L / 2 + 0.01), y * (P / 2 - 0.07))
    save(name)


def caca_niquel():
    clear()
    red, g, dk = mat("carro_vermelho", (0.78, 0.05, 0.1)), mat("ouro", GOLD), mat("escuro", (0.07, 0.05, 0.09))
    cr, creme = mat("cromado", (0.93, 0.93, 0.97)), mat("creme", (1, 0.94, 0.78))
    luz, neon = mat("luz", (1, 0.9, 0.5)), mat("neon", (1, 0.25, 0.55))
    # corpo: perfil de lado (y, z) com barriga, mesa de botões e testa que avança
    base = [(-0.3, 0.05), (0.24, 0.05), (0.25, 0.1), (0.2, 0.16), (0.24, 0.4), (0.33, 0.58), (0.385, 0.66), (0.385, 0.71), (0.27, 0.83), (0.2, 0.87),
            (0.2, 1.36), (0.29, 1.42), (0.33, 1.48), (0.33, 1.66), (0.27, 1.73), (-0.2, 1.75), (-0.3, 1.66)]
    p = base
    for _ in range(2):
        q = []
        for a, b in zip(p, p[1:] + p[:1]):
            q += [(a[0] * .75 + b[0] * .25, a[1] * .75 + b[1] * .25), (a[0] * .25 + b[0] * .75, a[1] * .25 + b[1] * .75)]
        p = q
    malha(red, [[(x, y, z) for y, z in p] for x in (-0.3, 0.3)], True, True)
    for s in (-1, 1):   # laterais mais altas que o miolo, com friso dourado
        cy, cz = 0.0, 0.9
        f = lambda k, x: [(x * s, cy + (y - cy) * k, cz + (z - cz) * k) for y, z in p]
        malha(red, [f(1.0, 0.298), f(1.035, 0.305), f(1.05, 0.32), f(1.05, 0.345), f(1.035, 0.36), f(1.0, 0.367)], True, True)
        tube(g, f(1.053, 0.3325) + [f(1.053, 0.3325)[0]], 0.011)
        blob("p", g, [((s * 0.372, -0.02, 1.12), (0.008, 0.1, 0.1))], voxel=0.006, it=1)
        lathe(red, [(0, 0.012), (0.07, 0.012), (0.075, 0)], (s * 0.372, -0.02, 1.12), (0, 90 * s, 0), steps=5)
    caixa(dk, (0.76, 0.6, 0.06), (0, -0.02, 0.03), 0.02)
    # visor: moldura cromada, vidro de fundo escuro, três janelas
    caixa(dk, (0.58, 0.012, 0.42), (0, 0.206, 1.12), 0.0)
    for z in (0.905, 1.335):
        caixa(cr, (0.6, 0.13, 0.045), (0, 0.26, z), 0.018, 4)
    for x in (-0.2775, -0.0875, 0.0875, 0.2775):
        caixa(cr, (0.022 if abs(x) < 0.2 else 0.04, 0.12, 0.42), (x, 0.262, 1.12), 0.008, 3)
    for s in (-1, 1):   # setas da linha premiada
        lathe(mat("seta", (1, 0.15, 0.12)), [(0.026, 0), (0, 0.045)], (s * 0.268, 0.327, 1.12), (0, -90 * s, 0), steps=3)
    for x in [-0.27 + i * 0.054 for i in range(11)]:
        for z in (0.905, 1.335):
            ball(luz, (x, 0.328, z), 0.0125, seg=10)
    # mesa de botões inclinada
    for k, c in enumerate(((0.95, 0.12, 0.12), (1, 0.75, 0.1), (0.15, 0.75, 0.35), (0.2, 0.5, 1))):
        x = -0.21 + k * 0.1
        lathe(cr, [(0.036, -0.004), (0.036, 0.006), (0.028, 0.01)], (x, 0.327, 0.772), (-44, 0, 0), steps=24)
        lathe(mat("botao%d" % k, c), [(0.028, 0.0), (0.028, 0.012), (0.022, 0.02), (0, 0.022)], (x, 0.327, 0.772), (-44, 0, 0), steps=24)
    caixa(cr, (0.1, 0.05, 0.075), (0.225, 0.325, 0.785), 0.012, 3, (-44, 0, 0))   # moedeiro
    caixa(dk, (0.006, 0.052, 0.045), (0.225, 0.328, 0.788), 0, 1, (-44, 0, 0))
    # testa: painel aceso com o nome
    caixa(g, (0.58, 0.04, 0.2), (0, 0.325, 1.565), 0.02, 4)
    caixa(creme, (0.54, 0.02, 0.16), (0, 0.342, 1.565), 0.012, 3)
    numero("BICHO DA SORTE", mat("letra", (0.8, 0.04, 0.12)), 0.064, (0, 0.353, 1.565))
    # barriga: painel com ferradura e moedas
    caixa(g, (0.5, 0.03, 0.31), (0, 0.232, 0.37), 0.016, 3, (-13, 0, 0))
    caixa(mat("painel_roxo", (0.28, 0.1, 0.42)), (0.46, 0.03, 0.27), (0, 0.238, 0.37), 0.012, 3, (-13, 0, 0))
    pts = [(math.sin(a) * 0.07, 0.262 + math.cos(a) * 0.012, 0.395 - math.cos(a) * -0.075) for a in [math.radians(-150 + i * 15) for i in range(21)]]
    tube(g, pts, 0.017)
    for s in (-1, 1):
        for i, (dx, dz) in enumerate(((0.15, 0.30), (0.185, 0.42), (0.13, 0.46))):
            lathe(g, [(0, 0.008), (0.022, 0.008), (0.024, 0.012), (0.028, 0.012), (0.03, 0.0)], (dx * s, 0.225 + (dz - 0.3) * 0.22 + 0.012, dz), (-103, 0, 0), steps=20)
    # bandeja de moedas
    malha(cr, [[(math.cos(a) * r, 0.27 + math.sin(a) * r * 0.55, z) for a in [math.pi * i / 24 for i in range(25)]] for r, z in ((0.0, 0.135), (0.2, 0.135), (0.235, 0.15), (0.25, 0.21), (0.262, 0.212), (0.258, 0.2), (0.245, 0.14), (0.21, 0.12), (0, 0.12))])
    import random
    random.seed(7)
    for k in range(15):
        lathe(g, [(0, 0.006), (0.026, 0.006), (0.028, 0.003), (0.026, 0), (0, 0)], (random.uniform(-0.16, 0.16), random.uniform(0.28, 0.35), 0.14 + random.uniform(0, 0.035)), (random.uniform(-35, 35), random.uniform(-35, 35), 0), steps=16)
    # porquinho-cofre dourado em cima de uma pilha de moedas
    for k in range(4):
        lathe(g, [(0, 0.022), (0.17 - k * 0.012, 0.022), (0.18 - k * 0.012, 0.016), (0.18 - k * 0.012, 0.006), (0.17 - k * 0.012, 0)], (0.006 * (-1) ** k, 0.02, 1.745 + k * 0.023), steps=32)
    pk = mat("rosa_porco", (1, 0.5, 0.62))
    blob("p", pk, [((0, 0.0, 1.95), (0.135, 0.15, 0.115)), ((0, 0.13, 1.965), (0.095, 0.085, 0.09)), ((0, 0.215, 1.95), (0.048, 0.03, 0.038))]
         + [((s * 0.065, y, 1.855), (0.035, 0.035, 0.045)) for s in (-1, 1) for y in (-0.07, 0.09)], voxel=0.01, it=5)
    for s in (-1, 1):
        lathe(pk, [(0, 0.075), (0.022, 0.045), (0.035, 0), (0, 0.0)], (s * 0.06, 0.12, 2.03), (15, s * 28, 0), steps=16)
        ball(mat("olho", (1, 1, 1)), (s * 0.042, 0.198, 1.995), (0.021, 0.014, 0.025))
        ball(dk, (s * 0.04, 0.2105, 1.995), (0.010, 0.006, 0.013))
        ball(mat("focinho", (0.75, 0.22, 0.36)), (s * 0.017, 0.243, 1.95), (0.008, 0.006, 0.013))
    caixa(dk, (0.012, 0.07, 0.01), (0, -0.01, 2.063), 0.003)
    lathe(g, [(0, 0.008), (0.04, 0.008), (0.042, 0.004), (0.04, 0), (0, 0)], (0.004, -0.01, 2.09), (0, 90, 0), steps=24)
    lathe(cr, [(0.0, 0.05), (0.05, 0.045), (0.06, 0.0), (0, 0)], (0.365, 0, 1.0), (0, 90, 0), steps=24)
    body = list(bpy.context.scene.objects)
    lev = [lathe(cr, [(0, 0), (0.017, 0), (0.012, 0.18), (0.014, 0.36), (0, 0.36)]), lathe(cr, [(0.03, -0.03), (0.036, 0), (0.03, 0.03), (0, 0.035)]),
           ball(mat("bola_vermelha", (0.95, 0.06, 0.08)), (0, 0, 0.4), 0.055)]
    join("Alavanca", lev).location = (0.44, 0.0, 1.0)
    save("caca_niquel", body)


def dado():
    """Dado de cassino: acrílico vermelho, cantos lapidados e pintas brancas escavadas de verdade."""
    clear()
    H = 0.17
    corpo = mat("acrilico", (0.86, 0.03, 0.07))
    pinta = mat("pinta", (0.98, 0.97, 0.93))
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=H * 2)
    bmesh.ops.bevel(bm, geom=bm.edges[:] + bm.verts[:], offset=0.034, segments=7, profile=0.62, affect="EDGES")
    d = link("dado", bm, corpo)
    P = {1: [(0, 0)], 2: [(-1, -1), (1, 1)], 3: [(-1, -1), (0, 0), (1, 1)], 4: [(-1, -1), (1, 1), (-1, 1), (1, -1)],
         5: [(-1, -1), (1, 1), (-1, 1), (1, -1), (0, 0)], 6: [(-1, -1), (1, 1), (-1, 1), (1, -1), (-1, 0), (1, 0)]}
    b2 = bmesh.new()
    for n, ax, s in ((1, 2, 1), (6, 2, -1), (2, 1, 1), (5, 1, -1), (3, 0, 1), (4, 0, -1)):
        for u, v in P[n]:
            c = [0, 0, 0]
            o = [i for i in range(3) if i != ax]
            raio = 0.052 if n == 1 else 0.038
            fundo = 0.018
            R = (raio * raio + fundo * fundo) / (2 * fundo)
            c[ax], c[o[0]], c[o[1]] = (H - fundo + R) * s, u * 0.083, v * 0.083
            bmesh.ops.create_uvsphere(b2, u_segments=48, v_segments=40, radius=R, matrix=Matrix.Translation(c) @ (Matrix.Rotation(math.pi / 2, 4, "Y") if ax == 0 else Matrix.Rotation(math.pi / 2, 4, "X") if ax == 1 else Matrix()))
    f = link("furos", b2, pinta)
    d.data.materials.append(pinta)
    md = d.modifiers.new("b", "BOOLEAN")
    md.operation, md.object, md.solver = "DIFFERENCE", f, "EXACT"
    md.use_self = True
    if hasattr(md, "material_mode"):
        md.material_mode = "TRANSFER"
    bpy.context.view_layer.objects.active = d
    bpy.ops.object.modifier_apply(modifier="b")
    bpy.data.objects.remove(f)
    try:
        d.select_set(True)
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(28))
    except Exception as e:
        print("suave:", e)
    save("dado", [d])


def cama_elastica():
    """Pula-pula: lona azul com estrela, molas à mostra, proteção em gomos coloridos, pés em W e escadinha. A lona é outra peça (afunda no pulo)."""
    clear()
    cores = [mat("gomo_vermelho", (0.95, 0.16, 0.2)), mat("gomo_amarelo", (1, 0.78, 0.1)), mat("gomo_azul", (0.08, 0.45, 0.95)), mat("gomo_verde", (0.2, 0.75, 0.3))]
    aco = mat("cromado", (0.9, 0.9, 0.94))
    ring(aco, (0, 0, 0.3), 1.06, 0.022, (0, 0, 0))
    ring(aco, (0, 0, 0.312), 0.84, 0.007, (0, 0, 0))
    n = 40
    for i in range(n):   # molas de espiral
        a = 2 * math.pi * i / n
        pts = []
        for k in range(41):
            t = k / 40
            r = 0.85 + 0.19 * t
            h = 0.011 * min(1, t * 6, (1 - t) * 6)
            f = t * 7 * 2 * math.pi
            pts.append((math.cos(a) * r - math.sin(a) * math.cos(f) * h, math.sin(a) * r + math.cos(a) * math.cos(f) * h, 0.308 + math.sin(f) * h))
        tan = Vector((math.cos(a), math.sin(a), 0))
        lin = []
        for k, q in enumerate(pts):
            d = (Vector(pts[min(k + 1, 40)]) - Vector(pts[max(k - 1, 0)])).normalized()
            u = d.cross(tan).normalized() if d.cross(tan).length > 1e-4 else Vector((0, 0, 1))
            v = d.cross(u)
            lin.append([tuple(Vector(q) + (u * math.cos(w) + v * math.sin(w)) * 0.004) for w in (0, 2.094, 4.189)])
        malha(aco, lin, True)
    for i in range(16):   # proteção: 16 gomos estufados por cima do aro
        a0, a1 = 2 * math.pi * i / 16, 2 * math.pi * (i + 1) / 16
        linhas = []
        for j in range(11):
            t = j / 10
            a = a0 + (a1 - a0) * t
            k = 1 - 0.34 * abs(2 * t - 1) ** 7
            l = []
            for q in range(20):
                f = 2 * math.pi * q / 20
                r, z = 1.045 + math.cos(f) * 0.1 * k, 0.335 + math.sin(f) * (0.052 if math.sin(f) > 0 else 0.035) * k
                l.append((math.cos(a) * r, math.sin(a) * r, z))
            linhas.append(l)
        malha(cores[i % 4], linhas, True, True)
    for i in range(4):   # pés em W
        a = math.pi / 4 + i * math.pi / 2
        pts = []
        for d, z in ((-0.26, 0.3), (-0.25, 0.12), (-0.2, 0.035), (-0.1, 0.022), (0.1, 0.022), (0.2, 0.035), (0.25, 0.12), (0.26, 0.3)):
            pts.append((math.cos(a + d) * 1.07, math.sin(a + d) * 1.07, z))
        tube(aco, pts, 0.02)
        for d in (-0.13, 0.13):
            ball(mat("borracha", (0.08, 0.08, 0.1)), (math.cos(a + d) * 1.07, math.sin(a + d) * 1.07, 0.018), (0.045, 0.045, 0.018), seg=12)
    for s in (-1, 1):   # escadinha
        tube(aco, [(s * 0.17, -1.1, 0.35), (s * 0.18, -1.2, 0.33), (s * 0.19, -1.32, 0.02)], 0.015)
    for z, y in ((0.12, -1.283), (0.23, -1.24)):
        caixa(cores[1], (0.36, 0.08, 0.022), (0, y, z), 0.008)
    base = list(bpy.context.scene.objects)
    lona = mat("lona", (0.05, 0.09, 0.2))
    partes = [malha(lona, [[(math.cos(2 * math.pi * k / 64) * r, math.sin(2 * math.pi * k / 64) * r, z) for k in range(64)] for r, z in [(0.0005, 0.0)] + [(0.84 * i / 12, 0.0) for i in range(1, 13)] + [(0.84, -0.006), (0.0005, -0.006)]], True)]
    ouro = mat("gomo_amarelo", (1, 0.78, 0.1))
    est = [(math.sin(math.pi * k / 5) * (0.42 if k % 2 == 0 else 0.18), math.cos(math.pi * k / 5) * (0.42 if k % 2 == 0 else 0.18)) for k in range(10)]
    partes.append(malha(ouro, [[(x * f, y * f, 0.0025) for x, y in est] for f in (0.001, 1.0)], True))
    for r0, r1 in ((0.52, 0.545), (0.76, 0.8)):
        partes.append(malha(ouro if r0 < 0.6 else mat("gomo_vermelho", (0.95, 0.16, 0.2)), [[(math.cos(2 * math.pi * k / 64) * r, math.sin(2 * math.pi * k / 64) * r, 0.0025) for k in range(64)] for r in (r0, r1)], True))
    for o in partes[1:]:   # viradas para cima
        if o.data.polygons[0].normal.z < 0:
            o.data.flip_normals()
    join("Lona", partes).location = (0, 0, 0.312)
    save("cama_elastica", base)


def grosso(m, pts, raios, lados=14):
    """Peça de madeira curva que engrossa e afina ao longo dos pontos."""
    P = [Vector(p) for p in pts]
    linhas = []
    for i, p in enumerate(P):
        d = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
        x = d.cross(Vector((0, 1, 0.01))).normalized()
        y = d.cross(x)
        r = raios[i] if isinstance(raios[i], tuple) else (raios[i],) * 2
        linhas.append([tuple(p + x * math.cos(a) * r[0] + y * math.sin(a) * r[1]) for a in [2 * math.pi * k / lados for k in range(lados)]])
    return malha(m, linhas, True, True)


def suave(pts, n=8):
    """Curva macia (Catmull-Rom) passando pelos pontos."""
    P = [Vector(p) for p in pts]
    P = [P[0] * 2 - P[1]] + P + [P[-1] * 2 - P[-2]]
    out = []
    for i in range(1, len(P) - 2):
        a, b, c, d = P[i - 1:i + 3]
        for k in range(n):
            t = k / n
            out.append((b * 2 + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * t * t + (b * 3 - a - c * 3 + d) * t ** 3) * 0.5)
    return out + [P[-2]]


def cadeira():
    """Cadeira das mesas de jogo: assento fofo com vivo, encosto capitonê abraçado por moldura de madeira entalhada, pés de cabriolé."""
    clear()
    t, v = mat("veludo", (0.52, 0.09, 0.15)), mat("veludo_vivo", (0.32, 0.055, 0.09))
    lt, md = mat("latao", LATAO), mat("madeira", MADEIRA)
    # aro do assento, curvo na frente
    L, F, T = 0.25, -0.245, 0.215   # meia largura, frente, trás
    aro = [(-L * 0.86, T), (-L * 0.98, 0.0), (-L, F + 0.09), (-L * 0.9, F + 0.02), (-L * 0.45, F - 0.012), (0, F - 0.02)]
    aro = suave([(x, y, 0) for x, y in aro], 6)
    aro = aro + [Vector((-p.x, p.y, 0)) for p in reversed(aro[:-1])]
    linhas = []
    for z, k in ((0.352, 0.95), (0.35, 1.0), (0.362, 1.02), (0.372, 1.0), (0.405, 1.0), (0.418, 1.03), (0.43, 1.03), (0.438, 0.97)):
        linhas.append([(p.x * k, p.y * k, z) for p in aro])
    malha(md, linhas, True, True)
    for i, p in enumerate(aro[3:-3]):   # tachinhas em volta
        if i % 2 == 0:
            ball(lt, (p.x * 1.035, p.y * 1.035, 0.424), 0.0062, seg=8)
    almofada(t, v, (0.485, 0.455, 0.12), (0, -0.018, 0.472), 0.03, 4.0)
    # encosto: largo em cima, com moldura que sobe em voluta e uma concha no topo
    encosto(t, lt, 0.43, 0.47, 1.02, 0.17, 0.05, 3, 0.07, 0.02, False)
    meia = [(-0.2, 0.205, 0.4), (-0.205, 0.213, 0.52), (-0.222, 0.232, 0.7), (-0.236, 0.255, 0.87), (-0.225, 0.272, 0.97), (-0.165, 0.29, 1.035), (-0.08, 0.3, 1.062), (0, 0.303, 1.07)]
    meia = suave(meia, 7)
    n = len(meia)
    raio = [(0.021 + 0.005 * math.sin(math.pi * i / (n - 1)) ** 2, 0.03) for i in range(n)]
    grosso(md, meia + [Vector((-p.x, p.y, p.z)) for p in reversed(meia[:-1])], raio + raio[-2::-1])
    for s in (-1, 1):   # volutas nos ombros e friso de latão
        lathe(md, [(0, 0.03), (0.018, 0.028), (0.034, 0.018), (0.036, 0.0), (0.034, -0.018), (0, -0.03)], (s * 0.226, 0.268, 0.985), (90, 0, 0), steps=24)
        lathe(lt, [(0, 0.036), (0.009, 0.034), (0.013, 0.027), (0, 0.026)], (s * 0.226, 0.268, 0.985), (90, 0, 0), steps=16)
        lathe(lt, [(0, 0.036), (0.009, 0.034), (0.013, 0.027), (0, 0.026)], (s * 0.226, 0.268, 0.985), (-90, 0, 0), steps=16)
    for k in range(-3, 4):   # concha entalhada
        a = k * 0.36
        grosso(md, [(math.sin(a) * 0.012, 0.283, 1.062 + math.cos(a) * 0.008), (math.sin(a) * 0.05, 0.281, 1.066 + math.cos(a) * 0.034), (math.sin(a) * 0.07, 0.288, 1.066 + math.cos(a) * 0.05)], [0.007, 0.0135, 0.008], 10)
    ball(lt, (0, 0.272, 1.068), (0.017, 0.012, 0.017), seg=16)
    # pés: os da frente em cabriolé, os de trás abertos para trás
    for s in (-1, 1):
        f = suave([(s * 0.2, -0.195, 0.4), (s * 0.222, -0.222, 0.33), (s * 0.222, -0.225, 0.26), (s * 0.198, -0.198, 0.14), (s * 0.196, -0.196, 0.06), (s * 0.21, -0.212, 0.022)], 6)
        rs = [0.034, 0.037, 0.03, 0.0195, 0.0165, 0.021]
        grosso(md, f, [rs[min(int(i / 6), 5)] + (rs[min(int(i / 6) + 1, 5)] - rs[min(int(i / 6), 5)]) * (i % 6) / 6 for i in range(len(f))])
        ball(lt, (s * 0.212, -0.215, 0.02), (0.026, 0.026, 0.02), seg=14)
        tr = suave([(s * 0.198, 0.2, 0.42), (s * 0.196, 0.205, 0.28), (s * 0.198, 0.225, 0.14), (s * 0.206, 0.262, 0.02)], 6)
        grosso(md, tr, [0.027 - 0.009 * i / (len(tr) - 1) for i in range(len(tr))])
        lathe(lt, [(0, 0.05), (0.02, 0.05), (0.022, 0.0), (0, 0.0)], (s * 0.206, 0.26, 0), steps=14)
        grosso(md, suave([(s * 0.198, -0.19, 0.15), (s * 0.186, 0.0, 0.168), (s * 0.197, 0.222, 0.15)], 6), [0.011] * 13)
    grosso(md, suave([(-0.187, 0.0, 0.168), (0, 0.0, 0.178), (0.187, 0.0, 0.168)], 6), [0.011 + 0.006 * math.sin(math.pi * i / 12) for i in range(13)])
    save("cadeira")


def main():
    if __name__ != "__main__":   # importado por outro gerador
        return
    q = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["sofa", "poltrona", "cadeira", "caca_niquel", "dado", "cama_elastica"]
    if "sofa" in q:
        estofado("sofa", "veludo", (0.52, 0.09, 0.15), 1.92, 3, 9, 0.93, 0.09, 0.0)
    if "poltrona" in q:
        estofado("poltrona", "couro", (0.45, 0.24, 0.13), 0.66, 1, 3, 1.02, 0.12, 0.07)
    if "cadeira" in q:
        cadeira()
    if "caca_niquel" in q:
        caca_niquel()
    if "dado" in q:
        dado()
    if "cama_elastica" in q:
        cama_elastica()


main()
