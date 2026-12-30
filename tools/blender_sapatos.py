"""Calçados do Personalizar e a barra da calça comprida. O pé do boneco some e o sapato entra no lugar (toon.gd, _calca).
Uso: blender -b --factory-startup -P tools/blender_sapatos.py [-- tenis bota social pantufa barra]
Espaço: tornozelo na origem, bico em +Y (vira -Z no Godot), sola em z = -0,078. Materiais: sapato, sola, forro, calca (cor do jogo); cor_* = fixa."""
import math
import os
import sys

import bpy
import numpy as np

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "poker", "assets", "models")
CHAO = -0.078
M = {}


def mat(nome, cor):
    if nome not in M:
        m = bpy.data.materials.new(nome)
        m.use_nodes = True
        m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*cor, 1)
        M[nome] = m
    return M[nome]


def malha(m, aneis, fecha=True, tampa=(False, False)):
    """Pele por cima de anéis de pontos (todos com o mesmo número)."""
    n = len(aneis[0])
    v = [tuple(p) for a in aneis for p in a]
    f = []
    for i in range(len(aneis) - 1):
        for k in range(n if fecha else n - 1):
            q = (k + 1) % n
            f.append((i * n + k, i * n + q, (i + 1) * n + q, (i + 1) * n + k))
    if tampa[0]:
        f.append(tuple(reversed(range(n))))
    if tampa[1]:
        f.append(tuple(range((len(aneis) - 1) * n, len(aneis) * n)))
    me = bpy.data.meshes.new("p")
    me.from_pydata(v, [], f)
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
        p.use_smooth = True
    o.select_set(False)
    return o


def tubo(m, pts, r, n=8):
    pts = [np.array(p, float) for p in pts]
    an = []
    for i, p in enumerate(pts):
        d = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]
        d /= np.linalg.norm(d)
        a = np.cross(d, (0, 0, 1) if abs(d[2]) < 0.9 else (1, 0, 0))
        a /= np.linalg.norm(a)
        b = np.cross(d, a)
        q = r[i] if isinstance(r, (list, tuple)) else r
        an.append([p + (a * math.cos(math.tau * k / n) + b * math.sin(math.tau * k / n)) * q for k in range(n)])
    return malha(m, an, True, (True, True))


def suave(xs, ys, x):
    """Curva macia (Catmull-Rom monótona) pelos pontos."""
    xs, ys = np.array(xs, float), np.array(ys, float)
    d = np.gradient(ys, xs)
    i = np.clip(np.searchsorted(xs, x) - 1, 0, len(xs) - 2)
    h = xs[i + 1] - xs[i]
    t = np.clip((x - xs[i]) / h, 0, 1)
    return (2 * t**3 - 3 * t**2 + 1) * ys[i] + (t**3 - 2 * t**2 + t) * h * d[i] + (-2 * t**3 + 3 * t**2) * ys[i + 1] + (t**3 - t**2) * h * d[i + 1]


