"""Coisas pequenas que dá para pegar, comer e arremessar (coisas.gd): frutas com mordidas, copos, pelúcias, algodão-doce.
Uso: "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_coisas.py [-- nome,nome]
Saída: poker/assets/models/coisa_<nome>.glb, com o MEIO do objeto na origem. Comida tem coisa_<nome>_1 e _2 (mordida).
"""
import math
import os
import random
import sys
import bpy
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from blender_cabecas import ball, blob, clear, join, lathe, mat, tube
from blender_estofados import caixa, malha
from blender_mobilia import gomos, grosso, fio, suave
from blender_pavio import liso, metal
from blender_salao import exporta, novos

TAU = math.tau


def sai(nome):
    join("Coisa", novos(set()))
    exporta("coisa_" + nome)


def morde(miolo, bocas):
    """Tira mordidas (x, y, z, raio) da peça toda; o corte fica com a cor do miolo."""
    alvo = join("Coisa", novos(set()))
    antes = set(bpy.context.scene.objects)
    # cada boca = cinco dentes; tudo vira uma peça só, para o corte sair limpo
    blob("corte", miolo, [((x + math.cos(TAU * k / 5) * r * .5, y, z + math.sin(TAU * k / 5) * r * .5), (r * .64,) * 3) for x, y, z, r in bocas for k in range(5)], voxel=.004, it=1)
    c = (set(bpy.context.scene.objects) - antes).pop()
    m = alvo.modifiers.new("m", "BOOLEAN")
    m.operation, m.object, m.solver = "DIFFERENCE", c, "EXACT"
    m.material_mode, m.use_self, m.use_hole_tolerant = "TRANSFER", True, True
    bpy.context.view_layer.objects.active = alvo
    bpy.ops.object.modifier_apply(modifier="m")
    bpy.data.objects.remove(c)


def comida(nome, faz, miolo, m1, m2):
    for k, b in enumerate(([], m1, m1 + m2)):
        clear()
        random.seed(4)
        faz()
        if b:
            morde(liso("miolo", miolo, .6), b)
        sai(nome + ("_%d" % k if k else ""))


def _maca(c, r=.046):
    lathe(liso("pele", c, .25), [(0, .72 * r), (r * .3, .92 * r), (r * .62, .88 * r), (r * .95, .4 * r), (r, 0), (r * .85, -.55 * r), (r * .5, -.88 * r), (r * .2, -.92 * r), (0, -.8 * r)], (0, 0, 0), steps=30)
    fio(mat("casca", (.3, .18, .1)), [(0, 0, r * .7), (.004, 0, r * 1.3)], .0024, 5)
    ball(liso("folha", (.25, .5, .15), .6), (.014, 0, r * 1.2), (.014, .006, .003), (0, -20, 0), seg=10)


def maca():
    comida("maca", lambda: _maca((.85, .1, .08)), (.98, .94, .78), [(.046, 0, .004, .03)], [(-.046, 0, .0, .032)])


def maca_verde():
    comida("maca_verde", lambda: _maca((.5, .75, .2)), (.98, .96, .82), [(.046, 0, .004, .03)], [(-.046, 0, .0, .032)])


def laranja():
    def f():
        ball(liso("pele", (1, .55, .06), .55), (0, 0, 0), .045, seg=28)
        ball(liso("folha", (.25, .5, .15), .6), (0, 0, .044), .006, seg=8)
    comida("laranja", f, (1, .72, .25), [(.045, 0, .006, .03)], [(-.044, 0, .0, .032)])


def pao():
    def f():
        blob("p", mat("pao", (.86, .57, .27)), [((e, 0, 0), (.038, .032, .028)) for e in (-.035, 0, .035)], voxel=.006, it=2)
        for e in (-.03, 0, .03):
            grosso(mat("pao_claro", (.95, .76, .48)), [(e - .008, -.02, .027), (e, 0, .031), (e + .008, .02, .027)], [(.004, .003)] * 3, 8)
    comida("pao", f, (.99, .9, .7), [(.075, 0, .004, .03)], [(.035, 0, .004, .034)])


