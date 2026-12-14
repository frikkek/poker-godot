"""Gera os móveis do salão no Blender (formas macias: bevel + subdivisão + sombreamento suave).

Uso (sem abrir a janela):
  "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b -P tools/blender_modelos.py [-- nome1 nome2 ...]
  (sem nomes = gera todos)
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
    top = cyl(1.0, 0.05, (0, 0, 0.82), FELT, verts=96)
    top.scale = (sx, 1, 1)
    # pista de madeira entre o feltro e a borda (onde ficam as fichas)
    race = torus(0.99, 0.05, (0, 0, 0.845), WOOD_L, scale=(sx * 0.995, 1, 0.25))
    rail = torus(1.08, 0.1, (0, 0, 0.86), LEATHER, scale=(sx * 0.98, 1, 1.0))   # borda acolchoada
    rail.scale = (1.0, 1.0, 0.72)
    stitch = torus(1.08, 0.004, (0, 0, 0.93), mat("costura", (0.85, 0.7, 0.45), 0.6), scale=(sx * 0.98, 1, 1))
    apron = cyl(1.12, 0.12, (0, 0, 0.72), WOOD, verts=96, bevel=0.03)          # saia de madeira
    apron.scale = (sx * 0.985, 1, 1)
    torus(1.13, 0.015, (0, 0, 0.66), BRASS, scale=(sx * 0.985, 1, 1))
    torus(1.13, 0.01, (0, 0, 0.78), BRASS, scale=(sx * 0.985, 1, 1))
    # porta-copos de latão embutidos na borda (um por lugar)
    for i in range(6):
        a = 2 * math.pi * i / 6 + math.pi / 6
        x, y = math.cos(a) * 1.08 * sx * 0.98, math.sin(a) * 1.08
        cyl(0.045, 0.03, (x, y, 0.93), BRASS, verts=24)
        cyl(0.036, 0.032, (x, y, 0.935), mat("fundo_copo", (0.05, 0.04, 0.04), 0.4), verts=24)
    # pé torneado com base larga e anel de latão
    lathe([(0.05, 0.0), (0.55, 0.0), (0.58, 0.03), (0.5, 0.08), (0.22, 0.14), (0.16, 0.25), (0.2, 0.4),
           (0.14, 0.55), (0.18, 0.62), (0.35, 0.66), (0.05, 0.67)], (0, 0, 0), WOOD)
    torus(0.19, 0.015, (0, 0, 0.4), BRASS)
    torus(0.56, 0.012, (0, 0, 0.03), BRASS)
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
    box((0.5, 0.48, 0.05), (0, 0, 0.41), WOOD, 0.02)
    box((0.52, 0.5, 0.012), (0, 0, 0.385), BRASS, 0.004)          # filete de latão
    # encosto curvado com capitonê (botões)
    back = box((0.46, 0.08, 0.52), (0, 0.22, 0.8), VELVET, 0.035, 5)
    bend = back.modifiers.new("curva", "SIMPLE_DEFORM")
    bend.deform_method = "BEND"
    bend.angle = math.radians(35)
    bend.deform_axis = "Z"
    for row in range(2):
        for col in range(3):
            ball(0.012, (-0.12 + col * 0.12 + (0.06 if row else 0) - (0.03 if row else 0), 0.175, 0.72 + row * 0.15), BRASS)
    torus(0.27, 0.022, (0, 0.25, 0.84), WOOD, rot=(math.pi / 2, 0, 0), scale=(0.95, 1.15, 1))
    ball(0.03, (0, 0.25, 1.15), BRASS)                              # pinha no topo
    for x in [-1, 1]:
        for y in [-1, 1]:
            # pé torneado (curvinhas) com ponteira de latão
            lathe([(0.0, 0.0), (0.022, 0.0), (0.026, 0.03), (0.018, 0.08), (0.024, 0.16), (0.016, 0.24),
                   (0.026, 0.32), (0.03, 0.38), (0.0, 0.39)], (x * 0.2, y * 0.19, 0.0), WOOD, steps=20)
            ball(0.024, (x * 0.2, y * 0.19, 0.01), BRASS)
        cyl(0.012, 0.36, (x * 0.2, 0, 0.12), WOOD, rot=(math.pi / 2, 0, 0))   # travessa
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

def mesa_blackjack():
    """Meia-lua: jogadores no lado curvo (-Y no Blender = +Z no Godot), banca no lado reto."""
    clear()
    rx, ry, cy = 1.3, 1.05, 0.35
    arc = [(p[0], p[1]) for p in ellipse(rx, ry, math.pi, 2 * math.pi, 48, cy=cy)]
    slab(arc, 0.84, 0.05, FELT, 0.005)
    slab([(p[0] * 1.06, cy + (p[1] - cy) * 1.08) for p in arc], 0.8, 0.12, WOOD, 0.02)
    tube(ellipse(rx * 1.02, ry * 1.04, math.pi, 2 * math.pi, 48, 0.87, cy), 0.075, LEATHER, scale_z=0.7)
    tube(ellipse(rx * 1.02, ry * 1.04, math.pi, 2 * math.pi, 48, 0.925, cy), 0.004, mat("costura", (0.85, 0.7, 0.45), 0.6))
    box((rx * 2.1, 0.16, 0.08), (0, cy + 0.02, 0.86), WOOD, 0.02)      # lado da banca
    # rack de fichas da banca: caixinha com fileiras coloridas
    box((0.7, 0.16, 0.05), (0, cy - 0.1, 0.87), WOOD_L, 0.01)
    for i in range(10):
        cyl(0.025, 0.12, (-0.3 + i * 0.066, cy - 0.1, 0.9), CHIP_COLS[i % 5], rot=(math.pi / 2, 0, 0), verts=20)
    # sapato de cartas
    box((0.14, 0.22, 0.09), (0.55, cy - 0.1, 0.9), mat("sapato", (0.08, 0.06, 0.05), 0.3, coat=0.8), 0.015)
    # marcas das apostas no feltro (círculos dourados)
    for k in range(5):
        a = math.pi + math.pi * (k + 0.5) / 5
        torus(0.07, 0.004, (math.cos(a) * rx * 0.72, cy + math.sin(a) * ry * 0.72, 0.846), mat("linha", (0.95, 0.8, 0.3), 0.4, emit=0.4))
    for x in [-0.9, 0.9]:
        turned_leg((x, cy - 0.35, 0), 0.75, WOOD)
    turned_leg((0, cy - 0.8, 0), 0.75, WOOD)
    turned_leg((0, cy + 0.0, 0), 0.75, WOOD)
    export("mesa_blackjack")


def mesa_roleta():
    """Roda de verdade numa ponta e o tabuleiro de números na outra."""
    clear()
    L, Wd = 2.5, 1.3
    box((L, Wd, 0.05), (0, 0, 0.82), FELT, 0.01)
    box((L + 0.1, Wd + 0.1, 0.12), (0, 0, 0.74), WOOD, 0.03)
    path = [(-L / 2, -Wd / 2, 0.87), (L / 2, -Wd / 2, 0.87), (L / 2, Wd / 2, 0.87), (-L / 2, Wd / 2, 0.87)]
    pts = []
    for i in range(4):   # contorno com cantos arredondados
        a, b = path[i], path[(i + 1) % 4]
        for s in range(8):
            t = s / 8
            pts.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, 0.87))
    tube(pts, 0.065, LEATHER, closed=True, scale_z=0.7)
    # roda: bacia de madeira, cone de números e torre de latão
    wx = -L / 2 + 0.55
    lathe([(0.0, 0.0), (0.5, 0.0), (0.52, 0.06), (0.48, 0.12), (0.44, 0.1), (0.36, 0.07), (0.0, 0.07)], (wx, 0, 0.84), WOOD_L)
    for i in range(37):
        a = 2 * math.pi * i / 37
        m = GREEN0 if i == 0 else (RED if i % 2 else BLACK)
        box((0.05, 0.075, 0.012), (wx + math.cos(a) * 0.3, math.sin(a) * 0.3, 0.92), m, 0.002, rot=(0, 0, a))
    cyl(0.22, 0.03, (wx, 0, 0.92), WOOD, verts=48)
    lathe([(0.0, 0.0), (0.06, 0.0), (0.03, 0.05), (0.015, 0.14), (0.03, 0.16), (0.0, 0.2)], (wx, 0, 0.93), BRASS, steps=24)
    for i in range(4):
        a = math.pi / 2 * i
        cyl(0.008, 0.18, (wx + math.cos(a) * 0.09, math.sin(a) * 0.09, 1.04), BRASS, rot=(0, math.pi / 2, a), verts=8)
    ball(0.012, (wx + 0.38, 0.1, 0.935), MARBLE)   # bolinha
    # tabuleiro: 12 x 3 casinhas + zero
    gx0 = -0.25
    for c in range(12):
        for r in range(3):
            n = c * 3 + (3 - r)
            red_nums = {1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36}
            box((0.105, 0.16, 0.004), (gx0 + c * 0.115, -0.2 + r * 0.17, 0.846), RED if n in red_nums else BLACK, 0.002)
    box((0.1, 0.5, 0.004), (gx0 - 0.11, -0.03, 0.846), GREEN0, 0.002)
    for x in [-L / 2 + 0.25, L / 2 - 0.25]:
        for y in [-Wd / 2 + 0.2, Wd / 2 - 0.2]:
            turned_leg((x, y, 0), 0.68, WOOD)
    export("mesa_roleta")


def mesa_sinuca():
    clear()
    L, Wd = 2.24, 1.12   # área de jogo (igual à física do jogo)
    box((L, Wd, 0.04), (0, 0, 0.79), FELT, 0.004)
    cush = mat("tabela", (0.04, 0.26, 0.11), 0.9)
    rail_w = 0.07
    for s in [-1, 1]:   # tabelas verdes (com folga nas caçapas)
        for half in [-1, 1]:
            box((L / 2 - 0.12, rail_w, 0.05), (half * L / 4, s * (Wd / 2 + rail_w / 2), 0.83), cush, 0.015)
        box((rail_w, Wd - 0.14, 0.05), (s * (L / 2 + rail_w / 2), 0, 0.83), cush, 0.015)
    fw = 0.15
    ow, oh = L + 2 * (rail_w + fw), Wd + 2 * (rail_w + fw)
    for s in [-1, 1]:   # madeira em volta, com losangos de madrepérola
        box((ow, fw, 0.07), (0, s * (oh / 2 - fw / 2), 0.83), WOOD, 0.025, 4)
        box((fw, oh, 0.07), (s * (ow / 2 - fw / 2), 0, 0.83), WOOD, 0.025, 4)
        for k in range(1, 8):
            if k == 4:
                continue
            ball(0.012, (-L / 2 + L * k / 8, s * (oh / 2 - fw / 2), 0.866), MARBLE, (1, 1, 0.25))
        for k in [1, 2, 3]:
            ball(0.012, (s * (ow / 2 - fw / 2), -Wd / 2 + Wd * k / 4, 0.866), MARBLE, (1, 1, 0.25))
    box((ow - 0.06, oh - 0.06, 0.2), (0, 0, 0.67), WOOD, 0.03, 4)           # saia
    box((ow - 0.02, oh - 0.02, 0.015), (0, 0, 0.565), BRASS, 0.005)
    # caçapas: aro de couro e "rede" escura
    for x in [-L / 2, 0, L / 2]:
        for y in [-Wd / 2, Wd / 2]:
            px = x + (0.02 if x > 0 else (-0.02 if x < 0 else 0))
            py = y + (0.02 if y > 0 else -0.02)
            torus(0.065, 0.018, (px, py, 0.858), LEATHER)
            cyl(0.062, 0.14, (px, py, 0.76), mat("cacapa", (0.02, 0.02, 0.02), 1.0), verts=24, r2=0.04)
    for x in [-ow / 2 + 0.16, 0, ow / 2 - 0.16]:
        for y in [-oh / 2 + 0.14, oh / 2 - 0.14]:
            turned_leg((x, y, 0), 0.57, WOOD, 0.075)
    export("mesa_sinuca")


def mesa_cartada():
    """Mesa redonda grande para 8, com anel colorido (as 4 cores do jogo) no feltro."""
    clear()
    cyl(1.15, 0.05, (0, 0, 0.82), FELT, verts=96)
    torus(1.18, 0.09, (0, 0, 0.86), LEATHER, scale=(1, 1, 0.75))
    torus(1.18, 0.004, (0, 0, 0.928), mat("costura", (0.85, 0.7, 0.45), 0.6))
    cyl(1.22, 0.12, (0, 0, 0.73), WOOD, verts=96, bevel=0.03)
    torus(1.22, 0.013, (0, 0, 0.67), BRASS)
    cols = [(0.9, 0.55, 0.1), (0.55, 0.2, 0.7), (0.1, 0.55, 0.6), (0.8, 0.15, 0.2)]
    for i in range(4):   # anel com 4 arcos coloridos
        a0 = math.pi / 2 * i
        tube(ellipse(0.55, 0.55, a0 + 0.05, a0 + math.pi / 2 - 0.05, 16, 0.848), 0.02, mat("cor_cartada_%d" % i, cols[i], 0.4, emit=0.3), scale_z=0.25)
    lathe([(0.05, 0.0), (0.5, 0.0), (0.52, 0.03), (0.42, 0.08), (0.2, 0.14), (0.15, 0.3), (0.19, 0.45),
           (0.13, 0.58), (0.3, 0.66), (0.05, 0.67)], (0, 0, 0), WOOD)
    export("mesa_cartada")


# ---------------------------------------------------------------- salão maior

def coluna():
    """Coluna clássica: base, fuste com caneluras e capitel dourado (4,2 m)."""
    clear()
    lathe([(0.0, 0.0), (0.42, 0.0), (0.42, 0.12), (0.36, 0.16), (0.36, 0.22), (0.3, 0.26), (0.0, 0.26)], (0, 0, 0), MARBLE)
    lathe([(0.0, 0.26), (0.27, 0.26), (0.25, 3.7), (0.0, 3.7)], (0, 0, 0), mat("marmore_vinho", (0.4, 0.08, 0.08), 0.3, coat=0.8), steps=48)
    for i in range(16):   # caneluras (frisos dourados)
        a = 2 * math.pi * i / 16
        cyl(0.012, 3.4, (math.cos(a) * 0.262, math.sin(a) * 0.262, 1.98), BRASS, verts=8)
    lathe([(0.0, 3.7), (0.3, 3.7), (0.36, 3.8), (0.44, 3.95), (0.46, 4.05), (0.44, 4.2), (0.0, 4.2)], (0, 0, 0), BRASS)
    torus(0.27, 0.03, (0, 0, 0.3), BRASS)
    export("coluna")


def sofa():
    clear()
    L = 2.0
    box((L, 0.85, 0.3), (0, 0, 0.28), VELVET, 0.08, 6)
    for k in range(3):   # almofadas do assento
        box((L / 3 - 0.04, 0.68, 0.13), (-L / 3 + k * L / 3, -0.06, 0.49), VELVET, 0.06, 6)
    box((L, 0.22, 0.55), (0, 0.33, 0.62), VELVET, 0.09, 6)
    for row in range(2):
        for col in range(9):
            ball(0.016, (-0.84 + col * 0.21 + (0.105 if row else 0), 0.215, 0.58 + row * 0.18), BRASS)
    for x in [-1, 1]:
        box((0.16, 0.85, 0.32), (x * (L / 2 + 0.02), 0, 0.5), VELVET, 0.06, 6)
        cyl(0.12, 0.85, (x * (L / 2 + 0.03), 0, 0.68), VELVET, rot=(math.pi / 2, 0, 0), bevel=0.04)
        for y in [-1, 1]:
            ball(0.045, (x * (L / 2 - 0.05), y * 0.33, 0.07), WOOD, (1, 1, 1.4))
    export("sofa")


def mesinha():
    clear()
    lathe([(0.0, 0.48), (0.5, 0.48), (0.52, 0.5), (0.5, 0.53), (0.0, 0.53)], (0, 0, 0), MARBLE, steps=64)
    torus(0.51, 0.012, (0, 0, 0.5), BRASS)
    lathe([(0.0, 0.0), (0.25, 0.0), (0.2, 0.05), (0.05, 0.1), (0.04, 0.3), (0.07, 0.45), (0.0, 0.48)], (0, 0, 0), BRASS, steps=32)
    # copos e um baralho em cima
    for i, (x, y) in enumerate([(0.2, 0.1), (-0.15, 0.2)]):
        lathe([(0.0, 0.0), (0.035, 0.0), (0.04, 0.09), (0.036, 0.09), (0.03, 0.005), (0.0, 0.005)], (x, y, 0.53), mat("vidro", (0.8, 0.9, 1.0), 0.05), steps=20)
    box((0.09, 0.13, 0.025), (-0.1, -0.15, 0.545), mat("baralho", (0.7, 0.1, 0.12), 0.5), 0.004)
    export("mesinha")


ALL = [mesa_poker, mesa_domino, cadeira, poltrona, balcao, banqueta, luminaria, lustre, luminaria_mesa, vaso_planta,
       estatua, cortina, mesa_blackjack, mesa_roleta, mesa_sinuca, mesa_cartada, coluna, sofa, mesinha]

if __name__ == "__main__":
    import sys
    wanted = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for fn in ALL:
        if not wanted or fn.__name__ in wanted:
            fn()
    print("pronto")
