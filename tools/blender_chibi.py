"""Corpo inteiro numa malha só (tronco, braços, mãos, pernas e pés fundidos e lisos), com ossos para dobrar macio.
Uso: "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_chibi.py [-- pig,cat...]
Saída: poker/assets/models/chibi_<espécie>.glb. O toon.gd move os ossos (quadril, peito, braco_E/D, ante_E/D, mao_E/D, coxa_E/D,
canela_E/D, pe_E/D) e pinta os materiais: pele, camisa, barriga, gola, manga, braco, calca, perna, sapato, sola (cor_* = cor fixa).
Medidas do boneco em pé: metros, Z para cima, frente = +Y, origem no quadril (igual ao nó "body").
"""
import math
import os
import sys
import bmesh
import bpy
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_cabecas as C
from blender_cabecas import mat, pintar, clear
from blender_corpos import lerp_tab

GREY = (0.7, 0.7, 0.7)
CASCO, GARRA, PE = (0.2, 0.15, 0.14), (0.93, 0.88, 0.74), (1.0, 0.5, 0.12)
A = math.radians(48)   # braços abertos na pose de descanso (não grudam no tronco)
L1, L2 = 0.133, 0.146  # braço e antebraço

# espécie: [larg, frente, costas (altura → fator), ombro, membro (grossura), mão, pé, calça até (z), barra da camisa (z)]
N, Z = None, (0.0, 0.1, 0.2, 0.3, 0.36)


def tab(*v):
    return list(zip(Z, v))


