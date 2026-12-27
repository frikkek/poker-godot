"""Mesa de sinuca do jogo, com as medidas EXATAS da física (scripts/sinuca/sinuca_game.gd):
pano furado de verdade nas 6 caçapas, tabelas com bico cortado em ângulo, couro e cantoneira de latão,
redinha, losangos de madrepérola, saia de madeira e pés torneados.

Uso: "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b -P tools/blender_sinuca.py
Saída: poker/assets/models/sinuca_mesa.glb  (origem = centro do pano, no nível do pano)
"""
import math
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_modelos as bm

W, H = 2.24, 1.12
R = 0.028
JAW_C, JAW_S = 0.07, 0.052
FUNDO_C, FUNDO_S = 0.03, 0.045
NOSE = 0.036                 # altura do bico da tabela
RAIL = 0.055                 # profundidade da tabela (pano)
FRAME = 0.135                # madeira em volta
TOP = 0.046                  # altura da madeira acima do pano
HOLES = [(sx * (W / 2 + FUNDO_C), sy * (H / 2 + FUNDO_C), 0.06) for sx in (-1, 1) for sy in (-1, 1)] + [(0, sy * (H / 2 + FUNDO_S), 0.0535) for sy in (-1, 1)]


def mesh(name, verts, faces, m, bevel=0.0, segs=2, smooth=False):
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.update()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    o.select_set(False)
    return bm.finish(o, m, bevel, segs, smooth=smooth)


def drill(o, holes, depth=0.6):
    """Fura "o" com cilindros (as caçapas)."""
    for x, y, r in holes:
        bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=depth, location=(x, y, 0), vertices=48)
        c = bpy.context.active_object
        md = o.modifiers.new("furo", "BOOLEAN")
        md.operation = "DIFFERENCE"
        md.solver = "EXACT"
        md.object = c
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.modifier_apply(modifier=md.name)
        bpy.data.objects.remove(c, do_unlink=True)


