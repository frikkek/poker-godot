## A cópia leve dos vídeos: tamanho, tempo, leitura pela metade e a volta para AVI. headless res://tests/clipe_leve_teste.tscn --teste -- <video.avi> <pasta de saída>
extends Node
const Leve := preload("res://scripts/clipe_leve.gd")
const Clipe := preload("res://scripts/clipe.gd")


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var o := Clipe.Leitor.new()
	var bom := o.abre(a[0])
	var t := Time.get_ticks_msec()
	var saida := a[1].path_join("leve.pcv")
	bom = Leve._faz(a[0], saida) and bom
	var ms := Time.get_ticks_msec() - t
	var l := Leve.Leitor.new()
	bom = l.abre(saida) and bom
	print("original %.1f MB (%.1f s) -> leve %.2f MB = %.1f MB por minuto, feita em %.1f s" % [o.arq.get_length() / 1e6, o.dura(), l.arq.get_length() / 1e6, l.arq.get_length() / 1e6 / l.dura() * 60.0, ms / 1000.0])
	print("som ", l.som().get_length(), " s")
	bom = bom and absf(l.dura() - o.dura()) < 0.3 and l.imagens.size() == l.total and absf(l.som().get_length() - o.dura()) < 0.5
	var metade := FileAccess.get_file_as_bytes(saida).slice(0, l.arq.get_length() / 2)
	var m := FileAccess.open(a[1].path_join("meio.pcv"), FileAccess.WRITE)
	m.store_buffer(metade)
	m.close()
	var lm := Leve.Leitor.new()
	bom = lm.abre(a[1].path_join("meio.pcv")) and bom
	print("pela metade: %d de %d quadros" % [lm.imagens.size(), lm.total])
	for k in [0.2, 0.5, 0.8]:
		l.quadro(int(l.total * k)).save_png(a[1].path_join("leve_%d.png" % int(k * 100)))
	t = Time.get_ticks_msec()
	bom = Leve._vira(saida, a[1].path_join("volta.avi")) and bom
	var v := Clipe.Leitor.new()
	bom = v.abre(a[1].path_join("volta.avi")) and bom
	print("de volta em AVI: %.1f s, %.1f MB, feito em %.1f s, som %.1f s" % [v.dura(), v.arq.get_length() / 1e6, (Time.get_ticks_msec() - t) / 1000.0, v.som().get_length()])
	bom = bom and absf(v.dura() - o.dura()) < 0.3 and absf(v.som().get_length() - o.dura()) < 0.6
	print("RESULTADO: ", "OK" if bom else "FALHOU")
	get_tree().quit()
