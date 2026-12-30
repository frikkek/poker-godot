"""As cadeiras na medida dos bonecos: encosto baixo (até o ombro) e VÃO aberto entre o assento e o encosto, por onde o rabo passa.
Uso: "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_cadeiras.py [-- cadeira casa_cadeira rest_cadeira pavio_cadeira]
Saída: poker/assets/models/<nome>.glb (mesa de jogo, topo da almofada a ALTO) e <nome>_b.glb (salão, topo a BAIXO). Frente = -Y.
Medidas (m), com o quadril do boneco em y = -0,03: frente do assento -0,20; encosto a 0,20 do quadril; vão de 0,17; encosto até 0,42 acima do assento.
Referência: cadeiras vitorianas de encosto aberto ("balloon back"), bistrô de madeira vergada e cadeira de fazenda.
"""
import math
import os
import random
import sys
import bpy
import bmesh
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from blender_cabecas import ball, clear, lathe, mat, ring, tube
from blender_estofados import LATAO, MADEIRA, almofada, caixa, grosso, malha, save, suave
from blender_pavio import liso, metal

ALTO, BAIXO = 0.50, 0.262
F, T, L = -0.20, 0.165, 0.25     # frente, trás e meia largura do assento
CAI = 8                          # graus que o encosto deita


def em_pe(faz, c, graus=CAI):
    """O que "faz" desenhar deitado (x, y para cima, z para a frente) fica em pé em c, deitado "graus" para trás."""
    antes = set(bpy.data.objects)
    faz()
    m = Matrix.Translation(c) @ Matrix.Rotation(math.radians(90 - graus), 4, "X")
    for o in set(bpy.data.objects) - antes:
        o.data.transform(m @ o.matrix_world)
        o.matrix_world = Matrix.Identity(4)


def contorno(a, b, n, k=48):
    """Superelipse a x b (meias medidas)."""
    sai = []
    for i in range(k):
        t = 2 * math.pi * i / k
        c, s = math.cos(t), math.sin(t)
        r = (abs(c) ** n + abs(s) ** n) ** (-1 / n)
        sai.append((a * c * r, b * s * r))
    return sai


def chapa(m, a, b, n, z0, z1, quina=0.006):
    """Placa arredondada de z0 a z1."""
    ct = contorno(1, 1, n)
    malha(m, [[(x * (a - e), y * (b - e), z) for x, y in ct] for e, z in ((quina, z0), (0, z0 + quina), (0, z1 - quina), (quina, z1))], True, True)


def assento(md, h, a, b, n, y=0.0, alto=0.05):
    antes = set(bpy.data.objects)
    chapa(md, a, b, n, h - alto, h)
    for o in set(bpy.data.objects) - antes:
        o.data.transform(Matrix.Translation((0, y, 0)))


MEIO, FUNDO = (F + T) / 2, (T - F) / 2