def rosquinha():
    def f():
        bpy.ops.mesh.primitive_torus_add(major_radius=.036, minor_radius=.019, major_segments=40, minor_segments=18)
        bpy.context.object.data.materials.append(mat("massa", (.85, .58, .3)))
        bpy.ops.object.shade_smooth()
        malha(liso("glace", (.98, .45, .65), .2), [[(math.cos(a) * (.036 + math.cos(b) * .0202), math.sin(a) * (.036 + math.cos(b) * .0202), math.sin(b) * .0205 + .0004 - (.004 * (1 + math.sin(a * 7)) if b in (.25, math.pi - .25) else 0)) for a in [TAU * i / 48 for i in range(48)]] for b in (.25, .6, 1, 1.57, 2.1, 2.5, math.pi - .25)], True)
        for i in range(28):
            a, r = random.uniform(0, TAU), random.uniform(.026, .046)
            z = math.sqrt(max(0, .0205 ** 2 - (r - .036) ** 2)) + .001
            caixa(liso("confeito%d" % (i % 4), [(1, 1, 1), (.3, .7, 1), (1, .85, .2), (.4, .85, .4)][i % 4], .4), (.007, .0022, .0022), (math.cos(a) * r, math.sin(a) * r, z), .0006, 1, (0, 0, random.uniform(0, 180)))
    comida("rosquinha", f, (.97, .84, .58), [(.05, 0, 0, .026)], [(.012, .04, 0, .03), (.012, -.04, 0, .03)])


def algodao_doce():
    for k, teto in enumerate((1, .075, .03)):   # cada mordida leva um andar
        clear()
        lathe(mat("palito", (.95, .92, .85)), [(0, -.16), (.006, -.16), (.009, -.02), (.008, .02), (0, .02)], steps=14)
        random.seed(2)
        c = [((math.cos(a) * r, math.sin(a) * r, z), (q, q, q * .9)) for a, r, z, q in [(random.uniform(0, TAU), random.uniform(.01, .045), random.uniform(-.02, .11), random.uniform(.03, .048)) for _ in range(26)] if z < teto]
        blob("p", liso("algodao", (1, .62, .8), .95), c, voxel=.008, it=1)
        blob("q", liso("algodao2", (.65, .85, 1), .95), [((x * .8, y * .8, z + (.075 if not k else .02)), (a * .72, b * .72, d * .72)) for (x, y, z), (a, b, d) in c[:14]], voxel=.008, it=1)
        sai("algodao_doce" + ("_%d" % k if k else ""))


def pipoca():
    clear()
    random.seed(7)
    n = 12
    for k in range(n):
        a, b = TAU * k / n, TAU * (k + 1) / n
        malha(liso("papel%d" % (k % 2), (.88, .12, .12) if k % 2 else (.98, .96, .92), .6), [[(math.cos(t) * r, math.sin(t) * r, z) for t in (a, (a + b) / 2, b)] for r, z in ((.038, -.07), (.052, .035), (.049, .035), (.036, -.066))])
    lathe(mat("papel1", (.98, .96, .92)), [(0, -.069), (.038, -.069)], steps=24)
    for k in range(46):
        a, r = random.uniform(0, TAU), .046 * random.random() ** .5
        p = (math.cos(a) * r, math.sin(a) * r, .034 + (.05 - r) * .55)
        for q in range(3):
            ball(liso("milho%d" % (k % 2), (1, .95, .78) if k % 2 else (1, .87, .5), .8), tuple(v + random.uniform(-.005, .005) for v in p), random.uniform(.006, .009), seg=8)
    sai("pipoca")


def _banana(a, b, n=18):
    P = suave([(-.085, 0, .03), (-.05, 0, -.008), (0, 0, -.022), (.05, 0, -.008), (.085, 0, .03)], 6)
    i0, i1 = int(a * (len(P) - 1)), int(b * (len(P) - 1))
    return P[i0:i1 + 1], len(P)


def _gomo(P, a, tot, r=.0185):
    return [r * max(.28, math.sin(math.pi * min(1, max(0, (i + a) / tot * .92 + .04)))) ** .5 for i in range(len(P))]


