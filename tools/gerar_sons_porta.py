"""Porta de madeira: abrir = maçaneta (dois cliques) + ar e dobradiça bem baixinha; fechar = batida macia + trinco. Feito aqui (CC0).
Uso: python tools/gerar_sons_porta.py  →  poker/assets/sons/porta_N.ogg e porta_fecha_N.ogg"""
import os
import numpy as np
import soundfile as sf
SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "poker", "assets", "sons")
R = np.random.default_rng(5)


def ruido(n, a, b):
    f = np.fft.rfftfreq(n, 1 / SR)
    s = np.fft.rfft(R.standard_normal(n)) / (1 + (a / np.maximum(f, 1)) ** 4) / (1 + (np.maximum(f, 1) / b) ** 4)
    x = np.fft.irfft(s, n)
    return x / np.abs(x).max()


def golpe(t, a, v, modos, sopro, b, q):
    """Batida: modos = (Hz, queda) da madeira ou do metal, mais um sopro de ruído."""
    d = np.maximum(0, t - a)
    x = sum(np.sin(2 * np.pi * f * d + k) * np.exp(-d * qd) / (1 + k * 0.6) for k, (f, qd) in enumerate(modos))
    return (t >= a) * v * (x + sopro * ruido(len(t), b[0], b[1]) * np.exp(-d * q)) * np.minimum(1, d * 1500)


def salva(nome, x, vol):
    x = x * np.minimum(1, np.arange(len(x))[::-1] / (SR * 0.04))
    sf.write(os.path.join(OUT, nome + ".ogg"), (x / np.abs(x).max() * vol).astype(np.float32), SR, format="OGG", subtype="VORBIS")


METAL, MADEIRA = [(1450, 90), (2380, 120), (3300, 150)], [(95, 24), (168, 32), (290, 48), (430, 70)]
for k in range(3):
    n = int(SR * 0.85)
    t = np.arange(n) / SR
    p = 1 + 0.05 * (k - 1)
    x = golpe(t, 0.01, 0.35, [(f * p, q) for f, q in METAL], 0.6, (1200, 6000), 160)
    x += golpe(t, 0.1, 0.6, [(f * p * 0.8, q) for f, q in METAL], 0.7, (800, 5000), 130)
    x += golpe(t, 0.115, 0.45, [(f * p, q) for f, q in MADEIRA], 0.3, (150, 900), 60)
    x += 0.1 * ruido(n, 120, 700) * np.interp(t, [0, 0.14, 0.35, 0.8], [0, 0, 1, 0])          # a folha empurra o ar
    f0 = np.interp(t, [0.16, 0.4, 0.75], [34, 58, 40]) * p                                    # dobradiça: estalinhos presos, não um apito
    fase = np.cumsum(f0) / SR
    dentes = np.exp(-(fase % 1) * 9) * np.interp(t, [0.16, 0.3, 0.5, 0.75], [0, 1, 0.6, 0])
    x += 0.09 * dentes * (np.sin(2 * np.pi * 520 * p * t) + 0.6 * np.sin(2 * np.pi * 910 * p * t) + 0.8 * ruido(n, 400, 1800))
    salva("porta_%d" % k, x, 0.5)
for k in range(2):
    n = int(SR * 0.6)
    t = np.arange(n) / SR
    x = golpe(t, 0.02, 1.0, [(f * (1 - 0.06 * k), q) for f, q in MADEIRA], 0.7, (90, 900), 45) + golpe(t, 0.05, 0.3, METAL, 0.6, (1000, 5000), 150)
    salva("porta_fecha_%d" % k, x, 0.6)
