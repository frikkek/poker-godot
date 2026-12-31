## Como cada item do Pavio Curto é usado: a mão pega da mesa, usa de verdade e o efeito acontece à vista de todos.
## Tudo é medido a partir dos olhos de quem usa (âncora): x = direita, y = cima, -z = frente. As mãos seguem as peças, quadro a quadro.
extends Node

const Pistola := preload("res://scripts/pistola.gd")
## Quanto dura cada um (o host espera isto antes da próxima jogada).
const SECS := {"lupa": 5.0, "cerveja": 5.1, "cigarro": 6.4, "algemas": 2.9, "serra": 4.9, "remedio": 4.3, "inversor": 3.4, "telefone": 4.7, "controle": 3.2}
const ADRENALINA := 2.6

var m: Control                    # pavio_main.gd
var t: Node3D                     # boneco de quem usa
var de := -1
var eu := false                   # sou eu, na 1ª pessoa
var ancora: Node3D
var arma: Variant = null          # onde a espingarda deve ficar (na âncora) ou null = na mesa
var mao: Array = [null, null]     # [peça, ponto, dedos, palma, pose]
var _solta: Array = []            # o que some no fim da cena
var presos := {}                  # cadeira → algemas no pulso


static func dura(ev: Dictionary) -> float:
	var k := str(ev.truque)
	return 0.16 + (ADRENALINA + float(SECS[str(ev.levou)]) if k == "adrenalina" else float(SECS[k]))


func usando() -> bool:
	return de >= 0


func _process(delta: float) -> void:
	if t == null:
		return
	if not is_instance_valid(t):
		t = null
		return
	_poe_ancora()
	for i in 2:
		if mao[i] is String:
			t._pousada[i] = false
			m.segura_arma(t, i == 1, i == 0)
			continue
		if mao[i] == null or not is_instance_valid(mao[i][0]):
			continue
		var x: Transform3D = (mao[i][0] as Node3D).global_transform
		var b := x.basis.orthonormalized()
		t._pousada[i] = false
		if mao[i].size() > 5:   # direções da âncora: a peça gira dentro da mão, a mão não vira junto
			var q := ancora.global_basis.orthonormalized()
			var pa: Vector3 = (q * (mao[i][3] as Vector3)).normalized()
			t.agarra(i, x * (mao[i][1] as Vector3) - pa * float(mao[i][5]) * ancora.global_basis.get_scale().x, q * (mao[i][2] as Vector3), pa, mao[i][4])
			continue
		t.agarra(i, x * (mao[i][1] as Vector3), b * (mao[i][2] as Vector3), b * (mao[i][3] as Vector3), mao[i][4])
	if not t.nos_olhos:   # braço curto: a peça vem para perto, em vez de a mão ficar no ar
		_perto = (_perto + (t.falta_braco(0) + t.falta_braco(1)) * 0.5).limit_length(0.3)


func _poe_ancora() -> void:
	if eu and not m.third_person:
		var c: Camera3D = m.camera
		ancora.global_transform = Transform3D(c.global_basis.orthonormalized(), c.global_transform * Vector3(0, 0.075, -0.07))   # mais no meio da tela
	else:
		var esc: float = t.body.global_basis.get_scale().x
		var b: Basis = m.seat_nodes[de].global_basis.orthonormalized()
		ancora.global_transform = Transform3D(b.scaled(Vector3.ONE * esc), m.seat_nodes[de].global_transform * _olhos + _perto)


var _perto := Vector3()
var _olhos := Vector3()   # na cadeira, como estavam ao começar (senão ele se curva para a peça e a peça foge)


## false = a mesa fechou no meio.
func _esp(secs: float) -> bool:
	await m.get_tree().create_timer(secs).timeout
	return is_inside_tree() and t != null and is_instance_valid(t)


func _pega(i: int, no: Node3D, ponto: Vector3, dedos: Vector3, palma: Vector3, pose: Variant = "segura") -> void:
	mao[i] = [no, ponto, dedos, palma, pose]


## Mão em volta de um ponto da peça (centro + raio); dedos e palma no espaço de quem usa.
func _envolve(i: int, no: Node3D, centro: Vector3, raio: float, dedos: Vector3, palma: Vector3, pose: Variant = "segura") -> void:
	mao[i] = [no, centro, dedos, palma, pose, raio]


func _larga(i: int) -> void:
	mao[i] = null
	if t != null and is_instance_valid(t):
		t.hold[i] = null


func _vai(no: Node3D, pos: Vector3, giro: Vector3, secs: float, tr := Tween.TRANS_SINE) -> Tween:
	var tw := no.create_tween().set_parallel().set_trans(tr).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(no, "position", pos, secs)
	tw.tween_property(no, "quaternion", Quaternion.from_euler(giro), secs)
	return tw


func _peca(no: Node3D, nome: String) -> Node3D:
	return no.find_child(nome, true, false) as Node3D


func _novo(nome: String, giro := 0.0, tam := 1.3) -> Node3D:
	var g := Node3D.new()
	ancora.add_child(g)
	var n: Node3D = m._modelo(nome, g, tam)
	n.rotation.y = giro
	_solta.append(g)
	return g


const NA_MAO := {"cigarro": 1.8, "remedio": 1.7, "telefone": 1.75, "inversor": 1.5, "adrenalina": 2.1, "controle": 1.5, "algemas": 1.3}   # um tiquinho maiores que na mesa: a mão dos bichos é gorda


## A peça sai do lugar dela na mesa (de "dono") e vai para o alcance da mão.
func _da_mesa(nome: String, dono: int, vaga: int, giro := 0.0) -> Node3D:
	var g := _novo(nome, giro, NA_MAO.get(nome, 1.3))
	var lugar: Transform3D = m.lugar_item(dono, vaga)
	m.some_item(dono, vaga)
	g.global_transform = Transform3D(ancora.global_basis, lugar.origin)
	return g


