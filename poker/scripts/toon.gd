## Boneco cartoon (bicho ou humano) com "física de desenho animado":
## respira, pisca, estica e amassa, os olhos saltam, sai fumaça, estrelas giram...
## Montado só com formas simples + contorno preto (casca invertida), sombreado "toon".
extends Node3D

var look: Dictionary = {}
var standing := false
var arm_pivots: Array[Node3D] = []   # [esquerdo, direito] (só em pé)
var leg_pivots: Array[Node3D] = []
var elbow_pivots: Array[Node3D] = []
var knee_pivots: Array[Node3D] = []
static var _parts := {}
const Dancas := preload("res://scripts/dancas.gd")
const Poses := preload("res://scripts/poses.gd")
static var _chibis := {}             # corpo inteiro do Blender (cena), por espécie
var esq: Skeleton3D                  # ossos do corpo macio (null = corpo antigo, de peças)
var chest: Node3D                    # peito: ombros, cabeça e enfeites acompanham a coluna
var peito := Vector3.ZERO            # curva da coluna agora
var _peito_v := Vector3.ZERO
var _peito_alvo := Vector3.ZERO
const BARRIGA_Y := 0.09              # altura das dobras da coluna
const PEITO_Y := 0.2
var _coluna: Array = [Transform3D.IDENTITY, Transform3D.IDENTITY]   # barriga e peito agora
var _pulso: Array = [Vector2.ZERO, Vector2.ZERO]     # punho mole: atrasa atrás da mão [dobra, lado]
var _pulso_v: Array = [Vector2.ZERO, Vector2.ZERO]
var _mao_antes: Array = [null, null]
var _mao_vel: Array = [Vector3.ZERO, Vector3.ZERO]
var _dedos: Array = [0.35, 0.35]     # dedos: 0 abertos .. 1 fechados
var _pe_rola: Array = [0.0, 0.0]     # tornozelo no passo (negativo = ponta para baixo)
var _pan := 0.0                      # barriga que balança
var _pan_v := 0.0
var _hip_y := 0.0
var _hip_v := 0.0
var _antes: Variant = null           # posição e velocidade no quadro anterior (inércia do corpo todo)
var _vel := Vector3.ZERO
var _giro_antes := 0.0
var _inercia := Vector3.ZERO         # empurrão que a coluna sente ao arrancar, frear e virar
var pose_idle := true                # pose parada própria (desliga na 1ª pessoa: a mão tapava a câmera)
var sem_braco := false               # some com o braço direito (na 1ª pessoa quem aparece é o braço da arma)
var _shoulder: Array = []            # ombros, quadris e cabeça em repouso
var _mao_comp := 0.06
var _head0 := Vector3.ZERO
var _grosso := Vector3.ONE           # engrossa/estica o corpo (sentado na mesa é mais comprido)
var _pernas: Array = []              # sentado: [quadril, joelho, pé] fixos
var _pe_nos: Array = []              # sapato escolhido por cima da pata
const Roupas := preload("res://scripts/roupas.gd")
static var _heads := {}              # cabeças do Blender (cenas), carregadas uma vez
var brows: Array = []                # sobrancelhas [esquerda, direita] (só modelos novos)
var ears: Array = []                 # orelhas que balançam (só modelos novos)
var girar: Array = []                # peças que rodam (hélice do boné)
var girar_z: Array = []              # corda de boneco
var asas: Array = []                 # [nó, lado]: asas batendo
var _humor := ""                     # "", "bravo", "triste", "susto", "feliz": sobrancelhas
var _humor_ate := 0.0
var _hide_mouth := false             # boca fechada some (o sorriso já é do modelo)
const DANCES := ["samba", "forro", "frevo", "passinho", "ginga", "disco", "robo", "deslize", "galinha", "sapateado", "onda", "agachadinho"]
const DANCE_SECS := 16.0   # dança até cansar (ou até a pessoa andar)
var _beat0 := 0.0
var _prop: Node3D          # sombrinha do frevo
const CHIBI := 0.7      # em pé: tronco e membros mais curtos (cabeça grande, estilo chibi)
var body_y := 0.45   # malhas do corpo (Blender), carregadas uma vez
var hand_points: Array[Vector3] = []
var tail: Node3D                     # rabo (à parte: some da câmera de quem é o dono)
## Mão presa num ponto do mundo (taco, copo, corrimão...): Vector3 ou null. [esquerda, direita]
## Se ficar longe demais o braço estica, como em desenho antigo.
var hold: Array = [null, null]
var carry: Node3D                    # objeto na mão direita (garrafa, copo, dardo)
var carry_grip := 0.09               # onde a mão pega, a partir da base do objeto
var carry_tilt := 0.0
var fingers: Array = [[], []]        # [indicador, polegar] de cada mão (apontar, joinha)
var lean := 0.0                      # curva o corpo para a frente (tacada de sinuca, bêbado...)
var bebado := 0.0                    # 0 sóbrio .. 1 trançando as pernas
var gesture := ""                    # gesto das mãos em andamento (vale sentado e em pé)
var _gest_t := 0.0
var _gest_secs := 1.0
var _gest_at: Variant = null         # ponto do mundo para "jogar" e "apontar"
var _arms: Array = []                # medidas de cada braço em repouso (para dobrar e esticar)
## Braços estilo Big Walk: 0 = solto, 1 = para cima, 2 = aberto para o lado. [esquerdo, direito]
var arm_pose := [0, 0]
var walk_speed := 0.0               # 0 parado; >0 andando (o lobby informa)
var arm_kick := 0.0                 # coice da pistola no braço direito (some sozinho)
var sitting := false                # em pé, mas sentado numa cadeira/sofá do salão (coxa para a frente, canela para baixo)
var _walk_phase := 0.0
var emote := ""                     # emote em andamento (roda do B)
var _emote_t := 0.0   # true = em pé (menu/personalização); false = sentado na mesa
var layer := 1
var body: Node3D        # tudo que estica/amassa (pivô no assento da cadeira)
var head: Node3D        # pescoço: o main.gd gira para olhar
var head_fx: Node3D     # efeitos por cima do olhar (tremer, girar, inclinar)
var eyes: Array = []    # nós dos olhos (piscar / saltar)
var pupils: Array = []  # pupilas: olham para a câmera de quem está jogando
var _gaze := Vector2.ZERO
var _wander := Vector2.ZERO
var _wander_t := 0.0
var mouth: MeshInstance3D
var face_quad: MeshInstance3D   # só humanos: o rosto desenhado pela pessoa
var mic_level := 0.0
var mouth_wide := 1.0          # boca mais larga (sapo, hipopótamo...)
var smoke_from := Vector3.ZERO  # ponta do cigarro (solta fumacinha)
var _smoke_t := 0.0

var _t := 0.0
var _phase := 0.0
var _blink := 2.0
var _busy := false
var _popping := false
var _talk_until := 0.0
var _outline: StandardMaterial3D


var pintar_depois: Array = []       # [nó, cor]: enfeites com cor escolhida pela pessoa


func setup(l: Dictionary, lyr: int) -> void:
	look = l
	if look.has("pele"):
		look = look.duplicate()
		look["skin0"] = look.get("skin", Color.WHITE)
		look["skin"] = Roupas.cor(look.pele)
	layer = lyr
	_phase = randf() * TAU
	_blink = randf_range(1.0, 4.0)
	_outline = StandardMaterial3D.new()
	_outline.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_outline.albedo_color = Color(0.05, 0.03, 0.04)
	_outline.cull_mode = BaseMaterial3D.CULL_FRONT
	_outline.grow = true
	_outline.grow_amount = 0.007
	body = Node3D.new()
	body_y = (0.338 if _chibi() != null else 0.3) if standing else 0.45
	body.position = Vector3(0, body_y, 0)
	add_child(body)
	_build_body()
	head = Node3D.new()
	head.position = Vector3(0, 0.6 * CHIBI - 0.05 if standing else 0.53, 0)   # cabeça encostada no tronco, sem pescoço
	body.add_child(head)
	head_fx = Node3D.new()
	head.add_child(head_fx)
	if _new_model():   # cabeça nova encaixa no pescoço da camisa
		head.position.y -= 0.045
	_head0 = head.position
	if not _head_model():
		_build_head()
		Roupas.chapeu(self, str(look.get("hat", "")), 0.31 if species() == "frog" else 0.38, 1.0)
		if species() == "human":
			Roupas.rosto(self, str(look.get("rosto", "")), [Vector3(-0.07, 0.24, -0.15), Vector3(0.07, 0.24, -0.15)], 0.05, Vector3(0, 0.13, -0.19), 1.0)
		else:
			Roupas.rosto(self, str(look.get("rosto", "")), [eyes[0].position, eyes[1].position], 0.058, mouth.position, 1.0)
	for par in pintar_depois:
		Roupas.tingir(par[0], par[1])
	_apply_layer(self)
	_ossos()


