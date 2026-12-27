"""Móveis da casa (quartos, banheiro, cozinha, sala do piano, estande faroeste). Blender sem janela:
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


def privada():
    w, a, d = mat("louca", BR), mat("cromado", CR), mat("madeira", MAD2)
    oval(w, [(0, 0), (0.13, 0), (0.135, 0.02), (0.105, 0.1), (0.11, 0.18), (0.175, 0.29), (0.185, 0.335), (0.175, 0.345), (0.135, 0.34), (0.11, 0.24), (0.04, 0.16), (0, 0.155)], (0, -0.02, 0), 1, 1.3)
    oval(mat("agua", (0.45, 0.75, 0.95)), [(0, 0), (0.1, 0)], (0, -0.02, 0.225), 1, 1.3)
    oval(d, [(0.12, 0.345), (0.125, 0.365), (0.16, 0.372), (0.186, 0.365), (0.188, 0.348)], (0, -0.02, 0), 1, 1.28)
    caixa(w, (0.36, 0.17, 0.3), (0, 0.285, 0.5), 0.03, 4)
    caixa(w, (0.39, 0.195, 0.035), (0, 0.283, 0.665), 0.014, 3)
    caixa(w, (0.2, 0.2, 0.16), (0, 0.22, 0.28), 0.03, 4)
    lathe(a, [(0.03, 0), (0.03, 0.012), (0.022, 0.02), (0, 0.02)], (0, 0.283, 0.682))
    o = oval(d, [(0, 0.0), (0.18, 0.0), (0.187, 0.01), (0.18, 0.02), (0, 0.022)], (0, 0, 0), 1, 1.28)
    o.rotation_euler = (math.radians(-80), 0, 0)
    o.location = (0, 0.2, 0.6)
    bpy.context.view_layer.update()
    o.data.transform(o.matrix_world)
    o.rotation_euler, o.location = (0, 0, 0), (0, 0, 0)


def pia():
    w, a, d, t = mat("louca", BR), mat("cromado", CR), mat("madeira", MAD), mat("marmore", (0.93, 0.91, 0.89))
    caixa(d, (1.0, 0.42, 0.52), (0, 0.03, 0.3), 0.012)
    for s in (-1, 1):
        caixa(mat("madeira2", MAD2), (0.45, 0.02, 0.44), (0.24 * s, -0.187, 0.3), 0.01)
        puxador(mat("latao", LATAO), 0.05 * s, -0.205, 0.33)
        for y in (-0.13, 0.19):
            lathe(d, [(0.024, 0), (0.03, 0.05), (0, 0.05)], (0.46 * s, y, 0))
    caixa(t, (1.06, 0.48, 0.04), (0, 0.02, 0.58), 0.012)
    for s in (-1, 1):
        x = 0.25 * s
        oval(w, [(0, 0.605), (0.09, 0.607), (0.13, 0.625), (0.16, 0.665), (0.172, 0.67), (0.175, 0.662), (0.15, 0.6)], (x, 0, 0), 1, 0.9)
        tube(a, [(x, 0.185, 0.6), (x, 0.185, 0.76), (x, 0.17, 0.795), (x, 0.13, 0.8), (x, 0.09, 0.78), (x, 0.085, 0.75)], 0.011)
        for q in (-1, 1):
            lathe(a, [(0.018, 0), (0.014, 0.03), (0.024, 0.036), (0.022, 0.05), (0, 0.052)], (x + 0.055 * q, 0.19, 0.6))
    caixa(mat("sabao", (0.95, 0.55, 0.75)), (0.07, 0.045, 0.028), (0, -0.05, 0.614), 0.012)
    lathe(mat("copo", (0.35, 0.75, 0.85)), [(0, 0.6), (0.03, 0.6), (0.034, 0.69), (0.029, 0.69), (0.026, 0.61), (0, 0.61)], (0, 0.13, 0))
    for k, c in enumerate(((0.95, 0.2, 0.25), (0.2, 0.7, 0.3))):
        tube(mat("escova%d" % k, c), [(0.008 * (k * 2 - 1), 0.13, 0.62), (0.03 * (k * 2 - 1), 0.12, 0.76)], 0.005)
        caixa(w, (0.012, 0.018, 0.03), (0.029 * (k * 2 - 1), 0.112, 0.75), 0.003)


def banheira():
    w, a, g = mat("louca", BR), mat("cromado", CR), mat("latao", LATAO)
    dy = lambda v: 0
    oval(w, [(0, 0.11), (0.2, 0.11), (0.27, 0.16), (0.325, 0.33), (0.35, 0.49), (0.375, 0.5), (0.38, 0.515), (0.365, 0.53), (0.335, 0.52), (0.3, 0.34), (0.24, 0.2), (0.18, 0.165), (0, 0.16)], (0, 0, 0), 2.05, 1.0)
    oval(mat("agua", (0.45, 0.78, 0.95)), [(0, 0.41), (0.31, 0.41)], (0, 0, 0), 2.05, 1.0)
    random.seed(3)
    blob("p", mat("espuma", (1, 1, 1)), [((random.uniform(-0.5, 0.45), random.uniform(-0.2, 0.2), 0.41 + random.uniform(0, 0.03)), random.uniform(0.03, 0.075)) for _ in range(46)], voxel=0.013, it=2)
    for sx in (-1, 1):
        for sy in (-1, 1):
            tube(g, [(0.5 * sx, 0.17 * sy, 0.17), (0.56 * sx, 0.23 * sy, 0.11), (0.55 * sx, 0.24 * sy, 0.04)], 0.024)
            ball(g, (0.55 * sx, 0.24 * sy, 0.026), (0.034, 0.034, 0.026))
    tube(a, [(0.81, 0, 0.0), (0.81, 0, 0.66), (0.79, 0, 0.7), (0.72, 0, 0.71), (0.68, 0, 0.67)], 0.016)
    for s in (-1, 1):
        lathe(a, [(0.02, 0), (0.014, 0.03), (0.028, 0.036), (0, 0.045)], (0.81, 0.03 * s, 0.62), (-90 * s, 0, 0))
    # patinho de borracha
    y = mat("pato", (1, 0.82, 0.1))
    blob("p", y, [((-0.2, -0.06, 0.45), (0.055, 0.04, 0.035)), ((-0.16, -0.06, 0.495), 0.03), ((-0.25, -0.06, 0.47), (0.02, 0.02, 0.015))], voxel=0.005, it=2)
    ball(mat("bico", (1, 0.45, 0.1)), (-0.127, -0.06, 0.492), (0.014, 0.012, 0.007))


def chuveiro():
    a, w, v = mat("cromado", CR), mat("louca", BR), mat("vidro", (0.7, 0.9, 0.95))
    caixa(w, (1.0, 1.0, 0.07), (0, 0, 0.035), 0.02)
    lathe(a, [(0, 0.074), (0.04, 0.074), (0.045, 0.07)], (0, 0, 0))
    tube(a, [(0, 0.46, 0.75), (0, 0.46, 1.62), (0, 0.42, 1.68), (0, 0.2, 1.69), (0, 0.14, 1.66)], 0.013)
    lathe(a, [(0, 0.03), (0.02, 0.03), (0.09, 0.006), (0.092, 0), (0, -0.002)], (0, 0.13, 1.63), (12, 0, 0))
    for s in (-1, 1):
        lathe(a, [(0.03, 0), (0.026, 0.03), (0.034, 0.036), (0, 0.05)], (0.12 * s, 0.47, 0.8), (90, 0, 0), steps=8)
    caixa(v, (0.02, 1.0, 1.65), (-0.49, 0, 0.9), 0.004)
    for y in (-0.49, 0.49):
        caixa(a, (0.03, 0.03, 1.68), (-0.49, y, 0.9), 0.006)
    caixa(a, (0.03, 1.0, 0.03), (-0.49, 0, 1.73), 0.006)
    caixa(mat("prateleira", (0.95, 0.95, 0.95)), (0.22, 0.1, 0.015), (0.3, 0.44, 0.95), 0.005)
    for k, c in enumerate(((1, 0.45, 0.6), (0.3, 0.75, 0.5), (0.4, 0.55, 0.95))):
        lathe(mat("xampu%d" % k, c), [(0, 0), (0.026, 0), (0.028, 0.09), (0.012, 0.105), (0.012, 0.125), (0, 0.125)], (0.23 + k * 0.066, 0.44, 0.96))


def cama(cor=(0.2, 0.4, 0.75), nome="cama"):
    d, lt = mat("madeira", MAD2), mat("latao", LATAO)
    c, c2, w = mat("tecido_colcha", cor), mat("tecido_colcha2", tuple(min(1, x * 1.35 + 0.1) for x in cor)), mat("tecido_lencol", (0.97, 0.96, 0.93))
    caixa(d, (1.16, 1.9, 0.14), (0, 0, 0.21), 0.03, 4)
    for y, h in ((0.96, 0.95), (-0.96, 0.5)):   # cabeceira e pé da cama, com topo arredondado
        n = 24
        malha(d, [[(-0.6 + 1.2 * i / n, y + e, 0.06 + (h - 0.06 + 0.12 * math.sin(math.pi * i / n) if z else 0)) for i in range(n + 1)] for e, z in ((-0.03, 0), (-0.03, 1), (0.03, 1), (0.03, 0))])
        for s in (-1, 1):
            lathe(d, [(0.045, 0), (0.05, 0.05), (0.04, 0.12), (0.045, h - 0.05), (0.055, h), (0.03, h + 0.03), (0.05, h + 0.07), (0, h + 0.12)], (0.6 * s, y, 0))
    almofada(w, w, (1.08, 1.8, 0.2), (0, 0, 0.36), 0.02)
    almofada(c, c2, (1.2, 1.28, 0.2), (0, -0.3, 0.40), 0.05)
    caixa(c2, (1.16, 0.2, 0.05), (0, 0.28, 0.515), 0.024, 4)
    for s in (-1, 1):
        almofada(w, w, (0.46, 0.3, 0.12), (0.26 * s, 0.68, 0.51), 0.05, 4)
    for i in range(6):   # xadrez da colcha
        caixa(c2, (0.035, 1.05, 0.004), (-0.42 + i * 0.168, -0.34, 0.549 - abs(i - 2.5) * 0.004), 0)


def criado_mudo():
    d, d2 = mat("madeira", MAD2), mat("madeira2", MAD)
    caixa(d, (0.42, 0.36, 0.4), (0, 0, 0.27), 0.014)
    caixa(d2, (0.47, 0.41, 0.03), (0, 0, 0.485), 0.012)
    for z in (0.17, 0.36):
        caixa(d2, (0.35, 0.02, 0.15), (0, -0.182, z), 0.008)
        puxador(mat("latao", LATAO), 0, -0.2, z)
    for sx in (-1, 1):
        for sy in (-1, 1):
            lathe(d2, [(0.014, 0), (0.024, 0.08), (0, 0.08)], (0.17 * sx, 0.14 * sy, 0))


def abajur():
    lt = mat("latao", LATAO)
    lathe(mat("ceramica", (0.15, 0.5, 0.55)), [(0, 0), (0.06, 0), (0.065, 0.015), (0.03, 0.03), (0.055, 0.09), (0.05, 0.14), (0.015, 0.17), (0, 0.17)], (0, 0, 0))
    lathe(lt, [(0.01, 0.17), (0.01, 0.24), (0, 0.24)], (0, 0, 0))
    lathe(mat("cupula", (1, 0.9, 0.7)), [(0.12, 0.2), (0.075, 0.36), (0.07, 0.36), (0.115, 0.2)], (0, 0, 0))


def guarda_roupa():
    d, d2, lt = mat("madeira", MAD), mat("madeira2", MAD2), mat("latao", LATAO)
    caixa(d, (1.2, 0.5, 1.7), (0, 0, 0.93), 0.015)
    caixa(d, (1.3, 0.58, 0.07), (0, 0, 1.81), 0.025, 4)
    caixa(d, (1.26, 0.54, 0.09), (0, 0, 0.06), 0.02)
    for s in (-1, 1):
        caixa(d2, (0.56, 0.03, 1.16), (0.29 * s, -0.255, 1.17), 0.012)
        caixa(d, (0.42, 0.02, 0.46), (0.29 * s, -0.27, 1.43), 0.012)
        caixa(d, (0.42, 0.02, 0.46), (0.29 * s, -0.27, 0.89), 0.012)
        tube(lt, [(0.045 * s, -0.27, 1.05), (0.045 * s, -0.3, 1.07), (0.045 * s, -0.3, 1.2), (0.045 * s, -0.27, 1.22)], 0.008)
        caixa(d2, (0.56, 0.03, 0.36), (0.29 * s, -0.255, 0.36), 0.012)
        puxador(lt, 0.29 * s, -0.28, 0.36)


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


def tv():
    """Televisão de tubo com antena, num móvel pé-palito."""
    d, d2, k, a = mat("madeira", MAD2), mat("madeira2", MAD), mat("escuro", (0.07, 0.07, 0.09)), mat("cromado", CR)
    caixa(d, (1.2, 0.42, 0.24), (0, 0.02, 0.38), 0.02)
    for s in (-1, 1):
        caixa(d2, (0.55, 0.02, 0.18), (0.29 * s, -0.195, 0.38), 0.01)
        puxador(mat("latao", LATAO), 0.06 * s, -0.215, 0.38)
        for y in (-0.12, 0.16):
            tube(d2, [(0.5 * s, y, 0.27), (0.56 * s, y * 1.15, 0.0)], 0.02)
    caixa(mat("plastico", (0.85, 0.3, 0.2)), (0.95, 0.4, 0.66), (0, 0.03, 0.85), 0.07, 6)
    caixa(k, (0.7, 0.03, 0.54), (-0.085, -0.17, 0.85), 0.05, 5)
    for z in (1.03, 0.9):
        lathe(a, [(0.045, 0), (0.042, 0.02), (0.02, 0.026), (0, 0.026)], (0.375, -0.17, z), (90, 0, 0))
        caixa(k, (0.012, 0.012, 0.07), (0.375, -0.2, z), 0.003)
    for i in range(6):
        caixa(k, (0.1, 0.01, 0.009), (0.375, -0.173, 0.62 + i * 0.026), 0)
    for s in (-1, 1):
        tube(a, [(0.03 * s, 0.05, 1.18), (0.32 * s, 0.05, 1.62)], 0.006)
        ball(a, (0.32 * s, 0.05, 1.62), 0.014)
    ball(k, (0, 0.05, 1.18), (0.07, 0.05, 0.03))
    # tela curvada, separada (o jogo põe a imagem nela)
    n = 12
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    vs = [[bm.verts.new((-0.085 + (i / n - 0.5) * 0.62, -0.188 - 0.02 * (1 - (2 * i / n - 1) ** 2) * (1 - (2 * j / n - 1) ** 2), 0.85 + (j / n - 0.5) * 0.46)) for i in range(n + 1)] for j in range(n + 1)]
    for j in range(n):
        for i in range(n):
            f = bm.faces.new((vs[j][i], vs[j][i + 1], vs[j + 1][i + 1], vs[j + 1][i]))
            for l, (a1, b1) in zip(f.loops, ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))):
                l[uv].uv = (a1 / n, b1 / n)
    link("X_Tela", bm, mat("tela", (0.1, 0.12, 0.15)))


def fogao():
    w, k, a = mat("esmalte", (0.95, 0.94, 0.9)), mat("escuro", (0.09, 0.09, 0.1)), mat("cromado", CR)
    caixa(w, (0.66, 0.54, 0.66), (0, 0, 0.37), 0.025, 4)
    caixa(k, (0.6, 0.5, 0.05), (0, 0, 0.025), 0.005)
    caixa(k, (0.62, 0.5, 0.025), (0, 0, 0.71), 0.008)
    caixa(w, (0.66, 0.05, 0.2), (0, 0.255, 0.8), 0.02, 4)
    caixa(k, (0.5, 0.02, 0.32), (0, -0.268, 0.33), 0.012)
    tube(a, [(-0.23, -0.27, 0.53), (-0.23, -0.31, 0.53), (0.23, -0.31, 0.53), (0.23, -0.27, 0.53)], 0.012)
    for i in range(5):
        lathe(mat("botao_fogao", (0.85, 0.12, 0.1)), [(0.024, 0), (0.02, 0.025), (0, 0.027)], (-0.22 + i * 0.11, -0.27, 0.635), (90, 0, 0))
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = 0.15 * sx, 0.12 * sy
            lathe(a, [(0.03, 0.72), (0.045, 0.735), (0.03, 0.745), (0, 0.745)], (x, y, 0))
            for q in range(4):
                t = q * math.pi / 2 + 0.785
                tube(k, [(x + math.cos(t) * 0.03, y + math.sin(t) * 0.03, 0.755), (x + math.cos(t) * 0.1, y + math.sin(t) * 0.1, 0.755), (x + math.cos(t) * 0.105, y + math.sin(t) * 0.105, 0.725)], 0.006)
    # panela e chaleira
    lathe(mat("panela", (0.9, 0.45, 0.12)), [(0, 0.765), (0.1, 0.765), (0.108, 0.78), (0.108, 0.87), (0.114, 0.875), (0.1, 0.885), (0.03, 0.905), (0, 0.905)], (-0.15, 0.12, 0))
    ball(k, (-0.15, 0.12, 0.918), 0.018)
    for s in (-1, 1):
        ring(k, (-0.15 + 0.12 * s, 0.12, 0.85), 0.02, 0.006, (0, 0, 0))
    lathe(mat("chaleira", (0.2, 0.55, 0.75)), [(0, 0.765), (0.08, 0.765), (0.095, 0.79), (0.08, 0.86), (0.04, 0.89), (0, 0.892)], (0.15, -0.12, 0))
    tube(mat("chaleira", (0.2, 0.55, 0.75)), [(0.08, -0.12, 0.81), (0.03, -0.12, 0.85), (0.01, -0.12, 0.88)], 0.013)
    tube(k, [(0.09, -0.12, 0.87), (0.1, -0.12, 0.93), (0.15, -0.12, 0.955), (0.2, -0.12, 0.93), (0.21, -0.12, 0.87)], 0.008)


def geladeira():
    c, a, dk = mat("esmalte_verde", (0.45, 0.8, 0.72)), mat("cromado", CR), mat("escuro", (0.09, 0.09, 0.1))
    w = mat("louca", BR)
    # caixa oca: laterais, costas, topo e prateleiras; as portas são peças separadas
    caixa(c, (0.05, 0.56, 1.5), (-0.335, 0.03, 0.8), 0.02, 4)
    caixa(c, (0.05, 0.56, 1.5), (0.335, 0.03, 0.8), 0.02, 4)
    caixa(c, (0.72, 0.58, 0.07), (0, 0.03, 1.545), 0.035, 5)
    caixa(c, (0.72, 0.56, 0.08), (0, 0.03, 0.09), 0.02, 4)
    caixa(w, (0.66, 0.02, 1.44), (0, 0.28, 0.8), 0)
    for z in (0.35, 0.65, 0.92, 1.12):
        caixa(w, (0.64, 0.5, 0.016), (0, 0.04, z), 0.004)
    for sx in (-1, 1):
        for sy in (-1, 1):
            lathe(dk, [(0.025, 0), (0.025, 0.06), (0, 0.06)], (0.28 * sx, 0.03 + 0.2 * sy, 0))
    # comida
    random.seed(5)
    for x, z, f in ((-0.2, 0.13, 0), (0.1, 0.13, 1), (-0.15, 0.36, 2), (0.15, 0.36, 3), (-0.2, 0.66, 1), (0.05, 0.66, 0), (0.22, 0.66, 2), (0, 0.93, 3)):
        if f == 0:
            lathe(mat("leite", (0.95, 0.97, 1)), [(0, 0), (0.045, 0), (0.045, 0.12), (0.02, 0.17), (0.022, 0.2), (0, 0.2)], (x, 0.02, z))
        elif f == 1:
            for q in range(4):
                ball(mat("fruta%d" % (q % 2), (0.9, 0.2, 0.15) if q % 2 else (1, 0.6, 0.1)), (x + (q % 2) * 0.07 - 0.03, (q // 2) * 0.07 - 0.03, z + 0.036), 0.036)
        elif f == 2:
            malha(mat("queijo", (1, 0.8, 0.25)), [[(x - 0.08, -0.05, z + h), (x + 0.08, 0.0, z + h), (x - 0.08, 0.06, z + h)] for h in (0.0, 0.07)], True, True)
        else:
            lathe(mat("bolo", (0.95, 0.6, 0.7)), [(0, 0), (0.1, 0), (0.1, 0.07), (0, 0.075)], (x, 0, z))
            ball(mat("fruta0", (0.9, 0.2, 0.15)), (x, 0, z + 0.09), 0.02)
    for nome, z0, z1 in (("PortaBaixo", 0.13, 1.1), ("PortaCima", 1.125, 1.52)):
        solto(nome, [caixa(c, (0.72, 0.09, z1 - z0), (0, -0.295, (z0 + z1) / 2), 0.04, 6), caixa(w, (0.6, 0.02, z1 - z0 - 0.08), (0, -0.245, (z0 + z1) / 2), 0.004),
                     tube(a, [(0.27, -0.33, z0 + 0.1 if nome[5] == "C" else z1 - 0.36), (0.27, -0.375, z0 + 0.12 if nome[5] == "C" else z1 - 0.33), (0.27, -0.375, z1 - 0.12), (0.27, -0.33, z1 - 0.1)], 0.012)], (-0.35, -0.25, z0))


def bancada():
    """Bancada de cozinha de 1,8 m: pia, torneira, gavetas e tábua com pão."""
    d, t, a, lt = mat("madeira", MAD2), mat("marmore", (0.35, 0.36, 0.38)), mat("cromado", CR), mat("latao", LATAO)
    d2 = mat("porta", (0.92, 0.88, 0.76))
    caixa(d, (1.8, 0.5, 0.62), (0, 0.02, 0.37), 0.008)
    caixa(mat("escuro", (0.09, 0.09, 0.1)), (1.76, 0.44, 0.06), (0, 0.04, 0.03), 0)
    caixa(t, (1.84, 0.56, 0.04), (0, 0, 0.7), 0.01)
    for i in range(4):
        x = -0.675 + i * 0.45
        caixa(d2, (0.42, 0.02, 0.4), (x, -0.237, 0.29), 0.012)
        caixa(d2, (0.42, 0.02, 0.13), (x, -0.237, 0.59), 0.012)
        puxador(lt, x, -0.257, 0.59)
        puxador(lt, x + (0.16 if i % 2 == 0 else -0.16), -0.257, 0.42)
    oval(a, [(0, 0.722), (0.15, 0.722), (0.165, 0.725), (0.18, 0.735), (0.19, 0.73), (0.19, 0.715)], (0.45, -0.01, 0), 1, 0.85)
    tube(a, [(0.45, 0.2, 0.72), (0.45, 0.2, 0.93), (0.45, 0.16, 0.98), (0.45, 0.08, 0.97), (0.45, 0.06, 0.92)], 0.012)
    caixa(mat("tabua", (0.75, 0.52, 0.3)), (0.4, 0.26, 0.022), (-0.45, -0.02, 0.732), 0.008)
    blob("p", mat("pao", (0.85, 0.55, 0.25)), [((-0.5 + k * 0.035, 0.0, 0.775), (0.045, 0.05, 0.04)) for k in range(5)], voxel=0.007, it=3)
    caixa(a, (0.16, 0.004, 0.022), (-0.42, -0.11, 0.748), 0)
    caixa(d, (0.09, 0.02, 0.022), (-0.29, -0.11, 0.75), 0.006)


def armario():
    d, d2, lt = mat("madeira", MAD2), mat("porta", (0.92, 0.88, 0.76)), mat("latao", LATAO)
    caixa(d, (1.8, 0.3, 0.55), (0, 0, 0.275), 0.01)
    for i in range(4):
        x = -0.675 + i * 0.45
        caixa(d2, (0.42, 0.02, 0.5), (x, -0.157, 0.275), 0.012)
        caixa(d, (0.28, 0.01, 0.34), (x, -0.17, 0.275), 0.008)
        puxador(lt, x + (0.17 if i % 2 == 0 else -0.17), -0.177, 0.1)


def mesa_jantar():
    d, d2 = mat("madeira", MAD2), mat("madeira2", MAD)
    oval(d, [(0, 0.56), (0.55, 0.56), (0.575, 0.575), (0.57, 0.6), (0, 0.605)], (0, 0, 0), 1.35, 1)
    lathe(d2, [(0.09, 0.05), (0.06, 0.14), (0.1, 0.28), (0.05, 0.42), (0.14, 0.56), (0, 0.56)], (0, 0, 0))
    for k in range(4):
        a = k * math.pi / 2 + 0.785
        tube(d2, [(0, 0, 0.14), (math.cos(a) * 0.22, math.sin(a) * 0.2, 0.09), (math.cos(a) * 0.42, math.sin(a) * 0.38, 0.03)], 0.035)
    lathe(mat("ceramica", (0.95, 0.93, 0.85)), [(0, 0.605), (0.08, 0.605), (0.17, 0.66), (0.175, 0.67), (0.16, 0.665), (0.07, 0.625), (0, 0.62)], (0, 0, 0))
    for k, (c, x, y) in enumerate((((0.9, 0.2, 0.12), 0.05, 0.03), ((1, 0.62, 0.08), -0.06, 0.04), ((0.45, 0.75, 0.2), 0.0, -0.06), ((0.9, 0.2, 0.12), -0.02, 0.0))):
        ball(mat("fruta_%d" % k, c), (x, y, 0.67 + (0.045 if k == 3 else 0)), 0.045)
    tube(mat("banana", (1, 0.85, 0.2)), [(0.02, -0.1, 0.69), (0.09, -0.07, 0.72), (0.14, 0.0, 0.72), (0.14, 0.07, 0.69)], 0.02)


def cadeira():
    d, t = mat("madeira", MAD), mat("tecido_assento", (0.8, 0.25, 0.2))
    almofada(t, t, (0.4, 0.38, 0.06), (0, 0, 0.36), 0.02)
    caixa(d, (0.42, 0.4, 0.04), (0, 0, 0.32), 0.012)
    for sx in (-1, 1):
        lathe(d, [(0.014, 0), (0.024, 0.1), (0.018, 0.2), (0.024, 0.3), (0, 0.3)], (0.17 * sx, -0.16, 0))
        tube(d, [(0.18 * sx, 0.19, 0), (0.17 * sx, 0.16, 0.3), (0.17 * sx, 0.2, 0.8)], 0.02)
    for z in (0.5, 0.62, 0.76):
        tube(d, [(-0.17, 0.18 + (z - 0.5) * 0.06, z), (0, 0.21 + (z - 0.5) * 0.06, z + 0.01), (0.17, 0.18 + (z - 0.5) * 0.06, z)], 0.02 if z < 0.7 else 0.03)


def lareira():
    p, d, k = mat("tijolo", (0.6, 0.28, 0.2)), mat("madeira", MAD), mat("escuro", (0.05, 0.04, 0.04))
    p2 = mat("tijolo2", (0.5, 0.22, 0.16))
    caixa(k, (0.86, 0.06, 0.78), (0, 0.17, 0.42), 0)
    caixa(mat("pedra", (0.5, 0.48, 0.46)), (1.7, 0.7, 0.07), (0, -0.05, 0.035), 0.02)
    random.seed(2)
    for lin in range(13):   # tijolinhos de verdade
        z = 0.105 + lin * 0.08
        x = -0.77 + (0.085 if lin % 2 else 0)
        while x < 0.78:
            if abs(x) > 0.42 or z > 0.8 - 0.12 * (abs(x) / 0.42) ** 2:
                caixa(p if random.random() < 0.6 else p2, (0.16, 0.34 + random.uniform(0, 0.012), 0.07), (x, 0.03, z), 0.01, 2)
            x += 0.17
    caixa(mat("argamassa", (0.72, 0.68, 0.62)), (0.36, 0.3, 1.06), (-0.62, 0.04, 0.6), 0)
    caixa(mat("argamassa", (0.72, 0.68, 0.62)), (0.36, 0.3, 1.06), (0.62, 0.04, 0.6), 0)
    caixa(d, (1.85, 0.46, 0.09), (0, -0.01, 1.17), 0.02, 4)
    for s in (-1, 1):
        tube(mat("tronco", (0.35, 0.2, 0.1)), [(-0.24, 0.03 * s, 0.13), (0.24, -0.05 * s, 0.13 + 0.03)], 0.045)
    tube(mat("tronco", (0.35, 0.2, 0.1)), [(-0.2, 0.0, 0.22), (0.2, 0.03, 0.2)], 0.04)
    lathe(mat("latao", LATAO), [(0, 0), (0.05, 0), (0.02, 0.03), (0.02, 0.1), (0.035, 0.12), (0, 0.12)], (-0.7, 0, 1.215))
    lathe(mat("vela", (1, 0.95, 0.8)), [(0.018, 0), (0.018, 0.12), (0, 0.12)], (-0.7, 0, 1.33))
    lathe(mat("ceramica", (0.2, 0.45, 0.7)), [(0, 0), (0.05, 0), (0.09, 0.1), (0.04, 0.2), (0.06, 0.24), (0.05, 0.24), (0, 0.2)], (0.68, 0, 1.215))


def estante_livros():
    d = mat("madeira", MAD)
    L, H, P = 1.3, 1.9, 0.32
    caixa(d, (L, 0.02, H), (0, P / 2 - 0.01, H / 2), 0)
    for s in (-1, 1):
        caixa(d, (0.05, P, H), (s * (L / 2 - 0.025), 0, H / 2), 0.008)
    caixa(d, (L + 0.1, P + 0.06, 0.07), (0, 0, H + 0.02), 0.02, 4)
    cores = [mat("livro%d" % k, c) for k, c in enumerate(((0.65, 0.12, 0.1), (0.12, 0.3, 0.5), (0.15, 0.42, 0.25), (0.75, 0.55, 0.15), (0.4, 0.2, 0.45), (0.85, 0.8, 0.68)))]
    random.seed(9)
    for q in range(5):
        z = 0.08 + q * 0.36
        caixa(d, (L - 0.08, P - 0.02, 0.035), (0, 0, z), 0.006)
        x = -L / 2 + 0.07
        while x < L / 2 - 0.12:
            if random.random() < 0.09:
                x += random.uniform(0.08, 0.2)
                continue
            w, h = random.uniform(0.028, 0.06), random.uniform(0.19, 0.29)
            caixa(random.choice(cores), (w, 0.2, h), (x + w / 2, -0.02 - random.uniform(0, 0.025), z + 0.018 + h / 2), 0.005, 2, (0, random.choice((0, 0, 0, 0, 7)), 0))
            x += w + 0.004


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
    for x, y in ((-W + 0.12, -0.28), (W - 0.12, -0.28), (-0.38, 0.95)):
        lathe(k, [(0.03, 0.05), (0.035, 0.1), (0.05, 0.14), (0.045, 0.3), (0.075, 0.42), (0.075, 0.47), (0, 0.47)], (x, y, 0))
        ball(g, (x, y, 0.03), 0.03)
    caixa(k, (0.16, 0.03, 0.4), (0, -0.2, 0.27), 0.01)
    for i in (-1, 0, 1):
        caixa(g, (0.028, 0.1, 0.012), (0.05 * i, -0.26, 0.075), 0.005, 3)


def banco_piano():
    k, c = mat("laca", (0.035, 0.03, 0.035)), mat("couro_banco", (0.08, 0.07, 0.08))
    almofada(c, c, (0.66, 0.32, 0.08), (0, 0, 0.36), 0.02)
    caixa(k, (0.68, 0.34, 0.06), (0, 0, 0.3), 0.01)
    for sx in (-1, 1):
        for sy in (-1, 1):
            lathe(k, [(0.018, 0), (0.028, 0.15), (0.028, 0.28), (0, 0.28)], (0.29 * sx, 0.13 * sy, 0))


def barril():
    d, a = mat("madeira", MAD2), mat("ferro", (0.25, 0.25, 0.28))
    lathe(d, [(0, 0), (0.19, 0), (0.215, 0.1), (0.24, 0.3), (0.24, 0.4), (0.215, 0.6), (0.19, 0.7), (0.17, 0.7), (0.17, 0.68), (0, 0.68)], (0, 0, 0), steps=32)
    for z, r in ((0.07, 0.212), (0.2, 0.236), (0.5, 0.236), (0.63, 0.212)):
        lathe(a, [(r, z - 0.018), (r + 0.007, z - 0.016), (r + 0.007, z + 0.016), (r, z + 0.018)], (0, 0, 0), steps=32)
    for k in range(16):
        t = k / 16 * 2 * math.pi
        tube(mat("fresta", (0.25, 0.12, 0.06)), [(math.cos(t) * r, math.sin(t) * r, z) for z, r in ((0.01, 0.191), (0.1, 0.216), (0.3, 0.241), (0.4, 0.241), (0.6, 0.216), (0.69, 0.191))], 0.003)


def cacto():
    g, s = mat("cacto", (0.2, 0.5, 0.22)), mat("espinho", (0.95, 0.93, 0.7))
    P = chain([(0, 0, 0.05), (0, 0, 1.3)], [0.15, 0.13], 12) + chain([(0.1, 0, 0.5), (0.36, 0, 0.55), (0.38, 0, 0.95)], [0.085, 0.09, 0.08], 6) + chain([(-0.1, 0, 0.72), (-0.32, 0, 0.76), (-0.34, 0, 1.08)], [0.075, 0.08, 0.07], 6)
    o = blob("c", g, P, voxel=0.018, it=3, keep=0.5)
    random.seed(4)
    vs = list(o.data.vertices)
    for v in random.sample(vs, 110):
        n = Vector(v.normal)
        tube(s, [tuple(v.co), tuple(v.co + n * 0.03)], 0.0022)
    for k in range(6):
        a = k * math.pi / 3
        ball(mat("flor", (1, 0.35, 0.55)), (math.cos(a) * 0.035, math.sin(a) * 0.035, 1.45), (0.035, 0.035, 0.022))
    ball(mat("miolo", (1, 0.85, 0.2)), (0, 0, 1.465), 0.02)


def feno():
    c = mat("feno", (0.9, 0.72, 0.3))
    caixa(c, (0.8, 0.45, 0.42), (0, 0, 0.21), 0.05, 4)
    random.seed(8)
    for _ in range(130):
        s = random.choice((-1, 1))
        x, z = random.uniform(-0.38, 0.38), random.uniform(0.04, 0.4)
        a, b = random.uniform(-0.09, 0.09), random.uniform(-0.05, 0.05)
        if random.random() < 0.45:
            y = random.uniform(-0.2, 0.2)
            tube(mat("feno2", (0.98, 0.84, 0.45)), [(x, y, 0.42), (x + a, y + b, 0.43 + random.uniform(0, 0.02))], 0.004)
        else:
            tube(mat("feno2", (0.98, 0.84, 0.45)), [(x, 0.226 * s, z), (x + a, 0.236 * s, z + b)], 0.004)
    for x in (-0.22, 0.22):
        caixa(mat("corda", (0.55, 0.35, 0.18)), (0.018, 0.465, 0.435), (x, 0, 0.21), 0.05, 4)


def alvo_garrafa():
    v = mat("vidro_verde", (0.2, 0.6, 0.3))
    lathe(v, [(0, 0), (0.045, 0), (0.05, 0.01), (0.05, 0.13), (0.02, 0.18), (0.018, 0.24), (0.024, 0.245), (0.022, 0.26), (0, 0.26)], (0, 0, 0))
    lathe(mat("rotulo", (0.98, 0.93, 0.8)), [(0.051, 0.035), (0.0515, 0.11)], (0, 0, 0))
    lathe(mat("rolha", (0.75, 0.55, 0.35)), [(0.015, 0.25), (0.016, 0.285), (0, 0.287)], (0, 0, 0))


def alvo_lata():
    a = mat("cromado", CR)
    lathe(a, [(0, 0.005), (0.048, 0.005), (0.055, 0), (0.055, 0.008), (0.052, 0.012), (0.052, 0.138), (0.055, 0.142), (0.055, 0.15), (0.048, 0.146), (0, 0.146)], (0, 0, 0))
    lathe(mat("rotulo_lata", (0.88, 0.16, 0.12)), [(0.0525, 0.016), (0.0535, 0.02), (0.0535, 0.13), (0.0525, 0.134)], (0, 0, 0))
    lathe(mat("rotulo", (0.98, 0.93, 0.8)), [(0, 0.004), (0.026, 0.004), (0.028, 0)], (0, -0.053, 0.075), (90, 0, 0), steps=20)


def _placa(m, pts, y=0.0, e=0.03):
    bm = bmesh.new()
    a = [bm.verts.new((x, y - e / 2, z)) for x, z in pts]
    b = [bm.verts.new((x, y + e / 2, z)) for x, z in pts]
    bm.faces.new(a)
    bm.faces.new(b[::-1])
    for i in range(len(pts)):
        j = (i + 1) % len(pts)
        bm.faces.new((a[j], a[i], b[i], b[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return link("p", bm, m, False)


def alvo_bandido():
    """Bandido de madeira (raposa mascarada) que pula na janela: placa recortada e pintada."""
    d, k = mat("madeira", MAD2), mat("preto", (0.08, 0.06, 0.08))
    circ = lambda cx, cz, rx, rz, a0=0, a1=360, n=24: [(cx + math.cos(math.radians(a0 + (a1 - a0) * i / n)) * rx, cz + math.sin(math.radians(a0 + (a1 - a0) * i / n)) * rz) for i in range(n + (0 if a1 - a0 == 360 else 1))]
    _placa(d, [(-0.2, 0), (0.2, 0), (0.24, 0.3), (0.13, 0.42), (-0.13, 0.42), (-0.24, 0.3)], 0.01, 0.03)
    _placa(mat("poncho", (0.7, 0.2, 0.15)), [(-0.18, 0.03), (0.18, 0.03), (0.21, 0.29), (0.11, 0.39), (-0.11, 0.39), (-0.21, 0.29)], -0.01, 0.02)
    _placa(mat("listra", (1, 0.8, 0.3)), [(-0.195, 0.14), (0.195, 0.14), (0.2, 0.18), (-0.2, 0.18)], -0.022, 0.01)
    pele = mat("cara", (0.92, 0.5, 0.2))
    for s in (-1, 1):
        _placa(pele, [(0.05 * s, 0.6), (0.17 * s, 0.58), (0.15 * s, 0.76)][::s], -0.005, 0.02)
    _placa(pele, circ(0, 0.53, 0.15, 0.13), -0.01, 0.03)
    _placa(k, [(-0.14, 0.52), (0.14, 0.52), (0.14, 0.6), (-0.14, 0.6)], -0.028, 0.012)
    for s in (-1, 1):
        _placa(mat("branco", (1, 1, 1)), circ(0.055 * s, 0.56, 0.03, 0.026), -0.038, 0.01)
        _placa(k, circ(0.05 * s, 0.557, 0.012, 0.014), -0.045, 0.01)
    _placa(mat("focinho", (1, 0.92, 0.8)), circ(0, 0.475, 0.07, 0.05), -0.03, 0.02)
    _placa(k, circ(0, 0.5, 0.022, 0.016), -0.045, 0.012)
    _placa(mat("chapeu", (0.25, 0.15, 0.1)), circ(0, 0.67, 0.23, 0.035), -0.02, 0.03)
    _placa(mat("chapeu", (0.25, 0.15, 0.1)), [(-0.12, 0.67), (0.12, 0.67), (0.1, 0.82), (0.02, 0.79), (-0.1, 0.83)], -0.02, 0.03)
    # alvo no peito
    for r, c, y in ((0.085, (1, 1, 1), -0.03), (0.057, (0.9, 0.15, 0.12), -0.036), (0.028, (1, 0.85, 0.2), -0.042)):
        _placa(mat("alvo%d" % int(r * 1000), c), circ(0, 0.25, r, r), y, 0.01)


def alvo_pato():
    y = mat("pato", (1, 0.8, 0.12))
    P = [(-0.17, 0.02), (0.12, 0.02), (0.17, 0.09), (0.15, 0.16), (0.09, 0.18), (0.13, 0.22), (0.21, 0.225), (0.2, 0.25), (0.135, 0.265), (0.115, 0.32), (0.05, 0.345), (-0.005, 0.31), (-0.01, 0.24), (0.0, 0.19), (-0.08, 0.17), (-0.2, 0.2), (-0.21, 0.1)]
    _placa(y, P, 0, 0.03)
    _placa(mat("bico", (1, 0.45, 0.1)), [(0.125, 0.215), (0.215, 0.222), (0.205, 0.255), (0.128, 0.268)], -0.004, 0.034)
    _placa(mat("preto", (0.05, 0.05, 0.05)), [(0.07, 0.27), (0.09, 0.27), (0.09, 0.295), (0.07, 0.295)], -0.01, 0.03)
    circ = lambda r: [(-0.03 + math.cos(k * math.pi / 10) * r, 0.1 + math.sin(k * math.pi / 10) * r) for k in range(20)]
    _placa(mat("branco", (1, 1, 1)), circ(0.06), -0.018, 0.01)
    _placa(mat("vermelho", (0.9, 0.12, 0.1)), circ(0.035), -0.024, 0.01)


def saloon():
    """Fachada de três casinhas com janelas onde aparecem os alvos. Largura 10 m, vãos das janelas abertos."""
    random.seed(6)
    cores = [((0.62, 0.32, 0.18), (0.95, 0.85, 0.6)), ((0.3, 0.48, 0.5), (0.95, 0.9, 0.8)), ((0.72, 0.52, 0.28), (0.45, 0.18, 0.12))]
    for c in range(3):
        x0 = -5 + c * 3.34
        L = 3.3
        par, tr = mat("madeira_casa%d" % c, cores[c][0]), mat("frizo%d" % c, cores[c][1])
        jan = [(x0 + 0.55, 1.3), (x0 + L / 2, 1.3), (x0 + L - 0.55, 1.3)] if c != 1 else [(x0 + 0.6, 1.3), (x0 + L - 0.6, 1.3)]
        porta = (x0 + L / 2) if c == 1 else None
        H = 2.35 + (0.35 if c == 1 else 0)
        n = int(H / 0.13)
        for i in range(n):   # tábuas, abrindo os vãos
            z0, z1 = i * 0.13, (i + 1) * 0.13 - 0.008
            cortes = [(x - 0.3, x + 0.3) for x, z in jan if z1 > z - 0.35 and z0 < z + 0.4]
            if porta is not None and z0 < 1.55:
                cortes.append((porta - 0.42, porta + 0.42))
            x = x0
            for a, b in sorted(cortes) + [(x0 + L, x0 + L)]:
                if a - x > 0.02:
                    caixa(par, (a - x, 0.05, z1 - z0), ((x + a) / 2, random.uniform(-0.006, 0.006), (z0 + z1) / 2), 0.006, 1)
                x = b
        for wx, wz in jan:
            for s in (-1, 1):
                caixa(tr, (0.07, 0.09, 0.86), (wx + 0.33 * s, -0.02, wz + 0.02), 0.01, 2)
            caixa(tr, (0.8, 0.14, 0.07), (wx, -0.04, wz - 0.4), 0.01, 2)
            caixa(tr, (0.8, 0.1, 0.08), (wx, -0.03, wz + 0.46), 0.01, 2)
        if porta is not None:
            for s in (-1, 1):
                caixa(tr, (0.08, 0.1, 1.6), (porta + 0.46 * s, -0.02, 0.8), 0.01, 2)
            caixa(tr, (1.05, 0.12, 0.1), (porta, -0.03, 1.62), 0.01, 2)
        for s in (0, 1):
            caixa(tr, (0.1, 0.1, H), (x0 + 0.05 + s * (L - 0.1), -0.02, H / 2), 0.01, 2)
        # platibanda e telhadinho
        caixa(tr, (L + 0.06, 0.2, 0.1), (x0 + L / 2, -0.06, H + 0.03), 0.015, 2)
        caixa(par, (L * 0.62, 0.06, 0.45), (x0 + L / 2, 0, H + 0.28), 0.012, 2)
        caixa(tr, (L * 0.66, 0.12, 0.06), (x0 + L / 2, -0.02, H + 0.52), 0.012, 2)
        for i in range(9):
            caixa(mat("telha%d" % (i % 2), (0.45, 0.2, 0.13) if i % 2 else (0.52, 0.25, 0.16)), (L / 9 - 0.015, 0.62, 0.035), (x0 + L * (i + 0.5) / 9, -0.33, 1.98 if c != 1 else 2.02), 0.008, 1, (16, 0, 0))


def portinhola():
    """Porta vai-e-vem de saloon (um lado; dobradiça em x=0)."""
    d = mat("madeira", MAD2)
    n = 16
    topo = lambda t: 1.12 + 0.13 * math.cos(t * math.pi) ** 1 * 0.5 + 0.06
    base = lambda t: 0.42 - 0.09 * math.cos(t * math.pi) * 0.5
    malha(d, [[(t / n * 0.7, e, (topo(t / n) if z else base(t / n))) for t in range(n + 1)] for e, z in ((-0.018, 0), (-0.018, 1), (0.018, 1), (0.018, 0), (-0.018, 0))])
    for i in range(9):
        caixa(mat("madeira2", MAD), (0.5, 0.05, 0.03), (0.35, 0, 0.52 + i * 0.062), 0.008, 2, (28, 0, 0))
    for x in (0.03, 0.67):
        caixa(d, (0.06, 0.05, 0.75), (x, 0, 0.8), 0.012, 2)


def porta():
    """Folha de porta com almofadas (dobradiça em x=0, 0,9 m)."""
    d, d2, g = mat("madeira", MAD2), mat("madeira2", MAD), mat("latao", LATAO)
    caixa(d, (0.9, 0.05, 1.9), (0.45, 0, 0.955), 0.006)
    for z, h in ((0.5, 0.7), (1.36, 0.76)):
        for x in (0.25, 0.65):
            caixa(d2, (0.3, 0.07, h), (x, 0, z), 0.015, 3)
    for s in (-1, 1):
        ball(g, (0.83, 0.06 * s, 0.9), 0.03)
        lathe(g, [(0.035, 0), (0.03, 0.01), (0.012, 0.02), (0.012, 0.05)], (0.83, 0.025 * s, 0.9), (-90 * s, 0, 0))


def mesa_russa():
    """Mesa redonda de porão: tampo de feltro verde-escuro gasto, borda de madeira com marcas de copo."""
    d, f, g = mat("madeira", MAD), mat("feltro", (0.35, 0.08, 0.1)), mat("latao", LATAO)
    lathe(d, [(0.62, 0.56), (0.74, 0.555), (0.76, 0.575), (0.75, 0.605), (0.66, 0.615), (0.64, 0.6)], (0, 0, 0), steps=48)
    lathe(f, [(0, 0.6), (0.65, 0.6)], (0, 0, 0), steps=48)
    lathe(g, [(0.2, 0.6005), (0.205, 0.603), (0.21, 0.6005)], (0, 0, 0), steps=48)
    lathe(d, [(0.24, 0.0), (0.26, 0.04), (0.1, 0.1), (0.08, 0.3), (0.12, 0.46), (0.3, 0.55), (0, 0.55)], (0, 0, 0), steps=32)


def caixote():
    d, d2 = mat("madeira", MAD2), mat("madeira2", MAD)
    caixa(d2, (0.56, 0.56, 0.56), (0, 0, 0.29), 0)
    for s in (-1, 1):
        for i in range(4):
            z = 0.08 + i * 0.14
            caixa(d, (0.6, 0.02, 0.125), (0, 0.29 * s, z), 0.005, 1)
            caixa(d, (0.02, 0.6, 0.125), (0.29 * s, 0, z), 0.005, 1)
        caixa(d, (0.6, 0.02, 0.09), (0, 0.306 * s, 0.29), 0.005, 1, (0, 40, 0))
        for i in range(4):
            caixa(d, (0.6, 0.135, 0.02), (0, -0.215 + i * 0.143, 0.29 + 0.285 * s), 0.005, 1)


# ---------------------------------------------------------------- quintal

def arvore():
    t = mat("tronco", (0.36, 0.22, 0.12))
    tube(t, [(0, 0, -0.1), (0.04, 0.02, 0.7), (-0.05, 0, 1.5), (0.02, 0.03, 2.2)], 0.15)
    for a, z, l in ((0.4, 1.35, 0.9), (2.5, 1.6, 0.8), (4.4, 1.5, 0.85)):
        tube(t, [(0, 0, z), (math.cos(a) * l * 0.5, math.sin(a) * l * 0.5, z + 0.3), (math.cos(a) * l, math.sin(a) * l, z + 0.75)], 0.06)
    for k in range(5):
        a = k * TAU / 5
        tube(t, [(math.cos(a) * 0.08, math.sin(a) * 0.08, 0.16), (math.cos(a) * 0.24, math.sin(a) * 0.24, 0.03), (math.cos(a) * 0.36, math.sin(a) * 0.36, -0.05)], 0.05)
    random.seed(4)
    for nome, c, n, dz in (("folha", (0.16, 0.42, 0.16), 15, 0), ("folha2", (0.26, 0.55, 0.2), 9, 0.28)):
        blob("p", mat(nome, c), [((math.cos(i * 2.4) * (0.2 + 0.72 * (i / n)), math.sin(i * 2.4) * (0.2 + 0.72 * (i / n)), 2.45 + dz + random.uniform(-0.35, 0.45)), random.uniform(0.34, 0.5)) for i in range(n)], voxel=0.05, it=3)


def arbusto():
    random.seed(8)
    blob("p", mat("folha", (0.18, 0.44, 0.18)), [((random.uniform(-0.45, 0.45), random.uniform(-0.18, 0.18), random.uniform(0.12, 0.42)), random.uniform(0.16, 0.25)) for _ in range(16)], voxel=0.03, it=3)
    f = [mat("flor%d" % k, c) for k, c in enumerate(((0.95, 0.35, 0.45), (0.98, 0.85, 0.35)))]
    for k in range(14):
        a = k * 2.4
        ball(f[k % 2], (math.cos(a) * 0.45, -0.24 + 0.1 * math.sin(a * 3), 0.2 + (k % 5) * 0.09), 0.032, seg=8)


def banco_praca():
    d, f = mat("madeira", MAD2), mat("ferro", (0.12, 0.13, 0.15))
    for i in range(4):
        caixa(d, (1.5, 0.09, 0.03), (0, -0.2 + i * 0.105, 0.42), 0.01)
    for i in range(3):
        caixa(d, (1.5, 0.028, 0.09), (0, 0.2 + i * 0.03, 0.56 + i * 0.115), 0.01, 3, (-14, 0, 0))
    for s in (-1, 1):
        x = 0.6 * s
        tube(f, [(x, -0.26, 0.0), (x, -0.22, 0.22), (x, -0.24, 0.4), (x, 0.16, 0.4), (x, 0.28, 0.86)], 0.02)
        tube(f, [(x, 0.3, 0.0), (x, 0.16, 0.2), (x, 0.14, 0.4)], 0.02)
        tube(f, [(x, 0.21, 0.62), (x, -0.05, 0.64), (x, -0.24, 0.6), (x, -0.24, 0.4)], 0.018)


def poste():
    f, l = mat("ferro", (0.12, 0.13, 0.15)), mat("lampada", (1, 0.9, 0.65))
    lathe(f, [(0, 0), (0.16, 0), (0.16, 0.05), (0.1, 0.12), (0.07, 0.3), (0.045, 0.36), (0.04, 2.3), (0.06, 2.34), (0.12, 2.42), (0.13, 2.45), (0, 2.45)], (0, 0, 0))
    lathe(l, [(0.1, 2.45), (0.15, 2.6), (0.14, 2.76), (0.1, 2.8)], (0, 0, 0))
    lathe(f, [(0.18, 2.79), (0.17, 2.82), (0.06, 2.92), (0.02, 2.95), (0.03, 2.98), (0, 3.02)], (0, 0, 0))


def fogueira():
    p, t = mat("pedra", (0.5, 0.48, 0.46)), mat("tronco", (0.33, 0.19, 0.1))
    random.seed(6)
    for k in range(12):
        a = k * TAU / 12
        blob("p", p, [((math.cos(a) * 0.52, math.sin(a) * 0.52, 0.07), (random.uniform(0.1, 0.14), random.uniform(0.09, 0.12), random.uniform(0.08, 0.12)))], voxel=0.022, it=2)
    for k in range(6):
        a = k * TAU / 6 + 0.3
        tube(t, [(math.cos(a) * 0.36, math.sin(a) * 0.36, 0.04), (math.cos(a) * 0.05, math.sin(a) * 0.05, 0.34)], 0.045)
    lathe(mat("cinza", (0.12, 0.1, 0.1)), [(0, 0.02), (0.44, 0.015)], (0, 0, 0))


def tronco_banco():
    t, c = mat("tronco", (0.36, 0.22, 0.12)), mat("corte", (0.75, 0.55, 0.32))
    lathe(t, [(0.2, -0.6), (0.21, -0.3), (0.2, 0.0), (0.212, 0.35), (0.2, 0.6)], (0, 0, 0.21), (0, 90, 0))
    for s in (-1, 1):
        lathe(c, [(0, 0), (0.19, 0), (0.2, -0.01)], (0.602 * s, 0, 0.21), (0, 90 * s, 0))
        for r in (0.06, 0.12):
            lathe(t, [(r, 0), (r + 0.008, 0.002), (r + 0.016, 0)], (0.602 * s, 0, 0.21), (0, 90 * s, 0))


def espreguicadeira():
    d, p, w = mat("madeira", MAD2), mat("tecido_listra", (0.2, 0.55, 0.75)), mat("tecido_branco", (0.96, 0.95, 0.9))
    for s in (-1, 1):
        caixa(d, (0.05, 1.7, 0.05), (0.32 * s, 0, 0.27), 0.01)
        for y in (-0.7, 0.45):
            caixa(d, (0.05, 0.05, 0.27), (0.32 * s, y, 0.135), 0.01)
        caixa(d, (0.045, 0.72, 0.045), (0.3 * s, 0.6, 0.5), 0.01, 3, (40, 0, 0))
    almofada(p, w, (0.6, 1.15, 0.09), (0, -0.25, 0.33), 0.02)
    o = almofada(p, w, (0.6, 0.72, 0.09), (0, 0, 0), 0.02)
    for q in [o] if o is not None else []:
        q.rotation_euler = (math.radians(40), 0, 0)
        q.location = (0, 0.58, 0.55)
        bpy.context.view_layer.update()
        q.data.transform(q.matrix_world)
        q.rotation_euler, q.location = (0, 0, 0), (0, 0, 0)


def guarda_sol():
    f, a, b = mat("madeira", MAD2), mat("tecido_a", (0.88, 0.22, 0.2)), mat("tecido_b", (0.97, 0.94, 0.86))
    lathe(mat("pedra", (0.5, 0.48, 0.46)), [(0, 0), (0.24, 0), (0.24, 0.07), (0.05, 0.1), (0, 0.1)], (0, 0, 0))
    lathe(f, [(0.022, 0.08), (0.022, 2.3), (0.035, 2.33), (0, 2.38)], (0, 0, 0), steps=12)
    n = 8
    for k in range(n):
        ln = []
        for i in range(7):
            r, z = 1.15 * i / 6, 2.28 - 0.42 * (i / 6) ** 1.7
            ln.append([(math.cos(t) * r * (1 - 0.05 * math.sin((t * n / TAU % 1) * math.pi)), math.sin(t) * r * (1 - 0.05 * math.sin((t * n / TAU % 1) * math.pi)), z) for t in [TAU * (k + j / 5) / n for j in range(6)]])
        malha(a if k % 2 else b, ln)
        malha(a if k % 2 else b, [[(x, y, z - 0.006) for x, y, z in reversed(l)] for l in ln])


def gol():
    w, r = mat("esmalte", (0.95, 0.95, 0.95)), mat("rede", (0.85, 0.87, 0.9))
    L, H, P = 1.3, 1.5, 0.75
    tube(w, [(-L, 0, H), (L, 0, H)], 0.045)
    for s in (-1, 1):
        ball(w, (L * s, 0, H), 0.045)
        tube(w, [(L * s, 0, 0), (L * s, 0, H)], 0.045)
        tube(w, [(L * s, 0, H), (L * s, P, 0.02)], 0.02)
        tube(w, [(L * s, P, 0.02), (L * s, 0, 0.02)], 0.02)
    tube(w, [(-L, P, 0.02), (L, P, 0.02)], 0.02)
    for i in range(1, 14):
        x = -L + 2 * L * i / 14
        tube(r, [(x, 0, H), (x, P, 0.02)], 0.006)
    for i in range(1, 9):
        y, z = P * i / 9, H - (H - 0.02) * i / 9
        tube(r, [(-L, y, z), (L, y, z)], 0.006)
        for s in (-1, 1):
            tube(r, [(L * s, 0, z), (L * s, y, z)], 0.006)


def churrasqueira():
    k, a, d = mat("escuro", (0.09, 0.09, 0.1)), mat("cromado", CR), mat("madeira", MAD2)
    c = mat("carne", (0.55, 0.24, 0.14))
    lathe(k, [(0, 0.55), (0.18, 0.57), (0.32, 0.68), (0.36, 0.82), (0.375, 0.83), (0.34, 0.83), (0.3, 0.7), (0, 0.62)], (0, 0, 0), steps=40)
    for q in range(3):
        t = q * TAU / 3 + 0.5
        tube(a, [(math.cos(t) * 0.2, math.sin(t) * 0.2, 0.62), (math.cos(t) * 0.38, math.sin(t) * 0.38, 0)], 0.016)
    ring(a, (0, 0, 0.84), 0.345, 0.008, (0, 0, 0))
    for i in range(11):
        x = -0.3 + i * 0.06
        y = math.sqrt(max(0, 0.34 ** 2 - x * x))
        tube(a, [(x, -y, 0.84), (x, y, 0.84)], 0.005)
    for x, y, g in ((-0.12, 0.05, 20), (0.1, 0.12, -30), (0.06, -0.12, 60)):
        blob("p", c, [((x, y, 0.868), (0.085, 0.055, 0.022)), ((x + 0.05, y + 0.02, 0.868), (0.05, 0.04, 0.02))], voxel=0.012, it=2)
    for i in range(4):
        caixa(d, (0.42, 0.1, 0.022), (0.66, -0.16 + i * 0.107, 0.8), 0.006)
    for s in (-1, 1):
        caixa(d, (0.04, 0.04, 0.8), (0.82, 0.17 * s, 0.4), 0.006)
    caixa(d, (0.24, 0.06, 0.025), (0.44, 0, 0.785), 0.004)
    lathe(mat("molho", (0.8, 0.12, 0.1)), [(0, 0.81), (0.03, 0.81), (0.032, 0.92), (0.01, 0.95), (0.01, 0.98), (0, 0.98)], (0.7, 0.08, 0))
    lathe(mat("molho2", (0.95, 0.75, 0.15)), [(0, 0.81), (0.03, 0.81), (0.032, 0.92), (0.01, 0.95), (0.01, 0.98), (0, 0.98)], (0.78, 0.05, 0))


def mesa_piquenique():
    d = mat("madeira", MAD2)
    for i in range(5):
        caixa(d, (1.7, 0.145, 0.04), (0, -0.31 + i * 0.155, 0.68), 0.01)
    for s in (-1, 1):
        for i in range(2):
            caixa(d, (1.7, 0.13, 0.035), (0, (0.62 + i * 0.14) * s, 0.4), 0.01)
        for q in (-1, 1):
            caixa(d, (0.06, 0.09, 0.95), (0.62 * q, 0.42 * s, 0.33), 0.01, 3, (32 * s, 0, 0))
    for q in (-1, 1):
        caixa(d, (0.05, 1.5, 0.08), (0.62 * q, 0, 0.36), 0.01)


def balanco():
    f, d, c = mat("ferro_vermelho", (0.8, 0.2, 0.15)), mat("madeira", MAD2), mat("corrente", (0.6, 0.6, 0.62))
    for s in (-1, 1):
        for q in (-1, 1):
            tube(f, [(1.2 * s, 0.75 * q, 0), (1.05 * s, 0, 2.1)], 0.04)
    tube(f, [(-1.05, 0, 2.1), (1.05, 0, 2.1)], 0.045)
    for x in (-0.5, 0.5):
        o = [caixa(d, (0.44, 0.2, 0.035), (x, 0, 0.42), 0.01)]
        for s in (-1, 1):
            o.append(tube(c, [(x + 0.19 * s, 0, 0.43), (x + 0.19 * s, 0, 2.08)], 0.009))
        join("X_Assento%d" % (0 if x < 0 else 1), o, (x, 0, 2.08))   # gira em volta da barra de cima


def cerca():
    d = mat("madeira_clara", (0.72, 0.52, 0.34))
    for i in range(8):
        x = -0.875 + i * 0.25
        malha(d, [[(x - 0.1, y, 0), (x + 0.1, y, 0), (x + 0.1, y, 1.15), (x, y, 1.27), (x - 0.1, y, 1.15), (x - 0.1, y, 0)] for y in (-0.015, 0.015)], tampas=True)
    for z in (0.3, 0.9):
        caixa(d, (2.0, 0.04, 0.09), (0, 0.035, z), 0.006)


TAU = math.tau
TUDO = {f.__name__: f for f in (privada, pia, banheira, chuveiro, cama, criado_mudo, abajur, guarda_roupa, tv, tv_grande, video, radio, fogao, geladeira, bancada, armario, mesa_jantar, cadeira, lareira, estante_livros,
                                piano, banco_piano, barril, cacto, feno, alvo_garrafa, alvo_lata, alvo_bandido, alvo_pato, saloon, portinhola, porta, mesa_russa, caixote,
                                arvore, arbusto, banco_praca, poste, fogueira, tronco_banco, espreguicadeira, guarda_sol, gol, churrasqueira, mesa_piquenique, balanco, cerca)}
if __name__ == "__main__":
    quais = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for n, f in TUDO.items():
        if not quais or n in quais:
            clear()
            f()
            salva(n)
    if not quais or "cama_rosa" in quais:
        clear()
        cama((0.85, 0.35, 0.5))
        salva("cama_rosa")
