"""Peças do Pavio Curto: bacamarte de fuligem, mesa de barril, ferradura, cartuchos e os oito truques. Modelos próprios.
Tudo com a frente em +Y (vira -Z no Godot) e a base em z = 0.

Uso: "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_pavio.py [-- nome,nome]
Saída: poker/assets/models/pavio_<nome>.glb
"""
import math
import os
import sys
import bpy
import bmesh
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from blender_cabecas import OUT, ball, blob, chain, clear, join, lathe, link, mat, ring, tube
from blender_estofados import caixa

FERRO, LATAO, ESCURO = (0.2, 0.2, 0.23), (0.93, 0.66, 0.22), (0.06, 0.06, 0.07)
MAD, MAD2 = (0.42, 0.2, 0.09), (0.25, 0.11, 0.05)


def metal(nome, cor, r=0.32):
    m = mat(nome, cor)
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Metallic"].default_value, b.inputs["Roughness"].default_value = 0.9, r
    return m


def liso(nome, cor, r=0.4):
    m = mat(nome, cor)
    next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Roughness"].default_value = r
    return m


def deitado(m, prof, x=0.0, z=0.0, steps=36, name="p"):
    """Torneado deitado: prof = (raio, y)."""
    return lathe(m, [(r, -y) for r, y in prof], (x, 0, z), (90, 0, 0), steps=steps, name=name)


def bacamarte():
    """Cano curto que abre feito corneta, coronha gorda, pavio de corda e anéis de latão. Boca do cano em y = 0,40."""
    la, fe, md, m2, pr = metal("latao", LATAO, 0.25), metal("ferro", FERRO), liso("madeira_arma", MAD, 0.45), liso("madeira_arma2", MAD2, 0.5), liso("preto", ESCURO, 0.8)
    deitado(la, [(0.0, -0.09), (0.03, -0.09), (0.036, -0.075), (0.036, -0.02), (0.031, 0.0), (0.028, 0.12), (0.03, 0.22), (0.041, 0.31), (0.066, 0.385), (0.074, 0.397), (0.074, 0.405), (0.062, 0.4), (0.036, 0.31), (0.022, 0.22)], z=0.05)
    deitado(pr, [(0.023, 0.2), (0.0, 0.2)], z=0.05)
    for y, r in ((-0.045, 0.0385), (0.045, 0.034), (0.175, 0.033)):
        deitado(fe, [(r - 0.006, y - 0.011), (r, y - 0.009), (r + 0.0015, y), (r, y + 0.009), (r - 0.006, y + 0.011)], z=0.05)
    # coronha: do guarda-mão até a soleira
    blob("coronha", md, chain([(0, 0.15, 0.022), (0, 0.0, 0.016), (0, -0.09, 0.012), (0, -0.16, -0.022), (0, -0.24, -0.05), (0, -0.33, -0.072)],
                              [(0.022, 0.03, 0.018), (0.029, 0.03, 0.024), (0.027, 0.03, 0.028), (0.021, 0.03, 0.026), (0.024, 0.035, 0.042), (0.026, 0.022, 0.058)], 9), voxel=0.0045, it=4, keep=0.5)
    blob("soleira", la, [((0, -0.352, -0.077), (0.027, 0.008, 0.06))], voxel=0.004, it=2, keep=0.6)
    ring(la, (0, -0.085, -0.035), 0.027, 0.0038, (0, 90, 0))
    tube(fe, [(0, -0.075, -0.012), (0, -0.088, -0.03), (0, -0.08, -0.046)], 0.0036)
    # fecho, cão em S e pavio de corda aceso
    caixa(fe, (0.008, 0.095, 0.03), (0.0305, -0.05, 0.03), 0.004)
    ball(la, (0.036, -0.02, 0.034), (0.005, 0.007, 0.007), seg=12)
    antes = set(bpy.data.objects)
    tube(fe, [(0.034, -0.08, 0.035), (0.036, -0.1, 0.065), (0.032, -0.085, 0.092), (0.026, -0.06, 0.094)], 0.0062)
    ball(fe, (0.034, -0.08, 0.035), (0.007, 0.012, 0.012), seg=14)
    tube(mat("corda", (0.83, 0.7, 0.48)), [(0.026, -0.066, 0.096), (0.024, -0.05, 0.098), (0.02, -0.036, 0.106), (0.018, -0.03, 0.118)], 0.0052)
    ball(mat("brasa", (1.0, 0.35, 0.05)), (0.018, -0.029, 0.121), 0.0062, seg=12)
    cao = join("Cao", [o for o in bpy.data.objects if o not in antes], (0.034, -0.08, 0.035))
    ring(fe, (0, -0.07, 0.087), 0.0085, 0.003, (0, 90, 0))
    b = bpy.data.objects.new("Boca", None)
    b.location = (0, 0.405, 0.05)
    bpy.context.collection.objects.link(b)
    return [cao]


