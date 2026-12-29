"""Roupa padrão de cada bicho (usado por blender_chibi.py -- roupa [nomes] → poker/assets/models/roupa_<espécie>.glb).
Cada função pinta regiões da malha (c.pinta) e costura peças por cima (c.depois recebe a Costura já com o corpo pronto).
Medidas: z 0 = quadril, 0.35 = pescoço; x em metros, já esticado pela largura do bicho (c.k).
"""
import math
import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import tessellate_polygon
from mathutils.kdtree import KDTree
import blender_cabecas as C
from blender_cabecas import mat

PANO = 0.06   # lado do azulejo do tecido, em metros
OURO, BRANCO, PRETO = (1.0, 0.76, 0.18), (0.97, 0.96, 0.93), (0.1, 0.1, 0.13)


class Costura:
    """Peças assentadas na superfície da roupa e presas aos ossos dela."""

    def __init__(s, o, k, J):
        s.o, s.k, s.J, s.p = o, k, J, []
        me = o.data
        s.t = BVHTree.FromPolygons([v.co for v in me.vertices], [tuple(q.vertices) for q in me.polygons])
        s.kd = KDTree(len(me.vertices))
        for v in me.vertices:
            s.kd.insert(v.co, v.index)
        s.kd.balance()
        nomes = {g.index: g.name for g in o.vertex_groups}
        s.pesos = [{nomes[g.group]: g.weight for g in v.groups} for v in me.vertices]

    def prende(s, e, dura=True):
        for g in s.o.vertex_groups:
            e.vertex_groups.new(name=g.name)
        vs = e.data.vertices
        meio = sum((v.co for v in vs), Vector()) / len(vs)
        for v in vs:
            for k, x in s.pesos[s.kd.find(meio if dura else v.co)[1]].items():
                e.vertex_groups[k].add([v.index], x, "REPLACE")
        s.p.append(e)
        return e

    def em(s, x, z, atras=False):
        """Ponto da roupa e a direção para fora, na frente (ou nas costas)."""
        d = -1 if atras else 1
        c, n, _i, _d = s.t.ray_cast(Vector((x * s.k, 0.6 * d, z)), Vector((0, -d, 0)))
        return (c, n) if c is not None else (Vector((x * s.k, 0.1 * d, z)), Vector((0, d, 0)))

    def botao(s, m, x, z, r=0.0085, alto=0.006):
        c, n = s.em(x, z)
        e = C.ball(m, (0, 0, 0), (r, alto, r), seg=14)
        e.data.transform(Matrix.Translation(c + n * 0.001) @ Vector((0, 1, 0)).rotation_difference(n).to_matrix().to_4x4())
        return s.prende(e)

    def fio(s, m, pts, r=0.003, atras=False, sobe=0.6):
        """Costura, cordão ou galão: passa pelos pontos (x, z) acompanhando o corpo."""
        q = []
        for a, b in zip(pts, pts[1:]):
            n = max(2, int(math.hypot(b[0] - a[0], b[1] - a[1]) / 0.012))
            q += [(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n) for i in range(n)]
        q.append(pts[-1])
        cam = []
        for x, z in q:
            c, n = s.em(x, z, atras)
            cam.append(tuple(c + n * r * sobe))
        return s.prende(C.tube(m, cam, r), False)

    def forma(s, m, pts, x=0.0, z=0.0, esc=1.0, e=0.004, atras=False, passo=0.012):
        """Recorte de pano (bolso, estrela, gola...) assentado na roupa, com espessura."""
        q = []
        for i, a in enumerate(pts):   # quebra as beiradas compridas para acompanhar a barriga
            b = pts[(i + 1) % len(pts)]
            n = max(1, int(math.hypot(b[0] - a[0], b[1] - a[1]) * esc / passo))
            q += [(a[0] + (b[0] - a[0]) * j / n, a[1] + (b[1] - a[1]) * j / n) for j in range(n)]
        plano = [Vector((x + a * esc, z + b * esc, 0)) for a, b in q]
        bm = bmesh.new()
        vs = [bm.verts.new((p.x, p.y, 0)) for p in plano]
        for f in tessellate_polygon([plano]):
            try:
                bm.faces.new([vs[i] for i in f])
            except ValueError:
                pass
        bmesh.ops.subdivide_edges(bm, edges=[g for g in bm.edges if g.calc_length() > passo * 1.6], cuts=2, use_grid_fill=True)
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
        borda = {v for g in bm.edges if len(g.link_faces) == 1 for v in g.verts}
        uv = bm.loops.layers.uv.new("UVMap")
        for f in bm.faces:
            for l in f.loops:
                l[uv].uv = (l.vert.co.x * s.k / PANO, l.vert.co.y / PANO)
        for v in bm.verts:
            c, n = s.em(v.co.x, v.co.y, atras)
            v.co = c + n * (e if v not in borda else e * 0.55)
        fora = Vector((0, -1 if atras else 1, 0))
        bm.normal_update()
        for f in bm.faces:
            if f.normal.dot(fora) < 0:
                f.normal_flip()
        r = bmesh.ops.extrude_edge_only(bm, edges=[g for g in bm.edges if len(g.link_faces) == 1])   # lateral
        for v in [g for g in r["geom"] if isinstance(g, bmesh.types.BMVert)]:
            v.co -= fora * (e + 0.003)
        return s.prende(C.link("f", bm, m), False)

    def roda(s, z, g, cai=0.0, tras=0.0):
        """Ponto da roupa numa volta do corpo. No pescoço (z > 0.28) assenta em cima dos ombros, em vez de ir parar no braço."""
        if z > 0.28:
            r = (0.08 + (0.352 - z) * 0.35) * ESC
            # rente ao pescoço na frente e atrás; onde está o ombro, passa por cima dele
            q = Vector((0, 0, z - cai * 0.8 * max(0.0, g.y) ** 1.5 - tras * 0.5 * min(0.0, g.y)))
            c, n, _i, d = s.t.ray_cast(q, g)
            if c is None or d > r * max(1.0, s.k ** 0.5) * 1.12:
                c, n, _i, _d = s.t.ray_cast(Vector((g.x * r * max(1.0, s.k ** 0.5), g.y * r, 0.6)), Vector((0, 0, -1)))
            return (c, (n + g * 0.6).normalized()) if c is not None and c.z > 0.15 else (None, None)
        c, n, _i, _d = s.t.ray_cast(Vector((0, 0, z - cai * max(0.0, g.y) ** 1.5)), g)   # de dentro para fora: não esbarra na mão
        return c, n

    def volta(s, m, z, r=0.004, cai=0.0, sobe=0.6, n=40, tras=0.0):
        """Fio em volta do corpo (colar, barra, cinto fino); cai = quanto desce na frente."""
        pts = []
        for i in range(n + 1):
            a = i * 2 * math.pi / n
            c, nn = s.roda(z, Vector((math.sin(a), math.cos(a), 0)), cai, tras)
            if c is not None:
                pts.append(c + nn * r * sobe)
        if z > 0.28 and len(pts) > 8:   # do pescoço para o ombro sem degrau
            q = pts[:-1]
            for _ in range(4):
                q = [(q[i - 1] + q[i] * 2 + q[(i + 1) % len(q)]) / 4 for i in range(len(q))]
            pts = q + q[:1]
        return s.prende(C.tube(m, [tuple(q) for q in pts], r), False)

    def contas(s, m, z, r, cai, n):
        for i in range(n):
            a = i * 2 * math.pi / n
            c, nn = s.roda(z, Vector((math.sin(a), math.cos(a), 0)), cai)
            if c is not None:
                s.prende(C.ball(m, tuple(c + nn * r * 0.5), r, seg=10))

    def pulso(s, m, desce, r=0.004, sobe=0.4):
        """Anel em volta de cada braço, a "desce" metros do ombro."""
        for n in "ED":
            a, b, _r = s.J["braco_" + n]
            d = (b - a).normalized()
            u = d.orthogonal().normalized()
            w = d.cross(u)
            ctr = a + d * (desce - 0.045 if desce > 0.21 else desce)
            gs = [u * math.cos(q * math.pi / 10) + w * math.sin(q * math.pi / 10) for q in range(20)]
            rs = [s.t.ray_cast(ctr, g, 0.14)[3] for g in gs]
            bons = [x for x in rs if x is not None]
            rs = [x if x is not None else sum(bons) / len(bons) for x in rs] if bons else []
            for _ in range(4):   # o anel não treme com cada dobrinha do pano
                rs = [(rs[q - 1] + rs[q] * 2 + rs[(q + 1) % 20]) / 4 for q in range(len(rs))]
            pts = [tuple(ctr + g * (x + r * sobe)) for g, x in zip(gs, rs)]
            pts += pts[:1]
            s.prende(C.tube(m, pts, r), False)

    def fofo(s, m, desce, r):
        """Punho de pelúcia."""
        for n in "ED":
            a, b, _r = s.J["braco_" + n]
            d = (b - a).normalized()
            u = d.orthogonal().normalized()
            w = d.cross(u)
            for q in range(9):
                g = u * math.cos(q * 0.698) + w * math.sin(q * 0.698)
                c, _n, _i, _d = s.t.ray_cast(a + d * desce, g, 0.14)
                if c is not None:
                    s.prende(C.ball(m, tuple(c), r, seg=10))

    def gola_fofa(s, m, z, r, n=15, cai=0.0):
        s.contas(m, z, r, cai, n)


ESC = 1.0   # largura do alto do peito na silhueta do bicho (blender_chibi.corpo muda): golas e colares seguem
ESTRELA = [(math.sin(k * math.pi / 5) * (1 if k % 2 == 0 else 0.45), math.cos(k * math.pi / 5) * (1 if k % 2 == 0 else 0.45)) for k in range(10)]
CORACAO = [(16 * math.sin(t) ** 3 / 17, (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) / 17) for t in [k * math.pi / 10 for k in range(20)]]
BOLSO = [(-1, 0.9), (1, 0.9), (1, -0.45), (0.55, -0.95), (-0.55, -0.95), (-1, -0.45)]
REDONDO = [(-1, 0.9), (1, 0.9), (1, -0.4), (0.7, -0.85), (0, -1), (-0.7, -0.85), (-1, -0.4)]


def tec(nome):
    return mat("tec_" + nome, (0.7, 0.7, 0.7))


def cor(nome, c):
    return mat("cor_" + nome, c)


def espelha(pts):
    return [(-x, z) for x, z in reversed(pts)]


def colarinho(s, m, bico=0.285, larg=0.05, e=0.005):
    asa = [(0.006, 0.322), (0.044, 0.338), (larg + 0.012, 0.318), (larg - 0.012, bico)]
    s.forma(m, asa, e=e)
    s.forma(m, espelha(asa), e=e)


def bolso(s, m, x, z, w, h, linha=None, forma=BOLSO):
    s.forma(m, [(a * w, b * h) for a, b in forma], x, z, e=0.0045)
    if linha is not None:
        s.fio(linha, [(x - w, z + h * 0.62), (x + w, z + h * 0.62)], 0.0016)


