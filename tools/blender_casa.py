"""TV, videocassete, rádio e piano (os outros: blender_moveis_casa.py, blender_quintal.py e blender_faroeste.py). Blender sem janela:
  "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_casa.py -- [nomes]
Saída: poker/assets/models/casa_<nome>.glb, em metros do jogo (boneco = 1,45 m). Frente = -Y (vira +Z no Godot). Modelos próprios.
"""
import math
import os
import random
import sys
import bpy
import bmesh
from mathutils import Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from blender_cabecas import lathe, mat, ball, tube, ring, blob, chain, join, clear, link, OUT
from blender_estofados import malha, caixa, almofada
from blender_itens import placa, disco, texto

LATAO, MAD, MAD2 = (0.95, 0.78, 0.45), (0.38, 0.19, 0.09), (0.62, 0.38, 0.2)
BR, CR = (0.97, 0.97, 0.98), (0.9, 0.9, 0.94)


def salva(nome):
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH" and o.parent is None and not o.name.startswith("X_")]
    join("Corpo", objs)
    for o in bpy.context.scene.objects:   # peças que se mexem (X_nome)
        if o.name.startswith("X_"):
            o.name = o.name[2:]
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "casa_" + nome + ".glb"), export_format="GLB", export_apply=True, export_yup=True)
    print("ok", nome, sum(len(o.data.polygons) for o in bpy.context.scene.objects if o.type == "MESH"), "faces")


def solto(nome, objs, piv):
    return join("X_" + nome, objs, piv)


def oval(m, perfil, c=(0, 0, 0), kx=1.0, ky=1.0, dy=None):
    return lathe(m, perfil, c, (0, 0, 0), lambda v: Vector((v.x * kx, v.y * ky + (dy(v) if dy else 0), v.z)), steps=40)


def puxador(m, x, y, z):
    ball(m, (x, y, z), 0.016, seg=12)


def radio():
    """Radinho de madeira dos anos 40, com o arco em cima, tecido na frente e um mostrador aceso."""
    d, d2, l, t, k = mat("madeira", MAD2), mat("madeira2", MAD), mat("latao", LATAO), mat("tecido", (0.78, 0.66, 0.46)), mat("escuro", (0.07, 0.07, 0.09))
    placa(d, 0.36, 0.25, 0.17, 0.012, (0, 0, 0.135), 0.008, 0.11)
    placa(d2, 0.38, 0.022, 0.19, 0.006, (0, 0, 0.011), 0.004)
    placa(k, 0.29, 0.115, 0.006, 0.008, (0, -0.085, 0.185), 0.002, 0.055)
    placa(t, 0.275, 0.1, 0.006, 0.006, (0, -0.0875, 0.185), 0.002, 0.048)
    for x in (-0.08, 0.0, 0.08):
        placa(d2, 0.012, 0.105 if x == 0 else 0.09, 0.01, 0.003, (x, -0.091, 0.185 - (0 if x == 0 else 0.006)), 0.002)
    placa(l, 0.15, 0.052, 0.008, 0.01, (0, -0.086, 0.082), 0.002)
    placa(mat("tecla_luz", (1.0, 0.8, 0.4)), 0.136, 0.038, 0.004, 0.006, (0, -0.0905, 0.082), 0.001)
    for i in range(9):
        caixa(k, (0.0015, 0.001, 0.012 if i % 2 == 0 else 0.007), (-0.056 + i * 0.014, -0.0928, 0.088), 0.0002, 1)
    caixa(mat("rec", (0.85, 0.12, 0.08)), (0.002, 0.0015, 0.032), (0.018, -0.0932, 0.082), 0.0003, 1)
    for s in (-1, 1):
        lathe(d2, [(0.026, 0), (0.024, 0.014), (0.019, 0.02), (0, 0.021)], (0.125 * s, -0.085, 0.08), (90, 0, 0), steps=36)
        lathe(l, [(0.029, 0), (0.029, 0.003), (0.02, 0.004)], (0.125 * s, -0.085, 0.08), (90, 0, 0), steps=36)
        ball(l, (0.125 * s, -0.106, 0.08), 0.005, seg=12)


