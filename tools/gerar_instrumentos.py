"""Sons e músicas do piano e dos instrumentos.
  python tools/gerar_instrumentos.py <pasta vcsl> <pasta midi>
Entrada: amostras VCSL (CC0) e partituras do Mutopia (domínio público). Saída: poker/assets/instrumentos/<inst>/<nota midi>.ogg
e poker/assets/instrumentos/musicas/<nome>.json = {"nome", "autor", "dur", "n": [início ms, duração ms, nota, força, ...]}.
"""
import json, os, re, struct, sys
import numpy as np
import soundfile as sf

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEST = os.path.join(RAIZ, "poker", "assets", "instrumentos")
TAXA = 32000
MAX = {"piano": 9.0, "keytar": 5.0}
SEMI = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
NOMES = {"entertainer": ("The Entertainer", "Scott Joplin"), "maple": ("Maple Leaf Rag", "Scott Joplin"), "peacherine": ("Peacherine Rag", "Scott Joplin"),
         "PineappleRag": ("Pine Apple Rag", "Scott Joplin"), "WallStreetRag": ("Wall Street Rag", "Scott Joplin"), "sun-flower-slow-drag": ("Sunflower Slow Drag", "Joplin e Hayden"),
         "fur_Elise_WoO59": ("Für Elise", "Beethoven"), "gymnopedie_1": ("Gymnopédie nº 1", "Erik Satie"), "debussy_Ste_Bergamesq_Clair": ("Clair de Lune", "Debussy"),
         "wtk1-prelude1": ("Prelúdio em Dó", "J. S. Bach"), "KV331_3_RondoAllaTurca": ("Marcha Turca", "Mozart"), "chopin_valse_op64_no1": ("Valsa do Minuto", "Chopin"),
         "debussy_Arabesque_1": ("Arabesque nº 1", "Debussy"), "Chop-28-4": ("Prelúdio em Mi menor", "Chopin"), "Chop-28-15": ("Prelúdio Gota d'Água", "Chopin")}


def freq(x, sr):   # afinação medida (autocorrelação no miolo)
    a = x[int(0.25 * sr):int(0.25 * sr) + 16384]
    if len(a) < 8192:
        return 0
    a = a * np.hanning(len(a))
    n = 1 << 16
    ac = np.fft.irfft(np.abs(np.fft.rfft(a, n)) ** 2)
    lo, hi = int(sr / 4200), int(sr / 26)
    cr = ac[lo:hi]
    k = int(np.argmax(cr))
    for d in (4, 3, 2):   # prefere o período menor quando é quase tão forte
        j = (k + lo) // d - lo
        if j > 2 and cr[max(0, j - 3):j + 4].max() > 0.93 * cr[k]:
            k = max(0, j - 3) + int(np.argmax(cr[max(0, j - 3):j + 4]))
            break
    return sr / (k + lo)


def amostras(orig):
    for inst in sorted(os.listdir(orig)):
        os.makedirs(os.path.join(DEST, inst), exist_ok=True)
        for f in sorted(os.listdir(os.path.join(orig, inst))):
            m = re.findall(r"(?<![A-Za-z])([A-G])(#|b|s)?(-?\d)(?!\d)", f)
            if not m:
                print("sem nota:", f)
                continue
            l, ac, o = m[-1] if inst != "piano" else m[0]
            nota = SEMI[l] + {"#": 1, "s": 1, "b": -1}.get(ac, 0) + 12 * (int(o) + 1) + (0 if inst == "keytar" else 12)   # VCSL chama o dó central de C3
            x, sr = sf.read(os.path.join(orig, inst, f), always_2d=True)
            x = x.mean(axis=1)
            lim = np.abs(x).max() * 0.02
            i = max(0, int(np.argmax(np.abs(x) > lim)) - int(0.004 * sr))
            x = x[i:i + int(MAX.get(inst, 6.0) * sr)]
            fz = freq(x, sr)
            med = 69 + 12 * np.log2(fz / 440) if fz else nota
            erro = med - nota if abs(med - nota) < 0.6 else 0.0   # afina de verdade
            passo = sr / TAXA * 2 ** (-erro / 12)
            x = np.interp(np.arange(int(len(x) / passo)) * passo, np.arange(len(x)), x)
            fim = min(len(x), int(0.35 * TAXA))
            x[-fim:] *= np.linspace(1, 0, fim) ** 1.5
            x = x / (np.sqrt((x[:TAXA] ** 2).mean()) + 1e-9) * (0.13 if inst != "piano" else 0.1)
            x = np.tanh(x / 0.9) * 0.9
            sf.write(os.path.join(DEST, inst, "%d.ogg" % nota), x.astype("float32"), TAXA, format="OGG", subtype="VORBIS")
            print(inst, f, nota, "medido %.2f" % med, "corrigido %.2f" % erro, "dur %.1f" % (len(x) / TAXA))


def midi(p):
    b = open(p, "rb").read()
    assert b[:4] == b"MThd"
    nt, div = struct.unpack(">HH", b[10:14])
    pos, evs = 14, []
    for _ in range(nt):
        tam = struct.unpack(">I", b[pos + 4:pos + 8])[0]
        i, fim, t, st = pos + 8, pos + 8 + tam, 0, 0
        pos = fim

        def var():
            nonlocal i
            v = 0
            while True:
                c = b[i]; i += 1
                v = (v << 7) | (c & 127)
                if c < 128:
                    return v
        while i < fim:
            t += var()
            if b[i] >= 128:
                st = b[i]; i += 1
            if st == 0xFF:
                k = b[i]; i += 1
                n = var()
                if k == 0x51:
                    evs.append((t, 0, "t", int.from_bytes(b[i:i + n], "big"), 0))
                i += n
            elif st in (0xF0, 0xF7):
                n = var(); i += n
            else:
                h = st >> 4
                if h in (0xC, 0xD):
                    i += 1
                else:
                    a, v = b[i], b[i + 1]; i += 2
                    if h == 9 and v > 0:
                        evs.append((t, 2, "on", a, v))
                    elif h == 8 or h == 9:
                        evs.append((t, 1, "off", a, 0))
    evs.sort(key=lambda e: (e[0], e[1]))
    tempo, tt, ms, ab, out = 500000, 0, 0.0, {}, []
    for t, _, k, a, v in evs:
        ms += (t - tt) * tempo / div / 1000.0
        tt = t
        if k == "t":
            tempo = a
        elif k == "on":
            ab.setdefault(a, []).append((ms, v))
        elif ab.get(a):
            i0, v0 = ab[a].pop(0)
            out.append((round(i0), max(40, round(ms - i0)), a, v0))
    return sorted(out)


def musicas(orig):
    os.makedirs(os.path.join(DEST, "musicas"), exist_ok=True)
    for f in sorted(os.listdir(orig)):
        b = os.path.splitext(f)[0]
        n = midi(os.path.join(orig, f))
        i0 = n[0][0]
        nome, autor = NOMES.get(b, (b, ""))
        flat = [v for a, d, k, q in n for v in (a - i0, d, k, q)]
        dur = max(a + d for a, d, _, _ in n) - i0
        json.dump({"nome": nome, "autor": autor, "dur": dur, "n": flat}, open(os.path.join(DEST, "musicas", b + ".json"), "w", encoding="utf-8"), ensure_ascii=False, separators=(",", ":"))
        print("%-32s %5d notas %6.1f s  %d..%d  forças %d..%d" % (nome, len(n), dur / 1000, min(k for _, _, k, _ in n), max(k for _, _, k, _ in n), min(q for *_, q in n), max(q for *_, q in n)))


amostras(sys.argv[1])
musicas(sys.argv[2])
