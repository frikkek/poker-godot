"""Garrafas, copos, estante do bar e brinquedos do salão.
Uso: "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_bar.py
Saída: poker/assets/models/garrafa_<n>.glb, estante.glb, cesta.glb, cama_elastica.glb, caca_niquel.glb, alvo.glb, dardo.glb, botao.glb, dado.glb, pato.glb
O bebida.gd e o brinquedos.gd dão o material final pelo nome (vidro_*, liquido_*, espelho, luz...).
"""
import math
import os
import sys
import bpy
import bmesh
from mathutils import Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_cabecas as C
from blender_cabecas import lathe, mat, ball, tube, ring, tooth, blob, chain, join, clear, link

OUT = C.OUT
GOLD, WOOD, DARK = (1, 0.76, 0.25), (0.34, 0.16, 0.08), (0.2, 0.09, 0.05)


def save(name, objs=None):
    objs = objs or [o for o in bpy.context.scene.objects if o.type == "MESH" and o.parent is None and not o.name.startswith("_")]
    join(name, [o for o in objs])
    path = os.path.join(OUT, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True, export_yup=True)
    print("ok", name, sum(len(o.data.polygons) for o in bpy.context.scene.objects if o.type == "MESH"), "faces")


def box(m, size, c, bevel=0.01, rot=(0, 0, 0), seg=2):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1, matrix=Matrix.Diagonal((*size, 1)))
    if bevel:
        bmesh.ops.bevel(bm, geom=bm.edges[:] + bm.verts[:], offset=min(bevel, min(size) * 0.45), segments=seg, affect="EDGES")
    from mathutils import Euler
    bm.transform(Matrix.Translation(c) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4())
    return link("p", bm, m, False)


def smooth_prof(p, n=5):
    """Arredonda os cantos do perfil (Chaikin)."""
    for _ in range(2):
        q = [p[0]]
        for a, b in zip(p, p[1:]):
            q += [(a[0] * 0.75 + b[0] * 0.25, a[1] * 0.75 + b[1] * 0.25), (a[0] * 0.25 + b[0] * 0.75, a[1] * 0.25 + b[1] * 0.75)]
        p = q + [p[-1]]
    return p


def square(k):
    """Seção quadrada de cantos redondos (garrafa de uísque)."""
    def w(v):
        r = math.hypot(v.x, v.y)
        if r < 1e-6 or v.z > 0.185:
            return v
        a = math.atan2(v.y, v.x)
        f = 1 / (abs(math.cos(a)) ** k + abs(math.sin(a)) ** k) ** (1 / k)
        v.x, v.y = math.cos(a) * r * f, math.sin(a) * r * f
        return v
    return w


def label(prof_r, z0, z1, c1, c2, emblem, warp=None):
    r = prof_r + 0.0012
    lathe(mat("rotulo", c1), [(r, z0), (r, z1)], warp=warp)
    for z in (z0, z1):
        lathe(mat("rotulo2", c2), [(r + 0.0006, z - 0.003), (r + 0.0006, z + 0.003)], warp=warp)
    z = (z0 + z1) / 2
    y = (r if warp is None else r * 1.0)
    if emblem == "porco":
        ball(mat("emblema", (1, 0.62, 0.68)), (0, y, z), (0.014, 0.004, 0.013))
        ball(mat("emblema2", (0.85, 0.35, 0.45)), (0, y + 0.004, z - 0.002), (0.007, 0.002, 0.005))
        for s in (-1, 1):
            ball(mat("emblema", (1, 0.62, 0.68)), (0.01 * s, y - 0.001, z + 0.012), (0.005, 0.003, 0.006))
            ball(mat("preto", (0.03, 0.03, 0.03)), (0.005 * s, y + 0.0035, z + 0.005), 0.002, seg=8)
    elif emblem == "gota":
        ball(mat("emblema", c2), (0, y, z - 0.003), (0.011, 0.003, 0.011))
        ball(mat("emblema", c2), (0, y, z + 0.008), (0.005, 0.003, 0.012))
    elif emblem == "sol":
        ball(mat("emblema", c2), (0, y, z), (0.01, 0.003, 0.01))
        for k in range(8):
            a = k * math.pi / 4
            ball(mat("emblema", c2), (math.cos(a) * 0.016, y - 0.0015, z + math.sin(a) * 0.016), (0.003, 0.002, 0.003), seg=8)
    elif emblem == "fogo":
        for dx, h in ((-0.009, 0.012), (0, 0.02), (0.009, 0.013)):
            ball(mat("emblema", (1, 0.45, 0.05)), (dx, y, z), (0.006, 0.003, h))
        ball(mat("emblema2", (1, 0.85, 0.2)), (0, y + 0.002, z - 0.004), (0.004, 0.002, 0.009))


