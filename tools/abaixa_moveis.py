"""Faz a versão baixa de cada móvel (<nome>_b.glb) na medida dos bonecos: encurta só os PÉS. Tampo, estofado e encosto guardam a grossura.
Uso: python tools/abaixa_moveis.py [nomes...]   (rodar depois de gerar o móvel no Blender; depois --import). A altura vem de medidas.gd.
"""
import json
import os
import re
import struct
import sys

import numpy as np

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PASTA = os.path.join(RAIZ, "poker", "assets", "models")
# altura do assento ou tampo no modelo, grossura que não encolhe (estofado, saia da mesa) e quanto sobra do que fica acima (encosto)
CORTE = {
    "cadeira": (0.43, 0.09, 0.88), "pavio_cadeira": (0.48, 0.06, 0.88), "casa_cadeira": (0.36, 0.07, 0.88), "rest_cadeira": (0.415, 0.05, 0.88),
    "casa_banco_piano": (0.40, 0.14, 1), "sofa": (0.50, 0.19, 0.9), "poltrona": (0.51, 0.19, 0.9), "casa_piano": (0.66, 0.21, 0.9),
    "casa_espreguicadeira": (0.37, 0.10, 0.9), "banqueta": (0.85, 0.12, 1), "disco_sofa": (0.42, 0.17, 0.85), "balcao": (1.09, 0.17, 1),
    "mesinha": (0.53, 0.08, 1), "mesa_poker": (0.84, 0.22, 0.9), "mesa_domino": (0.84, 0.18, 0.9), "mesa_blackjack": (0.83, 0.17, 0.9),
    "mesa_cartada": (0.84, 0.22, 0.9), "donos_mesa": (0.75, 0.13, 1), "pavio_mesa": (0.76, 0.08, 1), "rest_mesa": (0.69, 0.06, 1),
    "casa_mesa_jantar": (0.60, 0.08, 1), "casa_mesa_russa": (0.60, 0.16, 1)}
# estofados: só baixar deixava largo, fundo e com encosto na cintura. (largura, fundo, até onde vai o braço acima do assento, quanto o encosto cresce dali para cima)
# (29/12: tudo maior. Regra: assento 1,25x a largura do quadril, encosto no ombro, uns 58 cm de sofá por pessoa)
PROPOR = {"sofa": (1.2, 0.98, 0.18, 1.85), "poltrona": (1.06, 1.02, 0.19, 1.8), "disco_sofa": (1.12, 1.1, 0.1, 1.75), "cadeira": (1.2, 1.04, 0.05, 1.3), "pavio_cadeira": (1.22, 1.12, 0.05, 1.3),
          "casa_cadeira": (1.26, 1.14, 0.05, 1.4), "rest_cadeira": (1.3, 1.16, 0.05, 1.4), "casa_espreguicadeira": (1.08, 1.02, 0.05, 1.25), "mesinha": (1.06, 1.06, 1, 1),
          "banqueta": (1.32, 1.32, 1, 1), "casa_banco_piano": (1.12, 1.2, 1, 1), "rest_mesa": (1.12, 1.12, 1, 1), "casa_mesa_jantar": (1.08, 1.08, 1, 1), "casa_mesa_russa": (1.06, 1.06, 1, 1)}
FATOR = {k: float(v) for k, v in re.findall(r'"(\w+)": ([\d.]+)', open(os.path.join(RAIZ, "poker", "scripts", "medidas.gd"), encoding="utf8").read().split("const ALTURA")[1].split("}")[0])}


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


for nome in sys.argv[1:] or CORTE:
    a, t, enc = CORTE[nome]
    novo = a * FATOR[nome]
    k = min(0.92, (novo - 0.04) / t)
    kx, kz, braco, sobe = PROPOR.get(nome, (1, 1, 1.0, enc))
    xs, ys = np.array([0, a - t, a, a + braco, a + braco + 3]), np.array([0, novo - t * k, novo, novo + braco * enc, novo + braco * enc + 3 * sobe])
    b = bytearray(open(os.path.join(PASTA, nome + ".glb"), "rb").read())
    n = struct.unpack_from("<I", b, 12)[0]
    j = json.loads(b[20:20 + n])
    base, feitos, topo = 28 + n, set(), 0

    def vista(i):
        c = j["accessors"][i]
        v = j["bufferViews"][c["bufferView"]]
        assert c["componentType"] == 5126 and v.get("byteStride", 12) == 12
        return np.frombuffer(b, np.float32, c["count"] * 3, base + v.get("byteOffset", 0) + c.get("byteOffset", 0)).reshape(-1, 3)
    pilha = [(i, np.eye(4)) for i in j["scenes"][0]["nodes"]]
    while pilha:
        i, m = pilha.pop()
        no = j["nodes"][i]
        m = m @ matriz(no)
        pilha += [(c, m) for c in no.get("children", [])]
        if "mesh" not in no:
            continue
        r, inv = m[:3, :3], np.linalg.inv(m[:3, :3])
        for pr in j["meshes"][no["mesh"]]["primitives"]:
            at = pr["attributes"]
            if at["POSITION"] in feitos:
                continue
            feitos.add(at["POSITION"])
            p = vista(at["POSITION"])
            w = p @ r.T + m[:3, 3]
            y = w[:, 1].copy()
            w[:, 1] = np.where(y < 0, y, np.interp(y, xs, ys))
            w[:, 0] *= kx
            w[:, 2] *= kz
            topo = max(topo, w[:, 1].max())
            p[:] = (w - m[:3, 3]) @ inv.T
            c = j["accessors"][at["POSITION"]]
            c["min"], c["max"] = p.min(0).tolist(), p.max(0).tolist()
            if "NORMAL" in at and at["NORMAL"] not in feitos:
                feitos.add(at["NORMAL"])
                q = vista(at["NORMAL"])
                incl = np.array([ys[1] / xs[1], k, enc, sobe])[np.clip(np.searchsorted(xs[1:4], y), 0, 3)]
                g = q @ inv          # normal no mundo
                g[:, 0] /= kx
                g[:, 1] /= incl
                g[:, 2] /= kz
                g = g @ r
                q[:] = g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)
    s = json.dumps(j, separators=(",", ":")).encode()
    s += b" " * (-len(s) % 4)
    d = b[base:]
    open(os.path.join(PASTA, nome + "_b.glb"), "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(s) + len(d)) + struct.pack("<II", len(s), 0x4E4F534A) + s + struct.pack("<II", len(d), 0x004E4942) + bytes(d))
    print("%-22s tampo %.2f -> %.2f, pe %.2f -> %.2f, topo %.2f" % (nome, a, novo, a - t, ys[1], topo))
