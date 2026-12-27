## Testes da rede do salão (empacotar posições), da voz e da ordem de tacadas no 2x2.
## Rodar: Godot_console --headless --path poker -s res://tests/run_rede_tests.gd
extends SceneTree
const Salao := preload("res://scripts/rede_salao.gd")
const Codec := preload("res://scripts/voice_codec.gd")
const SG := preload("res://scripts/sinuca/sinuca_game.gd")
var ok := 0
var bad := 0


func check(cond: bool, what: String) -> void:
	if cond:
		ok += 1
	else:
		bad += 1
		print("FALHOU: ", what)


func near(a: float, b: float, e := 0.01) -> bool:
	return absf(a - b) <= e


func _init() -> void:
	var st := [3.21, 0.05, -7.4, 2.5, 5.0, 2, 4, "sapateado", true, "pistola"]
	var back: Array = Salao.unpack_player(Salao.pack_player(st))
	check(back.size() == 13, "estado do jogador volta com os 13 campos")
	var cheio: Array = Salao.unpack_player(Salao.pack_player([1.0, 0.0, 2.0, 0.5, 1.0, 0, 0, "", false, "garrafa_3", 0.6, Vector3(0.3, 0.9, -0.4), null]))
	check(cheio.size() == 13 and near(cheio[10], 0.6, 0.02) and cheio[11] is Vector3 and near(cheio[11].y, 0.9, 0.02) and cheio[12] == null, "bêbado e mãos soltas viajam pela rede")
	check(near(back[0], 3.21) and near(back[1], 0.05) and near(back[2], -7.4), "posição")
	check(near(back[3], 2.5) and near(back[4], 5.0, 0.05), "giro e passo")
	check(back[5] == 2 and back[6] == 4, "poses dos dois braços")
	check(back[7] == "sapateado" and back[8] == true and back[9] == "pistola", "emote, sentado e item")
	check(near(Salao.unpack_player(Salao.pack_player([0, 0, 0, 7.0, 0, 0, 0, "", false, ""]))[3], wrapf(7.0, -PI, PI)), "giro maior que uma volta")

	var p := {}
	for id in [1, 1834529871, 77, 3, 4, 5, 6, 7, 8, 9, 10, 11]:
		p[id] = st
	var n: Array = []
	for k in 5:
		n.append([k * 1.5, -2.0, 1.0, 1.3, "rir" if k == 2 else "", k == 1, 0.4, k == 3])
	var data := Salao.pack_world({"p": p, "n": n})
	check(data.size() < 1300, "mundo cheio cabe num pacote só (%d bytes)" % data.size())
	var w := Salao.unpack_world(data)
	check(w.p.size() == 12 and w.p.has(1834529871), "todos os jogadores voltam")
	check(w.n.size() == 5 and near(w.n[4][0], 6.0) and near(w.n[4][1], -2.0) and near(w.n[4][6], 0.4), "posição dos bichos")
	check(w.n[2][4] == "rir" and w.n[1][5] and not w.n[0][5] and w.n[3][7] and not w.n[2][7], "emote, fala e sentado dos bichos")
	for cut in [0, 1, 5, 20, data.size() - 3]:   # pacote cortado não pode quebrar o jogo
		Salao.unpack_world(data.slice(0, cut))
		Salao.unpack_player(data.slice(0, cut))
	check(Salao.unpack_player(PackedByteArray([1, 2, 3])).is_empty(), "pacote curto é recusado")

	var s := PackedFloat32Array()   # voz: três harmônicos subindo, como uma vogal
	for i in Codec.PEDACO * 4 + Codec.AQUECE + Codec.SOBRA:
		var t := float(i) / Codec.RATE
		s.append(0.25 * sin(TAU * 180.0 * t) + 0.15 * sin(TAU * 1250.0 * t) + 0.05 * sin(TAU * 5200.0 * t))
	var erro := 0.0
	var forca := 0.0
	for c in 4:
		var pac := Codec.encode(s.slice(c * Codec.PEDACO, c * Codec.PEDACO + Codec.ENTRADA), 254 + c)
		check(pac.size() == Codec.TAMANHO and pac.size() < 500 and Codec.numero(pac) == (254 + c) & 255, "pacote de voz %d (%d bytes)" % [c, pac.size()])
		var d := Codec.decode(pac)
		for i in Codec.PEDACO + Codec.EMENDA:
			erro += pow(d[i] - s[c * Codec.PEDACO + Codec.AQUECE + i], 2)
			forca += pow(s[c * Codec.PEDACO + Codec.AQUECE + i], 2)
	var db := 10.0 * log(forca / erro) / log(10.0)
	check(db > 26.0, "voz ida e volta (%.1f dB acima do chiado)" % db)
	check(Codec.decode(PackedByteArray([1, 2, 3])).is_empty(), "pacote de voz estragado é recusado")

	for starter in 4:   # 2x2: cada um taca uma vez antes de alguém repetir
		var g := SG.new(["a", "b", "c", "d"])
		g.turn = starter
		g.rack()
		var seen := [g.turn]
		for k in 7:
			g._pass_turn()
			seen.append(g.turn)
		var first := seen.slice(0, 4)
		first.sort()
		check(first == [0, 1, 2, 3] and seen.slice(0, 4) == seen.slice(4, 8), "rodízio 2x2 começando em %d: %s" % [starter, seen])
	var g3 := SG.new(["a", "b", "c"])
	var s3 := [g3.turn]
	for k in 3:
		g3._pass_turn()
		s3.append(g3.turn)
	check(s3 == [0, 1, 2, 1], "3 jogadores: %s" % [s3])
	check(g3.shoot(g3.turn, NAN, 0.5) != "", "tacada com número inválido é recusada")

	print("%d passaram, %d falharam" % [ok, bad])
	quit(1 if bad > 0 else 0)
