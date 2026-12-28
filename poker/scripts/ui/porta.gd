## Troca de tela sem travar: fecha uma cortina, carrega a próxima cena numa tarefa separada (a música e a voz continuam)
## e só abre quando os primeiros quadros já saíram lisos. Net.vai(caminho) usa isto em todo lugar.
extends CanvasLayer

const NOMES := {"lobby": "Salão", "main": "Poker", "domino": "Dominó", "blackjack": "Blackjack", "roulette": "Roleta", "cartada": "Cartada Maluca",
	"sinuca": "Sinuca", "pavio": "Pavio Curto", "donos": "Donos da Praça", "arena": "Mata-mata", "menu": "", "russa": "Roleta-russa"}
const DICAS := ["Segure o botão do meio para apontar para alguém.", "Os bichos entendem quando você chama pelo nome.", "V troca entre primeira e terceira pessoa.",
	"As fichas são de mentira. A vergonha é de verdade.", "Quem dorme na mesa acorda sem ficha.", "Se a roleta não gira para você, gire você para a roleta.",
	"O volume de cada amigo fica em Configurações, Áudio.", "Só dá para segurar um instrumento por vez.",
	"M abre a lista de lugares da casa.", "Diga “me segue” para um bicho e ele vai atrás de você.", "F9 tira uma foto em qualquer tela.",
	"O quintal fica no fim do corredor das salas. Leve uma bola.", "Cansou de jogar? O botão do olho deixa um bicho no seu lugar."]
var indo := ""
var fundo: ColorRect
var titulo: Label
var dica: Label
var bola: Control
var _t := 0.0


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	fundo = ColorRect.new()
	fundo.color = Color(0.075, 0.03, 0.045)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(fundo)
	var caixa := VBoxContainer.new()
	caixa.set_anchors_preset(Control.PRESET_CENTER)
	caixa.grow_horizontal = Control.GROW_DIRECTION_BOTH
	caixa.grow_vertical = Control.GROW_DIRECTION_BOTH
	caixa.add_theme_constant_override("separation", 22)
	fundo.add_child(caixa)
	bola = Control.new()   # ficha girando
	bola.custom_minimum_size = Vector2(84, 84)
	bola.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bola.draw.connect(_ficha)
	caixa.add_child(bola)
	titulo = Label.new()
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 34)
	titulo.add_theme_color_override("font_color", Color(1, 0.86, 0.5))
	caixa.add_child(titulo)
	dica = Label.new()
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dica.add_theme_font_size_override("font_size", 18)
	dica.modulate = Color(1, 1, 1, 0.6)
	caixa.add_child(dica)
	fundo.visible = false


func _ficha() -> void:
	var c := Vector2(42, 42)
	bola.draw_circle(c, 40, Color(0.75, 0.1, 0.16), true, -1, true)
	for k in 8:
		var a := _t * 2.2 + TAU * k / 8.0
		bola.draw_arc(c, 35, a, a + 0.34, 6, Color(1, 0.95, 0.85), 9.0, true)
	bola.draw_arc(c, 25, 0, TAU, 40, Color(1, 0.8, 0.35), 2.0, true)
	bola.draw_circle(c, 9, Color(1, 0.8, 0.35), true, -1, true)


func _process(delta: float) -> void:
	if fundo.visible:
		_t += delta
		bola.queue_redraw()


func vai(cena: String) -> void:
	if indo != "":   # já estava indo: só muda o destino
		indo = cena
		return
	indo = cena
	titulo.text = str(NOMES.get(cena.get_file().get_basename(), ""))
	dica.text = DICAS.pick_random()
	fundo.visible = true
	fundo.modulate.a = 0.0
	var ver := DisplayServer.get_name() != "headless"
	if ver:
		var tw := create_tween()
		tw.tween_property(fundo, "modulate:a", 1.0, 0.13)
		await tw.finished
	var ps: PackedScene = null
	var alvo := ""
	while alvo != indo:
		alvo = indo
		ps = await carrega(alvo)
	if ps == null:
		get_tree().change_scene_to_file(alvo)
	else:
		get_tree().change_scene_to_packed(ps)
	indo = ""
	await get_tree().scene_changed
	if ver:   # espera a cena nova se assentar (montar bonecos, preparar as luzes)
		var lisos := 0
		var t0 := Time.get_ticks_msec()
		var antes := t0
		while lisos < 5 and Time.get_ticks_msec() - t0 < 2500 and indo == "":
			await get_tree().process_frame
			var agora := Time.get_ticks_msec()
			lisos = lisos + 1 if agora - antes < 45 else 0
			antes = agora
		if indo != "":
			return
		var tw := create_tween()
		tw.tween_property(fundo, "modulate:a", 0.0, 0.25)
		await tw.finished
	if indo == "":
		fundo.visible = false


## Cenas já lidas ficam guardadas: a segunda entrada é na hora.
var _prontas := {}


func carrega(c: String) -> PackedScene:
	if _prontas.has(c):
		return _prontas[c]
	if ResourceLoader.load_threaded_request(c) != OK and ResourceLoader.load_threaded_get_status(c) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		return null
	while ResourceLoader.load_threaded_get_status(c) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	if ResourceLoader.load_threaded_get_status(c) != ResourceLoader.THREAD_LOAD_LOADED:
		return _prontas.get(c)   # (outra chamada pegou primeiro)
	_prontas[c] = ResourceLoader.load_threaded_get(c) as PackedScene
	return _prontas[c]


## No salão, vai lendo os outros jogos com calma, um de cada vez.
func adianta(cenas: Array) -> void:
	for c in cenas:
		if indo != "" or not is_inside_tree():
			return
		await carrega(str(c))
		await get_tree().create_timer(0.4).timeout
