"""O bar-restaurante do salão: mesa posta, bandeja do garçom, lousa do cardápio e o que ele serve.
Uso: "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_restaurante.py [-- nome,nome]
Saída: poker/assets/models/rest_<nome>.glb (móveis, base em z = 0) e coisa_<nome>.glb (comidas e copos, o meio na origem; ver coisas.gd).
"""
import math
import os
import random
import sys
import bpy
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from blender_cabecas import ball, blob, clear, join, lathe, mat, ring, tube
from blender_coisas import comida, sai
from blender_estofados import caixa, malha
from blender_mobilia import fio, gomos, grosso, suave
from blender_pavio import aceso, liso, metal
from blender_salao import exporta, novos

TAU = math.tau
OURO = (.95, .78, .45)


def pronto(nome):
    join(nome, novos(set()))
    exporta("rest_" + nome)


def pano(m, r, z, queda, ondas, fundo, giro=0.0, quadrado=False, n=128):
    """Toalha: tampo liso e a barra caindo em ondas."""
    def raio(a):
        if not quadrado:
            return 1.0
        return min(1 / max(abs(math.cos(a)), 1e-3), 1 / max(abs(math.sin(a)), 1e-3), 1.36)
    L = []
    for k, (rr, dz, w) in enumerate([(.02, 0, 0), (.5, 0, 0), (.93, 0, 0), (.985, -.003, 0), (1.0, -.014, .15)] + [(1.004 + .05 * t, -.014 - queda * t, .15 + .85 * t) for t in (.15, .3, .5, .7, .85, 1)]):
        l = []
        for i in range(n):
            a = TAU * i / n
            q = raio(a + giro)
            if quadrado:   # o losango só cai nas pontas
                fora = max(0, q - 1.0)
                R = r * min(q, 1.0) * min(rr, 1.004)
                zz = z + (dz if rr <= 1.0 else -.014 - (fora / .36) * queda * (rr - 1.004) / .05)
                l.append((math.cos(a) * (R + .004 * (k > 3)), math.sin(a) * (R + .004 * (k > 3)), zz))
            else:
                on = w * fundo * (math.sin(a * ondas) + .4 * math.sin(a * ondas * 2 + 1))
                l.append((math.cos(a) * (r * rr + on), math.sin(a) * (r * rr + on), z + dz - w * .012 * math.sin(a * ondas)))
        L.append(l)
    malha(m, L, True)


def mesa():
    """Mesa redonda de bistrô (tampo a 0,69 m, raio 0,5): toalha branca, naperão vinho, vela acesa e a base de ferro."""
    clear()
    pr, la = metal("ferro", (.12, .11, .12), .45), metal("latao", OURO, .25)
    lathe(pr, [(0, 0), (.25, 0), (.27, .012), (.26, .03), (.12, .055), (.045, .09), (.036, .14), (.03, .3), (.036, .55), (.09, .63), (.16, .665), (0, .665)], steps=40)
    ring(la, (0, 0, .13), .043, .009, (0, 0, 0))
    ring(la, (0, 0, .56), .043, .009, (0, 0, 0))
    lathe(mat("madeira", (.32, .15, .07)), [(0, .655), (.49, .655), (.497, .668), (.49, .684), (0, .684)], steps=64)
    pano(mat("tecido_toalha", (.96, .94, .9)), .5, .69, .2, 16, .016)
    pano(mat("tecido_vinho", (.5, .06, .1)), .502, .693, .17, 0, 0, TAU / 8 * 0, True)
    # vela num copo vermelho com aro de latão
    vm = aceso("copo_vela", (1, .22, .1), .9)
    lathe(vm, [(0, 0), (.03, 0), (.036, .012), (.038, .05), (.033, .062), (.031, .06), (.035, .048), (.032, .012), (0, .008)], (0, 0, .694), steps=32)
    lathe(la, [(.034, 0), (.04, .003), (.04, .011), (.036, .014)], (0, 0, .694), steps=32)
    lathe(liso("cera", (.98, .94, .82), .5), [(0, .04), (.024, .04), (.024, .008), (0, .008)], (0, 0, .694), steps=24)
    lathe(aceso("chama", (1, .72, .25), 4.0), [(0, .044), (.0055, .05), (.0065, .057), (.003, .07), (0, .08)], (0, 0, .694), steps=14)
    for s, c in ((-1, (.95, .95, .95)), (1, (.25, .2, .18))):   # sal e pimenta
        lathe(liso("vidro_sal", c, .2), [(0, 0), (.011, 0), (.0125, .004), (.01, .032), (0, .034)], (s * .062, .03, .694), steps=18)
        lathe(metal("cromo", (.85, .86, .9), .2), [(.0105, .03), (.011, .038), (.007, .046), (0, .048)], (s * .062, .03, .694), steps=18)
    # porta-guardanapo com o cardápio em pé
    caixa(mat("papel", (.93, .86, .7)), (.075, .003, .11), (0, .07, .752), .001, 1, (-8, 0, 0))
    caixa(mat("tecido_vinho", (.5, .06, .1)), (.075, .0032, .02), (0, .0665, .79), .001, 1, (-8, 0, 0))
    for k in range(4):
        caixa(mat("tinta", (.2, .12, .08)), (.05 - .012 * (k % 2), .0032, .003), (0, .0685 + k * .0018, .772 - k * .012), .0005, 1, (-8, 0, 0))
    caixa(la, (.082, .02, .012), (0, .073, .7), .003, 2)
    pronto("mesa")