class Forma:
    """Fôrma do pé: meia largura e altura do peito em cada y; calcanhar e bico redondos."""

    def __init__(s, ys, larg, alto, base):
        s.ys, s.l, s.a, s.base = ys, larg, alto, base
        s.y0, s.y1 = ys[0], ys[-1]

    def w(s, y, folga=0.0):
        u = (y - s.y0) / (s.y1 - s.y0)
        ponta = min(1, max(0, u) / 0.16), min(1, max(0, 1 - u) / 0.27)
        r = math.sqrt(max(0, 1 - (1 - ponta[0]) ** 2)) * math.sqrt(max(0, 1 - (1 - ponta[1]) ** 2.1))
        return float(suave(s.ys, s.l, y)) * r + folga * min(1, r * 3)

    def topo(s, y):
        u = (y - s.y0) / (s.y1 - s.y0)
        r = min(1, max(0, 1 - u) / 0.2)
        q = min(1, max(0, u) / 0.07)
        return s.base + (float(suave(s.ys, s.a, y)) - s.base) * math.sqrt(max(0, 1 - (1 - r) ** 2.4)) * math.sqrt(max(0, 1 - (1 - q) ** 2)) ** 0.5

    def fatias(s, n=34, de=0.0, ate=1.0):
        return [s.y0 + (s.y1 - s.y0) * (de + (ate - de) * (0.5 - 0.5 * math.cos(math.pi * i / (n - 1)))) for i in range(n)]

    def casca(s, m, folga=0.0, de=0.0, ate=1.0, sobe=1.0, n=34):
        an = []
        for y in s.fatias(n, de, ate):
            w, t = s.w(y, folga), s.base + (s.topo(y) - s.base) * sobe + folga
            an.append([(w * math.copysign(abs(math.cos(a)) ** 0.8, math.cos(a)), y, s.base - 0.004 + (t - s.base + 0.004) * abs(math.sin(a)) ** 0.8) for a in [math.pi * k / 22 for k in range(23)]])
        return malha(m, an, True, (True, True))

    def chapa(s, m, z0, z1, folga, de=0.0, ate=1.0, bisel=0.004):
        """Sola: o contorno da fôrma, engrossado, com a quina quebrada."""
        ys = s.fatias(40, de, ate)
        c = [(s.w(y, folga), y) for y in ys]
        c = c + [(-x, y) for x, y in reversed(c)]
        cy = (ys[0] + ys[-1]) / 2
        kx, ky = 1 + folga / 0.06, 1 + folga * 2 / (ys[-1] - ys[0])
        c = [(x, cy + (y - cy) * ky) for x, y in c]
        def an(e, z):
            return [(x * (1 - e / 0.05), cy + (y - cy) * (1 - e / 0.12), z) for x, y in c]
        return malha(m, [an(bisel, z0), an(0, z0 + bisel), an(0, z1 - bisel), an(bisel, z1)], True, (True, True))


def anel(m, rx, ry, z, g, cy=0.0, cai=0.0, n=40, gz=None):
    """Colarinho acolchoado em volta do tornozelo; cai = quanto a frente fica mais baixa que atrás."""
    an = []
    for i in range(n + 1):
        a = math.tau * i / n
        c = np.array((math.cos(a) * rx, cy + math.sin(a) * ry, z - cai * math.sin(a)))
        d = np.array((math.cos(a), math.sin(a), 0))
        an.append([c + d * math.cos(b) * g + np.array((0, 0, math.sin(b) * (gz or g))) for b in [math.tau * k / 12 for k in range(12)]])
    return malha(m, an)


def cano(m, prof, cy=0.0, oval=1.0, n=40):
    """Volta em torno do tornozelo: prof = [(raio, z)]."""
    return malha(m, [[(math.cos(math.tau * k / n) * r, cy + math.sin(math.tau * k / n) * r * oval, z) for k in range(n)] for r, z in prof])


def cadarco(f, m, ys, larg, r=0.0042, laco=True, ilhos=None):
    """Cadarço de verdade: cruza de um lado ao outro por cima da língua, com laço no alto."""
    for i, y in enumerate(ys):
        z = f.topo(y)
        w = larg * (1 - 0.06 * i)
        for s in (-1, 1):
            y2 = y + 0.0085
            pts = [(s * w * (1 - 2 * t), y + (y2 - y) * t, f.topo(y + (y2 - y) * t) + 0.0035 + 0.003 * math.sin(math.pi * t) - 0.55 * (w * (1 - 2 * t)) ** 2 / 0.05) for t in [k / 8 for k in range(9)]]
            tubo(m, pts, r)
            if ilhos:
                bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=6, radius=0.0052, location=pts[0])
                o = bpy.context.object
                o.data.materials.append(ilhos)
                bpy.ops.object.shade_smooth()
    if laco:
        y = ys[0] - 0.004
        z = f.topo(y) + 0.008
        for s in (-1, 1):
            tubo(m, [(0, y, z), (0.014 * s, y + 0.004, z + 0.01), (0.03 * s, y + 0.01, z + 0.006), (0.031 * s, y + 0.016, z - 0.004), (0.015 * s, y + 0.012, z - 0.001), (0, y + 0.004, z)], r * 0.95)
            tubo(m, [(0, y, z), (0.012 * s, y + 0.016, z - 0.001), (0.021 * s, y + 0.032, z - 0.013)], r * 0.9)
        bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=r * 1.7, location=(0, y + 0.002, z + 0.001))
        bpy.context.object.data.materials.append(m)
        bpy.ops.object.shade_smooth()