def banana():
    cores = lambda: (clear(), liso("banana", (1, .84, .18), .45), mat("casca", (.3, .18, .1)), liso("miolo_banana", (1, .96, .78), .6))[1:]
    am, po, mi = cores()
    P, t = _banana(0, 1)
    grosso(am, P, _gomo(P, 0, t), 10)
    grosso(po, suave([(.083, 0, .028), (.092, 0, .04), (.1, 0, .056)], 4), [.0065] * 9, 8)
    ball(po, (-.087, 0, .033), .008, seg=10)
    sai("banana")
    for k, ate in ((1, .82), (2, .6)):
        am, po, mi = cores()
        P, t = _banana(.05, ate)
        grosso(mi, P, _gomo(P, 1, t, .0155), 12)
        P, t = _banana(0, .45)
        grosso(am, P, _gomo(P, 0, t), 10)
        ball(po, (-.087, 0, .033), .008, seg=10)
        c = P[-1]
        for q in range(4):   # as tiras da casca caídas
            a = TAU * q / 4 + .4
            s, v = math.sin(a), math.cos(a)
            tira(am, mi, [(c[0] + .0 + d * .5, c[1] + s * (.016 + d), c[2] + v * .016 - d * .9 + .03 * v * (d > .01)) for d in (0, .012, .028, .045)])
        sai("banana_%d" % k)
    # casca aberta no chão: quatro pontas em volta do cabinho
    am, po, mi = cores()
    for q in range(4):
        a = TAU * q / 4 + .35
        c, s = math.cos(a), math.sin(a)
        tira(am, mi, suave([(c * r, s * r, z) for r, z in ((.004, .045), (.022, .034), (.04, .01), (.062, .004), (.085, .006), (.1, .014))], 4), .021)
    grosso(po, [(0, 0, .04), (.003, 0, .055), (.01, 0, .07)], [.007, .006, .0055], 8)
    sai("casca_banana")


def tira(fora, dentro, pts, larg=.013):
    """Tira de casca: amarela por fora, clara por dentro."""
    L = []
    for i, p in enumerate(pts):
        a, b = pts[max(0, i - 1)], pts[min(len(pts) - 1, i + 1)]
        d = (b[0] - a[0], b[1] - a[1])
        m = math.hypot(*d) or 1
        w = larg * math.sin(math.pi * (.32 + .66 * i / max(1, len(pts) - 1))) ** .7
        L.append(((-d[1] / m * w, d[0] / m * w), p))
    malha(fora, [[(p[0] + n[0] * t, p[1] + n[1] * t, p[2] + .003 * (1 - t * t)) for t in (-1, -.5, 0, .5, 1)] for n, p in L])
    malha(dentro, [[(p[0] + n[0] * t, p[1] + n[1] * t, p[2] - .0025 + .001 * (1 - t * t)) for t in (1, .5, 0, -.5, -1)] for n, p in L])


def copo_uisque():
    clear()
    vd, wk, ge = liso("vidro", (.82, .9, .98), .05), liso("uisque", (.75, .38, .08), .08), liso("gelo", (.92, .96, 1), .08)
    lathe(vd, [(0, 0), (.032, 0), (.034, .003), (.0385, .079), (.0365, .08), (.034, .012), (0, .012)], (0, 0, -.04), steps=36, warp=lambda v: v if v.z > .045 else gomos(9, .025)(v))
    lathe(wk, [(0, .013), (.0325, .013), (.0345, .045), (0, .045)], (0, 0, -.04), steps=24)
    for k in range(2):
        caixa(ge, (.019, .019, .019), (-.008 + k * .017, .006 * (1 - 2 * k), .007), .004, 2, (20, 30 * k, 35 + k * 40))
    sai("copo_uisque")


def copo_limonada():
    clear()
    random.seed(1)
    vd = liso("vidro", (.85, .93, 1), .05)
    lathe(vd, [(0, 0), (.027, 0), (.029, .004), (.036, .1), (.0345, .1), (.027, .008), (0, .008)], (0, 0, -.05), steps=32)
    lathe(liso("limonada", (.98, .9, .45), .1), [(0, .009), (.0268, .009), (.0325, .08), (0, .08)], (0, 0, -.05), steps=28)
    grosso(liso("canudo", (.9, .2, .2), .4), [(.012, 0, -.03), (.02, 0, .05), (.026, 0, .085)], [.0035] * 3, 8)
    lathe(liso("limao", (.75, .85, .25), .4), [(0, -.002), (.017, -.002), (.018, 0), (.017, .002), (0, .002)], (-.03, 0, .05), (0, 80, 0), steps=24)
    sai("copo_limonada")


def jarra():
    clear()
    vd = liso("vidro", (.85, .93, 1), .05)
    lathe(vd, [(0, 0), (.05, 0), (.056, .012), (.052, .13), (.044, .155), (.05, .185), (.047, .185), (.041, .155), (.048, .128), (.051, .016), (0, .008)], (0, 0, -.09), steps=36)
    lathe(liso("limonada", (.98, .9, .45), .1), [(0, .009), (.0505, .016), (.0475, .11), (0, .11)], (0, 0, -.09), steps=30)
    grosso(vd, suave([(.049, 0, .06), (.085, 0, .055), (.088, 0, -.01), (.054, 0, -.035)], 6), [.007] * 19, 10)
    sai("jarra")