def cadeira():
    """Cadeira de bistrô de madeira curvada, assento estofado a 0,42 m. Frente = -Y."""
    clear()
    md, ve, la = mat("madeira", (.3, .13, .06)), mat("veludo", (.5, .06, .1)), metal("latao", OURO, .28)
    lathe(md, [(0, .375), (.19, .375), (.202, .385), (.205, .4), (.198, .412), (0, .412)], steps=48)
    lathe(ve, [(0, .443), (.1, .441), (.16, .433), (.185, .418), (.186, .41), (0, .41)], steps=48)
    for k in range(28):
        a = TAU * k / 28
        ball(la, (math.cos(a) * .19, math.sin(a) * .19, .412), (.005, .005, .005), seg=8)
    for s in (-1, 1):   # pés da frente e o arco de trás numa peça só, como madeira vergada
        grosso(md, suave([(s * .15, -.12, .385), (s * .165, -.14, .2), (s * .18, -.165, 0)], 6), [.015, .0145, .014, .0135, .013, .0125, .012, .0118, .0115, .011, .011, .011, .011], 12)
        grosso(md, suave([(s * .14, .13, .39), (s * .155, .165, .2), (s * .165, .21, 0)], 6), [.015, .0145, .014, .0135, .013, .0125, .012, .0118, .0115, .011, .011, .011, .011], 12)
    arco = [(-.165, .14, .39), (-.175, .18, .58), (-.17, .215, .72), (-.12, .238, .83), (0, .248, .87), (.12, .238, .83), (.17, .215, .72), (.175, .18, .58), (.165, .14, .39)]
    tube(md, suave(arco, 6), .0145)
    dentro = [(-.1, .155, .41), (-.112, .185, .58), (-.1, .21, .7), (0, .228, .765), (.1, .21, .7), (.112, .185, .58), (.1, .155, .41)]
    tube(md, suave(dentro, 6), .0105)
    tube(md, [(math.cos(TAU * k / 40) * .155, math.sin(TAU * k / 40) * .15 - .0, .19) for k in range(41)], .0095)
    ball(la, (0, .24, .87), (.014, .012, .014), seg=14)
    pronto("cadeira")


def bandeja():
    """Bandeja redonda de prata com pano (raio 0,19); o meio do fundo na origem, para ficar em cima da palma."""
    clear()
    pr = metal("prata", (.86, .87, .9), .16)
    lathe(pr, [(0, 0), (.16, 0), (.178, .006), (.19, .02), (.196, .022), (.198, .026), (.193, .028), (.186, .025), (.174, .011), (.158, .006), (0, .006)], steps=64)
    for k in range(48):
        a = TAU * k / 48
        ball(pr, (math.cos(a) * .1945, math.sin(a) * .1945, .027), (.0042, .0042, .003), seg=8)
    lathe(mat("tecido_toalha", (.96, .94, .9)), [(0, .0075), (.11, .0075), (.112, .0065)], steps=48, warp=lambda v: gomos(16, .05)(v) if math.hypot(v.x, v.y) > .1 else v)
    pronto("bandeja")