FORMAS = {
    "human": [tab(1.0, 1.0, 0.94, 0.98, 1.0), tab(1.0, 1.04, 1.0, 0.98, 1.0), tab(1.05, 1.0, 0.95, 1.0, 1.0), 1.0, 1.0, "mao", "sapato"],
    "tortoise": [tab(1.1, 1.2, 1.12, 0.92, 0.9), tab(1.05, 1.22, 1.2, 0.95, 0.95), tab(1.1, 1.1, 1.0, 1.05, 1.0), 0.95, 1.0, "pata", "pata"],
    "raccoon": [tab(1.05, 1.08, 0.98, 0.95, 0.95), tab(1.0, 1.15, 1.08, 0.95, 0.95), tab(1.1, 1.0, 0.95, 1.0, 1.0), 0.98, 1.0, "pata", "pata"],
    "owl": [tab(1.1, 1.28, 1.24, 1.05, 0.95), tab(1.05, 1.3, 1.34, 1.1, 0.95), tab(1.15, 1.15, 1.05, 1.0, 1.0), 1.02, 0.95, "pena", "ave"],
    "bulldog": [tab(0.98, 1.02, 1.08, 1.28, 1.2), tab(1.0, 1.08, 1.16, 1.3, 1.1), tab(1.0, 1.0, 1.05, 1.2, 1.1), 1.2, 1.25, "pata", "sapato"],
    "cat": [tab(1.04, 1.0, 0.8, 0.86, 0.9), tab(1.0, 1.0, 0.88, 0.98, 0.95), tab(1.15, 1.08, 0.82, 0.92, 0.95), 0.92, 0.88, "pata", "pata"],
    "lion": [tab(0.95, 0.98, 1.05, 1.24, 1.15), tab(1.0, 1.0, 1.08, 1.28, 1.1), tab(1.0, 0.98, 1.02, 1.15, 1.1), 1.16, 1.18, "pata", "pata"],
    "hippo": [tab(1.2, 1.55, 1.62, 1.32, 1.1), tab(1.15, 1.8, 1.95, 1.5, 1.1), tab(1.3, 1.35, 1.25, 1.1, 1.0), 1.34, 1.42, "pata", "pata"],
    "critter": [tab(0.98, 0.96, 0.84, 0.92, 0.95), tab(1.0, 1.0, 0.92, 1.0, 0.95), tab(1.1, 1.0, 0.86, 0.95, 1.0), 0.95, 0.9, "pata", "pata"],
    "frog": [tab(1.12, 1.24, 1.12, 0.94, 0.9), tab(1.05, 1.3, 1.24, 0.98, 0.95), tab(1.1, 1.05, 0.95, 0.95, 1.0), 0.95, 0.86, "ra", "ra"],
    "pig": [tab(1.12, 1.36, 1.38, 1.14, 1.0), tab(1.1, 1.5, 1.6, 1.25, 1.0), tab(1.2, 1.18, 1.1, 1.05, 1.0), 1.14, 1.14, "casco", "casco"],
    "chicken": [tab(1.14, 1.32, 1.18, 0.94, 0.88), tab(1.05, 1.25, 1.35, 1.12, 0.95), tab(1.3, 1.35, 1.05, 0.95, 0.95), 0.95, 0.92, "pena", "ave"],
    "gator": [tab(1.0, 1.04, 1.08, 1.22, 1.15), tab(1.0, 1.12, 1.14, 1.2, 1.05), tab(1.15, 1.08, 1.05, 1.15, 1.1), 1.14, 1.16, "escama", "garra"],
    "capybara": [tab(1.14, 1.32, 1.3, 1.14, 1.05), tab(1.1, 1.38, 1.42, 1.18, 1.0), tab(1.2, 1.2, 1.12, 1.08, 1.0), 1.1, 1.14, "pata", "pata"],
    "dog": [tab(1.02, 1.04, 0.96, 1.0, 1.0), tab(1.0, 1.08, 1.02, 1.05, 1.0), tab(1.05, 1.0, 0.95, 1.0, 1.0), 1.0, 1.02, "pata", "pata"],
    "donkey": [tab(1.0, 1.02, 0.94, 0.9, 0.9), tab(1.0, 1.16, 1.12, 0.92, 0.92), tab(1.05, 1.0, 0.95, 1.0, 1.0), 0.94, 0.9, "casco", "casco"],
    "sloth": [tab(1.1, 1.2, 1.1, 0.95, 0.9), tab(1.05, 1.28, 1.2, 0.92, 0.9), tab(1.1, 1.05, 1.05, 1.1, 1.05), 0.96, 1.0, "garra", "garra"],
    "toucan": [tab(1.05, 1.1, 1.02, 0.98, 0.92), tab(1.0, 1.1, 1.15, 1.12, 0.95), tab(1.15, 1.1, 0.95, 0.95, 1.0), 0.96, 0.92, "pena", "ave"],
}
BASE = [(0.0, 0.1), (0.05, 0.128), (0.1, 0.139), (0.16, 0.138), (0.22, 0.129), (0.28, 0.114), (0.32, 0.092), (0.352, 0.066), (0.39, 0.052)]


def frame(origin, down, front=(0, 1, 0)):
    """Matriz com -Z local apontando para "down" e +Y local para a frente."""
    d, f = Vector(down).normalized(), Vector(front)
    f = (f - d * f.dot(d)).normalized()
    x = f.cross(-d)
    return Matrix(((x.x, f.x, -d.x, origin[0]), (x.y, f.y, -d.y, origin[1]), (x.z, f.z, -d.z, origin[2]), (0, 0, 0, 1)))


def fundir(name, m, parts, voxel, it, keep):
    """parts: [(matriz, centro, raio)] → uma superfície só."""
    bm = bmesh.new()
    for mx, c, r in parts:
        r = (r,) * 3 if isinstance(r, (int, float)) else r
        bmesh.ops.create_uvsphere(bm, u_segments=18, v_segments=10, radius=1, matrix=mx @ Matrix.Translation(c) @ Matrix.Diagonal((*r, 1)))
    o = C.link(name, bm, m)
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    o.data.remesh_voxel_size = voxel
    bpy.ops.object.voxel_remesh()
    for kind, kv in (("SMOOTH", {"factor": 0.55, "iterations": it}), ("DECIMATE", {"ratio": keep})):
        md = o.modifiers.new("m", kind)
        for k, v in kv.items():
            setattr(md, k, v)
        bpy.ops.object.modifier_apply(modifier="m")
    for p in o.data.polygons:
        p.use_smooth = True
    o.select_set(False)
    return o


