"""Cenário do mata-mata: lê a PLANTA dos mapas (poker/scripts/arena/arena_mapa_<mapa>.gd) e levanta as casas tábua por tábua, exatamente
onde estão as colisões; também faz as peças soltas (carroça, poço, trem, lápides...). Modelos próprios, feitos por código.
  "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_arena.py -- [oeste|vegas|sombrio|ossos|pecas|<peça>]...
Saída: poker/assets/models/arena_<mapa>_<grupo>.glb e arena_<peça>.glb. Tudo aqui é escrito nas medidas do Godot (x, y para cima, z).
Materiais: veio_x/y/z_<cor> (madeira com o veio nesse eixo), reboco_*, pedra_*, telha_*, tex_<arquivo>, ferro*, ouro*, acende_*, folha*.
"""
import json
import math
import os
import random
import re
import sys
import bpy
import bmesh
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from blender_cabecas import clear, mat, OUT
TAU = math.tau
AQUI = os.path.dirname(os.path.abspath(__file__))
R = random.Random(1)

CORES = {"tabua": (.50, .34, .21), "ocre": (.72, .46, .22), "vermelha": (.52, .20, .16), "verde": (.30, .43, .30), "azul": (.28, .43, .55), "creme": (.80, .70, .52), "cinza": (.47, .43, .40), "branca": (.88, .84, .75),
         "palco": (.42, .22, .13), "tanque": (.52, .32, .19), "escura": (.24, .15, .10)}
LISOS = {"reboco_creme": (.80, .72, .58), "reboco_coral": (.78, .44, .36), "reboco_ocre": (.76, .58, .34), "reboco_noite": (.24, .17, .34), "pedra": (.50, .48, .50), "pedra_clara": (.64, .61, .58), "pedra_escura": (.34, .32, .36),
         "tijolo_vermelho": (.55, .25, .18), "tijolo_claro": (.68, .36, .25), "telha": (.55, .27, .19), "telha_b": (.44, .21, .17), "telha_azul": (.24, .36, .46), "telha_azul_b": (.19, .29, .39), "telha_verde": (.30, .41, .29), "telha_verde_b": (.23, .33, .24),
         "telha_torre": (.33, .27, .42), "telha_torre_b": (.27, .21, .36), "ferro": (.17, .17, .20), "ferro_claro": (.48, .49, .54), "ouro": (.95, .70, .26), "marmore": (.86, .80, .72), "marmore_escuro": (.25, .17, .24), "marmore_vermelho": (.70, .62, .56),
         "tapete": (.62, .08, .13), "tex_papel_vinho": (1, 1, 1), "folha": (.13, .30, .13), "folha_clara": (.24, .43, .17), "metal_azul": (.16, .34, .52), "metal_vermelho": (.62, .15, .16), "metal_verde": (.18, .36, .26), "metal_cofre": (.52, .55, .60), "metal_escada": (.30, .28, .32),
         "teto_noite": (.16, .09, .16), "vidro_a": (.85, .25, .2), "vidro_b": (.25, .5, .85), "vidro_c": (.95, .75, .25), "acende_rosa": (1, .22, .55), "acende_azul": (.2, .65, 1), "acende_ouro": (1, .74, .3), "acende_chama": (1, .62, .2), "palha": (.86, .68, .32), "corda": (.70, .54, .32),
         "terra": (.33, .24, .18), "casca": (.30, .23, .20), "abobora": (.90, .42, .08), "preto": (.05, .04, .05), "rocha": (.72, .40, .26), "cacto": (.25, .46, .25), "flor": (.95, .3, .5), "pintura_taxi": (.96, .70, .10), "pano": (.88, .82, .68), "papel": (.90, .82, .62), "borracha": (.07, .07, .08), "vidro": (.12, .16, .24)}


# ---------------------------------------------------------------- malha: tudo entra numa lista por material e vira um objeto só
class Obra:
    def __init__(self):
        self.v, self.f, self.m, self.mats, self.solta = [], [], [], [], []

    def _m(self, nome):
        if nome not in self.mats:
            self.mats.append(nome)
        return self.mats.index(nome)

    def poe(self, nome, vs, fs, aberto=False):
        b, k = len(self.v), self._m(nome)
        self.v += [(p[0], -p[2], p[1]) for p in vs]
        for f in fs:
            self.f.append([b + i for i in f])
            self.m.append(k)
            self.solta.append(aberto)

    def salva(self, nome):
        clear()
        me = bpy.data.meshes.new("Corpo")
        me.from_pydata(self.v, [], self.f)
        for n in self.mats:
            cor = LISOS.get(n) or CORES_VEIO.get(n)
            m = mat(n, cor)
            m.use_backface_culling = not n.startswith("folha")
            me.materials.append(m)
        me.polygons.foreach_set("material_index", self.m)
        me.polygons.foreach_set("use_smooth", [True] * len(self.f))
        bm = bmesh.new()
        bm.from_mesh(me)
        bm.faces.ensure_lookup_table()
        bmesh.ops.recalc_face_normals(bm, faces=[f for f, s in zip(bm.faces, self.solta) if not s])
        bm.to_mesh(me)
        bm.free()
        me.set_sharp_from_angle(angle=math.radians(38))
        o = bpy.data.objects.new("Corpo", me)
        bpy.context.collection.objects.link(o)
        bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "arena_" + nome + ".glb"), export_format="GLB", export_yup=True, export_texcoords=False)
        print("ok", nome, sum(len(f) - 2 for f in self.f), "tri", len(self.mats), "mats")


CORES_VEIO = {}


def veio(eixo, cor, tom=0):
    """Nome do material de madeira com o veio no eixo certo. tom 0 ou 1 = tábua mais clara ou mais escura."""
    n = "veio_%s_%s%d" % (eixo, cor, tom)
    if n not in CORES_VEIO:
        c = CORES[cor]
        CORES_VEIO[n] = tuple(x * (.80 if tom else 1.06) for x in c)
    return n


O = None
CUBO = [(x, y, z) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]


def cx(m, c, s, giro=0.0, q=.012, rot=None):
    """Caixa (meio, tamanho). q = quina quebrada; 0 = seca. rot = Matrix 3x3 no lugar do giro (graus)."""
    rot = rot or Matrix.Rotation(math.radians(giro), 3, "Y")
    h = [a / 2 for a in s]
    c = Vector(c)
    q = min(q, min(s) * .32)
    if q <= 0:
        vs = [c + rot @ Vector((x * h[0], y * h[1], z * h[2])) for x, y, z in CUBO]
        O.poe(m, vs, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)])
        return
    vs, idx = [], {}
    for p in CUBO:
        for e in range(3):
            idx[p, e] = len(vs)
            vs.append(c + rot @ Vector([p[a] * (h[a] - (0 if a == e else q)) for a in range(3)]))
    fs = []
    for e in range(3):
        a, b = [k for k in range(3) if k != e]
        for s_ in (-1, 1):
            def pt(u, w):
                p = [0, 0, 0]; p[e], p[a], p[b] = s_, u, w
                return idx[tuple(p), e]
            fs.append((pt(-1, -1), pt(1, -1), pt(1, 1), pt(-1, 1)))
    for e in range(3):   # quinas: aresta ao longo do eixo e
        a, b = [k for k in range(3) if k != e]
        for u in (-1, 1):
            for w in (-1, 1):
                p, r = [0, 0, 0], [0, 0, 0]
                p[a], p[b], p[e] = u, w, -1
                r[a], r[b], r[e] = u, w, 1
                p, r = tuple(p), tuple(r)
                fs.append((idx[p, a], idx[r, a], idx[r, b], idx[p, b]))
    for p in CUBO:
        fs.append((idx[p, 0], idx[p, 1], idx[p, 2]))
    O.poe(m, vs, fs)


def viga(m, a, b, l, g=None, q=.01):
    """Peça comprida de a até b, com l de largura e g de grossura."""
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    cima = Vector((0, 1, 0)) if abs(d.y) < .95 else Vector((1, 0, 0))
    x = cima.cross(d).normalized()
    y = d.cross(x)
    cx(m, (a + b) / 2, (l, g or l, (b - a).length), q=q, rot=Matrix((x, y, d)).transposed())


def cil(m, a, b, r0, r1=None, n=10, tampa=True):
    """Tubo ou cone entre dois pontos."""
    a, b = Vector(a), Vector(b)
    r1 = r0 if r1 is None else r1
    d = (b - a).normalized()
    x = d.orthogonal().normalized()
    y = d.cross(x)
    vs = [p + (x * math.cos(TAU * i / n) + y * math.sin(TAU * i / n)) * r for p, r in ((a, r0), (b, max(r1, .0004))) for i in range(n)]
    fs = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    if tampa:
        fs += [tuple(range(n))[::-1], tuple(range(n, 2 * n))]
    O.poe(m, vs, fs)


def torno(m, prof, c, n=16, eixo="y"):
    """Peça torneada: prof = [(raio, altura)]."""
    vs = []
    for r, h in prof:
        for i in range(n):
            u, w = math.cos(TAU * i / n) * max(r, .0004), math.sin(TAU * i / n) * max(r, .0004)
            p = {"y": (u, h, w), "x": (h, u, w), "z": (u, w, h)}[eixo]
            vs.append((c[0] + p[0], c[1] + p[1], c[2] + p[2]))
    fs = [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for k in range(len(prof) - 1) for i in range(n)]
    if prof[0][0] > .05 and prof[-1][0] > .05:   # aro: fecha em volta, com o meio vazado
        k = (len(prof) - 1) * n
        fs += [(k + i, k + (i + 1) % n, (i + 1) % n, i) for i in range(n)]
    else:
        fs += [tuple(range(n)), tuple(range((len(prof) - 1) * n, len(prof) * n))]
    O.poe(m, vs, fs)


def bola(m, c, r, n=10, amassa=0.0):
    r = (r, r, r) if isinstance(r, (int, float)) else r
    vs, k = [], n // 2 + 1
    for i in range(k + 1):
        a = math.pi * i / k
        for j in range(n):
            b = TAU * j / n
            e = 1 + (R.uniform(-amassa, amassa) if 0 < i < k else 0)
            vs.append((c[0] + math.sin(a) * math.cos(b) * r[0] * e, c[1] + math.cos(a) * r[1] * e, c[2] + math.sin(a) * math.sin(b) * r[2] * e))
    O.poe(m, vs, [(i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j) for i in range(k) for j in range(n)])


def folhas(c, s, quantas, tam=.13):
    """Folhinhas espalhadas na casca de uma caixa (sebe)."""
    for _ in range(quantas):
        f = R.choice([0, 0, 1, 2, 2]) if s[1] > .3 else 1
        p = [R.uniform(-.5, .5) * a for a in s]
        lado = R.choice((-1, 1)) if f != 1 else 1
        p[f] = lado * s[f] / 2
        nor = Vector((0, 0, 0)); nor[f] = lado
        d = (nor * .55 + Vector((R.uniform(-1, 1), R.uniform(-.4, 1), R.uniform(-1, 1)))).normalized() * tam * R.uniform(.7, 1.3)
        l = d.cross(nor + Vector((.1, .2, .3))).normalized() * tam * .32
        a = Vector(c) + Vector(p)
        O.poe("folha_clara" if R.random() < .4 else "folha", [a, a + d * .5 + l, a + d, a + d * .5 - l], [(0, 1, 2, 3)], True)


# ---------------------------------------------------------------- paredes
def corta(p):
    """O mesmo corte de vãos do arena_mapa.gd: [(u0, u1, y0, y1)] ao longo da parede."""
    x0, z0, x1, z1, y, h, e = p[1:8]
    comp = math.hypot(x1 - x0, z1 - z0)
    us = sorted([-e / 2, comp + e / 2] + [v[0] + s * v[1] / 2 for v in p[8] for s in (-1, 1)])
    out = []
    for a, b in zip(us, us[1:]):
        if b - a < .01:
            continue
        m, yy = (a + b) / 2, y
        for f0, f1 in sorted((v[2], v[2] + v[3]) for v in p[8] if abs(m - v[0]) < v[1] / 2) + [(y + h, 0)]:
            if f0 - yy > .01:
                out.append((a, b, yy, f0))
            yy = f1
    return out, comp


