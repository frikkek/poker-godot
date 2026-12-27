## Movimentos de gente de verdade nos bonecos: capturas livres (CMU Motion Capture Database e Universal Animation
## Library, do Quaternius) convertidas por ferramentas/assar_movimentos.py em alvos de quadril, pés, mãos e cabeça.
extends RefCounted

## Danças (repetem até cansar).
const DANCAS := ["twist", "caldeirao", "egipcio", "mergulho", "patinete", "charme", "corda", "requebra", "passarinho", "macarena", "lambada", "salsa",
	"cossaco", "charleston", "breque", "chao", "balanco"]
## O resto: gestos, acrobacias e zoeiras.
const OUTROS := ["boxe", "nadar", "sorrateiro", "esteira", "magia", "empurrar", "moinho", "estrela", "mortal", "gargalhada", "aviao", "cambalhota", "chute"]
const N := 30   # números por quadro

static var _lidos := {}


static func tem(nome: String) -> bool:
	return nome in DANCAS or nome in OUTROS


static func _ler(nome: String) -> Dictionary:
	if not _lidos.has(nome):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/movimentos/%s.json" % nome))
		var q := PackedFloat32Array()
		if d is Dictionary:
			for x in d.q:
				q.append(float(x) * 0.001)
		_lidos[nome] = {"q": q, "fps": float(d.fps) if d is Dictionary else 20.0, "repete": d is Dictionary and d.repete, "n": q.size() / N}
	return _lidos[nome]


static func repete(nome: String) -> bool:
	return tem(nome) and _ler(nome).repete


static func duracao(nome: String) -> float:
	var m := _ler(nome)
	return m.n / m.fps


## Pose no segundo t: hip, rot (Quaternion), head (Quaternion), giro (torção do peito), feet, hands e poles (cotovelos).
static func pose(nome: String, t: float) -> Dictionary:
	var m := _ler(nome)
	var n: int = m.n
	if n < 2:
		return {}
	var f: float = maxf(t, 0.0) * m.fps
	f = fposmod(f, n) if m.repete else minf(f, n - 1.001)
	var i := int(f) % n
	var j := (i + 1) % n if m.repete else mini(i + 1, n - 1)
	var u := f - floorf(f)
	var q: PackedFloat32Array = m.q
	var a := i * N
	var b := j * N
	var v := func(k: int) -> Vector3: return Vector3(q[a + k], q[a + k + 1], q[a + k + 2]).lerp(Vector3(q[b + k], q[b + k + 1], q[b + k + 2]), u)
	var r := func(k: int) -> Quaternion:
		return Quaternion(q[a + k], q[a + k + 1], q[a + k + 2], q[a + k + 3]).normalized().slerp(Quaternion(q[b + k], q[b + k + 1], q[b + k + 2], q[b + k + 3]).normalized(), u)
	return {"hip": v.call(0), "rot": r.call(3), "head": r.call(7), "giro": lerpf(q[a + 11], q[b + 11], u), "feet": [v.call(12), v.call(15)],
		"hands": [v.call(18), v.call(21)], "poles": [v.call(24), v.call(27)]}
