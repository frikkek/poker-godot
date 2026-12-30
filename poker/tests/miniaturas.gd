## Refaz as figurinhas do Personalizar (com janela): res://tests/miniaturas.tscn --teste -- <pasta absoluta> bichos,|todos [parte de partes]
extends Node
const M := preload("res://scripts/ui/miniaturas.gd")


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var pecas: Array = []
	var mapa := {}
	for campo in M.CAMPOS:
		for v in M.Roupas.opcoes(campo):
			mapa[campo + ":" + str(v)] = pecas.size()
			pecas.append([campo, str(v)])
	var ids: Array = Array(a[1].split(",", false)) if a[1] != "todos" else M.Chars.LIST.map(func(c): return c.id)
	if a.size() > 3:
		ids = range(ids.size()).filter(func(i): return i % int(a[3]) == int(a[2])).map(func(i): return ids[i])
	if a.size() <= 3 or int(a[2]) == 0:   # o mapa sai sempre junto das folhas: velho, os ícones apareciam trocados (0.35.2)
		var f := FileAccess.open(a[0] + "/mapa.json", FileAccess.WRITE)
		f.store_string(JSON.stringify(mapa))
		f.close()
	print("pecas: ", pecas.size(), " bichos: ", ids.size())
	for id in ids:
		var folha := Image.create(M.COLUNAS * M.LADO, ceili(pecas.size() / float(M.COLUNAS)) * M.LADO, false, Image.FORMAT_RGB8)
		var i := 0
		while i < pecas.size():
			var vps: Array = []
			for k in range(i, mini(i + 16, pecas.size())):
				var vp := M.cabine(M.visual(id, pecas[k][0], pecas[k][1]), M.vista(pecas[k][0]))
				add_child(vp)
				vps.append(vp)
			await get_tree().create_timer(0.35).timeout
			await RenderingServer.frame_post_draw
			for k in vps.size():
				var im: Image = vps[k].get_texture().get_image()
				im.convert(Image.FORMAT_RGB8)
				folha.blit_rect(im, Rect2i(0, 0, M.LADO, M.LADO), Vector2i((i + k) % M.COLUNAS, (i + k) / M.COLUNAS) * M.LADO)
				vps[k].queue_free()
			i += vps.size()
		folha.save_webp(a[0] + "/%s.webp" % id, true, 0.85)
		print("FOLHA ", id, " ", Time.get_ticks_msec() / 1000)
	get_tree().quit()
