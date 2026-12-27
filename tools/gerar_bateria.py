"""Baterias normal e jazz a partir de gravações CC0 da Karoryfer Samples (a eletrônica sai de gerar_lead_pads.py).
  python tools/gerar_bateria.py <pasta para baixar>
Normal = Big Rusty Drums (baquetas, notas 52 a 63); jazz = Swirly Drums (vassourinhas, notas 68 a 79)."""
import os, sys, urllib.request
from concurrent.futures import ThreadPoolExecutor
import numpy as np
import soundfile as sf
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEST = os.path.join(RAIZ, "poker", "assets", "instrumentos", "bateria")
SR = 32000
R, W = "karoryfer.big-rusty-drums/main/Samples/", "karoryfer.swirly-drums/main/Samples/"
def r(p, a, *mic): return [(R + p + "/" + m + "/" + a + ".flac", g) for m, g in mic]
# peça (deslocamento a partir da nota 36) → arquivos e volumes; duração; pico
NORMAL = {
    0: (r("kick_24/kick", "k_vl11_rr1", ("kick", 1), ("oh", .5)), 0.9, 0.95), 1: (r("snare_14/center", "sn_center_vl8_rr1", ("top", 1), ("btm", .45), ("oh", .8)), 0.8, 0.85),
    2: (r("hihat_14/tc", "ht_tc_vl6_rr1", ("cl", 1), ("oh", .5)), 0.4, 0.4), 3: (r("hihat_14/open", "ht_open_vl5_rr1", ("cl", 1), ("oh", .6)), 1.6, 0.45),
    5: (r("tom_14/center", "t14_vl5_rr1", ("cl", 1), ("oh", .6)), 1.3, 0.85), 6: (r("tom_15/center", "t15_vl6_rr1", ("cl", 1), ("oh", .6)), 1.4, 0.85),
    7: (r("tom_18/center", "t18_vl7_rr1", ("cl", 1), ("oh", .6)), 1.6, 0.9), 10: (r("crash_17/cr", "cr_vl4_rr1", ("cl", .6), ("oh", 1)), 3.2, 0.55),
    11: (r("ride_22/rd", "rd_vl8_rr1", ("cl", 1), ("oh", .7)), 2.6, 0.42)}
JAZZ = {
    0: ([(W + "kick_buzz/buzz_kick_with_snare_buzz_vl8_rr1.wav", 1)], 0.8, 0.8), 1: ([(W + "snare_main/snare_hit_vl10_rr1_top.wav", 1), (W + "snare_main/snare_hit_vl10_rr1_btm.wav", .4)], 0.7, 0.75),
    2: ([(W + "hat_tight/hh_tight_vl11_rr1.wav", 1)], 0.5, 0.4), 3: ([(W + "hat_half/hh_half_vl8_rr1.wav", 1)], 1.4, 0.4),
    5: ([(W + "tom_vhi/tom_vhi_vl8_rr1.wav", 1)], 1.2, 0.75), 6: ([(W + "tom_mhi/tom_mhi_vl9_rr1.wav", 1)], 1.3, 0.75), 7: ([(W + "tom_floor/tom_floor_vl10_rr1.wav", 1)], 1.5, 0.8),
    10: ([(W + "crash/crash_vl9_rr1.wav", 1)], 3.0, 0.5), 11: ([(W + "ride/ride_vl11_rr1.wav", 1)], 2.8, 0.45)}


def pega(p):
    f = os.path.join(sys.argv[1], p.replace("/", "_"))
    if not os.path.exists(f):
        urllib.request.urlretrieve("https://raw.githubusercontent.com/sfzinstruments/" + p, f)
    x, sr = sf.read(f, always_2d=True)
    return x.mean(axis=1), sr


os.makedirs(sys.argv[1], exist_ok=True)
with ThreadPoolExecutor(8) as ex:
    list(ex.map(pega, [a[0] for k in (NORMAL, JAZZ) for v in k.values() for a in v[0]]))
for base, kit in ((52, NORMAL), (68, JAZZ)):
    for q, (arqs, dur, pico) in kit.items():
        l = [(pega(a), g) for a, g in arqs]
        sr = l[0][0][1]
        x = np.zeros(max(len(b[0]) for b, _ in l))
        for (y, _), g in l:
            x[:len(y)] += y / (np.abs(l[0][0][0]).max() + 1e-9) * g
        i = max(0, int(np.argmax(np.abs(x) > np.abs(x).max() * 0.08)) - int(sr * 0.0015))   # bate na hora
        x = x[i:i + int(sr * dur)]
        X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / sr); X[f > SR * 0.47] = 0; x = np.fft.irfft(X, len(x))
        x = np.interp(np.arange(int(len(x) * SR / sr)) * sr / SR, np.arange(len(x)), x)
        k = int(len(x) * 0.45); x[-k:] *= np.linspace(1, 0, k) ** 1.6
        x = np.tanh(x / np.abs(x).max() * 1.25) / np.tanh(1.25) * pico   # um tiquinho de compressão
        sf.write(os.path.join(DEST, "%d.ogg" % (base + q)), x.astype("float32"), SR, format="OGG", subtype="VORBIS")
        print(base + q, os.path.basename(arqs[0][0]), "%.2f s" % (len(x) / SR), "rms %.3f" % np.sqrt((x[:SR // 4] ** 2).mean()))
