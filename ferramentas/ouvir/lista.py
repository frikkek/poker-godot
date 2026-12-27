"""Gera poker/scripts/ouvido_lista.gd: as frases que o reconhecedor de voz conhece de cor (nomes, pedidos, xingos...).
Uso: python -I ferramentas/ouvir/lista.py <pasta do vosk-model-small-pt-0.3> <pasta do vosk-model-small-en-us-0.15>
Rodar depois de mudar NOMES ou ASSUNTOS (banco_falas.gd e banco_en.gd). O banco é escrito sem acento; aqui cada
palavra vira a forma que existe no vocabulário do modelo, e o que ele não conhece fica de fora (ver PARECIDAS).
"""
import itertools, os, re, struct, sys, unicodedata

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
# como o reconhecedor escuta os nomes que não existem no vocabulário dele (medido com vozes gravadas)
PARECIDAS = {"joca": "juca", "dona compota": "cocota", "dona cota": "cocota", "compota": "cocota", "chuvisco": "jubisco", "hibisco": "jubisco", "rabisco": "jubisco", "jubiloso": "jubisco",
             "waldir": "valdir", "valdira": "valdir", "pipoca": "pitoco", "bitoque": "pitoco", "cartolina": "cartolino", "coaxar": "coaxo", "coxo": "coaxo", "linda dalva": "lindalva", "dalva": "lindalva",
             "mestre cape": "mestre capi", "cape": "capi", "sofreguidão": "ziriguidum", "graninha": "bruninha", "jumentos": "jumencio", "loguinho": "doguinho", "seu ferra": "se ferra"}
PARECIDAS_EN = {"juke a": "juca", "duke a": "juca", "cappy": "capy", "val deer": "valdir", "ben toe": "bento", "care a mellow": "caramelo", "who bisco": "jubisco", "nabisco": "jubisco", "mary will": "mary wool"}
# quando a mesma palavra sem acento serve para duas, a que o banco quis dizer
CERTA = {"e": ["é", "e"], "voce": ["você"], "ta": ["tá"], "to": ["tô"], "ai": ["aí"], "esta": ["está"], "nao": ["não"], "para": ["para"], "pare": ["pare"], "ca": ["cá"], "cu": ["cu"], "sua": ["sua"], "vo": ["vó"], "la": ["lá"], "ja": ["já"], "la": ["lá"], "da": ["dá"], "coco": ["cocô"], "da ficha": ["dá"], "mae": ["mãe"], "danca": ["dança"], "ate": ["até"], "so": ["só"], "que": ["que"], "do": ["do"], "no": ["no"], "na": ["na"], "me": ["me"], "se": ["se"], "de": ["de"], "o": ["o"], "a": ["a"], "por": ["por"], "ha": ["há"], "avo": ["avó"], "pais": ["país"], "som": ["som"], "sai": ["sai"], "dai": ["daí"], "e ai": ["e"], "pra": ["pra"], "tem": ["tem"]}
FORA = {"sim", "nao", "porque", "nossa", "la", "ra", "ave", "vo", "a", "e", "o"}   # soltas, roubariam pedaços de conversa


def vocabulario(modelo):   # tabela de palavras dentro do Gr.fst: tamanho + texto + número
    d = open([os.path.join(p, "Gr.fst") for p in (modelo, os.path.join(modelo, "graph")) if os.path.exists(os.path.join(p, "Gr.fst"))][0], "rb").read()
    p = d.find(struct.pack("<i", 2125658996)) + 4
    n = struct.unpack_from("<i", d, p)[0]
    p += 4 + n
    _, q = struct.unpack_from("<qq", d, p)
    p += 16
    out = []
    for _ in range(q):
        n = struct.unpack_from("<i", d, p)[0]
        out.append(d[p + 4:p + 4 + n].decode("utf8", "replace"))
        p += 12 + n
    return out


def sem(t):
    return "".join(c for c in unicodedata.normalize("NFD", t) if not unicodedata.combining(c))


def frases(arq, soltas):   # nomes + jeitos de puxar assunto
    s = open(os.path.join(RAIZ, "poker", "scripts", arq), encoding="utf8").read()
    a = s[s.index("const ASSUNTOS"):s.index("\n]\n", s.index("const ASSUNTOS"))]
    n = s[s.index("const NOMES"):]
    n = n[:n.index("]}")]
    todos = re.search(r"const TODOS := \[(.*?)\]", s).group(1)
    out = []
    for l in re.findall(r'\["(\w+)", "\w*", \[(.*?)\]\]', a):
        out += re.findall(r'"([^"]+)"', l[1])
    out += [x for g in re.findall(r"\[(.*?)(?:\]|$)", n, re.S) for x in re.findall(r'"([^"]+)"', g)] + re.findall(r'"([^"]+)"', todos)
    return [f for f in dict.fromkeys(out) if f not in soltas]


def monta(voc, lista, acha):
    out, fora = [], []
    for f in lista:
        op = [acha(w) for w in f.split()]
        if all(op):
            out += [" ".join(c) for c in itertools.islice(itertools.product(*op), 3)]
        else:
            fora.append(f)
    return list(dict.fromkeys(out)), fora


pt, en = (vocabulario(m) for m in sys.argv[1:3])
mapa = {}
for w in pt:
    mapa.setdefault(sem(w), []).append(w)
sp, se = set(pt), set(en)
lpt, fpt = monta(sp, frases("banco_falas.gd", FORA), lambda w: [x for x in CERTA[w] if x in sp] if w in CERTA else mapa.get(w, [])[:3])
len_, fen = monta(se, frases("banco_en.gd", set()), lambda w: [w] if w in se else [])
lpt += [p for p in PARECIDAS if all(w in sp for w in p.split())]
len_ += [p for p in PARECIDAS_EN if all(w in se for w in p.split())]
print(len(lpt), "em português; sem palavra no modelo:", fpt)
print(len(len_), "em inglês; sem palavra no modelo:", fen)
gd = lambda d: "{" + ", ".join('"%s": "%s"' % x for x in d.items()) + "}"
with open(os.path.join(RAIZ, "poker", "scripts", "ouvido_lista.gd"), "w", encoding="utf8", newline="\n") as f:
    f.write("## Gerado por ferramentas/ouvir/lista.py: frases que o reconhecedor de voz conhece de cor.\nextends RefCounted\n\n")
    f.write("const PT := \"%s\"\nconst EN := \"%s\"\n\n" % ("|".join(lpt + ["[unk]"]), "|".join(len_ + ["[unk]"])))
    f.write("## Nomes que não existem no vocabulário: a palavra parecida que ele escuta → o nome.\nconst PARECIDAS := %s\nconst PARECIDAS_EN := %s\n" % (gd({k: sem(v) for k, v in PARECIDAS.items()}), gd(PARECIDAS_EN)))