def mesa():
    """Tampo redondo de tábuas (raio 1,0; altura 0,76) em cima de um barril com arcos de ferro."""
    w, w2, fe, la = mat("madeira", (0.36, 0.17, 0.075)), mat("madeira_escura", (0.2, 0.085, 0.04)), metal("ferro", FERRO, 0.5), metal("latao", LATAO)
    R, n, vao = 0.985, 9, 0.004
    larg = 2 * R / n
    for k in range(n):   # cada tábua é o disco cortado dos dois lados
        x0, x1 = -R + k * larg + vao, -R + (k + 1) * larg - vao
        bm = bmesh.new()
        c = bmesh.ops.create_cone(bm, cap_ends=True, segments=96, radius1=R, radius2=R, depth=0.045)
        for x, s in ((x0, -1), (x1, 1)):
            g = bm.verts[:] + bm.edges[:] + bm.faces[:]
            q = bmesh.ops.bisect_plane(bm, geom=g, plane_co=(x, 0, 0), plane_no=(s, 0, 0), clear_outer=True)
            bmesh.ops.holes_fill(bm, edges=[e for e in q["geom_cut"] if isinstance(e, bmesh.types.BMEdge)])
        bm.transform(Matrix.Translation((0, 0, 0.7375 - 0.0012 * (k % 2))))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        link("p", bm, w if k % 3 else w2, False)
    lathe(w2, [(0, 0.708), (0.93, 0.708), (0.93, 0.716), (0, 0.716)], steps=64)
    lathe(fe, [(R - 0.004, 0.706), (R + 0.012, 0.708), (R + 0.015, 0.735), (R + 0.012, 0.7625), (R - 0.004, 0.7645), (R - 0.02, 0.7625)], steps=96)
    for k in range(24):
        a = 2 * math.pi * k / 24
        ball(la, (math.cos(a) * (R + 0.014), math.sin(a) * (R + 0.014), 0.735), 0.011, seg=10)
    lathe(la, [(0.43, 0.759), (0.432, 0.7625), (0.448, 0.7625), (0.45, 0.759)], steps=80)
    perfil = [(0.27, 0.0), (0.275, 0.02), (0.325, 0.2), (0.34, 0.36), (0.325, 0.52), (0.28, 0.7), (0.27, 0.71)]
    o = lathe(w, perfil, steps=72)
    for v in o.data.vertices:   # friso entre as aduelas
        a = math.atan2(v.co.y, v.co.x) * 18 / (2 * math.pi)
        d = abs(a - round(a))
        if d < 0.14:
            v.co.x, v.co.y = v.co.x * 0.975, v.co.y * 0.975
    for z, r in ((0.08, 0.293), (0.24, 0.334), (0.5, 0.331), (0.64, 0.297)):
        lathe(fe, [(r - 0.004, z - 0.022), (r + 0.007, z - 0.02), (r + 0.009, z), (r + 0.007, z + 0.02), (r - 0.004, z + 0.022)], steps=64)
    for k in range(4):   # pés em cruz
        a = math.pi / 4 + k * math.pi / 2
        caixa(w2, (0.42, 0.09, 0.05), (math.cos(a) * 0.33, math.sin(a) * 0.33, 0.026), 0.012, rot=(0, 0, math.degrees(a)))


def ferradura():
    fe, pr = metal("latao", LATAO, 0.3), liso("preto", ESCURO, 0.8)
    pts = [(math.sin(a) * 0.034, math.cos(a) * 0.036 + (0.0 if abs(a) < 2.0 else -(abs(a) - 2.0) * 0.012), 0.006) for a in [math.radians(d) for d in range(-150, 151, 15)]]
    blob("f", fe, chain(pts, [(0.0095, 0.0095, 0.0055)] * len(pts), 2), voxel=0.0024, it=2, keep=0.6)
    for d in (-105, -65, -25, 25, 65, 105):
        a = math.radians(d)
        ball(pr, (math.sin(a) * 0.034, math.cos(a) * 0.036, 0.0108), (0.0026, 0.0026, 0.0012), seg=8)


