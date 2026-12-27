"""Ferramentas de modelar no Blender (box, cyl, lathe, tube, mat, export...) usadas por blender_jogos.py, blender_roleta.py e blender_sinuca.py.
Os moveis do salao mudaram para blender_mobilia.py, blender_estofados.py e blender_salao.py.
"""
import math
import os
import bpy

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "poker", "assets", "models")
os.makedirs(OUT, exist_ok=True)
_mats = {}


def clear():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    for m in list(bpy.data.meshes):
        if m.users == 0:
            bpy.data.meshes.remove(m)


def mat(name, color, rough=0.6, metal=0.0, emit=0.0, coat=0.0):
    key = name
    if key in _mats:
        return _mats[key]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit > 0:
        b.inputs["Emission Color"].default_value = (*color, 1)
        b.inputs["Emission Strength"].default_value = emit
    if coat > 0 and "Coat Weight" in b.inputs:
        b.inputs["Coat Weight"].default_value = coat
    _mats[key] = m
    return m


def finish(obj, m, bevel=0.0, segs=3, subd=0, smooth=True):
    obj.data.materials.append(m)
    if bevel > 0:
        md = obj.modifiers.new("bevel", "BEVEL")
        md.width = bevel
        md.segments = segs
        md.limit_method = "ANGLE"
    if subd > 0:
        md = obj.modifiers.new("subd", "SUBSURF")
        md.levels = subd
        md.render_levels = subd
    if smooth:
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        bpy.ops.object.shade_smooth()
        obj.select_set(False)
    return obj


def box(size, loc, m, bevel=0.02, segs=3, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.scale = size
    bpy.ops.object.transform_apply(scale=True)
    return finish(o, m, bevel, segs)


def cyl(r, h, loc, m, rot=(0, 0, 0), verts=40, bevel=0.0, r2=None):
    if r2 is None:
        bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=h, location=loc, rotation=rot, vertices=verts)
    else:
        bpy.ops.mesh.primitive_cone_add(radius1=r, radius2=r2, depth=h, location=loc, rotation=rot, vertices=verts)
    o = bpy.context.active_object
    return finish(o, m, bevel, 3)


def ball(r, loc, m, scale=(1, 1, 1)):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=loc, segments=32, ring_count=16)
    o = bpy.context.active_object
    o.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    return finish(o, m)


def torus(major, minor, loc, m, rot=(0, 0, 0), scale=(1, 1, 1)):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, location=loc, rotation=rot,
                                     major_segments=64, minor_segments=20)
    o = bpy.context.active_object
    o.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    return finish(o, m)


def lathe(profile, loc, m, steps=48):
    """Gira um perfil (lista de (raio, altura)) em volta do eixo Z: pés torneados, vasos, cúpulas."""
    me = bpy.data.meshes.new("lathe")
    verts, faces = [], []
    n = len(profile)
    for s in range(steps):
        a = 2 * math.pi * s / steps
        for (r, z) in profile:
            verts.append((math.cos(a) * r, math.sin(a) * r, z))
    for s in range(steps):
        s2 = (s + 1) % steps
        for i in range(n - 1):
            faces.append((s * n + i, s2 * n + i, s2 * n + i + 1, s * n + i + 1))
    me.from_pydata(verts, [], faces)
    me.update()
    o = bpy.data.objects.new("lathe", me)
    bpy.context.collection.objects.link(o)
    o.location = loc
    return finish(o, m)


def export(name):
    path = os.path.join(OUT, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True)
    print("ok", path)


# ---------------------------------------------------------------- materiais

FELT = mat("feltro", (0.05, 0.3, 0.13), 1.0)
LEATHER = mat("couro", (0.12, 0.05, 0.03), 0.45, coat=0.3)
WOOD = mat("madeira", (0.3, 0.12, 0.05), 0.3, coat=0.8)
WOOD_L = mat("madeira_clara", (0.55, 0.3, 0.12), 0.35, coat=0.6)
BRASS = mat("latao", (0.9, 0.65, 0.28), 0.22, 1.0)
VELVET = mat("veludo", (0.42, 0.03, 0.05), 0.75)
CREAM = mat("tecido_creme", (0.92, 0.84, 0.68), 0.9, emit=0.0)
LAMP_GLOW = mat("cupula_acesa", (1.0, 0.78, 0.5), 0.8, emit=2.0)
GREEN_GLASS = mat("vidro_verde", (0.05, 0.25, 0.12), 0.15, coat=1.0)
CRYSTAL = mat("cristal", (1.0, 0.92, 0.8), 0.05, emit=1.5)
POT = mat("vaso", (0.75, 0.32, 0.18), 0.5)
LEAF = mat("folha", (0.12, 0.38, 0.12), 0.6)
MARBLE = mat("marmore", (0.9, 0.88, 0.84), 0.25)


