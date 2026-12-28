"""Esqueletos das ondas (Noite dos Ossos): cada osso é um modelo com o eixo na junta, para o jogo mexer e espalhar pelo chão.
  "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_ossos.py -- [nomes]
Saída: poker/assets/models/arena_osso_<peça>.glb e arena_caixao.glb. Frente = -z."""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_arena as A
from mathutils import Matrix, Vector
A.LISOS.update({"osso": (.93, .87, .72), "osso_b": (.80, .72, .56), "osso_fundo": (.10, .07, .08), "acende_olho": (1, .55, .12), "forro": (.45, .05, .12)})
bola, cil, cx, viga, torno, TAU = A.bola, A.cil, A.cx, A.viga, A.torno, math.tau


def tubo(m, pts, r0, r1=None, n=6, nos=True):
    """Osso curvo: passa pelos pontos, com o raio indo de r0 a r1."""
    r1 = r0 if r1 is None else r1
    for i in range(len(pts) - 1):
        a, b = r0 + (r1 - r0) * i / (len(pts) - 1), r0 + (r1 - r0) * (i + 1) / (len(pts) - 1)
        cil(m, pts[i], pts[i + 1], a, b, n)
        if i and nos:
            bola(m, pts[i], a, n)


def osso(m, a, b, r, no0, no1, n=8):
    """Osso comprido: fino no meio, com dois nós em cada ponta."""
    a, b = Vector(a), Vector(b)
    m1, m2 = a.lerp(b, .22), a.lerp(b, .78)
    cil(m, a, m1, no0 * .8, r, n)
    cil(m, m1, m2, r, r, n)
    cil(m, m2, b, r, no1 * .8, n)
    for p, q in ((a, no0), (b, no1)):
        for s in (-1, 1):
            bola(m, p + Vector((s * q * .55, 0, 0)), q, n)


def cranio():   # eixo na nuca (base do pescoço); 0,42 de altura
    n, k, vs = 18, 12, []
    for i in range(k + 1):
        a = math.pi * i / k
        for j in range(n):
            b = TAU * j / n
            x, y, z = math.sin(a) * math.cos(b), math.cos(a), math.sin(a) * math.sin(b)
            larg = .205 if y > -.2 else .205 - .075 * min(1, (-.2 - y) / .6)   # afina nas maçãs do rosto
            z2 = z * (.215 if z > 0 else .205)
            if z < 0 and y < -.15:
                z2 += .012
            vs.append((x * larg, .235 + y * .185, -.01 + z2))
    A.O.poe("osso", vs, [(i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j) for i in range(k) for j in range(n)])
    for s in (-1, 1):   # órbitas fundas, com aro e brasa dentro
        c = Vector((s * .083, .235, -.196))
        d = Vector((s * .28, .02, -1)).normalized()
        cil("osso_fundo", c - d * .03, c + d * .006, .062, .058, 14)
        x = d.orthogonal().normalized()
        y = d.cross(x)
        aro = [c + d * .004 + (x * math.cos(TAU * i / 14) + y * math.sin(TAU * i / 14)) * .062 for i in range(15)]
        tubo("osso", aro, .0125, n=5)
        bola("acende_olho", c + d * .004, .024, 10)
        viga("osso", (s * .03, .305, -.2), (s * .15, .318 , -.165), .035, .026, .01)   # sobrancelha brava
        bola("osso", (s * .135, .15, -.135), (.045, .034, .05), 8)      # maçã do rosto
    A.O.poe("osso_fundo", [(-.024, .152, -.214), (.024, .152, -.214), (0, .2, -.219), (-.024, .152, -.16), (.024, .152, -.16), (0, .2, -.16)], [(0, 1, 2), (3, 5, 4), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)])
    cx("osso", (0, .1, -.15), (.17, .055, .1), q=.02)                    # maxilar de cima
    for i in range(6):
        x = (i - 2.5) * .026
        cx("osso", (x, .066, -.2 + abs(x) * .28), (.022, .036, .02), x * 260, q=.005)
    viga("osso_fundo", (.05, .40, -.09), (.085, .355, -.135), .006, .02, 0)   # rachadura
    viga("osso_fundo", (.085, .355, -.135), (.06, .345, -.16), .006, .02, 0)
    cil("osso_b", (0, .0, .015), (0, .07, .01), .036, .045, 8)


