## O livro na mão: sai da estante da sala de música, vai na mochila e abre em qualquer canto (ui/leitor.gd).
extends Node

const Instr := preload("res://scripts/instrumentos.gd")
const Leitor := preload("res://scripts/ui/leitor.gd")
const Prateleira := preload("res://scripts/livros_estante.gd")
const W := 0.142             # largura da página (tools/blender_itens.py)
const VIRA := 0.75           # segundos de uma folha virando
static var POSE := [0.02, 0.06, 0.02, 0.06, 0.04, 0.08, 0.6, 0.5, 0.0]
static var ONDE := Vector3(0.138, -0.045, -0.016)
static var DEDOS := Vector3(-0.85, 0.5, 0)
static var PALMA := Vector3(0, 0, 1)
const PINCA := [0.55, 0.6, 0.6, 0.65, 0.7, 0.75, 0.6, 0.45, 0.0]

var lobby: Node3D
var prateleiras: Array = []
var id := ""                 # qual livro peguei
var leitor: Control
var vista: Node3D
var _p := Vector3.ZERO
var _na_mao := {}            # dono → {no, toon, cor, n (folhas viradas), t (folha no ar), d}
var _folhas := 0             # quantas virei (vai no estado, para os amigos verem)


func setup(l: Node3D, camada: CanvasLayer) -> void:
	lobby = l
	leitor = Leitor.new()
	camada.add_child(leitor)
	leitor.virou.connect(func(d: int):
		_folhas = (_folhas + (1 if d > 0 else 2)) % 9000
		vira(0, d))
	var lados := [[], []]   # à direita de quem olha: inglês; à esquerda: português e ilustrados
	for f: Dictionary in Leitor.indice():
		if not f.has("paginas"):
			lados[1 if f.idioma == "en" else 0].append(f)
	for f: Dictionary in Leitor.indice():
		if f.has("paginas"):
			lados[0].append(f)
	for i in lobby.casa.estantes.size():
		var p := Prateleira.new()
		lobby.casa.estantes[i].add_child(p)
		p.enche(lados[i])
		prateleiras.append(p)


static func modelo(cor: Color) -> Node3D:
	var n := Instr.modelo("livro")
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if m != null and m.resource_name.begins_with("capa"):
				var c := m.duplicate() as BaseMaterial3D
				c.albedo_color = cor if m.resource_name == "capa" else cor.darkened(0.35)
				mi.set_surface_override_material(i, c)
	Instr._contorno(n, 0.0016)
	return n


func aberto() -> bool:
	return leitor != null and leitor.aberto()


func estado() -> String:
	return "livro#%s#%d" % [cor().to_html(false), _folhas]


func cor() -> Color:
	return Color(str(Leitor.ficha(id).get("cor", "#7a2a22")))


## O livro da estante que está na mira ({} = a estante, mas nenhum livro; null = nada).
func na_mira() -> Variant:
	if lobby.held != null or lobby.stunned or not lobby.my_seat.is_empty() or lobby.casa.sala_de(lobby.player.position) != "musica":
		return null
	for p in prateleiras:
		var q: Variant = p.mira(lobby.camera.global_position, -lobby.camera.global_basis.z, lobby.player.global_position)
		if q != null:
			return q
	return null


func opcao() -> Dictionary:
	var q: Variant = na_mira()
	if q == null:
		return {}
	if q.is_empty() or q.id == id:
		return {"hint": "[F] Devolver o livro", "act": devolve} if id != "" else {}
	return {"hint": "[F] %s" % q.f.titulo, "act": pega_livro.bind(q.id)}


## Clique com a mão vazia (ou com um livro): pega, troca ou devolve o que está na mira.
func clica() -> bool:
	var o := opcao() if lobby.item in ["", "livro"] else {}
	if o.has("act"):
		o.act.call()
	return o.has("act")


func pega_livro(q: String) -> void:
	if lobby.item == "livro":
		lobby._equip("")
	id = q
	lobby.inv_panel.poe("livro")
	lobby._equip("livro")
	leitor.toca("virar")


func devolve() -> void:
	id = ""
	if lobby.item == "livro":
		lobby._equip("")
	lobby.inv_panel.tira("livro")
	leitor.toca("guardar")


func le() -> void:
	if id != "":
		leitor.le(id)


func mostra(on: bool) -> void:
	if on == (vista != null):
		return
	if not on:
		vista.queue_free()
		vista = null
		guarda(0)
		return
	vista = modelo(cor())
	lobby.camera.add_child(vista)
	_p = Vector3(0, -0.6, -0.4)
	pega(0, cor())


func recebe_item(dono: int, it: String) -> void:
	if it.begins_with("livro"):
		var c := Color.from_string(it.get_slice("#", 1), Color(0.48, 0.16, 0.13))
		var k := int(it.get_slice("#", 2))
		if _na_mao.has(dono) and _na_mao[dono].cor == c:   # o mesmo livro: só virou a folha (1 = para a frente, 2 = para trás)
			if _na_mao[dono].n != k:
				vira(dono, 1 if posmod(k - int(_na_mao[dono].n), 9000) == 1 else -1)
				_na_mao[dono].n = k
			return
		pega(dono, c)
		if _na_mao.has(dono):
			_na_mao[dono].n = k
	else:
		guarda(dono)


