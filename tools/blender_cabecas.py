"""Cabeças novas dos bichos: bem mais cartoon. Cada uma é uma escultura só (as bolas são fundidas e alisadas).

Uso: "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_cabecas.py [-- nome,nome]
Saída: poker/assets/models/cabeca_<bicho>.glb
Espaço da cabeça: origem no pescoço, centro da cabeça em z = 0,2, frente = +Y (vira -Z no Godot), metros.
Nós que o toon.gd anima: Olho_E/Olho_D (com Pupila_E/Pupila_D dentro), Sobr_E/Sobr_D (sobrancelhas),
Boca (vazio: lugar e largura da boca que fala), Chapeu (some quando a pessoa põe outro chapéu), Orelha_E/Orelha_D.
A cor vem do próprio material; "pele" troca se o jogador escolher outra cor.
"""
import math
import os
import sys
import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "poker", "assets", "models")
_mats = {}
BLACK, WHITE = (0.03, 0.03, 0.035), (0.98, 0.98, 0.97)


def lin(c):
    return tuple((x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4) for x in c)


def mat(name, color):
    if name not in _mats:
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*lin(color), 1)
        _mats[name] = m
    return _mats[name]


def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _mats.clear()


def link(name, bm, m, smooth=True):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    me.materials.append(m)
    for p in me.polygons:
        p.use_smooth = smooth
    return o


def _sph(bm, c, r, rot=(0, 0, 0), seg=20):
    r = (r, r, r) if isinstance(r, (int, float)) else r
    mx = Matrix.Translation(c) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4() @ Matrix.Diagonal((*r, 1))
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=max(8, seg // 2), radius=1, matrix=mx)


def chain(pts, rad, n=7):
    """Bolas ao longo de uma curva (orelha, chifre, bico, cabelo...). pts = pontos; rad = raio em cada ponto."""
    out = []
    for i in range(len(pts) - 1):
        a, b = Vector(pts[i]), Vector(pts[i + 1])
        for k in range(n + (1 if i == len(pts) - 2 else 0)):
            t = k / n
            ra, rb = rad[i], rad[i + 1]
            if isinstance(ra, tuple) != isinstance(rb, tuple):   # um raio só vale para os três eixos
                ra = ra if isinstance(ra, tuple) else (ra,) * 3
                rb = rb if isinstance(rb, tuple) else (rb,) * 3
            r = tuple(x + (y - x) * t for x, y in zip(ra, rb)) if isinstance(ra, tuple) else ra + (rb - ra) * t
            out.append((tuple(a.lerp(b, t)), r))
    return out


def blob(name, m, parts, voxel=0.009, it=6, keep=0.4):
    """Funde as bolas numa superfície só e alisa (cara de massinha)."""
    bm = bmesh.new()
    for p in parts:
        _sph(bm, *p)
    o = link(name, bm, m)
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    o.data.remesh_voxel_size = voxel
    bpy.ops.object.voxel_remesh()
    sm = o.modifiers.new("s", "SMOOTH")
    sm.factor = 0.6
    sm.iterations = it
    d = o.modifiers.new("d", "DECIMATE")
    d.ratio = keep
    for md in list(o.modifiers):
        bpy.ops.object.modifier_apply(modifier=md.name)
    for p in o.data.polygons:
        p.use_smooth = True
    o.select_set(False)
    return o


def pintar(o, m, f):
    """Pinta com o material m a região onde f(ponto) > 0, cortando a malha na borda (contorno liso, sem peça colada por cima)."""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    val = {v: f(v.co) for v in bm.verts}
    new = set()
    for e in [e for e in bm.edges if val[e.verts[0]] * val[e.verts[1]] < 0]:
        a, b = e.verts
        t = val[a] / (val[a] - val[b])
        if 0.02 < t < 0.98:
            _, nv = bmesh.utils.edge_split(e, a, t)
            val[nv] = 0.0
            new.add(nv)
    for fc in list(bm.faces):
        vs = [v for v in fc.verts if v in new]
        if len(vs) == 2 and not any(set(e.verts) == set(vs) for e in fc.edges):
            bmesh.utils.face_split(fc, vs[0], vs[1])
    names = [x.name for x in o.data.materials]
    if m.name not in names:
        o.data.materials.append(m)
        names.append(m.name)
    k = names.index(m.name)
    for fc in bm.faces:
        if sum(val[v] for v in fc.verts) > 0:
            fc.material_index = k
        fc.smooth = True
    bm.to_mesh(o.data)
    bm.free()
    return o


def elipse(x, z, rx, rz, ang=0.0, frente=True):
    """Região em forma de elipse vista de frente (para usar no pintar)."""
    ca, sa = math.cos(math.radians(ang)), math.sin(math.radians(ang))

    def f(v):
        if frente and v.y < -0.02:
            return -1.0
        dx, dz = v.x - x, v.z - z
        return 1.0 - math.hypot((dx * ca + dz * sa) / rx, (-dx * sa + dz * ca) / rz)
    return f


def uniao(*fs):
    return lambda v: max(f(v) for f in fs)


def ball(m, c, r, rot=(0, 0, 0), name="p", seg=20):
    bm = bmesh.new()
    _sph(bm, c, r, rot, seg)
    return link(name, bm, m)


def lathe(m, prof, c=(0, 0, 0), rot=(0, 0, 0), warp=None, name="p", steps=32):
    bm = bmesh.new()
    rings = []
    for (r, z) in prof:
        ring = []
        for s in range(steps):
            a = 2 * math.pi * s / steps
            v = Vector((math.cos(a) * r, math.sin(a) * r, z))
            if warp:
                v = warp(v)
            ring.append(bm.verts.new(v))
        rings.append(ring)
    for i in range(len(rings) - 1):
        for s in range(steps):
            t = (s + 1) % steps
            bm.faces.new((rings[i][s], rings[i][t], rings[i + 1][t], rings[i + 1][s]))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.transform(Matrix.Translation(c) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4())
    return link(name, bm, m)


def tube(m, pts, r, name="p"):
    """Fio liso passando pelos pontos (sorriso, bigode, óculos, brinco)."""
    cu = bpy.data.curves.new(name, "CURVE")
    cu.dimensions = "3D"
    cu.bevel_depth = r
    cu.bevel_resolution = 2
    cu.use_fill_caps = True
    sp = cu.splines.new("NURBS")
    sp.points.add(len(pts) - 1)
    for i, p in enumerate(pts):
        sp.points[i].co = (*p, 1)
    sp.use_endpoint_u = True
    sp.order_u = 3
    o = bpy.data.objects.new(name, cu)
    bpy.context.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.convert(target="MESH")
    o = bpy.context.active_object
    o.data.materials.append(m)
    for p in o.data.polygons:
        p.use_smooth = True
    o.select_set(False)
    return o


def ring(m, c, R, r, rot=(90, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, major_segments=28, minor_segments=6, location=c,
                                     rotation=[math.radians(a) for a in rot])
    o = bpy.context.active_object
    bpy.ops.object.transform_apply(location=True, rotation=True)
    o.data.materials.append(m)
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def tooth(m, c, w, h, d=0.014, rot=(0, 0, 0)):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1, matrix=Matrix.Diagonal((w, d, h, 1)))
    bmesh.ops.bevel(bm, geom=bm.edges[:] + bm.verts[:], offset=min(w, h, d) * 0.3, segments=2, affect="EDGES")
    bm.transform(Matrix.Translation(c) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4())
    return link("p", bm, m)


def join(name, objs, origin=(0, 0, 0)):
    objs = [o for o in objs if o is not None]
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    o = objs[0]
    o.name = name
    o.data.transform(Matrix.Translation(-Vector(origin)))
    o.location = origin
    o.select_set(False)
    return o


def eye(side, c, r, iris=None, sc=(1, 0.75, 1.15), lid=None, lid_c=0.5, pupil=0.36, look=(0, 0), lash=False, low=False, slit=False):
    """Olho com pupila que anda. lid = cor da pálpebra; lid_c = quanto cobre (0..1); look = vesguice."""
    s = "E" if side < 0 else "D"
    white, black = mat("olho", WHITE), mat("preto", BLACK)
    parts = [ball(white, (0, 0, 0), (r * sc[0], r * sc[1], r * sc[2]), seg=28)]
    if lid:
        k = r * 1.07
        bm = bmesh.new()
        _sph(bm, (0, 0, 0), (k * sc[0], k * sc[1], k * sc[2]), seg=28)
        cutz = k * sc[2] * (1 - 2 * lid_c)
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, cutz), plane_no=(0.0, 0.25, 1), clear_inner=True)
        parts.append(link("p", bm, lid))
        if low:
            bm = bmesh.new()
            _sph(bm, (0, 0, 0), (k * sc[0], k * sc[1], k * sc[2]), seg=28)
            bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, -k * sc[2] * 0.55), plane_no=(0, 0.2, 1), clear_outer=True)
            parts.append(link("p", bm, lid))
    if lash:
        for k in range(3):
            a = math.radians(35 + k * 28)
            x, z = math.cos(a) * r * sc[0] * side, math.sin(a) * r * sc[2]
            parts.append(tube(black, [(x * 0.95, r * 0.3, z * 0.95), (x * 1.2, r * 0.55, z * 1.15), (x * 1.45, r * 0.6, z * 1.42)], r * 0.05))
    o = join("Olho_" + s, parts, (0, 0, 0))
    o.location = c
    y = r * sc[1]
    lx, lz = look[0] * r * 0.4, look[1] * r * 0.4
    pp = []
    if iris:
        pp.append(ball(iris, (lx, y * 0.72, lz), (r * 0.62, y * 0.36, r * 0.66)))
        pupil *= 0.95
    pp.append(ball(black, (lx, y * 0.88, lz), (r * pupil * (0.35 if slit else 1), y * 0.3, r * pupil * 1.15)))
    pp.append(ball(white, (lx + r * 0.13, y * 1.14, lz + r * 0.17), r * 0.1, seg=10))
    p = join("Pupila_" + s, pp)
    p.parent = o
    return o


