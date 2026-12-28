"""Peças do Pavio Curto: espingarda, ferradura, cartuchos e os itens (a mesa e o porão: blender_porao.py). Modelos próprios.
Tudo com a frente em +Y (vira -Z no Godot) e a base em z = 0.

Uso: "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_pavio.py [-- nome,nome]
Saída: poker/assets/models/pavio_<nome>.glb
"""
import math
import os
import sys
import bpy
import bmesh
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from blender_cabecas import OUT, ball, blob, chain, clear, join, lathe, link, mat, ring, tube
from blender_estofados import caixa

FERRO, LATAO, ESCURO = (0.2, 0.2, 0.23), (0.93, 0.66, 0.22), (0.06, 0.06, 0.07)
MAD, MAD2 = (0.42, 0.2, 0.09), (0.25, 0.11, 0.05)


def metal(nome, cor, r=0.32):
    m = mat(nome, cor)
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Metallic"].default_value, b.inputs["Roughness"].default_value = 0.9, r
    return m


def liso(nome, cor, r=0.4):
    m = mat(nome, cor)
    next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Roughness"].default_value = r
    return m


def deitado(m, prof, x=0.0, z=0.0, steps=36, name="p"):
    """Torneado deitado: prof = (raio, y)."""
    return lathe(m, [(r, -y) for r, y in prof], (x, 0, z), (90, 0, 0), steps=steps, name=name)


def ferradura():
    fe, pr = metal("latao", LATAO, 0.3), liso("preto", ESCURO, 0.8)
    pts = [(math.sin(a) * 0.034, math.cos(a) * 0.036 + (0.0 if abs(a) < 2.0 else -(abs(a) - 2.0) * 0.012), 0.006) for a in [math.radians(d) for d in range(-150, 151, 15)]]
    blob("f", fe, chain(pts, [(0.0095, 0.0095, 0.0055)] * len(pts), 2), voxel=0.0024, it=2, keep=0.6)
    for d in (-105, -65, -25, 25, 65, 105):
        a = math.radians(d)
        ball(pr, (math.sin(a) * 0.034, math.cos(a) * 0.036, 0.0108), (0.0026, 0.0026, 0.0012), seg=8)


def cartucho(nome, corpo):
    la, c, e = metal("latao", LATAO, 0.25), liso("papel_" + nome, corpo, 0.6), liso("papel_escuro_" + nome, tuple(v * 0.55 for v in corpo), 0.6)
    lathe(la, [(0, 0), (0.0148, 0), (0.0152, 0.002), (0.0148, 0.0036), (0.0135, 0.004), (0.0135, 0.018), (0, 0.018)], steps=24)
    lathe(c, [(0.0132, 0.017), (0.0132, 0.056), (0.0118, 0.0595), (0.004, 0.058), (0, 0.0575)], steps=24)
    lathe(e, [(0.0134, 0.027), (0.0136, 0.0285), (0.0136, 0.0335), (0.0134, 0.035)], steps=24)


def cheio():
    cartucho("cheio", (0.86, 0.12, 0.1))


def seco():
    cartucho("seco", (0.75, 0.73, 0.66))


def caixinha(m, size, c, b=0.003, rot=(0, 0, 0)):
    return caixa(m, size, c, b, 2, rot)


def parte(nome, antes, eixo):
    """Junta o que foi feito desde "antes" numa peça que mexe sozinha."""
    return join(nome, [o for o in bpy.data.objects if o not in antes and o.type == "MESH"], eixo)


def aceso(nome, cor, forca):
    m = liso(nome, cor)
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Emission Color"].default_value = (*cor, 1)
    b.inputs["Emission Strength"].default_value = forca
    return m


