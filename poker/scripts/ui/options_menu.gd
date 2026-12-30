## Configurações: abas na esquerda, ajustes na direita. Usado no menu inicial e dentro dos jogos.
## Esc, o X ou clicar fora fecham (quem trata a tecla é este painel, antes de qualquer jogo).
extends PanelContainer

signal closed

const Customize := preload("res://scripts/ui/customize.gd")
const T := preload("res://scripts/ui/ui_theme.gd")
const ABAS := [["Áudio", "speaker-high"], ["Jogadores", "users-three"], ["Microfone", "microphone"], ["Tela", "monitor"],
	["Mesa", "cards"], ["Bichos", "smiley"], ["Controles", "game-controller"], ["Teclas", "keyboard"], ["Mira", "target"]]
const Papo := preload("res://scripts/conversa.gd")
const Mira := preload("res://scripts/mira_desenho.gd")
const Teclas := preload("res://scripts/teclas.gd")
const GRUPOS := [["salao", "No salão"], ["mesa", "Nas mesas"]]
const FIXAS := [["Mouse", "olhar"], ["Botão do meio", "apontar para um bicho, amigo ou lugar"], ["1 a 9", "mãos, armas, celular, instrumentos"], ["Setas ou botão direito", "olhar em volta nas mesas"],
	["Botão do olho", "só assistir: um bicho joga por você"], ["F9", "foto da tela em qualquer lugar"], ["F11", "tela cheia"], ["Esc", "estas configurações"]]

var mic_meter: ProgressBar
var mic_hint: Label
var ouvi_label: Label
var _conteudo: VBoxContainer
var _titulo: Label
var _botoes: Array[Button] = []
var _rolagem: ScrollContainer
var aba := 0
var editando := false          # com o Personalizar aberto por cima


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color(0.02, 0.015, 0.02, 0.66)
	add_theme_stylebox_override("panel", fundo)
	gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			fecha())
	var centro := CenterContainer.new()
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centro)
	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(940, 600)
	painel.add_theme_stylebox_override("panel", _caixa(Color(0.085, 0.075, 0.095), 18, 0, 0))
	centro.add_child(painel)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 0)
	painel.add_child(linha)

	var lado := PanelContainer.new()
	var ls := _caixa(Color(0.055, 0.047, 0.062), 18, 14, 18)
	ls.corner_radius_top_right = 0
	ls.corner_radius_bottom_right = 0
	lado.add_theme_stylebox_override("panel", ls)
	lado.custom_minimum_size = Vector2(220, 0)
	linha.add_child(lado)
	var menu := VBoxContainer.new()
	menu.add_theme_constant_override("separation", 4)
	lado.add_child(menu)
	var cab := Label.new()
	cab.text = "Configurações"
	cab.add_theme_font_override("font", T.title_font())
	cab.add_theme_font_size_override("font_size", 25)
	cab.add_theme_color_override("font_color", T.GOLD)
	menu.add_child(cab)
	var esp := Control.new()
	esp.custom_minimum_size = Vector2(0, 8)
	menu.add_child(esp)
	for i in ABAS.size():
		var b := Button.new()
		b.text = ABAS[i][0]
		b.icon = T.icone(ABAS[i][1])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_constant_override("icon_max_width", 22)
		b.add_theme_constant_override("h_separation", 12)
		b.add_theme_font_size_override("font_size", 18)
		b.custom_minimum_size = Vector2(0, 44)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(abre.bind(i))
		b.visible = i != 1   # os jogadores ficam dentro de Áudio
		menu.add_child(b)
		_botoes.append(b)

	var dir := MarginContainer.new()
	for m in ["left", "right", "top", "bottom"]:
		dir.add_theme_constant_override("margin_" + m, 22)
	dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(dir)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	dir.add_child(col)
	var topo := HBoxContainer.new()
	col.add_child(topo)
	_titulo = Label.new()
	_titulo.add_theme_font_override("font", T.title_font())
	_titulo.add_theme_font_size_override("font_size", 27)
	_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(_titulo)
	topo.add_child(T.botao_icone("x", "Fechar (Esc)", fecha, 40))
	_rolagem = ScrollContainer.new()
	_rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_rolagem)
	var folga := MarginContainer.new()   # espaço para a barra de rolagem
	folga.add_theme_constant_override("margin_right", 14)
	folga.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rolagem.add_child(folga)
	_conteudo = VBoxContainer.new()
	_conteudo.add_theme_constant_override("separation", 7)
	folga.add_child(_conteudo)
	visibility_changed.connect(func():
		if visible:
			abre(aba)   # a lista de jogadores e os aparelhos mudam com o tempo
		else:
			Settings.voice_loopback = false)
	abre(0)