func pega(dono: int, c: Color) -> void:
	var t: Node3D = lobby.instr._boneco(dono)
	if t == null:
		return
	if _na_mao.has(dono):
		guarda(dono)
	var n := modelo(c)
	t.body.add_child(n)
	if dono == 0:
		lobby._set_layer(n, 2)
	_na_mao[dono] = {"no": n, "toon": t, "cor": c, "n": 0, "t": 1.0, "d": 1}


## A mão puxa a folha de um lado para o outro. d = 1 para a frente, -1 para trás.
func vira(dono: int, d: int) -> void:
	if _na_mao.has(dono):
		_na_mao[dono].t = 0.0
		_na_mao[dono].d = d


## A folha solta em cima do livro, no ângulo a (0 = deitada à direita, PI = à esquerda); a < 0 some.
static func _folha(livro: Node3D, a: float) -> void:
	var f := livro.get_node_or_null("Folha") as MeshInstance3D
	if a < 0.0:
		if f != null:
			f.queue_free()
			f.name = "x"
		return
	if f == null:
		f = MeshInstance3D.new()
		f.name = "Folha"
		var q := QuadMesh.new()
		q.size = Vector2(W - 0.004, 0.198)
		q.center_offset = Vector3(W / 2, 0, 0)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.96, 0.92, 0.82)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		q.material = m
		f.mesh = q
		f.position.z = 0.012
		for irmao: MeshInstance3D in livro.find_children("*", "MeshInstance3D", true, false):
			f.layers = irmao.layers
			break
		livro.add_child(f)
	f.rotation.y = -a


func guarda(dono: int) -> void:
	if not _na_mao.has(dono):
		return
	var d: Dictionary = _na_mao[dono]
	_na_mao.erase(dono)
	if is_instance_valid(d.no):
		d.no.queue_free()
	if is_instance_valid(d.toon):
		d.toon.hold = [null, null]


func _process(delta: float) -> void:
	if not prateleiras.is_empty():
		var q: Variant = na_mira()
		for p in prateleiras:
			p.anima(delta, q.id if q != null and q.has("id") else "", id)
	if vista != null:
		_p = _p.lerp(Vector3(0, -0.175, -0.42), clampf(delta * 9.0, 0.0, 1.0))
		vista.position = _p + lobby.balanco() * 0.6
		vista.rotation = Vector3(-0.62, 0, 0)
		vista.visible = not lobby.third and not lobby.stunned
	for dono in _na_mao.keys():
		var d: Dictionary = _na_mao[dono]
		var t: Node3D = lobby.instr._boneco(dono)
		if t == null or not is_instance_valid(d.no) or t != d.toon:
			_na_mao.erase(dono)
			continue
		var n: Node3D = d.no
		if t.mole != null:
			t.hold = [null, null]
			n.visible = false
			continue
		n.visible = dono != 0 or lobby.third
		n.transform = Transform3D(Basis(Vector3.RIGHT, -0.75).scaled(Vector3.ONE * 1.1), Vector3(0, 0.19, -0.29 * t._fundo(Vector3(0.05, 0.2, -0.2)) - 0.12))
		var x := n.global_transform
		if dono == 0 and vista != null and vista.visible:
			x = vista.global_transform
		var o := x.basis.orthonormalized()
		var vez := -1
		var a := 0.0
		if d.t < 1.0:   # virando: a mão do lado da folha pinça a ponta, leva até o outro lado e volta para a capa
			d.t = minf(1.0, d.t + delta / VIRA)
			vez = 1 if d.d > 0 else 0
			a = smoothstep(0.18, 0.78, d.t) * PI
			if d.d < 0:
				a = PI - a
		for l: Node3D in [n, vista if dono == 0 else null]:
			if l != null:
				_folha(l, a if d.t > 0.12 and d.t < 0.85 else -1.0)
		for i in 2:   # uma mão em cada lado: dedos por trás da capa, polegar por cima da folha
			var s := -1.0 if i == 0 else 1.0
			var onde := ONDE * Vector3(s, 1, 1)
			var dedos := DEDOS * Vector3(s, 1, 1)
			var palma := PALMA * Vector3(s, 1, 1)
			var pose: Array = POSE
			if i == vez:
				var k := smoothstep(0.0, 0.18, d.t) * (1.0 - smoothstep(0.78, 1.0, d.t))
				onde = onde.lerp(Vector3(cos(a) * W * 0.92, -0.045, 0.03 + sin(a) * W * 0.95), k)
				dedos = dedos.lerp(Vector3(-0.35 * s, 0.8, -0.35), k)
				palma = palma.lerp(Vector3(-0.8 * s, 0, -0.6), k)
				pose = PINCA if k > 0.5 else POSE
			t.agarra(i, x * onde, o * dedos, o * palma, pose)