def garrafa(n, prof, vidro, liq, nivel, cap, lab, warp=None, wall=0.004):
    clear()
    prof = smooth_prof(prof)
    top = prof[-1]
    lathe(mat("vidro_" + str(n), vidro), prof + [(top[0] - 0.004, top[1]), (top[0] - 0.005, top[1] - 0.03)], warp=warp)
    inner = [(max(r - wall, 0), max(z, wall)) for r, z in prof if z < nivel]
    lathe(mat("liquido_" + str(n), liq), inner + [(inner[-1][0], nivel), (0, nivel)], warp=warp)
    if cap[0] == "rolha":
        lathe(mat("rolha", (0.78, 0.58, 0.36)), [(0, top[1] - 0.012), (top[0] - 0.003, top[1] - 0.012), (top[0], top[1] + 0.014), (top[0] - 0.003, top[1] + 0.017), (0, top[1] + 0.017)])
    elif cap[0] == "capsula":
        lathe(mat("capsula", cap[1]), [(top[0] + 0.0012, top[1] - 0.055), (top[0] + 0.0012, top[1] + 0.002), (top[0] - 0.003, top[1] + 0.005), (0, top[1] + 0.005)])
    elif cap[0] == "tampinha":
        lathe(mat("capsula", cap[1]), [(top[0] + 0.004, top[1] - 0.006), (top[0] + 0.0025, top[1] + 0.004), (0, top[1] + 0.006)], steps=20)
    elif cap[0] == "bola":
        lathe(mat("ouro", GOLD), [(top[0], top[1] - 0.004), (top[0] + 0.002, top[1] + 0.004), (0, top[1] + 0.006)])
        ball(mat("vidro_tampa", cap[1]), (0, 0, top[1] + 0.024), 0.02)
    if lab:
        label(*lab, warp=warp)
    save("garrafa_%d" % n)