## Botão das mesas que abre direto o volume da voz de cada amigo (só aparece jogando em rede).
static func vozes(cena: Node) -> Button:
	var b := T.botao_icone("speaker-high", "Volume da voz de cada amigo", func():
		var o: Control = cena.options
		if o.visible and o.aba == 1:
			o.fecha()
		else:
			o.visible = true
			o.abre(1))
	var olha := func(): b.visible = Net.is_host() or Net.is_client()
	var t := Timer.new()
	t.wait_time = 1.0
	t.autostart = true
	t.timeout.connect(olha)
	b.add_child(t)
	olha.call()
	return b


func fecha() -> void:
	if visible and not editando:
		visible = false
		closed.emit()


func _input(e: InputEvent) -> void:
	if editando:
		return
	if is_visible_in_tree() and _pega_tecla(e):
		get_viewport().set_input_as_handled()
		return
	if is_visible_in_tree() and e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		fecha()


func _process(_delta: float) -> void:
	if not visible:
		return
	if ouvi_label != null:
		var o: Node = Settings.ouvido
		ouvi_label.text = "Não deu para ligar neste computador." if o.estado == "falhou" else ("Entendi: “%s”" % o.ultimo if o.ultimo != "" else "Fale \"boa noite\" ou o nome de um bicho.")
	if mic_meter != null:
		mic_meter.value = clampf(Settings.mic_peak * 4.0, 0.0, 1.0)
		mic_hint.text = "mandando voz" if Settings.talking else ("fale algo: a barra tem que mexer" if Settings.mic_peak < 0.01 else "baixo: aumente o ganho")


func abre(i: int) -> void:
	aba = i
	_espera = []
	_titulo.text = ABAS[0 if i == 1 else i][0]
	mic_meter = null
	mic_hint = null
	ouvi_label = null
	for k in _botoes.size():
		var sim := k == (0 if i == 1 else i)
		for st in ["normal", "hover", "pressed"]:
			_botoes[k].add_theme_stylebox_override(st, _caixa(Color(0.85, 0.22, 0.2) if sim else Color(1, 1, 1, 0.07 if st == "hover" else 0.0), 10, 12, 6))
		_botoes[k].add_theme_color_override("font_color", Color.WHITE if sim else Color(0.78, 0.75, 0.72))
		_botoes[k].add_theme_color_override("icon_normal_color", Color.WHITE if sim else Color(0.78, 0.75, 0.72))
	for c in _conteudo.get_children():
		_conteudo.remove_child(c)
		c.queue_free()
	_rolagem.scroll_vertical = 0
	if i < 2:
		_partes(["Geral", "Jogadores"], i, abre)
	[_som, _jogadores, _microfone, _tela, _mesa, _bichos, _controles, _teclas, _mira][i].call()


## Duas ou mais páginas dentro da mesma aba.
func _partes(nomes: Array, atual: int, vai: Callable) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	_conteudo.add_child(h)
	for k in nomes.size():
		var b := Button.new()
		b.text = nomes[k]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(150, 40)
		for st in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, _caixa(T.BLUE if k == atual else Color(1, 1, 1, 0.16 if st == "hover" else 0.07), 10, 16, 6))
		b.pressed.connect(func(): vai.call(k))
		h.add_child(b)


# ---------------------------------------------------------------- abas

