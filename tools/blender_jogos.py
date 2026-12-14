"""Peças do Blender usadas DENTRO dos jogos de mesa (o tampo de cada jogo continua no código,
porque as cartas/peças/bolas dependem das medidas exatas dele).

Uso: "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b -P tools/blender_jogos.py
Saída em poker/assets/models:
  pe_mesa.glb   pé torneado de mesa redonda/oval (altura 1 m; o jogo estica até a altura do tampo)
  perna.glb     perna torneada de mesa quadrada/sinuca (altura 1 m)
  taco.glb      taco de sinuca: ponta na origem, cabo para trás (no Godot, +Z), 1,45 m
A cadeira estofada é a mesma do salão (cadeira.glb, de blender_modelos.py).
"""
import math
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_modelos as bm


def pe_mesa():
    bm.clear()
    bm.lathe([(0.05, 0.0), (0.5, 0.0), (0.53, 0.03), (0.46, 0.09), (0.22, 0.16), (0.15, 0.3), (0.19, 0.48),
              (0.13, 0.66), (0.17, 0.82), (0.32, 0.94), (0.36, 0.99), (0.05, 1.0)], (0, 0, 0), bm.WOOD)
    bm.torus(0.18, 0.016, (0, 0, 0.48), bm.BRASS)
    bm.torus(0.51, 0.014, (0, 0, 0.035), bm.BRASS)
    bm.torus(0.33, 0.012, (0, 0, 0.95), bm.BRASS)
    for k in range(4):   # garras de leão estilizadas no pé
        a = k * math.pi / 2 + math.pi / 4
        bm.ball(0.07, (math.cos(a) * 0.47, math.sin(a) * 0.47, 0.04), bm.BRASS, scale=(1.0, 1.0, 0.6))
    bm.export("pe_mesa")


def perna():
    bm.clear()
    bm.lathe([(0.0, 0.0), (0.38, 0.0), (0.42, 0.04), (0.3, 0.1), (0.36, 0.2), (0.24, 0.36), (0.3, 0.5),
              (0.22, 0.66), (0.34, 0.8), (0.44, 0.9), (0.44, 1.0), (0.0, 1.0)], (0, 0, 0), bm.WOOD, steps=24)
    bm.torus(0.3, 0.035, (0, 0, 0.5), bm.BRASS)
    bm.ball(0.36, (0, 0, 0.0), bm.BRASS, scale=(1, 1, 0.25))
    bm.export("perna")


def taco():
    bm.clear()
    rx = (math.pi / 2, 0, 0)
    L = 1.45
    maple = bm.mat("madeira_clara_taco", (0.86, 0.66, 0.4), 0.3, coat=0.8)
    ebony = bm.mat("madeira_escura_taco", (0.08, 0.04, 0.03), 0.25, coat=1.0)
    white = bm.mat("ferrule", (0.95, 0.94, 0.9), 0.2)
    chalk = bm.mat("giz_azul", (0.2, 0.45, 0.85), 0.9)
    rubber = bm.mat("borracha", (0.05, 0.05, 0.05), 0.8)
    # ponta (giz azul) e anel branco
    bm.cyl(0.0062, 0.012, (0, -0.006, 0), chalk, rot=rx, verts=16)
    bm.cyl(0.0064, 0.025, (0, -0.0245, 0), white, rot=rx, verts=16)
    # haste de madeira clara afinando (cone)
    bm.cyl(0.0105, 0.85, (0, -0.037 - 0.425, 0), maple, rot=rx, verts=20, r2=0.0066)
    # anel de latão na emenda
    bm.cyl(0.0115, 0.02, (0, -0.897, 0), bm.BRASS, rot=rx, verts=20)
    # cabo escuro com pontas claras decorativas (losangos)
    bm.cyl(0.0145, L - 0.92, (0, -0.907 - (L - 0.92) / 2, 0), ebony, rot=(-math.pi / 2, 0, 0), verts=24, r2=0.0115)
    for k in range(4):
        a = k * math.pi / 2
        o = bm.box((0.003, 0.16, 0.012), (math.cos(a) * 0.0118, -1.0, math.sin(a) * 0.0118), maple, bevel=0.001,
                   rot=(0, a, 0))
    for y in (-1.12, -1.3):
        bm.cyl(0.0148, 0.012, (0, y, 0), bm.BRASS, rot=rx, verts=24)
    # ponteira de borracha
    bm.ball(0.0147, (0, -L + 0.002, 0), rubber, scale=(1, 0.5, 1))
    bm.export("taco")


if __name__ == "__main__":
    pe_mesa()
    perna()
    taco()
    print("pronto")