def garrafas():
    garrafa(0, [(0, 0.006), (0.02, 0), (0.037, 0), (0.038, 0.17), (0.037, 0.2), (0.016, 0.235), (0.0135, 0.25), (0.0135, 0.31)], (0.12, 0.3, 0.14), (0.32, 0.02, 0.07), 0.2, ("capsula", (0.55, 0.05, 0.1)), (0.038, 0.06, 0.13, (0.95, 0.9, 0.78), (0.6, 0.1, 0.15), "sol"))
    garrafa(1, [(0, 0.004), (0.02, 0), (0.031, 0), (0.032, 0.12), (0.03, 0.145), (0.015, 0.19), (0.0125, 0.23), (0.014, 0.235), (0.014, 0.242)], (0.42, 0.2, 0.05), (0.85, 0.5, 0.08), 0.175, ("tampinha", (0.9, 0.75, 0.2)), (0.032, 0.045, 0.105, (0.98, 0.85, 0.3), (0.75, 0.12, 0.1), "porco"))
    garrafa(2, [(0, 0.004), (0.02, 0), (0.036, 0), (0.037, 0.15), (0.036, 0.18), (0.016, 0.215), (0.0145, 0.29)], (0.86, 0.93, 0.9), (0.95, 0.82, 0.45), 0.2, ("rolha",), (0.037, 0.05, 0.125, (0.96, 0.94, 0.86), (0.15, 0.5, 0.25), "gota"))
    garrafa(3, [(0, 0.004), (0.02, 0), (0.044, 0), (0.046, 0.06), (0.044, 0.165), (0.018, 0.19), (0.016, 0.2), (0.016, 0.225)], (0.9, 0.9, 0.88), (0.72, 0.32, 0.05), 0.14, ("bola", (0.95, 0.85, 0.6)), (0.0455, 0.045, 0.115, (0.12, 0.1, 0.1), (0.95, 0.75, 0.3), "sol"), warp=square(6))
    garrafa(4, [(0, 0.014), (0.02, 0), (0.043, 0), (0.044, 0.12), (0.042, 0.16), (0.022, 0.225), (0.016, 0.28), (0.018, 0.285), (0.017, 0.31)], (0.1, 0.24, 0.12), (0.95, 0.85, 0.5), 0.2, ("capsula", (0.95, 0.78, 0.3)), (0.0438, 0.05, 0.115, (0.98, 0.96, 0.9), (0.9, 0.7, 0.25), "gota"))
    garrafa(5, [(0, 0.004), (0.02, 0), (0.05, 0.012), (0.062, 0.06), (0.05, 0.11), (0.02, 0.135), (0.0135, 0.15), (0.0135, 0.2), (0.017, 0.21)], (0.55, 0.3, 0.75), (0.5, 0.1, 0.6), 0.1, ("bola", (0.75, 0.5, 0.95)), None)
    garrafa(6, [(0, 0.004), (0.012, 0), (0.026, 0), (0.027, 0.09), (0.024, 0.115), (0.011, 0.14), (0.01, 0.18)], (0.95, 0.9, 0.88), (0.95, 0.12, 0.03), 0.125, ("capsula", (0.1, 0.45, 0.15)), (0.0272, 0.025, 0.085, (1, 0.93, 0.6), (0.85, 0.1, 0.05), "fogo"))
    garrafa(7, [(0, 0.006), (0.02, 0), (0.036, 0), (0.037, 0.05), (0.033, 0.065), (0.037, 0.08), (0.037, 0.16), (0.014, 0.215), (0.013, 0.235)], (0.7, 0.88, 0.98), (0.6, 0.85, 1.0), 0.18, ("capsula", (0.2, 0.5, 0.95)), (0.0372, 0.09, 0.145, (0.9, 0.96, 1), (0.2, 0.5, 0.95), "gota"))
    # caneca de café
    clear()
    lathe(mat("caneca", (0.93, 0.3, 0.2)), [(0, 0.004), (0.036, 0), (0.044, 0.01), (0.045, 0.095), (0.041, 0.097), (0.04, 0.012), (0, 0.012)])
    lathe(mat("liquido_8", (0.16, 0.07, 0.03)), [(0.0405, 0.082), (0, 0.082)])
    tube(mat("caneca", (0.93, 0.3, 0.2)), [(0.043, 0, 0.08), (0.078, 0, 0.08), (0.08, 0, 0.03), (0.043, 0, 0.02)], 0.007)
    C.blob("p", mat("emblema", (1, 1, 1)), [((0, 0.045, 0.05), (0.016, 0.004, 0.016))], voxel=0.003, it=1)
    save("garrafa_8")
    # coquetel com guarda-chuvinha, canudo e abacaxi
    clear()
    lathe(mat("vidro_9", (0.92, 0.97, 1)), smooth_prof([(0, 0.003), (0.034, 0), (0.006, 0.008), (0.005, 0.06), (0.03, 0.075), (0.045, 0.12), (0.034, 0.165), (0.04, 0.2)]) + [(0.038, 0.2), (0.032, 0.165)])
    lathe(mat("liquido_9", (1, 0.55, 0.12)), [(0, 0.075), (0.028, 0.078), (0.042, 0.12), (0.0325, 0.165), (0.034, 0.182), (0, 0.182)])
    tube(mat("canudo", (1, 0.25, 0.4)), [(0.0, 0, 0.09), (-0.03, 0.01, 0.23), (-0.055, 0.015, 0.25)], 0.0035)
    lathe(mat("sombrinha", (0.98, 0.3, 0.55)), [(0.04, 0.0), (0.036, 0.008), (0.0, 0.024)], (0.04, 0, 0.225), (0, 28, 0), steps=10)
    tube(mat("palito", (0.9, 0.78, 0.5)), [(0.05, 0, 0.245), (0.02, 0, 0.16)], 0.0015)
    lathe(mat("abacaxi", (1, 0.82, 0.2)), [(0, -0.005), (0.028, -0.005), (0.028, 0.005), (0, 0.005)], (0.0, 0.036, 0.2), (90, 0, 0), steps=20)
    ball(mat("cereja", (0.85, 0.05, 0.1)), (0.0, 0.05, 0.2), 0.01)
    save("garrafa_9")
    # copo de chope
    clear()
    lathe(mat("vidro_10", (0.92, 0.97, 1)), [(0, 0.008), (0.036, 0), (0.042, 0.004), (0.046, 0.13), (0.043, 0.13), (0.039, 0.012), (0, 0.012)])
    lathe(mat("liquido_10", (0.98, 0.65, 0.1)), [(0, 0.013), (0.038, 0.013), (0.0425, 0.112), (0, 0.112)])
    blob("p", mat("espuma", (1, 0.99, 0.94)), [((math.cos(k) * 0.024, math.sin(k) * 0.024, 0.128), 0.019) for k in range(6)] + [((0, 0, 0.13), (0.036, 0.036, 0.018)), ((0.044, 0, 0.105), (0.008, 0.012, 0.02))], voxel=0.005, it=3)
    tube(mat("vidro_10", (0.92, 0.97, 1)), [(0.043, 0, 0.11), (0.082, 0, 0.108), (0.08, 0, 0.03), (0.041, 0, 0.026)], 0.0075)
    save("garrafa_10")


