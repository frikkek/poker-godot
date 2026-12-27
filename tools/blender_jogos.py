"""Peças do Blender usadas DENTRO dos jogos de mesa (o tampo de cada jogo continua no código,
porque as cartas/peças/bolas dependem das medidas exatas dele).

Uso: "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b -P tools/blender_jogos.py
Saída em poker/assets/models:
  pe_mesa.glb   pé torneado de mesa redonda/oval (altura 1 m; o jogo estica até a altura do tampo)
  perna.glb     perna torneada de mesa quadrada/sinuca (altura 1 m)
  taco.glb      taco de sinuca: ponta na origem, cabo para trás (no Godot, +Z), 1,45 m
A cadeira estofada é a mesma do salão (cadeira.glb, de blender_estofados.py).
"""
import math
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_modelos as bm


def pe_mesa():
    bm.clear()
    bm.lathe([(0.05, 0.0), (0.5, 0.0), (0.53, 0.03), (0.46, 0.09), (0.22, 0.16), (0.15, 0.3), (0.19, 0.48),
              (0.13, 0.66), (0.17, 0.82), (0.32, 0.94), (0.36, 0.99), (0.05, 1.0)], (0, 0, 0), bm.WOOD)
    bm.torus(0.18, 0.016, (0, 0, 0.48), bm.BRASS)
    bm.torus(0.51, 0.014, (0, 0, 0.035), bm.BRASS)
    bm.torus(0.33, 0.012, (0, 0, 0.95), bm.BRASS)
    for k in range(4):   # garras de leão estilizadas no pé
        a = k * math.pi / 2 + math.pi / 4
        bm.ball(0.07, (math.cos(a) * 0.47, math.sin(a) * 0.47, 0.04), bm.BRASS, scale=(1.0, 1.0, 0.6))
    bm.export("pe_mesa")


def perna():
    bm.clear()
    bm.lathe([(0.0, 0.0), (0.38, 0.0), (0.42, 0.04), (0.3, 0.1), (0.36, 0.2), (0.24, 0.36), (0.3, 0.5),
              (0.22, 0.66), (0.34, 0.8), (0.44, 0.9), (0.44, 1.0), (0.0, 1.0)], (0, 0, 0), bm.WOOD, steps=24)
    bm.torus(0.3, 0.035, (0, 0, 0.5), bm.BRASS)
    bm.ball(0.36, (0, 0, 0.0), bm.BRASS, scale=(1, 1, 0.25))
    bm.export("perna")


def taco():
    bm.clear()
    rx = (math.pi / 2, 0, 0)
    L = 1.45
    maple = bm.mat("madeira_clara_taco", (0.86, 0.66, 0.4), 0.3, coat=0.8)
    ebony = bm.mat("madeira_escura_taco", (0.08, 0.04, 0.03), 0.25, coat=1.0)
    white = bm.mat("ferrule", (0.95, 0.94, 0.9), 0.2)
    chalk = bm.mat("giz_azul", (0.2, 0.45, 0.85), 0.9)
    rubber = bm.mat("borracha", (0.05, 0.05, 0.05), 0.8)
    # ponta (giz azul) e anel branco
    bm.cyl(0.0062, 0.012, (0, -0.006, 0), chalk, rot=rx, verts=16)
    bm.cyl(0.0064, 0.025, (0, -0.0245, 0), white, rot=rx, verts=16)
    # haste de madeira clara afinando (cone)
    bm.cyl(0.0105, 0.85, (0, -0.037 - 0.425, 0), maple, rot=rx, verts=20, r2=0.0066)
    # anel de latão na emenda
    bm.cyl(0.0115, 0.02, (0, -0.897, 0), bm.BRASS, rot=rx, verts=20)
    # cabo escuro com pontas claras decorativas (losangos)
    bm.cyl(0.0145, L - 0.92, (0, -0.907 - (L - 0.92) / 2, 0), ebony, rot=(-math.pi / 2, 0, 0), verts=24, r2=0.0115)
    for k in range(4):
        a = k * math.pi / 2
        o = bm.box((0.003, 0.16, 0.012), (math.cos(a) * 0.0118, -1.0, math.sin(a) * 0.0118), maple, bevel=0.001,
                   rot=(0, a, 0))
    for y in (-1.12, -1.3):
        bm.cyl(0.0148, 0.012, (0, y, 0), bm.BRASS, rot=rx, verts=24)
    # ponteira de borracha
    bm.ball(0.0147, (0, -L + 0.002, 0), rubber, scale=(1, 0.5, 1))
    bm.export("taco")


