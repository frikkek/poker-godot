"""Junta as passadas do blender_horizonte.py em duas imagens: _cor (cor + recorte) e _luz (R sol da manhã, G sol da tarde, B janelas, A distância).
Uso: python tools/junta_horizonte.py <pasta de rascunho> nomes"""
import sys

H = 512
import numpy as np
from PIL import Image, ImageFilter

P, S = sys.argv[1], "poker/assets/horizonte/"
import os
os.makedirs(S, exist_ok=True)


def espalha(rgb, al):
    """cor para fora do recorte, para a beirada não ficar escura"""
    for r in (1, 2, 4, 8, 16):
        a = Image.fromarray((al * 255).astype("uint8")).filter(ImageFilter.BoxBlur(r))
        w = np.asarray(a, float) / 255
        for c in range(rgb.shape[2]):
            b = np.asarray(Image.fromarray((np.clip(rgb[..., c] * al, 0, 1) * 255).astype("uint8")).filter(ImageFilter.BoxBlur(r)), float) / 255
            rgb[..., c] = np.where(al < 0.05, np.where(w > 0.02, b / np.maximum(w, 0.02), rgb[..., c]), rgb[..., c])
        al = np.where((al < 0.05) & (w > 0.02), 1.0, al)
    return np.clip(rgb, 0, 1)


for n in sys.argv[2:]:
    le = lambda q: np.asarray(Image.open("%s/%s_%s.png" % (P, n, q)).convert("RGBA"), float) / 255
    cor, s0, s1, d = le("cor"), le("sol0"), le("sol1"), le("dados")
    al = cor[..., 3].copy()
    # embaixo só tem o avesso do chão: repete a última fileira boa
    base = {"cidade": 436, "vegas": 484, "deserto": 474, "castelo": 456}[n]
    chao = {"cidade": (0.25, 0.45, 0.17), "vegas": (0.2, 0.14, 0.2), "deserto": (0.93, 0.68, 0.43), "castelo": (0.13, 0.16, 0.15)}[n]
    k = np.clip((np.arange(base, H) - base) / 10.0, 0, 1)[:, None, None]   # e em 10 linhas vira chão liso
    for m, c in ((cor, chao), (s0, (0.5,) * 3), (s1, (0.5,) * 3), (d, (0.0, 0.17, 0.0))):
        m[base:, :, :3] = m[base - 6:base, :, :3].mean(0) * (1 - k) + np.array(c) * k
    cor[base:, :, 3] = 1
    al = cor[..., 3].copy()
    rgb = espalha(cor[..., :3].copy(), al.copy())
    luz = espalha(np.dstack([s0[..., 0], s1[..., 0], d[..., 0], d[..., 1]]), al.copy())
    b = lambda x: (np.clip(x, 0, 1) * 255 + 0.5).astype("uint8")
    Image.fromarray(b(np.dstack([rgb, al])), "RGBA").save(S + n + "_cor.webp", quality=93, method=5, exact=True)
    Image.fromarray(b(luz), "RGBA").save(S + n + "_luz.webp", quality=93, method=5, exact=True)
    print(n, "topo do recorte", (al.max(1) > 0.1).argmax(), "de", al.shape[0])