## Cai no chão girando, com barulho, e some.
func _joga(no: Node3D, lado: float, som: String) -> void:
	_solta.erase(no)
	var x := no.global_transform
	var para: Vector3 = m.seat_nodes[de].global_transform * Vector3(0.75 * lado, 0.03, -0.15 + randf() * 0.2)
	var alto := 0.55
	if eu and not m.third_person:   # não passa na frente da minha cara
		para = m.seat_nodes[de].global_transform * Vector3(0.95 * lado, 0.03, -0.6 + randf() * 0.15)
		alto = 0.14
	no.reparent(m.world)
	no.global_transform = x
	var tw := no.create_tween()
	tw.tween_method(func(k: float):
		no.global_position = x.origin.lerp(para, k) + Vector3.UP * (alto * k * (1.0 - k) * 2.0 - 0.0)
		no.rotate_object_local(Vector3(0.7, 0.2, 0.6).normalized(), 0.22), 0.0, 1.0, 0.5).set_trans(Tween.TRANS_LINEAR)
	tw.tween_callback(func(): m._som(som, para))
	tw.tween_interval(6.0)
	tw.tween_property(no, "scale", Vector3.ONE * 0.01, 0.3)
	tw.tween_callback(no.queue_free)


func _fumaca(em: Vector3, r: float, cor: Color, vai: Vector3) -> void:
	Pistola.fumaca(m.world, em, r, cor, vai, 1.5)


# ---------------------------------------------------------------- a cena

const POSE_CARGA := Transform3D(Vector3(0.87, 0, -0.49), Vector3(0.19, 0.92, 0.34), Vector3(0.45, -0.39, 0.8), Vector3(0.02, -0.17, -0.5))


## Alguém vai mexer nas coisas: daqui para a frente as mãos dele são desta cena.
func comeca(seat: int) -> void:
	de = seat
	t = m.toons[de]
	eu = de == m.my_seat
	_olhos = m.seat_nodes[de].global_transform.affine_inverse() * t.olhos_mundo()
	if ancora == null:
		ancora = Node3D.new()
		m.world.add_child(ancora)
	_poe_ancora()
	mao = [null, null]
	arma = null


## As duas mãos na espingarda (ou só a esquerda), do jeito de atirar.
func mao_guarda() -> void:
	mao[0] = "arma"


func gatilho() -> void:
	mao[1] = "arma"


func usa(ev: Dictionary, s: Dictionary) -> void:
	if m.toons[m.order[ev.de]] == null:
		return
	comeca(m.order[ev.de])
	var k := str(ev.truque)
	if k == "adrenalina":
		await _adrenalina(int(ev.de), int(ev.vaga), int(ev.dono))
		if is_inside_tree() and t != null:
			k = str(ev.levou)
			await call("_" + k, _da_mesa(k, int(ev.dono), int(ev.vaga2), PI if k in DE_FRENTE else 0.0), true, ev, s)
	else:
		await call("_" + k, _da_mesa(k, int(ev.de), int(ev.vaga), PI if k in DE_FRENTE else 0.0), false, ev, s)
	_acaba()


const DE_FRENTE := ["cerveja", "remedio"]   # rótulo virado para quem segura


func _acaba() -> void:
	for i in 2:
		_larga(i)
	for n in _solta:
		if is_instance_valid(n):
			n.queue_free()
	_solta = []
	arma = null
	t = null
	de = -1