def escopeta():
    """Espingarda de bombear: telha que corre, ponta do cano que a serra leva. Boca em y = 0,405, z = 0,05."""
    fe, f2, la, pr = metal("ferro", (.13, .13, .14), .42), metal("ferro_claro", (.33, .32, .32), .36), metal("latao", LATAO, .3), liso("preto", ESCURO, .85)
    md, m2, cr = liso("madeira_arma", (.33, .15, .07), .5), liso("madeira_arma2", MAD2, .6), liso("tira", (.16, .1, .07), .9)
    perfil = [(-.115, .066), (-.1, .078), (.07, .078), (.082, .07), (.082, .018), (.06, .004), (-.075, .004), (-.115, .02)]
    bm = bmesh.new()                                    # caixa da culatra
    lados = [[bm.verts.new((x, y, z)) for y, z in perfil] for x in (-.019, .019)]
    bm.faces.new(lados[0]); bm.faces.new(lados[1])
    for i in range(len(perfil)):
        j = (i + 1) % len(perfil)
        bm.faces.new([lados[0][i], lados[0][j], lados[1][j], lados[1][i]])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.bevel(bm, geom=bm.edges[:] + bm.verts[:], offset=.005, segments=3, affect="EDGES", profile=0.5)
    link("p", bm, fe, False)
    caixinha(pr, (.004, .07, .024), (.0185, .018, .055), .002)      # janela por onde o cartucho sai
    caixinha(f2, (.004, .052, .017), (.0197, .006, .054), .002)
    for y, z in ((-.09, .03), (-.03, .02), (.05, .016)):
        for x in (-1, 1):
            ball(f2, (x * .0195, y, z), (.002, .0055, .0055), seg=10)
    deitado(f2, [(.0125, .06), (.0125, .272), (.0105, .272), (.0105, .1)], z=.0585, steps=28)      # cano até a emenda
    deitado(pr, [(.0106, .271), (0, .271)], z=.0585, steps=20)
    deitado(fe, [(.0125, .07), (.0125, .3), (.0145, .302), (.0145, .318), (.01, .322), (0, .322)], z=.029, steps=24)
    tube(fe, [(0, -.07, .006), (0, -.076, -.022), (0, -.045, -.034), (0, -.012, -.03), (0, -.004, .006)], .0034)
    tube(f2, [(0, -.044, .006), (0, -.05, -.01), (0, -.043, -.023)], .0036)
    blob("coronha", md, chain([(0, -.1, .042), (0, -.14, .028), (0, -.19, .006), (0, -.27, -.014), (0, -.355, -.03)],
                              [(.017, .02, .03), (.0165, .022, .024), (.019, .03, .029), (.021, .034, .042), (.0225, .016, .056)], 9), voxel=.0045, it=4, keep=.5)
    caixinha(pr, (.043, .016, .112), (0, -.373, -.033), .006)
    for k in range(6):                                   # tira de pano enrolada no punho
        y = -.128 - k * .0105
        ring(cr, (0, y, .033 - k * .0048), .0245, .0058, (90 - 24, 0, 0))
    ball(la, (0, .066, .0815), .0035, seg=10)
    antes = set(bpy.data.objects)
    deitado(f2, [(.0125, .272), (.0125, .402), (.0135, .405), (.0095, .405), (.0095, .272)], z=.0585, steps=28)
    deitado(pr, [(.0096, .36), (0, .36)], z=.0585, steps=20)
    ball(la, (0, .392, .0735), .0042, seg=12)
    caixinha(fe, (.012, .014, .02), (0, .3, .045), .003)
    ponta = parte("Ponta", antes, (0, .272, .0585))
    antes = set(bpy.data.objects)
    prof = [(.0135, .1), (.0235, .104)]
    for k in range(9):
        y = .112 + k * .014
        prof += [(.0255, y), (.0255, y + .008), (.0225, y + .0095), (.0225, y + .0125)]
    deitado(m2, prof + [(.0235, .24), (.0135, .244)], z=.031, steps=28)
    bomba = parte("Bomba", antes, (0, .17, .031))
    b = bpy.data.objects.new("Boca", None)
    b.location = (0, .405, .0585)
    bpy.context.collection.objects.link(b)
    j = bpy.data.objects.new("Janela", None)
    j.location = (.022, .018, .055)
    bpy.context.collection.objects.link(j)
    return [ponta, bomba]