def cinto(c, m, fivela=None, z0=0.066, z1=0.094):
    c.pinta(m, lambda p: min(p.z - z0, z1 - p.z) if c.tronco(-0.02)(p) > -0.02 and abs(p.x) < 0.3 and c.dbraco(p) > 0.004 else -1, 0.012)
    if fivela is not None:
        zm = (z0 + z1) / 2
        c.depois(lambda s: s.forma(fivela, [(-0.024, -0.018), (0.024, -0.018), (0.024, 0.018), (-0.024, 0.018)], 0, zm, e=0.007))


def abertura(c, m, w0, w1, z0, z1=0.352, g=0.003):
    """Faixa da frente onde aparece a roupa de baixo (casaco ou colete aberto)."""
    c.pinta(m, lambda p: w0 + (w1 - w0) * max(0, min(1, (p.z - z0) / (z1 - z0))) - abs(p.x) / c.k if c.frente(p) and p.z > z0 - 0.0001 else -1, g)


def gola(c, m, larg, grosso, onda=0.0, sobe=0.0):
    """Gola que é a própria beirada do pano: acompanha o pescoço de qualquer corpo. onda = renda; sobe = quanto cobre do pescoço."""
    c.pinta(m, lambda p: min(larg + onda * math.cos(14 * math.atan2(p.x, p.y)) - c.decote(p), c.decote(p) + 0.004 + sobe) if p.z > 0.255 else -1, grosso)


class Corte:
    """O que cada traje usa para pintar: medidas do bicho e regiões prontas."""

    def __init__(s, k, dtorso, dbraco, desce, decote):
        def ate_o_pulso(p):   # a manga comprida acaba antes da base do polegar: senão sobra pano pintado na mão quando ela dobra
            d = desce(p)
            q = max(0.0, min(1.0, (d - 0.165) / 0.06))
            return d + 0.045 * q * q * (3 - 2 * q)
        s.k, s.dtorso, s.dbraco, s.desce, s.decote = k, dtorso, dbraco, ate_o_pulso, decote
        s.tintas, s.pecas = [], []

    def pinta(s, m, f, grosso):
        s.tintas.append((m, f, grosso))

    def depois(s, f):
        s.pecas.append(f)

    def frente(s, p):
        return p.y > 0.0 and s.dtorso(p) < 0.03

    def tronco(s, barra, longo=False):
        def f(p):
            if p.z < 0.0:
                return p.z - barra if longo and abs(p.x) < 0.24 * max(1, s.k) else min(p.z - barra, 0.0 if barra >= 0 else p.z - barra)
            braco = s.dbraco(p) - s.dtorso(p) + 0.012
            return min(p.z - barra, s.decote(p), max(braco, 0.03 - s.desce(p) if p.z > 0.2 else -1))
        return f

    def manga(s, fim):
        return lambda p: min(fim - s.desce(p), s.dtorso(p) - s.dbraco(p) - 0.0119, s.desce(p) + 0.05) if p.z > -0.12 and abs(p.x) > 0.06 else -1

    def perna(s, fim):
        return lambda p: min(0.1 - p.z, p.z - fim, 0.25 * max(1, s.k) - abs(p.x) if p.z < 0 else s.dbraco(p) - s.dtorso(p))

    def calca(s, m, fim=None):
        s.pinta(m, s.perna(s.fimcalca if fim is None else fim), 0.0085)   # pano de verdade: a barra faz degrau no tornozelo


# ---------------------------------------------------------------- um traje para cada um

def wolf(c):   # Lola Luar, a Chapeuzinho que virou loba: vestido longo escuro, corpete amarrado com fita vermelha, renda e luvas compridas
    noite, noite2 = cor("cetim_noite", (0.15, 0.1, 0.19)), cor("cetim_noite_claro", (0.25, 0.18, 0.31))
    luva, br, ouro, fita = cor("luva_vinho", (0.42, 0.04, 0.12)), cor("renda", (0.98, 0.95, 0.92)), cor("ouro_fosco", OURO), cor("fita_verm", (0.85, 0.08, 0.14))
    c.pinta(noite, lambda p: min(p.z + 0.12, 0.09 - p.z), 0.006)   # por baixo da saia solta, da mesma cor
    c.pinta(br, lambda p: min(c.tronco(0.03)(p), 0.325 - p.z), 0.0085)   # blusa branca fechada, de manga fofa
    c.pinta(br, c.manga(0.075), 0.0165)
    c.pinta(noite, lambda p: min(c.tronco(0.03)(p), (0.252 - 0.02 * (1 - min(1, abs(p.x) / c.k / 0.05)) if p.y > 0 else 0.262) - p.z), 0.0115)
    c.pinta(noite2, lambda p: min(c.tronco(0.05)(p), 0.24 - p.z, 0.0028 - abs(abs(p.x) / c.k - 0.052 - abs(p.z - 0.17) * 0.12)) if c.frente(p) else -1, 0.0128)   # costura do corpete
    veu = cor("veu_manguito", (0.46, 0.22, 0.31))   # manguito de tule: a cor já é a pele vista através do pano vinho
    c.pinta(veu, lambda p: min(c.manga(0.232)(p), c.desce(p) - 0.13), 0.003)

    def f(s):
        s.pulso(br, 0.074, 0.006)
        s.pulso(luva, 0.132, 0.0045)
        s.pulso(luva, 0.23, 0.004)
        for i in range(4):   # fita cruzada na frente do corpete
            z = 0.118 + i * 0.03
            s.fio(fita, [(-0.021, z), (0.021, z + 0.03)], 0.0036)
            s.fio(fita, [(0.021, z), (-0.021, z + 0.03)], 0.0036)
            for x in (-0.022, 0.022):
                s.botao(ouro, x, z, 0.0048, 0.006)
        for x in (-1, 1):   # laço no alto
            s.forma(fita, [(0, 0), (0.026 * x, 0.012), (0.026 * x, -0.012)] if x > 0 else [(0, 0), (-0.026, -0.012), (-0.026, 0.012)], 0, 0.236, e=0.009)
        s.botao(fita, 0, 0.236, 0.0075, 0.012)
        for i in range(15):   # colar de pérolas
            a = (i - 7) * 0.17
            s.botao(br, math.sin(a) * 0.056, 0.318 - math.cos(a) * 0.026, 0.0068, 0.008)
    c.depois(f)


def tortoise(c):   # Vó Cida: cardigã de tricô aberto sobre blusa de renda, colar de pérolas
    renda, la, bot = cor("renda", (0.98, 0.94, 0.86)), tec("trico_lilas"), cor("botao_madeira", (0.55, 0.33, 0.2))
    c.calca(cor("saia", (0.42, 0.26, 0.5)))
    c.pinta(la, c.tronco(0.05), 0.011)
    c.pinta(la, c.manga(0.2), 0.009)
    c.pinta(cor("barra_la", (0.5, 0.35, 0.64)), lambda p: min(c.tronco(0.05)(p), 0.075 - p.z), 0.013)
    c.pinta(cor("barra_la", (0.5, 0.35, 0.64)), lambda p: min(c.manga(0.2)(p), c.desce(p) - 0.178), 0.0115)
    abertura(c, renda, 0.026, 0.052, 0.05)
    gola(c, renda, 0.021, 0.0155, 0.004)   # gola de renda em ondinha

    def f(s):
        s.contas(cor("perola", (0.99, 0.95, 0.9)), 0.318, 0.0085, 0.045, 26)
        for z in (0.105, 0.155, 0.205):
            s.botao(bot, 0.047 + (z - 0.105) * 0.06, z)
        for x in (-0.085, 0.085):
            bolso(s, cor("barra_la", (0.5, 0.35, 0.64)), x, 0.115, 0.027, 0.024)
        s.forma(cor("flor", (0.98, 0.55, 0.65)), [(math.cos(q) * (0.018 + 0.007 * math.cos(q * 5)), math.sin(q) * (0.018 + 0.007 * math.cos(q * 5))) for q in [k * math.pi / 15 for k in range(30)]], -0.078, 0.235, e=0.007)
        s.botao(cor("ouro_fosco", OURO), -0.078, 0.235, 0.007, 0.01)
    c.depois(f)


def raccoon(c):   # Juca: moletom de malandro da rua, com capuz, bolso canguru e listras na manga
    verm, esc, br = cor("moletom", (0.85, 0.19, 0.17)), cor("moletom_esc", (0.6, 0.1, 0.11)), cor("branco", BRANCO)
    c.calca(tec("jeans_escuro"))
    c.pinta(verm, c.tronco(0.06), 0.012)
    c.pinta(verm, c.manga(0.254), 0.0115)
    c.depois(lambda s: s.pulso(esc, 0.25, 0.0065))
    c.pinta(esc, lambda p: min(c.tronco(0.06)(p), 0.088 - p.z), 0.0095)
    c.pinta(esc, lambda p: min(c.manga(0.268)(p), c.desce(p) - 0.244), 0.0085)

    def f(s):
        s.pulso(br, 0.1, 0.0065)
        s.pulso(br, 0.124, 0.0065)
        s.volta(verm, 0.33, 0.023, 0.018, 0.3)   # capuz caído em volta do pescoço
        s.forma(esc, [(-0.045, 0.158), (0.045, 0.158), (0.078, 0.105), (0.074, 0.096), (-0.074, 0.096), (-0.078, 0.105)], e=0.006)
        for x in (-1, 1):
            s.fio(br, [(0.026 * x, 0.29), (0.03 * x, 0.25), (0.028 * x, 0.222)], 0.0036, sobe=1.2)
            s.botao(cor("ouro_fosco", OURO), 0.028 * x, 0.219, 0.005, 0.007)
        s.forma(br, CORACAO, 0.062, 0.235, 0.016, 0.004)   # naipe de copas no peito
        s.forma(tec("xadrez_creme"), [(-0.024, -0.026), (0.024, -0.022), (0.026, 0.024), (-0.022, 0.026)], 0.09 / s.k, -0.1, e=0.005)   # remendo no joelho
    c.depois(f)


def owl(c):   # Prof. Coruja: colete de losangos, camisa social, borboleta e calça de tweed
    br, bor = cor("branco", BRANCO), cor("vinho", (0.62, 0.12, 0.2))
    c.calca(tec("tweed"))
    c.pinta(br, c.tronco(0.07), 0.005)
    c.pinta(br, c.manga(0.262), 0.0085)
    c.pinta(cor("punho", (0.88, 0.88, 0.9)), lambda p: min(c.manga(0.262)(p), c.desce(p) - 0.244), 0.0105)
    c.pinta(tec("argyle"), lambda p: min(c.tronco(0.05)(p), 0.034 - c.desce(p) if p.z > 0.2 and c.dbraco(p) < 0.03 else 1), 0.0095)
    c.pinta(cor("colete_barra", (0.13, 0.26, 0.5)), lambda p: min(c.tronco(0.05)(p), 0.068 - p.z), 0.0115)
    abertura(c, br, 0.0, 0.06, 0.2)
    cinto(c, cor("couro", (0.36, 0.2, 0.11)), None, 0.03, 0.052)

    def f(s):
        for x in (-1, 1):
            s.fio(cor("colete_barra", (0.13, 0.26, 0.5)), [(0.0, 0.196), (0.03 * x, 0.262), (0.058 * x, 0.33)], 0.005, sobe=0.8)
        colarinho(s, br, 0.292)
        for x in (-1, 1):
            s.forma(bor, [(0, 0.008), (0.034 * x, 0.024), (0.04 * x, 0), (0.034 * x, -0.022), (0, -0.008)][::x], 0, 0.297, e=0.013)
        s.botao(bor, 0, 0.297, 0.01, 0.017)
        for z in (0.165, 0.13, 0.095):
            s.botao(cor("ouro_fosco", OURO), 0, z, 0.0075)
        s.fio(cor("ouro_fosco", OURO), [(0.0, 0.13), (0.03, 0.11), (0.06, 0.128)], 0.0022, sobe=1.0)   # corrente do relógio
        bolso(s, cor("colete_barra", (0.13, 0.26, 0.5)), 0.068, 0.137, 0.02, 0.017)
        s.fio(cor("vinho", (0.62, 0.12, 0.2)), [(-0.074, 0.245), (-0.074, 0.21)], 0.0042, sobe=1.0)   # caneta
    c.depois(f)