def cartucho(nome, corpo):
    la, c, e = metal("latao", LATAO, 0.25), liso("papel_" + nome, corpo, 0.6), liso("papel_escuro_" + nome, tuple(v * 0.55 for v in corpo), 0.6)
    lathe(la, [(0, 0), (0.0148, 0), (0.0152, 0.002), (0.0148, 0.0036), (0.0135, 0.004), (0.0135, 0.018), (0, 0.018)], steps=24)
    lathe(c, [(0.0132, 0.017), (0.0132, 0.056), (0.0118, 0.0595), (0.004, 0.058), (0, 0.0575)], steps=24)
    lathe(e, [(0.0134, 0.027), (0.0136, 0.0285), (0.0136, 0.0335), (0.0134, 0.035)], steps=24)


def cheio():
    cartucho("cheio", (0.86, 0.12, 0.1))


def seco():
    cartucho("seco", (0.75, 0.73, 0.66))


def olho():
    """Olho de vidro numa caixinha de veludo."""
    cx, v, br = liso("caixinha", MAD2, 0.5), mat("veludo_roxo", (0.32, 0.08, 0.38)), liso("vidro_branco", (0.97, 0.96, 0.93), 0.08)
    caixa(cx, (0.1, 0.085, 0.034), (0, 0, 0.017), 0.006)
    caixa(v, (0.086, 0.071, 0.006), (0, 0, 0.034), 0.002)
    ball(br, (0, 0, 0.056), 0.03, seg=28)
    ball(liso("iris_azul", (0.1, 0.5, 0.85), 0.08), (0, -0.0118, 0.0705), (0.0165, 0.0165, 0.0135), (-40 + 80, 0, 0), seg=24)
    ball(liso("preto", ESCURO, 0.1), (0, -0.0165, 0.0765), (0.0085, 0.0085, 0.0075), (40, 0, 0), seg=18)
    ball(liso("vidro_brilho", (1, 1, 1), 0.05), (-0.007, -0.0185, 0.0835), 0.0026, seg=10)
    caixa(cx, (0.1, 0.012, 0.078), (0, 0.047, 0.062), 0.005, rot=(-14, 0, 0))
    caixa(v, (0.086, 0.004, 0.064), (0, 0.0395, 0.062), 0.0015, rot=(-14, 0, 0))


def manivela():
    """Caixinha de manivela, como um moedor."""
    cx, la, fe = liso("caixinha2", (0.12, 0.35, 0.33), 0.5), metal("latao", LATAO, 0.25), metal("ferro", FERRO)
    caixa(cx, (0.088, 0.066, 0.056), (0, 0, 0.03), 0.007)
    for z in (0.006, 0.055):
        caixa(la, (0.094, 0.072, 0.007), (0, 0, z), 0.002)
    lathe(la, [(0, 0.056), (0.028, 0.058), (0.036, 0.074), (0.039, 0.0755), (0.0345, 0.076), (0.025, 0.063), (0, 0.062)], steps=32)
    tube(fe, [(0.043, 0, 0.032), (0.056, 0, 0.032), (0.0575, 0, 0.034), (0.0575, 0.0, 0.066), (0.059, 0, 0.068), (0.066, 0, 0.068)], 0.0034)
    ball(mat("vermelho", (0.85, 0.12, 0.1)), (0.077, 0, 0.068), (0.012, 0.0085, 0.0085), seg=16)
    ring(la, (0, -0.034, 0.03), 0.014, 0.0025)


def pimenta():
    v, g = liso("pimenta_verm", (0.9, 0.07, 0.04), 0.18), liso("cabinho", (0.18, 0.5, 0.12), 0.5)
    blob("p", v, chain([(-0.036, 0.006, 0.02), (-0.012, -0.004, 0.0215), (0.018, -0.006, 0.0175), (0.044, 0.008, 0.012), (0.057, 0.024, 0.012)], [(0.017, 0.0195, 0.0185), 0.019, 0.0155, 0.009, 0.0025], 8), voxel=0.0024, it=3, keep=0.6)
    blob("c", g, chain([(-0.052, 0.012, 0.0215), (-0.046, 0.01, 0.021)], [(0.004, 0.012, 0.012), (0.0075, 0.0165, 0.016)], 4) + chain([(-0.052, 0.012, 0.022), (-0.067, 0.018, 0.028), (-0.076, 0.016, 0.04)], [0.005, 0.0036, 0.0042], 6), voxel=0.0022, it=2, keep=0.6)
    ball(liso("vidro_brilho", (1, 1, 1), 0.05), (-0.014, -0.014, 0.0365), (0.012, 0.003, 0.0022), (0, 6, 8), seg=10)