func _som() -> void:
	_barra("Volume geral", "", Settings.master_volume, func(v): Settings.master_volume = v)
	_barra("Música", "", Settings.music_volume, func(v): Settings.music_volume = v)
	var toc := preload("res://scripts/musica.gd").pega()
	var r := _linha("Tocando agora", "")
	var nome := Label.new()
	nome.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	nome.add_theme_font_size_override("font_size", 14)
	nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nome.custom_minimum_size.x = 190
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	nome.text = toc.titulo
	Net.hook(nome, toc.trocou, func(t: String): nome.text = t)
	r.add_child(nome)
	r.add_child(T.botao_icone("skip-back", "Anterior", func(): toc.proxima(-1), 34))
	var tocar := T.botao_icone("play" if toc.pausada else "pause", "Pausar ou continuar", func(): toc.pausa(), 34)
	tocar.pressed.connect(func(): tocar.icon = T.icone("play" if toc.pausada else "pause"))
	Net.hook(tocar, toc.trocou, func(_t: String): tocar.icon = T.icone("play" if toc.pausada else "pause"))
	r.add_child(tocar)
	r.add_child(T.botao_icone("skip-forward", "Próxima", func(): toc.proxima(), 34))
	_barra("Efeitos", "cartas, fichas, tiros, portas", Settings.sfx_volume, func(v): Settings.sfx_volume = v)
	_barra("Voz dos bichos", "falas dos bichos no salão, nas mesas e no telefone", Settings.bichos_volume, func(v): Settings.bichos_volume = v)
	_barra("Vozes", "todos os amigos de uma vez", Settings.voice_volume, func(v): Settings.voice_volume = v)
	_escolha("Jukebox toca", "sem músicas na pasta, toca as do jogo", Settings.JUKEBOX_FONTES, Settings.jukebox_fonte, func(i): Settings.jukebox_fonte = i)
	_aparelho("Saída de som", "", AudioServer.get_output_device_list(), Settings.output_device, func(d): Settings.output_device = d)


## Quem está com você agora, em qualquer tela.
func _amigos() -> Array:
	var c := get_tree().current_scene
	var nomes := []
	if c == null:
		return nomes
	if c.get("remotes") is Dictionary:
		for r in c.remotes.values():
			nomes.append(str(r.get("name", "")))
	elif c.get("kinds") is Array:
		for s in c.kinds.size():
			if s == c.get("my_seat") or not str(c.kinds[s]) in ["peer", "you"]:
				continue
			if c.get("names") is Array:
				nomes.append(str(c.names[s]))
			elif c.get("state") is Dictionary and c.state.has("players") and s < c.state.players.size():
				nomes.append(str(c.state.players[s].name))
	return nomes.filter(func(n): return n != "")


func _jogadores() -> void:
	var aqui := _amigos()
	_nota("O volume da voz de cada amigo, só para você. O jogo lembra pelo nome.")
	var todos := aqui.duplicate()
	for n in Settings.player_volumes.keys() + Settings.player_muted.keys():
		if not str(n) in todos:
			todos.append(str(n))
	for n: String in todos:
		var r := _linha(n, "aqui agora" if n in aqui else "de outras partidas")
		var s := _deslizante(r, float(Settings.player_volumes.get(n, 1.0)) * 100.0, 200.0, func(v):
			Settings.player_volumes[n] = v / 100.0
			Settings.save_settings())
		s.modulate.a = 0.35 if Settings.player_muted.get(n, false) else 1.0
		var b := T.botao_icone("speaker-high", "Silenciar ou ouvir de novo", func(): pass, 36)
		b.modulate = Color(1, 0.35, 0.3) if Settings.player_muted.get(n, false) else Color.WHITE
		b.pressed.connect(func():
			var mudo: bool = not Settings.player_muted.get(n, false)
			Settings.player_muted[n] = mudo
			b.modulate = Color(1, 0.35, 0.3) if mudo else Color.WHITE
			s.modulate.a = 0.35 if mudo else 1.0
			Settings.save_settings())
		r.add_child(b)
	if todos.is_empty():
		_nota("Nenhum amigo ainda. Quando alguém entrar na sua sala, aparece aqui.")


