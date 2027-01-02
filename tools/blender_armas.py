"""Armas de pólvora de desenho animado: revólver e escopeta de dois canos (modelos próprios, só para o jogo).
Montadas peça por peça, como numa vista explodida: armação com janela, tambor com caneletas, vareta, cão, guarda-mato, cabo;
culatra, chapas laterais, cães em S, alavanca, canos com fita e extrator, telha com ferragem, coronha.
  "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_armas.py -- [revolver|escopeta]
Saída: poker/assets/models/revolver.glb e item_escopeta.glb. O cano aponta para +Y (no Godot, -Z). Origem = punho.
Peças que mexem (origem no eixo delas): Tambor e Cao; Canos, CaoE, CaoD, Alavanca, Cart0 e Cart1.
"""
import math
import os
import sys
import bpy
import bmesh
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from blender_cabecas import link, lathe, mat, ball, tube, ring, blob, chain, join, clear, OUT
from blender_itens import spline, cano, disco, chapa, cantos, novos

ACO, CLARO, PRETO = (0.17, 0.19, 0.24), (0.6, 0.63, 0.7), (0.04, 0.04, 0.05)
LATAO, MADEIRA, MARFIM = (0.96, 0.7, 0.24), (0.5, 0.21, 0.07), (0.95, 0.91, 0.8)


def caixa(m, size, c, bisel=0.002, seg=2, rot=(0, 0, 0)):
    """Bloco de cantos quebrados."""
    from mathutils import Euler
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1, matrix=Matrix.Diagonal((*size, 1)))
    if bisel:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(bisel, min(size) * 0.4), segments=seg, profile=0.5, affect="EDGES")
    bm.transform(Matrix.Translation(c) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4())
    o = link("p", bm, m)
    o.data.set_sharp_from_angle(angle=math.radians(50))
    alisa(o)
    return o


def perfil(m, pts, x0, x1, bisel=0.003, r=0.006):
    """Chapa recortada no plano de lado (y, z), com grossura de x0 a x1."""
    o = chapa(m, cantos(pts, r) if r else pts, x0, x1, bisel)
    o.data.transform(Matrix(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1))))
    alisa(o)
    return o


def alisa(o):
    """Normais pelo tamanho da face: chapa plana fica plana e só a quina brilha."""
    md = o.modifiers.new("n", "WEIGHTED_NORMAL")
    md.keep_sharp, md.weight = True, 100
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.modifier_apply(modifier=md.name)


def roda(m, prof, y, x, z, steps=32):
    """Peça torneada deitada ao longo de Y: prof = (raio, y)."""
    return lathe(m, [(r, -h) for r, h in prof], (x, y, z), (90, 0, 0), steps=steps)


def parafuso(m, escuro, x, y, z, r):
    s = 1 if x > 0 else -1
    disco(m, (x, y, z), (s, 0, 0), [(r * 1.05, -0.002), (r, 0.0008), (r * 0.7, 0.0016), (0, 0.0018)], 18)
    caixa(escuro, (0.0012, r * 1.5, r * 0.3), (x + 0.0013 * s, y, z), 0, 1, (35, 0, 0))


def tira(o, cortes):
    """Tira os volumes 'cortes' da peça (caneletas, câmaras)."""
    for c in cortes:
        md = o.modifiers.new("b", "BOOLEAN")
        md.operation, md.solver, md.object = "DIFFERENCE", "EXACT", c
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.modifier_apply(modifier=md.name)
        bpy.data.objects.remove(c)
    o.data.set_sharp_from_angle(angle=math.radians(32))
    alisa(o)


def solta(nome, antes, eixo):
    """Junta o que foi feito desde 'antes' numa peça que gira em volta de 'eixo'."""
    ps = novos(antes)
    join("X_" + nome, ps, eixo)
    return ps[0]


def tem():
    return list(bpy.context.scene.objects)


