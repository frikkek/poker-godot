"""Prepara os curtas da televisão: corta créditos modernos, tira o som (a trilha é nossa) e converte para Theora pequeno.
Uso: python -I tools/preparar_tv.py <ffmpeg> <pasta com os .webm baixados> [nomes]
Saída: poker/assets/tv/<nome>.ogv e duracao.json. Origem de cada filme em CREDITOS_VISUAL.md.
"""
import json, os, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

DEST = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "poker", "assets", "tv")
# nome: (começo, fim) em segundos
CORTES = {"gato": (19.5, 218), "dino": (4, 119), "cabeca": (0, 138.6), "porco": (0, 260.5), "boxe": (0.6, 17.6), "regador": (0, 39.5),
          "admiral": (6.2, 33.2), "milagre": (0, 148), "subida": (0, 187), "fantas": (5.6, 76)}

# faixa preta no pé dos letreiros do gato (tinha a marca da revista em que o desenho saiu)
EXTRA = {"gato": "drawbox=0:ih*0.84:iw:ih*0.16:black:fill:enable='" + "+".join("between(t,%.1f,%.1f)" % (a - 19.6, b - 19.4) for a, b in ((28.5, 39), (56, 61.5), (75.5, 79.5), (92.5, 101), (124.5, 127.5))) + "',"}


def um(ff, pasta, n):
    a, b = CORTES[n]
    sai = os.path.join(DEST, n + ".ogv")
    subprocess.run([ff, "-v", "error", "-y", "-ss", str(a), "-to", str(b), "-i", os.path.join(pasta, n + ".webm"), "-an", "-sn", "-map_metadata", "-1",
                    "-vf", EXTRA.get(n, "") + "fps=18,scale=480:360:force_original_aspect_ratio=decrease,pad=480:360:(ow-iw)/2:(oh-ih)/2,hqdn3d=3:2:5:4,format=yuv420p",
                    "-c:v", "libtheora", "-q:v", "4", "-g", "36", sai], check=True)
    r = subprocess.run([ff, "-hide_banner", "-i", sai], capture_output=True, text=True).stderr
    h, m, s = re.search(r"Duration: (\d+):(\d+):([\d.]+)", r).groups()
    print(n, m, s, os.path.getsize(sai) // 1024, "KB")
    return n, round(int(m) * 60 + float(s), 2)


if __name__ == "__main__":
    ff, pasta = sys.argv[1:3]
    os.makedirs(DEST, exist_ok=True)
    nomes = sys.argv[3:] or [n for n in CORTES if os.path.exists(os.path.join(pasta, n + ".webm")) and os.path.getsize(os.path.join(pasta, n + ".webm"))]
    j = os.path.join(DEST, "duracao.json")
    d = json.load(open(j)) if os.path.exists(j) else {}
    with ThreadPoolExecutor(4) as p:
        d.update(p.map(lambda n: um(ff, pasta, n), nomes))
    json.dump(d, open(j, "w"), indent=1)