def xicara():
    clear()
    xi = liso("ceramica", (.95, .93, .85), .2)
    lathe(xi, [(0, 0), (.022, 0), (.024, .004), (.034, .03), (.038, .055), (.035, .055), (.031, .03), (0, .008)], (0, 0, -.028), steps=32)
    lathe(liso("friso", (.75, .2, .2), .25), [(.0368, .042), (.0385, .05)], (0, 0, -.028), steps=32)
    lathe(liso("cafe", (.2, .1, .05), .1), [(0, .04), (.0325, .04)], (0, 0, -.028), steps=24)
    grosso(xi, suave([(.034, 0, .016), (.056, 0, .015), (.055, 0, -.008), (.032, 0, -.008)], 5), [.0045] * 16, 8)
    sai("xicara")


def amendoim():
    clear()
    random.seed(5)
    lathe(liso("ceramica", (.2, .42, .5), .15), [(0, 0), (.045, 0), (.06, .02), (.064, .034), (.058, .034), (.045, .014), (0, .01)], (0, 0, -.018), steps=36)
    for k in range(40):
        a, r = random.uniform(0, TAU), .048 * random.random() ** .5
        ball(liso("amendoim", (.82, .58, .3), .6), (math.cos(a) * r, math.sin(a) * r, .003 + random.uniform(0, .01)), (.009, .006, .006), (0, 0, random.uniform(0, 180)), seg=8)
    sai("amendoim")


def _olho(x, y, z, r=.011):
    ball(liso("olho", (.03, .03, .04), .1), (x, y, z), r, seg=14)
    ball(liso("brilho", (1, 1, 1), .1), (x + r * .3, y - r * .8, z + r * .4), r * .3, seg=8)


def _costura(m, pts):
    fio(m, pts, .0016, 5)


def pelucia(nome, cor, claro, orelhas, focinho):
    clear()
    p, c = mat("tecido_pelucia", cor), mat("tecido_claro", claro)
    pr = mat("linha", tuple(v * .45 for v in cor))
    ball(p, (0, 0, -.045), (.062, .055, .066), seg=28)
    ball(c, (0, -.0165, -.045), (.045, .042, .05), seg=24)
    ball(p, (0, 0, .052), (.066, .06, .058), seg=32)
    for s in (-1, 1):
        ball(p, (s * .062, -.018, -.03), (.022, .024, .04), (0, 35 * s, 0), seg=18)
        ball(p, (s * .04, -.05, -.095), (.026, .036, .024), seg=18)
        ball(c, (s * .04, -.082, -.095), (.017, .007, .016), seg=14)
        _olho(s * .025, -.053, .066)
        orelhas(s, p, c)
    focinho(p, c, pr)
    _costura(pr, [(0, -.0585 * math.cos(t), .052 + .0585 * math.sin(t)) for t in [.55 + i * .1 for i in range(9)]])
    lathe(liso("fita", (.85, .15, .2), .5), [(.04, -.004), (.047, 0), (.04, .004)], (0, 0, .004), steps=28)
    for s in (-1, 1):
        ball(liso("fita", (.85, .15, .2), .5), (s * .016, -.047, .004), (.015, .006, .009), (0, 20 * s, 0), seg=12)
    sai(nome)


def pelucia_urso():
    def o(s, p, c):
        ball(p, (s * .047, .004, .1), (.022, .014, .022), seg=18)
        ball(c, (s * .047, -.006, .1), (.013, .008, .013), seg=14)
    def f(p, c, l):
        ball(c, (0, -.052, .04), (.026, .02, .02), seg=20)
        ball(liso("nariz", (.12, .07, .06), .2), (0, -.071, .048), (.01, .006, .007), seg=14)
        _costura(l, [(0, -.0725, .04), (0, -.072, .032), (.008, -.069, .028)])
    pelucia("pelucia_urso", (.72, .47, .25), (.95, .85, .66), o, f)


