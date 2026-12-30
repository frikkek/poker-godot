"""Grava as falas dos 20 bichos com Kokoro (misturando vozes) e Piper, tudo local, e converte para OGG.

Uso (na pasta do projeto):
  Godot --headless --path poker res://tests/lista_falas.tscn -- <falas.json>
  vozes/kokoro/venv/Scripts/python.exe ferramentas/gravar_falas.py <falas.json> [bicho bicho ...]
Só grava o que falta. Gravações: vozes/cache/<bicho>/<md5>.wav → poker/assets/vozes/<bicho>/<md5>.ogg.
O tom final (pitch) é do jogo: Fala.VOICE_PITCH; aqui a velocidade já compensa.
"""
import json, os, re, subprocess, sys
import numpy as np
import soundfile as sf

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CACHE, DEST, KK = (os.path.join(RAIZ, *p) for p in (("vozes", "cache"), ("poker", "assets", "vozes"), ("vozes", "kokoro")))
# bicho: ("k", {voz: peso}, velocidade) ou ("p", modelo, length_scale)
VOZES = {
    "buldogue": ("p", "cadu-medium", 0.72), "guaxinim": ("p", "faber-medium", 0.60), "ziriguidum": ("p", "cadu-medium", 1.12),
    "cavalo": ("k", {"pm_santa": 0.5, "am_puck": 0.5}, 1.0),
    "loba": ("k", {"pf_dora": 0.5, "af_heart": 0.5}, 0.86),
    "jonento": ("p", "jeff-medium", 1.12), "jubisco": ("p", "edresson-low", 0.67),
    "tartaruga": ("k", {"pf_dora": 0.6, "ef_dora": 0.4}, 0.92), "gata": ("k", {"pf_dora": 0.55, "ff_siwis": 0.45}, 0.93),
    "galinha": ("k", {"pf_dora": 0.55, "jf_nezumi": 0.45}, 0.86), "preguica": ("k", {"pf_dora": 0.5, "af_nicole": 0.5}, 0.8),
    "burro": ("k", {"pm_alex": 0.6, "bm_george": 0.4}, 1.04), "porco": ("k", {"pm_santa": 0.6, "bm_fable": 0.4}, 1.1),
    "jacare": ("k", {"pm_alex": 0.55, "am_onyx": 0.45}, 1.2), "capivara": ("k", {"pm_alex": 0.5, "am_michael": 0.5}, 1.05),
    "caramelo": ("k", {"pm_alex": 0.55, "am_puck": 0.45}, 0.95), "tucano": ("k", {"pm_alex": 0.55, "em_alex": 0.45}, 1.05),
    "coaxo": ("k", {"pm_alex": 0.55, "am_echo": 0.45}, 0.76), "macaco": ("k", {"pm_santa": 0.5, "am_fenrir": 0.5}, 0.86), "esquilo": ("k", {"pm_santa": 0.45, "am_puck": 0.35, "pm_alex": 0.2}, 0.8), "leopardo": ("k", {"pf_dora": 0.5, "af_bella": 0.5}, 0.94), "coelho": ("k", {"pm_alex": 0.5, "am_puck": 0.3, "em_alex": 0.2}, 0.88), "pato": ("k", {"pm_santa": 0.5, "am_onyx": 0.2, "pm_alex": 0.3}, 1.0), "bruna": ("k", {"pf_dora": 0.6, "af_heart": 0.4}, 0.9), "maca": ("k", {"pm_alex": 0.6, "bm_george": 0.4}, 1.12), "rato": ("k", {"pm_alex": 0.45, "am_adam": 0.3, "pm_santa": 0.25}, 0.84), "pantera": ("k", {"pm_alex": 0.5, "bm_lewis": 0.3, "am_michael": 0.2}, 0.98), "chihuahua": ("k", {"pm_alex": 0.5, "am_liam": 0.5}, 0.82), "ovelha": ("k", {"pf_dora": 0.55, "bf_lily": 0.45}, 0.92), "coruja": ("k", {"pm_santa": 0.55, "bm_lewis": 0.45}, 0.86)}
MARCA = {k: str(v) for k, v in VOZES.items()}
# palavras que a voz lê errado → escrita que soa igual
TROCA = [(r"\ball[- ]in\b", "ól ín"), (r"\bcheck\b", "tchéc"), (r"\bcall\b", "cól"), (r"\braise\b", "rêiz"), (r"\bfold\b", "fôld"), (r"\broyal flush\b", "róial flâch"),
         (r"\bflush\b", "flâch"), (r"\bblefe\b", "blêfe"), (r"\bDJ\b", "di djêi"), (r"\bBPM\b", "bê pê eme"), (r"\bfedora\b", "fedôra"), (r"\bset\b", "séti"), (r"\bbeat\b", "bit"),
         (r"\bvibe\b", "vaibe"), (r"\bdrop\b", "dróp"), (r"\bboy\b", "bói"), (r"\bremix\b", "rimics"), (r"\bjazz\b", "djéz"), (r"\bhit\b", "rit"), (r"\bmayday\b", "mêi dêi"),
         (r"\bplaylist\b", "plêi list"), (r"\bpoker\b", "pôquer"), (r"\bfunk\b", "fânqui"), (r"\bQ\.E\.D\.", "como queríamos demonstrar"), (r"FFF+SS+", "fssss"), (r"\bhu-hu\b", "hú hú"),
         (r"\bcroo*ac\b", "cróac"), (r"\bcoé\b", "qual é"), (r"\bó-lhó-lhó\b", "ólhólhó"), (r"\bhic\b", "ric"), (r"\bbzz+t\b", "bzzt"), (r"\bzz+z*", "zzz"),
         (r"\bdealer\b", "díler"), (r"\bwi-?fi\b", "uái fái"), (r"\bgourmet\b", "gurmê"), (r"\bBeethoven\b", "Bitôven"), (r"\bMozart\b", "Môtsart"), (r"\bBach\b", "Bár"),
         (r"\bpitbull\b", "pitibúl"), (r"\bselfie\b", "sélfi"), (r"\blag\b", "légui"), (r"\bping\b", "pingui"), (r"\bflop\b", "flópi"), (r"\bblackjack\b", "bléqui djéqui"), (r"\bbot\b", "bóti"), (r"\bshh+\b", "xiiu")]
