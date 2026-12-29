"""Casco da Vó Cida, com a anatomia de um jabuti: 5 placas na coluna, 4 pares nas costelas, 12 pares na borda e a nucal em
cima, cada uma com anéis de crescimento; por baixo da borda a ponte fecha até o corpo (o casco faz parte dela, não é mochila).
Uso: blender.exe -b --factory-startup -P tools/blender_casco.py      Saída: poker/assets/models/corpo_casco.glb
Referências: Turtle shell (Wikipedia), Berkeley UCMP e Linnaeus Naturalis (nomes e contagem das placas).
"""
import math
import os
import sys
import bmesh
from mathutils import Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_cabecas as C
import blender_corpos as K
from blender_cabecas import mat, clear, link

LARG, ALT, ZC = 0.2, 0.272, 0.272     # meia largura, meia altura e centro
BORDA_Y, FUNDO = -0.088, 0.155          # onde fica a borda e quanto a cúpula sai para trás
DENTRO = 0.8                            # onde acabam as placas grandes e começam as da borda


def contorno(u, v):
    """Oval de jabuti: mais larga embaixo do meio, mais estreita no pescoço."""
    return u * LARG * (1.0 - 0.13 * v - 0.07 * v * v), ZC + v * ALT


def ponto(u, v, alto=0.0):
    r = math.hypot(u, v)
    if r > 1.0:
        u, v, r = u / r, v / r, 1.0
    x, z = contorno(u, v)
    cup = (1.0 - r ** 2.3) ** 0.56
    aba = 0.012 * max(0.0, (r - 0.86) / 0.14) ** 2        # a borda vira um pouquinho para fora
    y = BORDA_Y - FUNDO * cup
    n = Vector((x / LARG * 0.9, -0.35 - cup, (z - ZC) / ALT * 0.8)).normalized()
    return Vector((x, y, z)) + n * (alto + aba)


def fino(pts, passo=0.04):
    out = []
    for a, b in zip(pts, pts[1:] + pts[:1]):
        n = max(1, int(math.dist(a, b) / passo))
        out += [(a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n) for k in range(n)]
    return out


def redonda(pts, vezes=1):
    """Quina arredondada, sem encolher a placa."""
    for _ in range(vezes):
        pts = [tuple(pts[i][k] * 0.6 + (pts[i - 1][k] + pts[(i + 1) % len(pts)][k]) * 0.2 for k in (0, 1)) for i in range(len(pts))]
    return pts


def placa(pts, aneis, alto=0.011):
    """aneis: [(tamanho, altura, material da faixa que vem depois)]"""
    p = redonda(fino(pts))
    cx, cy = (sum(q[k] for q in p) / len(p) for k in (0, 1))
    bms = {}
    voltas = [[((q[0] - cx) * s + cx, (q[1] - cy) * s + cy, h * alto) for q in p] for s, h, _ in aneis]
    for k, (a, b) in enumerate(zip(voltas, voltas[1:])):
        bm = bms.setdefault(aneis[k][2], bmesh.new())
        va = [bm.verts.new(ponto(*q)) for q in a]
        vb = [bm.verts.new(ponto(*q)) for q in b]
        for i in range(len(p)):
            j = (i + 1) % len(p)
            bm.faces.new((va[i], va[j], vb[j], vb[i]))
    bm = bms.setdefault(aneis[-1][2], bmesh.new())
    vb = [bm.verts.new(ponto(*q)) for q in voltas[-1]]
    m = bm.verts.new(ponto(cx, cy, aneis[-1][1] * alto + 0.001))
    for i in range(len(p)):
        bm.faces.new((vb[i], vb[(i + 1) % len(p)], m))
    for nome, bm in bms.items():
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.00005)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        for f in bm.faces:      # sempre para fora
            c = f.calc_center_median()
            if f.normal.dot(c - Vector((0, BORDA_Y + 0.02, ZC))) < 0:
                f.normal_flip()
        link("p", bm, CORES[nome])


def arco(a0, a1, r, passo=6.0):
    n = max(2, int(abs(a1 - a0) / passo) + 1)
    return [(math.sin(math.radians(a0 + (a1 - a0) * k / n)) * r, math.cos(math.radians(a0 + (a1 - a0) * k / n)) * r) for k in range(n + 1)]


