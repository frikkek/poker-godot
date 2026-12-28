# Sons do mata-mata feitos por código: derrapar no chão de terra e levar um golpe. Uso: python tools/gerar_sons_arena.py (numpy e soundfile)
import os
import numpy as np, soundfile as sf
R = 44100
SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "poker", "assets", "sons")
rng = np.random.default_rng(7)

def banda(x, lo, hi):
    f = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / R)
    return np.fft.irfft(f * (1 / (1 + (lo / np.maximum(q, 1)) ** 4)) * (1 / (1 + (q / hi) ** 4)), len(x))

def grava(nome, x, pico):
    x = x / np.abs(x).max() * pico
    x[-400:] *= np.linspace(1, 0, 400)
    sf.write(os.path.join(SAIDA, nome + ".ogg"), x.astype("float32"), R, format="OGG", subtype="VORBIS")

for k in range(3):
    n = int(R * 0.72); t = np.arange(n) / R
    env = np.minimum(t / 0.03, 1) * np.exp(-t * 3.6)
    arranha = banda(rng.standard_normal(n), 500, 3800) * (0.65 + 0.35 * banda(rng.standard_normal(n), 5, 30) / 0.02 * 0.2)
    pedrinhas = np.zeros(n)
    for _ in range(45):
        i = int(rng.uniform(0, 0.8) ** 1.3 * n); m = min(260, n - i)
        pedrinhas[i:i + m] += rng.uniform(0.2, 1) * np.exp(-np.arange(m) / 40) * np.sin(np.arange(m) * rng.uniform(0.15, 0.5))
    corpo = banda(rng.standard_normal(n), 60, 260) * np.exp(-t * 9)
    a = arranha / arranha.std() * 0.16 * env + banda(pedrinhas, 700, 7000) * 0.35 * np.exp(-t * 2) + corpo / corpo.std() * 0.1 * np.exp(-t * 6)
    grava("derrapa_%d" % k, a, 0.6)
for k in range(3):
    n = int(R * 0.3); t = np.arange(n) / R
    grave = np.sin(2 * np.pi * (95 + 10 * k) * t - 9 * np.exp(-t * 30)) * np.exp(-t * 17)
    tapa = banda(rng.standard_normal(n), 350, 2600) * np.exp(-t * 55)
    grava("levei_%d" % k, np.tanh(grave * 1.3 + tapa / tapa.std() * np.exp(-t * 55) * 0.35), 0.7)

# Panelada da frigideira: panelas de verdade gravadas (pot_01/pot_02 e o gongo do "100 CC0 SFX", de rubberduck, CC0). A batida seca vem na frente e o "póim" fica soando.
CC0 = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "sons", "cc0", "sfx100")
def le(nome, tom, dura):
    x, r = sf.read(os.path.join(CC0, nome + ".ogg"))
    x = x.mean(1) if x.ndim > 1 else x
    x = x[np.argmax(np.abs(x) > np.abs(x).max() * 0.12):]   # começa no toque
    y = np.interp(np.arange(0, len(x) - 1, tom * r / R), np.arange(len(x)), x) / np.abs(x).max()
    s = np.zeros(int(R * dura)); n = min(len(y), len(s)); s[:n] = y[:n]
    return s
for k, (tom, eco) in enumerate([(1.0, "gong_02"), (1.16, "gong_01"), (0.86, "gong_02"), (1.3, "gong_01")]):
    n = int(R * 1.05); t = np.arange(n) / R
    x = le("pot_02", tom, 1.05) + 0.5 * le("pot_01", tom * 0.8, 1.05) + 0.42 * le(eco, tom * 1.5, 1.05) * np.exp(-t * 3.2)
    x += 0.5 * np.roll(le("pot_02", tom * 1.02, 1.05), int(R * 0.085)) * (t > 0.085) * 0.45   # ela quica e bate de novo de leve
    grava("panela_%d" % k, np.tanh(x * 1.2), 0.85)
