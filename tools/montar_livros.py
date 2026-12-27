"""Põe na estante do jogo o acervo preparado (textos .json e quadrinhos em pastas de .webp).
Uso: python tools/montar_livros.py <pasta do acervo>
Capa de verdade (opcional): <id>_capa.webp, ou capa.webp na pasta do quadrinho.
Saída: poker/assets/livros/: indice.json, <id>.json (texto) e <id>_NN.webp, guardados como estão (importador "keep").
Só entram obras em domínio público no Brasil e nos EUA: fontes em CREDITOS_LIVROS.md.
"""
import glob
import json
import os
import re
import shutil
import struct
import sys

SAI = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "poker", "assets", "livros")


def tamanho(arq):
    """Largura e altura de um .webp, lidas do cabeçalho."""
    b = open(arq, "rb").read(40)
    assert b[:4] == b"RIFF" and b[8:12] == b"WEBP", arq
    if b[12:16] == b"VP8X":
        return 1 + int.from_bytes(b[24:27], "little"), 1 + int.from_bytes(b[27:30], "little")
    if b[12:16] == b"VP8L":
        v = int.from_bytes(b[21:25], "little")
        return (v & 0x3FFF) + 1, ((v >> 14) & 0x3FFF) + 1
    w, h = struct.unpack("<HH", b[26:30])
    return w & 0x3FFF, h & 0x3FFF


def main():
    de = sys.argv[1]
    os.makedirs(SAI, exist_ok=True)
    for a in glob.glob(os.path.join(SAI, "*")):
        os.remove(a)
    ind = []
    casa = os.path.join(os.path.dirname(os.path.abspath(__file__)), "manual")   # Manual da Casa: nosso, sempre na estante
    for p in glob.glob(os.path.join(casa, "*.webp")):
        q = os.path.join(SAI, os.path.basename(p))
        shutil.copyfile(p, q)
        open(q + ".import", "w").write('[remap]\n\nimporter="keep"\n')
    for a in sorted(glob.glob(os.path.join(casa, "*.json"))) + sorted(glob.glob(os.path.join(de, "*.json"))):
        d = json.load(open(a, encoding="utf8"))
        i = d["id"]
        assert re.fullmatch(r"[a-z0-9_]+", i), i
        assert re.fullmatch(r"#[0-9a-fA-F]{6}", d["cor"]) and d["idioma"] in ("pt", "en", "ja"), i
        f = {k: d[k] for k in ("id", "titulo", "autor", "ano", "idioma", "cor")}
        if d.get("manual"):
            f["manual"] = True
        if d.get("nota"):   # "capítulos 1 a 5 de 12": aparece na folha de rosto
            f["nota"] = d["nota"]
        if "texto" in d:
            t = d["texto"].replace("\r", "")
            for ruim in ("Ã", "\ufffd", "<", "Gutenberg", "http"):
                assert ruim not in t, (i, ruim, t[max(0, t.find(ruim) - 40):t.find(ruim) + 40])
            json.dump({"texto": t}, open(os.path.join(SAI, i + ".json"), "w", encoding="utf8"), ensure_ascii=False)
        else:
            ps = sorted(glob.glob(os.path.join(de, i, "[0-9]*.webp")))
            tam = [tamanho(p) for p in ps]
            assert ps and len(ps) == d["paginas"], (i, len(ps), d["paginas"])
            f["paginas"] = len(ps)
            f["direita_para_esquerda"] = bool(d.get("direita_para_esquerda"))
            f["proporcao"] = round(sorted(w / h for w, h in tam)[len(tam) // 2], 3)
            for k, p in enumerate(ps):
                q = os.path.join(SAI, "%s_%02d.webp" % (i, k + 1))
                shutil.copyfile(p, q)
                open(q + ".import", "w").write('[remap]\n\nimporter="keep"\n')
        c = os.path.join(de, i, "capa.webp") if "paginas" in f else os.path.join(de, i + "_capa.webp")
        if os.path.exists(c):   # capa de verdade
            w, h = tamanho(c)
            f["capa"] = round(w / h, 3)
            q = os.path.join(SAI, i + "_capa.webp")
            shutil.copyfile(c, q)
            open(q + ".import", "w").write('[remap]\n\nimporter="keep"\n')
        ind.append(f)
        print(i, f.get("paginas") or len(d["texto"]))
    json.dump(ind, open(os.path.join(SAI, "indice.json"), "w", encoding="utf8"), ensure_ascii=False, indent=1)
    print("total %.1f MB" % (sum(os.path.getsize(p) for p in glob.glob(os.path.join(SAI, "*"))) / 1e6))


main()
