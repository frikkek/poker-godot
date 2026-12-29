"""Leva a silhueta de cada corpo (blender_chibi.py) para o jogo: poker/scripts/silhueta.gd. Rodar sempre que mexer em CORPO ou FORMAS.
Uso: python tools/exporta_silhueta.py"""
import ast, os, time
AQUI = os.path.dirname(os.path.abspath(__file__))
arv = ast.parse(open(os.path.join(AQUI, "blender_chibi.py"), encoding="utf8").read())
amb = {}
for no in arv.body:   # só as tabelas, sem precisar do Blender
    nomes = [n.id for a in getattr(no, "targets", []) for n in ast.walk(a) if isinstance(n, ast.Name)]
    if isinstance(no, ast.FunctionDef) and no.name == "tab" or isinstance(no, ast.Assign) and set(nomes) & {"N", "Z", "Zs", "FORMAS", "CORPO"}:
        exec(compile(ast.Module([no], []), "tabelas", "exec"), amb)


def lerp(t, z):
    for (a, x), (b, y) in zip(t, t[1:]):
        if z <= b:
            return x + (y - x) * max(0.0, (z - a) / (b - a))
    return t[-1][1]


PASSO, PANO = 0.03, 0.012
linhas = []
for nome, c in amb["CORPO"].items():
    larg, frente, tras = amb["FORMAS"][nome][:3]
    base = list(zip(amb["Zs"], c[0]))
    v = []
    for i in range(14):
        z = i * PASSO
        r = lerp(base, z)
        v.append("Vector3(%.3f, %.3f, %.3f)" % (r * lerp(larg, z) + PANO, 0.86 * r * lerp(frente, z) + PANO, 0.86 * r * lerp(tras, z) + PANO))
    linhas.append('\t"%s": [%s],' % (nome, ", ".join(v)))
txt = '''## Silhueta do tronco de cada espécie, já com o pano (gerado por tools/exporta_silhueta.py: não editar à mão).
## Uma medida a cada 3 cm, do quadril (0) ao pescoço (0,39): [meia largura, frente, costas].
extends RefCounted

const PASSO := %.2f
const T := {
%s
}


static func em(especie: String, y: float) -> Vector3:
	var t: Array = T.get(especie, T["human"])
	var q := clampf(y / PASSO, 0.0, t.size() - 1.001)
	return (t[int(q)] as Vector3).lerp(t[int(q) + 1], q - int(q))
''' % (PASSO, "\n".join(linhas))
for i in range(30):
    try:
        open(os.path.join(AQUI, "..", "poker", "scripts", "silhueta.gd"), "w", encoding="utf8", newline="\n").write(txt); print("ok", len(linhas)); break
    except OSError: time.sleep(.4)