def pelucia_sapo():
    def o(s, p, c):
        ball(p, (s * .032, -.012, .105), (.022, .02, .021), seg=18)
        ball(liso("branco", (1, 1, 1), .3), (s * .032, -.026, .108), (.015, .009, .015), seg=14)
        _olho(s * .032, -.034, .108, .008)
    def f(p, c, l):
        _costura(l, [(math.sin(t) * .04, -.058 * math.cos(t * .7), .035 - .012 * math.cos(t)) for t in [-1.1 + i * .2 for i in range(12)]])
        for s in (-1, 1):
            ball(liso("bochecha", (1, .55, .6), .6), (s * .045, -.043, .04), (.009, .005, .007), seg=10)
    pelucia("pelucia_sapo", (.38, .72, .3), (.85, .95, .6), o, f)


def pelucia_coelho():
    def o(s, p, c):
        ball(p, (s * .025, .004, .138), (.016, .012, .046), (0, 10 * s, 0), seg=18)
        ball(c, (s * .025, -.006, .138), (.009, .006, .034), (0, 10 * s, 0), seg=14)
    def f(p, c, l):
        for s in (-1, 1):
            ball(c, (s * .011, -.055, .038), (.014, .011, .012), seg=16)
        ball(liso("nariz", (1, .5, .6), .3), (0, -.066, .048), (.007, .005, .005), seg=12)
        caixa(liso("branco", (1, 1, 1), .3), (.012, .004, .011), (0, -.062, .024), .001, 2)
    pelucia("pelucia_coelho", (.95, .72, .82), (1, .96, .97), o, f)


def pelucia_polvo():
    clear()
    p, c = mat("tecido_pelucia", (.5, .35, .8)), mat("tecido_claro", (.85, .75, 1))
    ball(p, (0, 0, .03), (.07, .066, .07), seg=32)
    for k in range(8):
        a = TAU * k / 8 + .39
        q, s = math.cos(a), math.sin(a)
        grosso(p, suave([(q * .035, s * .035, -.01), (q * .062, s * .062, -.045), (q * .085, s * .085, -.062), (q * .105, s * .105, -.045)], 5), [.022 - .0009 * i for i in range(16)], 12)
        for r, z in ((.066, -.068), (.084, -.079)):
            ball(c, (q * r, s * r, z), .006, seg=8)
    for s in (-1, 1):
        _olho(s * .026, -.061, .04, .012)
        ball(liso("bochecha", (1, .55, .7), .6), (s * .045, -.05, .02), (.01, .005, .007), seg=10)
    _costura(mat("linha", (.2, .1, .35)), [(math.sin(t) * .012, -.0665, .022 - .008 * math.cos(t)) for t in [-1.3 + i * .26 for i in range(11)]])
    sai("pelucia_polvo")


def pelucia_abacaxi():
    clear()
    p, c = mat("tecido_pelucia", (1, .76, .2)), mat("tecido_folha", (.3, .65, .28))
    ball(p, (0, 0, -.02), (.062, .058, .082), seg=32)
    l = mat("linha", (.75, .45, .1))
    for s in (-1, 1):
        for k in range(6):
            _costura(l, [(math.cos(a) * .0632 * math.cos(b), math.sin(a) * .0592 * math.cos(b), -.02 + .0832 * math.sin(b)) for a, b in [(k * TAU / 6 + s * t * 1.6, t) for t in [-1.2 + i * .15 for i in range(17)]]])
    for k in range(11):
        a = k * 2.4
        r = .012 + .003 * (k % 3)
        ball(c, (math.cos(a) * r * 1.6, math.sin(a) * r * 1.6, .085 - k * .001), (.011, .006, .034), (math.degrees(-math.sin(a) * .5), math.degrees(math.cos(a) * .5), math.degrees(a)), seg=12)
    for s in (-1, 1):
        _olho(s * .023, -.055, -.005, .011)
        caixa(liso("oculos", (.05, .05, .06), .1), (.034, .008, .024), (s * .023, -.062, -.004), .005, 3)
    caixa(liso("oculos", (.05, .05, .06), .1), (.02, .005, .005), (0, -.064, .002), .001, 2)
    sai("pelucia_abacaxi")


TUDO = {f.__name__: f for f in (maca, maca_verde, laranja, pao, rosquinha, algodao_doce, pipoca, banana, copo_uisque, copo_limonada, jarra, xicara, amendoim,
    pelucia_urso, pelucia_sapo, pelucia_coelho, pelucia_polvo, pelucia_abacaxi)}
if __name__ == "__main__":
    quais = " ".join(sys.argv[sys.argv.index("--") + 1:]).replace(",", " ").split() if "--" in sys.argv else []
    for k, f in TUDO.items():
        if not quais or k in quais:
            f()
