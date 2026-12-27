## Voz pela rede "ruim": manda uma fala por pacotes com atraso, tremor e perdas e confere o que sai no alto-falante.
## Uso: Godot --headless --path poker res://tests/voz_teste.tscn
extends Node
const Codec := preload("res://scripts/voice_codec.gd")
var falhas := 0


func ok(c: bool, n: String) -> void:
	print("  OK  " if c else "FALHOU ", n)
	if not c:
		falhas += 1


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(5)
	for caso in [["rede boa", 0.0, 0.0], ["rede tremida", 0.06, 0.0], ["perdendo 5%", 0.02, 0.05]]:
		var v: Node3D = load("res://scripts/voice_out.gd").new()
		add_child(v)
		var fila := []
		var t0 := Time.get_ticks_msec() / 1000.0
		for n in 100:
			if randf() >= float(caso[2]):
				fila.append([t0 + n * 0.04 + randf() * float(caso[1]), n])
		var boca := 0.0
		var maximo := 0.0
		while not fila.is_empty():
			var agora := Time.get_ticks_msec() / 1000.0
			while not fila.is_empty() and fila[0][0] <= agora:
				var n: int = fila.pop_front()[1]
				var x := PackedFloat32Array()
				x.resize(Codec.ENTRADA)
				var forca := 0.02 if n < 50 else 0.35   # metade baixinho, metade gritando
				for i in x.size():
					x[i] = forca * sin(TAU * 220.0 * (n * Codec.PEDACO + i) / Codec.RATE)
				var a := Time.get_ticks_usec()
				v.push(Codec.encode(x, n), 1.0)
				maximo = maxf(maximo, (Time.get_ticks_usec() - a) / 1000.0)
				if n == 45: boca = v.level
			await get_tree().process_frame
		var grito: float = v.level
		ok(v.falhas <= (0 if caso[1] == 0.0 and caso[2] == 0.0 else 4), "%s: faltou som %d vezes, respiro %d ms" % [caso[0], v.falhas, int(v.folga * 1000)])
		ok(grito > boca + 0.25, "%s: boca %.2f falando baixo e %.2f gritando" % [caso[0], boca, grito])
		print("     pior pedaço: %.2f ms" % maximo)
		v.queue_free()
	print("VOZ: ", "tudo certo" if falhas == 0 else "%d falhas" % falhas)
	get_tree().quit(1 if falhas > 0 else 0)
