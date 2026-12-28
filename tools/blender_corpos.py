"""Corpos dos bichos: troncos de formatos diferentes, mãos, pés e rabos de cada espécie (peças lisas, sem emenda).
Uso: "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_corpos.py [-- troncos|membros|rabos]
Saída: poker/assets/models/corpo_<peça>.glb. Materiais "pele", "camisa", "calca", "gola", "claro" recebem a cor do boneco
no toon.gd; os que começam com "cor_" ficam com a cor daqui. Mesmas medidas do blender_corpo.py.
"""
import math
import os
import sys
import bpy
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_cabecas as C
from blender_cabecas import lathe, mat, ball, tube, ring, blob, chain, join, clear

GREY = (0.7, 0.7, 0.7)
CASCO, GARRA, PE = (0.2, 0.15, 0.14), (0.93, 0.88, 0.74), (1.0, 0.5, 0.12)


def save(name):
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    join(name, objs)
    bpy.ops.export_scene.gltf(filepath=os.path.join(C.OUT, "corpo_%s.glb" % name), export_format="GLB", export_apply=True)
    print("ok", name, len(bpy.context.scene.objects[0].data.polygons), "faces")


def lerp_tab(tab, z):
    for (z0, v0), (z1, v1) in zip(tab, tab[1:]):
        if z <= z1:
            t = max(0, (z - z0) / (z1 - z0))
            t = t * t * (3 - 2 * t)
            return v0 + (v1 - v0) * t
    return tab[-1][1]


def spline(p, n=2):
    for _ in range(n):
        q = [p[0]]
        for a, b in zip(p, p[1:]):
            q += [(a[0] * .75 + b[0] * .25, a[1] * .75 + b[1] * .25), (a[0] * .25 + b[0] * .75, a[1] * .25 + b[1] * .75)]
        p = q + [p[-1]]
    return p


def tronco(name, larg, frente, tras, pancinha=False):
    """larg/frente/tras: [(altura, fator)] — quanto cada altura alarga para os lados, a barriga e as costas."""
    clear()

    def warp(v):
        z = v.z
        v.x *= lerp_tab(larg, z)
        v.y *= 0.84 * lerp_tab(frente if v.y > 0 else tras, z)
        return v
    lathe(mat("calca", GREY), spline([(0.0, -0.012), (0.085, -0.004), (0.135, 0.02), (0.15, 0.065), (0.149, 0.13)]), warp=warp, steps=40)
    # camisa solta por cima da calça, com a barra virada e uma dobrinha na cintura
    barra = [(0.138, 0.112), (0.154, 0.094), (0.163, 0.106), (0.161, 0.15)]
    if pancinha:   # a camisa não dá conta da barriga: sobra um pedaço aparecendo
        barra = [(0.142, 0.17), (0.156, 0.152), (0.164, 0.162)]
        lathe(mat("pele", GREY), spline([(0.145, 0.07), (0.155, 0.1), (0.1565, 0.14), (0.154, 0.2)]), warp=warp, steps=40)
        ball(mat("cor_umbigo", (0.36, 0.3, 0.46)), (0, 0.84 * 0.1565 * lerp_tab(frente, 0.122) - 0.003, 0.122), (0.011, 0.006, 0.013), seg=10)
    lathe(mat("camisa", GREY), spline(barra + [(0.158, 0.2), (0.156, 0.26), (0.147, 0.34), (0.134, 0.41), (0.108, 0.47), (0.075, 0.5)]), warp=warp, steps=40)
    lathe(mat("gola", GREY), spline([(0.066, 0.49), (0.083, 0.484), (0.092, 0.497), (0.08, 0.512), (0.064, 0.508)]), warp=warp, steps=32)
    lathe(mat("pele", GREY), [(0.08, 0.48), (0.072, 0.52), (0.05, 0.545), (0, 0.55)], warp=warp, steps=24)
    save("tronco_" + name)