def casco():
    global CORES
    clear()
    CORES = {"fundo": mat("cor_casco_fundo", (0.2, 0.125, 0.07)), "escura": mat("cor_casco", (0.4, 0.25, 0.115)),
             "media": mat("cor_placa", (0.57, 0.38, 0.165)), "clara": mat("cor_placa_clara", (0.8, 0.6, 0.29)),
             "ponte": mat("cor_ponte", (0.84, 0.72, 0.43))}
    # base escura: aparece só nos sulcos; a volta de dentro (ponte) fecha até o corpo
    N = 72
    bm = bmesh.new()
    raios = [0.0, 0.2, 0.4, 0.55, 0.68, 0.78, 0.86, 0.92, 0.96, 0.985, 1.0]
    ant = [bm.verts.new(ponto(0, 0))]
    for r in raios[1:]:
        novo = [bm.verts.new(ponto(math.sin(k * math.tau / N) * r, math.cos(k * math.tau / N) * r)) for k in range(N)]
        for k in range(N):
            j = (k + 1) % N
            bm.faces.new((ant[0], novo[k], novo[j]) if len(ant) == 1 else (ant[k], novo[k], novo[j], ant[j]))
        ant = novo
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    link("p", bm, CORES["fundo"])
    bm = bmesh.new()
    ant = None
    for r, y in ((1.0, 0.0), (1.012, 0.008), (0.985, 0.02), (0.9, 0.036), (0.76, 0.05), (0.6, 0.056)):
        novo = []
        for k in range(N):
            a = k * math.tau / N
            u, v = math.sin(a) * min(r, 1.0), math.cos(a) * min(r, 1.0)
            x, z = contorno(math.sin(a) * r, math.cos(a) * r)
            lado = abs(math.sin(a)) ** 3       # do lado do corpo a ponte avança; no pescoço e no rabo não
            q = Vector((x, BORDA_Y + y * (0.55 + 0.75 * lado), z))
            novo.append(bm.verts.new(ponto(u, v) if y == 0.0 else q))
        if ant:
            for k in range(N):
                bm.faces.new((ant[k], novo[k], novo[(k + 1) % N], ant[(k + 1) % N]))
        ant = novo
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    link("p", bm, CORES["ponte"])

    cresce = [(0.985, -0.15, "escura"), (0.965, 0.62, "escura"), (0.9, 0.95, "escura"), (0.72, 1.0, "media"), (0.69, 0.82, "media"), (0.66, 1.08, "media"),
              (0.47, 1.14, "media"), (0.44, 0.96, "clara"), (0.41, 1.22, "clara"), (0.2, 1.4, "clara")]
    beira = [(0.985, -0.15, "escura"), (0.94, 0.75, "escura"), (0.72, 1.0, "media"), (0.45, 1.05, "media"), (0.38, 1.12, "clara"), (0.15, 1.18, "clara")]
    d = DENTRO
    # quinas da coluna: [largura na emenda, altura] e pontas do meio de cada placa
    emenda = [(0.185, 0.47), (0.2, 0.165), (0.2, -0.165), (0.175, -0.48)]
    ponta = [(0.3, 0.32), (0.32, 0.0), (0.29, -0.325)]
    ang = [24.0, 62.0, 96.0, 130.0, 159.0]
    esp = lambda q: [(-x, y) for x, y in reversed(q)]
    # vertebrais (coluna)
    placa(arco(-ang[0], ang[0], d) + [emenda[0], (-emenda[0][0], emenda[0][1])], cresce, 0.0125)
    for k in range(3):
        a, b, c = emenda[k], ponta[k], emenda[k + 1]
        placa([(-a[0], a[1]), a, b, c, (-c[0], c[1]), (-b[0], b[1])], cresce, 0.015)
    placa([(-emenda[3][0], emenda[3][1]), emenda[3]] + arco(ang[4], 360 - ang[4], d), cresce, 0.0125)
    # costais (costelas)
    for k in range(4):
        q = arco(ang[k], ang[k + 1], d)
        dentro = [emenda[3]] if k == 3 else [ponta[k], emenda[k]]
        if k == 3:
            dentro = [emenda[3], ponta[2]]
        elif k > 0:
            dentro = [ponta[k], emenda[k], ponta[k - 1]]
        placa(q + dentro, cresce, 0.0125)
        placa(esp(q + dentro), cresce, 0.0125)
    # borda: nucal pequena em cima e 12 de cada lado
    quad = lambda a0, a1: arco(a0, a1, 0.9995, 3) + list(reversed(arco(a0, a1, d + 0.006, 3)))
    placa(quad(-5, 5), beira, 0.009)
    for k in range(12):
        q = quad(5 + k * 175 / 12, 5 + (k + 1) * 175 / 12)
        placa(q, beira, 0.009)
        placa(esp(q), beira, 0.009)
    K.save("casco")


if __name__ == "__main__":
    casco()
