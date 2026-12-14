"""Gera os móveis do salão no Blender (formas macias: bevel + subdivisão + sombreamento suave).

Uso (sem abrir a janela):
  "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b -P tools/blender_modelos.py
Saída: poker/assets/models/<nome>.glb (o Godot importa sozinho).
Tudo desenhado aqui por código: modelos próprios do jogo.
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

def mesa_poker():
    clear()
    sx = 1.3   # mesa oval
    top = cyl(1.0, 0.05, (0, 0, 0.82), FELT, verts=64)
    top.scale = (sx, 1, 1)
    rail = torus(1.08, 0.1, (0, 0, 0.84), LEATHER, scale=(sx * 0.98, 1, 1.0))   # borda acolchoada
    rail.scale = (1.0, 1.0, 0.75)
    apron = cyl(1.12, 0.12, (0, 0, 0.72), WOOD, verts=64, bevel=0.03)          # saia de madeira
    apron.scale = (sx * 0.985, 1, 1)
    trim = torus(1.13, 0.015, (0, 0, 0.66), BRASS, scale=(sx * 0.985, 1, 1))
    # pé torneado com base larga
    lathe([(0.05, 0.0), (0.55, 0.0), (0.58, 0.03), (0.5, 0.08), (0.22, 0.14), (0.16, 0.25), (0.2, 0.4),
           (0.14, 0.55), (0.18, 0.62), (0.35, 0.66), (0.05, 0.67)], (0, 0, 0), WOOD)
    # linha dourada no feltro
    torus(0.78, 0.008, (0, 0, 0.848), mat("linha", (0.95, 0.8, 0.3), 0.4, emit=0.4), scale=(sx, 1, 0.3))
    export("mesa_poker")


def mesa_domino():
    clear()
    box((1.4, 1.4, 0.05), (0, 0, 0.82), FELT, 0.01)
    for s in [-1, 1]:   # borda acolchoada nos 4 lados
        box((1.6, 0.14, 0.09), (0, s * 0.73, 0.85), LEATHER, 0.045, 6)
        box((0.14, 1.6, 0.09), (s * 0.73, 0, 0.85), LEATHER, 0.045, 6)
    box((1.55, 1.55, 0.12), (0, 0, 0.73), WOOD, 0.04, 4)
    for x in [-1, 1]:
        for y in [-1, 1]:
            lathe([(0.04, 0.0), (0.07, 0.0), (0.06, 0.08), (0.04, 0.3), (0.055, 0.5), (0.04, 0.6), (0.06, 0.67), (0.03, 0.68)],
                  (x * 0.62, y * 0.62, 0), WOOD)
    export("mesa_domino")


def cadeira():
    clear()
    box((0.48, 0.46, 0.1), (0, 0, 0.47), VELVET, 0.045, 6)       # assento estofado
    seat_frame = box((0.5, 0.48, 0.05), (0, 0, 0.41), WOOD, 0.02)
    # encosto curvado
    back = box((0.46, 0.08, 0.52), (0, 0.22, 0.8), VELVET, 0.035, 5)
    bend = back.modifiers.new("curva", "SIMPLE_DEFORM")
    bend.deform_method = "BEND"
    bend.angle = math.radians(35)
    bend.deform_axis = "Z"
    frame = torus(0.27, 0.022, (0, 0.25, 0.84), WOOD, rot=(math.pi / 2, 0, 0), scale=(0.95, 1.15, 1))
    for x in [-1, 1]:
        for y in [-1, 1]:
            cyl(0.025, 0.4, (x * 0.2, y * 0.19, 0.2), WOOD, r2=0.018)
            ball(0.022, (x * 0.2, y * 0.19, 0.01), BRASS)
    export("cadeira")


def poltrona():
    clear()
    box((0.9, 0.82, 0.32), (0, 0, 0.3), LEATHER, 0.08, 6)          # base
    box((0.66, 0.66, 0.14), (0, -0.05, 0.5), LEATHER, 0.06, 6)     # almofada
    box((0.9, 0.2, 0.58), (0, 0.32, 0.62), LEATHER, 0.08, 6)       # encosto
    for x in [-1, 1]:   # braços enrolados (estilo chesterfield)
        box((0.14, 0.78, 0.3), (x * 0.4, 0, 0.5), LEATHER, 0.06, 6)
        cyl(0.11, 0.8, (x * 0.42, 0, 0.66), LEATHER, rot=(math.pi / 2, 0, 0), bevel=0.04)
    for row in range(2):   # capitonê: botões no encosto
        for col in range(5):
            ball(0.018, (-0.3 + col * 0.15 + (0.075 if row else 0), 0.22, 0.55 + row * 0.16), BRASS)
    for x in [-1, 1]:
        for y in [-1, 1]:
            ball(0.04, (x * 0.36, y * 0.3, 0.06), WOOD, (1, 1, 1.3))
    export("poltrona")


def balcao():
    clear()
    L = 6.0
    box((0.85, L, 1.0), (0, 0, 0.52), WOOD, 0.05, 4)               # corpo
    box((1.1, L + 0.2, 0.07), (0.08, 0, 1.06), mat("tampo", (0.08, 0.05, 0.04), 0.15, coat=1.0), 0.03, 4)
    n = 9
    for i in range(n):   # painéis acolchoados na frente
        y = -L / 2 + L / n * (i + 0.5)
        box((0.08, L / n - 0.06, 0.62), (0.45, y, 0.55), LEATHER, 0.035, 6)
        ball(0.014, (0.49, y, 0.55), BRASS)
    cyl(0.025, L, (0.62, 0, 0.18), BRASS, rot=(math.pi / 2, 0, 0))   # apoio de pé
    for i in range(5):
        y = -L / 2 + 0.4 + i * (L - 0.8) / 4
        cyl(0.015, 0.2, (0.53, y, 0.18), BRASS, rot=(0, math.pi / 2, 0))
    box((0.04, L, 0.05), (0.44, 0, 0.94), BRASS, 0.015)
    export("balcao")


def banqueta():
    clear()
    cyl(0.2, 0.09, (0, 0, 0.8), VELVET, bevel=0.04)
    torus(0.19, 0.03, (0, 0, 0.76), BRASS)
    lathe([(0.04, 0.0), (0.22, 0.0), (0.2, 0.03), (0.04, 0.06), (0.03, 0.4), (0.035, 0.75), (0.08, 0.76)], (0, 0, 0), BRASS)
    torus(0.15, 0.012, (0, 0, 0.3), BRASS)
    export("banqueta")


def luminaria():
    clear()
    lathe([(0.0, 0.0), (0.18, 0.0), (0.17, 0.03), (0.05, 0.06), (0.018, 0.1), (0.018, 1.55), (0.03, 1.6), (0.0, 1.62)], (0, 0, 0), BRASS)
    # cúpula de tecido (tronco de cone aberto)
    lathe([(0.3, 1.5), (0.31, 1.52), (0.19, 1.85), (0.18, 1.86)], (0, 0, 0), LAMP_GLOW)
    ball(0.06, (0, 0, 1.6), CRYSTAL)
    export("luminaria")


def lustre():
    clear()
    cyl(0.01, 1.0, (0, 0, 0.5), BRASS)
    for k, (r, z) in enumerate([(0.55, 0.0), (0.38, 0.18), (0.2, 0.34)]):
        torus(r, 0.02, (0, 0, z), BRASS)
        n = 12 - k * 3
        for i in range(n):
            a = 2 * math.pi * i / n
            ball(0.035, (math.cos(a) * r, math.sin(a) * r, z - 0.07), CRYSTAL, (1, 1, 1.5))
            cyl(0.006, 0.05, (math.cos(a) * r, math.sin(a) * r, z - 0.03), BRASS)
    ball(0.09, (0, 0, -0.08), CRYSTAL, (1, 1, 1.6))
    export("lustre")


def luminaria_mesa():
    """Pendente de bilhar/poker: cúpula de vidro verde por fora, clara por dentro."""
    clear()
    lathe([(0.0, 0.32), (0.05, 0.32), (0.07, 0.28), (0.28, 0.08), (0.45, 0.0), (0.46, -0.02)], (0, 0, 0), GREEN_GLASS)
    lathe([(0.44, -0.015), (0.27, 0.07), (0.06, 0.26)], (0, 0, 0), LAMP_GLOW)
    torus(0.455, 0.012, (0, 0, -0.01), BRASS)
    cyl(0.008, 1.4, (0, 0, 1.02), BRASS)
    export("luminaria_mesa")


def vaso_planta():
    clear()
    lathe([(0.0, 0.0), (0.16, 0.0), (0.2, 0.05), (0.24, 0.3), (0.27, 0.42), (0.25, 0.45), (0.22, 0.44)], (0, 0, 0), POT)
    for i in range(14):   # folhas (gotas alongadas, inclinadas para fora)
        a = 2 * math.pi * i / 14 + (i % 3) * 0.3
        tilt = 0.5 + (i % 4) * 0.15
        h = 0.45 + (i % 5) * 0.12
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.1, location=(math.cos(a) * 0.16, math.sin(a) * 0.16, h + 0.25), segments=16, ring_count=8)
        o = bpy.context.active_object
        o.scale = (0.55, 0.12, 2.4)
        o.rotation_euler = (0, tilt, a)
        bpy.ops.object.transform_apply(scale=True, rotation=True)
        finish(o, LEAF)
    export("vaso_planta")


def estatua():
    clear()
    lathe([(0.0, 0.0), (0.42, 0.0), (0.42, 0.08), (0.34, 0.12), (0.3, 0.9), (0.38, 0.95), (0.38, 1.0), (0.0, 1.0)], (0, 0, 0), MARBLE)
    # leão sentado estilizado (formas simples, arte própria)
    ball(0.3, (0, 0, 1.3), MARBLE, (0.8, 1.2, 1.0))        # corpo
    ball(0.26, (0, -0.25, 1.68), MARBLE, (1.1, 0.9, 1.1))  # juba
    ball(0.17, (0, -0.38, 1.66), MARBLE)                   # cara
    ball(0.07, (0, -0.53, 1.62), MARBLE, (1.2, 1, 0.8))    # focinho
    for x in [-1, 1]:
        cyl(0.07, 0.4, (x * 0.15, -0.32, 1.18), MARBLE)    # patas
        ball(0.08, (x * 0.15, -0.36, 0.99), MARBLE, (1, 1.3, 0.6))
        ball(0.06, (x * 0.13, -0.3, 1.82), MARBLE)         # orelhas
    torus(0.15, 0.03, (0.2, 0.25, 1.1), MARBLE, rot=(0, math.pi / 2, 0))   # rabo
    export("estatua")


for f in [mesa_poker, mesa_domino, cadeira, poltrona, balcao, banqueta, luminaria, lustre, luminaria_mesa, vaso_planta, estatua]:
    f()
def cortina():
    """Painel de veludo 4 m x 4 m: dobras irregulares, barra que arrasta no chão e bandô com franja dourada."""
    clear()
    W, H, NX, NZ = 4.0, 3.9, 160, 40
    me = bpy.data.meshes.new("cortina")
    verts, faces = [], []
    for j in range(NZ + 1):
        z = H * j / NZ
        for i in range(NX + 1):
            x = -W / 2 + W * i / NX
            u = x * 7.0
            fold = math.sin(u) * 0.07 + math.sin(u * 0.47 + 1.3) * 0.05 + math.sin(u * 2.3) * 0.012
            spread = 0.75 + 0.25 * (1 - z / H)          # dobras mais abertas embaixo
            pool = max(0.0, 0.12 - z) * 0.8                # barra encostando no chão
            verts.append((x, fold * spread + pool, z))
    for j in range(NZ):
        for i in range(NX):
            a = j * (NX + 1) + i
            faces.append((a, a + 1, a + NX + 2, a + NX + 1))
    me.from_pydata(verts, [], faces)
    me.update()
    o = bpy.data.objects.new("cortina", me)
    bpy.context.collection.objects.link(o)
    sol = o.modifiers.new("espessura", "SOLIDIFY")
    sol.thickness = 0.015
    finish(o, VELVET)
    # bandô: ondas (swags) em cima, com franja e cordão dourado
    for k in range(4):
        x = -W / 2 + 0.5 + k * 1.0
        torus(0.5, 0.07, (x, 0.12, H - 0.05), VELVET, rot=(math.pi / 2, 0, 0), scale=(1.0, 1.0, 0.55))
        for f in range(12):
            a = math.pi + math.pi * f / 11
            cyl(0.008, 0.1, (x + math.cos(a) * 0.5, 0.2, H - 0.05 + math.sin(a) * 0.28 - 0.06), BRASS)
    cyl(0.035, W + 0.2, (0, 0.1, H + 0.05), BRASS, rot=(0, math.pi / 2, 0))
    for s in [-1, 1]:
        ball(0.06, (s * (W / 2 + 0.1), 0.1, H + 0.05), BRASS)
    export("cortina")


cortina()
print("pronto")
