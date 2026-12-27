"""Deixa os sons do jogo na mesma régua de volume (nada estourado, nada sumido).
Uso: python tools/nivelar_sons.py     (precisa de numpy e soundfile; pode rodar de novo, só mexe no que saiu da régua)
A medida é a média dos quatro pedaços de 50 ms mais fortes. Quem precisa subir passa por um teto macio, para não estourar.
"""
import glob, os
import numpy as np, soundfile as sf

SONS = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "poker", "assets", "sons")
ALVO = {"cel_chamando": -20, "cel_come": -22, "cel_tecla": -23, "cel_fim": -21, "cel_linha": -22, "cel_sms": -20, "cel_toque": -18, "cel_perdeu": -20,
        "descarga": -21, "torneira": -23, "chuveiro": -24, "geladeira": -22, "grilos": -27, "vidro": -20, "alavanca": -21, "gongo": -20, "roleta_parou": -20, "bonk": -20, "vez": -21,
        "fichas_batem": -28, "fichas": -27, "ficha": -26, "fichas_puxa": -25, "carta": -27, "carta_mesa": -25, "carta_fora": -26, "roleta_casa": -28, "botao": -29, "bola": -24, "pedra": -24,
        "tique": -26, "tinido": -24, "tabela": -24, "tambor": -24, "leque": -24}
TETO = 0.89

for f in sorted(glob.glob(os.path.join(SONS, "*.ogg"))):
    nome = os.path.basename(f)[:-4]
    nome = nome.rsplit("_", 1)[0] if nome.rsplit("_", 1)[-1].isdigit() else nome
    if nome not in ALVO:
        continue
    a, h = sf.read(f, always_2d=True)
    m, n = a.mean(1), int(h * .05)
    q = np.sort([np.sqrt(np.mean(m[i:i + n] ** 2) + 1e-12) for i in range(0, len(m), n)])[-4:]
    db = ALVO[nome] - 20 * np.log10(q.mean() + 1e-9)
    db = min(db, 8.0)
    if abs(db) < 1.5:
        continue
    x = a * 10 ** (db / 20)
    y = np.abs(x)
    x = np.where(y > .6, np.sign(x) * (.6 + (TETO - .6) * np.tanh((y - .6) / (TETO - .6))), x)
    with sf.SoundFile(f, "w", h, x.shape[1], format="OGG", subtype="VORBIS", compression_level=.4) as o:
        for i in range(0, len(x), 8192):   # de uma vez só, a biblioteca cai com som comprido
            o.write(x[i:i + 8192])
    print("%s %+.1f dB" % (os.path.basename(f), db))
