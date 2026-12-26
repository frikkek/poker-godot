"""Sons do jogo a partir de gravações de verdade, todas CC0 (domínio público). Lista e autores em CREDITOS_SONS.md.
Lê sons/cc0/*.ogg (Freesound) e sons/cc0/kenney/*.ogg, corta, iguala o volume e grava poker/assets/sons/<nome>_<n>.ogg.
Uso: vozes/kokoro/venv/Scripts/python.exe tools/gerar_sons.py"""
import glob
import os
import numpy as np
import soundfile as sf

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SRC, OUT = os.path.join(ROOT, "sons", "cc0"), os.path.join(ROOT, "poker", "assets", "sons")
os.makedirs(OUT, exist_ok=True)
for f in glob.glob(os.path.join(OUT, "*.ogg")):
    os.remove(f)
RATE = 44100


def load(name):
    a, r = sf.read(os.path.join(SRC, name + ".ogg"))
    a = a.mean(1) if a.ndim > 1 else a
    if r != RATE:
        a = np.interp(np.arange(0, len(a), r / RATE), np.arange(len(a)), a)
    return a


def band(a, lo=None, hi=None):
    f = np.fft.rfft(a)
    q = np.fft.rfftfreq(len(a), 1 / RATE)
    if lo:
        f *= 1 / (1 + (lo / np.maximum(q, 1)) ** 4)
    if hi:
        f *= 1 / (1 + (q / hi) ** 4)
    return np.fft.irfft(f, len(a))


def cut(a, t0, dur, fin=0.002, fout=0.03):
    s = a[int(max(t0, 0) * RATE):int((t0 + dur) * RATE)].copy()
    n, m = int(fin * RATE), min(int(fout * RATE), len(s))
    s[:n] *= np.linspace(0, 1, n)
    s[-m:] *= np.linspace(1, 0, m) ** 1.5
    return s


def save(name, k, s, peak=0.8):
    s = s / max(np.abs(s).max(), 1e-6) * peak
    with sf.SoundFile(os.path.join(OUT, "%s_%d.ogg" % (name, k)), "w", RATE, 1, format="OGG", subtype="VORBIS") as f:
        for i in range(0, len(s), 8192):   # em pedaços: de uma vez só o gravador de OGG trava com sons longos
            f.write(s[i:i + 8192].astype(np.float32))


def hits(name, src, times, dur, peak=0.8, pre=0.006, fout=0.05, **f):
    a = load(src)
    for k, t in enumerate(times):
        save(name, k, band(cut(a, t - pre, dur, fout=fout), **f) if f else cut(a, t - pre, dur, fout=fout), peak)


def loop(name, a, t0, dur, cross, peak):
    """Trecho que repete sem emenda: o fim é misturado com o começo."""
    n, c = int(dur * RATE), int(cross * RATE)
    raw = a[int(t0 * RATE):int(t0 * RATE) + n + c]
    s = raw[:n].copy()
    k = np.linspace(0, 1, c)
    s[:c] = raw[:c] * np.sqrt(k) + raw[n:n + c] * np.sqrt(1 - k)
    save(name, 0, s, peak)