def cloche():
    """Tampa de prata para esconder o prato até a hora de servir."""
    clear()
    pr = metal("prata", (.86, .87, .9), .14)
    lathe(pr, [(.118, 0), (.122, .004), (.118, .01), (.112, .05), (.09, .085), (.05, .108), (.015, .115), (.012, .12), (.012, .128), (.02, .134), (.022, .144), (.014, .154), (0, .157)], steps=56)
    pronto("cloche")


def lousa():
    """Cavalete de calçada com o cardápio. O desenho do giz é posto no jogo (material "giz")."""
    clear()
    md, la = mat("madeira", (.42, .22, .1)), metal("latao", OURO, .3)
    for s in (-1, 1):
        for x in (-.27, .27):
            caixa(md, (.045, .026, 1.12), (x, s * .16, .55), .006, 2, (s * 13, 0, 0))
        caixa(md, (.58, .026, .06), (0, s * .045, 1.06), .008, 2, (s * 13, 0, 0))
        caixa(md, (.54, .026, .05), (0, s * .235, .24), .008, 2, (s * 13, 0, 0))
        caixa(liso("quadro_negro", (.06, .09, .08), .85), (.5, .012, .78), (0, s * .14, .65), .002, 1, (s * 13, 0, 0))
    for x in (-.27, .27):
        ball(la, (x, 0, 1.1), (.013, .03, .013), seg=12)
        tube(la, [(x, -.13, .42), (x, 0, .4), (x, .13, .42)], .004)
    pronto("lousa")


# ---------------------------------------------------------------- o que se come e bebe

def taca_vinho():
    clear()
    vd = liso("vidro", (.88, .94, 1), .04)
    lathe(vd, [(0, 0), (.032, 0), (.033, .002), (.012, .006), (.0042, .014), (.0038, .07), (.008, .078), (.026, .092), (.0355, .115), (.0355, .135), (.029, .165), (.0275, .165), (.034, .135), (.034, .116), (.025, .094), (.006, .082), (0, .081)], (0, 0, -.082), steps=40)
    lathe(liso("vinho", (.42, .02, .06), .08), [(0, .0825), (.006, .0835), (.0245, .0955), (.0333, .116), (.0338, .122), (0, .122)], (0, 0, -.082), steps=36)
    sai("taca_vinho")


def chope():
    clear()
    vd = liso("vidro", (.9, .95, 1), .05)
    lathe(vd, [(0, 0), (.037, 0), (.039, .004), (.04, .115), (.038, .118), (.036, .115), (.035, .014), (0, .012)], (0, 0, -.06), steps=48, warp=lambda v: gomos(10, .035)(v) if .012 - .06 < v.z < .09 - .06 else v)
    lathe(liso("cerveja", (.96, .62, .1), .1), [(0, .013), (.0335, .015), (.0345, .092), (0, .092)], (0, 0, -.06), steps=36)
    random.seed(3)
    blob("espuma", liso("espuma", (1, .98, .92), .9), [((math.cos(a) * r, math.sin(a) * r, .043 + random.uniform(0, .016)), (q, q, q * .8)) for a, r, q in [(random.uniform(0, TAU), .026 * random.random() ** .5, random.uniform(.011, .016)) for _ in range(26)]], voxel=.004, it=2)
    grosso(vd, suave([(.037, 0, .038), (.07, 0, .036), (.072, 0, -.024), (.037, 0, -.034)], 6), [.0065] * 19, 12)
    sai("chope")


