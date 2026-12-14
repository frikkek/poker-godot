"""Revólver cartoon da mochila (desenho próprio): cano grosso com mira, tambor com sulcos,
cão, guarda-mato e cabo arredondado, em tons de cinza brilhante.

Uso: "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b -P tools/blender_revolver.py
Saída: poker/assets/models/revolver.glb. No Blender o cano aponta para +Y (no Godot vira -Z).
Peças com nome: "Tambor" (gira a cada tiro), "Cao" (cão/martelo, bate no tiro).
"""
import math
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_modelos as bm  # reaproveita mat/box/cyl/ball/torus/export

S = 1.0  # escala geral (metros)
STEEL = bm.mat("aco_claro", (0.42, 0.44, 0.48), 0.25, 0.9)
DARK = bm.mat("aco_escuro", (0.16, 0.17, 0.2), 0.3, 0.8)
GRIP = bm.mat("cabo_cinza", (0.55, 0.56, 0.6), 0.18, 0.0, coat=1.0)


def join(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    # aplica modificadores antes de juntar
    for o in objs:
        bpy.context.view_layer.objects.active = o
        for md in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=md.name)
    bpy.context.view_layer.objects.active = objs[0]
    for o in objs:
        o.select_set(True)
    bpy.ops.object.join()
    o = bpy.context.active_object
    o.name = name
    return o


def revolver():
    bm.clear()
    rx = (math.pi / 2, 0, 0)   # cilindro deitado ao longo de Y
    z0 = 0.03
    # cano: tubo grosso + aro na boca + trilho em cima + mira
    cano = [
        bm.cyl(0.021, 0.17, (0, 0.115, z0), STEEL, rot=rx, bevel=0.004),
        bm.cyl(0.025, 0.018, (0, 0.2, z0), STEEL, rot=rx, bevel=0.005),
        bm.box((0.016, 0.16, 0.016), (0, 0.115, z0 + 0.022), STEEL, bevel=0.005),
        bm.box((0.008, 0.014, 0.018), (0, 0.19, z0 + 0.036), DARK, bevel=0.003),
        bm.cyl(0.009, 0.02, (0, 0.21, z0), DARK, rot=rx),   # buraco escuro da boca
    ]
    # corpo (armação) e trava traseira
    corpo = [
        bm.box((0.04, 0.11, 0.065), (0, -0.015, 0.02), STEEL, bevel=0.012),
        bm.box((0.036, 0.04, 0.05), (0, -0.075, 0.035), STEEL, bevel=0.012),
        bm.box((0.012, 0.03, 0.02), (0, -0.08, 0.07), DARK, bevel=0.004),   # mira de trás
    ]
    # guarda-mato e gatilho
    gm = bm.torus(0.022, 0.0055, (0, -0.02, -0.025), STEEL, rot=(0, math.pi / 2, 0), scale=(1, 1.2, 1))
    gat = bm.box((0.008, 0.012, 0.03), (0, -0.015, -0.02), DARK, bevel=0.003, rot=(0.3, 0, 0))
    peca = join(cano + corpo + [gm, gat], "Armacao")
    # tambor: cilindro escuro gordo com 6 sulcos claros
    tam = [bm.cyl(0.036, 0.058, (0, 0.005, z0 - 0.004), DARK, rot=rx, bevel=0.008)]
    for k in range(6):
        a = k * math.pi / 3 + math.pi / 6
        tam.append(bm.cyl(0.008, 0.044, (math.cos(a) * 0.031, 0.005, z0 - 0.004 + math.sin(a) * 0.031), STEEL, rot=rx, verts=16))
    tambor = join(tam, "Tambor")
    bpy.context.view_layer.objects.active = tambor
    bpy.ops.object.origin_set(type="ORIGIN_GEOMETRY", center="BOUNDS")
    # cão (martelo) atrás, inclinado
    cao = bm.box((0.012, 0.022, 0.035), (0, -0.095, 0.065), DARK, bevel=0.005, rot=(-0.6, 0, 0))
    cao.name = "Cao"
    # cabo curvado: três gomos arredondados descendo para trás + pomo
    cabo = [
        bm.box((0.036, 0.05, 0.06), (0, -0.085, -0.02), GRIP, bevel=0.016, rot=(-0.35, 0, 0)),
        bm.box((0.038, 0.05, 0.06), (0, -0.1, -0.065), GRIP, bevel=0.018, rot=(-0.5, 0, 0)),
        bm.ball(0.03, (0, -0.118, -0.1), GRIP, scale=(0.65, 1.0, 0.75)),
    ]
    join(cabo, "Cabo")
    for o in bpy.data.objects:
        if o.type == "MESH":
            bpy.context.view_layer.objects.active = o
            o.select_set(True)
            bpy.ops.object.shade_smooth()
    bm.export("revolver")


if __name__ == "__main__":
    revolver()
    print("pronto")