def ch(pts, rad, n=7):
    return C.chain(pts, rad, n)


def mao(kind, g):
    """[(centro, raio)] da mão no espaço do pulso (dedos em -Z, polegar em +Y) e peças extras (garras, cascos)."""
    e, x = [], []
    p = [((0, 0, 0.0), 0.034), ((0, 0, -0.034), (0.037, 0.045, 0.043)), ((0, 0, -0.06), (0.033, 0.045, 0.034))]
    pol = ch([(0, 0.035, -0.03), (0, 0.062, -0.056), (0, 0.068, -0.074)], [0.021, 0.019, 0.017], 4)
    if kind in ("pata", "mao", "escama"):
        for y, l in ((-0.031, 0.028), (0.0, 0.036), (0.031, 0.031)):
            p += ch([(0, y, -0.072), (0, y * 1.12, -0.08 - l)], [0.0205, 0.019], 4)
            if kind == "escama":
                x.append(("cor_garra", GARRA, ch([(0, y * 1.12, -0.096 - l), (0, y * 1.2 + 0.008, -0.124 - l)], [0.0105, 0.003], 6)))
        p += pol
    elif kind == "garra":
        for y in (-0.028, 0.0, 0.028):
            p += ch([(0, y, -0.072), (0, y * 1.1, -0.1)], [0.0195, 0.0175], 4)
            x.append(("cor_garra", GARRA, ch([(0, y * 1.1, -0.104), (0, y * 1.15 + 0.008, -0.155), (0, y * 1.1 + 0.032, -0.185)], [0.0115, 0.0085, 0.003], 7)))
    elif kind == "casco":
        for y in (-0.022, 0.022):
            x.append(("cor_casco", CASCO, ch([(0, y, -0.076), (0, y * 1.1, -0.112)], [(0.031, 0.021, 0.022), (0.035, 0.022, 0.012)], 5)))
    elif kind == "pena":
        for y, l in ((-0.036, 0.062), (-0.004, 0.084), (0.027, 0.064)):
            p += ch([(0, y * 0.7, -0.055), (0, y * 1.25, -0.072 - l)], [(0.017, 0.024, 0.03), (0.011, 0.018, 0.024)], 6)
        p += pol
    elif kind == "ra":
        for y in (-0.056, 0.0, 0.056):
            p += ch([(0, y * 0.4, -0.05), (0, y, -0.115)], [0.0145, 0.0125], 6) + [((0, y * 1.03, -0.12), 0.021)]
        p += ch([(0, 0.03, -0.03), (0, 0.078, -0.05)], [0.0145, 0.02], 5)
    return [(c, r if isinstance(r, tuple) else r) for c, r in p], x


