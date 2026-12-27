"""Monta poker/assets/ouvir/ouvir.zip (o reconhecedor de voz que vai dentro do jogo).
Uso: python -I ferramentas/ouvir/montar.py <pasta do vosk (com libvosk.dll)> <pasta do vosk-model-small-pt-0.3>
De onde vem: vosk-0.3.45-py3-none-win_amd64.whl (pypi.org) e vosk-model-small-pt-0.3.zip (alphacephei.com), Apache 2.0.
"""
import os, subprocess, sys, tempfile, zipfile

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.dirname(os.path.dirname(AQUI))
CSC = r"C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
vosk, modelo = sys.argv[1:3]
dest = os.path.join(RAIZ, "poker", "assets", "ouvir")
os.makedirs(dest, exist_ok=True)
with tempfile.TemporaryDirectory() as t:
    exe = os.path.join(t, "ouvir.exe")
    subprocess.run([CSC, "-nologo", "-optimize", "-target:winexe", "-platform:x64", "-out:" + exe, os.path.join(AQUI, "Ouvir.cs")], check=True)
    with zipfile.ZipFile(os.path.join(dest, "ouvir.zip"), "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        z.write(exe, "ouvir.exe")
        for f in ("libvosk.dll", "libstdc++-6.dll", "libgcc_s_seh-1.dll", "libwinpthread-1.dll"):
            z.write(os.path.join(vosk, f), f)
        for d, _, fs in os.walk(modelo):
            for f in fs:
                p = os.path.join(d, f)
                z.write(p, "modelo/" + os.path.relpath(p, modelo).replace(os.sep, "/"))
print(os.path.getsize(os.path.join(dest, "ouvir.zip")) // 1000000, "MB")
