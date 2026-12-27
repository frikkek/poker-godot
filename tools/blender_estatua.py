"""Leão de mármore do salão, sentado num pedestal (arte própria). Frente em -Y (vira +Z no Godot).

Uso: "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_estatua.py
Saída: poker/assets/models/estatua.glb
"""
import math
import os
import sys
import bpy
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from blender_cabecas import OUT, ball, blob, chain, clear, join, lathe, mat

clear()
M, E, D = mat("marmore", (0.88, 0.86, 0.82)), mat("marmore_escuro", (0.3, 0.27, 0.27)), mat("dourado", (0.85, 0.62, 0.25))
for m, r, me in ((M, 0.32, 0.0), (E, 0.28, 0.0), (D, 0.3, 0.9)):
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Roughness"].default_value, b.inputs["Metallic"].default_value = r, me
# pedestal: base escura, fuste com cintura e tampo de moldura
lathe(E, [(0, 0), (0.46, 0), (0.46, 0.09), (0.43, 0.115), (0, 0.115)], steps=64)
lathe(M, [(0, 0.11), (0.41, 0.115), (0.41, 0.15), (0.35, 0.185), (0.315, 0.24), (0.305, 0.5), (0.315, 0.76), (0.35, 0.82), (0.41, 0.85), (0.41, 0.885), (0, 0.885)], steps=64)
lathe(D, [(0.3, 0.665), (0.323, 0.672), (0.323, 0.698), (0.3, 0.705)], steps=64)
lathe(E, [(0, 0.88), (0.43, 0.885), (0.445, 0.9), (0.445, 0.925), (0.43, 0.94), (0, 0.94)], steps=64)
Z = 0.94
P = [((0, -0.13, Z + 0.17), (0.2, 0.21, 0.18)), ((0, 0.0, Z + 0.3), (0.165, 0.17, 0.2)), ((0, 0.075, Z + 0.42), (0.15, 0.13, 0.17))]   # garupa, tronco e peito
for s in (-1, 1):
    P += [((0.165 * s, -0.09, Z + 0.13), (0.085, 0.165, 0.135))]                                                                      # coxa
    P += chain([(0.18 * s, 0.03, Z + 0.045), (0.185 * s, 0.14, Z + 0.036)], [(0.052, 0.06, 0.042), (0.06, 0.06, 0.038)], 5)             # pé de trás
    P += chain([(0.105 * s, 0.1, Z + 0.4), (0.105 * s, 0.17, Z + 0.22), (0.105 * s, 0.185, Z + 0.07)], [0.075, 0.056, 0.052], 7)         # pata da frente
    P += [((0.105 * s + 0.027 * k, 0.232 - 0.008 * abs(k), Z + 0.034), (0.022, 0.04, 0.032)) for k in (-1, 0, 1)]                       # dedos
    P += [((0.185 * s + 0.028 * k, 0.185 - 0.008 * abs(k), Z + 0.03), (0.022, 0.036, 0.028)) for k in (-1, 0, 1)]
P += chain([(0.1, -0.3, Z + 0.06), (0.25, -0.24, Z + 0.04), (0.31, -0.08, Z + 0.036), (0.29, 0.06, Z + 0.036)], [0.034, 0.03, 0.028, 0.028], 8)   # rabo deitado em volta
P += [((0.285, 0.1, Z + 0.042), (0.045, 0.062, 0.042))]
blob("corpo", M, P, voxel=0.011, it=5, keep=0.35)
# juba: mechas em três voltas, abertas para fora e caindo no peito
C = (0, 0.12, Z + 0.7)
J = [((0, 0.06, Z + 0.68), (0.2, 0.15, 0.215)), ((0, 0.08, Z + 0.5), (0.15, 0.12, 0.13))]
for r0, r1, n, y0, y1, g in ((0.15, 0.275, 15, 0.13, 0.1, 0.05), (0.13, 0.27, 13, 0.03, -0.01, 0.055), (0.08, 0.2, 9, -0.03, -0.11, 0.055)):
    for k in range(n):
        a = 2 * math.pi * (k + 0.5 * (n % 2)) / n
        x, z = math.sin(a), math.cos(a)
        cai = 0.05 * (1 - z)
        J += chain([(x * r0, y0, C[2] + z * r0), (x * (r0 + r1) * 0.52, y0 + 0.02, C[2] + z * (r0 + r1) * 0.52 - cai * 0.4), (x * r1 + 0.02, y1, C[2] + z * r1 - cai)], [g, g * 0.8, 0.012], 4)
for x in (-0.09, -0.03, 0.03, 0.09):
    J += chain([(x, 0.17, Z + 0.53), (x * 1.15, 0.2, Z + 0.43), (x * 0.8, 0.185, Z + 0.33 + abs(x) * 0.6)], [0.045, 0.035, 0.01], 4)
blob("juba", M, [(c, r, (0, 0, 0), 10) for c, r in J], voxel=0.0095, it=3, keep=0.4)
# cara
F = [((0, 0.17, Z + 0.72), (0.135, 0.12, 0.14)), ((0, 0.265, Z + 0.655), (0.05, 0.05, 0.035))] + chain([(0, 0.24, Z + 0.78), (0, 0.32, Z + 0.71)], [(0.045, 0.04, 0.04), (0.042, 0.03, 0.028)], 6)
for s in (-1, 1):
    F += [((0.045 * s, 0.3, Z + 0.672), (0.055, 0.05, 0.04)), ((0.115 * s, 0.13, Z + 0.86), (0.045, 0.03, 0.05))]
    F += chain([(0.03 * s, 0.27, Z + 0.785), (0.1 * s, 0.235, Z + 0.8)], [0.024, 0.018], 5)
blob("cara", M, F, voxel=0.0075, it=3, keep=0.5)
blob("nariz", E, [((0, 0.348, Z + 0.722), (0.034, 0.02, 0.018)), ((0, 0.35, Z + 0.708), (0.018, 0.016, 0.016))], voxel=0.005, it=2)
for s in (-1, 1):
    ball(E, (0.062 * s, 0.268, Z + 0.752), (0.019, 0.012, 0.014))
o = join("Estatua", [q for q in bpy.context.scene.objects if q.type == "MESH"])
for v in o.data.vertices:
    v.co.x, v.co.y = -v.co.x, -v.co.y
o.data.update()
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "estatua.glb"), export_format="GLB", export_apply=True, export_yup=True)
print("ok estatua", len(o.data.polygons), "faces")
