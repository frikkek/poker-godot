"""Chapéus do guarda-roupa. Todos têm a boca em z = 0 com raio de dentro 0,15 e a frente em +Y (vira -Z no Godot):
o roupas.gd mede a cabeça do bicho na altura da boca e estica o chapéu para vestir.

Uso: "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_chapeus.py [-- nome,nome]
Saída: poker/assets/models/chapeu_<nome>.glb
"""
import math
import os
import sys
import bmesh
import bpy
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from blender_cabecas import OUT, ball, blob, chain, clear, join, lathe, link, mat, ring, tube

R = 0.15
OURO, PRETO, BRANCO = (1.0, 0.77, 0.2), (0.07, 0.07, 0.09), (0.97, 0.97, 0.95)


def salva(nome):
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH" and not o.name.startswith("Gira")]
    o = join("Chapeu", objs)
    if len(o.data.polygons) > 9000:   # fios trançados pesam
        d = o.modifiers.new("d", "DECIMATE")
        d.ratio = 9000 / len(o.data.polygons)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "chapeu_%s.glb" % nome), export_format="GLB", export_apply=True, export_yup=True)
    print("ok", nome, sum(len(o.data.polygons) for o in bpy.context.scene.objects if o.type == "MESH"), "faces")


def pol(a, r, z):
    """a em graus, 0 = frente."""
    a = math.radians(a)
    return (math.sin(a) * r, math.cos(a) * r, z)


def aba(m, larg, dobra, grosso=0.007, dentro=R, steps=64):
    """Aba com espessura; dobra(ang, t) = quanto sobe (t: 0 na copa, 1 na borda; ang em graus, 0 = frente)."""
    def w(v):
        r = math.hypot(v.x, v.y)
        t = max(0.0, (r - dentro) / larg)
        return Vector((v.x, v.y, v.z + dobra(math.degrees(math.atan2(v.x, v.y)), t)))
    n = 7
    cima = [(dentro + larg * k / n, grosso / 2 if k < n else grosso * 0.3) for k in range(n + 1)]
    baixo = [(dentro + larg * k / n, -grosso / 2 if k < n else -grosso * 0.3) for k in range(n, -1, -1)]
    return lathe(m, cima + baixo + [cima[0]], warp=w, steps=steps)


def fita(m, prof, warp=None, e=0.0035):
    return lathe(m, [(r + e, z) for r, z in prof], warp=warp, steps=56)


