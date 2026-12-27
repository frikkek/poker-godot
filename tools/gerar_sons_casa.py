"""Sons da casa (água, descarga, fogo, porta, televisão, bolha...), feitos por conta própria com ruído filtrado: livres (CC0).
Uso: python tools/gerar_sons_casa.py   →  poker/assets/sons/<nome>_0.ogg"""
import os
import numpy as np
import soundfile as sf

SR = 32000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "poker", "assets", "sons")
R = np.random.default_rng(7)


def banda(n, a, b, suave=0.25):
    """Ruído só entre a e b Hz (bordas suaves)."""
    f = np.fft.rfftfreq(n, 1 / SR)
    s = np.fft.rfft(R.standard_normal(n))
    s *= 1 / (1 + (a / np.maximum(f, 1)) ** (2 / suave)) / (1 + (np.maximum(f, 1) / b) ** (2 / suave))
    x = np.fft.irfft(s, n)
    return x / np.abs(x).max()


def env(n, *pts):
    t, v = zip(*pts)
    return np.interp(np.arange(n) / SR, t, v)


def volta(x, k=0.25):
    """Emenda o fim no começo: vira laço sem clique."""
    m = int(SR * k)
    r = np.linspace(0, 1, m)
    y = x[:-m].copy()
    y[:m] = y[:m] * np.sqrt(r) + x[-m:] * np.sqrt(1 - r)
    return y


def bolhas(n, q, a, b):
    x = np.zeros(n)
    for _ in range(q):
        i, f, d = R.integers(0, n - 4000), R.uniform(a, b), R.uniform(0.015, 0.06)
        k = np.arange(int(SR * d * 3))
        k = k[: n - i]
        x[i:i + len(k)] += R.uniform(0.2, 1) * np.sin(2 * np.pi * f * (k / SR) * (1 + 3 * k / SR)) * np.exp(-k / SR / d)
    return x / np.abs(x).max()


def estalos(n, q, d0, d1):
    x = np.zeros(n)
    for _ in range(q):
        i = R.integers(0, n - 3000)
        k = np.arange(int(SR * 0.03))
        x[i:i + len(k)] += R.uniform(0.1, 1) ** 2 * R.standard_normal(len(k)) * np.exp(-k / SR / R.uniform(d0, d1))
    return x / np.abs(x).max()


def salva(nome, x, vol=0.8):
    x = x / np.abs(x).max() * vol
    sf.write(os.path.join(OUT, nome + "_0.ogg"), x.astype(np.float32), SR, format="OGG", subtype="VORBIS")
    print(nome, round(len(x) / SR, 1), "s")


n = int(SR * 4.5)
salva("descarga", (banda(n, 180, 2600) * env(n, (0, 0), (0.08, 1), (1.4, 0.85), (2.4, 0.3), (3.2, 0.08), (4.5, 0)) + 0.45 * bolhas(n, 140, 160, 520) * env(n, (0, 0), (0.5, 0.4), (2.2, 1), (3.0, 0.5), (4.2, 0))))
n = int(SR * 3.25)
salva("torneira", volta(banda(n, 900, 6500) + 0.5 * banda(n, 250, 900) + 0.3 * bolhas(n, 160, 500, 1500)), 0.5)
salva("chuveiro", volta(banda(n, 1600, 9500) + 0.35 * estalos(n, 900, 0.001, 0.004) + 0.2 * banda(n, 200, 800)), 0.5)
salva("lareira", volta(0.5 * banda(n, 60, 420) + 0.9 * estalos(n, 46, 0.001, 0.008) + 0.15 * banda(n, 1500, 5000)), 0.6)
salva("fritura", volta(0.5 * banda(n, 2500, 9000) + 0.8 * estalos(n, 260, 0.0006, 0.003)), 0.5)
n = int(SR * 0.7)
t = np.arange(n) / SR
f = 260 + 120 * np.sin(2 * np.pi * 2.1 * t) + 60 * t
fase = 2 * np.pi * np.cumsum(f) / SR
# (porta: agora em tools/gerar_sons_porta.py)
# (porta: agora em tools/gerar_sons_porta.py)
n = int(SR * 0.35)
salva("geladeira", banda(n, 70, 500) * env(n, (0, 1), (0.05, 0.5), (0.35, 0)) + 0.4 * banda(n, 1500, 5000) * env(n, (0, 0.8), (0.03, 0.1), (0.35, 0)), 0.7)
n = int(SR * 0.6)
salva("tv", banda(n, 1200, 9000) * env(n, (0, 0.2), (0.02, 1), (0.35, 0.6), (0.6, 0)), 0.35)
n = int(SR * 0.5)
t = np.arange(n) / SR
salva("chama", banda(n, 80, 1800) * env(n, (0, 0), (0.06, 1), (0.2, 0.5), (0.5, 0)), 0.6)
n = int(SR * 0.25)
t = np.arange(n) / SR
salva("lata", sum(a * np.sin(2 * np.pi * fr * t) * np.exp(-t * d) for a, fr, d in ((1, 1130, 26), (0.8, 2470, 34), (0.6, 3910, 40), (0.4, 5630, 55))) + 0.3 * banda(n, 2000, 8000) * np.exp(-t * 90), 0.7)
n = int(SR * 0.22)
t = np.arange(n) / SR
salva("madeira", (np.sin(2 * np.pi * 210 * t) * np.exp(-t * 38) + 0.7 * np.sin(2 * np.pi * 540 * t) * np.exp(-t * 60) + 0.5 * banda(n, 400, 3000) * np.exp(-t * 80)), 0.8)
n = int(SR * 0.09)
t = np.arange(n) / SR
salva("clique", (banda(n, 1800, 7000) * np.exp(-t * 160) + 0.5 * np.sin(2 * np.pi * 900 * t) * np.exp(-t * 120)), 0.7)
n = int(SR * 0.75)
t = np.arange(n) / SR
salva("tambor", estalos(n, 1, 0.002, 0.003) * 0 + sum(np.where(t > a, banda(n, 1500, 7000) * np.exp(-np.maximum(0, t - a) * 170), 0) for a in np.cumsum(np.linspace(0.025, 0.12, 9))), 0.6)