## Corpo macio de uma peça só (tools/blender_chibi.py). null = modelo clássico, de peças.
func _chibi() -> PackedScene:
	var id := str(look.get("id", ""))
	if id != "human" and not _new_model():
		return null
	if id == "human":
		var st := (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Settings")
		if st != null and st.bonecos_classicos:
			return null
	var sp := species()
	if not _chibis.has(sp):
		var path := "res://assets/models/chibi_%s.glb" % sp
		_chibis[sp] = load(path) if ResourceLoader.exists(path) else null
	return _chibis[sp]


static func _eixo(at: Vector3, dir: Vector3) -> Transform3D:
	return Transform3D(Basis(_turn(Vector3.DOWN, dir)), at)   # -Y do osso aponta para "dir"


const L1 := 0.133
const L2 := 0.146
const PERNA := 0.16
## Largura e fundura do peito de cada corpo: os enfeites por cima acompanham.
const PEITO := {"human": [0.98, 1.0], "tortoise": [1.05, 1.2], "raccoon": [0.98, 1.08], "owl": [1.2, 1.3], "bulldog": [1.12, 1.16], "cat": [0.86, 0.9],
	"lion": [1.1, 1.1], "hippo": [1.5, 1.85], "critter": [0.9, 0.94], "frog": [1.08, 1.22], "pig": [1.3, 1.52], "chicken": [1.12, 1.32],
	"gator": [1.1, 1.15], "capybara": [1.25, 1.38], "dog": [1.0, 1.04], "donkey": [0.94, 1.1], "sloth": [1.06, 1.18], "toucan": [1.02, 1.14]}


## Monta a malha com ossos e pinta com as cores do personagem.
func _build_chibi(cols: Dictionary) -> void:
	var root := _chibi().instantiate()
	esq = root.find_children("*", "Skeleton3D", true, false)[0]
	var mi := root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	esq.get_parent().remove_child(esq)
	esq.owner = null
	if mi.get_parent() != esq:
		mi.get_parent().remove_child(mi)
		esq.add_child(mi)
	mi.owner = null
	root.queue_free()
	esq.transform = Transform3D.IDENTITY
	mi.transform = Transform3D.IDENTITY
	mi.skeleton = NodePath("..")
	body.add_child(esq)
	var sk := mi.skin.duplicate() as Skin
	for i in sk.get_bind_count():   # cada osso deitado no rumo do membro: dá para esticar ao longo dele
		var nm := str(sk.get_bind_name(i))
		var b := sk.get_bind_bone(i) if nm == "" else esq.find_bone(nm)
		nm = esq.get_bone_name(b)
		var at := esq.get_bone_global_rest(b).origin
		if nm == "dedos_E":
			_mao_comp = at.distance_to(esq.get_bone_global_rest(esq.find_bone("mao_E")).origin)
		var dir := Vector3.DOWN
		if nm.begins_with("braco") or nm.begins_with("ante") or nm.begins_with("mao") or nm.begins_with("dedos"):
			dir = Vector3(sin(deg_to_rad(48)) * (-1.0 if nm.ends_with("E") else 1.0), -cos(deg_to_rad(48)), 0)
		sk.set_bind_pose(i, _eixo(at, dir).affine_inverse())
	mi.skin = sk
	mi.extra_cull_margin = 1.0
	for i in mi.mesh.get_surface_count():
		var sm := mi.mesh.surface_get_material(i) as BaseMaterial3D
		var key := sm.resource_name if sm != null else "pele"
		var pm := _mat(sm.albedo_color if key.begins_with("cor_") else cols.get(key, cols.pele))
		if key in ["camisa", "manga", "barriga"] and cols.get("_estampa", true):
			Roupas.estampar(pm, str(look.get("estampa", "")))
		if key in ["camisa", "barriga"] and look.has("desenho"):
			if _tinta == null:
				desenhar(Roupas.ler_desenho(look.desenho))
			var con := _outline.duplicate() as StandardMaterial3D
			con.next_pass = _tinta
			pm.next_pass = con
		mi.set_surface_override_material(i, pm)


var _tinta: StandardMaterial3D      # desenho da camisa, por cima do pano


## Põe (ou troca ao vivo) o desenho da camisa.
func desenhar(px: PackedByteArray) -> void:
	if _tinta == null:
		_tinta = StandardMaterial3D.new()
		_tinta.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		_tinta.alpha_scissor_threshold = 0.5
		_tinta.texture_repeat = false
		_tinta.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_tinta.roughness = 0.9
		_tinta.grow = true
		_tinta.grow_amount = 0.0012
	_tinta.albedo_texture = ImageTexture.create_from_image(Roupas.imagem_desenho(px))


## Leva os ossos aos pivôs (que a animação move): o corpo inteiro dobra macio.
func _ossos() -> void:
	if esq == null:
		return
	var b1 := Basis.from_euler(peito * 0.5)   # a curva se divide entre a cintura e o peito
	var cb := b1 * b1
	var p1 := Vector3(0, BARRIGA_Y * _grosso.y, 0)
	var rest := Vector3(0, PEITO_Y * _grosso.y, 0)
	var base := p1 + b1 * (rest - p1)
	_osso("quadril", Transform3D(Basis.IDENTITY, Vector3.ZERO), _grosso)
	_osso("barriga", Transform3D(b1, p1), _grosso * Vector3(1.0 + _pan * 0.6, 1.0 - _pan, 1.0 + _pan * 0.9))
	var resp := 1.0 + sin(_t * 2.4 + _phase) * 0.018   # o peito enche de ar
	_osso("peito", Transform3D(cb, base), _grosso * Vector3(resp, 1, resp))
	chest.transform = Transform3D(cb, base)
	head.position = base + cb * (_head0 - rest)
	var g := Vector3(_grosso.x, 1, _grosso.x)
	for i in 2:
		# clavícula: o ombro sobe com o braço erguido e vai um pouco para onde a mão vai
		var mt: Vector3 = arm_pivots[i].basis * ((_arms[i].elbow as Vector3).normalized())
		var om := Vector3(0, maxf(0.0, mt.y + 0.2) * 0.028, mt.z * 0.016) * _grosso.y
		(arm_pivots[i] as Node3D).position = base + cb * ((_shoulder[i] as Vector3) + om - rest)
	# a animação segue do ponto dela (_cru); a colisão entra só no que aparece, suavizada: assim o braço não treme
	_cru = [arm_pivots[0].quaternion, elbow_pivots[0].quaternion, arm_pivots[1].quaternion, elbow_pivots[1].quaternion]
	if sem_colisao == false:
		_desclipar()
		var livre := [arm_pivots[0].quaternion, elbow_pivots[0].quaternion, arm_pivots[1].quaternion, elbow_pivots[1].quaternion]
		if _visto.size() == 4:
			for j in 4:
				var i := j / 2
				var no: Node3D = arm_pivots[i] if j % 2 == 0 else elbow_pivots[i]
				# o desvio da colisão muda devagar; o movimento da animação passa inteiro
				var desvio: Quaternion = (_cru[j] as Quaternion).inverse() * (livre[j] as Quaternion)
				_desvio[j] = (_desvio[j] as Quaternion).slerp(desvio, clampf(_passo_dt * (30.0 if hold[i] != null else (7.0 if emote in DANCES else 11.0)), 0.0, 1.0)).normalized()
				no.quaternion = ((_cru[j] as Quaternion) * (_desvio[j] as Quaternion)).normalized()
		_visto = livre
	for i in 2:
		var n: String = ["E", "D"][i]
		var ap: Node3D = arm_pivots[i]
		var m: Dictionary = _arms[i]
		var f: float = m.f
		var thin := g * Vector3(1.0 / sqrt(f), 1, 1.0 / sqrt(f))
		if sem_braco and i == 1:
			thin = Vector3.ONE * 0.001
		var a: Vector3 = m.elbow
		var b: Vector3 = m.hand
		var eb: Basis = ap.basis * elbow_pivots[i].basis
		var el: Vector3 = ap.position + ap.basis * (a * f)
		var ax := Basis(_turn(Vector3.DOWN, a))
		var bx := Basis(_turn(Vector3.DOWN, b))
		_osso("braco_" + n, Transform3D(ap.basis * ax, ap.position), Vector3(thin.x, a.length() * f / L1 * minf(thin.y, 1.0), thin.z))
		_osso("ante_" + n, Transform3D(eb * bx, el), Vector3(thin.x, b.length() * f / L2 * minf(thin.y, 1.0), thin.z))
		var pu: Vector2 = _pulso[i]
		var mb := eb * bx * Basis.from_euler(Vector3(pu.x, 0, pu.y))
		var me := minf(thin.y, 1.0) * lerpf(1.0, _grosso.x, 0.6)
		var mp: Vector3 = el + eb * (b * f)
		_osso("mao_" + n, Transform3D(mb, mp), Vector3.ONE * me)
		# dedos fecham para o lado da palma (que olha para o corpo)
		var dd: float = _dedos[i]
		_osso("dedos_" + n, Transform3D(mb * Basis(Vector3.BACK, dd * 1.25 * (1.0 if i == 0 else -1.0)), mp + mb * Vector3(0, -_mao_comp * me, 0)), Vector3.ONE * me)
		var pes: Transform3D
		if standing:
			var lp: Node3D = leg_pivots[i]
			var kb: Basis = lp.basis * knee_pivots[i].basis
			var kn: Vector3 = lp.position + lp.basis * knee_pivots[i].position
			var ft: Vector3 = kn + kb * Vector3(0, -PERNA, 0)
			_osso("coxa_" + n, Transform3D(lp.basis * Basis(_turn(Vector3.DOWN, knee_pivots[i].position)), lp.position), Vector3.ONE)
			_osso("canela_" + n, Transform3D(kb, kn), Vector3.ONE)
			# o tornozelo compensa: o pé tenta ficar paralelo ao chão
			var plano := body.basis.orthonormalized().inverse() * Basis(Vector3.UP, lp.rotation.y)
			pes = Transform3D(Basis(kb.get_rotation_quaternion().slerp(plano.get_rotation_quaternion(), 0.0 if sitting or emote == "mortal" else 0.75)) * Basis(Vector3.RIGHT, _pe_rola[i]), ft)
		else:
			var q: Array = _pernas[i]
			_osso("coxa_" + n, _eixo(q[0], q[1] - q[0]), Vector3(g.x, (q[0] as Vector3).distance_to(q[1]) / PERNA, g.z))
			_osso("canela_" + n, _eixo(q[1], q[2] - q[1]), Vector3(g.x, (q[1] as Vector3).distance_to(q[2]) / PERNA, g.z))
			pes = Transform3D(Basis.IDENTITY, q[2])
		var pesc := Vector3.ONE if _pe_nos.is_empty() else Vector3(0.72, 0.8, 0.62)
		_osso("pe_" + n, pes, pesc)
		# saindo do chão o calcanhar sobe e a ponta do pé fica: dobra nos dedos
		_osso("ponta_" + n, Transform3D(pes.basis * Basis(Vector3.RIGHT, maxf(0.0, -float(_pe_rola[i])) * 0.8), pes * (Vector3(0, -0.05, -0.07) * pesc)), pesc)
		if not _pe_nos.is_empty():
			(_pe_nos[i] as Node3D).transform = pes


var _cru: Array = []
var _visto: Array = []
var _desvio: Array = [Quaternion.IDENTITY, Quaternion.IDENTITY, Quaternion.IDENTITY, Quaternion.IDENTITY]
var _passo_dt := 0.016
var sem_colisao := false   # só para o teste comparar


## Pontos do braço no espaço do corpo: [ombro, cotovelo, pulso, ponta da mão].
func braco_pontos(i: int) -> Array:
	var ap: Node3D = arm_pivots[i]
	var f: float = _arms[i].f
	var e: Vector3 = ap.position + ap.basis * ((_arms[i].elbow as Vector3) * f)
	var b: Vector3 = ap.basis * (elbow_pivots[i].basis * ((_arms[i].hand as Vector3) * f))
	return [ap.position, e, e + b, e + b + b.normalized() * 0.075]


## Tira o ponto (com raio r) de dentro do tronco e da cabeça. Espaço do corpo.
func fora_do_corpo(p: Vector3, r: float) -> Vector3:
	var q := chest.transform.affine_inverse() * p + Vector3(0, PEITO_Y * _grosso.y, 0)
	var y := q.y / _grosso.y
	if y > -0.03 and y < 0.35:
		var t := smoothstep(0.24, 0.36, y)   # afina para o pescoço
		var pf: Array = PEITO[species()]
		var rx := 0.139 * _grosso.x * lerpf(pf[0], 0.6, t) + r
		var rz := 0.12 * _grosso.z * lerpf(pf[1], 0.6, t) + r
		var d := Vector2(q.x / rx, q.z / rz)
		if d.length() < 1.0:
			d = d.normalized() if d.length() > 0.01 else Vector2(0, -1)
			q.x = d.x * rx
			q.z = d.y * rz
	p = chest.transform * (q - Vector3(0, PEITO_Y * _grosso.y, 0))
	var c := head.position + Vector3(0, 0.21, 0)
	var rh := Vector3(0.175, 0.165, 0.17) + Vector3.ONE * r
	var h := (p - c) / rh
	if h.length() < 1.0:
		p = c + (h.normalized() if h.length() > 0.01 else Vector3.FORWARD) * rh
	return p


## Colisão do próprio corpo: depois da animação, tira cotovelo, antebraço e mão de dentro do tronco e da cabeça,
## e separa um braço do outro. Mão presa em alguma coisa (carta, taco, copo) fica onde está.
func _desclipar() -> void:
	var fat := maxf(1.0, absf((_shoulder[0] as Vector3).x) / 0.16)
	var dir_ab := Vector3.INF
	for volta in 8:
		var mexeu := false
		for i in 2:
			var side := -1.0 if i == 0 else 1.0
			var pt := braco_pontos(i)
			var e := fora_do_corpo(pt[1], 0.034 * fat)
			var h: Vector3 = pt[2]
			if hold[i] == null:
				h = fora_do_corpo(h, 0.04)
				h += fora_do_corpo(pt[3], 0.036) - (pt[3] as Vector3)
				var meio := (e + h) * 0.5
				h += (fora_do_corpo(meio, 0.034 * fat) - meio) * 1.5
			if e.distance_to(pt[1]) + h.distance_to(pt[2]) > 0.002:
				mexeu = true
				if e.distance_to(pt[1]) > 0.004:   # cotovelo dentro: gira em volta do eixo ombro-mão até achar lugar livre
					var eixo := (h - (pt[0] as Vector3)).normalized()
					var raio: Vector3 = (pt[1] as Vector3) - (pt[0] as Vector3)
					raio -= eixo * raio.dot(eixo)
					var meio0: Vector3 = (pt[1] as Vector3) - raio
					var melhor := 1e9
					for g in 13:
						var ang := (g - 6) * 0.35
						var cand := meio0 + raio.rotated(eixo, ang)
						var custo := cand.distance_to(fora_do_corpo(cand, 0.034 * fat)) + absf(ang) * 0.0035
						if custo < melhor:
							melhor = custo
							e = cand
					if melhor > 0.004 and hold[i] == null:   # braço esticado raspando no corpo: traz a mão para fora e dobra mais
						var sai := fora_do_corpo(e, 0.034 * fat) - e
						h += sai * 1.6
						h = h.lerp((pt[0] as Vector3) + Vector3(0.02 * side, -0.03, -0.2), 0.12) if h.z < 0.02 else h.lerp((pt[0] as Vector3) + Vector3(0.12 * side, -0.12, 0.02), 0.2)
						e += sai
				_mira_braco(i, h, e, side)
		if hold[0] != null and hold[1] != null:
			continue
		var a := braco_pontos(0)
		var b := braco_pontos(1)
		var perto := Geometry3D.get_closest_points_between_segments(a[1], a[3], b[1], b[3])
		var v := perto[1] - perto[0]
		var falta := 0.076 * sqrt(fat) - v.length()
		if falta <= 0.002:
			if not mexeu:
				return
		else:
			# cruzando os braços: um passa por fora do outro; juntando as mãos: cada uma para o seu lado
			var cruzou: bool = (a[2] as Vector3).x > (b[2] as Vector3).x
			var dir := (Vector3(0, 0.35, -1) if cruzou else Vector3(1, 0, 0)).normalized()
			if v.length() > 0.02 and v.dot(dir) > 0.0:
				dir = v.normalized()
			if volta >= 3:   # não coube de lado (a barriga empurra de volta): um braço passa na frente do outro
				if dir_ab == Vector3.INF:
					dir_ab = (dir + Vector3(0, 0.25, -1.2)).normalized()
				dir = dir_ab
			var qa := 0.0 if hold[0] != null else (1.0 if hold[1] != null else 0.5)
			_mira_braco(0, (a[2] as Vector3) - dir * falta * qa * 1.4, (a[1] as Vector3) - dir * falta * qa * 0.5, -1.0)
			_mira_braco(1, (b[2] as Vector3) + dir * falta * (1.0 - qa) * 1.4, (b[1] as Vector3) + dir * falta * (1.0 - qa) * 0.5, 1.0)


func _mira_braco(i: int, mao: Vector3, cotovelo: Vector3, side: float) -> void:
	var f: float = _arms[i].f
	var ap: Node3D = arm_pivots[i]
	_reach(ap, elbow_pivots[i], (_arms[i].elbow as Vector3) * f, (_arms[i].hand as Vector3) * f, mao, cotovelo - ap.position + Vector3(0.02 * side, 0, 0), 1.0)


func _osso(nome: String, x: Transform3D, esc: Vector3) -> void:
	var b := esq.find_bone(nome)
	esq.set_bone_pose_position(b, x.origin)
	esq.set_bone_pose_rotation(b, x.basis.get_rotation_quaternion())
	esq.set_bone_pose_scale(b, esc)


## Coluna com molinha: o peito chega atrasado e passa um pouco do ponto (nada fica duro).
func _mola(delta: float) -> void:
	var dt := clampf(delta, 0.001, 0.033)
	# inércia do corpo todo: arrancou, freou ou virou → a coluna fica para trás e depois passa do ponto
	var emp := Vector3.ZERO
	var pos := global_position if is_inside_tree() else Vector3.ZERO
	var giro := global_rotation.y if is_inside_tree() else 0.0
	if _antes != null and pos.distance_to(_antes) < 1.0:
		var v := (pos - (_antes as Vector3)) / maxf(delta, 0.001)
		var ac := ((v - _vel) / maxf(delta, 0.001)).limit_length(30.0)
		_vel = _vel.lerp(v, 0.4)
		var lo := global_basis.orthonormalized().inverse() * ac
		emp = Vector3(lo.z * 0.012, clampf(angle_difference(_giro_antes, giro) / maxf(delta, 0.001), -8, 8) * -0.05, lo.x * -0.012)
	_antes = pos
	_giro_antes = giro
	_inercia = _inercia.lerp(emp, clampf(dt * 9.0, 0.0, 1.0))
	var antes_v := _peito_v
	_peito_v += ((_peito_alvo + _inercia - peito) * 120.0 - _peito_v * 11.0) * dt
	peito = (peito + _peito_v * dt).clamp(Vector3.ONE * -0.75, Vector3.ONE * 0.75)
	# barriga: chacoalha com o quique do quadril; os gordinhos muito mais
	var gordo := clampf((float(PEITO[species()][1]) - 0.9) * 1.6, 0.25, 1.5)
	var hy := body.position.y
	var ay := clampf((hy - _hip_y) / dt - _hip_v, -1.5, 1.5)
	_hip_v = (hy - _hip_y) / dt
	_hip_y = hy
	_pan_v += (-_pan * 260.0 - _pan_v * 9.0) * dt + ay * 0.55 * gordo + (_peito_v - antes_v).x * 0.05 * gordo
	_pan = clampf(_pan + _pan_v * dt, -0.1 * gordo, 0.1 * gordo)
	# punhos e dedos moles: seguem a mão com atraso
	for i in 2:
		var pt := braco_pontos(i)
		var m: Vector3 = pt[2]
		if _mao_antes[i] == null:
			_mao_antes[i] = m
		var v := ((m - (_mao_antes[i] as Vector3)) / dt).limit_length(4.0)
		_mao_antes[i] = m
		var eb: Basis = arm_pivots[i].basis * elbow_pivots[i].basis * Basis(_turn(Vector3.DOWN, _arms[i].hand))
		var l := eb.inverse() * v
		var preso: bool = hold[i] != null or (i == 1 and carry != null) or int(arm_pose[i]) in [4, 5]
		var alvo := Vector2.ZERO if preso else Vector2(l.z, -l.x) * 0.42
		var pv: Vector2 = _pulso_v[i]
		pv += ((alvo - (_pulso[i] as Vector2)) * 190.0 - pv * 13.0) * dt
		_pulso_v[i] = pv
		_pulso[i] = ((_pulso[i] as Vector2) + pv * dt).limit_length(0.75)
		var fecha := 0.32 + sin(_t * 0.9 + i * 2.0 + _phase) * 0.12   # solta: dedos meio dobrados, mexendo de leve
		if preso and int(arm_pose[i]) != 5:
			fecha = 0.8
		elif int(arm_pose[i]) in [5, 6] or emote in ["joinha", "flexao", "bravo"] or gesture in ["soco", "apontar"]:
			fecha = 1.0
		elif int(arm_pose[i]) in [1, 2] or emote in ["acenar", "comemorar", "palmas", "facepalm"] or gesture in ["palmas", "comemorar", "susto", "rosto", "facepalm", "ombros"]:
			fecha = 0.02
		elif gesture == "tamborilar" and i == 1:
			fecha = 0.3 + sin(_t * 18.0) * 0.25
		_dedos[i] = lerpf(_dedos[i], fecha, clampf(dt * 9.0, 0.0, 1.0))


## Cabeça modelada no Blender (tools/blender_cabecas.py): olhos, sobrancelhas, orelhas e chapéu são peças separadas.
## Topo da cabeça e largura de cada um: para o chapéu escolhido encaixar.
const HEAD_FIT := {
	"tartaruga": [0.4, 0.95], "guaxinim": [0.385, 1.0], "coruja": [0.385, 1.08], "buldogue": [0.365, 1.02], "gata": [0.385, 1.0],
	"ziriguidum": [0.375, 1.0], "jonento": [0.4, 0.85], "jubisco": [0.385, 0.95], "coaxo": [0.45, 0.85, 0.02], "porco": [0.385, 1.05],
	"galinha": [0.385, 0.82], "jacare": [0.44, 0.8, 0.05], "capivara": [0.37, 0.85], "caramelo": [0.39, 0.95], "burro": [0.4, 0.8],
	"preguica": [0.395, 1.0], "tucano": [0.37, 0.85]}


static func _head_scene(id: String) -> PackedScene:
	if not _heads.has(id):
		var path := "res://assets/models/cabeca_%s.glb" % id
		_heads[id] = load(path) if ResourceLoader.exists(path) else null
	return _heads[id]


## Usa o modelo novo? (Opções → Modelo dos personagens; bicho que só existe no novo sempre usa o novo)
func _new_model() -> bool:
	var id := str(look.get("id", ""))
	if _head_scene(id) == null:
		return false
	var st := get_node_or_null("/root/Settings") if is_inside_tree() else (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Settings")
	return st == null or not st.bonecos_classicos or not look.get("classico", true)


func _head_model() -> bool:
	if not _new_model():
		return false
	var id := str(look.id)
	var root := _head_scene(id).instantiate() as Node3D
	head_fx.add_child(root)
	for m in root.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var small := mi.name.begins_with("Pupila")
		for i in mi.mesh.get_surface_count():
			var sm := mi.mesh.surface_get_material(i) as BaseMaterial3D
			var key := sm.resource_name if sm != null else ""
			var hc := sm.albedo_color if sm != null else Color.WHITE
			if key.begins_with("pele") and look.has("pele"):   # outra cor de pele/pelo: os tons acompanham
				hc = Color.from_hsv((look.skin as Color).h, (look.skin as Color).s, clampf((look.skin as Color).v * hc.v / maxf((look.skin0 as Color).v, 0.1), 0.0, 1.0))
			var mt := _mat(hc, not small and key not in ["preto", "olho"])
			mt.set_meta("olho", small or key in ["olho", "preto"])
			if key in ["ouro", "joia", "joia2"]:
				mt.metallic = 0.4
				mt.roughness = 0.25
			mi.set_surface_override_material(i, mt)
	var er := 0.055
	for s in ["E", "D"]:
		var e := root.find_child("Olho_" + s, true, false) as MeshInstance3D
		e.set_meta("base", e.position)
		eyes.append(e)
		er = maxf(e.mesh.get_aabb().size.y * 0.42, 0.04)
		var p := e.find_child("Pupila_" + s, true, false) as Node3D
		p.set_meta("range", e.mesh.get_aabb().size.x * 0.13)
		pupils.append(p)
		for pair in [["Sobr_", brows], ["Orelha_", ears]]:
			var n := root.find_child(pair[0] + s, true, false) as Node3D
			if n != null:
				n.set_meta("base", n.position)
				n.set_meta("rot", n.rotation)
				pair[1].append(n)
	var b := root.find_child("Boca", true, false) as Node3D
	mouth_wide = b.scale.x
	_hide_mouth = true
	_mouth(b.position + Vector3(0, 0, 0.004))
	var fit: Array = HEAD_FIT.get(id, [0.38, 1.0])
	var hat := str(look.get("hat", ""))
	var own := root.find_child("Chapeu", true, false) as Node3D
	if own != null:
		own.visible = hat == ""
		if hat == "":
			Roupas._tinta_depois(self, own, "cor_hat")
	Roupas.chapeu(self, hat, fit[0], fit[1], fit[2] if fit.size() > 2 else 0.0)
	Roupas.rosto(self, str(look.get("rosto", "")), [eyes[0].position, eyes[1].position], er, b.position, fit[1])
	return true


func species() -> String:
	return str(look.get("species", "human"))


# ---------------------------------------------------------------- formas

func _mat(c: Color, outline := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	m.roughness = 0.55
	m.rim_enabled = true
	m.rim = 0.35
	if outline:
		m.next_pass = _outline
	return m


func _put(parent: Node3D, mesh: Mesh, c: Color, pos: Vector3, sc := Vector3.ONE, rot := Vector3.ZERO, outline := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(c, outline)
	mi.position = pos
	mi.scale = sc
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


func _ball(parent: Node3D, r: float, c: Color, pos: Vector3, sc := Vector3.ONE, outline := true) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2
	s.radial_segments = 18
	s.rings = 9
	return _put(parent, s, c, pos, sc, Vector3.ZERO, outline)


func _cone(parent: Node3D, r: float, h: float, c: Color, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = 0.0
	m.bottom_radius = r
	m.height = h
	m.radial_segments = 12
	return _put(parent, m, c, pos, Vector3.ONE, rot)


func _cyl(parent: Node3D, r: float, h: float, c: Color, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = h
	m.radial_segments = 20
	return _put(parent, m, c, pos, Vector3.ONE, rot)


func _ring(parent: Node3D, r: float, c: Color, pos: Vector3) -> MeshInstance3D:
	var m := TorusMesh.new()
	m.inner_radius = r - 0.008
	m.outer_radius = r
	m.rings = 20
	m.ring_segments = 6
	return _put(parent, m, c, pos, Vector3.ONE, Vector3(90, 0, 0), false)


## Cápsula de "a" até "b" (braços, pernas, rabo).
func _limb(parent: Node3D, a: Vector3, b: Vector3, r: float, c: Color) -> MeshInstance3D:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = a.distance_to(b) + r * 2
	m.radial_segments = 12
	m.rings = 4
	var mi := _put(parent, m, c, Vector3.ZERO)
	var y := (b - a).normalized()
	var x := y.cross(Vector3(0, 0, 1))
	if x.length() < 0.01:
		x = y.cross(Vector3(1, 0, 0))
	x = x.normalized()
	mi.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2)
	return mi


## Peça do corpo feita no Blender. Com "b": estica de "a" até "b" (a malha mede "length" para baixo).
func _part(parent: Node3D, name: String, cols: Dictionary, a: Vector3, b := Vector3.INF, length := -1.0) -> MeshInstance3D:
	if not _parts.has(name):
		var ps: PackedScene = load("res://assets/models/corpo_%s.glb" % name)
		var inst := ps.instantiate()
		var found := inst.find_children("*", "MeshInstance3D", true, false)
		_parts[name] = (found[0] as MeshInstance3D).mesh
		inst.free()
	var mesh: Mesh = _parts[name]
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	for i in mesh.get_surface_count():
		var sm := mesh.surface_get_material(i)
		var key := sm.resource_name if sm != null else "pele"
		var c: Color = (sm as BaseMaterial3D).albedo_color if key.begins_with("cor_") else cols.get(key, cols.get("pele", Color.WHITE))   # cor_*: cor própria do modelo
		var pm := _mat(c, key != "botao")
		if key in ["camisa", "manga"]:
			Roupas.estampar(pm, str(look.get("estampa", "")))
		mi.set_surface_override_material(i, pm)
	parent.add_child(mi)
	if b == Vector3.INF:
		mi.position = a
		return mi
	var full: float = {"braco_sup": 0.22, "braco_inf": 0.2, "coxa": 0.26, "canela": 0.26, "canela_ave": 0.26}.get(name, 0.2) if length < 0 else length
	var y := (a - b).normalized()
	var x := y.cross(Vector3(0, 0, 1))
	if x.length() < 0.01:
		x = y.cross(Vector3(1, 0, 0))
	x = x.normalized()
	var stretch := a.distance_to(b) / full if length < 0 else 1.0
	mi.transform = Transform3D(Basis(x, y * stretch, x.cross(y)), a)
	return mi


func _apply_layer(n: Node) -> void:
	if n is VisualInstance3D:
		(n as VisualInstance3D).layers = layer
	for c in n.get_children():
		_apply_layer(c)


# ---------------------------------------------------------------- corpo e cabeça

## Corpo de cada bicho nos modelos novos (tools/blender_corpos.py): formato do tronco, mão e pé.
const FORMA := {
	"tortoise": ["pera", "pata", "pata"], "raccoon": ["normal", "pata", "pata"], "owl": ["pera", "pena", "ave"], "bulldog": ["forte", "pata", ""],
	"cat": ["fina", "pata", "pata"], "lion": ["forte", "pata", "pata"], "hippo": ["gordo", "pata", "pata"], "critter": ["fina", "pata", "pata"],
	"frog": ["pera", "ra", "ra"], "pig": ["redondo", "casco", "casco"], "chicken": ["pera", "pena", "ave"], "gator": ["forte", "escama", "garra"],
	"capybara": ["redondo", "pata", "pata"], "dog": ["normal", "pata", "pata"], "donkey": ["fina", "casco", "casco"], "sloth": ["pera", "garra", "garra"],
	"toucan": ["fina", "pena", "ave"]}
## Formato → [escala da roupa por cima, largura dos ombros, grossura dos braços e pernas]
const MEDIDA := {"gordo": [Vector3(1.5, 1, 1.62), 1.34, 1.42], "redondo": [Vector3(1.22, 1, 1.36), 1.14, 1.16], "pera": [Vector3(1.08, 1, 1.08), 0.98, 1.0], "forte": [Vector3(1.14, 1, 1.18), 1.16, 1.24],
	"fina": [Vector3(0.94, 1, 0.95), 0.95, 0.9], "normal": [Vector3(1.03, 1, 1.05), 1.0, 1.04]}

func _pe_cols(cols: Dictionary, sp: String) -> Dictionary:
	if sp != "frog":
		return cols
	var c := cols.duplicate()
	c["pele"] = Color(1.0, 0.45, 0.1)
	return c


func _build_body() -> void:
	var skin: Color = look.get("skin", Color.WHITE)
	var shirt: Color = look.get("shirt", Color.GRAY)
	var sp := species()
	var dressed := look.has("camisa") or look.has("roupa") or look.has("estampa")   # a pessoa escolheu a roupa
	if look.has("camisa"):
		shirt = Roupas.cor(look.camisa)
	var kind := str(look.get("roupa", ""))
	if kind == "sem":
		shirt = skin
	var arm: Color = skin if sp != "human" or dressed else shirt
	var naked: bool = sp == "frog" and not dressed   # sapo sem camisa: corpo verde com barriga clara
	if naked:
		shirt = skin
	# corpo modelado no Blender (tools/blender_corpo.py): cada material recebe a cor do personagem
	var pants := shirt.darkened(0.5) if kind != "sem" else Color(0.2, 0.28, 0.5)
	var bird: bool = sp in ["chicken", "toucan"]
	var shoe := Color(1.0, 0.45, 0.1) if sp == "frog" or bird else Color(0.12, 0.08, 0.06)
	if look.has("calca"):
		pants = Roupas.cor(look.calca)
	if look.has("sapato"):
		shoe = Roupas.cor(look.sapato)
	var forma: Array = FORMA.get(sp, []) if _new_model() else []
	var med: Array = MEDIDA[forma[0]] if not forma.is_empty() else [Vector3.ONE, 1.0, 1.0]
	var pe := str(forma[2]) if not forma.is_empty() and not look.has("sapato") else ""   # escolheu sapato: põe o sapato
	var cols := {"gola": shirt.darkened(0.22), "camisa": shirt, "calca": pants, "cinto": Color(0.1, 0.07, 0.05), "botao": Color(0.95, 0.85, 0.5),
		"manga": shirt, "pele": arm, "luva": Color(0.98, 0.98, 0.96), "sapato": shoe, "sola": shoe.darkened(0.45)}
	if naked and not look.has("calca"):   # sapo pelado: só uma bermudinha
		cols["calca"] = skin.darkened(0.35)
	if kind == "regata":
		cols["manga"] = arm
	var arm_cols := cols.duplicate()
	if kind in ["longa", "terno"]:
		arm_cols["pele"] = shirt
	var leg_cols := cols.duplicate()
	if kind == "saia":
		leg_cols["calca"] = skin
	var trunk: Node3D = body
	var soft := _chibi() != null
	if soft:
		cols["barriga"] = skin.lerp(Color(1, 0.96, 0.86), 0.6) if kind == "sem" and sp != "human" else shirt
		cols["_estampa"] = kind != "sem" and not naked
		cols["pele"] = skin
		cols["braco"] = shirt if kind in ["longa", "terno"] else arm
		cols["perna"] = skin if kind == "saia" or naked else cols["calca"]
		if naked:
			cols["barriga"] = Color(0.86, 0.92, 0.55)
			cols["gola"] = skin
		if kind == "sem":
			cols["gola"] = skin
		if not standing:
			_grosso = Vector3(1.14, 1.4, 1.14)
		_build_chibi(cols)
		chest = Node3D.new()
		chest.position.y = PEITO_Y * _grosso.y
		body.add_child(chest)
		trunk = Node3D.new()
		trunk.position.y = -chest.position.y
		trunk.scale = Vector3(0.95, CHIBI, 0.95) if standing else Vector3(1.08, 0.97, 1.08)
		chest.add_child(trunk)
		med = [Vector3(PEITO[sp][0], 1, PEITO[sp][1]), 1.0, 1.0]
	elif standing:
		trunk = Node3D.new()
		trunk.scale = Vector3(0.95, CHIBI, 0.95)
		body.add_child(trunk)
	var torso: Node3D = null if soft else _part(trunk, "tronco" if forma.is_empty() else "tronco_" + str(forma[0]), cols, Vector3.ZERO)
	var over := Node3D.new()   # roupa por cima acompanha o formato do corpo
	over.scale = med[0]
	trunk.add_child(over)
	Roupas.corpo(self, over, look, shirt, pants)
	if not soft and kind == "sem" and sp not in ["human", "frog"]:   # sem camisa: barriga clarinha
		_ball(over, 0.12, skin.lerp(Color(1, 0.96, 0.86), 0.6), Vector3(0, 0.27, -0.058), Vector3(0.95, 1.35, 0.68), false)
	if not soft and forma.is_empty() and sp == "hippo":   # um pouco mais largo, mas sem virar bola
		torso.scale = Vector3(1.12, 1.0, 1.1)
	if naked and not soft:
		_ball(over, 0.13, Color(0.86, 0.92, 0.55), Vector3(0, 0.3, -0.06), Vector3(0.95, 1.3, 0.62), false)   # barriga clara
		for k in 7:   # pintinhas nas costas
			var a := k * 1.7
			_ball(over, 0.016, skin.darkened(0.3), Vector3(sin(a) * 0.12, 0.22 + k * 0.045, 0.115), Vector3.ONE, false)
	if sp == "lion" and not dressed:   # casaco de pele e correntão de ouro
		for k in 9:
			var a := PI * (0.15 + 0.7 * k / 8.0)
			_ball(over, 0.065, Color(0.45, 0.32, 0.22), Vector3(cos(a) * 0.17, 0.5 - sin(a) * 0.02, -0.03 - sin(a) * 0.1))
		for k in 9:
			var a := PI * (0.2 + 0.6 * k / 8.0)
			_ball(over, 0.016, Color(1.0, 0.8, 0.2), Vector3(cos(a) * 0.1, 0.47 - sin(a) * 0.12, -0.13), Vector3.ONE, false)
		_ball(over, 0.032, Color(1.0, 0.82, 0.25), Vector3(0, 0.34, -0.14))
	if sp == "tortoise" and str(look.get("costas", "")) == "" and not forma.is_empty():
		_part(over, "casco", {}, Vector3.ZERO)
	elif sp == "tortoise" and str(look.get("costas", "")) == "":   # casco nas costas
		_ball(trunk, 0.24, Color(0.4, 0.3, 0.15), Vector3(0, 0.32, 0.12), Vector3(1.0, 1.15, 0.65))
		_ball(trunk, 0.19, Color(0.55, 0.42, 0.2), Vector3(0, 0.33, 0.17), Vector3(0.95, 1.1, 0.5))
	for s in [-1.0, 1.0]:
		var shoulder := Vector3(0.148 * s, 0.43, 0)
		var elbow := Vector3(0.26 * s, 0.28, -0.14)
		var hand := Vector3(0.17 * s, 0.4, -0.36)
		var ap: Node3D = body        # pai do braço
		var o := Vector3.ZERO        # origem do pai
		if standing:   # em pé: pivô no ombro (balança, levanta com Q/E) e no cotovelo (dobra)
			shoulder = Vector3(0.145 * s, 0.43 * CHIBI, 0)
			elbow = Vector3(0.2 * s, 0.18, -0.01)
			hand = Vector3(0.21 * s, 0.04, -0.04)
		shoulder.x *= med[1]   # corpo largo: braços mais para fora
		elbow.x += (float(med[1]) - 1.0) * 0.2 * s
		hand.x += (float(med[1]) - 1.0) * 0.23 * s
		if soft:   # juntas no lugar dos ossos do modelo
			var omb := absf(esq.get_bone_global_rest(esq.find_bone("braco_E")).origin.x)
			if standing:
				shoulder.x = omb * s
				elbow = shoulder + Vector3(0.38 * omb * s, -0.12, -0.01)
				hand = elbow + Vector3((0.01 + (omb - 0.145) * 0.4) * s, -0.14, -0.035)
			else:
				shoulder.x = omb * 1.1 * s
				elbow.x = shoulder.x + 0.1 * s
			_shoulder.append(shoulder)
		ap = Node3D.new()
		ap.position = shoulder
		body.add_child(ap)
		o = shoulder
		arm_pivots.append(ap)
		var sup: Node3D = Node3D.new() if soft else _part(ap, "braco_sup", arm_cols, Vector3.ZERO, elbow - o)
		if soft:
			ap.add_child(sup)
		var fat := Vector3(med[2], 1, med[2])
		sup.basis = sup.basis.scaled_local(fat)
		var hp := Node3D.new()       # antebraço e mão
		hp.position = elbow - o
		ap.add_child(hp)
		var ho := elbow
		elbow_pivots.append(hp)
		var inf: Node3D = Node3D.new() if soft else _part(hp, "braco_inf", arm_cols, Vector3.ZERO, hand - ho)
		if soft:
			hp.add_child(inf)
		inf.basis = inf.basis.scaled_local(fat)
		if soft:
			pass   # a mão já é da mesma malha
		elif not forma.is_empty():   # mão do bicho
			var mc := cols.duplicate()
			if sp == "frog": mc["pele"] = Color(1.0, 0.45, 0.1)
			var mh := _part(hp, "mao_" + str(forma[1]), mc, hand - ho, hand - ho + (hand - elbow).normalized() * 0.1, 0.1)
			mh.basis = mh.basis.scaled_local(Vector3.ONE * lerpf(1.0, med[2], 0.6))
		elif sp == "frog":   # mão laranja com dedos de bolinha
			var orange := Color(1.0, 0.45, 0.1)
			_ball(hp, 0.045, orange, hand - ho, Vector3(1.0, 0.7, 1.1))
			for k in 4:
				var fa := deg_to_rad(-60.0 + k * 40.0)
				var tip := hand + Vector3(sin(fa) * 0.065 * s, 0.0, -cos(fa) * 0.065)
				_limb(hp, hand - ho, tip - ho, 0.011, orange)
				_ball(hp, 0.018, orange, tip - ho, Vector3.ONE, false)
		else:
			_part(hp, "luva", cols, hand - ho, hand - ho + (hand - elbow).normalized() * 0.1, 0.1)
		var fd := (hand - elbow).normalized()   # dedos que aparecem só quando aponta ou faz joinha
		var fi := 0 if s < 0 else 1
		fingers[fi] = [_limb(hp, hand - ho + fd * 0.07, hand - ho + fd * 0.155, 0.016, arm if sp != "frog" else Color(1.0, 0.45, 0.1)),
			_limb(hp, hand - ho + fd * 0.045 + Vector3(0, 0, -0.03), hand - ho + fd * 0.045 + Vector3(0, 0, -0.115), 0.019, arm if sp != "frog" else Color(1.0, 0.45, 0.1))]
		for f in fingers[fi]:
			f.visible = false
		hand_points.append(hand - o)
		var kids: Array = []
		for c in hp.get_children():
			if c != inf:
				kids.append([c, (c as Node3D).position])
		_arms.append({"sup": sup, "sup_b": sup.basis, "inf": inf, "inf_b": inf.basis, "kids": kids, "elbow": elbow - o, "hand": hand - ho, "f": 1.0})
		# pernas e sapatões
		var hip := Vector3(0.085 * s * lerpf(1.0, med[1], 0.75), 0.08 * (CHIBI if standing else 1.0), 0)
		if soft:
			var hr := esq.get_bone_global_rest(esq.find_bone("coxa_" + ("E" if s < 0 else "D"))).origin
			hip = hr
			if standing:
				var lp := Node3D.new()
				lp.position = hip
				body.add_child(lp)
				leg_pivots.append(lp)
				var kp := Node3D.new()
				kp.position = Vector3(0.005 * s, -PERNA, 0)
				lp.add_child(kp)
				knee_pivots.append(kp)
			else:
				_pernas.append([Vector3(hip.x * 1.1, 0.075, 0), Vector3(hip.x * 1.2, 0.06, -0.32), Vector3(hip.x * 1.2, -0.31, -0.35)])
			if look.has("sapato") and sp not in ["human", "bulldog"]:
				var pn := Node3D.new()
				body.add_child(pn)
				var sh := _part(pn, "sapato", cols, Vector3(0, -0.012, -0.01))
				sh.scale = Vector3(1.32, 1.25, 1.2)
				_pe_nos.append(pn)
		elif standing:   # pivô no quadril e no joelho
			var lp := Node3D.new()
			lp.position = hip
			body.add_child(lp)
			leg_pivots.append(lp)
			var cx := _part(lp, "coxa", leg_cols, Vector3.ZERO, Vector3(0.005 * s, -0.16, 0))
			cx.basis = cx.basis.scaled_local(Vector3(lerpf(1.0, med[2], 0.6), 1, lerpf(1.0, med[2], 0.6)))
			var kp := Node3D.new()
			kp.position = Vector3(0.005 * s, -0.16, 0)
			lp.add_child(kp)
			knee_pivots.append(kp)
			_part(kp, "canela_ave" if pe == "ave" else "canela", leg_cols, Vector3.ZERO, Vector3(0, -0.16, 0), -1.0)
			var sh := _part(kp, "sapato" if pe == "" else "pe_" + pe, _pe_cols(cols, sp), Vector3(0, -0.17, 0))
			if pe != "":
				sh.scale = Vector3.ONE * 1.08
			elif sp == "frog":
				sh.scale = Vector3(1.25, 0.6, 1.1)
		else:   # sentado: coxa para a frente, canela para baixo
			var knee := Vector3(0.1 * s, 0.06, -0.32)
			var foot := Vector3(0.1 * s, -0.34, -0.36)
			_part(body, "coxa", leg_cols, hip, knee)
			_part(body, "canela_ave" if pe == "ave" else "canela", leg_cols, knee, foot)
			_part(body, "sapato" if pe == "" else "pe_" + pe, _pe_cols(cols, sp), foot + Vector3(0, -0.01, 0))
	# rabos
	tail = Node3D.new()
	body.add_child(tail)
	if not forma.is_empty():   # rabo liso modelado no Blender
		if ResourceLoader.exists("res://assets/models/corpo_rabo_%s.glb" % sp):
			var rb := _part(tail, "rabo_" + sp, cols, Vector3.ZERO)
			if not standing:
				rb.position.y = 0.02
		return
	if sp == "raccoon":
		for k in 6:
			var f := k / 5.0
			var col := Color(0.15, 0.15, 0.17) if k % 2 == 0 else skin
			_ball(tail, 0.075 - f * 0.015, col, Vector3(0.18 + f * 0.2, 0.05 + f * 0.25 + sin(f * 3.0) * 0.05, 0.15 + f * 0.08))
	elif sp == "cat":
		for k in 7:
			var f := k / 6.0
			_ball(tail, 0.04, skin, Vector3(0.2 + f * 0.12, 0.05 + f * 0.4, 0.15 + sin(f * 4.0) * 0.08))
	elif sp == "critter" and _new_model():   # rabão de raposa
		for k in 7:
			var f := k / 6.0
			_ball(tail, 0.045 + sin(f * PI) * 0.055, skin if k < 5 else Color(1, 0.9, 0.76), Vector3(0.05 + f * 0.24, 0.06 + f * f * 0.3, 0.14 + sin(f * 2.4) * 0.13))
	elif sp in ["lion", "donkey"] and _new_model():   # rabo fino com tufo
		for k in 7:
			var f := k / 6.0
			_ball(tail, 0.02 if k < 6 else 0.05, skin if k < 6 else Color(0.35, 0.17, 0.08), Vector3(0.03 + f * 0.17, 0.08 + sin(f * 3.0) * 0.1, 0.14 + f * 0.17))
	elif sp == "gator":   # rabão com espinhos
		for k in 9:
			var f := k / 8.0
			_ball(tail, 0.1 * (1.0 - f * 0.82), skin, Vector3(sin(f * 2.2) * 0.16, 0.08 - f * 0.04, 0.12 + f * 0.36))
			_cone(tail, 0.02 * (1.2 - f), 0.05, skin.darkened(0.3), Vector3(sin(f * 2.2) * 0.16, 0.08 - f * 0.04 + 0.1 * (1.0 - f * 0.8), 0.12 + f * 0.36))
	elif sp == "pig":   # rabinho enrolado
		for k in 12:
			var f := k / 11.0
			_ball(tail, 0.013, skin, Vector3(cos(f * TAU * 1.6) * 0.035, 0.13 + sin(f * TAU * 1.6) * 0.035, 0.13 + f * 0.08), Vector3.ONE, k % 3 == 0)
	elif sp == "dog":
		for k in 6:
			var f := k / 5.0
			_ball(tail, 0.034 - f * 0.012, skin, Vector3(0.02 + sin(f * 2.0) * 0.05, 0.12 + f * 0.24, 0.14 + sin(f * 2.6) * 0.08))
	elif bird:   # penas do rabo
		for k in 5:
			_ball(tail, 0.05, skin if sp == "chicken" else [Color(0.12, 0.12, 0.16), Color(0.85, 0.15, 0.15)][k % 2], Vector3((k - 2) * 0.05, 0.16 + (0.12 if sp == "chicken" else -0.06) - absf(k - 2) * 0.02, 0.19), Vector3(0.6, 1.9, 0.5))


func _build_head() -> void:
	var skin: Color = look.get("skin", Color.WHITE)
	var sp := species()
	var hs := Vector3.ONE
	match sp:
		"tortoise": hs = Vector3(0.9, 0.95, 1.05)
		"owl": hs = Vector3(1.12, 1.0, 1.0)
		"bulldog": hs = Vector3(1.25, 0.95, 1.0)
		"frog": hs = Vector3(1.3, 0.78, 1.05)
		"hippo": hs = Vector3(1.2, 1.05, 1.1)
		"lion": hs = Vector3(1.05, 1.0, 1.0)
		"critter": hs = Vector3(0.95, 1.12, 1.0)
	_ball(head_fx, 0.19, skin, Vector3(0, 0.2, 0), hs)

	if sp == "human":
		var quad := QuadMesh.new()
		quad.size = Vector2(0.3, 0.3)
		face_quad = MeshInstance3D.new()
		face_quad.mesh = quad
		face_quad.position = Vector3(0, 0.2, -0.193)
		face_quad.rotation_degrees = Vector3(0, 180, 0)
		head_fx.add_child(face_quad)
		_mouth(Vector3(0, 0.13, -0.19))
		mouth.visible = false
		return

	# olhos grandes de desenho animado
	var er := 0.058
	var ex := 0.072
	var ey := 0.25
	var iris := Color(0.05, 0.05, 0.05)
	match sp:
		"owl":
			er = 0.08
			ex = 0.088
			iris = Color(1.0, 0.6, 0.1)
		"bulldog":
			er = 0.05
			ex = 0.085
			ey = 0.26
		"cat":
			iris = Color(0.3, 0.85, 0.3)
		"tortoise":
			er = 0.052
		"frog":
			er = 0.085
			ex = 0.11
			ey = 0.36
			iris = Color(0.95, 0.3, 0.05)
		"hippo":
			er = 0.047
			ex = 0.085
			ey = 0.32
		"critter":
			er = 0.064
			ex = 0.066
			ey = 0.27
			iris = Color(0.2, 0.6, 0.25)
	for s in [-1.0, 1.0]:
		var eye := Node3D.new()
		eye.position = Vector3(ex * s, ey, -0.15)
		eye.set_meta("base", eye.position)
		head_fx.add_child(eye)
		_ball(eye, er, Color(1, 1, 1), Vector3.ZERO, Vector3(1.0, 1.18, 0.7))
		var pupil := Node3D.new()   # íris + pupila + brilho: anda dentro do olho seguindo quem está olhando
		eye.add_child(pupil)
		pupil.set_meta("range", er * (0.18 if sp == "frog" else 0.32))
		pupils.append(pupil)
		if iris != Color(0.05, 0.05, 0.05):
			_ball(pupil, er * 0.55, iris, Vector3(0, 0, -er * 0.55), Vector3(1, 1, 0.5), false)
		if sp == "frog":   # olho vermelho grande, pupila horizontal e pálpebra verde por cima
			_ball(pupil, er * 0.82, iris, Vector3(0, 0, -er * 0.3), Vector3(1, 1, 0.6), false)
			_ball(pupil, er * 0.3, Color(0.03, 0.03, 0.03), Vector3(0, 0, -er * 0.72), Vector3(1.6, 0.8, 0.5), false)
			_ball(eye, er * 1.06, skin, Vector3(0, er * 0.52, 0.01), Vector3(1.0, 0.55, 0.8))
		else:
			_ball(pupil, er * 0.35, Color(0.03, 0.03, 0.03), Vector3(0, 0, -er * 0.7), Vector3(1, 1.2, 0.5), false)
		_ball(pupil, er * 0.12, Color(1, 1, 1), Vector3(er * 0.15, er * 0.2, -er * 0.82), Vector3.ONE, false)
		eyes.append(eye)

	match sp:
		"tortoise":
			_mouth(Vector3(0, 0.12, -0.175))
			_ball(head_fx, 0.08, Color(0.85, 0.85, 0.88), Vector3(0, 0.37, 0.06))   # coque de vó
			_glasses(ex, ey, er)
		"raccoon":
			_ball(head_fx, 0.192, Color(0.12, 0.12, 0.14), Vector3(0, 0.25, -0.005), Vector3(1.03, 0.36, 0.92), false)  # máscara
			_ball(head_fx, 0.075, Color(0.95, 0.95, 0.95), Vector3(0, 0.15, -0.17), Vector3(1.0, 0.75, 1.2))
			_ball(head_fx, 0.028, Color(0.05, 0.05, 0.05), Vector3(0, 0.18, -0.255))
			_mouth(Vector3(0, 0.1, -0.2))
			for s in [-1.0, 1.0]:
				_cone(head_fx, 0.065, 0.13, skin, Vector3(0.12 * s, 0.37, 0.02), Vector3(0, 0, -25 * s))
			# boné virado pra frente
			_ball(head_fx, 0.2, Color(0.85, 0.2, 0.18), Vector3(0, 0.29, 0.0), Vector3(1.0, 0.6, 1.0))
			var brim := BoxMesh.new()
			brim.size = Vector3(0.24, 0.018, 0.16)
			_put(head_fx, brim, Color(0.85, 0.2, 0.18), Vector3(0, 0.32, -0.21), Vector3.ONE, Vector3(-8, 0, 0))
		"owl":
			_cone(head_fx, 0.035, 0.1, Color(1.0, 0.65, 0.15), Vector3(0, 0.16, -0.2), Vector3(-150, 0, 0))
			_mouth(Vector3(0, 0.09, -0.17))
			for s in [-1.0, 1.0]:
				_cone(head_fx, 0.045, 0.12, skin.darkened(0.25), Vector3(0.14 * s, 0.38, 0), Vector3(0, 0, -30 * s))
			_glasses(ex, ey, er)
			# gravata borboleta: no colarinho, logo abaixo do queixo (o tronco em pé é mais curto que o sentado)
			var tie := Node3D.new()
			tie.position = Vector3(0, 0.455 * (CHIBI if standing else 1.0), -0.118)
			tie.rotation.x = 0.35   # acompanha a curva do peito
			body.add_child(tie)
			for s in [-1.0, 1.0]:
				var wing := _cone(tie, 0.038, 0.066, Color(0.85, 0.15, 0.2), Vector3(0.034 * s, 0, 0), Vector3(0, 0, 90 * s))
				wing.scale = Vector3(1, 1, 0.45)
			_ball(tie, 0.015, Color(0.62, 0.08, 0.13), Vector3(0, 0, -0.006), Vector3(1, 1.15, 0.9))
		"bulldog":
			for s in [-1.0, 1.0]:
				_ball(head_fx, 0.085, skin.lightened(0.15), Vector3(0.075 * s, 0.11, -0.14))   # bochechas
				_ball(head_fx, 0.075, Color(0.35, 0.22, 0.12), Vector3(0.22 * s, 0.24, 0.0), Vector3(0.5, 1.2, 0.9))  # orelhas
				var tooth := BoxMesh.new()
				tooth.size = Vector3(0.022, 0.035, 0.015)
				_put(head_fx, tooth, Color(1, 1, 0.95), Vector3(0.04 * s, 0.1, -0.215))
			_ball(head_fx, 0.04, Color(0.05, 0.05, 0.05), Vector3(0, 0.18, -0.21), Vector3(1.4, 0.8, 1.0))
			_mouth(Vector3(0, 0.06, -0.19))
			# chapéu de caubói
			_cyl(head_fx, 0.31, 0.015, Color(0.45, 0.28, 0.12), Vector3(0, 0.36, 0))
			_cyl(head_fx, 0.14, 0.13, Color(0.45, 0.28, 0.12), Vector3(0, 0.43, 0))
			_cyl(head_fx, 0.142, 0.03, Color(0.15, 0.1, 0.05), Vector3(0, 0.38, 0))
		"cat":
			_ball(head_fx, 0.022, Color(1.0, 0.55, 0.65), Vector3(0, 0.18, -0.19))
			_mouth(Vector3(0, 0.12, -0.18))
			for s in [-1.0, 1.0]:
				_cone(head_fx, 0.07, 0.15, skin, Vector3(0.15 * s, 0.37, 0.02), Vector3(0, 0, -32 * s))
				for k in 3:
					var a := Vector3(0.05 * s, 0.16, -0.18)
					var b := Vector3(0.2 * s, 0.13 + k * 0.03, -0.16)
					var w := _limb(head_fx, a, b, 0.004, Color(0.95, 0.95, 0.95))
					w.material_override.next_pass = null
			# turbante com joia
			_ball(head_fx, 0.19, Color(0.1, 0.6, 0.58), Vector3(0, 0.33, 0.0), Vector3(1.05, 0.55, 1.05))
			_ball(head_fx, 0.035, Color(0.9, 0.1, 0.2), Vector3(0, 0.36, -0.2))
		"frog":
			mouth_wide = 2.4
			_mouth(Vector3(0, 0.12, -0.2))
			_ball(head_fx, 0.15, Color(0.86, 0.92, 0.55), Vector3(0, 0.08, -0.06), Vector3(1.2, 0.6, 1.0))   # papo claro
			for k in 8:   # pintinhas na cabeça
				var a := k * 0.8 - 2.8
				_ball(head_fx, 0.014, skin.darkened(0.28), Vector3(sin(a) * 0.2, 0.3 + cos(k * 2.1) * 0.03, 0.06 + cos(a) * 0.1), Vector3.ONE, false)
			# fone de DJ: arco por cima da cabeça e conchas nos lados
			for k in 9:
				var a := PI * k / 8.0
				_ball(head_fx, 0.022, Color(0.12, 0.12, 0.13), Vector3(cos(a) * 0.25, 0.22 + sin(a) * 0.24, 0.03), Vector3.ONE, false)
			for s in [-1.0, 1.0]:
				_cyl(head_fx, 0.075, 0.06, Color(0.85, 0.85, 0.82), Vector3(0.25 * s, 0.2, 0.03), Vector3(0, 0, 90))
				_cyl(head_fx, 0.055, 0.065, Color(0.3, 0.3, 0.32), Vector3(0.25 * s, 0.2, 0.03), Vector3(0, 0, 90))
		"hippo":
			_ball(head_fx, 0.17, skin.lightened(0.12), Vector3(0, 0.1, -0.12), Vector3(1.35, 0.85, 1.05))   # focinho largo
			for s in [-1.0, 1.0]:
				_ball(head_fx, 0.022, Color(0.2, 0.12, 0.15), Vector3(0.06 * s, 0.2, -0.26), Vector3(1, 0.7, 1), false)   # narinas
				_ball(head_fx, 0.045, skin.darkened(0.15), Vector3(0.14 * s, 0.38, 0.03))   # orelhinhas
				var tooth := BoxMesh.new()
				tooth.size = Vector3(0.03, 0.04, 0.02)
				_put(head_fx, tooth, Color(1, 1, 0.95), Vector3(0.07 * s, 0.035, -0.27))
			_ball(head_fx, 0.03, Color(1.0, 0.6, 0.65), Vector3(0.16, 0.12, -0.2), Vector3(1, 0.6, 0.5), false)
			_ball(head_fx, 0.03, Color(1.0, 0.6, 0.65), Vector3(-0.16, 0.12, -0.2), Vector3(1, 0.6, 0.5), false)
			mouth_wide = 2.0
			_mouth(Vector3(0, 0.04, -0.24))
		"lion":
			var mane := Color(0.8, 0.78, 0.74)
			for k in 14:   # juba grisalha comprida
				var a := TAU * k / 14.0
				_ball(head_fx, 0.1, mane, Vector3(cos(a) * 0.2, 0.18 + sin(a) * 0.2, 0.06), Vector3(1, 1.2, 0.8))
			for k in 5:    # barbona
				_ball(head_fx, 0.07, mane.lightened(0.1), Vector3((k - 2) * 0.05, 0.02 - absf(k - 2) * -0.02, -0.12))
			_ball(head_fx, 0.07, skin.lightened(0.2), Vector3(0, 0.14, -0.16), Vector3(1.2, 0.8, 1.0))
			_ball(head_fx, 0.03, Color(0.3, 0.15, 0.12), Vector3(0, 0.19, -0.23), Vector3(1.4, 0.9, 1))
			_mouth(Vector3(0, 0.09, -0.2))
			for k in 4:    # dentes de diamante
				var tooth := BoxMesh.new()
				tooth.size = Vector3(0.018, 0.02, 0.01)
				var dm := _put(head_fx, tooth, Color(0.85, 0.95, 1.0), Vector3((k - 1.5) * 0.02, 0.1, -0.215), Vector3.ONE, Vector3.ZERO, false)
				var dmm := dm.material_override as StandardMaterial3D
				dmm.metallic = 0.8
				dmm.emission_enabled = true
				dmm.emission = Color(0.6, 0.8, 1.0)
			_glasses(ex, ey, er)
			# coroa de ouro com joias
			var gold := Color(1.0, 0.78, 0.2)
			_cyl(head_fx, 0.15, 0.07, gold, Vector3(0, 0.39, 0.0))
			for k in 6:
				var a := TAU * k / 6.0
				_cone(head_fx, 0.03, 0.08, gold, Vector3(cos(a) * 0.13, 0.46, sin(a) * 0.13))
				_ball(head_fx, 0.016, Color(0.2, 0.35, 1.0) if k % 2 == 0 else Color(0.9, 0.1, 0.2), Vector3(cos(a) * 0.152, 0.39, sin(a) * 0.152), Vector3.ONE, false)
		"critter":
			for s in [-1.0, 1.0]:   # orelhonas pontudas
				_cone(head_fx, 0.07, 0.2, skin, Vector3(0.17 * s, 0.36, 0.02), Vector3(0, 0, -40 * s))
			_ball(head_fx, 0.12, Color(0.95, 0.8, 0.65), Vector3(0, 0.12, -0.12), Vector3(1.3, 0.75, 1.0))   # focinho claro
			_ball(head_fx, 0.03, Color(0.1, 0.05, 0.08), Vector3(0, 0.17, -0.24), Vector3(1.4, 1.0, 1.0))
			mouth_wide = 2.2
			_mouth(Vector3(0, 0.08, -0.22))
			# fedora cinza com fita preta
			_cyl(head_fx, 0.25, 0.014, Color(0.3, 0.3, 0.33), Vector3(0, 0.37, 0.02), Vector3(-8, 0, 0))
			_cyl(head_fx, 0.13, 0.11, Color(0.3, 0.3, 0.33), Vector3(0, 0.43, 0.02))
			_cyl(head_fx, 0.132, 0.03, Color(0.06, 0.06, 0.07), Vector3(0, 0.395, 0.02))
			# cigarro no canto da boca com a ponta acesa
			var cig := _cyl(head_fx, 0.009, 0.1, Color(0.97, 0.97, 0.95), Vector3(0.09, 0.07, -0.25), Vector3(80, -30, 0))
			cig.material_override.next_pass = null
			var tip := _ball(head_fx, 0.011, Color(1.0, 0.35, 0.1), Vector3(0.115, 0.07, -0.3), Vector3.ONE, false)
			var tm := tip.material_override as StandardMaterial3D
			tm.emission_enabled = true
			tm.emission = Color(1.0, 0.3, 0.05)
			smoke_from = Vector3(0.115, 0.08, -0.3)


func _mouth(pos: Vector3) -> void:
	var s := SphereMesh.new()
	s.radius = 0.05
	s.height = 0.1
	mouth = MeshInstance3D.new()
	mouth.mesh = s
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.25, 0.03, 0.06)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mouth.material_override = m
	mouth.position = pos
	mouth.scale = Vector3(mouth_wide, 0.06, 0.4)
	head_fx.add_child(mouth)


func _glasses(ex: float, ey: float, er: float) -> void:
	for s in [-1.0, 1.0]:
		_ring(head_fx, er + 0.012, Color(0.1, 0.1, 0.1), Vector3(ex * s, ey, -0.2))
	var bridge := BoxMesh.new()
	bridge.size = Vector3(ex * 2 - (er + 0.012) * 2 + 0.01, 0.008, 0.008)
	_put(head_fx, bridge, Color(0.1, 0.1, 0.1), Vector3(0, ey, -0.2), Vector3.ONE, Vector3.ZERO, false)


# ---------------------------------------------------------------- vida (respirar, piscar, boca)

func _process(delta: float) -> void:
	_t += delta
	_passo_dt = delta
	if _cru.size() == 4:   # volta ao ponto da animação (sem o desvio da colisão)
		for i in 2:
			arm_pivots[i].quaternion = _cru[i * 2]
			elbow_pivots[i].quaternion = _cru[i * 2 + 1]
	_move_pupils(delta)
	if gesture != "":
		_gest_t += delta
		if _gest_t >= _gest_secs:
			gesture = ""
	if standing:
		_animate_standing(delta)
	else:
		_animate_seated(delta)
	for i in 2:
		if fingers[i].size() == 2:
			fingers[i][0].visible = int(arm_pose[i]) == 5 or (gesture == "apontar" and i == 1)
			fingers[i][1].visible = int(arm_pose[i]) == 6 or (emote == "joinha" and i == 1)
	if carry != null and is_instance_valid(carry):   # garrafa em pé na mão; no gole ela vira para a boca
		var sip := sin(PI * clampf(_gest_t / _gest_secs, 0.0, 1.0)) if gesture == "beber" else 0.0
		carry_tilt = lerpf(carry_tilt, sip * 2.0, clampf(delta * 14.0, 0.0, 1.0))
		var b3 := global_basis.orthonormalized() * Basis(Vector3.RIGHT, carry_tilt)
		carry.global_transform = Transform3D(b3.scaled(Vector3.ONE * 1.15), palm(1) - b3.y * carry_grip * 1.15)
	if tail != null:   # rabo abana devagar
		tail.rotation.y = sin(_t * 1.9 + _phase) * 0.18
	if not _busy:
		var b := 1.0 + sin(_t * 2.4 + _phase) * 0.025
		body.scale = Vector3(1.0 + (1.0 - b) * 0.6, b, 1.0 + (1.0 - b) * 0.6)
	_blink -= delta
	if _blink <= 0.0:
		_blink = randf_range(1.8, 4.5)
		if not _popping and not eyes.is_empty():
			for e in eyes:
				var tw := create_tween()
				tw.tween_property(e, "scale:y", 0.1, 0.05)
				tw.tween_property(e, "scale:y", 1.0, 0.07)
	if mouth != null:
		var level := mic_level
		if Time.get_ticks_msec() / 1000.0 < _talk_until:
			level = maxf(level, absf(sin(_t * 17.0)) * 0.75)
		var target := 0.06 + level * 0.9
		mouth.scale.y = lerpf(mouth.scale.y, target, clampf(delta * 20.0, 0.0, 1.0))
		if face_quad != null or _hide_mouth:
			mouth.visible = mouth.scale.y > 0.1
	_animate_extras(delta)
	if esq != null:
		_mola(delta)
		_ossos()
	if smoke_from != Vector3.ZERO and body.visible:
		_smoke_t -= delta
		if _smoke_t <= 0.0:
			_smoke_t = randf_range(0.5, 1.1)
			var p := _fx_mesh(_sphere_mesh(0.015), Color(0.85, 0.85, 0.88), smoke_from)
			var st := create_tween()
			st.tween_property(p, "position", smoke_from + Vector3(randf_range(-0.03, 0.03), 0.22, 0.02), 1.4)
			st.parallel().tween_property(p, "scale", Vector3.ONE * 2.5, 1.4)
			st.tween_callback(p.queue_free)


## Sobrancelhas acompanham o humor, orelhas balançam, hélice gira, asas batem.
func _animate_extras(delta: float) -> void:
	if _humor != "" and _t > _humor_ate:
		_humor = ""
	var k := clampf(delta * 12.0, 0.0, 1.0)
	for i in brows.size():
		var side := -1.0 if i == 0 else 1.0
		var up := sin(_t * 0.7 + _phase + i * 1.3) * 0.004 + (0.012 if Time.get_ticks_msec() / 1000.0 < _talk_until and sin(_t * 6.0) > 0.0 else 0.0)
		var tilt := 0.0
		match _humor:   # tilt > 0: ponta de dentro para baixo (bravo)
			"bravo":
				up = -0.016
				tilt = 0.5
			"triste":
				up = 0.014
				tilt = -0.5
			"susto": up = 0.055
			"feliz": up = 0.03
		var b: Node3D = brows[i]
		b.position = b.position.lerp((b.get_meta("base") as Vector3) + Vector3(0, up, 0), k)
		b.rotation.z = lerpf(b.rotation.z, (b.get_meta("rot") as Vector3).z + tilt * side, k)
	for i in ears.size():
		var side := -1.0 if i == 0 else 1.0
		var e: Node3D = ears[i]
		var flick := maxf(0.0, sin(_t * 0.9 + _phase + i * 2.1) - 0.96) * 8.0   # tremidinha de vez em quando
		var droop := {"triste": 0.5, "bravo": 0.25, "susto": -0.25}.get(_humor, 0.0) as float
		e.rotation.z = lerpf(e.rotation.z, (e.get_meta("rot") as Vector3).z - side * (droop + flick * sin(_t * 40.0) * 0.4 + sin(_walk_phase * 2.0) * 0.08 * clampf(walk_speed / 3.0, 0.0, 1.0)), k)
	for n in girar:
		(n as Node3D).rotation.y += delta * (3.0 + walk_speed * 6.0)
	for n in girar_z:
		(n as Node3D).rotation.z += delta * 2.0
	for a in asas:
		(a[0] as Node3D).rotation.y = -float(a[1]) * (0.5 + sin(_t * (2.2 + walk_speed * 4.0)) * 0.28)


## Humor das sobrancelhas e orelhas: "bravo", "triste", "susto" ou "feliz".
func humor(name: String, secs := 2.0) -> void:
	_humor = name
	_humor_ate = _t + secs


## Em pé: anda balançando braços e pernas, ginga o corpo; parado respira e olha em volta;
## braços levantados pelo jogador (Q/E) e emotes por cima.
func _animate_standing(delta: float) -> void:
	if arm_pivots.size() < 2 or leg_pivots.size() < 2:
		return
	arm_kick = move_toward(arm_kick, 0.0, delta * 3.0)
	var moving := walk_speed > 0.1
	if emote in DANCES:
		if moving or sitting:
			stop_emote()
		else:
			_emote_t += delta
			_dance(delta)
			return
	_walk_phase += delta * (5.0 + walk_speed * 2.6) if moving else 0.0
	var amp := clampf(walk_speed / 3.0, 0.0, 1.0)
	var sw := sin(_walk_phase)
	var k := clampf(delta * 12.0, 0.0, 1.0)
	var passo: Array = Poses.ANDAR.get(str(look.get("id", "")), [1.0, 1.0, 1.0, 0.05]) if esq != null else [1.0, 1.0, 1.0, 0.0]
	var pose := {}
	if esq != null:
		if not moving and not sitting and emote == "" and not _busy and absf(lean) < 0.05:
			pose = Poses.parado(str(look.get("id", "")), _t + _phase)
			if not pose_idle:
				pose.hands = [null, null]
			_peito_alvo = pose.peito
			var pk := clampf(delta * 7.0, 0.0, 1.0)
			body.position = body.position.lerp(Vector3(0, body_y, 0) + pose.hip, pk)
			body.quaternion = body.quaternion.slerp(Quaternion.from_euler((pose.rot as Vector3) + Vector3(sin(_t * 1.2) * 0.7, 0, sin(_t * 1.7 + _phase)) * bebado * 0.17), pk)
			if head_fx != null:
				head_fx.rotation = head_fx.rotation.lerp((pose.head as Vector3) + Vector3(0, 0, sin(_t * 1.1) * 0.35 * bebado), pk)
		else:   # andando: ombros giram contra o quadril; parando: a coluna volta com molinha
			_peito_alvo = Vector3(-float(passo[3]) * minf(amp * 2.0, 1.0), -sw * 0.3 * amp * float(passo[2]), cos(_walk_phase) * 0.12 * amp * float(passo[0]))
			if emote != "":
				_peito_alvo = Vector3(sin(_emote_t * 5.0) * 0.06, sin(_emote_t * 3.0) * 0.1, sin(_emote_t * 4.0) * 0.08)
			if head_fx != null and emote == "" and bebado < 0.05:
				head_fx.rotation.x = lerpf(head_fx.rotation.x, float(passo[3]) * 0.6 * amp, k)
				head_fx.rotation.z = lerpf(head_fx.rotation.z, sw * 0.05 * amp * float(passo[0]), k)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var leg := leg_pivots[i]
		_pe_rola[i] = lerpf(_pe_rola[i], 0.0, k)
		if esq != null and moving and not sitting and emote == "":   # passo: o pé pisa de calcanhar, fica no chão, rola na ponta e volta por cima
			var u := fposmod(_walk_phase / TAU + (0.27 if i == 0 else 0.77), 1.0)
			var larga := lerpf(0.04, 0.165, amp)
			var pz: float
			var py := 0.0
			var rola := 0.0
			if u < 0.55:   # no chão, indo para trás
				var w := u / 0.55
				pz = lerpf(-larga, larga, w)
				rola = lerpf(0.4, 0.0, clampf(w * 5.0, 0.0, 1.0)) - smoothstep(0.62, 1.0, w) * 0.75
				py = smoothstep(0.62, 1.0, w) * 0.03
			else:   # no ar, voltando para a frente
				var w := (u - 0.55) / 0.45
				pz = lerpf(larga, -larga, w * w * (3.0 - 2.0 * w))
				py = 0.03 * (1.0 - w) + sin(PI * w) * lerpf(0.035, 0.085, amp)
				rola = lerpf(-0.75, 0.4, smoothstep(0.0, 0.9, w))
			var pisa: Vector3 = body.transform.affine_inverse() * Vector3(leg.position.x * lerpf(1.0, 0.7, amp), body_y - 0.262 + py, pz)
			_reach(leg, knee_pivots[i], knee_pivots[i].position, Vector3(0, -PERNA, 0), pisa, Vector3(0.12 * side, 0, -1), clampf(delta * 22.0, 0.0, 1.0))
			_pe_rola[i] = rola * lerpf(0.6, 1.0, amp)
		if not pose.is_empty():   # parado: pé plantado, joelho dobra sozinho quando o quadril mexe
			var alvo: Vector3 = body.transform.affine_inverse() * (Vector3(leg.position.x * 1.06, body_y - 0.262, 0) + (pose.feet[i] as Vector3))
			_reach(leg, knee_pivots[i], knee_pivots[i].position, Vector3(0, -PERNA, 0), alvo, Vector3(0.2 * side, 0, -1), k)
			if _hand_goal(i, side) == null and int(arm_pose[i]) == 0 and pose.hands[i] != null and arm_kick <= 0.0:
				var h: Vector3 = pose.hands[i]
				var po: Vector3 = pose.pole[i]
				_set_stretch(i, lerpf(_arms[i].f, 1.0, k))
				_reach(arm_pivots[i], elbow_pivots[i], _arms[i].elbow, _arms[i].hand, chest.transform * (Vector3((h.x + _largo(h)) * side, h.y, h.z * _fundo(h)) - Vector3(0, PEITO_Y, 0)),
					Vector3(po.x * side, po.y, po.z), clampf(delta * 9.0, 0.0, 1.0))
				continue
		if pose.is_empty() and not (esq != null and moving and not sitting and emote == ""):
			leg.rotation.y = lerpf(leg.rotation.y, 0.0, k)
		if not pose.is_empty() or (esq != null and moving and not sitting and emote == ""):
			pass
		elif sitting:   # sentado: coxa na horizontal, canela para baixo, pés balançando de leve
			leg.rotation.x = lerpf(leg.rotation.x, PI / 2, k)
			leg.rotation.z = lerpf(leg.rotation.z, side * -0.08, k)
			if knee_pivots.size() == 2:
				knee_pivots[i].rotation = knee_pivots[i].rotation.lerp(Vector3(-PI / 2 + sin(_t * 1.3 + i * 2.0) * 0.08, 0, 0), k)
		elif emote in ["bravo", "desmaiar", "mortal"]:
			var lg := _emote_leg(i, side)
			leg.rotation.x = lerpf(leg.rotation.x, lg.x, k)
			leg.rotation.z = lerpf(leg.rotation.z, lg.z, k)
			if knee_pivots.size() == 2:
				knee_pivots[i].rotation = knee_pivots[i].rotation.lerp(Vector3(lg.y, 0, 0), k)
		else:
			leg.rotation.x = lerpf(leg.rotation.x, sw * 0.7 * amp * side, k)
			leg.rotation.z = lerpf(leg.rotation.z, 0.0, k)
			if knee_pivots.size() == 2:   # joelho dobra quando a perna volta (passo de verdade)
				knee_pivots[i].rotation = knee_pivots[i].rotation.lerp(Vector3(-maxf(0.0, cos(_walk_phase) * side) * 1.1 * amp, 0, 0), k)
		var solto := sin(_walk_phase - 0.75)   # o antebraço chega depois do braço
		var bend := 0.18 + 0.1 * sin(_t * 1.3 + i) if not moving else (0.35 + maxf(0.0, -sw * side) * 0.5 if esq == null else 0.3 + amp * 0.35 - solto * side * 0.5 * amp)
		if sitting:
			bend = 0.8
		var goal: Variant = _hand_goal(i, side)
		if goal != null and emote == "":   # mão no taco, no copo, fazendo um gesto...
			_point_arm(i, side, goal, clampf(delta * 16.0, 0.0, 1.0))
			continue
		_set_stretch(i, lerpf(_arms[i].f, 1.0, k))
		if int(arm_pose[i]) in [1, 2, 3, 4] or emote != "":
			bend = 0.05
		if emote == "palmas":
			bend = 1.15
		elif emote == "pensar" or emote == "facepalm":
			bend = 1.75 if i == 1 else 1.2
		elif emote == "chorar":
			bend = 1.6
		elif emote == "flexao":
			bend = 1.9 if fmod(_emote_t, 0.6) < 0.3 else 1.3
		if elbow_pivots.size() == 2:
			elbow_pivots[i].quaternion = elbow_pivots[i].quaternion.slerp(Quaternion(Vector3.RIGHT, bend), k)
		var arm := arm_pivots[i]
		# nas poses abaixo x negativo = braço para a FRENTE (-1,5 = reto, na altura do ombro)
		var target := Vector3(sw * 0.7 * amp * side * float(passo[2]), 0, side * 0.12 * amp if esq != null else 0.0)   # andando: braço contrário à perna do mesmo lado
		if not moving:   # parado: braços pendurados com um balanço leve
			target = Vector3(sin(_t * 1.6 + i) * 0.05, 0, side * (0.06 + sin(_t * 1.1) * 0.03))
		if sitting and int(arm_pose[i]) == 0:   # sentado: mãos no colo
			target = Vector3(-0.3, 0, side * 0.08)
		match int(arm_pose[i]):
			1: target = Vector3(-2.9, 0, side * 0.3)      # para cima
			2: target = Vector3(-0.2, 0, side * 1.45)        # aberto para o lado
			3: target = Vector3(-1.25, 0, side * -0.3)       # para a frente (segurando o taco)
			4: target = Vector3(-1.5, 0, side * -0.12)       # mirando a pistola
		if emote != "":
			target = _emote_arm(i, side, target)
		if i == 1 and arm_kick > 0.0:
			target.x -= arm_kick
		target.x = -target.x   # no Godot, girar +x é que leva para a frente (sem isto todo gesto ia para as costas)
		arm.quaternion = arm.quaternion.slerp(Quaternion.from_euler(target), k if arm_kick < 0.05 else minf(1.0, k * 2.5))
	# ginga do corpo e da cabeça
	if not _busy:
		var bob := absf(sw) * 0.06 * amp * float(passo[1])
		if not pose.is_empty():
			return
		var qd := Vector3.ZERO
		if esq != null:   # quadril desce no impacto, sobe no meio do passo e joga para o pé de apoio
			bob = (-0.02 + 0.03 * cos(_walk_phase * 2.0 - 0.4)) * amp * float(passo[1])
			qd = Vector3(-cos(_walk_phase) * 0.022 * amp * float(passo[0]), 0, 0)
		body.position = body.position.lerp(Vector3(0, body_y + bob, 0) + qd, k)
		var tonto := Vector2(sin(_t * 1.7 + _phase) + sin(_t * 2.9) * 0.4, sin(_t * 1.2) * 0.7) * bebado * 0.17
		body.rotation.y = lerpf(body.rotation.y, 0.0 if esq == null else sw * 0.16 * amp * float(passo[2]), k)
		body.rotation.z = lerpf(body.rotation.z, (sw if esq == null else -cos(_walk_phase)) * (0.07 * float(passo[0]) + bebado * 0.16) * amp + tonto.x, k)
		body.rotation.x = lerpf(body.rotation.x, -0.08 * amp - lean + tonto.y, k)
		if head_fx != null and bebado > 0.05 and emote == "":
			head_fx.rotation.z = lerpf(head_fx.rotation.z, sin(_t * 1.1 + 1.0) * 0.4 * bebado, delta * 3.0)
		if head_fx != null and emote == "":
			head_fx.rotation.y = lerpf(head_fx.rotation.y, 0.0 if moving else sin(_t * 0.4 + _phase) * 0.35, delta * 2.0)
	if emote != "":
		_emote_t += delta
		_emote_body()


## Pose da mão desenhada para o corpo magro: nos gordinhos a mão sai para fora da barriga em vez de entrar.
func _largo(h: Vector3) -> float:
	return (float(PEITO[species()][0]) - 1.0) * (0.1 if absf(h.z) < 0.17 and h.x > 0.1 else 0.0) + maxf(0.0, absf(_shoulder[0].x) - 0.145) * (1.0 if h.x > 0.1 else 0.0)


func _fundo(h: Vector3) -> float:
	return lerpf(1.0, float(PEITO[species()][1]), 0.45) if absf(h.x) < 0.17 and h.y < 0.3 else 1.0


## Sentado na mesa: mãos em repouso, ou presas em algo, ou fazendo um gesto.
func _animate_seated(delta: float) -> void:
	if _arms.size() < 2:
		return
	var k := clampf(delta * 13.0, 0.0, 1.0)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var goal: Variant = _hand_goal(i, side)
		if goal != null:
			_point_arm(i, side, goal, k)
			continue
		_set_stretch(i, lerpf(_arms[i].f, 1.0, k))
		var idle := Quaternion.from_euler(Vector3(sin(_t * 1.5 + i * 2.0 + _phase) * 0.03, 0, 0))   # respira com as mãos
		arm_pivots[i].quaternion = arm_pivots[i].quaternion.slerp(idle, k)
		elbow_pivots[i].quaternion = elbow_pivots[i].quaternion.slerp(Quaternion.IDENTITY, k)
	if esq != null:   # tronco vivo: respira, balança e gira de leve; cada um no seu ritmo
		_peito_alvo = Vector3(sin(_t * 1.5 + _phase) * 0.02 - lean * 0.5, sin(_t * 0.43 + _phase) * 0.07, sin(_t * 0.61 + _phase * 2.0) * 0.05)
	if not _busy:
		body.rotation.z = lerpf(body.rotation.z, (sin(_t * 1.5 + _phase) + sin(_t * 2.6) * 0.4) * bebado * 0.14, k)
		body.rotation.x = lerpf(body.rotation.x, -lean, k)


## Onde a mão deve estar agora, no espaço do corpo (ou null = solta).
func _hand_goal(i: int, side: float) -> Variant:
	if hold[i] != null and not (gesture == "beber" and i == 1):
		return body.global_transform.affine_inverse() * (hold[i] as Vector3)
	if gesture == "":
		return null
	var t := _gest_t
	var o := Vector3.INF   # a partir do ombro; x positivo = para fora
	match gesture:
		"palmas":
			o = Vector3(-0.115 + absf(sin(t * 13.0)) * 0.09, 0.02, -0.24)
		"comemorar":
			o = Vector3(0.07 + sin(t * 11.0) * 0.03, 0.27 + absf(sin(t * 11.0)) * 0.07, -0.05)
		"susto":   # mãos para o alto, tremendo
			o = Vector3(0.1 + sin(t * 40.0) * 0.008, 0.24, -0.1)
		"rosto":   # mãos na cara (perdeu feio)
			o = Vector3(-0.07, 0.24 + sin(t * 9.0) * 0.01, -0.25)
		"facepalm":
			if i == 1:
				o = Vector3(-0.12, 0.33, -0.24)
		"pensar":
			o = Vector3(-0.11, 0.12, -0.25) if i == 1 else Vector3(-0.1, -0.06, -0.24)
		"roer":   # nervoso, roendo as unhas
			o = Vector3(-0.1 + sin(t * 23.0) * 0.006, 0.2 + sin(t * 31.0) * 0.008, -0.27)
		"soco":   # soca a mesa
			o = Vector3(0.02, 0.02 + absf(sin(t * 9.0 + i * 1.5)) * 0.18, -0.3)
		"tamborilar":
			if i == 1:
				o = hand_points[i] * Vector3(side, 1, 1) + Vector3(0, maxf(0.0, sin(t * 16.0)) * 0.035, 0)
		"ombros":   # "fazer o quê?"
			o = Vector3(0.17, 0.04 + sin(minf(t * 4.0, PI)) * 0.05, -0.15)
		"beber":   # leva à boca, inclina e volta
			if i == 1:
				o = Vector3(-0.115, 0.17, -0.3)
		"jogar", "apontar":
			if i == 1 and _gest_at != null:
				var to: Vector3 = body.global_transform.affine_inverse() * (_gest_at as Vector3)
				var from: Vector3 = arm_pivots[i].position + hand_points[i]
				if gesture == "apontar":
					var sh: Vector3 = arm_pivots[i].position
					return sh + (to - sh).normalized() * 0.3
				return from.lerp(to, sin(PI * clampf(t / _gest_secs, 0.0, 1.0)))
	if o == Vector3.INF:
		return null
	return arm_pivots[i].position + Vector3(o.x * side, o.y, o.z)


## Faz um gesto com as mãos: palmas, comemorar, susto, rosto, facepalm, pensar, roer, soco, tamborilar,
## ombros, beber, jogar (leva a mão até "at") e apontar.
func gesto(name: String, secs := 1.4, at: Variant = null) -> void:
	gesture = name
	_gest_t = 0.0
	_gest_secs = secs
	_gest_at = at


## Leva a mão ao ponto (espaço do corpo). Longe demais: o braço estica (até 3x) e afina.
func _point_arm(i: int, side: float, goal: Vector3, k: float) -> void:
	var a: Vector3 = _arms[i].elbow
	var b: Vector3 = _arms[i].hand
	var need := (goal - arm_pivots[i].position).length() / ((a.length() + b.length()) * 0.98)
	_set_stretch(i, lerpf(_arms[i].f, clampf(need, 1.0, 3.0), k))
	var f: float = _arms[i].f
	_reach(arm_pivots[i], elbow_pivots[i], a * f, b * f, goal, Vector3(0.9 * side, -0.8, 0.25), k)


func _set_stretch(i: int, f: float) -> void:
	var m: Dictionary = _arms[i]
	if absf(float(m.f) - f) < 0.0005:
		return
	m.f = f
	var thin := 1.0 / sqrt(f)
	for part in ["sup", "inf"]:
		var b: Basis = m[part + "_b"]
		(m[part] as Node3D).basis = Basis(b.x * thin, b.y * f, b.z * thin)
	elbow_pivots[i].position = (m.elbow as Vector3) * f
	for kd in m.kids:
		(kd[0] as Node3D).position = (kd[1] as Vector3) + (m.hand as Vector3) * (f - 1.0)


## Ponto do mundo onde está a palma da mão.
func palm(i: int) -> Vector3:
	if _arms.size() < 2:
		return global_position
	return elbow_pivots[i].global_transform * ((_arms[i].hand as Vector3) * float(_arms[i].f))


func play_emote(name: String) -> void:
	stop_emote()
	emote = name
	_emote_t = 0.0
	if name in DANCES:   # entra na batida: quem dança junto fica no mesmo tempo
		_beat0 = fposmod(Time.get_ticks_msec() / 1000.0 * Dancas.BPM[name] / 60.0, 1.0)
		if name == "frevo":
			_umbrella()
	Net.after(self, DANCE_SECS if name in DANCES else 2.4, func():
		if emote == name and _emote_t > 2.0:
			stop_emote())


func stop_emote() -> void:
	if emote == "":
		return
	var was_dance := emote in DANCES
	emote = ""
	if _prop != null:
		_prop.queue_free()
		_prop = null
	body.scale = Vector3.ONE
	if head_fx != null:
		head_fx.position = Vector3.ZERO
	if not was_dance:   # (a dança volta sozinha, suave)
		body.rotation = Vector3.ZERO
		body.position.y = body_y
		if head_fx != null:
			head_fx.rotation = Vector3.ZERO


# ---------------------------------------------------------------- danças (coreografias em dancas.gd)

func _dance(delta: float) -> void:
	if _busy:
		return
	var p := Dancas.pose(emote, _beat0 + _emote_t * Dancas.BPM[emote] / 60.0)
	var k := clampf(delta * lerpf(8.0, 26.0, clampf(_emote_t * 2.0, 0.0, 1.0)), 0.0, 1.0)   # começa macio, depois firme na batida
	body.position = body.position.lerp(Vector3(0, body_y, 0) + p.hip, k)
	body.quaternion = body.quaternion.slerp(Quaternion.from_euler(p.rot), k)
	if head_fx != null:
		head_fx.quaternion = head_fx.quaternion.slerp(Quaternion.from_euler(p.head), k)
	_peito_alvo = Vector3((p.rot as Vector3).x * 0.7, -(p.rot as Vector3).y * 0.6, -(p.rot as Vector3).z * 0.9)   # quadril para um lado, ombros para o outro
	var to_body := body.transform.affine_inverse()
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		# perna: o pé fica no chão (espaço do boneco), o joelho dobra para a frente
		var foot: Vector3 = to_body * (Vector3(0.09 * side, body_y - 0.264, 0) + p.feet[i])
		foot.x = side * maxf(foot.x * side, 0.05)   # uma perna não atravessa a outra
		_reach(leg_pivots[i], knee_pivots[i], Vector3(0.005 * side, -0.16, 0), Vector3(0, -0.16, 0), foot, Vector3(0.12 * side, 0, -1), k)
		# braço: a mão vai ao ponto pedido, o cotovelo aponta para "pole"
		var h: Vector3 = p.hands[i]
		var po: Vector3 = p.pole
		if esq != null:   # dança desenhada no corpo magro: nos largos a mão acompanha o ombro
			h.x += maxf(0.0, absf((_shoulder[i] as Vector3).x) - 0.145) * (1.3 if h.x > 0.05 else 0.4)
			h.z *= _fundo(h) if h.z < 0.0 else 1.0
		_set_stretch(i, 1.0)
		_reach(arm_pivots[i], elbow_pivots[i], _arms[i].elbow, _arms[i].hand,
			Vector3(h.x * side, h.y, h.z), Vector3(po.x * side, po.y, po.z), k)


## Dobra um membro de duas partes (a, b = ossos em repouso) para a ponta chegar em "target" (no espaço do corpo).
func _reach(root: Node3D, mid: Node3D, a: Vector3, b: Vector3, target: Vector3, pole: Vector3, k: float) -> void:
	var la := a.length()
	var lb := b.length()
	var d := target - root.position
	var dist := clampf(d.length(), absf(la - lb) + 0.02, (la + lb) * 0.998)
	d = d.normalized() if d.length() > 0.001 else Vector3.DOWN
	var perp := pole - d * pole.dot(d)
	perp = perp.normalized() if perp.length() > 0.001 else d.cross(Vector3.RIGHT).normalized()
	var x := (la * la - lb * lb + dist * dist) / (2.0 * dist)
	var elbow := d * x + perp * sqrt(maxf(la * la - x * x, 0.0))
	var q1 := _turn(a, elbow)
	root.quaternion = root.quaternion.slerp(q1, k)
	mid.quaternion = mid.quaternion.slerp(_turn(b, q1.inverse() * (d * dist - elbow)), k)


static func _turn(from: Vector3, to: Vector3) -> Quaternion:
	var f := from.normalized()
	var t := to.normalized()
	if f.dot(t) < -0.9999:
		return Quaternion(Vector3.BACK, PI)
	return Quaternion(f, t)


## Sombrinha colorida do frevo na mão direita.
func _umbrella() -> void:
	_prop = Node3D.new()
	elbow_pivots[1].add_child(_prop)
	_prop.position = hand_points[1] - elbow_pivots[1].position
	_prop.rotation.x = PI
	_cyl(_prop, 0.006, 0.2, Color(0.9, 0.9, 0.9), Vector3(0, 0.1, 0))
	var cols := [Color(0.9, 0.12, 0.15), Color(1, 0.8, 0.05), Color(0.1, 0.6, 0.25), Color(0.1, 0.35, 0.85)]
	for c in 4:   # cúpula em gomos
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for g in [c, c + 4]:
			var a0: float = g * TAU / 8.0
			var a1: float = (g + 1) * TAU / 8.0
			for v in [Vector3(0, 0.25, 0), Vector3(cos(a0) * 0.17, 0.17, sin(a0) * 0.17), Vector3(cos(a1) * 0.17, 0.17, sin(a1) * 0.17)]:
				st.add_vertex(v)
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var m := StandardMaterial3D.new()
		m.albedo_color = cols[c]
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.6
		mi.material_override = m
		_prop.add_child(mi)
	_apply_layer(_prop)


func _emote_arm(i: int, side: float, cur: Vector3) -> Vector3:
	var t := _emote_t
	match emote:
		"acenar":   # tchau com a mão direita
			if i == 1:
				return Vector3(-2.7, 0, 0.55 + sin(t * 14.0) * 0.4)
		"comemorar":
			return Vector3(-2.9 + sin(t * 12.0) * 0.2, 0, side * 0.35)
		"palmas":
			return Vector3(-0.7, side * (0.42 + sin(t * 18.0) * 0.28), 0)   # palma na frente do peito
		"joinha":
			if i == 1:
				return Vector3(-1.3, 0, -0.2)
		"facepalm":
			if i == 1:
				return Vector3(-1.35, 0.55, 0)   # mão na testa
		"flexao":   # mostra os músculos
			return Vector3(-1.2, 0, side * 1.5) if fmod(t, 0.6) < 0.3 else Vector3(-1.6, 0, side * 1.2)
		"pensar":
			if i == 1:
				return Vector3(-0.85, 0.6, 0)   # mão no queixo
		"chorar":   # mãos no rosto
			return Vector3(-1.35, side * 0.42, 0)
		"bravo":   # braços duros para baixo, punhos tremendo
			return Vector3(0.2 + sin(t * 30.0) * 0.08, 0, side * 0.3)
		"desmaiar":
			return Vector3(-0.3, 0, side * 1.2)
		"mortal":   # agacha com braços para trás, abraça os joelhos no ar, pousa com ta-dá
			if t < 0.25:
				return Vector3(0.9, 0, side * 0.2)
			if t < 1.05:
				return Vector3(-1.3, 0, side * -0.2)
			return Vector3(-2.8, 0, side * -0.55)
	return cur


## Pernas nas danças: x = coxa (frente/trás), y = joelho, z = abrir para o lado.
func _emote_leg(i: int, side: float) -> Vector3:
	var t := _emote_t
	match emote:
		"bravo":   # bate o pé
			return Vector3(0.6 if i == 1 and fmod(t, 0.5) < 0.25 else 0.0, 0, 0)
		"desmaiar":
			return Vector3(0.3, -0.2, side * -0.2)
		"mortal":
			if t < 0.25 or (t > 1.05 and t < 1.25):   # agachado (impulso / pouso)
				return Vector3(0.9, -1.6, side * -0.12)
			if t < 1.05:   # encolhido no ar
				return Vector3(1.4, -2.0, side * -0.1)
			return Vector3(0, 0, side * -0.18)
	return Vector3.ZERO


func _emote_body() -> void:
	var t := _emote_t
	match emote:
		"comemorar":
			body.position.y = body_y + absf(sin(t * 7.0)) * 0.18
		"chorar":
			if head_fx != null:
				head_fx.rotation.x = 0.4 + sin(t * 14.0) * 0.06
			body.scale = Vector3.ONE * (1.0 + sin(t * 14.0) * 0.02)
		"bravo":
			if head_fx != null:
				head_fx.rotation.z = sin(t * 30.0) * 0.06
			body.scale = Vector3(1.05, 0.95, 1.05)
		"mortal":   # mortal para trás: agacha, pula, gira 360° no ar e pousa amassando
			if t < 0.25:
				body.position.y = body_y - t / 0.25 * 0.12
				body.scale = Vector3(1.1, 0.9, 1.1)
			elif t < 1.05:
				var u := (t - 0.25) / 0.8
				body.position.y = body_y + sin(PI * u) * 0.75
				body.rotation.x = TAU * (u * u * (3.0 - 2.0 * u))
				body.scale = Vector3(0.95, 1.08, 0.95)
			elif t < 1.25:
				body.rotation.x = 0.0
				body.position.y = body_y - 0.1
				body.scale = Vector3(1.2, 0.82, 1.2)
			else:
				body.position.y = lerpf(body.position.y, body_y, 0.3)
				body.scale = body.scale.lerp(Vector3.ONE, 0.25)
		"desmaiar":   # cai de costas devagar e volta num pulo
			body.rotation.x = -minf(t * 1.4, 1.3) if t < 1.9 else lerpf(-1.3, 0.0, minf((t - 1.9) * 4.0, 1.0))
		"facepalm", "pensar":
			if head_fx != null:
				head_fx.rotation.x = 0.3
		"rir":
			if head_fx != null:
				head_fx.rotation.x = -0.3 + sin(t * 20.0) * 0.08
			body.scale = Vector3.ONE * (1.0 + sin(t * 20.0) * 0.04)
			talk(0.1)


## Pupilas seguem a câmera (você). Se a câmera estiver atrás da cabeça, os olhos passeiam.
func _move_pupils(delta: float) -> void:
	if pupils.is_empty() or layer == 2:
		return
	_wander_t -= delta
	if _wander_t <= 0.0:   # olhadinhas rápidas para os lados de vez em quando
		_wander_t = randf_range(0.8, 2.6)
		_wander = Vector2(randf_range(-0.7, 0.7), randf_range(-0.4, 0.4))
	var goal := _wander
	var cam := get_viewport().get_camera_3d()
	if cam != null and not eyes.is_empty():
		var e: Node3D = eyes[0]
		var local := e.global_transform.affine_inverse() * cam.global_position
		var dir := local.normalized()
		if dir.z < -0.15:   # câmera na frente do rosto: olha para ela
			goal = Vector2(dir.x, dir.y) / maxf(0.35, -dir.z) * 0.9
			if randf() < 0.004:
				_wander_t = 0.4
	goal = goal.limit_length(1.0)
	_gaze = _gaze.lerp(goal, clampf(delta * 14.0, 0.0, 1.0))
	for p in pupils:
		var r: float = p.get_meta("range", 0.02)
		p.position = Vector3(_gaze.x * r, _gaze.y * r, 0)


## Mexe a boca como se estivesse falando por "secs" segundos.
func talk(secs: float) -> void:
	_talk_until = Time.get_ticks_msec() / 1000.0 + secs


# ---------------------------------------------------------------- reações (física de desenho)

func react(kind: String) -> void:
	match kind:
		"win", "palmas", "rir", "tell_good": humor("feliz", 2.6)
		"lose": humor(["triste", "bravo"].pick_random(), 2.6)
		"bust", "tell_bad", "fold", "nervoso": humor("triste", 2.2)
		"shock", "olho": humor("susto", 1.4)
		"raise", "allin": humor("bravo", 1.8)
	if hold[0] == null and hold[1] == null:   # as mãos acompanham
		match kind:
			"win": gesto("comemorar", 2.4)
			"lose": gesto(["rosto", "facepalm", "soco"].pick_random(), 1.8)
			"shock": gesto("susto", 1.1)
			"think": gesto("pensar", 1.6)
			"fold": gesto("ombros", 1.1)
			"allin": gesto("soco", 0.9)
			"check": gesto("tamborilar", 0.7)
	match kind:
		"palmas":
			gesto("palmas", 1.8)
			_nod(0.1)
		"nervoso":
			gesto("roer", 2.2)
			_fidget()
		"rir":
			gesto("facepalm" if randf() < 0.3 else "soco", 1.5)
			_laugh()
		"olho":
			_pop_eyes(0.8)
		"raise": _hop(0.12, 1.18)
		"call": _nod(0.25)
		"tell_good": _smug()      # tell: gostou das cartas (queixo pra cima, estufa o peito)
		"tell_bad": _fidget()     # tell: não gostou (balança a cabeça, inquieto)
		"check":
			_nod(0.15)
		"allin":
			_hop(0.35, 1.35, true)
			_pop_eyes(1.0)
		"fold": _deflate()
		"win": _victory()
		"lose": _lose_species()
		"shock": _shock_species()
		"think": _think()
		"bust": _bust()


## Gargalhada: cabeça para trás e barriga pulando.
func _laugh() -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(head_fx, "rotation:x", -0.35, 0.15)
	for k in 6:
		tw.tween_property(body, "scale", Vector3(1.05, 0.94, 1.05), 0.09)
		tw.tween_property(body, "scale", Vector3(0.97, 1.04, 0.97), 0.09)
	tw.tween_property(head_fx, "rotation:x", 0.0, 0.25)
	tw.parallel().tween_property(body, "scale", Vector3.ONE, 0.2)
	talk(1.2)


func _squash_to(tw: Tween, sy: float, t: float) -> void:
	var sx := 1.0 / sqrt(maxf(sy, 0.05))
	tw.tween_property(body, "scale", Vector3(sx, sy, sx), t)


func _hop(height: float, stretch: float, spin := false) -> void:
	_busy = true
	var tw := create_tween().set_trans(Tween.TRANS_QUAD)
	_squash_to(tw, 0.75, 0.08)   # agacha antes de pular
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(body, "position:y", body_y + height, 0.16)
	tw.parallel().tween_property(body, "scale", Vector3(1.0 / sqrt(stretch), stretch, 1.0 / sqrt(stretch)), 0.16)
	if spin:
		tw.parallel().tween_property(head_fx, "rotation:y", TAU, 0.45).from(0.0)
	tw.set_ease(Tween.EASE_IN)
	tw.tween_property(body, "position:y", body_y, 0.14)
	_squash_to(tw, 0.7, 0.06)    # amassa ao cair
	tw.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(body, "scale", Vector3.ONE, 0.45)
	tw.tween_callback(func():
		_busy = false
		head_fx.rotation.y = 0.0)


func _smug() -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(head_fx, "rotation:x", -0.2, 0.18)
	tw.parallel().tween_property(body, "scale", Vector3(1.05, 1.05, 1.05), 0.18)
	tw.tween_interval(0.6)
	tw.tween_property(head_fx, "rotation:x", 0.0, 0.3)
	tw.parallel().tween_property(body, "scale", Vector3.ONE, 0.3)


func _fidget() -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	for k in 3:
		tw.tween_property(head_fx, "rotation:y", 0.14, 0.09)
		tw.tween_property(head_fx, "rotation:y", -0.14, 0.09)
	tw.tween_property(head_fx, "rotation:y", 0.0, 0.1)


func _nod(amount: float) -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(head_fx, "rotation:x", amount, 0.12)
	tw.tween_property(head_fx, "rotation:x", 0.0, 0.2)


func _pop_eyes(t: float) -> void:
	if eyes.is_empty():
		return
	_popping = true
	for e in eyes:
		var base: Vector3 = e.get_meta("base")
		var tw := create_tween().set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(e, "scale", Vector3(2.0, 2.0, 2.0), 0.35)
		tw.parallel().tween_property(e, "position", base + Vector3(0, 0.03, -0.12), 0.35)
		tw.tween_interval(t * 0.5)
		tw.set_trans(Tween.TRANS_BACK)
		tw.tween_property(e, "scale", Vector3.ONE, 0.25)
		tw.parallel().tween_property(e, "position", base, 0.25)
	if mouth != null:   # queixo cai
		var mt := create_tween()
		mt.tween_property(mouth, "scale:y", 1.6, 0.15)
		mt.tween_interval(t * 0.6)
		mt.tween_property(mouth, "scale:y", 0.06, 0.2)
	Net.after(self, t + 0.4, func(): _popping = false)


func _deflate() -> void:
	_busy = true
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	_squash_to(tw, 0.72, 0.35)
	tw.parallel().tween_property(head_fx, "rotation:x", 0.45, 0.35)
	tw.tween_interval(0.7)
	tw.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(body, "scale", Vector3.ONE, 0.6)
	tw.parallel().tween_property(head_fx, "rotation:x", 0.0, 0.6)
	tw.tween_callback(func(): _busy = false)
	_drop(Color(0.5, 0.8, 1.0), Vector3(0.13, 0.4, -0.08))   # gota de suor


## Vitória: sobe em cima da mesa, esbugalha os olhos, dá um mortal para trás e volta para a cadeira.
func _victory() -> void:
	_busy = true
	var home := position
	var top := home + Vector3(0, 0.78, -0.55)   # pés em cima do tampo da mesa
	var tw := create_tween().set_trans(Tween.TRANS_QUAD)
	_squash_to(tw, 0.7, 0.1)                          # agacha
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "position", home.lerp(top, 0.5) + Vector3(0, 0.45, 0), 0.22)
	tw.parallel().tween_property(body, "scale", Vector3(0.82, 1.35, 0.82), 0.22)
	tw.set_ease(Tween.EASE_IN)
	tw.tween_property(self, "position", top, 0.18)   # pousa na mesa
	_squash_to(tw, 0.65, 0.06)
	tw.tween_callback(func(): _pop_eyes(1.6))         # olhos saltam
	tw.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(body, "scale", Vector3.ONE, 0.35)
	# mortal para trás
	tw.set_trans(Tween.TRANS_QUAD)
	_squash_to(tw, 0.7, 0.08)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "position:y", top.y + 0.55, 0.3)
	tw.parallel().tween_property(body, "scale", Vector3(0.85, 1.25, 0.85), 0.3)
	var axis := "rotation:x"   # mortal para trás (padrão)
	match species():
		"cat", "raccoon", "critter": axis = "rotation:y"   # pirueta
		"owl", "lion": axis = "rotation:z"                # estrela de lado
	tw.parallel().tween_property(body, axis, TAU * 0.5, 0.3).from(0.0)
	tw.set_ease(Tween.EASE_IN)
	tw.tween_property(self, "position:y", top.y, 0.3)
	tw.parallel().tween_property(body, axis, TAU, 0.3)
	tw.parallel().tween_property(body, "scale", Vector3.ONE, 0.3)
	tw.tween_callback(func():
		body.rotation = Vector3.ZERO
		_confetti()
		if species() == "hippo" or species() == "frog":   # barriga balança / pulinhos extras
			_wobble())
	_squash_to(tw, 0.7, 0.06)
	tw.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(body, "scale", Vector3.ONE, 0.4)
	tw.tween_interval(1.0)
	# volta para a cadeira
	tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "position", home.lerp(top, 0.5) + Vector3(0, 0.35, 0), 0.25)
	tw.tween_property(self, "position", home, 0.2)
	_squash_to(tw, 0.75, 0.06)
	tw.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(body, "scale", Vector3.ONE, 0.4)
	tw.tween_callback(func(): _busy = false)


func _confetti() -> void:
	for i in 18:
		var c := Color.from_hsv(randf(), 0.8, 1.0)
		var bx := BoxMesh.new()
		bx.size = Vector3(0.03, 0.03, 0.005)
		var p := _fx_mesh(bx, c, Vector3(0, 0.45, 0))
		var dir := Vector3(randf_range(-1, 1), randf_range(0.8, 1.6), randf_range(-1, 1)).normalized() * randf_range(0.4, 0.7)
		var ct := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		ct.tween_property(p, "position", p.position + dir, 0.5)
		ct.parallel().tween_property(p, "rotation", Vector3(randf() * 9, randf() * 9, randf() * 9), 1.1)
		ct.set_ease(Tween.EASE_IN)
		ct.tween_property(p, "position:y", p.position.y + dir.y - 0.6, 0.6)
		ct.tween_callback(p.queue_free)


func _win() -> void:
	_busy = true
	var tw := create_tween().set_trans(Tween.TRANS_QUAD)
	for k in 2:
		_squash_to(tw, 0.75, 0.07)
		tw.set_ease(Tween.EASE_OUT)
		tw.tween_property(body, "position:y", body_y + 0.3, 0.18)
		tw.parallel().tween_property(body, "scale", Vector3(0.85, 1.3, 0.85), 0.18)
		if k == 1:
			tw.parallel().tween_property(body, "rotation:y", TAU, 0.36).from(0.0)
		tw.set_ease(Tween.EASE_IN)
		tw.tween_property(body, "position:y", body_y, 0.16)
	_squash_to(tw, 0.7, 0.06)
	tw.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(body, "scale", Vector3.ONE, 0.5)
	tw.tween_callback(func():
		_busy = false
		body.rotation.y = 0.0)
	# confete
	for i in 14:
		var c := Color.from_hsv(randf(), 0.8, 1.0)
		var bx := BoxMesh.new()
		bx.size = Vector3(0.03, 0.03, 0.005)
		var p := _fx_mesh(bx, c, Vector3(0, 0.45, 0))
		var dir := Vector3(randf_range(-1, 1), randf_range(0.8, 1.6), randf_range(-1, 0.3)).normalized() * randf_range(0.35, 0.6)
		var ct := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		ct.tween_property(p, "position", p.position + dir, 0.5)
		ct.parallel().tween_property(p, "rotation", Vector3(randf() * 9, randf() * 9, randf() * 9), 1.1)
		ct.set_ease(Tween.EASE_IN)
		ct.tween_property(p, "position:y", p.position.y + dir.y - 0.5, 0.6)
		ct.tween_callback(p.queue_free)


func _lose() -> void:
	_busy = true
	var tw := create_tween()
	_squash_to(tw, 0.85, 0.1)
	for k in 8:   # treme de raiva
		tw.tween_property(head_fx, "position:x", 0.02 if k % 2 == 0 else -0.02, 0.04)
	tw.tween_property(head_fx, "position:x", 0.0, 0.04)
	tw.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(body, "scale", Vector3.ONE, 0.4)
	tw.tween_callback(func(): _busy = false)
	# fumaça saindo pelas orelhas
	for i in 6:
		for s in [-1.0, 1.0]:
			var p := _fx_mesh(_sphere_mesh(0.03), Color(0.95, 0.95, 0.95), Vector3(0.2 * s, 0.25, 0))
			p.scale = Vector3.ZERO
			var st := create_tween()
			st.tween_interval(i * 0.12)
			st.tween_property(p, "scale", Vector3.ONE * 1.6, 0.4)
			st.parallel().tween_property(p, "position", Vector3(0.32 * s, 0.5, 0), 0.4)
			st.tween_property(p, "scale", Vector3.ZERO, 0.2)
			st.tween_callback(p.queue_free)


func _wobble() -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	for k in 4:
		tw.tween_property(body, "scale", Vector3(1.15, 0.88, 1.15), 0.1)
		tw.tween_property(body, "scale", Vector3(0.9, 1.1, 0.9), 0.1)
	tw.tween_property(body, "scale", Vector3.ONE, 0.15)


func _tears() -> void:
	for i in 8:
		for s in [-1.0, 1.0]:
			var d := _fx_mesh(_sphere_mesh(0.018), Color(0.4, 0.7, 1.0), Vector3(0.08 * s, 0.6, -0.18))
			d.scale = Vector3.ZERO
			var st := create_tween()
			st.tween_interval(i * 0.15)
			st.tween_property(d, "scale", Vector3.ONE, 0.05)
			st.tween_property(d, "position", Vector3(0.16 * s, 0.2, -0.2), 0.4).set_ease(Tween.EASE_IN)
			st.tween_callback(d.queue_free)


## Perder a mão: cada bicho do seu jeito.
func _lose_species() -> void:
	var tw := create_tween().set_trans(Tween.TRANS_BACK)
	match species():
		"tortoise":   # se esconde no casco
			_busy = true
			tw.tween_property(head_fx, "scale", Vector3(0.35, 0.35, 0.35), 0.25)
			tw.parallel().tween_property(head_fx, "position:y", -0.2, 0.25).as_relative()
			tw.tween_interval(1.2)
			tw.tween_property(head_fx, "scale", Vector3.ONE, 0.35)
			tw.parallel().tween_property(head_fx, "position:y", 0.2, 0.35).as_relative()
			tw.tween_callback(func(): _busy = false)
		"owl":   # cabeça girando, tonta
			tw.set_trans(Tween.TRANS_SINE)
			tw.tween_property(head_fx, "rotation:y", TAU * 2.0, 1.2).from(0.0)
			tw.tween_callback(func(): head_fx.rotation.y = 0.0)
		"frog":   # derrete numa poça
			_busy = true
			tw.tween_property(body, "scale", Vector3(1.6, 0.35, 1.6), 0.4)
			tw.tween_interval(1.0)
			tw.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(body, "scale", Vector3.ONE, 0.7)
			tw.tween_callback(func(): _busy = false)
		"bulldog", "hippo", "lion":   # murcha e chora
			tw.set_trans(Tween.TRANS_SINE)
			tw.tween_property(head_fx, "rotation:x", 0.45, 0.3)
			tw.tween_interval(1.3)
			tw.tween_property(head_fx, "rotation:x", 0.0, 0.4)
			_tears()
		"critter":   # chapéu voa e ele balança a cabeça
			tw.set_trans(Tween.TRANS_SINE)
			for k in 6:
				tw.tween_property(head_fx, "rotation:y", 0.4 if k % 2 == 0 else -0.4, 0.09)
			tw.tween_property(head_fx, "rotation:y", 0.0, 0.1)
			_hop(0.06, 1.1)
		_:
			tw.kill()
			_lose()


## Susto: cada bicho do seu jeito.
func _shock_species() -> void:
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	match species():
		"owl":   # cabeça vira 180°
			tw.tween_property(head_fx, "rotation:y", PI, 0.2)
			tw.tween_interval(0.6)
			tw.tween_property(head_fx, "rotation:y", 0.0, 0.3)
		"tortoise":   # pescoço estica
			tw.tween_property(head_fx, "position:y", 0.18, 0.2).as_relative()
			tw.tween_interval(0.7)
			tw.tween_property(head_fx, "position:y", -0.18, 0.3).as_relative()
			_pop_eyes(0.8)
		"frog":   # olhos gigantes
			tw.kill()
			_pop_eyes(1.8)
			for e in eyes:
				var et := create_tween().set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
				et.tween_property(e, "scale", Vector3(3.0, 3.0, 3.0), 0.4)
		"hippo":   # cai para trás
			tw.tween_property(body, "rotation:x", -0.9, 0.25)
			tw.tween_interval(0.8)
			tw.set_trans(Tween.TRANS_ELASTIC)
			tw.tween_property(body, "rotation:x", 0.0, 0.6)
		"cat":   # pulo de gato assustado
			tw.kill()
			_hop(0.45, 1.5)
			_pop_eyes(1.0)
		"bulldog":   # bochechas tremendo
			tw.set_trans(Tween.TRANS_SINE)
			for k in 10:
				tw.tween_property(head_fx, "rotation:z", 0.15 if k % 2 == 0 else -0.15, 0.04)
			tw.tween_property(head_fx, "rotation:z", 0.0, 0.05)
		"lion":   # juba arrepia
			tw.tween_property(head_fx, "scale", Vector3(1.3, 1.3, 1.3), 0.15)
			tw.tween_interval(0.6)
			tw.tween_property(head_fx, "scale", Vector3.ONE, 0.3)
			_pop_eyes(0.8)
		"critter":   # gira no lugar
			tw.kill()
			_hop(0.2, 1.3, true)
		_:
			tw.kill()
			_pop_eyes(1.2)
			_hop(0.08, 1.25)


func _think() -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(head_fx, "rotation:z", 0.25, 0.3)
	tw.tween_interval(0.5)
	tw.tween_property(head_fx, "rotation:z", 0.0, 0.3)


## Eliminado: estrelinhas girando na cabeça, depois some numa nuvem ("puf!").
func _bust() -> void:
	_busy = true
	var orbit := Node3D.new()
	orbit.position = Vector3(0, 0.45, 0)
	head_fx.add_child(orbit)
	for k in 5:
		var star := BoxMesh.new()
		star.size = Vector3(0.05, 0.05, 0.05)
		var a := TAU * k / 5.0
		var mi := MeshInstance3D.new()
		mi.mesh = star
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1, 0.9, 0.2)
		mi.material_override = m
		mi.position = Vector3(cos(a) * 0.2, 0, sin(a) * 0.2)
		mi.rotation_degrees = Vector3(45, 0, 45)
		mi.layers = layer
		orbit.add_child(mi)
	var tw := create_tween()
	tw.tween_property(orbit, "rotation:y", TAU * 4, 2.2)
	tw.parallel().tween_property(head_fx, "rotation:z", 0.3, 0.3)
	tw.tween_callback(orbit.queue_free)
	tw.tween_callback(func():
		for i in 10:   # nuvem de fumaça
			var p := _fx_mesh(_sphere_mesh(0.09), Color(0.85, 0.85, 0.85), Vector3(randf_range(-0.2, 0.2), randf_range(-0.4, 0.1), randf_range(-0.1, 0.1)))
			p.scale = Vector3.ZERO
			var pt := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			pt.tween_property(p, "scale", Vector3.ONE * randf_range(1.2, 2.0), 0.25)
			pt.tween_property(p, "scale", Vector3.ZERO, 0.4)
			pt.tween_callback(p.queue_free))
	tw.tween_property(body, "scale", Vector3(1.4, 0.02, 1.4), 0.2)
	tw.tween_callback(func(): body.visible = false)