def coquetel():
    """Coquetel de abacaxi na taça larga, com guarda-chuvinha."""
    clear()
    vd = liso("vidro", (.88, .95, 1), .05)
    lathe(vd, [(0, 0), (.03, 0), (.031, .003), (.01, .008), (.0045, .018), (.0045, .04), (.012, .048), (.03, .062), (.035, .085), (.033, .125), (.0315, .125), (.0335, .085), (.0285, .064), (.01, .051), (0, .05)], (0, 0, -.063), steps=40)
    lathe(liso("suco", (1, .72, .12), .1), [(0, .052), (.0095, .0525), (.028, .065), (.0328, .085), (.0325, .09), (0, .09)], (0, 0, -.063), steps=32)
    lathe(liso("groselha", (1, .3, .15), .1), [(0, .09), (.0325, .09), (.0318, .112), (0, .112)], (0, 0, -.063), steps=32)
    am = liso("abacaxi", (1, .85, .3), .5)
    lathe(am, [(0, -.003), (.02, -.003), (.021, 0), (.02, .003), (0, .003)], (-.032, 0, .062), (0, 78, 0), steps=24)
    grosso(liso("canudo", (.2, .7, .8), .4), [(.008, .006, -.01), (.016, .012, .06), (.02, .014, .09), (.036, .02, .1)], [.0032] * 4, 10)
    c = [liso("sombrinha%d" % k, k_, .7) for k, k_ in enumerate(((.95, .25, .45), (1, .9, .85)))]
    p = (.004, -.016, .09)
    tube(mat("palito", (.85, .7, .45)), [(p[0] - .004, p[1] + .004, .02), (p[0], p[1], p[2])], .0012)
    for k in range(10):
        a, b = TAU * k / 10, TAU * (k + 1) / 10
        malha(c[k % 2], [[(p[0], p[1], p[2])] * 2, [(p[0] + math.cos(t) * .024, p[1] + math.sin(t) * .024, p[2] - .011) for t in (a, b)]])
        malha(c[k % 2], [[(p[0], p[1], p[2] - .001)] * 2, [(p[0] + math.cos(t) * .024, p[1] + math.sin(t) * .024, p[2] - .012) for t in (b, a)]])
    ball(liso("cereja", (.8, .04, .08), .15), (.03, -.008, .066), .0085, seg=16)
    sai("coquetel")


def hamburguer():
    def f():
        random.seed(8)
        pao, carne = mat("pao", (.85, .52, .2)), mat("carne", (.3, .14, .07))
        lathe(pao, [(0, -.034), (.044, -.034), (.052, -.028), (.053, -.02), (.048, -.015), (0, -.015)], steps=48)
        lathe(carne, [(0, -.015), (.05, -.015), (.055, -.009), (.054, .0), (.049, .004), (0, .004)], steps=48, warp=lambda v: gomos(13, .03)(v))
        malha(liso("queijo", (1, .72, .1), .4), [[(x, y, .0055 - max(0, max(abs(x), abs(y)) - .036) ** 1 * .75) for x in [-.052 + .008 * i for i in range(14)]] for y in [-.052 + .008 * j for j in range(14)]])
        n = 72
        malha(liso("alface", (.4, .7, .2), .6), [[(math.cos(TAU * i / n) * (r + .0025 * math.sin(i * 1.9)), math.sin(TAU * i / n) * (r + .0025 * math.sin(i * 1.9)), .0085 + (r / .06) ** 4 * .0045 * math.sin(i * .95 + r * 60)) for i in range(n)] for r in (.004, .03, .047, .054, .06)], True)
        for k in range(3):
            a = TAU * k / 3 + .5
            lathe(liso("tomate", (.88, .14, .08), .3), [(0, 0), (.025, 0), (.027, .003), (.025, .006), (0, .006)], (math.cos(a) * .026, math.sin(a) * .026, .0095), steps=24)
        lathe(pao, [(0, .053), (.02, .0515), (.038, .044), (.05, .031), (.053, .021), (.05, .0155), (0, .0155)], steps=48)
        for k in range(46):
            a, r = random.uniform(0, TAU), .043 * random.random() ** .5
            z = .053 - (r / .053) ** 2.4 * .024
            ball(mat("gergelim", (.98, .92, .74)), (math.cos(a) * r, math.sin(a) * r, z), (.0028, .0017, .0012), (0, math.degrees(r / .053), math.degrees(a)), seg=8)
    comida("hamburguer", f, (.93, .8, .56), [(.055, 0, .008, .032)], [(.018, 0, .012, .036), (-.055, 0, .0, .02)])