YS = (-0.08, -0.04, 0.0, 0.04, 0.08, 0.125, 0.185)


def tenis():
    sap, sola, bor, forro, cad = mat("sapato", (.8, .15, .15)), mat("sola", (.9, .9, .88)), mat("cor_borracha", (.96, .95, .9)), mat("cor_forro", (.86, .85, .82)), mat("cor_cadarco", (.98, .97, .94))
    f = Forma(YS, (.043, .046, .047, .05, .056, .057, .05), (.012, .012, .01, .0, -.016, -.03, -.036), -.056)
    f.casca(sap)
    f.casca(bor, 0.0028, 0.8, 1.0, 0.82)                      # biqueira de borracha
    f.chapa(bor, CHAO + 0.004, -0.05, 0.005)                    # entressola alta
    f.chapa(sola, CHAO, CHAO + 0.009, 0.0065, bisel=0.002)      # solado
    f.chapa(sap, -0.0665, -0.0625, 0.0063, bisel=0.001)         # friso da cor do tênis
    cano(sap, [(.0465, -.04), (.0465, -.015), (.044, .012)], -0.004, 1.09)
    anel(sap, .042, .046, .012, .0115, -0.004, 0.004)
    cano(forro, [(.036, .018), (.034, -.01), (.0, -.012)], -0.004, 1.08)
    lin = [(x, y, f.topo(y) + d) for y, d in ((0.032, 0.022), (0.045, 0.006), (0.075, 0.003), (0.098, 0.0015)) for x in (0,)]   # língua
    for k in (-0.012, 0, 0.012):
        tubo(sap, [(k, y, z - abs(k) * 0.15) for _, y, z in lin], [0.009, 0.0095, 0.009, 0.006], 10)
    cadarco(f, cad, (0.05, 0.066, 0.082, 0.098), 0.0265)
    for s in (-1, 1):                                             # duas listras inclinadas de cada lado
        for q in (0, 0.02):
            pts = []
            for t in [k / 7 for k in range(8)]:
                y = 0.022 + q + 0.02 * (1 - t)
                z = -0.05 + 0.046 * t
                h = (z - f.base + 0.004) / (f.topo(y) - f.base + 0.004)
                pts.append((s * (f.w(y) * math.cos(math.asin(min(1, max(0, h) ** 1.25))) ** 0.8 + 0.0005), y, z))
            tubo(bor, pts, 0.0044, 6)
    tubo(bor, [(0, -0.0825, -0.045), (0, -0.0835, -0.02), (0, -0.0765, 0.006)], [0.009, 0.009, 0.008])   # reforço do calcanhar