class Parede:
    """Coordenadas da parede: u ao longo, y para cima, n para fora."""
    def __init__(self, p, meio):
        self.a = Vector((p[1], 0, p[2]))
        self.d = (Vector((p[3], 0, p[4])) - self.a).normalized()
        self.n = Vector((-self.d.z, 0, self.d.x))
        if meio and (self.a - meio).dot(self.n) < 0:
            self.n = -self.n
        self.e = p[7]
        self.eixo = "x" if abs(self.d.x) > .5 else "z"

    def pt(self, u, y, n=0.0):
        return self.a + self.d * u + self.n * n + Vector((0, y, 0))

    def cx(self, m, u, y, n, su, sy, sn, q=.01, tomba=0.0):
        rot = Matrix((self.d, Vector((0, 1, 0)), self.d.cross(Vector((0, 1, 0))))).transposed()
        if tomba:
            rot = rot @ Matrix.Rotation(math.radians(tomba), 3, "Z")
        cx(m, self.pt(u, y, n), (su, sy, sn), q=q, rot=rot)


def parede(p, meio):
    m, e = p[0], p[7]
    P = Parede(p, meio)
    y, h = p[5], p[6]
    blocos, comp = corta(p)
    if m.startswith("grade"):
        return grade(p, P, blocos, comp)
    base = m.split("_")[0]
    for a, b, y0, y1 in blocos:
        c, s = P.pt((a + b) / 2, (y0 + y1) / 2), (b - a, y1 - y0)
        if base == "tabua":
            cor = m[6:] or "tabua"
            passo = .235
            k0, k1 = math.floor(a / passo), math.ceil(b / passo)
            for k in range(k0, k1):   # tábuas em pé, alinhadas acima e abaixo dos vãos
                u0, u1 = max(a, k * passo), min(b, (k + 1) * passo)
                if u1 - u0 < .015:
                    continue
                sorte = random.Random(k * 31 + int(p[1] * 7 + p[2] * 13 + y0 * 5))
                topo = sorte.uniform(0, .05) if h < 2.2 and y1 >= y + h - .01 else 0
                P.cx(veio("y", cor, int(sorte.random() < .4)), (u0 + u1) / 2, (y0 + y1 - topo) / 2, sorte.uniform(-.006, .006), u1 - u0 - .007, y1 - y0 - topo, e * sorte.uniform(.86, .98), .008)
        elif base == "pedra":
            pedras(P, a, b, y0, y1, e, y1 >= y + h - .01, 2.1 if m == "pedra_muro" else 1)
        elif base == "sebe":
            sebe(c, (abs(P.d.x) * s[0] + abs(P.d.z) * e, s[1], abs(P.d.z) * s[0] + abs(P.d.x) * e))
        else:
            P.cx(m, (a + b) / 2, (y0 + y1) / 2, 0, b - a, y1 - y0, e, 0 if base == "tex" else .01)
    # acabamentos
    if base == "tabua" and h > 1.5 and e > .11:
        for n in (-1, 1):   # rodapé, travessa de cima e cantoneiras
            for a, b, y0, y1 in blocos:
                if y0 <= y + .01:
                    P.cx(veio(P.eixo, "escura"), (a + b) / 2, y0 + .09, n * (e / 2 + .006), b - a, .18, .03)
                if y1 >= y + h - .01:
                    P.cx(veio(P.eixo, "escura"), (a + b) / 2, y1 - .08, n * (e / 2 + .006), b - a, .16, .03)
        if h < 2.2:
            for u in [x * comp / max(1, round(comp / 1.4)) for x in range(max(1, round(comp / 1.4)) + 1)]:
                P.cx(veio("y", "escura"), u, y + h / 2 + .03, 0, .12, h + .06, e + .07)
        else:
            for u in (0, comp):
                P.cx(veio("y", "escura", 1), u, y + h / 2, 0, e + .05, h, e + .05)
    if base in ("reboco", "tijolo") and m != "reboco_noite":
        for a, b, y0, y1 in blocos:
            if y0 <= .01:
                P.cx("pedra", (a + b) / 2, .14, 0, b - a, .28, e + .07)
            for _ in range(int((b - a) * (y1 - y0) * (.5 if base == "reboco" else 1.1))):   # tijolo aparecendo
                u, yy, n = R.uniform(a + .35, b - .35) if b - a > .8 else (a + b) / 2, R.uniform(y0 + .3, y1 - .25) if y1 - y0 > .7 else (y0 + y1) / 2, R.choice((-1, 1))
                for l in range(R.randint(1, 3)):
                    for t in range(R.randint(1, 3)):
                        uu = u + (t - 1) * .235 + (l % 2) * .118
                        if a + .12 < uu < b - .12 and y0 + .05 < yy + l * .09 < y1 - .05:
                            P.cx("tijolo_claro" if R.random() < .5 or base == "tijolo" else "tijolo_vermelho", uu, yy + l * .09, n * (e / 2 + .002), .215, .075, .024, .006)
        if y < .1:
            for u in (0, comp):   # cunhais
                for k in range(int(h / .3)):
                    if not any(abs(u - v[0]) < v[1] / 2 + .2 and v[2] < k * .3 + .3 and v[2] + v[3] > k * .3 for v in p[8]):
                        P.cx("pedra_clara", u, y + k * .3 + .15, 0, e + (.16 if k % 2 else .04), .285, e + (.05 if k % 2 else .07), .02)
        if h > 2.4:
            P.cx("pedra_clara", comp / 2, y + h - .07, 0, comp + e + .1, .14, e + .12, .03)
        elif base == "tijolo" or h < 2.2:
            P.cx("pedra", comp / 2, y + h + .02, 0, comp + e, .06, e + .08, .02)
    if m == "reboco_noite":   # fachada de cassino: nervuras e faixas douradas
        for k in range(int(comp / 1.1) + 1):
            u = k * 1.1
            if not any(abs(u - v[0]) < v[1] / 2 + .12 for v in p[8]):
                P.cx("reboco_noite", u, h / 2, e / 2 + .03, .16, h, .08, .02)
        for yy in (h - .1, 3.15):
            P.cx("ouro", comp / 2, yy, e / 2 + .05, comp, .1, .1, .02)
        for a, b, y0, y1 in blocos:
            if y0 <= .01:
                P.cx("marmore_escuro", (a + b) / 2, .3, e / 2 + .03, b - a, .6, .07)
    if base == "tex":
        for a, b, y0, y1 in blocos:
            for yy, alt, mt in ((.16, .32, veio(P.eixo, "palco")), (1.0, .07, "ouro"), (3.35, .16, veio(P.eixo, "palco")), (h - .15, .3, "ouro")):
                if y0 - .01 <= yy - alt / 2 and yy + alt / 2 <= y1 + .01:
                    P.cx(mt, (a + b) / 2, yy, -(e / 2 + .012), b - a, alt, .035, .008)
    if m == "metal_cofre":
        for n in (-1, 1):
            for k in range(int(comp / .5) + 1):
                for yy in (.2, 1.3, h - .2):
                    u = min(comp - .1, .1 + k * .5)
                    if not any(abs(u - v[0]) < v[1] / 2 + .1 for v in p[8]):
                        bola("ouro", P.pt(u, yy, n * e / 2), .035, 6)
            for a, b, y0, y1 in blocos:
                if y0 < .01:
                    P.cx("ferro", (a + b) / 2, .1, n * (e / 2 + .01), b - a, .2, .03)
    for v in p[8]:
        vao(P, p, v, base)


def pedras(P, a, b, y0, y1, e, tampa, k=1):   # k = pedra maior, para muro comprido
    yy = y0
    fim = y1 - (.1 if tampa else 0)
    while yy < fim - .02:
        h = min(R.uniform(.2, .3) * k, fim - yy)
        if fim - yy - h < .1 * k:
            h = fim - yy
        u = a
        while u < b - .01:
            l = min(R.uniform(.26, .55) * k, b - u)
            if b - u - l < .16 * k:
                l = b - u
            P.cx(R.choice(("pedra", "pedra", "pedra_clara", "pedra_escura")), u + l / 2, yy + h / 2, 0, l - .012, h - .012, e * R.uniform(.9, 1.03), .035)
            u += l
        yy += h
    if tampa:
        u = a
        while u < b - .01:
            l = min(R.uniform(.5, .8) * k, b - u)
            l = b - u if b - u - l < .3 else l
            P.cx("pedra_clara", u + l / 2, y1 - .05, 0, l - .01, .1, e + .07, .025)
            u += l


def sebe(c, s):
    v = min(.32, s[1] * .28)
    b = c.y - s[1] / 2
    cx("marmore", (c.x, b + v / 2, c.z), (s[0] + .04, v, s[2] + .04), q=.03)
    cx("ouro", (c.x, b + v, c.z), (s[0] + .07, .04, s[2] + .07), q=.01)
    alto = s[1] - v
    cx("folha", (c.x, b + v + alto / 2, c.z), (s[0] - .08, alto, s[2] - .08), q=.09)
    folhas((c.x, b + v + alto / 2, c.z), (s[0] - .06, alto, s[2] - .06), int((s[0] + s[2]) * alto * 130) + 40)


def grade(p, P, blocos, comp):
    y, h, tipo = p[5], p[6], p[0]
    if tipo == "grade_cerca":
        for a, b, y0, y1 in blocos:
            if b - a < .1:
                continue
            n = max(1, round((b - a) / 1.7))
            for k in range(n + 1):
                u = a + .07 + (b - a - .14) * k / n
                cil(veio("y", "cinza", k % 2), P.pt(u, 0), P.pt(u, h + .12, R.uniform(-.02, .02)), .075, .06, 8)
            for yy in (.32, .62, .92):
                P.cx(veio(P.eixo, "cinza", int(yy > .5)), (a + b) / 2, yy + R.uniform(-.02, .02), .05 * R.choice((-1, 1)), b - a, .13, .04, .012, R.uniform(-.7, .7))
        return
    ferro, ouro = tipo == "grade_ferro", tipo == "grade_ouro"
    corr, bal = ("ferro", "ferro") if ferro else (("marmore_escuro", "ouro") if ouro else (veio(P.eixo, "escura"), veio("y", "tabua")))
    for a, b, y0, y1 in blocos:
        P.cx(corr, (a + b) / 2, y1 - .035, 0, b - a, .07, .1 if not ferro else .06, .015)
        if y0 <= y + .01:
            P.cx(corr, (a + b) / 2, y0 + .07, 0, b - a, .05, .06)
            n = max(1, round((b - a) / (.17 if not ferro else .15)))
            for k in range(n + 1):
                u = a + (b - a) * k / n
                grosso = k % 8 == 0 or k == n
                if ouro and not grosso:
                    torno("ouro", [(.018, 0), (.03, .1), (.016, .3), (.03, .5), (.016, y1 - y0 - .08)], P.pt(u, y0 + .06), 6)
                else:
                    P.cx(corr if ouro else bal, u, (y0 + y1) / 2 + (.03 if grosso else 0), 0, .1 if grosso and not ferro else .035, y1 - y0 + (.06 if grosso else -.04), .1 if grosso and not ferro else .035, .008)


