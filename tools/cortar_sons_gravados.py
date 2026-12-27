"""Corta os sons gravados de verdade (todos CC0) que o jogo usa: tiros, descarga, torneira e grilos.
Uso: python tools/cortar_sons_gravados.py <pasta com os pacotes baixados>   →  poker/assets/sons/*.ogg
Pacotes (ver CREDITOS_SONS.md): The Free Firearm Sound Library, Various Sound Effects e crickets ambient noise."""
import glob
import os
import sys
import numpy as np
import soundfile as sf

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "poker", "assets", "sons")
PASTA = sys.argv[1]


def abre(nome):
    x, r = sf.read(glob.glob(os.path.join(PASTA, "**", nome), recursive=True)[0])
    x = x if x.ndim == 1 else x.mean(1)
    n = int(len(x) * SR / r)
    f = np.fft.rfft(x)   # muda a taxa pelo espectro (sem chiado)
    y = np.zeros(n // 2 + 1, complex)
    k = min(len(f), len(y))
    y[:k] = f[:k]
    return np.fft.irfft(y, n) * n / len(x)


def filtra(x, a=0.0, b=1e9):
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(np.fft.rfft(x) / (1 + (a / np.maximum(f, 1)) ** 4) / (1 + (np.maximum(f, 1) / b) ** 4), len(x))


def salva(nome, x, vol):
    y = (x / np.abs(x).max() * vol).astype(np.float32)
    with sf.SoundFile(os.path.join(OUT, nome + ".ogg"), "w", SR, 1, format="OGG", subtype="VORBIS") as f:   # em pedaços: som longo de uma vez derruba o codificador
        for k in range(0, len(y), 8192):
            f.write(y[k:k + 8192])
    print(nome, round(len(x) / SR, 2), "s, força %.3f" % np.sqrt(np.mean((x / np.abs(x).max() * vol) ** 2)))


def tiro(nome, arq, em, dur, corpo, soco):
    """Recorta um disparo; o estalo da gravação é muito mais alto que o resto, então aperta para o corpo e o eco aparecerem."""
    x = abre(arq)
    i = int(em * SR) - 2000
    i += int(np.argmax(np.abs(x[i:i + 6000]) > np.abs(x[i:i + 6000]).max() * 0.25))
    y = filtra(x[i - 90:i - 90 + int(dur * SR)], 35)
    y /= np.abs(y).max()
    env = np.sqrt(np.convolve(y * y, np.ones(441) / 441, "same"))
    y *= (np.maximum(env, 0.004) / env.max()) ** -corpo
    y = np.tanh(y / np.abs(y).max() * 3.2)
    t = np.arange(len(y)) / SR
    y += soco * np.sin(2 * np.pi * (45 * t + 95 * (1 - np.exp(-t * 30)) / 30)) * np.exp(-t * 11)   # o soco grave que o microfone não pega
    y *= np.minimum(1, t / 0.0015) * np.clip((dur - t) / (dur * 0.6), 0, 1) ** 1.6
    salva(nome, y, 0.95)


def volta(x, seg):
    """Emenda o fim no começo para tocar sem parar."""
    n = int(seg * SR)
    r = np.sqrt(np.linspace(0, 1, n))
    y = x[:-n].copy()
    y[:n] = y[:n] * r + x[-n:] * r[::-1]
    return y


tiro("tiro_0", "B_16P.wav", 0.60, 1.3, 0.35, 0.35)
tiro("tiro_1", "B_16P.wav", 5.97, 1.3, 0.35, 0.35)
tiro("tiro_2", "B_24P.wav", 6.73, 1.3, 0.35, 0.35)
tiro("escopeta_0", "K_17P.wav", 0.90, 1.9, 0.5, 0.7)
tiro("escopeta_1", "N_26P.wav", 0.78, 1.9, 0.5, 0.7)
tiro("escopeta_2", "K_17P.wav", 7.05, 1.9, 0.5, 0.7)
d = filtra(abre("toilet_flush.wav"), 60, 11000)
salva("descarga_0", d * np.minimum(1, (len(d) - np.arange(len(d))) / SR / 0.6), 0.8)
t = filtra(abre("tap_water.wav"), 120, 12000)
salva("torneira_0", volta(t[int(0.5 * SR):-int(0.4 * SR)], 0.5), 0.85)
g = filtra(abre("crickets-oneloop.mp3") if glob.glob(os.path.join(PASTA, "**", "crickets-oneloop.mp3"), recursive=True) else abre("g.mp3"), 700)
salva("grilos_0", volta(g[:int(14 * SR)], 1.0), 0.5)
