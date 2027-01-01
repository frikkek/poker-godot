"""Corpo inteiro numa malha só (tronco, braços, mãos, pernas e pés fundidos e lisos), com ossos para dobrar macio.
Uso: "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_chibi.py [-- [terno|roupa] pig,cat...]
Saída: poker/assets/models/chibi_<espécie>.glb. O toon.gd move os ossos (quadril, peito, braco_E/D, ante_E/D, mao_E/D, coxa_E/D,
canela_E/D, pe_E/D) e pinta os materiais: pele, camisa, barriga, gola, manga, braco, calca, perna, sapato, sola (cor_* = cor fixa).
Medidas do boneco em pé: metros, Z para cima, frente = +Y, origem no quadril (igual ao nó "body").
"""
import time
import math
import os
import sys
import bmesh
import bpy
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mao_desenho
import alfaiate
import blender_cabecas as C
from blender_cabecas import mat, pintar, clear
from blender_corpos import lerp_tab

GREY = (0.7, 0.7, 0.7)
CASCO, GARRA, PE = (0.2, 0.15, 0.14), (0.93, 0.88, 0.74), (1.0, 0.5, 0.12)
A = math.radians(48)   # braços abertos na pose de descanso (não grudam no tronco)
L1, L2 = 0.133, 0.146  # braço e antebraço

# espécie: [larg, frente, costas (altura → fator), ombro, membro (grossura), mão, pé, calça até (z), barra da camisa (z)]
N, Z = None, (0.0, 0.1, 0.2, 0.3, 0.36)


def tab(*v):
    return list(zip(Z, v))


FORMAS = {
    "human": [tab(1.0, 1.0, 0.94, 0.98, 1.0), tab(1.0, 1.04, 1.0, 0.98, 1.0), tab(1.05, 1.0, 0.95, 1.0, 1.0), 1.0, 1.0, "mao", "sapato"],
    "tortoise": [tab(1.1, 1.2, 1.12, 0.92, 0.9), tab(1.05, 1.22, 1.2, 0.95, 0.95), tab(1.1, 1.1, 1.0, 1.05, 1.0), 0.95, 1.0, "pata", "pata"],
    "raccoon": [tab(1.05, 1.08, 0.98, 0.95, 0.95), tab(1.0, 1.15, 1.08, 0.95, 0.95), tab(1.1, 1.0, 0.95, 1.0, 1.0), 0.98, 1.0, "pata", "pata"],
    "owl": [tab(1.1, 1.28, 1.24, 1.05, 0.95), tab(1.05, 1.3, 1.34, 1.1, 0.95), tab(1.15, 1.15, 1.05, 1.0, 1.0), 1.02, 0.95, "pena", "ave"],
    "bulldog": [tab(0.98, 1.02, 1.08, 1.28, 1.2), tab(1.0, 1.08, 1.16, 1.3, 1.1), tab(1.0, 1.0, 1.05, 1.2, 1.1), 1.2, 1.25, "pata", "sapato"],
    "cat": [tab(1.04, 1.0, 0.8, 0.86, 0.9), tab(1.0, 1.0, 0.88, 0.98, 0.95), tab(1.15, 1.08, 0.82, 0.92, 0.95), 0.92, 0.88, "pata", "pata"],
    "lion": [tab(0.95, 0.98, 1.05, 1.24, 1.15), tab(1.0, 1.0, 1.08, 1.28, 1.1), tab(1.0, 0.98, 1.02, 1.15, 1.1), 1.16, 1.18, "pata", "pata"],
    "hippo": [tab(1.24, 1.5, 1.5, 1.4, 1.15), tab(1.5, 1.85, 1.75, 1.35, 1.1), tab(1.2, 1.25, 1.2, 1.12, 1.0), 1.34, 1.42, "pata", "pata"],
    "critter": [tab(0.98, 0.96, 0.84, 0.92, 0.95), tab(1.0, 1.0, 0.92, 1.0, 0.95), tab(1.1, 1.0, 0.86, 0.95, 1.0), 0.95, 0.9, "pata", "pata"],
    "wolf": [tab(1.115, 1.08, 0.84, 0.94, 0.9), tab(0.92, 0.92, 0.89, 1.17, 0.95), tab(1.07, 0.99, 0.84, 0.8, 0.95), 0.94, 0.88, "pata", "pata"],
    "frog": [tab(1.12, 1.24, 1.12, 0.94, 0.9), tab(1.05, 1.3, 1.24, 0.98, 0.95), tab(1.1, 1.05, 0.95, 0.95, 1.0), 0.95, 0.86, "ra", "ra"],
    "pig": [tab(1.12, 1.36, 1.38, 1.14, 1.0), tab(1.1, 1.5, 1.6, 1.25, 1.0), tab(1.2, 1.18, 1.1, 1.05, 1.0), 1.14, 1.14, "casco", "casco"],
    "chicken": [tab(1.14, 1.32, 1.18, 0.94, 0.88), tab(1.05, 1.25, 1.35, 1.12, 0.95), tab(1.3, 1.35, 1.05, 0.95, 0.95), 0.95, 0.92, "pena", "ave"],
    "gator": [tab(1.0, 1.04, 1.08, 1.22, 1.15), tab(1.0, 1.12, 1.14, 1.2, 1.05), tab(1.15, 1.08, 1.05, 1.15, 1.1), 1.14, 1.16, "escama", "garra"],
    "capybara": [tab(1.14, 1.32, 1.3, 1.14, 1.05), tab(1.1, 1.38, 1.42, 1.18, 1.0), tab(1.2, 1.2, 1.12, 1.08, 1.0), 1.1, 1.14, "pata", "pata"],
    "dog": [tab(1.02, 1.04, 0.96, 1.0, 1.0), tab(1.0, 1.08, 1.02, 1.05, 1.0), tab(1.05, 1.0, 0.95, 1.0, 1.0), 1.0, 1.02, "pata", "pata"],
    "donkey": [tab(1.0, 1.02, 0.94, 0.9, 0.9), tab(1.0, 1.16, 1.12, 0.92, 0.92), tab(1.05, 1.0, 0.95, 1.0, 1.0), 0.94, 0.9, "casco", "casco"],
    "horse": [tab(1.0, 0.98, 0.94, 1.08, 1.05), tab(1.0, 1.04, 1.02, 1.08, 1.0), tab(1.1, 1.0, 0.95, 1.04, 1.0), 1.04, 1.0, "casco", "casco"],
    "sloth": [tab(1.1, 1.2, 1.1, 0.95, 0.9), tab(1.05, 1.28, 1.2, 0.92, 0.9), tab(1.1, 1.05, 1.05, 1.1, 1.05), 0.96, 1.0, "garra", "garra"],
    "sheep": [tab(1.12, 1.28, 1.24, 1.08, 1.0), tab(1.06, 1.34, 1.36, 1.12, 0.98), tab(1.15, 1.12, 1.06, 1.02, 1.0), 1.02, 0.98, "casco", "casco"],
    "chihuahua": [tab(1.0, 1.0, 0.9, 0.92, 0.95), tab(1.0, 1.02, 0.98, 1.02, 1.0), tab(1.05, 0.98, 0.9, 0.95, 1.0), 0.9, 0.86, "pata", "pata"],
    "dachshund": [tab(1.0, 1.02, 0.98, 1.0, 1.0), tab(1.0, 1.08, 1.1, 1.1, 1.02), tab(1.05, 1.02, 1.0, 1.02, 1.0), 0.92, 1.02, "pata", "pata"],
    "monkey": [tab(1.0, 1.02, 0.96, 0.98, 0.98), tab(1.0, 1.1, 1.08, 1.02, 1.0), tab(1.05, 1.02, 0.96, 1.0, 1.0), 1.0, 0.95, "pata", "pata"],
    "rabbit": [tab(1.02, 1.08, 0.94, 0.92, 0.95), tab(1.0, 1.1, 1.02, 0.98, 0.98), tab(1.2, 1.05, 0.9, 0.95, 1.0), 0.93, 0.92, "pata", "pata"],
    "squirrel": [tab(1.08, 1.12, 0.96, 0.92, 0.95), tab(1.02, 1.18, 1.1, 0.98, 0.98), tab(1.25, 1.1, 0.92, 0.95, 1.0), 0.92, 0.9, "pata", "pata"],
    "snowleopard": [tab(1.08, 1.14, 1.04, 0.98, 0.98), tab(1.04, 1.18, 1.14, 1.06, 1.0), tab(1.12, 1.06, 0.98, 1.0, 1.0), 1.0, 1.1, "pata", "pata"],
    "rat": [tab(1.04, 1.1, 0.96, 0.9, 0.92), tab(1.02, 1.2, 1.08, 0.94, 0.96), tab(1.14, 1.06, 0.98, 1.02, 1.0), 0.93, 0.9, "pata", "pata"],
    "panther": [tab(0.98, 0.98, 0.96, 1.12, 1.05), tab(1.0, 1.0, 1.0, 1.14, 1.04), tab(1.08, 1.02, 0.95, 1.06, 1.02), 1.06, 1.06, "pata", "pata"],
    "duck": [tab(1.12, 1.28, 1.2, 1.0, 0.92), tab(1.05, 1.3, 1.36, 1.12, 0.95), tab(1.3, 1.3, 1.05, 0.95, 0.95), 0.98, 0.94, "pena", "ave"],
    "apple": [tab(0.98, 1.0, 0.94, 0.94, 0.95), tab(1.0, 1.06, 1.0, 0.98, 1.0), tab(1.05, 1.0, 0.95, 1.0, 1.0), 0.95, 0.9, "mao", "sapato"],
    "toucan": [tab(1.05, 1.1, 1.02, 0.98, 0.92), tab(1.0, 1.1, 1.15, 1.12, 0.95), tab(1.15, 1.1, 0.95, 0.95, 1.0), 0.96, 0.92, "pena", "ave"],
}
# corpo de mascote: tronco em ovo, braço e perna em tubo da mesma grossura do começo ao fim, mão e pé grandes
Zs = (0.0, 0.04, 0.09, 0.14, 0.19, 0.24, 0.28, 0.32, 0.352, 0.39)
# um corpo para cada bicho: (raio do tronco em cada altura de Zs, braço, perna, comprimento do pé, largura do pé, ombro, quadril[, músculo do ombro])
# a gata está aprovada pelo usuário: NÃO mexer na linha dela
CORPO = {
    "cat": ([0.096, 0.119, 0.122, 0.104, 0.088, 0.083, 0.074, 0.06, 0.049, 0.043], 1, 1, 1, 1, 1, 1),
    "human": ([0.092, 0.104, 0.106, 0.102, 0.1, 0.101, 0.09, 0.068, 0.05, 0.044], 1, 1, 1, 1, 1, 1),
    "tortoise": ([0.09, 0.12, 0.134, 0.13, 0.112, 0.088, 0.071, 0.058, 0.049, 0.044], 0.86, 0.95, 0.92, 1.05, 0.92, 1.0),   # gota baixinha, membro fino
    "raccoon": ([0.092, 0.122, 0.134, 0.126, 0.106, 0.086, 0.072, 0.06, 0.05, 0.044], 0.95, 0.95, 1.05, 1.0, 0.96, 1.0),   # pera pequena
    "owl": ([0.07, 0.098, 0.122, 0.138, 0.142, 0.13, 0.108, 0.08, 0.058, 0.046], 0.9, 0.9, 1.0, 1.0, 1.0, 0.86),   # ovo em pé: peito estufado e base fina
    "bulldog": ([0.088, 0.09, 0.088, 0.097, 0.107, 0.116, 0.119, 0.098, 0.066, 0.05], 1.14, 0.9, 0.95, 1.0, 1.24, 0.86, 1.5),   # forte: ombro em bola por fora do peito, peito alto descendo reto até a cintura, perna fina
    "lion": ([0.092, 0.095, 0.091, 0.094, 0.102, 0.111, 0.112, 0.091, 0.063, 0.047], 1.06, 0.95, 1.05, 1.0, 1.16, 0.94, 1.28),   # peito de rei e cintura fina
    "hippo": ([0.128, 0.15, 0.159, 0.158, 0.15, 0.136, 0.118, 0.092, 0.066, 0.05], 1.2, 1.2, 0.86, 1.08, 1.06, 0.8),   # ovo só, do ombro ao quadril; a barriga cai na frente das pernas, que nascem juntas embaixo dela
    "critter": ([0.086, 0.1, 0.099, 0.09, 0.083, 0.081, 0.073, 0.059, 0.049, 0.043], 0.92, 0.9, 1.1, 0.95, 0.96, 0.95),   # comprido e magro
    "wolf": ([0.124, 0.132, 0.105, 0.068, 0.079, 0.106, 0.108, 0.078, 0.048, 0.042], 0.9, 0.94, 0.98, 0.9, 1.0, 1.0),   # ampulheta alta de cantora
    "frog": ([0.104, 0.134, 0.136, 0.116, 0.094, 0.079, 0.068, 0.057, 0.048, 0.043], 0.82, 0.88, 1.12, 1.15, 0.92, 1.12),   # sino baixo, canela fina, pezão
    "pig": ([0.098, 0.128, 0.143, 0.146, 0.138, 0.118, 0.094, 0.07, 0.053, 0.046], 0.95, 0.95, 0.9, 1.0, 1.0, 0.98),   # bola
    "chicken": ([0.108, 0.142, 0.144, 0.122, 0.1, 0.09, 0.077, 0.06, 0.049, 0.043], 0.88, 0.9, 1.0, 1.0, 0.94, 1.0),   # saia: quadril largo
    "gator": ([0.093, 0.106, 0.108, 0.108, 0.111, 0.115, 0.113, 0.091, 0.062, 0.048], 1.1, 1.08, 1.05, 1.0, 1.12, 0.95, 1.25),   # tronco reto e pesado, ombro largo
    "capybara": ([0.102, 0.122, 0.129, 0.13, 0.128, 0.12, 0.1, 0.074, 0.055, 0.046], 1.0, 1.12, 0.85, 1.08, 1.0, 1.0),   # barril
    "dog": ([0.092, 0.124, 0.138, 0.13, 0.108, 0.09, 0.077, 0.063, 0.051, 0.044], 1.0, 1.0, 1.05, 1.0, 1.0, 1.0),   # pera
    "donkey": ([0.086, 0.106, 0.118, 0.114, 0.096, 0.083, 0.074, 0.06, 0.05, 0.044], 0.85, 0.85, 1.0, 1.0, 0.95, 0.94),   # magrelo de barriguinha
    "horse": ([0.092, 0.104, 0.102, 0.096, 0.1, 0.106, 0.099, 0.077, 0.056, 0.047], 0.98, 1.0, 1.0, 1.0, 1.08, 0.98, 1.1),   # comprido, peito de corredor
    "sloth": ([0.098, 0.126, 0.13, 0.12, 0.108, 0.094, 0.077, 0.059, 0.048, 0.043], 1.1, 0.92, 0.95, 1.0, 0.88, 1.0),   # ombro caído, braço grosso
    "sheep": ([0.112, 0.138, 0.138, 0.122, 0.108, 0.097, 0.082, 0.063, 0.05, 0.044], 0.88, 0.82, 0.9, 1.0, 0.95, 0.95),   # sino de lã, perninha fina
    "chihuahua": ([0.076, 0.09, 0.092, 0.09, 0.096, 0.1, 0.09, 0.068, 0.051, 0.043], 0.78, 0.78, 0.92, 0.95, 0.95, 0.88),   # peitinho de valente, palito
    "dachshund": ([0.094, 0.106, 0.108, 0.107, 0.106, 0.104, 0.093, 0.071, 0.053, 0.045], 0.92, 1.0, 1.0, 1.05, 0.94, 0.98),   # salsicha: tudo reto
    "monkey": ([0.088, 0.108, 0.112, 0.1, 0.092, 0.092, 0.083, 0.064, 0.05, 0.044], 0.88, 0.86, 1.15, 1.05, 1.0, 0.98),
    "rabbit": ([0.092, 0.114, 0.112, 0.093, 0.082, 0.083, 0.075, 0.06, 0.049, 0.043], 0.84, 0.88, 1.22, 1.0, 0.95, 1.0),   # cinturinha e pé enorme
    "squirrel": ([0.098, 0.128, 0.13, 0.112, 0.093, 0.082, 0.071, 0.058, 0.048, 0.043], 0.84, 0.95, 1.08, 1.0, 0.92, 1.04),
    "snowleopard": ([0.098, 0.12, 0.122, 0.112, 0.11, 0.114, 0.103, 0.076, 0.055, 0.046], 1.12, 1.2, 1.1, 1.15, 1.0, 1.05),   # atleta fofa, patas grossas
    "rat": ([0.09, 0.114, 0.124, 0.12, 0.103, 0.085, 0.07, 0.057, 0.048, 0.043], 0.8, 0.82, 1.2, 0.95, 0.9, 0.98),   # ombro estreito, barriguinha de pastel, membro fino e pé comprido
    "panther": ([0.096, 0.11, 0.104, 0.093, 0.092, 0.101, 0.099, 0.08, 0.056, 0.045], 1.08, 1.12, 1.05, 1.05, 1.1, 1.0, 1.22),   # atleta: ombro largo, cintura firme, coxa forte
    "duck": ([0.112, 0.138, 0.136, 0.12, 0.114, 0.11, 0.092, 0.067, 0.051, 0.044], 0.9, 0.9, 1.05, 1.1, 0.96, 1.06),   # quadril e peito cheios
    "apple": ([0.082, 0.096, 0.1, 0.102, 0.108, 0.11, 0.097, 0.071, 0.052, 0.044], 0.88, 0.85, 1.0, 0.95, 1.0, 0.92),
    "toucan": ([0.076, 0.096, 0.108, 0.114, 0.122, 0.122, 0.104, 0.075, 0.054, 0.044], 0.88, 0.88, 1.0, 1.0, 0.98, 0.9),   # peito para a frente
}
# almofadinha das patas (casco, garra, pena, rã e tartaruga não têm; hipopótamo tem sola lisa)
ROSA, ESCURA = (0.95, 0.56, 0.6), (0.27, 0.19, 0.2)
ALMOFADA = {"cat": (0.93, 0.55, 0.72), "raccoon": ESCURA, "bulldog": (0.4, 0.27, 0.27), "lion": (0.46, 0.25, 0.18), "critter": ESCURA, "wolf": (0.26, 0.21, 0.27), "capybara": (0.3, 0.19, 0.14),
            "dog": (0.36, 0.22, 0.19), "chihuahua": (0.93, 0.6, 0.58), "dachshund": (0.3, 0.19, 0.17), "monkey": (0.93, 0.7, 0.58), "rabbit": ROSA, "squirrel": (0.9, 0.55, 0.5), "snowleopard": (0.2, 0.17, 0.21), "rat": (0.8, 0.42, 0.44), "panther": (0.5, 0.12, 0.3)}
