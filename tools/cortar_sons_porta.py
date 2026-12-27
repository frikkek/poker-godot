"""Sons das portas e do alçapão, cortados de gravações CC0 (ver CREDITOS_SONS.md).
Uso: python tools/cortar_sons_porta.py <pasta com os arquivos baixados>   →  poker/assets/sons/porta*_N.ogg e alcapao*_N.ogg
BigSoundBank 1702 e 1703 (abrindo), 1704 e 1705 (fechando), 3205 (rangido); Various Sound Effects: door_open, door_close, door_creak_open."""
import glob
import os
import sys

import numpy as np
import soundfile as sf

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "poker", "assets", "sons")


def abre(nome, veloz=1.0):
    x, r = sf.read(os.path.join(sys.argv[1], nome))
    x = x if x.ndim == 1 else x.mean(1)
    t = np.arange(0, len(x) - 1, r / SR * veloz)
    return np.interp(t, np.arange(len(x)), x)


def corta(x, a, b, entra=.004, sai=.06):
    y = x[int(a * SR):int(b * SR)].copy()
    n, m = int(entra * SR), int(sai * SR)
    y[:n] *= np.linspace(0, 1, n)
    y[-m:] *= np.linspace(1, 0, m) ** 1.5
    return y / (np.abs(y).max() + 1e-9)


def grave(x, corte):
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(np.fft.rfft(x) / np.sqrt(1 + (f / corte) ** 4), len(x))


def junta(*partes):   # (som, começo em s, volume)
    y = np.zeros(max(int(em * SR) + len(x) for x, em, _ in partes))
    for x, em, v in partes:
        i = int(em * SR)
        y[i:i + len(x)] += x * v
    return y


def salva(nome, x, db):
    f = np.fft.rfftfreq(len(x), 1 / SR)
    x = np.fft.irfft(np.fft.rfft(x) * (f > 35), len(x))
    n = int(.05 * SR)
    q = np.sort([np.sqrt(np.mean(x[i:i + n] ** 2)) for i in range(0, len(x), n)])[-4:]
    x = x * 10 ** (db / 20) / q.mean()
    y = np.abs(x)   # teto macio: a batida não estoura
    x = np.where(y > .6, np.sign(x) * (.6 + .28 * np.tanh((y - .6) / .28)), x).astype(np.float32)
    with sf.SoundFile(os.path.join(OUT, nome + ".ogg"), "w", SR, 1, format="OGG", subtype="VORBIS") as o:
        for k in range(0, len(x), 8192):
            o.write(x[k:k + 8192])
    print(nome, "%.2f s" % (len(x) / SR))


for a in glob.glob(os.path.join(OUT, "porta*.ogg")) + glob.glob(os.path.join(OUT, "alcapao*.ogg")):
    os.remove(a)
a1, a2, f1, f2, r3 = (abre(n + ".ogg") for n in ("1702", "1703", "1704", "1705", "3205"))
vs_a, vs_f, vs_r = (abre(n + ".wav") for n in ("door_open", "door_close", "door_creak_open"))
# abrir: o trinco solta e a madeira range de leve por baixo
salva("porta_0", junta((corta(a1, .28, .72), 0, 1), (corta(a1, 1.25, 2.0, .15, .3), .16, .3)), -21)
salva("porta_1", junta((corta(a2, .28, .7), 0, 1), (corta(a2, 1.15, 1.85, .15, .3), .16, .3)), -21)
salva("porta_2", corta(vs_a, 0, .79), -21)
# fechar: encosta no batente e o trinco pega
salva("porta_fecha_0", corta(f1, 2.4, 3.3, .02, .25), -19)
salva("porta_fecha_1", junta((corta(f2, 3.6, 4.6, .02, .25), 0, 1)), -19)
salva("porta_fecha_2", corta(vs_f, 0, .65), -19)
# dobradiça, baixinho, na volta
salva("porta_range_0", corta(a1, 1.4, 2.6, .2, .4), -29)
salva("porta_range_1", corta(a2, 1.2, 2.3, .2, .4), -29)
salva("porta_range_2", corta(r3, .5, 1.5, .2, .4), -29)
# empurrada com força: bate no fim do curso
salva("porta_bate_0", grave(corta(f1, 2.55, 3.1, .004, .3), 700), -21)
salva("porta_mola_0", corta(vs_r, .35, 1.4, .05, .3), -26)
salva("porta_mola_1", corta(r3, 1.5, 2.5, .05, .3), -26)
# alçapão: as mesmas madeiras, maiores (mais lentas e graves)
bate = corta(abre("1704.ogg", .72), 2.4 / .72, 3.3 / .72, .02, .4)
salva("alcapao_0", junta((corta(abre("1702.ogg", .75), .28 / .75, .72 / .75), 0, .9), (corta(abre("1702.ogg", .75), 1.3 / .75, 2.3 / .75, .1, .4), .2, .55), (grave(bate, 500), .95, .5)), -19)
salva("alcapao_fecha_0", junta((corta(abre("1703.ogg", .75), 1.2 / .75, 1.7 / .75, .1, .3), 0, .4), (bate, .5, 1)), -17)