def brow(side, c, w, h, m, tilt=0, thick=0.5):
    s = "E" if side < 0 else "D"
    o = blob("Sobr_" + s, m, chain([(-w, 0, -h * 0.4), (0, 0.01, h * 0.4), (w, 0, -h * 0.3)], [h * 0.35, h * thick, h * 0.35], 6), voxel=0.005, it=3)
    o.location = c
    o.rotation_euler = (0, math.radians(tilt * side), 0)
    return o


def ear(side, objs, at):
    return join("Orelha_" + ("E" if side < 0 else "D"), objs, at)


def mouth(c, w):
    e = bpy.data.objects.new("Boca", None)
    bpy.context.collection.objects.link(e)
    e.location = c
    e.scale = (w, 1, 1)


def smile(m, c, w, h, r=0.005, bend=0.03, skew=0.0):
    """Risco do sorriso acompanhando a curva da cara."""
    pts = []
    for k in range(9):
        t = k / 4 - 1
        pts.append((c[0] + t * w, c[1] - bend * t * t, c[2] + h * t * t + skew * t))
    return tube(m, pts, r)


def finish(name, solid):
    join("Cabeca", solid)
    path = os.path.join(OUT, "cabeca_%s.glb" % name)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True, export_yup=True)
    n = sum(len(o.data.polygons) for o in bpy.context.scene.objects if o.type == "MESH")
    print("ok", name, n, "faces", os.path.getsize(path) // 1024, "KB")



def two(f):
    out = []
    for s in (-1, 1):
        r = f(s)
        out += r if isinstance(r, list) else [r]
    return out


def hat_brim(R, up, droop=0.0):
    """Entorta a aba: sobe dos lados (caubói) ou cai na frente."""
    def w(v):
        r = math.hypot(v.x, v.y)
        k = max(0.0, r / R)
        return Vector((v.x * (1 - 0.18 * up * k), v.y, v.z + up * 0.09 * k * k * (v.x / R) ** 2 * 2 - droop * (max(v.y, 0) / R) ** 2 * 0.06))
    return w


# ================================================================ bichos

def tartaruga():
    sk, dk, gr = mat("pele", (0.47, 0.72, 0.36)), mat("pele2", (0.36, 0.58, 0.28)), mat("cabelo", (0.88, 0.88, 0.92))
    bk, gold = mat("preto", BLACK), mat("ouro", (1, 0.78, 0.2))
    S = [blob("c", sk, [((0, 0, 0.23), (0.165, 0.165, 0.17)), ((0, 0.07, 0.12), (0.15, 0.13, 0.085)), ((0, -0.03, 0.02), (0.075, 0.075, 0.09)), ((0, 0.17, 0.155), (0.05, 0.05, 0.035))])]
    S += two(lambda s: ball(dk, (0.02 * s, 0.215, 0.165), (0.007, 0.006, 0.01)))
    S.append(smile(bk, (0, 0.195, 0.09), 0.095, 0.035, bend=0.07))
    S.append(tooth(gold, (0.03, 0.193, 0.106), 0.024, 0.03))
    for k in range(3):   # pescoço enrugado
        S.append(ring(dk, (0, -0.02, 0.0 + k * 0.022), 0.078 - k * 0.002, 0.006, (0, 0, 0)))
    H = [blob("h", gr, [((0, -0.05, 0.33), (0.165, 0.14, 0.09)), ((0, -0.09, 0.43), 0.075)] + chain([(-0.15, 0.05, 0.31), (-0.05, 0.13, 0.36), (0.06, 0.13, 0.37), (0.15, 0.05, 0.31)], [0.03, 0.035, 0.035, 0.03], 4))]
    H += two(lambda s: tube(mat("agulha", (0.85, 0.3, 0.45)), [(-0.13 * s, -0.09, 0.38), (0, -0.09, 0.43), (0.14 * s, -0.09, 0.49)], 0.007))
    H += two(lambda s: ball(mat("agulha", (0.85, 0.3, 0.45)), (0.145 * s, -0.09, 0.492), 0.014))
    join("Chapeu", H, (0, 0, 0.33))
    for s in (-1, 1):
        eye(s, (0.074 * s, 0.13, 0.245), 0.058, lid=sk, lid_c=0.28)
        S.append(ring(mat("armacao", (0.62, 0.2, 0.42)), (0.076 * s, 0.185, 0.243), 0.071, 0.008))
        brow(s, (0.085 * s, 0.15, 0.335), 0.04, 0.02, gr, 12)
    S.append(tube(mat("armacao", (0.62, 0.2, 0.42)), [(-0.012, 0.19, 0.25), (0, 0.2, 0.26), (0.012, 0.19, 0.25)], 0.007))
    mouth((0, 0.185, 0.09), 1.5)
    finish("tartaruga", S)


def guaxinim():
    sk, dk, wh = mat("pele", (0.6, 0.6, 0.66)), mat("mascara", (0.15, 0.15, 0.19)), mat("branco", (0.96, 0.95, 0.93))
    bk, red = mat("preto", BLACK), mat("bone", (0.9, 0.2, 0.16))
    # cabeça, focinho e tufos da bochecha são uma peça só; máscara e branco são pintados nela
    c = blob("c", sk, [((0, 0, 0.2), (0.188, 0.165, 0.178)), ((0, 0.03, 0.12), (0.165, 0.14, 0.095))]
             + chain([(0, 0.1, 0.135), (0, 0.19, 0.13), (0, 0.235, 0.132)], [(0.085, 0.07, 0.062), (0.058, 0.05, 0.043), (0.034, 0.03, 0.028)], 7)
             + two_l(lambda s: chain([(0.13 * s, 0.02, 0.15), (0.215 * s, 0.0, 0.135)], [0.07, 0.014], 7) + chain([(0.12 * s, 0.02, 0.11), (0.19 * s, 0.0, 0.075)], [0.062, 0.012], 7)), voxel=0.0075, it=4, keep=0.6)
    pintar(c, wh, uniao(*[elipse(0.088 * s, 0.232, 0.118, 0.092, -14 * s) for s in (-1, 1)]))
    pintar(c, sk, lambda v: min(1, 0.026 + max(0, v.z - 0.2) * 0.1 - abs(v.x)) if v.z > 0.17 and v.y > 0 else -1)   # risca cinza da testa
    pintar(c, dk, uniao(*[elipse(0.1 * s, 0.205, 0.118, 0.062, -20 * s) for s in (-1, 1)]))
    pintar(c, wh, elipse(0, 0.115, 0.092, 0.062))
    pintar(c, sk, lambda v: 0.016 - abs(v.x) if 0.15 < v.z < 0.2 and v.y > 0.12 else -1)
    S = [c, ball(bk, (0, 0.262, 0.148), (0.032, 0.022, 0.023))]
    S.append(ball(wh, (-0.01, 0.28, 0.157), (0.007, 0.004, 0.005)))
    S.append(smile(bk, (0.012, 0.243, 0.1), 0.052, 0.024, bend=0.055, skew=0.012))
    S.append(ball(mat("lingua", (0.95, 0.4, 0.45)), (0.04, 0.225, 0.086), (0.018, 0.01, 0.024), (20, 0, -12)))
    for s in (-1, 1):   # orelhas redondas com miolo escuro e borda branca
        o = blob("o", sk, chain([(0.115 * s, -0.01, 0.31), (0.165 * s, -0.015, 0.405)], [(0.062, 0.034, 0.05), (0.044, 0.026, 0.044)], 6), voxel=0.007, it=3)
        pintar(o, wh, lambda v, s=s: 1 - math.hypot((v.x - 0.158 * s) / 0.041, (v.z - 0.395) / 0.05) if v.y > -0.004 else -1)
        pintar(o, dk, lambda v, s=s: 1 - math.hypot((v.x - 0.156 * s) / 0.029, (v.z - 0.388) / 0.037) if v.y > -0.004 else -1)
        ear(s, [o], (0.115 * s, -0.01, 0.31))
        eye(s, (0.079 * s, 0.112, 0.222), 0.058, look=(-0.14 * s, 0))
        brow(s, (0.085 * s, 0.158, 0.312 if s < 0 else 0.3), 0.036, 0.018, dk, -12)
    H = [blob("h", red, [((0, -0.025, 0.325), (0.182, 0.162, 0.105)), ((0, -0.03, 0.365), (0.15, 0.14, 0.09))], voxel=0.008, it=4)]
    pintar(H[0], sk, lambda v: min(1 - math.hypot(v.x / 0.06, (v.z - 0.335) / 0.042), (v.z - 0.335) * 20) if v.y > 0 else -1)   # abertura do boné virado
    H += [blob("h2", red, [((0, -0.2, 0.3), (0.105, 0.09, 0.012), (-16, 0, 0))], voxel=0.006, it=2), ball(wh, (0, -0.03, 0.458), 0.016)]
    join("Chapeu", H, (0, 0, 0.33))
    mouth((0, 0.235, 0.098), 1.1)
    finish("guaxinim", S)


def two_l(f):
    return f(-1) + f(1)


def coruja():
    sk, lt, dk = mat("pele", (0.55, 0.37, 0.2)), mat("disco", (0.87, 0.74, 0.54)), mat("pele2", (0.36, 0.23, 0.12))
    bk, orange = mat("preto", BLACK), mat("bico", (1, 0.62, 0.1))
    S = [blob("c", sk, [((0, 0, 0.2), (0.215, 0.175, 0.185)), ((0, 0, 0.1), (0.18, 0.15, 0.1))] + two_l(lambda s: chain([(0.1 * s, 0.03, 0.33), (0.24 * s, 0.0, 0.46)], [0.05, 0.008], 7)))]
    S.append(blob("d", lt, two_l(lambda s: [((0.092 * s, 0.1, 0.215), (0.115, 0.075, 0.12))]) + [((0, 0.12, 0.13), (0.07, 0.06, 0.06))], it=4))
    S.append(blob("b", orange, chain([(0, 0.17, 0.175), (0, 0.235, 0.13), (0, 0.215, 0.085)], [0.034, 0.026, 0.006], 6), voxel=0.005, it=3))
    for k in range(5):
        S.append(ball(dk, ((k - 2) * 0.055, 0.128 - abs(k - 2) * 0.018, 0.035 + abs(k - 2) * 0.012), (0.018, 0.012, 0.024)))
    for s in (-1, 1):
        eye(s, (0.092 * s, 0.135, 0.222), 0.085, iris=mat("iris", (1, 0.66, 0.08)), sc=(1, 0.7, 1.05), look=(-0.12 * s, 0))
        S.append(ring(mat("armacao", (0.12, 0.12, 0.14)), (0.092 * s, 0.198, 0.222), 0.094, 0.0075))
        brow(s, (0.1 * s, 0.17, 0.345), 0.06, 0.036, dk, 20, 0.45)
    S.append(tube(mat("armacao", (0.12, 0.12, 0.14)), [(-0.01, 0.2, 0.235), (0, 0.21, 0.24), (0.01, 0.2, 0.235)], 0.007))
    navy = mat("capelo", (0.12, 0.14, 0.3))   # capelo de formatura
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1, matrix=Matrix.Translation((0, -0.02, 0.425)) @ Euler((0.06, 0.1, 0.6)).to_matrix().to_4x4() @ Matrix.Diagonal((0.27, 0.27, 0.014, 1)))
    H = [lathe(navy, [(0, 0.42), (0.115, 0.42), (0.13, 0.35), (0.12, 0.345), (0, 0.35)], (0, -0.02, 0)), link("p", bm, navy, False),
         tube(orange, [(0, -0.02, 0.436), (0.1, 0.06, 0.446), (0.165, 0.09, 0.43), (0.175, 0.1, 0.36)], 0.005), ball(orange, (0.176, 0.1, 0.34), (0.013, 0.013, 0.03))]
    join("Chapeu", H, (0, 0, 0.35))
    mouth((0, 0.19, 0.075), 0.8)
    finish("coruja", S)