def estante():
    """Móvel de fundo do bar: 5,8 m de largura (eixo X), 3 prateleiras, colunas torneadas, cornija e arcos. Frente = +Y."""
    clear()
    w, d, g = mat("madeira", WOOD), mat("madeira_esc", DARK), mat("ouro", GOLD)
    box(d, (5.9, 0.06, 3.1), (0, -0.24, 1.55), 0.01)
    box(w, (5.9, 0.5, 0.95), (0, 0, 0.475), 0.02)          # armário de baixo
    box(d, (6.0, 0.56, 0.07), (0, 0.01, 0.98), 0.025)
    for k in range(5):
        x = -2.36 + k * 1.18
        box(d, (1.04, 0.03, 0.72), (x, 0.25, 0.47), 0.012)
        box(w, (0.86, 0.03, 0.54), (x, 0.262, 0.47), 0.03, seg=3)
        ball(g, (x + 0.4, 0.29, 0.5), 0.022)
    for k in range(5):   # espelhos entre as colunas
        x = -2.36 + k * 1.18
        box(mat("espelho", (0.75, 0.72, 0.7)), (1.05, 0.01, 1.75), (x, -0.2, 1.92), 0)
    for z in (1.42, 1.94, 2.46):   # prateleiras com filete dourado e luz embutida
        box(w, (5.8, 0.36, 0.045), (0, -0.03, z), 0.012)
        box(g, (5.8, 0.012, 0.02), (0, 0.155, z), 0.004)
        box(mat("luz", (1, 0.75, 0.42)), (5.6, 0.03, 0.012), (0, -0.18, z - 0.03), 0)
    for k in range(6):   # colunas torneadas
        x = -2.95 + k * 1.18
        lathe(w, [(0.0, 1.01), (0.07, 1.01), (0.07, 1.08), (0.045, 1.1), (0.055, 1.2), (0.04, 1.35), (0.05, 1.9), (0.04, 2.5), (0.055, 2.66), (0.045, 2.72), (0.07, 2.74), (0.07, 2.82), (0, 2.82)], (x, 0.14, 0), steps=20)
        for z in (1.1, 2.72):
            ring(g, (x, 0.14, z), 0.052, 0.01, (0, 0, 0))
    box(w, (6.1, 0.56, 0.12), (0, 0, 2.88), 0.03, seg=3)      # cornija
    box(g, (6.14, 0.58, 0.03), (0, 0, 2.96), 0.01)
    box(w, (6.2, 0.62, 0.08), (0, 0, 3.02), 0.03, seg=3)
    # brasão: focinho de porco dourado no meio
    pk = mat("ouro", GOLD)
    blob("p", pk, [((0, 0.24, 3.24), (0.22, 0.08, 0.2)), ((-0.17, 0.24, 3.42), (0.07, 0.04, 0.09)), ((0.17, 0.24, 3.42), (0.07, 0.04, 0.09)), ((0, 0.33, 3.2), (0.1, 0.05, 0.075))], voxel=0.018, it=4)
    for s in (-1, 1):
        ball(mat("preto", (0.03, 0.03, 0.03)), (0.035 * s, 0.385, 3.2), (0.018, 0.008, 0.028))
        ball(mat("preto", (0.03, 0.03, 0.03)), (0.09 * s, 0.31, 3.31), (0.022, 0.012, 0.028))
        blob("p", w, chain([(0.3 * s, 0.2, 3.08), (0.7 * s, 0.2, 3.24), (1.1 * s, 0.2, 3.1), (1.5 * s, 0.2, 3.08)], [0.07, 0.05, 0.05, 0.03], 8), voxel=0.02, it=3)
    save("estante")


