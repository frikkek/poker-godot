"""Corpo dos bonecos (todos os bichos usam o mesmo corpo; a cor vem do jogo).

Uso: "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_corpo.py
Saída: poker/assets/models/corpo_<peça>.glb
Cada peça tem materiais com nome (camisa, calca, cinto, botao, manga, pele, luva, sapato, sola):
o toon.gd troca a cor de cada um conforme o personagem.
Medidas no espaço do boneco (metros, Z para cima, frente = +Y no Blender = -Z no Godot).
Membros: origem na articulação de cima, crescendo para baixo (-Z).
"""
import math
import os
import bmesh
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


def mat(name):
    if name not in _mats:
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        _mats[name] = m
    return _mats[name]


def lathe(name, profile, depth=1.0, steps=40, mats_by_z=None):
    """Gira o perfil [(raio, z)] em volta de Z. depth achata a frente/trás (seção oval).
    mats_by_z: lista [(z_limite, material)] — a face usa o primeiro material cujo limite fica acima do centro dela."""
    me = bpy.data.meshes.new(name)
    verts, faces = [], []
    n = len(profile)
    for s in range(steps):
        a = 2 * math.pi * s / steps
        for (r, z) in profile:
            verts.append((math.cos(a) * r, math.sin(a) * r * depth, z))
    for s in range(steps):
        s2 = (s + 1) % steps
        for i in range(n - 1):
            faces.append((s * n + i, s2 * n + i, s2 * n + i + 1, s * n + i + 1))
    me.from_pydata(verts, [], faces)
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    names = [m for (_, m) in (mats_by_z or [])] or ["pele"]
    for nm in names:
        if nm not in [x.name for x in me.materials]:
            me.materials.append(mat(nm))
    if mats_by_z:
        for p in me.polygons:
            z = p.center.z
            for (lim, nm) in mats_by_z:
                if z <= lim:
                    p.material_index = me.materials.find(nm)
                    break
    smooth(o, 1)
    return o


def smooth(o, subd=1):
    if subd:
        md = o.modifiers.new("subd", "SUBSURF")
        md.levels = subd
        md.render_levels = subd
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.shade_smooth()
    o.select_set(False)


def ball(r, loc, m, scale=(1, 1, 1)):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=loc, segments=24, ring_count=12)
    o = bpy.context.active_object
    o.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    o.data.materials.append(mat(m))
    smooth(o, 0)
    return o


def torus(major, minor, loc, m, scale=(1, 1, 1)):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, location=loc,
                                     major_segments=40, minor_segments=10)
    o = bpy.context.active_object
    o.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    o.data.materials.append(mat(m))
    smooth(o, 0)
    return o


def export(name):
    """Junta tudo num objeto só (um mesh com vários materiais) e salva."""
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for o in objs:
        bpy.context.view_layer.objects.active = o
        for md in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=md.name)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    objs[0].name = name
    path = os.path.join(OUT, "corpo_" + name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True)
    print("ok", path)


# ---------------------------------------------------------------- peças

def tronco():
    """Tronco simples e liso (estilo boneco de avatar): parte de cima camisa, de baixo calça."""
    clear()
    prof = [(0.0, 0.0), (0.1, 0.005), (0.14, 0.03), (0.15, 0.08), (0.148, 0.2),
            (0.15, 0.32), (0.14, 0.42), (0.11, 0.49), (0.06, 0.53), (0.0, 0.545)]
    lathe("tronco", prof, depth=0.8, steps=40, mats_by_z=[(0.11, "calca"), (1.0, "camisa")])
    export("tronco")


def tubo(name, r_top, r_bot, length, m):
    """Membro simples: tubo com pontas redondas, origem na articulação de cima."""
    clear()
    prof = [(0.0, r_top), (r_top * 0.7, r_top * 0.7), (r_top, 0.0),
            (r_bot, -length), (r_bot * 0.7, -length - r_bot * 0.7), (0.0, -length - r_bot)]
    lathe(name, prof, steps=20, mats_by_z=[(1.0, m)])
    export(name)


def mao():
    clear()
    ball(0.05, (0, 0, -0.045), "pele", scale=(0.9, 0.8, 1.0))
    export("luva")


def sapato():
    """Pé redondinho."""
    clear()
    ball(0.065, (0, 0.035, -0.03), "sapato", scale=(0.95, 1.4, 0.6))
    export("sapato")


tronco()
tubo("braco_sup", 0.042, 0.04, 0.22, "pele")
tubo("braco_inf", 0.04, 0.038, 0.2, "pele")
mao()
tubo("coxa", 0.058, 0.055, 0.26, "calca")
tubo("canela", 0.055, 0.052, 0.26, "calca")
sapato()
print("pronto")