# ---- celular flip e joguinhos
def bipe(notas, vol=1.0, brilho=0.35):
    """[(frequência, segundos)...] num timbre de celular antigo (0 = pausa)."""
    p = []
    for f, d in notas:
        t = np.arange(int(SR * d)) / SR
        s = np.sin(2 * np.pi * f * t) + brilho * np.sin(6 * np.pi * f * t) + brilho * 0.5 * np.sin(10 * np.pi * f * t) if f else np.zeros(len(t))
        p.append(s * np.minimum(1, t * 220) * np.minimum(1, (d - t) * 90) * vol)
    return np.concatenate(p)


def m(n):
    return 440 * 2 ** ((n - 69) / 12) if n else 0


salva("cel_toque", bipe([(m(x), d) for x, d in ((79, .11), (83, .11), (86, .11), (91, .2), (0, .05), (88, .11), (86, .11), (83, .2), (0, .08), (76, .11), (79, .11), (83, .11), (88, .2), (0, .05), (86, .11), (83, .11), (79, .26), (0, .7))]), 0.5)
t = np.arange(int(SR * 3.0)) / SR
salva("cel_chamando", np.sin(2 * np.pi * 425 * t) * np.interp(t, [0, 0.01, 1.0, 1.02, 3], [0, 1, 1, 0, 0]), 0.35)
salva("cel_sms", bipe([(m(88), .07), (m(93), .07), (0, .05), (m(93), .07), (m(100), .16)]), 0.5)
salva("cel_tecla", bipe([(1320, .035)], brilho=0.15), 0.5)
salva("cel_fim", bipe([(480, .16), (0, .1), (480, .16), (0, .1), (480, .2)]), 0.4)
salva("cel_linha", bipe([(m(x), .055) for x in (76, 79, 83, 88, 91)]), 0.5)
salva("cel_come", bipe([(m(76), .04), (m(83), .07)]), 0.5)
salva("cel_perdeu", bipe([(m(72), .14), (m(68), .14), (m(64), .14), (m(59), .34)]), 0.5)
# ---- obturador da câmera: cortina abre, fecha, e a mola do filme
n = int(SR * 0.34)
t = np.arange(n) / SR
g = np.random.default_rng(7).normal(0, 1, n)
f = np.zeros(n)
for ini, forca, dur, tom in ((0.0, 1.0, 0.012, 2300), (0.012, 0.5, 0.02, 900), (0.085, 0.9, 0.014, 1900), (0.1, 0.45, 0.03, 700)):
    q = t - ini
    e = np.where(q >= 0, np.exp(-np.maximum(q, 0) / dur), 0)
    f += forca * e * (0.55 * g + 0.6 * np.sin(2 * np.pi * tom * q))
q = t - 0.13
f += np.where((q > 0) & (q < 0.17), 0.1 * g * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 95 * q))) * np.sin(np.pi * np.clip(q / 0.17, 0, 1)), 0)
salva("foto", f, 0.6)
