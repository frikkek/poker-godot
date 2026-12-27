## Fotos do jogo em PNG: F9 em qualquer tela, ou o aplicativo Câmera do celular no salão. A pasta é escolhida em Configurações > Tela.
## Vive dentro do Settings (autoload), então funciona também nas mesas.
extends Node

signal tirada(caminho: String)

const Sfx := preload("res://scripts/sfx.gd")
var ocupada := false
var _branco: ColorRect
var _mini: TextureRect


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var l := CanvasLayer.new()
	l.layer = 110
	l.name = "Flash"
	add_child(l)
	_branco = ColorRect.new()
	_branco.color = Color(1, 1, 1, 0)
	_branco.set_anchors_preset(Control.PRESET_FULL_RECT)
	_branco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_child(_branco)
	_mini = TextureRect.new()   # a foto aparece pequenininha no canto por uns segundos
	_mini.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mini.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_mini.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mini.visible = false
	l.add_child(_mini)


## Pasta dos arquivos do jogo: "PorCaria - arquivos", criada ao lado do PorCaria.exe, com Fotos, Videos, Audios e Recebidos.
## Se ali não dá para escrever (Arquivos de Programas, por exemplo), vai para Imagens/POR-CARIA.
static var _base := ""


static func base() -> String:
	if _base != "":
		return _base
	var antiga := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES).path_join("POR-CARIA")
	if Settings.teste():
		_base = ProjectSettings.globalize_path("user://teste_arquivos")
	elif OS.has_feature("template"):
		_base = OS.get_executable_path().get_base_dir().path_join("PorCaria - arquivos")
		DirAccess.make_dir_recursive_absolute(_base)
		var prova := FileAccess.open(_base.path_join(".prova"), FileAccess.WRITE)
		if prova == null:
			_base = antiga
		else:
			prova.close()
			DirAccess.remove_absolute(_base.path_join(".prova"))
	else:
		_base = antiga
	for d in ["Fotos", "Videos", "Audios", "Recebidos"]:
		DirAccess.make_dir_recursive_absolute(_base.path_join(d))
	return _base


static func pasta_de(qual: String) -> String:
	return base().path_join(qual)


## Onde as fotos ficam: a pasta escolhida nas Configurações ou "Fotos".
static func pasta() -> String:
	return Settings.pasta_fotos if Settings.pasta_fotos != "" else pasta_de("Fotos")


static func abre_pasta() -> void:
	OS.shell_open(base())


## Janela do próprio Windows para escolher a pasta.
static func escolhe_pasta(depois: Callable) -> void:
	DirAccess.make_dir_recursive_absolute(pasta())
	DisplayServer.file_dialog_show("Onde guardar as fotos", pasta(), "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_DIR, [], func(ok: bool, quais: PackedStringArray, _f: int):
		if ok and quais.size() > 0:
			Settings.pasta_fotos = quais[0]
			Settings.save_settings()
			depois.call())


func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F9:
		tira()


## Tira a foto do que está na tela, sem botões, nomes nem mira. "some" = coisas do mundo para esconder na foto.
func tira(some: Array = [], onde := "") -> String:
	if ocupada:
		return ""
	ocupada = true
	var voltam: Array = []
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if n.visible:
			voltam.append(n)
	for n in get_tree().get_nodes_in_group("rotulo") + some:
		if is_instance_valid(n) and n.visible:
			voltam.append(n)
	for n in voltam:
		n.visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	for n in voltam:
		if is_instance_valid(n):
			n.visible = true
	ocupada = false
	return await guarda(img, onde)


## Grava a imagem na pasta, com o clarão e a miniatura no canto.
func guarda(img: Image, onde := "") -> String:
	if img == null or img.is_empty():
		Net.toast("Não deu para tirar a foto.", 3.0)
		return ""
	var dir := onde if onde != "" else pasta()
	var agora := Time.get_datetime_dict_from_system()
	var nome := "por-caria_%04d-%02d-%02d_%02dh%02dm%02ds" % [agora.year, agora.month, agora.day, agora.hour, agora.minute, agora.second]
	var arq := dir.path_join(nome + ".png")
	var k := 2
	while FileAccess.file_exists(arq):   # duas no mesmo segundo
		arq = dir.path_join("%s_%d.png" % [nome, k])
		k += 1
	_mostra(img)
	var erro := DirAccess.make_dir_recursive_absolute(dir)
	if erro == OK or erro == ERR_ALREADY_EXISTS:
		var t := Thread.new()   # gravar PNG grande demora: fora do quadro
		t.start(func(): return img.save_png(arq))
		while t.is_alive():
			await get_tree().process_frame
		erro = t.wait_to_finish()
	if erro != OK:
		Net.toast("Não consegui gravar em %s.\nEscolha outra pasta em Configurações > Tela." % dir, 5.0)
		return ""
	Net.toast("Foto salva: %s" % arq, 3.0)
	tirada.emit(arq)
	return arq


func _mostra(img: Image) -> void:
	var a := AudioStreamPlayer.new()
	a.stream = Sfx.get_sound("foto")
	a.bus = "SFX"
	add_child(a)
	a.play()
	a.finished.connect(a.queue_free)
	_branco.color.a = 0.85
	create_tween().tween_property(_branco, "color:a", 0.0, 0.35)
	var p := img.duplicate() as Image
	p.resize(320, int(320.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_BILINEAR)
	_mini.texture = ImageTexture.create_from_image(p)
	var tela := get_viewport().get_visible_rect().size
	_mini.size = Vector2(p.get_size()) * 0.75
	_mini.position = Vector2(18, tela.y - _mini.size.y - 90)
	_mini.modulate.a = 1.0
	_mini.visible = true
	var tw := create_tween()
	tw.tween_interval(1.8)
	tw.tween_property(_mini, "modulate:a", 0.0, 0.5)
	tw.tween_callback(func(): _mini.visible = false)
