"""Sons do porão do Pavio Curto: gravações CC0 do Freesound cortadas (os números estão em CREDITOS_SONS.md) e os aparelhos e a
música, feitos aqui por conta.   Uso: python tools/cortar_sons_porao.py <pasta com os <número>.ogg>   →  poker/assets/sons e musicas/porao"""
import os
import sys
import numpy as np
import soundfile as sf

SR = 44100
AQUI = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "poker", "assets")
PASTA = sys.argv[1]
rng = np.random.default_rng(5)


def abre(n):
    x, r = sf.read(os.path.join(PASTA, "%d.ogg" % n), always_2d=True)
    x = x.mean(1)
    if r != SR:
        x = np.interp(np.arange(int(len(x) * SR / r)) * r / SR, np.arange(len(x)), x)
    return x


def filtra(x, a=0.0, b=1e9):
    f = np.maximum(np.fft.rfftfreq(len(x), 1 / SR), 1)
    return np.fft.irfft(np.fft.rfft(x) / (1 + (a / f) ** 4) / (1 + (f / b) ** 4), len(x))


def corta(n, de, ate, a=60, entra=.004, sai=.08):
    y = filtra(abre(n), a)[int(de * SR):int(ate * SR)]
    t = np.arange(len(y)) / SR
    return y * np.minimum(1, t / entra) * np.clip((t[-1] - t) / sai, 0, 1)


def grava(cam, x, forca=.11, teto=.9):
    """Mesma régua de volume dos outros sons: média dos pedaços fortes."""
    m = x if x.ndim == 1 else x.mean(1)
    n = int(SR * .05)
    q = np.sort([np.sqrt(np.mean(m[i:i + n] ** 2)) for i in range(0, len(m), n)])[-4:].mean() + 1e-9
    x = x * forca / q
    x = np.where(np.abs(x) > .6, np.sign(x) * (.6 + (teto - .6) * np.tanh((np.abs(x) - .6) / (teto - .6))), x).astype(np.float32)
    os.makedirs(os.path.dirname(cam), exist_ok=True)
    with sf.SoundFile(cam, "w", SR, 1 if x.ndim == 1 else 2, format="OGG", subtype="VORBIS") as f:
        for k in range(0, len(x), 8192):
            f.write(x[k:k + 8192])
    print(os.path.basename(cam), round(len(x) / SR, 2), "s")


def som(nome, x, forca=.11):
    grava(os.path.join(AQUI, "sons", nome + ".ogg"), x, forca)


def junta(*ps):
    """[(som, quando começa)] num só."""
    n = max(int(t * SR) + len(x) for x, t in ps)
    y = np.zeros(n)
    for x, t in ps:
        y[int(t * SR):int(t * SR) + len(x)] += x / (np.abs(x).max() + 1e-9)
    return y


def volta(x, seg):
    n = int(seg * SR)
    r = np.sqrt(np.linspace(0, 1, n))
    y = x[:-n].copy()
    y[:n] = y[:n] * r + x[-n:] * r[::-1]
    return y


def bip(f, dur, forma=.6):
    t = np.arange(int(dur * SR)) / SR
    return np.tanh(np.sin(2 * np.pi * f * t) * (1 + forma * 3)) * np.minimum(1, t / .003) * np.minimum(1, (dur - t) / .01)


