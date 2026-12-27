"""Acha peças viradas do avesso (a face de fora some e aparece o lado de dentro) e desvira direto no .glb.
Uso: blender -b --factory-startup -P tools/desvirar_modelos.py -- [ver] [nomes...]   ("ver" só lista)
Peça fechada: volume negativo = do avesso (exato). Peça aberta: um raio sai de cada face. Peça certa: o raio para fora escapa e o para dentro bate. Do avesso: o contrário.
Rodar depois de gerar modelos novos.
"""
import glob
import json
import os
import struct
import sys

import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

PASTA = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "poker", "assets", "models")
TIPO = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}


def matriz(no):
    if "matrix" in no:
        return np.array(no["matrix"], float).reshape(4, 4).T
    x, y, z, w = no.get("rotation", (0, 0, 0, 1))
    r = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                  [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                  [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
    m = np.eye(4)
    m[:3, :3] = r * np.array(no.get("scale", (1, 1, 1)))
    m[:3, 3] = no.get("translation", (0, 0, 0))
    return m


def trata(arq, so_ver):
    b = bytearray(open(arq, "rb").read())
    n = struct.unpack_from("<I", b, 12)[0]
    j = json.loads(b[20:20 + n])
    base = 20 + n + 8

    def vetor(i, largura):   # vista direta nos bytes do arquivo
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        t = np.dtype(TIPO[a["componentType"]])
        if v.get("byteStride", t.itemsize * largura) != t.itemsize * largura:
            raise ValueError("intercalado")
        r = np.frombuffer(b, t, a["count"] * largura, base + v.get("byteOffset", 0) + a.get("byteOffset", 0))
        return r.reshape(-1, largura) if largura > 1 else r

    if "skins" in j:
        return 0
    prims, P, T, usados = [], [], [], {}
    pilha = [(i, np.eye(4)) for i in j["scenes"][0]["nodes"]]
    total = 0
    while pilha:
        i, m = pilha.pop()
        no = j["nodes"][i]
        m = m @ matriz(no)
        pilha += [(c, m) for c in no.get("children", [])]
        if "mesh" not in no:
            continue
        for pr in j["meshes"][no["mesh"]]["primitives"]:
            if "indices" not in pr or pr.get("mode", 4) != 4 or pr["indices"] in usados:
                continue
            usados[pr["indices"]] = True
            pos = vetor(pr["attributes"]["POSITION"], 3).astype(float) @ m[:3, :3].T + m[:3, 3]
            tri = vetor(pr["indices"], 1).reshape(-1, 3)
            nome = j["materials"][pr["material"]].get("name", "") if "material" in pr else ""
            prims.append((pr, tri, total, nome, np.linalg.det(m[:3, :3]) < 0))
            P.append(pos)
            T.append(tri.astype(int) + total)
            total += len(pos)
    if not P:
        return 0
    P, soma = np.concatenate(P), 0
    arvore = BVHTree.FromPolygons([tuple(p) for p in P], [tuple(int(k) for k in t) for t in np.concatenate(T)])
    tam = float(np.linalg.norm(P.max(0) - P.min(0)))
    eps = tam * 2e-5
    rng = np.random.default_rng(1)
    for (pr, tri, ini, nome, espelho), t in zip(prims, T):
        _, grupo = np.unique(np.round(P[ini:ini + len(vetor(pr["attributes"]["POSITION"], 3))] / 1e-5).astype(np.int64), axis=0, return_inverse=True)
        grupo = grupo.reshape(-1)
        rot = np.arange(grupo.max() + 1)
        q = grupo[t - ini]
        while True:   # peças soltas: cada vértice fica com o menor rótulo dos vizinhos
            menor = rot[q].min(1)
            novo = rot.copy()
            for k in range(3):
                np.minimum.at(novo, q[:, k], menor)
            novo = novo[novo]
            if (novo == rot).all():
                break
            rot = novo
        peca = rot[q[:, 0]]
        A, B, C = P[t[:, 0]], P[t[:, 1]], P[t[:, 2]]
        N = np.cross(B - A, C - A)
        area = np.linalg.norm(N, axis=1)
        N = N / np.maximum(area, 1e-20)[:, None] * (-1 if espelho else 1)
        meio = (A + B + C) / 3
        for p in np.unique(peca):
            f = np.nonzero((peca == p) & (area > 1e-12))[0]
            if len(f) < 8:
                continue
            am = rng.choice(f, 240, replace=False) if len(f) > 240 else f
            certo = avesso = 0.0
            for k in am:
                d = Vector(N[k])
                o = Vector(meio[k])
                fora = arvore.ray_cast(o + d * eps, d)[0] is None
                dentro = arvore.ray_cast(o - d * eps, -d)[0] is None
                peso = area[k]
                if fora and not dentro:
                    certo += peso
                elif dentro and not fora:
                    avesso += peso
            g = q[f]
            ar = np.concatenate([g[:, [0, 1]], g[:, [1, 2]], g[:, [2, 0]]])
            _, vezes = np.unique(ar[:, 0].astype(np.int64) * (len(rot) + 1) + ar[:, 1], return_counts=True)
            ida = set(map(tuple, ar))
            fechada = (vezes == 1).all() and all((y, x) in ida for x, y in ida)
            centro = meio[f].mean(0)
            volume = ((meio[f] - centro) * N[f]).sum(1) @ area[f] / 6
            if fechada and volume < -1e-12 or not fechada and avesso > area[am].sum() * 0.4 and avesso > certo * 5:   # quase toda do avesso; superfície aberta não conta
                c = meio[f].mean(0)
                print("AVESSO", os.path.basename(arq), nome, "%d faces, área %.4f, em (%.2f, %.2f, %.2f), %.0f%%" % (len(f), area[f].sum() / 2, *c, 100 * avesso / area[am].sum()), flush=True)
                soma += 1
                if not so_ver:
                    tri[f] = tri[f][:, ::-1]
                    if "NORMAL" in pr["attributes"]:
                        nv = vetor(pr["attributes"]["NORMAL"], 3)
                        v = np.unique(tri[f])
                        nv[v] = -nv[v]
    if soma and not so_ver:
        open(arq, "wb").write(b)
    return soma


a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ver = "ver" in a
nomes = [x for x in a if x != "ver"]
tot = 0
for q in sorted(glob.glob(os.path.join(PASTA, "*.glb"))):
    if nomes and os.path.basename(q)[:-4] not in nomes:
        continue
    try:
        tot += trata(q, ver)
    except Exception as e:
        print("PULADO", os.path.basename(q), type(e).__name__, e)
print("TOTAL", tot)