def mesa_cartada():
    """Móvel da Cartada em tamanho real (o pano, raio 1,65 a 0,76 m, fica no jogo): borda acolchoada baixa,
    gomos com costura, porta-copos entre as 8 cadeiras, anel das 4 cores no pano e pé central com 4 patas."""
    bm.clear()
    R, Y = 1.65, 0.76
    leather = bm.mat("couro_cartada", (0.16, 0.035, 0.06), 0.42, coat=0.3)
    seam = bm.mat("costura", (0.85, 0.7, 0.45), 0.6)
    dark = bm.mat("madeira_escura", (0.13, 0.05, 0.03), 0.3, coat=0.8)
    cols = [bm.mat("cartada_verm", (0.82, 0.08, 0.09), 0.35, coat=0.6), bm.mat("cartada_amar", (0.96, 0.62, 0.02), 0.35, coat=0.6),
            bm.mat("cartada_verd", (0.07, 0.5, 0.15), 0.35, coat=0.6), bm.mat("cartada_azul", (0.05, 0.22, 0.72), 0.35, coat=0.6)]
    # friso de latão onde o pano encontra a borda, e a almofada (baixa, para o braço apoiar)
    bm.lathe([(R - 0.02, Y - 0.01), (R - 0.02, Y + 0.004), (R - 0.004, Y + 0.006), (R, Y)][::-1], (0, 0, 0), bm.BRASS, steps=128)
    prof = [(R - 0.004, Y - 0.02)]
    for k in range(15):
        a = math.pi * (1 - k / 14)
        prof.append((R + 0.074 + math.cos(a) * 0.076, Y + 0.004 + (max(math.sin(a), 0) ** 0.55) * 0.042))
    prof.append((R + 0.148, Y - 0.03))
    bm.lathe(prof[::-1], (0, 0, 0), leather, steps=160)
    for r in (R + 0.028, R + 0.12):
        bm.torus(r, 0.0014, (0, 0, Y + 0.0425), seam)
    # saia de madeira em degraus, com dois fios de latão
    bm.lathe([(R + 0.13, Y - 0.02), (R + 0.155, Y - 0.03), (R + 0.155, Y - 0.05), (R + 0.12, Y - 0.06), (R + 0.105, Y - 0.13),
              (R + 0.12, Y - 0.145), (R + 0.1, Y - 0.165), (R - 0.15, Y - 0.17), (0.3, Y - 0.12), (0.0, Y - 0.12)][::-1], (0, 0, 0), dark, steps=128)
    bm.torus(R + 0.156, 0.007, (0, 0, Y - 0.04), bm.BRASS)
    bm.torus(R + 0.121, 0.006, (0, 0, Y - 0.146), bm.BRASS)
    for k in range(8):
        a = (k + 0.5) * math.pi / 4   # entre as cadeiras
        c, s = math.cos(a), math.sin(a)
        # porta-copos de latão embutido no couro
        bm.lathe([(0.0, 0.003), (0.036, 0.003), (0.04, 0.008), (0.044, 0.05), (0.05, 0.054), (0.056, 0.05), (0.058, 0.042)][::-1],
                 (c * (R + 0.074), s * (R + 0.074), Y), bm.BRASS, steps=32)
        # losango colorido na saia, com moldura
        for size, m, out in ((0.062, bm.BRASS, 0.0), (0.046, cols[k % 4], 0.006)):
            bm.box((0.02, size, size), (c * (R + 0.108 + out), s * (R + 0.108 + out), Y - 0.096), m, bevel=0.004, rot=(math.pi / 4, 0, a))
        # gomos do couro: vinco com costura dos dois lados do porta-copos
        for d in (-0.05, 0.05):
            b = a + d
            pts = [(math.cos(b) * (R + 0.074 + math.cos(t) * 0.0765), math.sin(b) * (R + 0.074 + math.cos(t) * 0.0765),
                    Y + 0.004 + (max(math.sin(t), 0) ** 0.55) * 0.0425) for t in [math.pi * (1 - q / 14) for q in range(15)]]
            bm.tube(pts, 0.0016, seam, sides=6)
    # anel das 4 cores embutido no pano, com pinos de latão nas emendas
    for k in range(4):
        a0 = k * math.pi / 2 + math.pi / 4
        bm.tube(bm.ellipse(1.2, 1.2, a0 + 0.02, a0 + math.pi / 2 - 0.02, 40, Y + 0.0005), 0.016, cols[k], scale_z=0.12)
        bm.ball(0.022, (math.cos(a0) * 1.2, math.sin(a0) * 1.2, Y + 0.0005), bm.BRASS, scale=(1, 1, 0.2))
    for r in (1.165, 1.235):
        bm.torus(r, 0.004, (0, 0, Y), bm.BRASS, scale=(1, 1, 0.5))
    # coluna torneada e quatro patas curvas
    bm.lathe([(0.0, 0.1), (0.2, 0.1), (0.25, 0.14), (0.2, 0.2), (0.13, 0.27), (0.17, 0.36), (0.2, 0.42), (0.14, 0.5), (0.18, 0.56),
              (0.36, 0.62), (0.4, 0.65), (0.0, 0.65)], (0, 0, 0), dark)
    bm.torus(0.2, 0.014, (0, 0, 0.42), bm.BRASS)
    bm.torus(0.25, 0.012, (0, 0, 0.14), bm.BRASS)
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 8
        c, s = math.cos(a), math.sin(a)
        path = [(c * r, s * r, z) for r, z in ((0.12, 0.2), (0.28, 0.23), (0.46, 0.17), (0.6, 0.085), (0.72, 0.055))]
        bm.tube(path, 0.055, dark, sides=14)
        bm.ball(0.07, (c * 0.74, s * 0.74, 0.05), bm.BRASS, scale=(1, 1, 0.7))
    bm.export("jogo_mesa_cartada")