def tv_grande():
    """Televisão de móvel, larga (tela 16:9), dos anos 60: caixa de madeira, moldura de latão, dois botões e alto-falante de tecido."""
    d, d2, k, a = mat("madeira", MAD2), mat("madeira2", MAD), mat("escuro", (0.07, 0.07, 0.09)), mat("cromado", CR)
    l, t = mat("latao", LATAO), mat("tecido", (0.72, 0.6, 0.42))
    placa(d, 2.15, 1.16, 0.44, 0.1, (0, 0.03, 0.92), 0.022)
    placa(d2, 2.07, 1.08, 0.03, 0.07, (0, -0.195, 0.92), 0.008)
    for s in (-1, 1):
        for y in (-0.13, 0.17):
            tube(d2, [(0.88 * s, y, 0.36), (0.97 * s, y * 1.2, 0.0)], 0.028)
            ball(l, (0.97 * s, y * 1.2, 0.015), 0.03, seg=12)
    placa(l, 1.6, 0.96, 0.03, 0.085, (-0.18, -0.21, 0.92), 0.01)
    placa(k, 1.55, 0.91, 0.035, 0.07, (-0.18, -0.215, 0.92), 0.008)
    placa(l, 0.3, 0.96, 0.02, 0.05, (0.81, -0.21, 0.92), 0.006)
    placa(k, 0.27, 0.43, 0.025, 0.035, (0.81, -0.214, 1.165), 0.005)
    for z in (1.26, 1.07):
        lathe(a, [(0.075, 0), (0.073, 0.022), (0.06, 0.03), (0.034, 0.032), (0.03, 0.055), (0, 0.057)], (0.81, -0.228, z), (90, 0, 0), steps=40)
        caixa(k, (0.012, 0.012, 0.055), (0.81, -0.287, z), 0.003)
        for i in range(12):
            an = math.radians(30 * i)
            ball(l, (0.81 + math.cos(an) * 0.092, -0.231, z + math.sin(an) * 0.092), 0.005, seg=8)
    placa(t, 0.27, 0.45, 0.02, 0.035, (0.81, -0.213, 0.695), 0.005)
    for i in range(9):
        caixa(d2, (0.25, 0.012, 0.01), (0.81, -0.226, 0.52 + i * 0.044), 0.003, 1)
    ball(mat("tecla_luz", (1.0, 0.35, 0.2)), (0.81, -0.232, 0.945), 0.011, seg=12)
    caixa(k, (0.24, 0.12, 0.035), (0, 0.05, 1.515), 0.012, 3)
    for s in (-1, 1):
        tube(a, [(0.05 * s, 0.05, 1.52), (0.42 * s, 0.05, 2.02)], 0.007)
        ball(a, (0.42 * s, 0.05, 2.02), 0.016)
    n, w, h = 14, 1.46, 0.82
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    vs = [[bm.verts.new((-0.18 + (i / n - 0.5) * w, -0.239 - 0.02 * (1 - (2 * i / n - 1) ** 2) * (1 - (2 * j / n - 1) ** 2), 0.92 + (j / n - 0.5) * h)) for i in range(n + 1)] for j in range(n + 1)]
    for j in range(n):
        for i in range(n):
            f = bm.faces.new((vs[j][i], vs[j][i + 1], vs[j + 1][i + 1], vs[j + 1][i]))
            for q, (a1, b1) in zip(f.loops, ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))):
                q[uv].uv = (a1 / n, b1 / n)
    link("X_Tela", bm, mat("tela", (0.1, 0.12, 0.15)))