BASE = list(zip(Zs, CORPO["dog"][0]))
TB, TP, PEZAO, PELARGO = 0.029, 0.032, 1.5, 1.24   # raio do braço, raio da perna, tamanho do pé


def frame(origin, down, front=(0, 1, 0)):
    """Matriz com -Z local apontando para "down" e +Y local para a frente."""
    d, f = Vector(down).normalized(), Vector(front)
    f = (f - d * f.dot(d)).normalized()
    x = f.cross(-d)
    return Matrix(((x.x, f.x, -d.x, origin[0]), (x.y, f.y, -d.y, origin[1]), (x.z, f.z, -d.z, origin[2]), (0, 0, 0, 1)))


MOLDE = []


def fundir(name, m, parts, voxel, it, keep, mais=None):
    """parts: [(matriz, centro, raio)] → uma superfície só."""
    if not MOLDE:   # uma bola só serve de molde (criar bola por bola na mesma malha fica cada vez mais lento)
        b = bmesh.new()
        bmesh.ops.create_uvsphere(b, u_segments=18, v_segments=10, radius=1)
        MOLDE.extend([[v.co.copy() for v in b.verts], [[v.index for v in f.verts] for f in b.faces]])
        b.free()
    vs, fs = [], []
    for mx, c, r in parts:
        r = (r,) * 3 if isinstance(r, (int, float)) else r
        q, n = mx @ Matrix.Translation(c) @ Matrix.Diagonal((*r, 1)), len(vs)
        vs += [q @ v for v in MOLDE[0]]
        fs += [[n + i for i in f] for f in MOLDE[1]]
    me = bpy.data.meshes.new(name)
    me.from_pydata(vs, [], fs)
    bm = bmesh.new()
    bm.from_mesh(me)
    bpy.data.meshes.remove(me)
    o = C.link(name, bm, m)
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    o.data.remesh_voxel_size = voxel
    bpy.ops.object.voxel_remesh()
    passos = [("SMOOTH", {"factor": 0.55, "iterations": it}), ("DECIMATE", {"ratio": keep})]
    if mais:   # onde mais(ponto) > 0, alisa bem mais
        g = o.vertex_groups.new(name="lisa")
        for v in o.data.vertices:
            k = mais(v.co)
            if k > 0:
                g.add([v.index], k, "REPLACE")
        passos.insert(1, ("SMOOTH", {"factor": 0.55, "iterations": 30, "vertex_group": "lisa"}))
    for kind, kv in passos:
        md = o.modifiers.new("m", kind)
        for k, v in kv.items():
            setattr(md, k, v)
        bpy.ops.object.modifier_apply(modifier="m")
    if mais:
        o.vertex_groups.remove(o.vertex_groups["lisa"])
    for p in o.data.polygons:
        p.use_smooth = True
    o.select_set(False)
    return o