def buldogue():
    sk, lt, dk = mat("pele", (0.84, 0.67, 0.44)), mat("focinho", (0.96, 0.88, 0.74)), mat("mancha", (0.42, 0.26, 0.14))
    bk, br = mat("preto", BLACK), mat("couro", (0.47, 0.28, 0.12))
    S = [blob("c", sk, [((0, 0, 0.21), (0.2, 0.165, 0.155)), ((0, 0.05, 0.1), (0.19, 0.13, 0.09)), ((0, 0.13, 0.285), (0.09, 0.045, 0.03))])]
    S.append(blob("f", lt, two_l(lambda s: [((0.085 * s, 0.13, 0.125), (0.095, 0.085, 0.07)), ((0.135 * s, 0.11, 0.06), (0.06, 0.06, 0.06))]) + [((0, 0.13, 0.055), (0.09, 0.08, 0.04))]))   # bochechonas caídas
    S.append(ball(bk, (0, 0.215, 0.185), (0.046, 0.03, 0.03)))
    S.append(tube(bk, [(0, 0.225, 0.155), (0, 0.222, 0.12), (-0.05, 0.215, 0.085), (-0.12, 0.17, 0.06), (-0.17, 0.1, 0.075)], 0.005))
    S.append(tube(bk, [(0, 0.225, 0.155), (0, 0.222, 0.12), (0.05, 0.215, 0.085), (0.12, 0.17, 0.06), (0.17, 0.1, 0.075)], 0.005))
    S += two(lambda s: tooth(mat("dente", (1, 1, 0.94)), (0.055 * s, 0.215, 0.098), 0.026, 0.045))   # dentões de baixo para cima
    S.append(ball(dk, (0.1, 0.09, 0.27), (0.075, 0.07, 0.07)))
    for k in range(6):   # pintinhas da barba
        S.append(ball(dk, ((0.07 + (k % 3) * 0.022) * (1 if k < 3 else -1), 0.208 - (k % 3) * 0.008, 0.135 + (k % 2) * 0.016), 0.005, seg=8))
    for s in (-1, 1):
        ear(s, [blob("o", dk, chain([(0.17 * s, 0.0, 0.3), (0.24 * s, 0.02, 0.24), (0.245 * s, 0.03, 0.15)], [(0.04, 0.03, 0.03), (0.035, 0.05, 0.05), (0.02, 0.035, 0.03)], 5), it=4)], (0.17 * s, 0, 0.3))
        eye(s, (0.092 * s, 0.128, 0.24), 0.045, lid=sk, lid_c=0.36, low=True)
        brow(s, (0.095 * s, 0.155, 0.3), 0.045, 0.026, dk, -10)
    # chapéu de vaqueiro: a copa abraça a cabeça e a aba é curta, com os lados virados para cima (não cobre os olhos)
    def aba(v):
        r = math.hypot(v.x, v.y)
        if r > 0.165:
            t = (r - 0.165) / 0.085
            v.z += 0.075 * t * t * abs(v.x / r) ** 2.2 - 0.012 * t * abs(v.y / r) ** 3
        elif v.z > 0.4:   # amassado da copa: vinco no meio, bico na frente
            v.z -= 0.03 * math.exp(-(v.x / 0.03) ** 2) * (1 if r < 0.11 else 0.4)
            v.x *= 1 - 0.22 * max(0, v.y) / 0.12
        return v
    H = [lathe(br, [(0.13, 0.318), (0.165, 0.316), (0.195, 0.312), (0.225, 0.31), (0.25, 0.312), (0.253, 0.318), (0.25, 0.324), (0.225, 0.322), (0.195, 0.325), (0.168, 0.332),
                    (0.163, 0.35), (0.158, 0.39), (0.148, 0.43), (0.13, 0.462), (0.1, 0.478), (0.05, 0.482), (0, 0.482)], (0, -0.012, 0.006), (5, 0, 0), aba, steps=48),
         lathe(mat("fita", (0.7, 0.12, 0.1)), [(0.168, 0.334), (0.1685, 0.342), (0.166, 0.366), (0.162, 0.368)], (0, -0.012, 0.006), (5, 0, 0), steps=48),
         ball(mat("ouro", (1, 0.78, 0.2)), (0, 0.128, 0.372), (0.022, 0.008, 0.02))]
    join("Chapeu", H, (0, 0, 0.345))
    mouth((0, 0.2, 0.07), 1.3)
    finish("buldogue", S)


