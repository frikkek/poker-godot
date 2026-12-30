"""Horizontes de longe (cidade, deserto, vegas, castelo): modela em volta da câmera e fotografa em 360 graus.
Uso: blender -b --factory-startup -P tools/blender_horizonte.py -- <pasta de rascunho> nomes    e depois: python tools/junta_horizonte.py <pasta> nomes
Saem 3 passadas: cor (com a sombra dos cantos), sol (R = sol da manhã, G = sol da tarde) e dados (R = janela, G = distância)."""
import bpy, math, random, sys
from mathutils import Vector, noise

A = sys.argv[sys.argv.index("--") + 1:]
PASTA, NOMES = A[0], A[1:]
LO, HI = -3.0, 27.0            # graus acima do horizonte (iguais em shaders/horizonte.gdshaderinc)
W, H = 6144, 512
G = math.radians
OURO = (0.95, 0.66, 0.16)
QUENTE, FRIA = (1.0, 0.72, 0.34), (0.62, 0.82, 1.0)
NEON = [(1.0, 0.18, 0.42), (0.2, 0.85, 1.0), (1.0, 0.68, 0.12), (0.35, 1.0, 0.5), (0.7, 0.35, 1.0)]


class Cena:
    def __init__(s, semente):
        s.v, s.f, s.c, s.w = [], [], [], []
        s.r = random.Random(semente)
        s.sem = semente

    def face(s, pts, cor, jan=0.0):
        i = len(s.v)
        s.v += [tuple(p) for p in pts]
        s.f.append(tuple(range(i, i + len(pts))))
        s.c.append(cor)
        s.w.append(jan)

    def prisma(s, em, raio0, raio1, z0, z1, n, cor, giro=0.0, topo=True, jan=0.0, esc=(1, 1)):
        """tronco de n lados; raio1 = 0 faz uma ponta"""
        a = [giro + math.tau * (k + 0.5) / n for k in range(n)]
        p0 = [(em[0] + math.cos(t) * raio0 * esc[0], em[1] + math.sin(t) * raio0 * esc[1], z0) for t in a]
        p1 = [(em[0] + math.cos(t) * raio1 * esc[0], em[1] + math.sin(t) * raio1 * esc[1], z1) for t in a]
        for k in range(n):
            j = (k + 1) % n
            s.face([p0[k], p0[j], p1[j], p1[k]] if raio1 > 0 else [p0[k], p0[j], p1[k]], cor, jan)
        if topo and raio1 > 0:
            s.face(p1, cor, jan)

    def bola(s, em, raio, cor, esc=(1, 1, 1), n=14, jan=0.0, meia=False):
        m = n // 2
        P = lambda i, k: (em[0] + raio * esc[0] * math.sin(math.pi * i / m) * math.cos(math.tau * k / n), em[1] + raio * esc[1] * math.sin(math.pi * i / m) * math.sin(math.tau * k / n), em[2] + raio * esc[2] * math.cos(math.pi * i / m))
        for i in range(m // 2 if meia else m):
            for k in range(n):
                s.face([P(i, k), P(i + 1, k), P(i + 1, k + 1), P(i, k + 1)], cor, jan)

    def caixa(s, em, lx, ly, z0, z1, giro, cor, jan=0.0):
        c, q = math.cos(giro), math.sin(giro)
        P = [(em[0] + x * c - y * q, em[1] + x * q + y * c) for x, y in ((-lx / 2, -ly / 2), (lx / 2, -ly / 2), (lx / 2, ly / 2), (-lx / 2, ly / 2))]
        for k in range(4):
            a, b = P[k], P[(k + 1) % 4]
            s.face([(*a, z0), (*b, z0), (*b, z1), (*a, z1)], cor, jan)
        s.face([(*p, z1) for p in P], cor, jan)
        return P

    def janelas(s, P, z0, z1, dist, chance, cores, passo=None):
        """fileiras de janelas nas faces viradas para o jogador"""
        r = s.r
        t = passo or dist * 0.0062
        for k in range(4):
            a, b = Vector(P[k]), Vector(P[(k + 1) % 4])
            u = b - a
            n = Vector((u.y, -u.x)).normalized()
            if n.dot((a + b) / 2) > 0:
                continue
            nx, nz = int(u.length / (t * 1.5)), int((z1 - z0) / (t * 1.9))
            if nx < 1 or nz < 1:
                continue
            u = u / nx
            alt = (z1 - z0) / nz
            for i in range(nx):
                for j in range(nz):
                    acesa = r.random() < chance
                    p, q = a + u * (i + 0.24) + n * 0.12, a + u * (i + 0.76) + n * 0.12
                    za, zb = z0 + alt * (j + 0.28), z0 + alt * (j + 0.8)
                    cor = r.choice(cores)
                    s.face([(*p, za), (*q, za), (*q, zb), (*p, zb)], cor if acesa else (0.25, 0.33, 0.42), 1.0 if acesa else 0.25)

    def relevo(s, r0, r1, nr, na, alt, cores, freq, crista=True, sem=0.0, piso=0.0, faixa=None):
        """anel de montanhas. alt(a) = altura naquele lado; cores = [(altura relativa, cor)...]"""
        ps = []
        for i in range(nr + 1):
            k = i / nr
            rr = r0 + (r1 - r0) * k
            for j in range(na):
                a = math.tau * j / na
                p = Vector((math.sin(a) * rr, math.cos(a) * rr, 0))
                q = p * freq + Vector((sem, sem * 1.7, 3.1))
                f, amp, tot = 0.0, 1.0, 0.0
                for o in range(5):
                    n = noise.noise(q * 2 ** o + Vector((o * 7.3, 0, 0)))
                    f += amp * ((1 - abs(n) * 2) if crista else (n * 0.5 + 0.5))
                    tot += amp
                    amp *= 0.48
                f = max(0.0, f / tot)
                h = alt(a) * (f ** (1.7 if crista else 1.0)) * math.sin(math.pi * min(1.0, 0.04 + k * 0.96)) ** 0.7
                if faixa:
                    h = faixa(h, a)
                ps.append(p + Vector((0, 0, piso + h if i else -r0 * 0.05)))   # a primeira fila desce, para não ver o avesso
        mx = max(p.z for p in ps) - piso
        for i in range(nr):
            for j in range(na):
                q = [ps[i * na + j], ps[i * na + (j + 1) % na], ps[(i + 1) * na + (j + 1) % na], ps[(i + 1) * na + j]]
                for t in ((q[0], q[1], q[2]), (q[0], q[2], q[3])):
                    h = (sum(p.z for p in t) / 3 - piso) / mx + s.r.uniform(-0.03, 0.03)
                    cor = cores[0][1]
                    for lim, c in cores:
                        if h >= lim:
                            cor = c
                    m = s.r.uniform(0.92, 1.08)
                    s.face([t[0], t[2], t[1]], tuple(x * m for x in cor))
        return lambda a, rr: ps[min(nr, max(0, int((rr - r0) / (r1 - r0) * nr))) * na + int(a / math.tau * na) % na].z


def pol(graus, dist):
    return (math.sin(G(graus)) * dist, math.cos(G(graus)) * dist)


def arvore(s, em, z, t, cor, pinheiro=False):
    if pinheiro:
        for k in range(3):
            s.prisma(em, t * (0.42 - k * 0.1), 0, z + t * (0.1 + k * 0.28), z + t * (0.62 + k * 0.28), 6, cor, s.r.random(), False)
    else:
        s.bola((em[0], em[1], z + t * 0.5), t * 0.5, cor, (1, 1, s.r.uniform(0.8, 1.1)), 8)


def predio(s, em, l, z, h, d, cor, cores, chance, neon=0.0):
    r = s.r
    g = -math.atan2(em[0], em[1]) + r.choice((0, 0, 0.5, -0.45, 0.25))
    tipo = r.choice(("reto", "degrau", "degrau", "torre", "redondo", "cunha"))
    claro = tuple(min(1, x * 1.18) for x in cor)
    n = r.choice(NEON)
    if tipo == "redondo":
        s.prisma(em, l * 0.52, l * 0.52, z, z + h, 14, cor, g)
        for k in range(int(h / (d * 0.013))):
            zz = z + d * 0.013 * (k + 0.4)
            for j in range(14):
                if r.random() < 0.8:
                    t0, t1 = g + math.tau * (j + 0.6) / 14, g + math.tau * (j + 1.4) / 14
                    ac = r.random() < chance
                    q = [(em[0] + math.cos(t) * l * 0.535, em[1] + math.sin(t) * l * 0.535) for t in (t0, t1)]
                    s.face([(*q[0], zz), (*q[1], zz), (*q[1], zz + d * 0.007), (*q[0], zz + d * 0.007)], r.choice(cores) if ac else (0.25, 0.33, 0.42), 1.0 if ac else 0.25)
        s.prisma(em, l * 0.56, l * 0.56, z + h, z + h + d * 0.006, 14, claro, g)
        s.bola((em[0], em[1], z + h + d * 0.006), l * 0.42, claro, (1, 1, 0.7), 12, meia=True)
        return z + h
    P = s.caixa(em, l, l * 0.8, z, z + h, g, cor)
    s.janelas(P, z + h * 0.05, z + h * 0.97, d, chance, cores)
    s.caixa(em, l * 1.06, l * 0.86, z + h, z + h + d * 0.006, g, claro)
    if r.random() < neon:
        s.caixa(em, l * 1.08, l * 0.88, z + h + d * 0.006, z + h + d * 0.011, g, n, 1.0)
    top = z + h + d * 0.006
    if tipo in ("degrau", "torre"):
        for k in range(2 if tipo == "degrau" else 3):
            l *= 0.7
            hh = h * r.uniform(0.12, 0.24)
            P = s.caixa(em, l, l * 0.8, top, top + hh, g, cor)
            s.janelas(P, top, top + hh, d, chance, cores)
            top += hh
        if tipo == "torre":
            s.prisma(em, l * 0.55, 0, top, top + h * 0.22, 4, claro, g + math.pi / 4)
            top += h * 0.22
        s.prisma(em, d * 0.0016, d * 0.001, top, top + h * 0.2, 5, (0.3, 0.3, 0.35))
        s.bola((em[0], em[1], top + h * 0.2), d * 0.0032, (1.0, 0.12, 0.1), n=6, jan=1.0)
    elif tipo == "cunha":
        c, q = math.cos(g), math.sin(g)
        s.face([(em[0] - l / 2 * c + l * .4 * q, em[1] - l / 2 * q - l * .4 * c, top), (em[0] + l / 2 * c + l * .4 * q, em[1] + l / 2 * q - l * .4 * c, top), (em[0] + l / 2 * c - l * .4 * q, em[1] + l / 2 * q + l * .4 * c, top + l * 0.6), (em[0] - l / 2 * c - l * .4 * q, em[1] - l / 2 * q + l * .4 * c, top + l * 0.6)], claro)
        s.caixa((em[0] - q * l * .38, em[1] + c * l * .38), l, l * 0.04, top, top + l * 0.6, g, cor)
    elif r.random() < 0.5:   # caixa-d'água
        for k in range(3):
            s.prisma((em[0] + math.cos(k * 2.1) * l * 0.12, em[1] + math.sin(k * 2.1) * l * 0.12), d * 0.001, d * 0.001, top, top + l * 0.25, 4, (0.3, 0.25, 0.22))
        s.prisma(em, l * 0.19, l * 0.19, top + l * 0.22, top + l * 0.5, 9, (0.55, 0.36, 0.24))
        s.prisma(em, l * 0.22, 0, top + l * 0.5, top + l * 0.65, 9, (0.4, 0.26, 0.2))
    return top


def roda(s, graus, d, raio, z):
    """roda-gigante acesa"""
    c, a = pol(graus, d), G(graus)
    ux = (math.cos(a), -math.sin(a))
    P = lambda t, k: (c[0] + ux[0] * math.cos(t) * raio * k, c[1] + ux[1] * math.cos(t) * raio * k, z + raio * 1.12 + math.sin(t) * raio * k)
    fr = Vector((-math.sin(a), -math.cos(a), 0))
    def barra(p, q, e, cor, jan=0.0):
        p, q = Vector(p), Vector(q)
        n = (q - p).cross(fr).normalized() * e
        s.face([p - n, q - n, q + n, p + n], cor, jan)
        s.face([p - n + fr * e * 2, q - n + fr * e * 2, q + n + fr * e * 2, p + n + fr * e * 2], cor, jan)
    N = 48
    for k in range(N):
        for q in (1.0, 0.86):
            barra(P(math.tau * k / N, q), P(math.tau * (k + 1) / N, q), raio * 0.018, NEON[(k // 4) % 3], 1.0)
    for k in range(12):
        t = math.tau * k / 12
        barra(P(t, 0), P(t, 1.0), raio * 0.01, (0.92, 0.92, 0.95), 0.35)
        q = P(t, 1.08)
        s.bola((q[0], q[1], q[2] - raio * 0.05), raio * 0.085, [(0.9, 0.2, 0.25), (0.95, 0.75, 0.2), (0.2, 0.55, 0.85)][k % 3], n=8, jan=0.4)
    for x in (-0.55, 0.55):
        barra((c[0] + ux[0] * x * raio, c[1] + ux[1] * x * raio, z), P(0, 0), raio * 0.03, (0.9, 0.9, 0.93))


def porco(s, graus, d, z, t):
    """estátua dourada do porco de braços abertos em cima do morro"""
    c, a = pol(graus, d), G(graus)
    R, F = Vector((math.cos(a), -math.sin(a), 0)), Vector((-math.sin(a), -math.cos(a), 0))
    o = Vector((c[0], c[1], z))
    b = lambda x, y, h, raio, esc=(1, 1, 1), cor=OURO: s.bola(tuple(o + R * x * t + F * y * t + Vector((0, 0, h * t))), raio * t, cor, esc, 14, 0.22)
    s.prisma(c, t * 0.3, t * 0.24, z - t * 0.3, z + t * 0.16, 8, (0.75, 0.72, 0.68))
    b(0, 0, 0.42, 0.2, (1, 1, 1.45)); b(0, 0, 0.78, 0.17); b(0, 0.16, 0.76, 0.07, cor=(1.0, 0.75, 0.3))
    for x in (-1, 1):
        b(0.1 * x, 0.03, 0.94, 0.06, (0.8, 0.8, 1.5))
        for k in range(6):
            b((0.16 + k * 0.075) * x, 0, 0.57 + 0.012 * k, 0.062)
        b(0.1 * x, 0, 0.2, 0.09, (1, 1, 1.3))


def cidade(s, vegas=False):
    r = s.r
    if vegas:
        serra = [(0, (0.42, 0.28, 0.3)), (0.3, (0.52, 0.34, 0.33)), (0.6, (0.62, 0.42, 0.38))]
        s.relevo(900, 1500, 26, 900, lambda a: 330 + 90 * math.sin(a * 3 + 1), serra, 0.0022, sem=5)
        chao = lambda a, rr: 0.0
    else:
        s.relevo(1900, 3000, 28, 960, lambda a: 760 + 200 * math.sin(a * 2 + 0.6), [(0, (0.24, 0.36, 0.4)), (0.3, (0.36, 0.42, 0.48)), (0.62, (0.52, 0.55, 0.62)), (0.74, (0.93, 0.95, 1.0))], 0.0012, sem=2)
        s.relevo(1250, 1700, 18, 960, lambda a: 190 + 60 * math.sin(a * 3 + 2), [(0, (0.2, 0.36, 0.22)), (0.5, (0.27, 0.44, 0.25))], 0.002, False, sem=9)
        # montanhas de perto, com vãos por onde se vê a cidade, o porco e a ponte lá longe
        vao = lambda a, g, l: min(1.0, max(0.0, abs((math.degrees(a) - g + 180) % 360 - 180) / l - 0.55) * 1.6)
        s.relevo(430, 800, 34, 1100, lambda a: 215 * vao(a, 190, 50) * vao(a, 62, 17) * vao(a, 250, 20) * vao(a, 330, 22) * vao(a, 110, 18) + 8,
                 [(0, (0.22, 0.42, 0.2)), (0.2, (0.3, 0.46, 0.24)), (0.42, (0.45, 0.43, 0.37)), (0.6, (0.56, 0.52, 0.47)), (0.8, (0.95, 0.96, 1.0))], 0.0052, sem=23)
        # morros verdes de perto, com matinho e casinhas acesas
        def alt(a):
            g = math.degrees(a) % 360
            return 40 + 16 * math.sin(a * 4 + 1) - 30 * max(0, 1 - abs(((g - 190 + 180) % 360) - 180) / 75) - 14 * max(0, 1 - abs(((g - 62 + 180) % 360) - 180) / 22)
        chao = s.relevo(250, 460, 16, 720, alt, [(0, (0.3, 0.5, 0.2)), (0.5, (0.38, 0.58, 0.24))], 0.006, False, sem=4)
        for k in range(1500):
            a, rr = r.random() * math.tau, r.uniform(255, 420)
            em = (math.sin(a) * rr, math.cos(a) * rr)
            arvore(s, em, chao(a, rr) - 1, r.uniform(5, 10), r.choice([(0.16, 0.36, 0.17), (0.22, 0.44, 0.18), (0.13, 0.3, 0.2)]), r.random() < 0.4)
        for k in range(120):
            a, rr = r.random() * math.tau, r.uniform(262, 370)
            em, g = (math.sin(a) * rr, math.cos(a) * rr), -a + r.uniform(-0.4, 0.4)
            z, l = chao(a, rr) - 1, r.uniform(8, 12)
            P = s.caixa(em, l, l * 0.7, z, z + l * 0.62, g, r.choice([(0.93, 0.88, 0.76), (0.9, 0.7, 0.5), (0.75, 0.85, 0.88)]))
            s.janelas(P, z + l * 0.1, z + l * 0.55, rr, 0.75, [QUENTE], 1.9)
            s.prisma(em, l * 0.8, 0, z + l * 0.62, z + l * 1.05, 4, (0.72, 0.28, 0.18), g + math.pi / 4, False, esc=(1, 1))
        for k in range(40):   # o morro do porco
            c, q = pol(62, 900), k / 40
            s.prisma(c, 190 * (1 - q) + 12, 190 * (1 - q - 1 / 40) + 12, 130 * math.sin(q * math.pi / 2) - 10, 130 * math.sin((q + 1 / 40) * math.pi / 2) - 10, 40, (0.26 + 0.03 * (k % 2), 0.46, 0.22), 0, k == 39)
        for k in range(260):
            a, q = r.random() * math.tau, r.uniform(0.0, 0.85)
            arvore(s, (c[0] + math.cos(a) * (190 * (1 - q) + 12), c[1] + math.sin(a) * (190 * (1 - q) + 12)), 130 * math.sin(q * math.pi / 2) - 12, r.uniform(9, 17), r.choice([(0.16, 0.36, 0.17), (0.22, 0.44, 0.18)]))
        porco(s, 62, 900, 118, 98)
    tons = [(0.35, 0.3, 0.45), (0.5, 0.35, 0.42), (0.3, 0.36, 0.5), (0.55, 0.45, 0.42), (0.42, 0.4, 0.5)] if vegas else [(0.82, 0.62, 0.5), (0.72, 0.74, 0.78), (0.9, 0.82, 0.68), (0.55, 0.62, 0.72), (0.74, 0.5, 0.44), (0.62, 0.68, 0.66)]
    cores = [QUENTE, QUENTE, QUENTE, FRIA, (1.0, 0.85, 0.6)] + (NEON[:3] if vegas else [])
    L = 1.0 if vegas else 1.9     # quanto a cidade fica mais longe
    # o centro: prédios altos no miolo, baixando para os lados
    meios = ((190, 62, 1.0), (330, 30, 0.62), (110, 24, 0.5)) if not vegas else ((180, 80, 1.0), (330, 60, 0.8), (70, 60, 0.75))
    for m, larg, f in meios:
        for camada, (d0, d1, k0) in enumerate(((620, 760, 1.0), (440, 560, 0.7), (300, 380, 0.42))):
            n = int(larg * ((1.15 if camada < 2 else 0.85) if not vegas else (1.0, 0.75, 0.4)[camada]))
            for k in range(n):
                g = m + larg * (2 * (k + r.random()) / n - 1)
                queda = max(0.0, 1 - (abs(g - m) / larg) ** 1.6)
                if r.random() > 0.35 + 0.6 * queda:
                    continue
                d = r.uniform(d0, d1) * L
                h = d * math.tan(G((3.0 if vegas else 2.4) + (13.0 if vegas else 9.0) * f * k0 * queda * r.uniform(0.35, 1.0) ** 1.3))
                predio(s, pol(g, d), d * r.uniform(0.032, 0.062), -d * 0.02, h, d, r.choice(tons), cores, 0.5 if not vegas else 0.62, 0.12 if not vegas else 0.75)
    # torres gêmeas do ás: o cartão-postal do centro
    if not vegas:
        for g, h in ((187.5, 175), (193.5, 200)):
            em, t = pol(g, 860), G(-g)
            P = s.caixa(em, 40, 24, -10, h, t, (0.93, 0.9, 0.86))
            s.janelas(P, 4, h * 0.76, 860, 0.6, [QUENTE])
            s.caixa(em, 43, 26, h, h + 4, t, OURO, 0.5)
            o, R = Vector((*em, 0)), Vector((math.cos(G(g)), -math.sin(G(g)), 0))
            F = Vector((-math.sin(G(g)), -math.cos(G(g)), 0)) * 12.8
            esp = [(0, 13), (5, 7), (9, 1), (8, -5), (3.5, -5.5), (1.4, -3.5), (3.6, -11), (-3.6, -11), (-1.4, -3.5), (-3.5, -5.5), (-8, -5), (-9, 1), (-5, 7)] if g < 190 else [(0, 13), (9, 0), (0, -13), (-9, 0)]
            s.face([o + F + R * x * 1.35 + Vector((0, 0, h - 21 + z * 1.35)) for x, z in esp], (0.1, 0.1, 0.16) if g < 190 else (0.95, 0.12, 0.2), 0.0 if g < 190 else 1.0)
            s.prisma(em, 1.6, 0.6, h + 3, h + 34, 6, (0.7, 0.7, 0.75))
            s.bola((*em, h + 35), 2.4, (1, 0.12, 0.1), n=6, jan=1.0)
        roda(s, 160, 620, 42, 0)
        for g0 in (238, 262):   # ponte pênsil no braço de rio
            for g in (g0,):
                for dx in (-5, 5):
                    e = pol(g, 420 + dx)
                    s.caixa(e, 5, 5, -10, 62, G(-g), (0.85, 0.3, 0.2))
                s.caixa(pol(g, 420), 5, 12, 44, 48, G(-g), (0.85, 0.3, 0.2))
        ant = None
        for k in range(61):
            g = 226 + 48 * k / 60
            q = 238 if g < 250 else 262
            x = abs(g - q) / 12
            z = 62 - 40 * (1 - (1 - min(1, x)) ** 2)
            p, base = Vector((*pol(g, 420), z)), Vector((*pol(g, 420), 20))
            if ant:
                s.face([ant[0] - Vector((0, 0, .8)), p - Vector((0, 0, .8)), p + Vector((0, 0, .8)), ant[0] + Vector((0, 0, .8))], (0.9, 0.4, 0.28), 0.35)
                s.face([ant[1], base, base + Vector((0, 0, 3)), ant[1] + Vector((0, 0, 3))], (0.8, 0.35, 0.26))
                if k % 2 == 0:
                    s.prisma((p.x, p.y), 0.45, 0.45, 21, z, 4, (0.8, 0.42, 0.32))
            ant = (p, base)
    else:
        em = pol(158, 420)   # pirâmide, torre-mirante e roda-gigante
        s.prisma(em, 95, 0, -5, 92, 4, (0.16, 0.16, 0.24), G(-158) + math.pi / 4, False)
        for k in range(4):
            t = G(-158) + math.pi / 4 + math.tau * (k + .5) / 4
            p = Vector((em[0] + math.cos(t) * 95, em[1] + math.sin(t) * 95, -5))
            s.prisma((p.x, p.y), 0.1, 0.1, 0, 0.2, 3, OURO)
            q, top = p, Vector((*em, 92))
            n = (top - q).cross(Vector((em[0], em[1], 0))).normalized() * 1.3
            s.face([q - n, top - n, top + n, q + n], NEON[1], 1.0)
        s.bola((*em, 93), 5, (1, 0.95, 0.8), n=8, jan=1.0)
        em = pol(206, 460)
        s.prisma(em, 11, 5, -5, 150, 10, (0.8, 0.78, 0.82), jan=0.15)
        s.prisma(em, 8, 22, 146, 156, 16, (0.75, 0.72, 0.8)); s.prisma(em, 22.4, 22.4, 156, 161, 16, NEON[0], jan=1.0); s.prisma(em, 22, 8, 161, 170, 16, (0.75, 0.72, 0.8))
        s.prisma(em, 2, 0.4, 170, 205, 6, (0.85, 0.85, 0.9)); s.bola((*em, 206), 3, (1, 0.12, 0.1), n=6, jan=1.0)
        roda(s, 336, 330, 34, 0)
        roda(s, 92, 420, 30, 0)
    # chão até o horizonte
    s.prisma((0, 0), 1200, 1200, -14, -12, 60, (0.35, 0.45, 0.28) if not vegas else (0.3, 0.2, 0.24))


def degraus(h, a, passo=26.0):
    k = h / passo
    b = math.floor(k)
    return (b + min(1.0, (k - b) * 0.18 + max(0.0, (k - b - 0.72) / 0.28) * 0.82)) * passo


def deserto(s):
    r = s.r
    P = [(0.86, 0.48, 0.3), (0.74, 0.34, 0.22), (0.93, 0.62, 0.4), (0.66, 0.28, 0.2), (0.88, 0.54, 0.34)]
    s.relevo(1200, 2000, 24, 960, lambda a: 400 + 90 * math.sin(a * 3), [(0, (0.6, 0.42, 0.48)), (0.5, (0.7, 0.52, 0.54))], 0.0016, sem=6)

    def mesa(graus, d, raio, h, esc=1.0):
        """chapada em camadas: talude embaixo, paredão riscado e topo reto"""
        c = pol(graus, d)
        n = 64
        fase = r.random() * 9
        def anel(k, q):
            t = math.tau * k / n
            f = 1 + 0.16 * noise.noise(Vector((math.cos(t) * 1.3 + fase, math.sin(t) * 1.3, 0))) * 2 + 0.07 * noise.noise(Vector((math.cos(t) * 5, math.sin(t) * 5 + fase, 0))) * 2
            return (c[0] + math.cos(t) * raio * q * f, c[1] + math.sin(t) * raio * q * f * esc)
        cam = [(1.75, -0.05, P[4]), (1.42, 0.16, P[0]), (1.12, 0.36, P[3])]
        z = 0.36
        while z < 0.98:
            z2 = min(1.0, z + r.uniform(0.05, 0.13))
            e = 1.02 - 0.1 * z + r.uniform(-0.018, 0.018)
            cam += [(e, z + 0.004, r.choice(P)), (e - 0.004, z2, None)]
            z = z2
        for i in range(len(cam) - 1):
            cor = cam[i + 1][2] or cam[i][2]
            for k in range(n):
                a, b, e, f = anel(k, cam[i][0]), anel(k + 1, cam[i][0]), anel(k + 1, cam[i + 1][0]), anel(k, cam[i + 1][0])
                m = r.uniform(0.93, 1.05)
                s.face([(*a, cam[i][1] * h), (*b, cam[i][1] * h), (*e, cam[i + 1][1] * h), (*f, cam[i + 1][1] * h)], tuple(min(1, x * m) for x in cor))
        s.face([(*anel(k, cam[-1][0]), h) for k in range(n)], P[2])

    for g, d, raio, h, e in ((20, 700, 90, 150, .6), (33, 760, 26, 135, 1), (58, 620, 70, 92, .8), (96, 820, 150, 160, .5), (128, 560, 22, 112, 1), (136, 590, 38, 124, 1), (160, 760, 110, 120, .6),
                             (200, 640, 80, 142, .7), (214, 690, 18, 128, 1), (236, 560, 60, 70, .8), (262, 800, 170, 178, .5), (300, 600, 30, 120, 1), (311, 640, 60, 98, .8), (342, 780, 120, 128, .6)):
        mesa(g, d * 1.45, raio * 1.1, h * 1.1, e)
    # serrote de pedra vermelha mais perto, em pedaços
    s.relevo(420, 640, 24, 1000, lambda a: 4 + 120 * max(0.0, math.sin(a * 3 + 0.9)) ** 1.5, [(0, P[4]), (0.25, P[0]), (0.5, P[1]), (0.72, P[2])], 0.0062, sem=31, faixa=lambda h, a: degraus(h, a, 15.0))
    # arco de pedra
    c, a = pol(178, 560), G(178)
    ux = Vector((math.cos(a), -math.sin(a), 0))
    for k in range(29):
        t = math.pi * k / 28
        esp = 11 - 4.5 * math.sin(t) + r.uniform(-1, 1)
        q = Vector((*c, -4)) + ux * math.cos(t) * 40 + Vector((0, 0, math.sin(t) ** 0.8 * 62))
        s.bola(tuple(q), esp, P[k % 3], (1, 1.1, 1), 9)
    # dunas e arbustos perto; ponte de trem lá longe
    ch = s.relevo(230, 520, 16, 720, lambda a: 26 + 9 * math.sin(a * 5), [(0, (0.92, 0.68, 0.44)), (0.6, (0.98, 0.76, 0.5))], 0.005, False, sem=8, piso=-6)
    for k in range(700):
        a, rr = r.random() * math.tau, r.uniform(236, 420)
        arvore(s, (math.sin(a) * rr, math.cos(a) * rr), ch(a, rr) - 1, r.uniform(2, 4.5), r.choice([(0.5, 0.5, 0.26), (0.4, 0.46, 0.26), (0.62, 0.52, 0.3)]))
    for k in range(90):   # cactos
        a, rr = r.random() * math.tau, r.uniform(236, 330)
        em, z, t = (math.sin(a) * rr, math.cos(a) * rr), ch(a, rr) - 1, r.uniform(8, 13)
        v = (0.28, 0.46, 0.28)
        s.prisma(em, t * 0.09, t * 0.07, z, z + t, 7, v)
        for x in (-1, 1):
            o = Vector((*em, 0)) + Vector((math.cos(a), -math.sin(a), 0)) * x * t * 0.26
            s.prisma((o.x, o.y), t * 0.055, t * 0.045, z + t * (0.42 + 0.08 * x), z + t * (0.78 + 0.08 * x), 6, v)
            m = (o + Vector((*em, 0))) / 2
            s.caixa((m.x, m.y), t * 0.28, t * 0.1, z + t * (0.4 + 0.08 * x), z + t * (0.49 + 0.08 * x), -a, v)
    s.prisma((0, 0), 1300, 1300, -9, -8, 60, (0.93, 0.7, 0.46))


def castelo(s):
    r = s.r
    perto = lambda a, g, l: max(0.0, 1 - abs((math.degrees(a) - g + 180) % 360 - 180) / l) ** 0.6   # vão no meio das serras, para o castelo aparecer contra o céu
    s.relevo(1000, 1700, 34, 1100, lambda a: 430 + 120 * math.sin(a * 2 + 2.4) - 250 * perto(a, 200, 34) - 220 * perto(a, 18, 28), [(0, (0.26, 0.24, 0.32)), (0.45, (0.36, 0.33, 0.42)), (0.7, (0.62, 0.6, 0.72))], 0.0024, sem=12)
    s.relevo(600, 900, 26, 1000, lambda a: 150 + 50 * math.sin(a * 3 + 1) - 110 * perto(a, 200, 36) - 90 * perto(a, 18, 30), [(0, (0.2, 0.2, 0.25)), (0.6, (0.3, 0.29, 0.36))], 0.0042, sem=15)
    ch = s.relevo(240, 470, 16, 720, lambda a: 46 + 14 * math.sin(a * 5), [(0, (0.17, 0.2, 0.19)), (0.6, (0.23, 0.25, 0.23))], 0.0062, False, sem=3, piso=-6)
    pe, te = [(0.62, 0.58, 0.64), (0.7, 0.65, 0.7), (0.55, 0.52, 0.6)], [(0.2, 0.19, 0.3), (0.26, 0.2, 0.3)]

    def torre(em, raio, z, h, d, ponta=2.6):
        cor = r.choice(pe)
        s.prisma(em, raio * 1.12, raio, z, z + h, 10, cor)
        s.prisma(em, raio, raio * 1.3, z + h, z + h + raio * 0.5, 10, cor)
        s.prisma(em, raio * 1.3, raio * 1.3, z + h + raio * 0.5, z + h + raio * 0.95, 10, cor)
        s.prisma(em, raio * 1.42, 0, z + h + raio * 0.95, z + h + raio * (0.95 + ponta), 10, r.choice(te), topo=False)
        s.prisma(em, raio * 0.06, raio * 0.03, z + h + raio * (0.9 + ponta), z + h + raio * (1.5 + ponta), 4, (0.3, 0.3, 0.36))
        a = math.atan2(em[0], em[1])
        F, R = Vector((-math.sin(a), -math.cos(a), 0)), Vector((math.cos(a), -math.sin(a), 0))
        for k in range(int(h / (raio * 1.5))):
            if r.random() < 0.62:
                o = Vector((*em, z + raio * (1.2 + k * 1.5))) + F * raio * 1.12 + R * r.uniform(-0.35, 0.35) * raio
                e = raio * 0.15
                s.face([o - R * e, o + R * e, o + R * e + Vector((0, 0, e * 3)), o + Vector((0, 0, e * 4.4)), o - R * e + Vector((0, 0, e * 3))], (1.0, 0.66, 0.28), 1.0)

    def forte(graus, d, t, n):
        """rochedo com o castelo em cima: muralhas em degraus e torres subindo para o meio"""
        c, a = pol(graus, d), G(graus)
        R, F = Vector((math.cos(a), -math.sin(a), 0)), Vector((-math.sin(a), -math.cos(a), 0))
        for k in range(9):
            q = Vector((*c, 0)) + R * r.uniform(-1, 1) * t * 1.1
            s.prisma((q.x, q.y), t * r.uniform(0.6, 0.9), t * r.uniform(0.28, 0.5), -10, t * r.uniform(0.35, 0.66), 7, (0.25, 0.24, 0.3), r.random())
        s.prisma(c, t * 1.5, t * 0.95, -10, t * 0.72, 11, (0.28, 0.27, 0.33))
        for lar, alt, fr in ((1.75, 0.95, 0.35), (1.15, 1.25, 0.15), (0.6, 1.62, 0.0)):
            o = Vector((*c, 0)) + F * t * fr
            cor = r.choice(pe)
            P = s.caixa((o.x, o.y), t * lar, t * 0.4, t * 0.6, t * alt, -a, cor)
            s.janelas(P, t * alt - t * 0.22, t * alt - t * 0.04, d, 0.55, [(1.0, 0.66, 0.28)], t * 0.045)
            m = int(lar / 0.075)
            for k in range(m):
                if k % 2 == 0:
                    q = o + R * t * lar * ((k + 0.5) / m - 0.5) + F * t * 0.19
                    s.caixa((q.x, q.y), t * lar / m, t * 0.03, t * alt, t * (alt + 0.05), -a, cor)
        for k in range(n):
            x = 2 * (k + 0.5) / n - 1 + r.uniform(-0.05, 0.05)
            q = Vector((*c, 0)) + R * x * t * 0.92 + F * r.uniform(-0.2, 0.36) * t
            torre((q.x, q.y), t * r.uniform(0.055, 0.1), t * 0.6, t * (0.35 + 1.25 * (1 - abs(x)) ** 1.5 * r.uniform(0.7, 1.1)), d, r.uniform(2.6, 4.2))
        torre(c, t * 0.15, t * 0.7, t * 1.7, d, 4.6)

    forte(200, 560, 92, 13)
    forte(18, 700, 84, 9)
    forte(292, 480, 38, 5)
    for k in range(1700):   # floresta de pinheiros mortos e escuros
        a, rr = r.random() * math.tau, r.uniform(245, 440)
        em, z, t = (math.sin(a) * rr, math.cos(a) * rr), ch(a, rr) - 1.5, r.uniform(9, 19)
        if r.random() < 0.7:
            arvore(s, em, z, t, r.choice([(0.11, 0.17, 0.17), (0.14, 0.2, 0.18), (0.1, 0.14, 0.18)]), True)
        else:
            s.prisma(em, t * 0.045, 0, z, z + t, 4, (0.2, 0.17, 0.2), 0, False)
            for j in range(4):
                h, x = z + t * (0.4 + j * 0.13), t * 0.3 * (-1) ** j * (1 - j * 0.15)
                o = Vector((math.cos(a), -math.sin(a), 0)) * x
                s.face([(*em, h), (*em, h + t * 0.05), (em[0] + o.x, em[1] + o.y, h + t * 0.24)], (0.2, 0.17, 0.2))
    for k in range(14):   # ruínas com luz
        a = r.random() * math.tau
        em = (math.sin(a) * 300, math.cos(a) * 300)
        torre(em, 3.4, ch(a, 300) - 2, r.uniform(14, 26), 300, 2.4)
    s.prisma((0, 0), 1200, 1200, -14, -12, 60, (0.16, 0.18, 0.18))


CENAS = {"cidade": (lambda s: cidade(s), 7), "vegas": (lambda s: cidade(s, True), 21), "deserto": (deserto, 5), "castelo": (castelo, 13)}


def material(qual):
    m = bpy.data.materials.new(qual)
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    n.clear()
    out = n.new("ShaderNodeOutputMaterial")
    if qual == "cor":
        a, d = n.new("ShaderNodeAttribute"), n.new("ShaderNodeBsdfDiffuse")
        a.attribute_name = "cor"
        l.new(a.outputs["Color"], d.inputs["Color"])
        l.new(d.outputs[0], out.inputs[0])
    elif qual == "sol":
        d = n.new("ShaderNodeBsdfDiffuse")
        d.inputs["Color"].default_value = (1, 1, 1, 1)
        l.new(d.outputs[0], out.inputs[0])
    else:
        a, c, e, j = n.new("ShaderNodeAttribute"), n.new("ShaderNodeCameraData"), n.new("ShaderNodeEmission"), n.new("ShaderNodeCombineColor")
        a.attribute_name = "jan"
        k = n.new("ShaderNodeMath")
        k.operation = "DIVIDE"
        k.inputs[1].default_value = 2700 if qual_cena == "cidade" else 1600
        l.new(c.outputs["View Distance"], k.inputs[0])
        l.new(a.outputs["Fac"], j.inputs[0])
        l.new(k.outputs[0], j.inputs[1])
        l.new(j.outputs[0], e.inputs[0])
        l.new(e.outputs[0], out.inputs[0])
    return m


def lin(x):
    x = min(max(x, 0), 1)
    return x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4


def foto(nome):
    global qual_cena
    qual_cena = nome
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = Cena(CENAS[nome][1])
    CENAS[nome][0](s)
    me = bpy.data.meshes.new(nome)
    me.from_pydata(s.v, [], s.f)
    c = me.attributes.new("cor", "FLOAT_COLOR", "FACE")
    c.data.foreach_set("color", [x for q in s.c for x in (lin(q[0]), lin(q[1]), lin(q[2]), 1.0)])
    w = me.attributes.new("jan", "FLOAT", "FACE")
    w.data.foreach_set("value", s.w)
    ob = bpy.data.objects.new(nome, me)
    sc = bpy.context.scene
    sc.collection.objects.link(ob)
    cam = bpy.data.cameras.new("cam")
    cam.type = "PANO"
    cam.clip_end = 5000
    alvo = cam if hasattr(cam, "panorama_type") else cam.cycles
    alvo.panorama_type = "EQUIRECTANGULAR"
    alvo.latitude_min, alvo.latitude_max, alvo.longitude_min, alvo.longitude_max = G(LO), G(HI), -math.pi, math.pi
    co = bpy.data.objects.new("cam", cam)
    co.location = (0, 0, 4)
    co.rotation_euler = (math.pi / 2, 0, 0)
    sc.collection.objects.link(co)
    sc.camera = co
    sc.render.engine = "CYCLES"
    pr = bpy.context.preferences.addons["cycles"].preferences if "cycles" in bpy.context.preferences.addons else None
    if pr:
        for tipo in ("OPTIX", "CUDA", "HIP", "ONEAPI"):
            try:
                pr.compute_device_type = tipo
                pr.get_devices()
                if any(d.type == tipo for d in pr.devices):
                    for d in pr.devices:
                        d.use = d.type == tipo
                    sc.cycles.device = "GPU"
                    break
            except TypeError:
                pass
    sc.cycles.samples = 48
    sc.cycles.use_denoising = False
    sc.cycles.max_bounces = 1
    sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = W, H, 100
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    wo = bpy.data.worlds.new("w")
    sc.world = wo
    wo.use_nodes = True
    fundo = next(n for n in wo.node_tree.nodes if n.type == "BACKGROUND")
    fundo.inputs[0].default_value = (1, 1, 1, 1)
    sol = bpy.data.lights.new("sol", "SUN")
    sol.energy = math.pi
    sol.angle = 0.02
    so = bpy.data.objects.new("sol", sol)
    sc.collection.objects.link(so)
    for passo, mat, mundo, x, vista in (("cor", "cor", 1.0, None, "Standard"), ("sol0", "sol", 0.0, -1, "Raw"), ("sol1", "sol", 0.0, 1, "Raw"), ("dados", "dados", 0.0, None, "Raw")):
        me.materials.clear()
        me.materials.append(material(mat))
        fundo.inputs[1].default_value = mundo
        so.hide_render = x is None
        if x is not None:
            so.rotation_euler = Vector((x * 0.72, 0.42, 0.5)).to_track_quat("Z", "Y").to_euler()
        sc.view_settings.view_transform = vista
        sc.render.filepath = "%s/%s_%s.png" % (PASTA, nome, passo)
        bpy.ops.render.render(write_still=True)
    print("ok", nome, len(s.f), "faces", sc.cycles.device)


for n in NOMES:
    foto(n)