def pe(kind):
    """Pé no espaço do tornozelo; a sola fica em z = -0,075."""
    x = []
    if kind == "sapato":
        return [((0, 0.0, -0.01), (0.055, 0.056, 0.05)), ((0, 0.03, -0.036), (0.062, 0.088, 0.044)), ((0, 0.075, -0.04), (0.058, 0.055, 0.038))], x
    if kind in ("pata", "garra"):
        p = [((0, 0, -0.005), (0.053, 0.053, 0.05)), ((0, 0.03, -0.036), (0.064, 0.085, 0.043))]
        for k in (-0.042, 0.0, 0.042):
            y = 0.1 + (0.012 if k == 0 else 0)
            p.append(((k, y, -0.047), (0.027, 0.032, 0.027)))
            if kind == "garra":
                x.append(("cor_garra", GARRA, ch([(k, y + 0.024, -0.045), (k * 1.05, y + 0.064, -0.065)], [0.0125, 0.003], 7)))
        return p, x
    if kind == "casco":
        for k in (-0.03, 0.03):
            x.append(("cor_casco", CASCO, ch([(k * 0.85, 0.02, -0.04), (k, 0.055, -0.056)], [(0.031, 0.05, 0.022), (0.032, 0.053, 0.024)], 5)))
        return [((0, 0, -0.005), (0.054, 0.054, 0.05)), ((0, 0.018, -0.024), (0.056, 0.064, 0.03))], x
    if kind == "ave":
        q = [((0, 0, 0), 0.024), ((0, 0.01, -0.048), (0.033, 0.037, 0.026))]
        for k in (-0.064, 0.0, 0.064):
            q += ch([(0, 0.02, -0.053), (k, 0.13 - abs(k) * 0.25, -0.06)], [0.022, 0.0175], 7)
        return q + ch([(0, 0, -0.053), (0, -0.062, -0.062)], [0.021, 0.014], 5), x
    q = [((0, 0, 0), 0.044), ((0, 0.03, -0.05), (0.05, 0.065, 0.024))]   # rã
    for k in (-0.077, 0.0, 0.077):
        q += ch([(k * 0.3, 0.03, -0.056), (k, 0.15 - abs(k) * 0.3, -0.062)], [0.018, 0.0145], 7) + [((k, 0.155 - abs(k) * 0.3, -0.06), 0.022)]
    return q + [((0, 0.085, -0.066), (0.05, 0.05, 0.008))], x


def seg(p, a, b):
    d = b - a
    t = max(0.0, min(1.0, (p - a).dot(d) / d.dot(d)))
    return (p - (a + d * t)).length, (p - a).dot(d) / d.length


