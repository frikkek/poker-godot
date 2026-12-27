"""Estande faroeste: a fachada de três casinhas e os alvos (raposa, pato, garrafa e lata). Modelos próprios, feitos por código.
Uso: "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_faroeste.py [-- nomes]
Saída: poker/assets/models/casa_<nome>.glb. Frente = -Y (vira +Z no Godot). Vãos das janelas iguais aos antigos (os alvos aparecem neles).
"""
import math
import os
import random
import sys
import bpy
import bmesh
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from blender_cabecas import ball, clear, lathe, link, mat, tube
from blender_casa import salva
from blender_estofados import caixa, malha, suave
from blender_itens import texto
from blender_moveis_casa import cena, gira, novos
from blender_pavio import aceso, liso, metal
from blender_quintal import parafuso, tabua
TAU = math.tau


def recorte(m, pts, y, e=.012, bisel=.004):
    """Chapa recortada (contorno x, z) com a quina da frente arredondada. y = face da frente."""
    bm = bmesh.new()
    if sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(pts, pts[1:] + pts[:1])) < 0:
        pts = pts[::-1]
    a = [bm.verts.new((x, y, z)) for x, z in pts]
    b = [bm.verts.new((x, y + e, z)) for x, z in pts]
    f = bm.faces.new(a)
    bm.faces.new(b[::-1])
    for i in range(len(pts)):
        j = (i + 1) % len(pts)
        bm.faces.new((a[j], a[i], b[i], b[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bmesh.ops.bevel(bm, geom=list(f.edges), offset=min(bisel, e * .45), segments=2, profile=.5, affect="EDGES")
    o = link("p", bm, m)
    o.data.set_sharp_from_angle(angle=math.radians(35))
    return o


def fecha(pts, n=5):
    """Contorno fechado e macio passando pelos pontos."""
    out, k = [], len(pts)
    for i in range(k):
        p0, p1, p2, p3 = (Vector(pts[(i + d) % k]) for d in (-1, 0, 1, 2))
        for s in range(n):
            t = s / n
            v = .5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3)
            out.append((v.x, v.y))
    return out


def circ(cx, cz, rx, rz=None, n=32):
    rz = rz or rx
    return [(cx + math.cos(TAU * i / n) * rx, cz + math.sin(TAU * i / n) * rz) for i in range(n)]


def mira(cx, cz, r, y):
    for i, (k, c) in enumerate(((1, (.97, .94, .86)), (.72, (.8, .13, .1)), (.45, (.97, .94, .86)), (.2, (.8, .13, .1)))):
        recorte(liso("mira%d" % (i % 2), c, .5), circ(cx, cz, r * k), y - .003 * (i + 1), .004, .001)


def estaca(d, h, x=0.0):
    """Sarrafos atrás da placa, com parafusos."""
    tabua(d, (.07, .025, h), (x, .036, h / 2), bevel=.005)


def alvo_bandido():
    """Raposa mascarada em madeira pintada, por camadas: chapéu, lenço, poncho de franja, estrela e mira no peito."""
    random.seed(3)
    d, k = mat("madeira", (.62, .4, .22)), liso("preto", (.05, .04, .05), .5)
    lar, cre, br = liso("pelo", (.86, .4, .13), .55), liso("creme", (.98, .89, .74), .55), liso("branco", (.98, .97, .93), .3)
    cou, ouro = liso("couro_chapeu", (.24, .13, .08), .6), metal("latao", (.95, .78, .42), .3)
    pon, pon2, lis = liso("poncho", (.62, .13, .1), .7), liso("poncho2", (.13, .33, .36), .7), liso("listra", (.96, .72, .26), .7)
    corpo = [(-.19, 0), (.19, 0), (.235, .16), (.225, .3), (.14, .41), (0, .435), (-.14, .41), (-.225, .3), (-.235, .16)]
    c = fecha(corpo, 5)
    recorte(d, [(x * 1.05, z * 1.02) for x, z in c], 0, .028)
    recorte(pon, [(x * .97, .012 + z * .95) for x, z in c], -.01, .012)
    larg = lambda z: .19 + .043 * math.sin(min(1, z / .3) * 1.7) if z < .3 else .225 - (z - .3) * .75
    for z0, z1, m in ((.03, .052, lis), (.06, .1, pon2), (.108, .122, lis), (.335, .35, lis)):   # listras do poncho
        recorte(m, [(-larg(z0) * .93, z0), (larg(z0) * .93, z0), (larg(z1) * .93, z1), (-larg(z1) * .93, z1)], -.0135, .005, .001)
    for i in range(9):   # losangos na faixa azul
        x = -.168 + i * .042
        recorte(lis, [(x, .066), (x + .011, .08), (x, .094), (x - .011, .08)], -.0165, .004, .001)
    for i in range(19):   # franja
        x = -.18 + i * .02
        caixa(lis, (.008, .006, .032), (x, -.008, .012), .002, 2, (0, random.uniform(-6, 6), 0))
    # cabeça: orelhas, cara, bochechas, máscara, focinho
    for s in (-1, 1):
        o = fecha([(.045 * s, .6), (.165 * s, .585), (.185 * s, .68), (.158 * s, .775), (.09 * s, .71)], 4)
        recorte(lar, o, -.004, .016)
        recorte(k, fecha([(.115 * s, .7), (.163 * s, .69), (.156 * s, .765)], 4), -.008, .006, .001)
        recorte(cre, fecha([(.085 * s, .62), (.15 * s, .615), (.152 * s, .69), (.1 * s, .675)], 4), -.0075, .005, .001)
    recorte(lar, fecha([(0, .4), (.09, .43), (.17, .51), (.15, .61), (.08, .665), (-.08, .665), (-.15, .61), (-.17, .51), (-.09, .43)], 5), -.016, .02)
    for s in (-1, 1):
        recorte(cre, fecha([(.03 * s, .415), (.09 * s, .438), (.165 * s, .515), (.1 * s, .53), (.05 * s, .5)], 5), -.021, .007, .002)
    recorte(k, fecha([(0, .545), (.06, .525), (.13, .535), (.16, .57), (.13, .605), (.06, .608), (0, .595), (-.06, .608), (-.13, .605), (-.16, .57), (-.13, .535), (-.06, .525)], 4), -.027, .008, .002)
    for s in (-1, 1):
        recorte(br, circ(.065 * s, .567, .031, .027), -.031, .005, .001)
        recorte(liso("iris", (.35, .5, .16), .3), circ(.058 * s, .565, .016), -.034, .004, .001)
        recorte(k, circ(.056 * s, .565, .009), -.0365, .004, .001)
        ball(br, (.061 * s, -.0375, .571), .0035, seg=8)
        recorte(lar, [(.028 * s, .583), (.1 * s, .604), (.1 * s, .59), (.03 * s, .572)], -.037, .004, .001)   # pálpebra de malvado
        tube(k, [(.035 * s, -.034, .466), (.09 * s, -.036, .475), (.135 * s, -.034, .492)], .0014)
        tube(k, [(.035 * s, -.034, .456), (.09 * s, -.036, .455), (.138 * s, -.034, .463)], .0014)
    recorte(cre, fecha([(0, .428), (.05, .442), (.066, .48), (.03, .512), (-.03, .512), (-.066, .48), (-.05, .442)], 5), -.031, .012, .004)
    ball(k, (0, -.036, .503), (.022, .012, .015), seg=16)
    ball(br, (-.006, -.0465, .508), (.005, .002, .003), seg=8)
    tube(k, [(0, -.034, .49), (0, -.034, .474), (.012, -.034, .463), (.034, -.033, .468)], .002)
    tube(k, [(0, -.034, .474), (-.012, -.034, .463), (-.026, -.034, .464)], .002)
    recorte(br, [(.02, .463), (.03, .466), (.024, .45)], -.0345, .004, .001)   # canino
    # palito, lenço no pescoço
    tube(liso("palito", (.9, .75, .5)), [(-.02, -.036, .464), (-.075, -.042, .448)], .0028)
    lenco = liso("lenco", (.13, .33, .36), .7)
    recorte(lenco, fecha([(-.13, .425), (0, .442), (.13, .425), (.085, .39), (0, .335), (-.085, .39)], 5), -.024, .01, .003)
    for x, z in ((-.07, .405), (-.03, .415), (.02, .41), (.065, .407), (0, .375), (-.035, .385), (.035, .383)):
        recorte(cre, circ(x, z, .006, n=12), -.0265, .004, .001)
    # chapéu: aba curva, copa amassada, fita e estrela
    b = [(-.25, .7), (-.2, .665), (-.1, .642), (0, .636), (.1, .642), (.2, .665), (.25, .7), (.235, .712), (.14, .69), (0, .682), (-.14, .69), (-.235, .712)]
    recorte(cou, fecha([(-.125, .67), (.125, .67), (.115, .77), (.09, .815), (.045, .82), (0, .797), (-.045, .82), (-.09, .815), (-.115, .77)], 5), -.022, .02)
    recorte(liso("couro_chapeu2", (.34, .2, .12), .6), fecha(b, 5), -.034, .014, .005)
    recorte(lis, [(-.121, .69), (0, .683), (.121, .69), (.119, .715), (0, .708), (-.119, .715)], -.027, .006, .002)
    estrela = lambda cx, cz, R: [(cx + math.sin(TAU * i / 10) * (R if i % 2 == 0 else R * .45), cz + math.cos(TAU * i / 10) * (R if i % 2 == 0 else R * .45)) for i in range(10)]
    recorte(ouro, estrela(0, .7, .021), -.033, .007, .002)
    mira(0, .225, .092, -.014)
    for s in (-1, 1):   # tachas segurando a chapa
        parafuso(ouro, (.2 * s, -.011, .27), "y", .008)
        parafuso(ouro, (.175 * s, -.011, .02), "y", .008)
    estaca(d, .6)
    caixa(d, (.34, .02, .05), (0, .035, .2), .005, 2)


def alvo_pato():
    """Pato de lata de parque de diversões: chapa pintada em camadas, asa em relevo e arrebites."""
    am, am2, la = liso("pato", (.98, .74, .1), .35), liso("pato2", (.93, .58, .05), .35), liso("bico", (.92, .36, .07), .35)
    k, br, fe = liso("preto", (.05, .04, .05), .25), liso("branco", (.98, .97, .93), .3), metal("ferro", (.4, .4, .43), .45)
    P = [(-.15, .015), (0, .006), (.11, .02), (.165, .085), (.145, .15), (.085, .185), (.118, .215), (.133, .262), (.105, .325), (.05, .345), (0, .318), (-.018, .255), (0, .195), (-.07, .17), (-.14, .185), (-.215, .225), (-.205, .11)]
    recorte(fe, [(x * 1.03, z * 1.02 - .002) for x, z in fecha(P, 6)], 0, .008)
    recorte(am, fecha(P, 6), -.012, .013, .006)
    recorte(la, fecha([(.118, .255), (.165, .262), (.215, .25), (.222, .238), (.17, .228), (.12, .222)], 5), -.018, .016, .005)
    tube(k, [(.128, -.02, .241), (.17, -.0205, .243), (.21, -.0195, .243)], .0018)
    recorte(br, circ(.068, .283, .025), -.0155, .006, .002)
    recorte(k, circ(.074, .281, .015), -.0185, .005, .002)
    ball(br, (.069, -.019, .288), .004, seg=8)
    ball(liso("bochecha", (.96, .48, .2), .4), (.098, -.011, .238), (.014, .003, .01), seg=14)
    recorte(am2, fecha([(-.165, .125), (-.12, .15), (-.03, .162), (.055, .14), (.075, .095), (.03, .05), (-.05, .038), (-.11, .062)], 6), -.017, .008, .004)
    for z, x0, x1 in ((.045, -.09, .02), (.03, -.06, .06)):   # ondinhas
        tube(am2, [(x0, -.0135, z - .012), ((x0 + x1) / 2, -.0135, z - .024), (x1, -.0135, z - .012)], .002)
    mira(-.03, .1, .058, -.018)
    recorte(liso("agua", (.13, .42, .55), .3), fecha([(-.22, .0)] + [(-.22 + i * .055, .028 if i % 2 else .012) for i in range(1, 8)] + [(.2, .0), (.1, -.004), (-.1, -.004)], 4), -.024, .008, .002)
    for x, z in ((-.185, .185), (.125, .07), (.03, .325)):
        parafuso(fe, (x, -.012, z), "y", .006)
    tube(fe, [(-.03, .014, 0), (-.03, .014, .2)], .008)


def alvo_garrafa():
    """Garrafa de tônico: vidro grosso, rótulo com moldura, lacre de cera."""
    v = liso("vidro_verde", (.1, .36, .16), .08)
    lathe(v, [(0, .008), (.03, .004), (.044, 0), (.05, .004), (.0515, .014), (.0505, .02), (.0505, .128), (.0515, .134), (.049, .148), (.04, .164), (.027, .18), (.0205, .196), (.0185, .22), (.0185, .236), (.0245, .239), (.0255, .246), (.0245, .254), (.019, .257), (.0165, .257)], steps=40)
    for z in (.136, .017):
        lathe(v, [(.05, z - .004), (.0532, z), (.05, z + .004)], steps=40)
    pap, tin, ou = liso("rotulo", (.93, .85, .66), .8), liso("tinta", (.2, .1, .06), .7), metal("latao", (.9, .7, .35), .35)
    lathe(pap, [(.0506, .03), (.0514, .031), (.0514, .119), (.0506, .12)], steps=40)
    for z in (.036, .114):
        lathe(tin, [(.0513, z - .0012), (.0519, z), (.0513, z + .0012)], steps=40)
    recorte(liso("rotulo_verm", (.66, .12, .09), .6), circ(0, .078, .021), -.0535, .01, .001)
    recorte(pap, [(math.sin(TAU * i / 10) * (.015 if i % 2 == 0 else .007), .078 + math.cos(TAU * i / 10) * (.015 if i % 2 == 0 else .007)) for i in range(10)], -.0545, .003, .0005)
    for z, w in ((.05, .026), (.044, .018), (.106, .024)):
        caixa(tin, (w, .002, .0022), (0, -.0514, z), 0)
    lathe(liso("cera", (.6, .07, .06), .35), [(.0192, .222), (.0215, .22), (.0212, .234), (.0275, .24), (.028, .248), (.0265, .258), (.02, .263), (.018, .268), (.0165, .28), (.013, .287), (0, .289)], steps=32)
    for a, h in ((.4, .012), (1.7, .02), (2.6, .009), (3.9, .016), (5.2, .011)):   # cera escorrida
        ball(liso("cera", (.6, .07, .06), .35), (math.cos(a) * .0205, math.sin(a) * .0205, .221 - h * .4), (.0042, .0042, h * .7), seg=10)
    lathe(ou, [(.0205, .206), (.0215, .208), (.0215, .213), (.019, .215)], steps=32)


def alvo_lata():
    """Lata de feijão amassada de tanto tiro: frisos no metal, rótulo com feijão e tampa meio aberta."""
    random.seed(8)
    a = metal("lata", (.75, .76, .78), .32)
    amassa = lambda v: Vector((v.x * (1 - .05 * math.exp(-((v.z - .1) / .03) ** 2) * max(0, math.cos(math.atan2(v.y, v.x) - 2.4)) ** 4), v.y * (1 - .05 * math.exp(-((v.z - .1) / .03) ** 2) * max(0, math.cos(math.atan2(v.y, v.x) - 2.4)) ** 4), v.z))
    fr = []
    for i in range(6):
        z = .02 + i * .0225
        fr += [(.0518, z), (.0526, z + .005), (.0526, z + .011), (.0518, z + .016)]
    lathe(a, [(0, .005), (.047, .005), (.049, .001), (.0545, 0), (.056, .003), (.0555, .008), (.0525, .012)] + fr + [(.0525, .139), (.0555, .143), (.056, .147), (.0545, .15), (.05, .149), (.048, .145), (.044, .1445), (.03, .1445), (.028, .143), (0, .143)], warp=amassa, steps=48)
    lathe(liso("rotulo_lata", (.74, .13, .1), .55), [(.053, .026), (.0537, .027), (.0537, .125), (.053, .126)], warp=amassa, steps=48)
    for z in (.031, .121):
        lathe(liso("listra", (.96, .74, .3), .5), [(.0536, z - .0022), (.0543, z), (.0536, z + .0022)], warp=amassa, steps=48)
    cr, fj = liso("rotulo", (.96, .9, .74), .6), liso("feijao", (.3, .13, .07), .35)
    recorte(cr, circ(0, .076, .032, .029), -.0555, .02, .001)
    for x, z, r in ((-.011, .07, 25), (.008, .068, -30), (-.001, .084, 5), (.014, .083, 60), (-.015, .083, -50)):
        o = ball(fj, (0, 0, 0), (.0078, .003, .0048), seg=14)
        gira([o], Matrix.Translation((x, -.0565, z)) @ Matrix.Rotation(math.radians(r), 4, "Y"))
    for s in (-1, 1):
        parafuso(a, (.02 * s, 0, .1445), "z", .003)
    # tampa levantada, com a dobra
    n = cena()
    lathe(a, [(0, 0), (.03, 0), (.034, .0014), (.0455, .0014), (.047, .0005), (.0455, -.0006), (0, -.0008)], steps=40)
    gira(novos(n), Matrix.Translation((0, .047, .148)) @ Matrix.Rotation(math.radians(-58), 4, "X") @ Matrix.Translation((0, -.047, 0)))
    for x, z in ((-.03, .108), (.034, .046)):   # furinhos de tiro
        y = -math.sqrt(.0537 ** 2 - x * x)
        ball(liso("preto", (.04, .03, .04)), (x, y, z), (.0052, .003, .0052), seg=10)


def letreiro(m, t, c, tam):
    try:
        texto(m, t, tam, c)
    except Exception as e:
        print("sem letreiro", t, e)


def saloon():
    """Três casinhas de rua de faroeste: tábuas gastas, molduras, cortininhas, varanda com telhas, letreiros, lampiões e calçada."""
    random.seed(6)
    cor = [((.5, .29, .16), (.9, .78, .55), "BANCO"), ((.24, .4, .42), (.92, .87, .74), "SALOON"), ((.6, .42, .22), (.42, .15, .1), "XERIFE")]
    fe, la, vid = metal("ferro", (.25, .24, .25), .5), metal("latao", (.9, .72, .38), .3), aceso("lampiao", (1, .74, .36), .9)
    ch = mat("madeira_chao", (.42, .29, .18))
    for c in range(3):
        x0, L = -5 + c * 3.34, 3.3
        xm = x0 + L / 2
        tons = [mat("madeira_casa%d_%d" % (c, i), tuple(v * k for v in cor[c][0])) for i, k in enumerate((1, .88, 1.1))]
        tr, tr2 = mat("frizo%d" % c, cor[c][1]), mat("frizo%db" % c, tuple(v * .8 for v in cor[c][1]))
        jan = [(x0 + .55, 1.3), (xm, 1.3), (x0 + L - .55, 1.3)] if c != 1 else [(x0 + .6, 1.3), (x0 + L - .6, 1.3)]
        por = xm if c == 1 else None
        H = 2.35 + (.35 if c == 1 else 0)
        for i in range(int(H / .13)):   # tábuas emendadas, abrindo os vãos
            z0, z1 = i * .13, (i + 1) * .13 - .006
            cortes = [(x - .3, x + .3) for x, z in jan if z1 > z - .35 and z0 < z + .4]
            if por is not None and z0 < 1.55:
                cortes.append((por - .42, por + .42))
            x = x0
            for a, b in sorted(cortes) + [(x0 + L, x0 + L)]:
                while a - x > .02:
                    w = a - x if a - x < 1.5 else random.uniform(.7, 1.3)
                    tabua(random.choice(tons), (w - .003, .045, z1 - z0), (x + w / 2, random.uniform(-.004, .004), (z0 + z1) / 2), (random.uniform(-2, .5), 0, 0), .002, .007)
                    x += w
                x = b
        for s in (0, 1):   # cunhais com base e capitel
            px = x0 + .05 + s * (L - .1)
            caixa(tr, (.1, .1, H), (px, -.02, H / 2), .012, 2)
            caixa(tr2, (.14, .14, .14), (px, -.02, .07), .012, 2)
            caixa(tr2, (.13, .13, .05), (px, -.02, H - .13), .012, 2)
        for wx, wz in jan:
            for s in (-1, 1):
                caixa(tr, (.075, .09, .84), (wx + .335 * s, -.02, wz + .02), .012, 2)
                caixa(tr2, (.02, .03, .8), (wx + .3 * s, -.045, wz + .02), .006, 2)
            caixa(tr, (.86, .16, .05), (wx, -.05, wz - .39), .012, 2)   # peitoril com mãozinhas
            for s in (-1, 1):
                caixa(tr2, (.05, .1, .09), (wx + .3 * s, -.045, wz - .455), .014, 2)
            caixa(tr, (.86, .1, .09), (wx, -.03, wz + .46), .012, 2)
            malha(tr2, [[(wx + x, y, wz + z) for x, z in ((-.46, .5), (0, .6), (.46, .5))] for y in (-.1, .02)] + [[(wx + x, .02, wz + z - .03) for x, z in ((-.46, .5), (0, .6), (.46, .5))]])
            recorte(tr2, [(wx - .4, wz + .5), (wx + .4, wz + .5), (wx, wz + .585)], -.07, .06, .004)
            pano = liso("cortininha%d" % c, ((.75, .2, .16), (.85, .68, .3), (.2, .4, .36))[c], .8)   # sanefa no alto do vão
            lin = [[(wx - .29 + .58 * i / 48, .028 + .012 * math.sin(i * 1.3), wz + z - (.03 * abs(math.sin(i * math.pi / 12)) if k == 1 else 0)) for i in range(49)] for k, z in enumerate((.41, .34))]
            malha(pano, lin)
            malha(pano, lin[::-1])
        if por is not None:   # porta vaivém e batente
            for s in (-1, 1):
                caixa(tr, (.08, .1, 1.6), (por + .46 * s, -.02, .8), .012, 2)
                caixa(tr2, (.11, .12, .12), (por + .46 * s, -.02, .06), .012, 2)
            caixa(tr, (1.08, .12, .11), (por, -.03, 1.62), .014, 2)
            recorte(tr2, fecha([(por - .4, 1.68), (por + .4, 1.68), (por + .22, 1.75), (por, 1.79), (por - .22, 1.75)], 4), -.075, .05, .006)
        # platibanda recortada, cornija com dentinhos e letreiro
        for d, h, e in ((.03, 0, .05), (.06, .05, .035), (.09, .085, .03)):
            caixa(tr, (L + .02 + d, .12 + d, e), (xm, -.03 - d / 2, H + h), .01, 2)
        for i in range(22):
            caixa(tr2, (.06, .05, .05), (x0 + L * (i + .5) / 22, -.105, H - .035), .008, 1)
        w = L * .33
        forma = [[(-w, 0), (w, 0), (w, .3), (w * .6, .34), (w * .45, .5), (-w * .45, .5), (-w * .6, .34), (-w, .3)],
                 [(-w * 1.05, 0), (w * 1.05, 0), (w * 1.05, .26), (w * .8, .38), (w * .45, .44), (0, .6), (-w * .45, .44), (-w * .8, .38), (-w * 1.05, .26)],
                 [(-w, 0), (w, 0), (w, .42), (w * .3, .42), (0, .56), (-w * .3, .42), (-w, .42)]][c]
        recorte(tons[0], [(xm + x, H + .1 + z) for x, z in forma], -.02, .05, .008)
        borda = [(xm + x, -.03, H + .1 + z) for x, z in forma[1:] + forma[:1]]
        for a, b in zip(borda, borda[1:]):
            v = Vector(b) - Vector(a)
            o = caixa(tr, (v.length + .05, .1, .05), (0, 0, 0), .012, 2)
            gira([o], Matrix.Translation((Vector(a) + Vector(b)) / 2) @ Matrix.Rotation(-math.atan2(v.z, v.x), 4, "Y"))
        caixa(tr2, (w * 1.6, .03, .25), (xm, -.035, H + .245), .01, 2)
        letreiro(liso("letra%d" % c, ((.5, .1, .07), (.62, .12, .08), (.95, .82, .5))[c], .6), cor[c][2], (xm, -.056, H + .245), .18)
        # varanda: vigota, mãos-francesas e telhas de madeira em duas camadas
        zt = 1.98 if c != 1 else 2.02
        for i in range(2):
            for j in range(16):
                caixa(mat("telha%d" % random.randrange(3), random.choice([(.4, .19, .12), (.46, .23, .14), (.35, .16, .1)])), (L / 16 - .008, .36, .022), (x0 + L * (j + .5) / 16, -.18 - i * .28 + random.uniform(-.012, .012), zt + .04 - i * .08), .006, 1, (16 + random.uniform(-1, 1), 0, 0))
        caixa(tr, (L, .05, .07), (xm, -.6, zt - .12), .01, 2)
        for i in range(27):   # lambrequim
            recorte(tr2, [(x0 + L * i / 27, zt - .14), (x0 + L * (i + 1) / 27, zt - .14), (x0 + L * (i + 1) / 27, zt - .17), (x0 + L * (i + .5) / 27, zt - .215), (x0 + L * i / 27, zt - .17)], -.63, .014, .002)
        for s in (-1, 1):
            tube(tr, [(xm + s * (L / 2 - .12), -.05, zt - .45), (xm + s * (L / 2 - .12), -.25, zt - .3), (xm + s * (L / 2 - .12), -.55, zt - .14)], .022)
        # lampiões
        for s in ((-1, 1) if c == 1 else (1,)):
            lx, lz = xm + s * (.62 if c == 1 else L * .17), 1.62 if c == 1 else 1.68
            tube(fe, [(lx, -.03, lz + .12), (lx, -.12, lz + .16), (lx, -.15, lz + .11)], .008)
            lathe(fe, [(0, .11), (.012, .1), (.02, .085), (.06, .06), (.055, .052), (0, .055)], (lx, -.15, lz), steps=8)
            lathe(vid, [(.03, 0), (.042, .02), (.046, .05), (0, .052)], (lx, -.15, lz), steps=16)
            lathe(la, [(0, -.03), (.02, -.028), (.045, -.012), (.045, 0), (0, .002)], (lx, -.15, lz), steps=16)
            for a in range(4):
                tube(fe, [(lx + math.cos(a * TAU / 4) * .045, -.15 + math.sin(a * TAU / 4) * .045, lz), (lx + math.cos(a * TAU / 4) * .052, -.15 + math.sin(a * TAU / 4) * .052, lz + .055)], .003)
        # rodapé (calçada de tábuas rente à fachada)
        for i in range(3):
            tabua(ch, (L - .01, .095, .035), (xm, -.09 - i * .1, .02), bevel=.008)
        for s in (-1, 1):
            for z in (.6, 1.3, 2.0):
                parafuso(fe, (xm + s * (L / 2 - .05), -.071, z), "y", .012)


TUDO = {f.__name__: f for f in (alvo_garrafa, alvo_lata, alvo_bandido, alvo_pato, saloon)}
if __name__ == "__main__":
    quais = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for n, f in TUDO.items():
        if not quais or n in quais:
            clear()
            f()
            salva(n)
