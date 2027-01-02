## A mão está mesmo na arma? Mede, em cada pose do corpo, a distância entre onde a mão tinha que estar e onde ela ficou,
## o quanto a arma entra no tronco e os dedos que atravessam a malha. Vale para a arena (ondas e esconde-esconde usam a mesma arma) e o salão.
## res://tests/encaixe_armas.tscn -- [bicho,bicho] [arma,arma]     (com janela e "--shot <png>": folha de fotos)
extends Node3D

const Outro := preload("res://scripts/arena/arena_outro.gd")
const Arma := preload("res://scripts/arena/arena_arma.gd")
const ArmaMao := preload("res://scripts/arma_mao.gd")
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const Shot := preload("res://tests/arena_shot.gd")
## nome: [andar, agacha, inclina, derrapa, voando, altura da mira]
const POSES := {"parado": [0.0, 0, 0, 0, false, 0.0], "andando": [3.7, 0, 0, 0, false, 0.0], "correndo": [5.9, 0, 0, 0, false, 0.0], "arrancando": [5.8, 0, 0, 0, false, 0.0], "agachado": [0.0, 1, 0, 0, false, 0.0], "agachado andando": [1.9, 1, 0, 0, false, 0.0],
	"inclina esq": [0.0, 0, -1, 0, false, 0.0], "inclina dir": [0.0, 0, 1, 0, false, 0.0], "agachado inclina": [0.0, 1, 1, 0, false, 0.0], "deitado": [0.0, 0, 0, 0, false, 0.0], "rasteja": [0.85, 0, 0, 0, false, 0.0], "derrapa": [7.0, 1, 0, 1, false, 0.0], "pulo": [3.0, 0, 0, 0, true, 0.0], "mira alto": [0.0, 0, 0, 0, false, 0.8], "mira baixo": [0.0, 0, 0, 0, false, -0.7]}
var ruim := 0
var onde := ""
var fotos: Array[Image] = []


