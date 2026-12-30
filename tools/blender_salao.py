"""Peças grandes do salão refeitas em detalhe: jukebox e mesa da roleta. Modelos próprios, feitos por código.
Uso: "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_salao.py [-- nome,nome]
Saída: poker/assets/models/jukebox.glb e roleta_mesa.glb (usada no jogo e no salão, por roulette/mesa.gd). Frente em +Y (vira -Z no Godot), base em z = 0.
Materiais que o jogo anima ou troca pelo nome: neon0..neon2, joia, vidro, fundo (jukebox.gd); feltro (cor escolhida nas Opções).
"""
import math
import os
import random
import sys
import bpy
import bmesh
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from blender_cabecas import OUT, ball, clear, join, lathe, mat, ring, tube
from blender_estofados import caixa, malha
from blender_pavio import aceso, deitado, liso, metal

CROMO, OURO = (.86, .87, .9), (.9, .62, .22)


def exporta(nome):
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, nome + ".glb"), export_format="GLB", export_apply=True, export_yup=True)
    print("ok", nome, sum(len(o.data.polygons) for o in bpy.context.scene.objects if o.type == "MESH"), "faces")


def novos(antes):
    return [o for o in bpy.context.scene.objects if o.type == "MESH" and o not in antes]


# ---------------------------------------------------------------- jukebox

W, H = 1.12, 1.76


def arco(d, seg=30, base=0.0, corte=None):
    """Contorno em arco encolhido em d: sobe pela esquerda, faz a volta e desce pela direita. corte = onde o pé começa."""
    r, cz = W / 2 - d, H - W / 2
    z0 = base + d if corte is None else corte
    lado = [(-r, z0 + (cz - z0) * i / 8) for i in range(8)]
    topo = [(math.cos(math.pi - math.pi * i / seg) * r, cz + math.sin(math.pi - math.pi * i / seg) * r) for i in range(seg + 1)]
    return lado + topo + [(-x, z) for x, z in reversed(lado)]


def fecha(pts, r=.05, n=5):
    """Fecha o arco embaixo com cantos redondos."""
    x0, z0 = pts[0]
    esq = [(x0 + r - math.cos(math.pi / 2 * i / n) * r, z0 + r - math.sin(math.pi / 2 * i / n) * r) for i in range(n, -1, -1)]
    return [(-x, z) for x, z in reversed(esq)][0:0] + esq + pts[1:-1] + [(-x, z) for x, z in reversed(esq)]