def vao(P, p, v, base):
    u, l, y, h, tipo = v
    e = P.e
    fora = e / 2 + .02
    mold = "ouro" if tipo == "ouro" else ("pedra_clara" if base in ("reboco", "tijolo", "pedra") else veio("y", "branca" if p[0] in ("tabua_azul", "tabua_verde", "tabua_ocre") else "escura"))
    deit = mold if not mold.startswith("veio") else veio(P.eixo, "branca" if "branca" in mold else "escura")
    if tipo == "buraco":
        for k in range(18):   # borda quebrada
            t = R.random()
            lado = R.choice((0, 1, 2))
            uu, yy = (u - l / 2, y + h * t) if lado == 0 else ((u + l / 2, y + h * t) if lado == 1 else (u - l / 2 + l * t, y + h))
            if yy > p[5] + p[6] - .1:
                continue
            if base == "tabua":
                P.cx(veio("y", p[0][6:] or "tabua", k % 2), uu, yy, R.uniform(-.03, .03), .1, R.uniform(.15, .4), e * .7, .006, R.uniform(-12, 12))
            else:
                P.cx(R.choice(("tijolo_vermelho", "tijolo_claro")), uu, yy, R.uniform(-.04, .04), .2, .08, e * R.uniform(.7, 1.05), .008, R.uniform(-9, 9))
        for k in range(9):   # entulho baixinho
            q = R.uniform(.05, .11)
            a = P.pt(u + R.uniform(-.8, .8), (y if y > 1 else 0) + q * .3, R.uniform(.2, .55) * R.choice((-1, 1)))
            cx("tijolo_claro" if base != "tabua" else veio("x", p[0][6:] or "tabua"), a, (q * 2, q * .7, q), R.uniform(0, 180), .006)
        return
    if tipo == "barricada":   # janela no muro de fora: moldura de madeira velha, peitoril gasto e pregos
        g = .13
        for s in (-1, 1):
            P.cx(veio("y", "escura", int(s > 0)), u + s * (l / 2 + g / 2 - .01), y + h / 2, 0, g, h + .02, e + .07, .014, s * .6)
        P.cx(veio(P.eixo, "escura"), u, y + h + g / 2 - .01, 0, l + g * 2 + .22, g, e + .1, .016, 1.1)
        P.cx(veio(P.eixo, "cinza"), u, y - .03, 0, l + .3, .085, e + .16, .018, -.7)
        for s in (-1, 1):
            for lado in (-1, 1):
                for yy in (y + .1, y + h - .12):
                    bola("ferro_claro", P.pt(u + s * (l / 2 + g / 2), yy, lado * (e / 2 + .035)), .014, 6)
        return
    if base == "pedra" or tipo in ("portao",):
        if tipo == "portao":
            hp = p[6]
            for s in (-1, 1):   # pilares e folhas de ferro abertas para fora
                P.cx("pedra_clara", u + s * (l / 2 + .16), (hp + .25) / 2, 0, .32, hp + .25, e + .1, .03)
                bola("pedra_clara", P.pt(u + s * (l / 2 + .16), hp + .35), .14, 8)
                for k in range(5):
                    cil("ferro", P.pt(u + s * (l / 2 + .03), .06, e / 2 + .06 + k * .13), P.pt(u + s * (l / 2 + .03), min(hp, 1.5) + .1 * math.sin(k * .8), e / 2 + .06 + k * .13), .014, n=5)
                for yy in (.2, min(hp, 1.5) * .85):
                    viga("ferro", P.pt(u + s * (l / 2 + .03), yy, e / 2), P.pt(u + s * (l / 2 + .03), yy, e / 2 + .62), .03)
        return
    if p[0].startswith("grade"):
        return
    g = .11
    for s in (-1, 1):
        P.cx(mold, u + s * (l / 2 + g / 2 - .005), y + h / 2, 0, g, h, e + .08, .012)
    P.cx(deit, u, y + h + g / 2 - .005, 0, l + g * 2 + .08, g, e + .1, .012)
    if y - p[5] > .3 and tipo != "vao":
        P.cx(deit, u, y - .035, 0, l + .3, .07, e + .2, .015)
    cor = {"tabua_azul": "creme", "tabua_verde": "vermelha", "tabua_ocre": "verde", "tabua_cinza": "vermelha", "reboco_coral": "verde", "tijolo_vermelho": "verde", "tabua_vermelha": "branca"}.get(p[0], "vermelha")
    if tipo == "janela":
        for s in (-1, 1):   # folhas de veneziana abertas na parede de fora
            lf = min(l / 2, .55)
            uu = u + s * (l / 2 + g + lf / 2 + .02)
            tomba = R.choice((0, 0, 0, s * 5)) 
            P.cx(veio("y", cor), uu, y + h / 2, fora + .02, lf, h, .035, .008, tomba)
            for k in range(6):
                P.cx(veio(P.eixo, cor, 1), uu, y + h * (k + .8) / 6.6, fora + .045, lf - .12, .055, .02, .005, tomba)
    elif tipo == "vitral":
        for k in range(9):   # restos de vidro colorido nos cantos
            t, s = R.random(), R.choice((-1, 1))
            a = P.pt(u + s * l / 2, y + h * t)
            b, c = P.pt(u + s * l / 2, y + h * t + R.uniform(.12, .3)), P.pt(u + s * (l / 2 - R.uniform(.06, .16)), y + h * t + R.uniform(0, .2))
            O.poe("vidro_" + R.choice("abc"), [a, b, c], [(0, 1, 2)], True)
            O.poe("vidro_" + R.choice("abc"), [a, c, b], [(0, 1, 2)], True)
        for k in range(5):   # arco de pedra
            a = math.pi * (k + .5) / 5
            P.cx(mold, u + math.cos(a) * (l / 2 + .1), y + h + .1 + math.sin(a) * .2, 0, .24, .15, e + .12, .02, math.degrees(a) - 90)
    elif tipo in ("porta", "celeiro"):
        folhas_n = 2 if l > 1.35 else 1
        lf = l / folhas_n - .03
        for s in ((-1, 1) if folhas_n == 2 else (1,)):
            uu = u + s * (l / 2 + g + lf / 2 + .03)
            for k in range(4):
                P.cx(veio("y", cor if tipo == "porta" else "vermelha", k % 2), uu + (k - 1.5) * lf / 4, y + h / 2, fora + .035, lf / 4 - .006, h - .04, .04, .006)
            for yy in (.16, .5, .84):
                P.cx(veio(P.eixo, "branca" if tipo == "celeiro" else "escura"), uu, y + h * yy, fora + .06, lf, .1, .025, .006)
            if tipo == "celeiro":
                for s2 in (-1, 1):
                    viga(veio("y", "branca"), P.pt(uu - lf / 2 * s2, y + h * .5, fora + .066), P.pt(uu + lf / 2 * s2, y + h * .84, fora + .066), .09, .02)
            else:
                bola("ouro", P.pt(uu + s * lf * .38, y + h * .46, fora + .09), .035, 8)
    elif tipo == "vaivem":
        for s in (-1, 1):   # portinhas de saloon, abertas para dentro
            for k in range(5):
                a = P.pt(u + s * (l / 2 - .02 - k * .018), 0, -(e / 2 + .08 + k * .125))
                cx(veio("y", "vermelha", k % 2), a + Vector((0, 1.0 + .08 * math.sin(k * .8), 0)), (.115, .85, .03) if P.eixo == "z" else (.03, .85, .115), q=.006)
    elif tipo == "cofre":
        c = P.pt(u + l / 2 + .75, y + h / 2 + .02, fora + .07)
        torno("metal_cofre", [(0, -.07), (.72, -.07), (.74, -.03), (.74, .05), (.62, .07), (.6, .05), (0, .05)], c, 28, "x" if P.eixo == "z" else "z")
        for k in range(8):
            a = TAU * k / 8
            bola("ouro", c + Vector((0, math.sin(a) * .66, 0)) + P.d * math.cos(a) * .66 + P.n * .07, .04, 6)
            if k < 5:
                a = TAU * k / 5
                viga("ouro", c + P.n * .1, c + P.n * .1 + Vector((0, math.sin(a) * .26, 0)) + P.d * math.cos(a) * .26, .035)
        bola("ferro", c + P.n * .1, .07, 10)


