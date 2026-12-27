"""Coisas da mochila: celular flip e instrumentos (sax, flauta, ocarina, escaleta, keytar). Blender sem janela:
  "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_itens.py -- [nomes]
Saída: poker/assets/models/item_<nome>.glb (metros; frente = -Y, que vira +Z no Godot). Modelos próprios.
"""
import math
import os
import sys
import bpy
import bmesh
from mathutils import Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from blender_cabecas import lathe, mat, ball, tube, ring, blob, chain, join, clear, link, OUT
from blender_estofados import caixa, malha

OURO, PRETO, PRATA, BRANCO = (1.0, 0.72, 0.25), (0.05, 0.05, 0.06), (0.86, 0.88, 0.93), (0.97, 0.96, 0.93)


def salva(nome):
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH" and not o.name.startswith("X_")]
    if objs:
        join("Corpo", objs)
    for o in bpy.context.scene.objects:
        if o.name.startswith("X_"):
            o.name = o.name[2:]
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "item_" + nome + ".glb"), export_format="GLB", export_apply=True, export_yup=True)
    print("ok", nome, sum(len(o.data.polygons) for o in bpy.context.scene.objects if o.type == "MESH"), "faces")


def novos(antes):
    return [o for o in bpy.context.scene.objects if o.type == "MESH" and o not in antes]


def quadro(m, x0, x1, z0, z1, y):
    """retângulo virado para a frente com UV inteira (a tela)."""
    bm = bmesh.new()
    vs = [bm.verts.new(p) for p in ((x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1))]
    f = bm.faces.new(vs)
    uv = bm.loops.layers.uv.new("UVMap")
    for l, c in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))):
        l[uv].uv = c
    return link("X_Tela", bm, m, False)


def spline(pts, n=6):
    pts = [Vector(p) for p in pts]
    p = [pts[0] * 2 - pts[1]] + pts + [pts[-1] * 2 - pts[-2]]
    out = []
    for i in range(1, len(p) - 2):
        for k in range(n):
            t = k / n
            a, b, c, d = p[i - 1], p[i], p[i + 1], p[i + 2]
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return [tuple(v) for v in out + [pts[-1]]]