func _microfone() -> void:
	_liga("Chat de voz", "falar com quem está perto", Settings.voice_chat, func(on):
		Settings.voice_chat = on
		Settings._set_mic_on(on or Settings.mic_mouth))
	_escolha("Jeito de falar", "a tecla é a Z; dá para trocar em Teclas", Settings.MODOS_MIC, Settings.modo_mic, func(i):
		Settings.modo_mic = i
		Settings.mudo = false)
	_barra("Corte de barulho", "o microfone só abre com som mais alto que isto", Settings.corte_mic, func(v): Settings.corte_mic = v)
	_liga("Eco na voz", "a voz ecoa conforme a sala", Settings.eco_voz, func(on): Settings.eco_voz = on)
	_aparelho("Microfone", "", AudioServer.get_input_device_list(), Settings.input_device, func(d): Settings.input_device = d)
	_barra("Ganho", "aumente se os amigos te ouvem baixo", Settings.mic_gain / 3.0, func(v): Settings.mic_gain = v * 3.0, 3.0)
	var r := _linha("Teste", "")
	mic_meter = ProgressBar.new()
	mic_meter.max_value = 1.0
	mic_meter.show_percentage = false
	mic_meter.custom_minimum_size = Vector2(170, 14)
	mic_meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mic_meter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mic_meter.add_theme_stylebox_override("background", _caixa(Color(0, 0, 0, 0.5), 7, 0, 0))
	mic_meter.add_theme_stylebox_override("fill", _caixa(Color(0.3, 0.85, 0.4), 7, 0, 0))
	r.add_child(mic_meter)
	mic_hint = _miudo("")
	mic_hint.custom_minimum_size = Vector2(210, 0)
	r.add_child(mic_hint)
	_liga("Ouvir minha própria voz", "para testar; desliga sozinho ao fechar", Settings.voice_loopback, func(on): Settings.voice_loopback = on)
	_liga("Boca mexe com o microfone", "", Settings.mic_mouth, func(on):
		Settings.mic_mouth = on
		Settings._set_mic_on(on or Settings.voice_chat))
	if Settings.ouvido.tem():
		_liga("Bichos respondem à sua voz", "a fala é entendida no seu computador, nada vai para a internet", Settings.bichos_ouvem, func(on):
			Settings.bichos_ouvem = on
			if not on:
				Settings.ouvido.desliga())
		_liga("Guardar as conversas com os bichos", "o texto de tudo o que você fala no jogo, num arquivo deste PC; hospedando, também o dos amigos que deixarem", Settings.anota_papo, func(on): Settings.anota_papo = on)
		_liga("Mandar minhas falas para quem hospeda", "o texto de tudo o que você fala no jogo vai para o caderno de quem criou a sala; o som não vai", Settings.manda_papo, func(on): Settings.manda_papo = on)
		var cad := _linha("Caderno de conversas", "o que você disse, o que o bicho respondeu e onde faltou resposta")
		var abre := T.botao("Abrir", "", Color(0.36, 0.34, 0.39), 15)
		abre.pressed.connect(func(): if FileAccess.file_exists(Papo.caderno()): OS.shell_open(Papo.caderno()))
		cad.add_child(abre)
		var apaga := T.botao("Apagar", "", Color(0.5, 0.2, 0.2), 15)
		apaga.pressed.connect(func():   # pede de novo antes de apagar
			if not apaga.has_meta("certeza"):
				apaga.set_meta("certeza", true)
				apaga.text = "Apagar mesmo?"
				return
			for q in [Papo.caderno(), "user://conversas.jsonl"]:
				if FileAccess.file_exists(q):
					DirAccess.remove_absolute(q)
			apaga.remove_meta("certeza")
			apaga.text = "Apagar")
		cad.add_child(apaga)
		ouvi_label = _nota("")