def gata():
    sk, dk, pk = mat("pele", (0.4, 0.31, 0.55)), mat("pele2", (0.28, 0.21, 0.4)), mat("rosa", (1, 0.52, 0.66))
    bk, tq, gold = mat("preto", BLACK), mat("turbante", (0.08, 0.62, 0.6)), mat("ouro", (1, 0.78, 0.2))
    S = [blob("c", sk, [((0, 0, 0.22), (0.19, 0.16, 0.165)), ((0, 0.05, 0.12), (0.12, 0.12, 0.08))] + two_l(lambda s: chain([(0.12 * s, 0.03, 0.15), (0.235 * s, 0.01, 0.17)], [0.07, 0.015], 6)))]
    S.append(blob("f", mat("focinho", (0.8, 0.72, 0.88)), two_l(lambda s: [((0.035 * s, 0.155, 0.125), (0.046, 0.045, 0.036))]) + [((0, 0.14, 0.09), (0.035, 0.04, 0.03))], voxel=0.006, it=3))
    S.append(ball(pk, (0, 0.2, 0.152), (0.02, 0.014, 0.014)))
    S.append(tube(bk, [(-0.06, 0.188, 0.115), (-0.03, 0.2, 0.1), (0, 0.202, 0.125), (0.03, 0.2, 0.1), (0.06, 0.188, 0.115)], 0.004))
    for s in (-1, 1):
        for k in range(3):
            S.append(tube(mat("branco", (0.95, 0.94, 0.95)), [(0.06 * s, 0.18, 0.13 - k * 0.008), (0.16 * s, 0.17, 0.15 - k * 0.03), (0.27 * s, 0.12, 0.165 - k * 0.045)], 0.0025))
        ear(s, [blob("o", sk, chain([(0.12 * s, -0.01, 0.32), (0.2 * s, -0.02, 0.45)], [(0.065, 0.03, 0.05), (0.008, 0.008, 0.01)], 7), it=2), ball(pk, (0.157 * s, 0.012, 0.37), (0.028, 0.014, 0.05), (0, 32 * s, 0))], (0.12 * s, 0, 0.32))
        eye(s, (0.083 * s, 0.112, 0.225), 0.068, iris=mat("iris", (0.35, 0.92, 0.35)), lid=mat("sombra", (0.62, 0.25, 0.75)), lid_c=0.4, sc=(1.05, 0.72, 1.0), lash=True, slit=True, pupil=0.45)
        brow(s, (0.095 * s, 0.14, 0.312), 0.045, 0.014, dk, -16)
        S.append(ring(gold, (0.225 * s, 0.0, 0.1), 0.034, 0.006, (90, 0, 90)))
        S.append(ball(sk, (0.19 * s, 0.0, 0.14), (0.02, 0.02, 0.03)))
    H = [blob("h", tq, [((0, -0.03, 0.34), (0.175, 0.165, 0.09)), ((0, 0.05, 0.36), (0.12, 0.1, 0.07)), ((0, -0.03, 0.42), (0.11, 0.11, 0.06))] + chain([(-0.16, 0.05, 0.31), (0, 0.15, 0.37), (0.16, 0.05, 0.31)], [0.03, 0.045, 0.03], 7)),
         ball(gold, (0, 0.185, 0.375), (0.036, 0.018, 0.045)), ball(mat("joia", (0.95, 0.1, 0.25)), (0, 0.197, 0.375), (0.025, 0.018, 0.033)),
         blob("pena", mat("pena", (0.98, 0.45, 0.75)), chain([(0, 0.15, 0.42), (0.02, 0.1, 0.53), (0.07, 0.03, 0.6), (0.12, 0.0, 0.57)], [(0.01, 0.01, 0.02), (0.035, 0.012, 0.035), (0.035, 0.012, 0.03), (0.008, 0.008, 0.01)], 6), voxel=0.006, it=3)]
    join("Chapeu", H, (0, 0, 0.33))
    mouth((0, 0.185, 0.095), 0.9)
    finish("gata", S)


def ziriguidum():
    sk, mane, dk = mat("pele", (0.92, 0.7, 0.38)), mat("juba", (0.62, 0.3, 0.1)), mat("juba2", (0.8, 0.42, 0.14))
    bk, gold = mat("preto", BLACK), mat("ouro", (1, 0.78, 0.18))
    M = [((0, -0.05, 0.2), (0.24, 0.12, 0.24))]
    for k in range(15):   # juba em pontas, como um sol
        a = 2 * math.pi * k / 15 + 0.2
        M += chain([(math.cos(a) * 0.17, -0.02, 0.2 + math.sin(a) * 0.17), (math.cos(a) * 0.33, -0.05 + 0.02 * (k % 2), 0.2 + math.sin(a) * 0.31)], [0.065, 0.014], 6)
    S = [blob("j", mane, M, voxel=0.011, it=4, keep=0.35)]
    M2 = []
    for k in range(12):
        a = 2 * math.pi * k / 12
        M2 += chain([(math.cos(a) * 0.14, 0.03, 0.2 + math.sin(a) * 0.14), (math.cos(a) * 0.245, 0.02, 0.2 + math.sin(a) * 0.235)], [0.05, 0.012], 5)
    S.append(blob("j2", dk, M2, voxel=0.01, it=3, keep=0.35))
    S.append(blob("c", sk, [((0, 0.02, 0.21), (0.17, 0.155, 0.16)), ((0, 0.13, 0.225), (0.042, 0.06, 0.055)), ((0, 0.06, 0.1), (0.13, 0.11, 0.07))]))
    S.append(blob("f", mat("focinho", (1, 0.92, 0.78)), two_l(lambda s: [((0.05 * s, 0.155, 0.135), (0.066, 0.055, 0.046))]) + [((0, 0.14, 0.08), (0.055, 0.05, 0.035))], voxel=0.007))
    S.append(ball(mat("nariz", (0.35, 0.16, 0.12)), (0, 0.21, 0.178), (0.038, 0.024, 0.024)))
    for k in range(6):   # sorrisão de ouro
        S.append(tooth(gold if k % 2 == 0 else mat("dente", (1, 1, 0.95)), ((k - 2.5) * 0.02, 0.199 - abs(k - 2.5) * 0.005, 0.094 + abs(k - 2.5) * 0.003), 0.018, 0.022))
    for s in (-1, 1):
        eye(s, (0.073 * s, 0.13, 0.24), 0.055, lid=sk, lid_c=0.33)
        S.append(ring(gold, (0.076 * s, 0.182, 0.238), 0.066, 0.008))
        brow(s, (0.08 * s, 0.155, 0.318), 0.045, 0.028, mane, -18 if s > 0 else 4)
    S.append(tube(gold, [(-0.012, 0.187, 0.245), (0, 0.197, 0.255), (0.012, 0.187, 0.245)], 0.007))
    H = [lathe(gold, [(0.135, 0.36), (0.15, 0.36), (0.16, 0.43), (0.15, 0.43), (0.135, 0.36)], (0.03, -0.01, 0.01), (0, 9, 0))]
    for k in range(6):
        a = 2 * math.pi * k / 6 + 0.5
        p = (0.03 + 0.07 + math.cos(a) * 0.153, -0.01 + math.sin(a) * 0.153, 0.43 - math.cos(a) * 0.024)
        H.append(blob("t", gold, chain([(p[0], p[1], p[2] - 0.01), (p[0] + math.cos(a) * 0.012, p[1] + math.sin(a) * 0.012, p[2] + 0.07)], [(0.036, 0.036, 0.02), 0.006], 6), voxel=0.007, it=1))
        H.append(ball(mat("joia", (0.9, 0.1, 0.22)) if k % 2 else mat("joia2", (0.2, 0.4, 1)), (p[0] + math.cos(a) * 0.016, p[1] + math.sin(a) * 0.016, p[2] + 0.078), 0.015))
    join("Chapeu", H, (0, 0, 0.36))
    mouth((0, 0.185, 0.075), 1.3)
    finish("ziriguidum", S)