def panela():
    a, a2, pr = metal("aluminio", (0.72, 0.74, 0.78), 0.35), metal("aluminio2", (0.55, 0.57, 0.62), 0.4), liso("preto", ESCURO, 0.5)
    lathe(a, [(0, 0.0), (0.042, 0.0), (0.049, 0.006), (0.051, 0.048), (0.054, 0.05), (0.054, 0.053), (0.048, 0.052), (0.0465, 0.009), (0, 0.006)], steps=40)
    lathe(a2, [(0.0515, 0.034), (0.053, 0.036), (0.053, 0.038), (0.0515, 0.04)], steps=40)
    tube(pr, [(0.05, 0, 0.044), (0.07, 0, 0.047), (0.105, 0, 0.055), (0.115, 0, 0.056)], 0.0068)
    ring(a2, (0.121, 0, 0.057), 0.0065, 0.002, (0, 0, 0))


def bolo():
    """Fatia de bolo de fubá num pratinho."""
    pr, bo, cr, go = liso("prato", (0.93, 0.95, 0.98), 0.15), mat("fuba", (0.97, 0.76, 0.27)), mat("crosta", (0.72, 0.42, 0.13)), mat("goiabada", (0.76, 0.08, 0.1))
    lathe(pr, [(0, 0.003), (0.034, 0.003), (0.052, 0.01), (0.053, 0.012), (0.034, 0.0065), (0, 0.0065)], steps=36)
    lathe(liso("azulzinho", (0.2, 0.42, 0.8), 0.2), [(0.0455, 0.0098), (0.0462, 0.0105), (0.0482, 0.0113), (0.0485, 0.0106)], steps=36)
    def cunha(m, z0, z1, r, a=26, ch=0.0025):
        bm = bmesh.new()
        p = [(-0.034, 0)] + [(-0.034 + math.cos(math.radians(t)) * r, math.sin(math.radians(t)) * r) for t in [a * k / 7 for k in range(-7, 8)]]
        lo, hi = [bm.verts.new((x, y, z0)) for x, y in p], [bm.verts.new((x, y, z1)) for x, y in p]
        fs = [bm.faces.new(lo[::-1]), bm.faces.new(hi)] + [bm.faces.new((lo[k], lo[(k + 1) % len(p)], hi[(k + 1) % len(p)], hi[k])) for k in range(len(p))]
        bmesh.ops.bevel(bm, geom=list(fs[1].edges), offset=ch, segments=3, profile=0.5, affect="EDGES")
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        link("p", bm, m, False)
    cunha(bo, 0.0068, 0.024, 0.07)
    cunha(go, 0.0235, 0.0275, 0.0715, 26.5, 0.0008)
    cunha(bo, 0.027, 0.042, 0.07)
    cunha(cr, 0.0415, 0.0465, 0.0712)
    for x, y in ((-0.005, 0.0), (0.014, 0.012), (0.016, -0.011), (0.027, 0.002)):
        ball(mat("erva_doce", (0.45, 0.5, 0.2)), (x, y, 0.047), (0.0028, 0.0013, 0.0012), (0, 0, x * 9000), seg=8)