def troncos():
    tronco("redondo", [(0, 1.05), (0.12, 1.24), (0.23, 1.32), (0.36, 1.16), (0.5, 1.0)], [(0, 1.08), (0.12, 1.42), (0.22, 1.6), (0.34, 1.28), (0.48, 1.0)], [(0, 1.1), (0.2, 1.1), (0.5, 1.0)])
    tronco("gordo", [(0, 1.15), (0.1, 1.46), (0.22, 1.6), (0.34, 1.42), (0.5, 1.12)], [(0, 1.15), (0.12, 1.72), (0.22, 1.92), (0.34, 1.6), (0.5, 1.1)], [(0, 1.3), (0.15, 1.35), (0.35, 1.2), (0.5, 1.0)], True)
    tronco("pera", [(0, 1.1), (0.1, 1.3), (0.2, 1.24), (0.34, 0.98), (0.5, 0.86)], [(0, 1.05), (0.12, 1.2), (0.24, 1.2), (0.38, 1.0), (0.5, 0.95)], [(0, 1.16), (0.12, 1.18), (0.3, 0.98), (0.5, 0.95)])
    tronco("forte", [(0, 0.96), (0.14, 1.0), (0.26, 1.06), (0.38, 1.24), (0.46, 1.26), (0.52, 1.1)], [(0, 1.0), (0.15, 1.08), (0.28, 1.12), (0.4, 1.3), (0.5, 1.08)], [(0, 1.05), (0.2, 1.0), (0.4, 1.18), (0.5, 1.05)])
    tronco("fina", [(0, 0.98), (0.1, 0.96), (0.22, 0.84), (0.36, 0.9), (0.46, 0.96), (0.52, 0.95)], [(0, 1.0), (0.12, 1.0), (0.24, 0.9), (0.4, 1.0), (0.5, 0.95)], [(0, 1.12), (0.1, 1.08), (0.24, 0.85), (0.5, 0.95)])
    tronco("normal", [(0, 1.0), (0.14, 1.04), (0.3, 1.0), (0.5, 1.0)], [(0, 1.0), (0.14, 1.1), (0.26, 1.14), (0.4, 1.02), (0.5, 1.0)], [(0, 1.08), (0.2, 1.0), (0.5, 1.0)])
    # casco da tartaruga: cúpula com placas e borda
    clear()
    ball(mat("cor_casco", (0.42, 0.29, 0.13)), (0, -0.13, 0.31), (0.225, 0.125, 0.25), seg=28)
    ring(mat("cor_borda", (0.86, 0.72, 0.4)), (0, -0.12, 0.31), 0.225, 0.026, (82, 0, 0))
    bpy.context.active_object.scale = (1, 1, 1.12)
    bpy.context.active_object.location = (0, 0, -0.037)
    bpy.ops.object.transform_apply(location=True, scale=True)
    hexs = [(0, 0)] + [(math.cos(k * math.pi / 3 + 0.52) * 0.125, math.sin(k * math.pi / 3 + 0.52) * 0.135) for k in range(6)]
    for x, z in hexs:
        d = math.sqrt(max(0.0, 1 - (x / 0.225) ** 2 - (z / 0.25) ** 2))
        lathe(mat("cor_placa", (0.6, 0.44, 0.2)), [(0, 0.016), (0.034, 0.014), (0.05, 0.0), (0.05, -0.02)], (x, -0.13 - 0.125 * d, 0.31 + z), (90 - z * 260 * -1, 0, -x * 330 * -1), steps=6)
    save("casco")


def pe_chato(o, z0=-0.07):
    for v in o.data.vertices:
        v.co.z = max(v.co.z, z0)
    return o