def jukebox():
    clear()
    nog, nog2, claro = mat("madeira", (.3, .125, .05)), mat("madeira_escura", (.14, .055, .03)), mat("madeira_clara", (.52, .28, .12))
    cr, ou, pr = metal("cromo", CROMO, .16), metal("ouro", OURO, .25), liso("preto", (.02, .016, .02), .5)
    neon = [aceso("neon%d" % k, c, 2.0) for k, c in enumerate(((1, .25, .2), (1, .72, .15), (.25, .6, 1)))]
    joia, creme = aceso("joia", (1, .3, .2), 1.6), liso("creme", (.95, .88, .72), .5)
    cz = H - W / 2
    # caixa: arco com a quina da frente bem gorda
    perfil = [(.03, -.3), (.004, -.29), (0, -.27), (0, .1), (.004, .15), (.016, .19), (.036, .222), (.062, .242), (.09, .25)]
    corpo = malha(nog, [[(x, y, z) for x, z in fecha(arco(d, base=.12), .06)] for d, y in perfil], True, True)
    # nicho do toca-discos, cavado na caixa
    bpy.ops.mesh.primitive_cylinder_add(radius=.335, depth=.36, location=(0, .12, cz - .02), rotation=(math.pi / 2, 0, 0), vertices=64)
    fura = [bpy.context.active_object]
    bpy.ops.mesh.primitive_cube_add(size=1, location=(0, .12, (cz + .975) / 2 - .01), scale=(.67, .36, cz - .955))
    fura.append(bpy.context.active_object)
    for f in fura:
        f.data.materials.append(pr)
        b = corpo.modifiers.new("b", "BOOLEAN"); b.operation = "DIFFERENCE"; b.object = f; b.solver = "EXACT"
        bpy.context.view_layer.objects.active = corpo
        bpy.ops.object.modifier_apply(modifier="b")
        bpy.data.objects.remove(f)
    # tubos de luz em arco, com frisos cromados no meio e anéis nas emendas
    for k, (d, y, r) in enumerate(((.05, .235, .036), (.125, .262, .03), (.192, .268, .02))):
        a = arco(d, 40, corte=.3)
        tube(neon[k], [(x, y, z) for x, z in a], r)
        for s in (-1, 1):
            x = s * (W / 2 - d)
            for z, alto in ((.3, .05), (cz - .1, .03), (cz + .02, .03)):
                lathe(cr, [(r + .002, 0), (r + .009, .004), (r + .011, alto / 2), (r + .009, alto - .004), (r + .002, alto)], (x, y, z - alto / 2), steps=24)
            for i in range(9):   # bolhinhas presas dentro do tubo
                ball(creme, (x + random.uniform(-.4, .4) * r, y + r * .82, .38 + i * .075 + random.uniform(-.02, .02)), .0032 + .002 * (i % 3), seg=8)
    for d, y in ((.0875, .262), (.16, .272), (.218, .27)):
        tube(cr, [(x, y, z) for x, z in arco(d, 40, corte=.29)], .0065)
    tube(ou, [(x, .19, z) for x, z in arco(.004, 40, corte=.2)], .008)
    # coroa no alto: leque de cromo com uma joia
    for k in range(-3, 4):
        a = k * .2
        tube(cr if k % 2 else ou, [(math.sin(a) * .03, .285, H - .05 + math.cos(a) * .02), (math.sin(a) * .1, .29, H - .05 + math.cos(a) * .085), (math.sin(a) * .135, .28, H - .05 + math.cos(a) * .115)], .0115)
    deitado(ou, [(0, .27), (.05, .27), (.055, .285), (.04, .305), (0, .305)], 0, H - .055)
    ball(joia, (0, .303, H - .055), (.03, .016, .03), seg=20)
    # dentro do nicho: parede em raios de sol, tampa com o prato e pilhas de discos
    for k in range(24):
        a0, a1 = math.pi * k / 24, math.pi * (k + 1) / 24
        c, r = (0, -.045, 1.02), []
        for ang in (a0, a1):   # até a borda do nicho
            ca, sa, dz = math.cos(ang), math.sin(ang), 1.02 - (cz - .02)
            t = -sa * dz + math.sqrt(max(0, (sa * dz) ** 2 - dz * dz + .345 ** 2))
            if 1.02 + sa * t < cz - .02:
                t = .345 / abs(ca)
            r.append((ca * t, -.045, 1.02 + sa * t))
        malha(aceso("fundo", (1, .74, .42), .35) if k % 2 else liso("fundo2", (.55, .1, .1), .7), [[c, c], r])
    caixa(cr, (.7, .3, .02), (0, .1, .985), .006)
    for s in (-1, 1):
        for i in range(9):
            x = s * (.2 + i * .0145)
            lathe(pr, [(0, -.0015), (.1, -.0015), (.1, .0015), (0, .0015)], (x, .0, 1.1), (0, 90, 0), steps=36)
            lathe(liso("selo%d" % (i % 3), ((.8, .12, .1), (.95, .7, .2), (.15, .4, .7))[i % 3]), [(0, -.0026), (.034, -.0026), (.034, .0026), (0, .0026)], (x, .0, 1.1), (0, 90, 0), steps=20)
        caixa(cr, (.15, .03, .03), (s * .262, .06, 1.005), .008); caixa(cr, (.15, .03, .03), (s * .262, -.03, 1.005), .008)
    # prato inclinado (o disco é outra peça, que gira)
    inc = Matrix.Translation((0, .1, 1.245)) @ Matrix.Rotation(math.radians(-68), 4, "X")
    antes = set(bpy.context.scene.objects)
    lathe(cr, [(0, -.05), (.05, -.05), (.05, -.022), (.165, -.022), (.186, -.018), (.186, -.006), (.17, -.004), (0, -.004)], steps=56)
    for k in range(40):
        a = math.tau * k / 40
        ball(joia if k % 5 == 0 else ou, (math.cos(a) * .186, math.sin(a) * .186, -.012), .0035, seg=8)
    for o in novos(antes):
        o.data.transform(o.matrix_world); o.matrix_world = Matrix.Identity(4); o.data.transform(inc)
    caixa(cr, (.05, .06, .2), (0, .0, 1.09), .012)
    # braço da agulha
    lathe(cr, [(0, 0), (.026, 0), (.026, .02), (.016, .026), (.016, .06), (0, .064)], (.245, .13, 1.4), (-68, 0, 0), steps=24)
    tube(cr, [(.245, .185, 1.415), (.235, .2, 1.36), (.19, .2, 1.33), (.125, .178, 1.292)], .0065)
    caixa(ou, (.022, .02, .042), (.117, .172, 1.284), .005, 3, (0, 48, 0))
    # vidro e aro da janela
    jan = [(-.335, .985)] + [(-.335, .985 + (cz - 1.005) * i / 4) for i in range(1, 4)] + [(math.cos(math.pi - math.pi * i / 30) * .335, cz - .02 + math.sin(math.pi - math.pi * i / 30) * .335) for i in range(31)]
    jan += [(.335, .985 + (cz - 1.005) * i / 4) for i in range(3, 0, -1)] + [(.335, .985)]
    tube(cr, [(x, .262, z) for x, z in jan] + [(-.335, .262, .985)], .0125)
    bm = bmesh.new()
    n = len(jan)
    tri = [[bm.verts.new((x * k, .255 + .035 * (1 - k * k), 1.25 + (z - 1.25) * k)) for x, z in jan] for k in (1, .8, .55, .25)]
    for a, b in zip(tri, tri[1:]):
        for i in range(n):
            bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
    bm.faces.new(tri[-1])
    me = bpy.data.meshes.new("v"); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    vid = bpy.data.objects.new("v", me); bpy.context.collection.objects.link(vid); me.materials.append(liso("vidro", (.8, .9, 1), .05))
    for p in me.polygons:
        p.use_smooth = True
    # painel dos títulos: moldura cromada inclinada, papéis acesos e teclas
    antes = set(bpy.context.scene.objects)
    caixa(cr, (.7, .05, .165), (0, 0, 0), .022, 4)
    caixa(pr, (.655, .03, .125), (0, .016, 0), .008)
    papel, faixa = aceso("papel", (1, .9, .68), .75), liso("faixa", (.72, .1, .09), .6)
    for i in range(7):
        for j in range(2):
            x, z = (i - 3) * .0915, (j - .5) * .058
            caixa(papel, (.084, .006, .05), (x, .031, z), .002)
            caixa(faixa, (.084, .003, .009), (x, .0345, z), 0)
            for q in (.014, -.015):
                caixa(pr, (.05 + .014 * ((i * 3 + j) % 3), .003, .0045), (x, .0345, z + q), 0)
    r = Matrix.Translation((0, .262, .885)) @ Matrix.Rotation(math.radians(14), 4, "X")
    for o in novos(antes):
        o.data.transform(o.matrix_world); o.matrix_world = Matrix.Identity(4); o.data.transform(r)
    caixa(cr, (.72, .085, .03), (0, .285, .782), .012, 4)
    for i in range(12):
        x = (i - 5.5) * .054
        caixa(creme if i % 2 else liso("tecla", (.78, .1, .08), .25), (.044, .05, .026), (x, .3, .804), .008, 3, (-8, 0, 0))
    lathe(ou, [(0, 0), (.028, 0), (.03, .006), (.022, .012), (0, .012)], (.395, .262, .79), (-90, 0, 0), steps=28)   # moedeiro
    caixa(pr, (.005, .01, .03), (.395, .272, .79), 0)
    # grade do alto-falante: tecido, moldura de cromo e o focinho do Por-Caria no meio dos raios
    c0 = Vector((0, 0, .47))
    def quadro(k, t=26):
        pts = []
        for i in range(t * 4):
            a = math.tau * i / (t * 4)
            ca, sa = math.cos(a), math.sin(a)
            q = (abs(ca) ** 5 + abs(sa) ** 5) ** (-1 / 5)
            pts.append((ca * q * .335 * k, c0.z + sa * q * .245 * k))
        return pts
    bm = bmesh.new()
    lin = [[bm.verts.new((x, .252 + .022 * (1 - k * k), z)) for x, z in quadro(k)] for k in (1, .7, .4, .1)]
    for a, b in zip(lin, lin[1:]):
        for i in range(len(a)):
            bm.faces.new((a[i], a[(i + 1) % len(a)], b[(i + 1) % len(a)], b[i]))
    bm.faces.new(lin[-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new("t"); bm.to_mesh(me); bm.free()
    te = bpy.data.objects.new("t", me); bpy.context.collection.objects.link(te); me.materials.append(mat("veludo", (.36, .045, .05)))
    q = quadro(1.02)
    tube(cr, [(x, .266, z) for x, z in q] + [(q[0][0], .266, q[0][1])], .013)
    q = quadro(.95)
    tube(ou, [(x, .268, z) for x, z in q] + [(q[0][0], .268, q[0][1])], .005)
    for k in range(20):
        a = math.tau * (k + .5) / 20
        ca, sa = math.cos(a), math.sin(a)
        f = (abs(ca / .335) ** 5 + abs(sa / .245) ** 5) ** (-1 / 5) * .95
        p0, p1 = .1, f
        meio = (p0 + p1) / 2
        lar = .0105 + .003 * (k % 2)
        malha(cr if k % 2 else ou, [[(ca * p - sa * w, .264 + y, c0.z + sa * p + ca * w) for w, y in ((-l, 0), (-l * .6, l * .8), (0, l * 1.15), (l * .6, l * .8), (l, 0))]
              for p, l in ((p0, lar * .5), (meio, lar), (p1 - .02, lar * .65), (p1, lar * .15))])
        if k % 2:
            ball(joia, (ca * (p1 - .035), .274, c0.z + sa * (p1 - .035)), (.0125, .009, .0125), seg=14)
    rosa = metal("porco", (.95, .56, .52), .28)
    deitado(ou, [(0, .262), (.118, .262), (.122, .272), (.112, .288), (.1, .286), (0, .28)], 0, c0.z, 48)
    ball(rosa, (0, .29, c0.z - .002), (.08, .034, .072), seg=32)
    ball(rosa, (0, .322, c0.z - .012), (.036, .02, .027), seg=24)
    for s in (-1, 1):
        ball(pr, (s * .0125, .341, c0.z - .012), (.0058, .004, .009), seg=10)
        ball(pr, (s * .034, .317, c0.z + .026), (.0085, .006, .0115), seg=12)
        o = lathe(rosa, [(0, .042), (.013, .028), (.023, .006), (.02, -.004), (0, -.006)], (s * .053, .29, c0.z + .056), (12, s * 34, 0), steps=16)
    # rodapé em degraus de cromo e madeira, pés e frisos dos lados
    for z, sx, sy, m, al in ((.035, 1.2, .64, nog2, .07), (.082, 1.18, .62, cr, .024), (.112, 1.15, .6, nog, .036), (.14, 1.14, .59, ou, .01)):
        caixa(m, (sx, sy, al), (0, -.01, z), min(.02, al * .4), 4)
    for s in (-1, 1):
        for z in (.36, .42, .48, .54):
            caixa(cr, (.012, .4, .016), (s * (W / 2 + .003), -.06, z), .005)
        caixa(claro, (.01, .36, .42), (s * (W / 2 + .001), -.06, .9), .004)
        for i in range(3):
            caixa(cr, (.05 - i * .012, .03, .16 - i * .03), (s * (W / 2 - .05), .262 + i * .008, .225), .012, 3)   # pés das colunas de luz
    join("Movel", novos(set()))
    # o disco, no próprio eixo
    antes = set(bpy.context.scene.objects)
    lathe(liso("vinil", (.015, .015, .018), .22), [(0, 0), (.168, 0), (.17, .002), (.168, .004), (0, .004)], steps=64)
    for g in range(9):
        lathe(liso("sulco", (.07, .07, .08), .3), [(.068 + g * .0108, .0041), (.0695 + g * .0108, .0048), (.071 + g * .0108, .0041)], steps=64)
    lathe(liso("selo0", (.8, .12, .1)), [(0, .0055), (.052, .0055), (.054, .004)], steps=40)
    lathe(liso("selo1", (.95, .7, .2)), [(.034, .0058), (.04, .0062), (.046, .0058)], steps=40)
    ball(rosa, (.0, .022, .0062), (.0115, .009, .0015), seg=14)
    lathe(cr, [(.006, .004), (.006, .016), (.003, .02), (0, .02)], steps=14)
    d = join("Disco", novos(antes))
    d.matrix_world = inc
    exporta("jukebox")


# ---------------------------------------------------------------- mesa da roleta

RX, RY, TY = 1.5, 1.05, .64   # iguais aos do roulette_main.gd (o pano, a roda e as fichas são postos lá)


def oval(k, z, n=112, dx=0.0):
    return [(math.cos(math.tau * i / n) * (RX * k + dx), math.sin(math.tau * i / n) * (RY * k + dx), z) for i in range(n)]


def roleta_mesa():
    """Mesa oval de cassino: borda de couro com tachas, saia de madeira com losangos vermelhos e pretos, colchetes de latão e
    um pé central torneado com quatro garras."""
    clear()
    couro, nog, nog2 = mat("couro", (.2, .055, .035)), mat("madeira", (.34, .14, .06)), mat("madeira_escura", (.17, .07, .035))
    la, ver, pre = mat("latao", (.95, .72, .34)), liso("laca_vermelha", (.6, .03, .035), .18), liso("laca_preta", (.02, .018, .022), .18)
    def volta(m, prof):
        o = malha(m, [oval(k, TY + z) for k, z in prof], True)
        for p in o.data.polygons:
            p.use_smooth = True
        return o
    volta(couro, [(.955, -.02), (.957, .012), (.962, .036), (.974, .06), (.994, .077), (1.02, .084), (1.047, .076), (1.067, .057), (1.079, .028), (1.081, 0), (1.074, -.026), (1.06, -.036)])
    volta(la, [(.95, -.004), (.95, .005), (.955, .009), (.96, .005), (.96, -.004)])                      # friso do pano
    volta(nog, [(1.05, -.03), (1.085, -.034), (1.092, -.046), (1.086, -.06), (1.066, -.068), (1.054, -.08)])
    volta(la, [(1.05, -.078), (1.062, -.08), (1.064, -.087), (1.05, -.09)])
    volta(nog, [(1.05, -.086), (1.046, -.1), (1.046, -.2), (1.05, -.212)])
    volta(la, [(1.046, -.208), (1.06, -.21), (1.062, -.217), (1.046, -.22)])
    volta(nog, [(1.05, -.216), (1.076, -.224), (1.08, -.238), (1.066, -.252), (1.03, -.262), (.9, -.262), (.3, -.24)])
    def em(t, k, z):
        """Lugar e giro na saia, na altura z, a t radianos."""
        p = Vector((math.cos(t) * RX * k, math.sin(t) * RY * k, TY + z))
        return Matrix.Translation(p) @ Matrix.Rotation(math.atan2(math.sin(t) / RY, math.cos(t) / RX), 4, "Z")
    # ângulos igualmente espaçados no contorno
    fino = [(math.tau * i / 2000) for i in range(2001)]
    ac = [0.0]
    for a, b in zip(fino, fino[1:]):
        ac.append(ac[-1] + math.hypot((math.cos(b) - math.cos(a)) * RX, (math.sin(b) - math.sin(a)) * RY))
    def igual(n):
        j, out = 0, []
        for i in range(n):
            while ac[j] < ac[-1] * i / n:
                j += 1
            out.append(fino[j])
        return out
    for t in igual(108):   # tachas do couro
        ball(la, em(t, 1.082, -.018).translation, .0075, seg=8)
    for i, t in enumerate(igual(38)):   # losangos da roda, em laca, com moldura de latão
        m = em(t, 1.046, -.15)
        for mm, lx, lado, alt in ((la, .004, .052, .042), (ver if i % 2 else pre, .009, .042, .033)):
            o = malha(mm, [[(0, lado, 0), (0, 0, alt), (0, -lado, 0), (0, 0, -alt)], [(lx, lado * .86, 0), (lx, 0, alt * .86), (lx, -lado * .86, 0), (lx, 0, -alt * .86)]], True, True)
            o.data.transform(m)
        b = em(t + .5 * (math.tau / 38), 1.05, -.15)
        ball(la, b.translation, (.008, .008, .008), seg=10)
    # pé central: urna com gomos e base em degraus
    gomo = lambda v: Vector((v.x * (1 + .05 * math.cos(math.atan2(v.y, v.x) * 14)), v.y * (1 + .05 * math.cos(math.atan2(v.y, v.x) * 14)), v.z))
    lathe(nog2, [(0, .5), (.34, .5), (.35, .485), (.34, .47), (.25, .455), (.2, .43)], steps=56)
    lathe(la, [(.19, .44), (.212, .436), (.216, .425), (.19, .418)], steps=56)
    lathe(nog, [(.175, .425), (.165, .4), (.2, .36), (.225, .31), (.215, .25), (.17, .2), (.14, .18)], steps=84, warp=gomo)
    lathe(la, [(.13, .19), (.162, .186), (.168, .174), (.13, .165)], steps=56)
    lathe(nog2, [(.13, .175), (.145, .165), (.2, .15), (.215, .135), (.215, .105), (.16, .09), (0, .09)], steps=56)
    from blender_estofados import grosso, suave
    for k in range(4):   # pernas em voluta com garra de latão segurando uma bola
        a = math.pi / 4 + k * math.pi / 2
        c, s = math.cos(a) * 1.22, math.sin(a) * .86
        pts = suave([(c * q, s * q, z) for q, z in ((.12, .13), (.25, .15), (.38, .155), (.5, .125), (.58, .08), (.63, .05))], 7)
        n = len(pts)
        grosso(nog, pts, [(.045 - .018 * i / (n - 1), .062 - .03 * i / (n - 1)) for i in range(n)], 16)
        ball(la, (c * .66, s * .66, .032), .034, seg=20)
        for g in (-.5, 0, .5):
            g2 = math.atan2(s, c) + g
            tube(la, [(c * .6, s * .6, .066), (c * .66 + math.cos(g2) * .02, s * .66 + math.sin(g2) * .02, .07), (c * .66 + math.cos(g2) * .038, s * .66 + math.sin(g2) * .038, .03)], .0085)
        for lado in (-1, 1):   # voluta na raiz
            v = Vector((-s, c, 0)).normalized() * .05 * lado
            lathe(la, [(0, .006), (.018, .006), (.022, 0), (0, 0)], (c * .27 + v.x, s * .27 + v.y, .152), (0, 90, math.degrees(math.atan2(v.y, v.x))), steps=18)
    join("Mesa", novos(set()))
    exporta("roleta_mesa")


if __name__ == "__main__":
    so = sys.argv[sys.argv.index("--") + 1].split(",") if "--" in sys.argv else ["jukebox", "roleta_mesa"]
    random.seed(5)
    for nome in so:
        globals()[nome]()