# ---------------------------------------------------------------- modelos


# ---------------------------------------------------------------- ajudantes extras

def tube(path, r, m, sides=16, closed=False, scale_z=1.0):
    """Tubo ao longo de uma linha de pontos 3D (bordas acolchoadas, frisos)."""
    me = bpy.data.meshes.new("tubo")
    verts, faces = [], []
    n = len(path)
    for i, p in enumerate(path):
        a = path[(i - 1) % n] if (closed or i > 0) else p
        b = path[(i + 1) % n] if (closed or i < n - 1) else p
        tx, ty = b[0] - a[0], b[1] - a[1]
        L = math.hypot(tx, ty) or 1.0
        nx, ny = ty / L, -tx / L   # normal "para fora" no plano
        for s in range(sides):
            ang = 2 * math.pi * s / sides
            c, sn = math.cos(ang), math.sin(ang)
            verts.append((p[0] + nx * c * r, p[1] + ny * c * r, p[2] + sn * r * scale_z))
    last = n if closed else n - 1
    for i in range(last):
        i2 = (i + 1) % n
        for s in range(sides):
            s2 = (s + 1) % sides
            faces.append((i * sides + s, i * sides + s2, i2 * sides + s2, i2 * sides + s))
    me.from_pydata(verts, [], faces)
    me.update()
    o = bpy.data.objects.new("tubo", me)
    bpy.context.collection.objects.link(o)
    return finish(o, m)


def slab(points, z, thick, m, bevel=0.01):
    """Placa com o contorno de uma lista de pontos (x, y), espessura para baixo."""
    me = bpy.data.meshes.new("placa")
    me.from_pydata([(x, y, z) for (x, y) in points], [], [list(range(len(points)))])
    me.update()
    o = bpy.data.objects.new("placa", me)
    bpy.context.collection.objects.link(o)
    sol = o.modifiers.new("espessura", "SOLIDIFY")
    sol.thickness = thick
    return finish(o, m, bevel, 2)


def turned_leg(loc, h, m, r=0.06):
    """Pé torneado de mesa (perfil com bolachas e cintura)."""
    k = h / 0.7
    lathe([(0.0, 0.0), (r * 1.2, 0.0), (r * 1.3, 0.04 * k), (r * 0.8, 0.1 * k), (r * 1.25, 0.2 * k), (r * 0.7, 0.32 * k),
           (r * 0.9, 0.45 * k), (r * 0.65, 0.55 * k), (r * 1.1, 0.64 * k), (r * 1.15, 0.7 * k), (0.0, 0.7 * k)], loc, m, steps=24)


def ellipse(rx, ry, a0, a1, n, z=0.0, cy=0.0):
    return [(math.cos(a0 + (a1 - a0) * i / (n - 1)) * rx, cy + math.sin(a0 + (a1 - a0) * i / (n - 1)) * ry, z) for i in range(n)]


RED = mat("vermelho_roleta", (0.6, 0.05, 0.05), 0.35, coat=0.6)
BLACK = mat("preto_roleta", (0.03, 0.03, 0.03), 0.35, coat=0.6)
GREEN0 = mat("verde_zero", (0.05, 0.4, 0.15), 0.35)
CHIP_COLS = [mat("ficha_%d" % i, c, 0.4) for i, c in enumerate([(0.85, 0.1, 0.1), (0.1, 0.25, 0.8), (0.1, 0.5, 0.2), (0.05, 0.05, 0.05), (0.9, 0.9, 0.85)])]


# ---------------------------------------------------------------- mesas novas


# ---------------------------------------------------------------- salão maior