def corpo(nome):
    clear()
    larg, frente, tras, omb, fat, mk, pk = FORMAS[nome]
    ave = pk == "ave"
    I = Matrix.Identity(4)
    parts = []
    for k in range(49):   # tronco: fatias de bolas do quadril ao pescoço
        z = 0.39 * k / 48
        r = lerp_tab(BASE, z)
        f, b = 0.86 * r * lerp_tab(frente, z), 0.86 * r * lerp_tab(tras, z)
        parts.append((I, (0, (f - b) / 2, z), (r * lerp_tab(larg, z), (f + b) / 2, 0.04 if z < 0.33 else 0.025)))
    J, extras = {}, []
    hipx = 0.085 * (1 + (omb - 1) * 0.75)
    for s, n in ((-1, "E"), (1, "D")):
        om = Vector((0.145 * omb * s, 0, 0.301))
        d = Vector((math.sin(A) * s, 0, -math.cos(A)))
        co, pu = om + d * L1, om + d * (L1 + L2)
        q, kn, to = Vector((hipx * s, 0, 0.056)), Vector((hipx * s + 0.005 * s, 0, -0.104)), Vector((hipx * s + 0.005 * s, 0, -0.264))
        J.update({"braco_" + n: (om, co, 0.05 * fat), "ante_" + n: (co, pu, 0.038 * fat), "mao_" + n: (pu, pu + d * 0.09, 0.036), "coxa_" + n: (q, kn, 0.062 * fat ** 0.7),
                  "canela_" + n: (kn, to, (0.022 if ave else 0.05 * fat ** 0.7)), "pe_" + n: (to, to + Vector((0, 0.05, -0.04)), 0.045)})
        # ombro escorrido do pescoço, braço afinando até o pulso
        parts += [(I, tuple(c), r) for c, r in ch([(0.03 * s, 0, 0.318), tuple(om + Vector((-0.012 * s, 0, 0.004))), tuple(om + d * 0.07), tuple(co), tuple(pu)],
                                                  [0.066 * fat ** 0.5, 0.053 * fat, 0.047 * fat, 0.0405 * fat, 0.036 * fat], 8)]
        mx = frame(pu, d) @ Matrix.Diagonal((1.06 * fat ** 0.5, 1.06 * fat ** 0.5, 1.06 * fat ** 0.35, 1))
        mp, mxt = mao(mk, fat)
        parts += [(mx, c, r) for c, r in mp]
        extras += [("mao_" + n, m, cor, mx, ps) for m, cor, ps in mxt]
        cx = fat ** 0.7
        if ave:
            parts += [(I, tuple(c), r) for c, r in ch([tuple(q), tuple(q.lerp(kn, 0.7)), tuple(kn + Vector((0, 0, -0.01))), tuple(kn + Vector((0, 0, -0.045))), tuple(to)], [0.07 * cx, 0.066 * cx, 0.05 * cx, 0.021, 0.02], 8)]
        else:
            parts += [(I, tuple(c), r) for c, r in ch([tuple(q), tuple(kn), tuple(to + Vector((0, 0, 0.01)))], [0.071 * cx, 0.0585 * cx, 0.0515 * cx], 9)]
        g = 1.1 * fat ** 0.3
        mf = Matrix.Translation(to) @ Matrix.Rotation(-0.12 * s, 4, "Z") @ Matrix.Diagonal((g, g, 1, 1))
        pp, pxt = pe(pk)
        parts += [(mf, c, r) for c, r in pp]
        extras += [("pe_" + n, m, cor, mf, ps) for m, cor, ps in pxt]
    o = fundir("Corpo", mat("pele", GREY), parts, 0.0075, 7, 0.24)
    chao = -0.264 - 0.075
    for v in o.data.vertices:
        v.co.z = max(v.co.z, chao)

    def dtorso(p):
        z = max(0.0, min(0.39, p.z))
        r = lerp_tab(BASE, z)
        return math.hypot(p.x / lerp_tab(larg, z), p.y / (0.86 * lerp_tab(frente if p.y > 0 else tras, z)), max(0, p.z - 0.39, -p.z)) - r

    def dbraco(p):
        n = "E" if p.x < 0 else "D"
        a, b, r = J["braco_" + n]
        c = J["ante_" + n][1]
        return seg(p, a, c)[0] - 0.045 * fat

    def desce(p):   # quanto desceu no braço, a partir do ombro
        a, b, r = J["braco_" + ("E" if p.x < 0 else "D")]
        return (p - a).dot((b - a).normalized())
    # --- pintura (contornos lisos)
    bar = 0.118 if nome == "hippo" else 0.082
    fimcalca = -0.085 if ave else (-0.232 if pk != "sapato" else -0.24)
    decote = lambda p: max(0.352 - p.z, math.hypot(p.x, p.y) - 0.078)   # a camisa fecha em volta do pescoço, não por altura
    naobraco = lambda p: dbraco(p) - dtorso(p) + 0.012
    P = {"calca": lambda p: min(0.086 - p.z, p.z + 0.02) if abs(p.x) < 0.3 else -1,
         "perna": lambda p: min(-0.02 - p.z, p.z - fimcalca),
         "camisa": lambda p: min(p.z - bar - 0.006 * math.sin(p.x * 14), decote(p), max(naobraco(p), 0.03 - desce(p) if p.z > 0.2 else -1)),
         "manga": lambda p: min(0.098 - desce(p), dtorso(p) - dbraco(p) - 0.0119, desce(p) + 0.05) if p.z > 0.1 else -1,
         "braco": lambda p: min(desce(p) - 0.098, L1 + L2 + 0.004 - desce(p), dtorso(p) - dbraco(p)) if p.z > -0.1 else -1}
    for m, f in P.items():
        pintar(o, mat(m, GREY), f)
    pintar(o, mat("gola", GREY), lambda p: 0.007 - abs(decote(p)) if p.z > 0.325 else -1)
    pintar(o, mat("barriga", GREY), lambda p: 1 - math.hypot(p.x / (0.092 * lerp_tab(larg, 0.18)), (p.z - 0.195) / 0.108) if p.y > 0.02 and dtorso(p) < 0.02 and p.z > bar + 0.004 else -1)
    if pk == "sapato":
        pintar(o, mat("sapato", GREY), lambda p: fimcalca - p.z)
        pintar(o, mat("sola", GREY), lambda p: chao + 0.016 - p.z)
    if ave:
        pintar(o, mat("cor_pe", PE), lambda p: fimcalca - p.z)
    if nome == "frog":   # mãos e pés laranja, como luvas da natureza
        pintar(o, mat("cor_ra", (1.0, 0.45, 0.1)), lambda p: max(-0.236 - p.z, min(desce(p) - (L1 + L2 - 0.012), dtorso(p) - dbraco(p)) if p.z > -0.16 and abs(p.x) > 0.2 else -1))
    # --- tecido com espessura: camisa, manga, calça e gola saltam um pouco da pele
    grosso = {"camisa": 0.0055, "barriga": 0.0055, "manga": 0.0085, "calca": 0.003, "perna": 0.005, "gola": 0.0095, "sapato": 0.004, "sola": 0.007}
    names = [m.name for m in o.data.materials]
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bm.normal_update()
    mv = []
    for v in bm.verts:
        ms = {names[f.material_index] for f in v.link_faces}
        if ms and not (ms & {"pele", "braco"}):
            mv.append((v, v.normal.copy() * min(grosso.get(m, 0) for m in ms)))
    for v, d in mv:
        v.co += d
    # desenho da camisa: UV projetada de frente (0..1 no peito)
    uv = bm.loops.layers.uv.new("UVMap")
    esc = 0.225 * min(1.35, lerp_tab(larg, 0.2))
    for f in bm.faces:
        for l in f.loops:
            c = l.vert.co
            l[uv].uv = (0.5 - c.x / esc, (c.z - 0.21) / 0.225 + 0.5) if c.y > 0.0 else (-3, -3)
    bm.to_mesh(o.data)
    bm.free()
    # --- ossos
    arm = bpy.data.armatures.new("Ossos")
    ao = bpy.data.objects.new("Ossos", arm)
    bpy.context.collection.objects.link(ao)
    bpy.context.view_layer.objects.active = ao
    ao.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    pos = {"quadril": Vector((0, 0, 0)), "barriga": Vector((0, 0, 0.09)), "peito": Vector((0, 0, 0.2))}
    pos.update({k: v[0] for k, v in J.items()})
    mk_esc = 1.06 * fat ** 0.35
    for n in "ED":   # dedos (dobram a mão) e ponta do pé (rola no passo)
        a, b, _r = J["ante_" + n]
        pos["dedos_" + n] = b + (b - a).normalized() * 0.058 * mk_esc
        pos["ponta_" + n] = J["pe_" + n][0] + Vector((0, 0.07, -0.05))
    for k, p in pos.items():
        eb = arm.edit_bones.new(k)
        eb.head, eb.tail = p, p + Vector((0, 0, 0.05))
    bpy.ops.object.mode_set(mode="OBJECT")
    ao.select_set(False)
    gr = {k: o.vertex_groups.new(name=k) for k in pos}
    for v in o.data.vertices:
        p = v.co
        n = "E" if p.x < 0 else "D"
        ds = {k: seg(p, *J[k + n][:2])[0] - J[k + n][2] for k in ("braco_", "ante_", "mao_", "coxa_", "canela_", "pe_")}
        if p.z < -0.24:   # do tornozelo para baixo é pé
            ds["pe_"] = min(ds["pe_"], 0) - 0.02
        db, dp = min(ds["braco_"], ds["ante_"], ds["mao_"]), min(ds["coxa_"], ds["canela_"], ds["pe_"])
        tr = dtorso(p) + (0.012 if p.z < 0.03 else 0)
        dm = min(db, dp, tr)
        wt, wb, wp = math.exp(-(tr - dm) / 0.017), math.exp(-(db - dm) / 0.017), math.exp(-(dp - dm) / 0.017)

        def sobe(x, meio, larg):   # 0 → 1 macio em volta de "meio"
            h = max(0.0, min(1.0, (x - meio) / (2 * larg) + 0.5))
            return h * h * (3 - 2 * h)
        w = {}
        # coluna: quadril → barriga → peito
        h1, h2 = sobe(p.z, 0.075, 0.055), sobe(p.z, 0.19, 0.06)
        w["quadril"], w["barriga"], w["peito"] = wt * (1 - h1), wt * h1 * (1 - h2), wt * h1 * h2
        # braço de mangueira: cada junta dobra numa faixa larga, sem quina
        a, b, _r = J["braco_" + n]
        s_ = (p - a).dot((b - a).normalized())
        e1, e2 = sobe(s_, L1, 0.055), sobe(s_, L1 + L2, 0.026)
        e3 = sobe(s_, L1 + L2 + 0.056 * mk_esc, 0.02) * (1 - sobe(p.y, 0.05 * mk_esc, 0.006))   # polegar não dobra junto
        w["braco_" + n], w["ante_" + n], w["mao_" + n], w["dedos_" + n] = wb * (1 - e1), wb * e1 * (1 - e2), wb * e2 * (1 - e3), wb * e2 * e3
        to = J["pe_" + n][0]
        k1, k2 = sobe(-p.z, -J["canela_" + n][0].z, 0.05), sobe(-p.z, -to.z - 0.012, 0.024)
        k3 = sobe(p.y, 0.072, 0.022)
        w["coxa_" + n], w["canela_" + n], w["pe_" + n], w["ponta_" + n] = wp * (1 - k1), wp * k1 * (1 - k2), wp * k2 * (1 - k3), wp * k2 * k3
        w = dict(sorted(w.items(), key=lambda q: -q[1])[:4])
        tot = sum(w.values())
        for k, x in w.items():
            if x / tot > 0.02:
                gr[k].add([v.index], x / tot, "REPLACE")
    objs = [o]
    for osso, m, cor, mx, ps in extras:
        e = fundir("p", mat(m, cor), [(mx, c, r) for c, r in ps], 0.0045, 1, 0.4)
        frente = {"mao": "dedos", "pe": "ponta"}[osso[:-2]] + osso[-2:]
        gp = e.vertex_groups.new(name=osso if (osso.startswith("pe") and pk == "casco") else frente)
        gp.add(list(range(len(e.data.vertices))), 1.0, "REPLACE")
        if osso.startswith("pe"):
            for v in e.data.vertices:
                v.co.z = max(v.co.z, chao)
        objs.append(e)
    if nome == "hippo":
        yb = max(v.co.y for v in o.data.vertices if abs(v.co.x) < 0.02 and abs(v.co.z - 0.1) < 0.012)
        e = C.ball(mat("cor_umbigo", (0.36, 0.3, 0.46)), (0, yb - 0.003, 0.1), (0.01, 0.006, 0.011), seg=10)
        e.vertex_groups.new(name="quadril").add(list(range(len(e.data.vertices))), 1.0, "REPLACE")
        objs.append(e)
    bpy.ops.object.select_all(action="DESELECT")
    for e in objs:
        e.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.join()
    o.parent = ao
    md = o.modifiers.new("a", "ARMATURE")
    md.object = ao
    path = os.path.join(C.OUT, "chibi_%s.glb" % nome)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_animations=False)
    print("ok", nome, len(o.data.polygons), "faces", os.path.getsize(path) // 1024, "KB")


for n in (sys.argv[-1].split(",") if "--" in sys.argv else FORMAS):
    corpo(n)
