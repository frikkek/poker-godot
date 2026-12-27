"""Sons próprios (sintetizados) da keytar e da bateria de pads, e o violão gravado (FreePats, CC0).
  python tools/gerar_lead_pads.py [pasta dos FLAC do violão]
Saída: poker/assets/instrumentos/keytar|bateria|violao/<nota midi>.ogg. A keytar é um lead de ondas serra com
filtro que abre; de 1 s a 3 s o som se repete sem emenda (o jogo repete enquanto a tecla está apertada).
  python tools/gerar_lead_pads.py keytar   → só os outros sons da keytar (keytar_mono, _baixo, _pad, _eletrico)."""
import os, re, sys
import numpy as np
import soundfile as sf
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEST = os.path.join(RAIZ, "poker", "assets", "instrumentos")
SR = 32000
rng = np.random.default_rng(7)


def grava(inst, nota, x, pico=0.8, rms=None):
    os.makedirs(os.path.join(DEST, inst), exist_ok=True)
    x = x / (np.abs(x).max() + 1e-9) * pico if rms is None else np.tanh(x / (np.sqrt((x[:SR] ** 2).mean()) + 1e-9) * rms / 0.9) * 0.9
    sf.write(os.path.join(DEST, inst, "%d.ogg" % nota), x.astype("float32"), SR, format="OGG", subtype="VORBIS")


def lead(nota):
    n = SR * 3
    t = np.arange(n) / SR
    f = 440 * 2 ** ((nota - 69) / 12)
    x = np.zeros(n)
    corte = 900 + 1.6 * f
    env = 1 + 3.2 * np.exp(-t / 0.16) * (1 - np.exp(-t / 0.006)) + 1.1   # o filtro abre no ataque e assenta
    env = np.where(t > 1, env[SR], env)
    for desaf, g in ((-0.0065, 0.5), (-0.0025, 0.8), (0.0, 1.0), (0.003, 0.8), (0.007, 0.5), (-0.5, 0.55)):   # cinco serras e uma oitava abaixo
        f0 = round(f * (1 + desaf) * 2) / 2   # múltiplo de 0,5 Hz: 2 s fecham o ciclo certinho
        k = 1
        fase = rng.uniform(0, 1)
        while f0 * k < SR * 0.45 and k < 90:
            r = f0 * k / (corte * env)
            ganho = 1 / np.sqrt(1 + r ** 6) * (1 + 0.9 * np.exp(-((r - 0.9) / 0.25) ** 2))   # filtro com um biquinho de ressonância
            x += g * np.sin(2 * np.pi * (f0 * k * t + fase * k)) / k * ganho * (1.0 if k % 2 or desaf != -0.5 else 0.3)
            k += 1
    x = np.tanh(x * 0.42) * np.minimum(1, t / 0.004)
    return x


def ruido(n): return rng.standard_normal(n)


def filtra(x, lo=None, hi=None):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR)
    if lo: X *= 1 / np.sqrt(1 + (lo / np.maximum(f, 1)) ** 6)
    if hi: X *= 1 / np.sqrt(1 + (f / hi) ** 6)
    return np.fft.irfft(X, len(x))


def tom(f0, f1, queda, dur, t60, clique=0.0):
    t = np.arange(int(SR * dur)) / SR
    f = f1 + (f0 - f1) * np.exp(-t / queda)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 6.9 / t60)
    if clique: x[:200] += ruido(200) * np.linspace(clique, 0, 200)
    return x


def metal(freqs, dur, t60, lo):
    t = np.arange(int(SR * dur)) / SR
    x = sum(np.sign(np.sin(2 * np.pi * f * t + i)) for i, f in enumerate(freqs)) + ruido(len(t)) * 2.2
    return filtra(x, lo) * np.exp(-t * 6.9 / t60)