def jonento():
    sk, lt, dk = mat("pele", (0.64, 0.58, 0.76)), mat("focinho", (0.78, 0.72, 0.88)), mat("pele2", (0.42, 0.36, 0.52))
    bk, pk = mat("preto", BLACK), mat("rosa", (1, 0.62, 0.7))
    S = [blob("c", sk, [((0, -0.02, 0.27), (0.155, 0.145, 0.13)), ((0, 0.0, 0.17), (0.18, 0.15, 0.12)), ((0, 0.1, 0.2), (0.12, 0.12, 0.08))])]
    S.append(blob("f", lt, [((0, 0.15, 0.13), (0.2, 0.12, 0.085)), ((0, 0.13, 0.04), (0.155, 0.1, 0.05))] + two_l(lambda s: [((0.1 * s, 0.17, 0.145), (0.105, 0.11, 0.085)), ((0.085 * s, 0.215, 0.215), (0.042, 0.04, 0.03))])))   # focinhão maior que a cabeça
    S += two(lambda s: ball(dk, (0.088 * s, 0.25, 0.222), (0.02, 0.012, 0.014)))
    S.append(smile(bk, (0, 0.272, 0.075), 0.175, 0.035, r=0.006, bend=0.13))
    S += two(lambda s: tooth(mat("dente", (1, 0.98, 0.88)), (0.075 * s, 0.262, 0.05), 0.042, 0.05, 0.02))
    S += two(lambda s: ball(pk, (0.17 * s, 0.16, 0.17), (0.028, 0.03, 0.02)))
    for s in (-1, 1):
        ear(s, [blob("o", sk, chain([(0.12 * s, -0.03, 0.37), (0.155 * s, -0.03, 0.41)], [0.022, 0.032], 4), voxel=0.007, it=3), ball(pk, (0.155 * s, -0.005, 0.408), (0.017, 0.01, 0.02))], (0.12 * s, -0.03, 0.37))
        eye(s, (0.062 * s, 0.1, 0.325), 0.05, lid=sk, lid_c=0.55)
        brow(s, (0.068 * s, 0.12, 0.395), 0.035, 0.016, dk, 14)
    # gorro de dormir
    w = mat("gorro", (0.35, 0.5, 0.9))
    H = [blob("h", w, [((0, -0.04, 0.4), (0.105, 0.1, 0.045))] + chain([(0, -0.04, 0.42), (0.03, -0.07, 0.53), (0.13, -0.1, 0.56), (0.2, -0.11, 0.48)], [0.085, 0.05, 0.032, 0.016], 6)),
         ring(mat("branco", WHITE), (0, -0.04, 0.385), 0.108, 0.02, (0, 0, 0)), ball(mat("branco", WHITE), (0.205, -0.11, 0.455), 0.03)]
    join("Chapeu", H, (0, 0, 0.385))
    mouth((0, 0.262, 0.05), 2.0)
    finish("jonento", S)


def jubisco():
    sk, lt, dk = mat("pele", (0.96, 0.46, 0.1)), mat("focinho", (1, 0.9, 0.76)), mat("pele2", (0.32, 0.14, 0.08))
    bk, gy = mat("preto", BLACK), mat("feltro", (0.33, 0.34, 0.4))
    S = [blob("c", sk, [((0, 0, 0.22), (0.165, 0.155, 0.165)), ((0, 0.12, 0.165), (0.06, 0.12, 0.045)), ((0, 0.22, 0.165), (0.03, 0.06, 0.026))] + two_l(lambda s: chain([(0.11 * s, 0.02, 0.13), (0.235 * s, -0.02, 0.1)], [0.075, 0.012], 7)))]
    S.append(blob("f", lt, [((0, 0.13, 0.12), (0.07, 0.13, 0.042)), ((0, 0.03, 0.08), (0.12, 0.11, 0.05))] + two_l(lambda s: [((0.115 * s, 0.055, 0.115), (0.062, 0.06, 0.045))])))
    S.append(ball(bk, (0, 0.285, 0.178), (0.03, 0.024, 0.024)))
    S.append(tube(bk, [(-0.035, 0.235, 0.128), (0.01, 0.255, 0.122), (0.05, 0.215, 0.128), (0.1, 0.13, 0.17)], 0.0045))   # sorriso torto
    S.append(tooth(mat("ouro", (1, 0.78, 0.2)), (0.05, 0.21, 0.117), 0.014, 0.022))
    S.append(tube(mat("palito", (0.93, 0.8, 0.55)), [(-0.03, 0.235, 0.125), (-0.09, 0.29, 0.14), (-0.13, 0.32, 0.15)], 0.0035))   # palito de dente
    for s in (-1, 1):
        ear(s, [blob("o", sk, chain([(0.12 * s, -0.02, 0.3), (0.235 * s, -0.04, 0.45)], [(0.07, 0.03, 0.055), (0.008, 0.008, 0.01)], 7), it=2), ball(dk, (0.215 * s, -0.036, 0.424), (0.022, 0.014, 0.035), (0, 38 * s, 0)), ball(lt, (0.165 * s, -0.008, 0.352), (0.026, 0.014, 0.05), (0, 38 * s, 0))], (0.12 * s, -0.02, 0.3))
        eye(s, (0.075 * s, 0.105, 0.245), 0.062, iris=mat("iris", (0.25, 0.75, 0.3)), lid=sk, lid_c=0.42, sc=(0.95, 0.75, 1.15))
        brow(s, (0.08 * s, 0.14, 0.335 if s < 0 else 0.31), 0.045, 0.024, dk, -16)
    H = [lathe(gy, [(0, 0.36), (0.12, 0.36), (0.235, 0.35), (0.24, 0.357), (0.235, 0.364), (0.135, 0.372), (0.13, 0.42), (0.115, 0.49), (0.08, 0.505), (0, 0.47)], (0.02, 0, 0), (-10, 8, 0), hat_brim(0.24, 0.35, 0.8)),
         lathe(bk, [(0.138, 0.372), (0.135, 0.408), (0.128, 0.408)], (0.02, 0, 0), (-10, 8, 0)), blob("pn", mat("pena", (0.95, 0.25, 0.2)), chain([(0.16, 0.0, 0.37), (0.2, -0.05, 0.5)], [(0.01, 0.02, 0.02), 0.006], 6), voxel=0.005, it=1)]
    join("Chapeu", H, (0, 0, 0.36))
    mouth((0.02, 0.225, 0.118), 1.0)
    finish("jubisco", S)


