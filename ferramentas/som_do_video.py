"""Lê o som de um vídeo de referência e lista cada batida: quando, quanto dura, força e se é grave ou agudo. Só para estudo.
Uso: python ferramentas/som_do_video.py <video> [inicio] [fim]"""
import sys

import av
import numpy as np

SR = 22050
ini, fim = (float(sys.argv[2]) if len(sys.argv) > 2 else 0.0), (float(sys.argv[3]) if len(sys.argv) > 3 else 1e9)
with av.open(sys.argv[1]) as c:
    if not c.streams.audio:
        sys.exit("este video nao tem som")
    r = av.AudioResampler("flt", "mono", SR)
    x = np.concatenate([q.to_ndarray().reshape(-1) for f in c.decode(audio=0) for q in r.resample(f)])
x = x[int(ini * SR):int(min(fim, len(x) / SR) * SR)]
P, J = 220, 1024   # 10 ms por passo
S = np.abs(np.array([np.fft.rfft(x[i:i + J] * np.hanning(J)) for i in range(0, len(x) - J, P)]))
hz = np.fft.rfftfreq(J, 1 / SR)
vol = 20 * np.log10(np.sqrt((S ** 2).mean(1)) + 1e-6)
sobe = np.maximum(0, np.diff(np.log1p(S), axis=0)).mean(1)
lim = np.median(sobe) + 3.0 * (np.percentile(sobe, 84) - np.median(sobe))
ult = -99
print("duracao %.1f s" % (len(x) / SR))
for i in range(1, len(sobe) - 1):
    if sobe[i] > lim and sobe[i] >= sobe[i - 1] and sobe[i] >= sobe[i + 1] and i - ult > 6:
        ult = i
        t = vol[i:i + 80]
        pico = t[:8].max()
        dura = next((k for k, v in enumerate(t) if k > int(t[:8].argmax()) and v < pico - 15), len(t)) * P / SR
        e = (S[i:i + 6] ** 2).sum(0)
        centro = (e * hz).sum() / e.sum()
        print("%7.2fs  dura %4.0f ms  forca %4.0f dB  %5.0f Hz %s" % (ini + i * P / SR, dura * 1000, pico, centro, "grave" if centro < 700 else "medio" if centro < 2500 else "agudo/metalico"))