# ---------------------------------------------------------------- caixas, pisos, escadas, telhados
def caixa(k, i):
    m, x, y, z, sx, sy, sz, giro = k
    c = Vector((x, y + sy / 2, z))
    base = m.split("_")[0]
    rot = Matrix.Rotation(math.radians(giro), 3, "Y")
    if base == "tabua" and m != "tabua_tanque":
        if max(sx, sz) < .35:   # pilar com pé e mãos-francesas
            cx(veio("y", "escura", i % 2), c, (sx, sy, sz), giro, .02)
            cx("pedra", (x, y + .06, z), (sx + .1, .12, sz + .1), giro, .02)
            if sy > 2.1:
                for d in (Vector((1, 0, 0)), Vector((-1, 0, 0))):
                    viga(veio("y", "escura"), Vector((x, y + sy - .55, z)) + d * sx * .4, Vector((x, y + sy - .06, z)) + d * .5, .09)
        elif sy < 1.2:       # balcão
            for s in (-1, 1):
                n = max(1, round(max(sx, sz) / .22))
                for q in range(n):
                    t = (q + .5) / n - .5
                    if sx > sz:
                        cx(veio("y", "tabua", q % 2), (x + t * sx, c.y - .03, z + s * (sz / 2 - .02)), (sx / n - .006, sy - .06, .035), q=.006)
                    else:
                        cx(veio("y", "tabua", q % 2), (x + s * (sx / 2 - .02), c.y - .03, z + t * sz), (.035, sy - .06, sz / n - .006), q=.006)
                cx(veio("y", "escura"), (x + s * (sx / 2 - .02), c.y - .03, z) if sx > sz else (x, c.y - .03, z + s * (sz / 2 - .02)), (.04, sy - .06, sz - .02) if sx > sz else (sx - .02, sy - .06, .04))
            cx(veio("x" if sx > sz else "z", "escura"), (x, y + sy - .03, z), (sx + .04, .06, sz + .04), q=.015)
            for q in range(4):
                p = (x + R.uniform(-.4, .4) * sx, y + sy, z + R.uniform(-.3, .3) * sz)
                r = R.random()
                if r < .4:
                    torno(R.choice(("vidro_a", "vidro_b", "vidro_c")), [(.04, 0), (.042, .14), (.016, .2), (.018, .27)], p, 9)
                elif r < .7:
                    cx("papel", (p[0], p[1] + .02, p[2]), (.2, .04, .15), R.uniform(0, 90), .004)
                else:
                    cil("acende_chama", (p[0], p[1] + .1, p[2]), (p[0], p[1] + .14, p[2]), .012, .002, 6)
                    cil("pano", p, (p[0], p[1] + .1, p[2]), .025, n=8)
        else:                # estante com mercadoria
            ao_x = sx > sz
            L = max(sx, sz)
            e = min(sx, sz)
            def q3(u, yy, n):
                return (x + u, y + yy, z + n) if ao_x else (x + n, y + yy, z + u)
            def t3(a, b, d):
                return (a, b, d) if ao_x else (d, b, a)
            for s in (-1, 1):
                cx(veio("y", "escura"), q3(s * (L / 2 - .03), sy / 2, 0), t3(.06, sy, e))
            cx(veio("y", "tabua", 1), q3(0, sy / 2, 0), t3(L - .06, sy - .04, .03))
            for yy in (.06, .62, 1.2, sy - .03):
                cx(veio("x" if ao_x else "z", "tabua"), q3(0, yy, 0), t3(L, .05, e))
            for yy in (.09, .65, 1.23):
                for s in (-1, 1):
                    u = -L / 2 + .16
                    while u < L / 2 - .16:
                        r = R.random()
                        if r < .4:
                            torno(R.choice(("vidro_a", "vidro_b", "vidro_c", "pano")), [(.055, 0), (.058, .2), (.02, .27), (.024, .34)], q3(u, yy, s * e * .27), 8)
                        elif r < .7:
                            cx(R.choice(("metal_vermelho", "metal_verde", "papel", "metal_azul")), q3(u, yy + .12, s * e * .25), t3(.17, .24, .14), 0, .012)
                        else:
                            cil("ferro_claro", q3(u, yy, s * e * .26), q3(u, yy + .16, s * e * .26), .06, n=9)
                        u += R.uniform(.19, .3)
        return
    if m == "tabua_tanque":   # caixa-d'água de aduelas, com aros e chapéu
        r = min(sx, sz) / 2 * 1.08
        n = 26
        for k in range(n):
            a = TAU * k / n
            cx(veio("y", "tanque", k % 3 == 0), (x + math.cos(a) * r * .97, c.y, z + math.sin(a) * r * .97), (.05, sy, TAU * r / n - .004), -math.degrees(a), .008)
        cil(veio("y", "escura"), (x, y + .02, z), (x, y + sy - .1, z), r * .95, n=20)
        for yy in (.2, .8, 1.5, 2.15):
            torno("ferro", [(r * .99, yy - .035), (r * 1.035, yy - .035), (r * 1.035, yy + .035), (r * .99, yy + .035)], (x, y, z), 26)
        for k in range(3):
            cil("telha" if k % 2 else "telha_b", (x, y + sy + k * .24, z), (x, y + sy + .34 + k * .24, z), r * (1.22 - k * .36), r * (.72 - k * .34), 18)
        cil("ferro", (x + r, y + .3, z), (x + r + .35, y + .1, z), .05, n=8)
        return
    if base == "pedra":
        if sy > 3:            # chaminé
            P = Parede([m, x - sx / 2, z, x + sx / 2, z, 0, sy, sz, []], None)
            pedras(P, 0, sx, y, y + sy, sz, True)
            return
        P = Parede([m, x - sx / 2, z, x + sx / 2, z, 0, sy, sz, []], None)
        pedras(P, 0, sx, y, y + sy, sz, True)
        if m == "pedra" and .8 < sy < 1 and sx > 1.5 and x > 0:   # forja: brasa em cima
            for k in range(26):
                cx("acende_chama" if k % 3 else "preto", (x + R.uniform(-.5, .3), y + sy + .03, z + R.uniform(-.2, .6)), (.12, .08, .1), R.uniform(0, 90), .02)
        if 1.9 < sy < 2.2 and sx > 1.6 and sz > 1.6:   # mausoléu: telhado, porta e colunas
            for k in range(5):
                cx("pedra_clara", (x, y + sy + .06 + k * .1, z), (sx + .2 - k * .36, .11, sz + .24), q=.03)
            cx("ferro", (x + sx / 2 + .01, y + .85, z), (.05, 1.5, .8), q=.01)
            for s in (-1, 1):
                cil("pedra_clara", (x + sx / 2 + .06, y, z + s * .55), (x + sx / 2 + .06, y + sy, z + s * .55), .08, n=10)
        return
    if base == "marmore":
        cx(m, c, (sx - .06, sy, sz - .06), giro, .02)
        for yy, h, g in ((.12, .24, .08), (.28, .05, .04), (sy - .1, .2, .1), (sy - .24, .05, .04)):
            if sy > 1:
                cx("ouro" if h < .1 else m, (x, y + yy, z), (sx - .06 + g, h, sz - .06 + g), giro, .02)
        if sy > 5:
            for s in (-1, 1):   # frisos dourados
                for t in (-.18, 0, .18):
                    cx("ouro", (x + s * (sx / 2 - .028), c.y, z + t), (.02, sy - 1.2, .03), q=.004)
                    cx("ouro", (x + t, c.y, z + s * (sz / 2 - .028)), (.03, sy - 1.2, .02), q=.004)
        elif sy > 1.5:         # biombo: painéis com losango aceso
            ao_x = sx > sz
            L = max(sx, sz)
            for s in (-1, 1):
                for t in range(3):
                    u = (t - 1) * L / 3.2
                    p = (x + u, c.y, z + s * (sz / 2 - .025)) if ao_x else (x + s * (sx / 2 - .025), c.y, z + u)
                    rot = Matrix.Rotation(math.radians(45), 3, "Z" if ao_x else "X")
                    cx("ouro", p, (.42, .42, .03) if ao_x else (.03, .42, .42), rot=rot)
                    cx("acende_rosa" if t % 2 else "acende_azul", p, (.3, .3, .045) if ao_x else (.045, .3, .3), rot=rot)
        return
    if base == "sebe":
        return sebe(c, (sx, sy, sz))
    if m == "metal_ouro":
        for l in range(4):
            for q in range(4 - l % 2):
                for w in range(2):
                    cx("ouro", (x + (w - .5) * .4, y + .1 + l * .2, z + (q - 1.5 + .5 * (l % 2)) * .2), (.37, .18, .17), q=.03)
        return
    if base == "metal" and sy < 1.6:   # caçamba de lixo
        cx(m, (x, y + sy * .46, z), (sx - .06, sy * .8, sz - .06), giro, .03)
        n = 6
        for s in (-1, 1):
            for q in range(n):
                t = (q + .5) / n - .5
                cx(m, (x + t * sx, y + sy * .45, z + s * (sz / 2 - .02)) if sx > sz else (x + s * (sx / 2 - .02), y + sy * .45, z + t * sz), (.07, sy * .7, .05) if sx > sz else (.05, sy * .7, .07), q=.01)
        cx("borracha", (x, y + sy - .06, z), (sx, .09, sz), q=.03, rot=Matrix.Rotation(math.radians(2), 3, "X"))
        for a in (-1, 1):
            for b in (-1, 1):
                cil("borracha", (x + a * sx * .38 - .03, y + .06, z + b * sz * .36), (x + a * sx * .38 + .03, y + .06, z + b * sz * .36), .06, n=10)
        return
    # quiosque iluminado: balcão, vitrine acesa e toldo listrado curto
    cx(m, (x, y + .5, z), (sx, 1.0, sz), q=.03)
    cx("marmore", (x, y + 1.02, z), (sx + .05, .07, sz + .05), q=.015)
    cx("acende_ouro", (x, y + 1.5, z), (sx - .16, .8, sz - .16), q=.01)
    ao_x = sx > sz
    for s in (-1, 1):
        for t in range(5):
            u = (t / 4 - .5) * (max(sx, sz) - .1)
            cx("ferro", (x + u, y + 1.5, z + s * (sz / 2 - .05)) if ao_x else (x + s * (sx / 2 - .05), y + 1.5, z + u), (.05, .95, .05))
        for t in range(7):
            u = (t / 6 - .5) * (max(sx, sz) - .4)
            cx(R.choice(("papel", "vidro_a", "vidro_b", "vidro_c", "metal_verde")), (x + u, y + 1.4 + .25 * (t % 2), z + s * (sz / 2 - .07)) if ao_x else (x + s * (sx / 2 - .07), y + 1.4 + .25 * (t % 2), z + u), (.2, .27, .02) if ao_x else (.02, .27, .2), q=.004)
    n = 10
    for t in range(n):
        u = ((t + .5) / n - .5) * (max(sx, sz) + .1)
        cx(m if t % 2 else "pano", (x + u, y + sy - .1, z) if ao_x else (x, y + sy - .1, z + u), ((sx + .1) / n, .16, sz + .2) if ao_x else (sx + .2, .16, (sz + .1) / n), q=.02)
    cx(m, (x, y + sy, z), (sx * .8, .1, sz * .7), q=.03)


def piso(p):
    m, x0, z0, x1, z1, y, e = p
    c, s = ((x0 + x1) / 2, y - e / 2, (z0 + z1) / 2), (x1 - x0, e, z1 - z0)
    base = m.split("_")[0]
    if base == "tabua":
        cor = m[6:] or "tabua"
        ao_x = s[0] > s[2]           # tábuas atravessadas no lado curto
        L = s[0] if ao_x else s[2]
        n = round(L / .24)
        esp = min(e, .06)
        for k in range(n):
            u = (x0 if ao_x else z0) + (k + .5) * L / n
            tom = R.random() < .4
            cx(veio("z" if ao_x else "x", cor, int(tom)), (u, y - esp / 2, c[2]) if ao_x else (c[0], y - esp / 2, u), (L / n - .008, esp - R.uniform(0, .006), s[2] - .01) if ao_x else (s[0] - .01, esp - R.uniform(0, .006), L / n - .008), q=.006)
        if e > .5:                   # tablado fechado: saia de tábuas e pés
            n = round(s[0] / .3)
            for k in range(n):
                for zz in (z0 + .03, z1 - .03):
                    cx(veio("y", "escura", k % 2), (x0 + (k + .5) * s[0] / n, y - .06 - (e - .06) / 2, zz), (s[0] / n - .01, e - .06, .05), q=.008)
            n = round(s[2] / .3)
            for k in range(n):
                for xx in (x0 + .03, x1 - .03):
                    cx(veio("y", "escura", k % 2), (xx, y - .06 - (e - .06) / 2, z0 + (k + .5) * s[2] / n), (.05, e - .06, s[2] / n - .01), q=.008)
        else:                        # vigas por baixo e testeira
            n = max(2, round((s[2] if ao_x else s[0]) / 1.3) + 1)
            for k in range(n):
                t = k / (n - 1)
                cx(veio("x" if ao_x else "z", "escura"), (c[0], y - .06 - (e - .06) / 2, z0 + .06 + t * (s[2] - .12)) if ao_x else (x0 + .06 + t * (s[0] - .12), y - .06 - (e - .06) / 2, c[2]), (s[0], e - .06, .12) if ao_x else (.12, e - .06, s[2]))
            cx(veio("x", "escura", 1), (c[0], y - .06 - (e - .06) / 2 + .01, c[2]), (s[0] - .02, .03, s[2] - .02), q=0)
        return
    if base == "pedra":
        P = Parede([m, x0, c[2], x1, c[2], 0, e, s[2], []], None)
        pedras(P, 0, s[0], y - e, y, s[2], True)
        return
    cx(m, c, s, q=.02)
    if m == "marmore_escuro":
        for a, b in (((x0, z0), (x1, z0)), ((x1, z0), (x1, z1)), ((x1, z1), (x0, z1)), ((x0, z1), (x0, z0))):
            viga("ouro", (a[0], y - .06, a[1]), (b[0], y - .06, b[1]), .05, .08)
        cx("tapete", (c[0], y + .004, c[2]), (s[0] - .7, .012, s[2] - .7), q=0)
    elif m == "teto_noite":            # vigas douradas e lampadinhas
        n = round(s[0] / 4)
        for k in range(n + 1):
            cx("ouro" if k % 2 else veio("z", "palco"), (x0 + k * s[0] / n, y - e - .1, c[2]), (.22, .2, s[2]))
        w = round(s[2] / 4)
        for k in range(w + 1):
            cx(veio("x", "palco"), (c[0], y - e - .08, z0 + k * s[2] / w), (s[0], .16, .22))
        for k in range(n):
            for j in range(w):
                bola("acende_ouro", (x0 + (k + .5) * s[0] / n, y - e - .02, z0 + (j + .5) * s[2] / w), (.2, .07, .2), 8)
    elif m == "metal_escada":
        for k in range(int(s[2] / .2)):
            cx("ferro_claro", (c[0], y + .002, z0 + .1 + k * .2), (s[0] - .06, .012, .05), q=0)


def rampa(r):
    m, x0, z0, y0, x1, z1, y1, l = r
    a, b = Vector((x0, 0, z0)), Vector((x1, 0, z1))
    comp, d = (b - a).length, (b - a).normalized()
    lado = Vector((-d.z, 0, d.x))
    n = max(2, math.ceil((y1 - y0) / .175))
    base = m.split("_")[0]
    ao_x = abs(d.x) > .5
    ex = "z" if ao_x else "x"
    def T(u, h, w):
        return (u, h, w) if ao_x else (w, h, u)
    for i in range(n):
        topo = y0 + (y1 - y0) * (i + .55) / n
        c = a + d * comp * (i + .5) / n
        if base == "tabua":
            cx(veio(ex, m[6:] or "tabua", i % 2), c + Vector((0, topo - .025, 0)) - d * .015, T(comp / n + .04, .05, l), q=.012)
            cx(veio(ex, "escura"), c + Vector((0, (y0 + topo - .05) / 2, 0)), T(comp / n, max(.02, topo - .05 - y0), l - .08), q=0)
        elif base == "pedra":
            for k in range(3):
                q = (k + .5) / 3 - .5
                cx(R.choice(("pedra", "pedra_clara", "pedra_escura")), c + lado * q * l + Vector((0, (y0 + topo) / 2, 0)), T(comp / n + .02, topo - y0, l / 3 - .008), q=.022)
        elif base == "marmore":
            cx("marmore", c + Vector((0, (y0 + topo) / 2, 0)), T(comp / n + .02, topo - y0, l), q=.015)
            cx("tapete", c + Vector((0, topo + .004, 0)) - d * .008, T(comp / n + .02, .02, l * .62), q=.006)
            cx("ouro", c - d * (comp / n / 2 - .02) + Vector((0, topo + .016, 0)), T(.025, .02, l * .66), q=.004)
        else:
            cx(m, c + Vector((0, topo - .03, 0)), T(comp / n + .02, .06, l), q=.01)
            cx("ferro", c + Vector((0, (y0 + topo - .06) / 2, 0)), T(comp / n, max(.02, topo - .06 - y0), l - .1), q=0)
    for s in (-1, 1):   # longarinas
        mt = veio("x" if ao_x else "z", "escura", 1) if base == "tabua" else ("ouro" if base == "marmore" else ("pedra_clara" if base == "pedra" else "ferro"))
        if base != "pedra":
            viga(mt, a + lado * s * (l / 2 - .02) + Vector((0, y0 + .0, 0)), b + lado * s * (l / 2 - .02) + Vector((0, y1 - .06, 0)), .05, .2 if base == "tabua" else .08)


