"""Videocassete (fita entrando, saindo, rebobinando) e balanço do quintal, de gravações CC0 do BigSoundBank (Joseph Sardin).
Uso: python tools/cortar_sons_fita.py <pasta com 2690, 2694, 2693, 1093, 1094 e 1817 .ogg>   →  poker/assets/sons/*.ogg
(Cada um: https://bigsoundbank.com/UPLOAD/ogg/<número>.ogg)"""
import os
import sys
import numpy as np
import soundfile as sf

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "poker", "assets", "sons")


def corta(n, a, b, sobe=0.004, desce=0.12):
    x, sr = sf.read(os.path.join(sys.argv[1], n + ".ogg"))
    x = x if x.ndim == 1 else x.mean(1)
    x = x[int(a * sr):int(b * sr)].copy()
    t = np.arange(len(x)) / sr
    x *= np.minimum(1, t / sobe) * np.clip((t[-1] - t) / desce, 0, 1)
    return x, sr


def salva(nome, x, sr, vol=0.7):
    y = (x / np.abs(x).max() * vol).astype(np.float32)
    with sf.SoundFile(os.path.join(OUT, nome + ".ogg"), "w", sr, 1, format="OGG", subtype="VORBIS") as f:
        for k in range(0, len(y), 8192):
            f.write(y[k:k + 8192])
    print(nome, round(len(y) / sr, 2), "s")


salva("fita_entra_0", *corta("2690", 0.2, 2.3))
salva("fita_sai_0", *corta("2694", 1.1, 3.9))
x, sr = corta("2693", 38.0, 46.0, 0.0001, 0.0001)   # rebobinando: emenda o fim no começo
n = sr
r = np.sqrt(np.linspace(0, 1, n))
y = x[:-n].copy()
y[:n] = y[:n] * r + x[-n:] * r[::-1]
salva("rebobina_0", y, sr, 0.5)
k = 0
for arq, em in (("1817", 17.4), ("1817", 33.3), ("1094", 11.6), ("1093", 5.2)):   # um rangido de cada vez: acha o mais forte ali perto
    x, sr = sf.read(os.path.join(sys.argv[1], arq + ".ogg"))
    x = x if x.ndim == 1 else x.mean(1)
    p = int((em - 0.8) * sr)
    p += int(np.argmax(np.abs(x[p:p + int(1.8 * sr)])))
    a = max(0.0, p / sr - 0.45)
    salva("balanco_%d" % k, *corta(arq, a, a + 1.15, 0.15, 0.4), 0.6)
    k += 1
