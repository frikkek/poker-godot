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
import random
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


_BOLAS = {}


def _sph(bm, c, r, rot=(0, 0, 0), seg=20):
    r = (r, r, r) if isinstance(r, (int, float)) else r
    mx = Matrix.Translation(c) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4() @ Matrix.Diagonal((*r, 1))
    va = max(8, seg // 2)
    if (seg, va) not in _BOLAS:   # molde da bola: criar pelo operador fica mais lento a cada bola (a juba tem centenas)
        t = bmesh.new()
        bmesh.ops.create_uvsphere(t, u_segments=seg, v_segments=va, radius=1)
        t.verts.index_update()
        _BOLAS[(seg, va)] = ([v.co.copy() for v in t.verts], [[v.index for v in f.verts] for f in t.faces])
        t.free()
    P, F = _BOLAS[(seg, va)]
    V = [bm.verts.new(mx @ p) for p in P]
    for f in F:
        bm.faces.new([V[i] for i in f])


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
    for _ in range(3):   # listra mais fina que o triângulo: abre a malha onde a linha passa no meio de uma aresta
        val = {v: f(v.co) for v in bm.verts}
        abre = []
        for e in bm.edges:
            a, b = e.verts
            if e.calc_length() > 0.003 and (val[a] > 0) == (val[b] > 0):
                for t in (0.5, 0.25, 0.75):
                    if (f(a.co.lerp(b.co, t)) > 0) != (val[a] > 0):
                        abre.append((e, a, t))
                        break
        if not abre:
            break
        for e, a, t in abre:
            bmesh.utils.edge_split(e, a, t)
        bmesh.ops.triangulate(bm, faces=[q for q in bm.faces if len(q.verts) > 3])
    val = {v: f(v.co) for v in bm.verts}

    def cruza(a, b):   # onde a borda passa na aresta (0 a 1): procura de verdade, a conta reta errava em curva e fim de listra
        va, lo, hi = val[a] > 0, 0.0, 1.0
        for _ in range(12):
            m_ = (lo + hi) / 2
            if (f(a.co.lerp(b.co, m_)) > 0) == va:
                lo = m_
            else:
                hi = m_
        return (lo + hi) / 2
    for e in bm.edges:   # ponto quase em cima da linha passa a ser da linha (senão o triângulo ficava sem cortar e a borda saía em dentes)
        a, b = e.verts
        if val[a] * val[b] < 0:
            t = cruza(a, b)
            if t <= 0.04:
                val[a] = 0.0
            elif t >= 0.96:
                val[b] = 0.0
    new = {v for v in bm.verts if val[v] == 0.0}
    for e in [e for e in bm.edges if val[e.verts[0]] * val[e.verts[1]] < 0]:
        a, b = e.verts
        t = cruza(a, b)
        _, nv = bmesh.utils.edge_split(e, a, t)
        val[nv] = 0.0
        new.add(nv)
    for fc in list(bm.faces):
        vs = [v for v in fc.verts if v in new]
        if len(vs) == 2 and not any(set(e.verts) == set(vs) for e in fc.edges):
            bmesh.utils.face_split(fc, vs[0], vs[1])
    if m is None:   # só abre a linha na malha, sem pintar
        bm.to_mesh(o.data)
        bm.free()
        return o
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


def tube(m, pts, r, name="p", taper=None):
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
        if taper:
            sp.points[i].radius = taper(i / (len(pts) - 1))
    cu.resolution_u = sp.resolution_u = 12 if len(pts) < 8 else 3   # muitos pontos já são macios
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


def tooth(m, c, w, h, d=0.014, rot=(0, 0, 0), cima=False):
    """Dente de placa: raiz mais estreita, quina redonda e a frente abaulada. cima = nasce no queixo (raiz embaixo)."""
    bm = bmesh.new()
    n, alt = 20, 9
    aneis = []
    for k in range(alt):
        q = k / (alt - 1)                                 # 0 = raiz, 1 = ponta
        larg = (0.8 + 0.2 * suave(q / 0.45)) * (1 - max(0.0, (q - 0.8) / 0.2) ** 2.6 * 0.42)
        gordo = (1 - 0.35 * q) * (1 - max(0.0, (q - 0.8) / 0.2) ** 2.6 * 0.5)
        anel = []
        for j in range(n):
            a = 2 * math.pi * j / n
            x, y = math.cos(a), math.sin(a)
            x, y = math.copysign(abs(x) ** 0.55, x), math.copysign(abs(y) ** 0.7, y)
            anel.append(bm.verts.new((x * w / 2 * larg, y * d / 2 * gordo, (q - 0.5) * h * (1 if cima else -1))))
        aneis.append(anel)
    for a, b in zip(aneis, aneis[1:]):
        for j in range(n):
            bm.faces.new((a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]))
    bm.faces.new(aneis[0])
    bm.faces.new(aneis[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.transform(Matrix.Translation(c) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4())
    return link("p", bm, m)


def pele_em(objs, x, z):
    """Quanto a cara chega para a frente em (x, z): para o dente nascer dela, sem flutuar."""
    return max(de_frente(arvore(o), x, z)[0].y for o in objs)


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


def eye(side, c, r, iris=None, sc=(1, 0.75, 1.15), lid=None, lid_c=0.5, pupil=0.36, look=(0, 0), lash=False, low=False, slit=False, ir=0.62, gordo=1.07, deitada=False):
    """Olho com pupila que anda. lid = cor da pálpebra; lid_c = quanto cobre (0..1); look = vesguice."""
    s = "E" if side < 0 else "D"
    white, black = mat("olho", WHITE), mat("preto", BLACK)
    parts = [ball(white, (0, 0, 0), (r * sc[0], r * sc[1], r * sc[2]), seg=28)]
    if lid:
        k = r * gordo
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
    if lash == "diva":   # delineado e cílios compridos só no canto de fora, varridos para cima
        kz, rx, ry = r * gordo * sc[2] * (1 - 2 * lid_c), r * gordo * sc[0], r * gordo * sc[1]
        beira = lambda a, f=1.0: (side * math.sin(a) * rx * f * math.sqrt(max(0.0, 1 - (1 - 2 * lid_c) ** 2)), math.cos(a) * ry * f * math.sqrt(max(0.0, 1 - (1 - 2 * lid_c) ** 2)), kz)
        fio = [beira(math.radians(g), 1.015) for g in range(-70, 86, 12)]
        fio = [(x, y, z - y * 0.25) for x, y, z in fio]
        parts.append(tube(black, fio, r * 0.05, taper=lambda t: 0.35 + 0.65 * t))
        for g, comp in ((48, 0.3), (64, 0.42), (80, 0.52)):
            x, y, z = beira(math.radians(g), 1.01)
            z -= y * 0.25
            parts.append(tube(black, [(x, y, z), (x + side * r * comp * 0.7, y + r * 0.12, z + r * comp * 0.25), (x + side * r * comp, y + r * 0.1, z + r * comp * 0.85)], r * 0.062, taper=lambda t: 1 - 0.85 * t))
    elif lash:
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
        pp.append(ball(iris, (lx, y * 0.72, lz), (r * ir, y * 0.36, r * ir * 1.06)))
        pupil *= 0.95
    pp.append(ball(black, (lx, y * 0.88, lz), (r * pupil * (0.35 if slit else 1.75 if deitada else 1), y * 0.3, r * pupil * (0.95 if deitada else 1.15))))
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


def uma_peca(objs, voxel=0.0065, it=3, keep=0.6):
    """Funde cara e focinho numa malha só, guardando a cor de cada um (peça enfiada na outra dá risco e mancha na borda)."""
    from mathutils.bvhtree import BVHTree
    arv = []
    for o in objs:
        me = o.data
        arv.append((BVHTree.FromPolygons([v.co for v in me.vertices], [tuple(q.vertices) for q in me.polygons]), me.materials[0]))
    base = objs[0]
    if any(len(o.data.materials) > 1 for o in objs):
        raise ValueError("pinte depois de fundir")
    m0 = arv[0][1]
    j = join("c", list(objs))
    j.data.materials.clear()
    j.data.materials.append(m0)
    for q in j.data.polygons:
        q.material_index = 0
    bpy.context.view_layer.objects.active = j
    j.select_set(True)
    j.data.remesh_voxel_size = voxel
    bpy.ops.object.voxel_remesh()
    a = j.modifiers.new("s", "SMOOTH")
    a.factor, a.iterations = 0.5, it
    b = j.modifiers.new("d", "DECIMATE")
    b.ratio = keep
    for md in list(j.modifiers):
        bpy.ops.object.modifier_apply(modifier=md.name)
    j.select_set(False)
    for q in j.data.polygons:
        q.use_smooth = True
    for t, m in arv[1:]:
        pintar(j, m, lambda v, t=t: arv[0][0].find_nearest(v)[3] - t.find_nearest(v)[3] - 0.0008)
    return j


def suave(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def arvore(o):
    from mathutils.bvhtree import BVHTree
    return BVHTree.FromPolygons([v.co for v in o.data.vertices], [tuple(q.vertices) for q in o.data.polygons])


def de_frente(t, x, z, y=0.6):
    """Ponto da superfície visto de frente em (x, z) e a normal dele."""
    c, n, _i, _d = t.ray_cast(Vector((x, y, z)), Vector((0, -1, 0)))
    return (c, n) if c is not None else (Vector((x, 0.1, z)), Vector((0, 1, 0)))


def na_curva(pts, x):
    """Altura da boca em x: pontos (x, altura) ligados macio; x negativo usa o mesmo lado se a lista só tem positivos (boca simétrica)."""
    if pts[0][0] >= 0:
        x = abs(x)
    if x <= pts[0][0]:
        return pts[0][1]
    for (a, u), (b, v) in zip(pts, pts[1:]):
        if x <= b:
            return u + (v - u) * suave((x - a) / (b - a))
    return pts[-1][1]


def mandibula(S, hy, z0, h=0.0, w=0.1, incl=0.0, yf=0.2, corta=(), inteiras=(), lingua=None, fora=None, ang=32, sobe=0, macio=0.05, bico=None, bx=None, sapo=None, torto=0.0, curva=None):
    """Boca que abre como a de bicho de verdade: a pele não se solta em lugar nenhum. A cara é rasgada na linha da boca só até o canto
    (y = hy); dali para trás a bochecha e a garganta esticam junto com o queixo. O movimento fica no atributo "abre" (vira a forma "abre").
    Linha da boca: z0 + h*(x/w)^2 + incl*(y - yf). corta = peças rasgadas; inteiras = peças presas no queixo (dentes, papo).
    ang = quanto o queixo desce (graus); sobe = quanto o bico de cima levanta (aves); lingua = língua deitada (y, meia largura, meio comprimento);
    fora = língua para fora (x, meia largura, quanto pende); bico = cor da parte de baixo do bico.
    bx = cara chata (esquilo, coelho, felino...): a boca só abre até bx de cada lado e o queixo desce em U, sem rasgar a bochecha.
    sapo = (meia largura, alcance): língua presa na FRENTE do queixo e dobrada para trás; a forma "lingua_frente" é o bote."""
    # por dentro é como fantoche de feltro: placa em U dobrada no fundo, chão mais claro, céu mais escuro e a garganta quase preta na dobra
    boca, ceu, goela = mat("boca", (0.5, 0.07, 0.12)), mat("boca_ceu", (0.36, 0.04, 0.09)), mat("goela", (0.09, 0.01, 0.03))
    chao_boca = []

    def linha(x, y):
        if curva:
            return na_curva(curva, x) + incl * (y - yf)
        return h * min((x / w) ** 2, 1.7) + incl * (y - yf) + torto * min(max(0.0, -x / w) ** 2, 1.7)   # torto = canto direito mais alto
    S = list(S)
    if len(corta) >= 2 and all(len(o.data.materials) == 1 for o in corta):
        k = S.index(corta[0])
        S = [o for o in S if o not in corta]
        corta = [uma_peca(corta)]
        S.insert(k, corta[0])
    J = list(inteiras)
    alvo = arvore(corta[0])
    pivo = [z0 + linha(0, hy)]

    def gira(co, a):
        dy, dz = co.y - hy, co.z - pivo[0]
        c, n = math.cos(a), math.sin(a)
        return Vector((0, dy * c - dz * n - dy, dy * n + dz * c - dz))

    def largo(x, z):
        if bx is None:
            return 1.0
        b = bx + max(0.0, z0 + linha(x, hy) - z) * 1.3
        return max(0.0, 1 - (x / b) ** 2) ** 0.6

    def desce(co):
        d, zl = co.y - hy, z0 + linha(co.x, co.y)
        k = suave((d + macio) / (2 * macio)) * (suave((zl - co.z) / 0.035) * (1 - suave(d / 0.02)) + suave(d / 0.02))
        return gira(co, -math.radians(ang) * k) * largo(co.x, co.z)
    for o in corta:
        bm = bmesh.new()
        bm.from_mesh(o.data)
        ly = bm.verts.layers.float_vector.new("abre")   # antes de tudo: criar camada depois invalida os vértices guardados
        for v in bm.verts:
            v.co.z -= linha(v.co.x, v.co.y)
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=1e-6, plane_co=(0, hy, 0), plane_no=(0, 1, 0))
        f = [q for q in bm.faces if q.calc_center_median().y > hy]
        g = list({v for q in f for v in q.verts}) + list({e for q in f for e in q.edges}) + f
        bmesh.ops.bisect_plane(bm, geom=g, dist=1e-6, plane_co=(0, 0, z0), plane_no=(0, 0, 1))
        for x_ in (-bx, bx) if bx else ():
            f = [q for q in bm.faces if q.calc_center_median().y > hy]
            g = list({v for q in f for v in q.verts}) + list({e for q in f for e in q.edges}) + f
            bmesh.ops.bisect_plane(bm, geom=g, dist=1e-6, plane_co=(x_, 0, 0), plane_no=(1, 0, 0))
        na = lambda v: abs(v.co.z - z0) < 2e-5 and v.co.y > hy - 2e-5 and (bx is None or abs(v.co.x) < bx + 2e-5)
        labio = [e for e in bm.edges if na(e.verts[0]) and na(e.verts[1]) and len(e.link_faces) == 2
                 and (e.link_faces[0].calc_center_median().z - z0) * (e.link_faces[1].calc_center_median().z - z0) < 0]
        if bx and labio:   # só o rasgo da frente: o plano também passava de raspão do lado da bochecha e abria um furinho
            falta, grupos = set(labio), []
            while falta:
                pilha, g_ = [falta.pop()], []
                while pilha:
                    e = pilha.pop()
                    g_.append(e)
                    for v in e.verts:
                        for f_ in v.link_edges:
                            if f_ in falta:
                                falta.remove(f_)
                                pilha.append(f_)
                grupos.append(g_)
            labio = max(grupos, key=lambda g_: max(v.co.y for e in g_ for v in e.verts))
        # contorno fechado pela corda de trás → tampa (céu da boca e assoalho)
        tb = bmesh.new()
        mp = {}
        for e in labio:
            for v in e.verts:
                if v not in mp:
                    mp[v] = tb.verts.new(v.co)
            tb.edges.new((mp[e.verts[0]], mp[e.verts[1]]))
        pontas = sorted([v for v in tb.verts if len(v.link_edges) == 1], key=lambda v: v.co.x)
        if len(pontas) >= 2:
            pivo[0] = z0 + linha(pontas[-1].co.x, hy)
        for a, b in zip(pontas[::2], pontas[1::2]):
            if not tb.edges.get((a, b)):
                tb.edges.new((a, b))
        cordas = [(a.co.copy(), b.co.copy()) for a, b in zip(pontas[::2], pontas[1::2])]
        bmesh.ops.triangle_fill(tb, use_beauty=True, use_dissolve=False, edges=tb.edges[:], normal=(0, 0, 1))
        fundo_y = min((v.co.y for v in tb.verts), default=hy)
        for _k in range(3):   # miolo da placa: malha fina para poder afundar e escurecer no fundo
            longas = [e for e in tb.edges if e.calc_length() > 0.012]
            if longas:
                bmesh.ops.subdivide_edges(tb, edges=longas, cuts=1)
                bmesh.ops.triangulate(tb, faces=[q for q in tb.faces if len(q.verts) > 3])
        borda = [v.co.copy() for v in tb.verts if v.is_boundary]
        for v in tb.verts:
            v.tag = v.is_boundary
        cova = {v: 0.0 if v.tag else min(1.0, min((v.co - b).length for b in borda) / 0.03) for v in tb.verts}
        # parede do fundo: em cara chata a dobra fica na frente da dobradiça e, aberta, o céu e o chão se separavam ali (via-se o avesso da cabeça)
        fundos = []
        for e in tb.edges:
            u, v = sorted(e.verts, key=lambda q: q.co.x)
            for a, b in cordas:
                if e.is_boundary and (b - a).length > 1e-6 and all((q.co - a).cross((b - a).normalized()).length < 1e-5 for q in (u, v)):
                    fundos.append((u.co.copy(), v.co.copy()))
        tampas = [[(v.co.copy(), cova[v]) for v in q.verts] for q in tb.faces if q.calc_area() > 1e-9]
        tb.free()
        bmesh.ops.split_edges(bm, edges=labio)
        k = len(o.data.materials)
        for m_ in (boca, ceu, goela):
            o.data.materials.append(m_)
        baixo = {v for v in bm.verts if v.link_faces and sum(q.calc_center_median().z - z0 for q in v.link_faces) < 0}
        def cabe(c, dz):   # quanto dá para afundar antes de sair pelo outro lado da pele
            q = c + Vector((0, 0, linha(c.x, c.y)))
            a = alvo.ray_cast(q + Vector((0, 0, math.copysign(0.0008, dz))), Vector((0, 0, math.copysign(1, dz))))
            return math.copysign(min(abs(dz), a[3] * 0.4), dz) if a[0] is not None else 0.0
        for t in tampas:
            cima = (t[1][0] - t[0][0]).cross(t[2][0] - t[0][0]).z > 0
            no_fundo = sum(c.y for c, _f in t) / 3 < fundo_y + min(0.03, (yf - fundo_y) * 0.3)
            for eh_baixo in (True, False):
                vs = [bm.verts.new(c + Vector((0, 0, cabe(c, (-0.012 if eh_baixo else 0.016) * f_)))) for c, f_ in (t if cima == eh_baixo else t[::-1])]
                q = bm.faces.new(vs)
                q.material_index, q.smooth = k + (2 if no_fundo else 0 if eh_baixo else 1), True
                if eh_baixo:
                    baixo.update(vs)
                    chao_boca.append([v.co + Vector((0, 0, linha(v.co.x, v.co.y))) for v in vs])
        meio = {}   # bolso da garganta: chão e céu continuam para trás da corda e se encontram lá no fundo
        if bx and fundos:
            xa, xb = min(a.x for a, _b in fundos), max(b.x for _a, b in fundos)
            tras = lambda c: c - Vector((0, 0.055 * math.sqrt(max(0.0, math.sin(math.pi * (c.x - xa) / max(1e-6, xb - xa)))), 0))
            fio = sorted({(round(c.x, 6), round(c.y, 6), round(c.z, 6)): c for par in fundos for c in par}.values(), key=lambda c: c.x)
            em_baixo, la_atras, la_cima, em_cima = [[bm.verts.new(g(c)) for c in fio] for g in (lambda c: c, tras, tras, lambda c: c)]   # soldados: solto, o contorno preto riscava
            baixo.update(em_baixo)
            meio.update(zip(la_atras, fio))
            for q in range(len(fio) - 1):
                for vs, cor in (((em_baixo[q], em_baixo[q + 1], la_atras[q + 1], la_atras[q]), 0), ((la_cima[q + 1], la_cima[q], la_atras[q], la_atras[q + 1]), 2), ((em_cima[q + 1], em_cima[q], la_cima[q], la_cima[q + 1]), 1)):
                    f_ = bm.faces.new(vs)
                    f_.material_index, f_.smooth = k + cor, True
        if bico:
            o.data.materials.append(bico)
            for q in bm.faces:
                if q.material_index not in (k, k + 1, k + 2) and q.calc_center_median().z < z0:
                    q.material_index = k + 3
        for v in bm.verts:
            v.co.z += linha(v.co.x, v.co.y)
            if v in meio:
                v[ly] = desce(meio[v] + Vector((0, 0, linha(meio[v].x, meio[v].y))))
            elif v in baixo:
                v[ly] = desce(v.co)
            elif sobe and v.co.y > hy:
                v[ly] = gira(v.co, math.radians(sobe) * suave((v.co.y - hy) / 0.03))
        bm.to_mesh(o.data)
        bm.free()
    if lingua:
        # feltro grosso: nasce na garganta, deita acompanhando o chão da boca, tem sulco no meio e a ponta mole
        from mathutils.bvhtree import BVHTree
        y, lw, lc = lingua
        piso = BVHTree.FromPolygons([c for t in chao_boca for c in t], [(3 * i, 3 * i + 1, 3 * i + 2) for i in range(len(chao_boca))])
        l = ball(mat("lingua", (0.93, 0.36, 0.42)), (0, 0, 0), (1, 1, 1), seg=32)
        y1 = min(y + lc, yf - (0.03 if bx else 0.012)) if not bico and yf > y else y + lc
        if bx:   # a ponta não chega no beiço: fechada, ela aparecia no meio do sorriso
            y1 = min(y1, de_frente(alvo, 0, z0 + linha(0, yf))[0].y - 0.026)
        y0 = min(hy + 0.006, y - lc) if not bico else y - lc
        la, fr = l.data.attributes.new("lado", "FLOAT_VECTOR", "POINT"), l.data.attributes.new("frente", "FLOAT_VECTOR", "POINT")
        for v in l.data.vertices:
            q = (v.co.y + 1) / 2   # 0 na garganta, 1 na ponta
            cheio = ((1 - abs(v.co.y) ** 4) ** 0.25 / max(0.05, math.sqrt(max(0.0, 1 - v.co.y ** 2)))) if abs(v.co.y) < 0.9995 else 1.0
            x, yy = v.co.x * min(cheio, 3.0) * lw * (0.66 + 0.34 * math.sin(math.pi * min(1.0, 0.12 + q * 0.62))), y0 + (y1 - y0) * q
            a = piso.ray_cast(Vector((x, yy, z0 + 0.3)), Vector((0, 0, -1)))[0]
            if a is None:
                a = piso.find_nearest(Vector((x, yy, z0)))[0] or Vector((x, yy, z0))
            alt = v.co.z * 0.009 * (1 - 0.55 * math.exp(-(v.co.x / 0.22) ** 2) * (1 if v.co.z > 0 else 0))
            v.co = Vector((x, yy, a.z + 0.007 + alt))   # ponta redonda de colher, não de lança
            la.data[v.index].vector = Vector((lw * 0.4, 0, 0)) * q ** 1.6
            fr.data[v.index].vector = Vector((0, (y1 - y0) * 0.1, (y1 - y0) * 0.34)) * q ** 2.2
        J.append(l)
    if fora:   # nasce no fundo da boca, passa por cima do lábio e pende encostada no queixo
        x, lw, comp = fora
        c = de_frente(alvo, x, z0 + linha(x, yf))[0]
        zl = z0 + linha(x, c.y)
        # uma língua só, da garganta à ponta: larga no fundo, deitada no chão da boca, dobra macia no lábio e pende
        pts = [(x * 0.1, hy + 0.025, zl - 0.006), (x * 0.4, hy + (c.y - hy) * 0.45, zl - 0.002), (x * 0.8, c.y - 0.022, zl + 0.003), (x * 0.97, c.y - 0.002, zl + 0.003)]
        rad = [(lw * 1.2, 0.022, 0.009), (lw * 1.18, 0.02, 0.0095), (lw * 1.08, 0.015, 0.0095), (lw * 1.03, 0.011, 0.01)]
        ly = c.y
        for t in (0.35, 0.7, 1.0):
            z = zl - 0.01 - comp * t
            y = de_frente(alvo, x, z)[0].y
            ly = max(ly - 0.02, y)
            pts.append((x * (1 + 0.12 * t), ly + 0.006, z))
            rad.append((lw * (1.03 if t < 0.9 else 0.9), 0.0088, 0.012 if t < 0.9 else 0.016))
        l = blob("l", mat("lingua", (0.98, 0.42, 0.48)), chain(pts, rad, 6), voxel=0.005, it=2)
        # mole: formas "lingua_lado" (balança) e "lingua_frente" (voa para a frente); a ponta mexe mais que a raiz
        la, fr = l.data.attributes.new("lado", "FLOAT_VECTOR", "POINT"), l.data.attributes.new("frente", "FLOAT_VECTOR", "POINT")
        for v in l.data.vertices:
            q = max(0.0, min(1.0, (zl - 0.012 - v.co.z) / comp))
            la.data[v.index].vector = Vector((comp * 0.75, 0, comp * 0.2 * q)) * q ** 1.4
            fr.data[v.index].vector = Vector((0, comp * 0.9, comp * 0.45 * q)) * q ** 1.4
        J.append(l)
    if sapo:   # língua de sapo: nasce no beiço de baixo, descansa dobrada para dentro e é jogada para fora, com a ponta em coração e grudenta
        from mathutils.bvhtree import BVHTree
        lw, alcance = sapo
        piso = BVHTree.FromPolygons([c for t in chao_boca for c in t], [(3 * i, 3 * i + 1, 3 * i + 2) for i in range(len(chao_boca))])
        y1 = de_frente(alvo, 0, z0 + linha(0, yf))[0].y - 0.022
        y0 = hy + 0.05
        l = ball(mat("lingua", (0.93, 0.36, 0.42)), (0, 0, 0), (1, 1, 1), seg=40)
        la, fr = l.data.attributes.new("lado", "FLOAT_VECTOR", "POINT"), l.data.attributes.new("frente", "FLOAT_VECTOR", "POINT")
        for v in l.data.vertices:
            s = (1 - v.co.y) / 2   # 0 = presa no beiço, 1 = ponta solta (no fundo da boca)
            cheio = min(2.6, (max(0.0, 1 - abs(v.co.y) ** 4)) ** 0.25 / max(0.05, math.sqrt(max(0.0, 1 - v.co.y ** 2))))
            lx, lz = v.co.x * cheio, v.co.z * cheio
            larg = lw * (0.72 + 0.5 * suave((s - 0.45) / 0.5))
            corte = max(0.0, (s - 0.8) / 0.2) * math.exp(-(lx / 0.32) ** 2)   # as duas pontas
            y = y1 - (y1 - y0) * (s - 0.13 * corte)
            a = piso.ray_cast(Vector((lx * larg, y, z0 + 0.3)), Vector((0, 0, -1)))[0]
            a = a or piso.find_nearest(Vector((lx * larg, y, z0)))[0]
            gordo = 0.0075 + 0.0045 * suave((s - 0.6) / 0.4)
            rest = Vector((lx * larg, y, a.z + 0.007 + lz * gordo))
            fina = 0.62 + 0.38 * abs(2 * min(1.0, s / 0.78) - 1) if s < 0.78 else 1.12   # esticada, afina no meio e a ponta fica gorda
            bote = Vector((lx * larg * fina, y1 + alcance * (s - 0.07 * corte), a.z + 0.012 + math.sin(s * 2.4) * alcance * 0.16 - lz * gordo * (0.75 if s < 0.78 else 1.25)))
            v.co = rest
            fr.data[v.index].vector = bote - rest
            la.data[v.index].vector = Vector((lw * 0.5 * s, 0, 0.0))
        J.append(l)
    for o in J:   # peças duras: giram inteiras
        at = o.data.attributes.new("abre", "FLOAT_VECTOR", "POINT")
        for v in o.data.vertices:
            at.data[v.index].vector = gira(v.co, -math.radians(ang)) * largo(v.co.x if o.data.materials[0].name == "lingua" else sum(w.co.x for w in o.data.vertices) / len(o.data.vertices), v.co.z)
    return [o for o in S if o not in inteiras] + J


def traco_corte(m, corta, xs, z0, h=0.0, w=0.1, incl=0.0, yf=0.2, r=0.004, curva=None):
    """Traço da boca exatamente em cima do corte da mandíbula (mesmos números), afinando nos cantos como risco de pincel."""
    ts = [arvore(o) for o in corta]
    pts = []
    N = 24
    for k in range(N + 1):
        x = xs[0] + (xs[1] - xs[0]) * k / N
        y = yf
        for _ in range(8):
            z = z0 + (na_curva(curva, x) if curva else h * min((x / w) ** 2, 1.7)) + incl * (y - yf)
            y = max(de_frente(t, x, z)[0].y for t in ts)
        pts.append((x, y, z))
    return riso(tube(m, pts, r, taper=lambda t: 0.3 + 0.7 * math.sin(math.pi * t) ** 0.6))


def risco_nariz(m, corta, z1, z2, r=0.0034):
    """O risquinho que desce do nariz até o lábio (filtro)."""
    ts = [arvore(o) for o in corta]
    return tube(m, [(0, max(de_frente(t, 0, z1 + (z2 - z1) * k / 8)[0].y for t in ts) + 0.0004, z1 + (z2 - z1) * k / 8) for k in range(9)], r)


def riso(o):
    """Traço do sorriso: peça separada, que o jogo esconde enquanto a boca está aberta."""
    o["riso"] = 1
    return o


# bigode de cada bicho: (x, altura da almofada, distância entre os fios, comprimento, claro?, fileiras). Fios curtos na frente e longos atrás, em
# fileiras; quem fuça com o beiço (hipopótamo, burro, ovelha, porco) tem só uns pelos curtos. Ave, réptil, sapo e macaco não têm.
FIOS = {"loba": (0.029, 0.15, 0.006, 0.044, 0, 2), "loba_dupla": (0.029, 0.15, 0.006, 0.044, 0, 2),
        "gata": (0.05, 0.132, 0.011, 0.2, 1, 3), "leopardo": (0.054, 0.134, 0.012, 0.2, 1, 3), "ziriguidum": (0.062, 0.14, 0.012, 0.16, 1, 3),
        "jubisco": (0.04, 0.15, 0.01, 0.13, 0, 3), "bruna": (0.045, 0.15, 0.011, 0.09, 0, 3),
        "chihuahua": (0.04, 0.142, 0.009, 0.1, 0, 3), "caramelo": (0.05, 0.132, 0.012, 0.1, 0, 3), "buldogue": (0.075, 0.115, 0.013, 0.07, 0, 3),
        "guaxinim": (0.042, 0.128, 0.011, 0.13, 1, 3), "coelho": (0.054, 0.15, 0.01, 0.16, 0, 3), "esquilo": (0.046, 0.152, 0.009, 0.13, 0, 3),
        "capivara": (0.065, 0.14, 0.014, 0.08, 0, 3), "rato": (0.036, 0.142, 0.009, 0.17, 0, 3), "pantera": (0.066, 0.166, 0.013, 0.18, 0, 2), "jonento": (0.11, 0.13, 0.024, 0.035, 0, 2), "burro": (0.055, 0.1, 0.016, 0.035, 0, 2), "ovelha": (0.045, 0.125, 0.013, 0.04, 0, 2)}


def fios(cab, nome):
    cx, cz, pad, L, claro, filas = FIOS[nome]
    t = arvore(cab)
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    N = 7
    for s in (-1, 1):
        for r in range(filas):
            for c in range(3):
                x, z = (cx + (c - 1) * pad * 1.25) * s, cz + ((filas - 1) / 2 - r) * pad - (c - 1) * pad * 0.2
                p0 = de_frente(t, x, z)[0]
                comp = L * (0.55, 0.8, 1.0)[c] * (1.0, 0.95, 0.85)[r]
                el, gi = math.radians((14, -2, -18)[r] + (c - 1) * 3), math.radians((46, 30, 14)[c])
                d = Vector((math.cos(el) * math.cos(gi) * s, math.cos(el) * math.sin(gi), math.sin(el)))
                aneis = []
                for k in range(N + 1):
                    q = k / N
                    p = p0 + d * (comp * q - 0.004) + Vector((0, -0.34, -0.2)) * comp * q * q
                    raio = 0.00125 * (1 - q) + 0.00025
                    lado = d.cross(Vector((0, 0, 1))).normalized()
                    alto = lado.cross(d)
                    aneis.append([bm.verts.new(p + (lado * math.cos(a) + alto * math.sin(a)) * raio) for a in (0, 2.0944, 4.1888)])
                fase = (r * 3 + c) / 9.0
                for k in range(N):
                    for j in range(3):
                        f = bm.faces.new((aneis[k][j], aneis[k][(j + 1) % 3], aneis[k + 1][(j + 1) % 3], aneis[k + 1][j]))
                        for l, q in zip(f.loops, (k, k, k + 1, k + 1)):
                            l[uv].uv = (fase, 1 - q / N)   # o glTF vira o V: no jogo a raiz é 0
    return link("Fios", bm, mat("fio_claro", (0.96, 0.95, 0.93)) if claro else mat("fio_escuro", (0.13, 0.09, 0.09)))


def alisa_normais(o, vezes=6):
    """O corte da pintura deixa triângulos finíssimos com a direção torta e o contorno preto fura ali. A direção de cada
    ponto vira a média da vizinhança (por área), só entre vizinhos que olham para o mesmo lado: dobra de verdade continua."""
    me = o.data
    n = [Vector((0, 0, 0)) for _ in me.vertices]
    viz = [set() for _ in me.vertices]
    for f in me.polygons:
        vs = f.vertices
        for i, v in enumerate(vs):
            n[v] += f.normal * f.area
            viz[v].add(vs[i - 1])
            viz[vs[i - 1]].add(v)
    n = [q.normalized() if q.length > 0 else Vector((0, 0, 1)) for q in n]
    for _ in range(vezes):
        novo = []
        for i, q in enumerate(n):
            soma = q.copy()
            for j in viz[i]:
                d = q.dot(n[j])
                if d > 0.2:
                    soma += n[j] * d
            novo.append(soma.normalized())
        n = novo
    me.normals_split_custom_set([n[l.vertex_index] if f.use_smooth else f.normal for f in me.polygons for l in (me.loops[k] for k in f.loop_indices)])


def assenta(q, solid, n=8):
    """Traço da boca assentado na cara: cada volta do fio vai para a pele mais próxima, meio enterrada. Sem isto ele entrava no focinho e saía do
    outro lado, picotado (a boca da Loba, 29/12)."""
    from mathutils.bvhtree import BVHTree
    vs, fs = [], []
    for o in solid:
        nomes = [m.name if m else "" for m in o.data.materials]
        if not any(x.startswith(("pele", "focinho", "bico", "disco", "mancha", "barriga", "claro")) for x in nomes):
            continue
        b = len(vs)
        vs += [o.matrix_world @ v.co for v in o.data.vertices]
        fs += [[b + i for i in p.vertices] for p in o.data.polygons if not nomes[p.material_index].startswith(("boca", "goela", "lingua", "dente", "gengiva"))]
    me = q.data
    if not fs or len(me.vertices) % n:
        print("RISO solto", q.name, len(me.vertices), [m.name for o in solid for m in o.data.materials])
        return
    t = BVHTree.FromPolygons(vs, fs)
    mov = []
    for k in range(0, len(me.vertices), n):
        c = sum((me.vertices[k + j].co for j in range(n)), Vector()) / n
        r = (me.vertices[k].co - c).length
        p, no, _, _ = t.find_nearest(c)
        if no.y < 0 and abs(no.y) > 0.6:
            no = -no
        d = p + no * r * 0.25 - c
        f, nf, _, _ = t.ray_cast(Vector((c.x, 0.7, c.z)), Vector((0, -1, 0)))   # visto de frente: não sai da dobra do focinho para as bochechas
        if f and (f - c).length < 0.035:
            nf = nf if nf.y > 0 else -nf
            x = max(0.0, min(1.0, (nf.y - 0.2) / 0.25))
            d = d.lerp(f + nf * r * 0.25 - c, x)
        mov.append(d)
    for _ in range(3):   # macio de volta em volta
        mov = [(mov[max(i - 1, 0)] + mov[i] * 2 + mov[min(i + 1, len(mov) - 1)]) / 4 for i in range(len(mov))]
    print("riso", q.name, "ate %.1f mm" % (max(m.length for m in mov) * 1000))
    for k, m in enumerate(mov):
        for j in range(n):
            me.vertices[k * n + j].co += m


# pescoço comprido demais (briga com o ombro e a gola): quanto encurta e até que altura vai o pescoço. O resto da cabeça desce inteiro.
CURTO = {"cavalo": (0.05, 0.15), "pato": (0.034, 0.12), "galinha": (0.05, 0.13), "tucano": (0.0, 0.1)}


def encurta(d, zc):
    def f(z):
        return z - d if z >= zc else z * (zc - d) / zc if z > 0 else z
    for q in bpy.context.scene.objects:
        if q.type != "MESH":
            q.location.z = f(q.location.z)
            continue
        if q.parent is not None:
            continue
        if q.location.z > 0.01:      # olho, orelha, chapéu: peça com o seu próprio centro
            q.location.z = f(q.location.z)
        else:
            for v in q.data.vertices:
                v.co.z = f(v.co.z)


def finish(name, solid, esc=1.0, sobe=0.0):
    risos = [o for o in solid if o.get("riso")]
    if risos:
        solid = [o for o in solid if not o.get("riso")]
        for q in risos:
            assenta(q, solid)
        join("Sorriso", risos)
    o = join("Cabeca", solid)
    if CURTO.get(name, (0, 0))[0]:
        encurta(*CURTO[name])
    for q in bpy.context.scene.objects:   # UV em caixa (6 cm por azulejo): a pelúcia da pele e o feltro da boca
        if q.type == "MESH" and not q.name.startswith(("Olho", "Pupila")):
            uv = q.data.uv_layers.get("UVMap") or q.data.uv_layers.new(name="UVMap")
            for p in q.data.polygons:
                e = max(range(3), key=lambda i: abs(p.normal[i]))
                for li in p.loop_indices:
                    c = q.data.vertices[q.data.loops[li].vertex_index].co
                    uv.data[li].uv = [(c.y, c.z), (c.x, c.z), (c.x, c.y)][e][0] / 0.06, [(c.y, c.z), (c.x, c.z), (c.x, c.y)][e][1] / 0.06
    for q in bpy.context.scene.objects:   # luz lisa: sem isto a massinha aparece em manchas quadradas
        if q.type == "MESH" and not q.name.startswith(("Olho", "Pupila")):
            alisa_normais(q, 10)
    if name in FIOS:
        fios(o, name)
    mole = {}
    for n in ("lado", "frente"):
        if o.data.attributes.get(n):
            mole[n] = [Vector(d.vector) for d in o.data.attributes[n].data]
            o.data.attributes.remove(o.data.attributes[n])
    at = o.data.attributes.get("abre")
    if at:
        mov = [Vector(d.vector) for d in at.data]
        o.data.attributes.remove(at)
        o.shape_key_add(name="Basis")
        k = o.shape_key_add(name="abre")
        for v, d in zip(o.data.vertices, mov):
            k.data[v.index].co = v.co + d
        for n in mole:
            k = o.shape_key_add(name="lingua_" + n)
            for v, d in zip(o.data.vertices, mole[n]):
                k.data[v.index].co = v.co + d
        # "chao": susto de desenho, o queixo despenca meio metro na frente do peito. A metade da frente desce inteira e o resto estica atrás dela
        # reto: logo abaixo da boca o pano já está no prumo da ponta (se cada ponto só descesse, a boca abria na diagonal)
        fundo = max(-d.z for d in mov)
        perto = [v.co.y for v, d in zip(o.data.vertices, mov) if 0.5 < -d.z / fundo < 0.7]
        prumo = sum(perto) / max(1, len(perto))
        frente = max(0.0, {"jonento": 0.235, "porco": 0.175, "coaxo": 0.17, "buldogue": 0.17}.get(name, 0.15) - prumo)   # só o que falta para passar na frente do peito
        k = o.shape_key_add(name="chao")
        for v, d in zip(o.data.vertices, mov):
            c = max(0.0, -d.z / fundo)
            q = suave(c / 0.62)
            y = v.co.y + (max(0.0, prumo - v.co.y) * suave(q / 0.1)) + frente * suave(q / 0.1)
            k.data[v.index].co = Vector((v.co.x, y, v.co.z - 0.5 * q))
    if esc != 1.0 or sobe:   # a mesma cabeça em outro tamanho
        for q in bpy.context.scene.objects:
            if q.type == "MESH":
                q.data.transform(Matrix.Scale(esc, 4), shape_keys=True)
            q.location = q.location * esc
            q.matrix_parent_inverse.translation = q.matrix_parent_inverse.translation * esc
            if q.parent is None:
                q.location.z += sobe
    path = os.path.join(OUT, "cabeca_%s.glb" % name)
    for vez in range(12):   # Windows: arquivo preso por um instante (EINVAL)
        try:
            bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=False, export_yup=True)
            break
        except RuntimeError:
            if vez == 11:
                raise
            __import__('time').sleep(0.5)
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
    S.append(riso(smile(bk, (0, 0.196, 0.088), 0.062, 0.026, bend=0.03)))
    pintar(S[0], mat("bochecha", (0.86, 0.72, 0.42)), uniao(*[elipse(0.108 * s, 0.145, 0.024, 0.017) for s in (-1, 1)]))
    H = [blob("h", gr, [((0, -0.05, 0.33), (0.165, 0.14, 0.09)), ((0, -0.09, 0.43), 0.075)] + chain([(-0.15, 0.05, 0.31), (-0.05, 0.13, 0.36), (0.06, 0.13, 0.37), (0.15, 0.05, 0.31)], [0.03, 0.035, 0.035, 0.03], 4))]
    H += two(lambda s: tube(mat("agulha", (0.85, 0.3, 0.45)), [(-0.13 * s, -0.09, 0.38), (0, -0.09, 0.43), (0.14 * s, -0.09, 0.49)], 0.007))
    H += two(lambda s: ball(mat("agulha", (0.85, 0.3, 0.45)), (0.145 * s, -0.09, 0.492), 0.014))
    join("Chapeu", H, (0, 0, 0.33))
    for s in (-1, 1):
        eye(s, (0.074 * s, 0.13, 0.245), 0.058, lid=sk, lid_c=0.14)
        S.append(ring(mat("armacao", (0.62, 0.2, 0.42)), (0.076 * s, 0.185, 0.243), 0.071, 0.008))
        brow(s, (0.085 * s, 0.15, 0.335), 0.036, 0.018, gr, 20)
    S.append(tube(mat("armacao", (0.62, 0.2, 0.42)), [(-0.012, 0.19, 0.25), (0, 0.2, 0.26), (0.012, 0.19, 0.25)], 0.007))
    S = mandibula(S, 0.07, 0.088, 0.02, 0.062, corta=S[:1], lingua=(0.14, 0.04, 0.045), ang=30, bx=0.078)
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
    S.append(riso(smile(bk, (0.012, 0.243, 0.1), 0.052, 0.024, bend=0.055, skew=0.012)))
    for s in (-1, 1):   # orelhas redondas com miolo escuro e borda branca
        o = blob("o", sk, chain([(0.115 * s, -0.01, 0.31), (0.165 * s, -0.015, 0.405)], [(0.062, 0.034, 0.05), (0.044, 0.026, 0.044)], 6), voxel=0.007, it=3)
        pintar(o, wh, lambda v, s=s: 1 - math.hypot((v.x - 0.158 * s) / 0.041, (v.z - 0.395) / 0.05) if v.y > -0.004 else -1)
        pintar(o, dk, lambda v, s=s: 1 - math.hypot((v.x - 0.156 * s) / 0.029, (v.z - 0.388) / 0.037) if v.y > -0.004 else -1)
        ear(s, [o], (0.115 * s, -0.01, 0.31))
        eye(s, (0.08 * s, 0.121, 0.222), 0.058, sc=(1, 0.85, 1.15), look=(-0.14 * s, 0))
        brow(s, (0.085 * s, 0.158, 0.312 if s < 0 else 0.3), 0.036, 0.018, dk, -12)
    H = [blob("h", red, [((0, -0.025, 0.325), (0.182, 0.162, 0.105)), ((0, -0.03, 0.365), (0.15, 0.14, 0.09))], voxel=0.008, it=4)]
    pintar(H[0], sk, lambda v: min(1 - math.hypot(v.x / 0.06, (v.z - 0.335) / 0.042), (v.z - 0.335) * 20) if v.y > 0 else -1)   # abertura do boné virado
    H += [blob("h2", red, [((0, -0.2, 0.3), (0.105, 0.09, 0.012), (-16, 0, 0))], voxel=0.006, it=2), ball(wh, (0, -0.03, 0.458), 0.016)]
    join("Chapeu", H, (0, 0, 0.33))
    S = mandibula(S, 0.09, 0.1, 0.022, 0.055, corta=S[:1], fora=(0.036, 0.019, 0.03), ang=32)
    mouth((0, 0.235, 0.098), 1.1)
    finish("guaxinim", S)


def two_l(f):
    return f(-1) + f(1)


def coruja():
    sk, lt, dk = mat("pele", (0.55, 0.37, 0.2)), mat("disco", (0.87, 0.74, 0.54)), mat("pele2", (0.36, 0.23, 0.12))
    bk, orange = mat("preto", BLACK), mat("bico", (1, 0.62, 0.1))
    S = [blob("c", sk, [((0, 0, 0.2), (0.215, 0.175, 0.185)), ((0, 0, 0.1), (0.18, 0.15, 0.1))] + two_l(lambda s: chain([(0.1 * s, 0.03, 0.33), (0.24 * s, 0.0, 0.46)], [0.05, 0.008], 7)))]
    S.append(blob("d", lt, two_l(lambda s: [((0.092 * s, 0.1, 0.215), (0.115, 0.075, 0.12))]) + [((0, 0.12, 0.13), (0.07, 0.06, 0.06))], it=4))
    B = blob("b", orange, chain([(0, 0.165, 0.18), (0, 0.232, 0.152), (0, 0.246, 0.121)], [(0.036, 0.034, 0.032), (0.027, 0.026, 0.024), (0.008, 0.01, 0.007)], 8) + chain([(0, 0.15, 0.108), (0, 0.222, 0.107)], [(0.031, 0.034, 0.018), (0.012, 0.016, 0.009)], 7), voxel=0.005, it=3, keep=0.8)
    S.append(B)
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
    S = mandibula(S, 0.15, 0.118, corta=[B], lingua=(0.172, 0.012, 0.024), ang=26, sobe=8, macio=0.02, bico=mat("bico2", (0.88, 0.48, 0.06)))
    mouth((0, 0.2, 0.116), 0.7)
    finish("coruja", S)


def buldogue():
    sk, lt, dk = mat("pele", (0.84, 0.67, 0.44)), mat("focinho", (0.96, 0.88, 0.74)), mat("mancha", (0.42, 0.26, 0.14))
    bk, br = mat("preto", BLACK), mat("couro", (0.47, 0.28, 0.12))
    S = [blob("c", sk, [((0, 0, 0.21), (0.2, 0.165, 0.155)), ((0, 0.05, 0.1), (0.19, 0.13, 0.09)), ((0, 0.13, 0.285), (0.09, 0.045, 0.03))])]
    S.append(blob("f", lt, two_l(lambda s: [((0.085 * s, 0.13, 0.125), (0.095, 0.085, 0.07)), ((0.135 * s, 0.11, 0.06), (0.06, 0.06, 0.06))]) + [((0, 0.13, 0.055), (0.09, 0.08, 0.04))]))   # bochechonas caídas
    S.append(ball(bk, (0, 0.215, 0.185), (0.046, 0.03, 0.03)))
    S.append(riso(tube(bk, [(0, 0.225, 0.155), (0, 0.222, 0.12), (-0.05, 0.215, 0.085), (-0.12, 0.17, 0.06), (-0.17, 0.1, 0.075)], 0.005)))
    S.append(riso(tube(bk, [(0, 0.225, 0.155), (0, 0.222, 0.12), (0.05, 0.215, 0.085), (0.12, 0.17, 0.06), (0.17, 0.1, 0.075)], 0.005)))
    yd = pele_em(S[:2], 0.06, 0.088) + 0.001
    D = two(lambda s: blob("d", mat("dente", (1, 1, 0.94)), chain([(0.06 * s, yd - 0.004, 0.078), (0.061 * s, yd, 0.1), (0.064 * s, yd + 0.002, 0.124)], [(0.0125, 0.009, 0.01), (0.0125, 0.009, 0.01), (0.006, 0.005, 0.005)], 6), voxel=0.003, it=2))   # dentões de baixo para cima
    S += D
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
    S = mandibula(S, 0.05, 0.1, -0.022, 0.1, corta=S[:2], inteiras=D, lingua=(0.13, 0.05, 0.05), ang=20, bx=0.135)
    mouth((0, 0.2, 0.07), 1.3)
    finish("buldogue", S)


def gata():
    sk, dk, pk = mat("pele", (0.4, 0.31, 0.55)), mat("pele2", (0.28, 0.21, 0.4)), mat("rosa", (1, 0.52, 0.66))
    bk, tq, gold = mat("preto", BLACK), mat("turbante", (0.08, 0.62, 0.6)), mat("ouro", (1, 0.78, 0.2))
    S = [blob("c", sk, [((0, 0, 0.22), (0.19, 0.16, 0.165)), ((0, 0.05, 0.12), (0.12, 0.12, 0.08))] + two_l(lambda s: chain([(0.12 * s, 0.03, 0.15), (0.235 * s, 0.01, 0.17)], [0.07, 0.015], 6)))]
    S.append(blob("f", mat("focinho", (0.8, 0.72, 0.88)), two_l(lambda s: [((0.035 * s, 0.155, 0.125), (0.046, 0.045, 0.036))]) + [((0, 0.14, 0.09), (0.035, 0.04, 0.03))], voxel=0.006, it=3))
    S.append(ball(pk, (0, 0.2, 0.152), (0.02, 0.014, 0.014)))
    S.append(riso(tube(bk, [(-0.06, 0.188, 0.115), (-0.03, 0.2, 0.1), (0, 0.202, 0.125), (0.03, 0.2, 0.1), (0.06, 0.188, 0.115)], 0.004)))
    for s in (-1, 1):
        ear(s, [blob("o", sk, chain([(0.12 * s, -0.01, 0.32), (0.2 * s, -0.02, 0.45)], [(0.065, 0.03, 0.05), (0.008, 0.008, 0.01)], 7), it=2), ball(pk, (0.157 * s, 0.012, 0.37), (0.028, 0.014, 0.05), (0, 32 * s, 0))], (0.12 * s, 0, 0.32))
        eye(s, (0.083 * s, 0.112, 0.225), 0.068, iris=mat("iris", (0.35, 0.92, 0.35)), lid=mat("sombra", (0.62, 0.25, 0.75)), lid_c=0.4, sc=(1.05, 0.72, 1.0), lash=True, slit=True, pupil=0.45)
        brow(s, (0.095 * s, 0.14, 0.312), 0.045, 0.014, dk, -16)
        S.append(ring(gold, (0.225 * s, 0.0, 0.1), 0.034, 0.006, (90, 0, 90)))
        S.append(ball(sk, (0.19 * s, 0.0, 0.14), (0.02, 0.02, 0.03)))
    H = [blob("h", tq, [((0, -0.03, 0.34), (0.175, 0.165, 0.09)), ((0, 0.05, 0.36), (0.12, 0.1, 0.07)), ((0, -0.03, 0.42), (0.11, 0.11, 0.06))] + chain([(-0.16, 0.05, 0.31), (0, 0.15, 0.37), (0.16, 0.05, 0.31)], [0.03, 0.045, 0.03], 7)),
         ball(gold, (0, 0.185, 0.375), (0.036, 0.018, 0.045)), ball(mat("joia", (0.95, 0.1, 0.25)), (0, 0.197, 0.375), (0.025, 0.018, 0.033)),
         blob("pena", mat("pena", (0.98, 0.45, 0.75)), chain([(0, 0.15, 0.42), (0.02, 0.1, 0.53), (0.07, 0.03, 0.6), (0.12, 0.0, 0.57)], [(0.01, 0.01, 0.02), (0.035, 0.012, 0.035), (0.035, 0.012, 0.03), (0.008, 0.008, 0.01)], 6), voxel=0.006, it=3)]
    join("Chapeu", H, (0, 0, 0.33))
    S = mandibula(S, 0.08, 0.108, 0.01, 0.06, corta=S[:2], lingua=(0.138, 0.026, 0.032), ang=25)
    mouth((0, 0.185, 0.1), 0.9)
    finish("gata", S)


def ziriguidum():
    sk, mane, dk = mat("pele", (0.92, 0.7, 0.38)), mat("juba", (0.62, 0.3, 0.1)), mat("juba2", (0.8, 0.42, 0.14))
    bk, gold = mat("preto", BLACK), mat("ouro", (1, 0.78, 0.18))
    # juba em mechas grandes, repartida no meio e varrida para trás e para os lados (referência: juba de desenho em tufos, não um sol)
    M = [((0, -0.06, 0.2), (0.225, 0.13, 0.225)), ((0, -0.03, 0.31), (0.15, 0.12, 0.09)), ((0, -0.05, 0.07), (0.2, 0.12, 0.1))]
    def mecha(p, r):
        P = []
        Q = [p[0]] + p + [p[-1]]
        for q in range(1, len(Q) - 2):   # curva macia
            for t in (0, 0.25, 0.5, 0.75):
                P.append(tuple(0.5 * (2 * b_ + (c_ - a_) * t + (2 * a_ - 5 * b_ + 4 * c_ - d_) * t * t + (3 * b_ - a_ - 3 * c_ + d_) * t ** 3) for a_, b_, c_, d_ in zip(*Q[q - 1:q + 3])))
        P.append(p[-1])
        n = len(P) - 1
        return chain(P, [max(0.008, r * math.sin(math.pi * (0.36 + 0.64 * k / n)) ** 0.8) for k in range(n + 1)], 3)
    M += two_l(lambda s: mecha([(0.1 * s, -0.03, 0.34), (0.21 * s, -0.05, 0.385), (0.3 * s, -0.08, 0.36), (0.345 * s, -0.09, 0.4)], 0.07)
               + mecha([(0.15 * s, -0.03, 0.27), (0.27 * s, -0.05, 0.275), (0.345 * s, -0.08, 0.215), (0.4 * s, -0.09, 0.235)], 0.078)
               + mecha([(0.15 * s, -0.03, 0.18), (0.27 * s, -0.04, 0.155), (0.325 * s, -0.06, 0.075), (0.375 * s, -0.07, 0.075)], 0.076)
               + mecha([(0.13 * s, -0.02, 0.1), (0.23 * s, -0.02, 0.055), (0.265 * s, -0.03, -0.02), (0.31 * s, -0.04, -0.035)], 0.066)
               + mecha([(0.1 * s, -0.12, 0.3), (0.16 * s, -0.2, 0.22), (0.17 * s, -0.215, 0.1), (0.21 * s, -0.23, 0.05)], 0.07)
               + mecha([(0.06 * s, -0.12, 0.16), (0.1 * s, -0.19, 0.07), (0.1 * s, -0.195, -0.03), (0.125 * s, -0.215, -0.07)], 0.068))
    M += mecha([(0, -0.1, 0.34), (0, -0.21, 0.27), (0, -0.225, 0.14), (0.02, -0.25, 0.08)], 0.075) + mecha([(0, -0.12, 0.12), (0, -0.19, 0.03), (0, -0.2, -0.06), (0.01, -0.22, -0.1)], 0.066)
    def encolhe(o, fx, fy, fz):   # juba rente: cheia, mas sem passar da largura dos ombros
        c = Vector((0, 0.02, 0.2))
        o.data.transform(Matrix.Translation(c) @ Matrix.Diagonal((fx, fy, fz, 1)) @ Matrix.Translation(-c))
        return o
    S = [encolhe(blob("j", mane, M, voxel=0.0095, it=4, keep=0.4), 0.74, 0.8, 0.84)]
    # mechas da frente, mais claras, emoldurando o rosto
    M2 = two_l(lambda s: mecha([(0.012 * s, 0.075, 0.362), (0.09 * s, 0.1, 0.375), (0.165 * s, 0.075, 0.325), (0.215 * s, 0.05, 0.335)], 0.045)
               + mecha([(0.12 * s, 0.075, 0.32), (0.19 * s, 0.06, 0.27), (0.21 * s, 0.05, 0.19), (0.255 * s, 0.03, 0.175)], 0.047)
               + mecha([(0.15 * s, 0.06, 0.2), (0.2 * s, 0.05, 0.135), (0.195 * s, 0.05, 0.055), (0.235 * s, 0.03, 0.02)], 0.046)
               + mecha([(0.12 * s, 0.05, 0.1), (0.15 * s, 0.05, 0.035), (0.125 * s, 0.055, -0.03), (0.15 * s, 0.045, -0.065)], 0.042))
    S.append(encolhe(blob("j2", dk, M2, voxel=0.0085, it=3, keep=0.4), 0.92, 1.0, 0.93))
    for s in (-1, 1):   # orelha redonda aparecendo no meio da juba
        ear(s, [ball(sk, (0.195 * s, 0.0, 0.365), (0.05, 0.026, 0.052)), ball(mat("orelha_dentro", (0.75, 0.42, 0.3)), (0.197 * s, 0.017, 0.365), (0.033, 0.016, 0.035))], (0.165 * s, 0, 0.335))
    # rosto de rei: ponte do nariz larga descendo da testa, focinho em dois lóbulos, olhar âmbar pesado e barba no queixo
    cr = mat("focinho", (1, 0.92, 0.78))
    S.append(blob("c", sk, [((0, 0.02, 0.21), (0.17, 0.155, 0.16)), ((0, 0.06, 0.1), (0.13, 0.11, 0.07))]
                  + chain([(0, 0.128, 0.315), (0, 0.158, 0.25), (0, 0.178, 0.195)], [(0.05, 0.03, 0.03), (0.036, 0.036, 0.035), (0.045, 0.036, 0.03)], 6)))
    F = blob("f", cr, two_l(lambda s: [((0.048 * s, 0.152, 0.132), (0.068, 0.06, 0.047))]) + [((0, 0.14, 0.08), (0.057, 0.052, 0.036))], voxel=0.007)
    S.append(F)
    S.append(blob("n", mat("nariz", (0.35, 0.16, 0.12)), chain([(-0.032, 0.205, 0.187), (0, 0.216, 0.19), (0.032, 0.205, 0.187)], [(0.014, 0.014, 0.011), (0.017, 0.018, 0.014), (0.014, 0.014, 0.011)], 6)
                  + chain([(0, 0.214, 0.182), (0, 0.21, 0.162)], [(0.02, 0.014, 0.012), (0.007, 0.009, 0.008)], 5), voxel=0.0045, it=3))
    face = arvore(F)

    def na_cara(x, z, d=0.001):
        c = de_frente(face, x, z)[0]
        return (x, c.y + d, z)
    S.append(riso(tube(bk, [na_cara(0, 0.158), na_cara(0, 0.135), na_cara(0, 0.108)], 0.004)))
    for s in (-1, 1):
        S.append(riso(tube(bk, [na_cara(0.002 * s, 0.108), na_cara(0.03 * s, 0.089), na_cara(0.062 * s, 0.092), na_cara(0.088 * s, 0.114)], 0.0045)))
        for x, z in ((0.05, 0.143), (0.075, 0.15), (0.068, 0.125)):   # furinhos do bigode
            S.append(ball(bk, na_cara(x * s, z, 0.0), 0.0042, seg=8))
        # presas de cima, curtas, saindo da linha da boca
        q = na_cara(0.036 * s, 0.094)
        S.append(blob("p", mat("dente", (1, 1, 0.95)), chain([(q[0], q[1] - 0.008, 0.098), (q[0], q[1] - 0.005, 0.084), (q[0] * 0.98, q[1] - 0.006, 0.073)], [0.0085, 0.0075, 0.002], 6), voxel=0.003, it=2))
    for k in range(5):   # fileira de cima, atrás do lábio: só aparece com a boca aberta
        x = (k - 2) * 0.0145
        S.append(tooth(mat("dente", (1, 1, 0.95)), (x, 0.172 - abs(x) * 0.35, 0.081), 0.0125, 0.017))
    baixo = [tooth(mat("dente", (1, 1, 0.95)), (x, 0.165 - abs(x) * 0.35, 0.087), 0.0128, 0.015, cima=True) for x in (-0.027, -0.0135, 0, 0.0135, 0.027)]
    baixo.append(blob("b", mane, chain([(0, 0.155, 0.058), (0, 0.172, 0.02), (0.004, 0.168, -0.022)], [(0.034, 0.024, 0.018), (0.026, 0.022, 0.02), 0.005], 7)
                      + two_l(lambda s: chain([(0.028 * s, 0.145, 0.052), (0.034 * s, 0.155, 0.02), (0.03 * s, 0.152, -0.004)], [0.016, 0.014, 0.004], 6)), voxel=0.0055, it=3))
    S += baixo
    for s in (-1, 1):
        eye(s, (0.074 * s, 0.122, 0.24), 0.05, iris=mat("iris", (0.95, 0.55, 0.05)), lid=sk, lid_c=0.36, sc=(1.08, 0.75, 1.05), pupil=0.42)
        brow(s, (0.078 * s, 0.158, 0.298), 0.047, 0.027, mane, -12)
    # coroa real: aro de arminho, faixa de ouro com pedras, forro de veludo, quatro arcos e a bola com cruz no alto
    vel, arm = mat("veludo_coroa", (0.55, 0.05, 0.14)), mat("arminho", (0.98, 0.96, 0.92))
    y0 = -0.012
    H = [lathe(gold, [(0.1, 0.375), (0.127, 0.375), (0.134, 0.386), (0.134, 0.418), (0.138, 0.426), (0.1, 0.426)], (0, y0, 0)),
         blob("vel", vel, [((0, y0, 0.425), (0.118, 0.118, 0.05)), ((0, y0, 0.455), (0.098, 0.098, 0.045))], voxel=0.008, it=4)]
    H.append(blob("arm", arm, [((math.cos(a) * 0.127, y0 + math.sin(a) * 0.127, 0.372), 0.0235) for a in [k * math.pi / 12 for k in range(24)]], voxel=0.0065, it=3, keep=0.6))
    for k in range(12):
        a = k * math.pi / 6 + 0.13
        H.append(ball(bk, (math.cos(a) * 0.147, y0 + math.sin(a) * 0.147, 0.373), (0.0055, 0.0055, 0.009)))
    for k in range(8):   # florões: quatro altos com arco e quatro baixos com pérola
        a = k * math.pi / 4 + math.pi / 2
        u, w = math.cos(a), math.sin(a)
        joia = mat("joia", (0.9, 0.1, 0.22)) if k % 2 == 0 else mat("joia2", (0.2, 0.4, 1))
        H.append(ball(joia, (u * 0.134, y0 + w * 0.134, 0.402), (0.0125, 0.0125, 0.0135)))
        if k % 2 == 0:
            H.append(blob("t", gold, chain([(u * 0.13, y0 + w * 0.13, 0.42), (u * 0.138, y0 + w * 0.138, 0.468)], [0.024, 0.013], 6) + [((u * 0.138, y0 + w * 0.138, 0.462), 0.02)], voxel=0.0055, it=2))
            H.append(tube(gold, [(u * 0.136, y0 + w * 0.136, 0.465), (u * 0.125, y0 + w * 0.125, 0.505), (u * 0.075, y0 + w * 0.075, 0.53), (0, y0, 0.522)], 0.0095))
        else:
            H.append(blob("t", gold, chain([(u * 0.13, y0 + w * 0.13, 0.42), (u * 0.136, y0 + w * 0.136, 0.445)], [0.02, 0.009], 5), voxel=0.0055, it=1))
            H.append(ball(arm, (u * 0.137, y0 + w * 0.137, 0.458), 0.0115))
    H += [ball(gold, (0, y0, 0.541), 0.024), tube(gold, [(0, y0, 0.556), (0, y0, 0.594)], 0.0065), tube(gold, [(-0.0145, y0, 0.58), (0.0145, y0, 0.58)], 0.0065)]
    for o in H:   # um pouco maior e mais alta que o molde
        o.data.transform(Matrix.Translation((0, 0, 0.392)) @ Matrix.Diagonal((1.13, 1.13, 0.95, 1)) @ Matrix.Translation((0, 0, -0.375)))
    join("Chapeu", H, (0, 0, 0.36))
    S = mandibula(S, 0.06, 0.084, 0.012, 0.06, corta=[o for o in S if o.data.materials[0].name in ("pele", "focinho")][:2], inteiras=baixo, lingua=(0.12, 0.036, 0.04), ang=30, bx=0.085)
    mouth((0, 0.185, 0.075), 1.3)
    finish("ziriguidum", S)


def loba(dupla=False):   # Lola Luar, cantora de cabaré: cinza, olhos de âmbar, cabelo ruivo curto com franja
    sk, dk, lt = mat("pele", (0.45, 0.46, 0.54)), mat("pele2", (0.24, 0.24, 0.32)), mat("focinho", (0.95, 0.94, 0.96))
    bk, cab = mat("preto", BLACK), mat("cabelo", (0.62, 0.13, 0.04))
    pk = mat("rosa", (0.93, 0.6, 0.66))
    S = [blob("c", sk, [((0, 0, 0.22), (0.17, 0.155, 0.165)), ((0, 0, 0.055), (0.043, 0.046, 0.083)), ((0, 0.11, 0.17), (0.058, 0.11, 0.046)), ((0, 0.19, 0.166), (0.029, 0.05, 0.026))]
              + two_l(lambda s: chain([(0.1 * s, 0.02, 0.165), (0.139 * s, 0.012, 0.134), (0.164 * s, 0.004, 0.113)], [0.057, 0.036, 0.004], 6)))]   # rosto afinando para o queixo, um tufinho só
    S.append(blob("f", lt, [((0, 0.1, 0.13), (0.048, 0.1, 0.034)), ((0, 0.158, 0.113), (0.024, 0.034, 0.02)), ((0, 0.063, 0.102), (0.058, 0.077, 0.042)), ((0, 0.105, 0.104), (0.047, 0.058, 0.034))]
                  + two_l(lambda s: [((0.019 * s, 0.192, 0.151), (0.026, 0.037, 0.021)),
                                     ((0.065*s,0.092,0.134),(0.052,0.052,0.041))]
                          + chain([(0.067*s,0.09,0.137),(0.105*s,0.073,0.149),(0.144*s,0.053,0.171)],
                                  [(0.034,0.044,0.029),(0.026,0.039,0.024),(0.004,0.005,0.003)],8)
                          + chain([(0.079*s,0.081,0.122),(0.116*s,0.061,0.126),(0.149*s,0.042,0.138)],
                                  [(0.035,0.043,0.022),(0.021,0.032,0.015),(0.004,0.004,0.003)],8)),voxel=0.003,it=5))
    for obj in S:
        for v in obj.data.vertices:
            x,y,z = v.co
            peso = max(0.0, min(1.0, (0.175-z)/0.11))
            peso *= peso*(3-2*peso)
            v.co.x *= 1 - 0.14*peso
            v.co.z -= 0.008*math.exp(-((abs(x)-0.105)/0.052)**2-((z-0.114)/0.037)**2)
            v.co.z += 0.009*peso
        obj.data.update()
    S.append(ball(bk, (0, 0.238, 0.183), (0.021, 0.016, 0.0155)))
    S.append(traco_corte(mat("batom", (0.3, 0.02, 0.07)), S[:2], (-0.046, 0.046), 0.128, incl=-0.05, yf=0.2, r=0.0042, curva=[(0, 0.007), (0.021, 0.0), (0.05, 0.02)]))
    S.append(risco_nariz(mat("batom", (0.3, 0.02, 0.07)), S[:2], 0.17, 0.136, 0.0026))
    S.append(ball(bk, (0.05, pele_em(S[:2], 0.05, 0.128), 0.128), 0.0042))   # pinta de estrela de cinema
    for s in (-1, 1):
        ear(s, [blob("o", sk, chain([(0.105 * s, -0.02, 0.32), (0.165 * s, -0.035, 0.48)], [(0.066, 0.03, 0.055), (0.008, 0.008, 0.01)], 8), it=2), ball(pk, (0.137 * s, 0.0, 0.392), (0.026, 0.014, 0.054), (0, 21 * s, 0)), ball(dk, (0.159 * s, -0.034, 0.462), (0.0165, 0.0125, 0.026), (0, 21 * s, 0))], (0.105 * s, -0.02, 0.32))
        eye(s, (0.074 * s, 0.106, 0.236), 0.064, iris=mat("iris", (1.0, 0.62, 0.08)), lid=mat("sombra", (0.27, 0.12, 0.26)), lid_c=0.43, sc=(1.14, 0.78, 0.94), lash=False, pupil=0.42)
        q = tube(mat("sobrancelha", (0.42, 0.1, 0.05)), [(-0.04 * s, 0.012, -0.004), (-0.012 * s, 0.009, 0.009), (0.014 * s, 0.001, 0.0165), (0.034 * s, -0.009, 0.012), (0.054 * s, -0.024, -0.002)], 0.0056, taper=lambda t: 1.0 - 0.75 * t)
        q.name = q.data.name = "Sobr_" + ("E" if s < 0 else "D")   # fina e arqueada, com o pico para fora
        q.location = (0.084 * s, 0.129, 0.311)
        S.append(ball(mat("perola", (0.98, 0.96, 0.93)), (0.175 * s, 0.035, 0.088), 0.0165))   # brinco
    # cabelo de cantora de cabaré: massa grande por baixo e, por cima, mechas largas em S, em camadas, repartidas de lado
    cab2 = mat("cabelo_luz", (0.85, 0.27, 0.08))

    def mecha(m, pts, rs):   # curva macia pelos pontos; rs = (largura, grossura) deitada na cabeça
        P = [Vector(q) for q in pts]
        P = [P[0] * 2 - P[1]] + P + [P[-1] * 2 - P[-2]]
        out = []
        for i in range(1, len(P) - 2):
            p0, p1, p2, p3 = P[i - 1:i + 3]
            for k in range(9 if i < len(P) - 3 else 10):
                t = k / 9
                q = (p1 * 2 + (p2 - p0) * t + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * t * t + (p1 * 3 - p0 - p2 * 3 + p3) * t ** 3) / 2
                w, g = [rs[i - 1][j] + (rs[i][j] - rs[i - 1][j]) * t for j in (0, 1)]
                n = Vector((q.x / 0.17 ** 2, (q.y + 0.01) / 0.155 ** 2, max(0.0, q.z - 0.22) / 0.165 ** 2)).normalized()   # para fora da cabeça: fina nesse rumo
                out.append((tuple(q), tuple(math.sqrt(w * w * (1 - n[j] ** 2) + g * g * n[j] ** 2) for j in range(3))))
        return blob("cab", m, out, voxel=0.0055, it=4, keep=0.45)

    S.append(blob("cab", cab, [((0, -0.03, 0.262), (0.166, 0.138, 0.138)), ((0.0, 0.006, 0.342), (0.142, 0.125, 0.072)), ((0, -0.085, 0.16), (0.14, 0.09, 0.1))], it=5))
    volta = lambda az, z, k: (0.17 * k * math.sin(az) * (1 if z < 0.24 else math.sqrt(max(0.05, 1 - ((z - 0.24) / 0.185) ** 2))), 0.155 * k * math.cos(az) * (1 if z < 0.24 else math.sqrt(max(0.05, 1 - ((z - 0.24) / 0.185) ** 2))) - 0.015, z)
    for j, gr in enumerate(() if dupla else (98, 127, 154, 180, 206, 233, 262)):   # atrás: chanel ondulado, cada mecha vira a ponta
        az = math.radians(gr)
        lado = 1 if gr > 180 else -1
        par = j % 2
        baixo = 0.02 if 120 < gr < 240 else 0.045
        S.append(mecha(cab2 if gr in (127, 233) else cab, [volta(az, 0.405, 0.95), volta(az, 0.33, 1.09 + 0.03 * par), volta(az - 0.05 * lado, 0.23, 1.17 + 0.04 * par), volta(az + 0.03 * lado, 0.13, 1.09 + 0.03 * par),
                                volta(az - 0.02 * lado, baixo + 0.035, 1.12), volta(az - 0.12 * lado, baixo - 0.012 * par, 1.3)],
                       [(0.028, 0.014), (0.045, 0.026), (0.051, 0.03), (0.045, 0.027), (0.031, 0.02), (0.005, 0.005)]))
    for lado in (-1,1):
        S.append(mecha(cab, [(0.127*lado,-0.033,0.258),(0.141*lado,-0.022,0.177),(0.121*lado,-0.009,0.117),(0.099*lado,-0.008,0.073),(0.071*lado,-0.015,0.037)],
                     [(0.044,0.033),(0.057,0.043),(0.063,0.045),(0.047,0.032),(0.006,0.005)]))
    # Raiz contínua por baixo da risca, com mechas curtas junto às têmporas.
    for lado in (-1,1):
        S.append(mecha(cab, [(0.039,0.048,0.40),(0.086*lado,0.094,0.36),(0.132*lado,0.090,0.316),(0.152*lado,0.073,0.271),(0.157*lado,0.071,0.222)],
                     [(0.030,0.020),(0.033,0.021),(0.029,0.019),(0.018,0.013),(0.003,0.003)]))
    S.append(mecha(cab, [(0.060,0.070,0.390),(0.032,0.114,0.372),(-0.008,0.137,0.350),(-0.049,0.144,0.332),(-0.086,0.132,0.329)],
                   [(0.024,0.014),(0.026,0.017),(0.021,0.014),(0.012,0.008),(0.002,0.002)]))
    if dupla:
        # Franja em arco sobre a risca e volume contínuo até a nuca.
        S.append(mecha(cab, [(.059,.043,.393),(.005,.051,.412),(-.072,.058,.389),(-.135,.05,.337),(-.16,.043,.271)],
                       [(.023,.013),(.034,.019),(.041,.022),(.036,.021),(.018,.012)]))
        S.append(mecha(cab2, [(.049,.058,.395),(.008,.106,.393),(-.059,.135,.363),(-.109,.117,.327),(-.131,.096,.299)],
                       [(.014,.008),(.026,.016),(.024,.015),(.014,.01),(.003,.003)]))
        fita = mat("vinho", (0.53,0.035,0.12))
        for d in (-1,1):
            S.append(ball(cab,(d*.131,-.035,.236),(.055,.081,.105)))
            # Nuca repartida: as mechas convergem para o elástico de cada lado.
            for j in range(4):
                S.append(mecha(cab2 if j == 2 else cab, [
                    (d*.009,-.089-.018*j,.366-.068*j),
                    (d*.059,-.142-.007*j,.32-.064*j),
                    (d*.111,-.127,.266-.048*j),
                    (d*.152,-.09,.201-.025*j),
                    (d*.183,-.009,.145)],
                    [(.036,.014),(.05,.015),(.049,.015),(.038,.019),(.015,.012)]))
            S.append(mecha(cab, [(d*.012,-.147,.153),(d*.048,-.147,.105),(d*.092,-.109,.084),(d*.114,-.075,.07)],
                           [(.026,.017),(.03,.016),(.02,.012),(.004,.004)]))
            S.append(mecha(cab, [(0.05,0.04,0.399),(d*.116,.071,.36),(d*.167,.049,.269),(d*.164,.021,.197),(d*.19,.004,.139)],
                           [(.026,.018),(.038,.024),(.045,.028),(.044,.028),(.024,.019)]))
            for j in range(3):
                S.append(mecha(cab2 if j==1 else cab, [(d*.177,0,.146),(d*.218,.008,.117),(d*.265,.012,.104+j*.014),(d*(.33-.018*j),.016,.129+.033*j)],
                               [(.018,.014),(.036,.027),(.026,.02),(.003,.003)]))
            S.append(ball(fita,(d*.192,.033,.137),(.016,.016,.016)))
            for k in (-1,1):
                S.append(ball(fita,(d*(.192+.011*k),.033,.137+.024*k),(.02,.012,.023),(0,d*26,0)))
    else:
        # frente: onda grande jogada para um lado (por cima do olho sem tapar), a outra presa atrás da bochecha
        S.append(mecha(cab, [(0.06, 0.03, 0.402), (-0.04, 0.085, 0.408), (-0.125, 0.075, 0.345), (-0.178, 0.035, 0.25), (-0.172, 0.04, 0.15), (-0.19, 0.035, 0.085), (-0.232, 0.03, 0.055)],
                       [(0.02, 0.012), (0.036, 0.022), (0.04, 0.025), (0.036, 0.023), (0.032, 0.022), (0.022, 0.016), (0.004, 0.004)]))
        S.append(mecha(cab2, [(0.058, 0.055, 0.395), (0.0, 0.112, 0.392), (-0.075, 0.13, 0.352), (-0.142, 0.1, 0.285), (-0.165, 0.078, 0.2), (-0.152, 0.082, 0.125), (-0.178, 0.078, 0.07)],
                       [(0.016, 0.011), (0.029, 0.018), (0.031, 0.02), (0.028, 0.018), (0.024, 0.017), (0.018, 0.013), (0.004, 0.004)]))
        S.append(mecha(cab, [(0.055, 0.05, 0.398), (0.105, 0.085, 0.365), (0.156, 0.062, 0.295), (0.18, 0.035, 0.21), (0.17, 0.042, 0.13), (0.192, 0.035, 0.075), (0.23, 0.03, 0.05)],
                       [(0.016, 0.012), (0.03, 0.02), (0.034, 0.022), (0.032, 0.021), (0.028, 0.02), (0.02, 0.015), (0.004, 0.004)]))
    S = mandibula(S, 0.118, 0.128, incl=-0.05, yf=0.2, corta=S[:2], lingua=(0.15, 0.017, 0.032), ang=27, macio=0.035, curva=[(0, 0.007), (0.021, 0.0), (0.05, 0.02)])
    mouth((0, 0.195, 0.127), 0.7)
    finish("loba_dupla" if dupla else "loba", S)

def loba_dupla():
    loba(True)


def jonento():
    sk, lt, dk = mat("pele", (0.64, 0.58, 0.76)), mat("focinho", (0.78, 0.72, 0.88)), mat("pele2", (0.42, 0.36, 0.52))
    bk, pk = mat("preto", BLACK), mat("rosa", (1, 0.62, 0.7))
    S = [blob("c", sk, [((0, -0.02, 0.27), (0.155, 0.145, 0.13)), ((0, 0.0, 0.17), (0.18, 0.15, 0.12)), ((0, 0.1, 0.2), (0.12, 0.12, 0.08))])]
    S.append(blob("f", lt, [((0, 0.15, 0.13), (0.2, 0.12, 0.085)), ((0, 0.13, 0.04), (0.155, 0.1, 0.05))] + two_l(lambda s: [((0.1 * s, 0.17, 0.145), (0.105, 0.11, 0.085)), ((0.085 * s, 0.215, 0.215), (0.042, 0.04, 0.03))])))   # focinhão maior que a cabeça
    S += two(lambda s: ball(dk, (0.088 * s, 0.25, 0.222), (0.02, 0.012, 0.014)))
    S.append(riso(smile(bk, (0, 0.272, 0.075), 0.175, 0.035, r=0.006, bend=0.13)))
    yd = pele_em(S[:2], 0.075, 0.085) - 0.012
    S += two(lambda s: tooth(mat("dente", (1, 0.98, 0.88)), (0.075 * s, yd, 0.056), 0.042, 0.052, 0.022, (-5, 0, -6 * s)))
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
    S = mandibula(S, 0.04, 0.075, 0.035, 0.175, corta=S[:2], lingua=(0.15, 0.08, 0.085), ang=25)
    mouth((0, 0.262, 0.05), 2.0)
    finish("jonento", S)


def jubisco():
    sk, lt, dk = mat("pele", (0.96, 0.46, 0.1)), mat("focinho", (1, 0.9, 0.76)), mat("pele2", (0.32, 0.14, 0.08))
    bk, gy = mat("preto", BLACK), mat("feltro", (0.33, 0.34, 0.4))
    S = [blob("c", sk, [((0, 0, 0.22), (0.165, 0.155, 0.165)), ((0, 0.12, 0.165), (0.06, 0.12, 0.045)), ((0, 0.22, 0.165), (0.03, 0.06, 0.026))] + two_l(lambda s: chain([(0.11 * s, 0.02, 0.13), (0.235 * s, -0.02, 0.1)], [0.075, 0.012], 7)))]
    S.append(blob("f", lt, [((0, 0.13, 0.12), (0.07, 0.13, 0.042)), ((0, 0.185, 0.1), (0.038, 0.045, 0.03)), ((0, 0.03, 0.08), (0.12, 0.11, 0.05))] + two_l(lambda s: [((0.115 * s, 0.055, 0.115), (0.062, 0.06, 0.045))])))
    S.append(ball(bk, (0, 0.285, 0.178), (0.03, 0.024, 0.024)))
    S.append(traco_corte(bk, S[:2], (-0.03, 0.045), 0.124, 0.014, 0.045, -0.06, 0.235, r=0.0043))   # sorriso torto e curto
    S.append(tube(mat("filtro", (0.93, 0.6, 0.28)), [(-0.03, 0.235, 0.125), (-0.062, 0.264, 0.1325)], 0.0095))   # cigarro no canto da boca
    S.append(tube(mat("papel", (0.97, 0.96, 0.93)), [(-0.06, 0.2622, 0.132), (-0.125, 0.3205, 0.147)], 0.0092))
    S.append(tube(mat("brasa", (1, 0.35, 0.08)), [(-0.1245, 0.32, 0.1469), (-0.134, 0.3285, 0.149)], 0.0088))
    for s in (-1, 1):
        ear(s, [blob("o", sk, chain([(0.12 * s, -0.02, 0.3), (0.235 * s, -0.04, 0.45)], [(0.07, 0.03, 0.055), (0.008, 0.008, 0.01)], 7), it=2), ball(dk, (0.215 * s, -0.036, 0.424), (0.022, 0.014, 0.035), (0, 38 * s, 0)), ball(lt, (0.165 * s, -0.008, 0.352), (0.026, 0.014, 0.05), (0, 38 * s, 0))], (0.12 * s, -0.02, 0.3))
        eye(s, (0.075 * s, 0.105, 0.245), 0.062, iris=mat("iris", (0.25, 0.75, 0.3)), lid=sk, lid_c=0.42, sc=(0.95, 0.75, 1.15))
        brow(s, (0.08 * s, 0.14, 0.332 if s < 0 else 0.308), 0.052, 0.031, dk, -16)
    H = [lathe(gy, [(0, 0.36), (0.12, 0.36), (0.235, 0.35), (0.24, 0.357), (0.235, 0.364), (0.135, 0.372), (0.13, 0.42), (0.115, 0.49), (0.08, 0.505), (0, 0.47)], (0.02, 0, 0), (-10, 8, 0), hat_brim(0.24, 0.35, 0.8)),
         lathe(bk, [(0.138, 0.372), (0.135, 0.408), (0.128, 0.408)], (0.02, 0, 0), (-10, 8, 0)), blob("pn", mat("pena", (0.95, 0.25, 0.2)), chain([(0.16, 0.0, 0.37), (0.2, -0.05, 0.5)], [(0.01, 0.02, 0.02), 0.006], 6), voxel=0.005, it=1)]
    join("Chapeu", H, (0, 0, 0.36))
    S = mandibula(S, 0.135, 0.124, 0.014, 0.045, incl=-0.06, yf=0.235, corta=S[:2], lingua=(0.18, 0.02, 0.038), ang=27, macio=0.035)
    mouth((0.02, 0.225, 0.118), 1.0)
    finish("jubisco", S)


def coaxo():
    sk, lt, dk = mat("pele", (0.52, 0.82, 0.16)), mat("focinho", (0.93, 0.96, 0.6)), mat("pele2", (0.34, 0.6, 0.1))
    bk, gold = mat("preto", BLACK), mat("ouro", (1, 0.78, 0.2))
    # testa baixa, focinho largo e redondo, bochecha cheia e dois calombos que abraçam os olhos
    S = [blob("c", sk, [((0, -0.015, 0.165), (0.225, 0.175, 0.125)), ((0, 0.075, 0.15), (0.185, 0.14, 0.085)), ((0, 0.02, 0.11), (0.235, 0.165, 0.07))]
              + two_l(lambda s: [((0.112 * s, 0.015, 0.275), (0.094, 0.082, 0.088)), ((0.175 * s, 0.065, 0.125), (0.078, 0.085, 0.066)), ((0.105 * s, 0.0, 0.225), (0.09, 0.09, 0.07))]), voxel=0.0075, it=12, keep=0.6)]
    S.append(blob("f", lt, [((0, 0.04, 0.072), (0.222, 0.158, 0.068)), ((0, 0.075, 0.055), (0.165, 0.13, 0.055)), ((0, 0.04, 0.01), (0.14, 0.11, 0.06))], voxel=0.0075, it=12, keep=0.6))
    S.append(riso(smile(bk, (0, 0.217, 0.106), 0.215, 0.066, r=0.0075, bend=0.15)))
    S += two(lambda s: ball(sk, (0.03 * s, 0.194, 0.19), (0.019, 0.016, 0.014)))   # narinas em relevo
    S += two(lambda s: ball(dk, (0.031 * s, 0.207, 0.193), (0.0075, 0.005, 0.006), seg=10))
    for x, y, z, t in [(0, -0.02, 0.289, 0.026), (0.035, -0.085, 0.27, 0.021), (-0.045, -0.095, 0.262, 0.024), (0.15, -0.12, 0.2, 0.024), (-0.16, -0.105, 0.2, 0.02), (0.02, -0.165, 0.2, 0.027), (-0.09, -0.155, 0.17, 0.02)]:
        S.append(ball(dk, (x, y, z), (t, t, t * 0.8)))   # manchas do couro
    for s in (-1, 1):   # olhos saltados, com a pupila deitada de sapo
        eye(s, (0.113 * s, 0.045, 0.295), 0.09, iris=mat("iris", (1, 0.55, 0.08)), sc=(1, 0.88, 1), lid=sk, lid_c=0.34 if s < 0 else 0.2, look=(0.12 * s, 0.05), pupil=0.27, ir=0.68, low=True, deitada=True)
    H = [tube(mat("fone", (0.12, 0.12, 0.14)), [(-0.258, -0.015, 0.2), (-0.252, -0.055, 0.31), (-0.15, -0.105, 0.392), (0.0, -0.118, 0.405), (0.15, -0.105, 0.392), (0.252, -0.055, 0.31), (0.258, -0.015, 0.2)], 0.016)]
    H += two(lambda s: lathe(gold, [(0, 0.035), (0.05, 0.035), (0.075, 0.02), (0.08, -0.02), (0, -0.02)], (0.265 * s, -0.01, 0.18), (0, 90 * s, 0)))
    H += two(lambda s: lathe(mat("fone", (0.12, 0.12, 0.14)), [(0, 0.045), (0.035, 0.043), (0.04, 0.03)], (0.265 * s, -0.01, 0.18), (0, 90 * s, 0)))
    join("Chapeu", H, (0, 0, 0.3))
    S = mandibula(S, 0.01, 0.106, 0.066, 0.215, corta=S[:2], sapo=(0.042, 0.42), ang=27)
    mouth((0, 0.2, 0.095), 2.4)
    finish("coaxo", S)


def porco():
    sk, lt, dk = mat("pele", (1, 0.66, 0.7)), mat("focinho", (1, 0.5, 0.58)), mat("pele2", (0.75, 0.3, 0.38))
    bk, gold = mat("preto", BLACK), mat("ouro", (1, 0.78, 0.2))
    S = [blob("c", sk, [((0, 0, 0.21), (0.2, 0.175, 0.175)), ((0, 0.05, 0.12), (0.19, 0.15, 0.1))] + two_l(lambda s: [((0.12 * s, 0.08, 0.13), (0.085, 0.075, 0.07))]))]
    S.append(lathe(lt, [(0, 0.075), (0.065, 0.075), (0.082, 0.065), (0.086, 0.045), (0.078, 0.0), (0.075, -0.05)], (0, 0.17, 0.175), (-90, 0, 0), lambda v: Vector((v.x * 1.1, v.y * 0.85, v.z))))
    S += two(lambda s: ball(dk, (0.032 * s, 0.243, 0.178), (0.015, 0.008, 0.023)))
    S.append(riso(smile(bk, (0, 0.19, 0.068), 0.1, 0.03, bend=0.06)))
    S += two(lambda s: blob("d", mat("dente", (1, 1, 0.92)), chain([(0.084 * s, 0.168, 0.07), (0.094 * s, 0.184, 0.094), (0.104 * s, 0.188, 0.124)], [0.0145, 0.011, 0.0035], 7), voxel=0.003, it=2))
    # bigodão enrolado
    S += two(lambda s: tube(mat("bigode", (0.4, 0.2, 0.1)), [(0.01 * s, 0.215, 0.108), (0.07 * s, 0.23, 0.095), (0.14 * s, 0.2, 0.105), (0.185 * s, 0.17, 0.15), (0.155 * s, 0.18, 0.17), (0.135 * s, 0.185, 0.145)], 0.013))
    for s in (-1, 1):
        ear(s, [blob("o", sk, chain([(0.12 * s, 0.0, 0.34), (0.2 * s, 0.03, 0.39), (0.24 * s, 0.1, 0.32)], [(0.055, 0.03, 0.04), (0.055, 0.025, 0.045), (0.01, 0.01, 0.012)], 6), it=3), ball(lt, (0.205 * s, 0.062, 0.368), (0.03, 0.02, 0.032), (30, 20 * s, 0))], (0.12 * s, 0, 0.34))
        eye(s, (0.078 * s, 0.14, 0.27), 0.056 if s < 0 else 0.05, lid=sk, lid_c=0.2 if s > 0 else 0.4)
        brow(s, (0.08 * s, 0.16, 0.35 if s > 0 else 0.33), 0.04, 0.022, mat("bigode", (0.4, 0.2, 0.1)), -12)
    S.append(ring(gold, (0.082, 0.19, 0.27), 0.066, 0.008))   # monóculo
    S.append(tube(gold, [(0.147, 0.185, 0.26), (0.19, 0.14, 0.17), (0.2, 0.09, 0.06)], 0.003))
    mini = lambda prof: [(r * 0.74, 0.382 + (z - 0.37) * 0.88) for r, z in prof]   # cartola miúda: cabe entre as orelhas
    H = [lathe(mat("cartola", (0.1, 0.1, 0.13)), mini([(0, 0.355), (0.13, 0.355), (0.17, 0.375), (0.172, 0.385), (0.115, 0.388), (0.108, 0.42), (0.12, 0.53), (0.115, 0.54), (0, 0.54)]), (-0.02, -0.02, 0.0), (0, -4, 0)),
         lathe(mat("fita", (0.8, 0.1, 0.15)), mini([(0.114, 0.388), (0.112, 0.42), (0.1, 0.42)]), (-0.02, -0.02, 0.0), (0, -4, 0))]
    join("Chapeu", H, (0, 0, 0.37))
    S = mandibula(S, 0.05, 0.068, 0.028, 0.1, corta=S[:1], inteiras=[o for o in S if o.data.materials[0].name == "dente"], lingua=(0.12, 0.045, 0.055), ang=27, bx=0.105)
    mouth((0, 0.185, 0.055), 1.4)
    finish("porco", S)


def galinha():
    sk, red, yl = mat("pele", (0.98, 0.96, 0.92)), mat("crista", (0.92, 0.12, 0.14)), mat("bico", (1, 0.72, 0.1))
    bk = mat("preto", BLACK)
    S = [blob("c", sk, [((0, 0, 0.24), (0.145, 0.145, 0.145)), ((0, -0.01, 0.12), (0.115, 0.11, 0.11)), ((0, 0, 0.03), (0.16, 0.13, 0.055))] + [((math.cos(k * 1.05) * 0.13, math.sin(k * 1.05) * 0.11, 0.0), (0.05, 0.05, 0.05)) for k in range(6)])]
    B = blob("b", yl, chain([(0, 0.1, 0.212), (0, 0.17, 0.205), (0, 0.245, 0.186)], [(0.058, 0.05, 0.036), (0.046, 0.04, 0.028), (0.008, 0.014, 0.008)], 8) + chain([(0, 0.1, 0.175), (0, 0.2, 0.172)], [(0.046, 0.04, 0.024), (0.014, 0.02, 0.01)], 6), voxel=0.006, it=3, keep=0.7)
    S.append(B)
    S.append(blob("pa", red, two_l(lambda s: [((0.022 * s, 0.135, 0.12), (0.024, 0.02, 0.042))]), voxel=0.006, it=2))
    for s in (-1, 1):   # olhos esbugalhados, cada um para um lado
        eye(s, (0.085 * s, 0.09, 0.285), 0.072, look=(0.35 * s, 0.25 * s), pupil=0.24, sc=(1, 0.85, 1.05))
        brow(s, (0.09 * s, 0.115, 0.385), 0.035, 0.014, mat("pele2", (0.6, 0.5, 0.42)), 24)
    H = [blob("h", red, [((0, 0.08, 0.41), (0.024, 0.045, 0.05)), ((0, 0.02, 0.44), (0.026, 0.05, 0.065)), ((0, -0.05, 0.43), (0.024, 0.045, 0.055)), ((0, -0.1, 0.39), (0.02, 0.04, 0.04))], voxel=0.007, it=3)]
    join("Chapeu", H, (0, 0, 0.38))
    S = mandibula(S, 0.115, 0.185, corta=[B], inteiras=[o for o in S if o.data.materials[0].name == "crista"], lingua=(0.155, 0.02, 0.035), ang=20, sobe=9, macio=0.02, bico=mat("bico2", (0.9, 0.55, 0.05)))
    mouth((0, 0.17, 0.183), 0.8)
    finish("galinha", S)


def jacare():
    sk, lt, dk = mat("pele", (0.2, 0.52, 0.25)), mat("focinho", (0.85, 0.9, 0.55)), mat("pele2", (0.12, 0.36, 0.17))
    bk, th = mat("preto", BLACK), mat("dente", (1, 1, 0.93))
    c = blob("c", sk, [((0, -0.03, 0.2), (0.165, 0.15, 0.14)), ((0, -0.02, 0.09), (0.14, 0.12, 0.08)), ((0, 0.08, 0.165), (0.13, 0.14, 0.07)), ((0, 0.08, 0.1), (0.125, 0.14, 0.05))]
             + chain([(0, 0.14, 0.168), (0, 0.33, 0.17)], [(0.112, 0.08, 0.052), (0.088, 0.06, 0.05)], 6) + chain([(0, 0.14, 0.1), (0, 0.32, 0.105)], [(0.108, 0.08, 0.036), (0.084, 0.06, 0.03)], 6)
             + two_l(lambda s: [((0.086 * s, 0.012, 0.312), (0.062, 0.062, 0.058)), ((0.04 * s, 0.345, 0.212), (0.028, 0.028, 0.022))]), voxel=0.0075, it=4, keep=0.6)
    pintar(c, lt, lambda v: 0.112 - v.z + 0.012 * math.sin(v.y * 20) if v.y > -0.1 else -1)   # queixo e papo claros
    S = [c]
    J = []
    S += two(lambda s: ball(bk, (0.04 * s, 0.368, 0.218), (0.01, 0.006, 0.008), seg=8))
    for s in (-1, 1):
        S.append(riso(tube(bk, [(0.0, 0.392, 0.129), (0.05 * s, 0.382, 0.129), (0.088 * s, 0.33, 0.129), (0.108 * s, 0.22, 0.129), (0.122 * s, 0.12, 0.129), (0.135 * s, 0.05, 0.14), (0.14 * s, 0.03, 0.16)], 0.0055)))
        for k in range(5):   # dentes em zigue-zague: uns presos em cima, outros no queixo
            y = 0.13 + k * 0.05
            x = 0.111 - k * 0.0065 - (0.012 if k == 4 else 0)
            (S if k % 2 == 0 else J).append(blob("t", th, chain([(x * s, y, 0.14 if k % 2 == 0 else 0.118), (x * 1.03 * s, y + 0.003, 0.098 if k % 2 == 0 else 0.158)], [0.0135, 0.004], 7), voxel=0.003, it=2, keep=0.6))
        eye(s, (0.088 * s, 0.05, 0.33), 0.06, iris=mat("iris", (0.98, 0.85, 0.15)), lid=sk, lid_c=0.34, slit=True, pupil=0.5, look=(-0.1 * s, 0))
        brow(s, (0.09 * s, 0.075, 0.405), 0.042, 0.02, dk, -20)
    for k in range(4):
        S.append(blob("e", dk, chain([(0, -0.09 - k * 0.022, 0.32 - k * 0.055), (0, -0.14 - k * 0.022, 0.36 - k * 0.055)], [0.028, 0.006], 4), voxel=0.007, it=1))
    # chapéu de couro do deserto: aba larga amassada, copa funda e fita com dentes
    st, fi = mat("couro_chapeu", (0.42, 0.25, 0.13)), mat("fita_couro", (0.2, 0.11, 0.06))
    aba = lambda q: Vector((q.x, q.y, q.z + 0.022 * math.cos(2 * math.atan2(q.y + 0.06, q.x)) * suave((math.hypot(q.x, q.y + 0.06) - 0.13) / 0.12) + 0.006 * math.sin(5 * math.atan2(q.y + 0.06, q.x)) * suave((math.hypot(q.x, q.y + 0.06) - 0.18) / 0.08)))
    H = [lathe(st, [(0, 0.385), (0.12, 0.385), (0.26, 0.372), (0.268, 0.379), (0.26, 0.388), (0.13, 0.399), (0.122, 0.455), (0.108, 0.488), (0.07, 0.492), (0, 0.472)], (0, -0.06, 0.0), (10, 0, 0), hat_brim(0.26, 0.6)),
         lathe(fi, [(0.127, 0.401), (0.137, 0.403), (0.132, 0.432), (0.121, 0.432)], (0, -0.06, 0.0), (10, 0, 0), hat_brim(0.26, 0.6))]
    for o_ in H[:1]:
        for v in o_.data.vertices:
            v.co = aba(v.co)
    from mathutils.bvhtree import BVHTree
    tf = BVHTree.FromPolygons([v.co.copy() for v in H[1].data.vertices], [tuple(q.vertices) for q in H[1].data.polygons])
    for k in range(-3, 4):   # dentes presos na fita
        g = Vector((math.sin(k * 0.3), math.cos(k * 0.3), 0))
        q = tf.ray_cast(Vector((0, -0.06, 0.42)) + g * 0.3, -g)[0] or tf.find_nearest(Vector((0, -0.06, 0.42)) + g * 0.14)[0]
        H.append(blob("t", th, chain([tuple(q + g * 0.004 + Vector((0, 0, -0.008))), tuple(q + g * 0.008 + Vector((0, 0, 0.026 - abs(k) * 0.002)))], [0.0085, 0.0025], 5), voxel=0.003, it=1))
    join("Chapeu", H, (0, 0, 0.38))
    S = mandibula(S, 0.05, 0.129, corta=[c], inteiras=J, lingua=(0.21, 0.055, 0.13), ang=34)
    mouth((0, 0.33, 0.105), 1.2)
    finish("jacare", S)


def capivara():
    sk, dk, nz = mat("pele", (0.66, 0.44, 0.26)), mat("pele2", (0.44, 0.28, 0.16)), mat("nariz", (0.27, 0.17, 0.12))
    bk = mat("preto", BLACK)
    S = [blob("c", sk, [((0, -0.03, 0.24), (0.145, 0.14, 0.13)), ((0, 0.08, 0.17), (0.125, 0.13, 0.115)), ((0, 0.17, 0.14), (0.115, 0.075, 0.1)), ((0, 0.0, 0.1), (0.14, 0.13, 0.09))], it=8)]
    S.append(blob("n", nz, [((0, 0.225, 0.205), (0.075, 0.028, 0.035)), ((0, 0.24, 0.17), (0.02, 0.012, 0.03))], voxel=0.006, it=3))
    S += two(lambda s: ball(bk, (0.034 * s, 0.25, 0.212), (0.014, 0.006, 0.008)))
    S.append(riso(smile(bk, (0, 0.238, 0.115), 0.055, 0.012, bend=0.03)))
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
    S = mandibula(S, 0.07, 0.115, 0.012, 0.055, corta=S[:1], lingua=(0.15, 0.045, 0.055), ang=22)
    mouth((0, 0.232, 0.1), 1.0)
    finish("capivara", S)


def caramelo():
    sk, lt, dk = mat("pele", (0.88, 0.58, 0.26)), mat("focinho", (0.98, 0.84, 0.62)), mat("pele2", (0.62, 0.36, 0.14))
    bk, pk = mat("preto", BLACK), mat("lingua", (1, 0.45, 0.52))
    S = [blob("c", sk, [((0, 0, 0.23), (0.17, 0.16, 0.16)), ((0, 0.06, 0.13), (0.125, 0.12, 0.08))])]
    S.append(blob("f", lt, [((0, 0.16, 0.155), (0.075, 0.1, 0.055)), ((0, 0.13, 0.095), (0.065, 0.085, 0.035)), ((0, 0.1, 0.27), (0.02, 0.07, 0.07))]))
    S.append(ball(bk, (0, 0.258, 0.188), (0.034, 0.025, 0.026)))
    S.append(riso(smile(bk, (0, 0.235, 0.117), 0.075, 0.03, bend=0.1)))
    S.append(tooth(mat("dente", (1, 1, 0.93)), (-0.03, pele_em(S[:2], -0.03, 0.122) - 0.005, 0.11), 0.017, 0.024, 0.011, (0, 0, 14)))
    up = ear(-1, [blob("o", dk, chain([(-0.12, -0.01, 0.34), (-0.19, 0.0, 0.45), (-0.2, 0.04, 0.5)], [(0.05, 0.026, 0.045), (0.038, 0.022, 0.04), 0.008], 6), it=3)], (-0.12, 0, 0.34))   # uma em pé...
    ear(1, [blob("o", dk, chain([(0.13, 0.0, 0.34), (0.22, 0.03, 0.33), (0.245, 0.06, 0.2)], [(0.045, 0.03, 0.035), (0.035, 0.04, 0.045), (0.018, 0.03, 0.025)], 6), it=3)], (0.13, 0, 0.34))      # ...outra caída
    for s in (-1, 1):   # vesgo de felicidade
        eye(s, (0.066 * s, 0.125, 0.262), 0.062 if s > 0 else 0.055, look=(-0.42 * s, 0.05), pupil=0.4)
        brow(s, (0.075 * s, 0.145, 0.352), 0.035, 0.018, dk, 14)
    S = mandibula(S, 0.06, 0.117, 0.028, 0.075, corta=S[:2], fora=(0.035, 0.03, 0.085), ang=28)
    mouth((0, 0.215, 0.1), 1.2)
    finish("caramelo", S)


def burro():
    sk, lt, dk = mat("pele", (0.56, 0.54, 0.6)), mat("focinho", (0.9, 0.86, 0.82)), mat("crina", (0.2, 0.17, 0.2))
    bk, th = mat("preto", BLACK), mat("dente", (1, 0.99, 0.86))
    S = [blob("c", sk, [((0, -0.02, 0.26), (0.135, 0.14, 0.14)), ((0, 0.06, 0.18), (0.11, 0.13, 0.12)), ((0, 0.0, 0.1), (0.12, 0.12, 0.09))])]
    S.append(blob("f", lt, [((0, 0.17, 0.12), (0.115, 0.095, 0.08)), ((0, 0.14, 0.05), (0.085, 0.08, 0.035))]))
    S += two(lambda s: ball(bk, (0.048 * s, 0.25, 0.155), (0.016, 0.01, 0.02), (0, 20 * s, 0)))
    S.append(riso(smile(bk, (0, 0.255, 0.092), 0.09, 0.025, r=0.006, bend=0.07)))
    S += two(lambda s: tooth(th, (0.0222 * s, 0.248, 0.064), 0.043, 0.06, 0.02, (0, 2 * s, 0)))   # dentões
    for s in (-1, 1):
        ear(s, [blob("o", sk, chain([(0.09 * s, -0.04, 0.36), (0.17 * s, -0.06, 0.5), (0.215 * s if s > 0 else -0.29, -0.04, 0.62 if s > 0 else 0.55)], [(0.04, 0.03, 0.05), (0.052, 0.03, 0.06), (0.012, 0.012, 0.016)], 7), it=3),
                ball(mat("rosa", (0.95, 0.66, 0.68)), (0.158 * s, -0.026, 0.485), (0.026, 0.014, 0.07), (0, 28 * s, 0))], (0.09 * s, -0.04, 0.36))
        eye(s, (0.068 * s, 0.115, 0.29), 0.062 if s < 0 else 0.054, look=(-0.35 * s, -0.15 * s), pupil=0.32)
        brow(s, (0.075 * s, 0.13, 0.382), 0.038, 0.02, dk, 18)
    S.append(blob("cr", dk, chain([(0, 0.1, 0.4), (0, 0.02, 0.43), (0, -0.1, 0.41), (0, -0.16, 0.28), (0, -0.15, 0.12)], [0.022, 0.035, 0.038, 0.035, 0.026], 6) + chain([(0.0, 0.08, 0.4), (0.04, 0.14, 0.36)], [0.022, 0.006], 5), it=3))
    S = mandibula(S, 0.05, 0.092, 0.025, 0.09, corta=S[:2], lingua=(0.15, 0.05, 0.06), ang=22)
    mouth((0, 0.235, 0.07), 1.3)
    finish("burro", S)


def cavalo():
    """Cabeça de máscara de borracha (foto que o usuário mandou): alazão alaranjado, faixa branca da testa ao focinho, focinho e beiços cinza-escuros,
    ventas enormes, dentinhos no beiço de baixo, olhão preto de aro branco, crina curta arrepiada e o pescoço cortado reto. O focinho balança."""
    sk, dk, cr = mat("pele", (0.68, 0.3, 0.11)), mat("beico", (0.2, 0.19, 0.21)), mat("crina", (0.8, 0.38, 0.15))
    bk, th, fundo = mat("preto", BLACK), mat("dente", (0.98, 0.96, 0.88)), mat("goela", (0.09, 0.01, 0.03))
    c = blob("c", sk, [((0, -0.04, 0.285), (0.108, 0.125, 0.112)), ((0, 0.03, 0.235), (0.092, 0.12, 0.1)), ((0, -0.035, 0.13), (0.1, 0.105, 0.1)), ((0, -0.025, 0.055), (0.104, 0.104, 0.04)), ((0, -0.02, 0.02), (0.107, 0.106, 0.016))]
             + two_l(lambda s: [((0.05 * s, 0.03, 0.18), (0.055, 0.075, 0.07)), ((0.07 * s, 0.062, 0.328), (0.042, 0.05, 0.024))])   # queixada e a aba em cima do olho
             + chain([(0, 0.07, 0.262), (0, 0.18, 0.218), (0, 0.292, 0.166)], [(0.076, 0.08, 0.08), (0.058, 0.06, 0.06), (0.066, 0.052, 0.052)], 9)
             + two_l(lambda s: [((0.037 * s, 0.322, 0.188), (0.034, 0.03, 0.036))])   # beirada saltada das ventas
             + [((0, 0.28, 0.115), (0.05, 0.05, 0.025)), ((0, 0.18, 0.15), (0.05, 0.08, 0.04))], voxel=0.007, it=5, keep=0.7)
    pintar(c, mat("estrela", (0.97, 0.95, 0.92)), lambda p: 0.029 + 0.012 * suave((p.z - 0.26) / 0.08) - abs(p.x) - max(0.0, p.z - 0.355) * 0.9 if p.y > 0.0 and p.z > 0.19 else -1)
    pintar(c, dk, lambda p: p.y - 0.258 + 0.01 * math.cos(p.x * 55) + max(0.0, 0.16 - p.z) * 0.5)
    S = [c]
    for s in (-1, 1):
        S.append(ball(dk, (0.044 * s, 0.341, 0.19), (0.026, 0.014, 0.03), (0, 22 * s, 0)))   # ventas: aro grosso e o buraco
        S.append(ball(fundo, (0.045 * s, 0.35, 0.19), (0.017, 0.009, 0.021), (0, 22 * s, 0)))
    baixo = [tooth(th, (0.0125 * k, 0.312 - 0.0011 * k * k, 0.139), 0.0118, 0.018, 0.009, (0, 0, -5 * k), True) for k in (-2.5, -1.5, -0.5, 0.5, 1.5, 2.5)]
    S += baixo
    for s in (-1, 1):
        ear(s, [blob("o", sk, chain([(0.06 * s, -0.055, 0.365), (0.086 * s, -0.05, 0.43), (0.078 * s, -0.035, 0.505)], [(0.024, 0.02, 0.028), (0.03, 0.02, 0.04), (0.007, 0.007, 0.012)], 7), voxel=0.006, it=3),
                ball(mat("orelha_dentro", (0.3, 0.17, 0.13)), (0.086 * s, -0.034, 0.436), (0.016, 0.01, 0.04), (0, 0, 0))], (0.06 * s, -0.055, 0.365))
        eye(s, (0.084 * s, 0.085, 0.292), 0.053, look=(0.3 * s, 0.05 + 0.16 * s), pupil=0.6, sc=(0.9, 0.8, 1.0))
        brow(s, (0.076 * s, 0.098, 0.345), 0.03, 0.014, cr, 16)
    # crina curta e arrepiada: topete entre as orelhas e penugem pela nuca
    rd = random.Random(4)
    F = chain([(0, 0.02, 0.385), (0, -0.07, 0.4), (0, -0.145, 0.33), (0, -0.155, 0.2), (0, -0.135, 0.07)], [0.028, 0.036, 0.03, 0.028, 0.022], 7)
    for k in range(46):
        t = k / 45
        an = -0.35 + t * 2.55   # do topete (na frente) até a nuca
        b = Vector((0, -0.045 - math.sin(an) * 0.115, 0.27 + math.cos(an) * 0.135)) if t < 0.62 else Vector((0, -0.158 + (t - 0.62) * 0.05, 0.225 - (t - 0.62) * 0.4))
        fora = Vector((0, -math.sin(an), math.cos(an))) if t < 0.62 else Vector((0, -1, 0.1))
        x = rd.uniform(-1, 1)
        d = (fora + Vector((x * 0.9, 0.0, rd.uniform(-0.35, 0.2)))).normalized()
        b = b + Vector((x * 0.026, 0, 0))
        L = rd.uniform(0.045, 0.065) * (1.15 if t < 0.35 else 0.9)
        F += chain([tuple(b), tuple(b + d * L * 0.55), tuple(b + d * L + Vector((0, 0, -0.008)))], [0.015, 0.0105, 0.003], 5)
    S.append(blob("cr", cr, F, voxel=0.0055, it=1, keep=0.5))
    S = mandibula(S, 0.15, 0.141, 0.008, 0.06, incl=-0.36, yf=0.31, corta=[c], inteiras=baixo, lingua=(0.23, 0.026, 0.06), ang=30)
    # borracha: do meio do focinho para a ponta tudo balança junto (a mesma molinha da língua move a forma)
    for o in S:
        la = o.data.attributes.get("lado") or o.data.attributes.new("lado", "FLOAT_VECTOR", "POINT")
        fr = o.data.attributes.get("frente") or o.data.attributes.new("frente", "FLOAT_VECTOR", "POINT")
        for v in o.data.vertices:
            q = max(0.0, min(1.0, (v.co.y - 0.1) / 0.25)) ** 1.5
            la.data[v.index].vector = Vector(la.data[v.index].vector) * 0.4 + Vector((0.17, -0.045 * q, -0.018)) * q
            fr.data[v.index].vector = Vector(fr.data[v.index].vector) * 0.4 + Vector((0, -0.05, 0.135)) * q
    mouth((0, 0.33, 0.14), 1.2)
    finish("cavalo", S)


def preguica():
    sk, lt, dk = mat("pele", (0.62, 0.5, 0.37)), mat("focinho", (0.96, 0.88, 0.73)), mat("mascara", (0.34, 0.24, 0.18))
    hr, bk = mat("cabelo", (0.42, 0.31, 0.22)), mat("preto", BLACK)
    # cara inteira numa peça só (bochecha fofa e focinho curto); o claro e as olheiras são pintados nela
    c = blob("c", sk, [((0, -0.01, 0.215), (0.188, 0.165, 0.17)), ((0, 0.0, 0.09), (0.15, 0.125, 0.075))]
             + two_l(lambda s: [((0.085 * s, 0.07, 0.135), (0.095, 0.085, 0.075))])
             + chain([(0, 0.09, 0.15), (0, 0.165, 0.148)], [(0.085, 0.07, 0.06), (0.058, 0.045, 0.04)], 6), voxel=0.007, it=8, keep=0.7)
    pintar(c, lt, uniao(elipse(0, 0.205, 0.158, 0.118), elipse(0, 0.14, 0.12, 0.075)))
    pintar(c, dk, uniao(*[elipse(0.1 * s, 0.207, 0.088, 0.05, 30 * s) for s in (-1, 1)]))
    S = [c, blob("n", mat("nariz", (0.2, 0.13, 0.12)), [((0, 0.205, 0.178), (0.036, 0.02, 0.022)), ((0, 0.203, 0.166), (0.02, 0.016, 0.016))], voxel=0.004, it=2)]
    S.append(ball(mat("dente", WHITE), (-0.012, 0.222, 0.186), (0.008, 0.004, 0.005), seg=10))
    S.append(riso(smile(bk, (0, 0.2, 0.108), 0.075, 0.032, r=0.0045, bend=0.05)))
    for s in (-1, 1):
        S.append(ball(mat("bochecha", (0.98, 0.66, 0.55)), (0.118 * s, 0.128, 0.138), (0.026, 0.01, 0.018), (0, 0, -40 * s)))
        eye(s, (0.073 * s, 0.135, 0.222), 0.05, lid=dk, lid_c=0.4, sc=(1, 0.75, 1.05), pupil=0.42)
        brow(s, (0.076 * s, 0.165, 0.292), 0.034, 0.017, hr, 18)
    # cabelo macio com franja curta, que não encosta nos olhos
    F = [((0, -0.035, 0.31), (0.182, 0.155, 0.105)), ((0, -0.07, 0.24), (0.185, 0.13, 0.12))]
    for k in range(5):
        x = (k - 2) * 0.058
        F += chain([(x * 0.55, 0.02, 0.4), (x * 0.95, 0.115 - abs(k - 2) * 0.02, 0.365), (x * 1.15, 0.148 - abs(k - 2) * 0.026, 0.318 - (0.012 if k == 2 else 0.0) + abs(k - 2) * 0.003)], [0.045, 0.036, 0.012], 6)
    F += chain([(0.0, -0.05, 0.41), (0.03, -0.07, 0.455)], [0.035, 0.008], 5)
    S.append(blob("h", hr, F, voxel=0.0075, it=5, keep=0.6))
    fl = mat("flor", (1, 0.45, 0.65))
    cx, cy, cz = -0.142, 0.115, 0.365
    S += [ball(fl, (cx + math.cos(a) * 0.027, cy + 0.004 * math.sin(a), cz + math.sin(a) * 0.027), (0.019, 0.011, 0.019)) for a in [k * 2 * math.pi / 5 + 0.3 for k in range(5)]]
    S.append(ball(mat("ouro", (1, 0.8, 0.2)), (cx, cy + 0.01, cz), (0.014, 0.011, 0.014)))
    S = mandibula(S, 0.075, 0.108, 0.032, 0.075, corta=S[:1], lingua=(0.14, 0.034, 0.04), ang=28, bx=0.085)
    mouth((0, 0.196, 0.098), 1.15)
    finish("preguica", S)


def tucano():
    sk, wh, og = mat("pele", (0.1, 0.1, 0.14)), mat("focinho", (1, 0.97, 0.85)), mat("bico", (1, 0.55, 0.06))
    bk, bl = mat("preto", BLACK), mat("azul", (0.15, 0.55, 0.95))
    S = [blob("c", sk, [((0, -0.03, 0.22), (0.145, 0.15, 0.15)), ((0, -0.02, 0.1), (0.13, 0.12, 0.09))])]
    S = [uma_peca([S[0], blob("p", wh, [((0, 0.05, 0.1), (0.115, 0.085, 0.085)), ((0, 0.075, 0.19), (0.085, 0.05, 0.06))])])]
    B = blob("b", og, chain([(0, 0.08, 0.215), (0, 0.2, 0.226), (0, 0.32, 0.205), (0, 0.395, 0.148)], [(0.05, 0.05, 0.055), (0.046, 0.05, 0.056), (0.036, 0.045, 0.042), (0.011, 0.016, 0.018)], 9)
             + chain([(0, 0.08, 0.16), (0, 0.22, 0.158), (0, 0.345, 0.148)], [(0.044, 0.04, 0.034), (0.037, 0.04, 0.028), (0.012, 0.02, 0.012)], 8), voxel=0.007, it=4, keep=0.8)   # bicão: uma peça só
    pintar(B, bk, lambda v: v.y - 0.352 - (v.z - 0.17) * 0.25)
    S.append(B)
    for s in (-1, 1):
        S.append(ball(bl, (0.085 * s, 0.062, 0.26), (0.07, 0.055, 0.075), (0, 0, -25 * s)))
        eye(s, (0.092 * s, 0.092, 0.265), 0.054, look=(0.15 * s, 0.1), pupil=0.34)
        brow(s, (0.095 * s, 0.108, 0.322), 0.032, 0.012, bl, 14 if s < 0 else -14)
    S = mandibula(S, 0.13, 0.17, incl=-0.06, corta=[B], lingua=(0.22, 0.02, 0.07), ang=17, sobe=9, macio=0.02, bico=mat("bico2", (0.93, 0.32, 0.08)))
    # quepe de general: assenta no alto da cabeça (não cobre os olhos), copa que sobe na frente, faixa, pala com friso e estrelas
    vd, fx, gd = mat("quepe", (0.27, 0.33, 0.2)), mat("faixa", (0.62, 0.1, 0.12)), mat("ouro", (1, 0.78, 0.2))
    cc, rt = (0, -0.03, 0), (7, 0, 0)
    sobe = lambda v: Vector((v.x, v.y * 0.98, v.z + max(0, v.z - 0.392) * max(-0.2, 0.9 * v.y / 0.15)))
    faixa = lathe(fx, [(0, 0.342), (0.11, 0.342), (0.122, 0.346), (0.124, 0.386), (0.122, 0.394)], cc, rt, sobe, steps=56)
    copa = lathe(vd, [(0.121, 0.388), (0.128, 0.396), (0.15, 0.416), (0.157, 0.428), (0.153, 0.438), (0.125, 0.447), (0.06, 0.452), (0, 0.452)], cc, rt, sobe, steps=56)
    H = [faixa, copa] + [lathe(gd, [(a - 0.001, z - 0.004), (a + 0.004, z), (a - 0.001, z + 0.004)], cc, rt, sobe, steps=56) for a, z in ((0.123, 0.35), (0.1235, 0.389), (0.1555, 0.428))]
    t = arvore(faixa)
    bm = bmesh.new()   # pala curva por cima do bico
    fil, beira = [], []
    for a in range(-12, 13):
        g = math.radians(a * 5.6)
        k2 = max(0.0, math.cos(math.radians(a * 7.5))) ** 0.7
        d = Vector((math.sin(g), math.cos(g), 0))
        b0 = Vector((0, cc[1] + 0.042, 0)) + Vector((d.x * 0.121, d.y * 0.118, 0.336 - 0.012 * abs(math.sin(g))))
        fil.append([bm.verts.new(b0 + d * q * k2 + Vector((0, 0, z - q * 0.5 * k2))) for q, z in ((0.0, 0.014), (0.03, 0.013), (0.06, 0.008), (0.062, 0.002), (0.03, 0.006), (0.0, 0.006))])
        beira.append(tuple(b0 + d * 0.0615 * k2 + Vector((0, 0, 0.006 - 0.031 * k2))))
    for a, b in zip(fil, fil[1:]):
        for n in range(6):
            bm.faces.new((a[n], b[n], b[(n + 1) % 6], a[(n + 1) % 6]))
    bm.faces.new(fil[0])
    bm.faces.new(fil[-1][::-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    H += [link("pala", bm, mat("pala", (0.05, 0.05, 0.07))), tube(gd, beira, 0.0035)]

    def estrela(t, x, z, r):
        """Estrela dourada assentada na superfície do quepe."""
        c, n = de_frente(t, x, z)
        b2 = bmesh.new()
        c0 = b2.verts.new((0, 0.009, 0))
        an = [b2.verts.new((math.sin(math.pi * q / 5) * (r if q % 2 == 0 else r * 0.45), 0.003, math.cos(math.pi * q / 5) * (r if q % 2 == 0 else r * 0.45))) for q in range(10)]
        fu = [b2.verts.new((v.co.x, -0.006, v.co.z)) for v in an]
        for q in range(10):
            b2.faces.new((c0, an[q], an[(q + 1) % 10]))
            b2.faces.new((an[q], fu[q], fu[(q + 1) % 10], an[(q + 1) % 10]))
        bmesh.ops.recalc_face_normals(b2, faces=b2.faces[:])
        b2.transform(Matrix.Translation(c) @ Vector((0, 1, 0)).rotation_difference(n).to_matrix().to_4x4())
        return link("e", b2, gd, False)
    H += [estrela(arvore(copa), 0, 0.445, 0.026), estrela(t, -0.042, 0.383, 0.013), estrela(t, 0, 0.385, 0.013), estrela(t, 0.042, 0.383, 0.013)]
    join("Chapeu", H, (0, 0, 0.35))
    mouth((0, 0.2, 0.17), 0.8)
    finish("tucano", S)


def ovelha():
    """Méri Lã: cara escura e macia, touca de lã encaracolada, orelhas caídas, olheiras e máscara de dormir na testa."""
    sk, sk2, la = mat("pele", (0.42, 0.33, 0.35)), mat("pele2", (0.3, 0.22, 0.25)), mat("la", (0.99, 0.95, 0.88))
    bk, pk = mat("preto", BLACK), mat("rosa", (0.98, 0.62, 0.68))
    c = blob("c", sk, [((0, 0.0, 0.225), (0.15, 0.145, 0.155)), ((0, 0.05, 0.12), (0.115, 0.115, 0.08)), ((0, 0.115, 0.135), (0.082, 0.085, 0.062))], voxel=0.007, it=7, keep=0.7)
    pintar(c, mat("focinho", (0.93, 0.78, 0.74)), elipse(0, 0.118, 0.07, 0.05))
    S = [c, blob("n", pk, [((0.014 * s, 0.196, 0.16), (0.02, 0.012, 0.013)) for s in (-1, 1)] + [((0, 0.197, 0.151), (0.012, 0.01, 0.014))], voxel=0.004, it=2)]
    S.append(riso(smile(bk, (0, 0.196, 0.103), 0.05, 0.02, r=0.004, bend=0.03)))
    S.append(tube(bk, [(0, 0.202, 0.142), (0, 0.2, 0.105)], 0.003))
    # lã: bolinhas em volta da cara (coroa), topete no alto e nuca
    F = [((0, -0.05, 0.25), (0.175, 0.14, 0.165)), ((0, -0.03, 0.345), (0.15, 0.13, 0.085))]
    for k in range(13):
        a = math.radians(-32 + k * 244 / 12)
        F.append(((math.cos(a) * 0.168, 0.035 + 0.02 * math.sin(a), 0.235 + math.sin(a) * 0.158), 0.047 if k % 2 else 0.055))
    for x, y, z, r in ((-0.085, 0.075, 0.385, 0.05), (0.0, 0.095, 0.405, 0.058), (0.085, 0.075, 0.385, 0.05), (-0.05, 0.0, 0.435, 0.056), (0.055, 0.0, 0.435, 0.056), (0.0, 0.03, 0.465, 0.046),
                       (-0.13, -0.08, 0.37, 0.055), (0.13, -0.08, 0.37, 0.055), (0.0, -0.1, 0.42, 0.06), (-0.16, -0.1, 0.27, 0.055), (0.16, -0.1, 0.27, 0.055), (-0.13, -0.12, 0.16, 0.055), (0.13, -0.12, 0.16, 0.055),
                       (0.0, -0.17, 0.33, 0.055), (-0.08, -0.17, 0.24, 0.055), (0.08, -0.17, 0.24, 0.055), (0.0, -0.17, 0.15, 0.055)):
        F.append(((x, y, z), r))
    S.append(blob("la", la, F, voxel=0.0075, it=2, keep=0.55))
    for s in (-1, 1):
        ear(s, [blob("o", sk, chain([(0.15 * s, 0.0, 0.262), (0.235 * s, 0.02, 0.25), (0.285 * s, 0.045, 0.185)], [(0.03, 0.025, 0.03), (0.042, 0.026, 0.046), (0.014, 0.014, 0.02)], 7), voxel=0.006, it=3),
                ball(pk, (0.24 * s, 0.042, 0.232), (0.034, 0.01, 0.022), (0, 38 * s, 0))], (0.15 * s, 0, 0.262))
        S.append(ball(sk2, (0.068 * s, 0.121, 0.213), (0.052, 0.03, 0.05), (0, 0, -22 * s)))   # olheiras de quem não dorme
        eye(s, (0.066 * s, 0.132, 0.235), 0.054, lid=mat("sombra", (0.62, 0.47, 0.5)), lid_c=0.34 if s < 0 else 0.42, sc=(1, 0.75, 1.1), lash=True, pupil=0.42)
        brow(s, (0.07 * s, 0.152, 0.312), 0.03, 0.013, la, 16)
        S.append(ball(mat("bochecha", (0.93, 0.5, 0.52)), (0.098 * s, 0.13, 0.16), (0.024, 0.01, 0.016), (0, 0, -38 * s)))
    # máscara de dormir empurrada para a testa, com olhinhos fechados
    ms, gd = mat("mascara", (0.55, 0.42, 0.85)), mat("ouro", (1, 0.82, 0.3))
    H = [blob("m", ms, two_l(lambda s: [((0.052 * s, 0.142, 0.372), (0.056, 0.02, 0.038), (-24, 0, -14 * s))]) + [((0, 0.152, 0.378), (0.03, 0.016, 0.022))], voxel=0.005, it=3),
         tube(ms, [(math.sin(a) * 0.2, -0.03 + math.cos(a) * (0.17 if math.cos(a) > 0 else 0.212), 0.365 - 0.03 * (1 - math.cos(a)) / 2) for a in [math.radians(28 + k * 304 / 20) for k in range(21)]], 0.011)]
    H += two(lambda s: tube(gd, [((0.052 + math.cos(a) * 0.026) * s, 0.166 - 0.006 * abs(math.cos(a)), 0.37 + math.sin(a) * 0.014) for a in [math.radians(180 + k * 180 / 8) for k in range(9)]], 0.0035))
    join("Chapeu", H, (0, 0, 0.36))
    S = mandibula(S, 0.07, 0.103, 0.02, 0.05, corta=S[:1], lingua=(0.13, 0.03, 0.04), ang=20)
    mouth((0, 0.192, 0.095), 0.85)
    finish("ovelha", S)


def chihuahua():
    """Pitoco: filhote peludo cor de chocolate, manchas caramelo, focinho branco, olhão molhado e orelhas de franja."""
    sk, tn, wh = mat("pele", (0.4, 0.25, 0.18)), mat("caramelo", (0.9, 0.67, 0.42)), mat("focinho", (0.99, 0.95, 0.89))
    bk, pk = mat("preto", BLACK), mat("rosa", (0.96, 0.7, 0.66))
    c = blob("c", sk, [((0, -0.015, 0.255), (0.178, 0.165, 0.158)), ((0, 0.02, 0.135), (0.135, 0.125, 0.09))] + two_l(lambda s: [((0.085 * s, 0.055, 0.15), (0.075, 0.075, 0.06))])
             + chain([(0, 0.1, 0.168), (0, 0.19, 0.162)], [(0.075, 0.07, 0.055), (0.047, 0.045, 0.038)], 6)
             + two_l(lambda s: chain([(0.13 * s, 0.0, 0.12), (0.185 * s, 0.01, 0.075)], [0.045, 0.008], 5)), voxel=0.007, it=7, keep=0.7)   # tufos na bochecha
    pintar(c, tn, uniao(*[elipse(0.095 * s, 0.128, 0.075, 0.058, -24 * s) for s in (-1, 1)]))   # bochechas
    pintar(c, wh, uniao(elipse(0, 0.14, 0.066, 0.062), elipse(0, 0.075, 0.088, 0.06), elipse(0, 0.235, 0.017, 0.085)))   # focinho, queixo e risco na testa
    S = [c, blob("n", mat("nariz", (0.36, 0.2, 0.17)), [((0, 0.235, 0.186), (0.027, 0.017, 0.017)), ((0, 0.234, 0.176), (0.015, 0.014, 0.014))], voxel=0.004, it=2),
         ball(mat("dente", WHITE), (-0.009, 0.25, 0.193), (0.006, 0.003, 0.004), seg=10)]
    S.append(riso(tube(bk, [(-0.042, 0.196, 0.137), (-0.022, 0.222, 0.127), (0, 0.232, 0.143), (0.022, 0.222, 0.127), (0.042, 0.196, 0.137)], 0.0038)))
    iris = mat("iris", (0.42, 0.24, 0.13))
    for s in (-1, 1):
        # orelha grande em pé com franja comprida caindo para fora
        o = [blob("o", sk, chain([(0.105 * s, -0.02, 0.345), (0.185 * s, -0.02, 0.44), (0.235 * s, -0.01, 0.52)], [(0.062, 0.028, 0.05), (0.06, 0.024, 0.055), (0.01, 0.01, 0.014)], 8)
                  + sum([chain([(0.14 * s + 0.016 * k * s, -0.022, 0.37 + 0.022 * k), (0.225 * s + 0.011 * k * s, -0.02 + 0.008 * (k % 2), 0.362 + 0.021 * k), (0.272 * s + 0.008 * k * s - 0.012 * (k % 2) * s, -0.012 + 0.012 * (k % 2), 0.3 + 0.026 * k)], [0.034, 0.028, 0.006], 7) for k in range(6)], []), voxel=0.0065, it=6),
             blob("i", pk, [((0.17 * s, 0.006, 0.42), (0.03, 0.012, 0.055), (0, 38 * s, 0))], voxel=0.005, it=2),
             blob("t", wh, sum([chain([(0.12 * s + 0.012 * k * s, 0.005, 0.36 + 0.016 * k), (0.16 * s + 0.014 * k * s, 0.022, 0.375 + 0.026 * k)], [0.014, 0.004], 5) for k in range(4)], []), voxel=0.0045, it=1)]
        ear(s, o, (0.105 * s, -0.02, 0.345))
        eye(s, (0.082 * s, 0.112, 0.248), 0.067, iris=iris, sc=(1, 0.75, 1.05), lid=sk, lid_c=0.16, pupil=0.52, ir=0.78)
        brow(s, (0.078 * s, 0.142, 0.345), 0.024, 0.014, tn, 20)
    S.append(blob("top", sk, chain([(0, 0.07, 0.395), (0.02, 0.03, 0.44), (0.05, 0.0, 0.455)], [0.03, 0.022, 0.005], 5) + chain([(0, 0.05, 0.4), (-0.025, 0.02, 0.44), (-0.05, -0.01, 0.445)], [0.03, 0.02, 0.005], 5), voxel=0.006, it=2))
    S = mandibula(S, 0.08, 0.124, corta=S[:1], lingua=(0.14, 0.024, 0.03), ang=30, bx=0.062)
    mouth((0, 0.222, 0.118), 0.85)
    finish("chihuahua", S)


def numero(txt, m, tam, c):
    """Número em relevo, de frente (para a pupila)."""
    cu = bpy.data.curves.new("t", "FONT")
    cu.body, cu.size, cu.align_x, cu.align_y, cu.extrude, cu.offset, cu.resolution_u = txt, tam, "CENTER", "CENTER", 0.0025, tam * 0.028, 3
    o = bpy.data.objects.new("t", cu)
    bpy.context.collection.objects.link(o)
    o.rotation_euler = (math.radians(90), 0, math.radians(180))
    bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    me.transform(o.matrix_world)
    bpy.data.objects.remove(o)
    p = bpy.data.objects.new("p", me)
    bpy.context.collection.objects.link(p)
    p.location = c
    me.materials.clear()
    me.materials.append(m)
    return p


def bruna():
    """Bruna: salsicha de pelo arrepiado, bigodão e barba cor de mel, orelhas caídas e aquele olhar de lado de quem aprontou."""
    sk, mel, claro = mat("pele", (0.2, 0.165, 0.16)), mat("caramelo", (0.72, 0.5, 0.31)), mat("focinho", (0.86, 0.68, 0.48))
    bk, cz = mat("preto", BLACK), mat("pelo2", (0.36, 0.3, 0.28))
    c = blob("c", sk, [((0, -0.015, 0.245), (0.162, 0.158, 0.155)), ((0, 0.02, 0.14), (0.128, 0.125, 0.09))] + chain([(0, 0.09, 0.19), (0, 0.17, 0.175), (0, 0.222, 0.165)], [(0.078, 0.07, 0.068), (0.06, 0.05, 0.05), (0.045, 0.034, 0.036)], 6)
             # bigode: tufos que abrem para os lados e para baixo
             + two_l(lambda s: sum([chain([(0.03 * s, 0.17 - 0.012 * k, 0.15 + 0.008 * k), (0.085 * s, 0.155 - 0.016 * k, 0.128 + 0.018 * k), ((0.142 + 0.012 * (k % 2)) * s, 0.118 - 0.018 * k, 0.082 + 0.029 * k)], [0.046, 0.036, 0.006], 7) for k in range(4)], []))
             # barba
             + sum([chain([(x * 0.6, 0.17, 0.115), (x, 0.158, 0.085), (x * 1.25, 0.14, 0.045 + abs(x) * 0.35)], [0.034, 0.026, 0.005], 6) for x in (-0.07, -0.035, 0.0, 0.035, 0.07)], []), voxel=0.0065, it=5, keep=0.8)
    pintar(c, mel, uniao(*[elipse(0.095 * s, 0.135, 0.092, 0.075, -18 * s) for s in (-1, 1)], elipse(0, 0.07, 0.1, 0.055)))
    pintar(c, claro, uniao(*[elipse(0.066 * s, 0.128, 0.05, 0.036, -22 * s) for s in (-1, 1)], elipse(0, 0.085, 0.045, 0.034)))
    S = [c, blob("n", bk, [((0, 0.25, 0.192), (0.036, 0.022, 0.022)), ((0, 0.25, 0.178), (0.021, 0.018, 0.016))], voxel=0.004, it=2)]
    S.append(ball(mat("brilho", (0.62, 0.62, 0.68)), (-0.012, 0.271, 0.202), (0.009, 0.003, 0.004), (0, 10, 0), seg=10))
    S.append(riso(tube(bk, [(-0.052, 0.206, 0.142), (-0.026, 0.238, 0.127), (0, 0.247, 0.139), (0.026, 0.238, 0.127), (0.058, 0.2, 0.145)], 0.0036)))
    iris = mat("iris", (0.2, 0.11, 0.07))
    for s in (-1, 1):
        o = [blob("o", sk, chain([(0.125 * s, -0.02, 0.315), (0.185 * s, 0.0, 0.265), (0.2 * s, 0.015, 0.17), (0.2 * s, 0.022, 0.085)], [(0.036, 0.04, 0.03), (0.027, 0.058, 0.045), (0.024, 0.062, 0.05), (0.018, 0.042, 0.03)], 8)
                  + sum([chain([(0.2 * s, 0.02 + 0.03 * k, 0.1), (0.212 * s, 0.024 + 0.036 * k, 0.045 + 0.01 * abs(k))], [0.022, 0.004], 5) for k in (-1, 0, 1)], []), voxel=0.0065, it=4)]
        ear(s, o, (0.125 * s, -0.02, 0.315))
        # os dois olhos espiando para o mesmo lado; um arregalado, o outro meio escondido na franja
        eye(s, (0.07 * s, 0.112, 0.268), 0.044 if s > 0 else 0.041, iris=iris, sc=(1.05, 0.8, 1.0), lid=sk, lid_c=0.12 if s > 0 else 0.3, pupil=0.5, ir=0.74, look=(0.62, 0.05))
        S.append(blob("sb", mel, chain([(0.034 * s, 0.128, 0.345 + 0.004 * s), (0.068 * s, 0.13, 0.336 + 0.004 * s), (0.104 * s, 0.108, 0.316 + 0.002 * s)], [0.017, 0.019, 0.007], 6) + sum([chain([((0.035 + 0.02 * k) * s, 0.132, 0.342), ((0.03 + 0.028 * k) * s, 0.148, 0.372 - 0.012 * k)], [0.013, 0.003], 4) for k in range(3)], []), voxel=0.0048, it=2))
    # pelo da cabeça todo bagunçado, cada tufo para um lado, com fios grisalhos
    random.seed(11)
    for m, n, r0 in ((sk, 17, 0.036), (cz, 9, 0.02)):
        fios = []
        for k in range(n):
            a, q = k * 2.4 + (0.9 if m is cz else 0), 0.105 * math.sqrt((k + 0.4) / n)
            x, y = math.cos(a) * q, math.sin(a) * q * 0.9 + (0.03 if m is cz else 0.0)
            z = 0.395 - (x * x + y * y) * 2.6
            dx, dy = x * 0.55 + random.uniform(-0.03, 0.03), y * 0.35 + random.uniform(-0.02, 0.035)
            h = random.uniform(0.03, 0.062)
            fios += chain([(x, y, z - 0.03), (x + dx * 0.5, y + dy * 0.5, z + h * 0.55), (x + dx * 1.5, y + dy * 1.5, z + h * 0.85)], [r0, r0 * 0.66, 0.004], 6)
        S.append(blob("t", m, fios, voxel=0.006, it=3))
    S = mandibula(S, 0.085, 0.133, corta=S[:1], lingua=(0.165, 0.034, 0.05), ang=28)
    mouth((0, 0.235, 0.128), 0.95)
    finish("bruna", S)


def macaco():
    """Zeca Orelhão: macaquinho de cara clara em forma de coração, focinho redondo e orelhas do tamanho de um pires."""
    sk, lt, dk = mat("pele", (0.45, 0.27, 0.15)), mat("focinho", (0.96, 0.78, 0.58)), mat("pele2", (0.3, 0.17, 0.09))
    bk, rosa = mat("preto", BLACK), mat("rosa", (0.93, 0.62, 0.52))
    c = blob("c", sk, [((0, -0.015, 0.245), (0.178, 0.165, 0.168)), ((0, 0.01, 0.12), (0.15, 0.13, 0.085)), ((0, 0.105, 0.125), (0.128, 0.095, 0.078)), ((0, 0.13, 0.17), (0.075, 0.07, 0.05))], voxel=0.007, it=6, keep=0.75)
    pintar(c, lt, uniao(elipse(0, 0.12, 0.142, 0.092), *[elipse(0.066 * s, 0.258, 0.082, 0.088, 10 * s) for s in (-1, 1)]))
    pintar(c, rosa, uniao(*[elipse(0.108 * s, 0.158, 0.021, 0.014) for s in (-1, 1)]))
    S = [c, riso(smile(bk, (0, 0.196, 0.108), 0.088, 0.03, r=0.0055, bend=0.045))]
    S += two(lambda s: ball(dk, (0.017 * s, 0.203, 0.178), (0.0085, 0.006, 0.0065), (0, 24 * s, 0), seg=12))
    for s in (-1, 1):
        cx, cz = 0.268 * s, 0.258   # orelhão: disco em concha com beirada grossa e miolo claro
        an = [(cx + math.cos(a) * 0.098, 0.004 + 0.012 * math.cos(a) * s, cz + math.sin(a) * 0.112) for a in [k * math.pi / 14 for k in range(29)]]
        o = blob("o", sk, [((cx, -0.012, cz), (0.104, 0.02, 0.118)), ((0.17 * s, -0.012, 0.24), (0.05, 0.026, 0.06))] + chain(an, [0.02] * 29, 1), voxel=0.0065, it=4, keep=0.6)
        pintar(o, lt, lambda v, cx=cx, cz=cz: 1 - math.hypot((v.x - cx) / 0.076, (v.z - cz) / 0.089) if v.y > -0.012 else -1)
        pintar(o, rosa, lambda v, cx=cx, cz=cz: 1 - math.hypot((v.x - cx + 0.01 * (1 if cx > 0 else -1)) / 0.047, (v.z - cz) / 0.06) if v.y > -0.012 else -1)
        ear(s, [o], (0.16 * s, -0.01, 0.245))
        eye(s, (0.066 * s, 0.118, 0.262), 0.055, sc=(1, 0.8, 1.15), lid=lt, lid_c=0.1, pupil=0.4, look=(-0.12 * s, 0.05))
        brow(s, (0.072 * s, 0.143, 0.345 if s > 0 else 0.337), 0.036, 0.017, dk, 12)
    # tufo de cabelo e fez vermelho torto
    S.append(blob("t", sk, sum([chain([(x, 0.05, 0.395), (x * 1.5, 0.095, 0.41), (x * 2.2 + 0.012, 0.112, 0.388)], [0.026, 0.018, 0.005], 5) for x in (-0.03, 0.0, 0.03)], []), voxel=0.006, it=2))
    vm, gd = mat("fez", (0.8, 0.12, 0.14)), mat("ouro", (1, 0.78, 0.2))
    cc, rt = (0.045, -0.045, 0.385), (6, 14, 0)
    H = [lathe(vm, [(0, 0.0), (0.082, 0.0), (0.086, 0.006), (0.064, 0.112), (0.059, 0.119), (0, 0.121)], cc, rt, steps=40),
         lathe(gd, [(0.084, 0.008), (0.0885, 0.013), (0.0835, 0.024)], cc, rt, steps=40)]
    topo = Vector(cc) + Euler([math.radians(a) for a in rt]).to_matrix() @ Vector((0, 0, 0.122))
    H += [ball(gd, tuple(topo), 0.01, seg=12), tube(gd, [tuple(topo), tuple(topo + Vector((0.045, 0.02, 0.008))), tuple(topo + Vector((0.082, 0.028, -0.03)))], 0.004),
          lathe(gd, [(0, 0.0), (0.008, 0), (0.014, -0.045), (0, -0.045)], tuple(topo + Vector((0.083, 0.028, -0.028))), steps=12)]
    join("Chapeu", H, (0.02, -0.04, 0.38))
    S = mandibula(S, 0.065, 0.108, 0.03, 0.088, corta=S[:1], lingua=(0.135, 0.048, 0.055), ang=34)
    mouth((0, 0.18, 0.1), 1.3)
    finish("macaco", S)


def maca(dealer=False):
    """Seu Maçã, dealer do blackjack (maior, em cima do caixote) e personagem (do tamanho dos outros): maçã de topo largo, olhos rasgados sem pálpebra (referencias/privado/maca_rosto.png), a boca é a de sempre (pedido de 29/12: mudar só os olhos) (a casca é pintada pelo jogo)."""
    sk, lab, cabo = mat("maca", (0.5, 0.03, 0.06)), mat("pele_labio", (0.5, 0.05, 0.1)), mat("cabo", (0.2, 0.1, 0.06))
    pts = [(0, 0.385), (0.018, 0.388), (0.04, 0.405), (0.078, 0.437), (0.13, 0.458), (0.192, 0.45), (0.243, 0.405), (0.268, 0.34), (0.266, 0.26), (0.247, 0.17), (0.213, 0.08), (0.17, 0.005), (0.122, -0.042), (0.08, -0.056), (0.045, -0.045), (0, -0.03)]

    def gomo(v):
        a = math.atan2(v.y, v.x)
        k = 1 + 0.013 * math.cos(5 * a + 0.6) * (0.3 + abs(v.z - 0.2) * 2.0)
        return Vector((v.x * k, v.y * k * 0.96, v.z + 0.007 * math.cos(5 * a + 0.6) * (1 if v.z > 0.4 else 0)))
    q, fino = [pts[0]] + pts + [pts[-1]], []
    for i in range(1, len(q) - 2):   # perfil bem fino, para os lábios e as pálpebras terem relevo
        n = 14 if 7 < i < 13 else 4
        for t in [k / n for k in range(n)]:
            fino.append(tuple(max(0, 0.5 * (2 * q[i][m] + (q[i + 1][m] - q[i - 1][m]) * t + (2 * q[i - 1][m] - 5 * q[i][m] + 4 * q[i + 1][m] - q[i + 2][m]) * t * t + (3 * q[i][m] - q[i - 1][m] - 3 * q[i + 1][m] + q[i + 2][m]) * t ** 3)) if m == 0 else
                              0.5 * (2 * q[i][m] + (q[i + 1][m] - q[i - 1][m]) * t + (2 * q[i - 1][m] - 5 * q[i][m] + 4 * q[i + 1][m] - q[i + 2][m]) * t * t + (3 * q[i][m] - q[i - 1][m] - 3 * q[i + 1][m] + q[i + 2][m]) * t ** 3) for m in range(2)))
    fino.append(pts[-1])
    OX, OZ = 0.128, 0.232
    c = lathe(sk, fino[::-1], (0, 0, 0), (0, 0, 0), gomo, steps=144)
    bm = bmesh.new()
    bm.from_mesh(c.data)
    # órbitas afundadas na própria casca
    for v in bm.verts:
        if v.co.y < 0.02:
            continue
        x, z = v.co.x, v.co.z
        f = 0.0
        for s in (-1, 1):
            u = (x - OX * s) / 0.072
            meia = 0.0195 * max(0.0, 1 - u * u)                       # o rasgo: amêndoa de cantos finos, com o canto de fora mais alto
            dz = z - (OZ + 0.007 * u * s)
            fora = max(0.0, abs(dz) - meia) if abs(u) < 1 else math.hypot(dz, (abs(u) - 1) * 0.072)
            f -= 0.017 * max(0.0, 1 - fora / 0.007) ** 1.0 if abs(u) < 1.05 else 0.0
            f += 0.005 * math.exp(-((fora - 0.011) / 0.007) ** 2) * (1 if abs(u) < 1.1 else 0.3)   # beirinha da casca em volta
        n = Vector((x, v.co.y, 0)).normalized()
        v.co += n * f
    bm.to_mesh(c.data)
    bm.free()
    S = [c, tube(cabo, [(0, 0, 0.39), (0.006, 0, 0.44), (0.022, 0.004, 0.49), (0.042, 0.006, 0.525)], 0.0105), ball(cabo, (0.043, 0.006, 0.526), (0.0155, 0.013, 0.008), (0, 35, 0), seg=14)]
    arv = arvore(c)
    def boca(dz, r, m):
        p = []
        for k in range(13):
            x = (k / 6 - 1) * 0.118
            z = 0.112 + 0.02 * (x / 0.118) ** 2 + dz * (1 - (x / 0.118) ** 2) * (1 if abs(x) > 0.02 or dz < 0 else 0.8)
            y = de_frente(arv, x, z)[0].y
            p.append((x, y - r * 0.35, z))
        return blob("l", m, chain(p, [(0.009 + 0.004 * (1 - abs(k / 6 - 1)), r, (0.004 + r * 0.62 * (1 - abs(k / 6 - 1) ** 2))) for k in range(13)], 4), voxel=0.0042, it=3)
    cima, baixo = boca(0.0105, 0.0125, lab), boca(-0.0125, 0.0145, lab)
    S += [cima, baixo]
    for s in (-1, 1):
        ex, ez = OX * s, OZ
        o = eye(s, (ex, de_frente(arv, ex, ez)[0].y - 0.0185, ez), 0.044, iris=mat("iris", (0.01, 0.2, 0.07)), sc=(1.72, 0.62, 0.78), pupil=0.36, ir=0.72)
        o.rotation_euler = (math.radians(-5), math.radians(-6 * s), math.radians(-28 * s))   # canto de fora mais alto; acompanha a curva da casca
    S = mandibula(S, 0.165, 0.112, 0.02, 0.118, corta=S[:1], inteiras=[baixo], lingua=(0.182, 0.05, 0.026), ang=30, macio=0.035)
    mouth((0, 0.22, 0.11), 1.2)
    if dealer:
        finish("maca_dealer", S)
    else:
        finish("maca", S, 0.8, 0.055)


def maca_dealer():
    maca(True)


def coelho():
    """Cartolino: coelho de mágico fugido da cartola. Bochechudo, dentão, uma orelha em pé e a outra dobrada, com um ás escondido nela."""
    sk, wh, pk = mat("pele", (0.76, 0.71, 0.84)), mat("focinho", (1, 0.98, 0.96)), mat("rosa", (0.98, 0.62, 0.7))
    bk, ci = mat("preto", BLACK), mat("cinza", (0.47, 0.41, 0.58))
    c = blob("c", sk, [((0, -0.01, 0.245), (0.158, 0.15, 0.15)), ((0, 0.02, 0.13), (0.125, 0.115, 0.085))] + two_l(lambda s: [((0.08 * s, 0.065, 0.14), (0.078, 0.07, 0.06)), ((0.034 * s, 0.128, 0.15), (0.044, 0.045, 0.038))])
             + two_l(lambda s: chain([(0.13 * s, 0.01, 0.125), (0.182 * s, 0.015, 0.095)], [0.04, 0.007], 5)), voxel=0.007, it=6, keep=0.7)
    pintar(c, ci, uniao(elipse(0.09, 0.29, 0.085, 0.1, -20), elipse(0, 0.4, 0.05, 0.07)))   # mancha num olho e no topete
    pintar(c, wh, uniao(elipse(0, 0.14, 0.082, 0.058), elipse(0, 0.075, 0.075, 0.05)))
    S = [c, blob("n", pk, [((0.011 * s, 0.176, 0.183), (0.017, 0.012, 0.011)) for s in (-1, 1)] + [((0, 0.176, 0.176), (0.011, 0.011, 0.011))], voxel=0.0035, it=2)]
    S.append(riso(tube(bk, [(-0.055, 0.15, 0.142), (-0.03, 0.172, 0.127), (0, 0.176, 0.146), (0.03, 0.172, 0.127), (0.055, 0.15, 0.142)], 0.0038)))
    S.append(riso(tube(bk, [(0, 0.182, 0.17), (0, 0.178, 0.146)], 0.003)))
    S += [tooth(mat("dente", WHITE), (0.0125 * s, 0.168, 0.118), 0.0115, 0.02) for s in (-1, 1)]
    iris = mat("iris", (0.5, 0.26, 0.72))
    for s in (-1, 1):
        if s < 0:   # em pé
            cam, dentro = [(0.062 * s, -0.02, 0.36), (0.092 * s, -0.035, 0.5), (0.098 * s, -0.02, 0.63), (0.09 * s, 0.0, 0.7)], [(0.076 * s, 0.0, 0.43), (0.095 * s, 0.0, 0.53), (0.098 * s, 0.006, 0.63)]
        else:   # dobrada para a frente
            cam, dentro = [(0.062, -0.02, 0.36), (0.092, -0.035, 0.49), (0.125, -0.005, 0.56), (0.17, 0.045, 0.5), (0.185, 0.062, 0.42)], [(0.076, 0.0, 0.41), (0.09, 0.0, 0.47)]
        o = [blob("o", ci if s > 0 else sk, chain(cam, [(0.034, 0.024, 0.036), (0.05, 0.022, 0.05), (0.046, 0.02, 0.046), (0.034, 0.016, 0.04), (0.012, 0.01, 0.014)][:len(cam)] if s > 0 else [(0.034, 0.024, 0.036), (0.05, 0.022, 0.05), (0.044, 0.018, 0.05), (0.012, 0.01, 0.014)], 8), voxel=0.0065, it=4),
             blob("i", pk, chain(dentro, [(0.017, 0.009, 0.026), (0.029, 0.009, 0.034), (0.02, 0.008, 0.036)][:len(dentro)], 6), voxel=0.005, it=2)]
        ear(s, o, (0.062 * s, -0.02, 0.36))
        eye(s, (0.074 * s, 0.112, 0.258), 0.062, iris=iris, sc=(0.95, 0.75, 1.18), lid=sk if s < 0 else ci, lid_c=0.2 if s < 0 else 0.3, pupil=0.46, ir=0.74)
        brow(s, (0.078 * s, 0.135, 0.355), 0.03, 0.013, mat("sobr", (0.36, 0.32, 0.44)), 14 if s < 0 else -10)
    S.append(blob("top", ci, chain([(0, 0.06, 0.385), (0.015, 0.04, 0.425), (0.045, 0.03, 0.44)], [0.03, 0.02, 0.005], 5) + chain([(0, 0.05, 0.39), (-0.02, 0.03, 0.425), (-0.045, 0.02, 0.43)], [0.028, 0.017, 0.005], 5), voxel=0.006, it=2))
    # um ás de espadas enfiado atrás da orelha
    pa = mat("papel", (0.99, 0.98, 0.95))
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1, matrix=Matrix.Diagonal((0.074, 0.003, 0.104, 1)))
    ca = link("ca", bm, pa, False)
    e = [ball(bk, (0.012 * s, 0.002, -0.004), (0.0135, 0.002, 0.0135), seg=14) for s in (-1, 1)] + [lathe(bk, [(0.0235, 0), (0, 0.034)], (0, 0.0012, -0.002)), lathe(bk, [(0.0095, 0), (0.002, 0.024)], (0, 0.0012, -0.032))]
    for o in e[2:]:
        for v in o.data.vertices:
            v.co.y = 0.002 + (v.co.y - 0.0012) * 0.06
    as_ = join("Chapeu", [ca] + e, (0, 0, 0))
    as_.location = (-0.135, 0.012, 0.42)
    as_.rotation_euler = (math.radians(-8), math.radians(-24), math.radians(10))
    S = mandibula(S, 0.06, 0.126, 0.012, 0.05, corta=S[:1], lingua=(0.12, 0.026, 0.034), ang=30, bx=0.058)
    mouth((0, 0.172, 0.12), 0.8)
    finish("coelho", S)


def pato():
    """Seu Lagoa: marreco de cabeça verde e coleira branca, bico largo, olho de quem acordou às quatro para pescar e chapéu de chuva."""
    sk, wh, yl = mat("pele", (0.06, 0.4, 0.28)), mat("gola_branca", (0.97, 0.97, 0.95)), mat("bico", (0.98, 0.72, 0.14))
    bk, am = mat("preto", BLACK), mat("capa", (0.98, 0.78, 0.1))
    c = blob("c", sk, [((0, -0.015, 0.25), (0.148, 0.15, 0.15)), ((0, -0.01, 0.13), (0.118, 0.112, 0.09)), ((0, -0.005, 0.05), (0.125, 0.115, 0.06))] + two_l(lambda s: [((0.075 * s, 0.05, 0.165), (0.07, 0.065, 0.06))]), voxel=0.0075, it=6, keep=0.7)
    pintar(c, wh, lambda v: min(0.066 - v.z, v.z - 0.022))
    S = [c]
    # bico de colher: fino e largo, abre na ponta e levanta de leve
    B = blob("b", yl, chain([(0, 0.09, 0.205), (0, 0.155, 0.2), (0, 0.225, 0.19), (0, 0.275, 0.193)], [(0.06, 0.05, 0.043), (0.062, 0.045, 0.027), (0.075, 0.045, 0.02), (0.054, 0.028, 0.013)], 9)
             + chain([(0, 0.09, 0.165), (0, 0.18, 0.166), (0, 0.255, 0.17)], [(0.055, 0.045, 0.027), (0.06, 0.045, 0.016), (0.05, 0.026, 0.01)], 8), voxel=0.006, it=4, keep=0.8)
    pintar(B, mat("unha", (0.8, 0.45, 0.08)), elipse(0, 0.195, 0.018, 0.02))
    S.append(B)
    S += [ball(mat("furo", (0.5, 0.3, 0.05)), (0.021 * s, 0.158, 0.226), (0.006, 0.011, 0.004), (0, 0, 14 * s), seg=12) for s in (-1, 1)]
    for s in (-1, 1):
        S.append(ball(mat("pele2", (0.05, 0.3, 0.22)), (0.073 * s, 0.1, 0.262), (0.052, 0.03, 0.055), (0, 0, -20 * s)))
        eye(s, (0.074 * s, 0.112, 0.28), 0.054, iris=mat("iris", (0.55, 0.32, 0.1)), sc=(1, 0.75, 1.1), lid=mat("palpebra", (0.12, 0.5, 0.36)), lid_c=0.42, pupil=0.44, ir=0.7, low=True)
        brow(s, (0.078 * s, 0.152, 0.322), 0.031, 0.013, wh, -8)
    # chapéu de chuva: copa redonda em gomos, aba curta na frente e comprida na nuca
    def cai(v):
        ang = max(0.0, -v.y / 0.24)
        fora = max(0.0, math.hypot(v.x, v.y) - 0.15)
        return Vector((v.x, v.y - fora * ang * 0.5, v.z - fora * (0.35 + 1.1 * ang)))
    H = [lathe(am, [(0.152, 0.338), (0.156, 0.35), (0.15, 0.39), (0.125, 0.425), (0.08, 0.448), (0.03, 0.456), (0, 0.457)], (0, -0.015, 0), warp=cai, steps=48),
         lathe(am, [(0.15, 0.346), (0.21, 0.343), (0.238, 0.341), (0.24, 0.336), (0.236, 0.332), (0.2, 0.334), (0.15, 0.337)], (0, -0.015, 0), warp=cai, steps=56)]
    esc = mat("capa_esc", (0.82, 0.58, 0.05))
    H.append(lathe(esc, [(0.1545, 0.344), (0.1595, 0.35), (0.1565, 0.368), (0.153, 0.37)], (0, -0.015, 0), warp=cai, steps=48))
    for k in range(6):
        a = math.radians(30 + k * 60)
        H.append(tube(esc, [(math.cos(a) * q, -0.015 + math.sin(a) * q, z) for q, z in ((0.155, 0.366), (0.151, 0.391), (0.126, 0.4265), (0.08, 0.45), (0.02, 0.458))], 0.0024))
    H.append(ball(esc, (0, -0.015, 0.458), (0.012, 0.012, 0.006), seg=14))
    # anzol com pena vermelha preso na fita
    H.append(tube(mat("metal", (0.8, 0.83, 0.88)), [(0.12, 0.105, 0.385), (0.126, 0.11, 0.36), (0.14, 0.1, 0.35), (0.148, 0.09, 0.362)], 0.002))
    H.append(blob("pe", mat("pena", (0.88, 0.16, 0.16)), chain([(0.118, 0.105, 0.38), (0.13, 0.08, 0.43), (0.15, 0.05, 0.47)], [(0.006, 0.01, 0.01), (0.007, 0.016, 0.02), 0.003], 6), voxel=0.004, it=1))
    join("Chapeu", H, (0, 0, 0.35))
    S = mandibula(S, 0.115, 0.178, incl=-0.03, corta=[B], lingua=(0.2, 0.03, 0.05), ang=19, sobe=9, macio=0.02, bico=mat("bico2", (0.88, 0.52, 0.08)))
    mouth((0, 0.2, 0.178), 0.9)
    finish("pato", S)


def esquilo():
    """Zé Pinhão: esquilo ruivo de bochecha estufada de pinhão, orelhas em pincel, dentão e um chapéu de casca de bolota."""
    sk, wh, dk = mat("pele", (0.74, 0.34, 0.13)), mat("focinho", (1, 0.93, 0.8)), mat("pele2", (0.46, 0.18, 0.07))
    bk, rosa = mat("preto", BLACK), mat("rosa", (0.95, 0.55, 0.45))
    c = blob("c", sk, [((0, -0.01, 0.25), (0.162, 0.155, 0.152)), ((0, 0.01, 0.13), (0.135, 0.12, 0.085)), ((0, 0.12, 0.172), (0.05, 0.062, 0.042))]
             + two_l(lambda s: [((0.112 * s, 0.062, 0.135), (0.082, 0.08, 0.07)), ((0.032 * s, 0.135, 0.148), (0.042, 0.045, 0.036))]), voxel=0.007, it=6, keep=0.75)
    pintar(c, wh, uniao(elipse(0, 0.125, 0.135, 0.062), elipse(0, 0.075, 0.09, 0.05), *[elipse(0.074 * s, 0.262, 0.078, 0.088, 8 * s) for s in (-1, 1)]))
    pintar(c, dk, uniao(elipse(0, 0.372, 0.02, 0.07), *[elipse(0.05 * s, 0.372, 0.01, 0.045, 12 * s) for s in (-1, 1)]))   # riscos na testa
    pintar(c, rosa, uniao(*[elipse(0.135 * s, 0.158, 0.02, 0.013) for s in (-1, 1)]))
    S = [c, blob("n", mat("nariz", (0.28, 0.12, 0.1)), [((0.011 * s, 0.19, 0.187), (0.016, 0.012, 0.011)) for s in (-1, 1)] + [((0, 0.19, 0.18), (0.011, 0.011, 0.011))], voxel=0.0035, it=2)]
    S.append(riso(tube(bk, [(-0.062, 0.152, 0.146), (-0.032, 0.178, 0.124), (0, 0.183, 0.144), (0.032, 0.178, 0.124), (0.062, 0.152, 0.146)], 0.0038)))
    S += [tooth(mat("dente", WHITE), (0.0135 * s, 0.176, 0.112), 0.0125, 0.028) for s in (-1, 1)]
    for s in (-1, 1):
        # orelha pontuda com pincel de pelo na ponta
        o = [blob("o", sk, chain([(0.095 * s, -0.02, 0.35), (0.135 * s, -0.025, 0.44), (0.145 * s, -0.02, 0.495)], [(0.052, 0.026, 0.045), (0.038, 0.018, 0.045), (0.012, 0.01, 0.014)], 8), voxel=0.0065, it=4, keep=0.7),
             blob("i", wh, chain([(0.105 * s, 0.002, 0.375), (0.134 * s, -0.004, 0.44)], [(0.026, 0.008, 0.03), (0.014, 0.007, 0.024)], 6), voxel=0.005, it=2)]
        for q in (-1, 0, 1):
            o.append(blob("p", dk, chain([(0.143 * s, -0.02, 0.475), ((0.152 + q * 0.012) * s, -0.024, 0.53 - abs(q) * 0.008), ((0.158 + q * 0.03) * s, -0.03, 0.585 - abs(q) * 0.022)], [0.015, 0.011, 0.0025], 6), voxel=0.0045, it=1))
        ear(s, o, (0.095 * s, -0.02, 0.35))
        eye(s, (0.073 * s, 0.122, 0.262), 0.06, iris=mat("iris", (0.36, 0.17, 0.05)), sc=(1, 0.78, 1.2), lid=wh, lid_c=0.06, pupil=0.5, ir=0.74, look=(0.1 * s, 0.04))
        brow(s, (0.078 * s, 0.142, 0.362 if s > 0 else 0.352), 0.034, 0.015, dk, 16)
    # casca de bolota na cabeça: cúpula de escamas com o cabinho torto
    ca, ce = mat("bolota", (0.5, 0.31, 0.14)), mat("bolota_esc", (0.34, 0.19, 0.08))
    H = [lathe(ca, [(0.118, 0.372), (0.128, 0.378), (0.13, 0.392), (0.12, 0.42), (0.094, 0.447), (0.055, 0.465), (0, 0.472)], (0, -0.025, 0), steps=44),
         lathe(ce, [(0.05, 0.372), (0.118, 0.37), (0.127, 0.376), (0.12, 0.381)], (0, -0.025, 0), steps=44)]
    for lin, (r, z, n) in enumerate(((0.129, 0.39, 22), (0.122, 0.414, 20), (0.103, 0.438, 16), (0.074, 0.457, 12), (0.04, 0.468, 7))):
        for k in range(n):
            a = math.tau * (k + 0.5 * (lin % 2)) / n
            H.append(ball(ca if (k + lin) % 3 else ce, (math.cos(a) * r, -0.025 + math.sin(a) * r, z), (0.0165, 0.0165, 0.0115), seg=8))
    H.append(blob("cabo", ce, chain([(0, -0.025, 0.468), (0.008, -0.028, 0.5), (0.03, -0.03, 0.522)], [0.013, 0.009, 0.012], 6), voxel=0.0045, it=1))
    join("Chapeu", H, (0, -0.02, 0.37))
    S = mandibula(S, 0.06, 0.122, 0.014, 0.055, corta=S[:1], lingua=(0.125, 0.026, 0.034), ang=30, bx=0.06)
    mouth((0, 0.178, 0.115), 0.85)
    finish("esquilo", S)


def leopardo():
    """Duda Nevasca: leopardo-das-neves de cara redonda, olhões escuros, pelo creme acinzentado com pintas pretas e bochecha fofa."""
    sk, wh, pt = mat("pele", (0.68, 0.64, 0.58)), mat("focinho", (0.99, 0.98, 0.95)), mat("pinta", (0.13, 0.12, 0.14))
    bk, rosa, ci = mat("preto", BLACK), mat("nariz_rosa", (0.86, 0.48, 0.5)), mat("pele2", (0.62, 0.6, 0.6))
    c = blob("c", sk, [((0, -0.01, 0.235), (0.2, 0.17, 0.172)), ((0, 0.01, 0.12), (0.155, 0.128, 0.085)), ((0, 0.13, 0.19), (0.036, 0.045, 0.05))]
             + two_l(lambda s: [((0.105 * s, 0.05, 0.14), (0.09, 0.08, 0.075)), ((0.04 * s, 0.14, 0.128), (0.05, 0.048, 0.04))]
                     + chain([(0.15 * s, 0.0, 0.13), (0.222 * s, -0.005, 0.1)], [0.05, 0.01], 6) + chain([(0.16 * s, 0.0, 0.17), (0.236 * s, -0.01, 0.158)], [0.045, 0.01], 6)), voxel=0.007, it=6, keep=0.8)
    pintar(c, wh, uniao(elipse(0, 0.118, 0.1, 0.062), elipse(0, 0.07, 0.11, 0.05), *[elipse(0.088 * s, 0.322, 0.036, 0.022, -14 * s) for s in (-1, 1)]))
    # pintas: fileiras na testa, soltas na bochecha e rosetas (anel) atrás
    P = [elipse(x, z, rx, rz, a) for x, z, rx, rz, a in ((0, 0.352, 0.007, 0.02, 0), (0.026, 0.362, 0.0075, 0.018, -14), (-0.026, 0.362, 0.0075, 0.018, 14), (0.055, 0.375, 0.009, 0.014, -30), (-0.055, 0.375, 0.009, 0.014, 30),
                                                      (0.012, 0.392, 0.009, 0.011, 0), (-0.016, 0.394, 0.009, 0.011, 0), (0.16, 0.215, 0.012, 0.008, 10), (-0.16, 0.215, 0.012, 0.008, -10), (0.172, 0.18, 0.011, 0.0075, 5), (-0.172, 0.18, 0.011, 0.0075, -5),
                                                      (0.15, 0.142, 0.011, 0.008, -10), (-0.15, 0.142, 0.011, 0.008, 10), (0.128, 0.105, 0.01, 0.008, -20), (-0.128, 0.105, 0.01, 0.008, 20), (0.165, 0.262, 0.009, 0.013, 0), (-0.165, 0.262, 0.009, 0.013, 0))]
    P += [elipse(x * s, z, 0.0032, 0.0032) for s in (-1, 1) for x, z in ((0.05, 0.142), (0.066, 0.134), (0.056, 0.126), (0.074, 0.146))]   # pontinhos do bigode
    ros = [Vector(q) for q in ((0.09, -0.09, 0.36), (-0.09, -0.09, 0.36), (0, -0.12, 0.375), (0.15, -0.09, 0.28), (-0.15, -0.09, 0.28), (0.055, -0.165, 0.3), (-0.055, -0.165, 0.3), (0.11, -0.145, 0.21), (-0.11, -0.145, 0.21), (0, -0.18, 0.22),
                               (0.05, -0.15, 0.14), (-0.05, -0.15, 0.14), (0.045, -0.03, 0.4), (-0.045, -0.03, 0.4), (0.115, -0.02, 0.37), (-0.115, -0.02, 0.37), (0.19, -0.03, 0.22), (-0.19, -0.03, 0.22))]

    def rosetas(v):
        if v.y > 0.03:
            return -1.0
        i, d = min(enumerate((v - q).length for q in ros), key=lambda t: t[1])
        a = math.atan2(v.z - ros[i].z, v.x - ros[i].x + v.y - ros[i].y)
        r = 0.026 + 0.003 * math.sin(3 * a + i)
        return min(r - d, d - r * 0.5, 0.014 * (math.cos(2 * a + i * 1.7) + 0.82)) * 40    # anel falhado
    pintar(c, pt, uniao(*P))
    pintar(c, pt, rosetas)
    S = [c, blob("n", rosa, [((0.013 * s, 0.187, 0.172), (0.018, 0.013, 0.011)) for s in (-1, 1)] + [((0, 0.189, 0.163), (0.012, 0.011, 0.011))], voxel=0.0035, it=2)]
    S.append(riso(tube(bk, [(-0.058, 0.17, 0.116), (-0.03, 0.186, 0.102), (0, 0.189, 0.124), (0.03, 0.186, 0.102), (0.058, 0.17, 0.116)], 0.0038)))
    S.append(riso(tube(bk, [(0, 0.191, 0.156), (0, 0.189, 0.124)], 0.003)))
    for s in (-1, 1):
        o = blob("o", sk, [((0.135 * s, -0.03, 0.375), (0.058, 0.028, 0.05)), ((0.14 * s, -0.03, 0.395), (0.045, 0.024, 0.04))], voxel=0.0065, it=4, keep=0.7)   # orelhinha redonda
        pintar(o, pt, lambda v, s=s: min(1 - math.hypot((v.x - 0.138 * s) / 0.045, (v.z - 0.392) / 0.034), (-0.036 - v.y) * 60))
        fofo = blob("i", wh, [((0.136 * s, -0.006, 0.38), (0.036, 0.012, 0.032))] + chain([(0.112 * s, 0.004, 0.36), (0.128 * s, 0.012, 0.395)], [0.012, 0.004], 5) + chain([(0.13 * s, 0.006, 0.36), (0.146 * s, 0.013, 0.392)], [0.012, 0.004], 5), voxel=0.005, it=2)
        ear(s, [o, fofo], (0.13 * s, -0.03, 0.35))
        S.append(ball(bk, (0.081 * s, 0.104, 0.228), (0.076, 0.05, 0.079), (0, 0, -16 * s), seg=26))   # contorno escuro do olho
        eye(s, (0.08 * s, 0.117, 0.228), 0.066, iris=mat("iris", (0.22, 0.14, 0.09)), sc=(1.02, 0.74, 1.06), pupil=0.66, ir=0.93)
        S.append(tube(bk, [(0.036 * s, 0.163, 0.196), (0.03 * s, 0.176, 0.178), (0.034 * s, 0.183, 0.16)], 0.0036))   # risco do canto do olho
        brow(s, (0.082 * s, 0.144, 0.325), 0.03, 0.011, pt, 8)
    S.append(blob("top", sk, sum([chain([(x, 0.02, 0.395), (x * 1.6, 0.045, 0.425), (x * 2.4, 0.066, 0.43)], [0.026, 0.017, 0.004], 5) for x in (-0.022, 0.0, 0.022)], []), voxel=0.006, it=2))
    S = mandibula(S, 0.065, 0.104, 0.011, 0.058, corta=S[:1], lingua=(0.135, 0.028, 0.034), ang=30, bx=0.072)
    mouth((0, 0.18, 0.1), 0.9)
    finish("leopardo", S)


def rato():
    """Tião Gambiarra: rato de esgoto eletricista. Focinho em cone, olho preto de conta, orelha fina com um rasgo e lanterna na testa."""
    sk, cl, dk = mat("pele", (0.47, 0.42, 0.42)), mat("focinho", (0.85, 0.79, 0.76)), mat("pele2", (0.33, 0.29, 0.31))
    bk, rs = mat("preto", BLACK), mat("rosa", (0.93, 0.62, 0.62))
    c = blob("c", sk, [((0, -0.015, 0.225), (0.158, 0.155, 0.158)), ((0, 0.0, 0.125), (0.135, 0.12, 0.085))]
             + chain([(0, 0.07, 0.178), (0, 0.16, 0.158), (0, 0.235, 0.148), (0, 0.272, 0.148)], [(0.105, 0.08, 0.088), (0.068, 0.058, 0.056), (0.039, 0.036, 0.034), (0.022, 0.02, 0.02)], 8)
             + two_l(lambda s: [((0.098 * s, 0.035, 0.135), (0.072, 0.075, 0.062)), ((0.027 * s, 0.205, 0.136), (0.03, 0.042, 0.026))]
                     + chain([(0.13 * s, 0.0, 0.15), (0.2 * s, -0.02, 0.125)], [0.05, 0.009], 6)), voxel=0.0068, it=5, keep=0.75)
    pintar(c, cl, lambda v: min(0.142 + max(0.0, v.y - 0.1) * 0.03 - v.z, (v.y - 0.02) * 1.5, 0.115 - abs(v.x)) if v.y > 0.02 else -1)   # beiço, queixo e papo claros
    pintar(c, dk, lambda v: min(0.03 - abs(v.x) + max(0.0, v.z - 0.25) * 0.12, v.z - 0.215) if v.y > -0.12 else -1)   # risca escura da testa ao focinho
    S = [c, blob("n", mat("nariz", (0.95, 0.5, 0.54)), [((0.0115 * s, 0.289, 0.158), (0.0165, 0.013, 0.014)) for s in (-1, 1)] + [((0, 0.292, 0.15), (0.0125, 0.012, 0.012))], voxel=0.0035, it=2)]
    S += [ball(bk, (0.0135 * s, 0.301, 0.155), (0.0045, 0.003, 0.0035), (0, 0, -25 * s), seg=10) for s in (-1, 1)]
    S += [tooth(mat("dente", (1.0, 0.9, 0.68)), (0.0092 * s, 0.262, 0.103), 0.0165, 0.036, 0.009, (6, 0, -2 * s)) for s in (-1, 1)]   # os dois dentões amarelados
    for s in (-1, 1):
        # orelha grande, redonda e fina como folha
        o = blob("o", sk, [((0.158 * s, -0.045, 0.385), (0.078, 0.017, 0.084), (0, 14 * s, 14 * s)), ((0.118 * s, -0.035, 0.325), (0.04, 0.022, 0.04))], voxel=0.006, it=3, keep=0.75)
        if s > 0:   # rasgo antigo na beirada
            for v in o.data.vertices:
                d = Vector((v.co.x - 0.222, 0, v.co.z - 0.43)).length
                if d < 0.03:
                    v.co += Vector((v.co.x - 0.222, 0, v.co.z - 0.43)).normalized() * (0.03 - d) if v.co.x < 0.222 else Vector((-0.03, 0, -0.012))
        pintar(o, rs, lambda v, s=s: 1 - math.hypot((v.x - 0.157 * s) / 0.06, (v.z - 0.384) / 0.066) if v.y > -0.047 + (v.x * s - 0.158) * -0.25 else -1)
        ear(s, [o], (0.112 * s, -0.035, 0.31))
        eye(s, (0.076 * s, 0.102, 0.246), 0.052, iris=mat("iris", (0.2, 0.1, 0.07)), sc=(1, 0.8, 1.14), lid=sk, lid_c=0.16, pupil=0.62, ir=0.84, look=(-0.08 * s, -0.04))
        brow(s, (0.08 * s, 0.13, 0.332 if s > 0 else 0.32), 0.032, 0.0135, dk, 12 if s > 0 else -4)
    # lanterna de cabeça: elástico em volta do crânio e farol na frente
    el, pr = mat("elastico", (0.98, 0.52, 0.08)), mat("lant_preto", (0.13, 0.13, 0.16))
    t = arvore(c)
    H, volta_ = [], []
    for k in range(37):
        a = math.tau * k / 36
        g = Vector((math.sin(a), math.cos(a), 0))
        o_ = Vector((0, -0.015, 0.337 - 0.02 * max(0.0, -g.y)))
        q = t.ray_cast(o_ + g * 0.4, -g)[0] or (o_ + g * 0.12)
        volta_.append(q + g * 0.002)
    for dz in (-0.0085, 0.0, 0.0085):
        H.append(tube(el, [tuple(q + Vector((0, 0, dz))) for q in volta_], 0.0058))
    f = volta_[0]
    H += [lathe(pr, [(0, -0.012), (0.034, -0.012), (0.036, 0.0), (0.033, 0.022), (0.029, 0.026), (0.027, 0.022), (0, 0.022)], tuple(f + Vector((0, 0.004, 0.002))), (-78, 0, 0)),
          ball(mat("lampada", (1.0, 0.95, 0.62)), tuple(f + Vector((0, 0.028, 0.007))), (0.026, 0.009, 0.026)),
          tooth(pr, tuple(volta_[18] + Vector((0, -0.006, 0))), 0.05, 0.03, 0.022)]
    join("Chapeu", H, (0, 0, 0.34))
    S = mandibula(S, 0.085, 0.122, 0.018, 0.05, corta=S[:1], lingua=(0.17, 0.02, 0.05), ang=30)
    mouth((0, 0.26, 0.118), 0.9)
    finish("rato", S)


def pantera():
    """Rosa Choque: pantera cor-de-rosa lutadora, com cara de quem não está nem aí (29/12): cabeça baixa e comprida, focinho grosso com duas bochechas
    brancas, narigão, pálpebra pesada em olho alto, orelhinha redonda bem de lado. As manchas "fantasma" são as que a pantera de verdade tem por baixo da cor."""
    sk, cl, mc = mat("pele", (0.95, 0.42, 0.64)), mat("focinho", (1.0, 0.9, 0.93)), mat("mancha", (0.86, 0.3, 0.54))
    bk, nz, dk = mat("preto", BLACK), mat("nariz", (0.72, 0.06, 0.3)), mat("pele2", (0.62, 0.14, 0.38))
    c = blob("c", sk, [((0, -0.03, 0.27), (0.15, 0.145, 0.128)), ((0, -0.015, 0.175), (0.138, 0.12, 0.085)), ((0, -0.01, 0.1), (0.085, 0.08, 0.06))]
             + chain([(0, 0.06, 0.262), (0, 0.15, 0.242), (0, 0.232, 0.212)], [(0.082, 0.06, 0.06), (0.066, 0.05, 0.047), (0.05, 0.04, 0.036)], 7)
             + two_l(lambda s: [((0.054 * s, 0.205, 0.165), (0.066, 0.068, 0.054)), ((0.05 * s, 0.135, 0.165), (0.066, 0.07, 0.056)), ((0.066 * s, 0.1, 0.265), (0.062, 0.06, 0.062)), ((0.0, 0.172, 0.1), (0.052, 0.07, 0.035)), ((0.06 * s, 0.098, 0.338), (0.064, 0.056, 0.028)), ((0.03 * s, 0.12, 0.3), (0.028, 0.05, 0.04)), ((0.0, 0.09, 0.115), (0.062, 0.075, 0.04)), ((0.098 * s, 0.045, 0.17), (0.05, 0.075, 0.062))]),
             voxel=0.007, it=5, keep=0.8)
    ros = [Vector(q) for q in ((0.1, -0.08, 0.36), (-0.1, -0.08, 0.36), (0, -0.11, 0.385), (0.14, -0.085, 0.27), (-0.14, -0.085, 0.27), (0.06, -0.165, 0.31), (-0.06, -0.165, 0.31), (0.115, -0.13, 0.2), (-0.115, -0.13, 0.2),
                               (0, -0.17, 0.23), (0.05, -0.02, 0.4), (-0.05, -0.02, 0.4), (0.14, -0.02, 0.19), (-0.14, -0.02, 0.19))]

    def rosetas(v):
        if v.y > 0.02:
            return -1.0
        i, d = min(enumerate((v - q).length for q in ros), key=lambda t: t[1])
        a = math.atan2(v.z - ros[i].z, v.x - ros[i].x + v.y - ros[i].y)
        r = 0.028 + 0.003 * math.sin(3 * a + i)
        return min(r - d, d - r * 0.5, 0.014 * (math.cos(2 * a + i * 1.7) + 0.82)) * 40
    pintar(c, mc, rosetas)
    # as duas bochechas e o queixo brancos, numa curva só
    pintar(c, cl, lambda v: min(max(1 - math.hypot((abs(v.x) - 0.056) / 0.07, (v.z - 0.158) / 0.056), 1 - math.hypot(v.x / 0.062, (v.z - 0.092) / 0.05)), (v.y - 0.148 + 0.25 * max(0.0, 0.125 - v.z)) * 12))
    pintar(c, dk, lambda v: max(1 - math.hypot(abs(v.x) - x, v.z - z) / 0.0036 for x, z in ((0.062, 0.172), (0.078, 0.166), (0.068, 0.154), (0.086, 0.176))) if v.y > 0.16 else -1.0)
    S = [c, blob("n", nz, [((0.026 * s, 0.268, 0.224), (0.026, 0.022, 0.017)) for s in (-1, 1)] + [((0, 0.274, 0.206), (0.021, 0.021, 0.017)), ((0, 0.273, 0.188), (0.0095, 0.014, 0.012))], voxel=0.0045, it=3)]
    S.append(traco_corte(dk, [c], (-0.088, 0.088), 0.114, r=0.0046, curva=[(0, 0.014), (0.055, 0.0), (0.1, 0.02)]))
    S.append(risco_nariz(dk, [c], 0.178, 0.137))
    for s in (-1, 1):
        o = blob("o", sk, [((0.15 * s, -0.05, 0.345), (0.05, 0.026, 0.049)), ((0.125 * s, -0.045, 0.318), (0.034, 0.024, 0.034))], voxel=0.0062, it=4, keep=0.8)
        pintar(o, mc, lambda v, s=s: (-0.062 - v.y) * 60)
        mi = blob("i", cl, [((0.153 * s, -0.028, 0.347), (0.031, 0.011, 0.031))], voxel=0.005, it=2)
        ear(s, [o, mi], (0.125 * s, -0.045, 0.32))
        eye(s, (0.061 * s, 0.128, 0.297), 0.052, iris=mat("iris", (0.1, 0.72, 0.6)), sc=(1.08, 0.74, 0.98), lid=sk, lid_c=0.38, pupil=0.42, ir=0.7, gordo=1.04)   # fundo na cara, embaixo do osso da testa
        brow(s, (0.064 * s, 0.158, 0.35), 0.038, 0.0165, bk, -15)
    S = mandibula(S, 0.118, 0.114, 0.012, 0.06, yf=0.255, corta=S[:1], lingua=(0.19, 0.034, 0.042), ang=30, bx=0.088, curva=[(0, 0.014), (0.055, 0.0), (0.1, 0.02)])
    mouth((0, 0.25, 0.108), 1.0)
    finish("pantera", S)


ALL = [rato, pantera, esquilo, leopardo, coelho, pato, tartaruga, guaxinim, coruja, buldogue, gata, ziriguidum, loba, loba_dupla, jonento, jubisco, coaxo, porco, galinha, jacare, capivara, caramelo, burro, cavalo, preguica, tucano, ovelha, chihuahua, macaco, bruna, maca, maca_dealer]
if __name__ == "__main__":
    only = sys.argv[sys.argv.index("--") + 1].split(",") if "--" in sys.argv else []
    for f in ALL:
        if only and f.__name__ not in only:
            continue
        clear()
        f()