def coaxo():
    sk, lt, dk = mat("pele", (0.52, 0.82, 0.16)), mat("focinho", (0.93, 0.96, 0.6)), mat("pele2", (0.34, 0.6, 0.1))
    bk, gold = mat("preto", BLACK), mat("ouro", (1, 0.78, 0.2))
    S = [blob("c", sk, [((0, 0, 0.17), (0.25, 0.18, 0.125)), ((0, 0.05, 0.12), (0.225, 0.16, 0.085))] + two_l(lambda s: [((0.115 * s, 0.03, 0.27), (0.085, 0.08, 0.075))]))]
    S.append(blob("f", lt, [((0, 0.05, 0.075), (0.21, 0.152, 0.075)), ((0, 0.06, 0.015), (0.12, 0.1, 0.06))]))
    S.append(smile(bk, (0, 0.215, 0.112), 0.21, 0.055, r=0.007, bend=0.14))
    S += two(lambda s: ball(dk, (0.022 * s, 0.19, 0.205), (0.007, 0.005, 0.005), seg=8))
    for k in range(7):
        a = k * 0.9 - 2.7
        S.append(ball(dk, (math.sin(a) * 0.2, -0.05 - math.cos(a) * 0.1, 0.24 + 0.02 * math.cos(k * 2)), 0.016))
    S.append(ball(mat("lingua", (0.98, 0.42, 0.48)), (0.07, 0.205, 0.085), (0.035, 0.014, 0.045), (15, 0, -10)))
    for s in (-1, 1):   # olhos saltados, um para cada lado
        eye(s, (0.12 * s, 0.045, 0.335), 0.095, iris=mat("iris", (1, 0.36, 0.05)), sc=(1, 0.9, 1), lid=sk, lid_c=0.3 if s < 0 else 0.16, look=(0.3 * s, 0.1 if s > 0 else -0.1), pupil=0.3)
    H = [tube(mat("fone", (0.12, 0.12, 0.14)), [(-0.255, -0.02, 0.2), (-0.27, -0.05, 0.36), (-0.12, -0.08, 0.475), (0.12, -0.08, 0.475), (0.27, -0.05, 0.36), (0.255, -0.02, 0.2)], 0.016)]
    H += two(lambda s: lathe(gold, [(0, 0.035), (0.05, 0.035), (0.075, 0.02), (0.08, -0.02), (0, -0.02)], (0.265 * s, -0.01, 0.18), (0, 90 * s, 0)))
    H += two(lambda s: lathe(mat("fone", (0.12, 0.12, 0.14)), [(0, 0.045), (0.035, 0.043), (0.04, 0.03)], (0.265 * s, -0.01, 0.18), (0, 90 * s, 0)))
    join("Chapeu", H, (0, 0, 0.3))
    mouth((0, 0.2, 0.095), 2.4)
    finish("coaxo", S)


def porco():
    sk, lt, dk = mat("pele", (1, 0.66, 0.7)), mat("focinho", (1, 0.5, 0.58)), mat("pele2", (0.75, 0.3, 0.38))
    bk, gold = mat("preto", BLACK), mat("ouro", (1, 0.78, 0.2))
    S = [blob("c", sk, [((0, 0, 0.21), (0.2, 0.175, 0.175)), ((0, 0.05, 0.12), (0.19, 0.15, 0.1))] + two_l(lambda s: [((0.12 * s, 0.08, 0.13), (0.085, 0.075, 0.07))]))]
    S.append(lathe(lt, [(0, 0.075), (0.065, 0.075), (0.082, 0.065), (0.086, 0.045), (0.078, 0.0), (0.075, -0.05)], (0, 0.17, 0.175), (-90, 0, 0), lambda v: Vector((v.x * 1.1, v.y * 0.85, v.z))))
    S += two(lambda s: ball(dk, (0.032 * s, 0.243, 0.178), (0.015, 0.008, 0.023)))
    S.append(smile(bk, (0, 0.19, 0.068), 0.1, 0.03, bend=0.06))
    S += two(lambda s: blob("d", mat("dente", (1, 1, 0.92)), chain([(0.085 * s, 0.17, 0.075), (0.1 * s, 0.19, 0.115)], [0.014, 0.004], 4), voxel=0.004, it=1))
    # bigodão enrolado
    S += two(lambda s: tube(mat("bigode", (0.4, 0.2, 0.1)), [(0.01 * s, 0.215, 0.108), (0.07 * s, 0.23, 0.095), (0.14 * s, 0.2, 0.105), (0.185 * s, 0.17, 0.15), (0.155 * s, 0.18, 0.17), (0.135 * s, 0.185, 0.145)], 0.013))
    for s in (-1, 1):
        ear(s, [blob("o", sk, chain([(0.12 * s, 0.0, 0.34), (0.2 * s, 0.03, 0.39), (0.24 * s, 0.1, 0.32)], [(0.055, 0.03, 0.04), (0.055, 0.025, 0.045), (0.01, 0.01, 0.012)], 6), it=3), ball(lt, (0.205 * s, 0.062, 0.368), (0.03, 0.02, 0.032), (30, 20 * s, 0))], (0.12 * s, 0, 0.34))
        eye(s, (0.078 * s, 0.14, 0.27), 0.056 if s < 0 else 0.05, lid=sk, lid_c=0.2 if s > 0 else 0.4)
        brow(s, (0.08 * s, 0.16, 0.35 if s > 0 else 0.33), 0.04, 0.022, mat("bigode", (0.4, 0.2, 0.1)), -12)
    S.append(ring(gold, (0.082, 0.19, 0.27), 0.066, 0.008))   # monóculo
    S.append(tube(gold, [(0.147, 0.185, 0.26), (0.19, 0.14, 0.17), (0.2, 0.09, 0.06)], 0.003))
    H = [lathe(mat("cartola", (0.1, 0.1, 0.13)), [(0, 0.37), (0.13, 0.37), (0.17, 0.375), (0.172, 0.385), (0.115, 0.388), (0.108, 0.42), (0.12, 0.53), (0.115, 0.54), (0, 0.54)], (-0.05, -0.02, 0.0), (0, -10, 0)),
         lathe(mat("fita", (0.8, 0.1, 0.15)), [(0.112, 0.388), (0.11, 0.42), (0.1, 0.42)], (-0.05, -0.02, 0.0), (0, -10, 0))]
    join("Chapeu", H, (0, 0, 0.37))
    mouth((0, 0.185, 0.055), 1.4)
    finish("porco", S)


def galinha():
    sk, red, yl = mat("pele", (0.98, 0.96, 0.92)), mat("crista", (0.92, 0.12, 0.14)), mat("bico", (1, 0.72, 0.1))
    bk = mat("preto", BLACK)
    S = [blob("c", sk, [((0, 0, 0.24), (0.145, 0.145, 0.145)), ((0, -0.01, 0.12), (0.115, 0.11, 0.11)), ((0, 0, 0.03), (0.16, 0.13, 0.055))] + [((math.cos(k * 1.05) * 0.13, math.sin(k * 1.05) * 0.11, 0.0), (0.05, 0.05, 0.05)) for k in range(6)])]
    S.append(blob("b", yl, chain([(0, 0.12, 0.215), (0, 0.24, 0.2)], [(0.06, 0.05, 0.04), (0.008, 0.02, 0.008)], 8), voxel=0.006, it=2))
    S.append(blob("b2", mat("bico2", (0.9, 0.55, 0.05)), chain([(0, 0.11, 0.175), (0, 0.195, 0.165)], [(0.045, 0.04, 0.024), (0.01, 0.01, 0.008)], 6), voxel=0.006, it=2))
    S.append(blob("pa", red, two_l(lambda s: [((0.022 * s, 0.135, 0.12), (0.024, 0.02, 0.042))]), voxel=0.006, it=2))
    for s in (-1, 1):   # olhos esbugalhados, cada um para um lado
        eye(s, (0.085 * s, 0.09, 0.285), 0.072, look=(0.35 * s, 0.25 * s), pupil=0.24, sc=(1, 0.85, 1.05))
        brow(s, (0.09 * s, 0.115, 0.385), 0.035, 0.014, mat("pele2", (0.6, 0.5, 0.42)), 24)
    H = [blob("h", red, [((0, 0.08, 0.41), (0.024, 0.045, 0.05)), ((0, 0.02, 0.44), (0.026, 0.05, 0.065)), ((0, -0.05, 0.43), (0.024, 0.045, 0.055)), ((0, -0.1, 0.39), (0.02, 0.04, 0.04))], voxel=0.007, it=3)]
    join("Chapeu", H, (0, 0, 0.38))
    mouth((0, 0.17, 0.183), 0.8)
    finish("galinha", S)