def queixo():   # eixo na dobradiça, ao lado da orelha
    pts = [(-.125, .02, 0), (-.122, -.055, -.02), (-.085, -.095, -.105), (0, -.1, -.14), (.085, -.095, -.105), (.122, -.055, -.02), (.125, .02, 0)]
    tubo("osso", pts, .022, n=8)
    cx("osso", (0, -.1, -.135), (.09, .045, .04), q=.015)
    for i in range(6):
        x = (i - 2.5) * .026
        cx("osso", (x, -.062, -.142 + abs(x) * .4), (.021, .034, .018), x * 300, q=.005)


def tronco():   # eixo na cintura; ombros em y = .42
    for i in range(9):   # espinha
        y = .02 + i * .052
        z = .045 + math.sin(i * .45) * .022
        cil("osso", (0, y - .018, z), (0, y + .018, z), .033, .033, 8)
        viga("osso_b", (0, y, z + .02), (0, y - .02, z + .07), .016, .02, .005)
    for k in range(5):   # costelas
        y = .20 + k * .052
        larg = [.115, .14, .15, .142, .115][k]
        fund = [.095, .115, .12, .11, .09][k]
        for s in (-1, 1):
            pts = [(s * larg * math.sin(a), y - .045 * math.sin(a * .5) * (1.15 - k * .1), .05 - fund * (1 - math.cos(a)) * .98) for a in [math.pi * q / 7 * .97 for q in range(8)]]
            tubo("osso", pts, .0145, .0115, 5, False)
    cx("osso", (0, .315, -.17), (.05, .19, .022), q=.01)                 # esterno
    for s in (-1, 1):
        tubo("osso", [(s * .02, .405, -.165), (s * .09, .43, -.13), (s * .175, .425, -.02)], .015, .019, 6)   # clavícula
        bola("osso", (s * .18, .42, 0), .035, 8)
        A.O.poe("osso_b", [(s * .05, .41, .1), (s * .16, .4, .075), (s * .09, .26, .105), (s * .05, .41, .12), (s * .16, .4, .095), (s * .09, .26, .125)], [(0, 1, 2), (3, 5, 4), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)])


def bacia():   # eixo na cintura (vai para baixo)
    cil("osso", (0, -.09, .05), (0, .01, .045), .03, .036, 8)
    for s in (-1, 1):
        torno_ = [(s * .02, -.03, .06), (s * .085, .0, .05), (s * .135, -.012, 0), (s * .125, -.05, -.05), (s * .07, -.09, -.065), (0, -.105, -.06)]
        tubo("osso", torno_, .026, .02, 8)
        bola("osso", (s * .1, -.06, 0), .036, 8)
        tubo("osso_b", [(s * .1, -.06, 0), (s * .07, -.125, .02), (s * .03, -.13, -.02)], .016, .014, 6)


def braco():
    osso("osso", (0, 0, 0), (0, -.2, 0), .016, .026, .024)


def antebraco():   # com a mão aberta, garras para a frente
    for s in (-1, 1):
        osso("osso", (s * .013, 0, 0), (s * .015, -.17, 0), .0095, .015, .014, 6)
    cx("osso_b", (0, -.19, 0), (.05, .03, .026), q=.01)
    for i in range(4):
        x = (i - 1.5) * .019
        c = .055 - abs(i - 1.4) * .006
        tubo("osso", [(x * .8, -.2, 0), (x * 1.5, -.25, -.004), (x * 1.8, -.25 - c, -.028), (x * 1.9, -.245 - c * 1.5, -.062)], .0085, .0055, 5)
    tubo("osso", [(-.024, -.195, 0), (-.052, -.225, -.022), (-.05, -.26, -.05)], .009, .006, 5)


