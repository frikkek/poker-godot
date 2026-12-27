"""Porão do Pavio Curto: mesa quadrada, caldeira com cara de poucos amigos, holofote, barris, caixotes, amplificador, canos e cabos.
Modelos próprios. Frente em +Y (vira -Z no Godot), base em z = 0.
Antes: python tools/gerar_porao.py (o pano da mesa vai dentro do modelo).
Uso: "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_porao.py [-- nome,nome]
Saída: poker/assets/models/pavio_mesa.glb e porao_<nome>.glb
"""
import math
import os
import random
import sys
import bpy
import bmesh
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from blender_cabecas import OUT, ball, blob, chain, clear, join, lathe, link, mat, ring, tube
from blender_estofados import caixa
from blender_pavio import deitado, liso, metal

FERRO, PRETO, FERRUGEM = (0.17, 0.165, 0.17), (0.05, 0.045, 0.045), (0.3, 0.13, 0.07)
LATAO, MAD, MAD2 = (0.6, 0.42, 0.18), (0.24, 0.11, 0.055), (0.15, 0.07, 0.04)


def aceso(nome, cor, forca):
    m = liso(nome, cor)
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Emission Color"].default_value = (*cor, 1)
    b.inputs["Emission Strength"].default_value = forca
    return m


def parafuso(m, c, r=0.012, eixo="z"):
    ball(m, c, {"z": (r, r, r * .55), "y": (r, r * .55, r), "x": (r * .55, r, r)}[eixo], seg=10)


def bota(couro, sola, c, ang):
    """Bota velha com a ponta para fora; o cano recebe a perna da mesa."""
    m = Matrix.Translation(c) @ Matrix.Rotation(ang, 4, "Z")
    antes = set(bpy.data.objects)
    blob("bota", couro, chain([(0, 0.0, 0.2), (0, 0.0, 0.12), (0, 0.005, 0.065), (0, 0.06, 0.055), (0, 0.13, 0.052)], [(0.062, 0.062, 0.05), (0.06, 0.062, 0.05), (0.06, 0.07, 0.05), (0.057, 0.06, 0.04), (0.064, 0.055, 0.04)], 8), voxel=0.007, it=4, keep=0.5)
    ring(couro, (0, 0, 0.225), 0.06, 0.012, (0, 0, 0))
    blob("sola", sola, chain([(0, -0.03, 0.012), (0, 0.06, 0.012), (0, 0.14, 0.012)], [(0.064, 0.055, 0.014), (0.058, 0.05, 0.014), (0.07, 0.06, 0.014)], 8), voxel=0.007, it=2, keep=0.5)
    caixa(sola, (0.1, 0.07, 0.024), (0, -0.045, 0.012), 0.006)
    for k in range(3):
        y, z = 0.045 + k * 0.018, 0.155 - k * 0.022
        tube(mat("cadarco", (0.55, 0.47, 0.33)), [(-0.03, y - .004, z), (0, y + 0.024, z + 0.008), (0.03, y - .004, z)], 0.0045)
    for o in set(bpy.data.objects) - antes:
        o.data.transform(m)


