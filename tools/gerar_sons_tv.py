"""Sons macios da televisão, do controle e do videocassete, feitos por código (nada de agudo: quase tudo abaixo de 2 kHz).
Uso: vozes/kokoro/venv/Scripts/python.exe tools/gerar_sons_tv.py   →  poker/assets/sons/*.ogg"""
import os
import numpy as np
import soundfile as sf

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "poker", "assets", "sons")
SR = 44100
R = np.random.default_rng(33)


def t(d): return np.arange(int(d * SR)) / SR


def ruido(d, a, b):
    """ruído só entre a e b Hz, com bordas suaves"""
    n = int(d * SR)
    f = np.fft.rfftfreq(n, 1 / SR)
    g = 1 / (1 + (a / np.maximum(f, 1)) ** 4) / (1 + (f / b) ** 4)
    x = np.fft.irfft(np.fft.rfft(R.normal(size=n)) * g, n)
    return x / np.abs(x).max()


def bate(d, modos, queda):
    q = t(d)
    return sum(a * np.sin(2 * np.pi * f * q) * np.exp(-q * queda * (f / modos[0][0]) ** 0.5) for f, a in modos) * np.minimum(1, q / 0.0012)


def poe(y, x, em, vol):
    i = int(em * SR)
    y[i:i + len(x)] += x[:len(y) - i] * vol


def sino(d, sobe=0.3):
    q = np.linspace(0, 1, int(d * SR))
    return np.where(q < sobe, np.sin(q / sobe * np.pi / 2) ** 2, np.cos((q - sobe) / (1 - sobe) * np.pi / 2) ** 2)


def motor(d, f):
    q = t(d)
    w = 1 + 0.012 * np.sin(2 * np.pi * 5.1 * q)
    fase = 2 * np.pi * np.cumsum(f * w) / SR
    return np.sin(fase) + 0.45 * np.sin(2 * fase) + 0.18 * np.sin(3 * fase) + 0.25 * ruido(d, 120, 600)


def salva(nome, x, vol):
    y = (x / np.abs(x).max() * vol).astype(np.float32)
    with sf.SoundFile(os.path.join(OUT, nome + "_0.ogg"), "w", SR, 1, format="OGG", subtype="VORBIS") as f:
        for k in range(0, len(y), 8192):
            f.write(y[k:k + 8192])
    S = np.abs(np.fft.rfft(y)) ** 2
    print(nome, "%.2f s" % (len(y) / SR), "90%% da energia ate %d Hz" % np.fft.rfftfreq(len(y), 1 / SR)[np.searchsorted(S.cumsum() / S.sum(), 0.9)])


# fita entrando: plástico raspando de leve, motorzinho puxando e o "tump" de assentar
y = np.zeros(int(1.35 * SR))
poe(y, ruido(0.3, 250, 1500) * sino(0.3, 0.6), 0.02, 0.28)
poe(y, bate(0.14, [(310, 1), (720, 0.4)], 45), 0.27, 0.3)
poe(y, motor(0.6, 82) * sino(0.6, 0.25), 0.36, 0.16)
poe(y, bate(0.3, [(118, 1), (240, 0.55), (610, 0.2)], 20), 0.92, 0.75)
salva("fita_entra", y, 0.5)
# fita saindo: o mesmo ao contrário
y = np.zeros(int(1.0 * SR))
poe(y, bate(0.2, [(150, 1), (330, 0.5)], 28), 0.0, 0.5)
poe(y, motor(0.42, 92) * sino(0.42, 0.3), 0.08, 0.16)
poe(y, ruido(0.26, 250, 1400) * sino(0.26, 0.4), 0.3, 0.26)
poe(y, bate(0.2, [(210, 1), (470, 0.4)], 32), 0.53, 0.5)
salva("fita_sai", y, 0.45)
# rebobinando: um ronronar baixinho, emendado
d, e = 5.0, 0.6
x = motor(d + e, 74) * 0.5 + 0.5 * ruido(d + e, 90, 420)
k = int(e * SR)
n = len(x) - k
r = np.sqrt(np.linspace(0, 1, k))
y = x[:n].copy()
y[:k] = y[:k] * r + x[n:n + k] * r[::-1]
salva("rebobina", y, 0.3)
# televisão: relé macio e o tubo acordando
y = np.zeros(int(0.5 * SR))
poe(y, bate(0.2, [(170, 1), (390, 0.4), (900, 0.12)], 30), 0.0, 0.8)
q = t(0.42)
poe(y, np.sin(2 * np.pi * 120 * q) * sino(0.42, 0.25), 0.04, 0.16)
salva("tv", y, 0.42)
# botão de borracha do controle: aperta e solta
y = np.zeros(int(0.14 * SR))
poe(y, bate(0.06, [(420, 1), (980, 0.35)], 95), 0.0, 0.7)
poe(y, bate(0.05, [(560, 1), (1250, 0.3)], 120), 0.065, 0.32)
salva("controle_tv", y, 0.45)
