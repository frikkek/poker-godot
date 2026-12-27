"""Sons de abrir, fechar e recarregar a espingarda: feitos por conta própria (CC0). Os tiros são gravados: tools/cortar_sons_gravados.py.
Uso: python tools/gerar_sons_armas.py   →  poker/assets/sons/abre_arma_0.ogg, fecha_arma_0.ogg, cartucho_0.ogg"""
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


def salva(nome, x, vol):
    sf.write(os.path.join(OUT, nome + ".ogg"), (x / np.abs(x).max() * vol).astype(np.float32), SR, format="OGG", subtype="VORBIS")
    print(nome, round(len(x) / SR, 2), "s")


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