## A mira do centro da tela: prévia em cima, tudo muda na hora.
func _mira() -> void:
	Settings.mira = Mira.arruma(Settings.mira)
	var d: Dictionary = Settings.mira
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", _caixa(Color(0, 0, 0, 0.0), 10, 0, 0))
	pc.custom_minimum_size = Vector2(0, 130)
	_conteudo.add_child(pc)
	var tela := Control.new()
	tela.clip_contents = true
	pc.add_child(tela)
	var t0 := Time.get_ticks_msec()
	tela.draw.connect(func():   # metade clara, metade escura: dá para ver se a cor some
		var s := tela.size
		tela.draw_rect(Rect2(0, 0, s.x / 3.0, s.y), Color(0.78, 0.66, 0.46))
		tela.draw_rect(Rect2(s.x / 3.0, 0, s.x / 3.0, s.y), Color(0.42, 0.5, 0.56))
		tela.draw_rect(Rect2(s.x * 2.0 / 3.0, 0, s.x / 3.0, s.y), Color(0.12, 0.11, 0.15))
		var abre := 3.0 + 9.0 * maxf(0.0, sin((Time.get_ticks_msec() - t0) * 0.0025))
		for k in 3:
			Mira.desenha(tela, Vector2(s.x * (k * 2 + 1) / 6.0, s.y / 2.0).floor(), Settings.mira, abre))
	var anda := Timer.new()
	anda.wait_time = 0.033
	anda.autostart = true
	anda.timeout.connect(tela.queue_redraw)
	tela.add_child(anda)
	var r := _linha("Miras prontas", "comece por uma e ajuste embaixo")
	for nome: String in Mira.PRONTAS:
		var b := T.botao(nome, "", Color(0.36, 0.34, 0.39), 15)
		b.pressed.connect(func():
			var novo: Dictionary = Mira.PADRAO.duplicate()
			novo.merge(Mira.PRONTAS[nome], true)
			Settings.mira = Mira.arruma(novo)
			Settings.apply()
			abre.call_deferred(8))
		r.add_child(b)
	_escolha("Formato", "", Mira.FORMAS, d.forma, func(i): Settings.mira.forma = i)
	var rc := _linha("Cor", "")
	for nome: String in Mira.CORES:
		var b := Button.new()
		b.custom_minimum_size = Vector2(34, 34)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = nome
		for st in ["normal", "hover", "pressed"]:
			var cx := _caixa(Mira.CORES[nome], 17, 0, 0)
			cx.set_border_width_all(4 if nome == d.cor else (2 if st == "hover" else 1))
			cx.border_color = T.GOLD if nome == d.cor else Color(1, 1, 1, 0.5)
			b.add_theme_stylebox_override(st, cx)
		b.pressed.connect(func():
			Settings.mira.cor = nome
			Settings.apply()
			var onde := _rolagem.scroll_vertical
			abre(8)
			_rolagem.set_deferred("scroll_vertical", onde))
		rc.add_child(b)
	_medida("Tamanho", "", "tam", 2.0, 30.0)
	_medida("Grossura", "", "grossura", 1.0, 8.0)
	_medida("Espaço no meio", "", "espaco", 0.0, 20.0)
	_barra("Opacidade", "", d.opaca, func(v): Settings.mira.opaca = maxf(0.2, v))
	_liga("Ponto no meio", "", d.ponto, func(on): Settings.mira.ponto = on)
	_liga("Contorno escuro", "ajuda a enxergar em fundo claro", d.contorno, func(on): Settings.mira.contorno = on)
	_liga("Abre quando o tiro espalha", "desligada, a mira fica sempre do mesmo tamanho", d.mexe, func(on): Settings.mira.mexe = on)
	_liga("Mostrar com o botão direito", "normalmente, mirando, vale a mira da própria arma", d.mirando, func(on): Settings.mira.mirando = on)


func _medida(texto: String, detalhe: String, chave: String, de: float, ate: float) -> void:
	var r := _linha(texto, detalhe)
	var s := HSlider.new()
	s.min_value = de
	s.max_value = ate
	s.step = 0.5
	s.value = Settings.mira[chave]
	s.custom_minimum_size = Vector2(240, 24)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.focus_mode = Control.FOCUS_NONE
	var n := Label.new()
	n.custom_minimum_size = Vector2(54, 0)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	n.text = str(s.value)
	s.value_changed.connect(func(v):
		n.text = str(v)
		Settings.mira[chave] = v
		Settings.apply())
	r.add_child(s)
	r.add_child(n)