def placa(m, w, h, esp, raio, c, bisel=0.0015, cima=None):
    """Chapa de cantos redondos virada para a frente (-Y). raio = canto de baixo; cima = canto de cima."""
    cima = raio if cima is None else cima
    bm = bmesh.new()
    pts = []
    for (sx, sz, r, a0) in ((1, -1, raio, -90), (1, 1, cima, 0), (-1, 1, cima, 90), (-1, -1, raio, 180)):
        for k in range(9):
            a = math.radians(a0 + k * 11.25)
            pts.append((sx * (w / 2 - r) + math.cos(a) * r, sz * (h / 2 - r) + math.sin(a) * r))
    fr = [bm.verts.new((c[0] + x, c[1] - esp / 2, c[2] + z)) for x, z in pts]
    tr = [bm.verts.new((c[0] + x, c[1] + esp / 2, c[2] + z)) for x, z in pts]
    f1, f2 = bm.faces.new(fr), bm.faces.new(tr[::-1])
    for k in range(len(pts)):
        n = (k + 1) % len(pts)
        bm.faces.new((fr[n], fr[k], tr[k], tr[n]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bisel > 0:
        bmesh.ops.bevel(bm, geom=list(f1.edges) + list(f2.edges), offset=bisel, segments=3, profile=0.5, affect="EDGES")
    o = link("p", bm, m)
    o.data.set_sharp_from_angle(angle=math.radians(35))
    return o


def texto(m, t, tam, c, rot=(90, 0, 0)):
    cu = bpy.data.curves.new("t", "FONT")
    cu.body, cu.size, cu.align_x, cu.align_y, cu.extrude = t, tam, "CENTER", "CENTER", tam * 0.02
    cu.resolution_u = 3
    o = bpy.data.objects.new("p", cu)
    bpy.context.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    for x in bpy.context.selected_objects:
        x.select_set(False)
    o.select_set(True)
    bpy.ops.object.convert(target="MESH")
    o = bpy.context.active_object
    o.data.materials.clear()
    o.data.materials.append(m)
    o.location, o.rotation_euler = c, [math.radians(a) for a in rot]
    bpy.ops.object.transform_apply(location=True, rotation=True)
    return o


def cano(m, pts, raios, steps=28):
    """Tubo liso de grossura variável seguindo a curva (corpo de sax, bocal...)."""
    pts = [Vector(p) for p in pts]
    bm = bmesh.new()
    n = len(pts)
    u = Vector((1, 0, 0))
    voltas = []
    for i in range(n):
        d = (pts[min(n - 1, i + 1)] - pts[max(0, i - 1)]).normalized()
        u = (u - d * u.dot(d)).normalized()
        v = d.cross(u)
        voltas.append([bm.verts.new(pts[i] + (u * math.cos(a) + v * math.sin(a)) * raios[i]) for a in [2 * math.pi * k / steps for k in range(steps)]])
    for a, b in zip(voltas, voltas[1:]):
        for k in range(steps):
            j = (k + 1) % steps
            bm.faces.new((a[k], a[j], b[j], b[k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return link("p", bm, m)


def disco(m, c, normal, prof, steps=20):
    e = Vector((0, 0, 1)).rotation_difference(Vector(normal).normalized()).to_euler()
    return lathe(m, prof, c, [math.degrees(a) for a in e], steps=steps)


def celular():
    """Flip fino de metal: teclado gravado numa chapa só, queixo grosso embaixo, dobradiça de tambor (z = 0,1)."""
    c, p, t = mat("cor_capa", (0.8, 0.2, 0.25)), mat("painel", (0.05, 0.05, 0.065)), mat("prata", PRATA)
    k, l = mat("tecla", (0.17, 0.18, 0.21)), mat("tecla_luz", (0.75, 0.93, 1.0))
    placa(c, 0.092, 0.1, 0.015, 0.02, (0, 0.0035, 0.0485), 0.003, 0.006)
    placa(t, 0.0935, 0.1005, 0.003, 0.0205, (0, 0.0035, 0.0485), 0.0008, 0.006)

    placa(c, 0.09, 0.0205, 0.0205, 0.0098, (0, 0.0008, 0.0092), 0.0055)   # queixo
    for i in range(7):
        caixa(p, (0.0016, 0.003, 0.008), ((i - 3) * 0.0036, -0.0091, 0.0085), 0.0005, 1)   # microfone
    placa(p, 0.08, 0.077, 0.002, 0.004, (0, -0.0047, 0.0575), 0.0006)
    for li in range(4):   # teclas 1..# (a de baixo termina em curva)
        for q in range(3):
            x, z = (q - 1) * 0.0255, 0.0525 - li * 0.0102
            placa(k, 0.0235, 0.0088, 0.0016, 0.0022, (x, -0.0062, z), 0.0005)
            texto(l, "123456789*0#"[li * 3 + q], 0.0068, (x, -0.0072, z))
    for li in range(5):
        caixa(l, (0.0765, 0.0006, 0.0005), (0, -0.0058, 0.0576 - li * 0.0102), 0)
    ring(t, (0, -0.0062, 0.0765), 0.0148, 0.0017)
    lathe(k, [(0, 0), (0.0135, 0), (0.0132, 0.0015), (0, 0.0018)], (0, -0.0055, 0.0765), (90, 0, 0), steps=32)
    lathe(t, [(0, 0), (0.0062, 0), (0.006, 0.002), (0.004, 0.0026), (0, 0.0026)], (0, -0.0062, 0.0765), (90, 0, 0), steps=28)
    for a in range(4):
        an = math.radians(90 * a)
        disco(l, (math.cos(an) * 0.0102, -0.0073, 0.0765 + math.sin(an) * 0.0102), (0, -1, 0), [(0, 0), (0.0011, 0), (0, 0.0004)], 8)
    for s, cor in ((-1, (0.15, 0.85, 0.3)), (1, (0.95, 0.18, 0.18))):
        placa(mat("liga%d" % s, cor), 0.0185, 0.0088, 0.0018, 0.0035, (0.0285 * s, -0.0062, 0.067), 0.0006)
        placa(k, 0.0185, 0.0088, 0.0016, 0.0035, (0.0285 * s, -0.0062, 0.0855), 0.0005)
        caixa(l, (0.009, 0.0008, 0.0012), (0.0285 * s, -0.0072, 0.0855), 0)
        lathe(c, [(0, 0), (0.0088, 0), (0.0102, 0.0015), (0.0102, 0.0185), (0.0095, 0.0195), (0, 0.0195)], (0.0265 if s > 0 else -0.046, 0.0, 0.1), (0, 90, 0), steps=28)
        lathe(t, [(0, 0), (0.006, 0), (0.0055, 0.0012), (0, 0.0012)], (0.046 * s, 0, 0.1), (0, 90 * s, 0), steps=20)
    for z in (0.062, 0.076):
        caixa(t, (0.002, 0.006, 0.011), (-0.0465, 0.0035, z), 0.0008, 2)   # volume
    base = list(bpy.context.scene.objects)
    placa(c, 0.092, 0.106, 0.0115, 0.006, (0, 0.0068, 0.16), 0.0028, 0.02)
    placa(t, 0.0935, 0.1065, 0.0025, 0.006, (0, 0.0068, 0.16), 0.0008, 0.0205)
    placa(p, 0.081, 0.0965, 0.0022, 0.004, (0, 0.0009, 0.1597), 0.0006, 0.015)
    lathe(c, [(0, 0), (0.0095, 0), (0.0101, 0.001), (0.0101, 0.0495), (0.0095, 0.0505), (0, 0.0505)], (-0.02525, 0.0, 0.1), (0, 90, 0), steps=28)
    for x in (-0.026, 0.0255):
        ring(t, (x, 0, 0.1), 0.0098, 0.0009, (0, 90, 0))
    for i in range(5):   # alto-falante do ouvido
        placa(t, 0.0045, 0.0014, 0.001, 0.0006, ((i - 2) * 0.0062, -0.0005, 0.2037), 0)
    for s in (-1, 1):
        for z in (0.115, 0.2045):
            disco(mat("borracha", (0.12, 0.12, 0.13)), (0.0365 * s * (1 if z < 0.2 else 0.86), -0.0002, z), (0, -1, 0), [(0, 0), (0.0021, 0), (0.0016, 0.0009), (0, 0.001)], 12)
    # costas: visor pequeno, câmera e um dado em relevo
    placa(p, 0.05, 0.05, 0.0018, 0.008, (0, 0.0131, 0.172), 0.0006)
    placa(mat("visor", (0.3, 0.72, 0.95)), 0.034, 0.02, 0.0014, 0.0015, (0, 0.0138, 0.165), 0.0003)
    disco(t, (0, 0.0135, 0.187), (0, 1, 0), [(0.0052, 0), (0.0065, 0), (0.0062, 0.0014), (0.005, 0.0014)], 24)
    disco(mat("lente", (0.02, 0.03, 0.08)), (0, 0.0135, 0.187), (0, 1, 0), [(0, 0), (0.0051, 0), (0.0035, 0.0012), (0, 0.0015)], 24)
    placa(t, 0.011, 0.011, 0.0016, 0.0025, (0, 0.013, 0.128), 0.0005)
    for x, z in ((-0.0028, -0.0028), (0, 0), (0.0028, 0.0028)):
        disco(p, (x, 0.0136, 0.128 + z), (0, 1, 0), [(0, 0), (0.0011, 0), (0, 0.0005)], 10)
    tube(p, [(0.036, 0.009, 0.2), (0.036, 0.009, 0.2175)], 0.0042)
    ball(p, (0.036, 0.009, 0.2175), 0.0044, seg=14)
    tampa = novos(base)
    join("X_Tampa", tampa, (0, 0, 0.1))
    tela = quadro(mat("tela", (0.6, 0.8, 0.6)), -0.036, 0.036, 0.113, 0.2, -0.0006)
    for v in tela.data.vertices:
        v.co.z -= 0.1
    tela.parent = bpy.data.objects["X_Tampa"]   # (a origem da Tampa é a dobradiça)


# Daqui para baixo: quem toca olha para +Y (frente do boneco no Godot), direita dele = +X.

COPO = [(0, 0.0045), (0.62, 0.0045), (0.86, 0.0062), (1.0, 0.0062), (1.05, 0.0035), (1.0, 0.0), (0, 0.0)]


def chave(m, perola, c, normal, r, com=True, alto=0.004):
    """Tampa de chave com borda e, no meio, a pérola onde vai o dedo."""
    n = Vector(normal).normalized()
    b = Vector(c) + n * alto
    disco(m, Vector(c), n, [(0, 0), (r * 0.25, 0), (r * 0.25, alto), (0, alto)], 8)
    disco(m, b, n, [(a * r, z) for a, z in COPO], 22)
    if com:
        disco(m, b + n * 0.0042, n, [(0, 0), (r * 0.62, 0), (r * 0.6, 0.003), (r * 0.48, 0.0032)], 18)
        disco(perola, b + n * 0.006, n, [(r * 0.5, 0), (r * 0.42, 0.0016), (0, 0.0022)], 18)


def sax():
    """Sax tenor: pescoço de ganso, corpo cônico com as varas e as chaves, joelho e campana aberta. Origem = ponta da boquilha."""
    g, g2, k, m = mat("ouro", OURO), mat("ouro_escuro", (0.78, 0.5, 0.14)), mat("ebonite", PRETO), mat("madreperola", (0.96, 0.95, 0.9))
    cano(k, [(0, -0.012, -0.004), (0, -0.012, -0.004), (0, 0.004, -0.001), (0, 0.024, 0.002), (0, 0.045, 0.005), (0, 0.052, 0.006), (0, 0.052, 0.006)], [0.0, 0.004, 0.0085, 0.0115, 0.0125, 0.0125, 0.0])
    caixa(mat("palheta", (0.93, 0.83, 0.58)), (0.012, 0.04, 0.0022), (0, 0.012, -0.0105), 0.0008, 1, (8, 0, 0))
    for y in (0.026, 0.037):
        ring(g, (0, y, 0.0025 + (y - 0.026) * 0.13), 0.0125, 0.0024, (98, 0, 0))
    for y in (0.026, 0.037):
        ball(g, (0.015, y, -0.004), 0.003, seg=10)
    pes = spline([(0, 0.046, 0.0055), (0, 0.075, 0.017), (0, 0.108, 0.022), (0, 0.135, 0.008), (0, 0.145, -0.026)], 8)
    cano(g, pes, [0.0088 + 0.0042 * i / (len(pes) - 1) for i in range(len(pes))])
    tube(g2, [(0.004, 0.07, 0.029), (0.004, 0.105, 0.037), (0.004, 0.138, 0.024), (0.004, 0.158, -0.006)], 0.0022)   # chave de oitava
    chave(g, m, (0, 0.092, 0.032), (0, -0.05, 1), 0.0065, False, 0.002)
    lathe(g, [(0.0138, 0), (0.0172, 0), (0.0172, 0.012), (0.0138, 0.012)], (0, 0.1455, -0.04), (3, 0, 0), steps=26)
    caixa(g, (0.014, 0.012, 0.007), (0, 0.128, -0.034), 0.002, 2)
    # corpo → joelho → campana
    c = spline([(0, 0.146, -0.03), (0, 0.152, -0.13), (0, 0.158, -0.23), (0, 0.164, -0.33), (0, 0.176, -0.378), (0, 0.207, -0.402), (0, 0.241, -0.384), (0, 0.257, -0.335), (0, 0.268, -0.27), (0, 0.283, -0.21), (0, 0.306, -0.165)], 7)
    n = len(c)
    comp = [0.0]
    for a, b in zip(c, c[1:]):
        comp.append(comp[-1] + (Vector(b) - Vector(a)).length)
    f = [x / comp[-1] for x in comp]
    r = [0.0135 + 0.0185 * min(1, x / 0.62) + (0.0 if x < 0.62 else 0.012 * ((x - 0.62) / 0.38) ** 1.3) for x in f]
    d = (Vector(c[-1]) - Vector(c[-2])).normalized()
    fim = Vector(c[-1])
    boca = [(0.010, 0.049), (0.020, 0.056), (0.029, 0.067), (0.035, 0.081), (0.037, 0.0905), (0.0385, 0.0925), (0.0365, 0.0925), (0.031, 0.079), (0.022, 0.062), (0.008, 0.048), (-0.03, 0.038), (-0.07, 0.03), (-0.071, 0.0)]
    cano(g, c + [tuple(fim + d * a) for a, _ in boca], r + [b for _, b in boca], 40)
    for i, z in ((int(n * 0.44), 0), (int(n * 0.66), 0)):   # anéis do joelho
        t = (Vector(c[i + 1]) - Vector(c[i - 1])).normalized()
        disco(g2, Vector(c[i]) - t * 0.005, t, [(r[i] * 0.98, 0), (r[i] + 0.0035, 0.0005), (r[i] + 0.0045, 0.005), (r[i] + 0.0035, 0.0095), (r[i] * 0.98, 0.01)], 32)
    def em(z, ang, fora=0.0):   # ponto na casca do corpo na altura z; ang 0 = frente, + = direita
        i = min(range(int(n * 0.45)), key=lambda q: abs(c[q][2] - z))
        a = math.radians(ang)
        v = Vector((math.sin(a), math.cos(a), 0.06))
        return Vector(c[i]) + v * (r[i] + fora), v
    for k2, z in enumerate((-0.075, -0.103, -0.131, -0.159)):   # mão esquerda
        p, v = em(z, -24)
        chave(g, m, p, v, 0.0125 + 0.0006 * k2)
    for k2, z in enumerate((-0.205, -0.237, -0.269, -0.301)):   # mão direita
        p, v = em(z, -14)
        chave(g, m, p, v, 0.0152 + 0.0006 * k2)
    for z, an in ((-0.062, 40), (-0.088, 48), (-0.114, 42), (-0.185, 34), (-0.33, 28)):
        p, v = em(z, an)
        chave(g, m, p, v, 0.0105 if z > -0.2 else 0.0175, False)
    for an, z0, z1 in ((14, -0.055, -0.335), (24, -0.07, -0.33), (-48, -0.06, -0.19), (-46, -0.2, -0.335), (66, -0.06, -0.3)):   # varas e colunas
        a, b = em(z0, an, 0.007)[0], em(z1, an, 0.007)[0]
        tube(g, [a, a.lerp(b, 0.5), b], 0.0023)
        for q in range(5):
            z = z0 + (z1 - z0) * q / 4
            p, v = em(z, an)
            tube(g2, [p, p + v * 0.008], 0.0019)
            ball(g2, p + v * 0.008, 0.0034, seg=10)
    for k2 in range(3):   # chaves da palma (esquerda) e do lado (direita)
        p, v = em(-0.066 - k2 * 0.016, -78 - k2 * 8, 0.007)
        ball(g, p, (0.004, 0.0085, 0.0062), (0, 0, 20), seg=14)
        p, v = em(-0.205 - k2 * 0.021, 92, 0.008)
        caixa(g, (0.005, 0.01, 0.017), p, 0.0022, 2)
    p, v = em(-0.216, 180)   # gancho do polegar e argola da correia
    tube(k, [p, p + Vector((0, -0.012, -0.002)), p + Vector((0, -0.017, -0.012))], 0.0036)
    p, v = em(-0.15, 180)
    ring(g2, p + Vector((0, -0.007, 0)), 0.0075, 0.0018, (0, 90, 0))
    for z, y in ((-0.335, 0.257), (-0.285, 0.2655)):   # chaves grandes da campana, com a proteção de arame
        i = min(range(int(n * 0.7), n), key=lambda q: abs(c[q][2] - z))
        base = Vector(c[i]) + Vector((r[i], 0, 0))
        chave(g, m, base, (1, 0, 0), 0.021, False, 0.005)
        for a in (0, 120, 240):
            an = math.radians(a + 30)
            q = base + Vector((0, math.cos(an) * 0.027, math.sin(an) * 0.027))
            tube(g2, [q, q + Vector((0.018, 0, 0)), base + Vector((0.021, 0, 0))], 0.0018)
    tube(g2, [(0, 0.176, -0.235), (0, 0.215, -0.232), (0, 0.246, -0.24)], 0.0035)   # braço entre corpo e campana
    ring(g2, (0, 0.21, -0.2325), 0.0095, 0.0025, (0, 90, 0))


def flauta():
    """Transversal: vai para a direita (+X). Origem = furo do porta-lábio; chaves para cima e para a frente."""
    p, g, e = mat("prata", PRATA), mat("ouro", OURO), mat("prata_escura", (0.62, 0.65, 0.72))
    lathe(p, [(0, 0), (0.0095, 0.001), (0.0112, 0.004), (0.0112, 0.012), (0.0104, 0.0135), (0.0104, 0.155), (0.0104, 0.62), (0.0118, 0.622), (0.0118, 0.63), (0.0092, 0.63), (0.0092, 0.6), (0, 0.6)], (-0.075, 0, 0), (0, 90, 0), steps=28)
    for x, w in ((0.08, 0.022), (0.43, 0.018)):   # luvas de encaixe
        lathe(p, [(0.0104, 0), (0.0122, 0.0015), (0.0122, w - 0.0015), (0.0104, w)], (x, 0, 0), (0, 90, 0), steps=28)
        ring(g, (x + 0.002, 0, 0), 0.0119, 0.0011, (0, 90, 0))
        ring(g, (x + w - 0.002, 0, 0), 0.0119, 0.0011, (0, 90, 0))
    ring(g, (-0.0605, 0, 0), 0.0108, 0.001, (0, 90, 0))
    bm = bmesh.new()   # porta-lábio: chapa curva em volta do tubo, com furo oval
    vs = []
    for i in range(13):
        u = i / 12 * 2 - 1
        larg = math.sqrt(max(0.0, 1 - u * u))
        vs.append([bm.verts.new((v * 0.0245 * max(larg, 0.05), math.cos(math.radians(90 + u * 62)) * (0.0132 + 0.0022 * abs(u)) , math.sin(math.radians(90 + u * 62)) * (0.0132 + 0.0022 * abs(u)))) for v in [k / 8 - 1 for k in range(17)]])
    for a, b in zip(vs, vs[1:]):
        for k in range(16):
            bm.faces.new((a[k], a[k + 1], b[k + 1], b[k]))
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.0016)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    link("p", bm, p)
    ball(mat("furo", (0.02, 0.02, 0.03)), (0, 0.0005, 0.0131), (0.0062, 0.0048, 0.0014), seg=20)
    ring(e, (0, 0.0005, 0.0138), 0.0056, 0.0008, (0, 0, 0))
    nv = Vector((0, 0.32, 1))
    v = nv.normalized()
    for i in range(16):   # chaves: dedos (com furo), notas e o pé
        x = 0.125 + i * 0.0305 if i < 10 else 0.125 + i * 0.0305 + (0.018 if i > 10 else 0)
        if x > 0.545:
            break
        r = 0.0092 if i not in (0, 4) else 0.0068
        b = Vector((x, 0, 0)) + v * 0.0104
        disco(p, b, v, [(0, 0), (r * 0.8, 0), (r * 0.8, 0.0018), (r, 0.0018), (r, 0.0042), (r * 0.85, 0.005), (r * 0.6, 0.004), (0, 0.004)], 22)
        if i in (2, 3, 6, 7, 8):
            disco(mat("furo", (0.02, 0.02, 0.03)), b + v * 0.0041, v, [(0, 0.0003), (r * 0.34, 0.0002), (r * 0.36, 0)], 14)
            disco(e, b + v * 0.004, v, [(r * 0.34, 0), (r * 0.36, 0.0008), (r * 0.46, 0.0008), (r * 0.48, 0)], 16)
        tube(p, [b + v * 0.003 + Vector((0, 0.0085, -0.002)), Vector((x, 0.0152, 0.0065))], 0.0019)
    for x0, x1 in ((0.115, 0.42), (0.455, 0.545)):   # eixo com bolinhas
        tube(p, [(x0, 0.0152, 0.0065), ((x0 + x1) / 2, 0.0152, 0.0065), (x1, 0.0152, 0.0065)], 0.0022)
        k = 0
        while x0 + k * 0.061 <= x1 + 0.001:
            x = x0 + k * 0.061
            tube(e, [(x, 0.0095, 0.003), (x, 0.0155, 0.0066)], 0.0018)
            ball(e, (x, 0.0155, 0.0068), 0.0033, seg=10)
            k += 1
    for x, comp in ((0.19, 0.02), (0.335, 0.026), (0.49, 0.022)):   # alavancas do mindinho e do polegar
        ball(p, (x, -0.0135 if x < 0.3 else 0.018, 0.0035 if x < 0.3 else 0.0125), (comp / 2, 0.0045, 0.0022), seg=16)


def ocarina():
    """Transversal de 12 furos, barro esmaltado: gorda à esquerda, rabo fino à direita, bico para quem toca. Origem = ponta do bico."""
    a, b, k = mat("cor_ocarina", (0.05, 0.52, 0.55)), mat("barro", (0.72, 0.42, 0.25)), mat("furo", (0.02, 0.07, 0.08))
    corpo = [((-0.062, 0.078, 0.0), (0.024, 0.031, 0.029)), ((-0.04, 0.076, 0.0), (0.033, 0.038, 0.035))] + \
        chain([(-0.03, 0.074, 0.0), (0.015, 0.078, -0.001), (0.06, 0.088, -0.003), (0.1, 0.1, -0.005), (0.128, 0.108, -0.007)], [0.0365, 0.034, 0.026, 0.018, 0.0125], 9)
    bico = chain([(-0.02, 0.05, -0.003), (-0.008, 0.026, -0.002), (0, 0.004, 0.0)], [(0.019, 0.016, 0.014), (0.0145, 0.012, 0.0095), (0.0125, 0.008, 0.0068)], 7)
    blob("p", a, corpo + bico, voxel=0.0036, it=5, keep=0.5)
    ball(b, (0.0005, -0.0015, 0.0), (0.0098, 0.0035, 0.0052), seg=18)
    caixa(k, (0.0085, 0.0014, 0.0018), (0.0008, -0.0046, 0.0), 0.0004, 1)
    def furo(x, y, z, r, nv):
        n = Vector(nv).normalized()
        disco(b, Vector((x, y, z)) - n * 0.0014, n, [(r * 0.9, 0), (r * 1.35, 0.0), (r * 1.25, 0.0022), (r * 0.95, 0.0022)], 18)
        disco(k, Vector((x, y, z)) - n * 0.0006, n, [(0, 0), (r * 1.0, 0), (r * 0.95, 0.001), (0, 0.001)], 18)
    for x, y, z, r in ((-0.066, 0.079, 0.0275, 0.0036), (-0.05, 0.094, 0.0305, 0.005), (-0.028, 0.099, 0.0288, 0.005), (-0.006, 0.098, 0.0278, 0.0048),
                       (0.022, 0.09, 0.0298, 0.0052), (0.046, 0.094, 0.0262, 0.0048), (0.0685, 0.1, 0.0205, 0.0044), (0.089, 0.105, 0.0148, 0.0036), (-0.012, 0.081, 0.0345, 0.0024), (0.034, 0.099, 0.0248, 0.0022)):
        furo(x, y, z, r, (x * 1.2 if x > 0.05 else (x + 0.03) * 4, (y - 0.08) * 16, 1))
    furo(-0.04, 0.075, -0.0345, 0.0062, (0, 0, -1))
    furo(0.04, 0.083, -0.0305, 0.0058, (0, 0, -1))
    caixa(k, (0.012, 0.006, 0.002), (-0.018, 0.056, -0.0215), 0.0006, 1, (28, 0, 0))   # janela do som


def teclas(x0, x1, y0, y1, z, oitavas, preta=0.6):
    """Teclas em objetos soltos T00, T01... (o jogo afunda cada uma)."""
    w, k = mat("tecla_branca", BRANCO), mat("tecla_preta", PRETO)
    nb = oitavas * 7 + 1
    lw = (x1 - x0) / nb
    pos = {0: 0, 2: 1, 4: 2, 5: 3, 7: 4, 9: 5, 11: 6}
    for n in range(oitavas * 12 + 1):
        o, s = divmod(n, 12)
        if s in pos:
            x = x0 + (o * 7 + pos[s] + 0.5) * lw
            t = caixa(w, (lw * 0.93, y1 - y0, 0.008), (x, (y0 + y1) / 2, z), 0.0012, 1)
        else:
            x = x0 + (o * 7 + {1: 1, 3: 2, 6: 4, 8: 5, 10: 6}[s]) * lw
            t = caixa(k, (lw * 0.55, (y1 - y0) * preta, 0.011), (x, y1 - (y1 - y0) * preta / 2, z + 0.006), 0.0012, 1)
        t.name = "X_T%02d" % n


def escaleta():
    """Teclado de sopro com bocal curto. Origem = ponta do bocal; o corpo vai para +X, frente das teclas em -Y."""
    c, k, w, f = mat("cor_escaleta", (0.08, 0.5, 0.47)), mat("preto", PRETO), mat("claro", BRANCO), mat("furo", (0.03, 0.06, 0.06))
    X = 0.085
    bm = bmesh.new()   # caixa de cantos bem redondos
    bmesh.ops.create_cube(bm, size=1, matrix=__import__("mathutils").Matrix.Translation((X + 0.205, 0.004, -0.007)) @ __import__("mathutils").Matrix.Diagonal((0.41, 0.094, 0.036, 1)))
    bmesh.ops.bevel(bm, geom=[e for e in bm.edges if abs(e.verts[0].co.x - e.verts[1].co.x) < 0.001 and abs(e.verts[0].co.y - e.verts[1].co.y) < 0.001], offset=0.016, segments=6, affect="EDGES")
    bmesh.ops.bevel(bm, geom=[e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > 0.8], offset=0.006, segments=3, affect="EDGES")
    o = link("p", bm, c)
    o.data.set_sharp_from_angle(angle=math.radians(40))
    caixa(k, (0.376, 0.083, 0.004), (X + 0.205, -0.0035, 0.0108), 0.001, 1)
    teclas(X + 0.0185, X + 0.3915, -0.0445, 0.0275, 0.0165, 2, 0.62)
    caixa(c, (0.39, 0.02, 0.012), (X + 0.205, 0.0395, 0.0145), 0.004, 3)   # friso com as saídas de som
    for i in range(18):
        caixa(f, (0.011, 0.0055, 0.002), (X + 0.036 + i * 0.0199, 0.0395, 0.0205), 0.0008, 1)
    for x in (X + 0.009, X + 0.4015):   # tampas das pontas
        caixa(w, (0.0055, 0.07, 0.012), (x, -0.004, 0.0165), 0.002, 2)
    texto(w, "por-caria", 0.0115, (X + 0.205, -0.0434, -0.008))
    # bocal: rosca, pescoço curvo e bico achatado
    lathe(k, [(0, 0), (0.0115, 0), (0.0115, 0.006), (0.0095, 0.008), (0.0085, 0.016), (0, 0.016)], (X + 0.001, 0.004, -0.004), (0, -90, 0), steps=24)
    t = spline([(X - 0.012, 0.004, -0.004), (X - 0.035, 0.004, -0.003), (0.028, 0.003, 0.003), (0.012, 0.001, 0.002), (0, 0, 0)], 6)
    cano(k, t, [0.0072 - 0.0012 * i / (len(t) - 1) for i in range(len(t))], 18)
    ball(k, (0.002, 0, 0), (0.009, 0.0095, 0.0052), seg=18)
    ball(f, (-0.0065, 0, 0), (0.0012, 0.0055, 0.0022), seg=12)
    # correia da mão esquerda, embaixo
    malha(k, [[(X + 0.09 + 0.2 * u, y, -0.025 - 0.021 * math.sin(math.pi * u)) for u in [i / 14 for i in range(15)]] for y in (-0.014, 0.014)])
    malha(k, [[(X + 0.09 + 0.2 * u, y, -0.0275 - 0.021 * math.sin(math.pi * u)) for u in [i / 14 for i in range(15)]] for y in (0.014, -0.014)])
    for x in (X + 0.09, X + 0.29):
        disco(mat("prata", PRATA), (x, 0, -0.0245), (0, 0, -1), [(0, 0), (0.005, 0), (0.004, 0.003), (0, 0.0035)], 16)


def chapa(m, perfil, z0, z1, bisel=0.004):
    bm = bmesh.new()
    a = [bm.verts.new((x, y, z0)) for x, y in perfil]
    b = [bm.verts.new((x, y, z1)) for x, y in perfil]
    f1, f2 = bm.faces.new(a[::-1]), bm.faces.new(b)
    for i in range(len(perfil)):
        j = (i + 1) % len(perfil)
        bm.faces.new((a[i], a[j], b[j], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bisel:
        bmesh.ops.bevel(bm, geom=list(f1.edges) + list(f2.edges), offset=bisel, segments=3, profile=0.5, affect="EDGES")
    o = link("p", bm, m)
    o.data.set_sharp_from_angle(angle=math.radians(35))
    return o


def cantos(p, r=0.01, n=4):
    """arredonda os cantos de um contorno"""
    out = []
    for i in range(len(p)):
        a, b, c = Vector(p[i - 1]), Vector(p[i]), Vector(p[(i + 1) % len(p)])
        q = min(r, (a - b).length * 0.45, (c - b).length * 0.45)
        u, v = b + (a - b).normalized() * q, b + (c - b).normalized() * q
        for k in range(n + 1):
            t = k / n
            out.append(tuple(u * (1 - t) ** 2 + b * 2 * t * (1 - t) + v * t ** 2))
    return out


def keytar():
    """Teclado de pendurar: braço para a esquerda (-X), frente das teclas em -Y (vira para cima no corpo). Origem = meio."""
    c, k, g, w = mat("cor_keytar", (0.9, 0.12, 0.45)), mat("preto", PRETO), mat("prata", PRATA), mat("claro", BRANCO)
    fora = [(-0.165, -0.088), (0.31, -0.088), (0.375, -0.045), (0.325, 0.03), (0.365, 0.135), (0.235, 0.098), (0.02, 0.09), (-0.115, 0.098), (-0.19, 0.05), (-0.45, 0.03), (-0.5, 0.055), (-0.545, 0.04), (-0.525, 0.0), (-0.545, -0.028), (-0.47, -0.03), (-0.215, -0.03)]
    chapa(c, cantos(fora, 0.014), -0.018, 0.014, 0.005)
    chapa(g, cantos([(x * 1.008, y * 1.02) for x, y in fora], 0.014), -0.0055, -0.0015, 0.001)
    chapa(k, cantos([(-0.158, -0.08), (0.303, -0.08), (0.303, 0.03), (0.285, 0.08), (0.02, 0.078), (-0.105, 0.083), (-0.158, 0.045)], 0.007), 0.0125, 0.0158, 0.001)
    teclas(-0.15, 0.295, -0.077, 0.026, 0.021, 2, 0.62)
    for i in range(5):   # botões de girar
        x = -0.1 + i * 0.026
        lathe(g, [(0, 0), (0.0088, 0), (0.0085, 0.0018), (0.0072, 0.0095), (0.0062, 0.0105), (0, 0.0105)], (x, 0.056, 0.0155), steps=20)
        caixa(k, (0.0014, 0.0065, 0.001), (x, 0.0595, 0.0262), 0, 1)
    caixa(mat("visor", (0.25, 0.85, 1.0)), (0.056, 0.024, 0.002), (0.07, 0.056, 0.0162), 0.0006, 1)
    for i in range(7):   # barrinhas do visor
        h = 0.004 + 0.012 * abs(math.sin(i * 1.7 + 0.6))
        caixa(mat("visor_e", (0.03, 0.12, 0.2)), (0.005, h, 0.0008), (0.049 + i * 0.007, 0.0465 + h / 2, 0.0174), 0, 1)
    for i in range(8):   # almofadas coloridas
        caixa(mat("pad%d" % (i % 4), [(0.2, 0.9, 1.0), (1, 0.82, 0.15), (0.55, 1, 0.3), (1, 0.4, 0.75)][i % 4]), (0.015, 0.0135, 0.005), (0.122 + (i % 4) * 0.019, 0.0475 + (i // 4) * 0.0175, 0.0178), 0.002, 2)
    for i in range(4):   # faixas em raio na ponta
        chapa(w if i % 2 else k, [(0.312 + i * 0.011, -0.055 + i * 0.012), (0.32 + i * 0.011, -0.055 + i * 0.012), (0.3 + i * 0.0105 + 0.02, 0.02), (0.292 + i * 0.0105 + 0.02, 0.02)], 0.0135, 0.0152, 0)
    # braço: fita de deslizar, botões e roda
    chapa(k, cantos([(-0.44, -0.012), (-0.22, -0.012), (-0.22, 0.012), (-0.44, 0.012)], 0.005), 0.0135, 0.0158, 0.0006)
    caixa(g, (0.2, 0.0025, 0.0012), (-0.33, 0.0, 0.0163), 0, 1)
    for i in range(3):
        caixa(w, (0.014, 0.012, 0.005), (-0.468 - i * 0.0185, 0.012, 0.0155), 0.002, 2)
    lathe(k, [(0, -0.006), (0.015, -0.006), (0.0165, -0.004), (0.0165, 0.004), (0.015, 0.006), (0, 0.006)], (-0.203, 0.03, 0.0115), (0, 90, 0), steps=28)
    for x, y in ((0.372, -0.044), (-0.53, 0.005)):   # pinos da correia
        disco(g, (x, y, -0.002), (1 if x > 0 else -1, 0, 0), [(0, 0), (0.0035, 0), (0.0035, 0.007), (0.0075, 0.009), (0.0075, 0.0115), (0, 0.012)], 16)
    for i in range(3):
        lathe(g, [(0, 0), (0.003, 0), (0.0026, 0.0012), (0, 0.0014)], (0.33 - i * 0.02, 0.1 + 0.004 * (2 - i), 0.0138), steps=10)


def luva():
    """Luva branca de desenho animado: punho na origem, dedos para +Y, palma para baixo. O jogo espelha."""
    w, l = mat("luva", (0.95, 0.94, 0.97)), mat("risco", (0.35, 0.33, 0.4))
    P = [((0, 0.075, 0), (0.05, 0.055, 0.03))] + chain([(0, 0.02, 0), (0, 0.075, 0)], [(0.032, 0.03, 0.026), (0.048, 0.04, 0.03)], 5)
    for k, x in enumerate((-0.03, 0.001, 0.032)):
        P += chain([(x, 0.105, 0.002), (x * 1.2, 0.15, 0.002), (x * 1.25, 0.182, -0.02), (x * 1.2, 0.19, -0.04)], [0.021, 0.019, 0.0175, 0.015], 6)
    P += chain([(-0.04, 0.06, -0.004), (-0.072, 0.092, -0.014), (-0.074, 0.125, -0.024)], [0.022, 0.019, 0.016], 6)
    blob("p", w, P, voxel=0.0055, it=4)
    ring(w, (0, 0.006, 0), 0.034, 0.0165, (90, 0, 0))
    for x in (-0.024, 0.0, 0.024):
        tube(l, [(x, 0.055, 0.0295), (x * 1.1, 0.085, 0.031)], 0.0022)


def luvas_juntas():
    """As duas luvas cruzadas em repouso, vistas de frente (+Y): a mão de cá por cima, dedos gordos dobrados sobre a outra.
    x > 0 é a esquerda de quem olha. Os punhos ficam onde o braço chega (ver PUNHOS em maca.gd)."""
    w, l = mat("luva", (0.95, 0.94, 0.97)), mat("risco", (0.5, 0.47, 0.56))

    def punho(c, para, r=0.043, g=0.021):
        d = (Vector(para) - Vector(c)).normalized()
        e = d.to_track_quat("Z", "Y").to_euler()
        ring(w, c, r, g, tuple(math.degrees(a) for a in e))
    # mão de baixo (à esquerda de quem olha)
    blob("p", w, [((0.085, -0.012, 0.078), (0.074, 0.056, 0.062))] + chain([(0.15, -0.016, 0.108), (0.1, -0.014, 0.085)], [(0.036, 0.036, 0.036), (0.06, 0.05, 0.055)], 6)
         + chain([(0.05, 0.0, 0.03), (0.0, -0.02, -0.04), (-0.05, -0.028, -0.09)], [0.05, 0.046, 0.034], 6)
         + chain([(-0.03, -0.022, -0.075), (-0.072, -0.016, -0.108)], [0.028, 0.024], 5) + chain([(-0.05, -0.022, -0.05), (-0.104, -0.014, -0.08)], [0.028, 0.022], 5), voxel=0.0065, it=4)
    punho((0.163, -0.016, 0.108), (0.26, -0.02, 0.15))
    # mão de cima: palma à direita de quem olha e quatro dedos por cima da outra
    blob("p", w, [((-0.066, 0.03, 0.026), (0.075, 0.052, 0.072)), ((-0.05, 0.036, -0.03), (0.06, 0.046, 0.055))] + chain([(-0.15, 0.0, 0.07), (-0.09, 0.022, 0.04)], [(0.042, 0.04, 0.042), (0.062, 0.05, 0.06)], 6), voxel=0.0065, it=4)
    for f, r in ((((-0.055, 0.058, 0.062), (0.0, 0.084, 0.06), (0.05, 0.076, 0.047), (0.084, 0.052, 0.03)), 0.031),
                 (((-0.04, 0.062, 0.012), (0.02, 0.09, 0.002), (0.074, 0.078, -0.012), (0.108, 0.048, -0.026)), 0.032),
                 (((-0.036, 0.058, -0.036), (0.012, 0.084, -0.058), (0.058, 0.07, -0.074), (0.09, 0.042, -0.086)), 0.031),
                 (((-0.04, 0.048, -0.07), (-0.004, 0.068, -0.104), (0.026, 0.056, -0.124), (0.048, 0.032, -0.136)), 0.0285)):
        blob("p", w, chain(spline(f, 4), [r * (1 if k < 10 else 0.94) for k in range(13)], 3), voxel=0.0055, it=2)
    punho((-0.156, -0.002, 0.074), (-0.24, -0.02, 0.14))
    for x, z in ((-0.066, 0.066), (-0.052, 0.018), (-0.05, -0.03)):   # riscos das costas da luva
        tube(l, [(x - 0.045, 0.073, z + 0.004), (x - 0.012, 0.0825, z)], 0.0024)


def sapato():
    """Sapato marrom de cadarço, bico redondo para +Y; o tornozelo entra em cima da origem (chão em z = 0)."""
    c, d, b = mat("couro", (0.42, 0.17, 0.06)), mat("sola", (0.16, 0.07, 0.035)), mat("cadarco", (0.93, 0.87, 0.74))
    blob("p", c, [((0, 0.135, 0.062), (0.074, 0.088, 0.054)), ((0, 0.05, 0.062), (0.06, 0.09, 0.05)), ((0, -0.035, 0.066), (0.057, 0.056, 0.058))]
         + chain([(0, -0.01, 0.08), (0, -0.012, 0.135)], [(0.055, 0.062, 0.04), (0.05, 0.055, 0.02)], 5) + chain([(0, 0.02, 0.11), (0, 0.085, 0.085)], [(0.044, 0.04, 0.026), (0.05, 0.04, 0.03)], 5), voxel=0.0065, it=4)
    s = blob("p", d, [((0, 0.135, 0.016), (0.081, 0.095, 0.02)), ((0, 0.04, 0.016), (0.065, 0.1, 0.02)), ((0, -0.04, 0.018), (0.063, 0.062, 0.022))], voxel=0.006, it=3)
    for v in s.data.vertices:   # sola chata
        v.co.z = max(v.co.z, 0.0)
    for k in range(4):
        y, z = 0.018 + k * 0.024, 0.142 - k * 0.0105
        tube(b, [(-0.034, y - 0.004, z - 0.014), (-0.012, y + 0.002, z), (0.012, y - 0.002, z + 0.001), (0.034, y + 0.004, z - 0.013)], 0.0052)
    for s in (-1, 1):   # laço
        tube(b, [(0, 0.016, 0.148), (0.026 * s, 0.024, 0.162), (0.044 * s, 0.03, 0.15), (0.02 * s, 0.022, 0.145)], 0.0044)
        tube(b, [(0, 0.016, 0.148), (0.03 * s, 0.05, 0.138), (0.05 * s, 0.062, 0.112)], 0.004)


def violao():
    """Violão de cordas de náilon: braço para -X, frente para +Z (fica virada para a plateia). Origem = boca."""
    m, e, f, l, p, w = mat("tampo_claro", (0.93, 0.66, 0.34)), mat("mogno", (0.42, 0.16, 0.07)), mat("jacaranda", (0.17, 0.08, 0.05)), mat("ouro", OURO), mat("preto", PRETO), mat("claro", BRANCO)
    meio = [(-0.112, 0.022), (-0.118, 0.06), (-0.085, 0.098), (-0.035, 0.106), (0.012, 0.088), (0.045, 0.08), (0.085, 0.093), (0.125, 0.13), (0.18, 0.143), (0.225, 0.118), (0.247, 0.06), (0.251, 0.0)]
    fora = [(q[0], q[1]) for q in spline([(x, y, 0) for x, y in meio + [(x, -y) for x, y in meio[-2::-1]]], 5)]
    def esc(k): return [(0.07 + (x - 0.07) * k, y * k) for x, y in fora]
    chapa(e, fora, -0.075, -0.001, 0.006)
    chapa(w, esc(1.004), -0.0055, -0.0005, 0.0006)
    chapa(m, esc(0.985), -0.003, 0.0022, 0.001)
    disco(p, (0, 0, 0.0022), (0, 0, 1), [(0.036, -0.001), (0.036, 0.0006), (0, 0.0007)], 40)
    for r0, r1, mm in ((0.0375, 0.0415, f), (0.0425, 0.0445, w), (0.0455, 0.049, f)):
        lathe(mm, [(r0, 0), (r0, 0.0012), (r1, 0.0012), (r1, 0)], (0, 0, 0.0018), steps=48)
    caixa(f, (0.02, 0.105, 0.009), (0.142, 0, 0.0058), 0.003, 2)   # cavalete
    caixa(w, (0.0035, 0.07, 0.005), (0.137, 0, 0.0115), 0.001, 1)
    chapa(e, [(-0.395, 0.0215), (-0.09, 0.026), (-0.09, -0.026), (-0.395, -0.0215)], -0.018, 0.0035, 0.008)   # braço
    chapa(f, [(-0.397, 0.0215), (-0.035, 0.0265), (-0.035, -0.0265), (-0.397, -0.0215)], 0.003, 0.0088, 0.001)
    for k in range(14):   # trastes na distância certa
        x = -0.395 + 0.532 * (1 - 2 ** (-(k + 1) / 12)) * 0.98
        caixa(l, (0.0016, 0.044 + 0.008 * k / 14, 0.0016), (x, 0, 0.0092), 0.0004, 1)
    for k in (4, 6, 8, 11):
        x = -0.395 + 0.532 * (1 - (2 ** (-(k + 1) / 12) + 2 ** (-k / 12)) / 2) * 0.98
        disco(w, (x, 0, 0.0088), (0, 0, 1), [(0.0042, 0), (0, 0.0005)], 16)
    chapa(f, cantos([(-0.39, 0.02), (-0.41, 0.031), (-0.5, 0.033), (-0.51, 0.018), (-0.503, 0.0), (-0.51, -0.018), (-0.5, -0.033), (-0.41, -0.031), (-0.39, -0.02)], 0.006), -0.016, 0.0015, 0.003)   # mão
    caixa(w, (0.004, 0.044, 0.006), (-0.397, 0, 0.0095), 0.001, 1)
    for i in range(3):
        for s in (-1, 1):
            x = -0.424 - i * 0.029
            lathe(l, [(0.0035, -0.004), (0.0032, 0.009), (0, 0.0095)], (x, 0.017 * s, 0.001), steps=14)
            tube(l, [(x, 0.03 * s, -0.007), (x, 0.046 * s, -0.007)], 0.0024)
            ball(w, (x, 0.052 * s, -0.007), (0.0085, 0.0058, 0.0062), seg=14)
    for k in range(6):
        y = (k - 2.5)
        tube(l if k < 3 else w, [(-0.42 - (k % 3) * 0.029, (0.017 if y > 0 else -0.017), 0.008), (-0.397, y * 0.0068, 0.0132), (0.137, y * 0.0098, 0.0146), (0.146, y * 0.0098, 0.01)], 0.0011 if k < 3 else 0.0008)


PADS = [(-0.128, 0.086, 0.037, 0.042), (0.128, 0.086, 0.037, 0.042), (-0.057, 0.026, 0.049, 0.031), (0.057, 0.026, 0.049, 0.031),
    (-0.122, -0.066, 0.05, 0.031), (0.122, -0.066, 0.05, 0.031), (0, -0.078, 0.037, 0.031)]   # x, y, raio, altura (a mesma lista em instrumentos.gd)


def bateria():
    """Bateria eletrônica de mesa: 7 almofadas redondas (dois pratos altos atrás), painel com visor vermelho e duas baquetas.
    Frente para +Y. Soltos: R0 a R6 (afundam) e BAQ0/BAQ1 (baquetas, com a ponta na origem e o cabo para -Y)."""
    k, k2, bor = mat("preto", (0.075, 0.075, 0.085)), mat("painel", (0.15, 0.15, 0.17)), mat("borracha", (0.035, 0.035, 0.042))
    chapa(k, cantos([(-0.178, -0.13), (0.178, -0.13), (0.178, 0.13), (-0.178, 0.13)], 0.045, 8), -0.034, -0.006, 0.008)
    chapa(k2, cantos([(-0.182, -0.134), (0.182, -0.134), (0.182, 0.134), (-0.182, 0.134)], 0.048, 8), -0.008, 0.017, 0.01)
    for i, (x, y, r, h) in enumerate(PADS):
        lathe(k, [(r + 0.009, 0.015), (r + 0.008, h - 0.011), (r + 0.005, h - 0.008), (r - 0.002, h - 0.008), (0, h - 0.008)], (x, y, 0), steps=48)
        t = lathe(bor, [(r + 0.002, -0.008), (r + 0.002, -0.002), (r, 0), (r * 0.93, 0.0005), (r * 0.92, 0.0), (0, 0.0)], (x, y, h), steps=48)
        t.name = "X_R%d" % i
    # painel: meia-lua na borda de trás
    meia = [(0.066 * math.cos(a), 0.124 - 0.062 * math.sin(a)) for a in [math.pi * q / 20 for q in range(21)]]
    chapa(k, meia[::-1], 0.014, 0.0205, 0.002)
    caixa(mat("visor_v", (0.12, 0.01, 0.015)), (0.044, 0.017, 0.002), (0, 0.108, 0.0205), 0.001, 1)
    lu = mat("visor_l", (1.0, 0.12, 0.1))
    SEG = {"1": "bc", "2": "abged", "0": "abcdef"}
    for n, ch in enumerate("120"):
        cx = -0.013 + n * 0.013
        for sg in SEG[ch]:
            dx, dy, em = {"a": (0, .0055, 1), "g": (0, 0, 1), "d": (0, -.0055, 1), "f": (-.0034, .0028, 0), "b": (.0034, .0028, 0), "e": (-.0034, -.0028, 0), "c": (.0034, -.0028, 0)}[sg]
            caixa(lu, (0.0062, 0.0014, 0.001) if em else (0.0014, 0.005, 0.001), (cx + dx, 0.108 + dy, 0.0218), 0, 1)
    b = mat("prata", PRATA)
    for (x, y) in [(-0.045, 0.112), (-0.034, 0.112), (0.034, 0.112), (0.045, 0.112), (-0.04, 0.098), (-0.029, 0.096), (0.029, 0.096), (0.04, 0.098), (-0.018, 0.088), (-0.006, 0.086), (0.006, 0.086), (0.018, 0.088)]:
        lathe(b, [(0.0034, 0), (0.0034, 0.0022), (0.0026, 0.003), (0, 0.003)], (x, y, 0.0203), steps=14)
    for (x, y) in [(-0.012, 0.077), (0.012, 0.077), (0, 0.072)]:
        lathe(lu if x == 0 else b, [(0.0026, 0), (0.0022, 0.0016), (0, 0.002)], (x, y, 0.0203), steps=12)
    for s in (-1, 1):   # alto-falantes furadinhos dos lados
        for l in range(9):
            for q in range(3):
                x = 0.150 + q * 0.0078 + (l % 2) * 0.0039
                y = -0.004 + l * 0.0066
                if min(math.hypot(x - PADS[1][0], y - PADS[1][1]) - 0.049, math.hypot(x - PADS[5][0], y - PADS[5][1]) - 0.062) > 0 and x < 0.17:
                    lathe(bor, [(0.0027, 0), (0, 0.0004)], (s * x, y, 0.0171), steps=10)
        for y in (-0.095, 0.095):   # pezinhos
            lathe(bor, [(0, -0.042), (0.013, -0.042), (0.015, -0.032), (0, -0.032)], (0.125 * s, y, 0), steps=20)
        disco(b, (0.178 * s, 0.06, -0.002), (s, 0, 0), [(0, 0), (0.0045, 0), (0.0045, 0.008), (0.009, 0.01), (0.009, 0.013), (0, 0.0135)], 16)
    m = mat("madeira_clara", (0.87, 0.68, 0.44))
    for i in (0, 1):
        t = lathe(m, [(0, 0), (0.0045, 0.0015), (0.0062, 0.006), (0.0058, 0.011), (0.0036, 0.016), (0.0042, 0.03), (0.0078, 0.075), (0.0078, 0.218), (0.006, 0.222), (0, 0.222)], (0, 0, 0), (90, 0, 0), steps=20)
        t.name = "X_BAQ%d" % i


def _de_lado(o, c):
    """Vira uma placa (feita de frente, no zero) para o lado: a espessura passa a ser em X."""
    from mathutils import Matrix
    o.data.transform(Matrix.Translation(c) @ Matrix.Rotation(math.radians(90), 4, "Z"))
    return o


def filmadora():
    """Filmadora de fita dos anos 90 (frente para +Y): corpo gordinho, lente com para-sol, alça em cima, visor e a telinha que abre para a esquerda."""
    c, e, p, t = mat("cor_filma", (0.62, 0.64, 0.7)), mat("painel", (0.05, 0.05, 0.065)), mat("prata", PRATA), mat("laranja", (0.95, 0.42, 0.12))
    b, v, k = mat("borracha", (0.09, 0.09, 0.1)), mat("vidro_lente", (0.12, 0.2, 0.42)), mat("tecla", (0.32, 0.33, 0.37))
    lado = lambda m, w, h, esp, raio, x, y, z, b2: _de_lado(placa(m, w, h, esp, raio, (0, 0, 0), b2), (x, y, z))
    lado(c, 0.185, 0.088, 0.074, 0.02, 0, 0, 0.05, 0.007)
    caixa(t, (0.0755, 0.15, 0.007), (0, -0.005, 0.03), 0.002, 2)          # faixa colorida
    lado(mat("cor_filma2", (0.3, 0.31, 0.36)), 0.115, 0.062, 0.012, 0.012, 0.039, -0.018, 0.052, 0.003)       # porta da fita
    lado(e, 0.062, 0.022, 0.0035, 0.006, 0.0452, -0.018, 0.062, 0.001)    # janelinha da fita
    for s in (-1, 1):
        disco(p, (0.0468, -0.018 + 0.016 * s, 0.062), (1, 0, 0), [(0, 0), (0.0062, 0), (0.0058, 0.0008), (0, 0.0008)], 20)
    # lente
    lathe(c, [(0, 0), (0.037, 0), (0.037, 0.02), (0.034, 0.024)], (0, 0.085, 0.052), (-90, 0, 0), steps=48)
    lathe(b, [(0.034, 0.02), (0.034, 0.05), (0.0325, 0.052)], (0, 0.085, 0.052), (-90, 0, 0), steps=48)
    for i in range(24):   # anel de foco serrilhado
        a = math.tau * i / 24
        caixa(b, (0.0035, 0.016, 0.0035), (math.cos(a) * 0.0343, 0.119, 0.052 + math.sin(a) * 0.0343), 0.001, 1)
    lathe(p, [(0.0325, 0.05), (0.0345, 0.052), (0.0345, 0.056), (0.031, 0.057)], (0, 0.085, 0.052), (-90, 0, 0), steps=48)
    lathe(e, [(0.0325, 0.056), (0.039, 0.074), (0.0365, 0.074), (0.0305, 0.057), (0.024, 0.052), (0.02, 0.046)], (0, 0.085, 0.052), (-90, 0, 0), steps=48)
    lathe(v, [(0.0245, 0.048), (0.016, 0.0545), (0, 0.0575)], (0, 0.085, 0.052), (-90, 0, 0), steps=40)
    # alça de cima com microfone
    tube(b, [(0, -0.062, 0.092), (0, -0.06, 0.118), (0, -0.035, 0.128), (0, 0.03, 0.128), (0, 0.058, 0.12), (0, 0.064, 0.092)], 0.0085)
    tube(e, [(0.0, 0.052, 0.14), (0.0, 0.105, 0.14)], 0.0115)
    for i in range(5):
        ring(k, (0, 0.06 + i * 0.01, 0.14), 0.0116, 0.0011, (90, 0, 0))
    caixa(e, (0.012, 0.02, 0.014), (0, 0.058, 0.129), 0.003, 2)
    # visor de trás e bateria
    placa(c, 0.034, 0.032, 0.05, 0.01, (0.014, -0.098, 0.08), 0.003)
    lathe(b, [(0, 0), (0.013, 0), (0.0175, 0.016), (0.0165, 0.02), (0.012, 0.018), (0, 0.012)], (0.014, -0.12, 0.082), (90, 0, 0), steps=32)
    placa(e, 0.06, 0.058, 0.026, 0.01, (0, -0.1, 0.036), 0.004)
    # botão vermelho, luz de gravando e chaves
    disco(p, (0.024, -0.094, 0.0635), (0, -1, 0.35), [(0, 0), (0.0105, 0), (0.0105, 0.002), (0, 0.002)], 28)
    disco(mat("rec", (0.9, 0.08, 0.07)), (0.024, -0.0955, 0.0642), (0, -1, 0.35), [(0, 0), (0.0082, 0), (0.0076, 0.003), (0.004, 0.0042), (0, 0.0045)], 28)
    for i in range(3):
        caixa(k, (0.009, 0.014, 0.004), (-0.022 + i * 0.014, -0.052, 0.0955), 0.0015, 2)
    antes = list(bpy.context.scene.objects)
    ball(mat("luz_rec", (0.35, 0.03, 0.03)), (-0.022, 0.094, 0.088), 0.0062, seg=18)
    join("X_Luz", novos(antes), (0, 0, 0))
    # tira de couro para a mão direita
    fita = [(0.05, 0.062, 0.05), (0.066, 0.03, 0.05), (0.07, -0.015, 0.05), (0.066, -0.058, 0.05), (0.046, -0.082, 0.05)]
    for dz in (-0.012, -0.004, 0.004, 0.012):
        tube(b, [(x, y, z + dz) for x, y, z in fita], 0.0045)
    texto(p, "8mm", 0.013, (0.0392, 0.056, 0.073), (90, 0, 90))
    # telinha: abre para a esquerda, virada para quem filma
    antes = list(bpy.context.scene.objects)
    placa(c, 0.158, 0.094, 0.011, 0.008, (-0.122, -0.044, 0.056), 0.003)
    placa(e, 0.149, 0.0855, 0.002, 0.004, (-0.122, -0.0498, 0.056), 0.0006)
    tube(e, [(-0.041, -0.044, 0.018), (-0.041, -0.044, 0.094)], 0.0075)
    for i in range(4):
        disco(k, (-0.09 - i * 0.022, -0.044, 0.1034), (0, 0, 1), [(0, 0), (0.0045, 0), (0.004, 0.0015), (0, 0.0016)], 14)
    join("X_Painel", novos(antes), (-0.041, -0.044, 0.056))
    q = quadro(mat("tela", (0.6, 0.8, 0.6)), -0.1925, -0.0515, 0.0165, 0.0958, -0.0512)
    for w in q.data.vertices:
        w.co.x += 0.041; w.co.y += 0.044; w.co.z -= 0.056
    q.parent = bpy.data.objects["X_Painel"]


def fita():
    """Fitinha da filmadora: deitada em pé, etiqueta para quem segura (-Y)."""
    e, k, p, b = mat("fita_corpo", (0.13, 0.13, 0.16)), mat("fita_escura", (0.03, 0.03, 0.04)), mat("prata", PRATA), mat("fita_etiqueta", (0.95, 0.92, 0.82))
    placa(e, 0.13, 0.078, 0.021, 0.007, (0, 0, 0), 0.0025)
    placa(k, 0.074, 0.026, 0.001, 0.005, (0, -0.0108, -0.017), 0.0003)          # janelinha
    for s in (-1, 1):
        disco(p, (0.021 * s, -0.0112, -0.017), (0, -1, 0), [(0, 0), (0.0095, 0), (0.0088, 0.0012), (0.005, 0.0012), (0.0045, 0.0004), (0, 0.0004)], 28)
        for i in range(6):
            a = math.tau * i / 6
            caixa(k, (0.0022, 0.0012, 0.0022), (0.021 * s + math.cos(a) * 0.0045, -0.0122, -0.017 + math.sin(a) * 0.0045), 0.0003, 1)
        disco(k, (0.056 * s, -0.0106, -0.031), (0, -1, 0), [(0, 0), (0.003, 0), (0.0024, 0.0008), (0, 0.0009)], 14)
    placa(b, 0.112, 0.03, 0.001, 0.003, (0, -0.0108, 0.019), 0.0003)            # etiqueta
    placa(mat("laranja", (0.95, 0.42, 0.12)), 0.112, 0.006, 0.0012, 0.002, (0, -0.0111, 0.0305), 0.0002)
    placa(b, 0.112, 0.03, 0.001, 0.003, (0, 0.0108, 0.004), 0.0003)
    for i in range(5):                                                          # ranhuras de segurar
        caixa(k, (0.0015, 0.0216, 0.02), (0.0585 + i * 0.0016 - 0.003, 0, -0.012), 0.0004, 1)


def livro():
    """Livro aberto, páginas para quem segura (-Y). O jogo pinta "capa" com a cor de cada livro."""
    cp, c2, pg, li, ou = mat("capa", (0.48, 0.16, 0.13)), mat("capa_escura", (0.3, 0.1, 0.08)), mat("folha_livro", (0.96, 0.92, 0.82)), mat("tinta_livro", (0.45, 0.38, 0.33)), mat("ouro", OURO)
    H, W = 0.2, 0.142
    f = lambda t: -0.004 - 0.016 * math.sin(min(1, t * 1.15) * math.pi) ** 0.7 * (1 - t * .55) - 0.006 * (1 - t)   # barriga da folha
    for s in (-1, 1):
        placa(cp, W + .004, H + .012, .0045, .006, (s * (W / 2 + .004), .0075, 0), .0015)
        for k in range(4):   # blocos de folhas em degraus
            n = 18
            top = [(s * (.001 + (W - .004 - k * .0012) * i / n), f(i / n) * (1 - k * .2)) for i in range(n + 1)]
            h = H / 2 - k * .0008
            malha(pg, [[(x, y, z) for x, y in top] for z in ((h, -h) if s > 0 else (-h, h))])
        base = [(s * (.001 + (W - .004) * i / 18), f(i / 18)) for i in range(19)]
        for z in (-H / 2, H / 2):
            malha(pg, [[(x, y, z) for x, y in base], [(x, .0055, z) for x, y in base]][::(1 if (z > 0) == (s > 0) else -1)])
        malha(pg, [[(base[-1][0], f(1), z) for z in (-H / 2, H / 2)], [(base[-1][0], .0055, z) for z in (-H / 2, H / 2)]][::(1 if s > 0 else -1)])
        for r in range(11):   # linhas de texto
            z = H / 2 - .024 - r * .0142
            fim = .86 if r % 5 != 4 else .55
            pts = [(s * (.001 + (W - .004) * t), f(t) - .0011, z) for t in ([.14 + (fim - .14) * i / 8 for i in range(9)] if s > 0 else [1 - .14 - (fim - .14) * i / 8 for i in range(9)])]
            tube(li, pts, .0008)
    tube(c2, [(0, .0085, -H / 2 - .006), (0, .0085, H / 2 + .006)], .0065)
    for z in (-.07, -.025, .025, .07):
        ring(ou, (0, .0085, z), .0066, .0009, (0, 0, 0))
    placa(ou, .062, .04, .001, .004, (.075, .0102, .045), .0003)
    tube(mat("marcador", (.75, .1, .1)), [(.004, -.009, H / 2), (.006, -.012, .02), (.004, -.012, -H / 2), (.008, -.006, -H / 2 - .035)], .0022)


TODOS = [livro, fita, filmadora, sapato, luvas_juntas, luva, celular, sax, flauta, ocarina, escaleta, keytar, violao, bateria]
if __name__ == "__main__":
    quais = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for f in TODOS:
        if not quais or f.__name__ in quais:
            clear()
            f()
            salva(f.__name__)