## A mão vai até a peça; se ela era de outro, vem voando para a mão.
func _busca(g: Node3D, longe: bool, i: int, ponto: Vector3, dedos: Vector3, palma: Vector3, pose: Variant = "segura", raio := -1.0) -> bool:
	if longe:
		var tw := g.create_tween()
		tw.tween_property(g, "position", Vector3(0.12, -0.34, -0.5), 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		m._som("sacar", g.global_position, -8.0)
		if not await _esp(0.22):
			return false
	else:
		# A peça desliza até o alcance da mão antes de fechar os dedos.
		var ombro: Vector3 = t.ombro_mundo(i)
		var pega: Vector3 = g.global_transform * ponto
		var limite: float = t.body.global_basis.get_scale().x * 0.38
		var ajuste := ombro + (pega - ombro).limit_length(limite) - pega
		if ajuste.length() > 0.01:
			ajuste.y = maxf(0, ajuste.y)
			g.create_tween().tween_property(g, "position", g.position + ancora.global_basis.inverse() * ajuste, 0.16).set_trans(Tween.TRANS_SINE)
			if not await _esp(0.16):
				return false
	if raio >= 0.0:
		_envolve(i, g, ponto, raio, dedos, palma, pose)
	else:
		_pega(i, g, ponto, dedos, palma, pose)
	return await _esp(0.32)


func _busca_e(g: Node3D, longe: bool, centro: Vector3, raio: float, dedos: Vector3, palma: Vector3, pose: Variant = "segura") -> bool:
	return await _busca(g, longe, 1, centro, dedos, palma, pose, raio)


# mão direita em volta de uma coisa em pé
func _busca_pote(g: Node3D, longe: bool, raio: float, alto: float) -> bool:
	return await _busca(g, longe, 1, Vector3(raio, alto, 0.01), Vector3(-0.15, 0.1, -1), Vector3(-1, 0, 0.1), "segura")


## Lupa: a espingarda vem de lado, a telha abre um dedo e a lente mostra o cartucho. Só quem usa enxerga a cor.
func _lupa(g: Node3D, longe: bool, _ev: Dictionary, s: Dictionary) -> void:
	if not await _busca_e(g, longe, Vector3(0, 0.011, 0.115), 0.012, Vector3(-0.45, 0.1, -0.9), Vector3(-0.9, -0.1, 0.3)):
		return
	_vai(g, Vector3(0.2, -0.2, -0.4), Vector3(PI / 2, 0, 0), 0.4)
	arma = Transform3D(Basis(Vector3.UP, -PI / 2) * Basis(Vector3.BACK, 0.25), Vector3(-0.02, -0.2, -0.52))
	if not await _esp(0.3):
		return
	_pega_arma_esq()
	if not await _esp(0.45):
		return
	m._som("tambor", m.arma.global_position, -5.0)
	m.arma.find_child("Tambor", true, false).create_tween().tween_property(m.arma.find_child("Tambor", true, false), "position:x", 0.078, 0.2)
	var c: Node3D = null
	var viu: Variant = s.sabe.get(s.gastos.size())
	if eu and viu != null:
		c = m._modelo("cheio" if viu else "seco", m.arma, 0.8)
		c.position = Vector3(0.078, 0.046, 0.031)
		c.rotation = Vector3(-PI / 2, 0, 0)
		_solta.append(c)
	# a lente fica bem na linha entre o olho e a janela da espingarda
	var olho := Vector3(0, -0.075, 0.07) if eu and not m.third_person else Vector3.ZERO
	var jan: Vector3 = (arma as Transform3D) * Vector3(0.078, 0.046, 0.031)
	var lente := olho.lerp(jan, 0.74) - Vector3(0, 0.039, 0.01)
	_vai(g, lente, Vector3(PI / 2, 0, 0), 0.4)
	if not await _esp(0.5):
		return
	if c != null:
		c.create_tween().tween_property(c, "scale", Vector3.ONE * 1.15, 0.25)   # a lente aumenta
		m._som("cel_tecla", g.global_position, -6.0)
		Net.toast("O próximo cartucho é CHEIO" if viu else "O próximo cartucho é SECO", 3.5)
	_vai(g, lente + Vector3(0.006, 0.004, 0.03), Vector3(PI / 2, 0, 0.1), 0.9)
	if not await _esp(1.15):
		return
	if c != null:
		c.create_tween().tween_property(c, "scale", Vector3.ONE * 0.8, 0.1)
	m.arma.find_child("Tambor", true, false).create_tween().tween_property(m.arma.find_child("Tambor", true, false), "position:x", 0.0, 0.12)
	m._som("tambor", m.arma.global_position, -5.0)
	arma = null
	_larga(0)
	# já viu: levanta e bate com a lente na mesa. O vidro quebra, o aro e o cabo ficam inteiros
	_vai(g, Vector3(0.2, -0.06, -0.42), Vector3(PI / 2 + 0.5, 0, 0), 0.3)
	if not await _esp(0.34):
		return
	var bate: Vector3 = ancora.global_position - ancora.global_basis.orthonormalized().z * 0.5 + ancora.global_basis.orthonormalized().x * 0.2
	bate.y = m.TABLE_Y + 0.03
	_vai(g, ancora.to_local(bate) + Vector3(0, 0, 0.05), Vector3(0.12, 0, 0), 0.11, Tween.TRANS_QUAD)
	if not await _esp(0.11):
		return
	_quebra_lente(g)
	if not await _esp(0.4):
		return
	_vai(g, ancora.to_local(bate) + Vector3(0.05, 0.09, 0.08), Vector3(0.9, 0, 0), 0.25)
	await _esp(0.35)


func _quebra_lente(g: Node3D) -> void:
	var some := StandardMaterial3D.new()
	some.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	some.albedo_color = Color(1, 1, 1, 0)
	var vidro := StandardMaterial3D.new()
	vidro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vidro.albedo_color = Color(0.82, 0.94, 0.96, 0.6)
	vidro.roughness = 0.05
	vidro.cull_mode = BaseMaterial3D.CULL_DISABLED
	var onde := g.global_position
	for q: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
		for i in q.mesh.get_surface_count():
			var mt := q.mesh.surface_get_material(i)
			if mt != null and mt.resource_name == "vidro":
				q.set_surface_override_material(i, some)
				onde = q.global_transform * Vector3(0, 0.008, -0.03)
	m._som("vidro", onde)
	m._som("bonk", onde, -10.0)
	for k in 14:   # cacos: pulam da mesa e param nela
		var c := MeshInstance3D.new()
		var pr := PrismMesh.new()
		pr.size = Vector3(randf_range(0.008, 0.022), randf_range(0.01, 0.026), 0.0015)
		c.mesh = pr
		c.material_override = vidro
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.world.add_child(c)
		c.global_position = onde
		var vai := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(0.04, 0.2)
		var alto := randf_range(0.03, 0.13)
		var gira := Vector3(randf(), randf(), randf()).normalized()
		var tw := c.create_tween()
		tw.tween_method(func(f: float):
			c.global_position = Vector3(onde.x, m.TABLE_Y + 0.004, onde.z) + vai * f + Vector3.UP * alto * 4.0 * f * (1.0 - f)
			c.rotate(gira, 0.3 * (1.0 - f)), 0.0, 1.0, randf_range(0.3, 0.5))
		tw.tween_property(c, "rotation", Vector3(PI / 2, 0, randf() * TAU), 0.05)
		tw.tween_interval(2.5)
		tw.tween_property(c, "scale", Vector3.ONE * 0.01, 0.3)
		tw.tween_callback(c.queue_free)


func _pega_arma_esq() -> void:   # mão esquerda no punho, arma de lado com o cano para a direita
	_pega(0, m.arma, Vector3(0.0, 0.0, 0.14), Vector3(0.5, 0.1, -0.5), Vector3(0, 1, 0.1), "tubo")


## Cerveja: abre, bebe, joga a lata fora e bombeia a espingarda: o cartucho pula.
func _cerveja(g: Node3D, longe: bool, ev: Dictionary, _s: Dictionary) -> void:
	if not await _busca_pote(g, longe, 0.036, 0.06):
		return
	_vai(g, Vector3(0.07, -0.24, -0.4), Vector3(0.25, 0, 0), 0.35)
	if not await _esp(0.25):
		return
	_pega(0, g, Vector3(-0.012, 0.155, 0.0), Vector3(0.6, -0.5, -0.4), Vector3(0.1, -1, 0), "aponta")   # o dedo no anel
	if not await _esp(0.25):
		return
	var anel := _peca(g, "Anel")
	if anel != null:
		var tw := anel.create_tween()
		tw.tween_property(anel, "rotation:x", -1.5, 0.14)
		tw.tween_property(anel, "rotation:x", -0.1, 0.18)
	m._som("lata_abre", g.global_position, 2.0)
	for k in 3:
		_fumaca(g.global_transform * Vector3(0, 0.15, 0), 0.012 + k * 0.004, Color(1, 0.96, 0.85, 0.6), Vector3(randf_range(-0.05, 0.05), 0.12, 0))
	if not await _esp(0.3):
		return
	_larga(0)
	_vai(g, _boca() + Vector3(0.0, -0.09, -0.12), Vector3(0.9, 0, 0), 0.3)
	if not await _esp(0.3):
		return
	m._som("gole", g.global_position, 3.0)
	_vai(g, _boca() + Vector3(0.0, -0.035, -0.155), Vector3(1.75, 0, 0), 0.75)
	if not await _esp(1.0):
		return
	_vai(g, Vector3(0.24, -0.2, -0.38), Vector3(0, 0, -0.4), 0.22)
	t.humor("feliz", 1.5)
	if not await _esp(0.24):
		return
	_larga(1)
	_joga(g, 1.0, "lata_cai")
	arma = m.pose_arma(0.0)
	if not await _esp(0.15):
		return
	mao = ["arma", "arma"]
	if not await _esp(0.4):
		return
	m.bombeia(bool(ev.cheio))
	if not await _esp(0.85):
		return
	arma = null
	await _esp(0.25)


## Cigarro: sai do maço, vai à boca, o isqueiro acende, uma tragada e a fumaça.
func _cigarro(g: Node3D, longe: bool, ev: Dictionary, _s: Dictionary) -> void:
	if not await _busca_e(g, longe, Vector3(0.02, 0.019, 0.05), 0.03, Vector3(-0.4, 0.1, -0.9), Vector3(-0.9, -0.3, 0)):
		return
	_vai(g, Vector3(-0.02, -0.17, -0.44), Vector3(1.05, 0, 0.1), 0.35)
	if not await _esp(0.3):
		return
	_envolve(0, g, Vector3(-0.02, 0.012, 0.06), 0.028, Vector3(0.45, 0.25, -0.85), Vector3(0.75, 0.55, 0))   # passa para a esquerda
	if not await _esp(0.25):
		return
	var c := Node3D.new()      # o cigarro vira uma peça própria: origem no filtro
	ancora.add_child(c)
	_solta.append(c)
	var cig := _peca(g, "Cig")
	var brasa := _peca(g, "Brasa")
	c.global_transform = Transform3D(g.global_basis.orthonormalized(), cig.global_position)
	brasa.reparent(cig)
	cig.reparent(c)
	brasa.visible = false
	_envolve(1, c, Vector3(0, 0, 0.015), 0.012, Vector3(-0.75, -0.2, -0.6), Vector3(-0.5, -0.6, -0.4), "fino")
	if not await _esp(0.2):
		return
	_vai(c, Vector3(0.04, -0.1, -0.42), Vector3(1.05, 0.3, 0.1), 0.25)
	if not await _esp(0.25):
		return
	# na boca: filtro para mim, ponta para a frente
	var bo := _boca()
	var giro := Vector3(0.12, PI, 0)
	if eu and not m.third_person:   # no canto da boca, de lado: eu vejo o cigarro inteiro e não só a ponta dele
		bo = Vector3(0.03, -0.235, -0.15)
		giro = Vector3(0.22, PI + 0.22, 0)
	_vai(c, bo + Vector3(0.0, 0.0, -0.03), giro, 0.45)
	if not await _esp(0.12):
		return
	_larga(0)
	_joga(g, -1.0, "clique")
	if not await _esp(0.32):
		return
	_larga(1)
	if not (eu and not m.third_person):   # preso na boca: se ele vira a cabeça, o cigarro vai junto
		c.reparent(t.head_fx)
	var iq := _novo("isqueiro", 0.0, 1.5)
	iq.position = Vector3(-0.2, -0.55, -0.35)
	var tampa := _peca(iq, "Tampa")
	var chama := _peca(iq, "Chama")
	chama.visible = false
	_envolve(0, iq, Vector3(0, 0.018, 0.0), 0.022, Vector3(0.55, 0.15, -0.8), Vector3(0.85, 0.1, 0.4), "segura")
	var ponta: Vector3 = ancora.global_transform.affine_inverse() * (c.global_transform.orthonormalized() * Vector3(0, 0, 0.152))
	_vai(iq, ponta + Vector3(-0.002, -0.093, 0.0), Vector3.ZERO, 0.45)
	if not await _esp(0.42):
		return
	if tampa != null:
		tampa.create_tween().tween_property(tampa, "rotation:z", 1.9, 0.1)
	m._som("isqueiro", iq.global_position, 3.0)
	if not await _esp(0.18):
		return
	chama.visible = true
	var luz := OmniLight3D.new()
	luz.light_color = Color(1, 0.62, 0.25)
	luz.light_energy = 0.2
	luz.omni_range = 0.6
	chama.add_child(luz)
	var pisca := chama.create_tween().set_loops(14)
	pisca.tween_property(chama, "scale", Vector3(1.1, 1.25, 1.1), 0.05)
	pisca.tween_property(chama, "scale", Vector3(0.95, 0.85, 0.95), 0.05)
	m._som("tragada", c.global_position, 2.0)
	if not await _esp(0.4):
		return
	brasa.visible = true
	var acesa := OmniLight3D.new()   # a brasa clareia quando ele puxa
	acesa.light_color = Color(1, 0.4, 0.14)
	acesa.omni_range = 0.5
	acesa.light_energy = 0.0
	brasa.add_child(acesa)
	var tb := acesa.create_tween()
	tb.tween_property(acesa, "light_energy", 0.15, 0.45)
	tb.tween_interval(0.35)
	tb.tween_property(acesa, "light_energy", 0.04, 0.5)
	_fumaca(ancora.global_transform * ponta, 0.008, Color(0.8, 0.8, 0.78, 0.35), Vector3(0, 0.12, 0))
	if not await _esp(0.35):
		return
	chama.visible = false
	if tampa != null:
		tampa.create_tween().tween_property(tampa, "rotation:z", 0.0, 0.08)
	m._som("clique", iq.global_position, -4.0)
	_vai(iq, Vector3(-0.22, -0.6, -0.3), Vector3.ZERO, 0.35)
	if not await _esp(0.45):   # segura a tragada
		return
	_larga(0)
	c.reparent(ancora)
	_envolve(1, c, Vector3(0, 0, 0.02), 0.012, Vector3(-0.8, 0.45, -0.35), Vector3(-0.3, 0, -0.9), "fino")
	t.humor("feliz", 2.0)
	_vai(c, Vector3(0.2, -0.24, -0.46), Vector3(0.15, PI + 0.9, 0), 0.4)
	if not await _esp(0.45):
		return
	for k in 9:   # solta a fumaça devagar, num sopro fino
		_fumaca(ancora.global_transform * (bo + Vector3(randf_range(-0.02, 0.02), -0.03, -0.1)), 0.012 + k * 0.0025, Color(0.8, 0.8, 0.78, 0.2), ancora.global_basis.orthonormalized() * Vector3(randf_range(-0.1, 0.1), 0.04, -0.34))
		if not await _esp(0.09):
			return
	if int(ev.ganhou) > 0:
		m._grita(de, "+1", Color(0.55, 1, 0.6))
		m._som("ficha", m.seat_nodes[de].global_transform * Vector3(0, m.TABLE_Y, -0.8))
	if not await _esp(0.25):
		return
	_larga(1)
	_joga(c, 1.0, "clique")
	await _esp(0.15)


## Remédio vencido: abre, vira na mão, engole e torce.
func _remedio(g: Node3D, longe: bool, ev: Dictionary, _s: Dictionary) -> void:
	if not await _busca_e(g, longe, Vector3(0, 0.045, 0), 0.036, Vector3(-0.35, 0.1, -0.95), Vector3(-0.95, 0, 0.2)):
		return
	_vai(g, Vector3(0.09, -0.2, -0.4), Vector3(0.1, 0, 0), 0.35)
	if not await _esp(0.35):
		return
	m._som("comprimidos", g.global_position, 2.0)
	var sac := g.create_tween().set_loops(3)
	sac.tween_property(g, "position:y", -0.16, 0.06)
	sac.tween_property(g, "position:y", -0.2, 0.06)
	if not await _esp(0.42):
		return
	var tampa := _peca(g, "Tampa")
	_envolve(0, g, Vector3(0, 0.125, 0), 0.012, Vector3(0.75, -0.1, -0.65), Vector3(0.1, -1, 0), "segura")
	if not await _esp(0.25):
		return
	if tampa != null:
		tampa.create_tween().tween_property(tampa, "rotation:z", 2.1, 0.14).set_trans(Tween.TRANS_BACK)
	m._som("clique", g.global_position, 0.0)
	var palma := Node3D.new()      # a mão esquerda vira concha embaixo
	ancora.add_child(palma)
	_solta.append(palma)
	palma.position = Vector3(-0.05, -0.27, -0.4)
	_pega(0, palma, Vector3.ZERO, Vector3(0.5, 0, -0.85), Vector3(0, 1, 0), "concha")
	if not await _esp(0.22):
		return
	_vai(g, Vector3(0.05, -0.15, -0.4), Vector3(0.1, 0, 1.9), 0.25)
	if not await _esp(0.25):
		return
	var p := _novo("comprimido", 0.0, 1.5)
	p.position = Vector3(-0.02, -0.17, -0.4)
	p.create_tween().tween_property(p, "position", palma.position + Vector3(0, 0.004, 0), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if not await _esp(0.2):
		return
	_vai(g, Vector3(0.18, -0.32, -0.4), Vector3.ZERO, 0.3)
	p.reparent(palma)
	_vai(palma, _boca() + Vector3(0, -0.03, -0.06), Vector3(0.8, 0, 0), 0.3)
	if not await _esp(0.34):
		return
	p.visible = false
	m._som("gole", ancora.global_position, 0.0)
	if not await _esp(0.2):
		return
	_larga(0)
	if not await _esp(0.55):   # e agora?
		return
	var em: Vector3 = ancora.global_transform * Vector3(0, 0.0, -0.3)
	if bool(ev.bom):
		t.humor("feliz", 2.5)
		m._grita(de, "+%d" % int(ev.ganhou) if int(ev.ganhou) > 0 else "UFA!", Color(0.55, 1, 0.6))
		m._som("ficha", em)
	else:
		t.humor("triste", 3.0)
		t.gesto("rosto", 1.2)
		m._grita(de, "-1", Color(0.7, 0.9, 0.3))
		m._som("bonk", em, -2.0)
		for k in 4:
			_fumaca(em + Vector3(randf_range(-0.08, 0.08), 0, randf_range(-0.08, 0.08)), 0.03, Color(0.55, 0.75, 0.2, 0.45), Vector3(0, 0.2, 0))
		if eu:
			m._balanca()
			m.porao.susto(0.5)
	if not await _esp(0.55):
		return
	_larga(1)
	_joga(g, 1.0, "clique")
	await _esp(0.1)


## Serra: a espingarda deitada na frente, vai e vem no cano, faísca, e a ponta cai na mesa.
func _serra(g: Node3D, longe: bool, _ev: Dictionary, _s: Dictionary) -> void:
	var lam := _peca(g, "Lamina")
	if lam != null:
		lam.rotation.y = 2.7
	if not await _busca_e(g, longe, Vector3(0, 0.016, 0.1), 0.014, Vector3(-0.7, 0.15, -0.7), Vector3(-0.45, -0.85, -0.2)):
		return
	_vai(g, Vector3(0.2, -0.16, -0.34), Vector3(0, 0.75, -PI / 2), 0.35)
	arma = Transform3D(Basis(Vector3.UP, -PI / 2 + 0.5), Vector3(-0.22, -0.218, -0.43))   # cano para a direita
	if not await _esp(0.25):
		return
	if lam != null:
		lam.create_tween().tween_property(lam, "rotation:y", 0.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	m._som("clique", g.global_position)
	_pega(0, m.arma, Vector3(0.0, 0.058, -0.17), Vector3(0.3, 0, -0.9), Vector3(0, -1, 0), "tubo")
	if not await _esp(0.4):
		return
	var corte := Vector3(0.1, -0.138, -0.47)
	_vai(g, corte, Vector3(0, 0.75, -PI / 2), 0.2)
	if not await _esp(0.22):
		return
	m._som("serra_metal", m.arma.global_position, 3.0)
	for k in 6:
		_vai(g, corte + Vector3(0.68, 0, 0.73) * (0.06 if k % 2 else -0.05) - Vector3(0, 0.003 * k, 0), Vector3(0, 0.75, -PI / 2), 0.2)
		var em: Vector3 = m.arma.global_transform * Vector3(0, 0.066, -0.104)
		for q in 2:
			_faisca(em)
		if not await _esp(0.21):
			return
	var ponta := m.arma.find_child("Ponta", true, false) as Node3D
	var cai := ponta.duplicate() as Node3D
	var x := ponta.global_transform
	ponta.visible = false
	m.world.add_child(cai)
	cai.visible = true
	cai.global_transform = x
	var fim := Vector3(x.origin.x, m.TABLE_Y + 0.014, x.origin.z)
	var tw := cai.create_tween()
	tw.tween_property(cai, "global_position", fim, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(cai, "rotation:z", cai.rotation.z + 1.2, 0.2)
	tw.tween_callback(func(): m._som("tinido", fim, 0.0))
	tw.tween_property(cai, "global_position", fim + Vector3(0.05, 0.03, 0.02), 0.09)
	tw.tween_property(cai, "global_position", fim + Vector3(0.1, 0, 0.04), 0.09)
	tw.tween_interval(2.5)
	tw.tween_property(cai, "scale", Vector3.ONE * 0.01, 0.25)
	tw.tween_callback(cai.queue_free)
	_vai(g, Vector3(0.26, -0.3, -0.34), Vector3(0, 0.75, -PI / 2), 0.3)
	if not await _esp(0.35):
		return
	arma = Transform3D(Basis(Vector3.UP, -PI / 2 + 0.3) * Basis(Vector3.RIGHT, 0.35), Vector3(-0.2, -0.2, -0.46))   # olha o estrago
	m._grita(de, "TIRA 2!", Color(1, 0.55, 0.3))
	if not await _esp(0.75):
		return
	arma = null
	_larga(0)
	await _esp(0.25)


func _faisca(em: Vector3) -> void:
	var n := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.004, 0.004, 0.014)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color = Color(1, 0.8, 0.35)
	b.material = mt
	n.mesh = b
	m.world.add_child(n)
	n.global_position = em
	var v := Vector3(randf_range(-0.5, 0.5), randf_range(0.1, 0.6), randf_range(-0.5, 0.5))
	n.look_at_from_position(em, em + v)
	var tw := n.create_tween()
	tw.tween_method(func(k: float): n.global_position = em + v * k * 0.35 - Vector3.UP * k * k * 0.3, 0.0, 1.0, 0.3)
	tw.tween_callback(n.queue_free)


## Inversor: gira o botão, as luzes trocam e um choque corre pela espingarda.
func _inversor(g: Node3D, longe: bool, _ev: Dictionary, _s: Dictionary) -> void:
	if not await _busca_e(g, longe, Vector3(0.05, 0.025, 0.01), 0.02, Vector3(-0.35, 0.1, -0.95), Vector3(-0.95, 0.1, 0.2)):
		return
	_vai(g, Vector3(0.0, -0.2, -0.44), Vector3(0.95, 0, 0), 0.35)
	if not await _esp(0.25):
		return
	_envolve(0, g, Vector3(-0.075, 0.02, 0.03), 0.02, Vector3(0.45, 0.25, -0.85), Vector3(0.8, 0.45, 0))   # a esquerda segura
	if not await _esp(0.25):
		return
	_envolve(1, g, Vector3(0.045, 0.055, 0.03), 0.0, Vector3(-0.85, 0.2, -0.5), Vector3(-0.3, -0.35, -0.9), "aponta")  # a direita gira
	if not await _esp(0.3):
		return
	var a := _peca(g, "LuzA")
	var b := _peca(g, "LuzB")
	var bot := _peca(g, "Botao")
	b.visible = false
	if bot != null:
		bot.create_tween().tween_property(bot, "rotation:y", -2.6, 0.45).set_trans(Tween.TRANS_BACK)
	m._som("inversor", g.global_position, 3.0)
	for k in 7:
		a.visible = k % 2 == 0
		b.visible = k % 2 == 1
		if not await _esp(0.07):
			return
	a.visible = false
	b.visible = true
	var luz := OmniLight3D.new()
	luz.light_color = Color(0.4, 0.7, 1)
	luz.omni_range = 1.3
	luz.light_energy = 0.0
	m.world.add_child(luz)
	_solta.append(luz)
	luz.global_position = m.arma.global_position + Vector3(0, 0.12, 0)
	var tw := luz.create_tween()
	for k in 4:
		tw.tween_property(luz, "light_energy", 3.0, 0.04)
		tw.tween_property(luz, "light_energy", 0.4, 0.07)
	tw.tween_property(luz, "light_energy", 0.0, 0.15)
	for k in 8:
		_faisca(m.arma.global_transform * Vector3(0, 0.04, randf_range(-0.35, 0.2)))
	m.arma_treme = 0.5
	if not await _esp(0.85):
		return
	_larga(1)
	_vai(g, Vector3(-0.2, -0.45, -0.4), Vector3(0.3, 0, 0.3), 0.3)
	await _esp(0.3)


## Telefone: abre, a voz fala baixinho no ouvido, fecha e quebra no meio.
func _telefone(g: Node3D, longe: bool, _ev: Dictionary, s: Dictionary) -> void:
	if not await _busca(g, longe, 1, Vector3(0.034, 0.002, 0.085), Vector3(-0.45, 0.0, -0.9), Vector3(-0.75, 0.6, -0.1)):
		return
	_vai(g, Vector3(0.07, -0.18, -0.4), Vector3(0.9, 0, 0), 0.35)
	if not await _esp(0.38):
		return
	var tampa := _peca(g, "Tampa")
	var tela := _peca(g, "Tela")
	for n in [tampa, tela]:
		if n != null:
			n.create_tween().tween_property(n, "rotation:x", -2.6, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	m._som("clique", g.global_position, 2.0)
	if not await _esp(0.4):
		return
	_vai(g, Vector3(0.17, -0.1, -0.21) if eu and not m.third_person else Vector3(0.2, -0.06, 0.04), Vector3(1.25, -0.9, 0.2), 0.35)
	if not await _esp(0.35):
		return
	m._som("telefone_voz", g.global_position, 0.0 if eu else -7.0)
	if not await _esp(1.0):
		return
	if eu:
		var k := int(s.ouviu)
		if k < 0:
			Net.toast("“...que azar.” E desligaram.", 3.5)
		else:
			Net.toast("“O %dº cartucho é %s.”" % [k - int(s.gastos.size()) + 1, "CHEIO" if s.sabe.get(k, false) else "SECO"], 4.5)
	if not await _esp(0.85):
		return
	_vai(g, Vector3(0.02, -0.2, -0.4), Vector3(1.2, 0, 0), 0.25)
	if not await _esp(0.2):
		return
	_pega(0, g, Vector3(-0.036, 0.05, -0.07), Vector3(0.35, 0.05, -1), Vector3(0.9, 0.2, 0))   # parte no meio
	if not await _esp(0.25):
		return
	var outra := Node3D.new()
	ancora.add_child(outra)
	outra.global_transform = g.global_transform
	if tampa != null:
		tampa.reparent(outra)
		tela.reparent(outra)
	_pega(0, outra, Vector3(-0.036, 0.05, -0.07), Vector3(0.35, 0.05, -1), Vector3(0.9, 0.2, 0))
	m._som("plastico_quebra", g.global_position, 3.0)
	for k in 5:
		_faisca(g.global_position)
	_vai(g, Vector3(0.14, -0.22, -0.38), Vector3(1.0, 0, -0.5), 0.14)
	_vai(outra, Vector3(-0.12, -0.22, -0.38), Vector3(1.0, 0, 0.5), 0.14)
	if not await _esp(0.25):
		return
	_larga(0)
	_larga(1)
	_joga(g, 1.0, "clique")
	_joga(outra, -1.0, "clique")
	await _esp(0.2)


## Controle: aponta para a mesa, aperta, a luz pisca e as setas viram.
func _controle(g: Node3D, longe: bool, _ev: Dictionary, s: Dictionary) -> void:
	if not await _busca(g, longe, 1, Vector3(0.036, 0.002, 0.05), Vector3(-0.4, 0.0, -0.9), Vector3(-0.75, 0.6, 0)):
		return
	_vai(g, Vector3(0.05, -0.17, -0.44), Vector3(0.95, 0.15, 0), 0.4)
	if not await _esp(0.4):
		return
	_envolve(0, g, Vector3(-0.075, 0.05, 0.035), 0.0, Vector3(0.85, 0.25, -0.45), Vector3(0.2, -0.8, -0.5), "aponta")
	if not await _esp(0.35):
		return
	var bot := _peca(g, "Botao")
	if bot != null:
		var tw := bot.create_tween()
		tw.tween_property(bot, "position:y", 0.0135, 0.06)
		tw.tween_property(bot, "position:y", 0.017, 0.12)
	m._som("botao_controle", g.global_position, 3.0)
	var luz := _peca(g, "Luz")
	for k in 6:
		if luz != null:
			luz.visible = k % 2 == 1
		if k == 2:
			m._som("controle_bip", g.global_position, 1.0)
			m.vira_setas(int(s.sentido))
			m.porao._pisca = 0.35
		if not await _esp(0.1):
			return
	_larga(0)
	if not await _esp(0.55):
		return
	_larga(1)
	_joga(g, 1.0, "clique")
	await _esp(0.2)


## Adrenalina: tira a tampa com a outra mão, crava no peito e o mundo acelera.
func _adrenalina(gi: int, vaga: int, _dono: int) -> void:
	var g := _da_mesa("adrenalina", gi, vaga, PI)     # agulha virada para mim
	if not await _busca_e(g, false, Vector3(0, 0.021, -0.075), 0.018, Vector3(-0.75, 0.25, -0.6), Vector3(-0.45, -0.25, 0.85), "fino"):
		return
	_vai(g, Vector3(0.05, -0.17, -0.44), Vector3(0.1, -1.2, 0), 0.32)
	if not await _esp(0.25):
		return
	var tampa := _peca(g, "Tampa")
	_envolve(0, g, Vector3(0.0, 0.021, 0.14), 0.014, Vector3(0.75, 0.25, -0.6), Vector3(0.45, -0.25, 0.85), "fino")
	if not await _esp(0.25):
		return
	var tp := Node3D.new()
	ancora.add_child(tp)
	tp.global_transform = g.global_transform
	if tampa != null:
		tampa.reparent(tp)
	_envolve(0, tp, Vector3(0.0, 0.021, 0.14), 0.014, Vector3(0.75, 0.25, -0.6), Vector3(0.45, -0.25, 0.85), "fino")
	_vai(tp, Vector3(-0.16, -0.2, -0.42), Vector3(0.1, -1.2, 0.5), 0.16)
	m._som("clique", g.global_position, 1.0)
	if not await _esp(0.2):
		return
	_larga(0)
	_joga(tp, -1.0, "clique")
	_vai(g, Vector3(0.07, -0.16, -0.5), Vector3(0.45, 0.25, 0), 0.2)   # recua para pegar força
	if not await _esp(0.22):
		return
	_vai(g, Vector3(0.04, -0.27, -0.3), Vector3(0.5, 0.15, 0), 0.08, Tween.TRANS_QUAD)
	if not await _esp(0.08):
		return
	m._som("injecao", g.global_position, 4.0)
	t.humor("susto", 1.6)
	if eu:
		m.porao.agita()
		m._balanca()
	var bot := _peca(g, "Botao")
	if bot != null:
		bot.create_tween().tween_property(bot, "position:z", bot.position.z - 0.012, 0.2)
	if not await _esp(0.55):
		return
	_vai(g, Vector3(0.2, -0.25, -0.38), Vector3.ZERO, 0.18)
	if not await _esp(0.2):
		return
	_larga(1)
	_joga(g, 1.0, "clique")
	await _esp(0.12)


## Algemas: giram na mão, voam e fecham nos pulsos do outro, que fica preso até perder a vez.
func _algemas(g: Node3D, longe: bool, ev: Dictionary, _s: Dictionary) -> void:
	if not await _busca(g, longe, 1, Vector3(0.047, 0.012, 0.03), Vector3(-0.1, 0.1, -1), Vector3(-0.2, -1, 0), "fino"):
		return
	_vai(g, Vector3(0.1, -0.13, -0.44), Vector3(1.2, PI / 2, -PI / 2 + 0.3), 0.35)
	if not await _esp(0.4):
		return
	m._som("algema", g.global_position, -6.0)
	var bal := g.create_tween()       # balança para o outro ver
	bal.tween_property(g, "rotation:z", -PI / 2 - 0.4, 0.2)
	bal.tween_property(g, "rotation:z", -PI / 2 + 0.3, 0.2)
	if not await _esp(0.42):
		return
	_larga(1)
	_solta.erase(g)
	var em: int = m.order[ev.em]
	var x := g.global_transform
	g.reparent(m.world)
	g.global_transform = x
	var fim := _pulsos(em)
	var tw := g.create_tween()
	tw.tween_method(func(k: float):
		var y := x.interpolate_with(fim, k)
		g.global_transform = Transform3D(y.basis * Basis(Vector3.UP, (1.0 - k) * TAU * 2.0), y.origin + Vector3.UP * 0.25 * sin(k * PI)), 0.0, 1.0, 0.45)
	if not await _esp(0.45):
		return
	g.queue_free()   # a de voar some e a de verdade fecha em volta dos pulsos
	_prende(em, false)
	m._grita(em, "PRESO!", Color(0.75, 0.85, 1))
	if em == m.my_seat:
		m._balanca()
	await _esp(0.7)


const Algema := preload("res://scripts/pavio/algema.gd")


func _prende(seat: int, ja: bool) -> void:
	if presos.has(seat):
		_solta_preso(seat)
	var a := Algema.new()
	m.world.add_child(a)
	a.setup(m, seat, ja)
	presos[seat] = a
	if not ja:
		a.fecha()


## Onde a algema cai ao ser jogada: entre as mãos de quem vai ser preso.
func _pulsos(seat: int) -> Transform3D:
	var x: Transform3D = m.seat_nodes[seat].global_transform
	return Transform3D(x.basis.orthonormalized(), x * Vector3(0, m.TABLE_Y + 0.1, -0.44))


## A mesa mudou: solta quem já perdeu a vez e prende quem devia estar preso (cheguei no meio, ou a cena foi pulada).
func confere_presos(ps: Array) -> void:
	if de >= 0:   # alguém está usando um item: o estado na tela ainda é o de antes
		return
	for seat in presos.keys():
		var gi: int = m.order.find(seat)
		if gi < 0 or gi >= ps.size() or not ps[gi].preso:
			if gi >= 0 and gi < ps.size() and int(ps[gi].vidas) > 0 and m.state.get("phase", "") == "play":
				m._grita(seat, "PERDEU A VEZ", Color(0.75, 0.85, 1))
			_solta_preso(seat)
	for gi in ps.size():
		if ps[gi].preso and int(ps[gi].vidas) > 0 and gi < m.order.size() and not presos.has(m.order[gi]) and m.toons[m.order[gi]] != null:
			_prende(m.order[gi], true)


func _solta_preso(seat: int) -> void:
	var g: Node3D = presos[seat]
	presos.erase(seat)
	if is_instance_valid(g):
		g.solta()


## Boca de quem usa, na âncora.
func _boca() -> Vector3:
	if eu and not m.third_person:
		return Vector3(0, -0.2, -0.13)
	var f: Array = m.Toon.FOCINHO.get(str(t.look.get("id", "")), [])   # focinho comprido: a boca fica mais à frente
	return Vector3(0, -0.13, -0.16) if f.is_empty() else Vector3(0, f[0].y - 0.27, f[0].z - f[1].z + 0.115)