def lupa():
    la, md, pr = metal("latao", (.62, .44, .2), .35), liso("madeira_arma", (.2, .09, .05), .5), liso("preto", ESCURO, .7)
    v = mat("vidro", (.75, .88, .9))
    v.node_tree.nodes["Principled BSDF"].inputs["Alpha"].default_value = .28
    v.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = .03
    v.blend_method = "BLEND"
    lathe(la, [(.038, .004), (.0425, .004), (.045, .008), (.0425, .013), (.038, .013), (.037, .0085), (.038, .004)], (0, .03, 0), steps=48)
    lathe(v, [(0, .0045), (.022, .0055), (.038, .008), (.022, .0115), (0, .0125)], (0, .03, 0), steps=36)
    deitado(la, [(.004, -.018), (.0068, -.022), (.0068, -.04), (.0052, -.043)], z=.0085, steps=20)
    deitado(md, [(.0052, -.042), (.0085, -.05), (.0102, -.085), (.009, -.115), (.0065, -.122), (0, -.124)], z=.0085, steps=20)
    ring(pr, (0, -.055, .0085), .0092, .0014)


def cerveja():
    """Latinha: faixa creme, um porquinho de capacete e o anel que abre."""
    al, cr, vm, pr = metal("aluminio", (.62, .62, .6), .32), liso("rotulo", (.86, .79, .6), .5), liso("faixa", (.5, .09, .06), .5), liso("preto", ESCURO, .7)
    R = .031
    lathe(al, [(0, .004), (.022, .004), (.0245, 0), (.0275, .003), (R, .012), (R, .1), (.0262, .111), (.0262, .1135), (.0245, .1135), (.0238, .1105), (0, .1105)], steps=44)
    lathe(cr, [(R + .0003, .026), (R + .0004, .027), (R + .0004, .085), (R + .0003, .086)], steps=44)
    for z in (.022, .088):
        lathe(vm, [(R + .0003, z - .0035), (R + .0005, z), (R + .0003, z + .0035)], steps=44)
    ros = liso("porquinho", (.78, .42, .38), .6)
    y = R + .0005
    ball(ros, (0, y - .002, .055), (.0145, .003, .0145), seg=20)
    ball(liso("focinho", (.6, .26, .25)), (0, y, .051), (.0062, .003, .0045), seg=14)
    for s in (-1, 1):
        ball(ros, (s * .0105, y - .0035, .067), (.0045, .002, .006), (0, s * 25, 0), seg=10)
        ball(pr, (s * .0052, y + .0005, .058), (.0018, .0012, .0022), seg=8)
        ball(pr, (s * .0022, y + .0024, .0512), (.001, .0008, .0016), seg=8)
    antes = set(bpy.data.objects)
    ring(metal("anel", (.75, .75, .72), .3), (0, -.0075, .1125), .0068, .0014, (0, 0, 0))
    ball(metal("anel", (.75, .75, .72), .3), (0, .002, .1122), (.0035, .0055, .0012), seg=10)
    return [parte("Anel", antes, (0, .002, .1115))]