def membros():
    # --- mãos: origem no pulso, dedos para baixo, polegar para a frente
    def palma(extra, r=1.0):
        return [((0, 0, 0.0), 0.034), ((0, 0.0, -0.03), (0.036 * r, 0.043, 0.04)), ((0, 0.0, -0.06), (0.033 * r, 0.046, 0.034))] + extra
    polegar = chain([(0, 0.035, -0.035), (0, 0.062, -0.062), (0, 0.066, -0.082)], [0.019, 0.018, 0.016], 4)
    clear()
    dedos = []
    for k, (y, l) in enumerate(((-0.03, 0.03), (0.0, 0.04), (0.03, 0.034))):
        dedos += chain([(0, y, -0.075), (0, y * 1.15, -0.082 - l)], [0.0195, 0.0185], 4)
    blob("p", mat("pele", GREY), palma(dedos + polegar), voxel=0.0055, it=3)
    save("mao_pata")
    clear()
    blob("p", mat("pele", GREY), palma([]), voxel=0.007, it=3)
    for y in (-0.021, 0.021):
        blob("p", mat("cor_casco", CASCO), chain([(0, y, -0.075), (0, y * 1.1, -0.112)], [(0.03, 0.02, 0.022), (0.034, 0.0215, 0.012)], 5), voxel=0.006, it=2)
    save("mao_casco")
    clear()
    pen = []
    for y, l in ((-0.034, 0.06), (-0.004, 0.08), (0.026, 0.062)):
        pen += chain([(0, y * 0.7, -0.06), (0, y * 1.25, -0.075 - l)], [(0.015, 0.023, 0.03), (0.009, 0.017, 0.024)], 6)
    blob("p", mat("pele", GREY), palma(pen + polegar, 0.8), voxel=0.0055, it=3)
    save("mao_pena")
    for nome, l, ptas in (("garra", 0.075, (-0.028, 0.0, 0.028)), ("escama", 0.026, (-0.03, 0.0, 0.03))):
        clear()
        d = []
        for y in ptas:
            d += chain([(0, y, -0.072), (0, y * 1.1, -0.1)], [0.0185, 0.0165], 4)
            blob("p", mat("cor_garra", GARRA), chain([(0, y * 1.1, -0.104), (0, y * 1.15 + l * 0.1, -0.11 - l * 0.6), (0, y * 1.1 + l * 0.42, -0.112 - l)], [0.011, 0.0085, 0.003], 7), voxel=0.0035, it=1)
        blob("p", mat("pele", GREY), palma(d + ([] if nome == "garra" else polegar)), voxel=0.0055, it=3)
        save("mao_" + nome)
    clear()
    d = []
    for y in (-0.055, 0.0, 0.055):
        d += chain([(0, y * 0.4, -0.05), (0, y, -0.115)], [0.013, 0.011], 6) + [((0, y * 1.03, -0.12), 0.0195)]
    d += [((0, 0, -0.07), (0.009, 0.04, 0.03))]
    blob("p", mat("pele", GREY), palma(d + chain([(0, 0.03, -0.03), (0, 0.075, -0.05)], [0.013, 0.018], 5), 0.8), voxel=0.005, it=2)
    save("mao_ra")

    # --- pés: origem no tornozelo, sola em z = -0,07, bico em +Y
    clear()
    toes = [((x, 0.1 + (0.012 if x == 0 else 0), -0.044), (0.027, 0.032, 0.027)) for x in (-0.041, 0.0, 0.041)]
    pe_chato(blob("p", mat("pele", GREY), [((0, 0, 0), (0.052, 0.052, 0.05)), ((0, 0.03, -0.032), (0.063, 0.085, 0.042))] + toes, voxel=0.008, it=3))
    save("pe_pata")
    clear()
    pe_chato(blob("p", mat("pele", GREY), [((0, 0, 0), (0.052, 0.052, 0.05)), ((0, 0.03, -0.032), (0.062, 0.085, 0.042))] + toes, voxel=0.008, it=3))
    for x in (-0.043, 0.0, 0.043):
        blob("p", mat("cor_garra", GARRA), chain([(x, 0.125 + (0.012 if x == 0 else 0), -0.042), (x * 1.05, 0.165 + (0.012 if x == 0 else 0), -0.062)], [0.0125, 0.003], 7), voxel=0.004, it=1)
    save("pe_garra")
    clear()
    blob("p", mat("pele", GREY), [((0, 0, 0), (0.054, 0.054, 0.05)), ((0, 0.018, -0.02), (0.056, 0.064, 0.03))], voxel=0.009, it=3)
    for x in (-0.029, 0.029):
        pe_chato(blob("p", mat("cor_casco", CASCO), chain([(x * 0.85, 0.02, -0.036), (x, 0.055, -0.052)], [(0.03, 0.05, 0.022), (0.031, 0.052, 0.024)], 5), voxel=0.007, it=2))
    save("pe_casco")
    clear()
    p = [((0, 0, 0), 0.026), ((0, 0.01, -0.045), (0.032, 0.036, 0.026))]
    for x in (-0.062, 0.0, 0.062):
        p += chain([(0, 0.02, -0.05), (x, 0.125 - abs(x) * 0.25, -0.056)], [0.021, 0.0165], 7)
    p += chain([(0, 0, -0.05), (0, -0.06, -0.058)], [0.02, 0.013], 5)
    pe_chato(blob("p", mat("cor_pe", PE), p, voxel=0.006, it=2))
    for x in (-0.062, 0.0, 0.062):
        ball(mat("cor_unha", (0.35, 0.2, 0.1)), (x * 1.1, 0.142 - abs(x) * 0.25, -0.06), (0.008, 0.015, 0.008), seg=10)
    save("pe_ave")
    clear()
    p = [((0, 0, 0), 0.045), ((0, 0.03, -0.045), (0.05, 0.065, 0.024))]
    for x in (-0.075, 0.0, 0.075):
        p += chain([(x * 0.3, 0.03, -0.052), (x, 0.15 - abs(x) * 0.3, -0.058)], [0.017, 0.013], 7) + [((x, 0.155 - abs(x) * 0.3, -0.056), 0.021)]
    p += [((0, 0.085, -0.06), (0.05, 0.05, 0.008))]
    pe_chato(blob("p", mat("pele", GREY), p, voxel=0.006, it=2))
    save("pe_ra")
    clear()   # canela fina de ave, com penas em cima
    tube(mat("cor_pe", PE), [(0, 0, 0.0), (0, 0.004, -0.13), (0, 0, -0.27)], 0.021)
    blob("p", mat("calca", GREY), [((0, 0, 0.02), (0.056, 0.056, 0.05)), ((0, 0, -0.03), (0.046, 0.046, 0.05))], voxel=0.01, it=2)
    save("canela_ave")