func _tela() -> void:
	_escolha("Idioma", "os bichos continuam falando português; a legenda aparece na sua língua", ["Português", "English"], 1 if Settings.idioma == "en" else 0,
		func(i): Settings.muda_idioma("en" if i == 1 else "pt"))
	_escolha("Modo", "F11 também alterna", ["Janela", "Tela cheia", "Exclusiva"], Settings.window_mode, func(i): Settings.window_mode = i)
	var res: Array = []
	for r in Settings.RESOLUTIONS:
		res.append("%d × %d" % [r.x, r.y])
	_escolha("Tamanho da janela", "só no modo janela", res, Settings.resolution, func(i): Settings.resolution = i)
	_escolha("Qualidade", "baixe se o jogo travar", ["Baixa", "Média", "Alta"], Settings.quality, func(i): Settings.quality = i)
	_escolha("Filtro de imagem", "o jeito da imagem do jogo; os menus não mudam", Settings.FILTROS, Settings.filtro_imagem, func(i): Settings.filtro_imagem = i)
	_escolha("Pontilhado", "dithering: imagem com pontinhos, como nos jogos antigos", ["Desligado", "Leve", "Forte"], Settings.pontilhado, func(i): Settings.pontilhado = i)
	_escolha("Limite de quadros", "menos quadros esquenta menos o PC", Settings.LIMITES_FPS, Settings.limite_fps, func(i): Settings.limite_fps = i)
	_escolha("Nomes e falas", "no chat: a fala vai para o canto e o nome aparece embaixo, para quem você olha", ["Em cima da cabeça", "No chat"], int(Settings.fala_no_chat), func(i): Settings.onde_fala(i == 1))
	_liga("Mostrar nomes", "tecla N liga e desliga na hora", Settings.mostra_nomes, Settings.nomes)
	_liga("Filtro escuro no Pavio Curto", "imagem de fita velha, só nessa mesa", Settings.filtro_pavio, func(on): Settings.filtro_pavio = on)
	_liga("Mostrar quadros por segundo", "", Settings.mostra_fps, func(on): Settings.mostra_fps = on)
	var r := _linha("Pasta das fotos e vídeos", Settings.fotos.pasta())
	var escolher := T.botao("Escolher", "house", T.BLUE, 15)
	escolher.pressed.connect(func(): Settings.fotos.escolhe_pasta(func(): abre(3)))
	r.add_child(escolher)
	var abrir := T.botao("Abrir", "eye", Color(0.36, 0.34, 0.39), 15)
	abrir.pressed.connect(func(): Settings.fotos.abre_pasta())
	r.add_child(abrir)
	_nota("F9 tira uma foto em qualquer tela. No salão, o celular tem câmera com zoom, selfie e galeria.")
	_nota("Placa de vídeo em uso: %s" % RenderingServer.get_video_adapter_name())


func _mesa() -> void:
	_escolha("Baralho", "", Settings.CARD_SKINS, Settings.card_skin, func(i): Settings.card_skin = i)
	_escolha("Verso das cartas", "", Settings.BACK_COLORS, Settings.back_color, func(i): Settings.back_color = i)
	var panos: Array = []
	for i in Settings.FELT_NAMES.size():
		panos.append(Settings.FELT_NAMES[i] if Settings.felt_unlocked(i) else "%s (vença %d torneio%s)" % [Settings.FELT_NAMES[i], i, "s" if i > 1 else ""])
	_escolha("Cor do pano", "", panos, Settings.felt_color, func(i):
		if Settings.felt_unlocked(i):
			Settings.felt_color = i)
	_escolha("Guias da sinuca", "vale para a mesa toda; online, manda o dono da mesa", Settings.GUIAS_SINUCA, Settings.sinuca_guias, func(i): Settings.sinuca_guias = i)


func _bichos() -> void:
	var cena := get_tree().current_scene
	if cena != null and cena.has_method("tira_bichos") and not Net.is_client():
		_liga("Bichos andando pelo mundo", "só quem criou o mundo muda, e vale para todos; o mundo recarrega. A Maçã e o DJ ficam", not Net.sem_bichos, func(on): cena.tira_bichos(not on))
	var r := _linha("Seu boneco", "personagem, roupas, chapéu e rosto")
	var b := T.botao("Personalizar", "t-shirt", T.GREEN, 17)
	b.pressed.connect(func():
		var ed := Customize.new()
		editando = true   # continua "visible": o salão e as mesas sabem que tem menu aberto e não prendem o mouse
		modulate.a = 0.0
		ed.closed.connect(func():
			editando = false
			modulate.a = 1.0)
		get_parent().add_child(ed))
	r.add_child(b)
	_escolha("Quanto eles conversam", "", Settings.TALK_LEVELS, Settings.talk_level, func(i): Settings.talk_level = i)
	_escolha("Voz", "", Settings.VOICE_MODES, Settings.bot_voice, func(i): Settings.bot_voice = i)
	_liga("Podem falar palavrão", "", Settings.palavroes, func(on): Settings.palavroes = on)
	_escolha("Modelos", "", ["Novos", "Clássicos"], 1 if Settings.bonecos_classicos else 0, func(i):
		Settings.bonecos_classicos = i == 1
		Settings.look_changed.emit())


func _controles() -> void:
	_barra("Sensibilidade do mouse", "", Settings.mouse_sensitivity, func(v): Settings.mouse_sensitivity = v)
	_liga("Inverter para cima e para baixo", "", Settings.invert_y, func(on): Settings.invert_y = on)