def anatomico(m, linhas):
    """Anéis transversais da empunhadura cartoon (altura, frente, dorso, meia largura)."""
    bm = bmesh.new()
    anterior = []
    for z, frente, dorso, largura in linhas:
        anel = []
        for i in range(24):
            a = math.tau * i / 24
            def curva(t):
                return math.copysign(abs(t) ** .69, t)
            y = (frente + dorso + (frente - dorso) * curva(math.sin(a))) / 2
            anel.append(bm.verts.new((largura * curva(math.cos(a)), y, z)))
        if anterior:
            for j in range(24):
                bm.faces.new((anterior[j-1], anterior[j], anel[j], anel[j-1]))
        else:
            bm.faces.new(anel)
        anterior = anel
    bm.faces.new(anel[::-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return link("Empunhadura", bm, m)


def revolver(arena=False):
    a, c, p, l, w = mat("aco", ACO), mat("aco_claro", CLARO), mat("preto", PRETO), mat("latao", LATAO), mat("marfim", MARFIM)
    if arena:
        a = mat("azul_noite", (0.082, 0.115, 0.165))
        c = mat("aco_azulado", (0.265, 0.345, 0.43))
        w = mat("nogueira", (0.39, 0.105, 0.045))
        l = mat("ouro_velho", (0.94, 0.56, 0.15))
    Z = 0.03
    # cano com mira de meia-lua, coroa na boca e a vareta extratora por baixo, do lado direito
    roda(a, [(0.0, 0.066), (0.0225, 0.066), (0.0215, 0.08), (0.0195, 0.2), (0.0205, 0.214), (0.0195, 0.224), (0.0125, 0.226), (0.0115, 0.2)], 0, 0, Z)
    disco(p, (0, 0.205, Z), (0, 1, 0), [(0.013, 0), (0, 0.0005)])
    perfil(l, [(0.18, Z + 0.016), (0.215, Z + 0.016), (0.212, Z + 0.033), (0.203, Z + 0.039), (0.192, Z + 0.033)], -0.0032, 0.0032, 0.001, 0.008)
    roda(c, [(0.0, 0.05), (0.0078, 0.05), (0.0078, 0.158), (0.0055, 0.165), (0.0, 0.166)], 0, 0.0125, Z - 0.021, 18)
    roda(c, [(0.0, 0.0), (0.0035, 0.0), (0.0035, 0.016), (0.0, 0.017)], 0.166, 0.0125, Z - 0.021, 12)
    ball(c, (0.0165, 0.168, Z - 0.026), (0.009, 0.0042, 0.0065))   # unha da vareta
    # armação: ponte de cima, bloco da frente, base e escudo de trás; a janela do tambor fica vazia
    perfil(c, [(-0.052, 0.058), (0.062, 0.058), (0.072, 0.05), (0.072, 0.068), (0.05, 0.0775), (-0.03, 0.079), (-0.056, 0.074)], -0.0135, 0.0135, 0.004, 0.012)
    perfil(c, [(0.041, 0.068), (0.041, -0.02), (0.06, -0.018), (0.074, 0.004), (0.074, 0.062), (0.064, 0.072)], -0.0245, 0.0245, 0.006, 0.01)
    perfil(c, [(0.062, -0.006), (0.054, -0.028), (0.03, -0.031), (-0.07, -0.031), (-0.086, -0.012), (-0.086, 0.0), (-0.04, -0.0085), (0.03, -0.0085)], -0.0165, 0.0165, 0.004, 0.006)
    roda(c, [(0.0, -0.063), (0.018, -0.061), (0.03, -0.053), (0.036, -0.04), (0.0365, -0.0305), (0.0, -0.0305)], 0, 0, Z - 0.002)
    perfil(c, [(-0.03, 0.05), (-0.03, -0.012), (-0.086, -0.022), (-0.088, 0.008), (-0.074, 0.03), (-0.056, 0.05)], -0.0156, 0.0156, 0.005, 0.01)
    # portinha de carregar (do lado direito) e os parafusos
    ball(a, (0.0265, -0.043, Z - 0.002), (0.0125, 0.0125, 0.021))
    for x in (-0.0165, 0.0165):
        parafuso(a, p, x, -0.066, -0.01, 0.0058)
        parafuso(a, p, x, -0.036, -0.0205, 0.0042)
        parafuso(a, p, x, -0.02, -0.0225, 0.0036)
        parafuso(a, p, x * 1.485, 0.058, 0.006, 0.0056)
    caixa(p, (0.004, 0.03, 0.0035), (0, -0.036, 0.0785), 0.001, 1)   # rasgo de mirar
    roda(a, [(0.0, 0.07), (0.0062, 0.07), (0.0062, 0.085), (0.0, 0.0865)], 0, 0, Z - 0.026, 16)   # ponta do pino do tambor
    # guarda-mato de fita e gatilho em gancho
    g = tube(l, spline([(0, 0.03, -0.03), (0, 0.032, -0.052), (0, 0.016, -0.074), (0, -0.016, -0.079), (0, -0.044, -0.068), (0, -0.058, -0.04)], 8), 0.0042)
    for v in g.data.vertices:
        v.co.x *= 1.9
    cano(a, spline([(0, -0.034, -0.026), (0, -0.037, -0.04), (0, -0.033, -0.053), (0, -0.025, -0.061)]), [0.0052 - 0.0001 * k for k in range(19)], 12)
    # cabo "de arado": talas de marfim, tira de metal atrás e na frente, medalha e parafuso
    if not arena:
        tala = [(-0.056, -0.029), (-0.088, -0.01), (-0.108, -0.026), (-0.124, -0.06), (-0.139, -0.096), (-0.147, -0.118), (-0.1, -0.128), (-0.09, -0.1), (-0.075, -0.066), (-0.062, -0.046)]
        perfil(w, tala, -0.0185, 0.0185, 0.0085, 0.014)
        tira_metal = spline([(0, -0.078, 0.004), (0, -0.096, -0.01), (0, -0.114, -0.034), (0, -0.131, -0.07), (0, -0.147, -0.108), (0, -0.149, -0.122), (0, -0.126, -0.128), (0, -0.099, -0.13), (0, -0.0885, -0.104), (0, -0.0735, -0.07), (0, -0.0585, -0.044)], 6)
        t = tube(l, tira_metal, 0.0042)
        for v in t.data.vertices:
            v.co.x *= 2.0
        for s in (-1, 1):
            disco(l, (0.0182 * s, -0.099, -0.047), (s, 0, 0), [(0.0085, -0.001), (0.0085, 0.0012), (0.0065, 0.002), (0.0055, 0.0012), (0, 0.0022)], 20)
            parafuso(l, p, 0.0182 * s, -0.115, -0.087, 0.0045)
    else:
        anatomico(w, [
            (-.012,-.048,-.091,.013), (-.021,-.046,-.103,.016),
            (-.039,-.05,-.11,.017), (-.055,-.058,-.114,.015),
            (-.069,-.064,-.117,.014), (-.078,-.07,-.12,.015),
            (-.084,-.074,-.123,.016), (-.093,-.079,-.127,.016),
            (-.103,-.081,-.132,.016), (-.112,-.079,-.136,.017),
            (-.119,-.077,-.14,.017), (-.123,-.078,-.142,.017),
            (-.132,-.082,-.146,.017), (-.142,-.082,-.15,.018),
            (-.151,-.078,-.154,.018), (-.158,-.073,-.156,.019),
            (-.162,-.075,-.154,.017)])
        perfil(l, [(-.076,-.158),(-.155,-.158),(-.153,-.165),(-.08,-.166)], -.015,.015,.002,.002)
        for s in (-1, 1):
            disco(l, (.016*s,-.105,-.105), (s,0,0), [(.008,-.002),(.008,.001),(.006,.002),(0,.002)], 20)
            parafuso(l,p,.017*s,-.109,-.14,.004)
        # Braço do tambor articulado no pino inferior da armação.
        antes = tem()
        caixa(c, (0.014, 0.009, 0.055), (-0.013, 0.042, 0.003), 0.003, 2, (0, 29.5, 0))
        roda(l, [(0, -0.006), (0.008, -0.006), (0.008, 0.006), (0, 0.006)], 0.042, 0, 0.026, 20)
        solta("Balancim", antes, (-0.026, 0.042, -0.020))
        roda(a, [(0, -0.009), (0.008, -0.009), (0.008, 0.009), (0, 0.009)], 0.042, -0.026, -0.020, 20)
        caixa(l, (0.006, 0.019, 0.019), (0, 0.201, 0.071))
        # Nervura do cano, faixas de latão, alça aberta e entalhes da empunhadura.
        caixa(a, (0.021, 0.134, 0.012), (0, 0.133, 0.052))
        for y in (0.084, 0.193):
            roda(l, [(0.019, -0.002), (0.022, -0.002), (0.022, 0.002), (0.019, 0.002)], y, 0, Z)
        for s in (-1, 1):
            caixa(l, (0.002, 0.102, 0.002), (s * 0.0105, 0.138, 0.054))
            caixa(a, (0.011, 0.018, 0.012), (s * 0.012, -0.037, 0.08))
            caixa(l, (0.004, 0.002, 0.003), (s * 0.011, -0.046, 0.083))
            caixa(l, (0.002, 0.084, 0.003), (s * 0.0135, 0.012, 0.07))
            # Medalhão com estrela nos dois lados da armação.
            x = s * 0.025
            disco(l, (x, 0.055, 0.034), (s, 0, 0), [(0.012, 0), (0.011, 0.0015), (0, 0.0015)], 24)
            estrela = [(0.055 + math.sin(k * math.pi / 5) * r, 0.034 + math.cos(k * math.pi / 5) * r)
                       for k in range(10) for r in [0.009 if k % 2 == 0 else 0.004]]
            perfil(a, estrela, x - 0.002, x + 0.002, 0, 0)
    # tambor: seis câmaras furadas, caneletas em gota, encaixes da trava e serrilha atrás
    antes = tem()
    t = roda(a, [(0.0, -0.0285), (0.031, -0.0285), (0.0345, -0.026), (0.0345, 0.031), (0.0325, 0.0365), (0.029, 0.0385), (0.0, 0.0385)], 0, 0, 0, 72)
    cortes = []
    for k in range(6):
        an = k * math.pi / 3
        r = an + math.pi / 6
        cortes.append(ball(a, (math.cos(r) * 0.0385, 0.034, math.sin(r) * 0.0385), (0.0095, 0.034, 0.0095), seg=20))
        cortes.append(roda(a, [(0.0, 0.028), (0.0083, 0.028), (0.0083, 0.045), (0.0, 0.045)], 0, math.cos(an) * 0.0225, math.sin(an) * 0.0225, 20))
        if arena:
            cortes.append(roda(a, [(0, -0.04), (0.0085, -0.04), (0.0085, 0.023), (0, 0.023)], 0, math.cos(an) * 0.0225, math.sin(an) * 0.0225, 20))
    tira(t, cortes)
    for k in range(6):
        an = k * math.pi / 3
        disco(l, (math.cos(an) * 0.0225, 0.0295, math.sin(an) * 0.0225), (0, 1, 0), [(0.0082, 0), (0.005, 0.003), (0, 0.0042)], 16)   # bala de cortiça lá dentro
        caixa(p, (0.0065, 0.008, 0.0022), (math.sin(an) * 0.034, -0.017, math.cos(an) * 0.034), 0.0008, 1, (0, math.degrees(an), 0))
    roda(c, [(0.0, 0.038), (0.008, 0.038), (0.008, 0.0405), (0.0, 0.0408)], 0, 0, 0, 20)
    solta("Tambor", antes, (0, 0, 0)).location = (0, 0.002, Z - 0.004)
    # cão: pescoço de cisne com a orelha serrilhada
    antes = tem()
    perfil(a, [(-0.052, 0.012), (-0.049, 0.05), (-0.054, 0.064), (-0.066, 0.07), (-0.078, 0.079), (-0.094, 0.089), (-0.102, 0.088), (-0.099, 0.08), (-0.085, 0.064), (-0.078, 0.046), (-0.079, 0.022), (-0.072, 0.008)], -0.0062, 0.0062, 0.002, 0.007)
    caixa(a, (0.019, 0.02, 0.005), (0, -0.0925, 0.0875), 0.002, 2, (-37, 0, 0))
    for k in range(4):
        caixa(c, (0.0175, 0.0014, 0.0016), (0, -0.0865 - k * 0.0042, 0.0865 + k * 0.0031), 0, 1, (-37, 0, 0))
    solta("Cao", antes, (0, -0.062, 0.008))
    if arena:
        antes = tem()
        roda(l, [(0, -0.002), (0.009, -0.002), (0.009, 0), (0.0076, 0), (0.0076, 0.031), (0, 0.031)], 0, 0, 0, 20)
        disco(p, (0, -0.002, 0), (0,-1,0), [(0.004, 0), (0, 0.0005)], 16)
        solta("Municao", antes, (0, 0, 0))
        antes = tem()
        roda(a, [(0, 0), (0.032, 0), (0.034, -0.003), (0.034, -0.014), (0.014, -0.018), (0.014, -0.04), (0, -0.04)], 0, 0, 0, 24)
        roda(l, [(0.032, -0.005), (0.035, -0.005), (0.035, -0.009), (0.032, -0.009)], 0, 0, 0, 24)
        solta("Carregador", antes, (0, 0, 0))
    salva("revolver_arena" if arena else "revolver")


def revolver_arena():
    revolver(arena=True)


def escopeta():
    a, c, p, l, w, v = mat("aco", ACO), mat("aco_claro", CLARO), mat("preto", PRETO), mat("latao", LATAO), mat("madeira", MADEIRA), mat("cartucho", (0.85, 0.12, 0.1))
    d = mat("madeira_escura", (0.3, 0.11, 0.04))
    # culatra: parede de trás abaulada e as duas mesas onde os canos deitam, com o vão no meio
    blob("culatra", c, [((0.02 * s, 0.018, 0.05), (0.0275, 0.02, 0.0285)) for s in (-1, 1)] + [((0, 0.014, 0.034), (0.034, 0.024, 0.032)), ((0, 0.01, 0.062), (0.016, 0.018, 0.018))]
         + [((0.0215 * s, 0.03, 0.049), (0.0245, 0.016, 0.0255)) for s in (-1, 1)], voxel=0.004, it=4)
    for v_ in bpy.context.scene.objects["culatra"].data.vertices:   # a parede que encosta nos canos é chata
        v_.co.y = min(v_.co.y, 0.0372)
    for s in (-1, 1):
        x = sorted((0.0075 * s, 0.0345 * s))
        perfil(c, [(-0.03, 0.02), (0.02, 0.026), (0.118, 0.018), (0.124, 0.006), (0.114, -0.012), (0.02, -0.02), (-0.04, -0.02)], x[0], x[1], 0.005, 0.01)
        for z in (0.049,):   # furo da agulha
            disco(p, (0.0215 * s, 0.0375, z), (0, 1, 0), [(0.003, 0), (0, 0.0006)], 10)
    lathe(a, [(0.0, -0.036), (0.0075, -0.036), (0.0075, 0.036), (0.0, 0.036)], (0, 0.108, 0.003), (0, 90, 0), steps=20)   # pino da dobradiça
    # chapas laterais em gota, com filete de latão e parafusos
    gota = [(0.022, 0.028), (0.022, -0.014), (-0.015, -0.02), (-0.058, -0.012), (-0.086, 0.004), (-0.09, 0.012), (-0.07, 0.026), (-0.03, 0.034)]
    for s in (-1, 1):
        for m, e, x in ((l, 1.05, 0.0335), (a, 0.94, 0.0352)):
            cy, cz = -0.03, 0.007
            x0, x1 = sorted((0.02 * s, x * s))
            perfil(m, [(cy + (y - cy) * e, cz + (z - cz) * e) for y, z in gota], x0, x1, 0.0014, 0.014)
        parafuso(c, p, 0.0352 * s, -0.056, 0.007, 0.005)
        parafuso(c, p, 0.0352 * s, 0.01, -0.004, 0.004)
        for k in range(5):   # arabesco
            an = k * 1.05
            ball(l, (0.0352 * s, -0.034 + math.cos(an) * 0.0085, 0.003 + math.sin(an) * 0.0085), (0.0009, 0.0026, 0.0026), seg=8)
    # tira de cima (a alavanca corre nela) e de baixo
    caixa(c, (0.017, 0.105, 0.008), (0, -0.048, 0.0505), 0.003, 2, (13, 0, 0))
    parafuso_z(l, p, 0, -0.088, 0.0462)
    # guarda-mato de fita e dois gatilhos em gancho
    g = tube(a, spline([(0, 0.034, -0.018), (0, 0.033, -0.042), (0, 0.012, -0.068), (0, -0.03, -0.073), (0, -0.064, -0.06), (0, -0.082, -0.032), (0, -0.104, -0.022)], 8), 0.0042)
    for k in g.data.vertices:
        k.co.x *= 1.9
    for k, y in enumerate((0.012, -0.042)):
        x = 0.006 - 0.012 * k
        cano(l, spline([(x, y - 0.004, -0.014), (x, y - 0.007, -0.031), (x, y - 0.003, -0.046), (x, y + 0.005, -0.055)]), [0.0046 - 0.0001 * i for i in range(19)], 12)
    # coronha: punho de pistola com tampa, face alta e chapa de borracha
    blob("coronha", w, chain([(0, -0.03, 0.02), (0, -0.09, 0.024), (0, -0.15, 0.015), (0, -0.2, -0.018)], [(0.029, 0.03, 0.032), (0.02, 0.032, 0.025), (0.019, 0.034, 0.026), (0.0245, 0.036, 0.04)], 7)
         + chain([(0, -0.09, 0.0), (0, -0.118, -0.035), (0, -0.136, -0.062)], [(0.018, 0.026, 0.026), (0.017, 0.024, 0.024), (0.018, 0.024, 0.018)], 6)
         + chain([(0, -0.2, -0.018), (0, -0.28, -0.032), (0, -0.345, -0.044)], [(0.0245, 0.036, 0.04), (0.0265, 0.04, 0.054), (0.027, 0.026, 0.066)], 6), voxel=0.0055, it=5)
    caixa(p, (0.031, 0.057, 0.006), (0, -0.139, -0.154), 0.002, 2)
    caixa(p, (0.054, 0.02, 0.138), (0, -0.372, -0.048), 0.009, 3)
    caixa(l, (0.055, 0.005, 0.138), (0, -0.36, -0.047), 0.002, 1)
    for s in (-1, 1):   # quadriculado do punho
        for i in range(4):
            for u in (-1, 1):
                q = [(0.018 * s + 0.0005 * s * k, -0.094 - i * 0.009 - k * 0.011, -0.004 - i * 0.009 - k * 0.011 * (1 if u > 0 else -0.25)) for k in range(3)]
                tube(d, q, 0.0011)
    # Apoio inferior integrado à coronha. Dois vales para os dedos da mão cartoon.
    anatomico(w, [(-.032,-.091,-.126,.016),(-.055,-.087,-.15,.017),
                  (-.073,-.08,-.158,.019),(-.088,-.09,-.16,.018),
                  (-.098,-.095,-.163,.017),(-.11,-.092,-.167,.017),
                  (-.116,-.089,-.169,.018),(-.126,-.101,-.172,.018),
                  (-.138,-.109,-.174,.017),(-.147,-.106,-.173,.017),
                  (-.154,-.109,-.168,.014)])
    # ---- parte que dobra: canos, monobloco, fita, extrator e telha (gira no pino)
    antes = tem()
    H = (0, 0.108, 0.003)
    Zc = 0.049
    for s in (-1, 1):
        x = 0.0215 * s
        t = roda(a, [(0.0205, 0.04), (0.0235, 0.0405), (0.024, 0.05), (0.0238, 0.105), (0.0205, 0.13), (0.0195, 0.3), (0.0195, 0.49), (0.0215, 0.5), (0.0215, 0.51), (0.0165, 0.511), (0.0155, 0.44), (0.0, 0.43)], 0, x, Zc)
        t.data.set_sharp_from_angle(angle=math.radians(40))
        roda(p, [(0.0205, 0.0402), (0.0165, 0.0415), (0.0165, 0.1), (0.0, 0.1)], 0, x, Zc, 24)
        disco(p, (x, 0.45, Zc), (0, 1, 0), [(0.0158, 0), (0, 0.0005)])
        ring(l, (x, 0.505, Zc), 0.0212, 0.0026, (90, 0, 0))
    perfil(a, [(0.042, 0.064), (0.042, 0.0765), (0.13, 0.0735), (0.5, 0.0695), (0.5, 0.06), (0.13, 0.062)], -0.0075, 0.0075, 0.002, 0.003)   # fita de cima
    for k in range(9):
        caixa(p, (0.0125, 0.0016, 0.001), (0, 0.06 + k * 0.008, 0.0763 - k * 0.0003), 0, 1)
    caixa(a, (0.012, 0.36, 0.012), (0, 0.32, 0.0335), 0.003, 1)   # fita de baixo
    ball(l, (0, 0.492, 0.0735), (0.0062,) * 3)
    caixa(c, (0.013, 0.05, 0.03), (0, 0.07, 0.014), 0.003, 2)     # dente que entra no vão
    disco(c, (0, 0.0395, 0.045), (0, -1, 0), [(0.0095, -0.002), (0.009, 0.0008), (0, 0.001)], 18)   # extrator
    blob("telha", w, chain([(0, 0.15, 0.014), (0, 0.22, 0.015), (0, 0.29, 0.02), (0, 0.325, 0.025)], [(0.0335, 0.026, 0.0265), (0.035, 0.03, 0.026), (0.031, 0.03, 0.021), (0.024, 0.02, 0.014)], 7), voxel=0.0055, it=5)
    perfil(c, [(0.119, -0.013), (0.128, 0.006), (0.124, 0.03), (0.142, 0.032), (0.146, -0.011)], -0.031, 0.031, 0.005, 0.006)   # ferragem da telha
    caixa(l, (0.014, 0.034, 0.005), (0, 0.262, -0.0095), 0.002, 2, (5, 0, 0))   # trava
    for s in (-1, 1):
        for i in range(5):
            for u in (-1, 1):
                q = [(s * (0.0342 - 0.0002 * i), 0.18 + i * 0.016 + k * 0.007, 0.012 + u * (k - 1) * 0.0085) for k in range(3)]
                tube(d, q, 0.0011)
    ring(c, (0, 0.375, 0.0205), 0.0095, 0.0018, (0, 90, 0))   # argola da correia
    solta("Canos", antes, H)
    for k, s in enumerate((-1, 1)):   # cartuchos: copo de latão com aro e corpo vermelho
        antes = tem()
        roda(l, [(0.0, 0.0385), (0.0045, 0.0385), (0.005, 0.0395), (0.0185, 0.0385), (0.0185, 0.0425), (0.0158, 0.0435), (0.0158, 0.06), (0.0, 0.06)], 0, 0.0215 * s, Zc, 24)
        roda(v, [(0.0, 0.0595), (0.0155, 0.0595), (0.0155, 0.095), (0.012, 0.0985), (0.0, 0.0975)], 0, 0.0215 * s, Zc, 24)
        solta("Cart%d" % k, antes, (0.0215 * s, 0.0385, Zc))
    # cães em S por fora, com o eixo na chapa
    for k, s in ((0, -1), (1, 1)):
        antes = tem()
        x = 0.0395 * s
        blob("cao", a, [((x, -0.03, 0.016), (0.0062, 0.0135, 0.0135))]
             + chain([(x, -0.03, 0.016), (x, -0.045, 0.03), (x, -0.042, 0.048), (x * 0.95, -0.024, 0.058), (x * 0.88, -0.013, 0.072), (x * 0.9, -0.021, 0.088), (x * 0.96, -0.036, 0.097)],
                     [(0.0062, 0.0105, 0.0105), (0.006, 0.0085, 0.0085), (0.006, 0.0085, 0.0085), (0.0062, 0.0085, 0.0085), (0.0058, 0.007, 0.007), (0.006, 0.0062, 0.006), (0.0092, 0.0085, 0.0045)], 7)
             + chain([(x * 0.93, -0.02, 0.06), (0.024 * s, 0.0, 0.0605)], [0.0082, 0.0066], 6), voxel=0.0024, it=3)
        disco(l, (0.0455 * s, -0.03, 0.016), (s, 0, 0), [(0.0055, -0.002), (0.0055, 0.0006), (0, 0.0014)], 16)
        solta("CaoE" if s < 0 else "CaoD", antes, (x, -0.03, 0.016))
    # alavanca de abrir
    antes = tem()
    disco(a, (0, -0.004, 0.071), (0, 0.15, 1), [(0.0115, -0.006), (0.0115, 0.002), (0.0095, 0.0035), (0, 0.004)], 24)
    al = cano(a, spline([(0, -0.004, 0.071), (0, -0.03, 0.0665), (0, -0.056, 0.0625), (0, -0.074, 0.0645)]), [0.0078 - 0.00018 * i for i in range(19)], 14)
    ball(a, (0, -0.077, 0.065), (0.0078, 0.0085, 0.0042))
    solta("Alavanca", antes, (0, -0.004, 0.071))
    salva("item_escopeta")


def parafuso_z(m, escuro, x, y, z):
    disco(m, (x, y, z), (0, -0.2, 1), [(0.0055, -0.002), (0.0055, 0.0008), (0, 0.0016)], 16)
    caixa(escuro, (0.0085, 0.0015, 0.001), (x, y, z + 0.0014), 0, 1, (13, 0, 35))


def salva(nome):
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH" and not o.name.startswith("X_")]
    join("Corpo", objs)
    for o in bpy.context.scene.objects:
        if o.name.startswith("X_"):
            o.name = o.name[2:]
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, nome + ".glb"), export_format="GLB", export_apply=True, export_yup=True)
    print("ok", nome, sum(len(o.data.polygons) for o in bpy.context.scene.objects if o.type == "MESH"), "faces")


if __name__ == "__main__":
    quais = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for f in (revolver, revolver_arena, escopeta):
        if not quais or f.__name__ in quais:
            clear()
            f()
