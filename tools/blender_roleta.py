"""Roda da roleta em duas peças: a cuba parada (madeira, pista da bolinha, 8 losangos de latão)
e o disco que gira (anel dos números, 37 casas fundas com divisórias de latão, cone e torre com 4 braços).
As medidas são as mesmas da animação da bolinha (scripts/roulette/roda.gd).

Uso: "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b -P tools/blender_roleta.py
Saída: poker/assets/models/roleta_cuba.glb, roleta_disco.glb e roleta_fichas.glb  (origem = centro, no nível do pano)
"""
import math
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_modelos as bm

WHEEL = [0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 10, 5, 24, 16, 33, 1, 20, 14, 31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26]
REDS = {1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36}
STEP = 2 * math.pi / 37
ROTOR = 0.326     # raio do disco
NUM_IN = 0.268    # fim do anel dos números / começo das casas
POC_IN = 0.205    # fundo das casas (lado de dentro)
FLOOR = 0.034     # altura do chão das casas


def sector(profile, a0, a1, m, name, sub=4):
    """Fatia: gira o perfil [(raio, altura)] de a0 a a1."""
    vs, fs = [], []
    n = len(profile)
    for s in range(sub + 1):
        a = a0 + (a1 - a0) * s / sub
        vs += [(math.cos(a) * r, math.sin(a) * r, z) for r, z in profile]
    for s in range(sub):
        for i in range(n - 1):
            fs.append((s * n + i, (s + 1) * n + i, (s + 1) * n + i + 1, s * n + i + 1))
    me = bpy.data.meshes.new(name)
    me.from_pydata(vs, [], fs)
    me.update()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    return bm.finish(o, m, smooth=False)


def join_all():
    """Uma malha só por material (menos peças para a placa de vídeo desenhar)."""
    bpy.ops.object.select_all(action="DESELECT")
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for o in objs:
        bpy.context.view_layer.objects.active = o
        for md in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=md.name)
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()


def cuba():
    bm.clear()
    dark = bm.mat("madeira_escura", (0.16, 0.055, 0.025), 0.3, coat=0.8)
    track = bm.mat("madeira_pista", (0.42, 0.2, 0.08), 0.25, coat=1.0)
    # parede de fora e borda arredondada
    bm.lathe([(0.44, 0.0), (0.475, 0.004), (0.488, 0.02), (0.484, 0.036), (0.494, 0.05), (0.505, 0.085), (0.508, 0.108),
              (0.503, 0.12), (0.492, 0.127), (0.48, 0.126), (0.473, 0.119)], (0, 0, 0), dark, 96)
    # pista funda onde a bolinha corre e rampa até o disco
    bm.lathe([(0.473, 0.119), (0.468, 0.106), (0.46, 0.096), (0.448, 0.092), (0.437, 0.092), (0.428, 0.089),
              (0.38, 0.0735), (0.334, 0.058), (0.3295, 0.054), (0.3295, 0.02)], (0, 0, 0), track, 96)
    bm.torus(0.473, 0.0035, (0, 0, 0.12), bm.BRASS)
    bm.torus(0.428, 0.0022, (0, 0, 0.0895), bm.BRASS)
    bm.torus(0.489, 0.004, (0, 0, 0.022), bm.BRASS)
    # 8 losangos (desviam a bolinha): um deitado, um em pé
    for k in range(8):
        a = 2 * math.pi * k / 8 + 0.2
        r, z = 0.383, 0.0755
        bpy.ops.mesh.primitive_uv_sphere_add(radius=1, segments=4, ring_count=2, location=(math.cos(a) * r, math.sin(a) * r, z))
        o = bpy.context.active_object
        o.scale = (0.02, 0.0075, 0.0085) if k % 2 else (0.0075, 0.02, 0.0085)
        o.rotation_euler = (0, -0.32, a)
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        bm.finish(o, bm.BRASS, 0.0015, 2, smooth=False)
    join_all()
    bm.export("roleta_cuba")


