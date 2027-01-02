"""Armas da arena (mata-mata): desenho nosso, de cartum, peça por peça. O cano aponta para +Y (no Godot, -Z). Origem = mão direita no punho.
  "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_armas2.py -- [nomes]
Nomes: costureira fuzil torradeira olheiro frigideira abacaxi capsula caixa_municao. Saída: poker/assets/models/arma_<nome>.glb
Nós vazios: Boca, Mao, Mira, Janela. Peças que mexem (origem no eixo delas): Pente, Ferrolho; Volante e Carretel (costureira giram);
Lente e LenteFrente (olheiro); Pino e Alavanca (abacaxi).
"""
import math
import os
import random
import sys
import bpy
import bmesh
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from blender_cabecas import link, lathe, ball, ring, blob, chain, join, clear, OUT
from blender_itens import spline, cano, disco
from blender_armas import caixa, perfil, roda, parafuso, solta, tem, tira
from blender_pavio import liso, metal
TAU = math.tau


def paleta():
    return dict(aco=metal("aco", (.2, .22, .27), .38), claro=metal("aco_claro", (.6, .63, .7), .3), preto=liso("preto", (.035, .035, .045), .55),
                latao=metal("latao", (.96, .7, .24), .28), mad=liso("madeira", (.5, .23, .08), .5), mad2=liso("madeira_escura", (.27, .11, .05), .5),
                risco=metal("risco", (.78, .8, .84), .35), couro=liso("couro", (.33, .16, .08), .7), corda=liso("corda", (.6, .42, .22), .9))


def tube(m, pts, r):
    """Fio leve: seis lados, sem pontos sobrando nas retas."""
    P, out = [Vector(q) for q in pts], []
    for i, q in enumerate(P):
        if 0 < i < len(P) - 1 and out and (q - out[-1]).angle(P[i + 1] - q, 0) < .09:
            continue
        out.append(q)
    return cano(m, out, [r] * len(out), 6)


def afina(o, zmax, kx, y0=-.075, y1=.03, ky=.84):
    """Deixa o punho com a grossura que a mão do bicho fecha (uns 3,6 cm), sem mexer no resto da peça."""
    vs = [v for v in o.data.vertices if v.co.z < zmax and y0 < v.co.y < y1]
    for v in vs:
        t = min(1, (zmax - v.co.z) / .025)
        meio = -.012 + (v.co.z * .28)
        v.co.x *= 1 + (kx - 1) * t
        v.co.y = meio + (v.co.y - meio) * (1 + (ky - 1) * t)
    o.data.update()


def vazio(nome, p):
    e = bpy.data.objects.new(nome, None)
    e.location = p
    e.empty_display_size = .02
    bpy.context.collection.objects.link(e)


def riscos(m, lista, r=.0006):
    """Desgaste: lascas claras nas quinas que mais raspam."""
    for a, b in lista:
        a, b = Vector(a), Vector(b)
        n = max(2, int((b - a).length / .012))
        for k in range(n):
            if random.random() < .62:
                p, q = a.lerp(b, (k + random.uniform(0, .3)) / n), a.lerp(b, (k + random.uniform(.5, .95)) / n)
                bm = bmesh.new()
                d = (q - p)
                e = Vector((0, 1, 0)).rotation_difference(d.normalized()).to_matrix().to_4x4()
                bmesh.ops.create_cube(bm, size=1, matrix=Matrix.Translation((p + q) / 2) @ e @ Matrix.Diagonal((r * random.uniform(1, 2.6), d.length, r * random.uniform(1, 2.6), 1)))
                link("p", bm, m)


def fita(m, pts, r=.004, larg=1.9, n=8):
    g = tube(m, spline(pts, n), r)
    for v in g.data.vertices:
        v.co.x *= larg
    return g


def gatilho(m, y, z, r=.0052):
    antes = tem()
    cano(m, spline([(0, y, z), (0, y - .003, z - .014), (0, y + .001, z - .027), (0, y + .009, z - .035)]), [r - .0001 * k for k in range(19)], 12)
    solta("Gatilho", antes, (0, y, z))


def enrola(m, y0, y1, z0, z1, rx, rz, voltas, r):
    """Corda ou tira de couro enrolada em volta de um eixo de lado."""
    N = voltas * 14
    pts = [(math.cos(TAU * i / 14) * rx, y0 + (y1 - y0) * i / N, z0 + (z1 - z0) * i / N + math.sin(TAU * i / 14) * rz) for i in range(N + 1)]
    cano(m, pts, [r] * len(pts), 6)


def enxuga(teto):
    """Tira o que não aparece: junta faces planas e, se ainda passar do teto, afina as peças redondas mais pesadas."""
    ms = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    conta = lambda o: sum(len(q.vertices) - 2 for q in o.data.polygons)
    total = sum(conta(o) for o in ms)
    for volta in range(4):
        if total <= teto:
            break
        k = max(.55, teto / total * .97)
        for o in ms:
            n = conta(o)
            if n < 90:
                continue
            md = o.modifiers.new("d", "DECIMATE")
            md.ratio = k
            bpy.context.view_layer.objects.active = o
            bpy.ops.object.modifier_apply(modifier=md.name)
        total = sum(conta(o) for o in ms)


def salva(nome, teto=11800):
    bpy.context.view_layer.update()
    ms = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    print(nome, "antes", sum(sum(len(q.vertices) - 2 for q in o.data.polygons) for o in ms))
    enxuga(teto)
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH" and not o.name.startswith("X_")]
    join("Corpo", objs)
    tri = 0
    for o in bpy.context.scene.objects:
        if o.name.startswith("X_"):
            o.name = o.name[2:]
        if o.type == "MESH":
            tri += sum(len(p.vertices) - 2 for p in o.data.polygons)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "arma_" + nome + ".glb"), export_format="GLB", export_apply=True, export_yup=True)
    print("ok", nome, tri, "tri")