def cigarro():
    """Maço amassado com um cigarro para fora (a peça que sai)."""
    cx, fx, bc, fi = liso("maco", (.72, .67, .55), .7), liso("faixa", (.13, .26, .2), .6), liso("papel", (.88, .86, .8), .8), liso("filtro", (.72, .42, .18), .8)
    caixinha(cx, (.056, .084, .021), (0, 0, .0105), .0025)
    caixinha(fx, (.0565, .03, .0215), (0, -.012, .0105), .0025)
    ring(liso("dourado", (.6, .45, .18)), (0, -.012, .0217), .009, .0012, (0, 0, 0))
    ball(liso("dourado", (.6, .45, .18)), (0, -.012, .0215), (.004, .004, .001), seg=10)
    caixinha(liso("prata", (.5, .5, .5), .4), (.05, .01, .017), (0, .042, .0105), .002)
    for x in (-.016, -.005):
        deitado(fi, [(0, .028), (.0036, .028), (.0036, .05), (0, .05)], x, .011, steps=12)
    antes = set(bpy.data.objects)
    deitado(fi, [(0, .042), (.0038, .042), (.0038, .064), (0, .064)], .009, .0115, steps=14)
    deitado(bc, [(0, -.004), (.0037, -.004), (.0037, .042), (0, .042)], .009, .0115, steps=14)
    c = parte("Cig", antes, (.009, .064, .0115))
    antes = set(bpy.data.objects)
    ball(aceso("brasa", (1.0, .3, .05), 4), (.009, -.0045, .0115), (.0036, .0035, .0036), seg=10)
    return [c, parte("Brasa", antes, (.009, -.0045, .0115))]


def isqueiro():
    la, fe = metal("latao", (.66, .47, .2), .3), metal("ferro", FERRO, .4)
    caixinha(la, (.034, .013, .036), (0, 0, .018), .003)
    caixinha(fe, (.026, .01, .014), (0, 0, .042), .002)
    lathe(fe, [(0, -.004), (.0055, -.004), (.0055, .004), (0, .004)], (.007, 0, .05), (90, 0, 0), steps=14)
    antes = set(bpy.data.objects)
    caixinha(la, (.034, .013, .02), (0, 0, .046), .003)
    t = parte("Tampa", antes, (-.017, 0, .036))
    antes = set(bpy.data.objects)
    ball(aceso("chama", (1.0, .62, .18), 6), (-.003, 0, .062), (.0045, .0045, .012), seg=12)
    return [t, parte("Chama", antes, (-.003, 0, .05))]


def algemas():
    fe, f2 = metal("aco", (.5, .5, .5), .28), metal("ferro", FERRO, .4)
    fora = []
    for k, s in enumerate((-1, 1)):
        antes = set(bpy.data.objects)
        c = Vector((s * .047, 0, .008))
        ring(fe, c, .031, .0052, (0, 0, 0))
        for a in range(-60, 70, 12):       # dentes da catraca
            r = math.radians(a + (0 if s > 0 else 180))
            caixinha(f2, (.0025, .005, .007), (c.x + math.cos(r) * .036, math.sin(r) * .036, .008), .0006, (0, 0, math.degrees(r)))
        caixinha(fe, (.02, .036, .013), (c.x - s * .032, 0, .008), .003)
        ball(f2, (c.x - s * .032, .006, .0148), (.0028, .0028, .001), seg=10)
        caixinha(f2, (.0018, .007, .001), (c.x - s * .032, .001, .0148), 0)
        fora.append(parte("Aro%d" % k, antes, c))
    for x in (-.0065, 0, .0065):
        ring(fe, (x, 0, .008), .0055, .0015, (0, 0, 0) if x else (90, 0, 0))
    return fora


def serra():
    """Serra de mão que dobra para dentro do cabo."""
    ac, md, la, pr = metal("aco", (.52, .5, .47), .38), liso("madeira_arma", (.28, .12, .06), .55), metal("latao", LATAO, .35), liso("preto", ESCURO, .8)
    blob("cabo", md, chain([(0, -.004, .013), (0, -.05, .012), (0, -.1, .013), (0, -.128, .012)], [(.011, .016, .012), (.0095, .02, .0115), (.0105, .02, .0125), (.0095, .012, .011)], 9), voxel=.003, it=4, keep=.6)
    for y in (-.03, -.09):
        ball(la, (0, y, .0245), (.0038, .0038, .0016), seg=12)
    antes = set(bpy.data.objects)
    n, L = 34, .185
    bm = bmesh.new()
    for z in (.0118, .0136):
        cima = [bm.verts.new((-.006 - .012 * (1 - k / n) , k * L / n, z)) for k in range(n + 1)]
        baixo = [bm.verts.new((.0125 - .003 * k / n + (.0042 if k % 2 else 0), k * L / n, z)) for k in range(n + 1)]
        for k in range(n):
            bm.faces.new([cima[k], cima[k + 1], baixo[k + 1], baixo[k]])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = link("lam", bm, ac, False)
    o.data.materials[0].use_backface_culling = False
    caixinha(ac, (.02, .03, .003), (-.001, 0, .0127), .001)
    ball(la, (0, .001, .0148), (.006, .006, .0025), seg=14)
    ball(liso("ferrugem", (.33, .15, .07), .9), (-.004, .12, .0137), (.006, .012, .0005), seg=10)
    return [parte("Lamina", antes, (0, 0, .0127))]


