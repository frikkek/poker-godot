"""Monta poker/assets/ouvir/ouvir.zip (o reconhecedor de voz que vai dentro do jogo).
Uso: python -I ferramentas/ouvir/montar.py <pasta com tudo>
A pasta precisa ter: libvosk.dll, libstdc++-6.dll, libgcc_s_seh-1.dll e libwinpthread-1.dll (vosk-0.3.45-py3-none-win_amd64.whl, pypi.org);
modelo/ (vosk-model-small-pt-0.3) e modelo_en/ (vosk-model-small-en-us-0.15), de alphacephei.com/vosk/models, Apache 2.0;
whisper.dll, ggml.dll, ggml-base.dll e ggml-cpu-*.dll (whisper-bin-x64.zip b5907, github.com/ggml-org/whisper.cpp, MIT);
whisper-small.bin e whisper-base.bin (ggml-small-q5_1.bin e ggml-base-q5_1.bin, huggingface.co/ggerganov/whisper.cpp, MIT);
msvcp140.dll, vcruntime140.dll e vcruntime140_1.dll (Visual Studio, VC/Redist/MSVC/.../Microsoft.VC143.CRT).
"""
import glob, os, subprocess, sys, tempfile, zipfile

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.dirname(os.path.dirname(AQUI))
CSC = r"C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
pasta = sys.argv[1]
dest = os.path.join(RAIZ, "poker", "assets", "ouvir")
os.makedirs(dest, exist_ok=True)
with tempfile.TemporaryDirectory() as t:
    exe = os.path.join(t, "ouvir.exe")
    subprocess.run([CSC, "-nologo", "-optimize", "-target:winexe", "-platform:x64", "-out:" + exe, os.path.join(AQUI, "Ouvir.cs")], check=True)
    with zipfile.ZipFile(os.path.join(dest, "ouvir.zip"), "w", zipfile.ZIP_DEFLATED, compresslevel=6) as z:
        z.write(exe, "ouvir.exe")
        for p in sorted(glob.glob(os.path.join(pasta, "*.dll"))) + [os.path.join(pasta, f) for f in ("whisper-small.bin", "whisper-base.bin")]:
            z.write(p, os.path.basename(p))
        for m in ("modelo", "modelo_en"):
            for d, _, fs in os.walk(os.path.join(pasta, m)):
                for f in fs:
                    p = os.path.join(d, f)
                    z.write(p, os.path.relpath(p, pasta).replace(os.sep, "/"))
print(os.path.getsize(os.path.join(dest, "ouvir.zip")) // 1000000, "MB")