def cushion(a0, a1, b0, b1, side, axis, m):
    """Tabela: bico de a0 a a1 (na linha de jogo) e fundo de b0 a b1. side = +1/-1, axis = 'x' (compridas) ou 'y'."""
    half = (H if axis == "x" else W) / 2
    prof = [(half, NOSE - 0.012), (half, NOSE), (half + 0.012, TOP - 0.003), (half + RAIL, TOP - 0.001), (half + RAIL, -0.004), (half + 0.012, -0.004)]
    vs = []
    for k in (0, 1):
        for d, z in prof:
            t = (d - half) / RAIL
            along = (a0 + (b0 - a0) * t) if k == 0 else (a1 + (b1 - a1) * t)
            vs.append((along, side * d, z) if axis == "x" else (side * d, along, z))
    n = len(prof)
    fs = [tuple(range(n)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    return mesh("tabela", vs, fs, m, 0.0025, 3, smooth=True)


def faixa(x, y, out, span, r0, r1, z0, z1, m, n=48):
    """Pedaço de anel com grossura, de r0 a r1 e de z0 a z1."""
    vs, fs = [], []
    for k in range(n + 1):
        t = out + span * (2 * k / n - 1)
        for rr, z in ((r0, z0), (r0, z1), (r1, z1), (r1, z0)):
            vs.append((x + math.cos(t) * rr, y + math.sin(t) * rr, z))
    for k in range(n):
        for q in range(4):
            fs.append((k * 4 + q, k * 4 + (q + 1) % 4, k * 4 + 4 + (q + 1) % 4, k * 4 + 4 + q))
    fs += [(0, 1, 2, 3), tuple(n * 4 + q for q in (3, 2, 1, 0))]
    o = mesh("faixa", vs, fs, m, 0.0018, 2, smooth=True)
    o.data.set_sharp_from_angle(angle=math.radians(40))
    return o


def main():
    bm.clear()
    felt = bm.mat("feltro", (0.05, 0.36, 0.16), 0.95)
    cloth = bm.mat("tabela", (0.04, 0.3, 0.13), 0.95)
    wood = bm.WOOD
    dark = bm.mat("madeira_escura", (0.13, 0.045, 0.02), 0.35, coat=0.8)
    black = bm.mat("cacapa", (0.006, 0.006, 0.006), 1.0)
    pearl = bm.mat("perola", (0.93, 0.92, 0.86), 0.2)
    net = bm.mat("rede", (0.62, 0.5, 0.32), 0.9)

    # pano furado
    slab = bm.box((W + 2 * RAIL, H + 2 * RAIL, 0.03), (0, 0, -0.015), felt, 0.0)
    drill(slab, HOLES)

    # tabelas: compridas (2 de cada lado) e curtas
    g, gm = 0.0506, 0.006
    for s in (-1, 1):
        for d in (-1, 1):
            a, b = sorted([d * JAW_S, d * (W / 2 - JAW_C)])
            if d > 0:
                cushion(a, b, a - gm, b + g, s, "x", cloth)
            else:
                cushion(a, b, a - g, b + gm, s, "x", cloth)
        cushion(-(H / 2 - JAW_C), H / 2 - JAW_C, -(H / 2 - JAW_C + g), H / 2 - JAW_C + g, s, "y", cloth)

    # moldura de madeira com o vão das caçapas recortado
    ow, oh = W + 2 * (RAIL + FRAME), H + 2 * (RAIL + FRAME)
    frame = bm.box((ow, oh, 0.075), (0, 0, TOP - 0.0375), wood, 0.0)
    bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, 0))
    c = bpy.context.active_object
    c.scale = (W + 2 * RAIL - 0.002, H + 2 * RAIL - 0.002, 1)
    md = frame.modifiers.new("vao", "BOOLEAN")
    md.operation = "DIFFERENCE"
    md.object = c
    bpy.context.view_layer.objects.active = frame
    bpy.ops.object.modifier_apply(modifier=md.name)
    bpy.data.objects.remove(c, do_unlink=True)
    md = frame.modifiers.new("bevel", "BEVEL")
    md.width = 0.012
    md.segments = 4
    md.limit_method = "ANGLE"
    md.angle_limit = math.radians(50)
    bpy.ops.object.modifier_apply(modifier=md.name)
    drill(frame, [(x, y, r + 0.011) for x, y, r in HOLES])
    frame.data.shade_smooth()
    frame.data.set_sharp_from_angle(angle=math.radians(35))
    md = frame.modifiers.new("n", "WEIGHTED_NORMAL")
    md.keep_sharp, md.weight = True, 100

    # caçapas: copo preto, boquilha de couro só do lado de fora, latão por cima e redinha
    for i, (x, y, r) in enumerate(HOLES):
        bm.lathe([(r + 0.0005, -0.0006), (r - 0.0015, -0.003), (r - 0.002, -0.03), (r - 0.004, -0.12), (r * 0.7, -0.17), (0.0, -0.175)], (x, y, 0), black, steps=40)
        out = math.atan2(math.copysign(1, y), math.copysign(1, x) if abs(x) > 0.1 else 0)
        span = math.radians(104 if i < 4 else 74)
        fundo = [[(x + math.cos(out + t) * (r + 0.0095), y + math.sin(out + t) * (r + 0.0095), z) for t in [span * 1.04 * (k / 30 - 1) for k in range(61)]] for z in (-0.004, TOP)]
        mesh("fundo", fundo[0] + fundo[1], [(k, k + 1, k + 62, k + 61) for k in range(60)], black)
        # cantoneira: couro na beirada e uma chapa de latão lisa por cima da madeira
        faixa(x, y, out, span, r + 0.0085, r + 0.019, TOP - 0.02, TOP + 0.0035, bm.LEATHER)
        faixa(x, y, out, span, r + 0.0195, r + 0.031, TOP - 0.02, TOP + 0.0022, bm.BRASS)
        for k in range(12):   # redinha embaixo da mesa
            for tw in (-1, 1):
                pts = []
                for j in range(5):
                    f = j / 4
                    a = 2 * math.pi * k / 12 + tw * f * 1.1
                    rr = r * (1.02 - 0.45 * f)
                    pts.append((x + math.cos(a) * rr, y + math.sin(a) * rr, -0.2 - 0.13 * f))
                bm.tube(pts, 0.0016, net, sides=4)
        bm.torus(r * 1.02, 0.005, (x, y, -0.2), bm.BRASS)

    # losangos de madrepérola (3 entre cada par de caçapas)
    def diamond(x, y):
        a, b, z = 0.0095, 0.0055, TOP + 0.0006
        if abs(y) > H / 2:
            a, b = b, a
        mesh("perola", [(x - a, y, z), (x, y - b, z), (x + a, y, z), (x, y + b, z), (x, y, z + 0.0012)],
             [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)], pearl)
    fy, fx = H / 2 + RAIL + FRAME * 0.5, W / 2 + RAIL + FRAME * 0.5
    for s in (-1, 1):
        for k in (1, 2, 3, 5, 6, 7):
            diamond(-W / 2 + W * k / 8, s * fy)
        for k in (1, 2, 3):
            diamond(s * fx, -H / 2 + H * k / 4)

    # saia, frisos de latão e pés
    bm.box((ow - 0.05, oh - 0.05, 0.15), (0, 0, -0.105), dark, 0.02, 4)
    apron = bpy.context.active_object
    drill(apron, [(x, y, r + 0.004) for x, y, r in HOLES], 1.0)
    for z, e in ((-0.036, 0.03), (-0.178, 0.045)):
        t = 0.004
        for s in (-1, 1):
            bm.box((ow - e, t * 2, t * 2), (0, s * (oh - e) / 2, z), bm.BRASS, 0.002)
            bm.box((t * 2, oh - e, t * 2), (s * (ow - e) / 2, 0, z), bm.BRASS, 0.002)
    for s in (-1, 1):   # almofadas entalhadas na saia
        for k in (-1, 1):
            bm.box((0.86, 0.012, 0.085), (k * 0.55, s * (oh - 0.05) / 2, -0.107), wood, 0.008, 3)
        bm.box((0.012, 0.86, 0.085), (s * (ow - 0.05) / 2, 0, -0.107), wood, 0.008, 3)
    for sx in (-1, 1):
        for sy in (-1, 1):
            bm.box((0.17, 0.17, 0.05), (sx * (ow / 2 - 0.15), sy * (oh / 2 - 0.15), -0.2), dark, 0.012, 3)
    bm.export("sinuca_mesa")


main()
print("pronto")
