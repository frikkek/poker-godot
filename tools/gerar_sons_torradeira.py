# Sons da Torradeira, feitos por código: o salto da mola, a alavanca e a torrada crocante. Uso: python tools/gerar_sons_torradeira.py (numpy e soundfile)
# Referência de timbre: torradeira de mola de verdade. Ela faz três sons juntos: a trava solta (estalo seco), a mola vibra (metal que canta e
# desafina um pouco) e a bandeja bate no fim do curso (pancada oca de lata).
import os
import numpy as np, soundfile as sf
R = 44100
SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "poker", "assets", "sons")
rng = np.random.default_rng(11)

def banda(x, lo, hi):
    f = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / R)
    return np.fft.irfft(f * (1 / (1 + (lo / np.maximum(q, 1)) ** 4)) * (1 / (1 + (q / hi) ** 4)), len(x))

def grava(nome, x, pico):
    x = x / np.abs(x).max() * pico
    x[-600:] *= np.linspace(1, 0, 600)
    sf.write(os.path.join(SAIDA, nome + ".ogg"), x.astype("float32"), R, format="OGG", subtype="VORBIS")

def em(x, onde, y):
    i = int(onde * R); n = min(len(y), len(x) - i); x[i:i + n] += y[:n]

def estalo(dura, lo, hi, cai):
    n = int(R * dura); return banda(rng.standard_normal(n), lo, hi) * np.exp(-np.arange(n) / R * cai)

def lata(freqs, dura, cai):   # caixa de lata: modos desafinados entre si, os agudos morrem antes
    t = np.arange(int(R * dura)) / R
    return sum(a * np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) * np.exp(-t * cai * (0.6 + f / 1800)) for f, a in freqs)

def mola(f0, dura, treme, cai):
    t = np.arange(int(R * dura)) / R
    fase = 2 * np.pi * np.cumsum(f0 * (1 + 0.045 * np.sin(2 * np.pi * treme * t) * np.exp(-t * 7) + 0.12 * np.exp(-t * 45))) / R
    return (np.sin(fase) + 0.5 * np.sin(fase * 2.76) + 0.28 * np.sin(fase * 5.4)) * np.exp(-t * cai)

def norma(x):
    return x / np.abs(x).max()

for k in range(3):
    s = 1 + 0.05 * (k - 1)
    x = np.zeros(int(R * 0.62))
    em(x, 0.0, norma(estalo(0.03, 1500, 9000, 180)) * 0.6)
    em(x, 0.004, norma(lata([(148 * s, 1), (233 * s, .7), (410 * s, .55), (742 * s, .4), (1290 * s, .25)], 0.3, 20)) * 1.0)   # "tum" oco
    em(x, 0.006, norma(estalo(0.09, 180, 1400, 50)) * 0.55)                    # ar empurrado
    em(x, 0.012, norma(mola(415 * s, 0.55, 23, 9)) * 0.34)                     # "tóim"
    em(x, 0.05, norma(lata([(920 * s, 1), (1730 * s, .6), (2960 * s, .35)], 0.3, 15)) * 0.2)
    grava("tiro_torradeira_%d" % k, np.tanh(x * 1.5), 0.9)

for k in range(2):   # alavanca: raspa no trilho, três dentes e trava
    x = np.zeros(int(R * 0.36))
    rasp = estalo(0.13, 900, 4500, 4) * np.linspace(0.3, 1, int(R * 0.13))
    em(x, 0.0, norma(rasp) * 0.2)
    for q in range(3):
        em(x, 0.02 + q * 0.035, norma(estalo(0.012, 1800, 8000, 420)) * 0.3)
    em(x, 0.13, norma(estalo(0.02, 1200, 7500, 260)) * 0.7)
    em(x, 0.132, norma(lata([(196, 1), (377, .8), (840 + 40 * k, .5), (1610, .3)], 0.2, 30)) * 0.9)
    em(x, 0.14, norma(mola(560, 0.2, 31, 24)) * 0.12)
    grava("alavanca_torradeira_%d" % k, np.tanh(x * 1.3), 0.75)

for k in range(4):   # torrada: muitas quebrinhas curtas e secas
    x = np.zeros(int(R * 0.24))
    em(x, 0.0, norma(estalo(0.05, 250, 1500, 70)) * 0.55)
    for q in range(26):
        em(x, float(rng.exponential(0.035)), norma(estalo(0.008, rng.uniform(900, 2200), rng.uniform(4500, 9500), 600)) * rng.uniform(0.1, 0.55))
    grava("torrada_%d" % k, x, 0.7)

for k in range(2):   # tampa da garrafa: estalo oco que sobe de tom e o gás escapando
    x = np.zeros(int(R * 0.5)); t = np.arange(int(R * 0.09)) / R
    pop = np.sin(2 * np.pi * np.cumsum(380 + 60 * k + 5200 * t) / R) * np.exp(-t * 70)
    em(x, 0.0, norma(estalo(0.01, 1500, 9000, 500)) * 0.5)
    em(x, 0.002, norma(pop))
    g = banda(rng.standard_normal(int(R * 0.42)), 3500, 11000) * np.exp(-np.arange(int(R * 0.42)) / R * 9)
    em(x, 0.02, norma(g) * 0.22)
    em(x, 0.05, norma(lata([(2100, 1), (3350, .6), (5200, .4)], 0.12, 45)) * 0.16)
    grava("rolha_%d" % k, x, 0.8)