def rabo(name, base, pts, rad, faixa=None, voxel=0.008, it=3, extra=None, n=9):
    """Rabo liso: faixa = [(de, até, material)] (0 na base, 1 na ponta)."""
    clear()
    ch = chain(pts, rad, n)
    o = blob("p", mat(base, GREY), ch, voxel=voxel, it=it)
    if faixa:   # t contínuo ao longo do rabo: a borda de cada listra sai lisa
        cs = [C.Vector(c) for c, _ in ch]
        ac = [0.0]
        for a, b in zip(cs, cs[1:]):
            ac.append(ac[-1] + (b - a).length)

        def pos(v):
            best = (9, 0)
            for i, (a, b) in enumerate(zip(cs, cs[1:])):
                d = b - a
                t = max(0.0, min(1.0, (v - a).dot(d) / max(d.dot(d), 1e-9)))
                best = min(best, ((a + d * t - v).length, ac[i] + d.length * t))
            return best[1] / ac[-1]
        for t0, t1, m in faixa:
            C.pintar(o, mat(*m), lambda v: min(pos(v) - t0, t1 - pos(v)))
    if extra:
        extra()
    save("rabo_" + name)


def rabos():
    rabo("raccoon", "pele", [(0, -0.1, 0.08), (0.08, -0.2, 0.06), (0.2, -0.27, 0.12), (0.27, -0.28, 0.26), (0.25, -0.27, 0.38)], [0.045, 0.07, 0.082, 0.075, 0.028],
         [(a, a + 0.11, ("cor_escuro", (0.13, 0.13, 0.16))) for a in (0.17, 0.38, 0.59)] + [(0.8, 2, ("cor_escuro", (0.13, 0.13, 0.16)))], voxel=0.007)
    rabo("cat", "pele", [(0, -0.1, 0.08), (0.04, -0.21, 0.04), (0.13, -0.29, 0.1), (0.17, -0.27, 0.25), (0.12, -0.26, 0.38), (0.17, -0.28, 0.47)], [0.034, 0.032, 0.031, 0.03, 0.03, 0.027], voxel=0.007)
    rabo("critter", "pele", [(0, -0.1, 0.08), (0.05, -0.2, 0.05), (0.16, -0.28, 0.12), (0.25, -0.28, 0.27), (0.25, -0.25, 0.42)], [0.035, 0.06, 0.1, 0.105, 0.018],
         [(0.72, 2, ("cor_ponta", (1.0, 0.92, 0.78)))])
    for nome, tufo in (("lion", (0.4, 0.17, 0.06)), ("donkey", (0.16, 0.14, 0.16))):
        rabo(nome, "pele", [(0, -0.1, 0.09), (0.03, -0.22, 0.12), (0.1, -0.3, 0.06), (0.18, -0.32, 0.12)], [0.024, 0.02, 0.018, 0.018], voxel=0.006,
             extra=lambda c=tufo: blob("p", mat("cor_tufo", c), [((0.19, -0.325, 0.14), 0.04), ((0.205, -0.33, 0.175), 0.034), ((0.19, -0.325, 0.21), 0.016), ((0.23, -0.33, 0.19), 0.014), ((0.17, -0.335, 0.19), 0.014)], voxel=0.007, it=2))

    def espinhos():
        for k in range(8):
            t = k / 7
            x, y, z = math.sin(t * 2.2) * 0.15, -0.13 - t * 0.38, 0.07 - t * 0.05
            C.blob("p", mat("cor_espinho", (0.12, 0.34, 0.17)), chain([(x, y, z + 0.09 * (1 - t * 0.8)), (x, y - 0.015, z + 0.09 * (1 - t * 0.8) + 0.045 * (1.1 - t * 0.6))], [(0.012, 0.024, 0.02), 0.004], 5), voxel=0.005, it=1)
    rabo("gator", "pele", [(math.sin(t / 8 * 2.2) * 0.15, -0.09 - t / 8 * 0.42, 0.07 - t / 8 * 0.05) for t in range(9)], [(0.11 * (1 - t / 8 * 0.85), 0.05, 0.095 * (1 - t / 8 * 0.85)) for t in range(9)], extra=espinhos, n=3)
    rabo("pig", "pele", [(math.cos(a) * 0.036, -0.12 - k * 0.0065, 0.14 + math.sin(a) * 0.036) for k in range(15) for a in [k / 14 * math.pi * 3.2]], [0.0145 - k * 0.0004 for k in range(15)], voxel=0.0045, it=2, n=2)
    rabo("dog", "pele", [(0, -0.1, 0.1), (0.01, -0.18, 0.17), (0.03, -0.2, 0.28), (0.05, -0.14, 0.34), (0.06, -0.1, 0.29)], [0.036, 0.036, 0.04, 0.035, 0.018], [(0.75, 2, ("cor_ponta", (1, 0.9, 0.72)))], voxel=0.007)
    rabo("tortoise", "pele", [(0, -0.12, 0.05), (0, -0.22, 0.01), (0.01, -0.26, 0.03)], [0.034, 0.024, 0.008], voxel=0.006)
    rabo("bulldog", "pele", [(0, -0.12, 0.11), (0, -0.165, 0.15)], [0.032, 0.026], voxel=0.006)
    rabo("hippo", "pele", [(0, -0.12, 0.1), (0, -0.19, 0.08), (0.01, -0.21, 0.03)], [0.026, 0.02, 0.022], voxel=0.006)
    rabo("sloth", "pele", [(0, -0.12, 0.08), (0, -0.17, 0.09)], [0.04, 0.03], voxel=0.007)
    clear()   # pompom de lã
    blob("p", mat("cor_la", (0.99, 0.95, 0.88)), [((0, -0.15, 0.11), 0.05)] + [((math.cos(a) * 0.04, -0.165 - 0.02 * (k % 2), 0.11 + math.sin(a) * 0.04), 0.032) for k in range(7) for a in [k * 2 * math.pi / 7]], voxel=0.007, it=1)
    save("rabo_sheep")
    # rabinho peludo levantado, com pluma clara na ponta
    rabo("chihuahua", "pele", [(0, -0.1, 0.1), (0.02, -0.17, 0.17), (0.05, -0.18, 0.27), (0.1, -0.13, 0.35), (0.16, -0.09, 0.33)], [0.03, 0.038, 0.055, 0.05, 0.012], [(0.62, 2, ("cor_ponta", (0.96, 0.86, 0.72)))], voxel=0.007)
    clear()   # pompom do coelho
    blob("p", mat("cor_pompom", (1, 0.98, 0.97)), [((0, -0.155, 0.1), 0.05)] + [((math.cos(a) * 0.036, -0.172 - 0.018 * (k % 2), 0.1 + math.sin(a) * 0.036), 0.027) for k in range(8) for a in [k * 2 * math.pi / 8]] + [((0, -0.2, 0.1), 0.022)], voxel=0.006, it=1)
    save("rabo_rabbit")
    def macio(P, R, n=5):   # curva suave pelos pontos (Catmull-Rom), sem quina
        T = lambda r: r if isinstance(r, tuple) else (r, r, r)
        Q = [tuple(p) + T(r) for p, r in zip(P, R)]
        Q = [Q[0]] + Q + [Q[-1]]
        out = []
        for i in range(1, len(Q) - 2):
            for k in range(n + (i == len(Q) - 3)):
                t = k / n
                out.append([0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3) for a, b, c, d in zip(*Q[i - 1:i + 3])])
        return [tuple(q[:3]) for q in out], [tuple(max(0.004, x) for x in q[3:]) for q in out]
    # rabão do esquilo: nasce fino, sobe cheio nas costas e enrola para fora na ponta
    P, R = macio([(0, -0.1, 0.06), (0.0, -0.2, 0.03), (0.0, -0.295, 0.1), (0.0, -0.29, 0.26), (0.0, -0.29, 0.42), (0.0, -0.37, 0.53), (0.0, -0.475, 0.5), (0.0, -0.47, 0.42)],
                 [0.036, (0.06, 0.06, 0.055), (0.09, 0.08, 0.08), (0.118, 0.09, 0.1), (0.128, 0.095, 0.1), (0.118, 0.088, 0.085), (0.085, 0.062, 0.062), (0.035, 0.03, 0.03)])
    rabo("squirrel", "pele", P, R, [(0.7, 2, ("cor_ponta", (1.0, 0.86, 0.62)))], voxel=0.0085, it=4, n=3)
    # rabo comprido e gordo do leopardo-das-neves, com anéis e ponta escura
    esc = ("cor_pinta", (0.13, 0.12, 0.14))
    P, R = macio([(0, -0.1, 0.08), (0.06, -0.23, 0.02), (0.18, -0.3, 0.07), (0.25, -0.3, 0.2), (0.22, -0.27, 0.34), (0.27, -0.27, 0.46), (0.36, -0.28, 0.45)], [0.045, 0.056, 0.063, 0.066, 0.066, 0.06, 0.04])
    rabo("snowleopard", "pele", P, R, [(a, a + 0.04, esc) for a in (0.17, 0.28, 0.39, 0.5, 0.61, 0.72)] + [(0.84, 2, esc)], voxel=0.0075, n=3)
    clear()   # rabo do pato: penas curtas para cima e o cachinho do marreco
    for k in range(3):
        x = (k - 1) * 0.045
        blob("p", mat("cor_pena", (0.96, 0.95, 0.92)), chain([(x * 0.5, -0.1, 0.1), (x, -0.19, 0.13), (x * 1.3, -0.25, 0.2 - abs(x) * 0.4)], [0.03, (0.034, 0.03, 0.024), 0.008], 7), voxel=0.007, it=2)
    blob("p", mat("cor_cacho", (0.1, 0.12, 0.12)), chain([(0, -0.17, 0.14), (0, -0.21, 0.2), (0, -0.185, 0.245), (0, -0.155, 0.225), (0, -0.17, 0.2)], [0.02, 0.016, 0.014, 0.011, 0.007], 8), voxel=0.0055, it=1)
    save("rabo_duck")
    # rabinho fino e espetado da salsicha
    rabo("dachshund", "pele", [(0, -0.1, 0.1), (0.01, -0.19, 0.13), (0.03, -0.27, 0.2), (0.06, -0.32, 0.29)], [0.032, 0.026, 0.021, 0.007], voxel=0.006)
    # rabo comprido que sobe e enrola na ponta
    rabo("monkey", "pele", [(0.0, -0.1, 0.09), (0.0029, -0.1218, 0.0807), (0.0069, -0.1531, 0.0669), (0.0124, -0.1879, 0.0546), (0.02, -0.22, 0.05), (0.0309, -0.2501, 0.0541), (0.0444, -0.2806, 0.0638), (0.0582, -0.3084, 0.0791), (0.07, -0.33, 0.1), (0.0801, -0.3445, 0.1289), (0.0894, -0.3537, 0.165), (0.0965, -0.3586, 0.2036), (0.1, -0.36, 0.24), (0.0995, -0.3565, 0.2748), (0.0956, -0.3481, 0.31), (0.089, -0.3382, 0.3427), (0.08, -0.33, 0.37), (0.0679, -0.3238, 0.392), (0.0528, -0.3181, 0.41), (0.0363, -0.3134, 0.423), (0.02, -0.31, 0.43), (0.0027, -0.3086, 0.4298), (-0.0159, -0.3087, 0.4231), (-0.0329, -0.3095, 0.4124), (-0.045, -0.31, 0.4), (-0.0516, -0.31, 0.3843), (-0.0544, -0.31, 0.3647), (-0.0537, -0.31, 0.3453), (-0.05, -0.31, 0.33), (-0.0418, -0.31, 0.3191), (-0.0294, -0.31, 0.3106), (-0.016, -0.31, 0.3056), (-0.005, -0.31, 0.305), (0.0032, -0.31, 0.3114), (0.0103, -0.31, 0.3234), (0.016, -0.31, 0.3363), (0.02, -0.31, 0.345)],
         [0.03 - 0.014 * k / 37 for k in range(37)], voxel=0.006)
    # aves: leque de penas
    for nome, cores, L, up in (("chicken", None, 0.2, 0.9), ("toucan", ((0.1, 0.1, 0.14), (0.85, 0.12, 0.12)), 0.22, -0.55), ("owl", None, 0.14, -0.35)):
        clear()
        for k in range(5):
            a = (k - 2) * 0.3
            d = (math.sin(a) * L, -math.cos(a) * L * math.cos(up), L * math.sin(up) * math.cos(a * 0.7))
            c0 = (0.012 * (k - 2), -0.1, 0.1)
            m = mat("pele", GREY) if cores is None else mat("cor_%d" % (k % 2), cores[k % 2])
            blob("p", m, chain([c0, (c0[0] + d[0] * 0.6, c0[1] + d[1] * 0.6, c0[2] + d[2] * 0.6 + 0.02), (c0[0] + d[0], c0[1] + d[1], c0[2] + d[2])], [0.022, (0.034, 0.03, 0.036), 0.016], 6), voxel=0.007, it=2)
        save("rabo_" + nome)


if __name__ == "__main__":
    part = sys.argv[-1]
    for n, f in (("troncos", troncos), ("membros", membros), ("rabos", rabos)):
        if part == n or part not in ("troncos", "membros", "rabos"):
            f()