def bota():
    sap, sola, forro, cad, il = mat("sapato", (.5, .28, .12)), mat("sola", (.12, .08, .06)), mat("cor_la", (.93, .87, .74)), mat("cor_cordao", (.93, .72, .3)), mat("cor_ilhos", (.85, .66, .3))
    f = Forma(YS, (.045, .048, .049, .052, .058, .06, .054), (.02, .02, .018, .008, -.01, -.02, -.026), -.054)
    f.casca(sap)
    f.casca(sap, 0.003, 0.76, 1.0, 0.98)                        # biqueira costurada por cima
    f.chapa(sola, -0.07, -0.05, 0.006)
    for k in range(6):                                            # tratores da sola
        y = -0.066 + k * 0.0445 if k < 5 else 0.152
        w = f.w(y, 0.004)
        malha(sola, [[(x * w, y + d, z) for x, d in ((-1, -.013), (1, -.013), (1, .013), (-1, .013))] for z in (CHAO, -0.066)], True, (True, True))
    f.chapa(mat("cor_vira", (.86, .6, .28)), -0.0525, -0.048, 0.0045, bisel=0.0012)   # vira com linha clara
    cano(sap, [(.05, -.02), (.0505, .01), (.049, .035), (.0505, .058), (.0525, .066), (.0535, .07), (.05, .073), (.046, .07)], -0.004, 1.04)
    anel(forro, .0475, .0495, .072, .0098, -0.004)               # lã aparecendo na boca
    cano(forro, [(.044, .074), (.042, .05), (0, .048)], -0.004, 1.04)
    cadarco(f, cad, (0.056, 0.073, 0.09), 0.026, 0.0045, False, il)
    for i, z in enumerate((0.02, 0.036, 0.052)):                  # cadarço subindo pelo cano
        for s in (-1, 1):
            pts = [(s * 0.021 * (1 - 2 * t), -0.004 + math.sqrt(max(0, 0.0555 ** 2 - (0.021 * (1 - 2 * t)) ** 2)), z + 0.01 * t) for t in [k / 6 for k in range(7)]]
            tubo(cad, pts, 0.0045)
            bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=6, radius=0.0055, location=pts[0])
            bpy.context.object.data.materials.append(il)
            bpy.ops.object.shade_smooth()
    for s in (-1, 1):
        tubo(cad, [(0, .053, .064), (.013 * s, .06, .072), (.028 * s, .057, .067), (.026 * s, .055, .058), (0, .053, .063)], 0.0042)
    tubo(sap, [(0, -0.054, 0.045), (0, -0.069, 0.066), (0, -0.0645, 0.084), (0, -0.054, 0.076)], 0.0055)   # puxador atrás


def social():
    sap, sola, forro, cad = mat("sapato", (.08, .06, .05)), mat("sola", (.05, .04, .035)), mat("cor_forro_social", (.62, .4, .24)), mat("cor_cadarco_esc", (.05, .045, .04))
    f = Forma(YS, (.04, .042, .043, .045, .05, .049, .038), (.004, .004, .0, -.009, -.025, -.037, -.045), -.061)
    f.casca(sap)
    f.casca(sap, 0.0024, 0.72, 1.0, 0.99)                       # biqueira
    f.chapa(sola, -0.069, -0.0585, 0.0045, bisel=0.002)
    f.chapa(sola, CHAO, -0.066, 0.002, 0.0, 0.34, 0.0015)        # salto
    cano(sap, [(.043, -.045), (.043, -.02), (.041, .002)], -0.004, 1.09)
    anel(sap, .039, .043, .002, .0062, -0.004, 0.006)
    cano(forro, [(.036, .006), (.034, -.014), (0, -.016)], -0.004, 1.08)
    for k in (-0.01, 0, 0.01):
        tubo(sap, [(k, 0.034, 0.008), (k, 0.046, -0.007), (k, 0.075, -0.019)], [0.0075, 0.008, 0.006], 10)
    cadarco(f, cad, (0.05, 0.063, 0.076), 0.019, 0.0032)
    brilho = mat("cor_costura", (.3, .22, .16))
    y = f.y0 + (f.y1 - f.y0) * 0.735                               # costura da biqueira, com furinhos
    for q in (0, 0.0055):
        pts = [(f.w(y - q, 0.0024) * math.copysign(abs(math.cos(a)) ** 0.8, math.cos(a)), y - q, f.base + (f.topo(y - q) + 0.003 - f.base) * abs(math.sin(a)) ** 0.8) for a in [math.pi * (0.12 + 0.76 * k / 14) for k in range(15)]]
        tubo(brilho, pts, 0.0013, 6)