def coxa():
    osso("osso", (0, 0, 0), (0, -.22, 0), .019, .03, .03)


def canela():
    osso("osso", (0, 0, 0), (0, -.2, 0), .016, .028, .02)
    cil("osso_b", (.018, -.02, .008), (.018, -.19, .008), .008, .008, 6)
    bola("osso_b", (0, .005, -.026), .017, 8)
    bola("osso", (0, -.215, .025), (.026, .024, .032), 8)
    for i in range(4):
        x = (i - 1.5) * .019
        tubo("osso", [(x * .6, -.21, 0), (x * 1.2, -.222, -.07), (x * 1.4, -.232, -.12)], .0105, .0085, 5)


def dente():   # moeda da noite: um dente de ouro
    torno("ouro", [(.02, .0), (.05, .02), (.062, .06), (.058, .1), (.03, .118), (.0, .11)], (0, 0, 0), 12)
    for s in (-1, 1):
        cil("ouro", (s * .026, .03, 0), (s * .036, -.055, 0), .026, .008, 8)


def caixao():   # sorteio de arma: caixão em pé no chão com tampa à parte ("Tampa" gira no jogo)
    P = [(-.28, 0), (-.40, .62), (-.24, 1.9), (.24, 1.9), (.40, .62), (.28, 0)]
    def placa(m, k, y0, y1):
        vs = [(x * k, y, (z - .95) * k) for y in (y0, y1) for x, z in P]
        A.O.poe(m, vs, [tuple(range(6)), tuple(range(6, 12))] + [(i, (i + 1) % 6, 6 + (i + 1) % 6, 6 + i) for i in range(6)])
    esc, t = A.veio("z", "escura"), A.veio("z", "tabua", 1)
    placa(esc, 1.0, .0, .06)
    placa("forro", .9, .06, .10)
    for i in range(6):
        a, b = P[i], P[(i + 1) % 6]
        viga(esc, (a[0], .22, a[1] - .95), (b[0], .22, b[1] - .95), .05, .36, .01)
        viga("ouro", (a[0] * 1.03, .39, (a[1] - .95) * 1.02), (b[0] * 1.03, .39, (b[1] - .95) * 1.02), .03, .03, .006)
    for s in (-1, 1):
        for z in (-.2, .45):
            tubo("ouro", [(s * .43, .2, z - .09), (s * .47, .17, z - .05), (s * .47, .17, z + .05), (s * .43, .2, z + .09)], .012, n=6)


def tampa():
    P = [(-.28, 0), (-.40, .62), (-.24, 1.9), (.24, 1.9), (.40, .62), (.28, 0)]
    # eixo na lateral esquerda; x vai de 0 a .86
    def placa(m, k, y0, y1):
        vs = [(x * k + .43, y, (z - .95) * k) for y in (y0, y1) for x, z in P]
        A.O.poe(m, vs, [tuple(range(6)), tuple(range(6, 12))] + [(i, (i + 1) % 6, 6 + (i + 1) % 6, 6 + i) for i in range(6)])
    placa(A.veio("z", "escura"), 1.05, 0, .05)
    placa(A.veio("z", "tabua"), .86, .05, .085)
    cx("ouro", (.43, .1, -.1), (.07, .03, .9), q=.008)
    cx("ouro", (.43, .1, .12), (.42, .03, .07), q=.008)
    for x, z in P:
        bola("ouro", (x * .94 + .43, .055, (z - .95) * .96), .016, 8)


PECAS = [cranio, queixo, tronco, bacia, braco, antebraco, coxa, canela, dente, caixao, tampa]
quais = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
for f in PECAS:
    if quais and f.__name__ not in quais:
        continue
    A.O = A.Obra()
    f()
    A.O.salva({"caixao": "caixao", "tampa": "caixao_tampa"}.get(f.__name__, "osso_" + f.__name__))
