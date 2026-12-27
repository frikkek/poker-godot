"""Tiro da pistola e da escopeta de pólvora: feitos por conta própria (CC0). Estalo seco, pancada grave que desce, ar empurrado
e eco de sala; por cima, uma molinha de desenho animado bem baixa.
Uso: python tools/gerar_sons_armas.py   →  poker/assets/sons/tiro_N.ogg, escopeta_N.ogg, abre_arma_0.ogg, fecha_arma_0.ogg, cartucho_0.ogg"""
import os
import numpy as np
import soundfile as sf

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "poker", "assets", "sons")
R = np.random.default_rng(11)


def ruido(n, a, b):
    f = np.fft.rfftfreq(n, 1 / SR)
    s = np.fft.rfft(R.standard_normal(n))
    s *= 1 / (1 + (a / np.maximum(f, 1)) ** 4) / (1 + (np.maximum(f, 1) / b) ** 4)
    x = np.fft.irfft(s, n)
    return x / np.abs(x).max()


def desce(t, f0, f1, vel):
    """seno que escorrega de f0 para f1"""
    return np.sin(2 * np.pi * (f1 * t + (f0 - f1) * (1 - np.exp(-t * vel)) / vel))


def eco(x, sala):
    """reflexões da sala: cada uma mais tarde, mais baixa e mais abafada"""
    y = x.copy()
    for d, g, corte in sala:
        k = int(d * SR)
        r = np.convolve(x, np.ones(corte) / corte, "same")
        y[k:] += r[:-k] * g
    return y


def tiro(dur, estalo, corpo, grave, f0, rabo, mola, sala, forte):
    n = int(SR * dur)
    t = np.arange(n) / SR
    x = estalo * ruido(n, 1800, 15000) * np.exp(-t * 420)                       # estalo
    x += corpo * ruido(n, 220, 3800) * np.exp(-t * 46)                          # explosão
    x += grave * desce(t, f0, 42, 34) * np.exp(-t * 13)                         # soco no peito
    x += rabo * ruido(n, 90, 1500) * np.exp(-t * 7.5) * np.minimum(1, t * 90)   # ar rolando
    x = np.tanh(x * forte)                                                      # satura como gravação de tiro
    x = eco(x, sala)
    vib = 1 + 0.05 * np.sin(2 * np.pi * 17 * t)
    x += mola * np.sin(2 * np.pi * 620 * np.cumsum(vib * np.exp(-t * 2.2)) / SR) * np.exp(-t * 11) * np.minimum(1, t * 60)
    return x * np.minimum(1, (dur - t) * 12)


def salva(nome, x, vol):
    sf.write(os.path.join(OUT, nome + ".ogg"), (x / np.abs(x).max() * vol).astype(np.float32), SR, format="OGG", subtype="VORBIS")
    print(nome, round(len(x) / SR, 2), "s")


SALA = [(0.031, 0.42, 5), (0.053, 0.34, 9), (0.087, 0.27, 15), (0.131, 0.2, 24), (0.205, 0.13, 40), (0.31, 0.08, 60)]
for k in range(3):
    salva("tiro_%d" % k, tiro(1.0, 1.5, 1.25, 1.1, 210 + 18 * k, 0.32, 0.07, SALA, 1.9 + 0.1 * k), 0.92)
for k in range(2):
    salva("escopeta_%d" % k, tiro(1.5, 1.25, 1.7, 1.9, 150 - 12 * k, 0.75, 0.05, [(d * 1.35, g * 1.15, c * 2) for d, g, c in SALA], 2.6), 0.97)

# abrir os canos (trinco + dobradiça) e fechar (batida seca de metal)
def metal(dur, golpes, raspa=0.0):
    n = int(SR * dur)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for a, v, f, q in golpes:
        d = np.maximum(0, t - a)
        x += (t > a) * v * (ruido(n, 900, 8000) * np.exp(-d * 130) + 0.5 * np.sin(2 * np.pi * f * d) * np.exp(-d * q) + 0.4 * np.sin(2 * np.pi * f * 0.27 * d) * np.exp(-d * 60))
    return x + raspa * ruido(n, 1200, 6000) * np.exp(-((t - dur * 0.35) / 0.06) ** 2)


salva("abre_arma_0", metal(0.4, [(0.02, 0.7, 1900, 70), (0.17, 1.0, 1050, 55)], 0.25), 0.7)
salva("fecha_arma_0", metal(0.45, [(0.02, 0.35, 1500, 80), (0.07, 1.3, 980, 42), (0.1, 0.5, 2300, 60)], 0.1), 0.85)
# cartucho de plástico quicando no chão
n = int(SR * 0.6)
t = np.arange(n) / SR
x = np.zeros(n)
for a, v in ((0.0, 1), (0.16, 0.6), (0.27, 0.35), (0.34, 0.2), (0.39, 0.12)):
    d = np.maximum(0, t - a)
    x += (t >= a) * v * (np.sin(2 * np.pi * 2350 * d) * np.exp(-d * 90) + 0.6 * np.sin(2 * np.pi * 3900 * d) * np.exp(-d * 120) + 0.4 * ruido(n, 1500, 7000) * np.exp(-d * 220))
salva("cartucho_0", x, 0.5)