def pantufa():
    sap, sola, pelo = mat("sapato", (.3, .05, .1)), mat("sola", (.2, .03, .07)), mat("cor_pelucia", (.97, .93, .85))
    f = Forma(YS, (.046, .05, .052, .055, .061, .063, .058), (-.022, -.012, .004, .012, .004, -.008, -.02), -.062)
    f.casca(sap)
    f.chapa(sola, CHAO, -0.058, 0.0045, bisel=0.006)
    # gola fofa: rolinho de pelúcia com gomos, mais alta na frente
    n = 15
    for i in range(n):
        a = math.tau * i / n
        s = math.sin(a)
        bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, radius=0.0165, location=(math.cos(a) * .043, -0.006 + s * .049, 0.004 + 0.013 * s))
        o = bpy.context.object
        o.scale = (1.0, 1.0, 0.9)
        o.data.materials.append(pelo)
        bpy.ops.object.shade_smooth()
    cano(pelo, [(.044, .004), (.04, -.004), (0, -.006)], -0.006, 1.1)


def barra(longa=False, sino=0.0):
    """Barra da calça: desce da canela, abre um pouco e quebra em cima do sapato, com a dobra virada para dentro."""
    cal = mat("calca", (.2, .25, .4))
    n = 36
    def an(r, z, q):
        r += sino * max(0.0, min(1.0, (.15 - z) / .16)) ** 1.7   # boca de sino: abre do joelho para baixo
        return _an(r, z, q)
    def _an(r, z, q):   # q = quanto a beirada acompanha o pé (frente mais alta, atrás mais baixa)
        return [(math.cos(math.tau * k / n) * r * 0.98, math.sin(math.tau * k / n) * r * 1.03 + 0.003 * q, z + 0.007 * q * math.sin(math.tau * k / n) + 0.0012 * q * math.cos(3 * math.tau * k / n)) for k in range(n)]
    malha(cal, ([an(.0345, .262, 0), an(.0385, .235, 0), an(.0385, .20, 0), an(.0385, .16, 0), an(.0385, .135, 0), an(.0385, .11, 0), an(.0385, .09, 0)] if longa else [an(.030, .1, 0), an(.0362, .088, 0)]) + [an(.0376, .066, 0), an(.0385, .045, 0), an(.0415, .025, .2), an(.0445, .013, .4), an(.0452, .008, .5), an(.0438, .003, .6), an(.048, -.006, .8), an(.0525, -.018, 1), an(.0535, -.021, 1), an(.0525, -.0235, 1), an(.049, -.021, 1), an(.044, -.004, .7), an(.03, .012, 0)])
    me = bpy.context.scene.objects[0].data   # desenho do tecido no mesmo tamanho do resto da calça (azulejo de 6 cm)
    uv = me.uv_layers.new(name="UVMap")
    for p in me.polygons:
        us = [math.atan2(me.vertices[me.loops[i].vertex_index].co.x, me.vertices[me.loops[i].vertex_index].co.y) / math.tau for i in p.loop_indices]
        for i, u in zip(p.loop_indices, us):
            uv.data[i].uv = ((u + (1 if max(us) - u > 0.5 else 0)) * 4, me.vertices[me.loops[i].vertex_index].co.z / 0.06)


def barra_longa():
    """A mesma barra subindo até o joelho: para ave, que tem a calça curta."""
    barra(True)


def barra_sino():
    """Boca de sino: justa no joelho e bem aberta em cima do sapato."""
    barra(True, .030)


ALL = {f.__name__: f for f in (tenis, bota, social, pantufa, barra, barra_longa, barra_sino)}
for nome in (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ALL):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    M.clear()
    ALL[nome]()
    obs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    bpy.ops.object.join()
    o = bpy.context.object
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "corpo_%s.glb" % (nome if nome.startswith("barra") else "sapato_" + nome)), export_format="GLB", export_apply=True, export_yup=True)
    print("ok", nome, len(o.data.polygons), "faces, z", min(v.co.z for v in o.data.vertices))