def remedio():
    """Frasco laranja vencido faz tempo: rótulo com caveirinha feliz."""
    v, br, rt, pr = mat("frasco", (.85, .36, .06)), liso("tampa", (.85, .84, .78), .6), liso("rotulo", (.84, .8, .66), .8), liso("preto", ESCURO, .7)
    v.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = .15
    lathe(v, [(0, 0), (.0195, 0), (.021, .002), (.021, .052), (.017, .057), (.017, .062), (.0145, .062), (.0145, .056), (.0185, .05), (.0185, .004), (0, .004)], steps=36)
    lathe(rt, [(.0212, .011), (.0215, .012), (.0215, .042), (.0212, .043)], steps=36)
    y = .0217
    ball(pr, (0, y, .031), (.0068, .0008, .0062), seg=14)
    caixinha(pr, (.0075, .0012, .005), (0, y, .0242), .001)
    for s in (-1, 1):
        ball(rt, (s * .0027, y + .0006, .0305), (.0017, .0006, .002), seg=8)
    tube(rt, [(-.0025, y + .0008, .0255), (0, y + .0009, .0243), (.0025, y + .0008, .0255)], .0004)
    pil = liso("pilula", (.8, .74, .5), .5)
    for k, (x, z) in enumerate(((.006, .01), (-.007, .012), (.001, .018), (-.004, .024), (.007, .023))):
        ball(pil, (x, .004 * (-1) ** k, z), (.005, .005, .0025), (30 * k, 20, 0), seg=12)
    antes = set(bpy.data.objects)
    prof = [(0, .058), (.0205, .058)]
    lathe(br, prof + [(.0205, .073), (.0185, .0755), (0, .0755)], steps=36)
    for k in range(18):
        a = k * math.pi / 9
        caixinha(br, (.002, .0025, .013), (math.cos(a) * .0205, math.sin(a) * .0205, .0655), .0005, (0, 0, math.degrees(a)))
    return [parte("Tampa", antes, (-.02, 0, .058))]


def comprimido():
    ball(liso("pilula", (.86, .8, .55), .45), (0, 0, .004), (.009, .009, .0045), seg=20)
    caixinha(liso("risco", (.5, .44, .28)), (.016, .0012, .0006), (0, 0, .0084), 0)