def pads():
    e = lambda x, t60: x * np.exp(-np.arange(len(x)) / SR * 6.9 / t60)
    MET = [263, 400, 421, 474, 587, 845]
    alto = [m * 9.1 for m in MET]
    caixa = tom(330, 185, 0.02, 0.4, 0.22) * 0.8 + e(filtra(ruido(int(SR * 0.4)), 1400, 9500), 0.26) * 0.55
    palma = np.zeros(int(SR * 0.45))
    for d, g in ((0, 0.7), (0.011, 0.8), (0.023, 1.0)):
        i = int(d * SR); r = e(filtra(ruido(len(palma) - i), 900, 5200), 0.05 if d < 0.02 else 0.3); palma[i:] += r * g
    sino = tom(562, 562, 1, 0.5, 0.4) + tom(845, 845, 1, 0.5, 0.35) * 0.8
    voz_t = np.arange(int(SR * 0.4)) / SR
    glote = sum(np.sin(2 * np.pi * np.cumsum((190 + 60 * np.exp(-voz_t / 0.05)) * k) / SR) / k * (np.exp(-((190 * k - 620) / 260) ** 2) + 0.7 * np.exp(-((190 * k - 1700) / 380) ** 2) + 0.05) for k in range(1, 30))
    tamb = e(filtra(ruido(int(SR * 0.2)), 2500, 9000), 0.07) * 0.6 + tom(900, 640, 0.01, 0.2, 0.1)
    cuica_t = np.arange(int(SR * 0.42)) / SR
    cuica = np.sin(2 * np.pi * np.cumsum(420 + 380 * np.sin(np.pi * cuica_t / 0.42) ** 2) / SR + 0.8 * np.sin(2 * np.pi * np.cumsum(210 + 190 * np.sin(np.pi * cuica_t / 0.42) ** 2) / SR)) * np.sin(np.pi * cuica_t / 0.42) ** 0.5
    # de baixo para cima, como numa caixinha de batidas: 4 fileiras de 4
    L = [np.tanh(tom(170, 48, 0.035, 0.6, 0.42, 0.5) * 2.2), np.tanh(caixa * 1.6), metal(alto, 0.12, 0.055, 7000), metal(alto, 0.6, 0.42, 6500),
         palma, tom(210, 95, 0.05, 0.6, 0.4, 0.2), tom(290, 140, 0.05, 0.5, 0.35, 0.2), tom(390, 200, 0.045, 0.45, 0.3, 0.2),
         tom(1750, 1650, 0.01, 0.12, 0.05, 0.3), sino, metal([m * 11.3 for m in MET], 2.4, 2.1, 3600), metal([m * 6.4 for m in MET], 1.8, 1.7, 5200) * 0.6 + np.pad(tom(3150, 3140, 0.1, 1.0, 0.9) * 2.2, (0, int(SR * 1.8) - SR)),
         np.tanh(tom(110, 41, 0.05, 1.5, 1.5, 0.2) * 1.8), tamb, cuica, glote * np.minimum(1, voz_t / 0.012) * np.exp(-voz_t * 9)]
    pico = [0.95, 0.8, 0.42, 0.42, 0.7, 0.85, 0.8, 0.75, 0.55, 0.45, 0.5, 0.4, 0.9, 0.6, 0.6, 0.65]
    for i, x in enumerate(L):
        x = x.copy(); f = min(len(x), 400); x[-f:] *= np.linspace(1, 0, f)
        grava("bateria", 36 + i, x, pico[i])


