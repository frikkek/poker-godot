"""Corpos dos bichos: troncos de formatos diferentes, mãos, pés e rabos de cada espécie (peças lisas, sem emenda).
Uso: "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_corpos.py [-- troncos|membros|rabos]
Saída: poker/assets/models/corpo_<peça>.glb. Materiais "pele", "camisa", "calca", "gola", "claro" recebem a cor do boneco
no toon.gd; os que começam com "cor_" ficam com a cor daqui. Mesmas medidas do blender_corpo.py.
"""
import math
import os
import sys
import time
import bpy
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_cabecas as C
from blender_cabecas import lathe, mat, ball, tube, ring, blob, chain, join, clear

GREY = (0.7, 0.7, 0.7)
CASCO, GARRA, PE = (0.2, 0.15, 0.14), (0.93, 0.88, 0.74), (1.0, 0.5, 0.12)


def save(name, ossos=False):
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    if not ossos:
        join(name, objs)
    for q in bpy.context.scene.objects:
        if q.type == "MESH":
            C.alisa_normais(q, 8)
    for vez in range(12):   # o Windows às vezes segura o arquivo por um instante
        try:
            bpy.ops.export_scene.gltf(filepath=os.path.join(C.OUT, "corpo_%s.glb" % name), export_format="GLB", export_apply=not ossos, export_animations=False)
            break
        except RuntimeError:
            if vez == 11:
                raise
            time.sleep(0.5)
    print("ok", name, len(objs[0].data.polygons), "faces")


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


SO = sys.argv[-1].split(",") if "rabos" in sys.argv and sys.argv[-1] != "rabos" else []   # -- rabos dog,cat = só estes


def rabo(name, base, pts, rad, faixa=None, voxel=0.008, it=3, extra=None, n=9):
    """Rabo liso: faixa = [(de, até, material)] (0 na base, 1 na ponta)."""
    if SO and name not in SO:
        return
    clear()
    if n == 9 and len(pts) > 2:   # nunca ligar os pontos com retas: o rabo fica com quina
        pts, rad = macio(pts, rad)
        n = 3
    ch = chain(pts, rad, n)
    o = blob("p", mat(base, GREY), ch, voxel=voxel, it=it)
    if True:   # t contínuo ao longo do rabo: a borda de cada listra sai lisa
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
        for t0, t1, m in faixa or ():
            C.pintar(o, mat(*m), lambda v: min(pos(v) - t0, t1 - pos(v)))
    if extra:
        extra()
    # corrente de vértebras: v0 presa no quadril, cada osso começa onde o anterior acaba; o jogo move em rabo.gd
    bpy.ops.object.select_all(action="DESELECT")
    for q in bpy.context.scene.objects:
        if q.type == "MESH":
            q.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.join()
    ts = [pos(v.co) for v in o.data.vertices]
    nb = max(2, min(11, round(ac[-1] / 0.045)))

    def em(t):   # ponto da linha do meio em t (0..1)
        q = t * ac[-1]
        for i, (a, b) in enumerate(zip(cs, cs[1:])):
            if q <= ac[i + 1] or i == len(cs) - 2:
                return a.lerp(b, max(0.0, min(1.0, (q - ac[i]) / max(1e-6, ac[i + 1] - ac[i]))))
    arm = bpy.data.armatures.new("Ossos")
    ao = bpy.data.objects.new("Ossos", arm)
    bpy.context.collection.objects.link(ao)
    bpy.context.view_layer.objects.active = ao
    bpy.ops.object.mode_set(mode="EDIT")
    for k in range(nb + 1):   # o último é só a pontinha
        eb = arm.edit_bones.new("v%d" % k)
        eb.head = em(k / nb)
        eb.tail = eb.head + C.Vector((0, 0, 0.03))
    bpy.ops.object.mode_set(mode="OBJECT")
    gr = [o.vertex_groups.new(name="v%d" % k) for k in range(nb + 1)]
    viz = [[] for _ in ts]
    for e in o.data.edges:
        viz[e.vertices[0]].append(e.vertices[1])
        viz[e.vertices[1]].append(e.vertices[0])
    for _ in range(12):   # a posição ao longo do rabo muda aos poucos: onde a ponta enrolada encosta no meio, a malha não rasga
        ts = [(t + sum(ts[j] for j in w)) / (1 + len(w)) for t, w in zip(ts, viz)]
    for v, t in zip(o.data.vertices, ts):   # três vértebras dividem cada ponto (curva lisa, sem quina)
        u = max(0.0, min(nb - 1e-4, t * nb - 0.5)) + 0.5
        i, f = int(u), u - int(u)
        for q, w in ((i - 1, 0.5 * (1 - f) ** 2), (i, 0.5 + f * (1 - f)), (i + 1, 0.5 * f * f)):
            if w > 0.001:
                gr[max(0, min(nb, q))].add([v.index], w, "ADD")
    o.parent = ao
    o.modifiers.new("a", "ARMATURE").object = ao
    save("rabo_" + name, True)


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