def bulldog(c):   # Bento: xerife de colete de couro com franja, camisa xadrez, lenço e estrela
    couro, esc, ouro = cor("couro", (0.42, 0.24, 0.12)), cor("couro_esc", (0.28, 0.15, 0.08)), cor("ouro_fosco", OURO)
    c.calca(tec("jeans"))
    c.pinta(tec("xadrez_creme"), c.tronco(0.06), 0.005)
    c.pinta(tec("xadrez_creme"), c.manga(0.262), 0.0085)
    c.pinta(couro, lambda p: min(c.manga(0.262)(p), c.desce(p) - 0.238), 0.0105)
    c.pinta(couro, lambda p: min(c.tronco(0.085)(p), 0.036 - c.desce(p) if p.z > 0.2 and c.dbraco(p) < 0.03 else 1), 0.0115)
    abertura(c, tec("xadrez_creme"), 0.036, 0.062, 0.05, g=0.004)
    cinto(c, esc, None, 0.03, 0.058)

    def f(s):
        s.forma(ouro, [(math.cos(q) * 0.034, math.sin(q) * 0.024) for q in [k * math.pi / 10 for k in range(20)]], 0, 0.044, e=0.011)
        s.forma(esc, ESTRELA, 0, 0.044, 0.014, 0.014)
        s.forma(ouro, ESTRELA, 0.082, 0.222, 0.028, 0.007)
        s.botao(ouro, 0.082, 0.222, 0.008, 0.011)
        verm = cor("lenco_verm", (0.8, 0.14, 0.14))
        s.volta(verm, 0.322, 0.014, 0.012, 0.3)
        s.forma(verm, [(-0.062, 0.318), (0.062, 0.318), (0.03, 0.27), (0.0, 0.236), (-0.03, 0.27)], e=0.012)
        for x, z in ((-0.022, 0.3), (0.022, 0.3), (0, 0.275), (0, 0.312)):
            s.botao(cor("branco", BRANCO), x, z, 0.0045, 0.014)
        for lado in (-1, 1):
            for i in range(5):   # franja: só na frente, não chega na axila
                x = (0.046 + i * 0.0095) * lado
                s.fio(esc, [(x, 0.186), (x + 0.002 * lado, 0.158)], 0.0027, sobe=1.0)
            s.fio(esc, [(0.041 * lado, 0.187), (0.09 * lado, 0.187)], 0.003, sobe=1.0)
    c.depois(f)


def cat(c):   # Madame Felina: vestido de vidente com céu bordado, faixa roxa e moedas douradas
    roxo, ouro = cor("faixa_roxa", (0.42, 0.16, 0.5)), cor("ouro_fosco", OURO)
    c.calca(cor("saiote", (0.3, 0.11, 0.38)))
    c.pinta(tec("ceu"), c.tronco(0.05), 0.0085)
    c.pinta(roxo, lambda p: min(c.manga(0.255)(p), c.desce(p) - 0.02), 0.0095)
    c.pinta(ouro, lambda p: min(c.manga(0.262)(p), c.desce(p) - 0.242), 0.0115)
    c.pinta(roxo, lambda p: min(p.z - 0.1, 0.142 - p.z) if c.tronco(0)(p) > 0 else -1, 0.0125)
    c.pinta(roxo, lambda p: 0.062 * c.k - math.hypot(p.x, (p.z - 0.352) * 0.8) if c.frente(p) else -1, 0.006)

    def f(s):
        s.pulso(ouro, 0.094, 0.006)
        s.volta(ouro, 0.142, 0.0032)
        s.volta(ouro, 0.1, 0.0032)
        s.fio(ouro, [(math.sin(a) * 0.064, 0.352 - math.cos(a) * 0.082) for a in [(k - 6) * 0.2 for k in range(13)]], 0.0036)
        for i in range(-5, 6):   # moedas penduradas na faixa
            s.botao(ouro, i * 0.0225, 0.091 - 0.006 * math.cos(i * 0.4), 0.0095, 0.004)
        s.botao(ouro, 0, 0.262, 0.0155, 0.009)
        s.botao(cor("rubi", (0.88, 0.1, 0.3)), 0, 0.262, 0.0105, 0.014)
        s.forma(roxo, [(-0.014, 0), (0.014, 0), (0.024, -0.062), (-0.004, -0.056)], -0.075, 0.1, e=0.008)
        s.botao(ouro, -0.075, 0.121, 0.011, 0.012)
        for x in (-0.05, 0.05):   # luazinhas do bordado grande
            s.forma(ouro, [(math.cos(a) * 0.017, math.sin(a) * 0.017) for a in [0.6 + k * 0.42 for k in range(12)]] + [(0.004 + math.cos(a) * 0.0135, math.sin(a) * 0.0135) for a in [5.1 - k * 0.4 for k in range(11)]], x, 0.205, e=0.004)
    c.depois(f)


def lion(c):   # King Ziriguidum: túnica real de veludo com painel dourado, ombreiras bufantes, cintão, corrente e medalhão
    ouro, arm = cor("ouro_fosco", OURO), cor("arminho", (0.98, 0.96, 0.92))
    vel, vel2 = cor("veludo_real", (0.5, 0.05, 0.13)), cor("veludo_real_esc", (0.33, 0.03, 0.1))
    creme, rubi, saf = cor("calca_real", (0.95, 0.88, 0.7)), cor("rubi", (0.88, 0.1, 0.3)), cor("safira", (0.15, 0.35, 0.85))
    c.calca(creme)
    c.pinta(vel, c.tronco(0.03), 0.0115)
    c.pinta(creme, c.manga(0.262), 0.0085)
    c.pinta(vel, lambda p: min(c.manga(0.262)(p), 0.112 - c.desce(p)), 0.019)   # manga de cima bufante, presa por uma tira de ouro
    c.pinta(ouro, lambda p: min(c.manga(0.262)(p), c.desce(p) - 0.112, 0.126 - c.desce(p)), 0.0165)
    c.pinta(vel2, lambda p: min(c.manga(0.262)(p), 0.112 - c.desce(p), 0.005 - abs((math.atan2(p.y, p.z - 0.25) / 0.62) % 1 - 0.5) * 0.045) if c.desce(p) > 0.02 else -1, 0.0155)   # gomos da manga
    c.pinta(vel2, lambda p: min(c.manga(0.262)(p), c.desce(p) - 0.2), 0.0125)
    c.pinta(arm, lambda p: min(c.manga(0.262)(p), c.desce(p) - 0.236), 0.0155)
    meia = lambda p: 0.034 + 0.02 * max(0.0, p.z - 0.12) / 0.2
    c.pinta(ouro, lambda p: min(meia(p) + 0.009 - abs(p.x) / c.k, c.tronco(0.03)(p)) if c.frente(p) else -1, 0.0145)
    c.pinta(creme, lambda p: min(meia(p) - abs(p.x) / c.k, c.tronco(0.03)(p)) if c.frente(p) else -1, 0.013)
    cinto(c, cor("couro_esc", (0.28, 0.15, 0.08)), ouro, 0.078, 0.12)

    def f(s):
        s.gola_fofa(arm, 0.312, 0.027, 17, 0.028)
        for z in (0.262, 0.232, 0.146):
            s.botao(ouro, 0, z, 0.0085)
        for q, x in ((rubi, 0.0),):   # fivela real
            s.forma(ouro, [(-0.034, -0.026), (0.034, -0.026), (0.04, 0), (0.034, 0.026), (-0.034, 0.026), (-0.04, 0)], x, 0.099, e=0.012)
            s.botao(q, x, 0.099, 0.017, 0.02)
        for x in (-0.075, 0.075):
            s.botao(saf, x, 0.099, 0.0095, 0.012)
        for i in range(13):   # corrente grossa até o medalhão
            a = (i - 6) / 6
            s.botao(ouro, a * 0.088, 0.204 + 0.085 * a * a, 0.0088, 0.009)
        s.forma(ouro, [(math.sin(k * math.pi / 8) * (1 if k % 2 == 0 else 0.7) * 0.029, math.cos(k * math.pi / 8) * (1 if k % 2 == 0 else 0.7) * 0.029) for k in range(16)], 0, 0.184, e=0.012)
        s.botao(rubi, 0, 0.184, 0.0125, 0.017)
    c.depois(f)


def hippo(c):   # Jonento: pijama listrado com gola, bolso de nuvem e botões grandes
    azul, br, p_ = cor("pijama_azul", (0.29, 0.52, 0.84)), cor("branco", BRANCO), tec("listra_pijama")
    # a barriga é grande demais para o pijama: a barra sobe na frente e a calça para embaixo dela
    sobe = lambda p: 0.05 + (0.078 * max(0.0, 1 - (p.x / 0.2) ** 2) if p.y > 0 else 0.0)
    desce_cos = lambda p: 0.062 - (0.05 * max(0.0, 1 - (p.x / 0.2) ** 2) if p.y > 0 else 0.0)
    c.pinta(p_, lambda p: min(c.perna(c.fimcalca)(p), desce_cos(p) - p.z), 0.0085)
    c.pinta(azul, lambda p: min(c.perna(c.fimcalca)(p), desce_cos(p) - p.z, p.z - desce_cos(p) + 0.016), 0.0115)
    c.pinta(p_, lambda p: min(c.tronco(0.05)(p), p.z - sobe(p)), 0.01)
    c.pinta(p_, c.manga(0.2), 0.01)
    c.pinta(azul, lambda p: min(c.manga(0.2)(p), c.desce(p) - 0.178), 0.0125)
    c.pinta(azul, lambda p: min(c.tronco(0.05)(p), p.z - sobe(p), sobe(p) + 0.016 - p.z), 0.0125)
    c.pinta(azul, lambda p: 0.0125 * c.k - abs(p.x) if c.frente(p) and c.tronco(0.05)(p) > 0 and p.z > sobe(p) else -1, 0.0115)

    def f(s):
        colarinho(s, azul, 0.262, 0.068, 0.008)
        for z in (0.248, 0.205, 0.162):
            s.botao(br, 0, z, 0.0125, 0.007)
        s.forma(azul, [(a * 0.029, b * 0.03) for a, b in REDONDO], 0.07, 0.205, e=0.005)
        s.forma(cor("lua", (1.0, 0.88, 0.4)), [(math.cos(a) * 0.017, math.sin(a) * 0.017) for a in [0.6 + k * 0.42 for k in range(12)]] + [(0.004 + math.cos(a) * 0.0135, math.sin(a) * 0.0135) for a in [5.1 - k * 0.4 for k in range(11)]], 0.07, 0.202, e=0.0085)
        s.fio(br, [(0.041, 0.224), (0.099, 0.224)], 0.0028, sobe=1.2)
    c.depois(f)