def disco():
    bm.clear()
    col = {
        "r": (bm.mat("num_vermelho", (0.55, 0.012, 0.015), 0.3, coat=0.6), bm.mat("casa_vermelha", (0.38, 0.008, 0.01), 0.45)),
        "b": (bm.mat("num_preto", (0.008, 0.008, 0.01), 0.3, coat=0.6), bm.mat("casa_preta", (0.012, 0.012, 0.014), 0.45)),
        "g": (bm.mat("num_verde", (0.01, 0.27, 0.07), 0.3, coat=0.6), bm.mat("casa_verde", (0.008, 0.19, 0.05), 0.45)),
    }
    wood = bm.mat("madeira_cone", (0.3, 0.1, 0.04), 0.25, coat=1.0)
    for k, n in enumerate(WHEEL):
        a = k * STEP
        c = col["g" if n == 0 else ("r" if n in REDS else "b")]
        sector([(ROTOR, 0.03), (ROTOR, 0.0565), (NUM_IN, 0.0525)], a - STEP / 2, a + STEP / 2, c[0], "num")
        sector([(NUM_IN, 0.0525), (NUM_IN - 0.003, FLOOR + 0.002), (NUM_IN - 0.008, FLOOR), (POC_IN + 0.008, FLOOR), (POC_IN, FLOOR + 0.004), (POC_IN, 0.0525)],
               a - STEP / 2, a + STEP / 2, c[1], "casa")
        # divisória de latão entre as casas
        b = a + STEP / 2
        mid = (NUM_IN + POC_IN) / 2
        bm.box((NUM_IN - POC_IN, 0.0022, 0.0165), (math.cos(b) * mid, math.sin(b) * mid, FLOOR + 0.008), bm.BRASS, 0.0008, 2, rot=(0, 0, b))
        m2 = (ROTOR + NUM_IN) / 2   # filete claro entre os números
        bm.box((ROTOR - NUM_IN - 0.002, 0.0012, 0.0012), (math.cos(b) * m2, math.sin(b) * m2, 0.0546), bm.BRASS, 0.0, 1, rot=(0, -0.069, b))
    bm.torus(NUM_IN, 0.0018, (0, 0, 0.0525), bm.BRASS)
    bm.torus(ROTOR - 0.001, 0.0018, (0, 0, 0.0562), bm.BRASS)
    bm.torus(POC_IN, 0.0025, (0, 0, 0.0525), bm.BRASS)
    # cone de madeira e torre
    bm.lathe([(POC_IN, 0.0525), (0.17, 0.061), (0.11, 0.074), (0.062, 0.088), (0.05, 0.092)], (0, 0, 0), wood, 72)
    bm.torus(0.115, 0.0018, (0, 0, 0.0735), bm.BRASS)
    bm.lathe([(0.056, 0.088), (0.056, 0.095), (0.044, 0.1), (0.026, 0.108), (0.02, 0.122), (0.026, 0.132), (0.03, 0.142), (0.026, 0.152),
              (0.015, 0.16), (0.012, 0.172), (0.017, 0.18), (0.017, 0.188), (0.01, 0.196), (0.0, 0.199)], (0, 0, 0), bm.BRASS, 40)
    for k in range(4):
        a = math.pi / 2 * k + 0.3
        ca, sa = math.cos(a), math.sin(a)
        bm.tube([(ca * r, sa * r, z) for r, z in ((0.02, 0.142), (0.05, 0.142), (0.08, 0.144), (0.098, 0.149))], 0.0052, bm.BRASS, 12)
        bm.ball(0.0115, (ca * 0.104, sa * 0.104, 0.151), bm.BRASS)
    join_all()
    bm.export("roleta_disco")


def fichas():
    """Bandeja da crupiê: 5 canaletas com fichas deitadas (vira para a crupiê, eixo Y)."""
    bm.clear()
    dark = bm.mat("madeira_escura", (0.16, 0.055, 0.025), 0.3, coat=0.8)
    cols = [(0.85, 0.83, 0.78), (0.6, 0.03, 0.04), (0.04, 0.35, 0.12), (0.03, 0.03, 0.035), (0.35, 0.08, 0.4)]
    bm.box((0.27, 0.25, 0.02), (0, 0, 0.01), dark, 0.006)
    for s in (-1, 1):
        bm.box((0.012, 0.25, 0.034), (s * 0.133, 0, 0.018), dark, 0.004)
        bm.box((0.27, 0.012, 0.034), (0, s * 0.12, 0.018), dark, 0.004)
    white = bm.mat("ficha_faixa", (0.9, 0.88, 0.82), 0.5)
    for i, c in enumerate(cols):
        x = (i - 2) * 0.05
        m = bm.mat("ficha_%d" % i, c, 0.45)
        n = [25, 19, 22, 14, 9][i]
        for k in range(n):
            y = -0.108 + 0.0045 + k * 0.0085
            bm.cyl(0.021, 0.0078, (x, y, 0.036), m if k % 2 else white if k % 6 == 0 else m, rot=(math.pi / 2, 0, 0), verts=20, bevel=0.0008)
    join_all()
    bm.export("roleta_fichas")


cuba()
disco()
fichas()
print("pronto")