def violao(orig):
    S = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
    for f in sorted(os.listdir(orig)):
        l, s, o = re.match(r"([A-G])(#?)(\d)", f).groups()
        nota = S[l] + len(s) + 12 * (int(o) + 1)
        if not s and l in "DGB" or (l + s) in ("F", ) or nota in (40, 43):   # uma gravação a cada 2 ou 3 notas basta
            x, sr = sf.read(os.path.join(orig, f), always_2d=True); x = x.mean(axis=1)
            i = max(0, int(np.argmax(np.abs(x) > np.abs(x).max() * 0.03)) - 60); x = x[i:i + int(sr * 4.5)]
            x = np.interp(np.arange(int(len(x) * SR / sr)) * sr / SR, np.arange(len(x)), x)
            k = min(len(x), SR // 2); x[-k:] *= np.linspace(1, 0, k) ** 1.5
            grava("violao", nota, x, rms=0.12); print("violao", f, nota, round(len(x) / SR, 1))


def camadas(nota, corte, serras, oitavas=(), pulso=0.0):
    """Ondas somadas harmônico a harmônico (sem chiado), com filtro que acompanha o tempo. 2 s fecham o ciclo certinho."""
    n = SR * 3
    t = np.arange(n) / SR
    f = 440 * 2 ** ((nota - 69) / 12)
    env = corte(t, f)
    env = np.where(t > 1, env[SR], env)
    sorte = np.random.default_rng(nota)
    x = np.zeros(n)
    for desaf, g, impar in [(d, g, False) for d, g in serras] + [(o, g, True) for o, g in oitavas]:
        f0 = round(f * (1 + desaf) * 2) / 2
        fase, k = sorte.uniform(0, 1), 1
        while f0 * k < SR * 0.42 and k < 80:
            if not impar or k % 2:
                q = f0 * k / env
                x += g * np.sin(2 * np.pi * (f0 * k * t + fase * k)) / k / np.sqrt(1 + q ** 8) * (1 + pulso * np.exp(-((q - 0.9) / 0.25) ** 2))
            k += 1
    return x, t


def sons_keytar():
    """Mono: lead redondo para deslizar de nota em nota. Todos passam por um corte de agudos, para não furar o ouvido."""
    for n in range(24, 103, 6):
        x, t = camadas(n, lambda t, f: 700 + 1.5 * f + (900 + 1.2 * f) * np.exp(-t / 0.13), [(-0.003, 0.7), (0.0, 1.0), (0.0035, 0.7)], [(-0.5, 0.5)], 0.7)
        x = filtra(np.concatenate([x, np.zeros(SR // 4)]), None, 3600)[:len(t)]
        grava("keytar_mono", n, np.tanh(x * 0.45) * np.minimum(1, t / 0.006), rms=0.12)
        x, t = camadas(n, lambda t, f: 260 + 1.1 * f + 1500 * np.exp(-t / 0.09), [(0.0, 1.0), (0.004, 0.5)], [(0.0, 0.8), (-0.5, 0.7)], 1.2)
        grava("keytar_baixo", n, np.tanh(x * 0.6) * np.minimum(1, t / 0.003), rms=0.15)
        x, t = camadas(n, lambda t, f: (500 + 1.2 * f) * (0.45 + 0.75 * np.minimum(1, t / 0.7)), [(d, 1.0) for d in (-0.009, -0.005, -0.002, 0.002, 0.006, 0.01)], [(-0.5, 0.35)])
        grava("keytar_pad", n, x * np.minimum(1, t / 0.28) ** 1.4, rms=0.11)
        t = np.arange(int(SR * 3.4)) / SR   # piano elétrico: sino por cima que some logo, corpo que demora
        f = 440 * 2 ** ((n - 69) / 12)
        dur = 1.5 * 2 ** ((60 - n) / 30)
        x = np.sin(2 * np.pi * f * t + 1.1 * np.exp(-t / (dur * 0.45)) * np.sin(2 * np.pi * f * t) + 0.45 * np.exp(-t / 0.12) * np.sin(2 * np.pi * min(f * 14, 6000) * t) * (f < 900))
        x = filtra(np.concatenate([x * np.exp(-t / dur), np.zeros(SR // 4)]), None, 5200)[:len(t)] * np.minimum(1, t / 0.002)
        x[-SR // 4:] *= np.linspace(1, 0, SR // 4)
        grava("keytar_eletrico", n, x, 0.75)


if "keytar" in sys.argv[1:]:
    sons_keytar()
    sys.exit()
for f in os.listdir(os.path.join(DEST, "keytar")):   # as gravações antigas (outro timbre) saem
    if f.endswith((".ogg", ".ogg.import")) and int(f.split(".")[0]) % 6:
        os.remove(os.path.join(DEST, "keytar", f))
for n in range(24, 103, 6):
    grava("keytar", n, lead(n), rms=0.12)
pads()
if len(sys.argv) > 1:
    violao(sys.argv[1])
print("ok")