def critter(c):   # Jubisco: sobretudo de detetive, gravata frouxa e cinto amarrado
    bege, esc = cor("sobretudo", (0.72, 0.56, 0.36)), cor("sobretudo_esc", (0.56, 0.41, 0.25))
    c.calca(cor("calca_det", (0.2, 0.22, 0.3)))
    br, grav = cor("branco", BRANCO), cor("grav_azul", (0.16, 0.28, 0.66))
    c.pinta(bege, lambda p: min(c.tronco(-0.07, True)(p), 0.35 - p.z), 0.0125)
    c.pinta(bege, c.manga(0.264), 0.0105)
    c.pinta(esc, lambda p: min(c.manga(0.264)(p), c.desce(p) - 0.222, 0.238 - c.desce(p)), 0.0135)
    abertura(c, br, 0.0, 0.062, 0.185, g=0.004)
    c.pinta(grav, lambda p: min(0.012 + (0.32 - p.z) * 0.07 - abs(p.x + 0.004), 0.335 - p.z, p.z - 0.185 - abs(p.x) * 0.5) if c.frente(p) and abs(p.x) / c.k < 0.062 * max(0, (p.z - 0.185) / 0.167) else -1, 0.0075)
    c.pinta(esc, lambda p: min(p.z - 0.082, 0.112 - p.z) if c.tronco(0)(p) > 0 else -1, 0.0165)
    c.pinta(cor("racha", (0.3, 0.2, 0.12)), lambda p: 0.0032 - abs(p.x - 0.03) if p.y > 0.0 and -0.07 < p.z < 0.08 else -1, 0.009)

    def f(s):
        lap = [(0.004, 0.186), (0.05, 0.226), (0.084, 0.262), (0.064, 0.268), (0.08, 0.31), (0.05, 0.336), (0.036, 0.262)]
        s.forma(esc, lap, e=0.0075)
        s.forma(esc, espelha(lap), e=0.0075)
        ouro = cor("ouro_fosco", OURO)
        s.forma(ouro, [(-0.022, -0.02), (0.022, -0.02), (0.022, 0.02), (-0.022, 0.02)], 0, 0.097, e=0.009)
        s.forma(esc, [(-0.013, -0.011), (0.013, -0.011), (0.013, 0.011), (-0.013, 0.011)], 0, 0.097, e=0.0125)
        for x in (-0.03, 0.055):
            for z in (0.15, 0.052, 0.01):
                s.botao(cor("botao_esc", (0.25, 0.16, 0.1)), x, z, 0.0085)
        for x in (-1, 1):
            s.forma(esc, [(-0.026, -0.008), (0.026, -0.008), (0.026, 0.009), (-0.026, 0.009)], 0.098 * x, 0.045, e=0.007)
        s.pulso(cor("botao_esc", (0.25, 0.16, 0.1)), 0.24, 0.003)
    c.depois(f)