# ---------------------------------------------------------------- gravados
som("serra_metal_0", corta(540143, .2, 1.75, 150), .12)
som("lata_abre_0", corta(689705, .42, 1.5, 120), .11)
som("gole_0", junta((corta(880847, .1, .7, 80), 0), (corta(873440, .85, 1.45, 80) * .8, .5), (corta(880847, .1, .7, 80), .95)), .1)
som("lata_cai_0", corta(548249, .12, 1.5, 100, .002, .3), .09)
som("isqueiro_0", junta((corta(463993, .4, .85, 120), 0), (corta(463993, .8, 1.5, 120), .42)), .09)
som("tragada_0", corta(853043, 6.4, 9.6, 90, .1, .8), .07)
som("comprimidos_0", corta(536419, 0, 1.5, 150), .08)
som("algema_0", junta((corta(666604, 1.0, 1.35, 200), 0), (corta(666604, 4.95, 5.9, 200, .004, .2), .3)), .12)
som("bomba_0", corta(387190, 0, .5, 70), .13)
som("bomba_1", corta(387190, 1.45, 1.98, 70), .13)
som("plastico_quebra_0", corta(686167, .3, .95, 120), .12)
som("botao_controle_0", corta(816116, .07, .4, 120), .1)
z = volta(filtra(abre(553529)[2 * SR:20 * SR], 30, 2600), 2.0)
t = np.arange(len(z)) / SR
z = z / np.abs(z).max() + .25 * np.sin(2 * np.pi * 50 * t) * (1 + .3 * np.sin(2 * np.pi * t / (len(z) / SR) * 3))
som("porao_zumbido_0", z, .06)
eco = np.zeros(int(1.6 * SR)); eco[0] = 1   # eco de lugar grande, para os barulhos de longe
for k in range(260):
    eco[int(rng.uniform(.02, 1.5) * SR)] += rng.normal() * .3 * np.exp(-3 * k / 260)
longe = lambda x: filtra(np.convolve(np.concatenate([x, np.zeros(SR)]), eco)[:len(x) + int(1.8 * SR)], 60, 2300)
g = filtra(abre(162116), 200)
som("porao_ruido_0", g[int(4.9 * SR):int(7.0 * SR)] * np.linspace(1, 0, int(7.0 * SR) - int(4.9 * SR)) ** .5, .05)
som("porao_ruido_1", g[int(8.0 * SR):int(10 * SR)] * np.linspace(1, 0, 10 * SR - 8 * SR) ** .5, .05)
som("porao_ruido_2", longe(corta(119468, .3, 2.6, 80, .1, .6)), .055)
som("porao_ruido_3", longe(corta(697748, 0, 2.0, 50, .002, .8)), .07)
som("porao_ruido_4", longe(corta(188202, 13.8, 15.8, 80, .2, .6)), .05)
b = np.sin(2 * np.pi * np.cumsum(70 * np.exp(-np.arange(SR) / SR * 9) + 34) / SR) * np.exp(-np.arange(SR) / SR * 6)
som("porao_ruido_5", longe(junta((b, 0), (b * .6, .38), (b * .5, .8))), .08)

# ---------------------------------------------------------------- aparelhos
t = np.arange(int(1.7 * SR)) / SR
f = 60 + 90 * t ** 1.5 + 700 * np.clip(t - 1.15, 0, .25)
zz = np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)) * .35 + np.sin(4 * np.pi * np.cumsum(f) / SR) * .4
inv = zz * np.minimum(1, t / .15) * np.clip((1.62 - t) / .2, 0, 1) * (.7 + .3 * np.sin(2 * np.pi * 13 * t))
for k in range(7):
    inv[int(k * .16 * SR):int(k * .16 * SR) + int(.05 * SR)] += bip(900 + k * 90, .05)[:int(.05 * SR)] * .5
inv = filtra(inv, 80, 5200)
c = corta(816116, .07, .3, 120)
inv[int(1.36 * SR):int(1.36 * SR) + len(c)] += c / np.abs(c).max() * 1.4
som("inversor_0", inv, .09)
som("controle_bip_0", junta((corta(816116, .07, .3, 120), 0), (bip(1480, .07) * .5, .12), (bip(1480, .07) * .5, .26), (bip(1100, .12) * .5, .4)), .07)
# voz do telefone: sílabas sem palavra nenhuma, num fio ruim
dur = 2.3
t = np.arange(int(dur * SR)) / SR
sil = np.zeros_like(t); q0 = .2
fo = [np.full_like(t, v) for v in (500., 1200., 2400.)]
while q0 < 2.0:
    d = rng.uniform(.1, .2)
    m = (t >= q0) & (t < q0 + d)
    sil[m] = np.sin(np.pi * (t[m] - q0) / d) ** .5 * rng.uniform(.6, 1)
    for k, (a, b2) in enumerate(((300, 800), (900, 2100), (2200, 2900))):
        fo[k][m] = rng.uniform(a, b2)
    q0 += d + rng.choice([.02, .03, .12])
