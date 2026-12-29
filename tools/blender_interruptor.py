"""Interruptor de parede: espelho de latão com beirada redonda, dois parafusos de fenda e tecla de louça que balança.
Uso: blender -b --factory-startup -P tools/blender_interruptor.py  → poker/assets/models/casa_interruptor.glb (frente = +Z do Godot, centro na parede)
"""
import math
import os
import sys
import bpy
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from blender_cabecas import clear, mat
from blender_pavio import aceso, metal
from blender_salao import exporta


def bloco(nome, m, tam, em, r, seg=5, giro=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=em)
    o = bpy.context.object
    o.name = nome
    o.scale = tam
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    b = o.modifiers.new("b", "BEVEL")
    b.width, b.segments = r, seg
    bpy.ops.object.modifier_apply(modifier="b")
    for f in o.data.polygons:
        f.use_smooth = True
    w = o.modifiers.new("w", "WEIGHTED_NORMAL")
    bpy.ops.object.modifier_apply(modifier="w")
    o.rotation_euler.x = giro
    o.data.materials.append(m)
    return o


clear()
la, lou, esc = metal("latao", (.95, .82, .56), .25), mat("louca", (.93, .9, .82)), mat("fenda", (.12, .08, .05))
# no Blender a frente é -Y (vira +Z no Godot)
bloco("placa", la, (.115, .012, .165), (0, -.006, 0), .0055)
bloco("friso", la, (.066, .008, .092), (0, -.014, 0), .0035)
bloco("vao", esc, (.05, .004, .076), (0, -.0175, 0), .001, 2)
for s in (-1, 1):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=10, radius=.0075, location=(0, -.012, .063 * s))
    p = bpy.context.object
    p.scale.y = .45
    p.data.materials.append(la)
    for f in p.data.polygons:
        f.use_smooth = True
    bloco("f", esc, (.011, .002, .0018), (0, -.0155, .063 * s), .0002, 1, 0).rotation_euler.y = .5 * s
bloco("tecla", lou, (.043, .016, .069), (0, -.019, 0), .005, 5, 0)
exporta("casa_interruptor")