func _ready() -> void:
	# Antebraço oblíquo, eixo paralelo a Z e direção quase oposta.
	for origem: Vector3 in [Vector3(0.3, -0.8, 0.5).normalized(), Vector3.BACK, Vector3.DOWN]:
		for desvio in [0.0, 0.008]:
			var alvo := (-origem + Vector3.RIGHT * float(desvio)).normalized()
			if (Toon._turn(origem, alvo) * origem).distance_to(alvo) > 0.00001:
				push_error("Meia-volta desviou o osso do alvo")
				get_tree().quit(1)
				return
	var a := Array(OS.get_cmdline_user_args()).filter(func(x): return x != "--teste")
	var fases := "--fases" in a
	a.erase("--fases")
	var detalhe := "--detalhe" in a
	a.erase("--detalhe")
	var png := ""
	if "--shot" in a:
		png = a[a.find("--shot") + 1]
		a.remove_at(a.find("--shot") + 1)
		a.erase("--shot")
	var bichos: Array = Array(a[0].split(",")) if a.size() > 0 else ["human", "leopardo", "jonento", "galinha", "burro"]
	var armas: Array = Array(a[1].split(",")) if a.size() > 1 else ["pistola", "costureira", "escopeta", "fuzil", "olheiro", "frigideira", "salao:pistola", "salao:escopeta"]
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.5, 0.56, 0.64)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.7, 0.7, 0.75)
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-40, 160, 0)
	add_child(sol)
	var chao := MeshInstance3D.new()
	chao.mesh = PlaneMesh.new()
	chao.mesh.size = Vector2(20, 20)
	add_child(chao)
	var cam := Camera3D.new()
	cam.fov = 30
	add_child(cam)
	cam.position = Vector3(1.75, 1.15, -2.5)
	cam.look_at(Vector3(0, 0.62, -0.1))
	for b: String in bichos:
		for rodada in armas.size() * (12 if fases else 1):
			var q: String = armas[rodada % armas.size()]
			var t := Outro.Boneco.new()
			t.rig_arena = not q.begins_with("salao:")
			t.standing = true
			t.setup(Chars.by_id(b), 1)
			if fases:
				var fase := int(rodada / armas.size())
				t._phase = TAU * (fase / 3) / 4.0
				t._vez_arma = fase % 3
			t.scale = Vector3.ONE * 1.25
			t.pose_idle = false
			add_child(t)
			var salao := q.begins_with("salao:")
			var arma: Node3D = ArmaMao.nova(t, q.trim_prefix("salao:")) if salao else Arma.nova(t, q)
			arma.set_process(false)
			t.set_process(false)
			var linha := ""
			for p: String in POSES:
				if detalhe and p not in ["deitado", "rasteja"]:
					continue
				var d: Array = POSES[p]
				if salao and (d[1] != 0 or d[2] != 0 or d[3] != 0):
					continue
				t.position = Vector3.ZERO
				var pior := [0.0, 0.0]
				var fura := 0.0
				var treme := 0.0   # quanto a arma muda de rumo de um quadro para o outro (mm), parado no lugar
				var ant := [Vector3.ZERO, Vector3.ZERO]
				for f in 90:   # cada quadro conta: a mão não pode atrasar nem no meio do passo
					t.walk_speed = d[0]
					t.position.z -= float(d[0]) / 60.0
					t.voando = d[4]
					t.agacha = d[1]
					t.inclina = d[2]
					t.derrapa = d[3]
					t.deita = 1.0 if p in ["deitado", "rasteja"] else 0.0
					arma.mira = Vector3(0, d[5], -1).normalized()
					if salao:
						arma._mira_t = 1.0 if d[0] < 5.0 else 0.0
						if d[0] > 5.0:
							arma.mira = Vector3.ZERO
					else:
						arma.correndo = move_toward(arma.correndo, 1.0 if p == "correndo" or p == "arrancando" and f / 12 % 2 == 0 else 0.0, 0.1)
					arma.passo(1.0 / 60.0)
					t._process(1.0 / 60.0)
					if f < 40:
						ant = [ant[1], arma.global_position]
						continue
					if float(d[0]) == 0.0:
						treme = maxf(treme, (arma.global_position - ant[1] * 2.0 + ant[0]).length() * 1000.0)
					ant = [ant[1], arma.global_position]
					for i in 2:
						if t.hold[i] != null and t._agarra[i] != null:
							var mao: Vector3 = t.body.global_transform * (t._mao_x[i] as Transform3D).origin
							pior[i] = maxf(pior[i], mao.distance_to(t.hold[i]) * 1000.0)
				fura = _no_corpo(t, arma)
				var feio: bool = pior[0] > 6.0 or pior[1] > 6.0 or fura > 25.0 or treme > 6.0
				ruim += 1 if feio else 0
				linha += "\n      %s %-17s mão E %3d mm  mão D %3d mm  arma no corpo %3d mm  treme %.1f  %s" % ["RUIM" if feio else "ok  ", p, pior[0], pior[1], fura, treme, onde if fura > 5.0 else ""] if feio or not a.is_empty() else ""
				if png != "":
					t.position.z = 0.0
					arma.passo(0.0)
					t._process(0.0001)
					if detalhe:
						cam.position = Vector3(3.2, 0.35, 0)
						cam.look_at(Vector3(0, 0.38, 0))
						await RenderingServer.frame_post_draw
						var lateral := get_viewport().get_texture().get_image()
						var lado := lateral.get_height()
						lateral = lateral.get_region(Rect2i((lateral.get_width() - lado) / 2, 0, lado, lado))
						lateral.resize(420, 420, Image.INTERPOLATE_LANCZOS)
						fotos.append(lateral)
						var alvo: Vector3 = t.hold[0] if t.hold[0] != null else arma.global_position
						cam.position = alvo + (Vector3(0.36, 0.17, -0.66) if p == "deitado" else Vector3(-0.40, 0.50, -0.46))
						cam.look_at(alvo)
					await RenderingServer.frame_post_draw
					await RenderingServer.frame_post_draw
					var im := get_viewport().get_texture().get_image()
					var h := im.get_height()
					im = im.get_region(Rect2i((im.get_width() - h) / 2, 0, h, h))
					im.resize(420, 420, Image.INTERPOLATE_LANCZOS)
					fotos.append(im)
			print("%s com %s:%s" % [b, q, linha if linha != "" else " ok em todas as poses"])
			t.queue_free()
			await get_tree().process_frame
	if png != "":
		var s := Shot.new()
		s.fotos = fotos
		s._folha(mini(6, fotos.size())).save_png(png)
		s.free()
	print("ENCAIXE: ", "OK" if ruim == 0 else "%d poses ruins" % ruim)
	get_tree().quit(1 if ruim > 0 else 0)


## Quanto o ponto mais enfiado da arma entra no tronco ou na cabeça (mm no mundo).
func _no_corpo(t: Node3D, arma: Node3D) -> float:
	var pior := 0.0
	var inv: Transform3D = t.body.global_transform.affine_inverse()
	for mi: MeshInstance3D in arma.modelo.find_children("*", "MeshInstance3D", true, false):
		var f := mi.mesh.get_faces()
		for k in range(0, f.size(), maxi(1, f.size() / 150)):
			var p: Vector3 = inv * (mi.global_transform * f[k])
			var fundo: float = p.distance_to(t.fora_do_corpo(p, 0.0)) * t.body.global_basis.get_scale().x * 1000.0
			if fundo > pior:
				pior = fundo
				onde = "%s em %s, empurrão %s" % [mi.name, p.snapped(Vector3.ONE * 0.01), (arma._sai as Vector3).snapped(Vector3.ONE * 0.01)]
	return pior