def batata_frita():
    for k, n in enumerate((40, 24, 10)):
        clear()
        random.seed(5)
        vm, br = liso("papel_v", (.85, .12, .1), .6), liso("papel_b", (.97, .95, .9), .6)
        def corpo(m, e, zs):
            malha(m, [[(math.copysign(abs(math.cos(a)) ** .5, math.cos(a)) * (w + e), math.copysign(abs(math.sin(a)) ** .5, math.sin(a)) * (d + e), z + (h * math.cos(a) ** 2 if q == len(zs) - 1 else 0)) for a in [TAU * i / 48 for i in range(48)]] for q, (z, w, d, h) in enumerate(zs)], True)
        corpo(vm, 0, [(-.06, .026, .013, 0), (-.058, .029, .016, 0), (-.01, .035, .02, 0), (.018, .039, .023, .012)])
        corpo(br, -.0012, [(.018, .039, .023, .012), (.0, .036, .021, 0), (-.05, .028, .015, 0)])
        lathe(vm, [(0, -.0595), (.02, -.0595)], steps=20, warp=lambda v: setattr(v, "y", v.y * .55) or v)
        for s in (-1, 1):
            malha(br, [[(x, s * (.0207 + .0022 * (z + .01) / .028) * (1 - (x / .05) ** 2) ** .5 + s * .0006, z) for x in (-.012, -.006, 0, .006, .012)][::s] for z in (-.022, -.012, -.002)])
        for q in range(n):
            a, r = random.uniform(0, TAU), random.random() ** .5
            x, y = math.cos(a) * r * .029, math.sin(a) * r * .013
            alto = random.uniform(.045, .078) * (1 if k == 0 else .85 if k == 1 else .7)
            caixa(liso("batata%d" % (q % 3), [(1, .82, .34), (.98, .76, .26), (1, .87, .45)][q % 3], .55), (.0078, .0078, alto), (x, y, -.012 + alto / 2 - .02 * (k > 0)), .0016, 2, (random.uniform(-9, 9) - y * 500, x * 420 + random.uniform(-6, 6), random.uniform(0, 90)))
        sai("batata_frita" + ("_%d" % k if k else ""))


def pizza():
    """Fatia: ponta para +X, borda em -X."""
    def f():
        random.seed(11)
        A = .36
        def fatia(m, r0, r1, z0, z1, n=14, enc=1.0):
            l = [[(-.075 + r * math.cos(t), r * math.sin(t) * enc, z) for t in [-A + 2 * A * i / n for i in range(n + 1)]] for r, z in ((r0, z0), (r1, z0), (r1, z1), (r0, z1), (r0, z0))]
            malha(m, [[(-x, y, z) for x, y, z in q] for q in l])
        fatia(mat("massa", (.9, .68, .36)), .004, .148, -.006, .0)
        fatia(liso("molho", (.8, .16, .05), .4), .008, .14, .0, .0022, enc=.97)
        n = 30
        malha(liso("queijo", (1, .84, .4), .35), [[(.075 - r * math.cos(t), r * math.sin(t) * .95, .0036 + .0014 * math.sin(r * 160 + t * 9)) for t in [-A + 2 * A * i / n for i in range(n + 1)]] for r in (.012, .03, .05, .07, .09, .11, .128, .137)])
        grosso(mat("borda", (.82, .5, .2)), [(.075 - .146 * math.cos(t), .146 * math.sin(t), .003 + .0015 * math.sin(t * 25)) for t in [-A - .03 + (2 * A + .06) * i / 16 for i in range(17)]], [.0085] + [.0105 + .001 * math.sin(i * 2) for i in range(15)] + [.0085], 12)
        for r, t in ((.05, 0), (.085, .17), (.09, -.17), (.118, .02)):
            lathe(liso("calabresa", (.7, .13, .08), .35), [(0, .0022), (.0115, .0022), (.0135, .0035), (.0135, 0)], (.075 - r * math.cos(t), r * math.sin(t), .0045), steps=24)
        for r, t in ((.07, -.05), (.104, .26), (.108, -.1)):
            ring(liso("azeitona", (.12, .12, .1), .25), (.075 - r * math.cos(t), r * math.sin(t), .0062), .0045, .0018, (0, 0, 0))
        for r, t, g in ((.065, .16, 20), (.1, -.27, 80)):
            ball(liso("manjericao", (.2, .5, .15), .5), (.075 - r * math.cos(t), r * math.sin(t), .0062), (.009, .005, .0012), (0, 0, g), seg=12)
    comida("pizza", f, (.98, .86, .6), [(.07, 0, 0, .034)], [(.03, 0, 0, .036)])