def inversor():
    """Caixinha feita em casa: botão grande, duas lâmpadas e fios para fora."""
    cx, pr, fe, la = liso("caixa_inv", (.27, .3, .25), .7), liso("preto", ESCURO, .7), metal("ferro", FERRO, .4), metal("latao", LATAO, .35)
    caixinha(cx, (.09, .062, .034), (0, 0, .017), .005)
    caixinha(liso("chapa", (.52, .5, .44), .5), (.08, .052, .002), (0, 0, .0345), .001)
    for x in (-.036, .036):
        for y in (-.022, .022):
            ball(fe, (x, y, .0357), (.0024, .0024, .0012), seg=8)
    for k in range(9):       # risquinhos em volta do botão
        a = math.radians(210 - k * 30)
        caixinha(pr, (.0012, .005, .0006), (-.014 + math.cos(a) * .0195, math.sin(a) * .0195, .0357), 0, (0, 0, math.degrees(a) - 90))
    for x in (.022,):
        for y in (.012, -.012):
            lathe(la, [(0, .035), (.007, .035), (.007, .038), (0, .038)], (x, y, 0), steps=20)
    lathe(liso("fita", (.12, .12, .13), .6), [(.0, -.024), (.012, -.024), (.012, .024), (0, .024)], (-.057, 0, .014), (90, 0, 0), steps=24)   # pilha
    lathe(la, [(0, .024), (.0045, .024), (.0045, .028), (0, .028)], (-.057, 0, .014), (-90, 0, 0), steps=16)
    tube(liso("fio_vm", (.6, .06, .05)), [(-.057, .027, .014), (-.056, .04, .02), (-.04, .042, .024), (-.03, .032, .024)], .0015)
    tube(liso("fio_az", (.08, .15, .5)), [(-.057, -.026, .014), (-.05, -.04, .02), (-.03, -.042, .02), (-.02, -.032, .02)], .0015)
    fora = []
    for nome, cor, y in (("LuzA", (1.0, .12, .06), .012), ("LuzB", (.15, .5, 1.0), -.012)):
        antes = set(bpy.data.objects)
        ball(aceso("luz_" + nome, cor, 2.5), (.022, y, .0385), (.0052, .0052, .006), seg=14)
        fora.append(parte(nome, antes, (.022, y, .0385)))
    antes = set(bpy.data.objects)
    lathe(pr, [(0, .035), (.015, .035), (.0145, .046), (.012, .048), (0, .048)], (-.014, 0, 0), steps=26)
    caixinha(liso("ponteiro", (.9, .86, .7)), (.0025, .012, .0012), (-.014, .006, .0484), .0004)
    return fora + [parte("Botao", antes, (-.014, 0, .035))]


def telefone():
    """Celular de abrir, descartável."""
    pr, cz, f2 = liso("preto", (.075, .075, .085), .5), liso("cinza", (.3, .3, .32), .5), metal("ferro_claro", (.4, .4, .42), .35)
    caixinha(pr, (.044, .076, .0105), (0, -.038, .0053), .004)
    tec = liso("tecla", (.62, .62, .58), .6)
    for l in range(4):
        for c in range(3):
            caixinha(tec, (.0098, .0066, .0016), (-.0125 + c * .0125, -.032 - l * .0098, .011), .0008)
    for x, cor in ((-.0125, (.1, .5, .15)), (.0125, (.6, .08, .06))):
        caixinha(liso("tec%d" % (x > 0), cor), (.0098, .0066, .0018), (x, -.0195, .011), .0008)
    lathe(cz, [(0, -.02), (.0052, -.02), (.0052, .02), (0, .02)], (0, .001, .0105), (0, 90, 0), steps=18)
    antes = set(bpy.data.objects)        # tampa fechada por cima do teclado; abre girando em x
    caixinha(pr, (.044, .076, .0085), (0, -.038, .0158), .0035)
    caixinha(f2, (.022, .016, .001), (0, -.045, .0203), .0006)
    caixinha(cz, (.036, .05, .001), (0, -.04, .0113), .0006)
    tube(pr, [(.017, -.004, .0165), (.017, .016, .0165)], .0028)
    t = parte("Tampa", antes, (0, .001, .0105))
    antes = set(bpy.data.objects)
    caixinha(aceso("tela", (.45, .85, .5), 1.6), (.031, .038, .0008), (0, -.042, .0106), .0004)
    return [t, parte("Tela", antes, (0, .001, .0105))]