RAIZ = [(0, -0.07, 0.085), (0, -0.13, 0.056)]   # fim da coluna (sacro), logo acima do bumbum: todo rabo com ossos nasce aqui, no meio, descendo


def rabos():
    rabo("raccoon", "pele", RAIZ + [(0, -0.2, 0.035), (0.05, -0.275, 0.06), (0.13, -0.315, 0.17), (0.18, -0.31, 0.3), (0.17, -0.29, 0.4)], [0.05, 0.046, 0.058, 0.074, 0.08, 0.07, 0.026],
         [(a, a + 0.11, ("cor_escuro", (0.13, 0.13, 0.16))) for a in (0.17, 0.38, 0.59)] + [(0.8, 2, ("cor_escuro", (0.13, 0.13, 0.16)))], voxel=0.007)
    rabo("cat", "pele", RAIZ + [(0, -0.2, 0.025), (0.045, -0.275, 0.045), (0.11, -0.31, 0.15), (0.125, -0.285, 0.29), (0.11, -0.28, 0.39), (0.16, -0.3, 0.47)], [0.045, 0.037, 0.033, 0.032, 0.031, 0.03, 0.03, 0.026], voxel=0.007)
    # raposa: vassoura que nasce fina, desce baixa atrás das pernas e volta a subir na ponta clara
    P, R = macio(RAIZ + [(0, -0.2, 0.02), (0.035, -0.295, -0.03), (0.09, -0.39, -0.015), (0.13, -0.465, 0.085), (0.14, -0.49, 0.17)], [0.046, 0.042, 0.056, 0.086, 0.1, 0.072, 0.016])
    rabo("critter", "pele", P, R, [(0.7, 2, ("cor_ponta", (1.0, 0.92, 0.78)))], n=3)
    # loba: rabo cheio e comprido, caindo atrás do vestido, ponta mais clara
    P, R = macio(RAIZ + [(0, -0.2, 0.025), (0.015, -0.28, -0.03), (0.045, -0.35, -0.1), (0.085, -0.41, -0.12), (0.12, -0.445, -0.06)], [0.046, 0.042, 0.056, 0.076, 0.078, 0.054, 0.012])
    rabo("wolf", "pele", P, R, [(0.88, 2, ("cor_ponta", (0.8, 0.79, 0.84)))], n=3)
    # leão e burro: rabo fino que cai da garupa, com o tufo pendurado na ponta (o do leão faz um S e vira para cima)
    for nome, tufo, PT in (("lion", (0.4, 0.17, 0.06), RAIZ + [(0, -0.185, 0.02), (0.025, -0.24, -0.05), (0.075, -0.3, -0.115), (0.14, -0.35, -0.12), (0.19, -0.38, -0.05)]),
                           ("donkey", (0.16, 0.14, 0.16), RAIZ + [(0, -0.17, 0.015), (0.01, -0.195, -0.05), (0.02, -0.212, -0.125)])):
        P, R = macio(PT, [0.036, 0.027, 0.02] + [0.017] * (len(PT) - 3))
        u, w = C.Vector(P[-1]), (C.Vector(P[-1]) - C.Vector(P[-3])).normalized()
        rabo(nome, "pele", P, R, voxel=0.006, n=3, extra=lambda c=tufo, u=u, w=w: blob("p", mat("cor_tufo", c), chain([tuple(u - w * 0.012), tuple(u + w * 0.03), tuple(u + w * 0.075), tuple(u + w * 0.115)], [0.02, 0.041, 0.034, 0.006], 7), voxel=0.006, it=2))

    # cavalo: rabo de crina, cheio, que sai alto e cai solto até o meio da canela
    P, R = macio([(0, -0.07, 0.085), (0, -0.14, 0.075), (0.01, -0.205, 0.035), (0.025, -0.24, -0.06), (0.04, -0.24, -0.15), (0.055, -0.225, -0.21)], [0.026, 0.034, 0.045, 0.05, 0.036, 0.008])
    def crina():   # mechas compridas por cima da massa, cada uma acabando numa altura: parece pelo caindo, não salsicha
        for k in range(9):
            a = k * 2 * math.pi / 9 + 0.3
            fim = len(P) - 1 - (k * 5) % 4
            q = []
            for i in range(3, fim + 1, 2):
                u = i / (len(P) - 1)
                f = 0.026 + 0.03 * math.sin(math.pi * min(1, u * 1.05)) + 0.02 * max(0, u - 0.8)
                q.append((P[i][0] + math.cos(a) * f, P[i][1] + math.sin(a) * f * (0.8 if u > 0.4 else 0.3), P[i][2] + (math.sin(a) * f if u < 0.4 else 0) - 0.05 * max(0, u - 0.9)))
            m = len(q)
            blob("p", mat("cor_crina2", (0.62, 0.27, 0.1)) if k % 3 == 0 else mat("cor_crina", (0.8, 0.38, 0.15)), chain(q, [0.004 + 0.0165 * math.sin(math.pi * min(1, 0.12 + 0.88 * j / (m - 1))) ** 0.7 for j in range(m)], 5), voxel=0.0055, it=2)
    rabo("horse", "pele", P, R, [(0.1, 2, ("cor_crina", (0.8, 0.38, 0.15)))], n=3, extra=crina)

    # jacaré: a raiz é quase da largura do quadril, continua a linha das costas, desce até o chão e deita a ponta (referência: jacarés em pé)
    PJ, RJ = macio([(0, -0.06, 0.045), (0.0, -0.145, 0.0), (0.015, -0.245, -0.09), (0.055, -0.36, -0.185), (0.125, -0.485, -0.265), (0.21, -0.6, -0.298), (0.285, -0.65, -0.312)],
                   [(0.078, 0.055, 0.07), (0.068, 0.056, 0.066), (0.057, 0.052, 0.058), (0.046, 0.044, 0.046), (0.034, 0.033, 0.034), (0.022, 0.022, 0.022), 0.011])

    def espinhos():
        for k in range(9):
            i = 2 + round(k * (len(PJ) - 5) / 8)
            q, t = C.Vector(PJ[i]), (C.Vector(PJ[i + 1]) - C.Vector(PJ[i - 1])).normalized()
            cima = (C.Vector((0, 0, 1)) - t * t.z).normalized()
            e, a = 1.1 - 0.075 * k, q + cima * (RJ[i][2] * 0.92)
            C.blob("p", mat("cor_espinho", (0.12, 0.34, 0.17)), chain([tuple(a), tuple(a + (cima - t * 0.0 + t * 0.35).normalized() * 0.046 * e)], [(0.013, 0.022, 0.02), 0.004], 5), voxel=0.005, it=1)
    rabo("gator", "pele", PJ, RJ, extra=espinhos, n=3)
    rabo("pig", "pele", [(math.cos(a) * 0.036 * min(1, k / 3), -0.1 - k * 0.0075, 0.075 + math.sin(a) * 0.036 * min(1, k / 3)) for k in range(15) for a in [k / 14 * math.pi * 3.2]], [0.0145 - k * 0.0004 for k in range(15)], voxel=0.0045, it=2, n=2)
    rabo("dog", "pele", RAIZ + [(0, -0.19, 0.075), (0.015, -0.225, 0.17), (0.035, -0.205, 0.28), (0.05, -0.145, 0.33), (0.06, -0.105, 0.28)], [0.045, 0.04, 0.036, 0.038, 0.04, 0.034, 0.018], [(0.75, 2, ("cor_ponta", (1, 0.9, 0.72)))], voxel=0.007)
    rabo("tortoise", "pele", RAIZ + [(0, -0.2, 0.012), (0.004, -0.25, 0.008)], [0.042, 0.036, 0.022, 0.008], voxel=0.006)
    rabo("bulldog", "pele", [(0, -0.09, 0.07), (0, -0.13, 0.072), (0, -0.168, 0.095)], [0.038, 0.032, 0.026], voxel=0.006)
    rabo("hippo", "pele", RAIZ + [(0, -0.17, 0.02), (0.006, -0.19, -0.025)], [0.036, 0.027, 0.019, 0.02], voxel=0.006)
    rabo("sloth", "pele", [(0, -0.09, 0.07), (0, -0.165, 0.045)], [0.04, 0.03], voxel=0.007)
    clear()   # pompom de lã
    blob("p", mat("cor_la", (0.99, 0.95, 0.88)), [((0, -0.15, 0.075), 0.05)] + [((math.cos(a) * 0.04, -0.165 - 0.02 * (k % 2), 0.075 + math.sin(a) * 0.04), 0.032) for k in range(7) for a in [k * 2 * math.pi / 7]], voxel=0.007, it=1)
    save("rabo_sheep")
    # rabinho peludo levantado, com pluma clara na ponta
    rabo("chihuahua", "pele", RAIZ + [(0, -0.18, 0.085), (0.015, -0.205, 0.17), (0.045, -0.19, 0.265), (0.09, -0.14, 0.34), (0.14, -0.1, 0.33)], [0.038, 0.032, 0.032, 0.04, 0.054, 0.048, 0.012], [(0.62, 2, ("cor_ponta", (0.96, 0.86, 0.72)))], voxel=0.007)
    clear()   # pompom do coelho
    blob("p", mat("cor_pompom", (1, 0.98, 0.97)), [((0, -0.155, 0.07), 0.05)] + [((math.cos(a) * 0.036, -0.172 - 0.018 * (k % 2), 0.07 + math.sin(a) * 0.036), 0.027) for k in range(8) for a in [k * 2 * math.pi / 8]] + [((0, -0.2, 0.07), 0.022)], voxel=0.006, it=1)
    save("rabo_rabbit")
    # rabão do esquilo: nasce fino, sobe cheio nas costas e enrola para fora na ponta
    P, R = macio([(0, -0.07, 0.08), (0.0, -0.18, 0.035), (0.0, -0.29, 0.09), (0.0, -0.29, 0.25), (0.0, -0.29, 0.41), (0.0, -0.37, 0.52), (0.0, -0.475, 0.49), (0.0, -0.47, 0.41)],
                 [0.046, (0.056, 0.056, 0.05), (0.09, 0.08, 0.08), (0.118, 0.09, 0.1), (0.128, 0.095, 0.1), (0.118, 0.088, 0.085), (0.085, 0.062, 0.062), (0.035, 0.03, 0.03)])
    rabo("squirrel", "pele", P, R, [(0.7, 2, ("cor_ponta", (1.0, 0.86, 0.62)))], voxel=0.0085, it=4, n=3)
    # rabo comprido e gordo do leopardo-das-neves, com anéis e ponta escura
    esc = ("cor_pinta", (0.13, 0.12, 0.14))
    P, R = macio(RAIZ + [(0, -0.21, 0.03), (0.05, -0.29, 0.045), (0.13, -0.325, 0.14), (0.165, -0.31, 0.27), (0.16, -0.29, 0.39), (0.23, -0.3, 0.475), (0.31, -0.3, 0.46)], [0.054, 0.05, 0.055, 0.061, 0.065, 0.066, 0.065, 0.058, 0.038])
    rabo("snowleopard", "pele", P, R, [(a, a + 0.04, esc) for a in (0.17, 0.28, 0.39, 0.5, 0.61, 0.72)] + [(0.84, 2, esc)], voxel=0.0075, n=3)
    # rato: rabo comprido e pelado, afinando sem parar até a ponta, com anéis de escama (só a raiz tem pelo)
    P, R = macio(RAIZ + [(0, -0.2, 0.02), (0.02, -0.29, -0.03), (0.08, -0.385, -0.03), (0.16, -0.435, 0.04), (0.2, -0.43, 0.15), (0.17, -0.41, 0.25), (0.21, -0.42, 0.33)], [0.042, 0.032, 0.026, 0.023, 0.0205, 0.018, 0.015, 0.0115, 0.006])
    pk, an = ("cor_rabo_rato", (0.92, 0.62, 0.6)), ("cor_anel_rato", (0.82, 0.5, 0.5))
    rabo("rat", "pele", P, R, [(0.1, 2, pk)] + [(0.13 + k * 0.045, 0.142 + k * 0.045, an) for k in range(19)], voxel=0.0052, it=2, n=3)
    # pantera: rabo comprido e grosso, igual do começo ao fim, com manchas fantasma e ponta escura
    mf = ("cor_mancha_p", (0.83, 0.25, 0.5))
    P, R = macio(RAIZ + [(0, -0.2, 0.022), (0.03, -0.285, 0.0), (0.095, -0.345, 0.07), (0.13, -0.335, 0.2), (0.115, -0.31, 0.33), (0.165, -0.315, 0.43), (0.25, -0.32, 0.445)], [0.046, 0.04, 0.037, 0.037, 0.037, 0.037, 0.036, 0.036, 0.026])
    rabo("panther", "pele", P, R, [(a, a + 0.035, mf) for a in (0.24, 0.36, 0.48, 0.6, 0.72)] + [(0.86, 2, mf)], voxel=0.0068, n=3)
    clear()   # rabo do pato: penas curtas para cima e o cachinho do marreco
    for k in range(3):
        x = (k - 1) * 0.045
        blob("p", mat("cor_pena", (0.96, 0.95, 0.92)), chain([(x * 0.5, -0.1, 0.1), (x, -0.19, 0.13), (x * 1.3, -0.25, 0.2 - abs(x) * 0.4)], [0.03, (0.034, 0.03, 0.024), 0.008], 7), voxel=0.007, it=2)
    blob("p", mat("cor_cacho", (0.1, 0.12, 0.12)), chain([(0, -0.17, 0.14), (0, -0.21, 0.2), (0, -0.185, 0.245), (0, -0.155, 0.225), (0, -0.17, 0.2)], [0.02, 0.016, 0.014, 0.011, 0.007], 8), voxel=0.0055, it=1)
    save("rabo_duck")
    # rabinho fino e espetado da salsicha
    rabo("dachshund", "pele", RAIZ + [(0, -0.19, 0.055), (0.012, -0.26, 0.11), (0.035, -0.315, 0.2)], [0.04, 0.034, 0.027, 0.02, 0.007], voxel=0.006)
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
    part = "rabos" if SO else sys.argv[-1]
    for n, f in (("troncos", troncos), ("membros", membros), ("rabos", rabos)):
        if part == n or part not in ("troncos", "membros", "rabos"):
            f()