def level(a, win=0.4):
    """Tira a queda de volume da gravação (a bolinha vai perdendo força): deixa o trecho plano."""
    n = int(win * RATE)
    c = np.concatenate([[0.0], np.cumsum(a ** 2)])   # média móvel rápida
    i = np.arange(len(a))
    lo, hi = np.maximum(i - n // 2, 0), np.minimum(i + n // 2, len(a))
    e = np.sqrt((c[hi] - c[lo]) / (hi - lo)) + 1e-4
    return a / e


# --- sinuca
hits("bola", "245397", [13.21, 14.73, 16.25, 17.77, 19.29, 22.98, 26.29, 29.59], 0.16)
hits("taco", "886454", [0.39, 2.92, 4.82], 0.24)
hits("abertura", "543482", [1.22], 0.9, fout=0.4)
hits("tabela", "245397", [36.61, 40.73], 0.2, peak=0.6, hi=900)
a = load("441857")
save("cacapa", 0, cut(a, 0.0, 0.72, fout=0.1))
save("cacapa", 1, cut(a, 0.28, 0.44, fout=0.1))
# --- roleta (gravada no cassino de Evian)
a = load("59194")
loop("roleta_rolando", level(band(a, lo=250), 0.25), 3.2, 4.0, 0.5, 0.55)
for k, t in enumerate([20.04, 20.16, 20.38, 20.49, 20.63, 20.89, 21.17, 21.29]):
    save("roleta_casa", k, cut(a, t - 0.004, 0.105, fout=0.03), 0.8)
save("roleta_parou", 0, cut(a, 22.78, 0.5, fout=0.15), 0.7)
# --- dominó
hits("pedra", "329098", [2.25, 2.74, 6.92, 11.26, 14.81], 0.16)
save("embaralha_pedras", 0, cut(load("538524"), 1.4, 2.4, 0.05, 0.4), 0.7)
# --- ambiente, aviso, vitória, tiro, vidro
a = load("438129")
loop("cassino", band(a, lo=80), 4.0, 34.0, 2.0, 0.5)
save("vez", 0, cut(load("685111"), 0.79, 0.9, fout=0.5), 0.5)
save("palmas", 0, cut(load("858309"), 1.6, 3.6, 0.15, 1.4), 0.6)
save("tiro", 0, cut(load("717584"), 0.27, 1.3, fout=0.7), 0.95)
save("vidro", 0, cut(load("407431"), 0.0, 0.557, fout=0.08), 0.85)
save("moedas", 0, cut(load("361346"), 0.0, 1.7, fout=0.5), 0.5)
a = load("482663")
for k in range(3):
    save("tique", k, cut(a, 0.375 + 0.075 * k, 0.05, fout=0.02), 0.45)
# --- cartas e fichas (pacote do Kenney)
for name, files, peak in [
        ("carta", ["card-slide-%d" % k for k in range(1, 9)], 0.6), ("carta_mesa", ["card-place-%d" % k for k in range(1, 5)], 0.75),
        ("carta_fora", ["card-shove-%d" % k for k in range(1, 5)], 0.6), ("embaralha", ["card-shuffle"], 0.7), ("leque", ["card-fan-1", "card-fan-2"], 0.6),
        ("ficha", ["chip-lay-%d" % k for k in range(1, 4)], 0.7), ("fichas", ["chips-stack-%d" % k for k in range(1, 7)], 0.7),
        ("fichas_puxa", ["chips-handle-%d" % k for k in range(1, 7)], 0.7), ("fichas_batem", ["chips-collide-%d" % k for k in range(1, 5)], 0.75)]:
    for k, f in enumerate(files):
        save(name, k, load("kenney/" + f), peak)
# --- sons de desenho do salão (pacote "100 CC0 SFX", de rubberduck)
Z = "sfx100/"
for name, files, peak in [("sacar", ["tools_02", "tools_04"], 0.5), ("guardar", ["switch_01", "switch_02"], 0.5), ("ricochete", ["metal_03", "metal_06", "metal_09"], 0.6),
                          ("bonk", ["pot_01", "pot_02"], 0.8), ("queda", ["slam_02", "slam_05"], 0.7), ("levanta", ["spring_02", "spring_05"], 0.5), ("grito", ["spring_07"], 0.5)]:
    for k, f in enumerate(files):
        save(name, k, load(Z + f)[:int(1.2 * RATE)], peak)
# --- bar e brinquedos (mesmo pacote)
for name, files, peak, secs in [("tinido", ["glass_01", "glass_02", "glass_03"], 0.5, 0.8), ("mola", ["spring_01", "spring_03", "spring_06"], 0.6, 1.2),
                                ("quique", ["wooden_01", "slam_04"], 0.5, 0.35), ("gongo", ["gong_01"], 0.7, 3.0), ("sino", ["bell_01", "bell_03"], 0.5, 2.0),
                                ("alavanca", ["machine_01"], 0.5, 1.2), ("botao", ["switch_01"], 0.8, 0.5), ("dardo", ["wooden_02"], 0.7, 0.4), ("splash", ["splash_01"], 0.5, 1.0),
                                ("esquisito", ["weird_01", "weird_02", "weird_05"], 0.45, 1.2)]:
    for k, f in enumerate(files):
        save(name, k, cut(load(Z + f), 0, secs, fout=min(0.3, secs / 3)), peak)
if "--sem-musica" in __import__("sys").argv:
    raise SystemExit
# --- músicas da jukebox (dentro do jogo: todo mundo ouve as mesmas)
MUS = os.path.join(ROOT, "poker", "assets", "musicas")
os.makedirs(MUS, exist_ok=True)
for title, f in [("Little Cafe Jazz", "cafe.mp3"), ("Mocha Frapp", "mocha1.mp3"), ("Taken Lightly", "taken.mp3"), ("Jazz", "jazz1.ogg"),
                 ("Catchy Swing", "swing.ogg"), ("Jazzy Blues", "blues.mp3"), ("Puppydog Swing", "puppy.ogg")]:
    a, r = sf.read(os.path.join(SRC, "musica", f), always_2d=True)
    a = a[:, :2] * (0.11 / np.sqrt((a ** 2).mean()))      # todas no mesmo volume
    a = np.tanh(a * 1.05)
    with sf.SoundFile(os.path.join(MUS, title + ".ogg"), "w", r, a.shape[1], format="OGG", subtype="VORBIS", compression_level=0.75) as o:
        for i in range(0, len(a), 8192):
            o.write(a[i:i + 8192].astype(np.float32))
print(len(os.listdir(OUT)), "sons,", sum(os.path.getsize(p) for p in glob.glob(OUT + "/*.ogg")) // 1024, "KB")