## Volta ao normal (depois de ser eliminado e receber fichas de novo).
func revive() -> void:
	body.visible = true
	body.scale = Vector3.ONE
	head_fx.rotation = Vector3.ZERO
	_busy = false


func _drop(c: Color, pos: Vector3) -> void:
	var p := _fx_mesh(_sphere_mesh(0.025), c, pos)
	p.scale = Vector3(1, 1.4, 1)
	var tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(p, "position:y", pos.y - 0.3, 0.7)
	tw.tween_callback(p.queue_free)


func _sphere_mesh(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2
	s.radial_segments = 10
	s.rings = 5
	return s


## Efeito solto (fumaça, confete...) preso à cabeça.
func _fx_mesh(mesh: Mesh, c: Color, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	mi.material_override = m
	mi.position = pos
	mi.layers = layer
	head_fx.add_child(mi)
	return mi


# ---------------------------------------------------------------- pólvora (levou tiro da pistola)

var _scorched := {}   # material → cor original

## Fica todo preto de pólvora, só o branco dos olhos aparece; solta fumacinha. Volta ao normal depois de secs.
## (cada boneco tem os próprios materiais: só escurece a cor deles e depois devolve)
func scorch(secs := 3.6) -> void:
	if not _scorched.is_empty():
		return
	var keep := {}
	for p in pupils:   # pupila e brilhinho continuam
		for m in (p as Node).find_children("*", "MeshInstance3D", true, false):
			keep[m] = true
	for e in eyes:   # branco do olho continua branco
		for c in (e as Node).get_children():
			if c is MeshInstance3D:
				keep[c] = true
				break
	for m in find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var mats: Array = [mi.material_override]
		if mi.mesh != null:
			for i in mi.get_surface_override_material_count():   # peças do Blender: uma cor por superfície
				mats.append(mi.get_surface_override_material(i))
		for x in mats:
			var mat := x as BaseMaterial3D
			if mat == null or mat == _outline or _scorched.has(mat) or (keep.has(m) and mat == mi.material_override) or mat.get_meta("olho", false):
				continue
			_scorched[mat] = mat.albedo_color
			mat.albedo_color = Color(0.05, 0.04, 0.035, mat.albedo_color.a)
			mat.rim = 0.1
	for k in 6:   # fumaça saindo da cabeça
		Net.after(self, k * 0.35, _soot_puff)
	Net.after(self, secs, func():
		for mat in _scorched:
			(mat as BaseMaterial3D).albedo_color = _scorched[mat]
			(mat as BaseMaterial3D).rim = 0.35
		_scorched.clear())

func _soot_puff() -> void:
	if head == null or not is_inside_tree():
		return
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.06
	sm.height = 0.12
	mi.mesh = sm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.25, 0.25, 0.25, 0.8)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = m
	mi.layers = layer
	get_tree().current_scene.add_child(mi)
	mi.global_position = head.global_position + Vector3(randf_range(-0.1, 0.1), 0.25, randf_range(-0.1, 0.1))
	var tw := mi.create_tween().set_parallel()
	tw.tween_property(mi, "global_position", mi.global_position + Vector3(randf_range(-0.2, 0.2), 0.7, 0), 1.2)
	tw.tween_property(mi, "scale", Vector3.ONE * 2.5, 1.2)
	tw.tween_property(m, "albedo_color:a", 0.0, 1.2)
	tw.chain().tween_callback(mi.queue_free)


## Cospe fogo (pimenta).
func fogo(secs := 1.6) -> void:
	humor("susto", secs + 0.6)
	_pop_eyes(secs)
	var p := CPUParticles3D.new()
	p.amount = 46
	p.lifetime = 0.55
	p.direction = Vector3(0, 0.05, -1)
	p.spread = 14.0
	p.gravity = Vector3(0, 1.4, 0)
	p.initial_velocity_min = 2.2
	p.initial_velocity_max = 3.4
	p.scale_amount_min = 0.5
	var c := Curve.new()
	c.add_point(Vector2(0, 0.4))
	c.add_point(Vector2(0.5, 1.0))
	c.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = c
	var g := Gradient.new()
	g.set_color(0, Color(1, 0.95, 0.5))
	g.set_color(1, Color(0.9, 0.15, 0.02))
	p.color_ramp = g
	var m := _sphere_mesh(0.075)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.vertex_color_use_as_albedo = true
	m.material = mt
	p.mesh = m
	head_fx.add_child(p)
	p.position = (mouth.position if mouth != null else Vector3(0, 0.12, -0.2)) + Vector3(0, 0, -0.03)
	Net.after(p, secs, func(): p.emitting = false)
	Net.after(p, secs + 0.7, p.queue_free)