def telhado(t, G):
    m, x0, z0, x1, z1, y, h, eixo = t[:8]
    if m not in LISOS:
        m = "telha"
    b = m + "_b"
    if eixo == "p":
        cxz = Vector(((x0 + x1) / 2, 0, (z0 + z1) / 2))
        meia = (x1 - x0) / 2 + .28
        n = 9
        for lado in range(4):
            rot = Matrix.Rotation(lado * math.pi / 2, 3, "Y")
            ang = math.atan2(h, meia)
            for i in range(n):
                f = (i + .5) / n
                larg = 2 * meia * (1 - i / n)
                q = max(1, round(larg / .42))
                for k in range(q):
                    p = rot @ Vector(((k + .5) / q * larg - larg / 2, 0, meia * (1 - f)))
                    r2 = rot @ Matrix.Rotation(ang - .1, 3, "X")
                    cx(m if R.random() < .6 else b, cxz + p + Vector((0, y - .1 + (h + .1) * f, 0)), (larg / q - .01, .05, math.hypot(h, meia) / n + .1), q=0, rot=r2)
        cil(b, (cxz.x, y - .12, cxz.z), (cxz.x, y + h - .05, cxz.z), meia * 1.35, .03, 4)
        cil("ferro", (cxz.x, y + h - .2, cxz.z), (cxz.x, y + h + .9, cxz.z), .03, n=6)
        bola("ouro", (cxz.x, y + h + .1, cxz.z), .13, 10)
        viga("ferro", (cxz.x - .45, y + h + .65, cxz.z), (cxz.x + .4, y + h + .65, cxz.z), .04)
        cil("ferro", (cxz.x + .4, y + h + .65, cxz.z), (cxz.x + .62, y + h + .65, cxz.z), .1, .0, 4)
        return
    ao_x = eixo == "x"
    meia = (z1 - z0 if ao_x else x1 - x0) / 2
    a0, a1 = (x0 - .4, x1 + .4) if ao_x else (z0 - .4, z1 + .4)
    meio = (z0 + z1) / 2 if ao_x else (x0 + x1) / 2
    ang = math.atan2(h, meia)
    lado = math.hypot(h, meia) + .5
    def Q(u, v, yy):   # u ao longo do espigão, v para o lado
        return Vector((u, yy, meio + v)) if ao_x else Vector((meio + v, yy, u))
    eu = "x" if ao_x else "z"
    for s in (-1, 1):
        f = Q(0, s * math.cos(ang), -math.sin(ang)) - Q(0, 0, 0)
        f.normalize()
        E = Vector((1, 0, 0)) if ao_x else Vector((0, 0, 1))
        no = f.cross(E)
        if no.y < 0:
            no = -no
        rot = Matrix((E, no, E.cross(no))).transposed()
        topo = Q(0, 0, y + h)
        cx(veio(eu, "escura"), topo + E * (a0 + a1) / 2 + f * lado / 2 - no * .03, (a1 - a0, .05, lado), q=0, rot=rot)   # forro
        for k in range(max(2, round((a1 - a0) / 1.5)) + 1):   # caibros
            u = a0 + .06 + (a1 - a0 - .12) * k / max(2, round((a1 - a0) / 1.5))
            cx(veio(eu, "escura", 1), topo + E * u + f * lado / 2 - no * .12, (.1, .14, lado - .06), q=.01, rot=rot)
        nl = max(3, round(lado / .4))
        nt = round((a1 - a0) / .36)
        for i in range(nl):
            for k in range(nt):
                if R.random() < .012:
                    continue
                u = a0 + (k + .5 + (.25 if i % 2 else -.25)) * (a1 - a0) / nt
                u = min(max(u, a0 + .12), a1 - .12)
                r2 = rot @ Matrix.Rotation(R.uniform(-.02, .02), 3, "Y")
                p = topo + E * u + f * (lado * (i + .5) / nl + .03) + no * (.035 + .02 * (k % 2 == i % 2) * .4)
                cx(m if R.random() < .62 else b, p, ((a1 - a0) / nt - .012, .035, lado / nl + .09), q=0, rot=r2)
        for u in (a0, a1):   # testeira
            viga(veio("y", "branca" if m in ("telha_verde", "telha_azul") else "tabua"), topo + E * u, topo + E * u + f * lado, .05, .2)
    viga(b, Q(a0 - .02, 0, y + h + .05), Q(a1 + .02, 0, y + h + .05), .3, .1, .04)
    if m == "telha_azul" or len(t) > 8:
        for u in [a0 + .5 + k * (a1 - a0 - 1) / 3 for k in range(4)]:   # tesouras aparentes
            viga(veio("y", "escura"), Q(u, -meia, y), Q(u, meia, y), .16)
            viga(veio("y", "escura"), Q(u, 0, y), Q(u, 0, y + h), .14)
        for v in (-meia, meia):
            viga(veio(eu, "escura"), Q(a0 + .3, v, y - .08), Q(a1 - .3, v, y - .08), .18)
        return
    cor = next((p[0][6:] for p in G.get("paredes", []) if p[0].startswith("tabua_") and p[6] > 2.7), "tabua")
    for u in ((x0, x1) if ao_x else (z0, z1)):   # oitões de tábua, cortados na inclinação
        n = round(meia * 2 / .24)
        for k in range(n):
            v0, v1 = -meia + k * meia * 2 / n + .004, -meia + (k + 1) * meia * 2 / n - .004
            h0, h1 = h * (1 - abs(v0) / meia), h * (1 - abs(v1) / meia)
            vs = [Q(u + w, v, y + hh) for w in (-.07, .07) for v, hh in ((v0, 0), (v1, 0), (v1, h1), (v0, h0))]
            O.poe(veio("y", cor, int(R.random() < .4)), vs, [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)])
        if h > 1.6:
            c = Q(u, 0, y + h * .42)
            torno("ouro" if m == "telha_torre" else veio("y", "branca"), [(.34, -.1), (.4, -.1), (.4, .1), (.34, .1)], c, 20, eu)
            cil("preto", c - (Q(.08, 0, 0) - Q(0, 0, 0)), c + (Q(.08, 0, 0) - Q(0, 0, 0)), .34, n=20)


def letra(t, noite):
    txt, x, y, z, giro, tam, cor = t
    cu = bpy.data.curves.new("t", "FONT")
    cu.body, cu.size, cu.align_x, cu.align_y, cu.extrude, cu.resolution_u = txt, tam, "CENTER", "CENTER", tam * .07, 3
    ob = bpy.data.objects.new("t", cu)
    bpy.context.collection.objects.link(ob)
    bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    rot = Matrix.Rotation(math.radians(giro), 3, "Y")
    nome = ("acende_letra_%02x%02x%02x" if noite else "pano_letra_%02x%02x%02x") % tuple(int(c * 255) for c in cor)
    LISOS[nome] = tuple(cor)
    xs = [v.co.x for v in me.vertices]
    if not noite:   # tábua atrás
        L = max(xs) - min(xs) + tam * .6
        for k in range(3):
            cx(veio("x", "escura", k % 2), Vector((x, y, z)) + rot @ Vector((0, (k - 1) * tam * .42, -.03)), (L, tam * .42 - .01, .05), q=.01, rot=rot)
        for s in (-1, 1):
            cx(veio("y", "tabua"), Vector((x, y, z)) + rot @ Vector((s * L / 2, 0, -.02)), (.09, tam * 1.35, .09), q=.015, rot=rot)
    O.poe(nome, [Vector((x, y, z)) + rot @ Vector(v.co) for v in me.vertices], [tuple(f.vertices) for f in me.polygons], True)
    if noite:
        L = max(xs) - min(xs) + tam * .7
        cx("marmore_escuro", Vector((x, y, z)) + rot @ Vector((0, 0, -.1)), (L, tam * 1.3, .08), q=.02, rot=rot)
        for s in (-1, 1):
            cx("ouro", Vector((x, y, z)) + rot @ Vector((0, s * tam * .66, -.08)), (L + .1, .07, .14), q=.015, rot=rot)
        for k in range(int(L / .3)):
            for s in (-1, 1):
                bola("acende_ouro", Vector((x, y, z)) + rot @ Vector((-L / 2 + .15 + k * .3, s * tam * .66, .01)), .04, 5)


def ler(mapa):
    t = open(os.path.join(AQUI, "..", "poker", "scripts", "arena", "arena_mapa_%s.gd" % mapa), encoding="utf8").read()
    t = t.split("#<planta>")[1].split("#</planta>")[0]
    return json.loads(t[t.index("{"):])


def mapa(nome, so=None):
    global O
    for g, G in ler(nome).items():
        if so and g not in so:
            continue
        clear()
        R.seed(hash_(nome + g))
        O = Obra()
        tel = [t for t in G.get("telhados", []) if t[7] != "p"]
        meio = Vector(((tel[0][1] + tel[0][3]) / 2, 0, (tel[0][2] + tel[0][4]) / 2)) if tel else (Vector((0, 0, -6)) if g == "salao" else None)
        for p in G.get("paredes", []):
            parede(p, meio)
        for i, c in enumerate(G.get("caixas", [])):
            caixa(c, i)
        for p in G.get("pisos", []):
            piso(p)
        for r in G.get("rampas", []):
            rampa(r)
        for t in G.get("telhados", []):
            telhado(t, G)
        for t in G.get("letras", []):
            letra(t, nome == "vegas")
        for n in G.get("neon", []):
            viga("acende_" + n[0], n[1:4], n[4:7], .06, q=.015)
        extra = globals().get("extra_%s_%s" % (nome, g))
        if extra:
            extra()
        O.salva("%s_%s" % (nome, g))


def hash_(s):
    return sum(ord(c) * (i + 7) for i, c in enumerate(s))


def extra_sombrio_igreja():
    """Sino de bronze pendurado na torre."""
    c = (-18.8, 5.15, -15.2)
    torno("ouro", [(.02, .95), (.16, .93), (.25, .8), (.29, .5), (.36, .18), (.46, .02), (.46, 0), (.4, .02), (.3, .3), (.2, .75), (0, .85)], c, 22)
    bola("ferro", (c[0], c[1] + .08, c[2]), .1, 8)
    viga(veio("x", "escura"), (-20.5, 6.25, c[2]), (-17.1, 6.25, c[2]), .2)


def extra_oeste_igreja():
    c = (-5.75, 6.7, 7.3)
    torno("ouro", [(.02, .75), (.12, .73), (.2, .6), (.24, .35), (.36, .02), (.36, 0), (.28, .1), (.16, .55), (0, .65)], c, 18)
    viga(veio("x", "escura"), (-6.7, 7.6, 7.3), (-4.8, 7.6, 7.3), .14)


def extra_oeste_estacao():
    """Trilhos e dormentes dos dois lados do trem, e as rodas do vagão."""
    for k in range(int(44 / .62)):
        cx(veio("x", "escura", k % 2), (27.55, .025, -21.8 + k * .62), (2.5, .05, .24), R.uniform(-2, 2), .015)
    for s in (-1, 1):
        cx("ferro_claro", (27.55 + s * .72, .075, 0), (.08, .06, 44), q=.012)
    for z in (-14, -12.8, -9.2, -8):
        for s in (-1, 1):
            torno("ferro", [(.0, -.05), (.4, -.05), (.4, .03), (.44, .05), (0, .05)], (27.55 + s * 1.28, .42, z), 18, "x")
    for s in (-1, 1):   # portas de correr do vagão, abertas, e o X de reforço
        x = 27.55 + s * 1.3
        cx(veio("z", "escura"), (x, 2.92, -11), (.06, .1, 6), q=.01)
        for z0, z1 in ((-14.9, -12.1), (-9.9, -7.1)):
            for a, b in ((.9, 2.9), (2.9, .9)):
                viga(veio("y", "branca"), (x, a, z0), (x, b, z1), .09, .03)