def jacare():
    sk, lt, dk = mat("pele", (0.2, 0.52, 0.25)), mat("focinho", (0.85, 0.9, 0.55)), mat("pele2", (0.12, 0.36, 0.17))
    bk, th = mat("preto", BLACK), mat("dente", (1, 1, 0.93))
    S = [blob("c", sk, [((0, -0.03, 0.2), (0.165, 0.15, 0.14)), ((0, 0.1, 0.175), (0.125, 0.14, 0.065)), ((0, 0.24, 0.165), (0.1, 0.12, 0.05)), ((0, 0.33, 0.185), (0.085, 0.05, 0.045))] + two_l(lambda s: [((0.085 * s, 0.02, 0.31), (0.066, 0.066, 0.06)), ((0.04 * s, 0.345, 0.22), (0.026, 0.026, 0.02))]))]
    S.append(blob("q", lt, [((0, 0.08, 0.08), (0.12, 0.15, 0.04)), ((0, 0.23, 0.08), (0.095, 0.11, 0.032)), ((0, -0.03, 0.06), (0.13, 0.1, 0.06))]))
    S += two(lambda s: ball(bk, (0.04 * s, 0.366, 0.225), (0.009, 0.006, 0.007), seg=8))
    for s in (-1, 1):
        S.append(tube(bk, [(0.0, 0.375, 0.125), (0.075 * s, 0.35, 0.122), (0.1 * s, 0.23, 0.115), (0.125 * s, 0.08, 0.12), (0.165 * s, 0.0, 0.16)], 0.006))
        for k in range(6):   # dentes em zigue-zague
            y = 0.07 + k * 0.05
            x = 0.121 - k * 0.0068
            S.append(blob("t", th, chain([(x * s, y, 0.125 if k % 2 else 0.108), (x * 1.04 * s, y, 0.09 if k % 2 else 0.148)], [0.012, 0.003], 4), voxel=0.004, it=0, keep=0.5))
        eye(s, (0.088 * s, 0.045, 0.328), 0.058, iris=mat("iris", (0.98, 0.85, 0.15)), lid=sk, lid_c=0.34, slit=True, pupil=0.5, look=(-0.1 * s, 0))
        brow(s, (0.09 * s, 0.075, 0.405), 0.042, 0.02, dk, -20)
    for k in range(4):
        S.append(blob("e", dk, chain([(0, -0.09 - k * 0.022, 0.32 - k * 0.055), (0, -0.14 - k * 0.022, 0.36 - k * 0.055)], [0.028, 0.006], 4), voxel=0.007, it=1))
    st = mat("palha", (0.93, 0.8, 0.45))
    H = [lathe(st, [(0, 0.385), (0.12, 0.385), (0.27, 0.365), (0.275, 0.372), (0.27, 0.38), (0.13, 0.397), (0.12, 0.46), (0.09, 0.485), (0, 0.49)], (0, -0.06, 0.0), (10, 0, 0), hat_brim(0.27, 0.6)),
         lathe(mat("fita", (0.75, 0.15, 0.12)), [(0.133, 0.397), (0.128, 0.425), (0.12, 0.425)], (0, -0.06, 0.0), (10, 0, 0))]
    join("Chapeu", H, (0, 0, 0.38))
    mouth((0, 0.33, 0.105), 1.2)
    finish("jacare", S)


def capivara():
    sk, dk, nz = mat("pele", (0.66, 0.44, 0.26)), mat("pele2", (0.44, 0.28, 0.16)), mat("nariz", (0.27, 0.17, 0.12))
    bk = mat("preto", BLACK)
    S = [blob("c", sk, [((0, -0.03, 0.24), (0.145, 0.14, 0.13)), ((0, 0.08, 0.17), (0.125, 0.13, 0.115)), ((0, 0.17, 0.14), (0.115, 0.075, 0.1)), ((0, 0.0, 0.1), (0.14, 0.13, 0.09))], it=8)]
    S.append(blob("n", nz, [((0, 0.225, 0.205), (0.075, 0.028, 0.035)), ((0, 0.24, 0.17), (0.02, 0.012, 0.03))], voxel=0.006, it=3))
    S += two(lambda s: ball(bk, (0.034 * s, 0.25, 0.212), (0.014, 0.006, 0.008)))
    S.append(smile(bk, (0, 0.238, 0.115), 0.055, 0.012, bend=0.03))
    S.append(tube(mat("capim", (0.4, 0.75, 0.25)), [(0.03, 0.235, 0.115), (0.08, 0.27, 0.1), (0.13, 0.29, 0.13)], 0.004))   # mascando um capim
    S.append(ball(mat("capim", (0.4, 0.75, 0.25)), (0.14, 0.292, 0.14), (0.022, 0.006, 0.012), (0, -35, 0)))
    for s in (-1, 1):
        ear(s, [blob("o", dk, chain([(0.105 * s, -0.06, 0.345), (0.13 * s, -0.06, 0.38)], [0.026, 0.028], 3), voxel=0.007, it=3)], (0.105 * s, -0.06, 0.345))
        eye(s, (0.108 * s, 0.075, 0.27), 0.045, lid=dk, lid_c=0.56, low=True, sc=(0.95, 0.85, 0.95))   # zen: olho quase fechado
        brow(s, (0.1 * s, 0.1, 0.325), 0.03, 0.012, dk, 16)
    # laranja na cabeça
    H = [ball(mat("laranja", (1, 0.56, 0.06)), (0, -0.03, 0.425), (0.068, 0.068, 0.062)), ball(mat("folha", (0.25, 0.6, 0.2)), (0.035, -0.03, 0.492), (0.035, 0.015, 0.006), (0, -20, 0)),
         tube(dk, [(0, -0.03, 0.48), (0.003, -0.03, 0.5)], 0.006)]
    join("Chapeu", H, (0, 0, 0.37))
    mouth((0, 0.232, 0.1), 1.0)
    finish("capivara", S)


def caramelo():
    sk, lt, dk = mat("pele", (0.88, 0.58, 0.26)), mat("focinho", (0.98, 0.84, 0.62)), mat("pele2", (0.62, 0.36, 0.14))
    bk, pk = mat("preto", BLACK), mat("lingua", (1, 0.45, 0.52))
    S = [blob("c", sk, [((0, 0, 0.23), (0.17, 0.16, 0.16)), ((0, 0.06, 0.13), (0.125, 0.12, 0.08))])]
    S.append(blob("f", lt, [((0, 0.16, 0.155), (0.075, 0.1, 0.055)), ((0, 0.13, 0.095), (0.065, 0.085, 0.035)), ((0, 0.1, 0.27), (0.02, 0.07, 0.07))]))
    S.append(ball(bk, (0, 0.258, 0.188), (0.034, 0.025, 0.026)))
    S.append(smile(bk, (0, 0.235, 0.117), 0.075, 0.03, bend=0.1))
    S.append(blob("l", pk, chain([(0.03, 0.2, 0.108), (0.045, 0.235, 0.075), (0.05, 0.235, 0.015)], [(0.03, 0.02, 0.012), (0.032, 0.014, 0.02), (0.026, 0.01, 0.02)], 5), voxel=0.006, it=2))   # linguão de fora
    S.append(tooth(mat("dente", (1, 1, 0.93)), (-0.03, 0.232, 0.103), 0.016, 0.022))
    up = ear(-1, [blob("o", dk, chain([(-0.12, -0.01, 0.34), (-0.19, 0.0, 0.45), (-0.2, 0.04, 0.5)], [(0.05, 0.026, 0.045), (0.038, 0.022, 0.04), 0.008], 6), it=3)], (-0.12, 0, 0.34))   # uma em pé...
    ear(1, [blob("o", dk, chain([(0.13, 0.0, 0.34), (0.22, 0.03, 0.33), (0.245, 0.06, 0.2)], [(0.045, 0.03, 0.035), (0.035, 0.04, 0.045), (0.018, 0.03, 0.025)], 6), it=3)], (0.13, 0, 0.34))      # ...outra caída
    for s in (-1, 1):   # vesgo de felicidade
        eye(s, (0.066 * s, 0.125, 0.262), 0.062 if s > 0 else 0.055, look=(-0.42 * s, 0.05), pupil=0.4)
        brow(s, (0.075 * s, 0.145, 0.352), 0.035, 0.018, dk, 14)
    H = [ring(mat("coleira", (0.85, 0.12, 0.15)), (0, -0.005, 0.025), 0.112, 0.018, (0, 0, 0)), ball(mat("ouro", (1, 0.78, 0.2)), (0, 0.115, 0.0), (0.024, 0.01, 0.026))]
    S += H
    mouth((0, 0.215, 0.1), 1.2)
    finish("caramelo", S)


