"""Converte as falas gravadas (vozes/cache/<bicho>/*.wav) para OGG Vorbis em poker/assets/vozes/<bicho>/.

Uso: python wav_para_ogg.py <pasta cache> <pasta destino>
Só converte o que falta e apaga do destino o .ogg que não tem mais .wav (fala removida).
OGG Vorbis com qualidade baixa-média: voz fica clara e o jogo bem mais leve que com WAV.
"""
import os
import sys

import soundfile as sf

cache, dest = sys.argv[1], sys.argv[2]
novos = 0
for bicho in sorted(os.listdir(cache)):
    src_dir = os.path.join(cache, bicho)
    if not os.path.isdir(src_dir):
        continue
    out_dir = os.path.join(dest, bicho)
    os.makedirs(out_dir, exist_ok=True)
    nomes = {f[:-4] for f in os.listdir(src_dir) if f.endswith(".wav")}
    for n in nomes:
        out = os.path.join(out_dir, n + ".ogg")
        if not os.path.exists(out):
            audio, taxa = sf.read(os.path.join(src_dir, n + ".wav"))
            sf.write(out, audio, taxa, format="OGG", subtype="VORBIS")
            novos += 1
    for f in os.listdir(out_dir):
        if f.endswith(".ogg") and f[:-4] not in nomes:
            os.remove(os.path.join(out_dir, f))
            imp = os.path.join(out_dir, f + ".import")
            if os.path.exists(imp):
                os.remove(imp)
print("ogg novos:", novos)