def ch(pts, rad, n=7):
    return C.chain(pts, rad, n)


def mao(kind, p):
    """Palma no espaço do pulso (dedos em -Z, polegar em +Y, palma em X*p): [(centro, raio)]. Larga nos nós, estreita no pulso, com a almofada do polegar."""
    if kind == "casco":
        return [((0, 0, 0.0), 0.034), ((0, 0, -0.03), (0.034, 0.043, 0.04)), ((0, 0.018, -0.054), (0.0285, 0.04, 0.03)), ((0, -0.018, -0.052), (0.0285, 0.038, 0.03))]
    k = 0.88 if kind == "ra" else 1.0
    # luva de desenho: pulso fino, palma larga e fofa, do comprimento dos dedos
    out = [((0, 0, 0.012), 0.0315 * k), ((0, 0, -0.002), 0.0295 * k), ((0, 0.0, -0.024), (0.0275 * k, 0.038 * k, 0.03)), ((0, -0.001, -0.046), (0.0275 * k, 0.045 * k, 0.034))]
    out += [((0, y * k, z), (0.0225 * k, 0.0195 * k, 0.021)) for y in (-0.0295, 0.0, 0.0295) for z in (-0.05, -0.063)]   # nós dos dedos
    out += [((p * 0.009, 0.024 * k, -0.02), (0.0225 * k, 0.0225 * k, 0.03)), ((p * 0.005, 0.034 * k, -0.034), (0.019 * k, 0.018 * k, 0.022)), ((p * 0.004, -0.0225 * k, -0.026), (0.0235 * k, 0.022 * k, 0.032))]
    return out


CINCO = False   # só a maçã e o humano têm cinco dedos; o resto tem três e o polegar (29/12)


def dedos(kind, p):
    """Os dedos: {nome: (pontos, raios, junta do meio 0..1, garra)}. d0 = indicador ... d2 = mindinho, pol = polegar. p = lado da palma (+1/-1 em X).
    Quatro dedos de desenho: abertos em leque, cada um de um tamanho, afinando de leve até a ponta redonda."""
    out = {}
    if kind == "casco":   # três dedos de casco, gordos, e o polegar
        for k, y, z in ((0, 0.0375, 0.004), (1, 0.0, 0.0), (2, -0.0375, 0.008)):
            out["d%d" % k] = ([(0, y, -0.062 + z), (0, y * 1.07, -0.092 + z), (0, y * 1.15, -0.128 + z)], [(0.0235, 0.0182), (0.025, 0.0192), (0.0255, 0.0195)], 0.5, None)
        # polegar: uma unha menor, que nasce do lado e fecha contra as outras duas
        out["pol"] = ([(p * 0.008, 0.028, -0.018), (p * 0.018, 0.066, -0.04), (p * 0.026, 0.088, -0.068)], [(0.0205, 0.019), (0.0205, 0.0185), (0.0225, 0.0195)], 0.5, None)
        return out
    if kind == "unha":   # três dedos gordos e o polegar; a ponta alarga um tico, feito casquinho
        for k, y, a, l, r, e in ((0, 0.0405, 0.0445, 0.05, 0.003, 1.0), (1, 0.0, 0.0, 0.058, 0.0, 1.03), (2, -0.0405, -0.0445, 0.045, 0.006, 0.96)):
            out["d%d" % k] = ([(0, y, -0.077 + r), (0, y + (a - y) * 0.5, -0.09 + r - l * 0.45), (p * 0.004, a, -0.09 + r - l)], [(0.0172 * e, 0.0192 * e), (0.017 * e, 0.0185 * e), (0.0178 * e, 0.0195 * e)], 0.5, None)
        out["pol"] = ([(p * 0.006, 0.022, -0.013), (p * 0.014, 0.0605, -0.037), (p * 0.021, 0.0915, -0.064)], [0.0225, 0.0172, 0.0188], 0.5, None)
        return out
    # quatro dedos mais o polegar (28/12): quase paralelos, encostados e da mesma grossura; a palma é mais comprida que eles.
    # d3 = anelar. O jogo dobra o d3 pela média do médio e do mindinho.
    if kind == "pena":   # penas largas, de ponta fina
        for k, y, a, l in ((0, 0.0405, 0.062, 0.05), (1, 0.0, 0.0, 0.064), (2, -0.0405, -0.062, 0.047)):
            out["d%d" % k] = ([(0, y, -0.077), (0, y + (a - y) * 0.52, -0.088 - l * 0.45), (p * 0.002, a, -0.088 - l)], [(0.0175, 0.0195), (0.0155, 0.02), (0.0115, 0.0135)], 0.5, None)
    elif kind == "ra":   # dedos finos com ventosa
        for k, y, a, l in ((0, 0.0365, 0.06, 0.048), (1, 0.0, 0.0, 0.058), (2, -0.0365, -0.06, 0.045)):
            out["d%d" % k] = ([(0, y, -0.07), (0, y + (a - y) * 0.55, -0.08 - l * 0.45), (p * 0.002, a, -0.08 - l)], [0.0162, 0.0132, 0.0196], 0.5, None)
    elif not CINCO:   # a mão de quatro dedos aprovada: três gordos e o polegar
        for k, y, a, l, r, e in ((0, 0.0405, 0.0445, 0.05, 0.003, 1.0), (1, 0.0, 0.0, 0.058, 0.0, 1.03), (2, -0.0405, -0.0445, 0.045, 0.006, 0.96)):
            out["d%d" % k] = ([(0, y, -0.077 + r), (0, y + (a - y) * 0.5, -0.09 + r - l * 0.45), (p * 0.004, a, -0.09 + r - l)], [(0.0172 * e, 0.0192 * e), (0.017 * e, 0.0185 * e), (0.0166 * e, 0.0178 * e)], 0.5, {"garra": 0.082, "escama": 0.03}.get(kind))
        out["pol"] = ([(p * 0.006, 0.022, -0.013), (p * 0.014, 0.0605, -0.037), (p * 0.021, 0.0915, -0.064)], [0.0225, 0.0172, 0.0176], 0.5, 0.026 if kind == "escama" else None)
        return out
    else:
        g = {"garra": 0.082, "escama": 0.03}.get(kind)
        for k, y, a, l, r, e in ((0, 0.0465, 0.0505, 0.05, 0.003, 1.0), (1, 0.0155, 0.017, 0.058, 0.0, 1.03), (3, -0.0155, -0.017, 0.056, 0.001, 1.02), (2, -0.0465, -0.051, 0.044, 0.007, 0.94)):
            out["d%d" % k] = ([(0, y, -0.077 + r), (0, y + (a - y) * 0.5, -0.09 + r - l * 0.45), (p * 0.004, a, -0.09 + r - l)], [0.0152 * e, 0.0158 * e, 0.0156 * e] if mao_desenho.LUVA else [0.0146 * e, 0.0143 * e, 0.0133 * e], 0.52, g)
    r = 0.0145 if kind == "ra" else 0.0178 if mao_desenho.LUVA else 0.0164
    out["pol"] = ([(p * 0.006, 0.022, -0.013), (p * 0.014, 0.0605, -0.037), (p * 0.021, 0.0915, -0.064)], [r * 1.35, r * 0.98, 0.019 if kind == "ra" else r * (1.16 if mao_desenho.LUVA else 1.04)], 0.5, 0.026 if kind == "escama" else None)
    if kind in ("ra", "pena"):   # pontas largas: o polegar abre mais, para não encostar no indicador
        out["pol"] = ([(p * 0.007, 0.022, -0.02), (p * 0.015, 0.058, -0.04), (p * 0.02, 0.092, -0.058)],) + out["pol"][1:]
    return out


def curva(pts, w):
    P = [Vector(q) for q in pts]
    return P[0] * (1 - w) ** 2 + (P[1] * 2 - (P[0] + P[2]) / 2) * 2 * w * (1 - w) + P[2] * w ** 2


def bolas_dedo(pts, raios, n=22):
    """O dedo como bolas para fundir com a palma (pele contínua, sem emenda)."""
    R = [r if isinstance(r, tuple) else (r, r) for r in raios]
    fim = (Vector(pts[2]) - Vector(pts[1])).normalized() * sum(R[2]) * 0.05
    out = []
    for i in range(n + 1):
        w = i / n
        q = min(w * 2, 1.999)
        j, f = int(q), q - int(q)
        rx, ry = [R[j][k] + (R[j + 1][k] - R[j][k]) * f for k in (0, 1)]
        out.append((tuple(curva(pts, w) + fim * w), (rx, ry, (rx + ry) / 2)))
    return out