def burro():
    sk, lt, dk = mat("pele", (0.56, 0.54, 0.6)), mat("focinho", (0.9, 0.86, 0.82)), mat("crina", (0.2, 0.17, 0.2))
    bk, th = mat("preto", BLACK), mat("dente", (1, 0.99, 0.86))
    S = [blob("c", sk, [((0, -0.02, 0.26), (0.135, 0.14, 0.14)), ((0, 0.06, 0.18), (0.11, 0.13, 0.12)), ((0, 0.0, 0.1), (0.12, 0.12, 0.09))])]
    S.append(blob("f", lt, [((0, 0.17, 0.12), (0.115, 0.095, 0.08)), ((0, 0.14, 0.05), (0.085, 0.08, 0.035))]))
    S += two(lambda s: ball(bk, (0.048 * s, 0.25, 0.155), (0.016, 0.01, 0.02), (0, 20 * s, 0)))
    S.append(smile(bk, (0, 0.255, 0.092), 0.09, 0.025, r=0.006, bend=0.07))
    S += two(lambda s: tooth(th, (0.0225 * s, 0.252, 0.062), 0.042, 0.062, 0.018, (0, 3 * s, 0)))   # dentões
    for s in (-1, 1):
        ear(s, [blob("o", sk, chain([(0.09 * s, -0.04, 0.36), (0.17 * s, -0.06, 0.5), (0.215 * s if s > 0 else -0.29, -0.04, 0.62 if s > 0 else 0.55)], [(0.04, 0.03, 0.05), (0.052, 0.03, 0.06), (0.012, 0.012, 0.016)], 7), it=3),
                ball(mat("rosa", (0.95, 0.66, 0.68)), (0.158 * s, -0.026, 0.485), (0.026, 0.014, 0.07), (0, 28 * s, 0))], (0.09 * s, -0.04, 0.36))
        eye(s, (0.068 * s, 0.115, 0.29), 0.062 if s < 0 else 0.054, look=(-0.35 * s, -0.15 * s), pupil=0.32)
        brow(s, (0.075 * s, 0.13, 0.382), 0.038, 0.02, dk, 18)
    S.append(blob("cr", dk, chain([(0, 0.1, 0.4), (0, 0.02, 0.43), (0, -0.1, 0.41), (0, -0.16, 0.28), (0, -0.15, 0.12)], [0.022, 0.035, 0.038, 0.035, 0.026], 6) + chain([(0.0, 0.08, 0.4), (0.04, 0.14, 0.36)], [0.022, 0.006], 5), it=3))
    mouth((0, 0.235, 0.07), 1.3)
    finish("burro", S)


def preguica():
    sk, lt, dk = mat("pele", (0.6, 0.5, 0.38)), mat("focinho", (0.95, 0.87, 0.72)), mat("mascara", (0.3, 0.22, 0.17))
    bk = mat("preto", BLACK)
    S = [blob("c", sk, [((0, 0, 0.21), (0.195, 0.165, 0.175)), ((0, 0.0, 0.09), (0.16, 0.13, 0.08))])]
    S.append(blob("f", lt, [((0, 0.075, 0.2), (0.15, 0.1, 0.13)), ((0, 0.13, 0.145), (0.075, 0.06, 0.05))]))
    S.append(blob("m", dk, two_l(lambda s: chain([(0.05 * s, 0.165, 0.22), (0.12 * s, 0.13, 0.195), (0.165 * s, 0.07, 0.15)], [(0.045, 0.02, 0.045), (0.045, 0.03, 0.035), (0.03, 0.03, 0.02)], 5)), voxel=0.007, it=3))   # olheiras compridas
    S.append(ball(mat("nariz", (0.2, 0.13, 0.12)), (0, 0.193, 0.175), (0.036, 0.022, 0.024)))
    S.append(smile(bk, (0, 0.188, 0.118), 0.09, 0.03, bend=0.055))
    for s in (-1, 1):
        eye(s, (0.07 * s, 0.15, 0.225), 0.042, lid=lt, lid_c=0.6, low=False, sc=(1, 0.75, 1))
        brow(s, (0.075 * s, 0.165, 0.285), 0.032, 0.013, dk, 20)
    # franjinha escorrida
    F = []
    for k in range(7):
        x = (k - 3) * 0.045
        F += chain([(x * 0.6, 0.0, 0.39), (x, 0.13 - abs(k - 3) * 0.018, 0.35), (x * 1.15, 0.165 - abs(k - 3) * 0.022, 0.29 - (k % 2) * 0.02)], [0.035, 0.028, 0.008], 5)
    H = [blob("h", dk, F + [((0, -0.04, 0.33), (0.17, 0.14, 0.09))], it=2)]
    H += [ball(mat("flor", (1, 0.45, 0.65)), (0.15 + math.cos(a) * 0.026, 0.09, 0.34 + math.sin(a) * 0.026), (0.018, 0.01, 0.018)) for a in [k * 2 * math.pi / 5 for k in range(5)]] + [ball(mat("ouro", (1, 0.8, 0.2)), (0.15, 0.1, 0.34), 0.013)]
    S += H
    mouth((0, 0.18, 0.105), 1.3)
    finish("preguica", S)


def tucano():
    sk, wh, og = mat("pele", (0.1, 0.1, 0.14)), mat("focinho", (1, 0.97, 0.85)), mat("bico", (1, 0.55, 0.06))
    bk, bl = mat("preto", BLACK), mat("azul", (0.15, 0.55, 0.95))
    S = [blob("c", sk, [((0, -0.03, 0.22), (0.145, 0.15, 0.15)), ((0, -0.02, 0.1), (0.13, 0.12, 0.09))] + chain([(0, -0.02, 0.35), (-0.02, -0.1, 0.42)], [0.04, 0.006], 5) + chain([(0.02, -0.04, 0.35), (0.03, -0.13, 0.39)], [0.035, 0.006], 5))]
    S.append(blob("p", wh, [((0, 0.05, 0.1), (0.115, 0.085, 0.085)), ((0, 0.08, 0.19), (0.08, 0.05, 0.05))]))
    S.append(blob("b", og, chain([(0, 0.09, 0.205), (0, 0.22, 0.225), (0, 0.35, 0.2), (0, 0.41, 0.13)], [(0.05, 0.05, 0.062), (0.046, 0.05, 0.062), (0.036, 0.045, 0.045), (0.008, 0.012, 0.012)], 8)))   # bicão
    S.append(blob("b2", mat("bico2", (0.9, 0.25, 0.08)), chain([(0, 0.1, 0.135), (0, 0.24, 0.145), (0, 0.345, 0.135)], [(0.04, 0.04, 0.03), (0.034, 0.04, 0.025), (0.008, 0.012, 0.008)], 7)))
    S.append(ball(bk, (0, 0.392, 0.155), (0.024, 0.034, 0.034), (35, 0, 0)))
    S += two(lambda s: tube(bk, [(0.045 * s, 0.11, 0.163), (0.04 * s, 0.24, 0.172), (0.02 * s, 0.36, 0.155)], 0.004))
    for s in (-1, 1):
        S.append(ball(bl, (0.085 * s, 0.062, 0.26), (0.07, 0.055, 0.075), (0, 0, -25 * s)))
        eye(s, (0.092 * s, 0.092, 0.265), 0.054, look=(0.15 * s, 0.1), pupil=0.34)
        brow(s, (0.095 * s, 0.11, 0.345), 0.034, 0.016, bl, 14 if s < 0 else -14)
    mouth((0, 0.2, 0.17), 0.8)
    finish("tucano", S)


ALL = [tartaruga, guaxinim, coruja, buldogue, gata, ziriguidum, jonento, jubisco, coaxo, porco, galinha, jacare, capivara, caramelo, burro, preguica, tucano]
if __name__ == "__main__":
    only = sys.argv[sys.argv.index("--") + 1].split(",") if "--" in sys.argv else []
    for f in ALL:
        if only and f.__name__ not in only:
            continue
        clear()
        f()