def coxinha():
    feitas = []

    def f():
        feitas.append(1)
        random.seed(2)
        m = mat("empanado", (.82, .5, .18))
        lathe(m, [(0, -.043), (.018, -.042), (.031, -.034), (.0375, -.018), (.036, -.002), (.027, .016), (.015, .032), (.0075, .046), (.003, .054), (0, .055)], steps=40)
        for k in range(150 if len(feitas) == 1 else 0):   # farinha de rosca (a mordida estraga as bolinhas: só na inteira)
            t, a = random.random(), random.uniform(0, TAU)
            z = -.04 + t * .088
            r = [.021, .0335, .0375, .035, .0285, .0215, .015, .009, .005][min(8, int(t * 9))]
            ball(mat("farinha", (.93, .64, .28) if k % 2 else (.72, .4, .13)), (math.cos(a) * r, math.sin(a) * r, z), random.uniform(.0014, .0026), seg=6)
    comida("coxinha", f, (.96, .86, .66), [(.008, 0, .05, .024)], [(.0, 0, .02, .034)])


def pudim():
    """Pudim no pratinho de vidro, com a calda."""
    for k in range(3):
        clear()
        lathe(liso("prato", (.95, .95, .97), .12), [(0, -.032), (.03, -.032), (.034, -.03), (.062, -.022), (.068, -.017), (.065, -.017), (.034, -.026), (0, -.027)], steps=56)
        lathe(liso("friso", (.85, .6, .25), .25), [(.0655, -.0172), (.0685, -.0165), (.0665, -.0155)], steps=56)
        lim = TAU * (1, .64, .3)[k]   # cada colherada leva um pedaço da volta
        P = [(.013, -.026), (.047, -.026), (.049, -.02), (.044, .012), (.038, .021), (.026, .025), (.017, .022), (.013, .012)]
        n = 56
        am, ca, mi = liso("pudim", (1, .8, .36), .25), liso("calda", (.5, .2, .04), .08), liso("miolo", (1, .86, .5), .4)
        def volta(m, p, e=0.0, tampas=True):
            q = [[(math.cos(a) * (r + e), math.sin(a) * (r + e), z + e) for r, z in p + ([p[0]] if tampas else [])] for a in [lim * i / n for i in range(n + 1)]]
            malha(m, q)
        volta(am, P)
        volta(ca, P[3:7], .0012, False)
        for i in range(9):   # calda escorrendo
            a = .2 + i * .69
            if a < lim - .1:
                h = .014 + .014 * ((i * 7) % 5) / 5
                grosso(ca, [(math.cos(a) * (.045 + .006 * t), math.sin(a) * (.045 + .006 * t), .014 - h * t * 1.6) for t in (0, .33, .66, 1)], [.0045, .004, .004, .0048], 8)
        if k:
            for a in (0, lim):
                malha(mi, [[(math.cos(a) * r, math.sin(a) * r, z) for r, z in P[:4]], [(math.cos(a) * r, math.sin(a) * r, z) for r, z in P[:3:-1]]])
        lathe(ca, [(0, -.0262), (.05, -.0262), (.054, -.0245)], steps=48)
        sai("pudim" + ("_%d" % k if k else ""))


TUDO = {f.__name__: f for f in (mesa, cadeira, bandeja, cloche, lousa, taca_vinho, chope, coquetel, hamburguer, batata_frita, pizza, coxinha, pudim)}
if __name__ == "__main__":
    quais = " ".join(sys.argv[sys.argv.index("--") + 1:]).replace(",", " ").split() if "--" in sys.argv else []
    for k, f in TUDO.items():
        if not quais or k in quais:
            f()