def tubo(m, mx, pts, raios, aneis=11, seg=12):
    """Dedo liso de ponta redonda. Devolve (objeto, posição 0..1 de cada vértice ao longo dele)."""
    P = [Vector(q) for q in pts]
    R = [r if isinstance(r, tuple) else (r, r) for r in raios]
    comp = (P[1] - P[0]).length + (P[2] - P[1]).length
    bm = bmesh.new()
    pos, voltas = [], []
    pr = sum(R[2]) / 2
    for i in range(aneis + 5):
        if i < aneis:
            t, k = (comp - pr * 0.15) * i / (aneis - 1), 1.0
        else:
            a = (i - aneis + 1) / 5 * math.pi / 2
            t, k = comp - pr * 0.15 + pr * 0.85 * math.sin(a), max(0.02, math.cos(a))
        u = t / comp
        w = min(u, 1.0)
        c = P[0] * (1 - w) ** 2 + (P[1] * 2 - (P[0] + P[2]) / 2) * 2 * w * (1 - w) + P[2] * w ** 2
        d = ((P[1] * 2 - (P[0] + P[2]) / 2 - P[0]) * 2 * (1 - w) + (P[2] - P[1] * 2 + (P[0] + P[2]) / 2) * 2 * w).normalized()
        if u > 1.0:
            c = c + d * (t - comp)
        q = min(w * 2, 1.999)
        j, f = int(q), q - int(q)
        rx, ry = R[j][0] + (R[j + 1][0] - R[j][0]) * f, R[j][1] + (R[j + 1][1] - R[j][1]) * f
        x = Vector((1, 0, 0))
        x = (x - d * x.dot(d)).normalized()
        y = d.cross(x)
        voltas.append([bm.verts.new(mx @ (c + x * math.cos(a) * rx * k + y * math.sin(a) * ry * k)) for a in [2 * math.pi * s / seg for s in range(seg)]])
        pos += [min(1.0, u)] * seg
    for a, b in zip(voltas, voltas[1:]):
        for s in range(seg):
            n = (s + 1) % seg
            bm.faces.new((a[s], a[n], b[n], b[s]))
    bm.faces.new(voltas[-1])
    bm.faces.new(voltas[0][::-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C.link("p", bm, m), pos


def pe(kind):
    """Pé no espaço do tornozelo; a sola fica em z = -0,075."""
    x = []
    if kind == "sapato":
        # sapato de cadarço: cano justo no tornozelo, contraforte, gáspea em rampa, cintura fina e biqueira redonda mais baixa que o peito do pé
        ca = (0.93, 0.87, 0.74)
        for k in range(3):   # cadarço cruzado no peito do pé
            y, z = 0.03 + k * 0.0155, 0.0045 - k * 0.0095
            x.append(("cor_cadarco", ca, ch([(-0.027, y - 0.003, z - 0.0125), (0, y, z), (0.027, y + 0.003, z - 0.0125)], [0.0048, 0.0052, 0.0048], 6)))
        for k in (-1, 1):   # laço
            x.append(("cor_cadarco", ca, ch([(0, 0.026, 0.008), (0.022 * k, 0.03, 0.019), (0.036 * k, 0.037, 0.007), (0.016 * k, 0.032, 0.005)], [0.0048, 0.0046, 0.0046, 0.0044], 6)))
        x.append(("sola", (0.5, 0.5, 0.5), [((0, -0.024, -0.069), (0.041, 0.034, 0.0095)), ((0, -0.012, -0.069), (0.039, 0.03, 0.0095))]))   # salto
        return [((0, -0.004, -0.002), (0.034, 0.032, 0.042)), ((0, -0.02, -0.043), (0.0415, 0.037, 0.033)), ((0, 0.016, -0.03), (0.0385, 0.044, 0.034)), ((0, 0.036, -0.044), (0.042, 0.054, 0.029)),
                ((0, 0.066, -0.05), (0.049, 0.05, 0.0255)), ((0, 0.092, -0.05), (0.05, 0.04, 0.0265))], x
    if kind in ("pata", "garra"):
        # tornozelo, calcanhar redondo, peito do pé em rampa, "almofada" larga na frente (entre o calcanhar e ela o pé afina: a cintura do arco)
        p = [((0, -0.003, -0.002), (0.0285, 0.0265, 0.042)), ((0, -0.017, -0.045), (0.042, 0.038, 0.034)), ((0, 0.012, -0.034), (0.037, 0.042, 0.034)), ((0, 0.03, -0.045), (0.043, 0.05, 0.029)), ((0, 0.024, -0.052), (0.05, 0.066, 0.026)), ((0, 0.054, -0.047), (0.06, 0.044, 0.031))]
        # dedos gordos em arco, os do meio na frente: quatro na pata, três nos de garra
        for k, y, rx in ((-0.053, 0.08, 0.0215), (-0.0185, 0.099, 0.0215), (0.0185, 0.099, 0.0215), (0.053, 0.08, 0.0215)) if kind == "pata" else ((-0.044, 0.09, 0.025), (0.0, 0.106, 0.026), (0.044, 0.09, 0.025)):
            p.append(((k, y, -0.0455), (rx, 0.0225, 0.029)))
            if kind == "garra":
                x.append(("cor_garra", GARRA, ch([(k, y + 0.024, -0.045), (k * 1.05, y + 0.064, -0.065)], [0.0125, 0.003], 7)))
        return p, x
    if kind == "casco":
        for k in (-0.03, 0.03):
            x.append(("cor_casco", CASCO, ch([(k * 0.85, 0.02, -0.04), (k, 0.055, -0.056)], [(0.031, 0.05, 0.022), (0.032, 0.053, 0.024)], 5)))
        return [((0, -0.002, -0.002), (0.034, 0.031, 0.046)), ((0, 0.004, -0.024), (0.045, 0.044, 0.026)), ((0, 0.02, -0.032), (0.054, 0.058, 0.024))], x
    if kind == "ave":
        q = [((0, 0, 0), 0.024), ((0, 0.01, -0.048), (0.033, 0.037, 0.026))]
        for k in (-0.064, 0.0, 0.064):
            q += ch([(0, 0.02, -0.053), (k, 0.13 - abs(k) * 0.25, -0.06)], [0.022, 0.0175], 7)
        return q + ch([(0, 0, -0.053), (0, -0.062, -0.062)], [0.021, 0.014], 5), x
    q = [((0, 0, 0), 0.044), ((0, 0.03, -0.05), (0.05, 0.065, 0.024))]   # rã
    for k in (-0.077, 0.0, 0.077):
        q += ch([(k * 0.3, 0.03, -0.056), (k, 0.15 - abs(k) * 0.3, -0.062)], [0.018, 0.0145], 7) + [((k, 0.155 - abs(k) * 0.3, -0.06), 0.022)]
    return q + [((0, 0.085, -0.066), (0.05, 0.05, 0.008))], x


def seg(p, a, b):
    d = b - a
    t = max(0.0, min(1.0, (p - a).dot(d) / d.dot(d)))
    return (p - (a + d * t)).length, (p - a).dot(d) / d.length


def enfeites(o, J, gr, larg, fat):
    """Peças do terno (botões, lenço) e da farda (dragonas, medalhas, cordão, galões, botões dourados), assentadas na roupa e presas nos ossos certos."""
    from mathutils.bvhtree import BVHTree
    from mathutils.kdtree import KDTree
    me = o.data
    t = BVHTree.FromPolygons([v.co for v in me.vertices], [tuple(q.vertices) for q in me.polygons])
    kd = KDTree(len(me.vertices))
    for v in me.vertices:
        kd.insert(v.co, v.index)
    kd.balance()
    nomes = {g.index: g.name for g in o.vertex_groups}
    pesos = [{nomes[g.group]: g.weight for g in v.groups} for v in me.vertices]

    def prende(e, dura=True):
        for g in o.vertex_groups:   # mesma ordem de grupos do corpo
            e.vertex_groups.new(name=g.name)
        vs = e.data.vertices
        meio = sum((v.co for v in vs), Vector()) / len(vs)
        for v in vs:
            for k, x in pesos[kd.find(meio if dura else v.co)[1]].items():
                e.vertex_groups[k].add([v.index], x, "REPLACE")
        return e

    def frente(x, z):
        c, n, _i, _d = t.ray_cast(Vector((x, 0.6, z)), Vector((0, -1, 0)))
        return (c, n) if c is not None else (Vector((x, 0.1, z)), Vector((0, 1, 0)))

    def disco(m, x, z, r, alto=0.006):
        c, n = frente(x, z)
        e = C.ball(m, (0, 0, 0), (r, alto, r), seg=14)
        e.data.transform(Matrix.Translation(c + n * 0.001) @ Vector((0, 1, 0)).rotation_difference(n).to_matrix().to_4x4())
        return prende(e)

    def placa(m, x, z, w, h, e_=0.004):
        c, n = frente(x, z)
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1, matrix=Matrix.Translation(c + n * e_ * 0.4) @ Vector((0, 1, 0)).rotation_difference(n).to_matrix().to_4x4() @ Matrix.Diagonal((w, e_, h, 1)))
        return prende(C.link("p", bm, m, False))
    k = lerp_tab(larg, 0.24)
    ouro, bot = mat("ouro", (1, 0.76, 0.18)), mat("botao", GREY)
    T = [disco(bot, 0, z, 0.0085) for z in (0.133, 0.098)]
    lx = -0.088 * k   # peito esquerdo de quem veste
    for _q in range(14):   # peito estreito: o lenço vem para dentro até as três pontas acharem pano virado para a frente
        if all((h := t.ray_cast(Vector((lx + a, 0.6, 0.226)), Vector((0, -1, 0))))[0] is not None and h[1].y > 0.55 for a in (-0.014, 0.0, 0.014)):
            break
        lx += 0.004
    for a in (-0.012, 0.0, 0.012):   # lenço de três pontas
        c, n = frente(lx + a, 0.226)
        T.append(prende(C.ball(mat("lenco", GREY), tuple(c + n * 0.001), (0.007, 0.004, 0.011 if a else 0.015), (0, a * 900, 0), seg=10)))
    F = [disco(ouro, sx * 0.034 * k, z, 0.0095, 0.007) for sx in (-1, 1) for z in (0.137, 0.104)]
    cor = [mat("fita_" + n, c) for n, c in (("a", (0.8, 0.12, 0.14)), ("b", (0.15, 0.35, 0.8)), ("c", (0.95, 0.85, 0.3)), ("d", (0.15, 0.55, 0.3)), ("e", (0.95, 0.95, 0.95)))]
    for li in range(2):   # barretas coloridas
        for co in range(3):
            F.append(placa(cor[(li * 2 + co) % 5], lx + (co - 1) * 0.019, 0.24 - li * 0.0125, 0.0175, 0.0105, 0.006))
    for q in range(2):   # duas medalhas penduradas
        x = lx + (q - 0.5) * 0.027
        F += [placa(cor[q * 2], x, 0.207, 0.012, 0.02, 0.005), disco(ouro, x, 0.189, 0.0115, 0.006)]
    for s, n in ((-1, "E"), (1, "D")):
        om, co, _r = J["braco_" + n]
        # dragona: placa que acompanha o ombro, com franja na ponta
        bm = bmesh.new()
        fil = []
        for i in range(8):
            x = abs(om.x) * (0.5 + 0.68 * i / 7)
            w = 0.022 + (0.012 if i >= 5 else 0) + 0.002 * i / 7
            fil.append([])
            for y in (-w, -w * 0.5, 0, w * 0.5, w):
                c, nn, _i, _d = t.ray_cast(Vector((x * s, y - 0.004, 0.6)), Vector((0, 0, -1)))
                c = c if c is not None else Vector((x * s, y, om.z + 0.05))
                fil[-1].append((c, nn if nn is not None else Vector((0, 0, 1))))
        cima = [[bm.verts.new(c + nn * 0.0085) for c, nn in f] for f in fil]
        baixo = [[bm.verts.new(c - nn * 0.002) for c, nn in f] for f in fil]
        for a in range(7):
            for b in range(4):
                bm.faces.new((cima[a][b], cima[a + 1][b], cima[a + 1][b + 1], cima[a][b + 1]))
            for b in (0, 4):
                bm.faces.new((cima[a][b], cima[a + 1][b], baixo[a + 1][b], baixo[a][b]))
        for a in (0, 7):
            for b in range(4):
                bm.faces.new((cima[a][b], cima[a][b + 1], baixo[a][b + 1], baixo[a][b]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        F.append(prende(C.link("dr", bm, ouro), False))
        for q in range(7):
            y = (q - 3) * 0.0112 - 0.004
            c, nn, _i, _d = t.ray_cast(Vector((abs(om.x) * 1.2 * s, y, 0.6)), Vector((0, 0, -1)))
            if c is not None:
                F.append(prende(C.tube(ouro, [tuple(c + nn * 0.006), tuple(c + Vector((0.013 * s, 0, -0.008)) + nn * 0.004), tuple(c + Vector((0.019 * s, 0, -0.026)))], 0.0042)))
        # galões da manga
        a, b, _r = J["ante_" + n]
        d = (b - a).normalized()
        u = d.orthogonal().normalized()
        w = d.cross(u)
        for dist in (0.03, 0.044):
            ctr = b - d * dist
            pts = []
            for q in range(17):
                g = u * math.cos(q * math.pi / 8) + w * math.sin(q * math.pi / 8)
                c, nn, _i, dd = t.ray_cast(ctr, g, 0.12)
                pts.append(tuple(c + g * 0.0015 if c is not None else ctr + g * 0.045 * fat))
            F.append(prende(C.tube(ouro, pts, 0.0036), False))
    # cordão do ombro direito até o peito
    for cai in (0.0, 0.022):
        pts = []
        for q in range(11):
            f = q / 10
            x = (0.128 - 0.07 * f) * k
            z = 0.3 - 0.055 * f - (0.05 + cai) * math.sin(math.pi * f)
            c, nn = frente(x, z)
            pts.append(tuple(c + nn * 0.004))
        F.append(prende(C.tube(ouro, pts, 0.0038), False))
    return T, F


def alisa_pesos(o, pesos, onde, vezes=14):
    """Espalha os pesos entre vizinhos onde "onde" > 0 (em volta do ombro): a pele dobra em curva, sem degrau."""
    viz = [[] for _ in pesos]
    for e in o.data.edges:
        a, b = e.vertices
        viz[a].append(b)
        viz[b].append(a)
    k = [onde(v.co) for v in o.data.vertices]
    lista = [i for i, x in enumerate(k) if x > 0 and viz[i]]
    for _ in range(vezes):
        novo = {}
        for i in lista:
            m = {}
            for j in viz[i]:
                for q, x in pesos[j].items():
                    m[q] = m.get(q, 0.0) + x / len(viz[i])
            t = sum(m.values()) or 1.0
            s = sum(pesos[i].values()) or 1.0
            f = 0.6 * k[i]
            novo[i] = {q: pesos[i].get(q, 0.0) / s * (1 - f) + m.get(q, 0.0) / t * f for q in set(m) | set(pesos[i])}
        for i, w in novo.items():
            pesos[i] = w


alisa_normais = C.alisa_normais


def volume_felina(x,y,z):
    def suave(t):
        t = min(1.0,max(0.0,t))
        return t*t*(3-2*t)
    if y<=0 or not .195<z<.333 or abs(x)>=.097:
        return 0.0
    borda = suave(y/.052)*suave((.097-abs(x))/.039)
    altura = suave((z-.195)/.048)*suave((.333-z)/.084)
    arco = sum(math.exp(-((x-lado*.035)/.036)**2) for lado in (-1,1))
    centro = math.exp(-((x/.016)**2+((z-.248)/.031)**2))
    return borda*altura*(.005+.029*arco-.005*centro)


def corpo(nome, traje=False, roupa=False):
    """traje: o mesmo corpo já vestido de terno (terno_<nome>.glb), com os enfeites da farda de general numa peça à parte.
    roupa: o traje padrão do bicho (roupa_<nome>.glb), desenhado em alfaiate.py."""
    clear()
    global BASE, TB, TP, PEZAO, PELARGO
    raios, kb, kp, ppc, ppl, kom, kq, musc = (tuple(CORPO[nome]) + (1.0,))[:8]
    BASE = list(zip(Zs, raios))
    TB, TP, PEZAO, PELARGO = 0.029 * kb, 0.032 * kp, 1.5 * ppc, 1.24 * ppl
    larg, frente, tras, omb, fat, mk, pk = FORMAS[nome]
    global CINCO
    CINCO = nome in ("apple", "human")
    omb *= kom
    esc = alfaiate.ESC = max(0.74, min(1.06, lerp_tab(BASE, 0.3) / 0.081))
    ave = pk == "ave"
    fm = fat ** 0.7   # o forte engrossa menos: continua tubo
    I = Matrix.Identity(4)
    parts = []
    for k in range(49):   # tronco: fatias de bolas do quadril ao pescoço
        z = 0.39 * k / 48
        r = lerp_tab(BASE, z)
        f, b = 0.86 * r * lerp_tab(frente, z), 0.86 * r * lerp_tab(tras, z)
        parts.append((I, (0, (f - b) / 2, z), (r * lerp_tab(larg, z), (f + b) / 2, 0.04 if z < 0.33 else 0.025)))
    J, extras, maos, finas = {}, [], [], []
    solas = []
    hipx = 0.085 * (1 + (omb / kom - 1) * 0.75) * kq
    for s, n in ((-1, "E"), (1, "D")):
        om = Vector((0.125 * omb * s, 0, 0.301))
        d = Vector((math.sin(A) * s, 0, -math.cos(A)))
        co, pu = om + d * L1, om + d * (L1 + L2)
        q, kn, to = Vector((hipx * s, 0, 0.056)), Vector((hipx * s + 0.005 * s, 0, -0.104)), Vector((hipx * s + 0.005 * s, 0, -0.264))
        J.update({"braco_" + n: (om, co, TB * fm), "ante_" + n: (co, pu, TB * fm), "mao_" + n: (pu, pu + d * 0.09, 0.036), "coxa_" + n: (q, kn, TP * fm),
                  "canela_" + n: (kn, to, (0.022 if ave else TP * fm)), "pe_" + n: (to, to + Vector((0, 0.05, -0.04)), 0.045)})
        # ombro escorrido do pescoço, braço afinando até o pulso
        md = min(1, kb * 1.05) * musc   # músculo do ombro: bola por fora do peito, afinando até o cotovelo; o antebraço volta a engrossar
        if nome == "wolf":
            # Curvas do corpete e ombro redondo. Mantém o pivô do braço no lugar.
            perfil = [Vector((0.032*s, 0, 0.318)), om, om+d*0.046, om.lerp(co, 0.63), co, co.lerp(pu, 0.32), co.lerp(pu, 0.73), pu]
            parts += [(I, tuple(c), r) for c,r in ch([tuple(v) for v in perfil], [0.041, 0.044, 0.038, 0.031, 0.022, 0.029, 0.024, 0.022], 9)]
        else:
            parts += [(I, tuple(c), r) for c, r in ch([(0.03 * s, 0, 0.318), tuple(om + Vector((-0.012 * s, 0, 0.004 - 0.01 * (musc - 1)))), tuple(om + d * 0.07), tuple(co), tuple(co + d * 0.05), tuple(pu)],
                                                  [0.05 * fm, 0.04 * fm * md, 0.036 * fm * (1 + (md - 1) * 0.6), TB * fm, TB * fm * (1.04 + (musc - 1) * 0.3), max(TB * 0.93, 0.0255) * fm], 8)]
        mx = frame(pu, d) @ Matrix.Diagonal((1.06 * fat ** 0.5, 1.06 * fat ** 0.5, 1.06 * fat ** 0.35, 1))
        palma = mao(mk, -s)
        for dn, dd in dedos(mk, -s).items():
            maos.append((dn, n, mx, *dd))
        if mk == "casco":
            parts += [(mx, c, r) for c, r in palma]
        else:   # mão fina à parte: malha mais fechada, para os dedos não grudarem
            finas.append((n, mx, palma, []))   # a mão é outra malha, limpa: mao_desenho.py
        cx = fat ** 0.7
        if ave:
            parts += [(I, tuple(c), r) for c, r in ch([tuple(q), tuple(q.lerp(kn, 0.7)), tuple(kn + Vector((0, 0, -0.01))), tuple(kn + Vector((0, 0, -0.045))), tuple(to)], [0.056 * cx, 0.05 * cx, 0.04 * cx, 0.021, 0.02], 8)]
        elif nome == "wolf":
            # Transição suave do quadril para a coxa, joelho arredondado e panturrilha arredondada. Ossos originais.
            centros = [q, q.lerp(kn, 0.30) + Vector((0.008*s, -0.008, 0)), q.lerp(kn, 0.55) + Vector((0.006*s, -0.002, 0)), q.lerp(kn, 0.81) + Vector((0.001*s, 0.005, 0)), kn, kn.lerp(to, 0.32) + Vector((0.004*s, -0.009, 0)), kn.lerp(to, 0.60) + Vector((0.002*s, -0.005, 0)), kn.lerp(to, 0.84), to + Vector((0, 0, 0.01))]
            raios_perna = [TP * fm * v for v in (2.26, 2.45, 2.28, 1.88, 1.44, 1.57, 1.42, 1.12, 0.98)]
            parts += [(I, tuple(c), r) for c, r in ch([tuple(v) for v in centros], raios_perna, 9)]
        else:
            parts += [(I, tuple(c), r) for c, r in ch([tuple(q), tuple(kn), tuple(to + Vector((0, 0, 0.01)))], [TP * 1.12 * fm, TP * fm, TP * 0.98 * fm], 9)]
        g, gl = PEZAO * fat ** 0.3, PELARGO * fat ** 0.3
        pp, pxt = pe(pk)
        for ang in [0.12 + 0.03 * q for q in range(14)]:   # pé largo: abre a ponta para fora até sobrar vão no meio (senão uma pele liga os dois)
            giro = Matrix.Translation(to) @ Matrix.Rotation(-ang * s, 4, "Z")
            mf = giro @ Matrix.Diagonal((gl, g, 1, 1))
            falta = 0.013 - min((mf @ Vector(c)).x * s - (r[0] if isinstance(r, tuple) else r) * gl for c, r in pp)
            if falta <= 0:
                break
        else:   # ainda encosta: o pé estreita
            gl *= max(0.7, 1 - falta / max(0.02, to.x * s))
            mf = giro @ Matrix.Diagonal((gl, g, 1, 1))
        if s > 0:
            print("pe", nome, "angulo %.2f" % ang, "falta %.3f" % falta)
        parts += [(mf, c, r) for c, r in pp]
        solas.append((n, mf))
        extras += [("pe_" + n, m, cor, mf, ps) for m, cor, ps in pxt]
    # corpo e mãos numa malha só: fechada o bastante para os dedos não grudarem; o corpo alisa mais que os dedos
    invs = [mx.inverted() for _n, mx, _p, _b in finas]

    def alisa(p):
        q = min((i @ p for i in invs), key=lambda q: q.length, default=None)
        return 1.0 if q is None or math.hypot(q.x, q.y) > 0.1 else max(0.0, min(1.0, (q.z + 0.03) / 0.03))
    o = fundir("Corpo", mat("pele", GREY), parts + [b for f in finas for b in f[3]], 0.0031, 5, 0.13 if roupa else 0.095, alisa)
    for p in o.data.polygons:
        p.use_smooth = True
    chao = -0.264 - 0.075
    for v in o.data.vertices:
        v.co.z = max(v.co.z, chao)

    if nome == "wolf":
        # Relevo contínuo sobre a mesma superfície, com a parte alta em declive suave.
        for v in o.data.vertices:
            x, y, z = v.co
            if y <= 0 or z <= 0.16 or z >= 0.35 or abs(x) >= 0.113:
                continue
            def transicao_lola(t):
                t = min(1.0, max(0.0, t))
                return t*t*(3.0 - 2.0*t)
            faixa = transicao_lola(y/0.059) * transicao_lola((0.113-abs(x))/0.044)
            altura = transicao_lola((z-0.165)/0.071) * transicao_lola((0.349-z)/0.101)
            arco = sum(math.exp(-((x-lado*0.045)/0.046)**2) for lado in (-1, 1))
            centro = math.exp(-((x/0.019)**2 + ((z-0.244)/0.035)**2))
            v.co.y += faixa * altura * (0.007 + 0.034*arco - 0.006*centro)
        o.data.update()

    def dtorso(p):
        z = max(0.0, min(0.39, p.z))
        r = lerp_tab(BASE, z)
        return math.hypot(p.x / lerp_tab(larg, z), p.y / (0.86 * lerp_tab(frente if p.y > 0 else tras, z)), max(0, p.z - 0.39, -p.z)) - r

    def dbraco(p):
        n = "E" if p.x < 0 else "D"
        a, b, r = J["braco_" + n]
        c = J["ante_" + n][1]
        return seg(p, a, c)[0] - TB * 1.1 * fm

    def desce(p):   # quanto desceu no braço, a partir do ombro
        a, b, r = J["braco_" + ("E" if p.x < 0 else "D")]
        return (p - a).dot((b - a).normalized())
    # --- pintura (contornos lisos)
    bar = 0.128 if nome == "hippo" else 0.082
    fimcalca = -0.085 if ave else (-0.213 if pk != "sapato" else -0.222)   # acima da dobra do tornozelo: senão a calça fica pintada no peito do pé
    decote = lambda p: max(0.352 - p.z, math.hypot(p.x, p.y) - 0.078 * esc)   # a camisa fecha em volta do pescoço, não por altura
    naobraco = lambda p: dbraco(p) - dtorso(p) + 0.012
    P = {"calca": lambda p: min(0.086 - p.z, p.z + 0.02) if abs(p.x) < 0.3 else -1,
         "perna": lambda p: min(-0.02 - p.z, p.z - fimcalca),
         "camisa": lambda p: min(p.z - bar - 0.006 * math.sin(p.x * 14), decote(p), max(naobraco(p), 0.03 - desce(p) if p.z > 0.2 else -1)),
         "manga": lambda p: min(0.098 - desce(p), dtorso(p) - dbraco(p) - 0.0119, desce(p) + 0.05) if p.z > 0.1 else -1,
         "braco": lambda p: min(desce(p) - 0.098, L1 + L2 + 0.004 - desce(p), dtorso(p) - dbraco(p)) if p.z > -0.1 else -1}
    lp = lerp_tab(larg, 0.24) * lerp_tab(BASE, 0.26) / 0.102   # golas, lapelas e botões seguem a largura do peito
    if traje:   # paletó comprido aberto embaixo, manga até o pulso com punho, V da camisa, lapela e gravata
        bz, vz = 0.05, 0.15   # barra do paletó e ponta do V
        fim = L1 + L2 - 0.022   # antes da base do polegar
        ab = lambda z: 0.062 * lp * max(0.0, min(1.0, (z - vz) / 0.17)) ** 0.85   # meia abertura do V
        lap = lambda z: (0.036 * lp * math.sin(math.pi * max(0.0, min(1.0, (z - vz + 0.004) / 0.215)) ** 1.25)) * (0.62 if 0.278 < z < 0.29 else 1)
        gr = lambda z: 0.0165 if z > 0.316 else (0.0115 + (0.316 - z) * 0.075)
        fr = lambda p: p.y > 0.0 and dtorso(p) < 0.03
        V = lambda p: ab(p.z) - abs(p.x) if fr(p) and p.z > vz else -1
        P["camisa"] = lambda p: min(p.z - bz - (max(0.0, 0.036 - abs(p.x)) * 1.1 if p.y > 0 else 0), decote(p), max(naobraco(p), 0.03 - desce(p) if p.z > 0.2 else -1)) if abs(p.x) < 0.34 else -1
        P["manga"] = lambda p: min(fim - 0.012 - desce(p), dtorso(p) - dbraco(p) - 0.0119, desce(p) + 0.05) if p.z > -0.12 else -1
        P["braco"] = lambda p: min(desce(p) - fim + 0.012, fim - desce(p), dtorso(p) - dbraco(p)) if p.z > -0.14 else -1
        P["lapela"] = lambda p: min(abs(p.x) - ab(p.z), ab(p.z) + lap(p.z) - abs(p.x)) if fr(p) and p.z > vz else -1
        P["social"] = V
        P["gravata"] = lambda p: min(V(p), gr(p.z) - abs(p.x), 0.345 - p.z)
    veste = None
    if roupa:
        P = {}
        veste = alfaiate.Corte(lp, dtorso, dbraco, desce, decote)
        veste.fimcalca = fimcalca
        alfaiate.ROUPAS[nome](veste)
        for m, f, _g in veste.tintas:
            pintar(o, m, f)
    for m, f in P.items():
        pintar(o, mat(m, GREY), f)
    if not roupa:
        pintar(o, mat("gola", GREY), lambda p: 0.007 - abs(decote(p)) if p.z > 0.325 else -1)
    if not traje and not roupa:
        pintar(o, mat("barriga", GREY), lambda p: 1 - math.hypot(p.x / (0.092 * lerp_tab(larg, 0.18)), (p.z - 0.195) / 0.108) if p.y > 0.02 and dtorso(p) < 0.02 and p.z > bar + 0.004 else -1)
    if pk == "sapato":
        pintar(o, mat("sapato", GREY), lambda p: fimcalca - p.z)
        pintar(o, mat("sola", GREY), lambda p: chao + 0.016 - p.z)
    if ave:
        pintar(o, mat("cor_pe", PE), lambda p: fimcalca - p.z)
    pinta_mao = []
    if nome == "frog":   # mãos e pés laranja, como luvas da natureza
        pintar(o, mat("cor_ra", (1.0, 0.45, 0.1)), lambda p: max(-0.236 - p.z, min(desce(p) - (L1 + L2 - 0.012), dtorso(p) - dbraco(p)) if p.z > -0.16 and abs(p.x) > 0.2 else -1))
    if nome == "snowleopard":   # pintas nas patas (as almofadas são as de todos: patinha)
        escura = mat("cor_pinta", (0.13, 0.12, 0.14))
        def pintas(p):
            m = -1.0
            if p.z < fimcalca + 0.01:   # peito do pé, visto de cima
                q = p - J["pe_" + ("E" if p.x < 0 else "D")][0]
                if p.z > chao + 0.022:
                    m = max(1 - math.hypot((q.x - x) / 0.0088, (q.y - y) / 0.0115) for x, y in ((0, 0.075), (0.026, 0.062), (-0.026, 0.062), (0.012, 0.045), (-0.03, 0.036), (0.036, 0.03)))
                return m
            for n_, mx, _p, _b in finas:   # costas da mão
                q = mx.inverted() @ p
                l = -1 if n_ == "D" else 1
                if q.x * l > -0.004 or abs(q.y) > 0.07 or q.z < -0.13 or q.z > 0.02:
                    continue
                m = max([m] + [1 - math.hypot((q.y - y) / 0.0068, (q.z - z) / 0.0085) for y, z in ((0.0, -0.008), (0.02, -0.018), (-0.02, -0.02), (0.006, -0.034), (-0.031, -0.044), (0.031, -0.047), (0.0, -0.062))])
            return m
        pintar(o, escura, pintas)
        pinta_mao.append((escura, pintas))
    # --- tecido com espessura: camisa, manga, calça e gola saltam um pouco da pele
    grosso = {"camisa": 0.0065, "barriga": 0.0065, "manga": 0.0065, "calca": 0.003, "perna": 0.005, "gola": 0.0095, "sapato": 0.004, "sola": 0.0085}
    if traje:
        grosso.update({"camisa": 0.009, "manga": 0.009, "braco": 0.0045, "lapela": 0.0135, "social": 0.003, "gravata": 0.0085, "gola": 0.0075, "calca": 0.003})
    if roupa:
        grosso = {m.name: g for m, _f, g in veste.tintas}
    # bainha: uma segunda linha paralela à borda de cada pano. O pano sobe inteiro entre as duas, e a beirada sai parelha
    larga, chapada = set(), set()
    for k, f in ([(m.name, f) for m, f, g in veste.tintas if g > 0.002] if roupa else [(k, P[k]) for k in P if grosso.get(k, 0) > 0.002]):
        if max(f(v.co) for v in o.data.vertices) > 0.0065:
            larga.add(k)
            pintar(o, None, lambda p, f=f: f(p) - 0.0038)
        else:
            chapada.add(k)   # listra fina não tem relevo: é pintada no pano
    chapada -= larga
    names = [m.name for m in o.data.materials]
    bm = bmesh.new()
    bm.from_mesh(o.data)
    # migalhas de outra cor perdidas no meio do pano viram da cor em volta (furavam o contorno em pontinhos pretos)
    vistos = set()
    for f0 in bm.faces:
        if f0 in vistos:
            continue
        ilha, fila, fora = [], [f0], {}
        vistos.add(f0)
        while fila:
            q = fila.pop()
            ilha.append(q)
            for e in q.edges:
                for g in e.link_faces:
                    if g.material_index != q.material_index:
                        fora[g.material_index] = fora.get(g.material_index, 0) + e.calc_length()
                    elif g not in vistos:
                        vistos.add(g)
                        fila.append(g)
        if fora and sum(q.calc_area() for q in ilha) < 1.6e-5:
            for q in ilha:
                q.material_index = max(fora, key=fora.get)
    # o corte da pintura deixa triângulos finíssimos na costura: some com eles (o contorno preto riscava a manga e a gola)
    for k in chapada & set(names):   # a listra fica na altura do pano em volta
        i, viz = names.index(k), {}
        for e in bm.edges:
            ms = {f.material_index for f in e.link_faces}
            if i in ms and len(ms) == 2:
                j = names[(ms - {i}).pop()]
                if j not in chapada:
                    viz[j] = viz.get(j, 0) + e.calc_length()
        if viz:
            grosso[k] = grosso.get(max(viz, key=viz.get), 0)
    borda = {v for e in bm.edges if len(e.link_faces) == 2 and e.link_faces[0].material_index != e.link_faces[1].material_index for v in e.verts}
    curtas = [e for e in bm.edges if e.calc_length() < (0.0032 if e.verts[0] in borda or e.verts[1] in borda else 0.0024)]
    alvo, usado = {}, set()
    for e in sorted(curtas, key=lambda e: e.calc_length()):
        a, b = e.verts
        if a in usado or b in usado:
            continue
        if b in borda and a not in borda:
            a, b = b, a
        alvo[b] = a
        usado |= {a, b}
    bmesh.ops.weld_verts(bm, targetmap=alvo)
    bmesh.ops.dissolve_degenerate(bm, dist=0.0012, edges=bm.edges[:])
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
    bm.normal_update()
    mv = []
    for v in bm.verts:
        ms = {names[f.material_index] for f in v.link_faces}
        if ms and not (ms & ({"pele"} if traje or roupa else {"pele", "braco"})):
            mv.append((v, v.normal.copy() * min(grosso.get(m, 0) for m in ms)))
    for v, d in mv:
        v.co += d
    for _ in range(8):   # triângulo que virou do avesso ao juntar os pequenos: some com ele
        bm.normal_update()
        juntar, usado, dobrado = {}, set(), set()
        for f in bm.faces:
            media = Vector((0, 0, 0))
            for e in f.edges:
                for g in e.link_faces:
                    if g is not f:
                        media += g.normal * g.calc_area()
            if media.length == 0 or f.normal.dot(media.normalized()) > 0.15 or names[f.material_index] == "pele":
                continue
            dobrado.update(f.verts)
            if f.calc_area() < 1.2e-5:
                a, b = min(f.edges, key=lambda e: e.calc_length()).verts
                if a not in usado and b not in usado:
                    juntar[b] = a
                    usado |= {a, b}
        if not dobrado:
            break
        for _k in range(3):   # pano dobrado sobre ele mesmo (axila): estica até desdobrar
            novo = {v: sum((e.other_vert(v).co for e in v.link_edges), Vector((0, 0, 0))) / len(v.link_edges) for v in dobrado if v.link_edges}
            for v, c in novo.items():
                v.co = v.co.lerp(c, 0.6)
        bmesh.ops.weld_verts(bm, targetmap=juntar)
    # desenho da camisa: UV projetada de frente (0..1 no peito)
    uv = bm.loops.layers.uv.new("UVMap")
    esc = 0.225 * min(1.35, lerp_tab(larg, 0.2))
    if roupa:   # tecido estampado: enrolado no tronco, nas mangas e nas pernas, com azulejos do mesmo tamanho
        volta = max(6, round(2 * math.pi * 0.118 * (lp + lerp_tab(frente, 0.15)) / 2 / alfaiate.PANO))
        for f in bm.faces:
            m = f.calc_center_median()
            n, antes = "E" if m.x < 0 else "D", None
            braco = m.z > -0.12 and abs(m.x) > 0.06 and dbraco(m) < dtorso(m) - 0.0119
            for l in f.loops:
                c = l.vert.co
                if braco:
                    a, b, _r = J["braco_" + n]
                    d = (b - a).normalized()
                    q, y = (c - a) - d * (c - a).dot(d), Vector((0, 1, 0))
                    ang, N_, v = math.atan2(q.dot(d.cross(y)), q.dot(y)), 5, (c - a).dot(d) * 1.13   # o jogo estica o braço 13% (BRACO_K): o xadrez fica quadrado
                elif m.z < 0.0:
                    ang, N_, v = math.atan2(c.x - hipx * (-1 if m.x < 0 else 1), c.y), 7, c.z
                else:
                    ang, N_, v = math.atan2(c.x / lerp_tab(larg, max(0, c.z)), c.y / lerp_tab(frente if c.y > 0 else tras, max(0, c.z))), volta, c.z
                u = ang / (2 * math.pi) * N_
                if antes is not None:
                    u += round((antes - u) / N_) * N_
                antes = u
                l[uv].uv = (u, v / alfaiate.PANO)
    for f in bm.faces if not roupa else ():
        nm = o.data.materials[f.material_index].name if f.material_index < len(o.data.materials) else ""
        if nm.startswith("pele") or nm.startswith("cor_"):   # pelúcia da pele: em caixa
            e = max(range(3), key=lambda i: abs(f.normal[i]))
            for l in f.loops:
                c = l.vert.co
                l[uv].uv = [(c.y, c.z), (c.x, c.z), (c.x, c.y)][e][0] / alfaiate.PANO, [(c.y, c.z), (c.x, c.z), (c.x, c.y)][e][1] / alfaiate.PANO
            continue
        for l in f.loops:
            c = l.vert.co
            l[uv].uv = (0.5 - c.x / esc, (c.z - 0.21) / 0.225 + 0.5) if c.y > 0.0 else (-3, -3)
    bm.to_mesh(o.data)
    bm.free()
    # --- ossos
    arm = bpy.data.armatures.new("Ossos")
    ao = bpy.data.objects.new("Ossos", arm)
    bpy.context.collection.objects.link(ao)
    bpy.context.view_layer.objects.active = ao
    ao.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    pos = {"quadril": Vector((0, 0, 0)), "barriga": Vector((0, 0, 0.09)), "peito": Vector((0, 0, 0.2))}
    pos.update({k: v[0] for k, v in J.items()})
    for n in "ED":   # ombro: gira metade do braço, para a manga e a axila não amassarem
        pos["ombro_" + n] = J["braco_" + n][0].copy()
    mk_esc = 1.06 * fat ** 0.35
    for n in "ED":   # dedos (dobram a mão) e ponta do pé (rola no passo)
        pos["ponta_" + n] = J["pe_" + n][0] + Vector((0, 0.07, -0.05))
    for dn, n, mx, pts, _ra, meio, _g in maos:   # cada dedo tem duas juntas: a = nó, b = meio
        a, b, c = [Vector(q) for q in pts]
        pos[dn + "a_" + n] = mx @ (a.lerp(b, 0.3) if dn != "pol" else a)
        pos[dn + "b_" + n] = mx @ b
        if dn != "pol" and mk != "casco":
            pos[dn + "c_" + n] = mx @ b.lerp(c, 0.56)
    for k, p in pos.items():
        eb = arm.edit_bones.new(k)
        eb.head, eb.tail = p, p + Vector((0, 0, 0.05))
    bpy.ops.object.mode_set(mode="OBJECT")
    ao.select_set(False)
    gr = {k: o.vertex_groups.new(name=k) for k in pos}
    amostra = {"E": [], "D": []}   # pontos ao longo dos dedos: (ponto, raio, dedo, 0..1)
    for dn, n, _mx, pts, ra, _m, _g in maos:
        R = [sum(x) / 2 if isinstance(x, tuple) else x for x in ra]
        for i in range(21):
            u = i / 20
            j, f = int(min(u * 2, 1.999)), min(u * 2, 1.999) % 1.0
            amostra[n].append((curva(pts, u), R[j] + (R[j + 1] - R[j]) * f, dn, u))
    pesos = []
    for v in o.data.vertices:
        p = v.co
        n = "E" if p.x < 0 else "D"
        ds = {k: seg(p, *J[k + n][:2])[0] - J[k + n][2] for k in ("braco_", "ante_", "mao_", "coxa_", "canela_", "pe_")}
        if p.z < -0.24:   # do tornozelo para baixo é pé
            ds["pe_"] = min(ds["pe_"], 0) - 0.02
        db, dp = min(ds["braco_"], ds["ante_"], ds["mao_"]), min(ds["coxa_"], ds["canela_"], ds["pe_"])
        tr = dtorso(p) + (0.012 if p.z < 0.03 else 0)
        dm = min(db, dp, tr)
        wt, wb, wp = math.exp(-(tr - dm) / 0.017), math.exp(-(db - dm) / 0.017), math.exp(-(dp - dm) / 0.017)

        def sobe(x, meio, larg):   # 0 → 1 macio em volta de "meio"
            h = max(0.0, min(1.0, (x - meio) / (2 * larg) + 0.5))
            return h * h * (3 - 2 * h)
        w = {}
        # coluna: quadril → barriga → peito
        h1, h2 = sobe(p.z, 0.075, 0.055), sobe(p.z, 0.19, 0.06)
        w["quadril"], w["barriga"], w["peito"] = wt * (1 - h1), wt * h1 * (1 - h2), wt * h1 * h2
        # braço de mangueira: cada junta dobra numa faixa larga, sem quina
        a, b, _r = J["braco_" + n]
        s_ = (p - a).dot((b - a).normalized())
        e1, e2 = sobe(s_, L1, 0.055), sobe(s_, L1 + L2, 0.036)
        e0 = sobe(s_, 0.052, 0.055)
        w["ombro_" + n], w["braco_" + n], w["ante_" + n], w["mao_" + n] = wb * (1 - e1) * (1 - e0), wb * (1 - e1) * e0, wb * e1 * (1 - e2), wb * e2
        to = J["pe_" + n][0]
        k1, k2 = sobe(-p.z, -J["canela_" + n][0].z, 0.05), sobe(-p.z, -to.z - 0.012, 0.024)
        k3 = sobe(p.y, 0.072, 0.022)
        w["coxa_" + n], w["canela_" + n], w["pe_" + n], w["ponta_" + n] = wp * (1 - k1), wp * k1 * (1 - k2), wp * k2 * (1 - k3), wp * k2 * k3
        for n_, mx, palma, _b in finas:   # os dedos são da mesma pele: cada ponto segue o dedo mais perto
            if n_ != n or w["mao_" + n] < 0.02:
                continue
            q = mx.inverted() @ p
            dpalma = min((q - Vector(c)).length - max(r if isinstance(r, tuple) else (r,)) for c, r in palma)
            melhor, vizinho = None, 9.0
            perto_de = {}
            for ponto, raio, dn, u in amostra[n]:
                dd = (q - ponto).length - raio
                perto_de[dn] = min(perto_de.get(dn, 9.0), dd)
                if melhor is None or dd < melhor[0]:
                    melhor = (dd, dn, u)
            _dd, dn, u = melhor
            ini = 0.26 if dn == "pol" else 0.24
            ha = sobe(u, ini, 0.2 if dn == "pol" else 0.13) * (sobe(dpalma - _dd, -0.002, 0.012) if dn == "pol" else 1.0)
            if dn != "pol":   # o vão entre dois dedos é da palma: dobrar um não puxa pele do outro
                vizinho = min(v_ for k_, v_ in perto_de.items() if k_ not in (dn, "pol"))
                ha *= max(sobe(vizinho - _dd, 0.006, 0.0045), sobe(u, 0.5, 0.06))
            hb = sobe(u, 0.52, 0.13)
            wm = w["mao_" + n]
            w["mao_" + n], w[dn + "a_" + n], w[dn + "b_" + n] = wm * (1 - ha), wm * ha * (1 - hb), wm * ha * hb
        pesos.append(w)
    alisa_pesos(o, pesos, lambda p: max(0.0, min(1.0, (0.17 - (p - J["braco_" + ("E" if p.x < 0 else "D")][0]).length) / 0.05)) if p.z > 0.1 else 0.0)
    for v, w in zip(o.data.vertices, pesos):
        w = dict(sorted(w.items(), key=lambda q: -q[1])[:4])
        tot = sum(w.values())
        for k, x in w.items():
            if x / tot > 0.02:
                gr[k].add([v.index], x / tot, "REPLACE")
    objs = [o]
    enf = enfeites(o, J, gr, larg, fat) if traje else ([], [])
    objs += enf[0]
    if roupa:
        cost = alfaiate.Costura(o, lp, J)
        for f in veste.pecas:
            f(cost)
        objs += cost.p
    pele_mao = mat("cor_ra", (1.0, 0.45, 0.1)) if nome == "frog" else mat("cor_casco", CASCO) if mk == "casco" else mat("pele", GREY)
    costuras = []
    for n_, mx, _p, _b in finas:
        s = -1 if n_ == "D" else 1
        grosso = mao_desenho.raio_braco(o, mx)
        nu = not pinta_mao and mao_desenho.corta(o, mx, n_, {pele_mao})
        manga = nu in ("manga", "punho")
        if manga:   # a mão cabe dentro dela
            grosso = grosso and tuple(q * 0.8 for q in grosso)
            pu_ = mao_desenho.punho(o, mx, n_) if nu == "punho" else None
            nu = False
            if pu_:
                objs.append(pu_)
        if nu:
            costuras.append(mx)
        e = mao_desenho.mao("Mao" + n_, pele_mao, mx, mk, s, dedos(mk, s), n_, tampa=not nu, braco=grosso, manga=manga)
        if mk == "unha":
            pontas = [(mx @ Vector(d[0][2]), (mx @ Vector(d[0][2]) - mx @ Vector(d[0][1])).normalized()) for d in dedos(mk, s).values()]
            pintar(e, mat("cor_casco", CASCO), lambda q, pt=pontas: max(min((q - c).dot(d) + 0.015, 0.034 - (q - c).length) for c, d in pt))
        if pinta_mao:
            for m, f in pinta_mao:
                pintar(e, m, f)
        objs.append(e)
        if mk == "pata" and nome in ALMOFADA:
            objs.append(mao_desenho.patinha(e, "Coxim" + n_, mat("cor_almofada", ALMOFADA[nome]), mx, s, dedos(mk, s)))
    if pk == "pata" and nome in ALMOFADA:   # a sola também tem almofadinhas
        for n_, mf in solas:
            l = [((0, 0.048), 0.037, 0.024, 0.0, "coxim", 0.1)] + [((k * 0.98, y + 0.002), 0.0135, 0.013, 0.0, "", 0.1) for k, y in ((-0.053, 0.08), (-0.0185, 0.099), (0.0185, 0.099), (0.053, 0.08))]
            objs.append(mao_desenho.almofadas(o, "Sola" + n_, mat("cor_almofada", ALMOFADA[nome]), mf, l, (0, 0, -1), 0.003))
    for dn, n, mx, pts, ra, meio, garra in maos:
        if mk != "casco":
            u = []
        else:
            e, u = tubo(pele_mao, mx, pts, ra)
            objs.append(e)
            ga, gb = e.vertex_groups.new(name=dn + "a_" + n), e.vertex_groups.new(name=dn + "b_" + n)
        for i, x in enumerate(u):
            h = max(0.0, min(1.0, (x - 0.5) / 0.34 + 0.5))
            h = h * h * (3 - 2 * h)
            if h < 0.99:
                ga.add([i], 1 - h, "REPLACE")
            if h > 0.01:
                gb.add([i], h, "REPLACE")
        if garra:
            c = Vector(pts[2])
            d = (c - Vector(pts[1])).normalized()
            q = [c + d * 0.004, c + d * (garra * 0.6) + Vector((0, 0.004, 0)), c + d * garra + Vector((0, 0.016 if garra > 0.05 else 0.005, 0))]
            e, _u = tubo(mat("cor_garra", GARRA), mx, q, [0.0112, 0.0082, 0.003], 6, 8)
            e.vertex_groups.new(name=dn + ("b_" if dn == "pol" else "c_") + n).add(list(range(len(e.data.vertices))), 1.0, "REPLACE")
            objs.append(e)
    for osso, m, cor, mx, ps in extras:
        e = fundir("p", mat(m, cor), [(mx, c, r) for c, r in ps], 0.0024 if m == "cor_cadarco" else 0.0045, 1, 0.4)
        frente = {"mao": "dedos", "pe": "ponta"}[osso[:-2]] + osso[-2:]
        gp = e.vertex_groups.new(name=osso if (osso.startswith("pe") and pk in ("casco", "sapato")) else frente)
        gp.add(list(range(len(e.data.vertices))), 1.0, "REPLACE")
        if osso.startswith("pe"):
            for v in e.data.vertices:
                v.co.z = max(v.co.z, chao)
        objs.append(e)
    if nome == "hippo" and not traje:
        yb = max(v.co.y for v in o.data.vertices if abs(v.co.x) < 0.02 and abs(v.co.z - 0.1) < 0.012)
        e = C.ball(mat("cor_umbigo", (0.36, 0.3, 0.46)), (0, yb - 0.003, 0.1), (0.01, 0.006, 0.011), seg=10)
        e.vertex_groups.new(name="quadril").add(list(range(len(e.data.vertices))), 1.0, "REPLACE")
        objs.append(e)
    bpy.ops.object.select_all(action="DESELECT")
    for e in objs:
        e.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.join()
    for mx in costuras:
        mao_desenho.costura(o, mx, [m.name for m in o.data.materials].index(pele_mao.name))
    alisa_normais(o)
    pecas = [o]
    if traje:
        bpy.ops.object.select_all(action="DESELECT")
        for e in enf[1]:
            e.select_set(True)
        bpy.context.view_layer.objects.active = enf[1][0]
        bpy.ops.object.join()
        enf[1][0].name = "Farda"
        pecas.append(enf[1][0])
    if nome == "cat":
        # Desloca somente a frente do busto após a costura, sem remalhar a cintura.
        for obj in pecas:
            for v in obj.data.vertices:
                x, y, z = v.co
                v.co.y += volume_felina(x,y,z)
            obj.data.update()
    for q in pecas:
        q.parent = ao
        md = q.modifiers.new("a", "ARMATURE")
        md.object = ao
    path = os.path.join(C.OUT, ("terno_%s.glb" if traje else "roupa_%s.glb" if roupa else "chibi_%s.glb") % nome)
    if roupa and nome == "wolf" and alfaiate.MANGUITO_LOLA == "curto":
        path = os.path.join(C.OUT, "roupa_wolf_curto.glb")
    if roupa and nome == "wolf" and not alfaiate.MANGUITO_LOLA:
        path = os.path.join(C.OUT, "roupa_wolf_sem_manguito.glb")
    for vez in range(12):   # o Windows às vezes segura o arquivo por um instante
        try:
            bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_animations=False)
            break
        except RuntimeError:
            if vez == 11:
                raise
            time.sleep(1.0)
    print("ok", nome, len(o.data.polygons), "faces", os.path.getsize(path) // 1024, "KB")


args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if "--curto" in args:
    args.remove("--curto")
    alfaiate.MANGUITO_LOLA = "curto"
if "--sem-manguito" in args:
    args.remove("--sem-manguito")
    alfaiate.MANGUITO_LOLA = False
modo = args[0] if args and args[0] in ("terno", "roupa") else ""
for n in (args[-1].split(",") if args and args[-1] != modo else alfaiate.ROUPAS if modo == "roupa" else FORMAS):
    corpo(n, modo == "terno", modo == "roupa")
