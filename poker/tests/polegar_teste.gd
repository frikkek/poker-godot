## Polegar do lado certo? Em cada pose parada, gesto e emote mede quanto a mão torceu em relação ao antebraço.
## Neutro = polegar para o lado de dentro do cotovelo (onde o braço dobra). Gente torce uns 85 graus para cada lado; acima de 110 está invertida.
## res://tests/polegar_teste.tscn --teste [-- bichos,]
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var ids: Array = Array(a[0].split(",", false)) if not a.is_empty() else ["guaxinim", "gata", "jonento", "coaxo", "galinha", "leopardo", "capivara", "bruna", "chihuahua", "coelho", "loba", "macaco"]
	var ruins := {}
	for id in ids:
		var t: Node3D = Toon.new()
		t.standing = true
		t.setup(Chars.by_id(id), 1)
		add_child(t)
		t.set_process(false)
		var casos: Array = ["parado", "andando", "correndo", "sentado"]
		casos.append_array(Toon.GESTOS_MAO.map(func(g): return "g:" + g))
		for aba in preload("res://scripts/roda_emotes.gd").ABAS:
			for e in aba[1]:
				if not str(e[0]).begins_with("mao:") and not str(e[0]).begins_with("olho:") and e[0] != "ragdoll":
					casos.append("e:" + str(e[0]))
		for c: String in casos:
			t.stop_emote()
			t.sitting = c == "sentado"
			t.walk_speed = {"andando": 1.6, "correndo": 4.0}.get(c, 0.0)
			for q in 25:
				t._process(1.0 / 60.0)
			if c.begins_with("g:"):
				t.gesto(c.substr(2)) if t.has_method("gesto") else t.play_gesture(c.substr(2))
			elif c.begins_with("e:"):
				t.play_emote(c.substr(2))
			if c != "parado" and c != "sentado":   # o relógio do teste corre mais que o de verdade: solta já o que a pose parada segurava
				for i in 2:
					if t._agarra[i] != null and t._agarra[i].has("quem"):
						t._agarra[i] = null
						t.hold[i] = null
			var pior := [0.0, 0.0]
			var maus := [0, 0]
			var n := 200 if c.begins_with("e:") or c == "parado" else 70
			for q in n:
				t._process(1.0 / 60.0)
				for i in 2:
					var g := _torcida(t, i)
					if g > 110.0:
						maus[i] += 1
						pior[i] = maxf(pior[i], g)
			for i in 2:
				if maus[i] > n * 0.12:
					var ch := "%s %s" % [c, ["E", "D"][i]]
					if not ruins.has(ch):
						ruins[ch] = []
					ruins[ch].append("%s %d%% (%d)" % [id, maus[i] * 100 / n, pior[i]])
		t.queue_free()
		await get_tree().process_frame
	for ch in ruins:
		print("INVERTIDO ", ch, ": ", ", ".join(ruins[ch]))
	print("POLEGAR: ", ruins.size(), " casos")
	get_tree().quit(0)


static func _torcida(t: Node3D, i: int) -> float:
	var b: Array = t.braco_pontos(i)
	var ante: Vector3 = (b[2] - b[1]).normalized()
	var sobe: Vector3 = b[0] - b[1]
	var dentro := sobe - ante * sobe.dot(ante)
	if dentro.length() < sobe.length() * 0.35 or t._juntas[i].is_empty():   # braço quase reto: não dá para saber
		return 0.0
	var mb: Basis = (t._mao_x[i] as Transform3D).basis.orthonormalized()
	var pol: Vector3 = mb * Vector3(0, 0, signf((t._juntas[i].pola as Vector3).z))
	pol -= ante * pol.dot(ante)
	return rad_to_deg(dentro.normalized().angle_to(pol.normalized())) if pol.length() > 0.2 else 0.0