def extra_oeste_caixa_dagua():
    for a, b in (((16.2, 9.35), (19.8, 9.35)), ((16.2, 12.8), (19.8, 12.8)), ((19.8, 9.35), (19.8, 12.8))):   # travas em X
        if a[1] > 10:
            viga(veio("y", "escura"), (a[0], .5, a[1]), (b[0], 3.0, b[1]), .1)
            viga(veio("y", "escura"), (a[0], 3.0, a[1]), (b[0], .5, b[1]), .1)


# ---------------------------------------------------------------- peças soltas (origem no chão, no meio)
def roda_(x, y, z, r):
    torno(veio("y", "escura"), [(r * .84, -.05), (r * .97, -.05), (r * .97, .05), (r * .84, .05)], (x, y, z), 20, "x")
    torno("ferro", [(r * .96, -.055), (r, -.055), (r, .055), (r * .96, .055)], (x, y, z), 20, "x")
    cil(veio("y", "tabua"), (x - .1, y, z), (x + .1, y, z), .1, n=10)
    cil("ferro", (x - .115, y, z), (x + .115, y, z), .05, n=8)
    for k in range(10):
        a = TAU * k / 10
        viga(veio("y", "tabua", k % 2), (x, y + math.sin(a) * .07, z + math.cos(a) * .07), (x, y + math.sin(a) * r * .88, z + math.cos(a) * r * .88), .05)


def carroca():
    for k in range(6):
        cx(veio("z", "tabua", k % 2), ((k - 2.5) * .2, .58, 0), (.19, .06, 2.6))
    for s in (-1, 1):
        for k in range(3):
            cx(veio("z", "verde", k % 2), (s * .63, .71 + k * .19, 0), (.045, .18, 2.6))
            cx(veio("x", "verde", k % 2), (0, .71 + k * .19, s * 1.29), (1.26, .18, .045))
        for z in (-1.2, -.4, .4, 1.2):
            cx(veio("y", "escura"), (s * .665, .9, z), (.05, .72, .08))
        roda_(s * .8, .55, .75, .55)
        roda_(s * .8, .45, -.85, .45)
    for z, y in ((.75, .5), (-.85, .43)):
        viga(veio("x", "escura"), (-.8, y, z), (.8, y, z), .1)
    viga(veio("z", "escura"), (0, .5, -1.3), (0, .12, -2.5), .09)
    for k in range(6):   # carga: sacos e caixotes
        bola("pano" if k % 2 else "corda", (R.uniform(-.3, .3), .98, -1.0 + k * .4), (.27, .2, .3), 10, .06)
    cil(veio("z", "cinza"), (-.32, 1.05, -.3), (-.32, 1.05, .5), .19, n=12)


def poco():
    for l in range(4):
        n = 14
        for k in range(n):
            a = TAU * (k + .5 * (l % 2)) / n
            cx(R.choice(("pedra", "pedra_clara", "pedra_escura")), (math.cos(a) * .98, .1 + l * .2, math.sin(a) * .98), (.27, .19, .43), -math.degrees(a), .04)
    for k in range(12):
        a = TAU * k / 12
        cx("pedra_clara", (math.cos(a) * 1.0, .85, math.sin(a) * 1.0), (.36, .1, .53), -math.degrees(a), .025)
    for k in range(7):   # tampado com tábuas
        x = (k - 3) * .25
        cx(veio("z", "tabua", k % 2), (x, .84, R.uniform(-.03, .03)), (.23, .05, 2 * math.sqrt(.92 - x * x)), R.uniform(-3, 3))
    for s in (-1, 1):
        cx(veio("y", "escura"), (s, 1.4, 0), (.16, 2.1, .16))
    cil(veio("x", "tabua"), (-1.05, 1.75, 0), (1.05, 1.75, 0), .08, n=10)
    cil("corda", (-.3, 1.75, 0), (.3, 1.75, 0), .115, n=12)
    viga("ferro", (1.12, 1.75, 0), (1.12, 1.5, .18), .035)
    cil("corda", (.05, 1.7, .1), (.05, 1.25, .1), .018, n=6)
    torno(veio("y", "tabua"), [(.12, 0), (.16, .26), (.14, .26), (.1, .03)], (.05, .98, .1), 12)
    torno("ferro", [(.15, .18), (.158, .18), (.162, .22), (.154, .22)], (.05, .98, .1), 12)
    for s in (-1, 1):
        rot = Matrix.Rotation(s * math.radians(38), 3, "X")
        for i in range(4):
            for k in range(7):
                cx("telha" if R.random() < .6 else "telha_b", Vector(((k - 3 + (.2 if i % 2 else -.2)) * .36, 2.95 - i * .16, s * (.1 + i * .22))), (.345, .04, .34), q=0, rot=rot)
        cx(veio("x", "escura"), (0, 2.68, s * .42), (2.5, .04, 1.05), q=0, rot=rot)
    viga("telha_b", (-1.32, 3.03, 0), (1.32, 3.03, 0), .16)