def suporte_domino():
    """Suporte de madeira que deixa as peças em pé: canaleta inclinada, encosto do lado da mesa e ponteiras de latão.
    Comprimento 0,52 (x); o dono fica em -Y (no Godot, +Z)."""
    bm.clear()
    L = 0.52
    # perfil (y, z) puxado ao longo de x: lábio baixo na frente, canaleta e encosto inclinado atrás
    prof = [(-0.036, 0.0), (-0.036, 0.012), (-0.030, 0.019), (-0.022, 0.020), (-0.0185, 0.017), (-0.0165, 0.009), (0.0035, 0.005),
            (0.0125, 0.046), (0.0165, 0.050), (0.0215, 0.047), (0.030, 0.016), (0.036, 0.010), (0.036, 0.0)]
    me = bm.bpy.data.meshes.new("suporte")
    n = len(prof)
    v = [(x, y, z) for x in (-L / 2, L / 2) for y, z in prof]
    f = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)] + [tuple(range(n - 1, -1, -1)), tuple(range(n, 2 * n))]
    me.from_pydata(v, [], f)
    me.update()
    o = bm.bpy.data.objects.new("suporte", me)
    bm.bpy.context.collection.objects.link(o)
    bm.bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bm.bpy.ops.object.mode_set(mode="EDIT")
    bm.bpy.ops.mesh.select_all(action="SELECT")
    bm.bpy.ops.mesh.normals_make_consistent(inside=False)
    bm.bpy.ops.object.mode_set(mode="OBJECT")
    bm.finish(o, bm.mat("madeira_suporte", (0.36, 0.16, 0.07), 0.3, coat=0.8), bevel=0.0018, segs=2, smooth=False)
    for sx in (-1, 1):   # ponteiras arredondadas e um botão de latão
        bm.box((0.016, 0.078, 0.034), (sx * (L / 2 + 0.006), 0, 0.017), bm.mat("madeira_escura", (0.16, 0.07, 0.035), 0.3, coat=0.8), bevel=0.006)
        bm.ball(0.009, (sx * (L / 2 + 0.013), 0, 0.019), bm.BRASS, scale=(0.6, 1, 1))
    bm.export("suporte_domino")


if __name__ == "__main__":
    so = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for f in (pe_mesa, perna, taco, mesa_cartada, suporte_domino):
        if not so or f.__name__ in so:
            f()
    print("pronto")
