## Uma partida só de bichos, acelerada: tem que acabar, os pontos têm que somar e ninguém pode cair do mapa.
## Uso: Godot --headless --path poker res://tests/arena_partida.tscn -- [oeste|vegas|sombrio|caixas] [times] [nivel 0..2]
extends Node

const Main := preload("res://scripts/arena/arena_main.gd")


## Mapa de caixas para quando o de verdade não existe.
class Provisorio extends Node3D:
	var nascer: Array = []
	var caixas: Array = []
	var _g := AStarGrid2D.new()
	var _s := SphereShape3D.new()

	func _bloco(tam: Vector3, em: Vector3, piso: String, cor: Color) -> void:
		var b := StaticBody3D.new()
		b.set_meta("piso", piso)
		var c := CollisionShape3D.new()
		var f := BoxShape3D.new()
		f.size = tam
		c.shape = f
		b.add_child(c)
		var mi := MeshInstance3D.new()
		var m := BoxMesh.new()
		m.size = tam
		mi.mesh = m
		var mat := StandardMaterial3D.new()
		mat.albedo_color = cor
		mi.material_override = mat
		b.add_child(mi)
		b.position = em
		add_child(b)

	func monta() -> void:
		_g.region = Rect2i(-30, -22, 60, 44)
		_g.cell_size = Vector2.ONE
		_g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		_g.update()
		_bloco(Vector3(60, 1, 44), Vector3(0, -0.5, 0), "terra", Color(0.7, 0.55, 0.35))
		for q in [[Vector3(60, 4, 1), Vector3(0, 2, -22)], [Vector3(60, 4, 1), Vector3(0, 2, 22)], [Vector3(1, 4, 44), Vector3(-30, 2, 0)], [Vector3(1, 4, 44), Vector3(30, 2, 0)]]:
			_bloco(q[0], q[1], "madeira", Color(0.5, 0.35, 0.2))
		var r := RandomNumberGenerator.new()
		r.seed = 4
		for k in 34:
			var t := Vector3(r.randi_range(1, 5), r.randf_range(0.9, 3.0), r.randi_range(1, 4))
			var p := Vector3(r.randi_range(-25, 25), t.y / 2, r.randi_range(-17, 17))
			_bloco(t, p, ["madeira", "pedra", "metal"][k % 3], Color(0.45, 0.4, 0.38))
			for x in range(floori(p.x - t.x / 2 - 0.9), ceili(p.x + t.x / 2 + 0.9)):
				for z in range(floori(p.z - t.z / 2 - 0.9), ceili(p.z + t.z / 2 + 0.9)):
					if _g.is_in_bounds(x, z):
						_g.set_point_solid(Vector2i(x, z))
		for x in 60:
			for z in 44:
				if x == 0 or z == 0 or x == 59 or z == 43:
					_g.set_point_solid(Vector2i(x - 30, z - 22))
		for k in 400:
			var c := Vector2i(r.randi_range(-28, 27), r.randi_range(-20, 19))
			if _g.is_point_solid(c):
				continue
			var p := Vector3(c.x + 0.5, 0.05, c.y + 0.5)
			if nascer.size() < 20:
				nascer.append({"p": p, "giro": atan2(p.x, p.z)})
			elif caixas.size() < 6:
				caixas.append(p)

	func luz() -> void:
		var l := DirectionalLight3D.new()
		l.rotation = Vector3(-0.9, 0.5, 0)
		l.shadow_enabled = true
		add_child(l)
		var w := WorldEnvironment.new()
		w.environment = Environment.new()
		preload("res://scripts/luz.gd").ambiente(w.environment, Color(0.6, 0.75, 1), Color(0.95, 0.85, 0.7), Color(0.6, 0.45, 0.3), 0.7)
		w.environment.background_mode = Environment.BG_COLOR
		w.environment.background_color = Color(0.6, 0.75, 0.95)
		add_child(w)

	func _cel(p: Vector3) -> Vector2i:
		var c := Vector2i(clampi(floori(p.x), -29, 28), clampi(floori(p.z), -21, 20))
		for r in 4:
			for x in range(-r, r + 1):
				for z in range(-r, r + 1):
					if _g.is_in_bounds(c.x + x, c.y + z) and not _g.is_point_solid(c + Vector2i(x, z)):
						return c + Vector2i(x, z)
		return c

	func caminho(de: Vector3, ate: Vector3) -> PackedVector3Array:
		var out := PackedVector3Array()
		for c in _g.get_point_path(_cel(de), _cel(ate)):
			out.append(Vector3(c.x + 0.5, 0, c.y + 0.5))
		return out

	func pontos_de_ronda() -> Array:
		return nascer.map(func(l): return l.p)

	func tam() -> Rect2:
		return Rect2(-30, -22, 60, 44)


static func provisorio(_nome := "") -> Node3D:
	return Provisorio.new()


func _ready() -> void:
	Settings.player_name = "Teste"
	Settings.bot_voice = 0
	var args := OS.get_cmdline_user_args()
	var qual: String = args[0] if not args.is_empty() else "caixas"
	if qual == "caixas" or not ResourceLoader.exists(Main.MAPA):
		Main.mapa_de_teste = provisorio
	Engine.time_scale = 4.0
	Engine.physics_ticks_per_second = 240
	Engine.max_physics_steps_per_frame = 32
	var m: Node3D = load("res://scenes/arena.tscn").instantiate()
	add_child(m)
	await get_tree().process_frame
	m._regra("mapa", qual)
	m._regra("bichos", 10)
	m._regra("alvo", 10)
	m._regra("minutos", 3)
	for a in args:
		if a.is_valid_int():
			m._regra("nivel", int(a))
	m._tira(1)          # sem gente: só bichos
	if "times" in args:
		m.R.equilibra()
	var fora := 0
	var armas := {}
	var mortes := [0]
	var t0 := Time.get_ticks_msec()
	m.comeca()
	m._fim_t = 0.0
	while m.R.fase == "jogo" and Time.get_ticks_msec() - t0 < 50000:
		await get_tree().physics_frame
		for id in m.R.gente:
			var c: Node3D = m.corpos[id]
			if m.R.gente[id].vivo:
				armas[c.arma.tipo] = int(armas.get(c.arma.tipo, 0)) + 1
				var p := c.global_position
				if p.y < -1.0 or not m._tam().grow(1.0).has_point(Vector2(p.x, p.z)):
					fora += 1
	var abates := 0
	var quedas := 0
	for f in m.R.gente.values():
		abates += int(f.abates)
		quedas += int(f.quedas)
		print("  %-14s %s time %d: %d abates, %d quedas, %d ajudas" % [f.nome, f.arma, f.time, f.abates, f.quedas, f.ajudas])
	print("armas na mão: ", armas, "  sobraram %.0f s de partida, levou %.0f s de verdade" % [m.R.tempo, (Time.get_ticks_msec() - t0) / 1000.0])
	var certo := true
	for q in [[m.R.fase == "fim", "a partida acabou"], [fora == 0, "ninguém saiu do mapa (%d)" % fora], [abates > 0 and abates <= quedas, "os pontos somam: %d abates, %d quedas" % [abates, quedas]],
			[not m.R.placar().is_empty() and (int(m.R.placar()[0].pontos) >= 10 or m.R.tempo <= 0.0), "alguém chegou no alvo ou o tempo acabou"]]:
		print(("OK      " if q[0] else "FALHOU  ") + q[1])
		certo = certo and q[0]
	get_tree().quit(0 if certo else 1)