f0 = 82 + 6 * np.sin(2 * np.pi * 1.3 * t)
gl = (np.cumsum(f0) / SR) % 1
fonte = (np.exp(-gl * 9) - .1) + rng.normal(0, .12, len(t))
v = np.zeros_like(t)
for k in range(3):   # ressonância que anda: tom puro modulado pela garganta
    v += np.sin(2 * np.pi * np.cumsum(fo[k]) / SR) * np.exp(-gl * 7) * (1, .7, .4)[k]
v = np.tanh((v + fonte * .25) * sil * 2.2) + rng.normal(0, .035, len(t)) + .05 * np.sin(2 * np.pi * 100 * t)
som("telefone_voz_0", filtra(filtra(v, 380, 2700), 380, 2700) * np.minimum(1, t / .05) * np.clip((dur - t) / .1, 0, 1), .075)
# injeção: chiado curto e coração disparado
t = np.arange(int(2.6 * SR)) / SR
inj = filtra(rng.normal(0, 1, len(t)), 2500, 9000) * np.exp(-((t - .12) / .07) ** 2) * 2
for q in np.cumsum(np.concatenate([[.35], np.linspace(.42, .3, 6)])):
    for a, g2 in ((0, 1), (.13, .7)):
        u = np.clip(t - q - a, 0, None)
        inj += np.where(u > 0, np.sin(2 * np.pi * (52 * u + 30 * (1 - np.exp(-u * 40)) / 40)) * np.exp(-u * 18) * g2, 0) * 1.6
som("injecao_0", inj, .12)

# ---------------------------------------------------------------- música: "Baixo da Escada", original. 112 bpm, ré frígio, baixo torto e lata
BPM, COMP = 112, 72
pas = 60 / BPM / 4
N = int(COMP * 16 * pas * SR) + SR * 2
mix = np.zeros((N, 2))


def nota(m):
    return 440 * 2 ** ((m - 69) / 12)


def poe(x, passo, vol, pan=0.0):
    i = int(passo * pas * SR)
    e = min(len(x), N - i)
    mix[i:i + e, 0] += x[:e] * vol * np.cos((pan + 1) * np.pi / 4)
    mix[i:i + e, 1] += x[:e] * vol * np.sin((pan + 1) * np.pi / 4)


def bumbo():
    t = np.arange(int(.42 * SR)) / SR
    return np.tanh(np.sin(2 * np.pi * (46 * t + 110 * (1 - np.exp(-t * 32)) / 32)) * np.exp(-t * 8) * 2.2)


def baixo(m, d, brilho):
    t = np.arange(int(d * SR)) / SR
    s = 2 * ((nota(m) * t) % 1) - 1 + .7 * np.sign(np.sin(2 * np.pi * nota(m) * 1.007 * t))
    env = np.exp(-t * 5)
    y = filtra(s, 0, 130 + brilho * 900) * env + filtra(s, 0, 130) * .8
    return np.tanh(y * 1.9) * np.minimum(1, t / .004) * np.clip((d - t) / .02, 0, 1)


def lata(f, d):
    t = np.arange(int(d * SR)) / SR
    return sum(np.sin(2 * np.pi * f * k * t + k) * np.exp(-t * (7 + i * 5)) for i, k in enumerate((1, 1.47, 2.09, 2.56, 3.9))) / 3 + filtra(rng.normal(0, 1, len(t)), 3000) * np.exp(-t * 60)


def chiado(d, a=6500):
    t = np.arange(int(d * SR)) / SR
    return filtra(rng.normal(0, 1, len(t)), a) * np.exp(-t * (5 / d))