def video():
    """Rack baixinho com o videocassete em cima e a caixa de fitas embaixo. X_Tampa = a portinha onde a fita entra (gira pela borda de cima)."""
    d, d2, k, a = mat("madeira", MAD2), mat("madeira2", MAD), mat("escuro", (0.07, 0.07, 0.09)), mat("cromado", CR)
    l, g, k2 = mat("latao", LATAO), mat("video_corpo", (0.2, 0.2, 0.23)), mat("video_frente", (0.1, 0.1, 0.12))
    placa(d, 0.74, 0.04, 0.42, 0.012, (0, 0, 0.53), 0.008)
    placa(d2, 0.66, 0.025, 0.38, 0.006, (0, 0, 0.13), 0.004)
    for s in (-1, 1):
        placa(d2, 0.028, 0.43, 0.38, 0.006, (0.335 * s, 0, 0.3), 0.004)
        for y in (-0.14, 0.14):
            tube(d2, [(0.31 * s, y, 0.12), (0.335 * s, y * 1.15, 0.0)], 0.018)
            ball(l, (0.335 * s, y * 1.15, 0.01), 0.02, seg=12)
    caixa(d2, (0.66, 0.015, 0.4), (0, 0.18, 0.31), 0.003, 1)
    # videocassete
    placa(g, 0.54, 0.115, 0.32, 0.012, (0, 0.01, 0.612), 0.005)
    placa(k2, 0.525, 0.1, 0.012, 0.008, (0, -0.153, 0.612), 0.003)
    for s in (-1, 1):
        disco(k, (0.22 * s, -0.08, 0.552), (0, 0, 1), [(0, 0), (0.016, 0), (0.016, 0.004), (0, 0.004)], 18)
    placa(k, 0.176, 0.042, 0.004, 0.005, (-0.135, -0.159, 0.632), 0.001)       # boca escura
    antes = list(bpy.context.scene.objects)
    placa(mat("video_tampa", (0.3, 0.3, 0.34)), 0.166, 0.034, 0.004, 0.004, (-0.135, -0.1625, 0.632), 0.0014)
    caixa(a, (0.09, 0.0015, 0.0025), (-0.135, -0.165, 0.622), 0.0004, 1)
    join("X_Tampa", [o for o in bpy.context.scene.objects if o not in antes], (-0.135, -0.1625, 0.649))
    placa(mat("visor_video", (0.02, 0.05, 0.04)), 0.15, 0.036, 0.003, 0.004, (0.075, -0.1595, 0.634), 0.001)
    for i in range(5):
        placa(a if i else mat("rec", (0.8, 0.1, 0.08)), 0.024, 0.011, 0.007, 0.003, (0.013 + i * 0.031, -0.161, 0.59), 0.0015)
    for i in range(3):
        lathe(a, [(0.0085, 0), (0.008, 0.008), (0, 0.009)], (0.185 + i * 0.027, -0.159, 0.59), (90, 0, 0), steps=20)
    texto(a, "VHS  HQ", 0.012, (-0.19, -0.1605, 0.59), (90, 0, 0))
    # caixa de fitas
    cx = mat("caixote", (0.62, 0.42, 0.24))
    for y in (-0.15, 0.09):
        for z in (0.17, 0.215):
            placa(cx, 0.5, 0.036, 0.012, 0.003, (-0.03, y, z), 0.002)
    for s in (-1, 1):
        placa(cx, 0.012, 0.085, 0.24, 0.003, (-0.03 + 0.25 * s, -0.03, 0.19), 0.002)
    cores = [(0.85, 0.25, 0.2), (0.95, 0.75, 0.25), (0.25, 0.55, 0.85), (0.3, 0.65, 0.4), (0.9, 0.88, 0.8), (0.65, 0.35, 0.75)]
    for i in range(13):
        x = -0.25 + i * 0.0345
        placa(k if i % 4 else k2, 0.026, 0.135 + 0.006 * (i % 3), 0.19, 0.003, (x, -0.03, 0.222 + 0.003 * (i % 3)), 0.0015)
        placa(mat("lombada%d" % (i % 6), cores[i % 6]), 0.018, 0.075, 0.002, 0.002, (x, -0.1255, 0.245), 0.0004)


