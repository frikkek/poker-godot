"""Mão de desenho com malha limpa (só quadrados + subdivisão), usada pelo blender_chibi.py.
A palma é um anel de 20 pontos; na frente ele se abre em quatro dedos de 8 pontos (d0 indicador, d1 médio, d3 anelar, d2 mindinho) e, do lado, sai o polegar.
Espaço do pulso: dedos em -Z, polegar em +Y, palma em X*p. Cada anel já nasce com o peso do osso certo."""
import math

import bmesh
import bpy
from mathutils import Vector

Q = 0.785    # canto e meio do anel de 8 pontos: a subdivisão encolhe até o raio pedido
M = 1.11
YS = (0.0605, 0.0465, 0.031, 0.0155, 0.0, -0.0155, -0.031, -0.0465, -0.0605)
QUAIS = ("d0", "d1", "d3", "d2")   # na ordem do polegar para fora
YS3 = (0.0605, 0.0405, 0.0202, 0.0, -0.0202, -0.0405, -0.0605)   # mão de quatro dedos (três e o polegar): cada dedo é mais gordo
QUAIS3 = ("d0", "d1", "d2")


def curva(P, w):
    return P[0] * (1 - w) ** 2 + (P[1] * 2 - (P[0] + P[2]) / 2) * 2 * w * (1 - w) + P[2] * w ** 2


def rumo(P, w):
    m = P[1] * 2 - (P[0] + P[2]) / 2
    return ((m - P[0]) * 2 * (1 - w) + (P[2] - m) * 2 * w).normalized()


def raio(R, w):
    q = min(w * 2, 1.999)
    j, f = int(q), q - int(q)
    f = f * f * (3 - 2 * f)
    return [R[j][k] + (R[j + 1][k] - R[j][k]) * f for k in (0, 1)]


def raio_braco(o, mx):
    """Meia grossura do braço (costas-palma, lado a lado) no corte do pulso, no espaço da mão: a mão nasce com essa medida, sem degrau."""
    inv = mx.inverted()
    q = [inv @ v.co for v in o.data.vertices]
    q = [c for c in q if abs(c.z - CORTE) < 0.007 and c.xy.length < 0.09]
    if len(q) < 6:
        return None
    return tuple((max(c[k] for c in q) - min(c[k] for c in q)) / 2 for k in (0, 1))


def corta(o, mx, n, ok):
    """Tira do corpo o toco do braço que entraria na mão, para as duas peças virarem uma pele só. Só vale com o pulso nu
    (ok = materiais de pele). Devolve True se cortou, "manga" se o braço está vestido (a mão entra nela, sem costura) ou
    "punho" se o pano vai até a mão (aí ele ganha uma barra: ver punho())."""
    inv = mx.inverted()
    gi = {g.index for g in o.vertex_groups if g.name in ("ante_" + n, "mao_" + n) or (g.name[:3] in ("d0a", "d1a", "d2a", "d3a", "pol", "d0b", "d1b", "d2b", "d3b", "d0c", "d1c", "d2c", "d3c") and g.name.endswith("_" + n))}
    dele = {v.index for v in o.data.vertices if sum(g.weight for g in v.groups if g.group in gi) > 0.5 and (inv @ v.co).z < 0.11}
    faixa = [f for f in o.data.polygons if all(i in dele for i in f.vertices) and (inv @ f.center).z < 0.1]
    if not faixa:
        return False
    if any(o.data.materials[f.material_index] not in ok for f in faixa):   # de manga: só some o toco de pele que furava a mão
        pele = {i for i, m in enumerate(o.data.materials) if m in ok or m.name == "pele"}
        toco = {f.index for f in faixa if f.material_index in pele}
        manga = sum(f.material_index not in pele and (inv @ f.center).z < 0.032 for f in faixa) > 12
        corte = 0.036
        if not manga:   # a manga acaba antes do pulso: a barra é o ponto mais alto da boca, em volta (a pintura deixava ela rasgada)
            setor = [9.0] * 12
            for f in faixa:
                if f.material_index not in pele:
                    c = inv @ f.center
                    a = int((math.atan2(c.y, c.x) / math.tau + 0.5) * 12) % 12
                    setor[a] = min(setor[a], c.z)
            print("barra", n, [round(q, 3) for q in setor])
            if max(setor) < 0.093:
                manga, corte = True, max(setor) + 0.002
        bm = bmesh.new()
        bm.from_mesh(o.data)
        if manga:   # manga pintada no braço (sem punho de pano): acaba num corte reto em volta do pulso, com a mão saindo de dentro
            bm.verts.ensure_lookup_table()
            fs = [f for f in bm.faces if all(v.index in dele for v in f.verts)]
            geo = set(fs) | {v for f in fs for v in f.verts} | {e for f in fs for e in f.edges}
            bmesh.ops.bisect_plane(bm, geom=list(geo), dist=1e-5, plane_co=mx @ Vector((0, 0, corte)), plane_no=-(mx.to_3x3() @ Vector((0, 0, 1))).normalized(), clear_outer=True)
            for v in bm.verts:   # a boca da manga abre um pouco: a mão dobra no pulso sem furar o pano
                c = inv @ v.co
                if corte - 0.006 < c.z < corte + 0.064 and c.xy.length < 0.06:
                    t = min(1.0, (corte + 0.064 - c.z) / 0.04)
                    e = 1.0 + (0.24 if corte == 0.036 else 0.05) * t * t * (3 - 2 * t)
                    v.co = mx @ Vector((c.x * e, c.y * e, c.z))
        else:
            bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.index in toco], context="FACES")
        bm.to_mesh(o.data)
        bm.free()
        ALTURA_PUNHO[n] = corte - 0.036
        return "punho" if manga else "manga"
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bm.verts.ensure_lookup_table()
    fs = [f for f in bm.faces if all(v.index in dele for v in f.verts)]
    geo = set(fs)
    for f in fs:
        geo.update(f.verts)
        geo.update(f.edges)
    eixo = (mx.to_3x3() @ Vector((0, 0, 1))).normalized()
    bmesh.ops.bisect_plane(bm, geom=list(geo), dist=1e-5, plane_co=mx @ Vector((0, 0, CORTE)), plane_no=-eixo, clear_outer=True)
    bm.to_mesh(o.data)
    bm.free()
    return True


