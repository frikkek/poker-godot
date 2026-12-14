"""Grava falas com o Kokoro (voz feminina pt-BR "pf_dora").

Uso: python kokoro_falas.py <pasta do kokoro> <falas.jsonl> <velocidade> [voz]
Cada linha do .jsonl: {"text": "...", "output_file": "C:/.../x.wav"}. Grava WAV 16-bit.
Chamado por gravar_falas.ps1 para os bichos com voz feminina.
"""
import json
import sys

import soundfile as sf
from kokoro_onnx import Kokoro

pasta, arquivo, velocidade = sys.argv[1], sys.argv[2], float(sys.argv[3])
voz = sys.argv[4] if len(sys.argv) > 4 else "pf_dora"
kokoro = Kokoro(pasta + "/kokoro-v1.0.fp16.onnx", pasta + "/voices-v1.0.bin")
feitos = 0
with open(arquivo, encoding="utf-8-sig") as f:
    for linha in f:
        linha = linha.strip()
        if not linha:
            continue
        job = json.loads(linha)
        audio, taxa = kokoro.create(job["text"], voice=voz, speed=velocidade, lang="pt-br")
        sf.write(job["output_file"], audio, taxa, subtype="PCM_16")
        feitos += 1
print("kokoro:", feitos)
