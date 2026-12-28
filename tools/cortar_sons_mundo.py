"""Passos por tipo de chão, armas do mata-mata, casa (chuveiro, lareira, fritura...), quebras, ossos e vozes de esqueleto:
gravações CC0 cortadas e na mesma régua de volume. As fontes estão em CREDITOS_SONS.md.
Uso: python tools/cortar_sons_mundo.py <pasta dos pacotes: bsb/ e oga/> <saída>   (saída normal: poker/assets/sons)"""
import glob
import os
import sys
import numpy as np
import soundfile as sf

SR = 44100
P, FORA = sys.argv[1], sys.argv[2]
rng = np.random.default_rng(3)


def abre(nome):
    """'0165' = BigSoundBank; o resto é um padrão dentro de oga/."""
    c = os.path.join(P, "bsb", nome + ".ogg") if nome[:4].isdigit() and len(nome) == 4 else glob.glob(os.path.join(P, "oga", nome), recursive=True)[0]
    x, r = sf.read(c, always_2d=True)
    x = x.mean(1)
    if r != SR:
        n = int(len(x) * SR / r)
        f = np.fft.rfft(x)
        y = np.zeros(n // 2 + 1, complex)
        k = min(len(f), len(y))
        y[:k] = f[:k]
        x = np.fft.irfft(y, n) * n / len(x)
    return x


def filtra(x, a=0.0, b=1e9):
    f = np.maximum(np.fft.rfftfreq(len(x), 1 / SR), 1)
    return np.fft.irfft(np.fft.rfft(x) / (1 + (a / f) ** 4) / (1 + (f / b) ** 4), len(x))


def corta(x, de=0.0, dura=9.0, a=50, b=1e9, entra=.003, sai=.05):
    x = abre(x) if isinstance(x, str) else x
    i = max(0, int((de - .015) * SR))
    y = filtra(x[max(0, i - SR // 4):i + int(dura * SR) + SR // 4], a, b)[min(i, SR // 4):][:int(dura * SR)]
    t = np.arange(len(y)) / SR
    return y * np.minimum(1, t / entra) * np.clip((t[-1] - t) / sai, 0, 1) ** 1.5


def aparado(x, limite=.02):
    """Tira o silêncio da frente."""
    x = abre(x) if isinstance(x, str) else x
    i = np.argmax(np.abs(x) > limite * np.abs(x).max())
    return x[max(0, i - 60):]


def salva(nome, x, forca=.1, teto=.8, apara=True):
    if apara and not nome.startswith("ar_"):   # toca na hora: sem silêncio na frente
        x = x[max(0, np.argmax(np.abs(x) > .1 * np.abs(x).max()) - 130):]
        x[:60] = x[:60] * np.linspace(0, 1, 60)
    n = int(SR * .03)
    q = np.sort([np.sqrt(np.mean(x[i:i + n] ** 2)) for i in range(0, max(len(x) - n, 1), n)])[-4:].mean() + 1e-9
    x = x * forca / q
    x = np.where(np.abs(x) > .6, np.sign(x) * (.6 + (teto - .6) * np.tanh((np.abs(x) - .6) / (teto - .6))), x).astype(np.float32)
    with sf.SoundFile(os.path.join(FORA, nome + ".ogg"), "w", SR, 1, format="OGG", subtype="VORBIS") as f:
        for k in range(0, len(x), 8192):
            f.write(x[k:k + 8192])


def laco(nome, x, forca, une=.6):
    """Emenda o fim no começo."""
    n = int(une * SR)
    c = np.sqrt(np.linspace(0, 1, n))
    y = x[:-n].copy()
    y[:n] = y[:n] * c + x[-n:] * c[::-1]
    salva(nome, y, forca, apara=False)


def serie(nome, fonte, tempos, dura, forca, **k):
    x = abre(fonte)
    for i, t in enumerate(tempos):
        salva("%s_%d" % (nome, i), corta(x, t, dura, **k), forca)


os.makedirs(FORA, exist_ok=True)
# ---- passos
MAD = [1.12, 1.74, 2.36, 2.96, 3.58, 4.22, 4.86, 6.14]
serie("passo_madeira", "0165", MAD, .3, .06, a=70)
serie("passo_tapete", "0165", MAD[:6], .26, .05, a=60, b=750)
serie("passo_piso", "0514", [.42, 1.12, 2.52, 3.22, 4.66, 6.06], .28, .05, a=90, b=6000)
serie("passo_grama", "1253", [5.04, 10.92, 11.98, 12.52, 14.6, 19.54], .34, .045, a=120, b=9000)
for i, q in enumerate(["L1", "L2", "L3", "R1", "R2", "R3"]):
    salva("passo_pedra_%d" % i, corta("passos1/X/*/ogg/*Stone%s.ogg" % q, .015, .33, b=7000), .055)
    salva("passo_areia_%d" % i, corta("passos1/X/*/ogg/*Sand%s.ogg" % q, .015, .33, b=8000), .05)
for i, q in enumerate(["01", "02", "03"]):
    salva("passo_agua_%d" % i, corta("cem2/X/**/*footstep_wet_%s.ogg" % q, .015, .4), .06)
# ---- armas do mata-mata
def tiros(nome, lista, dura, forca, **k):
    for i, (f, t) in enumerate(lista):
        salva("%s_%d" % (nome, i), corta("fogo/X/**/%s.wav" % f, t, dura, a=45, sai=dura * .6, **k), forca)


tiros("tiro_costureira", [("G_20P", .34), ("G_31P", .31), ("G_31P", 3.5), ("G_31P", 6.72)], .42, .17)
tiros("tiro_fuzil", [("C_28P", .61), ("C_28P", 3.25), ("C_28P", 6.02), ("C_28P", 9.15)], .85, .2)
tiros("tiro_olheiro", [("W_29P", .57), ("W_24P", .75), ("E_18P", .38)], 1.9, .22)
salva("pente_sai_0", corta("rel3/a.wav", 1.0, .16), .09)
salva("pente_sai_1", corta("rel1/X/*1.ogg", .27, .2), .09)
salva("pente_entra_0", corta("rel3/a.wav", 1.16, .3), .11)
salva("pente_entra_1", corta("rel1/X/*1.ogg", .51, .4), .11)
salva("ferrolho_0", corta("1988", .24, .5), .1)
salva("ferrolho_1", corta("1989", .28, .4), .1)
salva("ferrolho_olheiro_0", corta("rel2/X/**/Rack.mp3", .5, .6), .1)
salva("capsula_0", corta("1357", .05, .6, a=300), .04)
salva("capsula_1", corta("1359", .05, .6, a=300), .04)
salva("sem_bala_0", corta("1990", .34, .2, a=200), .07)
# armas abrindo e fechando: gravadas no lugar das feitas por código
salva("abre_arma_0", corta("rel1/X/*2.ogg", .21, .4), .1)
salva("fecha_arma_0", corta("rel1/X/*2.ogg", .99, .35), .12)
salva("cartucho_0", corta("rel2/X/**/Subsequent Shells.mp3", .66, .5), .08)
salva("tambor_0", corta("rel1/X/*2.ogg", .69, .3, a=200), .08)
salva("explosao_0", corta(aparado("expl/e.wav"), 0, .97, a=30, sai=.5), .24)
# ---- impactos por material (tiros, garrafas, coisas jogadas)
for i in range(3):
    salva("bate_madeira_%d" % i, corta("quebra/X/**/*wood_hit_0%d.ogg" % (i + 1), .01, .35), .1)
    salva("quebra_madeira_%d" % i, corta("quebra/X/**/*wood_breaking_0%d.ogg" % (i + 1), .0, .5), .1)
for i in range(4):
    salva("bate_metal_%d" % i, corta("quebra/X/**/*metal_hit_0%d.ogg" % (i + 1), .0, .5), .09)
    salva("bate_pedra_%d" % i, corta("quebra/X/**/*rock_falling_0%d.ogg" % (i + 1), .0, .5), .08)
for i, n in enumerate(["01", "03", "04", "05", "06"]):   # vidro_0 já existe
    salva("vidro_%d" % (i + 1), corta("quebra/X/**/*glass_breaking_%s.ogg" % n, 0, .95), .12)
for i in range(3):
    salva("lata_cai_%d" % (i + 1), corta("quebra/X/**/*metal_falling_0%d.ogg" % (i + 3), 0, .45), .09)
    salva("madeira_%d" % i, corta("madmet/X/**/wood_hit_0%d.ogg" % (i + 1), 0, .5), .09)
    salva("lata_%d" % i, corta("cem2/X/**/*metal_0%d.ogg" % (i + 1), 0, .5), .09)
    salva("frigideira_%d" % i, corta("cem2/X/**/*metal_hit_01.ogg" if i == 0 else "quebra/X/**/*metal_hit_0%d.ogg" % (i + 4), 0, .8), .14)
for i in range(8):
    salva("moedas_%d" % (i + 1), corta(aparado("moedas/X/**/coin.%d.ogg" % (i + 1)), 0, .5), .07)
for i in range(6):
    salva("pancada_%d" % i, corta(aparado("socos/X/hits/hit%02d.mp3.flac" % (i * 3 + 1)), 0, .4), .13)
for i, (f, t) in enumerate([("0572", .14), ("0572", 1.18), ("0572", 3.54), ("0573", 1.42), ("0573", 4.78)]):
    salva("ar_%d" % i, corta(f, max(0, t - .1), .45, a=150, sai=.2, entra=.05), .06)
# ---- casa
laco("chuveiro_0", corta("0399", 5.0, 9.0, a=120, b=9000), .07)
laco("lareira_0", corta("0030", 8.0, 14.0, a=60), .06)
laco("fritura_0", corta("0144", 4.2, 7.0, a=200), .06)
salva("geladeira_0", corta("1158", 2.5, .7), .08)
salva("geladeira_1", corta("1158", 7.26, .7), .08)
salva("foto_0", corta("0308", .15, .75), .1)
salva("tv_0", corta("2134", .0, .4), .07)
salva("clique_0", corta("3061", .0, .22), .08)
for i, f in enumerate(["1113", "1114"]):
    salva("mordida_maca_%d" % i, corta(f, .56, .9), .09)
salva("mordida_maca_2", corta("3081", .84, .9), .09)
serie("tinido", "0487", [.16, .86, 2.4, 3.1, 4.72], .6, .07, a=300)
serie("cadeira", "0666", [5.72, 13.6, 17.9, 36.32], .55, .06, a=100)
# ---- esqueletos
for i in range(10):
    salva("osso_%d" % i, corta("rattle/X/**/%d.ogg" % i, 0, .15), .09)
for i, n in enumerate([1, 3, 6, 7, 8]):
    salva("osso_quebra_%d" % i, corta("deep/X/**/Deep Break %d.wav" % n, .05, .8), .13)
salva("ossos_caem_0", corta("skel/s1.wav", .1, 1.1), .12)
salva("ossos_caem_1", corta("skel/s1.wav", 2.1, 1.4), .12)
salva("ossos_caem_2", corta("skel/s2.wav", .1, 1.6), .12)
salva("ossos_caem_3", corta("bones/bones-2.wav", .3, .8), .12)
for i in range(8):
    salva("esqueleto_%d" % i, corta("vozes/X/*/zombieYell%d.wav" % (i + 1), 0, .6), .1)
for i in range(4):
    salva("esqueleto_morre_%d" % i, corta("vozes/X/*/zombieDeath%d.wav" % (i + 1), 0, .9), .11)
print(len(os.listdir(FORA)), "sons")