CORTE = 0.074
ALTURA_PUNHO = {}   # quanto a boca da manga fica acima do lugar de sempre
LUVA = False   # True = a mão gorda de antes (28/12), guardada para virar luva de acessório


def punho(o, mx, n):
    """Punho de pano na boca da manga pintada: um anel gordinho que segue o antebraço. Devolve o objeto (ou None se o braço acaba nu)."""
    inv = mx.inverted()
    boca = [(inv @ f.center, f.material_index) for f in o.data.polygons]
    sobe = ALTURA_PUNHO.get(n, 0.0)
    boca = [(c, i) for c, i in boca if 0.03 + sobe < c.z < 0.075 + sobe and c.xy.length < 0.07]
    print("boca da manga", n, len(boca))
    if len(boca) < 8:
        return None
    qual = max({i for _c, i in boca}, key=[i for _c, i in boca].count)
    if sobe:   # manga que acaba antes: a cor é a da beirada, e a medida também
        beira = [(c, i) for c, i in boca if c.z < 0.05 + sobe]
        boca = beira if len(beira) >= 8 else boca
        qual = max({i for _c, i in boca}, key=[i for _c, i in boca].count)
    cx, cy = (sum(c[k] for c, _i in boca) / len(boca) for k in (0, 1))
    rx, ry = ((max(c[k] for c, _i in boca) - min(c[k] for c, _i in boca)) / 2 for k in (0, 1))
    bm = bmesh.new()
    perfil = ((-0.004, 0.027), (0.0022, 0.026), (0.005, 0.031), (0.0056, 0.042), (0.0046, 0.053), (0.0008, 0.058), (-0.005, 0.057))   # (para fora, altura)
    S = 28
    voltas = [[bm.verts.new(mx @ Vector((cx + math.cos(a) * (rx + f - (0.0025 if sobe else 0)), cy + math.sin(a) * (ry + f - (0.0025 if sobe else 0)), z + sobe))) for a in [math.tau * s / S for s in range(S)]] for f, z in perfil]
    for a, b in zip(voltas, voltas[1:]):
        for s in range(S):
            bm.faces.new((a[s], a[(s + 1) % S], b[(s + 1) % S], b[s]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    eixo = mx @ Vector((cx, cy, 0.042 + sobe))
    bm.faces.ensure_lookup_table()
    f = bm.faces[S * 3]
    if f.normal.dot(f.calc_center_median() - eixo) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    me = bpy.data.meshes.new("Punho" + n)
    bm.to_mesh(me)
    bm.free()
    p = bpy.data.objects.new("Punho" + n, me)
    bpy.context.collection.objects.link(p)
    me.materials.append(o.data.materials[qual])
    p.vertex_groups.new(name="ante_" + n).add(list(range(len(me.vertices))), 1.0, "REPLACE")
    for f in me.polygons:
        f.use_smooth = True
    return p


def costura(o, mx, pele):
    """Depois de juntar as peças: liga a beirada do braço à beirada da mão."""
    inv = mx.inverted()
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bs = [e for e in bm.edges if e.is_boundary and all(-0.035 < (inv @ v.co).z < 0.115 and (inv @ v.co).xy.length < 0.09 for v in e.verts)]
    try:
        r = bmesh.ops.bridge_loops(bm, edges=bs)
    except RuntimeError as x:   # beirada quebrada em mais de duas voltas: deixa como está
        print("pulso SEM costura", len(bs), x)
        bm.free()
        return
    novas = set(r["faces"])
    for f in r["faces"]:
        f.smooth = True
        f.material_index = pele
    bmesh.ops.recalc_face_normals(bm, faces=r["faces"])
    vira = 0   # a virada das novas segue a das vizinhas: a mesma aresta tem que correr ao contrário nas duas
    for f in novas:
        for l in f.loops:
            q = l.link_loop_radial_next
            if q is not l and q.face not in novas:
                vira += 1 if q.vert is l.vert else -1
    if vira > 0:
        bmesh.ops.reverse_faces(bm, faces=r["faces"])
    print("pulso costurado", len(bs), len(r["faces"]))
    bm.to_mesh(o.data)
    bm.free()


def mao(nome, m, mx, kind, p, dedos, n, niveis=2, tampa=True, braco=None, manga=False):
    """dedos: o que blender_chibi.dedos() devolve. n = "E"/"D". Devolve o objeto com os grupos mao_/d0a_/... prontos."""
    k = 0.9 if kind == "ra" else 1.0
    tres = "d3" not in dedos
    ys, quais = (YS3, QUAIS3) if tres else (YS, QUAIS)
    nc = len(ys)          # colunas da palma; o anel tem nc * 2 + 2 pontos
    volta = nc * 2 + 2
    pega = (lambda l: [l[j] for j in (0, 1, 2, 5, 6, 7, 8)]) if tres else list
    bm = bmesh.new()
    peso = {}

    def v(co, w):
        q = bm.verts.new(co)
        peso[q] = w
        return q
    # --- palma: (z, costas, palma, meia largura, centro y)
    fatias = [(0.056, 0.0325, 0.0325, 0.0325, 0.0), (0.034, 0.0308, 0.0308, 0.0312, 0.0), (0.012, 0.0300, 0.0300, 0.0315, 0.0), (-0.004, 0.0290, 0.0310, 0.0375, 0.001),
              (-0.022, 0.0295, 0.0345, 0.0500, 0.0), (-0.046, 0.0290, 0.0315, 0.0600, -0.0005), (-0.070, 0.0255, 0.0260, 0.0625, -0.0005)]
    if not LUVA:   # mão nua: pulso oval e fino, que alarga numa curva só até os nós; em cima nasce da grossura do braço
        bx, by = braco or (0.0275, 0.0275)
        bx, by = (min(max(q * 1.03 / k, 0.0215), 0.04) for q in (bx, by))
        fatias = [(0.1 if manga else 0.056, bx, bx, by, 0.0), (0.034, bx * 0.4 + 0.0147, bx * 0.4 + 0.0147, by * 0.4 + 0.016, 0.0), (0.012, 0.0243, 0.0247, 0.0275, 0.0), (-0.006, 0.0252, 0.0275, 0.0345, 0.001),
                  (-0.024, 0.0268, 0.0318, 0.0485, 0.0), (-0.046, 0.0268, 0.0295, 0.0590, -0.0005), (-0.070, 0.0236, 0.0240, 0.0615, -0.0005)]
        if manga:   # dentro do pano o pulso é ainda mais fino: nenhuma lasca de pele fura a barra
            fatias[1] = (0.042, 0.0208, 0.0208, 0.0222, 0.0)
            fatias[2] = (0.015, 0.0236, 0.0240, 0.0262, 0.0)
    voltas = []
    for i, (z, cos_, pal, hy, yc) in enumerate(fatias):
        f = [y / 0.0605 * hy for y in ys]
        lado = (1.0, 1.0, 1.0, 0.99, 0.98, 0.97, 0.96)[i]   # do lado do mindinho a palma desce reta até o dedo, sem degrau
        f[-1] *= lado
        nos = i == len(fatias) - 1
        perfil = ((0.72, 1.0, 0.86, 1.05, 0.86, 1.0, 0.72) if nos else (0.72, 0.98, 1.07, 1.1, 1.07, 0.98, 0.72)) if tres else (0.72, 1.0, 0.88, 1.03, 0.88, 1.03, 0.88, 1.0, 0.72) if nos else (0.72, 0.96, 1.05, 1.09, 1.1, 1.09, 1.05, 0.96, 0.72)
        dz = lambda j: pega((0.0, -0.003, 0.0, -0.005, 0.0, -0.004, 0.0, -0.001, 0.002))[j] if nos else 0.0
        a = ((1.0, 0.95, 0.4, 0.08) if manga else (0.9, 0.62, 0.26, 0.06))[i] if i < 4 else 0.0   # pulso macio: a pele passa aos poucos do antebraço para a mão
        w = {"mao": 1.0 - a, "ante": a} if 0 < a < 1 else {"ante": 1.0} if a else {"mao": 1.0}
        arco = lambda j: ((0.003, 0.0, -0.002, -0.004, -0.001, 0.003, 0.007) if tres else (0.003, 0.001, -0.001, -0.003, -0.003, -0.002, 0.0, 0.004, 0.007))[j] * (0.0, 0.0, 0.0, 0.0, 0.15, 0.5, 1.0)[i]   # nós em arco: o do meio à frente, o mindinho atrás
        costas = [v(((-p * cos_ * perfil[j]) * k, (f[j] + yc) * k, z + dz(j) + arco(j)), w) for j in range(nc)]
        lo = v((0, (-hy * 1.06 * lado + yc) * k, z + (0.0, 0.0, 0.0, 0.0, 0.001, 0.004, 0.009)[i]), w)
        frente = [v(((p * pal * perfil[j] * (1.1 if j < 2 and i in (4, 5) else 1.0)) * k, (f[j] + yc) * k, z + (0.004 if nos else 0) + arco(j)), w) for j in range(nc)]
        hi = v((0, (hy * 1.06 + yc) * k, z), w)
        voltas.append((costas, lo, frente, hi))
    aro = lambda t: t[0] + [t[1]] + t[2][::-1] + [t[3]]   # 20 pontos em volta
    FURO = (3, 5)
    for i in range(len(voltas) - 1):
        a, b = aro(voltas[i]), aro(voltas[i + 1])
        for s in range(volta):
            if FURO[0] <= i < FURO[1] and s in (volta - 2, volta - 1):   # daqui sai o polegar
                continue
            t = (s + 1) % volta
            bm.faces.new((a[s], a[t], b[t], b[s]))
    if tampa:
        bm.faces.new(aro(voltas[0])[::-1])

    def cobre(base, pts, rs, onde, eixo, ossos, junta):
        """Continua o anel de 8 pontos ao longo do dedo e fecha a ponta redonda."""
        P = [Vector(q) for q in pts]
        R = [r if isinstance(r, tuple) else (r, r) for r in rs]
        cantos = ((-Q, Q), (-M, 0), (-Q, -Q), (0, -M), (Q, -Q), (M, 0), (Q, Q), (0, M)) if eixo == "y" else ((-Q, Q), (0, M), (Q, Q), (M, 0), (Q, -Q), (0, -M), (-Q, -Q), (-M, 0))
        ant = base
        comp = (P[1] - P[0]).length + (P[2] - P[1]).length
        fim = sum(R[2]) / 2
        lista = [(w, 1.0, 0.0) for w in onde] + [(1.0, 0.86, fim * 0.52), (1.0, 0.5, fim * 0.98)]
        for w, enc, passa in lista:
            c, d = curva(P, w), rumo(P, w)
            c = c + d * passa
            x = Vector((p, 0, 0))
            x = (x - d * x.dot(d)).normalized()
            y = Vector((0, 1, 0)) if eixo == "y" else Vector((0, 0, 1))
            y = y - x * y.dot(x)
            y = (y - d * y.dot(d)).normalized()
            rx, ry = raio(R, w)
            hb = max(0.0, min(1.0, (w + passa / comp - junta) / 0.3 + 0.5))
            ha = max(0.0, min(1.0, (w - onde[0]) / 0.14 + 0.72))
            hc = max(0.0, min(1.0, (w + passa / comp - 0.78) / 0.22 + 0.5)) if ossos != "pol" else 0.0   # junta da ponta
            pw = {"mao": 1 - ha, ossos + "a": ha * (1 - hb), ossos + "b": ha * hb * (1 - hc), ossos + "c": ha * hb * hc}
            nova = [v(c + x * (cx * rx * enc) + y * (cy * ry * enc), pw) for cx, cy in cantos]
            for s in range(8):
                t = (s + 1) % 8
                bm.faces.new((ant[s], ant[t], nova[t], nova[s]))
            ant = nova
        meio = v(c + d * fim * 0.16, pw)
        for s in (0, 2, 4, 6):
            bm.faces.new((ant[s - 1], ant[s], ant[(s + 1) % 8], meio))
    co, lo, fr, hi = voltas[-1]
    teias = [hi] + [v((0, ys[j] * k, -0.0745 + (0.004 if j == nc - 3 else 0.0)), {"mao": 1.0}) for j in range(2, nc - 1, 2)] + [lo]
    for q in range(len(quais)):
        j = q * 2
        dn = quais[q]
        base = [co[j], co[j + 1], co[j + 2], teias[q + 1], fr[j + 2], fr[j + 1], fr[j], teias[q]]
        for b in (co[j + 1], fr[j + 1]):   # o nó acompanha metade do dedo
            peso[b] = {"mao": 0.62, dn + "a": 0.38}
        cobre(base, dedos[dn][0], dedos[dn][1], (0.18, 0.31, 0.42, 0.5, 0.58, 0.68, 0.78, 0.88, 0.98), "y", dn, 0.5)
    a, b, c = voltas[3:6]
    base = [a[0][0], a[3], a[2][0], b[2][0], c[2][0], c[3], c[0][0], b[0][0]]
    for t in base:
        peso[t] = {"mao": 0.8, "pola": 0.2}
    bm.verts.remove(b[3])
    cobre(base, dedos["pol"][0], dedos["pol"][1], (0.34, 0.46, 0.58, 0.72, 0.86, 0.97), "z", "pol", 0.52)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.verts.ensure_lookup_table()
    bm.verts.index_update()
    pesos = [peso[q] for q in bm.verts]
    for q in bm.verts:
        q.co = mx @ q.co
    if mx.determinant() < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    me = bpy.data.meshes.new(nome)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(nome, me)
    bpy.context.collection.objects.link(o)
    me.materials.append(m)
    gr = {}
    for i, w in enumerate(pesos):
        for q, x in w.items():
            if x > 0.01:
                g = q + "_" + n
                if g not in gr:
                    gr[g] = o.vertex_groups.new(name=g)
                gr[g].add([i], x, "REPLACE")
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    md = o.modifiers.new("s", "SUBSURF")
    md.levels = niveis
    bpy.ops.object.modifier_apply(modifier="s")
    o.select_set(False)
    for f in o.data.polygons:
        f.use_smooth = True
    return o


GOMOS = ((-0.5, -0.36, 0.44), (0.0, -0.5, 0.42), (0.5, -0.36, 0.44), (0.0, 0.3, 0.56), (0.0, -0.1, 0.62))   # (x, y, raio): os três gomos de baixo e a ponta larga


def _gomos(x, y):
    """Distância até a beira da almofada grande (negativa dentro): bolas juntas com emenda macia."""
    d = 9.0
    for cx, cy, r in GOMOS:
        e = math.hypot(x - cx, y - cy) - r
        h = max(0.16 - abs(d - e), 0.0) / 0.16
        d = min(d, e) - h * h * 0.16 / 4
    return d


def _beira(an):
    a, b = 0.0, 1.6
    for _ in range(22):
        m = (a + b) / 2
        a, b = (m, b) if _gomos(math.cos(an) * m, math.sin(an) * m) < 0 else (a, m)
    return a


def almofadas(alvo, nome, m, mx, manchas, eixo, alto=0.0045):
    """Almofadinhas de pata: gomos macios assentados na pele de "alvo". manchas: [(centro, raio a, raio b, giro, forma)] no plano que olha para
    "eixo" (o lado da palma ou a sola); forma "coxim" = almofada grande de três gomos. Cada ponto herda os pesos da pele embaixo dele."""
    from mathutils.bvhtree import BVHTree
    from mathutils.kdtree import KDTree
    me = alvo.data
    inv, R3 = mx.inverted(), mx.to_3x3()
    pts = [inv @ v.co for v in me.vertices]
    t = BVHTree.FromPolygons(pts, [tuple(q.vertices) for q in me.polygons])
    kd = KDTree(len(pts))
    for i, c in enumerate(pts):
        kd.insert(c, i)
    kd.balance()
    nomes = {g.index: g.name for g in alvo.vertex_groups}
    E = Vector(eixo)
    U = Vector((0, 1, 0)) if abs(E.x) > 0.5 else Vector((1, 0, 0))
    V = Vector((0, 0, -1)) if abs(E.x) > 0.5 else Vector((0, 1, 0))   # para a ponta dos dedos
    bm = bmesh.new()
    pesos = []
    AN, SEG = (0.0, 0.2, 0.4, 0.58, 0.73, 0.85, 0.94, 1.0, 1.04), 40
    for (cu, cv), a, b, giro, forma, fundo in manchas:
        voltas = []
        for k, q in enumerate(AN):
            volta = []
            for s in range(1 if k == 0 else SEG):
                an = 2 * math.pi * s / SEG
                r = 1.0
                fofo = (1 - q ** 2.6) ** 0.5 if q < 1 else 0
                if forma == "coxim":   # pata de gato: triângulo macio, três gomos do lado do pulso e a ponta estreita para os dedos
                    r = _beira(an)
                    fofo *= 1.75 * (0.3 + 0.7 * min(1.0, -_gomos(math.cos(an) * q * r, math.sin(an) * q * r) / 0.42)) if q < 1 else 0
                x, y = math.cos(an) * a * q * r, math.sin(an) * b * q * r
                x, y = x * math.cos(giro) - y * math.sin(giro), x * math.sin(giro) + y * math.cos(giro)
                o = U * (cu + x) + V * (cv + y)
                h = t.ray_cast(o + E * fundo, -E, fundo * 1.4)
                if h[0] is None:
                    h = t.find_nearest(o + E * 0.01)
                p, n = h[0], h[1]
                n = (n if n.dot(E) > 0 else -n).lerp(E, 0.35).normalized()
                sobe = 0.0012 + alto * fofo if q < 1 else -0.0015 if q > 1 else 0.0009
                w = {}
                for _c, i, d in kd.find_n(p, 4):
                    for g in me.vertices[i].groups:
                        w[nomes[g.group]] = w.get(nomes[g.group], 0) + g.weight / (d + 1e-4)
                tot = sum(w.values()) or 1
                volta.append(bm.verts.new(mx @ (p + n * sobe)))
                pesos.append({g: x_ / tot for g, x_ in w.items() if x_ / tot > 0.01})
            voltas.append(volta)
        for A, B in zip(voltas, voltas[1:]):
            for s in range(SEG):
                n_ = (s + 1) % SEG
                bm.faces.new((A[0], B[s], B[n_]) if len(A) == 1 else (A[s], B[s], B[n_], A[n_]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.faces.ensure_lookup_table()
    ilha = SEG * (len(AN) - 1)
    fora = (R3 @ E).normalized()
    for i in range(0, len(bm.faces), ilha):   # cada gomo é aberto embaixo: a virada certa é a que olha para fora
        if bm.faces[i].normal.dot(fora) < 0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces[i:i + ilha])
    m2 = bpy.data.meshes.new(nome)
    bm.to_mesh(m2)
    bm.free()
    o = bpy.data.objects.new(nome, m2)
    bpy.context.collection.objects.link(o)
    m2.materials.append(m)
    gr = {}
    for i, w in enumerate(pesos):
        for g, x in w.items():
            if g not in gr:
                gr[g] = o.vertex_groups.new(name=g)
            gr[g].add([i], x, "REPLACE")
    for f in m2.polygons:
        f.use_smooth = True
    return o


def patinha(alvo, nome, m, mx, p, ds):
    """Palma: coxim grande no meio e uma bolinha na ponta de cada dedo."""
    l = [((0.0, 0.042), 0.04, 0.031, 0.0, "coxim", 0.09)]
    for dn in [q for q in QUAIS if q in ds] + ["pol"]:
        c, d = curva([Vector(q) for q in ds[dn][0]], 0.9), rumo([Vector(q) for q in ds[dn][0]], 0.9)
        r = ds[dn][1][2]
        r = r[1] if isinstance(r, tuple) else r
        l.append(((c.y, -c.z), r * 0.76, r * 0.98, math.atan2(-d.y, -d.z), "", 0.09))
    return almofadas(alvo, nome, m, mx, l, (p, 0, 0))