func _teclas() -> void:
	_espera = []
	_nota("Clique numa tecla e aperte a nova. Se ela já for de outra ação, as duas trocam. Esc cancela.")
	for g in GRUPOS:
		_titulo_grupo(g[1])
		var grade := _grade_teclas()
		for a in Teclas.ACOES[g[0]]:
			var b := Button.new()
			b.text = Teclas.nome(a[0], g[0])
			b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_ALWAYS if a[0] == KEY_SPACE else Node.AUTO_TRANSLATE_MODE_DISABLED
			b.custom_minimum_size = Vector2(120, 32)
			b.focus_mode = Control.FOCUS_NONE
			b.add_theme_font_size_override("font_size", 16)
			var mudou: bool = Teclas.atual(a[0], g[0]) != a[0]
			b.add_theme_stylebox_override("normal", _caixa(Color(0.85, 0.6, 0.15, 0.35) if mudou else Color(1, 1, 1, 0.1), 7, 10, 3))
			b.add_theme_stylebox_override("hover", _caixa(Color(1, 1, 1, 0.22), 7, 10, 3))
			b.pressed.connect(func():
				if not _espera.is_empty() and is_instance_valid(_espera[2]):
					_espera[2].text = Teclas.nome(_espera[0], _espera[1])
				_espera = [a[0], g[0], b]
				b.text = "Aperte...")
			grade.add_child(b)
			_texto_tecla(grade, a[1])
	_titulo_grupo("Sempre iguais")
	var fixas := _grade_teclas()
	for t in FIXAS:
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", _caixa(Color(1, 1, 1, 0.05), 7, 10, 3))
		var k := Label.new()
		k.text = t[0]
		k.add_theme_font_size_override("font_size", 16)
		pc.add_child(k)
		pc.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		fixas.add_child(pc)
		_texto_tecla(fixas, t[1])
	var volta := T.botao("Voltar às teclas de fábrica", "arrow-u-up-left", Color(0.2, 0.19, 0.23), 15)
	volta.pressed.connect(func():
		Teclas.padrao()
		Settings.save_settings()
		abre(aba))
	_conteudo.add_child(volta)


func _titulo_grupo(t: String) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_color_override("font_color", T.GOLD)
	_conteudo.add_child(l)


func _grade_teclas() -> GridContainer:
	var grade := GridContainer.new()
	grade.columns = 2
	grade.add_theme_constant_override("h_separation", 18)
	grade.add_theme_constant_override("v_separation", 6)
	_conteudo.add_child(grade)
	return grade


func _texto_tecla(grade: GridContainer, t: String) -> void:
	var d := Label.new()
	d.text = t
	d.add_theme_font_size_override("font_size", 16)
	d.add_theme_color_override("font_color", Color(0.82, 0.79, 0.75))
	grade.add_child(d)


## Esperando a tecla nova: a próxima que apertarem vale (Esc desiste).
func _pega_tecla(e: InputEvent) -> bool:
	if _espera.is_empty() or not (e is InputEventKey and e.pressed and not e.echo):
		return false
	var k := int(e.keycode)
	if k != KEY_ESCAPE:
		if (k >= KEY_1 and k <= KEY_9) or k in [KEY_F9, KEY_F11, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_ENTER, KEY_META, 0]:
			Net.toast("Essa tecla já tem dono fixo. Escolha outra.", 2.5)
			return true
		Teclas.muda(_espera[0], k, _espera[1])
		Settings.save_settings()
	var y := _rolagem.scroll_vertical
	abre(aba)
	_rolagem.set_deferred("scroll_vertical", y)
	return true


var _espera: Array = []   # [tecla de fábrica, grupo, botão]


# ---------------------------------------------------------------- peças