def adrenalina():
    """Caneta de injeção com a tampa amarela."""
    cp, am, fe, v = liso("corpo_inj", (.78, .76, .7), .5), liso("tampa_inj", (.85, .6, .07), .5), metal("aco", (.6, .6, .6), .25), aceso("liquido", (1.0, .32, .1), .7)
    deitado(cp, [(0, -.058), (.0085, -.058), (.0095, -.055), (.0095, -.012)], z=.0105, steps=26)
    deitado(v, [(.0085, -.012), (.0085, .018)], z=.0105, steps=26)
    deitado(cp, [(.0095, .018), (.0095, .034), (.006, .042), (.0035, .046), (0, .046)], z=.0105, steps=26)
    for y in (-.012, .018):
        deitado(fe, [(.0085, y - .002), (.0101, y - .0018), (.0101, y + .0018), (.0085, y + .002)], z=.0105, steps=26)
    deitado(fe, [(.0008, .045), (.0008, .066), (0, .07)], z=.0105, steps=8)
    caixinha(liso("raio", (.75, .1, .06)), (.004, .014, .0008), (.0012, -.03, .0202), 0, (0, 0, 24))
    caixinha(liso("raio", (.75, .1, .06)), (.004, .014, .0008), (-.0012, -.04, .0202), 0, (0, 0, 24))
    antes = set(bpy.data.objects)
    deitado(am, [(.0062, .036), (.0085, .037), (.0078, .07), (.004, .076), (0, .076)], z=.0105, steps=22)
    a = parte("Tampa", antes, (0, .036, .0105))
    antes = set(bpy.data.objects)
    deitado(am, [(.005, -.056), (.005, -.068), (.0075, -.069), (.0075, -.074), (0, -.074)], z=.0105, steps=20)
    return [a, parte("Botao", antes, (0, -.056, .0105))]


def controle():
    """Controle remoto velho com antena, botão de ida e volta e uma luzinha."""
    pr, cz, vm, f2 = liso("preto", (.07, .07, .08), .6), liso("cinza", (.42, .41, .38), .6), liso("vermelho", (.62, .07, .05), .5), metal("ferro_claro", (.45, .45, .46), .3)
    caixinha(pr, (.05, .104, .017), (0, 0, .0085), .0045)
    caixinha(cz, (.042, .06, .001), (0, -.014, .0172), .0004)
    for x in (-.012, 0, .012):
        for y in (-.036, -.027):
            caixinha(liso("tecla", (.6, .58, .5)), (.008, .0055, .002), (x, y, .018), .0008)
    seta = liso("seta", (.88, .82, .62))
    for s in (-1, 1):       # duas setas em roda
        tube(seta, [(math.cos(math.radians(a)) * .0165, -.002 + math.sin(math.radians(a)) * .0165, .0181) for a in range(20 + 90 * (1 - s), 165 + 90 * (1 - s), 18)], .0011)
        a = math.radians(160 + 90 * (1 - s))
        ball(seta, (math.cos(a) * .0165, -.002 + math.sin(a) * .0165, .0181), (.0034, .0034, .001), seg=6)
    deitado(f2, [(0, .05), (.0028, .05), (.0028, .066), (.0018, .066), (.0018, .1), (.0011, .1), (.0011, .135), (.0024, .137), (0, .141)], .017, .0085, steps=12)
    antes = set(bpy.data.objects)
    lathe(vm, [(0, .017), (.0105, .017), (.01, .0215), (.007, .0225), (0, .0225)], (0, -.002, 0), steps=24)
    b = parte("Botao", antes, (0, -.002, .017))
    antes = set(bpy.data.objects)
    ball(aceso("led", (1.0, .15, .08), 3), (0, .034, .0175), (.0035, .0035, .0025), seg=12)
    return [b, parte("Luz", antes, (0, .034, .0175))]