def banca():
    """Barraca do mercado: balcão, frutas da nossa turma e saia de pano."""
    for k in range(10):
        for s in (-1, 1):
            cx(("metal_vermelho", "pano")[k % 2], ((k - 4.5) * .24, .5, s * .43), (.236, .72, .03), q=.01)
    for s in (-1, 1):
        cx(veio("y", "tabua"), (s * 1.18, .44, 0), (.04, .84, .86))
    cx(veio("x", "tabua"), (0, .87, 0), (2.4, .07, .94), q=.015)
    for j, (cor, r) in enumerate((("abobora", .06), ("vidro_a", .055), ("folha_clara", .07), ("vidro_c", .06))):
        x = (j - 1.5) * .58
        for s in (-1, 1):
            cx(veio("x", "cinza"), (x, .95, s * .33), (.54, .12, .025), q=.005)
            cx(veio("z", "cinza"), (x + s * .26, .95, 0), (.025, .12, .66), q=.005)
        for k in range(12):
            bola(cor, (x - .18 + (k % 4) * .12, .95 + (.04 if k % 3 == 1 else 0), -.2 + (k // 4) * .2), r, 6)


def banco():
    for k in range(3):
        cx(veio("x", "tabua", k % 2), (0, .44, -.14 + k * .145), (2.0, .045, .14))
    for k in range(2):
        cx(veio("x", "tabua", k), (0, .62 + k * .17, .205), (2.0, .15, .04))
    for s in (-1, 1):
        cx(veio("y", "escura"), (s * .86, .44, .2), (.09, .88, .07))
        cx(veio("y", "escura"), (s * .86, .21, -.14), (.09, .42, .08))
        cx(veio("z", "escura"), (s * .86, .39, 0), (.08, .07, .42))


def _lapide(pts, h, txt):
    n = len(pts)
    vs = [(x, y, z) for z in (-.08, .08) for x, y in pts]
    O.poe("pedra_clara", vs, [tuple(range(n)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)])
    cx("pedra", (0, .06, 0), (.72, .12, .26), q=.03)
    for k, l in enumerate(txt):
        cx("pedra_escura", (0, h - .18 - k * .11, .082), (l, .035, .012), q=.004)
    for k in range(16):
        folhas((R.uniform(-.34, .34), .04, R.choice((-1, 1)) * .16), (.05, .1, .05), 1, .12)


def lapide_a():
    _lapide([(-.3, 0), (.3, 0), (.3, .62)] + [(math.cos(a) * .3, .62 + math.sin(a) * .3) for a in [math.pi * k / 10 for k in range(1, 10)]] + [(-.3, .62)], .72, (.36, .28, .34))


def lapide_b():
    _lapide([(-.1, 0), (.1, 0), (.1, .62), (.31, .62), (.31, .82), (.1, .82), (.1, 1.12), (-.1, 1.12), (-.1, .82), (-.31, .82), (-.31, .62), (-.1, .62)], .92, (.3,))


def lapide_c():
    _lapide([(-.28, 0), (.28, 0), (.28, .5), (.16, .68), (.02, .56), (-.1, .7), (-.28, .6)], .5, (.3, .36))
    cx("terra", (0, .06, .75), (.7, .14, 1.25), q=.06)
    for k in range(12):
        a = TAU * k / 12
        bola("pedra", (math.cos(a) * .4, .05, .75 + math.sin(a) * .68), (.09, .07, .09), 6, .1)
    cil("folha", (.05, .12, .5), (.1, .4, .45), .012, n=5)
    bola("flor", (.1, .42, .45), (.06, .04, .06), 7)


def _galho(m, p, d, r, comp, nivel, folha=None):
    p, d = Vector(p), Vector(d).normalized()
    q = p + d * comp
    cil(m, p, q, r, r * .72, 7 if nivel > 1 else 5)
    bola(m, q, r * .74, 6)
    if nivel == 0:
        return
    for k in range(3 if nivel > 1 else 2):
        a = TAU * (k / 3 + R.uniform(-.1, .1))
        l = d.orthogonal().normalized()
        f = Matrix.Rotation(a, 3, d) @ l
        _galho(m, p.lerp(q, 1 if k else .7), d * R.uniform(.7, 1.1) + f * R.uniform(.6, 1) + Vector((0, .15, 0)), r * R.uniform(.5, .66), comp * R.uniform(.55, .75), nivel - 1)


def arvore():
    """Árvore seca e torta, com oco."""
    for k in range(6):
        a = TAU * k / 6
        cil("casca", (math.cos(a) * .12, .3, math.sin(a) * .12), (math.cos(a) * .5, -.03, math.sin(a) * .5), .1, .03, 6)
    cil("casca", (0, 0, 0), (.06, 1.1, .04), .24, .19, 10)
    cil("casca", (.06, 1.1, .04), (-.04, 2.1, 0), .19, .16, 10)
    bola("casca", (.06, 1.1, .04), .195, 10)
    bola("preto", (.1, 1.4, .165), (.07, .12, .05), 10)
    for k in range(4):
        a = TAU * k / 4 + .4
        _galho("casca", (-.04, 1.75 + k * .12, 0), (math.cos(a), .9, math.sin(a)), .1, .75, 2)


def pinheiro():
    cil("casca", (0, 0, 0), (0, 1.2, 0), .16, .13, 6)
    for k in range(5):
        r, y = 1.35 - k * .25, .8 + k * .85
        n = 9
        vs = [(0, y + 1.35, 0)]
        for i in range(n * 2):
            a = TAU * i / (n * 2) + k
            q = r * (1 if i % 2 else .72)
            vs.append((math.cos(a) * q, y - (.18 if i % 2 else 0), math.sin(a) * q))
        O.poe("folha" if k % 2 else "folha_clara", vs, [(0, i, i % (n * 2) + 1) for i in range(1, n * 2 + 1)], True)


def moita():
    for k in range(5):
        a = TAU * k / 5
        bola("folha" if k % 2 else "folha_clara", (math.cos(a) * .4, .38 + .1 * (k % 2), math.sin(a) * .35), (.42, .42, .4), 8, .12)
    folhas((0, .45, 0), (1.3, .7, 1.2), 110, .2)


def abobora():
    n = 14
    vs, k = [], 7
    for i in range(k + 1):
        a = math.pi * i / k
        for j in range(n):
            b = TAU * j / n
            e = (1 if j % 2 else .88) * .2
            vs.append((math.sin(a) * math.cos(b) * e, .15 + math.cos(a) * .15, math.sin(a) * math.sin(b) * e))
    O.poe("abobora", vs, [(i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j) for i in range(k) for j in range(n)])
    cil("casca", (0, .28, 0), (.03, .38, .01), .03, .02, 6)
    for s in (-1, 1):
        cil("acende_chama", (s * .07, .18, .16), (s * .072, .18, .2), .035, n=3)
    for k in range(5):
        cx("acende_chama", ((k - 2) * .04, .095 + .012 * abs(k - 2), .17 + .012 - .006 * abs(k - 2)), (.03, .03, .03), q=.004)


def lampiao():
    torno("ferro", [(.12, 0), (.12, .08), (.07, .14), (.05, .3), (.045, 1.2), (.06, 1.24), (.04, 1.3), (.035, 2.55), (.06, 2.6), (0, 2.68)], (0, 0, 0), 10)
    for a, b in (((0, 2.5, 0), (.42, 2.55, 0)), ((0, 2.15, 0), (.3, 2.52, 0))):
        viga("ferro", a, b, .035)
    c = Vector((.42, 2.2, 0))
    cil("ferro", c + Vector((0, .35, 0)), c + Vector((0, .27, 0)), .02, n=6)
    cil("ferro", c + Vector((0, .2, 0)), c + Vector((0, .3, 0)), .15, .03, 8)
    cil("ferro", c - Vector((0, .15, 0)), c - Vector((0, .1, 0)), .09, .11, 8)
    cil("acende_chama", c - Vector((0, .1, 0)), c + Vector((0, .2, 0)), .075, .1, 8)
    for k in range(4):
        a = TAU * k / 4 + .78
        d = Vector((math.cos(a), 0, math.sin(a)))
        viga("ferro", c + d * .1 - Vector((0, .1, 0)), c + d * .13 + Vector((0, .2, 0)), .018)


def cerca():
    for k in range(11):
        h = R.uniform(1.65, 2.0)
        x = -1.25 + (k + .5) * 2.5 / 11
        rot = Matrix.Rotation(math.radians(R.uniform(-1.6, 1.6)), 3, "Z")
        cx(veio("y", "cinza", k % 2), (x, h / 2, 0), (.205, h, .035), rot=rot)
        O.poe(veio("y", "cinza", k % 2), [(x + a, h - .03 + b, z) for z in (-.017, .017) for a, b in ((-.1, 0), (.1, 0), (0, .14))], [(0, 1, 2), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)])
    for y in (.45, 1.35):
        cx(veio("x", "escura"), (0, y, -.05), (2.5, .13, .05))
    cx(veio("y", "escura"), (-1.25, 1.05, -.02), (.15, 2.1, .15))


def cerca_oeste():
    for x in (-1.25, 0):
        cil(veio("y", "tabua"), (x, 0, 0), (x + .02, 1.95, 0), .1, .085, 8)
    for k in range(9):
        cx(veio("x", "tabua", k % 2), (0, .2 + k * .2, .03 * (1 if k % 2 else -1)), (2.5, .185, .04), rot=Matrix.Rotation(math.radians(R.uniform(-.8, .8)), 3, "Z"))


def cocho():
    for s in (-1, 1):
        for k in range(3):
            cx(veio("x", "tabua", k % 2), (0, .15 + k * .185, s * (.27 + k * .025)), (2.2, .18, .045), rot=Matrix.Rotation(s * .13, 3, "X"))
        cx(veio("y", "escura"), (s * 1.06, .3, 0), (.06, .56, .6))
        cx(veio("z", "escura"), (s * .8, .05, 0), (.12, .1, .7))
    cx("metal_azul", (0, .48, 0), (2.06, .02, .54), q=0)
    cx(veio("x", "escura"), (0, .1, 0), (2.1, .05, .5))
    for s in (-1, 1):
        viga("ferro", (s * .5, .59, -.33), (s * .5, .59, .33), .035, .015)


def bigorna():
    cil(veio("y", "tabua"), (0, 0, 0), (0, .5, 0), .26, .24, 14)
    torno("ferro", [(.262, .08), (.27, .08), (.27, .13), (.262, .13)], (0, 0, 0), 14)
    cx("ferro", (0, .54, 0), (.26, .08, .34), q=.02)
    cx("ferro", (0, .63, 0), (.14, .14, .2), q=.03)
    cx("ferro_claro", (0, .76, -.02), (.18, .13, .44), q=.02)
    cil("ferro_claro", (0, .775, .18), (0, .79, .42), .07, .008, 10)
    viga(veio("x", "tabua"), (-.05, .86, -.05), (.3, .87, .06), .03)
    cx("ferro", (-.05, .865, -.05), (.07, .07, .16), -15, .012)


def trem():
    """Maria-fumaça: limpa-trilho em -Z, caldeira, chaminé de balão e cabine. Cabe em 2,2 x 3 x 8 m."""
    cx("ferro", (0, .75, .2), (1.5, .25, 7.2), q=.03)
    cil("metal_verde", (0, 1.55, -3.1), (0, 1.55, 1.2), .62, n=24)
    cil("ferro", (0, 1.55, -3.45), (0, 1.55, -3.1), .64, n=24)
    cil("ferro_claro", (0, 1.55, -3.5), (0, 1.55, -3.44), .45, n=20)
    cil("ouro", (0, 1.55, -3.55), (0, 1.55, -3.48), .1, n=12)
    for z in (-2.9, -1.6, -.3, 1.0):
        torno("ouro", [(.61, -.05), (.65, -.05), (.65, .05), (.61, .05)], (0, 1.55, z), 24, "z")
    torno("ferro", [(.17, 0), (.15, .5), (.16, .55), (.4, .85), (.4, .95), (.24, 1.02), (.2, .95), (0, .9)], (0, 2.05, -2.7), 18)
    torno("ouro", [(.24, 0), (.22, .2), (.24, .28), (.1, .42), (0, .44)], (0, 2.1, -1.3), 16)
    torno("ouro", [(.2, 0), (.2, .22), (.12, .34), (0, .36)], (0, 2.1, -.2), 16)
    cx("ouro", (0, 2.45, -3.25), (.34, .36, .3), q=.03)
    cil("acende_ouro", (0, 2.45, -3.42), (0, 2.45, -3.39), .13, n=14)
    # cabine
    for s in (-1, 1):
        cx("metal_vermelho", (s * .98, 1.4, 2.2), (.08, 1.2, 1.9), q=.02)
        for z in (1.3, 2.2, 3.1):
            cx("metal_vermelho", (s * .98, 2.4, z), (.08, .85, .16), q=.02)
        cx("ouro", (s * 1.03, 2.0, 2.2), (.03, .06, 1.9), q=.008)
    cx("metal_vermelho", (0, 1.9, 1.3), (1.95, 2.1, .08), q=.02)
    cx("ferro", (0, .95, 2.2), (2.0, .2, 2.0), q=.02)
    cx("telha_b", (0, 2.92, 2.2), (2.2, .1, 2.4), q=.04)
    cx("telha_b", (0, 3.0, 2.2), (1.7, .1, 2.3), q=.04)
    cx("ferro", (0, 1.5, 3.55), (1.9, 1.3, .75), q=.04)
    for k in range(16):
        bola("preto", (R.uniform(-.75, .75), 2.15, R.uniform(3.3, 3.8)), .15, 6, .15)
    for s in (-1, 1):   # rodas, bielas, estribo
        for z, r in ((-2.8, .36), (-1.9, .36), (-.5, .56), (.8, .56), (2.6, .4), (3.4, .4)):
            torno("ferro", [(r * .8, -.06), (r, -.06), (r, .06), (r * .8, .06)], (s * .82, r, z), 22, "x")
            cil("metal_vermelho", (s * .75, r, z), (s * .9, r, z), r * .24, n=10)
            for k in range(8):
                a = TAU * k / 8
                viga("metal_vermelho", (s * .82, r, z), (s * .82, r + math.sin(a) * r * .85, z + math.cos(a) * r * .85), .05)
        viga("ferro_claro", (s * .95, .5, -2.0), (s * .95, .62, .8), .08, .05)
        cx("ferro", (s * .95, .75, -2.6), (.3, .36, .8), q=.05)
        cx(veio("z", "escura"), (s * .85, 1.02, -.9), (.4, .06, 4.2))
        cil("ouro", (s * .62, 1.95, -3.0), (s * .62, 1.95, 1.2), .022, n=6)
    for k in range(9):
        x = (k - 4) * .22
        viga("metal_vermelho", (x * .75, .78, -3.4), (x, .1, -4.0 + abs(k - 4) * .1), .07)
    cx("metal_vermelho", (0, .8, -3.45), (1.9, .2, .16), q=.02)
    cx("ferro", (0, .13, -3.93), (1.7, .07, .08), q=.01)


def carro():
    """Táxi comprido do cassino, dos anos 50, cor de mostarda. Frente em -Z."""
    m = "pintura_taxi"
    perfil = [(-2.55, .42), (-2.58, .62), (-2.45, .8), (-1.5, .9), (-.95, .93), (1.55, .93), (2.4, .84), (2.58, .7), (2.55, .42)]
    larg = lambda z: .87 - .09 * max(0, (abs(z) - 2) / .58) ** 2
    vs = []
    for z, y in perfil:
        for x, yy in ((-1, .28), (-1.0, y * .6), (-.94, y - .06), (-.78, y), (.78, y), (.94, y - .06), (1.0, y * .6), (1, .28)):
            vs.append((x * larg(z), yy, z))
    n = len(perfil)
    fs = [(i * 8 + j, i * 8 + j + 1, (i + 1) * 8 + j + 1, (i + 1) * 8 + j) for i in range(n - 1) for j in range(7)] + [tuple(range(8)), tuple(range((n - 1) * 8, n * 8))]
    fs += [(i * 8, i * 8 + 7, (i + 1) * 8 + 7, (i + 1) * 8) for i in range(n - 1)]
    O.poe(m, vs, fs)
    teto = [(-1.05, .93, .76), (-.55, 1.4, .64), (1.05, 1.43, .64), (1.55, .93, .76)]
    vs = [(s * x, y, z) for z, y, x in teto for s in (-1, 1)]
    O.poe("vidro", vs, [(0, 1, 3, 2), (2, 3, 5, 4), (4, 5, 7, 6), (0, 2, 4, 6), (1, 3, 5, 7), (0, 1, 7, 6)])
    cx(m, (0, 1.435, .25), (1.34, .07, 1.72), q=.03)
    for s in (-1, 1):
        for a, b in (((s * .77, .93, -1.05), (s * .65, 1.42, -.55)), ((s * .77, .93, .25), (s * .66, 1.42, .25)), ((s * .77, .93, 1.55), (s * .65, 1.42, 1.05))):
            viga(m, a, b, .08, .07)
        cx("ferro_claro", (s * .875, .56, 0), (.03, .05, 3.9), q=.01)
        for k in range(12):   # xadrez
            cx("preto" if k % 2 else "pano", (s * .87, .74 + .055 * (k % 2), -1.0 + k * .19), (.025, .055, .18), q=0)
        for z in (-1.6, 1.6):
            cil("borracha", (s * .66, .34, z), (s * .885, .34, z), .34, n=20)
            cil("ferro_claro", (s * .87, .34, z), (s * .9, .34, z), .2, n=16)
            cil("pano", (s * .872, .34, z), (s * .892, .34, z), .27, n=18)
        cil("acende_ouro", (s * .6, .64, -2.6), (s * .6, .64, -2.5), .12, n=14)
        cx("acende_rosa", (s * .66, .66, 2.56), (.2, .13, .05), q=.01)
        cx(m, (s * .74, .98, 2.1), (.07, .16, .85), q=.03)
    for z in (-2.62, 2.62):
        cx("ferro_claro", (0, .42, z), (1.72, .16, .12), q=.04)
    for k in range(7):
        cx("ferro_claro", ((k - 3) * .12, .62, -2.57), (.04, .18, .04), q=.008)
    cx("acende_ouro", (0, 1.54, .2), (.5, .15, .16), q=.03)
    cx("preto", (0, 1.54, .2), (.44, .05, .17), q=0)


def rocha():
    for k in range(4):
        bola("rocha", (R.uniform(-.5, .5), .3 + k * .22, R.uniform(-.4, .4)), (.9 - k * .16, .5, .8 - k * .14), 9, .13)


def cacto():
    m = "cacto"
    def cano(a, b, r):
        n = 12
        a, b = Vector(a), Vector(b)
        d = (b - a).normalized(); x = d.orthogonal().normalized(); y = d.cross(x)
        vs = [p + (x * math.cos(TAU * i / n) + y * math.sin(TAU * i / n)) * r * (1 if i % 2 else .82) for p in (a, b) for i in range(n)]
        O.poe(m, vs, [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)])
        bola(m, b, r * .93, 8)
    cano((0, 0, 0), (0, 1.9, 0), .2)
    cano((0, .8, 0), (.5, .85, 0), .12); cano((.5, .85, 0), (.52, 1.45, 0), .12)
    cano((0, 1.05, 0), (-.42, 1.1, .05), .11); cano((-.42, 1.1, .05), (-.45, 1.6, .05), .11)
    bola("flor", (0, 2.1, 0), (.08, .06, .08), 7)


def tranca():
    """Porta trancada do Engenho dos Ossos: tábuas pregadas, duas travas em X, corrente e cadeado. Vão de 1,8 x 2,3 m, largura em X."""
    y = .06
    k = 0
    while y < 2.2:
        h = min(R.uniform(.2, .27), 2.28 - y)
        cx(veio("x", "escura" if k % 3 == 1 else "cinza", k % 2), (R.uniform(-.02, .02), y + h / 2, R.uniform(-.012, .012)), (1.8 - R.uniform(0, .07), h - .015, .07), rot=Matrix.Rotation(math.radians(R.uniform(-1.4, 1.4)), 3, "Z"))
        for s in (-1, 1):
            for lado in (-1, 1):
                bola("ferro_claro", (s * .8, y + h / 2, lado * .045), .016, 6)
        y += h
        k += 1
    for lado in (-1, 1):
        for s in (-1, 1):
            cx(veio("y", "escura", int(s > 0)), (s * .8, 1.14, lado * .055), (.13, 2.2, .045), q=.012)
        viga(veio("y", "tabua"), (-.78, .22, lado * .095), (.78, 2.05, lado * .095), .15, .04)
        viga(veio("y", "tabua", 1), (.78, .22, lado * .13), (-.78, 2.05, lado * .13), .15, .04)
        n = 26
        for i in range(n):   # corrente em barriga, elo sim, elo não, virado
            t = i / (n - 1)
            c = Vector((-.8 + 1.6 * t, 1.42 - .26 * math.sin(math.pi * t), lado * .165))
            d = Vector((1.6, -.26 * math.pi * math.cos(math.pi * t), 0)).normalized()
            b = Vector((0, 0, 1)) if i % 2 else d.cross(Vector((0, 0, 1)))
            pts = [c + d * math.cos(TAU * q / 8) * .042 + b * math.sin(TAU * q / 8) * .024 for q in range(8)]
            for q in range(8):
                cil("ferro_claro", pts[q], pts[(q + 1) % 8], .009, n=5, tampa=False)
        cx("ouro", (0, 1.02, lado * .175), (.17, .15, .06), q=.02)
        for q in range(8):
            a0, a1 = math.pi * q / 8, math.pi * (q + 1) / 8
            cil("ferro_claro", (math.cos(a0) * .055, 1.095 + math.sin(a0) * .07, lado * .175), (math.cos(a1) * .055, 1.095 + math.sin(a1) * .07, lado * .175), .013, n=6)
        cil("preto", (0, 1.03, lado * .2), (0, 1.03, lado * .208), .017, n=8)
        cx("preto", (0, 1.0, lado * .204), (.013, .045, .008), q=0)


def moenda():
    """Moenda de cana: três rolos de ferro em pé numa mesa de pedra, engrenagens em cima e a trave."""
    for x in (-.85, 0, .85):
        for z in (-.4, .4):
            cx(R.choice(("pedra", "pedra_clara", "pedra_escura")), (x, .34, z), (.83, .68, .73), q=.04)
    cx(veio("x", "escura"), (0, .7, 0), (2.4, .06, 1.42), q=.015)
    for i, x in enumerate((-.42, 0, .42)):
        cil("ferro", (x, .73, 0), (x, 1.5, 0), .19, n=20)
        for k in range(20):
            a = TAU * k / 20
            cil("ferro_claro", (x + math.cos(a) * .19, .76, math.sin(a) * .19), (x + math.cos(a) * .19, 1.47, math.sin(a) * .19), .014, n=5)
        cil("ferro_claro", (x, 1.5, 0), (x, 1.98, 0), .05, n=10)
        r = .2
        cil("ferro", (x, 1.6, 0), (x, 1.7, 0), r, n=18)
        for k in range(14):
            a = TAU * (k + .5 * (i % 2)) / 14
            cx("ferro", (x + math.cos(a) * (r + .015), 1.65, math.sin(a) * (r + .015)), (.05, .1, .035), -math.degrees(a), .006)
    for s in (-1, 1):
        cx(veio("y", "escura"), (s * .76, 1.4, 0), (.17, 1.38, .3), q=.02)
        cil("ferro", (s * .76, 1.86, -.17), (s * .76, 1.86, .17), .03, n=8)
    cx(veio("x", "escura", 1), (0, 2.08, 0), (1.76, .2, .34), q=.025)
    cx(veio("z", "tabua"), (0, .8, .52), (.6, .05, .5), rot=Matrix.Rotation(.22, 3, "X"))   # bica do caldo
    for s in (-1, 1):
        cx(veio("z", "tabua", 1), (s * .3, .84, .52), (.04, .1, .5), rot=Matrix.Rotation(.22, 3, "X"))
    for k in range(12):   # bagaço
        a = (R.uniform(-1.1, 1.1), .74 + R.uniform(0, .03), R.uniform(-.65, -.25))
        viga("palha", a, (a[0] + R.uniform(-.25, .25), a[1] + .02, a[2] + R.uniform(-.2, .2)), .02, .012, .002)


def tacho():
    """Tacho de cobre em cima do fogo de tijolo."""
    n = 14
    for l in range(5):
        for k in range(n):
            a = TAU * (k + .5 * (l % 2)) / n
            if l < 3 and math.sin(a) > .86:   # boca do fogo, virada para +Z
                continue
            cx(R.choice(("tijolo_vermelho", "tijolo_vermelho", "tijolo_claro")), (math.cos(a) * .6, .075 + l * .145, math.sin(a) * .6), (.2, .135, .275), -math.degrees(a), .015)
    cil("preto", (0, .01, 0), (0, .05, 0), .5, n=14)
    for k in range(3):
        a = k * 1.1
        cil("casca", (math.cos(a) * .4, .1, .1 + math.sin(a) * .35), (-math.cos(a) * .4, .15, .1 - math.sin(a) * .2), .055, n=7)
    for k in range(14):
        cx("acende_chama", (R.uniform(-.3, .3), .12 + R.uniform(0, .08), R.uniform(-.1, .5)), (.07, .05, .06), R.uniform(0, 90), .015)
    torno("tijolo_claro", [(.52, .73), (.74, .73), (.74, .79), (.52, .79)], (0, 0, 0), 20)
    torno("ouro", [(.02, .5), (.34, .53), (.52, .66), (.6, .86), (.7, .92), (.7, .95), (.57, .89), (.48, .7), (.3, .58), (.02, .56)], (0, 0, 0), 26)
    cil("vidro_c", (0, .80, 0), (0, .805, 0), .535, n=24)
    for k in range(7):
        bola("vidro_c", (R.uniform(-.35, .35), .805, R.uniform(-.35, .35)), (.05, .025, .05), 7)
    for s in (-1, 1):
        for q in range(6):
            a0, a1 = math.pi * q / 6, math.pi * (q + 1) / 6
            cil("ferro", (s * (.68 + math.sin(a0) * .1), .9, math.cos(a0) * .12), (s * (.68 + math.sin(a1) * .1), .9, math.cos(a1) * .12), .016, n=6)
    viga(veio("y", "tabua"), (.1, .82, .1), (.62, 1.5, -.35), .035)   # escumadeira


def cruzeiro():
    """Cruzeiro de pedra em três degraus."""
    for k, (l, h) in enumerate(((1.9, .16), (1.45, .15), (1.0, .13))):
        cx(("pedra", "pedra_clara", "pedra")[k], (0, (0, .16, .31)[k] + h / 2, 0), (l, h, l), q=.03)
    cx("pedra_clara", (0, .56, 0), (.56, .28, .5), q=.05)
    cx("pedra", (0, 1.95, 0), (.27, 2.6, .23), q=.04)
    cx("pedra", (0, 2.55, 0), (1.45, .26, .22), q=.04)
    for p in ((-.76, 2.55), (.76, 2.55), (0, 3.28)):
        cx("pedra_clara", (p[0], p[1], 0), (.2, .34, .27) if p[0] else (.35, .16, .27), q=.05)
    for k in range(4):   # velas no pé
        x, z = (-.32, .1, .3, -.12)[k], (.38, .4, .36, .43)[k]
        h = (.12, .17, .09, .06)[k]
        cil("pano", (x, .44, z), (x, .44 + h, z), .026, n=8)
        cil("acende_chama", (x, .45 + h, z), (x, .51 + h, z), .014, .002, 6)
    for k in range(40):   # hera
        a = R.uniform(.45, 2.5)
        p = Vector((R.uniform(-.14, .14), a, .125))
        O.poe("folha" if k % 3 else "folha_clara", [p, p + Vector((.05, .02, .02)), p + Vector((.02, .09, .03)), p + Vector((-.04, .04, .02))], [(0, 1, 2, 3)], True)


def cana():
    """Touceira de cana."""
    for k in range(13):
        a, r = R.uniform(0, TAU), R.uniform(.03, .34)
        p = Vector((math.cos(a) * r, 0, math.sin(a) * r))
        d = Vector((math.cos(a) * .16, 1, math.sin(a) * .16)) + Vector((R.uniform(-.08, .08), 0, R.uniform(-.08, .08)))
        alto = R.uniform(1.5, 2.2)
        nos = 5
        for i in range(nos):
            q0, q1 = p + d * alto * i / nos, p + d * alto * (i + 1) / nos
            cil("folha_clara" if i % 2 else "palha", q0, q1, .026, .022, 6, False)
            cil("casca", q1 - d * .012, q1 + d * .012, .03, n=6, tampa=False)
        topo = p + d * alto
        for i in range(8):
            b = R.uniform(0, TAU)
            f = Vector((math.cos(b), 0, math.sin(b)))
            l = f.cross(Vector((0, 1, 0))) * .028
            base = topo - d * R.uniform(0, alto * .45)
            m1 = base + f * R.uniform(.22, .36) + Vector((0, .34, 0))
            m2 = m1 + f * R.uniform(.25, .4) + Vector((0, R.uniform(-.3, .02), 0))
            O.poe("folha_clara" if i % 3 == 0 else "folha", [base - l * .5, base + l * .5, m1 + l, m1 - l], [(0, 1, 2, 3)], True)
            O.poe("folha_clara" if i % 3 == 0 else "folha", [m1 - l, m1 + l, m2], [(0, 1, 2)], True)


def tabua():
    """Tábua solta das janelas (1,72 m em X): pontas lascadas, um nó, rachadura e dois pregos tortos em cada ponta."""
    m = veio("x", "tabua")
    cx(m, (0, 0, 0), (1.5, .165, .034), q=.006)
    for s in (-1, 1):   # lascas de comprimento diferente em cada ponta
        yy = -.0825
        for k in range(4):
            h = (.05, .035, .045, .035)[k]
            c = R.uniform(.05, .13)
            cx(m, (s * (.74 + c / 2), yy + h / 2, R.uniform(-.002, .002)), (c + .03, h - .002, .032), q=.004)
            yy += h
        for q in (-1, 1):
            p = Vector((s * .71, q * .042, .017))
            cil("ferro_claro", p, p + Vector((R.uniform(-.006, .006), R.uniform(-.006, .006), .016)), .0045, n=5)
            bola("ferro_claro", p + Vector((0, 0, .017)), .0105, 6)
    cx("preto", (.22, .03, .0168), (.42, .004, .002), rot=Matrix.Rotation(math.radians(2.5), 3, "Z"), q=0)
    cx("preto", (-.38, -.035, .0168), (.26, .003, .002), rot=Matrix.Rotation(math.radians(-3), 3, "Z"), q=0)
    bola(veio("x", "escura"), (-.12, .01, .011), .02, 8)


PECAS = [tabua, carroca, poco, banca, banco, lapide_a, lapide_b, lapide_c, arvore, pinheiro, moita, abobora, lampiao, cerca, cerca_oeste, cocho, bigorna, trem, carro, rocha, cacto, tranca, moenda, tacho, cruzeiro, cana]


def pecas(so=None):
    global O
    for f in PECAS:
        if so and f.__name__ not in so:
            continue
        R.seed(hash_(f.__name__))
        O = Obra()
        f()
        O.salva(f.__name__)


if __name__ == "__main__":
    quais = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["oeste", "vegas", "sombrio", "ossos", "pecas"]
    for q in quais:
        if q in ("oeste", "vegas", "sombrio", "ossos"):
            mapa(q)
        elif ":" in q:           # oeste:saloon = só esse grupo
            mapa(q.split(":")[0], q.split(":")[1].split(","))
        else:
            pecas(None if q == "pecas" else [q])