def piano():
    """Piano de cauda laqueado, tampa aberta com as cordas à mostra. As teclas são postas pelo jogo (para mexerem)."""
    k, g, d = mat("laca", (0.035, 0.03, 0.035)), mat("ouro", (1, 0.76, 0.3)), mat("feltro_vermelho", (0.6, 0.05, 0.08))
    W = 0.72
    # contorno de cima (x, y): frente em y=-0.62; lado reto à esquerda, curva à direita. (o pianista fica em -Y, olhando para +Y: graves à esquerda dele = -x)
    c = [(-W, -0.3), (-W, 1.02)]
    c += [(-W + 0.34 - math.cos(a) * 0.34, 1.02 + math.sin(a) * 0.2) for a in [math.pi * t / 14 for t in range(1, 14)]]
    c += [(-0.04, 0.95), (0.02, 0.72), (0.14, 0.5), (0.34, 0.36), (0.52, 0.26), (0.64, 0.12), (W, -0.08), (W, -0.3)]
    p = c
    for _ in range(2):   # arredonda só o miolo
        q = [p[0]]
        for a, b in zip(p, p[1:]):
            q += [(a[0] * .75 + b[0] * .25, a[1] * .75 + b[1] * .25), (a[0] * .25 + b[0] * .75, a[1] * .25 + b[1] * .75)]
        p = q + [p[-1]]
    z0, z1 = 0.46, 0.80
    dentro = []
    cx, cy = sum(a for a, _ in p) / len(p), sum(b for _, b in p) / len(p)
    for a, b in p:
        v = Vector((cx - a, cy - b)).normalized() * 0.045
        dentro.append((a + v.x, b + v.y))
    malha(k, [[(a, b, z0) for a, b in p], [(a, b, z1) for a, b in p], [(a, b, z1) for a, b in dentro], [(a, b, 0.6) for a, b in dentro]])
    bm = bmesh.new()   # fundo e tábua harmônica
    bm.faces.new([bm.verts.new((a, b, z0)) for a, b in p][::-1])
    link("p", bm, k, False)
    bm = bmesh.new()
    bm.faces.new([bm.verts.new((a, b, 0.62)) for a, b in dentro])
    link("p", bm, mat("madeira_ouro", (0.85, 0.6, 0.3)), False)
    for i in range(34):   # cordas
        x = -0.62 + i * 0.037
        ys = [b for a, b in dentro if abs(a - x) < 0.05 and b > 0]
        y1 = max(ys) - 0.05 if ys else 0.05
        if y1 > -0.1:
            caixa(mat("cromado", CR), (0.004, y1 + 0.24, 0.004), (x, (y1 - 0.24) / 2, 0.66), 0)
    for a, b in (((-0.62, 1.0), (-0.1, 0.6)), ((-0.3, -0.18), (-0.3, 0.95)), ((0.1, -0.18), (0.05, 0.6))):
        tube(g, [(a[0], a[1], 0.675), (b[0], b[1], 0.675)], 0.018)
    # frente: mesa das teclas, blocos das pontas, tampa das teclas levantada
    caixa(k, (2 * W, 0.4, 0.12), (0, -0.44, 0.52), 0.012)
    for s in (-1, 1):
        caixa(k, (0.085, 0.34, 0.16), (s * (W - 0.043), -0.46, 0.62), 0.02, 4)
    caixa(k, (2 * W, 0.05, 0.2), (0, -0.265, 0.69), 0.01)
    caixa(k, (2 * W - 0.17, 0.016, 0.16), (0, -0.305, 0.74), 0.006, 3, (-12, 0, 0))
    caixa(d, (2 * W - 0.17, 0.008, 0.012), (0, -0.318, 0.655), 0)
    # estante da partitura
    caixa(k, (0.72, 0.016, 0.28), (0, -0.16, 0.93), 0.008, 3, (-18, 0, 0))
    for s in (-1, 1):
        caixa(mat("papel", (0.97, 0.95, 0.88)), (0.19, 0.004, 0.24), (0.1 * s, -0.176, 0.935), 0, 1, (-18, 0, 0))
        for q in range(5):
            caixa(k, (0.15, 0.003, 0.004), (0.1 * s, -0.196 + q * 0.0125, 0.85 + q * 0.0385), 0, 1, (-18, 0, 0))
    # tampa grande aberta (dobradiça no lado reto) e a vareta
    ang = math.radians(38)
    f = lambda a, b, h: (-W + (a + W) * math.cos(ang) - h * math.sin(ang), b, z1 + 0.01 + (a + W) * math.sin(ang) + h * math.cos(ang))
    q = [(a, b) for a, b in p if b > -0.12]
    q = [(-W, -0.12)] + q[1:] + [(W, -0.12)]
    for h, inv in ((0.0, True), (0.022, False)):
        bm = bmesh.new()
        vs = [bm.verts.new(f(a, b, h)) for a, b in q]
        bm.faces.new(vs[::-1] if inv else vs)
        link("p", bm, k, False)
    malha(k, [[f(a, b, h) for a, b in q + q[:1]] for h in (0.0, 0.022)])
    tube(g, [(W - 0.1, 0.02, z1), f(W - 0.35, 0.05, 0.0)], 0.009)
    # chapa de ferro dourada, cravelhas, abafadores e cavalete
    malha(g, [[(a, b, 0.632) for a, b in dentro], [(cx + (a - cx) * .86, cy + (b - cy) * .88, 0.64) for a, b in dentro], [(cx + (a - cx) * .84, cy + (b - cy) * .86, 0.622) for a, b in dentro]])
    caixa(g, (1.26, 0.1, 0.02), (0, -0.2, 0.638), 0.006)
    for i in range(34):
        for q in (0, 1):
            lathe(mat("cromado", CR), [(0.0035, 0), (0.0035, 0.018), (0, 0.02)], (-0.62 + i * 0.037 + q * 0.012, -0.215 + q * 0.03, 0.648), steps=6)
        caixa(k, (0.026, 0.05, 0.022), (-0.62 + i * 0.037, -0.115, 0.676), 0.004, 2)
        caixa(d, (0.02, 0.046, 0.006), (-0.62 + i * 0.037, -0.115, 0.663), 0)
    tube(mat("madeira_ouro", (0.85, 0.6, 0.3)), [(-0.5, 0.88, 0.645), (-0.25, 0.7, 0.645), (0.05, 0.42, 0.645), (0.4, 0.1, 0.645)], 0.012)
    # frisos dourados: em volta da caixa, na tampa das teclas e nos blocos
    for z in (z0 + 0.018, z1 - 0.03):
        o_ = [(cx + (a - cx) * 1.004, cy + (b - cy) * 1.004) for a, b in p]
        malha(g, [[(a, b, z - 0.003) for a, b in o_], [(a, b, z + 0.003) for a, b in o_]])
    malha(k, [[(cx + (a - cx) * e, cy + (b - cy) * e, z) for a, b in p] for e, z in ((1, z0 + .04), (1.02, z0 + .03), (1.026, z0 + .012), (1.018, z0 - .008), (.98, z0 - .012))])
    caixa(g, (2 * W - 0.2, 0.004, 0.004), (0, -0.645, 0.545), 0)
    for i in range(3):   # dobradiças da tampa
        b = 0.1 + i * 0.4
        tube(g, [(-W - 0.004, b - 0.04, z1 + 0.006), (-W - 0.004, b + 0.04, z1 + 0.006)], 0.008)
    # emblema na frente e volutas da estante
    for s in (-1, 1):
        q = [(s * (0.36 - 0.05 * (1 - math.exp(-t * .35)) - 0.03 * math.cos(t) * math.exp(-t * .22)), -0.172 - 0.03 * 0, 0.84 + 0.035 * math.sin(t) * math.exp(-t * .22)) for t in [i * .45 for i in range(24)]]
        tube(g, q, 0.004)
        lathe(g, [(0.017, 0), (0.019, 0.004), (0.008, 0.008), (0, 0.012)], (s * (W - 0.043), -0.46, 0.7), steps=20)
        for x in (0.3, 0.1):
            tube(g, [(s * (x - 0.06), -0.2, 0.795), (s * x, -0.203, 0.805), (s * (x + 0.06), -0.2, 0.795)], 0.003)
    # pés torneados com gomos, anéis e rodízio
    gom = lambda v: Vector((v.x * (1 + .045 * math.cos(math.atan2(v.y, v.x) * 10)), v.y * (1 + .045 * math.cos(math.atan2(v.y, v.x) * 10)), v.z)) if .13 < v.z < .34 else v
    for x, y in ((-W + 0.12, -0.28), (W - 0.12, -0.28), (-0.38, 0.95)):
        lathe(k, [(0, 0.05), (0.03, 0.05), (0.036, 0.07), (0.03, 0.09), (0.034, 0.105), (0.03, 0.12), (0.036, 0.14), (0.05, 0.2), (0.062, 0.28), (0.064, 0.33), (0.05, 0.345), (0.066, 0.36), (0.07, 0.385), (0.058, 0.4), (0.085, 0.42), (0.09, 0.44), (0.088, 0.47), (0, 0.47)], (x, y, 0), (0, 0, 0), gom, steps=60)
        for z, r in ((0.1, 0.036), (0.348, 0.056)):
            lathe(g, [(r - .006, z - .006), (r, z), (r - .006, z + .006)], (x, y, 0), steps=32)
        lathe(g, [(0.01, 0.055), (0.022, 0.05), (0.02, 0.04), (0.008, 0.036)], (x, y, 0), steps=20)
        for s in (-1, 1):
            caixa(g, (0.005, 0.03, 0.032), (x + s * 0.014, y, 0.03), 0.002, 2)
        lathe(g, [(0, -0.009), (0.019, -0.009), (0.021, -0.006), (0.021, 0.006), (0.019, 0.009), (0, 0.009)], (x, y, 0.021), (0, 90, 0), steps=20)
    # lira dos pedais: duas colunas curvas, varetas e base
    for s in (-1, 1):
        tube(k, [(s * 0.05, -0.2, 0.47), (s * 0.095, -0.2, 0.4), (s * 0.1, -0.2, 0.3), (s * 0.06, -0.2, 0.2), (s * 0.075, -0.2, 0.12)], 0.014)
        tube(k, [(s * 0.07, -0.19, 0.12), (s * 0.07, 0.02, 0.46)], 0.008)
    for i in (-1, 0, 1):
        tube(g, [(0.03 * i, -0.2, 0.47), (0.03 * i, -0.2, 0.12)], 0.004)
        caixa(g, (0.026, 0.1, 0.01), (0.05 * i, -0.27, 0.08), 0.0048, 3)
        ball(g, (0.05 * i, -0.318, 0.081), (0.016, 0.018, 0.007), seg=14)
    caixa(k, (0.22, 0.07, 0.07), (0, -0.2, 0.095), 0.014, 3)
    caixa(g, (0.2, 0.002, 0.004), (0, -0.236, 0.118), 0)


TAU = math.tau
TUDO = {f.__name__: f for f in (tv_grande, video, radio, piano)}
if __name__ == "__main__":
    quais = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for n, f in TUDO.items():
        if not quais or n in quais:
            clear()
            f()
            salva(n)