def estrela(m, r, c, normal=(0, 1, 0), e=0.006):
    bm = bmesh.new()
    topo = bm.verts.new((0, e * 1.5, 0))
    an = [bm.verts.new((math.sin(math.pi * q / 5) * (r if q % 2 == 0 else r * 0.45), e * 0.4, math.cos(math.pi * q / 5) * (r if q % 2 == 0 else r * 0.45))) for q in range(10)]
    fu = [bm.verts.new((v.co.x, -e, v.co.z)) for v in an]
    for q in range(10):
        bm.faces.new((topo, an[q], an[(q + 1) % 10]))
        bm.faces.new((an[q], fu[q], fu[(q + 1) % 10], an[(q + 1) % 10]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    n = Vector(normal).normalized()
    x = Vector((n.y, -n.x, 0)).normalized()
    z = x.cross(n)
    bm.transform(Matrix(((x.x, n.x, z.x, c[0]), (x.y, n.y, z.y, c[1]), (x.z, n.z, z.z, c[2]), (0, 0, 0, 1))))
    return link("e", bm, m, False)


def cartola():
    p, f = mat("feltro", PRETO), mat("fita", (0.72, 0.1, 0.15))
    corpo = [(0.152, 0.0), (0.146, 0.03), (0.142, 0.1), (0.147, 0.17), (0.158, 0.222), (0.157, 0.232), (0.15, 0.236), (0.06, 0.234), (0, 0.234)]
    lathe(p, corpo, steps=56)
    fita(f, [(0.1475, 0.004), (0.147, 0.03), (0.1435, 0.06), (0.141, 0.062)])
    aba(p, 0.075, lambda a, t: 0.032 * t * t * abs(math.sin(math.radians(a))) ** 2 - 0.006 * t * abs(math.cos(math.radians(a))) ** 2, 0.009)
    blob("l", f, [(pol(66, 0.153, 0.032), (0.012, 0.02, 0.02))], voxel=0.004, it=1)


def feltro(cor, cor_fita, larg, dobra, alto=0.135, vinco=0.045, bico=0.24, extra=None):
    """Fedora, caubói...: copa com vinco no meio e beliscão na frente."""
    c, f = mat("feltro", cor), mat("fita", cor_fita)

    def copa(v):
        k = max(0.0, min(1.0, (v.z - alto * 0.35) / (alto * 0.65)))
        x, y, z = v
        z -= vinco * k * k * math.exp(-(x / 0.042) ** 2) * (1.0 if abs(y) < 0.1 else 0.55)
        x *= 1 - bico * k * max(0.0, y / R)
        z += 0.02 * k * (y / R) * (1 if y > 0 else 0.6)
        return Vector((x, y * (1 - 0.06 * k), z))
    corpo = [(0.152, 0.0), (0.15, 0.03), (0.146, alto * 0.45), (0.14, alto * 0.7), (0.126, alto * 0.88), (0.1, alto * 0.98), (0.06, alto), (0.025, alto), (0, alto)]
    lathe(c, corpo, warp=copa, steps=64)
    fita(f, [(0.1475, 0.003), (0.1505, 0.008), (0.1488, 0.034), (0.1455, 0.037)], copa)
    aba(c, larg, dobra)
    if extra:
        extra(c, f)


def chapeu():
    feltro((0.33, 0.29, 0.25), (0.1, 0.08, 0.07), 0.078, lambda a, t: 0.02 * t * t * (0.6 + 0.4 * abs(math.sin(math.radians(a)))) - 0.034 * t * t * max(0, math.cos(math.radians(a))) ** 3,
           extra=lambda c, f: blob("p", mat("pena", (0.85, 0.3, 0.15)), chain([pol(74, 0.153, 0.012), pol(84, 0.162, 0.07), pol(98, 0.16, 0.125)], [(0.004, 0.009, 0.01), (0.005, 0.015, 0.02), 0.003], 7), voxel=0.004, it=1))


def cauboi():
    def ex(c, f):
        estrela(mat("ouro", OURO), 0.024, (0, 0.155, 0.024))
    feltro((0.52, 0.32, 0.15), (0.32, 0.17, 0.07), 0.105, lambda a, t: 0.088 * t ** 2.2 * abs(math.sin(math.radians(a))) ** 1.8 - 0.02 * t * t * abs(math.cos(math.radians(a))) ** 3, alto=0.15, vinco=0.05, extra=ex)


def palha():
    c, e, f = mat("palha", (0.94, 0.8, 0.46)), mat("palha_esc", (0.8, 0.62, 0.3)), mat("fita", (0.78, 0.14, 0.12))
    corpo = [(0.152, 0.0), (0.15, 0.06), (0.143, 0.092), (0.12, 0.112), (0.07, 0.12), (0, 0.121)]
    lathe(c, corpo, steps=56)
    dobra = lambda a, t: -0.012 * t + 0.016 * t * t + 0.008 * t * math.sin(math.radians(a * 2 + 20))
    aba(c, 0.115, dobra)
    fita(f, [(0.147, 0.002), (0.1505, 0.008), (0.15, 0.034), (0.146, 0.038)])
    for r in (0.185, 0.21, 0.235, 0.262):   # voltas do trançado
        t = (r - R) / 0.115
        ring_pts = [pol(a, r, dobra(a if a <= 180 else a - 360, t) + 0.0035) for a in range(0, 361, 8)]
        tube(e, ring_pts, 0.0022)
    for r, z in ((0.1495, 0.055), (0.146, 0.08), (0.128, 0.107), (0.09, 0.119), (0.05, 0.122)):
        tube(e, [pol(a, r, z) for a in range(0, 361, 10)], 0.002)
    for k in range(9):   # fiapos soltos na borda
        a = k * 41
        tube(c, [pol(a, 0.26, dobra(a if a <= 180 else a - 360, 1.0)), pol(a + 3, 0.29, dobra(a if a <= 180 else a - 360, 1.0) + 0.012 * (k % 3 - 1))], 0.0014)


def cangaceiro():
    c, e, o = mat("couro", (0.55, 0.33, 0.15)), mat("couro_esc", (0.36, 0.2, 0.09)), mat("ouro", OURO)
    lathe(c, [(0.152, 0.0), (0.148, 0.05), (0.13, 0.088), (0.08, 0.108), (0, 0.112)], steps=48)
    # aba em meia-lua levantada na frente e atrás
    for lado in (1, -1):
        bm = bmesh.new()
        fil = []
        for k in range(33):
            x = (k / 16 - 1)
            a = x * 1.32
            h = 0.128 * max(0.0, 1 - abs(x) ** 2.4) + 0.012
            base = Vector((math.sin(a) * 0.158, math.cos(a) * 0.158 * lado, -0.004))
            fora = Vector((math.sin(a), math.cos(a) * lado, 0))
            fil.append([bm.verts.new(base + fora * q + Vector((0, 0, z * h))) for q, z in ((0, 0), (0.012, 0.35), (0.03, 0.72), (0.046, 1.0), (0.051, 0.99), (0.036, 0.7), (0.019, 0.33), (0.008, -0.03))])
        for a, b in zip(fil, fil[1:]):
            for n in range(8):
                bm.faces.new((a[n], b[n], b[(n + 1) % 8], a[(n + 1) % 8]))
        bm.faces.new(fil[0])
        bm.faces.new(fil[-1][::-1])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        link("p", bm, c)
        tube(e, [tuple(Vector((math.sin(x * 1.32) * (0.158 + 0.048), math.cos(x * 1.32) * (0.158 + 0.048) * lado, 0.128 * max(0.0, 1 - abs(x) ** 2.4) + 0.008))) for x in [k / 14 - 1 for k in range(29)]], 0.0042)
    for x, r in ((-0.6, 0.02), (0, 0.03), (0.6, 0.02)):
        a = x * 1.32 * 0.75
        n = Vector((math.sin(a), math.cos(a), -0.35))
        estrela(o, r, (math.sin(a) * 0.196, math.cos(a) * 0.196, 0.072 if x == 0 else 0.056), n)
    for k in (-0.3, 0.3):
        a = k * 1.32 * 0.75
        ball(o, (math.sin(a) * 0.196, math.cos(a) * 0.196, 0.066), 0.008, seg=10)


def sombrero():
    c, v, b = mat("palha", (0.93, 0.76, 0.38)), mat("verm", (0.85, 0.15, 0.16)), mat("branco", BRANCO)
    g = mat("verde", (0.12, 0.55, 0.3))
    lathe(c, [(0.152, 0.0), (0.142, 0.05), (0.115, 0.12), (0.08, 0.185), (0.05, 0.215), (0.02, 0.225), (0, 0.226)], steps=56)
    dobra = lambda a, t: 0.075 * t ** 2.4
    aba(c, 0.2, dobra, 0.008)
    fita(v, [(0.146, 0.003), (0.148, 0.01), (0.1435, 0.036), (0.139, 0.038)])
    for r, m, e in ((0.225, g, 0.005), (0.262, v, 0.005), (0.3, g, 0.005)):
        tube(m, [pol(a, r, dobra(a, (r - R) / 0.2) + 0.004) for a in range(0, 361, 6)], e)
    for k in range(18):   # zigue-zague bordado e pompons
        a = k * 20
        tube(b, [pol(a, 0.232, dobra(0, 0.41) + 0.005), pol(a + 10, 0.256, dobra(0, 0.53) + 0.005), pol(a + 20, 0.232, dobra(0, 0.41) + 0.005)], 0.0024)
        ball([v, b, g][k % 3], pol(a, 0.352, dobra(0, 1.0) - 0.006), 0.0115, seg=10)
    for z, r in ((0.09, 0.129), (0.15, 0.1005)):
        tube(g if z < 0.1 else v, [pol(a, r + 0.002, z) for a in range(0, 361, 10)], 0.0042)


def bone():
    c, e, b = mat("pano", (0.14, 0.33, 0.82)), mat("pano_esc", (0.09, 0.22, 0.6)), mat("branco", BRANCO)
    corpo = [(0.153, -0.012), (0.156, 0.0), (0.157, 0.03), (0.15, 0.07), (0.131, 0.105), (0.098, 0.13), (0.05, 0.144), (0, 0.147)]
    lathe(c, corpo, steps=56)
    for k in range(6):   # costuras dos gomos
        a = 30 + k * 60
        tube(e, [pol(a, r + 0.0008, z) for r, z in corpo[1:]], 0.0019)
        ball(e, pol(k * 60, 0.128, 0.11), (0.0065, 0.0065, 0.005), seg=10)
    ball(c, (0, 0, 0.148), (0.014, 0.014, 0.008), seg=14)
    fita(e, [(0.1515, -0.013), (0.1535, -0.01), (0.1545, 0.012), (0.152, 0.014)])
    # pala curva
    bm = bmesh.new()
    fil = []
    for k in range(29):
        x = k / 14 - 1
        a = x * 62
        comp = 0.105 * max(0.0, 1 - abs(x) ** 3.2) ** 0.75
        fil.append([bm.verts.new(Vector(pol(a, 0.15, z0)) + Vector((0, 1, 0)) * comp * q + Vector((math.sin(math.radians(a)) * comp * q * 0.3, 0, -0.048 * q * q * (0.35 + abs(x) ** 2) - 0.01 * abs(x)))) for q, z0 in ((0, 0.006), (0.35, 0.0065), (0.7, 0.006), (1.0, 0.003), (1.0, -0.003), (0.7, -0.004), (0.35, -0.0045), (0, -0.005))])
    for a, d in zip(fil, fil[1:]):
        for n in range(8):
            bm.faces.new((a[n], d[n], d[(n + 1) % 8], a[(n + 1) % 8]))
    bm.faces.new(fil[0])
    bm.faces.new(fil[-1][::-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    link("pala", bm, e)
    # espadas brancas na frente
    n = Vector((0, 1, 0.32)).normalized()
    M = Matrix.Translation((0, 0.153, 0.062)) @ Vector((0, 1, 0)).rotation_difference(n).to_matrix().to_4x4()
    for o in [ball(b, (0.0125 * s, 0, -0.005), (0.0145, 0.004, 0.0145), seg=16) for s in (-1, 1)] + [lathe(b, [(0.0255, 0), (0.016, 0.018), (0, 0.037)], (0, 0, -0.002)), lathe(b, [(0.012, 0), (0.003, 0.026)], (0, 0, -0.034))]:
        if len(o.data.vertices) < 200:
            for v in o.data.vertices:
                v.co.y *= 0.14
        o.data.transform(M @ o.matrix_basis)
        o.matrix_basis = Matrix()


def touca():
    v, b, d = mat("la", (0.85, 0.22, 0.2)), mat("la_clara", (0.97, 0.95, 0.9)), mat("la_esc", (0.66, 0.12, 0.13))
    # canelado: a malha ondula em volta
    def onda(v_):
        a = math.atan2(v_.x, v_.y)
        k = 1 + 0.018 * math.cos(a * 30) * max(0.0, 1 - max(0, v_.z - 0.09) / 0.08)
        return Vector((v_.x * k, v_.y * k, v_.z))
    lathe(v, [(0.152, 0.0), (0.16, 0.03), (0.158, 0.07), (0.143, 0.115), (0.11, 0.15), (0.06, 0.172), (0, 0.178)], warp=onda, steps=150)
    def onda2(v_):
        a = math.atan2(v_.x, v_.y)
        k = 1 + 0.022 * math.cos(a * 36)
        return Vector((v_.x * k, v_.y * k, v_.z))
    lathe(b, [(0.15, -0.012), (0.164, -0.014), (0.173, -0.002), (0.174, 0.024), (0.167, 0.04), (0.152, 0.04)], warp=onda2, steps=180)
    blob("pom", b, [((0, 0, 0.2), 0.036)] + [((math.cos(k * 2.4) * 0.028 * math.sin(0.4 + k * 0.17), math.sin(k * 2.4) * 0.028 * math.sin(0.4 + k * 0.17), 0.2 + 0.03 * math.cos(0.4 + k * 0.17)), 0.016) for k in range(16)], voxel=0.005, it=1)
    for k in range(10):   # losangos de tricô
        a = k * 36
        tube(d, [pol(a, 0.161, 0.056), pol(a + 9, 0.163, 0.072), pol(a + 18, 0.1555, 0.088), pol(a + 27, 0.163, 0.072), pol(a + 36, 0.161, 0.056)], 0.0036)


def coroa():
    o, v = mat("ouro", OURO), mat("veludo", (0.62, 0.07, 0.14))
    n = 8
    def pontas(v_):
        a = math.atan2(v_.x, v_.y)
        t = max(0.0, (v_.z - 0.04) / 0.06)
        onda = abs(math.cos(a * n / 2)) ** 1.6
        return Vector((v_.x * (1 + 0.1 * t * onda), v_.y * (1 + 0.1 * t * onda), v_.z - (v_.z - 0.04) * (1 - onda) * (1 if v_.z > 0.04 else 0)))
    lathe(o, [(0.15, 0.0), (0.158, 0.0), (0.158, 0.02), (0.157, 0.04), (0.158, 0.07), (0.16, 0.105), (0.155, 0.107), (0.152, 0.07), (0.151, 0.04), (0.15, 0.0)], warp=pontas, steps=160)
    for z, r in ((0.004, 0.158), (0.034, 0.158)):
        tube(o, [pol(a, r, z) for a in range(0, 361, 8)], 0.0055)
    for k in range(n):
        ball(o, pol(k * 360 / n, 0.176, 0.112), 0.0115, seg=14)
        m = mat("joia", (0.88, 0.08, 0.18)) if k % 2 == 0 else mat("joia2", (0.15, 0.42, 0.95))
        ball(m, pol(k * 360 / n, 0.158, 0.02), (0.011, 0.011, 0.009), (0, 0, -k * 360 / n), seg=12)
    lathe(v, [(0.149, 0.012), (0.142, 0.05), (0.11, 0.075), (0.05, 0.085), (0, 0.086)], steps=40)


def festa():
    a, b, c = mat("papel", (0.95, 0.28, 0.66)), mat("amarelo", (1, 0.86, 0.2)), mat("azul", (0.25, 0.72, 1.0))
    r = lambda z: 0.108 * (1 - z / 0.27)
    lathe(a, [(0.108, 0), (r(0.13), 0.13), (0.004, 0.262)], steps=48)
    tube(b, [pol(k * 22, r(k * 0.0068) + 0.002, k * 0.0068) for k in range(37)], 0.006)
    for k in range(14):
        z = 0.02 + (k * 0.618 % 1) * 0.17
        ball([c, b, mat("branco", BRANCO)][k % 3], pol(k * 137, r(z) + 0.001, z), (0.0085, 0.0085, 0.0085), seg=10)
    tube(c, [pol(q, 0.108, 0.004) for q in range(0, 361, 10)], 0.007)
    blob("p", b, [((math.cos(k * 2.4) * 0.022, math.sin(k * 2.4) * 0.022, 0.268 + (k % 3 - 1) * 0.013), 0.012) for k in range(12)] + [((0, 0, 0.268), 0.02)], voxel=0.0045, it=1)


def cozinheiro():
    b, s = mat("branco", BRANCO), mat("sombra", (0.86, 0.87, 0.9))
    lathe(b, [(0.15, 0), (0.156, 0.0), (0.156, 0.075), (0.15, 0.08)], steps=56)
    for k in range(28):
        a = k * 360 / 28
        tube(s, [pol(a, 0.157, 0.006), pol(a, 0.157, 0.07)], 0.0018)
    P = [((0, 0, 0.125), (0.15, 0.15, 0.07))]
    for k in range(9):
        P.append((pol(k * 40, 0.115, 0.128 + 0.008 * (k % 2)), (0.066, 0.066, 0.055)))
    for k in range(5):
        P.append((pol(k * 72 + 20, 0.055, 0.17), (0.058, 0.058, 0.04)))
    blob("fofo", b, P, voxel=0.0075, it=3)


def bruxo():
    c, e, o = mat("pano", (0.31, 0.17, 0.55)), mat("fita", (0.18, 0.09, 0.32)), mat("ouro", OURO)
    P, Q = [], []
    for k in range(13):
        t = k / 12
        P.append((0.06 * t ** 2.4 + 0.012 * math.sin(t * 9) * t, -0.05 * t ** 2, 0.27 * t - 0.07 * t ** 4))
        Q.append(0.15 * (1 - t) ** 0.9 + 0.008)
    bm = bmesh.new()
    an = [[bm.verts.new((p[0] + math.sin(a) * r * (1 + 0.05 * math.sin(k * 1.9 + a * 2)), p[1] + math.cos(a) * r, p[2] + 0.004 * math.sin(a * 3 + k))) for a in [2 * math.pi * s / 40 for s in range(40)]] for k, (p, r) in enumerate(zip(P, Q))]
    for A_, B_ in zip(an, an[1:]):
        for s in range(40):
            bm.faces.new((A_[s], A_[(s + 1) % 40], B_[(s + 1) % 40], B_[s]))
    bm.faces.new(an[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    link("copa", bm, c)
    aba(c, 0.125, lambda a, t: 0.014 * math.sin(math.radians(a * 2 + 30)) * t - 0.012 * t + 0.022 * t * t, 0.008)
    fita(e, [(0.151, 0.003), (0.156, 0.008), (0.143, 0.038), (0.138, 0.04)])
    for q in ([(-0.02, -0.014), (0.02, -0.014), (0.02, 0.014), (-0.02, 0.014), (-0.02, -0.014)],):
        tube(o, [(x, 0.158 - z * 0.3, 0.022 + z) for x, z in q], 0.0045)
    for a, z, r in ((40, 0.09, 0.02), (-48, 0.075, 0.016), (110, 0.1, 0.018), (-120, 0.13, 0.016), (-15, 0.14, 0.015), (175, 0.075, 0.02)):
        t = z / 0.27
        rr = 0.15 * (1 - t) ** 0.9 + 0.012
        g = math.radians(a)
        estrela(o, r, (math.sin(g) * rr + 0.06 * t ** 2.4, math.cos(g) * rr - 0.05 * t ** 2, z), (math.sin(g), math.cos(g), 0.45))


def obra():
    a, e, b = mat("plastico", (1.0, 0.74, 0.08)), mat("plast_esc", (0.9, 0.6, 0.04)), mat("branco", BRANCO)
    corpo = [(0.152, -0.008), (0.159, 0.0), (0.158, 0.04), (0.147, 0.085), (0.12, 0.122), (0.075, 0.143), (0, 0.15)]
    lathe(a, corpo, steps=56)
    aba(a, 0.03, lambda g, t: -0.01 * t, 0.008)
    # pala da frente
    bm = bmesh.new()
    fil = []
    for k in range(23):
        x = k / 11 - 1
        comp = 0.062 * (1 - abs(x) ** 2.6) ** 0.7 if abs(x) < 1 else 0.0
        fil.append([bm.verts.new(Vector(pol(x * 66, 0.156, z0)) + Vector((0, comp * q, -0.018 * q))) for q, z0 in ((0, 0.005), (0.6, 0.005), (1, 0.001), (1, -0.004), (0.6, -0.004), (0, -0.005))])
    for p, q in zip(fil, fil[1:]):
        for n in range(6):
            bm.faces.new((p[n], q[n], q[(n + 1) % 6], p[(n + 1) % 6]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    link("pala", bm, a)
    for x in (-0.045, 0, 0.045):   # frisos de cima, da frente à nuca
        pts = []
        for k in range(17):
            y = math.cos(math.pi * k / 16) * 0.15
            r = math.hypot(x, y)
            z = 0.15 * math.sqrt(max(0.0, 1 - (r / 0.16) ** 2.2))
            pts.append((x, y, z + 0.002))
        tube(e, pts, 0.0085 if x == 0 else 0.0058)
    blob("placa", b, [((0, 0.153, 0.05), (0.03, 0.008, 0.02))], voxel=0.004, it=2)


def viking():
    f, o, c = mat("ferro", (0.6, 0.63, 0.68)), mat("bronze", (0.78, 0.55, 0.2)), mat("chifre", (0.96, 0.91, 0.78))
    lathe(f, [(0.152, -0.005), (0.158, 0.0), (0.157, 0.04), (0.144, 0.09), (0.112, 0.132), (0.06, 0.158), (0, 0.168)], steps=56)
    fita(o, [(0.152, -0.008), (0.16, -0.008), (0.162, 0.02), (0.156, 0.026)])
    for eixo in (0, 1):
        pts = []
        for k in range(17):
            q = math.cos(math.pi * k / 16) * 0.155
            z = 0.168 * math.sqrt(max(0.0, 1 - (abs(q) / 0.16) ** 2.1)) + 0.002
            pts.append((q, 0, z) if eixo else (0, q, z))
        tube(o, pts, 0.0095)
    for k in range(16):
        ball(o, pol(k * 22.5 + 11, 0.164, 0.007), 0.0072, seg=10)
    lathe(o, [(0, 0.012), (0.012, 0.008), (0.018, 0)], (0, 0, 0.168), steps=20)
    for s in (-1, 1):
        lathe(o, [(0.034, 0), (0.038, 0.008), (0.034, 0.018), (0.028, 0.018)], (0.146 * s, 0, 0.052), (0, 72 * s, 0), steps=24)
        blob("ch", c, chain([(0.145 * s, 0, 0.055), (0.21 * s, 0.005, 0.072), (0.252 * s, 0.015, 0.125), (0.25 * s, 0.03, 0.195)], [0.03, 0.026, 0.018, 0.004], 9), voxel=0.0055, it=3)


def helice():
    cs = [mat("verm", (0.9, 0.18, 0.18)), mat("amarelo", (1, 0.84, 0.18)), mat("azul", (0.18, 0.44, 0.9)), mat("verde", (0.2, 0.68, 0.32))]
    corpo = [(0.153, -0.008), (0.157, 0.0), (0.156, 0.035), (0.145, 0.074), (0.119, 0.107), (0.075, 0.127), (0.0, 0.134)]
    n = 8
    for k in range(n):   # gomos de cores
        bm = bmesh.new()
        g = [[bm.verts.new(pol(k * 45 + 45 * q / 6, r, z)) for q in range(7)] for r, z in corpo[:-1]] 
        ap = bm.verts.new((0, 0, corpo[-1][1]))
        for A_, B_ in zip(g, g[1:]):
            for q in range(6):
                bm.faces.new((A_[q], A_[q + 1], B_[q + 1], B_[q]))
        for q in range(6):
            bm.faces.new((g[-1][q], g[-1][q + 1], ap))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        link("g", bm, cs[k % 4])
    me = mat("metal", (0.75, 0.77, 0.82))
    tube(me, [(0, 0, 0.13), (0, 0, 0.185)], 0.0045)
    ball(cs[1], (0, 0, 0.137), (0.015, 0.015, 0.008), seg=14)
    pas = [blob("p", cs[0] if s > 0 else cs[2], [((0.05 * s, 0, 0), (0.05, 0.021, 0.0065), (22 * s, 0, 0))], voxel=0.0045, it=1) for s in (-1, 1)] + [ball(me, (0, 0, 0), (0.0095, 0.0095, 0.0095), seg=14)]
    h = join("Gira", pas)
    h.location = (0, 0, 0.187)


def panela():
    a, e, p = mat("aluminio", (0.68, 0.7, 0.74)), mat("aluminio_esc", (0.5, 0.52, 0.57)), mat("cabo", (0.1, 0.1, 0.11))
    lathe(a, [(0.15, -0.004), (0.158, -0.004), (0.157, 0.09), (0.15, 0.112), (0.135, 0.119), (0.0, 0.12)], steps=56)
    ring(a, (0, 0, 0), 0.158, 0.0055, (0, 0, 0))
    ring(e, (0, 0, 0.1205), 0.1, 0.0022, (0, 0, 0))
    ring(e, (0, 0, 0.1205), 0.055, 0.0022, (0, 0, 0))
    tube(e, [(0.15, 0, 0.03), (0.19, 0, 0.034), (0.21, 0, 0.036)], 0.0095)
    blob("cabo", p, chain([(0.205, 0, 0.036), (0.27, 0, 0.042), (0.345, 0, 0.046)], [(0.016, 0.013, 0.011), (0.03, 0.016, 0.011), (0.022, 0.018, 0.012)], 8), voxel=0.005, it=2)
    ring(e, (0.366, 0, 0.047), 0.011, 0.0028, (0, 0, 0))
    for s in (-1, 1):
        ball(e, (0.158, 0.012 * s, 0.03), (0.004, 0.005, 0.005), seg=8)


def cone():
    a, b = mat("plastico", (1.0, 0.4, 0.07)), mat("faixa", (0.97, 0.97, 0.95))
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1, matrix=Matrix.Translation((0, 0, 0.004)) @ Matrix.Diagonal((0.33, 0.33, 0.02, 1)))
    bmesh.ops.bevel(bm, geom=[x for x in bm.edges if abs(x.verts[0].co.z - x.verts[1].co.z) > 0.01], offset=0.05, segments=5, affect="EDGES")
    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=0.004, segments=2, affect="EDGES")
    link("base", bm, a, False)
    r = lambda z: 0.122 - (z - 0.014) * 0.34
    lathe(a, [(0.132, 0.012), (0.122, 0.016), (r(0.31), 0.31), (r(0.31) - 0.005, 0.316), (0.012, 0.316), (0.01, 0.3)], steps=48)
    for z0, z1 in ((0.075, 0.13), (0.185, 0.225)):
        lathe(b, [(r(z0), z0), (r(z0) + 0.002, z0 + 0.001), (r(z1) + 0.002, z1 - 0.001), (r(z1), z1)], steps=48)


def coelho():
    b, p, f = mat("pelo", (0.98, 0.96, 0.97)), mat("rosa", (1.0, 0.6, 0.72)), mat("tiara", (0.98, 0.42, 0.62))
    tube(f, [(math.sin(math.radians(a)) * 0.158, 0, -0.03 + math.cos(math.radians(a)) * 0.128) for a in range(-104, 105, 8)], 0.0085)
    for s in (-1, 1):
        dobra = 0.05 if s > 0 else 0.0
        cam = [(0.062 * s, 0, 0.082), (0.085 * s, -0.006, 0.17), (0.1 * s, 0.0 + dobra * 0.3, 0.25 - dobra * 0.3), ((0.105 + dobra) * s, 0.012 + dobra, 0.315 - dobra * 1.3)]
        blob("o", b, chain(cam, [(0.024, 0.016, 0.02), (0.04, 0.017, 0.04), (0.037, 0.016, 0.04), (0.009, 0.008, 0.012)], 9), voxel=0.0055, it=3)
        blob("i", p, chain([(q[0], q[1] + 0.012, q[2]) for q in cam[:3]], [(0.01, 0.006, 0.014), (0.024, 0.007, 0.03), (0.018, 0.006, 0.026)], 9), voxel=0.0045, it=2)


def chifres():
    v, e, f = mat("chifre", (0.86, 0.1, 0.12)), mat("chifre_esc", (0.6, 0.05, 0.08)), mat("tiara", (0.12, 0.1, 0.12))
    tube(f, [(math.sin(math.radians(a)) * 0.158, 0, -0.03 + math.cos(math.radians(a)) * 0.128) for a in range(-104, 105, 8)], 0.007)
    for s in (-1, 1):
        cam = [(0.078 * s, 0.0, 0.07), (0.118 * s, 0.006, 0.112), (0.128 * s, 0.014, 0.16), (0.1 * s, 0.022, 0.205)]
        blob("c", v, chain(cam, [0.027, 0.023, 0.015, 0.003], 10), voxel=0.0048, it=2)
        for k, (x, z, r) in enumerate(((0.092, 0.084, 0.026), (0.108, 0.1, 0.0245), (0.12, 0.119, 0.0215))):
            ring(e, (x * s, 0.003 + k * 0.003, z), r, 0.0026, (0, (42 - k * 13) * s, 0))


def patinho():
    a, b, p = mat("borracha", (1, 0.84, 0.12)), mat("bico", (1, 0.48, 0.06)), mat("preto", PRETO)
    blob("c", a, [((0, -0.005, 0.045), (0.066, 0.088, 0.05)), ((0, 0.045, 0.118), (0.049, 0.05, 0.047)), ((0, 0.03, 0.08), (0.04, 0.045, 0.035))] + chain([(0, -0.07, 0.055), (0, -0.115, 0.095)], [(0.035, 0.03, 0.025), 0.007], 6), voxel=0.0055, it=3)
    for s in (-1, 1):
        blob("asa", a, chain([(0.058 * s, 0.015, 0.055), (0.07 * s, -0.03, 0.06), (0.062 * s, -0.07, 0.078)], [(0.014, 0.024, 0.022), (0.013, 0.026, 0.02), 0.006], 6), voxel=0.0045, it=1)
        ball(p, (0.0245 * s, 0.083, 0.133), (0.0085, 0.006, 0.0105), seg=14)
        ball(mat("branco", BRANCO), (0.022 * s, 0.089, 0.137), 0.0026, seg=8)
    blob("bico", b, chain([(0, 0.085, 0.114), (0, 0.108, 0.111), (0, 0.124, 0.117)], [(0.022, 0.014, 0.0095), (0.024, 0.014, 0.0075), (0.014, 0.008, 0.005)], 6), voxel=0.0038, it=2)


def laco():
    r, e = mat("cetim", (0.94, 0.18, 0.42)), mat("cetim_esc", (0.72, 0.08, 0.28))
    for s in (-1, 1):
        blob("l", r, chain([(0.012 * s, 0, 0.045), (0.06 * s, 0.0, 0.062), (0.105 * s, 0, 0.066)], [(0.012, 0.014, 0.014), (0.03, 0.021, 0.034), (0.022, 0.024, 0.046)], 8), voxel=0.0048, it=2)
        blob("d", e, chain([(0.045 * s, 0.017, 0.056), (0.085 * s, 0.022, 0.064)], [(0.008, 0.006, 0.005), (0.013, 0.006, 0.018)], 6), voxel=0.004, it=1)
        blob("f", r, chain([(0.01 * s, 0.004, 0.038), (0.04 * s, 0.016, 0.012), (0.06 * s, 0.03, -0.015)], [(0.01, 0.007, 0.012), (0.018, 0.006, 0.016), (0.02, 0.005, 0.01)], 7), voxel=0.0042, it=1)
    blob("n", e, [((0, 0.006, 0.048), (0.019, 0.021, 0.024))], voxel=0.0042, it=2)


TODOS = [cartola, chapeu, cauboi, palha, cangaceiro, sombrero, bone, touca, coroa, festa, cozinheiro, bruxo, obra, viking, helice, panela, cone, coelho, chifres, patinho, laco]
if __name__ == "__main__":
    so = sys.argv[sys.argv.index("--") + 1].split(",") if "--" in sys.argv else []
    for f in TODOS:
        if so and f.__name__ not in so:
            continue
        clear()
        f()
        salva(f.__name__)
