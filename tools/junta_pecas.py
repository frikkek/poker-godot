"""Junta as pecinhas soltas de cada móvel numa malha só (uma superfície por material): cada peça solta é um pedido de desenho a mais para a CPU.
Uso: python tools/junta_pecas.py [ver] [nomes...]   (rodar depois de gerar modelos; depois --import)
Só mexe em modelo com mais de 12 malhas, todas sem nome próprio ("p", "Cube"...): peça com nome é usada pelo código.
"""
import glob
import json
import os
import re
import struct
import sys

import numpy as np

PASTA = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "poker", "assets", "models")
TIPO = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
N = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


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


def junta(arq, ver):
    b = open(arq, "rb").read()
    n = struct.unpack_from("<I", b, 12)[0]
    j = json.loads(b[20:20 + n])
    nos = [x for x in j.get("nodes", []) if "mesh" in x]
    if "skins" in j or "animations" in j or len(nos) <= 12 or not all(re.match(r"^(p|Cube|Cylinder|Sphere|Plane|Torus|Cone|Icosphere|Text|Circle|Grid|tubo|lathe|perola|faixa|fundo|tabela)(\.\d+)?$", x.get("name", "p")) for x in nos):
        return
    base = 20 + n + 8

    def vetor(i):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        t, larg = np.dtype(TIPO[a["componentType"]]), N[a["type"]]
        assert v.get("byteStride", t.itemsize * larg) == t.itemsize * larg, "intercalado"
        r = np.frombuffer(b, t, a["count"] * larg, base + v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, larg)
        return r.astype(np.float32) / np.iinfo(t).max if a.get("normalized") else r

    grupos, tri = {}, 0
    pilha = [(i, np.eye(4)) for i in j["scenes"][0]["nodes"]][::-1]
    while pilha:
        i, m = pilha.pop()
        m = m @ matriz(j["nodes"][i])
        pilha += [(c, m) for c in j["nodes"][i].get("children", [])][::-1]
        if "mesh" not in j["nodes"][i]:
            continue
        for pr in j["meshes"][j["nodes"][i]["mesh"]]["primitives"]:
            assert pr.get("mode", 4) == 4 and not pr.get("targets")
            q = {k: vetor(x) for k, x in pr["attributes"].items()}
            ind = vetor(pr["indices"]).reshape(-1, 3).astype(np.uint32)
            q["POSITION"] = q["POSITION"] @ m[:3, :3].T + m[:3, 3]
            if "NORMAL" in q:
                v = q["NORMAL"] @ np.linalg.inv(m[:3, :3])
                q["NORMAL"] = v / np.maximum(np.linalg.norm(v, axis=1, keepdims=True), 1e-9)
            if "TANGENT" in q:
                v = q["TANGENT"][:, :3] @ m[:3, :3].T
                q["TANGENT"] = np.hstack([v / np.maximum(np.linalg.norm(v, axis=1, keepdims=True), 1e-9), q["TANGENT"][:, 3:]])
            if np.linalg.det(m[:3, :3]) < 0:
                ind = ind[:, ::-1]
            tri += len(ind)
            grupos.setdefault((pr.get("material", -1), tuple(sorted(q))), []).append((q, ind))
    print("%-22s %5d pecas -> %2d superficies, %d triangulos" % (os.path.basename(arq), len(nos), len(grupos), tri))
    if ver:
        return
    dados, vistas, acess, prims = bytearray(), [], [], []

    def poe(v, tipo, alvo):
        v = np.ascontiguousarray(v)
        a = {"bufferView": len(vistas), "componentType": 5126 if v.dtype == np.float32 else 5125, "count": len(v), "type": tipo}
        if alvo == "POSITION":
            a["min"], a["max"] = v.min(0).tolist(), v.max(0).tolist()
        vistas.append({"buffer": 0, "byteOffset": len(dados), "byteLength": v.nbytes, "target": 34963 if tipo == "SCALAR" else 34962})
        dados.extend(v.tobytes())
        acess.append(a)
        return len(acess) - 1
    # imagens embutidas vão junto
    for im in j.get("images", []):
        if "bufferView" in im:
            v = j["bufferViews"][im["bufferView"]]
            ini = base + v.get("byteOffset", 0)
            im["bufferView"] = len(vistas)
            vistas.append({"buffer": 0, "byteOffset": len(dados), "byteLength": v["byteLength"]})
            dados.extend(b[ini:ini + v["byteLength"]])
            dados.extend(b"\0" * (-len(dados) % 4))
    for (mat, nomes), ps in grupos.items():
        at = {k: poe(np.concatenate([q[k] for q, _ in ps]).astype(np.float32), "VEC%d" % ps[0][0][k].shape[1], k) for k in nomes}
        ini, idx = 0, []
        for q, ind in ps:
            idx.append(ind + ini)
            ini += len(q["POSITION"])
        pr = {"attributes": at, "indices": poe(np.concatenate(idx).astype(np.uint32).reshape(-1), "SCALAR", "")}
        if mat >= 0:
            pr["material"] = mat
        prims.append(pr)
    j.update(nodes=[{"name": "Corpo", "mesh": 0}], meshes=[{"name": "Corpo", "primitives": prims}], accessors=acess, bufferViews=vistas, buffers=[{"byteLength": len(dados)}])
    j["scenes"][0]["nodes"] = [0]
    t = json.dumps(j, separators=(",", ":")).encode()
    t += b" " * (-len(t) % 4)
    dados.extend(b"\0" * (-len(dados) % 4))
    open(arq, "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(t) + len(dados)) + struct.pack("<II", len(t), 0x4E4F534A) + t + struct.pack("<II", len(dados), 0x004E4942) + dados)


args = sys.argv[1:]
nomes = [a for a in args if a != "ver"]
for f in sorted(glob.glob(PASTA + "/*.glb")):
    if not nomes or os.path.basename(f)[:-4] in nomes:
        junta(f, "ver" in args)