def frog(c):   # DJ Coaxo: jaqueta bomber roxa com zíper e neon, camiseta com equalizador
    rx, am, pr = cor("bomber", (0.4, 0.16, 0.62)), cor("neon", (1.0, 0.8, 0.12)), cor("preto", PRETO)
    c.calca(cor("calca_dj", (0.13, 0.13, 0.18)))
    c.pinta(rx, c.tronco(0.055), 0.0125)
    c.pinta(rx, c.manga(0.262), 0.0115)
    c.pinta(am, lambda p: min(c.manga(0.262)(p), c.desce(p) - 0.236), 0.0095)
    c.pinta(am, lambda p: min(c.tronco(0.055)(p), 0.082 - p.z), 0.0095)
    abertura(c, pr, 0.05, 0.06, 0.05, g=0.004)

    def f(s):
        cs = [cor("eq_a", (0.2, 0.95, 0.6)), cor("eq_b", (0.2, 0.75, 1.0)), cor("eq_c", (1.0, 0.35, 0.7))]
        for i, h in enumerate((0.03, 0.062, 0.045, 0.08, 0.05)):   # equalizador na camiseta
            x = (i - 2) * 0.0165
            for q in range(int(h / 0.0135)):
                s.forma(cs[min(2, q // 2)], [(-0.0062, -0.0048), (0.0062, -0.0048), (0.0062, 0.0048), (-0.0062, 0.0048)], x, 0.142 + q * 0.0135, e=0.0035)
        for x in (-1, 1):
            s.fio(cor("ziper", (0.85, 0.87, 0.92)), [(0.054 * x, 0.085), (0.062 * x, 0.3)], 0.0036, sobe=1.0)
            s.fio(am, [(0.082 * x, 0.13), (0.108 * x, 0.165)], 0.0035)
        s.volta(rx, 0.316, 0.016, 0.012, 0.3)
        s.volta(cor("ouro_fosco", OURO), 0.3, 0.0048, 0.058, 1.2)   # corrente
        s.forma(cor("ouro_fosco", OURO), [(0.0, 0.028), (0.006, 0.028), (0.006, 0.02), (0.02, 0.012), (0.02, -0.004), (0.014, 0.0), (0.006, 0.006), (0.006, -0.016), (-0.002, -0.022), (-0.012, -0.02), (-0.014, -0.012), (-0.008, -0.006), (0.0, -0.007)], 0, 0.232, 1.0, 0.008)   # nota musical
        s.forma(am, ESTRELA, 0.087, 0.225, 0.018, 0.005)
    c.depois(f)


def chicken(c):   # Dona Cocota: vestido de bolinha e avental branco com babado e bolso de coração
    v, br = tec("bolinha_laranja"), cor("branco", BRANCO)
    c.calca(v)
    c.pinta(v, c.tronco(0.05), 0.0085)
    c.pinta(v, c.manga(0.1), 0.0135)
    c.pinta(br, lambda p: min(c.manga(0.1)(p), c.desce(p) - 0.084), 0.0155)
    c.pinta(br, lambda p: 1 - max(abs(p.x) / (0.092 * c.k), abs(p.z - 0.05) / 0.09) if p.y > 0.03 and -0.04 < p.z < 0.14 else -1, 0.012)
    c.pinta(br, lambda p: min(0.05 * c.k - abs(p.x), p.z - 0.12, 0.262 - p.z) if c.frente(p) else -1, 0.0115)
    c.pinta(br, lambda p: min(p.z - 0.118, 0.138 - p.z) if c.tronco(0)(p) > 0 else -1, 0.013)

    def f(s):
        for i in range(9):   # babado do avental
            s.forma(br, [(math.cos(q) * 0.0145, math.sin(q) * 0.0145) for q in [k * math.pi / 6 for k in range(12)]], (i - 4) * 0.0225, -0.036, e=0.009)
        for x in (-1, 1):
            s.fio(br, [(0.045 * x, 0.258), (0.054 * x, 0.3), (0.05 * x, 0.332)], 0.0065, sobe=0.8)
        verm = cor("lenco_verm", (0.8, 0.14, 0.14))
        s.forma(verm, CORACAO, 0, 0.072, 0.03, 0.006)
        s.forma(verm, [(-0.012, 0.0), (-0.036, 0.016), (-0.036, -0.016)], 0, 0.262, e=0.01)
        s.forma(verm, [(0.012, 0.0), (0.036, -0.016), (0.036, 0.016)], 0, 0.262, e=0.01)
        s.botao(verm, 0, 0.262, 0.009, 0.014)
        s.fio(cor("renda", (0.98, 0.94, 0.86)), [(-0.044, 0.245), (0, 0.24), (0.044, 0.245)], 0.0022)
        s.volta(br, 0.33, 0.008, 0.012)
        for x in (-1, 1):   # laço nas costas
            s.forma(br, [(0, 0.008), (0.05 * x, 0.03), (0.055 * x, -0.02), (0, -0.008)][::-x], 0, 0.128, e=0.011, atras=True)
    c.depois(f)


def gator(c):   # Valdir: aventureiro do deserto; colete de couro remendado com costura grossa, calça mostarda rasgada no joelho, faixas nos pulsos
    couro, esc, claro, crua = cor("couro_terra", (0.55, 0.27, 0.11)), cor("couro_escuro", (0.3, 0.16, 0.08)), cor("couro_claro", (0.7, 0.42, 0.2)), cor("linha_crua", (0.93, 0.83, 0.62))
    cal, cal2, faixa, dente = cor("calca_must", (0.66, 0.5, 0.17)), cor("calca_remendo", (0.48, 0.35, 0.13)), cor("faixa_pulso", (0.42, 0.33, 0.24)), cor("dente_colar", (0.97, 0.94, 0.82))
    dente_ = lambda a, n, f: 2 * abs((a * n / (2 * math.pi) + f) % 1 - 0.5)   # serrilha de pano rasgado
    barra = lambda p: c.fimcalca + 0.012 + 0.03 * dente_(math.atan2(abs(p.x) - 0.09, p.y), 7, 0.2 if p.x > 0 else 0.7) * (1.0 if p.x > 0 else 0.6)
    furo = lambda p: (1 - math.hypot((p.x - 0.094) / 0.027, (p.z + 0.1) / 0.034) - 0.16 * math.cos(6 * math.atan2(p.z + 0.1, p.x - 0.094))) * 0.03 if p.y > 0 else -1   # joelho à mostra
    c.pinta(cal, lambda p: min(c.perna(barra(p))(p), -furo(p)), 0.009)
    c.pinta(couro, lambda p: min(c.tronco(0.052 + 0.014 * dente_(math.atan2(p.x, p.y), 9, 0.3))(p), 1 if p.y < 0 or not c.frente(p) else abs(p.x) / c.k - 0.016 - max(0.0, p.z - 0.2) * 0.32), 0.0135)
    c.pinta(esc, lambda p: min(c.tronco(0.05)(p), abs(p.x) / c.k - 0.016 - max(0.0, p.z - 0.2) * 0.32, 0.027 + max(0.0, p.z - 0.2) * 0.32 - abs(p.x) / c.k) if c.frente(p) else -1, 0.0165)   # beirada do couro
    cinto(c, esc, cor("ouro_fosco", OURO), 0.02, 0.05)
    c.pinta(faixa, lambda p: min(c.manga(0.25)(p), c.desce(p) - 0.175), 0.006)

    def f(s):
        rem = lambda x, z, w, h, m, atras=False: (s.forma(m, [(-w, -h * 0.9), (w * 0.9, -h), (w, h * 0.85), (-w * 0.92, h)], x, z, e=0.005, atras=atras),
                                                [s.fio(crua, [(x + a * w * 0.82, z + b * h), (x + a * w * 1.22, z + b * h * 1.05)], 0.0016, atras, 1.5) for a in (-1, 1) for b in (-0.55, 0.0, 0.55)])
        rem(-0.07, 0.115, 0.025, 0.024, claro)
        rem(0.072, 0.205, 0.021, 0.026, esc)
        rem(0.035, 0.2, 0.036, 0.034, claro, True)
        rem(-0.04, 0.11, 0.026, 0.024, esc, True)
        for k in range(4):   # o colete fecha com pontos de cordão
            z = 0.085 + k * 0.03
            s.fio(crua, [(-0.025, z), (0.025, z + 0.012)], 0.0024, sobe=2.2)
        s.fio(crua, [(0.0, 0.275), (0.0, 0.1)], 0.0017, True, 1.5)   # costura do meio das costas
        for k in range(6):
            s.fio(crua, [(-0.01, 0.115 + k * 0.029), (0.01, 0.125 + k * 0.029)], 0.0017, True, 1.8)
        s.volta(esc, 0.31, 0.0035, 0.35)   # cordão com dentes
        for k in range(-2, 3):
            x, z = k * 0.02, 0.268 + abs(k) * 0.009
            s.forma(dente, [(-0.0065, 0.006), (0.0065, 0.006), (0.001, -0.022 + abs(k) * 0.003)], x, z, e=0.009)
        for d in (0.178, 0.196, 0.214, 0.23):   # voltas da faixa no pulso
            s.pulso(cal2, d, 0.0032)
        s.forma(cal2, [(-0.02, -0.022), (0.018, -0.024), (0.02, 0.02), (-0.018, 0.024)], -0.088 / s.k, -0.05, e=0.005)
    c.depois(f)


def horse(c):   # Zé Galope: o macacão jeans de fazenda que era do Valdir
    macacao(c, tec("xadrez_creme"), cor("camisa_cav_dobra", (0.62, 0.72, 0.8)))


def macacao(c, x_, dobra):
    j, ouro, lin = tec("jeans"), cor("ouro_fosco", OURO), cor("linha", (0.96, 0.76, 0.4))
    c.calca(j)
    c.pinta(x_, c.tronco(0.05), 0.006)
    c.pinta(x_, c.manga(0.15), 0.0085)
    c.pinta(dobra, lambda p: min(c.manga(0.15)(p), c.desce(p) - 0.13), 0.012)
    c.pinta(j, lambda p: min(0.118 - p.z, c.tronco(-0.03)(p)) if c.tronco(-0.03)(p) > -0.01 else -1, 0.0095)
    c.pinta(j, lambda p: min(0.07 * c.k - abs(p.x), 0.235 - p.z, p.z - 0.1) if c.frente(p) else -1, 0.0105)
    c.pinta(j, lambda p: min(0.05 * c.k - abs(p.x), 0.2 - p.z, p.z - 0.1) if p.y < 0 and c.dtorso(p) < 0.03 else -1, 0.0105)

    def f(s):
        for x in (-1, 1):
            s.forma(j, [(0.045, 0.228), (0.068, 0.228), (0.08, 0.318), (0.054, 0.325)] if x > 0 else espelha([(0.045, 0.228), (0.068, 0.228), (0.08, 0.318), (0.054, 0.325)]), e=0.0065)
            tr = [(0.01, 0.185), (0.036, 0.185), (0.082, 0.322), (0.056, 0.326)]
            s.forma(j, tr if x > 0 else espelha(tr), e=0.0065, atras=True)
            s.botao(ouro, 0.056 * x, 0.222, 0.0105, 0.01)
            s.fio(lin, [(0.098 * x, 0.112), (0.07 * x, 0.084), (0.07 * x, 0.055)], 0.0017)
        bolso(s, j, 0, 0.178, 0.036, 0.026, lin)
        s.fio(lin, [(-0.036, 0.198), (-0.036, 0.166), (-0.02, 0.154), (0.02, 0.154), (0.036, 0.166), (0.036, 0.198)], 0.0016, sobe=3.5)
        s.fio(lin, [(-0.064, 0.232), (0.064, 0.232)], 0.0018)
        s.volta(lin, 0.114, 0.0018)
        colarinho(s, x_, 0.29)
        s.forma(tec("xadrez_vermelho"), [(-0.026, -0.024), (0.022, -0.027), (0.026, 0.022), (-0.022, 0.026)], -0.092 / s.k, -0.1, e=0.005)
        s.forma(cor("folha", (0.35, 0.66, 0.25)), [(0, 0), (0.007, 0.012), (0, 0.03), (-0.007, 0.012)], 0.02, 0.203, e=0.008)
    c.depois(f)


def capybara(c):   # Mestre Capi: quimono verde-água cruzado, faixa preta e calça larga
    k_, br, pr = cor("quimono", (0.5, 0.78, 0.72)), cor("quimono_claro", (0.93, 0.96, 0.9)), cor("preto", PRETO)
    c.calca(cor("calca_quimono", (0.86, 0.88, 0.8)))
    c.pinta(k_, c.tronco(-0.035, True), 0.0115)
    c.pinta(k_, c.manga(0.21), 0.013)
    c.pinta(br, lambda p: min(c.manga(0.21)(p), c.desce(p) - 0.19), 0.015)
    c.pinta(br, lambda p: min(c.tronco(-0.035, True)(p), -0.008 - p.z), 0.0135)
    c.pinta(cor("camiseta_zen", (0.98, 0.95, 0.86)), lambda p: min(0.052 - abs(p.x) / c.k, p.z - 0.24 - abs(p.x) / c.k * 1.3) if c.frente(p) else -1, 0.004)
    c.pinta(pr, lambda p: min(p.z - 0.088, 0.124 - p.z) if c.tronco(0)(p) > 0 else -1, 0.0165)

    def f(s):
        s.fio(br, [(-0.058, 0.335), (-0.044, 0.285), (0.0, 0.232), (0.046, 0.172), (0.076, 0.13)], 0.0095, sobe=0.5)
        s.fio(br, [(0.058, 0.335), (0.044, 0.285), (0.004, 0.236)], 0.0095, sobe=0.3)
        s.forma(pr, [(-0.017, -0.015), (0.017, -0.017), (0.019, 0.016), (-0.015, 0.018)], 0, 0.106, e=0.012)
        s.forma(pr, [(-0.012, 0.0), (0.01, 0.0), (0.0, -0.085), (-0.03, -0.08)], -0.004, 0.1, e=0.012)
        s.forma(pr, [(-0.01, 0.0), (0.012, 0.0), (0.036, -0.074), (0.008, -0.08)], 0.004, 0.1, e=0.01)
        verm = cor("lenco_verm", (0.8, 0.14, 0.14))
        s.forma(cor("ouro_fosco", OURO), [(-0.011, 0), (0.011, 0), (0.0135, 0.01), (-0.0085, 0.01)], 0.022, 0.038, e=0.0125)
        s.forma(cor("laranja", (0.98, 0.56, 0.12)), [(math.cos(q) * 0.021, math.sin(q) * 0.021) for q in [k * math.pi / 9 for k in range(18)]], 0.077, 0.225, e=0.005)   # a laranja sagrada bordada
        s.forma(cor("folha", (0.35, 0.66, 0.25)), [(0, 0), (0.013, 0.006), (0.021, 0.018), (0.006, 0.014)], 0.078, 0.243, e=0.007)
        s.fio(br, [(-0.02, 0.215), (0.02, 0.215)], 0.001, atras=True)
        s.forma(cor("laranja", (0.98, 0.56, 0.12)), [(math.cos(q) * 0.05, math.sin(q) * 0.05) for q in [k * math.pi / 12 for k in range(24)]], 0, 0.22, e=0.005, atras=True)
        s.forma(cor("folha", (0.35, 0.66, 0.25)), [(0, 0), (0.03, 0.012), (0.044, 0.036), (0.012, 0.03)], 0, 0.262, e=0.008, atras=True)
    c.depois(f)


def dog(c):   # Caramelo: uniforme de futebol amarelo com gola verde, número 10 e calção azul
    am, vd, az = cor("camisa_time", (1.0, 0.82, 0.12)), cor("verde_time", (0.1, 0.52, 0.28)), cor("azul_time", (0.14, 0.27, 0.68))
    c.calca(az, -0.13)
    c.pinta(am, c.tronco(0.05), 0.0095)
    c.pinta(am, c.manga(0.12), 0.0105)
    c.pinta(vd, lambda p: min(c.manga(0.12)(p), c.desce(p) - 0.103), 0.0125)
    c.pinta(vd, lambda p: min(c.tronco(0.05)(p), 0.061 - p.z), 0.0105)
    c.pinta(cor("branco", BRANCO), lambda p: min(c.perna(-0.13)(p), -0.106 - p.z), 0.0105)
    c.pinta(vd, lambda p: 0.0065 - abs(c.decote(p) - 0.002) if p.z > 0.27 else -1, 0.0145)   # gola: a própria beirada da camisa

    def f(s):
        def num(e, z, atras, x0=0.0):
            s.fio(vd, [(x0 - 0.019 * e - 0.006 * e, z + 0.012 * e), (x0 - 0.014 * e, z + 0.022 * e), (x0 - 0.014 * e, z - 0.022 * e)], 0.0056 * e ** 0.6, atras)
            s.fio(vd, [(x0 + 0.013 * e + math.cos(a) * 0.011 * e, z + math.sin(a) * 0.02 * e) for a in [k * math.pi / 8 for k in range(17)]], 0.0056 * e ** 0.6, atras)
        num(1.0, 0.17, False)
        s.forma(vd, ESTRELA, 0.062, 0.24, 0.0165, 0.005)
        e = 2.1   # nas costas o número é espelhado, para ler certo por trás
        s.fio(vd, [((0.025 * e), 0.19 + 0.012 * e), (0.014 * e, 0.19 + 0.022 * e), (0.014 * e, 0.19 - 0.022 * e)], 0.009, True)
        s.fio(vd, [(-0.013 * e + math.cos(a) * 0.011 * e, 0.19 + math.sin(a) * 0.02 * e) for a in [k * math.pi / 8 for k in range(17)]], 0.009, True)
    c.depois(f)


def donkey(c):   # Doutor Jumêncio: jaleco aberto, camisa verde com gravata, estetoscópio e crachá
    br, som = cor("jaleco", (0.96, 0.97, 0.98)), cor("jaleco_dobra", (0.84, 0.87, 0.91))
    c.calca(cor("calca_dr", (0.18, 0.3, 0.25)))
    c.pinta(br, c.tronco(-0.09, True), 0.0125)
    c.pinta(br, c.manga(0.262), 0.0105)
    c.pinta(som, lambda p: min(c.manga(0.262)(p), c.desce(p) - 0.243), 0.0125)
    abertura(c, cor("camisa_dr", (0.45, 0.68, 0.54)), 0.034, 0.055, -0.1, g=0.004)
    c.pinta(cor("calca_dr", (0.18, 0.3, 0.25)), lambda p: min(0.07 - p.z, 0.04 * c.k - abs(p.x)) if p.y > 0.0 and p.z > -0.1 else -1, 0.003)
    c.pinta(cor("grav_dr", (0.72, 0.2, 0.2)), lambda p: min(0.011 + (0.33 - p.z) * 0.055 - abs(p.x), 0.336 - p.z, p.z - 0.105 - abs(p.x)) if c.frente(p) else -1, 0.0075)

    def f(s):
        lap = [(0.036, 0.165), (0.066, 0.23), (0.082, 0.262), (0.066, 0.266), (0.076, 0.316), (0.052, 0.334), (0.046, 0.26)]
        s.forma(som, lap, e=0.007)
        s.forma(som, espelha(lap), e=0.007)
        pr, me = cor("preto", PRETO), cor("metal", (0.8, 0.83, 0.88))
        s.fio(pr, [(-0.062, 0.335), (-0.066, 0.27), (-0.046, 0.2), (-0.012, 0.176), (0.03, 0.196), (0.062, 0.26), (0.062, 0.335)], 0.0055, sobe=1.7)
        s.fio(pr, [(-0.012, 0.176), (-0.01, 0.14)], 0.0055, sobe=1.7)
        s.botao(me, -0.01, 0.13, 0.0165, 0.013)
        s.botao(pr, -0.01, 0.13, 0.009, 0.017)
        bolso(s, br, 0.086, 0.215, 0.024, 0.024, som)
        s.fio(cor("caneta", (0.15, 0.35, 0.85)), [(0.078, 0.246), (0.078, 0.222)], 0.0042, sobe=1.6)
        s.fio(cor("lenco_verm", (0.8, 0.14, 0.14)), [(0.092, 0.244), (0.092, 0.222)], 0.0042, sobe=1.6)
        for x in (-1, 1):
            bolso(s, br, 0.095 * x, 0.05, 0.032, 0.034, som)
        s.forma(me, [(-0.02, -0.013), (0.02, -0.013), (0.02, 0.013), (-0.02, 0.013)], -0.09, 0.205, e=0.006)   # crachá
        s.forma(cor("lenco_verm", (0.8, 0.14, 0.14)), [(-0.004, -0.009), (0.004, -0.009), (0.004, -0.004), (0.009, -0.004), (0.009, 0.004), (0.004, 0.004), (0.004, 0.009), (-0.004, 0.009), (-0.004, 0.004), (-0.009, 0.004), (-0.009, -0.004), (-0.004, -0.004)], -0.09, 0.205, 1.0, 0.0085)
    c.depois(f)


def sloth(c):   # Lindalva: blusão de tricô folgado de gola alta, com preguiça bordada em flor
    la, cl = tec("trico_verde"), cor("trico_claro", (0.93, 0.9, 0.74))
    c.calca(cor("calca_mole", (0.46, 0.4, 0.34)))
    c.pinta(la, c.tronco(0.03), 0.014)
    c.pinta(la, c.manga(0.25), 0.0135)
    c.pinta(cl, lambda p: min(c.tronco(0.03)(p), 0.056 - p.z), 0.0115)
    c.pinta(cl, lambda p: min(c.manga(0.25)(p), c.desce(p) - 0.224), 0.011)
    gola(c, cl, 0.012, 0.02, sobe=0.03)   # gola alta de tricô

    def f(s):
        for z in (0.21, 0.245):
            for lado in (False, True):
                s.fio(cl, [(-0.092, z), (0.092, z)], 0.0055, lado)
        for z in (0.09, 0.125):
            s.pulso(cl, z, 0.0055)
        ro, am = cor("flor", (0.98, 0.55, 0.65)), cor("miolo", (1.0, 0.82, 0.3))
        for x, z, e in ((0, 0.16, 1.0), (-0.066, 0.13, 0.62), (0.066, 0.13, 0.62)):
            s.forma(ro, [(math.cos(q) * (0.022 + 0.0085 * math.cos(q * 5)) * e, math.sin(q) * (0.022 + 0.0085 * math.cos(q * 5)) * e) for q in [k * math.pi / 15 for k in range(30)]], x, z, e=0.006)
            s.botao(am, x, z, 0.0085 * e, 0.011)
        fo = cor("folha", (0.35, 0.62, 0.25))
        s.fio(fo, [(-0.05, 0.125), (-0.03, 0.138), (-0.018, 0.146)], 0.0032)
        s.fio(fo, [(0.05, 0.125), (0.03, 0.138), (0.018, 0.146)], 0.0032)
    c.depois(f)


def sheep(c):   # Méri Lã: roupão de cetim cor-de-rosa com barra de pelúcia, faixa e laço
    r_, fe, fx = tec("bolinha_rosa"), cor("pelucia", (1.0, 0.98, 0.95)), cor("faixa_rosa", (0.86, 0.36, 0.56))
    c.calca(cor("calca_pij", (0.98, 0.84, 0.9)))
    c.pinta(r_, c.tronco(-0.06, True), 0.011)
    c.pinta(r_, c.manga(0.25), 0.012)
    c.pinta(cor("camisola", (0.99, 0.9, 0.94)), lambda p: min(0.06 - abs(p.x) / c.k, p.z - 0.2 - abs(p.x) / c.k * 1.9) if c.frente(p) else -1, 0.004)
    c.pinta(fx, lambda p: min(p.z - 0.095, 0.128 - p.z) if c.tronco(0)(p) > 0 else -1, 0.0165)

    def f(s):
        s.fofo(fe, 0.243, 0.0185)
        for x in (-1, 1):
            for i in range(8):   # gola de pelúcia cruzando no peito
                t = i / 7
                s.botao(fe, (0.066 - 0.064 * t ** 1.3) * x, 0.325 - 0.135 * t, 0.0165, 0.012)
        s.gola_fofa(fe, 0.33, 0.018, 13, 0.01)
        for x in (-1, 1):
            s.forma(fx, [(0, 0.007), (0.042 * x, 0.026), (0.05 * x, 0.0), (0.042 * x, -0.022), (0, -0.007)][::x], 0, 0.112, e=0.014)
            s.forma(fx, [(0.0, 0.0), (0.018 * x, 0.0), (0.036 * x, -0.07), (0.012 * x, -0.066)][::-x], 0, 0.11, e=0.011)
        s.botao(fx, 0, 0.112, 0.012, 0.019)
        s.forma(fe, CORACAO, 0.078, 0.215, 0.0175, 0.005)
    c.depois(f)


def chihuahua(c):   # Pitoco: jaqueta de couro de motoqueiro com tachas, camiseta vermelha e coleira de espinhos
    pr, br, me = cor("couro_preto", (0.13, 0.12, 0.15)), cor("caveira", BRANCO), cor("metal", (0.8, 0.83, 0.88))
    c.calca(tec("jeans_escuro"))
    c.pinta(pr, c.tronco(0.07), 0.0125)
    c.pinta(pr, c.manga(0.26), 0.011)
    c.depois(lambda s: s.pulso(cor("couro_clr", (0.24, 0.23, 0.28)), 0.257, 0.006))
    c.pinta(cor("couro_clr", (0.24, 0.23, 0.28)), lambda p: min(c.manga(0.26)(p), c.desce(p) - 0.24), 0.0125)
    c.pinta(cor("couro_clr", (0.24, 0.23, 0.28)), lambda p: min(c.tronco(0.07)(p), 0.092 - p.z), 0.0145)
    abertura(c, cor("camiseta_verm", (0.86, 0.17, 0.17)), 0.036, 0.06, 0.05, g=0.004)
    cinto(c, cor("couro_esc", (0.28, 0.15, 0.08)), me, 0.034, 0.056)

    def f(s):
        cl = cor("couro_clr", (0.24, 0.23, 0.28))
        lap = [(0.038, 0.175), (0.082, 0.222), (0.09, 0.262), (0.068, 0.27), (0.078, 0.314), (0.05, 0.334), (0.046, 0.26)]
        s.forma(cl, lap, e=0.0075)
        s.forma(cl, espelha(lap), e=0.0075)
        for x in (-1, 1):
            s.botao(me, 0.074 * x, 0.236, 0.0058, 0.012)
            s.botao(me, 0.065 * x, 0.302, 0.0058, 0.012)
            s.fio(me, [(0.04 * x, 0.095), (0.041 * x, 0.172)], 0.0033, sobe=1.0)
            s.fio(me, [(0.07 * x, 0.128), (0.098 * x, 0.15)], 0.003)
        s.volta(cor("coleira", (0.8, 0.14, 0.14)), 0.326, 0.0085, 0.012, 0.4)
        for i in range(11):   # espinhos (de plástico)
            a = (i - 5) * 0.38
            g = Vector((math.sin(a), math.cos(a), 0))
            c_, n = s.roda(0.326, g, 0.012)
            if c_ is not None:
                e = C.lathe(me, [(0.0062, 0), (0.0045, 0.008), (0, 0.021)])
                e.data.transform(Matrix.Translation(c_ + n * 0.007) @ Vector((0, 0, 1)).rotation_difference(g).to_matrix().to_4x4())
                s.prende(e)
        # osso branco na camiseta
        s.forma(br, [(-0.018, 0.0055), (-0.022, 0.013), (-0.031, 0.011), (-0.03, 0.0), (-0.031, -0.011), (-0.022, -0.013), (-0.018, -0.0055), (0.018, -0.0055), (0.022, -0.013), (0.031, -0.011), (0.03, 0.0), (0.031, 0.011), (0.022, 0.013), (0.018, 0.0055)], 0, 0.205, e=0.0045)
        s.forma(br, [(a * 1.0, b * 1.0) for a, b in [(-0.035, 0.0105), (-0.044, 0.026), (-0.06, 0.022), (-0.058, 0.0), (-0.06, -0.022), (-0.044, -0.026), (-0.035, -0.0105), (0.035, -0.0105), (0.044, -0.026), (0.06, -0.022), (0.058, 0.0), (0.06, 0.022), (0.044, 0.026), (0.035, 0.0105)]], 0, 0.2, e=0.005, atras=True)
    c.depois(f)


def monkey(c):   # Zeca Orelhão: colete de circo com galões dourados, camisa listrada e gravatinha
    verm, ouro, li = cor("colete_circo", (0.76, 0.12, 0.16)), cor("ouro_fosco", OURO), tec("listra_circo")
    c.calca(cor("calca_circo", (0.16, 0.2, 0.42)))
    c.pinta(cor("camisa_circo", (1.0, 0.82, 0.26)), c.tronco(0.05), 0.005)
    c.pinta(li, c.manga(0.2), 0.0115)
    c.pinta(ouro, lambda p: min(c.manga(0.2)(p), c.desce(p) - 0.182), 0.0125)
    c.pinta(verm, lambda p: min(c.tronco(0.062)(p) - (0.0 if p.y < 0 else max(0, 0.03 - abs(p.x) / c.k) * 0.8), 0.038 - c.desce(p) if p.z > 0.2 and c.dbraco(p) < 0.03 else 1), 0.0115)
    abertura(c, cor("camisa_circo", (1.0, 0.82, 0.26)), 0.012, 0.056, 0.05, g=0.004)
    cinto(c, cor("couro_esc", (0.28, 0.15, 0.08)), ouro, 0.03, 0.054)

    def f(s):
        for x in (-1, 1):
            s.fio(ouro, [(0.017 * x, 0.075), (0.036 * x, 0.2), (0.056 * x, 0.31)], 0.0042, sobe=1.0)
            for z in (0.12, 0.155, 0.19):   # alamares
                d = 0.026 + (z - 0.12) * 0.17
                s.fio(ouro, [(d * x, z), ((d + 0.036) * x, z)], 0.0036, sobe=1.0)
                s.botao(ouro, (d + 0.04) * x, z, 0.0075, 0.008)
            s.forma(ouro, [(-0.022, 0.005), (0.022, 0.005), (0.02, -0.005), (-0.02, -0.005)], 0.088 * x, 0.118, e=0.005)
            az = cor("azul_laco", (0.16, 0.4, 0.85))
            s.forma(az, [(0, 0.008), (0.038 * x, 0.024), (0.042 * x, 0), (0.038 * x, -0.022), (0, -0.008)][::x], 0, 0.3, e=0.012)
        s.botao(cor("azul_laco", (0.16, 0.4, 0.85)), 0, 0.3, 0.011, 0.017)
        s.volta(cor("camisa_circo", (1.0, 0.82, 0.26)), 0.328, 0.009, 0.012)
    c.depois(f)


def squirrel(c):   # Zé Pinhão: colete de lã verde cheio de bolsos com pinhão, camisa xadrez de flanela e lenço
    lã, xa, br = cor("colete_mato", (0.24, 0.36, 0.2)), tec("xadrez_creme"), cor("couro_esc", (0.28, 0.15, 0.08))
    pi, pi2 = cor("pinhao", (0.6, 0.27, 0.1)), cor("pinhao_ponta", (0.93, 0.78, 0.5))
    c.calca(cor("calca_marrom", (0.36, 0.25, 0.16)))
    c.pinta(xa, c.tronco(0.05), 0.005)
    c.pinta(xa, c.manga(0.25), 0.0105)
    c.pinta(cor("punho_mato", (0.86, 0.76, 0.6)), lambda p: min(c.manga(0.25)(p), c.desce(p) - 0.232), 0.0125)
    c.pinta(lã, lambda p: min(c.tronco(0.06)(p), 0.038 - c.desce(p) if p.z > 0.2 and c.dbraco(p) < 0.03 else 1), 0.0125)
    abertura(c, xa, 0.014, 0.05, 0.06, g=0.004)

    def f(s):
        for x in (-1, 1):
            bolso(s, lã, 0.08 * x, 0.125, 0.032, 0.03, br, REDONDO)
            for k in (-1, 0, 1):   # pinhões saindo do bolso
                s.forma(pi, [(-0.0065, -0.014), (0.0065, -0.014), (0.0075, 0.004), (0, 0.016), (-0.0075, 0.004)], (0.08 + k * 0.0155) * x, 0.16 + 0.004 * (k == 0), e=0.007)
                s.botao(pi2, (0.08 + k * 0.0155) * x, 0.174 + 0.004 * (k == 0), 0.0035, 0.007)
            s.fio(br, [(0.018 * x, 0.08), (0.03 * x, 0.2), (0.05 * x, 0.31)], 0.0038, sobe=1.0)
        s.fio(br, [(-0.098, 0.3), (-0.02, 0.215), (0.07, 0.19)], 0.0062, sobe=1.1)   # bandoleira
        for k in range(4):
            s.forma(pi, [(-0.0062, -0.013), (0.0062, -0.013), (0.007, 0.004), (0, 0.015), (-0.007, 0.004)], -0.082 + k * 0.025, 0.291 - k * 0.026, e=0.013)
        le = cor("lenco_mato", (0.85, 0.32, 0.12))
        s.volta(le, 0.325, 0.013, 0.02, 0.4)
        s.forma(le, [(-0.028, 0.012), (0.028, 0.012), (0.004, -0.04), (-0.004, -0.04)], 0, 0.284, e=0.01)
    c.depois(f)


def snowleopard(c):   # Duda Nevasca: jaqueta de neve azul em gomos, gola de pelúcia, zíper e florzinha de gelo
    az, es, br = cor("neve_azul", (0.36, 0.62, 0.86)), cor("neve_esc", (0.2, 0.4, 0.68)), cor("pelucia_neve", (0.98, 0.97, 0.95))
    c.calca(cor("calca_neve", (0.2, 0.23, 0.36)))
    c.pinta(az, c.tronco(0.05), 0.0165)
    c.pinta(az, c.manga(0.262), 0.0145)
    c.pinta(es, lambda p: min(c.tronco(0.05)(p), p.z - 0.24), 0.0165)
    c.pinta(es, lambda p: min(c.manga(0.262)(p), 0.05 - c.desce(p)), 0.0145)

    def f(s):
        for z in (0.105, 0.15, 0.195, 0.24):   # costura dos gomos
            s.volta(es, z, 0.0032, 0.0, 0.1)
        for d in (0.09, 0.135, 0.18, 0.225):
            s.pulso(es, d, 0.0032, 0.1)
        s.fio(cor("ziper", (0.85, 0.87, 0.92)), [(0, 0.062), (0, 0.31)], 0.0042, sobe=0.9)
        s.gola_fofa(br, 0.322, 0.026, 17, 0.012)
        for d in (0.262,):
            s.pulso(br, d, 0.0135, 0.2)
        s.volta(br, 0.062, 0.013, 0.0, 0.3)
        for k in range(3):   # floco de neve bordado no peito
            a = math.pi * k / 3
            dx, dz = math.cos(a) * 0.019, math.sin(a) * 0.019
            s.fio(br, [(0.066 - dx, 0.212 - dz), (0.066 + dx, 0.212 + dz)], 0.0028, sobe=1.0)
        for k in range(6):
            a = math.pi * k / 3
            s.botao(br, 0.066 + math.cos(a) * 0.021, 0.212 + math.sin(a) * 0.021, 0.0042, 0.004)
        for x in (-1, 1):
            s.fio(es, [(0.062 * x, 0.128), (0.09 * x, 0.092)], 0.0045, sobe=1.0)
    c.depois(f)


def dachshund(c):   # Bruna: suéter marinho de tranças, gola alta
    la, cl = tec("trico_marinho"), cor("marinho_claro", (0.2, 0.27, 0.52))
    esc = cor("marinho_esc", (0.085, 0.115, 0.28))
    c.calca(esc)
    c.pinta(la, c.tronco(0.045), 0.0125)
    c.pinta(la, c.manga(0.258), 0.0115)
    c.depois(lambda s: s.pulso(cl, 0.255, 0.0065))
    c.pinta(esc, lambda p: min(c.tronco(0.045)(p), 0.074 - p.z), 0.0105)
    c.pinta(esc, lambda p: min(c.manga(0.258)(p), c.desce(p) - 0.232), 0.01)

    def f(s):
        s.volta(esc, 0.33, 0.0165, 0.006, 0.3)
        s.volta(esc, 0.352, 0.0155, 0.004, 1.2)
        for x in (-0.055, 0.0, 0.055):   # tranças
            for f_ in (0, math.pi):
                s.fio(cl, [(x + math.sin(k * 0.62 + f_) * 0.0095, 0.082 + k * 0.0098) for k in range(22)], 0.0046, sobe=0.7)
        for x in (-0.028, 0.028):
            s.fio(esc, [(x, 0.08), (x, 0.295)], 0.0022)
        for i in range(-7, 8):   # sanfona da barra
            s.fio(esc, [(i * 0.0165, 0.05), (i * 0.0165, 0.07)], 0.0028)
    c.depois(f)


def rabbit(c):   # Cartolino: colete roxo de mágico com estrelas, camisa branca de punho largo e gravata-borboleta
    br, rx, ou = cor("camisa_mag", (0.97, 0.97, 0.98)), cor("roxo_mag", (0.36, 0.17, 0.55)), cor("ouro_fosco", OURO)
    vm, es = cor("forro_mag", (0.85, 0.16, 0.3)), cor("roxo_esc", (0.25, 0.11, 0.4))
    c.calca(cor("calca_mag", (0.13, 0.12, 0.17)))
    c.pinta(br, c.tronco(0.05), 0.006)
    c.pinta(br, c.manga(0.255), 0.0115)
    c.pinta(cor("punho_mag", (0.86, 0.87, 0.92)), lambda p: min(c.manga(0.255)(p), c.desce(p) - 0.228), 0.0135)
    c.pinta(rx, lambda p: min(c.tronco(0.05)(p), 0.036 - c.desce(p) if p.z > 0.2 and c.dbraco(p) < 0.03 else 1), 0.0118)
    c.pinta(es, lambda p: min(c.tronco(0.05)(p), 0.07 - p.z), 0.0132)
    abertura(c, br, 0.022, 0.064, 0.19, g=0.005)
    gola(c, br, 0.008, 0.015, sobe=0.008)

    def f(s):
        lap = [(0.022, 0.196), (0.05, 0.245), (0.07, 0.3), (0.05, 0.332), (0.038, 0.27)]
        s.forma(es, lap, e=0.0075)
        s.forma(es, espelha(lap), e=0.0075)
        for z in (0.1, 0.135, 0.17):
            s.botao(ou, 0, z, 0.0085, 0.012)
        for x, z, t in ((-0.07, 0.12, 0.014), (0.075, 0.15, 0.011), (-0.085, 0.19, 0.009), (0.062, 0.092, 0.009), (-0.045, 0.085, 0.008), (0.09, 0.215, 0.01)):
            s.forma(ou, [(math.sin(math.pi * q / 5) * (t if q % 2 == 0 else t * 0.42), math.cos(math.pi * q / 5) * (t if q % 2 == 0 else t * 0.42)) for q in range(10)], x, z, e=0.004)
        s.fio(ou, [(0.02, 0.135), (0.05, 0.118), (0.078, 0.128)], 0.0028, sobe=1.2)   # corrente do relógio
        for x in (-1, 1):
            s.forma(vm, [(0, 0.009), (0.042 * x, 0.026), (0.046 * x, 0), (0.042 * x, -0.024), (0, -0.009)][::x], 0, 0.312, e=0.013)
        s.botao(vm, 0, 0.312, 0.0115, 0.018)
        s.forma(ou, [(math.sin(math.pi * q / 5) * (0.05 if q % 2 == 0 else 0.021), math.cos(math.pi * q / 5) * (0.05 if q % 2 == 0 else 0.021)) for q in range(10)], 0, 0.2, e=0.005, atras=True)
    c.depois(f)


def rat(c):   # Tião Gambiarra: colete refletivo laranja de eletricista, camiseta marinho e cinto de ferramentas com fita isolante
    la, fx, am = cor("refletivo", (1.0, 0.46, 0.08)), cor("faixa_prata", (0.86, 0.89, 0.92)), cor("faixa_limao", (0.86, 0.95, 0.25))
    mr, br, pr = cor("camiseta_mar", (0.15, 0.2, 0.34)), cor("couro_esc", (0.28, 0.15, 0.08)), cor("preto", PRETO)
    c.calca(cor("calca_cargo", (0.36, 0.37, 0.33)))
    c.pinta(mr, c.tronco(0.04), 0.005)
    c.pinta(mr, c.manga(0.125), 0.0105)
    c.pinta(la, lambda p: min(c.tronco(0.058)(p), 0.038 - c.desce(p) if p.z > 0.2 and c.dbraco(p) < 0.03 else 1), 0.0125)
    c.pinta(am, lambda p: min(c.tronco(0.058)(p), 0.021 - abs(p.z - 0.143)) if c.dbraco(p) > 0.012 or p.z < 0.2 else -1, 0.0132)   # faixa refletiva: limão com prata no meio
    c.pinta(fx, lambda p: min(c.tronco(0.058)(p), 0.0115 - abs(p.z - 0.143)) if c.dbraco(p) > 0.012 or p.z < 0.2 else -1, 0.0138)
    abertura(c, mr, 0.01, 0.05, 0.058, g=0.005)
    cinto(c, br, cor("metal", (0.8, 0.83, 0.88)), 0.022, 0.05)

    def f(s):
        for x in (-1, 1):
            s.fio(fx, [(0.05 * x, 0.166), (0.056 * x, 0.24), (0.066 * x, 0.305)], 0.0062, sobe=0.8)   # suspensório refletivo
            s.fio(pr, [(0.012 * x, 0.064), (0.024 * x, 0.18), (0.047 * x, 0.312)], 0.0032, sobe=1.0)
        # bolso do cinto: chave de fenda e alicate
        bolso(s, br, -0.088, 0.026, 0.026, 0.03, cor("couro_clr", (0.24, 0.23, 0.28)))
        s.fio(cor("cabo_verm", (0.88, 0.16, 0.14)), [(-0.1, 0.05), (-0.102, 0.078)], 0.0068, sobe=1.6)
        s.fio(cor("cabo_azul", (0.12, 0.4, 0.85)), [(-0.08, 0.05), (-0.077, 0.074)], 0.0056, sobe=1.6)
        # rolo de fita isolante pendurado do outro lado
        c_, n = s.em(0.085, 0.02)
        g = Vector((0, 0, 1)).rotation_difference(n).to_matrix().to_4x4()
        for m, prof in ((pr, [(0.013, 0.0), (0.026, 0.0), (0.0275, 0.002), (0.0275, 0.013), (0.026, 0.015), (0.013, 0.015)]), (cor("papelao", (0.78, 0.6, 0.38)), [(0.0135, -0.001), (0.0135, 0.0162), (0.0105, 0.0162), (0.0105, -0.001)])):
            e = C.lathe(m, prof)
            e.data.transform(Matrix.Translation(c_ + n * 0.002) @ g)
            s.prende(e)
        s.fio(br, [(0.085, 0.036), (0.085, 0.052)], 0.004, sobe=1.4)
        # crachá torto no peito
        s.forma(cor("cracha", (0.97, 0.97, 0.94)), [(-0.017, -0.012), (0.018, -0.009), (0.017, 0.013), (-0.018, 0.01)], -0.076, 0.2, e=0.0065)
        s.forma(cor("cracha_foto", (0.3, 0.55, 0.85)), [(-0.006, -0.006), (0.005, -0.006), (0.005, 0.006), (-0.006, 0.006)], -0.084, 0.2, e=0.0085)
    c.depois(f)


def panther(c):   # Rosa Choque: agasalho petróleo de atleta com listras brancas e o cinturão de campeã
    pt, es, br = cor("agasalho", (0.04, 0.42, 0.46)), cor("agasalho_esc", (0.03, 0.27, 0.32)), cor("branco", BRANCO)
    pr, ouro = cor("calca_luta", (0.12, 0.13, 0.2)), cor("ouro_fosco", OURO)
    c.calca(pr)
    c.pinta(br, lambda p: min(c.perna(-0.3)(p), 0.011 - abs(p.y)) if abs(p.x) > 0.1 and p.z < 0.04 and p.z > -0.23 else -1, 0.0098)   # listra do lado da calça
    c.pinta(pt, c.tronco(0.05), 0.0125)
    c.pinta(pt, c.manga(0.26), 0.0115)
    c.pinta(es, lambda p: min(c.manga(0.26)(p), c.desce(p) - 0.238), 0.0135)
    abertura(c, cor("top_luta", (0.12, 0.13, 0.2)), 0.004, 0.05, 0.2, g=0.005)

    def f(s):
        for x in (-1, 1):
            s.fio(br, [(0.013 * x, 0.212), (0.03 * x, 0.262), (0.055 * x, 0.318)], 0.004, sobe=1.0)
        s.fio(cor("ziper", (0.85, 0.87, 0.92)), [(0, 0.105), (0, 0.2)], 0.0036, sobe=0.9)
        for d in (0.052, 0.074):   # duas listras em cada manga
            s.pulso(br, d, 0.0042, 0.2)
        s.volta(es, 0.332, 0.0125, 0.012, 0.4)
        # cinturão: faixa preta larga, placa dourada com raio e quatro plaquinhas
        for z in (0.052, 0.066, 0.08):
            s.volta(cor("preto", PRETO), z, 0.0092, 0.0, 0.5)
        s.forma(ouro, [(math.cos(math.tau * k / 20) * 0.05, math.sin(math.tau * k / 20) * 0.037) for k in range(20)], 0, 0.068, e=0.017)
        s.forma(cor("ouro_esc", (0.75, 0.48, 0.08)), [(math.cos(math.tau * k / 20) * 0.04, math.sin(math.tau * k / 20) * 0.0285) for k in range(20)], 0, 0.068, e=0.0195)
        s.forma(cor("raio_rosa", (0.98, 0.36, 0.62)), [(0.016, 0.022), (-0.0145, -0.003), (-0.0015, -0.003), (-0.0085, -0.022), (0.015, 0.0045), (0.003, 0.0045)][::-1], 0, 0.068, e=0.0225)
        for x in (-1, 1):
            for xx, r in ((0.074, 0.018), (0.104, 0.013)):
                s.forma(ouro, [(math.cos(math.tau * k / 12) * r * 0.75, math.sin(math.tau * k / 12) * r) for k in range(12)], xx * x, 0.066, e=0.0145)
        # raio nas costas
        s.forma(cor("ouro_fosco", OURO), [(0.03, 0.06), (-0.036, -0.008), (-0.004, -0.008), (-0.022, -0.062), (0.038, 0.012), (0.008, 0.012), (0.044, 0.06)], 0, 0.2, e=0.005, atras=True)
    c.depois(f)


def duck(c):   # Seu Lagoa: capa de chuva amarela aberta no peito, blusa listrada de marinheiro e presilhas de corda
    am, esc, az = cor("capa_am", (0.98, 0.78, 0.1)), cor("capa_esc", (0.82, 0.58, 0.05)), cor("marinho_p", (0.12, 0.2, 0.42))
    c.calca(az)
    c.pinta(am, c.tronco(-0.02, True), 0.0135)
    c.pinta(am, c.manga(0.26), 0.0125)
    c.pinta(esc, lambda p: min(c.manga(0.26)(p), c.desce(p) - 0.236), 0.0145)
    c.pinta(esc, lambda p: min(c.tronco(-0.02, True)(p), 0.0 - p.z), 0.015)
    abertura(c, tec("listra_mar"), 0.03, 0.07, 0.17, g=0.004)

    def f(s):
        lap = [(0.03, 0.178), (0.07, 0.24), (0.092, 0.29), (0.062, 0.334), (0.046, 0.27)]
        s.forma(esc, lap, e=0.0075)
        s.forma(esc, espelha(lap), e=0.0075)
        co, pr = cor("corda", (0.9, 0.82, 0.66)), cor("preto", PRETO)
        s.fio(esc, [(0.0, 0.0), (0.0, 0.17)], 0.003, sobe=1.0)
        for z in (0.045, 0.095, 0.145):   # presilhas
            s.fio(co, [(-0.034, z), (0.028, z + 0.004)], 0.0036, sobe=1.4)
            s.fio(co, [(-0.034, z - 0.007), (0.028, z - 0.003)], 0.0036, sobe=1.4)
            s.fio(pr, [(0.026, z - 0.011), (0.026, z + 0.011)], 0.0062, sobe=1.5)
        for x in (-1, 1):
            bolso(s, am, 0.092 * x, 0.075, 0.034, 0.034, esc)
        s.volta(esc, 0.335, 0.012, 0.012, 0.4)
    c.depois(f)


def apple(c):   # Seu Maçã: crupiê de colete verde, camisa branca, elástico na manga e borboleta
    br, ver, esc, pr = cor("branco", BRANCO), cor("colete_ver", (0.06, 0.3, 0.17)), cor("colete_ver_esc", (0.04, 0.2, 0.12)), cor("preto", PRETO)
    c.calca(cor("calca_crupie", (0.1, 0.1, 0.13)))
    c.pinta(br, c.tronco(0.07), 0.005)
    c.pinta(br, c.manga(0.262), 0.0085)
    c.pinta(cor("punho", (0.88, 0.88, 0.9)), lambda p: min(c.manga(0.262)(p), c.desce(p) - 0.244), 0.0105)
    c.pinta(ver, lambda p: min(c.tronco(0.05)(p), 0.034 - c.desce(p) if p.z > 0.2 and c.dbraco(p) < 0.03 else 1), 0.0095)
    c.pinta(esc, lambda p: min(c.tronco(0.05)(p), 0.068 - p.z), 0.0115)
    abertura(c, br, 0.0, 0.06, 0.18)
    cinto(c, pr, None, 0.03, 0.052)

    def f(s):
        ouro = cor("ouro_fosco", OURO)
        for x in (-1, 1):
            s.fio(esc, [(0.0, 0.178), (0.03 * x, 0.25), (0.058 * x, 0.33)], 0.005, sobe=0.8)
            s.forma(esc, [(-0.024, -0.005), (0.024, -0.005), (0.024, 0.006), (-0.024, 0.006)], 0.078 * x, 0.115, e=0.006)
        for z in (0.16, 0.128, 0.096):
            s.botao(ouro, 0.0, z, 0.0075)
        s.forma(cor("carta", (0.98, 0.98, 0.96)), [(-0.011, 0.0), (0.011, 0.0), (0.011, 0.026), (-0.011, 0.026)], 0.078, 0.117, e=0.005)   # uma carta saindo do bolso
        s.pulso(pr, 0.075, 0.006)   # elástico de crupiê no braço
        s.forma(pr, [(-0.052, 0.022), (-0.008, 0.006), (0.008, 0.006), (0.052, 0.022), (0.052, -0.022), (0.008, -0.006), (-0.008, -0.006), (-0.052, -0.022)], 0, 0.312, e=0.014)
        s.botao(pr, 0.0, 0.312, 0.011, 0.012)
    c.depois(f)


ROUPAS = {f.__name__: f for f in (tortoise, raccoon, owl, bulldog, cat, lion, hippo, critter, frog, chicken, gator, capybara, dog, donkey, horse, sloth, sheep, rat, panther, squirrel, snowleopard, chihuahua, monkey, dachshund, rabbit, duck, apple, wolf)}