def maleta():
    """Maleta gasta que traz os itens: abre para longe do dono (dobradiça em +Y). A Tampa gira sozinha."""
    co, bo, la, fo, pr = liso("couro", (.2, .085, .045), .62), liso("couro_borda", (.1, .045, .028), .7), metal("latao", LATAO, .34), liso("forro", (.36, .05, .06), .95), liso("preto", ESCURO, .8)
    L, P, A, e = .36, .25, .05, .009
    def casco(z, alto, vira):      # quatro paredes e um fundo, com o vão para o outro lado
        zf = z + e / 2 if vira > 0 else z + alto - e / 2
        caixinha(co, (L, P, e), (0, 0, zf), .003)
        caixinha(fo, (L - 2 * e, P - 2 * e, .003), (0, 0, zf + vira * .006), .001)
        for sx in (-1, 1):
            caixinha(co, (e, P, alto), (sx * (L - e) / 2, 0, z + alto / 2), .0035)
            caixinha(fo, (.002, P - 2.4 * e, alto - .012), (sx * (L / 2 - e - .0008), 0, z + alto / 2 + vira * .002), 0)
        for sy in (-1, 1):
            caixinha(co, (L, e, alto), (0, sy * (P - e) / 2, z + alto / 2), .0035)
            caixinha(fo, (L - 2.4 * e, .002, alto - .012), (0, sy * (P / 2 - e - .0008), z + alto / 2 + vira * .002), 0)
        zb = z + alto if vira > 0 else z
        for sy in (-1, 1):       # friso na boca
            caixinha(bo, (L + .003, .006, .005), (0, sy * (P / 2 - .001), zb - vira * .0025), .001)
        for sx in (-1, 1):
            caixinha(bo, (.006, P + .003, .005), (sx * (L / 2 - .001), 0, zb - vira * .0025), .001)
        for sx in (-1, 1):       # cantoneiras com rebite
            for sy in (-1, 1):
                q = (sx * (L / 2 - .011), sy * (P / 2 - .011), z + (.011 if vira > 0 else alto - .011))
                caixinha(la, (.027, .027, .024), q, .006)
                ball(la, (sx * (L / 2 + .0024), q[1], q[2]), (.0014, .0026, .0026), seg=8)
    casco(0, A, 1)
    for sx in (-1, 1):
        for y in (-.075, .075):
            ball(pr, (sx * .14, y, .001), (.008, .008, .003), seg=10)
        caixinha(la, (.03, .005, .02), (sx * .11, -P / 2 - .001, A - .013), .002)
        caixinha(la, (.034, .008, .008), (sx * .11, P / 2 + .001, A), .002)
    for sx in (-1, 1):
        ring(la, (sx * .042, -P / 2 - .004, .024), .007, .0022, (0, 90, 0))
    tube(bo, [(sx * .042, -P / 2 - .004 - d, .02) for sx, d in ((-1, 0), (-1, .014), (-.8, .023), (0, .025), (.8, .023), (1, .014), (1, 0))], .0062)
    antes = set(bpy.data.objects)
    casco(A, .032, -1)
    for sx in (-1, 1):       # fecho que cai sobre a chapinha de baixo
        caixinha(la, (.02, .006, .022), (sx * .11, -P / 2 - .003, A + .004), .002)
        ball(la, (sx * .11, -P / 2 - .0065, A + .003), (.004, .002, .004), seg=10)
    for sx in (-1, 1):       # cintas de couro por cima
        caixinha(bo, (.022, P + .002, .003), (sx * .11, 0, A + .0325), .001)
    return [parte("Tampa", antes, (0, P / 2, A))]


TODOS = [maleta, escopeta, ferradura, cheio, seco, lupa, cerveja, cigarro, isqueiro, algemas, serra, remedio, comprimido, inversor, telefone, adrenalina, controle]
if __name__ == "__main__":
    so = sys.argv[sys.argv.index("--") + 1].split(",") if "--" in sys.argv else []
    for f in TODOS:
        if so and f.__name__ not in so:
            continue
        clear()
        fora = f() or []
        for o in list(bpy.context.scene.objects):   # aplica bisel e afins antes de juntar
            if o.type == "MESH" and o.modifiers:
                bpy.context.view_layer.objects.active = o
                for md in list(o.modifiers):
                    bpy.ops.object.modifier_apply(modifier=md.name)
        join("Corpo", [o for o in bpy.context.scene.objects if o.type == "MESH" and o not in fora])
        bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "pavio_%s.glb" % f.__name__), export_format="GLB", export_apply=True, export_yup=True)
        print("ok", f.__name__, sum(len(o.data.polygons) for o in bpy.context.scene.objects if o.type == "MESH"), "faces")
