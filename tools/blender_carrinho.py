"""Carrinho de bar das salas de jogo e porta-copo de latão da mesa. Modelos próprios, feitos por código.
Uso: "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_carrinho.py
Prateleiras em z = 0.31 e 0.80 (0,92 x 0,42 m); a frente é -Y (vira +Z no Godot).
"""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from blender_cabecas import ball, clear, lathe, mat, ring, tube
from blender_estofados import caixa
from blender_pavio import metal
from blender_salao import exporta

TAU = math.tau


def carrinho():
    md, esc = mat("madeira", (.5, .27, .15)), mat("madeira_escura", (.3, .16, .1))
    la, pr = metal("latao", (.95, .8, .5), .25), mat("borracha", (.08, .08, .09))
    W, D = .92, .42
    for z in (.30, .79):
        caixa(md, (W, D, .022), (0, 0, z), .006, 3)
        for s in (-1, 1):   # moldura escura
            caixa(esc, (W + .02, .018, .034), (0, s * (D / 2 + .004), z), .005, 3)
            caixa(esc, (.018, D + .02, .034), (s * (W / 2 + .004), 0, z), .005, 3)
        h = z + .075   # gradinha de latão em volta
        tube(la, [(-W / 2, D / 2, h), (W / 2, D / 2, h)], .006)
        for s in (-1, 1):
            tube(la, [(s * W / 2, D / 2, h), (s * W / 2, -D / 2, h)], .006)
        for k in range(1, 8):
            x = -W / 2 + W * k / 8
            lathe(la, [(.004, 0), (.007, .008), (.004, .02), (.0065, .036), (.004, .05), (.005, .066)], (x, D / 2, z + .01), steps=12)
        for s in (-1, 1):
            for k in range(1, 4):
                lathe(la, [(.004, 0), (.007, .008), (.004, .02), (.0065, .036), (.004, .05), (.005, .066)], (s * W / 2, -D / 2 + D * k / 4, z + .01), steps=12)
    for sx in (-1, 1):   # colunas torneadas, pinhas e rodinhas
        for sy in (-1, 1):
            x, y = sx * W / 2, sy * D / 2
            lathe(la, [(0, .1), (.014, .1), (.014, .14), (.011, .15), (.011, .28), (.018, .285), (.018, .32), (.011, .33), (.011, .5), (.017, .53), (.019, .545), (.017, .56), (.011, .59), (.011, .77), (.018, .775), (.018, .81), (.011, .82), (.011, .88), (.019, .89), (.021, .9), (.012, .915), (0, .92)], (x, y, 0), steps=24)
            ball(la, (x, y, .935), (.02, .02, .022), seg=18)
            for s in (-1, 1):
                caixa(la, (.004, .03, .06), (x + s * .014, y, .075), .0015, 2)
            lathe(pr, [(0, -.009), (.034, -.009), (.043, -.005), (.043, .005), (.034, .009), (0, .009)], (x, y, .043), (0, 90, 0), steps=32)
            lathe(la, [(0, -.0105), (.02, -.0105), (.022, 0), (.02, .0105), (0, .0105)], (x, y, .043), (0, 90, 0), steps=20)
    # alça de empurrar, num dos lados
    x = W / 2
    for s in (-1, 1):
        tube(la, [(x, s * D / 2, .86), (x + .06, s * D / 2, .885), (x + .1, s * D / 2 * .96, .93)], .009)
        ball(la, (x + .1, s * D / 2 * .96, .93), (.015, .015, .015), seg=14)
    tube(esc, [(x + .1, -D / 2 * .96, .93), (x + .1, D / 2 * .96, .93)], .013)
    for s in (-1, 1):   # arabesco de latão nas laterais
        for k in range(2):
            c = [(s * W / 2, math.cos(a) * .012 * a * (1 if k else -1), .55 + math.sin(a) * .012 * a) for a in [TAU * i / 14 for i in range(3, 25)]]
            tube(la, c, .0045)
    exporta("carrinho_bar")


def porta_copo():
    """Aro de latão em volta de um fundo de feltro (z = 0 no tampo). Cabe a garrafa mais gorda."""
    la, fe = metal("latao", (.95, .8, .5), .25), mat("couro", (.2, .07, .06))
    lathe(fe, [(0, .0035), (.056, .0035), (.056, 0)], steps=40)
    lathe(la, [(.054, .0), (.054, .012), (.0565, .0155), (.0605, .0155), (.064, .012), (.068, .004), (.072, .0025), (.073, 0)], steps=48)
    for k in range(24):
        a = TAU * k / 24
        ball(la, (math.cos(a) * .0665, math.sin(a) * .0665, .0065), (.0028, .0028, .0028), seg=8)
    exporta("porta_copo")


def controle():
    """Controle remoto da televisão da sala de música: corpo curvo, borda de latão e botões coloridos (deitado, frente para -Y)."""
    co, la = mat("plastico", (.13, .12, .14)), metal("latao", (.95, .8, .5), .25)
    caixa(co, (.052, .165, .02), (0, 0, .012), .009, 5)
    caixa(la, (.0545, .1675, .004), (0, 0, .011), .0018, 2)
    caixa(mat("visor", (.05, .16, .14)), (.036, .02, .003), (0, .058, .0222), .001, 2)
    lathe(mat("liga", (.85, .12, .1)), [(0, .006), (.005, .0055), (.0068, .003), (.0068, 0)], (-.013, .036, .0215), steps=20)
    lathe(mat("rosca", (.9, .87, .8)), [(0, .004), (.013, .004), (.0145, .0025), (.0145, 0)], (0, .008, .0215), steps=32)
    lathe(co, [(0, .0055), (.0055, .0055), (.006, .003)], (0, .008, .0215), steps=20)
    cores = [(.95, .3, .25), (.98, .75, .2), (.3, .75, .4), (.3, .55, .95)]
    for l in range(3):
        for c in range(3):
            caixa(mat("tecla", (.9, .87, .8)), (.0098, .0075, .005), ((c - 1) * .0138, -.02 - l * .0125, .023), .0018, 2)
    for c in range(4):
        caixa(mat("cor_%d" % c, cores[c]), (.0082, .006, .005), ((c - 1.5) * .0112, -.062, .023), .0016, 2)
    exporta("controle_tv")


for f in (carrinho, porta_copo, controle):
    clear()
    f()
