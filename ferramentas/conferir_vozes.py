"""Confere a lista produzida por lista_falas.tscn sem editar os arquivos."""
import json
import sys
from pathlib import Path
import soundfile as sf

raiz = Path(__file__).resolve().parents[1]
base = raiz / "poker/assets/vozes"
lista = Path(sys.argv[1]) if len(sys.argv) > 1 else raiz / "vozes/falas.json"
falas = json.loads(lista.read_text(encoding="utf-8"))
erros = []
total = tamanho = 0
for bicho, frases in falas.items():
    pasta = base / bicho
    bocas = json.loads((pasta / "bocas.json").read_text(encoding="utf-8"))
    for chave in frases:
        arquivo = pasta / (chave + ".ogg")
        try:
            info = sf.info(arquivo)
            tamanho += arquivo.stat().st_size
            total += 1
            if (info.format, info.subtype) != ("OGG", "VORBIS") or info.frames <= 0:
                erros.append((arquivo, "formato ou duracao"))
            passo = info.samplerate // 25
            if len(bocas.get(chave, "")) != 2 * ((info.frames + passo - 1) // passo):
                erros.append((arquivo, "boca"))
        except (OSError, RuntimeError) as exc:
            erros.append((arquivo, str(exc)))
    for sobra in set(p.stem for p in pasta.glob("*.ogg")) - frases.keys():
        erros.append((bicho, "sem frase " + sobra))
print(f"{len(falas)} personagens, {total} audios, {tamanho / 1e6:.2f} MB, {len(erros)} problemas")
for erro in erros[:15]:
    print(*erro)
sys.exit(int(bool(erros)))