# ---------------------------------------------------------------- Costureira
def costureira():
    """Máquina de costura antiga que virou submetralhadora: braço esmaltado, volante, carretel, bobina de munição e dedal na boca."""
    p = paleta()
    es, ou, li, li2 = liso("esmalte", (.05, .16, .19), .16), p["latao"], liso("linha", (.85, .12, .16), .75), liso("linha_escura", (.6, .05, .1), .8)
    c, a, k, w, d = p["claro"], p["aco"], p["preto"], p["mad"], p["mad2"]
    # corpo em C: mesa, coluna atrás, braço por cima e a cabeça na frente
    corpo = [(-.115, .046), (.2, .046), (.206, .056), (.206, .066), (.196, .072), (.045, .072), (.0, .074), (-.022, .083), (-.03, .098), (-.02, .11), (.0, .114), (.1, .112),
             (.128, .108), (.136, .098), (.139, .078), (.15, .074), (.186, .074), (.196, .084), (.2, .12), (.195, .143), (.18, .153), (.12, .15), (.02, .147), (-.04, .153), (-.09, .154), (-.108, .144), (-.118, .11)]
    corpo = [(y + .03 if y > .19 and z < .073 else y, z) for y, z in corpo]
    perfil(es, corpo, -.0225, .0225, .0085, .008)
    perfil(ou, [(-.122, .043), (.238, .043), (.243, .048), (.238, .053), (-.122, .053)], -.0265, .0265, .0025, .003)   # friso da mesa
    # arabescos dourados e medalhão dos dois lados
    for s in (-1, 1):
        x = .0229 * s
        tube(ou, spline([(x, .175, .135), (x, .13, .137), (x, .1, .126), (x, .07, .122), (x, .05, .131), (x, .062, .139), (x, .073, .132)], 5), .0012)
        tube(ou, spline([(x, -.095, .137), (x, -.05, .139), (x, -.01, .128), (x, .02, .121), (x, .036, .13), (x, .024, .138), (x, .013, .131)], 5), .0012)
        tube(ou, [(x, -.106, .062), (x, -.1, .056), (x, .185, .056), (x, .194, .06), (x, .185, .0665), (x, .04, .0665), (x, -.02, .069), (x, -.05, .083), (x, -.05, .11)], .0008)
        disco(ou, (x, -.074, .098), (s, 0, 0), [(.0165, -.002), (.0165, .001), (.0145, .0018), (.013, .001), (0, .0014)], 28)
        for j in range(8):
            an = TAU * j / 8
            ball(li, (x + .0012 * s, -.074 + math.cos(an) * .0072, .098 + math.sin(an) * .0072), (.0012, .0042, .0026), rot=(math.degrees(an), 0, 0), seg=8)
        ball(ou, (x + .001 * s, -.074, .098), (.002, .0034, .0034), seg=10)
        for y, z, r in ((-.1, .126, .0042), (.182, .1, .0042), (.182, .088, .0034), (.02, .06, .0036), (.13, .06, .0036), (-.06, .06, .0036)):
            parafuso(c, k, x, y, z, r)
    # tensão da linha (dois discos com mola) do lado esquerdo e o caminho da linha
    disco(c, (-.0225, .15, .128), (-1, 0, 0), [(.011, 0), (.011, .002), (.006, .0035), (.011, .005), (.0112, .007), (.004, .008), (.004, .014), (.0062, .0145), (.0062, .019), (0, .0195)], 22)
    tube(li, spline([(-.036, .03, .148), (-.03, .06, .157), (-.03, .11, .156), (-.0315, .14, .139), (-.0315, .16, .121), (-.028, .177, .14), (-.024, .184, .12), (-.02, .2, .108)], 5), .0011)
    for y, z in ((.06, .157), (.11, .156)):
        ring(ou, (-.0288, y, z), .0032, .0009, (90, 0, 0))
        cano(ou, [(-.0205, y, z - .012), (-.026, y, z - .008), (-.0288, y, z - .0035)], [.0012] * 3, 6)
    # carretel de linha: madeira com a linha vermelha, deitado do lado esquerdo do braço
    antes = tem()
    roda(w, [(.0, -.03), (.0165, -.03), (.0175, -.027), (.0165, -.0235), (.0085, -.02), (.0085, .02), (.0165, .0235), (.0175, .027), (.0165, .03), (0, .03)], 0, -.041, .13, 24)
    for j in range(10):
        roda(li if j % 3 else li2, [(.012, -.021 + j * .0042), (.0147, -.0205 + j * .0042), (.0147, -.0175 + j * .0042), (.012, -.017 + j * .0042)], 0, -.041, .13, 20)
    solta("Carretel", antes, (-.041, 0, .13))
    roda(c, [(0, -.036), (.0035, -.036), (.0035, .036), (.006, .037), (.006, .041), (0, .042)], 0, -.041, .13, 12)
    cano(c, [(-.018, -.037, .13), (-.041, -.037, .13)], [.003, .003], 10)
    # volante de raios atrás
    antes = tem()
    roda(c, [(.0305, -.007), (.0355, -.0065), (.0375, 0), (.0355, .0065), (.0305, .007), (.0285, 0), (.0305, -.007)], -.131, 0, .105, 40)
    roda(ou, [(0, -.011), (.007, -.0105), (.0095, -.006), (.0095, .012), (0, .012)], -.131, 0, .105, 20)
    for j in range(5):
        an = TAU * j / 5
        s_, c_ = math.sin(an), math.cos(an)
        cano(c, spline([(c_ * .008, -.131, .105 + s_ * .008), (c_ * .017 - s_ * .004, -.131, .105 + s_ * .017 + c_ * .004), (c_ * .0305, -.131, .105 + s_ * .0305)], 4), [.0032] * 9, 8)
    ball(w, (.026, -.144, .121), (.0055, .0105, .0055), seg=12)
    solta("Volante", antes, (0, -.131, .105))
    # agulha: cano com camisa furada, presilhas e dedal furadinho na boca
    Z = .105
    t = roda(a, [(.0, .19), (.0165, .19), (.0175, .196), (.0175, .272), (.0155, .277), (.0095, .278), (.0095, .3), (0, .3)], 0, 0, Z, 32)
    cortes = []
    for j in range(6):
        an = TAU * j / 6 + .52
        for q in range(3):
            cortes.append(ball(a, (math.cos(an) * .0185, .212 + q * .021, Z + math.sin(an) * .0185), (.0052, .0075, .0052), seg=10))
    tira(t, cortes)
    roda(ou, [(.0095, .19), (.0115, .19), (.0115, .27), (.0095, .27)], 0, 0, Z, 16)
    roda(ou, [(.0, .296), (.0135, .296), (.0165, .299), (.0165, .303), (.0148, .305), (.0172, .336), (.0185, .338), (.0185, .342), (.0165, .344), (.0105, .344), (.01, .325), (0, .324)], 0, 0, Z, 32)
    for j in range(12):
        for q in range(4):
            an = TAU * (j + .5 * (q % 2)) / 12
            r = .0151 + q * .0006
            ball(k, (math.cos(an) * r, .3095 + q * .0068, Z + math.sin(an) * r), (.0016,) * 3, seg=6)
    # pé-calcador embaixo do cano
    perfil(c, [(.196, .07), (.21, .07), (.213, .082), (.222, .085), (.222, .0885), (.204, .0885), (.2, .08)], -.009, .009, .0015, .003)
    # alavanca de armar: corre na fenda do braço, do lado direito
    caixa(k, (.0015, .085, .008), (.0225, .075, .13), .0004, 1)
    antes = tem()
    caixa(c, (.004, .022, .013), (.0245, .102, .13), .0015, 2)
    cano(c, [(.024, .102, .13), (.04, .102, .131)], [.0038, .0034], 12)
    ball(w, (.045, .102, .1315), (.0085, .0085, .0085), seg=16)
    solta("Ferrolho", antes, (.0225, .102, .13))
    # bobina de munição (Pente): dois discos com janelas e a linha enrolada, com encaixe em cima
    antes = tem()
    by, bz = .096, -.014
    for s in (-1, 1):
        disco(c, (.0215 * s, by, bz), (s, 0, 0), [(.056, -.0015), (.0575, 0), (.0565, .0025), (.052, .003), (.05, .002), (.02, .002), (.018, .004), (0, .0045)], 32)
        for j in range(6):
            an = TAU * j / 6
            disco(k, (.0238 * s, by + math.cos(an) * .035, bz + math.sin(an) * .035), (s, 0, 0), [(.0095, 0), (.0095, .0004), (0, .0005)], 14)
            disco(ou, (.0236 * s, by + math.cos(an) * .035, bz + math.sin(an) * .035), (s, 0, 0), [(.0115, 0), (.0112, .001), (.0095, .0012), (.0095, 0)], 14)
        parafuso(ou, k, .026 * s, by, bz, .008)
    for j in range(8):
        o = lathe(li if j % 3 else li2, [(.04, -.0026), (.0525, -.0022), (.0535, 0), (.0525, .0022), (.04, .0026)], (-.018 + j * .00515, by, bz), (0, 90, 0), steps=26)
    for o in tem():   # bobina menor: sobra lugar para os dedos dos dois lados
        if o not in antes:
            o.data.transform(Matrix.Translation((0, by, bz)) @ Matrix.Scale(.86, 4) @ Matrix.Translation((0, -by, -bz)))
    caixa(a, (.03, .036, .03), (0, by, .034), .003, 2)
    solta("Pente", antes, (0, by, .046))
    # punho de madeira torneada em gomos, guarda-mato e gatilho
    perfil(w, [(.014, .046), (.018, .02), (.014, -.006), (.004, -.022), (.005, -.034), (.012, -.045),
               (.008, -.05), (-.006, -.067), (-.004, -.084), (-.01, -.09), (-.05, -.084), (-.044, -.066), (-.041, -.045), (-.034, -.02), (-.034, .006), (-.046, .03), (-.05, .046)], -.0195, .0195, .004, .012)
    caixa(ou, (.029, .038, .007), (0, -.03, -.086), .003, 2, (-12, 0, 0))
    for s in (-1, 1):
        disco(ou, (.0192 * s, -.0125, -.012), (s, 0, 0), [(.0085, -.001), (.0085, .0012), (.007, .002), (0, .0022)], 20)
        parafuso(ou, k, .0192 * s, -.02, -.05, .0038)
        for j in range(4):
            tube(d, [(.0196 * s, -.03 - j * .0012, .024 - j * .008), (.0202 * s, -.015, .0215 - j * .008), (.0196 * s, .004 - j * .001, .024 - j * .008)], .0009)
    for o in tem():
        if not o.name.startswith("X_"):
            afina(o, .03, .82, ky=.78)
    fita(ou, [(0, .054, .048), (0, .053, .02), (0, .038, .002), (0, .022, .0), (0, .012, .004)], .0036, 1.8)
    gatilho(c, .03, .046)
    # coronha: grade de ferro com volutas, como o pé da máquina, e soleira de madeira
    for s in (0,):
        cano(a, spline([(0, -.1, .06), (0, -.17, .066), (0, -.235, .055), (0, -.282, .04)]), [.0068] * 19, 12)
        cano(a, spline([(0, -.045, .04), (0, -.1, .02), (0, -.18, -.02), (0, -.282, -.045)]), [.0068] * 19, 12)
    tube(ou, spline([(0, -.115, .052), (0, -.15, .035), (0, -.185, .038), (0, -.192, .012), (0, -.17, .006), (0, -.162, .02), (0, -.174, .024)], 6), .0036)
    tube(ou, spline([(0, -.262, .038), (0, -.232, .02), (0, -.214, -.005), (0, -.232, -.022), (0, -.248, -.008), (0, -.238, .002)], 6), .0036)
    perfil(w, [(-.276, .06), (-.29, .064), (-.306, .056), (-.301, .01), (-.303, -.035), (-.31, -.062), (-.294, -.07), (-.276, -.06)], -.0165, .0165, .007, .009)
    caixa(k, (.03, .007, .12), (0, -.3085, -.003), .003, 2, (-2, 0, 0))
    # punho da frente: maçaneta torneada
    lathe(w, [(0, -.062), (.012, -.06), (.0175, -.05), (.0165, -.036), (.0125, -.02), (.0145, -.006), (.018, .004), (.018, .01), (0, .01)], (0, .217, .034), steps=26)
    lathe(ou, [(.013, 0), (.0195, 0), (.0195, .007), (.013, .008)], (0, .217, .038), steps=26)
    # mira: buraco da agulha na frente, entalhe atrás
    perfil(ou, [(-.092, .15), (-.092, .1665), (-.082, .1665), (-.074, .15)], -.012, .012, .0015, .002)
    for s in (-1, 1):
        caixa(ou, (.0062, .006, .01), (.0078 * s, -.087, .1695), .0012, 1)
    o = ring(c, (0, .183, .1695), .0052, .0013, (90, 0, 0))
    cano(c, [(0, .183, .148), (0, .183, .1645)], [.003, .0017], 10)
    cano(c, [(0, .183, .1745), (0, .183, .1835)], [.0015, .0003], 8)
    riscos(p["risco"], [((.0215, -.1, .1535), (.0215, .17, .1525)), ((-.0215, -.1, .1535), (-.0215, .1, .15)), ((.0265, -.11, .053), (.0265, .2, .053)), ((.0225, .1405, .08), (.0225, .1995, .12))])
    vazio("Boca", (0, .346, Z)); vazio("Mao", (0, .217, .0)); vazio("Mira", (0, -.2, .1695)); vazio("Janela", (.026, .06, .13))
    salva("costureira", 11000)