LEVE = 0.9   # compressão do OGG (0 a 1): mudou, converte tudo de novo a partir do cache


def fala(t):
    t = re.sub(r"([A-Za-zÀ-ú])\1{2,}", r"\1\1", t)
    for a, b in TROCA:
        t = re.sub(a, b, t, flags=re.I)
    return t


def bocas(out):
    """Volume de cada fala, 25 vezes por segundo (2 letras cada): a boca do bicho abre mais quando a voz é mais alta."""
    d = {}
    for f in sorted(os.listdir(out)):
        if not f.endswith(".ogg"):
            continue
        a, taxa = sf.read(os.path.join(out, f))
        n = int(taxa / 25)
        q = np.array([np.sqrt(np.mean(a[k:k + n] ** 2) + 1e-9) for k in range(0, len(a), n)])
        v = np.clip((20 * np.log10(q) + 40) / 28, 0, 1) ** 1.25
        d[f[:-4]] = "".join("%02x" % int(x * 255) for x in v)
    json.dump(d, open(os.path.join(out, "bocas.json"), "w"), separators=(",", ":"))


def main():
    if sys.argv[1] == "--bocas":   # só refaz os volumes
        for i in sys.argv[2:] or list(VOZES):
            bocas(os.path.join(DEST, i))
        return
    falas = json.load(open(sys.argv[1], encoding="utf8"))
    ids = sys.argv[2:] or list(VOZES)
    kok = None
    for i in ids:
        tipo, voz, vel = VOZES[i]
        pasta = os.path.join(CACHE, i)
        os.makedirs(pasta, exist_ok=True)
        marca = os.path.join(pasta, "voz.txt")
        antes = open(marca, encoding="utf8").read() if os.path.exists(marca) else None
        if antes != MARCA[i] and not (antes is None and tipo == "p"):   # mudou a voz: grava tudo de novo (o cache é gerado por aqui)
            for f in os.listdir(pasta):
                if f.endswith(".wav"):
                    os.remove(os.path.join(pasta, f))
            ogg = os.path.join(DEST, i)
            for f in os.listdir(ogg) if os.path.isdir(ogg) else []:
                if f.endswith((".ogg", ".ogg.import")):
                    os.remove(os.path.join(ogg, f))
        open(marca, "w", encoding="utf8").write(MARCA[i])
        falta = {k: t for k, t in falas[i].items() if not os.path.exists(os.path.join(pasta, k + ".wav"))}
        if tipo == "k" and falta:
            if kok is None:
                import onnxruntime as ort
                from kokoro_onnx import Kokoro
                op = ort.SessionOptions()
                op.intra_op_num_threads = 2
                kok = Kokoro.from_session(ort.InferenceSession(KK + "/kokoro-v1.0.fp16.onnx", op, providers=["CPUExecutionProvider"]), KK + "/voices-v1.0.bin")
            est = sum(kok.get_voice_style(n) * p for n, p in voz.items())
            for k, t in falta.items():
                a, taxa = kok.create(fala(t), voice=est.astype(np.float32), speed=vel, lang="pt-br")
                sf.write(os.path.join(pasta, k + ".wav"), a, taxa, subtype="PCM_16")
        elif falta:
            linhas = "".join(json.dumps({"text": fala(t), "output_file": os.path.join(pasta, k + ".wav")}, ensure_ascii=False) + "\n" for k, t in falta.items())
            subprocess.run([os.path.join(RAIZ, "vozes", "piper", "piper.exe"), "--model", os.path.join(RAIZ, "vozes", "modelos", "pt_BR-%s.onnx" % voz), "--length_scale", str(vel),
                            "--json-input", "--quiet"], input=linhas.encode("utf8"), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)
        # OGG: normaliza o volume (todas as vozes na mesma altura) e tira fala que não existe mais
        out = os.path.join(DEST, i)
        os.makedirs(out, exist_ok=True)
        ruins = []
        marca = os.path.join(pasta, "ogg.txt")
        if not os.path.exists(marca) or open(marca).read() != str(LEVE):
            for f in os.listdir(out):
                if f.endswith(".ogg"):
                    os.remove(os.path.join(out, f))
        for k, t in falas[i].items():
            o = os.path.join(out, k + ".ogg")
            if os.path.exists(o):
                continue
            a, taxa = sf.read(os.path.join(pasta, k + ".wav"))
            pico = np.abs(a).max() if len(a) else 0
            if pico < 0.02 or len(a) / taxa < 0.25:
                ruins.append(t)
                continue
            rms = np.sqrt(np.mean(a[np.abs(a) > pico * 0.05] ** 2))
            sf.write(o, np.clip(a * min(0.13 / rms, 0.95 / pico), -1, 1), taxa, format="OGG", subtype="VORBIS", compression_level=LEVE)
        open(marca, "w").write(str(LEVE))
        for f in os.listdir(out):
            if f.split(".")[0] not in falas[i]:
                os.remove(os.path.join(out, f))
        bocas(out)
        print(i, len(falas[i]), "falas,", len(falta), "novas,", "mudas:", ruins, flush=True)


main()
