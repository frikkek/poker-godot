# Sons do Grampeador e da Batedeira, feitos por código. Uso: python tools/gerar_sons_utensilios.py (numpy e soundfile)
# Grampeador: mola solta (estalo), lâmina bate na bigorna (dois "tac" colados, um grave e um agudo) e a tampa sobe. Batedeira: motor universal
# (zumbido com harmônicos ímpares e chiado das escovas) cortado em pedaços curtos, com a massa batendo; o botão solta os batedores com uma mola.
import os
import numpy as np, soundfile as sf
R = 44100
SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "poker", "assets", "sons")
rng = np.random.default_rng(23)

def banda(x, lo, hi):
    f = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / R)
    return np.fft.irfft(f * (1 / (1 + (lo / np.maximum(q, 1)) ** 4)) * (1 / (1 + (q / hi) ** 4)), len(x))
def norma(x): return x / np.abs(x).max()
def grava(nome, x, pico):
    x = norma(x) * pico; x[-500:] *= np.linspace(1, 0, 500)
    sf.write(os.path.join(SAIDA, nome + ".ogg"), x.astype("float32"), R, format="OGG", subtype="VORBIS")
def em(x, onde, y):
    i = int(onde * R); n = min(len(y), len(x) - i); x[i:i + n] += y[:n]
def estalo(dura, lo, hi, cai):
    n = int(R * dura); return norma(banda(rng.standard_normal(n), lo, hi) * np.exp(-np.arange(n) / R * cai))
def metal(freqs, dura, cai):
    t = np.arange(int(R * dura)) / R
    return norma(sum(a * np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) * np.exp(-t * cai * (0.6 + f / 2600)) for f, a in freqs))
def mola(f0, dura, cai):
    t = np.arange(int(R * dura)) / R
    fase = 2 * np.pi * np.cumsum(f0 * (1 + .06 * np.sin(2 * np.pi * 27 * t) * np.exp(-t * 9) + .15 * np.exp(-t * 60))) / R
    return norma((np.sin(fase) + .5 * np.sin(fase * 2.76) + .25 * np.sin(fase * 5.4)) * np.exp(-t * cai))

for k in range(3):
    s = 1 + .05 * (k - 1); x = np.zeros(int(R * .26))
    em(x, 0, estalo(.02, 900, 7000, 260) * .55)
    em(x, .006, metal([(170 * s, 1), (320 * s, .7), (690 * s, .4)], .12, 38) * .9)
    em(x, .008, estalo(.05, 200, 1800, 80) * .5)
    em(x, .021, metal([(1450 * s, 1), (2650 * s, .7), (4300 * s, .4)], .12, 34) * .42)
    em(x, .075, estalo(.02, 1500, 8000, 300) * .22)
    em(x, .078, mola(610 * s, .15, 26) * .12)
    grava("tiro_grampeador_%d" % k, np.tanh(x * 1.6), .88)

def dobradica(x, onde, dura, sobe):
    n = int(R * dura); t = np.arange(n) / R
    f = 520 + 380 * (t / dura if sobe else 1 - t / dura)
    r = np.sign(np.sin(2 * np.pi * np.cumsum(f * .12) / R)) * banda(rng.standard_normal(n), 900, 4200)
    em(x, onde, norma(r) * np.hanning(n) * .16)
x = np.zeros(int(R * .42)); em(x, 0, estalo(.02, 1500, 8000, 260) * .6); em(x, .002, metal([(420, 1), (930, .7), (2100, .4)], .1, 40) * .5); dobradica(x, .02, .2, True); em(x, .22, metal([(230, 1), (610, .6), (1500, .3)], .16, 30) * .6)
grava("abre_grampeador_0", x, .7)
x = np.zeros(int(R * .4))
for q in range(9): em(x, .0 + q * .011, estalo(.01, 2500, 9500, 500) * (.12 + .02 * q))
em(x, .1, metal([(880, 1), (1720, .7), (3300, .5), (5200, .3)], .2, 26) * .6); em(x, .105, estalo(.03, 500, 4500, 120) * .4); em(x, .15, mola(720, .2, 22) * .14)
grava("grampos_entram_0", x, .7)
x = np.zeros(int(R * .4)); em(x, 0, estalo(.03, 300, 6000, 160) * .8); em(x, .002, metal([(160, 1), (300, .8), (710, .5), (1900, .25)], .2, 26)); em(x, .035, metal([(1300, 1), (2900, .6)], .1, 40) * .3)
grava("fecha_grampeador_0", np.tanh(x * 1.4), .85)

for k in range(3):   # um pedaço do motor: emenda com o próximo tiro
    n = int(R * .17); t = np.arange(n) / R
    f = 176 * (1 + .02 * (k - 1)); fase = 2 * np.pi * f * t + rng.uniform(0, 6)
    motor = sum(np.sin(fase * h + h) / h ** .8 for h in (1, 2, 3, 5, 7, 9, 12)) + .35 * np.sin(fase * 6.03) * np.sin(2 * np.pi * 58 * t)
    env = np.minimum(1, t / .006) * np.exp(-np.maximum(0, t - .05) * 26)
    x = norma(motor) * env * .55 + banda(rng.standard_normal(n), 2500, 8000) * env * .05
    em(x, .0, estalo(.05, 250, 1700, 70) * .55)      # massa saindo
    em(x, .012, estalo(.03, 700, 3200, 110) * .25)
    grava("tiro_batedeira_%d" % k, np.tanh(x * 1.3), .8)
x = np.zeros(int(R * .5)); em(x, 0, estalo(.015, 1800, 8000, 340) * .6); em(x, .012, mola(380, .4, 13) * .5); em(x, .02, metal([(1250, 1), (2380, .8), (3900, .5), (6100, .3)], .35, 13) * .45)
grava("solta_batedor_0", x, .75)
for k in range(2):
    x = np.zeros(int(R * .34)); em(x, 0, metal([(1500 + 90 * k, 1), (2900, .6)], .1, 34) * .25)
    for q, a in ((.03, .8), (.095, 1.0)): em(x, q, estalo(.02, 700, 6500, 230) * .7 * a); em(x, q, metal([(260, 1), (640, .7), (1750, .5)], .12, 38) * .7 * a)
    grava("encaixa_batedor_%d" % k, x, .8)
for k in range(3):   # massa na parede
    n = int(R * .22); t = np.arange(n) / R
    x = np.zeros(n); em(x, 0, estalo(.07, 180, 1300 + 200 * k, 55)); em(x, .02, estalo(.05, 500, 2600, 60) * .4)
    bolha = np.sin(2 * np.pi * np.cumsum(240 + 2600 * np.maximum(0, t - .05)) / R) * np.exp(-np.abs(t - .07) * 60) * .25
    grava("splat_%d" % k, x + bolha, .75)