# ---------------------------------------------------------------- Lenhador
def fuzil():
    """Tora de madeira com ferragem de ferraria: guarda-mão é um galho com casca, mira de machadinha, soleira de lâmina, corda no punho."""
    p = paleta()
    a, c, k, l, w, d = p["aco"], p["claro"], p["preto"], p["latao"], p["mad"], p["mad2"]
    casca, miolo, anel = liso("casca", (.34, .21, .12), .95), liso("miolo", (.88, .67, .4), .8), liso("miolo_anel", (.66, .43, .22), .8)
    Z = .088
    # coronha talhada numa peça só, com o punho; faces chanfradas a machado
    perfil(w, [(.02, .06), (.018, .024), (.022, -.012), (.009,-.03), (.012,-.04), (.018,-.049),
               (.01,-.058), (-.002,-.072), (.0,-.091), (-.052,-.089), (-.054,-.067), (-.044, -.035), (-.044, .001), (-.09, .029), (-.17, .012), (-.262, -.052), (-.33, -.076),
               (-.345, .075), (-.27, .09), (-.17, .088), (-.1, .094), (-.06, .07)], -.024, .024, .004, .012)
    for s in (-1, 1):   # marcas do entalhe, um pinheirinho de latão e a conta das toras
        perfil(l, [(-.262, .012), (-.256, .012), (-.256, .003), (-.249, .003), (-.249, .012), (-.232, .012), (-.243, .026), (-.236, .026), (-.246, .04), (-.24, .04), (-.2525, .06), (-.265, .04), (-.259, .04), (-.269, .026), (-.262, .026), (-.273, .012)],
               *sorted((.02 * s, .0248 * s)), .0006, .001)
        for j in range(5):
            y = -.205 + j * .011
            cano(d, [(.0243 * s, y, .03), (.0246 * s, y + .003, .055)] if j < 4 else [(.0246 * s, -.212, .034), (.025 * s, -.164, .053)], [.0014, .0009], 6)
        for j in range(6):   # quadriculado do punho
            cano(d, [(.0238 * s, -.038, .004 - j * .011), (.0243 * s, -.004, -.006 - j * .011)], [.001, .001], 5)
        for y, z, r in ((-.108, .06, .0055), (-.02, .048, .0045), (-.31, .05, .0045), (-.31, -.04, .0045)):
            parafuso(l, k, .024 * s, y, z, r)
    for o in tem():
        afina(o, .025, .69, ky=.76)
    # soleira: lâmina de machado
    perfil(a, [(-.326, .087), (-.35, .087), (-.362, .1), (-.367, .06), (-.367, -.05), (-.36, -.092), (-.345, -.083), (-.322, -.083), (-.334, 0)], -.0265, .0265, .004, .006)
    perfil(c, [(-.362, .099), (-.3725, .06), (-.3725, -.05), (-.36, -.091), (-.3645, -.05), (-.3645, .06)], -.0215, .0215, .003, .002)
    # corda no pescoço da coronha
    enrola(p["corda"], -.142, -.102, .053, .059, .026, .036, 5, .0042)
    # caixa de ferro com tampa, rebites e janela
    perfil(a, [(-.095, .054), (.14, .054), (.146, .062), (.146, .112), (.136, .121), (-.05, .121), (-.085, .113), (-.098, .092)], -.0232, .0232, .005, .008)
    perfil(c, [(-.07, .117), (.13, .117), (.136, .122), (.13, .129), (-.05, .129), (-.074, .123)], -.0125, .0125, .003, .004)
    for j in range(9):
        caixa(k, (.018, .004, .0018), (0, -.03 + j * .017, .1288), .0006, 1)
    for s in (-1, 1):
        for y, z in ((-.075, .072), (-.075, .1), (.128, .072), (.128, .104), (.03, .065)):
            ball(c, (.0232 * s, y, z), (.0022, .0044, .0044), seg=10)
    caixa(k, (.0014, .07, .02), (.023, .045, .099), .0005, 1)
    antes = tem()
    caixa(c, (.004, .046, .015), (.0238, .055, .099), .0015, 2)
    cano(c, spline([(.024, .07, .099), (.036, .07, .099), (.044, .066, .104)], 4), [.0048] * 8 + [.0044], 12)
    ball(w, (.05, .063, .108), (.01, .01, .01), seg=16)
    solta("Ferrolho", antes, (.0238, .055, .099))
    # guarda-mão: galho com casca, nó cortado e os anéis do tronco na ponta
    linhas, N = [], 15
    bm = bmesh.new()
    for i in range(N):
        t, y = i / (N - 1), .14 + .215 * i / (N - 1)
        r = .031 - .002 * t + .0022 * math.sin(t * 9)
        linhas.append([bm.verts.new((math.cos(q) * r * (1 + .05 * math.sin(q * 7 + i * .55) + .035 * math.sin(q * 11 - i * .9)), y, .08 + math.sin(q) * r * .95 * (1 + .05 * math.sin(q * 7 + i * .55)))) for q in [TAU * j / 30 for j in range(30)]])
    for u, v in zip(linhas, linhas[1:]):
        for j in range(30):
            bm.faces.new((u[j], u[(j + 1) % 30], v[(j + 1) % 30], v[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    link("p", bm, casca)
    roda(miolo, [(.027, .35), (.028, .357), (.0265, .36), (0, .361)], 0, 0, .08, 30)
    for r in (.0235, .019, .0145):
        roda(anel, [(r, .3595), (r, .3618), (r - .0018, .3618), (r - .0018, .3595)], 0, 0, .08, 26)
    disco(miolo, (-.0285, .27, .091), (-1, .15, .35), [(.0125, -.004), (.012, .0025), (.009, .0032), (0, .0035)], 18)
    disco(anel, (-.0313, .27, .0922), (-1, .15, .35), [(.0065, 0), (.0062, .0007), (.0045, .0008), (0, .0005)], 14)
    for y in (.165, .33):   # cintas de ferro com parafuso
        roda(a, [(.0305, y - .009), (.0345, y - .0085), (.0345, y + .0085), (.0305, y + .009)], 0, 0, .08, 32)
        for s in (-1, 1):
            parafuso(c, k, .0339 * s, y, .08, .0052)
    verde = liso("folha", (.35, .6, .16), .6)   # brotinho teimoso
    cano(casca, spline([(-.022, .222, .104), (-.028, .226, .116), (-.027, .236, .124)], 4), [.002] * 9, 6)
    for q, s in ((20, 1), (-65, .8)):
        ball(verde, (-.028, .24 + (.006 if s == 1 else -.008), .127), (.0014, .0095 * s, .005 * s), rot=(q, 12, 0), seg=10)
    # cano, tomada de gás e quebra-chama em garras
    roda(a, [(0, .14), (.0125, .14), (.0125, .36), (.0118, .45), (0, .45)], 0, 0, Z, 24)
    roda(c, [(0, .36), (.0065, .36), (.0065, .42), (0, .422)], 0, 0, Z + .021, 14)
    caixa(a, (.022, .026, .044), (0, .418, Z + .01), .004, 2)
    t = roda(a, [(.012, .445), (.0165, .447), (.0175, .455), (.0165, .505), (.0185, .511), (.0185, .517), (.0105, .518), (.0095, .48), (0, .478)], 0, 0, Z, 32)
    tira(t, [caixa(a, (.05, .009, .009), (0, .467 + j * .016, Z + .001), 0) for j in range(3)])
    # mira: machadinha na frente, chapa com entalhe atrás
    cano(w, [(0, .418, Z + .028), (0, .418, .1435)], [.0036, .0028], 10)
    perfil(c, [(.411, .1345), (.425, .1345), (.433, .1295), (.4365, .138), (.433, .147), (.425, .143), (.411, .143)], -.0024, .0024, .0009, .001)
    caixa(a, (.026, .018, .005), (0, -.045, .1305), .0015, 1)
    for s in (-1, 1):
        caixa(a, (.0092, .005, .017), (.0088 * s, -.047, .1375), .0015, 2)
    # pente curvo com nervuras
    antes = tem()
    def arco(y0, y1, z0, z1, kx=0):
        fr, tr = [], []
        for j in range(8):
            q = j / 7
            z = z0 + (z1 - z0) * q
            f = .034 * q * q
            fr.append((y1 + f, z)); tr.append((y0 + f, z + .012 * q))
        return fr + tr[::-1]
    perfil(a, arco(.05, .104, .07, -.098), -.0155, .0155, .004, .003)
    for s in (-1, 1):
        for q in (.013, .027, .041):
            pts = [(.0157 * s, .05 + q + .034 * t_ * t_, .04 - .125 * t_ + (1 - q / .054) * .008) for t_ in [j / 8 for j in range(1, 9)]]
            cano(c if q == .027 else a, pts, [.0021] * 8, 6)
    caixa(c, (.036, .062, .01), (0, .111, -.0965), .003, 2, (-13, 0, 0))
    solta("Pente", antes, (0, .077, .056))
    perfil(a, [(.043, .058), (.111, .058), (.111, .04), (.043, .04)], -.0205, .0205, .003, .004)
    fita(a, [(0, .047, .05), (0, .046, .022), (0, .034, .006), (0, .02, .004), (0, .008, .012)], .0038, 1.8)
    gatilho(l, .03, .05)
    for y, z in ((-.24, -.056), (.33, .036)):   # argolas da correia
        ring(c, (0, y, z), .0105, .0022, (0, 90, 0))
    riscos(p["risco"], [((.0228, -.07, .1195), (.0228, .135, .1195)), ((-.0228, -.07, .1195), (-.0228, .135, .1195)), ((.0228, -.09, .056), (.0228, .04, .056)), ((.0262, -.335, .086), (.0262, -.36, .098)), ((.0262, -.365, .05), (.0262, -.365, -.05))], .0007)
    vazio("Boca", (0, .521, Z)); vazio("Mao", (0, .25, .049)); vazio("Mira", (0, -.2, .1405)); vazio("Janela", (.027, .045, .1))
    salva("fuzil")


# ---------------------------------------------------------------- Torradeira
def fatia(m, casca, x, y0, y1, larg=.082, esp=.0125, z=.118):
    """Fatia de pão de forma de pé dentro da fenda: miolo claro, casca em volta e as duas orelhas em cima (para +Y)."""
    h, w = y1 - y0, larg / 2
    pts = [(-w * .86, 0), (w * .86, 0), (w * .9, h * .62), (w * 1.02, h * .74), (w * 1.0, h * .9), (w * .72, h), (w * .2, h * .95), (-w * .2, h * .95), (-w * .72, h), (-w * 1.0, h * .9), (-w * 1.02, h * .74), (-w * .9, h * .62)]
    a = [(y0 + v, z + u) for u, v in pts]
    perfil(casca, a, x - esp / 2, x + esp / 2, .0025, .006)
    c = (y0 + h * .5, z)
    perfil(m, [(c[0] + (p - c[0]) * .86, c[1] + (q - c[1]) * .86) for p, q in a], x - esp / 2 - .0012, x + esp / 2 + .0012, .001, .005)


def torradeira():
    """Torradeira dos anos 50 virada para a frente: esmalte turquesa, miolo cromado, duas fendas acesas, alavanca, botão de tostar e o fio com a tomada."""
    p = paleta()
    a, c, k, l, w = p["aco"], p["claro"], p["preto"], p["latao"], p["mad"]
    tur, tur2 = liso("esmalte", (.1, .55, .55), .28), liso("esmalte_escuro", (.05, .33, .35), .35)
    brasa, pao, casca = liso("brasa", (1, .35, .06), .5), liso("pao", (.93, .68, .34), .85), liso("casca_pao", (.52, .27, .1), .85)
    perfil(w, [(.03, .07), (.02, .03), (.022, -.009), (.013, -.021), (.009, -.033), (.014, -.042),
               (.018, -.05), (.013, -.056), (-.001, -.069), (-.003, -.079), (.0, -.09),
               (-.005, -.097), (-.053, -.092), (-.058, -.081), (-.056, -.057), (-.044, -.035), (-.052, -.006), (-.058, .025), (-.045, .075)], -.024, .024, .006, .012)
    for s in (-1, 1):
        for j in range(6):
            cano(p["mad2"], [(.0238 * s, -.038, .004 - j * .011), (.0243 * s, -.004, -.006 - j * .011)], [.001, .001], 5)
        parafuso(l, k, .024 * s, -.03, .035, .0055)
    for o in tem():
        afina(o, .025, .69, ky=.76)
    # corpo: fundo arredondado como pão, miolo cromado entre duas cascas de esmalte
    def lado(g):
        return [(.03 - g, .058 - g), (.215 + g, .058 - g), (.226 + g, .075), (.226 + g, .165), (.212 + g, .18 + g), (.06, .18 + g), (.012 - g, .165), (-.004 - g, .12), (.004 - g, .08)]
    chapa_ = perfil(c, lado(0), -.05, .05, .004, .02)
    tira(chapa_, [caixa(k, (.0205, .17, .098), (.024 * s, .16, .118), 0) for s in (-1, 1)])
    for s in (-1, 1):
        perfil(tur, lado(.003), *sorted((.0485 * s, .068 * s)), .011, .022)
        perfil(tur2, [(.045, .1), (.19, .1), (.2, .118), (.19, .136), (.045, .136), (.035, .118)], *sorted((.0665 * s, .0692 * s)), .001, .008)
        for j in range(3):   # frisos cromados
            caixa(c, (.0022, .13 - j * .012, .0032), (.0688 * s, .118, .153 + j * .0075), .001, 2)
        for q in (-.0085, .0085):   # resistências acesas dentro da fenda
            for j in range(4):
                cano(brasa, [(.024 * s + q, .2, .083 + j * .023), (.024 * s + q, .1, .083 + j * .023)], [.0011, .0011], 5)
        for y in (.05, .19):   # pezinhos
            roda(k, [(0, y - .008), (.009, y - .008), (.009, y + .008), (0, y + .008)], 0, .045 * s, .056, 14)
    # moldura cromada das fendas
    for s in (-1, 1):
        for q in (-1, 1):
            caixa(a, (.0026, .006, .104), (.024 * s + .0116 * q, .227, .118), .001, 1)
        for z in (.068, .168):
            caixa(a, (.026, .006, .0026), (.024 * s, .227, z), .001, 1)
    # telha de madeira por baixo, para a mão da frente
    perfil(w, [(.08, .056), (.2, .056), (.205, .046), (.195, .032), (.085, .032), (.075, .046)], -.027, .027, .009, .008)
    for y in (.1, .18):
        parafuso(l, k, .0275, y, .044, .004); parafuso(l, k, -.0275, y, .044, .004)
    # alavanca (esquerda) com trilho
    caixa(k, (.002, .125, .007), (-.0698, .118, .118), .001, 1)
    antes = tem()
    caixa(c, (.016, .012, .006), (-.078, .165, .118), .002, 2)
    ball(k, (-.09, .165, .118), (.0125, .0105, .0085), seg=18)
    solta("Ferrolho", antes, (-.0698, .165, .118))
    # botão de tostar (direita) com marquinha
    disco(k, (.0692, .118, .118), (1, 0, 0), [(.0165, 0), (.0165, .004), (.013, .012), (.011, .0135), (0, .0135)], 26)
    caixa(l, (.0015, .003, .011), (.0828, .118, .124), .0005, 1)
    for j in range(5):
        q = math.radians(-60 + j * 30)
        ball(l if j < 3 else brasa, (.0692, .118 + math.sin(q) * .0215, .118 + math.cos(q) * .0215), (.0012, .0018, .0018), seg=8)
    # mira: argola na frente, entalhe atrás
    ring(l, (0, .19, .194), .0085, .0018, (90, 0, 0))
    ball(brasa, (0, .19, .194), (.002, .002, .002), seg=8)
    caixa(a, (.006, .008, .01), (0, .19, .183), .0015, 1)
    for s in (-1, 1):
        caixa(a, (.007, .006, .018), (.0085 * s, .075, .186), .0015, 2)
    # torradas, cada uma na sua fenda
    for j, s in enumerate((-1, 1)):
        antes = tem()
        fatia(pao, casca, .024 * s, .145, .253)
        solta("Cart%d" % j, antes, (.024 * s, .128, .118))
    gatilho(l, .03, .05)
    fita(a, [(0, .05, .05), (0, .046, .022), (0, .034, .006), (0, .02, .004), (0, .008, .012)], .0038, 1.8)
    # fio pendurado com a tomada
    cano(k, spline([(0, -.055, .06), (.004, -.09, .05), (.012, -.115, .0), (.008, -.1, -.06), (.0, -.088, -.1)], 8), [.0036] * 33, 8)
    roda(k, [(0, -.004), (.006, -.004), (.0105, .006), (.0105, .02), (0, .02)], 0, 0, 0, 16).data.transform(Matrix.Translation((0, -.088, -.1)) @ Matrix.Rotation(-math.pi / 2, 4, "X"))
    for s in (-1, 1):
        cano(l, [(.005 * s, -.088, -.119), (.005 * s, -.088, -.134)], [.0018, .0016], 8)
    vazio("Boca", (0, .235, .118)); vazio("Mao", (0, .14, .036)); vazio("Mira", (0, -.12, .194)); vazio("Janela", (.03, .23, .118))
    salva("torradeira")


# ---------------------------------------------------------------- Olheiro
def olheiro():
    """Rifle comprido de caçador de sinos: cano oitavado, luneta de latão de três gomos, ferrolho de bola e chapa com olhos de coruja."""
    p = paleta()
    a, c, k, l, d = p["aco"], p["claro"], p["preto"], p["latao"], p["mad2"]
    w = liso("madeira", (.42, .15, .06), .45)
    mf = liso("marfim", (.95, .9, .78), .4)
    Z = .082
    perfil(w, [(.024, .052), (.016, .02), (.013, -.016), (.0,-.033), (-.003,-.044), (.006,-.057),
               (.003,-.062), (-.012,-.08), (-.01,-.102), (-.057,-.098), (-.056,-.074), (-.044, -.028), (-.045, .008), (-.085, .027), (-.14, .016), (-.2, -.04), (-.3, -.062), (-.36, -.07),
               (-.368, .068), (-.29, .094), (-.2, .102), (-.165, .092), (-.12, .066), (-.075, .058), (-.04, .064)], -.0225, .0225, .005, .012)
    perfil(w, [(-.03, .078), (-.03, .034), (.05, .03), (.16, .034), (.3, .046), (.42, .056), (.444, .066), (.44, .08), (.4, .086), (.1, .086)], -.0215, .0215, .0095, .01)
    perfil(mf, [(.428, .055), (.452, .062), (.458, .072), (.45, .084), (.43, .086)], -.018, .018, .006, .004)   # ponteira
    for s in (-1, 1):   # chapa de coruja: olhos, bico e sobrancelhas; filete na madeira
        x = .0226 * s
        perfil(l, [(-.285, .03), (-.268, .05), (-.245, .043), (-.222, .05), (-.205, .03), (-.21, .004), (-.23, -.014), (-.245, -.02), (-.26, -.014), (-.28, .004)], *sorted((.02 * s, .0238 * s)), .001, .008)
        for y in (-.262, -.228):
            disco(mf, (.0236 * s, y, .02), (s, 0, 0), [(.0125, 0), (.012, .0014), (0, .0018)], 22)
            disco(k, (.025 * s, y + .001, .02), (s, 0, 0), [(.0068, 0), (.0064, .0009), (0, .0014)], 18)
            ball(mf, (.0262 * s, y + .0035, .0232), (.0008, .0019, .0019), seg=8)
        perfil(a, [(-.249, .013), (-.241, .013), (-.245, .001)], *sorted((.022 * s, .0258 * s)), .001, .001)
        tube(l, spline([(x * .96, .02, .046), (x * .97, .12, .046), (x * .96, .25, .056), (x * .93, .38, .066)], 5), .0011)
        for j in range(6):
            cano(d, [(.0222 * s, -.038, .008 - j * .0095), (.0226 * s, -.006, -.001 - j * .0095)], [.001, .001], 5)
        parafuso(l, k, .0215 * s, .06, .056, .0046)
        parafuso(l, k, .0215 * s, -.02, .056, .0042)
    for o in tem():
        afina(o, .024, .72, ky=.77)
    caixa(k, (.044, .016, .142), (0, -.3705, 0), .006, 3, (-3, 0, 0))
    caixa(l, (.046, .005, .142), (0, -.3605, 0), .0015, 1, (-3, 0, 0))
    # apoio do rosto: couro amarrado com cadarço
    cr = p["couro"]
    o = roda(cr, [(.024, -.275), (.0275, -.272), (.0285, -.24), (.0275, -.19), (.024, -.186)], 0, 0, .0, 28)
    for v in o.data.vertices:
        v.co.z = .078 + v.co.z * 1.15
    o.data.update()
    for j in range(4):
        for s in (-1, 1):
            cano(p["corda"], [(.0285 * s, -.262 + j * .018, .066), (.0292 * s, -.252 + j * .018, .079)], [.0016, .0016], 6)
    # ação e ferrolho
    perfil(a, [(-.075, .058), (.11, .058), (.118, .07), (.114, .1), (.1, .106), (-.05, .106), (-.078, .092)], -.0205, .0205, .006, .008)
    caixa(k, (.002, .062, .02), (.0202, .04, .092), .0005, 1)
    antes = tem()
    roda(c, [(0, -.1), (.0085, -.0995), (.011, -.094), (.011, -.05), (.0095, -.047), (.0095, .07), (0, .072)], 0, 0, Z + .008, 22)
    roda(l, [(0, -.114), (.006, -.113), (.0082, -.106), (.0075, -.099), (0, -.098)], 0, 0, Z + .008, 18)
    cano(c, spline([(.008, -.058, .092), (.024, -.06, .094), (.037, -.064, .084), (.046, -.068, .066)], 6), [.0056 - .0001 * j for j in range(19)], 12)
    ball(c, (.049, -.07, .057), (.0112,) * 3, seg=20)
    solta("Ferrolho", antes, (0, 0, Z + .008))
    riscos(p["risco"], [((.02, -.05, .1055), (.02, .1, .1055)), ((-.02, -.05, .1055), (-.02, .1, .1055)), ((.0205, -.06, .06), (.0205, .1, .06))])
    # cano oitavado com anéis de latão e boca em sino
    t = roda(a, [(0, .1), (.0185, .1), (.0175, .14), (.0138, .3), (.0128, .66), (0, .66)], 0, 0, Z + .008, 8)
    for q in t.data.polygons:
        q.use_smooth = False
    for y, r in ((.125, .0195), (.31, .0158), (.47, .0152), (.635, .0148)):
        roda(l, [(r - .004, y - .006), (r, y - .005), (r + .0008, y), (r, y + .005), (r - .004, y + .006)], 0, 0, Z + .008, 28)
    roda(l, [(.012, .655), (.0155, .658), (.0158, .672), (.0145, .69), (.0165, .71), (.0215, .728), (.0225, .733), (.021, .736), (.013, .728), (.009, .7), (0, .698)], 0, 0, Z + .008, 32)
    cano(c, [(0, .62, Z + .02), (0, .62, Z + .032)], [.0034, .0012], 10)
    # luneta: tubo de couro com três gomos de latão, torres e presilhas
    S = .152
    roda(l, [(.0125, -.125), (.0205, -.127), (.0225, -.122), (.0225, -.1), (.0205, -.096), (.0165, -.09), (.0165, -.05), (.0185, -.046), (.0185, -.036), (.0165, -.034), (.0165, .0), (.012, .0), (.012, -.12)], 0, 0, S, 36)
    roda(cr, [(.0165, .0), (.0188, .001), (.0188, .078), (.0165, .079)], 0, 0, S, 32)
    roda(l, [(.0165, .076), (.0205, .077), (.0205, .088), (.0185, .09), (.0185, .125), (.021, .13), (.0255, .15), (.0255, .19), (.0278, .193), (.0278, .203), (.0245, .204), (.0235, .19), (.0165, .13), (.0165, .076)], 0, 0, S, 40)
    for y in (-.112, -.108, .197):
        ring(k, (0, y, S), .0228 if y < 0 else .0281, .0009, (90, 0, 0))
    lathe(l, [(0, 0), (.0105, 0), (.0105, .004), (.0092, .005), (.0092, .012), (.0078, .0135), (0, .014)], (0, .038, S + .0178), steps=22)
    lathe(l, [(0, 0), (.0105, 0), (.0105, .004), (.0092, .005), (.0092, .012), (.0078, .0135), (0, .014)], (.0178, .038, S), (0, 90, 0), steps=22)
    for y in (-.02, .102):
        roda(a, [(.0165, y - .008), (.0222, y - .008), (.0222, y + .008), (.0165, y + .008)], 0, 0, S, 28)
        caixa(a, (.018, .016, .036), (0, y, .121), .003, 2)
        for s in (-1, 1):
            parafuso(l, k, .009 * s, y, .12, .0042)
            caixa(a, (.007, .014, .012), (.0235 * s, y, S), .002, 1)
    vi = metal("vidro", (.3, .55, .75), .06)
    antes = tem()
    disco(vi, (0, -.1215, S), (0, -1, 0), [(.0128, 0), (.0095, .0012), (0, .0018)], 28)
    solta("Lente", antes, (0, -.1215, S))
    antes = tem()
    disco(vi, (0, .194, S), (0, 1, 0), [(.0242, 0), (.018, .0025), (0, .0042)], 32)
    solta("LenteFrente", antes, (0, .194, S))
    # pente, guarda-mato, gatilho, argolas
    antes = tem()
    perfil(l, [(.052, .05), (.052, .004), (.06, -.002), (.104, .008), (.108, .05)], -.014, .014, .003, .004)
    for s in (-1, 1):
        tube(a, [(.0143 * s, .062, .012), (.0143 * s, .062, .03), (.0143 * s, .097, .034), (.0143 * s, .097, .018), (.0143 * s, .062, .012)], .0009)
    solta("Pente", antes, (0, .08, .04))
    fita(l, [(0, .05, .036), (0, .046, .014), (0, .034, .002), (0, .018, .0), (0, .006, .008)], .0036, 1.8)
    gatilho(a, .029, .042, .0048)
    for y, z in ((-.27, -.066), (.33, .042)):
        ring(c, (0, y, z), .0095, .002, (0, 90, 0))
    vazio("Boca", (0, .74, Z + .008)); vazio("Mao", (0, .25, .03)); vazio("Mira", (0, -.175, S)); vazio("Janela", (.025, .045, .095))
    salva("olheiro")


# ---------------------------------------------------------------- frigideira, abacaxi, cápsula e caixa
def frigideira():
    """Ferro fundido: fundo gasto, dois bicos, cabo com nervura, couro no punho e argola. A panela fica para +Y e abre para cima."""
    p = paleta()
    f, f2, c, l = metal("ferro", (.11, .115, .13), .55), metal("ferro_claro", (.3, .31, .34), .42), p["claro"], p["latao"]
    C = (0, .285, -.004)
    N = 64
    def bico(v):
        an = math.atan2(v.y, v.x)
        r = math.hypot(v.x, v.y)
        if r > .1 and v.z > .02:
            for q in (0, math.pi):
                dif = abs(math.atan2(math.sin(an - q), math.cos(an - q)))
                if dif < .22:
                    v = v + Vector((math.cos(an), math.sin(an), -.25)) * .013 * (math.cos(dif / .22 * math.pi) * .5 + .5)
        return v
    lathe(f, [(0, -.004), (.05, -.004), (.052, -.002), (.092, -.002), (.103, .001), (.112, .01), (.126, .043), (.13, .046), (.1295, .05), (.125, .0505), (.1205, .047), (.107, .012), (.099, .0065), (0, .006)], C, warp=bico, steps=N)
    lathe(f2, [(.0, .0066), (.084, .0068), (.09, .0064)], C, steps=48)   # fundo gasto de tanto bater
    for r in (.078, .06):
        lathe(f, [(r, -.0025), (r + .002, -.0052), (r + .004, -.0025)], C, steps=48)
    random.seed(4)
    for j in range(16):   # mossas e lascas
        an, r = random.uniform(0, TAU), random.uniform(.02, .078)
        ball(f, (C[0] + math.cos(an) * r, C[1] + math.sin(an) * r, C[2] + .0066), (random.uniform(.003, .008), random.uniform(.002, .005), .0006), rot=(0, 0, random.uniform(0, 180)), seg=8)
    for j in range(11):
        an = random.uniform(0, TAU)
        ball(c, (C[0] + math.cos(an) * .1278, C[1] + math.sin(an) * .1278, C[2] + .0497), (.0012, random.uniform(.003, .007), .001), rot=(0, 0, math.degrees(an)), seg=6)
    est = [(math.sin(TAU * j / 10) * (.03 if j % 2 == 0 else .013), math.cos(TAU * j / 10) * (.03 if j % 2 == 0 else .013)) for j in range(10)]
    bm = bmesh.new()   # estrela do ferreiro no fundo
    cc = bm.verts.new((C[0], C[1], C[2] - .0085))
    vs = [bm.verts.new((C[0] + x, C[1] + y, C[2] - .0036)) for x, y in est]
    for j in range(10):
        bm.faces.new((vs[j], cc, vs[(j + 1) % 10]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    link("p", bm, f2, False)
    # cabo
    pts = spline([(0, .172, .028), (0, .13, .03), (0, .08, .018), (0, .02, .003), (0, -.05, .0), (0, -.092, .003)], 6)
    o = cano(f, pts, [.0108 - .003 * math.sin(min(1, i / 14) * math.pi) + (.002 if i > 20 else 0) for i in range(len(pts))], 20)
    for v in o.data.vertices:
        v.co.x *= 1.3
    caixa(f, (.052, .02, .022), (0, .164, .028), .007, 3, (8, 0, 0))
    for s in (-1, 0, 1):
        ball(c, (.016 * s, .1535, .0385), (.0052, .0052, .0032), seg=12)
    enrola(p["couro"], -.068, .055, .0, .0105, .0142, .0112, 15, .0042)
    for y, z in ((-.074, .001), (.062, .0125)):
        roda(l, [(.009, y - .004), (.0142, y - .004), (.0142, y + .004), (.009, y + .004)], 0, 0, z, 20).data.transform(Matrix.Diagonal((1.35, 1, 1, 1)))
    ring(c, (0, -.108, .003), .0155, .0032, (0, 0, 0))
    ring(f, (0, -.093, .003), .0075, .004, (0, 90, 0))
    vazio("Boca", (0, .29, .02)); vazio("Mao", (0, -.07, .002)); vazio("Mira", (0, -.2, .12)); vazio("Janela", (0, .285, .02))
    salva("frigideira")


def abacaxi():
    """Abacaxi com gomos em espiral, coroa de folhas, espoleta de latão, alavanca e pino de argola. Origem no meio da fruta."""
    random.seed(8)
    p = paleta()
    f, g, h, l, c = liso("casca_doce", (.93, .6, .13), .5), liso("fundo", (.55, .3, .07), .8), liso("espinho", (.45, .5, .13), .6), p["latao"], p["claro"]
    v1, v2 = liso("folha", (.2, .5, .16), .55), liso("folha_clara", (.42, .68, .22), .55)
    R, H = .044, .057
    ball(g, (0, 0, 0), (R * .95, R * .95, H * .97), seg=28)
    n = 84
    bm, bs = bmesh.new(), bmesh.new()
    for j in range(n):   # cada gomo é uma almofadinha em losango com espinho
        zc = 1 - (j + .5) / n * 2
        if abs(zc) > .97:
            continue
        an = j * 2.399963
        r = math.sqrt(1 - zc * zc)
        q = Vector((math.cos(an) * r, math.sin(an) * r, zc))
        pos = Vector((q.x * R, q.y * R, q.z * H))
        nor = Vector((q.x / R, q.y / R, q.z / H)).normalized()
        up = (Vector((0, 0, 1)) - nor * nor.z).normalized()
        lado = up.cross(nor)
        t = .0086
        def pt(x, y, a):
            return pos + lado * x * t + up * y * t * 1.08 + nor * a
        base = [bm.verts.new(pt(x, y, -.002)) for x, y in ((1, 0), (.55, .55), (0, 1), (-.55, .55), (-1, 0), (-.55, -.55), (0, -1), (.55, -.55))]
        topo = [bm.verts.new(pt(x * .72, y * .72, .0032)) for x, y in ((1, 0), (.55, .55), (0, 1), (-.55, .55), (-1, 0), (-.55, -.55), (0, -1), (.55, -.55))]
        cen = bm.verts.new(pt(0, 0, .0045))
        for i in range(8):
            u = (i + 1) % 8
            bm.faces.new((base[i], base[u], topo[u], topo[i]))
            bm.faces.new((topo[i], topo[u], cen))
        e = [bs.verts.new(pt(x, y, .0036)) for x, y in ((.24, -.05), (0, .3), (-.24, -.05), (0, -.22))]
        ap = bs.verts.new(pt(0, .42, .0098))
        for i in range(4):
            bs.faces.new((e[i], e[(i + 1) % 4], ap))
    for b, m in ((bm, f), (bs, h)):
        bmesh.ops.recalc_face_normals(b, faces=b.faces[:])
        link("p", b, m)
    # gargalo de latão com rosca
    lathe(l, [(0, .05), (.021, .05), (.022, .054), (.0205, .057), (.0205, .059), (.022, .061), (.0205, .0635), (.017, .066), (.0135, .067), (.0135, .083), (.0115, .0865), (0, .087)], steps=30)
    ball(c, (0, 0, .087), (.007, .007, .0035), seg=12)
    # coroa: três voltas de folhas curvas
    for volta, (nf, comp, ab, r0, z0) in enumerate(((9, .05, 1.0, .0165, .06), (8, .058, .62, .0145, .066), (6, .055, .28, .0115, .074))):
        for j in range(nf):
            an = TAU * (j + volta * .5) / nf
            if volta < 2 and abs(math.atan2(math.sin(an - 0), math.cos(an - 0))) < .32:
                continue   # lugar da alavanca
            d, s = Vector((math.cos(an), math.sin(an), 0)), Vector((-math.sin(an), math.cos(an), 0))
            bm = bmesh.new()
            ant = None
            for i in range(6):
                t = i / 5
                pos = d * (r0 + comp * ab * (t + .35 * t * t)) + Vector((0, 0, z0 + comp * (1.15 - ab * .35) * t - comp * .55 * ab * t * t * t))
                w = .0088 * (1 - t) ** .6 * (1 if i else .75)
                lin = [bm.verts.new(pos + s * w - d * .0), bm.verts.new(pos - Vector((0, 0, .003 * (1 - t))) + d * .0028 * (1 - t)), bm.verts.new(pos - s * w), bm.verts.new(pos - d * .0016 + Vector((0, 0, .0012)))] if i < 5 else [bm.verts.new(pos)] * 4
                if ant:
                    for u in range(4):
                        q = [ant[u], ant[(u + 1) % 4], lin[(u + 1) % 4], lin[u]]
                        bm.faces.new(list(dict.fromkeys(q)))
                ant = lin
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
            link("p", bm, (v1, v2)[(j + volta) % 2])
    # alavanca: sai do gargalo, abraça a fruta do lado direito
    antes = tem()
    al = perfil(c, [(.004, .08), (.02, .0815), (.034, .076), (.046, .06), (.0545, .035), (.0585, .005), (.0575, -.022), (.0535, -.036), (.049, -.0345), (.0525, -.02), (.0535, .005), (.0498, .033), (.0425, .056), (.032, .07), (.019, .0755), (.004, .074)], -.0085, .0085, .0012, .004)
    al.data.transform(Matrix.Rotation(-math.pi / 2, 4, "Z"))
    cano(c, [(.0045, -.0105, .077), (.0045, .0105, .077)], [.003, .003], 12)
    solta("Alavanca", antes, (.0045, 0, .077))
    antes = tem()
    cano(p["aco"], [(-.004, -.02, .079), (-.004, .019, .079)], [.0017, .0017], 8)
    ring(p["aco"], (-.004, -.0325, .076), .013, .0018, (0, 90, 0))
    ball(p["aco"], (-.004, .02, .079), (.0027,) * 3, seg=8)
    solta("Pino", antes, (-.004, 0, .079))
    vazio("Boca", (0, 0, .09)); vazio("Mao", (-.045, 0, 0))
    salva("abacaxi")


def capsula():
    p = paleta()
    roda(p["latao"], [(0, -.0205), (.0025, -.0205), (.003, -.0198), (.0062, -.0205), (.0068, -.0195), (.0068, -.0178), (.0056, -.0168), (.0056, -.0155), (.0066, -.0145), (.0064, .01), (.0052, .0145), (.0052, .0205), (.0044, .0205), (.0042, .0), (0, -.002)], 0, 0, 0, 16)
    salva("capsula")


def caixa_municao():
    """Caixote de munição aberto: tábuas, cantoneiras, alças de corda, balas em pé e dois abacaxis. Base no chão, 62 x 42 cm."""
    random.seed(2)
    p = paleta()
    w, d, l, a, c = liso("madeira_oliva", (.36, .37, .16), .8), p["mad2"], p["latao"], p["aco"], p["claro"]
    cru = liso("madeira_crua", (.72, .5, .28), .85)
    L, P, A = .62, .42, .3
    for s in (-1, 1):
        for j in range(3):
            caixa(w, (L - random.uniform(0, .006), .022, .092), (0, s * (P / 2 - .011), .062 + j * .097), .004, 1, (random.uniform(-.6, .6), 0, random.uniform(-.3, .3)))
            caixa(w, (.022, P - .044, .092), (s * (L / 2 - .011), 0, .062 + j * .097), .004, 1)
        for t in (-1, 1):
            caixa(d, (.05, .016, A + .012), (s * .2, t * (P / 2 + .008), .165), .004, 1)
            for z in (.06, .16, .26):
                parafuso_y(a, (s * .2, t * (P / 2 + .016), z), t)
            for z in (.045, .285):   # cantoneiras
                caixa(a, (.075, .006, .05), (s * (L / 2 - .034), t * (P / 2 + .003), z), .002, 1)
                caixa(a, (.006, .07, .05), (s * (L / 2 + .003), t * (P / 2 - .032), z), .002, 1)
                parafuso_y(c, (s * (L / 2 - .045), t * (P / 2 + .006), z), t, .007)
        cano(p["corda"], spline([(s * (L / 2), -.09, .22), (s * (L / 2 + .035), -.075, .2), (s * (L / 2 + .045), 0, .175), (s * (L / 2 + .035), .075, .2), (s * (L / 2), .09, .22)], 6), [.0115] * 25, 7)
        for y in (-.09, .09):
            ball(p["corda"], (s * (L / 2 + .008), y, .222), (.014, .019, .019), seg=10)
    caixa(d, (L - .03, P - .03, .02), (0, 0, .012), .003, 1)
    # tampa caída atrás, encostada
    for j in range(4):
        caixa(w, (L, .1, .02), (0, .245 + j * .034, .058 + j * .094), .004, 1, (70, 0, random.uniform(-.4, .4)))
    for s in (-1, 1):
        caixa(d, (.05, .4, .014), (s * .2, .316, .194), .004, 1, (70, 0, 0))
    # símbolo na frente: alvo pintado e uma bala
    for r, m in ((.075, liso("tinta", (.94, .88, .7), .8)), (.058, liso("tinta_vermelha", (.8, .16, .1), .8)), (.038, liso("tinta", (.94, .88, .7), .8)), (.018, liso("tinta_vermelha", (.8, .16, .1), .8))):
        disco(m, (0, -P / 2 - .0012 - (.075 - r) * .02, .16), (0, -1, 0), [(r, -.003), (r, .0006), (0, .0007)], 32)
    # palha, balas em pé numa bandeja e abacaxis
    caixa(cru, (L - .05, P - .05, .012), (0, 0, .2), .002, 1)
    pa = liso("palha", (.88, .72, .34), .9)
    for j in range(40):
        x, y, q = random.uniform(-.27, .27), random.uniform(-.17, .17), random.uniform(0, math.pi)
        h = random.uniform(.01, .035)
        cano(pa, [(x, y, .208), (x + math.cos(q) * .03, y + math.sin(q) * .03, .208 + h), (x + math.cos(q) * .07, y + math.sin(q) * .07, .21)], [.0022] * 3, 4)
    for i in range(6):
        for j in range(5):
            x, y = -.255 + i * .042, -.115 + j * .052 + (.012 if i % 2 else 0)
            lathe(l, [(0, 0), (.0125, 0), (.0125, .058), (.0095, .066), (.0095, .07)], (x, y, .206), steps=7)
            lathe(liso("cobre", (.8, .38, .2), .35), [(.0092, .069), (.0088, .078), (.005, .091), (0, .096)], (x, y, .206), steps=7)
    f, g, vd = liso("casca_doce", (.93, .6, .13), .5), liso("fundo", (.55, .3, .07), .8), liso("folha", (.2, .5, .16), .55)
    for x, y, q in ((.1, -.05, 20), (.2, .07, -50)):
        ball(g, (x, y, .252), (.052, .052, .062), seg=18)
        for j in range(44):
            zc = 1 - (j + .5) / 44 * 2
            an, r = j * 2.399963, math.sqrt(1 - zc * zc)
            n_ = (math.cos(an) * r, math.sin(an) * r, zc * .85)
            disco(f, (x + n_[0] * .05, y + n_[1] * .05, .252 + zc * .06), n_, [(.0165, -.003), (.0125, .0045), (0, .0065)], 4)
        lathe(l, [(0, 0), (.02, 0), (.02, .014), (.013, .018), (.013, .03), (0, .032)], (x, y, .308), steps=16)
        for j in range(8):
            an = TAU * j / 8
            grossa = [(x + math.cos(an) * (.014 + t * .045), y + math.sin(an) * (.014 + t * .045), .325 + .06 * t - .035 * t * t) for t in (0, .5, 1)]
            cano(vd, grossa, [.008, .0065, .0006], 5)
    riscos(p["risco"], [((-.31, -.216, .31), (-.24, -.216, .31)), ((.24, -.216, .31), (.31, -.216, .31))], .001)
    salva("caixa_municao", 7000)


def pocao():
    """Garrafinha de refrigerante antiga (24 cm): cintura para a mão, ombro redondo, gargalo com anel e tampinha de metal serrilhada, que sai inteira.
    O jogo pinta "vidro", "liquido" e "rotulo" conforme a poção."""
    v, r, c, l = liso("vidro", (.75, .3, .2), .15), liso("rotulo", (.95, .9, .78), .7), liso("creme", (.98, .95, .86), .7), paleta()["latao"]
    lathe(v, [(0, .006), (.024, .001), (.031, .004), (.0335, .014), (.0335, .04), (.031, .06), (.0295, .078), (.0305, .096), (.0335, .115), (.0335, .13), (.030, .148), (.0225, .166), (.0155, .182), (.0128, .2),
              (.0125, .216), (.0148, .219), (.0148, .225), (.0125, .228), (.0125, .235), (.0095, .236), (.0095, .224), (0, .222)], steps=28)
    for k in range(10):   # gomos na base
        a = TAU * k / 10
        cano(v, [(math.cos(a) * .0325, math.sin(a) * .0325, .012), (math.cos(a) * .0335, math.sin(a) * .0335, .026), (math.cos(a) * .0325, math.sin(a) * .0325, .044)], [.0015, .0032, .0015], 6)
    lathe(r, [(.0318, .06), (.0322, .061), (.0308, .078), (.0318, .096), (.0345, .1135), (.034, .1145)], steps=28)
    for z, q in ((.064, .0327), (.1105, .0349)):
        ring(c, (0, 0, z), q - .0005, .0012, (0, 0, 0))
    for s in (-1, 1):   # medalhão com um dentinho dos dois lados
        disco(c, (0, .031 * s, .087), (0, s, 0), [(.0145, -.003), (.0145, .0015), (.013, .0025), (0, .0028)], 24)
        for x in (-.0036, .0036):
            ball(r, (x, .0335 * s, .0895), (.0052, .0022, .0058), seg=12)
            ball(r, (x * 1.05, .0335 * s, .0825), (.0028, .002, .0068), seg=10)
    antes = tem()
    lathe(l, [(0, .2415), (.0115, .2412), (.0145, .2385), (.0158, .234), (.0162, .2305), (.0135, .2305), (.0135, .236), (0, .2365)], steps=24)
    for k in range(21):
        a = TAU * k / 21
        cano(l, [(math.cos(a) * .0145, math.sin(a) * .0145, .2375), (math.cos(a) * .0168, math.sin(a) * .0168, .2302)], [.0009, .0017], 5)
    solta("Tampa", antes, (0, 0, .236))
    salva("pocao", 5000)


def punho(p, compacto=False):
    """O punho de madeira da Torradeira: as mãos já estão medidas para ele."""
    w, k, l, a = p["mad"], p["preto"], p["latao"], p["aco"]
    perfil(w, [(.03, .07), (.02, .03), (.022, -.009), (.013, -.021), (.009, -.033), (.014, -.042),
               (.018, -.05), (.013, -.056), (-.001, -.069), (-.003, -.079), (.0, -.09),
               (-.005, -.097), (-.053, -.092), (-.058, -.081), (-.056, -.057), (-.044, -.035), (-.052, -.006), (-.058, .025), (-.045, .075)], -.024, .024, .006, .012)
    for s in (-1, 1):
        for j in range(6):
            cano(p["mad2"], [(.0238 * s, -.038, .004 - j * .011), (.0243 * s, -.004, -.006 - j * .011)], [.001, .001], 5)
        parafuso(l, k, .024 * s, -.03, .035, .0055)
    for o in tem():
        afina(o, .025, .69, ky=.76)
        if compacto:
            # Espaço para a base do polegar, sem deslocar a bandeja ou o gatilho.
            bpy.context.view_layer.update()
            mundo = o.matrix_world.copy()
            inv = mundo.inverted()
            for v in o.data.vertices:
                x, y, z = mundo @ v.co
                v.co = inv @ Vector((x * .91, .014 + (y - .014) * .9, z))
    gatilho(l, .03, .05)
    fita(a, [(0, .05, .05), (0, .046, .022), (0, .034, .006), (0, .02, .004), (0, .008, .012)], .0038, 1.8)


def grampeador():
    """Grampeador de mesa dos anos 50 com punho: base comprida, bandeja cromada com a tira de grampos, empurrador com mola e a tampa vermelha,
    que gira na dobradiça de trás (na recarga ela abre inteira, como num grampeador de verdade)."""
    p = paleta()
    a, c, k, l = p["aco"], p["claro"], p["preto"], p["latao"]
    ver, ver2, bor = liso("esmalte_vermelho", (.78, .08, .06), .25), liso("esmalte_escuro", (.4, .03, .03), .35), liso("borracha", (.05, .05, .06), .8)
    punho(p, compacto=True)
    perfil(ver2, [(-.062, .056), (.3, .056), (.312, .062), (.312, .068), (.3, .072), (-.062, .072)], -.0245, .0245, .004, .005)          # base
    perfil(bor, [(.08, .056), (.2, .056), (.205, .046), (.195, .032), (.085, .032), (.075, .046)], -.027, .027, .009, .008)               # telha
    for j in range(6):
        caixa(k, (.0555, .003, .014), (0, .095 + j * .018, .043), .001, 1)
    caixa(c, (.036, .034, .003), (0, .289, .073), .001, 2)                                                                              # bigorna com os dois sulcos
    for s in (-1, 1):
        caixa(k, (.009, .005, .0012), (.0075 * s, .289, .0745), .0005, 1)
    # dobradiça e mola de trás
    for s in (-1, 1):
        perfil(c, [(-.062, .07), (-.018, .07), (-.024, .112), (-.036, .124), (-.052, .122), (-.06, .108)], *sorted((.0205 * s, .0232 * s)), .0008, .006)
        parafuso(l, k, .0234 * s, -.044, .112, .0062)
    # bandeja: fundo, duas paredes e o bico
    caixa(a, (.03, .3, .003), (0, .135, .0815), .001, 1)
    for s in (-1, 1):
        caixa(c, (.0022, .3, .02), (.0145 * s, .135, .0915), .0008, 1)
    perfil(c, [(.283, .079), (.291, .079), (.291, .101), (.283, .101)], -.0155, .0155, .001, .001)
    caixa(k, (.021, .002, .0045), (0, .2915, .0835), .0005, 1)
    # empurrador e a mola enrolada na vareta
    caixa(bor, (.021, .018, .015), (0, .062, .0915), .002, 2)
    cano(c, [(0, -.03, .0925), (0, .055, .0925)], [.0018, .0018], 8)
    N = 150
    cano(l, [(math.cos(TAU * i / 10) * .0055, -.024 + .076 * i / N, .0925 + math.sin(TAU * i / 10) * .0055) for i in range(N + 1)], [.0009] * (N + 1), 5)
    # tira de grampos
    antes = tem()
    for j in range(34):
        y = .0765 + j * .0061
        m = c if j % 2 else p["risco"]
        caixa(m, (.0225, .0054, .0022), (0, y, .0985), .0004, 1)
        for s in (-1, 1):
            caixa(m, (.0022, .0054, .0125), (.0101 * s, y, .0925), .0004, 1)
    solta("Pente", antes, (0, .178, .0925))
    # tampa
    antes = tem()
    perfil(ver, [(-.05, .106), (.292, .106), (.304, .114), (.304, .126), (.29, .137), (.2, .1445), (.08, .143), (-.02, .134), (-.052, .122)], -.0195, .0195, .0075, .014)
    perfil(bor, [(.19, .143), (.285, .1375), (.297, .13), (.302, .134), (.292, .1445), (.2, .151)], -.0165, .0165, .003, .004)            # almofada do polegar
    for s in (-1, 1):
        perfil(c, [(.0, .117), (.25, .117), (.262, .1215), (.25, .126), (.0, .126), (-.012, .1215)], *sorted((.0185 * s, .0205 * s)), .0008, .004)
        for j in range(3):
            disco(l, (.0204 * s, .03 + j * .09, .1215), (s, 0, 0), [(.0026, -.001), (.0024, .001), (0, .0014)], 10)
    caixa(a, (.019, .0025, .014), (0, .287, .1035), .0006, 1)                                                                           # lâmina que empurra o grampo
    ring(l, (0, .245, .164), .0078, .0017, (90, 0, 0))      # mira em cima da almofada
    ball(ver, (0, .245, .164), (.002, .002, .002), seg=8)
    caixa(l, (.006, .012, .01), (0, .245, .1525), .0015, 2)
    solta("Tampa", antes, (0, -.044, .112))
    caixa(ver2, (.047, .1, .006), (0, -.01, .0745), .002, 2)      # chapa por cima do punho
    riscos(p["risco"], [((-.0247, -.05, .07), (-.0247, .29, .07)), ((.0247, .05, .07), (.0247, .29, .07))])
    vazio("Boca", (0, .305, .088)); vazio("Mao", (0, .14, .036)); vazio("Mira", (0, -.12, .164)); vazio("Janela", (.03, .23, .1))
    salva("grampeador", 9500)


def batedor(m, x, giro):
    """Batedor de arame: haste, quatro alças em gota e a cruzeta, com uma arruela dentada no pé."""
    Z = .102
    cano(m, [(x, .18, Z), (x, .372, Z)], [.0031, .0031], 8)
    roda(m, [(0, .206), (.0062, .206), (.0072, .21), (.0072, .215), (0, .217)], 0, x, Z, 12)
    for q in range(4):
        an = TAU * q / 4 + giro
        pts = [(.0032, .238), (.013, .248), (.0235, .272), (.0262, .305), (.0225, .34), (.0125, .362), (.0, .37)]
        g = cano(m, spline([(x + math.cos(an) * r, y, Z + math.sin(an) * r) for r, y in pts], 4), [.0021] * 25, 6)


def batedeira():
    """Batedeira de mão dos anos 60 virada para a frente: corpo de gota amarelo-manteiga, faixa cromada, alça, botão de soltar, disco de velocidades,
    dois batedores que se cruzam e o fio com a tomada."""
    p = paleta()
    a, c, k, l, w = p["aco"], p["claro"], p["preto"], p["latao"], p["mad"]
    cre, cor, massa = liso("esmalte_manteiga", (.96, .78, .38), .28), liso("esmalte_tomate", (.8, .16, .08), .3), liso("massa", (.98, .92, .76), .45)
    punho(p)
    Z = .102
    corpo = roda(cre, [(0, -.088), (.02, -.0865), (.038, -.078), (.05, -.058), (.0565, -.025), (.0575, .03), (.055, .09), (.05, .14), (.043, .175), (.038, .186), (0, .188)], 0, 0, Z, 40)
    roda(c, [(.0555, .076), (.0592, .079), (.0585, .097), (.0545, .1)], 0, 0, Z, 40)
    roda(c, [(.036, .183), (.0415, .183), (.0425, .188), (.0395, .195), (0, .196)], 0, 0, Z, 32)
    # respiros atrás
    for s in (-1, 1):
        for j in range(5):
            y = -.05 + j * .0115
            raio = .0508 + (.0565 - .0508) * (1 - ((-.022 - y) / .034) ** 2 if y < -.022 else 1)
            caixa(k, (.003, .0042, .036 - abs(j - 2) * .005), ((raio - .0002) * s, y, Z), .0008, 1)
    # soquetes dos batedores
    for s in (-1, 1):
        roda(a, [(0, .19), (.0095, .19), (.0095, .201), (.0078, .204), (.0042, .204), (.0042, .198), (0, .198)], 0, .0205 * s, Z, 20)
    # telha de madeira por baixo
    perfil(w, [(.08, .062), (.18, .062), (.19, .05), (.182, .033), (.088, .033), (.078, .048)], -.027, .027, .009, .008)
    # alça em cima, com a mira na frente e o botão de soltar
    cano(cor, spline([(0, -.055, Z + .046), (0, -.05, Z + .072), (0, -.02, Z + .084), (0, .05, Z + .086), (0, .11, Z + .082), (0, .135, Z + .068), (0, .14, Z + .04)], 6), [.0095] * 37, 12)
    antes = tem()
    roda(c, [(0, 0), (.0075, 0), (.0075, .008), (.006, .0105), (0, .011)], 0, 0, 0, 18).data.transform(Matrix.Translation((0, .158, Z + .044)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
    solta("Botao", antes, (0, .158, Z + .044))
    ring(l, (0, .118, Z + .1), .0078, .0017, (90, 0, 0))
    ball(cor, (0, .118, Z + .1), (.002, .002, .002), seg=8)
    caixa(l, (.004, .006, .008), (0, .118, Z + .089), .001, 1)
    # disco de velocidades dos dois lados
    for s in (-1, 1):
        disco(k, (.0572 * s, .035, Z), (s, 0, 0), [(.0205, -.004), (.0205, .002), (.0185, .003), (0, .003)], 28)
        disco(cor, (.06 * s, .035, Z), (s, 0, 0), [(.0125, 0), (.0125, .005), (.0105, .0075), (0, .0075)], 22)
        caixa(massa, (.0015, .003, .011), (.0675 * s, .035, Z + .005), .0005, 1)
        for j in range(5):
            q = math.radians(-60 + j * 30 + 90)
            ball(l if j < 4 else cor, (.0603 * s, .035 + math.cos(q) * .0165, Z + math.sin(q) * .0165), (.0009, .0016, .0016), seg=8)
    # massa respingada na frente
    for x, z, q in ((-.018, .031, .006), (.026, .024, .0045), (.031, -.018, .0055), (-.03, -.02, .004), (.004, .036, .0035), (-.006, -.034, .005)):
        ball(massa, (x, .186, Z + z), (q, q * .55, q * 1.15), seg=10)
    for n, x, g in (("Pente", -.0205, 0), ("Par", .0205, math.pi / 4)):
        antes = tem()
        batedor(c, x, g)
        solta(n, antes, (x, .2, Z))
    cano(k, spline([(0, -.055, .06), (.004, -.09, .05), (.012, -.115, .0), (.008, -.1, -.06), (.0, -.088, -.1)], 8), [.0036] * 33, 8)
    roda(k, [(0, -.004), (.006, -.004), (.0105, .006), (.0105, .02), (0, .02)], 0, 0, 0, 16).data.transform(Matrix.Translation((0, -.088, -.1)) @ Matrix.Rotation(-math.pi / 2, 4, "X"))
    for s in (-1, 1):
        cano(l, [(.005 * s, -.088, -.119), (.005 * s, -.088, -.134)], [.0018, .0016], 8)
    vazio("Boca", (0, .372, Z)); vazio("Mao", (0, .14, .036)); vazio("Mira", (0, -.12, Z + .1)); vazio("Janela", (.03, .2, Z))
    salva("batedeira", 12500)


def grampo():
    """Grampo solto, para cair e ficar espetado: 3 cm, exagerado para se ver."""
    c = paleta()["claro"]
    caixa(c, (.03, .0035, .0035), (0, 0, 0), .0008, 1)
    for s in (-1, 1):
        caixa(c, (.0035, .022, .0035), (.0132 * s, .0095, 0), .0008, 1)
    salva("grampo")


def parafuso_y(m, c, s, r=.0085):
    disco(m, c, (0, s, 0), [(r, -.002), (r, .002), (r * .6, .0035), (0, .004)], 10)


if __name__ == "__main__":
    quais = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for f in (costureira, fuzil, torradeira, olheiro, frigideira, abacaxi, capsula, caixa_municao, pocao, grampeador, batedeira, grampo):
        if not quais or f.__name__ in quais:
            clear()
            random.seed(7)
            f()