def cadeira(h):
    """Mesas de jogo: balão de madeira entalhada, veludo com botões, pés de cabriolé."""
    t, v = mat("veludo", (0.52, 0.09, 0.15)), mat("veludo_vivo", (0.32, 0.055, 0.09))
    lt, md = mat("latao", LATAO), mat("madeira", MADEIRA)
    assento(md, h - 0.045, L, FUNDO, 4.5, MEIO, 0.055)
    almofada(t, v, (L * 2 - 0.012, FUNDO * 2 - 0.012, 0.062), (0, MEIO, h - 0.04), 0.009, 4.5)
    for x, y in contorno(L + 0.002, FUNDO + 0.002, 4.5, 44):
        if y < FUNDO * 0.9:
            ball(lt, (x, y + MEIO, h - 0.062), 0.0062, seg=8)
    meia = suave([(-0.205, 0.15, h - 0.1), (-0.204, 0.172, h + 0.02), (-0.2, 0.196, h + 0.11), (-0.222, 0.216, h + 0.21), (-0.238, 0.234, h + 0.31), (-0.2, 0.25, h + 0.39), (-0.1, 0.257, h + 0.418), (0, 0.259, h + 0.424)], 7)
    n = len(meia)
    raio = [(0.0175 + 0.007 * math.sin(math.pi * i / (n - 1)) ** 2, 0.021) for i in range(n)]
    grosso(md, meia + [Vector((-p.x, p.y, p.z)) for p in reversed(meia[:-1])], raio + raio[-2::-1])
    grosso(md, suave([(-0.206, 0.203, h + 0.162), (-0.1, 0.207, h + 0.174), (0, 0.208, h + 0.179), (0.1, 0.207, h + 0.174), (0.206, 0.203, h + 0.162)], 5), [(0.014, 0.012)] * 21)
    for s in (-1, 1):   # voluta onde o balão encontra a travessa
        lathe(md, [(0, 0.022), (0.014, 0.021), (0.024, 0.012), (0.026, 0), (0.024, -0.014), (0, -0.022)], (s * 0.204, 0.2, h + 0.148), (90, 0, 0), steps=22)
        lathe(lt, [(0, 0.028), (0.007, 0.027), (0.01, 0.02), (0, 0.019)], (s * 0.204, 0.2, h + 0.148), (90, 0, 0), steps=16)
    for k in range(-2, 3):   # conchinha no alto
        a = k * 0.42
        grosso(md, [(math.sin(a) * 0.01, 0.243, h + 0.418), (math.sin(a) * 0.036, 0.241, h + 0.42 + math.cos(a) * 0.026), (math.sin(a) * 0.05, 0.246, h + 0.42 + math.cos(a) * 0.037)], [0.006, 0.0095, 0.005], 10)
    ball(lt, (0, 0.234, h + 0.42), (0.013, 0.009, 0.013), seg=14)

    def pad():
        chapa(md, 0.196, 0.112, 2.9, -0.022, -0.004)
        almofada(t, v, (0.384, 0.216, 0.036), (0, 0, 0.008), 0.014, 2.9)
        for x, y in ((-0.105, 0), (0, 0), (0.105, 0), (-0.053, 0.052), (0.053, 0.052), (-0.053, -0.052), (0.053, -0.052)):
            ball(lt, (x, y, 0.0375 - 0.18 * x * x), (0.0095, 0.0095, 0.006), seg=12)
    em_pe(pad, (0, 0.232, h + 0.29))
    b = h - 0.1   # onde os pés começam
    for s in (-1, 1):
        pf = suave([(s * 0.205, F + 0.045, b + 0.03), (s * 0.224, F + 0.02, b * 0.84), (s * 0.222, F + 0.018, b * 0.66), (s * 0.2, F + 0.042, b * 0.36), (s * 0.198, F + 0.044, b * 0.16), (s * 0.212, F + 0.03, 0.02)], 6)
        rs = [0.03, 0.034, 0.028, 0.019, 0.0165, 0.021]
        grosso(md, pf, [rs[min(i // 6, 5)] + (rs[min(i // 6 + 1, 5)] - rs[min(i // 6, 5)]) * (i % 6) / 6 for i in range(len(pf))])
        ball(lt, (s * 0.213, F + 0.028, 0.019), (0.025, 0.025, 0.019), seg=14)
        tr = suave([(s * 0.203, 0.15, b + 0.05), (s * 0.2, 0.155, b * 0.66), (s * 0.202, 0.172, b * 0.33), (s * 0.208, 0.2, 0.02)], 6)
        grosso(md, tr, [0.025 - 0.008 * i / (len(tr) - 1) for i in range(len(tr))])
        lathe(lt, [(0, 0.04), (0.02, 0.04), (0.022, 0.0), (0, 0.0)], (s * 0.208, 0.199, 0), steps=14)
        grosso(md, suave([(s * 0.2, F + 0.044, b * 0.37), (s * 0.188, 0.0, b * 0.42), (s * 0.201, 0.17, b * 0.37)], 6), [0.0105] * 13)
    grosso(md, suave([(-0.189, 0.0, b * 0.42), (0, 0.0, b * 0.45), (0.189, 0.0, b * 0.42)], 6), [0.0105 + 0.006 * math.sin(math.pi * i / 12) for i in range(13)])


def casa_cadeira(h):
    """Cozinha e quartos: cadeira de fazenda com travessa entalhada em cima, fusos curtos e almofada com vivo."""
    d, t, lt = mat("madeira", (0.42, 0.22, 0.11)), mat("tecido_assento", (.8, .25, .2)), metal("latao", LATAO, .28)
    assento(d, h - 0.045, L - 0.004, FUNDO, 5, MEIO, 0.036)
    almofada(t, mat("tecido_vivo", (.95, .75, .4)), (L * 2 - 0.05, FUNDO * 2 - 0.04, 0.062), (0, MEIO, h - 0.038), 0.007, 4)
    b = h - 0.08
    y_ = lambda z: 0.163 + max(0.0, z) * 0.17 + 0.012
    for s in (-1, 1):
        perfil = [(.013, 0), (.019, .02), (.014, .08), (.018, .12), (.025, .3), (.02, .44), (.027, .48), (.027, .52), (.018, .56), (.023, .8), (.026, .9), (.026, 1), (0, 1)]
        lathe(d, [(r, z * b) for r, z in perfil], (s * .205, F + .04, 0), steps=22)
        grosso(d, suave([(.212 * s, .205, 0), (.203 * s, .165, b * .5), (.202 * s, .155, b), (.206 * s, y_(.08), h + .08), (.216 * s, y_(.24), h + .24), (.218 * s, y_(.37), h + .37)], 7), [(.0175, .0195)] * 36, 14)
        lathe(d, [(.018, 0), (.024, .008), (.022, .024), (.01, .034), (.012, .04), (0, .046)], (.218 * s, y_(.37), h + .365), (-CAI, 0, 0), steps=20)
        tube(d, [(.205 * s, F + .04, b * .4), (.204 * s, .17, b * .4)], .0105)
    tube(d, [(-.205, -.02, b * .4), (.205, -.02, b * .4)], .0105)
    arco = lambda u: .022 * (1 - u * u)   # as travessas abraçam as costas
    n = 18
    cima, baixo = [], []
    for i in range(n + 1):
        u = i / n * 2 - 1
        baixo.append((u, .285 + .012 * math.cos(u * math.pi)))
        cima.append((u, .37 + .045 * math.cos(u * math.pi / 2) ** 2 + .008 * math.cos(u * math.pi * 3)))
    quadro = lambda dy: [(u * .212, y_(z) + dy + arco(u), h + z) for u, z in baixo + cima[::-1]]
    malha(d, [quadro(-.013), quadro(.013)], True, True)
    tube(d, [(u / 6 * .208, y_(.185) + arco(u / 6), h + .185) for u in range(-6, 7)], .0135)
    for k in range(6):
        u = -.72 + k * .288
        P = [(u * .21, y_(z) + arco(u), h + z) for z in (.18, .21, .24, .27, .3)]
        grosso(d, P, [.007, .010, .0125, .010, .007], 12)
    for s in (-1, 1):
        grosso(lt, suave([(0, y_(.36) + .006, h + .35), (.035 * s, y_(.36) + .005, h + .362), (.065 * s, y_(.36) + .003, h + .345), (.095 * s, y_(.36), h + .352)], 5), [.0048 - .0002 * i for i in range(16)], 8)


def rest_cadeira(h):
    """Bistrô: madeira vergada, assento redondo de veludo, arco duplo baixo com palhinha no meio."""
    md, ve, la = mat("madeira", (.3, .13, .06)), mat("veludo", (.5, .06, .1)), metal("latao", (.95, .78, .45), .28)
    assento(md, h - .038, L - .004, FUNDO + .012, 2.6, MEIO, .036)
    almofada(ve, mat("veludo_vivo", (.32, .05, .08)), (L * 2 - .03, FUNDO * 2, .052), (0, MEIO, h - .034), .008, 2.6)
    for x, y in contorno(L - .003, FUNDO + .013, 2.6, 40):
        ball(la, (x, y + MEIO, h - .054), .0052, seg=8)
    b = h - .06
    for s in (-1, 1):
        grosso(md, suave([(s * .175, F + .06, b), (s * .19, F + .035, b * .5), (s * .205, F + .015, 0)], 6), [.0165 - .0003 * i for i in range(13)], 12)
        grosso(md, suave([(s * .17, .12, b), (s * .182, .15, b * .5), (s * .195, .19, 0)], 6), [.0165 - .0003 * i for i in range(13)], 12)
    arco = [(-.196, .11, h - .05), (-.205, .165, h + .05), (-.215, .2, h + .16), (-.21, .226, h + .28), (-.15, .246, h + .385), (0, .254, h + .42)]
    arco += [(-x, y, z) for x, y, z in arco[-2::-1]]
    tube(md, suave(arco, 6), .0165)
    dentro = [(-.14, .213, h + .185), (-.165, .226, h + .25), (-.12, .24, h + .345), (0, .247, h + .372), (.12, .24, h + .345), (.165, .226, h + .25), (.14, .213, h + .185), (0, .209, h + .172)]
    P = suave(dentro + dentro[:1], 6)
    tube(md, P, .0115)
    for s in (-1, 1):
        tube(md, [(s * .214, .205, h + .19), (s * .15, .218, h + .2)], .0095)
    pal = mat("palhinha", (.86, .68, .4))
    for k in range(-5, 6):   # palhinha trançada
        x = k * .026
        m = .16 * math.sqrt(max(0, 1 - (x / .165) ** 2))
        if m > .03:
            for a in (-1, 1):
                z0, z1 = -.085 * m / .16, .085 * m / .16
                tube(pal, [(max(-.155, min(.155, x + a * z0 * .7)), .228 + z0 * .17, h + .275 + z0), (max(-.155, min(.155, x + a * z1 * .7)), .228 + z1 * .17, h + .275 + z1)], .0036)
    tube(md, [(math.cos(math.tau * k / 40) * .183, math.sin(math.tau * k / 40) * .155 - .005, b * .48) for k in range(41)], .0105)
    ball(la, (0, .24, h + .42), (.014, .012, .014), seg=14)


def pavio_cadeira(h):
    """Pavio Curto: cano de ferro com joelhos, assento de caixote com couro remendado, meia tampa de barril furada de chumbo no encosto."""
    w, w2, w3 = mat("madeira", (.3, .16, .08)), mat("madeira_escura", (.17, .085, .045)), mat("madeira", (.24, .12, .06))
    fg, fe, la = metal("ferrugem", (.3, .13, .07), .7), metal("ferro", (.17, .165, .17), .45), metal("latao", (.6, .42, .18), .35)
    couro, furo = mat("couro", (.2, .075, .04)), liso("furo", (.012, .01, .01), .95)
    random.seed(21)
    b = h - .09
    for s in (-1, 1):
        x = s * .222
        tube(fg, suave([(x, F + .03, 0), (x, F + .03, b * .6), (x, F + .034, b - .02), (x, F + .07, b), (x, .1, b), (x, .16, b)], 3), .019)
        tube(fg, suave([(s * .212, .2, 0), (s * .217, .172, b * .6), (x, .168, b), (s * .224, .19, h + .1), (s * .226, .222, h + .3), (s * .222, .237, h + .37)], 4), .0195)
        for y, z, r in ((F + .03, b * .82, 0), (F + .03, b * .3, 0), (.17, b * .9, 0), (.192, h + .1, -CAI)):
            ring(fe, (x, y, z), .022, .0085, (r, 0, 0))
        ball(fe, (s * .222, .237, h + .37), (.026, .026, .02), seg=14)
        for y in (F + .03, .2):
            lathe(fe, [(0, 0), (.032, 0), (.034, .01), (.025, .018), (.022, .026), (0, .026)], (x if y < 0 else s * .212, y, 0), steps=20)
        tube(fg, [(x, F + .03, b * .3), (s * .215, .188, b * .3)], .0125)
    tube(fg, [(-.22, -.01, b * .3), (.22, -.01, b * .3)], .0125)
    for k in range(4):
        caixa(w if k % 2 else w3, (.49, .088, .022), (random.uniform(-.005, .005), F + .048 + k * .0915, h - .062), .006, rot=(0, random.uniform(-.8, .8), 0))
    almofada(couro, mat("couro_vivo", (.12, .045, .025)), (.44, .33, .05), (0, MEIO, h - .031), .008, 4.5)
    for x, y in contorno(.226, .171, 4.5, 26):
        ball(la, (x, y + MEIO, h - .035), .0075, seg=10)
    caixa(mat("couro", (.3, .13, .06)), (.12, .1, .006), (.09, -.07, h - .001), .003, rot=(0, 0, 14))
    r = math.radians(14)
    for k in range(8):
        a = k / 8 * math.tau
        x, y = .058 * max(-1, min(1, 1.4 * math.cos(a))), .048 * max(-1, min(1, 1.4 * math.sin(a)))
        caixa(liso("linha", (.7, .6, .42), .9), (.016, .004, .004), (.09 + x * math.cos(r) - y * math.sin(r), -.07 + x * math.sin(r) + y * math.cos(r), h + .002), 0, rot=(0, 0, math.degrees(a)))

    def tampa():   # tampa de barril cortada: três tábuas deitadas num oval com aro
        A, B = .215, .115
        for k in range(4):
            y0, y1 = -B + k * B / 2 + .003, -B + (k + 1) * B / 2 - .003
            lado = [(A * (1 - abs(y / B) ** 3) ** (1 / 3), y) for y in [y0 + (y1 - y0) * i / 8 for i in range(9)]]
            ct = lado + [(-x, y) for x, y in reversed(lado)]
            malha((w, w3, w2, w)[k], [[(x * e, y, z) for x, y in ct] for e, z in ((.985, -.012), (1, -.008), (1, .008), (.985, .012))], True, True)
        aro = contorno(A + .004, B + .004, 3, 48)
        tube(fe, [(x, y, 0) for x, y in aro + aro[:1]], .0135)
        for x in (-.12, .12):
            caixa(w2, (.045, .2, .016), (x, 0, -.02), .004)
            for y in (-.075, -.025, .03, .078):
                ball(fe, (x, y, .013), (.008, .008, .005), seg=10)
        for x, y in ((.05, .05), (.085, .02), (.03, -.005), (.07, -.035), (.005, .035), (.1, .06), (-.02, -.03)):
            ball(furo, (x, y, .0115), (.0105, .0105, .003), seg=12)
    em_pe(tampa, (0, .222, h + .285))
    for s in (-1, 1):
        for z in (.23, .335):
            tube(fe, [(s * .224, .205 + (z - .2) * .16, h + z), (s * .195, .212 + (z - .2) * .16, h + z)], .009)
    tube(couro, [(-.24, .185, h + .1), (-.255, .1, h + .02), (-.25, -.02, h - .05), (-.244, -.08, h - .075)], .011)
    ring(la, (-.252, .03, h - .02), .02, .004, (0, 90, 0))
    for k in range(6):
        ring(fe, (.248, -.06 + .02 * k, b - .03 - .04 * math.sin(math.pi * (k + .5) / 6)), .013, .0036, (0 if k % 2 else 90, 0, 0))


if __name__ == "__main__":
    q = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["cadeira", "casa_cadeira", "rest_cadeira", "pavio_cadeira"]
    for nome in q:
        for h, fim in ((ALTO, ""), (BAIXO, "_b")):
            clear()
            globals()[nome](h)
            save(nome + fim)
