## Quanto atraso o alto-falante da voz acrescenta, e quantas vezes falta som, com internet boa, de longe e tremida.
## Uma pessoa de mentira fala 6 s e para 1 s. headless (usa o relógio de verdade): res://tests/voz_atraso.tscn --teste [-- <outro voice_out.gd>]
extends Node
const Codec := preload("res://scripts/voice_codec.gd")


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var classe: GDScript = load(a[0] if a.size() > 0 else "res://scripts/voice_out.gd")
	var casos := [["perto", 0.02, 0.004, 0.0], ["longe 180 ms", 0.18, 0.02, 0.01], ["longe e tremida", 0.18, 0.05, 0.05], ["péssima", 0.3, 0.09, 0.1]]
	var l: Array = []
	for c in casos:
		var v: Node3D = classe.new()
		add_child(v)
		l.append({"c": c, "v": v, "caixa": [], "soma": 0.0, "n": 0, "ult": 0.0})
	var t0 := Time.get_ticks_msec() / 1000.0
	var num := 0
	var prox := 0.0
	var antes := PackedByteArray()
	while true:
		var t := Time.get_ticks_msec() / 1000.0 - t0
		if t > 28.0:
			break
		while prox <= t:
			var no := fmod(prox, 7.0)
			if no < 6.0:
				var fala := no >= 0.12
				var hora := prox if fala else floorf(prox / 7.0) * 7.0 + 0.12   # o 0,12 s de antes sai de uma vez só
				var b := PackedFloat32Array()
				b.resize(Codec.ENTRADA)
				for i in b.size():
					b[i] = (0.3 if fala and fmod(no, 0.9) < 0.75 else 0.003) * sin(TAU * 220.0 * (num * Codec.PEDACO + i) / Codec.RATE)
				var d := Codec.encode(b, num)
				for x in l:
					for dado in ([antes, d] if x.c[3] > 0.02 and not antes.is_empty() else [d]):
						if randf() >= x.c[3]:
							x.ult = maxf(x.ult, hora + x.c[1] + absf(randfn(0.0, x.c[2])))
							x.caixa.append([x.ult, dado])
				antes = d
				num += 1
			prox += 0.04
		for x in l:
			while not x.caixa.is_empty() and float(x.caixa[0][0]) <= t:
				x.v.push(x.caixa.pop_front()[1], 1.0)
				if "fila" in x.v and fmod(t, 7.0) > 0.6:
					x.soma += x.v.fila
					x.n += 1
		await get_tree().process_frame
	for x in l:
		print("%-16s fila média %3d ms   respiro %3d ms   faltou som %d vezes   pulou %d" % [x.c[0], 1000.0 * x.soma / maxi(1, x.n), x.v.folga * 1000.0, x.v.falhas, x.v.pulados])
	get_tree().quit()