def mesa():
    """Tampo quadrado (1,96 m; altura 0,7625) com pano riscado de giz e quina de ferro. Três pernas calçam bota; a quarta é
    mais curta e está escorada numa pilha de livros. Um barrilzinho de pólvora pendurado embaixo, por via das dúvidas."""
    A, T, B = 0.98, 0.7625, 0.085
    w, w2, fe, la, pr = mat("madeira", MAD), mat("madeira_escura", MAD2), metal("ferro", FERRO, 0.55), metal("latao", LATAO, .4), liso("preto", PRETO, .9)
    caixa(w2, (2 * A - .04, 2 * A - .04, 0.05), (0, 0, T - 0.032), 0.004)
    img = bpy.data.images.load(os.path.join(OUT, "..", "sala", "porao_pano.png"))
    p = bpy.data.materials.new("pano_gasto")
    p.use_nodes = True
    t = p.node_tree.nodes.new("ShaderNodeTexImage")
    t.image = img
    b = p.node_tree.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = 0.97
    p.node_tree.links.new(t.outputs["Color"], b.inputs["Base Color"])
    bm = bmesh.new()
    f = bm.faces.new([bm.verts.new((x * .9, y * .9, T - .0005)) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    uv = bm.loops.layers.uv.new()
    for l in f.loops:
        l[uv].uv = (l.vert.co.x / 1.8 + .5, l.vert.co.y / 1.8 + .5)
    link("p", bm, p, False)
    for k in range(4):   # moldura: duas tábuas por lado, com o encontro em meia-esquadria
        r = Matrix.Rotation(k * math.pi / 2, 4, "Z")
        antes = set(bpy.data.objects)
        for lado in (-1, 1):
            bm = bmesh.new()
            pts = [(0.004 if lado > 0 else -0.004, A - B), ((A - B) * lado, A - B), ((A + .012) * lado, A + .012), (0.004 if lado > 0 else -0.004, A + .012)]
            fs = [[bm.verts.new((x, y, z)) for x, y in pts] for z in (T - .062, T + .014)]
            bm.faces.new(fs[0]); bm.faces.new(fs[1])
            for i in range(4):
                bm.faces.new([fs[0][i], fs[0][(i + 1) % 4], fs[1][(i + 1) % 4], fs[1][i]])
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            bmesh.ops.bevel(bm, geom=bm.edges[:] + bm.verts[:], offset=.007, segments=3, affect="EDGES", profile=0.5)
            link("p", bm, w if (k + (lado > 0)) % 2 else mat("madeira_b", (0.2, 0.09, 0.045)), False)
        caixa(fe, (0.09, B + .02, 0.006), (0, A - B / 2 + .006, T + .0155), .002)   # emenda de ferro no meio
        for x in (-.03, .03):
            parafuso(la, (x, A - B / 2 + .006, T + .019), .008)
        # quina de ferro com rebites
        for (x, y, sx, sy) in ((A - .07, A - B / 2 + .012, .19, B + .012), (A - B / 2 + .012, A - .07, B + .012, .19)):
            caixa(fe, (sx, sy, .007), (x, y, T + .0165), .002)
        for x, y in ((A - .135, A - .035), (A - .035, A - .135), (A - .035, A - .035)):
            parafuso(la, (x, y, T + .0205), .0105)
        caixa(fe, (.17, .007, .08), (A - .073, A + .0145, T - .024), .002)
        caixa(fe, (.007, .17, .08), (A + .0145, A - .073, T - .024), .002)
        caixa(w2, (1.5, .035, .085), (0, .8, T - .1), .006)   # saia
        # gancho com caneca de lata pendurada em dois lados
        if k % 2:
            tube(fe, [(.52, A + .01, T - .05), (.52, A + .04, T - .06), (.52, A + .045, T - .085), (.52, A + .02, T - .09)], .005)
        for o in set(bpy.data.objects) - antes:
            o.data.transform(r)
    # placa de ferro do meio, onde o bacamarte descansa
    lathe(fe, [(.205, T - .002), (.21, T + .0035), (.24, T + .0035), (.245, T - .002)], steps=64)
    for k in range(8):
        a = k * math.pi / 4 + math.pi / 8
        parafuso(la, (math.cos(a) * .2275, math.sin(a) * .2275, T + .0045), .007)
    couro, couro2, sola = mat("couro_bota", (0.27, 0.13, 0.06)), mat("couro_bota2", (0.13, 0.1, 0.09)), liso("sola", (0.07, 0.05, 0.04), .9)
    for k, (x, y) in enumerate(((.8, .8), (-.8, .8), (-.8, -.8), (.8, -.8))):
        z0 = .19 if k < 3 else .2
        lathe(w, [(.032, z0), (.04, z0 + .02), (.034, z0 + .05), (.05, z0 + .13), (.062, z0 + .22), (.055, z0 + .3), (.036, z0 + .345), (.052, z0 + .365), (.036, z0 + .385), (.05, T - .14), (.05, T - .05)], (x, y, 0), steps=28)
        caixa(w2, (.13, .13, .12), (x, y, T - .115), .008)
        ang = math.atan2(y, x) - math.pi / 2
        if k < 3:
            bota(couro if k != 1 else couro2, sola, (x, y, 0), ang)
        else:   # a pilha de livros
            z = 0
            for i, (cor, e, g) in enumerate((((.35, .08, .07), .055, 8), ((.1, .2, .17), .042, -14), ((.42, .3, .1), .05, 21), ((.13, .13, .25), .04, -5))):
                caixa(liso("livro%d" % i, cor, .7), (.21, .28, e), (x, y, z + e / 2), .006, rot=(0, 0, g))
                caixa(liso("folhas", (.62, .55, .42), .95), (.2, .262, e - .014), (x + .012 * math.cos(math.radians(g)), y + .012 * math.sin(math.radians(g)), z + e / 2), .002, rot=(0, 0, g))
                z += e
            lathe(fe, [(.0, z), (.05, z), (.05, z + .02), (.0, z + .02)], (x, y, 0), steps=24)
    # barrilzinho pendurado por duas correias, com o pavio saindo
    deitado(w, [(0, -.17), (.095, -.17), (.112, -.09), (.118, 0), (.112, .09), (.095, .17), (0, .17)], z=.5, steps=32)
    for y in (-.13, -.05, .05, .13):
        r = .1185 - abs(y) ** 1.5 * .28
        deitado(fe, [(r - .006, y - .012), (r + .003, y - .011), (r + .003, y + .011), (r - .006, y + .012)], z=.5, steps=32)
    for y in (-.09, .09):
        tube(mat("couro_cinta", (.2, .1, .05)), [(.118, y, T - .06), (.12, y, .5), (.07, y, .4), (0, y, .377), (-.07, y, .4), (-.12, y, .5), (-.118, y, T - .06)], .009)
    tube(mat("corda", (.6, .5, .34)), [(0, .165, .5), (0, .21, .5), (.02, .24, .47), (.06, .25, .44), (.09, .28, .45)], .007)


def caldeira():
    """Caldeira de ferro: dois manômetros são os olhos, a válvula é o nariz e a grelha é a boca cheia de dentes."""
    fe, fg, la, pr = metal("ferro", (.13, .125, .13), .6), metal("ferrugem", FERRUGEM, .75), metal("latao", LATAO, .4), liso("preto", PRETO, .95)
    lathe(fe, [(0, .13), (.5, .13), (.56, .16), (.58, .22), (.58, 1.45), (.55, 1.6), (.44, 1.75), (.25, 1.84), (.17, 1.86), (.17, 1.95), (.15, 1.97), (.15, 3.4)], steps=64)
    for z in (.24, .84, 1.44):
        lathe(fg, [(.575, z - .035), (.592, z - .032), (.592, z + .032), (.575, z + .035)], steps=64)
        for k in range(28):
            a = 2 * math.pi * k / 28
            ball(fe, (math.cos(a) * .594, math.sin(a) * .594, z), .013, seg=8)
    for z in (2.1, 2.75):
        lathe(fg, [(.148, z - .03), (.168, z - .028), (.168, z + .028), (.148, z + .03)], steps=40)
    for a in (45, 135, 225, 315):
        r = math.radians(a)
        caixa(fe, (.13, .13, .16), (math.cos(r) * .42, math.sin(r) * .42, .08), .02, rot=(0, 0, a))
    Y = .575
    fr = liso("mostrador", (.78, .72, .55), .5)
    for s in (-1, 1):   # olhos
        x, z, g = s * .2, 1.2, .135 if s < 0 else .115
        deitado(la, [(0, Y - .1), (g, Y - .1), (g + .012, Y - .02), (g + .014, Y + .045), (g, Y + .058), (g - .014, Y + .045), (g - .014, Y + .03)], x, z, name="p")
        deitado(aceso("mostrador_luz", (1.0, .72, .35), .5), [(g - .012, Y + .032), (0, Y + .032)], x, z)
        for k in range(9):
            a = math.radians(210 - k * 30)
            caixa(pr, (.005, .004, .022), (x + math.cos(a) * (g - .032), Y + .034, z + math.sin(a) * (g - .032)), 0, rot=(0, 90 - math.degrees(a), 0))
        # pupila: a base gorda do ponteiro
        ball(pr, (x - s * .012, Y + .038, z - .012), (.036, .01, .036), seg=20)
        a = math.radians(62 if s < 0 else 105)
        tube(pr, [(x - s * .012, Y + .04, z - .012), (x + math.cos(a) * (g - .035), Y + .04, z + math.sin(a) * (g - .035))], .0055)
        # sobrancelha brava: um pedaço de cantoneira
        caixa(fg, (.27, .05, .045), (x, Y + .045, z + .175), .01, rot=(0, s * -17, 0))
    # nariz: registro
    deitado(la, [(.0, Y - .1), (.03, Y - .1), (.03, Y + .09), (.022, Y + .11), (0, Y + .11)], 0, 1.0)
    ring(metal("registro", (.5, .06, .04), .5), (0, Y + .1, 1.0), .072, .013)
    for a in range(0, 180, 60):
        caixa(metal("registro", (.5, .06, .04), .5), (.14, .012, .014), (0, Y + .1, 1.0), .003, rot=(0, a, 0))
    # boca: porta da fornalha
    caixa(fg, (.62, .1, .34), (0, Y - .01, .6), .04)
    caixa(pr, (.53, .1, .25), (0, Y + .004, .6), .03)
    caixa(aceso("brasa_forno", (1.0, .28, .04), 5.0), (.5, .02, .22), (0, Y + .046, .6), .01)
    for s in (1, -1):
        for k in range(6):   # dentes
            x = (k - 2.5) * .084
            h = (.1, .085, .11, .1, .075, .105)[k if s > 0 else 5 - k]
            bm = bmesh.new()
            bmesh.ops.create_cone(bm, cap_ends=True, segments=4, radius1=.052, radius2=.012, depth=h)
            bm.transform(Matrix.Translation((x + (s < 0) * .03, Y + .07, .6 + s * (.127 - h / 2))) @ Matrix.Rotation(math.pi if s > 0 else 0, 4, "X") @ Matrix.Rotation(math.pi / 4, 4, "Z"))
            link("p", bm, fe, False)
    for z in (.5, .7):
        lathe(fg, [(0, z - .03), (.02, z - .03), (.02, z + .03), (0, z + .03)], (-.325, Y + .02, 0), steps=14)
    # canos como braços
    for s in (-1, 1):
        tube(fg, [(s * .5, .1, 1.35), (s * .75, .1, 1.35), (s * .82, .08, 1.42), (s * .82, .05, 1.8), (s * .82, .05, 3.4)], .05)
        ring(fe, (s * .82, .05, 2.1), .055, .018, (0, 0, 0))


def holofote():
    """Refletor de teatro pendurado: gancho em (0, 0, 0), aponta para baixo e para a frente."""
    fe, pr = metal("ferro", (.1, .1, .11), .5), liso("preto", PRETO, .8)
    caixa(fe, (.07, .07, .05), (0, 0, -.02), .01)
    tube(fe, [(0, 0, -.02), (0, 0, -.12)], .014)
    tube(fe, [(-.18, 0, -.33), (-.18, 0, -.16), (-.12, 0, -.12), (.12, 0, -.12), (.18, 0, -.16), (.18, 0, -.33)], .012)
    antes = set(bpy.data.objects)
    deitado(fe, [(0, -.2), (.1, -.19), (.13, -.15), (.145, -.02), (.15, .16), (.165, .165), (.165, .185), (.14, .185)], steps=40)
    for y in (-.13, -.09, -.05):
        deitado(fe, [(.13, y - .008), (.162, y - .006), (.162, y + .006), (.13, y + .008)], steps=40)
    deitado(aceso("lente", (1.0, .8, .55), 4.0), [(.145, .165), (.1, .19), (0, .2)], steps=40)
    for k, (w, g) in enumerate(((.3, 40), (.24, 28), (.3, 46), (.24, 30))):   # abas
        bm = bmesh.new()
        q = [(-.15, 0), (.15, 0), (w / 2 + .04, .2), (-w / 2 - .04, .2)]
        fs = bm.faces.new([bm.verts.new((x, y, 0)) for x, y in q])
        r = bmesh.ops.extrude_face_region(bm, geom=[fs])
        bmesh.ops.translate(bm, verts=[v for v in r["geom"] if isinstance(v, bmesh.types.BMVert)], vec=(0, 0, .006))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.transform(Matrix.Rotation(k * math.pi / 2, 4, "Y") @ Matrix.Translation((0, .185, .16)) @ Matrix.Rotation(math.radians(g), 4, "X"))
        link("p", bm, fe, False)
    m = Matrix.Translation((0, 0, -.33)) @ Matrix.Rotation(math.radians(-48), 4, "X")
    for o in set(bpy.data.objects) - antes:
        o.data.transform(m)


def barris():
    """Três barris de pólvora, um deitado e vazando."""
    w, w2, fe = mat("madeira", MAD), mat("madeira_escura", MAD2), metal("ferro", FERRO, .6)

    def um(c, deita=False, giro=0.0):
        antes = set(bpy.data.objects)
        o = lathe(w, [(0, .03), (.21, .03), (.22, 0), (.235, 0), (.285, .22), (.3, .4), (.285, .58), (.235, .8), (.22, .8), (.21, .77), (0, .77)], steps=72)
        for v in o.data.vertices:
            a = math.atan2(v.co.y, v.co.x) * 16 / (2 * math.pi)
            if abs(a - round(a)) < .12:
                v.co.x, v.co.y = v.co.x * .975, v.co.y * .975
        for z, r in ((.06, .25), (.24, .289), (.56, .289), (.74, .25)):
            lathe(fe, [(r - .005, z - .022), (r + .008, z - .02), (r + .008, z + .02), (r - .005, z + .022)], steps=56)
        ball(w2, (0, 0, .78), (.03, .03, .02), seg=14)
        m = Matrix.Translation(c) @ Matrix.Rotation(giro, 4, "Z")
        if deita:
            m = m @ Matrix.Translation((0, 0, .3)) @ Matrix.Rotation(math.pi / 2, 4, "X")
        for o in set(bpy.data.objects) - antes:
            o.data.transform(m)
    um((0, 0, 0)); um((-.62, .06, 0), giro=.4); um((.35, .72, 0), True, -.5)
    blob("polvora", liso("polvora", (.03, .028, .03), 1), [((.0, 0.0, 0), (.24, .16, .05)), ((.14, .06, 0), (.2, .13, .03)), ((-.1, .08, 0), (.16, .1, .03))], voxel=.012, it=4, keep=.5).data.transform(Matrix.Translation((.72, 1.35, 0)))


def caixotes():
    w, w2, fe = mat("madeira", (.3, .17, .085)), mat("madeira_escura", (.2, .1, .05)), metal("ferro", FERRO, .6)
    random.seed(4)

    def um(c, s, giro):
        antes = set(bpy.data.objects)
        h = s * .8
        caixa(liso("preto", PRETO, .95), (s * .94, s * .94, h * .94), (0, 0, h / 2), 0)
        for k in range(4):
            r = Matrix.Rotation(k * math.pi / 2, 4, "Z")
            a2 = set(bpy.data.objects)
            for i in range(4):
                caixa(w, (s * .96, .018, h / 4 - .012), (0, s / 2 - .01, h * (i + .5) / 4), .004, rot=(0, random.uniform(-.7, .7), 0))
            for x in (-1, 1):
                caixa(w2, (.07, .02, h), (x * (s / 2 - .035), s / 2 + .006, h / 2), .004)
                for z in (.06, h - .06):
                    parafuso(fe, (x * (s / 2 - .035), s / 2 + .017, z), .008, "y")
            caixa(w2, (math.hypot(s, h) * .84, .018, .06), (0, s / 2 + .004, h / 2), .004, rot=(0, math.degrees(math.atan2(h, s)), 0))
            for o in set(bpy.data.objects) - a2:
                o.data.transform(r)
        for i in range(5):
            caixa(w, (s, s / 5 - .012, .02), (0, s * (i + .5) / 5 - s / 2, h), .004)
        m = Matrix.Translation(c) @ Matrix.Rotation(giro, 4, "Z")
        for o in set(bpy.data.objects) - antes:
            o.data.transform(m)
    um((0, 0, 0), .72, .1); um((.78, .08, 0), .6, -.2); um((.1, .02, .586), .5, .45)
    # lampião velho em cima
    c = (.8, .08, .49)
    lathe(fe, [(0, 0), (.07, 0), (.075, .03), (.045, .05), (.045, .06), (0, .06)], c)
    lathe(aceso("chama", (1, .5, .12), 3.0), [(0, .07), (.018, .085), (.02, .11), (0, .16)], c, steps=14)
    for a in range(0, 360, 90):
        r = math.radians(a)
        tube(fe, [(c[0] + math.cos(r) * .05, c[1] + math.sin(r) * .05, c[2] + .05), (c[0] + math.cos(r) * .065, c[1] + math.sin(r) * .065, c[2] + .12), (c[0] + math.cos(r) * .045, c[1] + math.sin(r) * .045, c[2] + .2)], .004)
    lathe(fe, [(.05, .19), (.06, .2), (.035, .235), (0, .24)], c)
    ring(fe, (c[0], c[1], c[2] + .27), .04, .004)


def amplificador():
    """Caixa de som velha com um cone rasgado e, em cima, um rádio de válvulas."""
    w, pr, fe, la = mat("madeira_escura", (.12, .06, .04)), liso("preto", (.035, .032, .032), .9), metal("ferro", FERRO, .5), metal("latao", LATAO, .4)
    caixa(w, (.62, .46, 1.12), (0, 0, .56), .02)
    caixa(pr, (.54, .02, 1.03), (0, .226, .56), .008)
    for z, r in ((.35, .2), (.78, .15)):
        deitado(fe, [(r - .02, .225), (r + .012, .23), (r + .016, .245), (r - .006, .25), (r - .014, .238)], z=z, steps=44)
        deitado(liso("cone", (.1, .085, .075), .95), [(r - .01, .24), (r * .72, .235), (r * .36, .19), (0, .185)], z=z, steps=44)
        ball(pr, (0, .2, z), (r * .34, .03, r * .34), seg=20)
        for k in range(8):
            a = math.pi / 4 * k
            parafuso(la, (math.cos(a) * (r + .003), .25, z + math.sin(a) * (r + .003)), .006, "y")
    for k in range(3):
        deitado(fe, [(.03, .235), (.03, .25), (0, .25)], (k - 1) * .09, 1.015, steps=20)
    # rádio
    caixa(mat("madeira", (.26, .12, .06)), (.5, .3, .3), (0, 0, 1.27), .035)
    caixa(liso("grade", (.3, .24, .16), .95), (.2, .012, .2), (-.12, .15, 1.28), .01)
    for k in range(6):
        caixa(w, (.008, .012, .2), (-.2 + k * .032, .157, 1.28), .002)
    caixa(aceso("dial", (.45, 1.0, .45), 1.6), (.19, .01, .07), (.115, .151, 1.33), .004)
    caixa(liso("ponteiro", (.6, .08, .05)), (.004, .006, .066), (.14, .158, 1.33), 0)
    for x in (.05, .115, .18):
        deitado(la, [(.02, .15), (.022, .172), (.016, .178), (0, .178)], x, 1.22, steps=20)
    tube(fe, [(.2, -.05, 1.4), (.3, -.08, 1.95)], .004)


def cabos():
    """Fios frouxos cruzando o teto (sala de 8 x 8, pontas a 2,95 m) e umas lâmpadas nuas."""
    pr, fe = liso("fio", (.03, .028, .028), .8), metal("ferro", FERRO, .5)
    random.seed(12)

    def fio(a, b, cai, r=.012):
        a, b = Vector(a), Vector(b)
        tube(pr, [tuple(a.lerp(b, k / 10) - Vector((0, 0, cai * 4 * (k / 10) * (1 - k / 10)))) for k in range(11)], r)
        return a.lerp(b, .5) - Vector((0, 0, cai))
    fio((-3.9, 3.0, 2.9), (.3, 3.4, 2.98), .55); fio((.3, 3.4, 2.98), (3.9, 2.6, 2.85), .62)
    fio((-3.9, 2.7, 2.7), (3.9, 3.2, 2.95), .8, .009); fio((-3.9, -.5, 2.9), (-1.6, 3.8, 2.95), .5)
    fio((3.9, -1.0, 2.9), (1.5, 3.8, 2.95), .55); fio((-3.9, -2.8, 2.9), (3.9, -3.1, 2.95), .6)
    fio((-3.9, .8, 2.8), (-3.6, -3.8, 2.8), .4, .009); fio((3.85, 1.5, 2.8), (3.6, -3.8, 2.8), .5)
    vd = aceso("lampada", (1.0, .55, .2), 3.0)
    for x, y, z in ((-2.2, 3.25, 2.42), (2.3, 3.0, 2.4), (-3.35, .9, 2.42), (3.2, .4, 2.38)):
        tube(pr, [(x, y, 2.96), (x, y, z + .1)], .007)
        lathe(fe, [(0, z + .11), (.022, z + .11), (.024, z + .05), (0, z + .05)], (x, y, 0), steps=16)
        ball(vd, (x, y, z), (.036, .036, .048), seg=16)


def canos():
    """Encanamento do canto: três canos, joelhos, um registro e uma goteira. Encosta em y = 0 e olha para +Y."""
    fg, fe, vm = metal("ferrugem", FERRUGEM, .75), metal("ferro", (.15, .145, .15), .6), metal("registro", (.5, .06, .04), .5)
    tube(fg, [(-1.4, .1, 0), (-1.4, .1, 1.9), (-1.4, .1, 2.25), (-1.05, .1, 2.25), (1.7, .1, 2.25), (1.95, .1, 2.25), (1.95, .1, 2.6), (1.95, .1, 3.2)], .055)
    tube(fe, [(-1.2, .08, 0), (-1.2, .08, 1.7), (-1.2, .08, 2.0), (-.9, .08, 2.0), (.5, .08, 2.0), (.8, .08, 2.0), (.8, .08, 1.7), (.8, .08, 0)], .038)
    tube(fg, [(-.2, .09, 3.2), (-.2, .09, 1.35), (-.2, .09, 1.15), (0, .09, 1.15), (.8, .08, 1.15)], .03)
    for c, r, rot in (((-1.4, .1, .5), .06, (0, 0, 0)), ((-1.4, .1, 1.5), .06, (0, 0, 0)), ((-.4, .1, 2.25), .06, (0, 90, 0)), ((.9, .1, 2.25), .06, (0, 90, 0)), ((-1.2, .08, .9), .042, (0, 0, 0)), ((.8, .08, 1.15), .045, (0, 0, 0)), ((-.2, .09, 1.9), .034, (0, 0, 0))):
        ring(fe, c, r, .016, rot)
    deitado(fe, [(.012, .08), (.012, .2), (0, .2)], -.2, 1.55, steps=14)
    ring(vm, (-.2, .19, 1.55), .075, .012)
    for a in (0, 60, 120):
        caixa(vm, (.15, .01, .012), (-.2, .19, 1.55), .002, rot=(0, a, 0))


def cadeira():
    """Cadeira do Pavio Curto: assento de caixote, encosto feito de tampa de barril com furos de chumbo, cano de ferro, corrente e
    cinto de couro. Assento a 0,52 m e frente em -Y no Blender, como a cadeira das outras mesas (blender_estofados.py)."""
    w, w2, w3 = mat("madeira", (.3, .16, .08)), mat("madeira_escura", (.17, .085, .045)), mat("madeira", (.24, .12, .06))
    fg, fe, la = metal("ferrugem", FERRUGEM, .7), metal("ferro", FERRO, .45), metal("latao", LATAO, .35)
    couro, furo = mat("couro", (.2, .075, .04)), liso("furo", (.012, .01, .01), .95)
    random.seed(21)
    # armação de cano com joelhos
    for s in (-1, 1):
        tube(fg, [(s * .215, -.2, 0), (s * .215, -.2, .3), (s * .215, -.2, .43), (s * .215, -.1, .445), (s * .215, .1, .445), (s * .215, .2, .445)], .02)
        tube(fg, [(s * .205, .25, 0), (s * .21, .215, .25), (s * .215, .2, .45), (s * .218, .235, .75), (s * .2, .285, 1.0)], .021)
        for c, a in (((s * .215, -.2, .39), 0), ((s * .215, -.2, .13), 0), ((s * .214, .205, .39), 0), ((s * .215, .213, .56), -9)):
            ring(fe, c, .023, .009, (a, 0, 0))
        lathe(fe, [(0, 0), (.034, 0), (.036, .012), (.026, .02), (.023, .03), (0, .03)], (s * .215, -.2, 0), steps=20)
        lathe(fe, [(0, 0), (.034, 0), (.036, .012), (.026, .02), (.023, .03), (0, .03)], (s * .205, .25, 0), steps=20)
        tube(fg, [(s * .215, -.2, .13), (s * .209, .232, .13)], .013)
    tube(fg, [(-.212, .02, .13), (.212, .02, .13)], .013)
    # assento: tábuas de caixote, almofada de couro remendada presa com tachas
    for k in range(4):
        caixa(w if k % 2 else w3, (.47, .108, .024), (random.uniform(-.006, .006), -.165 + k * .113, .474), .006, rot=(0, random.uniform(-.8, .8), 0))
    caixa(couro, (.4, .36, .06), (0, -.01, .508), .027, 5)
    for k in range(5):
        for y in (-.186, .166):
            ball(la, (-.16 + k * .08, y, .506), .0075, seg=10)
        for x in (-.196, .196):
            ball(la, (x, -.15 + k * .07, .506), .0075, seg=10)
    caixa(mat("couro", (.3, .13, .06)), (.12, .1, .008), (.08, -.06, .537), .003, rot=(0, 0, 14))
    for k in range(8):   # pontos do remendo
        a = k / 8 * math.tau
        x, y = .058 * max(-1, min(1, 1.4 * math.cos(a))), .048 * max(-1, min(1, 1.4 * math.sin(a)))
        r = math.radians(14)
        caixa(liso("linha", (.7, .6, .42), .9), (.016, .004, .004), (.08 + x * math.cos(r) - y * math.sin(r), -.06 + x * math.sin(r) + y * math.cos(r), .542), 0, rot=(0, 0, math.degrees(a)))
    # encosto: tampa de barril (tábuas cortadas em círculo) com aro de ferro
    antes = set(bpy.data.objects)
    R = .235
    for k in range(6):
        x0, x1 = -R + k * R / 3 + .004, -R + (k + 1) * R / 3 - .004
        linhas = []
        n = 9
        for y in (-.014, .014):
            cima = [(x0 + (x1 - x0) * i / n, y, math.sqrt(max(0, R * R - (x0 + (x1 - x0) * i / n) ** 2))) for i in range(n + 1)]
            linhas.append(cima + [(p[0], y, -p[2]) for p in reversed(cima)])
        m = (w, w3, w2, w, w3, w)[k]
        me = bpy.data.meshes.new("tabua")
        L = len(linhas[0])
        me.from_pydata(linhas[0] + linhas[1], [], [list(range(L)), list(range(2 * L - 1, L - 1, -1))] + [[i, i + L, (i + 1) % L + L, (i + 1) % L] for i in range(L)])
        bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
        o = bpy.data.objects.new("tabua", me); bpy.context.scene.collection.objects.link(o); me.materials.append(m)
        b = o.modifiers.new("b", "BEVEL"); b.width = .004; b.segments = 2; b.limit_method = "ANGLE"
        bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.modifier_apply(modifier="b"); o.select_set(False)
    ring(fe, (0, 0, 0), R + .004, .016, (90, 0, 0))
    caixa(w2, (.4, .02, .055), (0, .022, .1), .005); caixa(w2, (.4, .02, .055), (0, .022, -.1), .005)
    for x in (-.15, -.05, .05, .15):
        for z in (-.1, .1):
            parafuso(fe, (x, -.016, z), .009, "y")
    for x, z in ((.09, .05), (.125, .02), (.07, -.005), (.11, -.035), (.15, .055), (.04, .035), (.14, -.01)):   # chumbo de espingarda
        ball(furo, (x, -.0135, z), (.0105, .003, .0105), seg=12)
    r = Matrix.Translation((0, .232, .83)) @ Matrix.Rotation(math.radians(-9), 4, "X")
    for o in set(bpy.data.objects) - antes:
        o.data.transform(o.matrix_world); o.matrix_world = Matrix.Identity(4)
        o.data.transform(r)
    # cinto de couro na lateral e corrente pendurada
    tube(couro, [(-.236, .215, .62), (-.25, .1, .56), (-.246, -.02, .5), (-.24, -.08, .47)], .011)
    ring(la, (-.248, .03, .525), .02, .004, (0, 90, 0))
    for k in range(6):
        ring(fe, (.243, -.06 + .02 * k, .41 - .05 * math.sin(math.pi * (k + .5) / 6)), .013, .0036, (0 if k % 2 else 90, 0 if k % 2 else 0, 0))


def alcapao():
    """Folha esquerda do alçapão: dobradiça em x = 0, 0,75 de largura, 2,25 de fundo (+Y), cara de cima em z = 0,03."""
    w, w2, fe = mat("madeira", (.27, .14, .07)), mat("madeira_escura", (.17, .085, .045)), metal("ferro", FERRO, .5)
    random.seed(7)
    for k in range(5):
        x = .075 + k * .15
        caixa(w, (.142, 2.23, .045), (x, 1.125, random.uniform(-.003, .003)), .006, rot=(0, random.uniform(-.5, .5), 0))
    for y in (.22, 1.125, 2.03):
        caixa(w2, (.7, .11, .035), (.375, y, -.04), .006)
        caixa(fe, (.62, .07, .012), (.33, y, .029), .004)       # cinta de ferro da dobradiça
        for x in (.1, .3, .5):
            parafuso(fe, (x, y, .037), .014)
        o = tube(fe, [(0, y - .07, .02), (0, y + .07, .02)], .02)
    for x0, y0, sx, sy in ((.375, .02, .75, .04), (.375, 2.23, .75, .04)):
        caixa(fe, (sx, sy, .05), (x0, y0, .002), .004)
    ring(fe, (.62, 1.4, .05), .06, .011, (0, 0, 0))             # argola
    caixa(fe, (.05, .1, .014), (.62, 1.335, .035), .003)


def escada():
    """Escada de madeira velha: desce 3,2 m em 3,75 m para +Y; o topo fica na origem. Largura 1,46."""
    w, w2, fe = mat("madeira", (.25, .13, .065)), mat("madeira_escura", (.16, .08, .045)), metal("ferro", FERRO, .5)
    random.seed(9)
    n, run, rise = 16, 3.75, 3.2
    for i in range(n):
        y, z = run * (i + .5) / n, -rise * (i + .55) / n
        caixa(w, (1.36, run / n + .05, .045), (0, y, z), .008, rot=(random.uniform(-.8, .8), random.uniform(-.6, .6), 0))
        for x in (-.55, .55):
            parafuso(fe, (x, y, z + .024), .01)
    ang = math.degrees(math.atan2(-rise, run))
    comp = math.hypot(run, rise)
    for x in (-.7, .7):
        caixa(w2, (.06, comp + .1, .26), (x, run / 2, -rise / 2 - .07), .01, rot=(ang, 0, 0))
        # corrimão de corda preso na parede
        pts = []
        for k in range(13):   # começa abaixo do chão, para o alçapão fechar
            f = .3 + .7 * k / 12
            pts.append((x * .97, f * run, -f * rise + .82 - .07 * abs(math.sin(f * math.pi * 4))))
        tube(liso("corda", (.42, .32, .19), .95), pts, .018)
        for k in range(4):
            f = .3 + .7 * k / 3
            caixa(fe, (.05, .04, .06), (x * 1.0, f * run, -f * rise + .83), .008)


TODOS = {"cadeira": "pavio_cadeira", "alcapao": "", "escada": "", "mesa": "pavio_mesa", "caldeira": "", "holofote": "", "barris": "", "caixotes": "", "amplificador": "", "cabos": "", "canos": ""}
if __name__ == "__main__":
    so = sys.argv[sys.argv.index("--") + 1].split(",") if "--" in sys.argv else []
    for nome, sai in TODOS.items():
        if so and nome not in so:
            continue
        clear()
        globals()[nome]()
        join("Corpo", [o for o in bpy.context.scene.objects if o.type == "MESH"])
        o = bpy.context.scene.objects["Corpo"]
        n = len(o.data.polygons)
        bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, (sai or "porao_" + nome) + ".glb"), export_format="GLB", export_apply=True, export_yup=True)
        print("ok", nome, n, "faces")