def ima():
    v, a = liso("ima_verm", (0.86, 0.1, 0.12), 0.35), metal("aluminio", (0.8, 0.82, 0.86), 0.3)
    def arco(m, a0, a1, reto, y0, y1):
        bm = bmesh.new()
        pts = []
        for s in (-1,):
            pts = [(-0.029, y0 + (y1 - y0) * t) for t in (0, 1)] if reto == -1 else [(0.029, y0 + (y1 - y0) * t) for t in (0, 1)] if reto == 1 else [(math.cos(math.radians(d)) * 0.029, math.sin(math.radians(d)) * 0.029) for d in range(a0, a1 + 1, 10)]
        q = []
        for i, (x, y) in enumerate(pts):
            nx, ny = (x / 0.029, y / 0.029) if not reto else (reto, 0)
            q.append([bm.verts.new((x + nx * s * 0.0125, y + ny * s * 0.0125, z)) for s, z in ((-1, 0.002), (1, 0.002), (1, 0.024), (-1, 0.024))])
        for i in range(len(q) - 1):
            for k in range(4):
                bm.faces.new((q[i][k], q[i][(k + 1) % 4], q[i + 1][(k + 1) % 4], q[i + 1][k]))
        bm.faces.new(q[0][::-1])
        bm.faces.new(q[-1])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        o = link("p", bm, m, False)
        md = o.modifiers.new("b", "BEVEL")
        md.width, md.segments, md.limit_method = 0.002, 2, "ANGLE"
    arco(v, 0, 180, 0, 0, 0)
    for s in (-1, 1):
        arco(v, 0, 0, s, -0.024, 0.0)
        arco(a, 0, 0, s, -0.044, -0.024)
    for k, x in enumerate((-0.02, 0.0, 0.02)):   # faíscas de desenho entre os polos
        caixa(mat("faisca", (1, 0.85, 0.2)), (0.004, 0.012, 0.003), (x, -0.054 - (0.006 if k == 1 else 0), 0.013), 0.001, rot=(0, 0, -x * 1200))


def espelho():
    la, vi = metal("latao", LATAO, 0.25), metal("vidro_espelho", (0.72, 0.86, 0.95), 0.03)
    o = lathe(la, [(0, 0.004), (0.036, 0.004), (0.041, 0.008), (0.041, 0.012), (0.036, 0.015), (0.033, 0.013)], steps=40)
    e = lathe(vi, [(0, 0.0125), (0.0335, 0.0125), (0.0335, 0.0105)], steps=40)
    for q in (o, e):
        for v in q.data.vertices:
            v.co.y = v.co.y * 1.22 + 0.018
    for k in range(14):
        a = 2 * math.pi * k / 14
        ball(la, (math.cos(a) * 0.0415, math.sin(a) * 0.0415 * 1.22 + 0.018, 0.0098), 0.0042, seg=10)
    blob("cabo", la, chain([(0, -0.03, 0.01), (0, -0.045, 0.01), (0, -0.075, 0.01), (0, -0.084, 0.01)], [(0.013, 0.008, 0.006), 0.0055, 0.0072, 0.0092], 7), voxel=0.0022, it=2, keep=0.6)


def sineta():
    la, md = metal("latao", LATAO, 0.18), liso("madeira_arma", MAD, 0.4)
    lathe(la, [(0, 0.052), (0.012, 0.052), (0.021, 0.047), (0.025, 0.036), (0.028, 0.018), (0.036, 0.004), (0.0385, 0.0015), (0.0385, 0.0), (0.034, 0.001), (0.025, 0.017), (0.022, 0.035), (0.0, 0.046)], steps=40)
    ball(metal("ferro", FERRO), (0, 0, 0.007), 0.0075, seg=14)
    lathe(la, [(0, 0.05), (0.0075, 0.051), (0.0075, 0.058), (0, 0.059)], steps=20)
    lathe(md, [(0, 0.057), (0.0065, 0.058), (0.0095, 0.07), (0.0078, 0.084), (0.0105, 0.094), (0.0085, 0.102), (0, 0.104)], steps=24)
    for z in (0.014, 0.03):
        r = 0.0305 if z < 0.02 else 0.0268
        lathe(metal("latao2", (0.75, 0.48, 0.14), 0.3), [(r - 0.002, z), (r + 0.0006, z + 0.001), (r - 0.001, z + 0.002)], steps=40)


TODOS = [bacamarte, mesa, ferradura, cheio, seco, olho, manivela, pimenta, panela, bolo, ima, espelho, sineta]
if __name__ == "__main__":
    so = sys.argv[sys.argv.index("--") + 1].split(",") if "--" in sys.argv else []
    for f in TODOS:
        if so and f.__name__ not in so:
            continue
        clear()
        fora = f() or []
        for o in list(bpy.context.scene.objects):   # aplica bisel e afins antes de juntar
            if o.type == "MESH" and o.modifiers:
                bpy.context.view_layer.objects.active = o
                for md in list(o.modifiers):
                    bpy.ops.object.modifier_apply(modifier=md.name)
        join("Corpo", [o for o in bpy.context.scene.objects if o.type == "MESH" and o not in fora])
        bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "pavio_%s.glb" % f.__name__), export_format="GLB", export_apply=True, export_yup=True)
        print("ok", f.__name__, sum(len(o.data.polygons) for o in bpy.context.scene.objects if o.type == "MESH"), "faces")