def pad(ms, d):
    t = np.arange(int(d * SR)) / SR
    y = sum((2 * ((nota(m) * k * t + rng.random()) % 1) - 1) for m in ms for k in (.996, 1, 1.005))
    return filtra(y, 90, 620) * np.minimum(1, t / (d * .4)) * np.minimum(1, (d - t) / (d * .35)) / len(ms)


L1 = [26, None, None, 26, None, None, 38, None, 26, None, 27, None, None, 26, None, 33]
L2 = [26, None, None, 26, None, 29, None, None, 27, None, None, 27, None, 24, None, 25]
bb, ch, ca = bumbo(), chiado(.05), chiado(.22, 5000)
B = {(m, k): baixo(m, pas * 1.7, k / 4) for m in {x for x in L1 + L2 if x} for k in range(5)}
latas = [lata(f, .5) for f in (311, 415, 233, 620)]
for c in range(COMP):
    p0 = c * 16
    parte = c // 8                                  # 9 partes de 8 compassos
    calmo = parte in (0, 4, 8)
    if not calmo or c % 8 >= 4 and parte != 8:
        for k in (0, 4, 8, 12):
            poe(bb, p0 + k, .62)
        if c % 4 == 3:
            poe(bb, p0 + 14, .4)
    for k, m in enumerate(L2 if c % 4 == 3 else L1):
        if m and not (parte == 8 and c % 8 > 5):
            poe(B[m, int(2 + 2 * np.sin(c * .39 + k * .2)) if not calmo else 0], p0 + k, .3)
    if parte in (2, 3, 6, 7):
        for k in range(16):
            if k % 4 == 2 or rng.random() < .3:
                poe(ch, p0 + k + (.12 if k % 2 else 0), .1 + .05 * rng.random(), .3)
    if parte in (1, 2, 3, 5, 6, 7):
        poe(ca, p0 + 4, .16, -.1); poe(ca, p0 + 12, .16, -.1)
    if parte not in (0,) and c % 2:
        for k in ((3, 6, 11) if c % 4 == 1 else (3, 10, 13)):
            poe(latas[(k + c) % 4], p0 + k, .1, rng.uniform(-.8, .8))
    if c % 4 == 0:
        poe(pad([[50, 53, 57], [51, 55, 58], [50, 53, 56], [48, 51, 55]][c // 4 % 4], pas * 64), p0, .2 if calmo else .12, -.2)
    if parte in (3, 7) and c % 4 == 2:
        m = [62, 63, 60, 58][c // 4 % 4]
        for k, d in ((0, 0), (3, 1), (6, -2), (8, 0)):
            t = np.arange(int(pas * 3 * SR)) / SR
            f = nota(m + d) * (1 + .012 * np.sin(2 * np.pi * 5.5 * t))
            poe(filtra(np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)), 200, 1500) * np.exp(-t * 4), p0 + k, .09, .35)
d = int(pas * 3 * SR)                               # eco de fita
for k in range(1, 5):
    mix[d * k:] += filtra(mix[:-d * k, 0] if k % 2 else mix[:-d * k, 1], 300, 2400)[:, None] * .22 / k * np.array([1, .6] if k % 2 else [.6, 1])
t = np.arange(N) / SR
ond = t * SR + 26 * np.sin(2 * np.pi * .55 * t) + 5 * np.sin(2 * np.pi * 6.1 * t)     # fita cansada
mix = np.stack([np.interp(ond, np.arange(N), mix[:, k]) for k in (0, 1)], 1)
mix = np.stack([filtra(mix[:, k], 28, 7000) for k in (0, 1)], 1) + filtra(rng.normal(0, .006, N), 900, 6000)[:, None]
mix = np.tanh(mix * 1.15) * np.clip((t[-1] - t) / 3, 0, 1)[:, None] * np.minimum(1, t / .5)[:, None]
grava(os.path.join(AQUI, "musicas", "porao", "Baixo da Escada.ogg"), mix, .2)