func _caixa(cor: Color, raio: int, mx: int, my: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.set_corner_radius_all(raio)
	s.content_margin_left = mx
	s.content_margin_right = mx
	s.content_margin_top = my
	s.content_margin_bottom = my
	return s


func _miudo(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", T.MUTED)
	return l


func _nota(t: String) -> Label:
	var l := _miudo(t)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_conteudo.add_child(l)
	return l


func _linha(texto: String, detalhe: String) -> HBoxContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", _caixa(Color(1, 1, 1, 0.045), 10, 16, 9))
	pc.custom_minimum_size = Vector2(0, 56)
	_conteudo.add_child(pc)
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 14)
	pc.add_child(r)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(v)
	var l := Label.new()
	l.text = texto
	l.clip_text = true
	v.add_child(l)
	if detalhe != "":
		var m := _miudo(detalhe)
		m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(m)
	return r


func _deslizante(r: HBoxContainer, valor: float, maximo: float, muda: Callable, mostra := 1.0) -> HSlider:
	var s := HSlider.new()
	s.max_value = maximo
	s.value = valor
	s.custom_minimum_size = Vector2(240, 24)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.focus_mode = Control.FOCUS_NONE
	var pct := Label.new()
	pct.custom_minimum_size = Vector2(54, 0)
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pct.text = "%d%%" % roundi(valor * mostra)
	s.value_changed.connect(func(v):
		pct.text = "%d%%" % roundi(v * mostra)
		muda.call(v))
	r.add_child(s)
	r.add_child(pct)
	return s


func _barra(texto: String, detalhe: String, valor: float, muda: Callable, mostra := 1.0) -> void:
	_deslizante(_linha(texto, detalhe), valor * 100.0, 100.0, func(v):
		muda.call(v / 100.0)
		Settings.apply(), mostra)


## Chavinha de ligar e desligar.
func _liga(texto: String, detalhe: String, ligado: bool, muda: Callable) -> void:
	var r := _linha(texto, detalhe)
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = ligado
	b.custom_minimum_size = Vector2(62, 32)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(st, _caixa(T.GREEN if st.contains("pressed") else Color(0.27, 0.25, 0.29), 16, 0, 0))
	var bola := Panel.new()
	bola.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bola.add_theme_stylebox_override("panel", _caixa(Color(0.97, 0.95, 0.92), 12, 0, 0))
	bola.size = Vector2(24, 24)
	bola.position = Vector2(34 if ligado else 4, 4)
	b.add_child(bola)
	b.toggled.connect(func(on):
		bola.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(bola, "position:x", 34.0 if on else 4.0, 0.16)
		muda.call(on)
		Settings.apply())
	r.add_child(b)


## Poucas opções curtas viram botões lado a lado; muitas, uma lista.
func _escolha(texto: String, detalhe: String, opcoes: Array, atual: int, muda: Callable) -> void:
	var r := _linha(texto, detalhe)
	var letras := 0
	for o in opcoes:
		letras += str(o).length()
	if opcoes.size() <= 4 and letras <= 36:
		var g := HBoxContainer.new()
		g.add_theme_constant_override("separation", 3)
		g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var grupo := ButtonGroup.new()
		for i in opcoes.size():
			var b := Button.new()
			b.text = str(opcoes[i])
			b.toggle_mode = true
			b.button_group = grupo
			b.button_pressed = i == atual
			b.focus_mode = Control.FOCUS_NONE
			b.add_theme_font_size_override("font_size", 16)
			for st in ["normal", "hover", "pressed", "hover_pressed"]:
				b.add_theme_stylebox_override(st, _caixa(T.BLUE if st.contains("pressed") else Color(1, 1, 1, 0.16 if st == "hover" else 0.08), 8, 13, 6))
			b.pressed.connect(func():
				muda.call(i)
				Settings.apply())
			g.add_child(b)
		r.add_child(g)
		return
	var ob := OptionButton.new()
	for o in opcoes:
		ob.add_item(str(o))
	ob.selected = atual
	ob.custom_minimum_size = Vector2(310, 0)
	ob.clip_text = true
	ob.item_selected.connect(func(i):
		muda.call(i)
		Settings.apply())
	r.add_child(ob)


func _aparelho(texto: String, detalhe: String, nomes: PackedStringArray, atual: String, muda: Callable) -> void:
	var lista: Array = []
	for n in nomes:
		lista.append("Padrão do Windows" if n == "Default" else n)
	var r := _linha(texto, detalhe)
	var ob := OptionButton.new()
	for o in lista:
		ob.add_item(o)
	ob.selected = maxi(0, nomes.find(atual))
	ob.custom_minimum_size = Vector2(330, 0)
	ob.clip_text = true
	ob.item_selected.connect(func(i):
		muda.call(nomes[i])
		Settings.apply())
	r.add_child(ob)