def brinquedos():
    # cesta de basquete (parede atrás = -Y; aro a z=0)
    clear()
    box(mat("branco", (0.95, 0.95, 0.95)), (1.1, 0.05, 0.78), (0, -0.33, 0.3), 0.02)
    red, org = mat("vermelho", (0.85, 0.12, 0.1)), mat("laranja", (1, 0.4, 0.05))
    for a in (((0.46, 0.02, 0.03), (0, -0.3, 0.42)), ((0.46, 0.02, 0.03), (0, -0.3, 0.1)), ((0.03, 0.02, 0.35), (-0.22, -0.3, 0.26)), ((0.03, 0.02, 0.35), (0.22, -0.3, 0.26))):
        box(red, a[0], a[1], 0)
    box(org, (0.14, 0.1, 0.08), (0, -0.27, 0.0), 0.01)
    ring(org, (0, 0, 0), 0.23, 0.013, (0, 0, 0))
    net = mat("rede", (0.97, 0.97, 0.97))
    for k in range(12):
        for s in (-1, 1):
            pts = [(math.cos(k * math.pi / 6 + s * t * 0.55) * (0.225 - 0.09 * t), math.sin(k * math.pi / 6 + s * t * 0.55) * (0.225 - 0.09 * t), -0.36 * t) for t in (0, 0.25, 0.5, 0.75, 1)]
            tube(net, pts, 0.004)
    save("cesta")
    # cama elástica
    clear()
    ring(mat("azul", (0.1, 0.4, 0.9)), (0, 0, 0.32), 1.05, 0.1, (0, 0, 0))
    lathe(mat("lona", (0.1, 0.1, 0.13)), [(0, 0.3), (0.98, 0.31), (0.98, 0.3), (0, 0.29)], steps=40)
    lathe(mat("amarelo", (1, 0.82, 0.15)), [(0.45, 0.312), (0.52, 0.312)], steps=40)
    for k in range(6):
        a = k * math.pi / 3
        tube(mat("metal", (0.7, 0.72, 0.76)), [(math.cos(a) * 1.05, math.sin(a) * 1.05, 0.3), (math.cos(a) * 1.08, math.sin(a) * 1.08, 0.15), (math.cos(a) * 1.1, math.sin(a) * 1.1, 0.0)], 0.03)
    save("cama_elastica")
    # caça-níquel (frente +Y): os rolos ficam em z≈1,12 e a alavanca é outra peça
    clear()
    pink, g, dk = mat("rosa_neon", (0.95, 0.2, 0.45)), mat("ouro", GOLD), mat("escuro", (0.09, 0.07, 0.1))
    box(pink, (0.72, 0.6, 1.55), (0, -0.02, 0.775), 0.09, seg=5)
    box(dk, (0.58, 0.06, 0.42), (0, 0.27, 1.12), 0.03, seg=3)
    box(g, (0.62, 0.03, 0.04), (0, 0.3, 1.34), 0.012)
    box(g, (0.62, 0.03, 0.04), (0, 0.3, 0.9), 0.012)
    box(dk, (0.5, 0.16, 0.06), (0, 0.3, 0.62), 0.02)
    box(g, (0.56, 0.22, 0.03), (0, 0.32, 0.58), 0.012)
    box(mat("creme", (1, 0.95, 0.8)), (0.52, 0.03, 0.34), (0, 0.285, 0.3), 0.02)
    for k in range(3):
        ball(mat("vermelho", (0.9, 0.12, 0.1)), (-0.15 + k * 0.15, 0.31, 0.78), (0.035, 0.02, 0.022))
    lathe(g, [(0.30, 1.52), (0.34, 1.56), (0.30, 1.62), (0, 1.62)], (0, 0, 0))
    blob("p", pink, [((0, 0.02, 1.74), (0.2, 0.18, 0.17)), ((-0.14, 0.02, 1.9), (0.06, 0.04, 0.08)), ((0.14, 0.02, 1.9), (0.06, 0.04, 0.08)), ((0, 0.19, 1.71), (0.09, 0.05, 0.065))], voxel=0.014, it=4)
    for s in (-1, 1):
        ball(dk, (0.03 * s, 0.243, 1.71), (0.014, 0.006, 0.022))
        ball(mat("olho", (1, 1, 1)), (0.075 * s, 0.17, 1.81), (0.036, 0.02, 0.042))
        ball(dk, (0.07 * s, 0.19, 1.81), (0.016, 0.008, 0.02))
    for k in range(14):   # lâmpadas em volta do visor
        a = k / 14 * 2 * math.pi
        ball(mat("luz", (1, 0.9, 0.5)), (max(-0.33, min(0.33, math.cos(a) * 0.48)), 0.29, 1.12 + max(-0.26, min(0.26, math.sin(a) * 0.4))), 0.017, seg=10)
    body = [o for o in bpy.context.scene.objects]
    lev = [lathe(mat("metal", (0.8, 0.8, 0.84)), [(0, 0), (0.016, 0), (0.014, 0.36), (0, 0.36)]), ball(mat("vermelho", (0.9, 0.12, 0.1)), (0, 0, 0.4), 0.05)]
    l = join("Alavanca", lev)
    l.location = (0.42, 0.0, 1.0)
    save("caca_niquel", body)
    # alvo de dardos (frente +Y, raio 0,45)
    clear()
    lathe(mat("escuro", (0.09, 0.07, 0.1)), [(0, -0.03), (0.52, -0.03), (0.54, 0.0), (0.52, 0.03), (0.45, 0.03)], (0, 0, 0), (-90, 0, 0), steps=48)
    cols = [mat("creme", (0.97, 0.9, 0.72)), mat("vermelho", (0.85, 0.12, 0.1)), mat("creme", (0.97, 0.9, 0.72)), mat("verde", (0.1, 0.5, 0.25)), mat("ouro", GOLD)]
    for i, r in enumerate((0.45, 0.35, 0.25, 0.15, 0.06)):
        lathe(cols[i], [(0, 0.024 + i * 0.002), (r, 0.024 + i * 0.002), (r, 0.02)], (0, 0, 0), (-90, 0, 0), steps=48)
    save("alvo")
    clear()   # dardo: ponta em -Y (vira +Z), voando para +Y... origem na ponta
    lathe(mat("metal", (0.8, 0.8, 0.84)), [(0, 0), (0.003, 0.02), (0.003, 0.05), (0, 0.05)], rot=(90, 0, 0))
    lathe(mat("ouro", GOLD), [(0, 0.045), (0.009, 0.05), (0.01, 0.1), (0.006, 0.12), (0, 0.12)], rot=(90, 0, 0))
    lathe(mat("escuro", (0.09, 0.07, 0.1)), [(0, 0.115), (0.004, 0.115), (0.004, 0.17), (0, 0.17)], rot=(90, 0, 0))
    for k in range(3):
        o = box(mat("pena", (0.95, 0.2, 0.3)), (0.003, 0.055, 0.034), (0, -0.195, 0.018), 0)
        o.data.transform(Matrix.Rotation(k * 2 * math.pi / 3, 4, "Y"))
    save("dardo")
    # botão vermelho num pedestal
    clear()
    lathe(mat("escuro", (0.16, 0.16, 0.2)), smooth_prof([(0, 0), (0.24, 0), (0.24, 0.05), (0.12, 0.1), (0.1, 0.6), (0.2, 0.7), (0.21, 0.76), (0, 0.76)]))
    ring(mat("amarelo", (1, 0.82, 0.15)), (0, 0, 0.77), 0.17, 0.022, (0, 0, 0))
    for k in range(10):
        a = k * math.pi / 5
        ball(mat("escuro", (0.16, 0.16, 0.2)), (math.cos(a) * 0.17, math.sin(a) * 0.17, 0.785), (0.018, 0.018, 0.012), seg=8)
    base = [o for o in bpy.context.scene.objects]
    b = join("Botao", [lathe(mat("vermelho", (0.95, 0.08, 0.06)), smooth_prof([(0.13, 0), (0.135, 0.05), (0.11, 0.1), (0, 0.115)]))])
    b.location = (0, 0, 0.77)
    save("botao", base)
    # dado gigante de pelúcia
    clear()
    box(mat("branco", (0.97, 0.97, 0.95)), (0.34, 0.34, 0.34), (0, 0, 0), 0.06, seg=5)
    pip = mat("preto", (0.05, 0.05, 0.06))
    P = {1: [(0, 0)], 2: [(-1, -1), (1, 1)], 3: [(-1, -1), (0, 0), (1, 1)], 4: [(-1, -1), (1, 1), (-1, 1), (1, -1)], 5: [(-1, -1), (1, 1), (-1, 1), (1, -1), (0, 0)], 6: [(-1, -1), (1, 1), (-1, 1), (1, -1), (-1, 0), (1, 0)]}
    for n, ax, s in ((1, 2, 1), (6, 2, -1), (2, 1, 1), (5, 1, -1), (3, 0, 1), (4, 0, -1)):
        for u, v in P[n]:
            c, r = [0, 0, 0], [0.032] * 3
            o = [i for i in range(3) if i != ax]
            c[ax], c[o[0]], c[o[1]] = 0.168 * s, u * 0.085, v * 0.085
            r[ax] = 0.01
            ball(mat("vermelho", (0.9, 0.1, 0.1)) if n == 1 else pip, c, r)
    save("dado")
    # pato de borracha gigante
    clear()
    y = mat("pato", (1, 0.84, 0.12))
    blob("p", y, [((0, 0, 0), (0.17, 0.21, 0.13)), ((0, 0.12, 0.19), (0.115, 0.115, 0.11))] + chain([(0, -0.15, 0.03), (0, -0.25, 0.12)], [0.09, 0.03], 5) + [((s * 0.15, -0.02, 0.03), (0.05, 0.12, 0.07)) for s in (-1, 1)], voxel=0.014, it=5)
    blob("p", mat("laranja", (1, 0.45, 0.05)), [((0, 0.24, 0.17), (0.055, 0.06, 0.018)), ((0, 0.25, 0.19), (0.045, 0.045, 0.02))], voxel=0.008, it=2)
    for s in (-1, 1):
        ball(mat("olho", (1, 1, 1)), (0.05 * s, 0.205, 0.235), 0.028)
        ball(mat("preto", (0.03, 0.03, 0.03)), (0.052 * s, 0.226, 0.238), 0.014)
    save("pato")


part = sys.argv[-1]
if part in ("garrafas", "tudo"):
    garrafas()
if part in ("estante", "tudo"):
    estante()
if part in ("brinquedos", "tudo"):
    brinquedos()
