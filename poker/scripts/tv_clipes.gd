## A televisão da sala de música passando clipes da filmadora para todo mundo ao mesmo tempo.
## O clipe entra como fita no videocassete do rack (a da mão, ou uma da caixa); no fim ela é cuspida e dá para pegar.
## Quem escolhe o clipe manda o arquivo aos amigos (correio.gd, devagar); quando todos têm, começa junto em todas as telas.
extends Node

const Clipe := preload("res://scripts/clipe.gd")
const Leve := preload("res://scripts/clipe_leve.gd")
const UITema := preload("res://scripts/ui/ui_theme.gd")
const TELA := Vector2(854, 480)
const Fita := preload("res://scripts/fita.gd")
const Sfx := preload("res://scripts/sfx.gd")
const BOCA := Vector3(-0.135, 0.632, 0.1625)   # portinha do videocassete, no rack

var lobby: Node3D
var casa: Node3D
var onde := Vector3.ZERO              # no meio da tela
var vp: SubViewport                   # a imagem que vai para a televisão
var quadro: Control
var som: AudioStreamPlayer3D
var chave := ""                       # sessão atual
var nome := ""
var fase := ""                        # "" / "entra" / "manda" / "recebe" / "espera" / "passa"
var progresso := 0.0
var arquivo := ""
var leitor: RefCounted
var painel: PanelContainer
var _lista: VBoxContainer
var _faltam := {}                     # quem ainda não tem (só quem escolheu o clipe conta)
var _parte := {}
var _limite := 0.0
var _vem_ms := 0
var _toca_ms := 0                     # quando o clipe começou (chegou atrasado: entra no meio)
var _tarefa := -1
var _pronta: Array = [null, -1]       # [Image, índice] que a tarefa leu
var _pedido := -1
var _tex: ImageTexture
var _fonte: Font
var maquina: Node3D                   # rack com o videocassete
var fita_fora := ""                   # vídeo da fita que está meio para fora, esperando alguém pegar
var _fita: Node3D
var _dentro := false
var _tampa: Node3D
var _visor: Label3D
var _rebob: AudioStreamPlayer3D
var _entra_ate := 0                   # a animação da fita entrando termina aqui (ms)
var _tw: Tween
var _antigos := {}                    # chaves que já passaram


func setup(l: Node3D, c: Node3D, tela: MeshInstance3D, em: Vector3, rack: Node3D) -> void:
	lobby = l
	_fonte = UITema.body_font()
	casa = c
	onde = em
	vp = SubViewport.new()
	vp.size = Vector2i(TELA)
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	quadro = Control.new()
	quadro.size = TELA
	quadro.draw.connect(_desenha)
	vp.add_child(quadro)
	(tela.material_override as ShaderMaterial).set_shader_parameter("clipe", vp.get_texture())
	som = AudioStreamPlayer3D.new()
	som.bus = "SFX"
	som.unit_size = 3.4
	som.max_distance = 26.0
	som.add_to_group("abafa")
	casa.salas["musica"].add_child(som)
	som.global_position = em
	maquina = rack
	_tampa = rack.find_child("Tampa", true, false)
	_visor = Label3D.new()
	_visor.font = _fonte
	_visor.font_size = 60
	_visor.pixel_size = 0.00042
	_visor.outline_size = 0
	_visor.modulate = Color(0.35, 1.0, 0.75)
	_visor.position = Vector3(0.075, 0.6335, 0.1625)
	_visor.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_visor.text = "--:--"
	rack.add_child(_visor)
	_rebob = AudioStreamPlayer3D.new()
	_rebob.bus = "SFX"
	_rebob.stream = Sfx.get_loop("rebobina")
	_rebob.volume_db = -20.0
	_rebob.max_distance = 14.0
	rack.add_child(_rebob)
	_rebob.position = BOCA
	Net.hook(self, Net.correio.chegou, _chegou)
	Net.hook(self, Net.correio.andou, func(k, q):
		if k == chave:
			progresso = q
			_da_para_comecar(k, q))
	Net.hook(self, Net.correio.enviado, _enviado)
	Net.hook(self, Net.correio.falhou, func(k):
		if k == chave:
			_apaga("O vídeo não chegou inteiro."))


func ocupada() -> bool:
	return fase != ""


# ---------------------------------------------------------------- videocassete

func dica() -> String:
	if lobby.item == "fita":
		return "[F] Colocar a fita"
	if fase != "":
		return "[F] Tirar a fita"
	return "[F] Pegar a fita" if fita_fora != "" else "[F] Caixa de fitas"


func dica_tv() -> String:
	if lobby.item == "controle":
		return ""
	return "[F] Colocar a fita" if lobby.item == "fita" else "[F] Televisão"


func usa(tv := false) -> void:
	if lobby.item == "fita":
		var a: String = lobby.fita.arquivo
		var de: Vector3 = lobby.fita.vista.global_position if lobby.fita.vista != null and not lobby.third else lobby.player.global_position + Vector3(0, 0.9, 0)
		lobby.fita.some()
		if FileAccess.file_exists(a):
			passa(a, de)
	elif tv:
		abre()
	elif fase != "":
		Net.lobby_event_send("tv", ["para", chave])
		_apaga()
	elif fita_fora != "":
		var a := fita_fora
		var x := _fita.global_transform
		_some_fita()
		Net.lobby_event_send("tv", ["tirou", "x"])
		lobby._play_at(Sfx.get_sound("clique"), x.origin, 0.0, -10.0)
		lobby.fita.da(a, x)
	else:
		abre()


## Tira a fita que está passando (para todos).
func para() -> void:
	Net.lobby_event_send("tv", ["para", chave])
	_apaga()


func _some_fita() -> void:
	fita_fora = ""
	_dentro = false
	if _tw != null:
		_tw.kill()
	_tampa.rotation.x = 0.0
	if _fita != null:
		_fita.queue_free()
		_fita = null


## A fita vai de "de" até a boca, é engolida e a portinha fecha.
func _engole(de: Vector3, a := "") -> void:
	_some_fita()
	_dentro = true
	_fita = Fita.modelo(a)
	maquina.add_child(_fita)
	_fita.global_position = de
	var deitada := Vector3(-PI / 2, 0, 0)
	_tw = create_tween()
	_tw.tween_property(_fita, "position", BOCA + Vector3(0, 0, 0.07), 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tw.parallel().tween_property(_fita, "rotation", deitada, 0.4)
	_tw.parallel().tween_property(_tampa, "rotation:x", 1.35, 0.16).set_delay(0.38)
	_tw.tween_callback(func(): lobby._play_at(Sfx.get_sound("fita_entra", 1.02), maquina.to_global(BOCA), 0.0, -9.0))
	_tw.tween_property(_fita, "position", BOCA + Vector3(0, 0, 0.022), 0.28)
	_tw.tween_interval(0.12)
	_tw.tween_property(_fita, "position", BOCA + Vector3(0, -0.004, -0.06), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.tween_property(_tampa, "rotation:x", 0.0, 0.12)
	_entra_ate = Time.get_ticks_msec() + 2100


func _cospe() -> void:
	_dentro = false
	if _tw != null:
		_tw.kill()
	lobby._play_at(Sfx.get_sound("fita_sai", 1.02), maquina.to_global(BOCA), 0.0, -10.0)
	_tw = create_tween()
	_tw.tween_interval(0.22)
	_tw.tween_property(_tampa, "rotation:x", 1.35, 0.1)
	_tw.parallel().tween_property(_fita, "position", BOCA + Vector3(0, 0, 0.012), 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- painel de escolha

func abre() -> void:
	if painel == null:
		painel = PanelContainer.new()
		painel.theme = UITema.build()
		painel.custom_minimum_size = Vector2(700, 0)
		lobby.mapa.get_parent().add_child(painel)
	for f in painel.get_children():
		f.queue_free()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	painel.add_child(v)
	_texto(v, "Televisão", 28, UITema.GOLD)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	v.add_child(g)
	for q in [["Desligar", "eye-slash", 0], ["Desenhos", "paint-brush", 5], ["Cinema mudo", "film-reel-fill", 6], ["Comerciais antigos", "megaphone", 7], ["Chiado", "record", 1], ["Tênis", "target", 4]]:
		var b := UITema.botao(q[0], q[1], UITema.BLUE if q[2] > 0 else UITema.RED, 17)
		b.custom_minimum_size = Vector2(218, 44)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func():
			fecha()
			if fase != "":
				Net.lobby_event_send("tv", ["para", chave])
				_apaga()
			casa.muda("tv", q[2]))
		g.add_child(b)
	_texto(v, "Caixa de fitas", 18, UITema.INK)
	var rolo := ScrollContainer.new()
	rolo.custom_minimum_size = Vector2(0, 250)
	rolo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(rolo)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolo.add_child(_lista)
	var l := clipes()
	if l.is_empty():
		_texto(_lista, "Nenhuma fita ainda. Pegue a filmadora e grave uma!", 16, UITema.MUTED)
	for a in l.slice(0, 40):
		var b := UITema.botao(_rotulo(a), "record", Color(0.3, 0.29, 0.34), 16)
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func():
			fecha()
			passa(a))
		_lista.add_child(b)
	if l.size() > 0 and Net.mode != Net.Mode.SOLO:
		_texto(v, "O vídeo vai aos poucos para os amigos e começa quando todos tiverem.", 14, UITema.MUTED)
	painel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	painel.grow_vertical = Control.GROW_DIRECTION_BOTH
	painel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	painel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func fecha() -> void:
	painel.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func aberto() -> bool:
	return painel != null and painel.visible


func _texto(pai: Control, t: String, tam: int, c: Color) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", c)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pai.add_child(l)


## Clipes meus e recebidos, do mais novo para o mais velho.
static func clipes() -> Array:
	var out: Array = []
	for p in ["Videos", "Recebidos"]:
		var dir: String = Settings.fotos.pasta_de(p)
		for a in DirAccess.get_files_at(dir):
			if a.begins_with("video_") and a.ends_with(".avi"):
				out.append(dir.path_join(a))
	out.sort_custom(func(a, b): return a.get_file() > b.get_file())
	return out


static func _rotulo(a: String) -> String:   # video_2026-12-27_14h03m22s → 27/12 14:03
	var n := a.get_file()
	var mb := FileAccess.get_size(a) / 1048576.0
	return "%s/%s  %s:%s    %.0f MB%s" % [n.substr(14, 2), n.substr(11, 2), n.substr(17, 2), n.substr(20, 2), mb, "    ←" if a.contains("/Recebidos/") else ""]


# ---------------------------------------------------------------- passar o clipe para todos

func passa(a: String, de := Vector3.INF) -> void:
	if fase != "":
		Net.lobby_event_send("tv", ["para", chave])
		_apaga()
	arquivo = a
	_engole(de if de != Vector3.INF else maquina.to_global(Vector3(-0.03, 0.3, 0.25)), a)   # (escolheu na lista: sai da caixa)
	_faltam = {}
	_parte = {}
	if Net.mode != Net.Mode.SOLO:
		for id in lobby.remotes:
			_faltam[id] = true
	if _faltam.is_empty():
		chave = "s%d" % randi()
		fase = "entra"
		_liga()
		return
	nome = ""
	fase = "aperta"   # faz a cópia leve antes de mandar
	chave = "a%d" % randi()
	progresso = 0.0
	_limite = 60.0
	_liga()
	var minha := chave
	Leve.faz(a, Net.correio._tmp().path_join(minha + ".part"), func(c: String) -> void:
		if is_inside_tree() and chave == minha:
			_manda_leve(c))


func _manda_leve(c: String) -> void:
	chave = Net.correio.manda(c, [], "video", [Settings.player_name]) if c != "" else ""
	Net.correio.joga_fora(c)
	if chave == "":
		_apaga("Não deu para mandar este vídeo.")
		return
	fase = "manda"
	progresso = 0.0
	_limite = 240.0
	_liga()
	Net.lobby_event_send("tv", ["vem", chave, Settings.player_name])


func evento(d: Array, de: int) -> void:
	if d.size() < 2 or not d[1] is String or str(d[1]).length() > 24:
		return
	match str(d[0]):
		"vem":   # um amigo escolheu um clipe: fica "carregando" até chegar
			_apaga()
			chave = d[1]
			nome = str(d[2]).left(24) if d.size() > 2 else ""
			fase = "recebe"
			progresso = 0.0
			_limite = 260.0
			_vem_ms = Time.get_ticks_msec()
			_engole(lobby.remotes[de].node.global_position + Vector3(0, 1.0, 0) if lobby.remotes.has(de) else maquina.to_global(Vector3(0, 0.3, 0.25)))
			_liga()
		"tirou":
			if fase == "":
				_some_fita()
		"tenho":
			if d[1] == chave and fase in ["manda", "espera"]:
				_faltam.erase(de)
		"toca":
			_antigos[d[1]] = Time.get_ticks_msec()
			if d[1] == chave:
				_toca_ms = Time.get_ticks_msec()
				if fase == "espera":
					_comeca()
		"para":
			if d[1] == chave:
				_apaga()


func _chegou(k: String, a: String, _autor: int, tipo: String, _dados: Array) -> void:
	if tipo != "video":
		return
	if k != chave:   # já tiraram a fita
		Net.correio.joga_fora(a)
		return
	_guarda_avi(a)
	if fase == "passa":   # já estava vendo pela metade
		return
	if fase == "espera":
		return
	arquivo = a
	fase = "espera"
	Net.lobby_event_send("tv", ["tenho", k])
	if _antigos.has(k):   # já começou sem mim: entra no ponto certo
		_toca_ms = _antigos[k]
		_comeca()


## Dá para começar a ver? Só se, no ritmo de agora, o resto chega antes de a cena precisar dele (com folga).
func _da_para_comecar(k: String, q: float) -> void:
	if fase != "recebe" or q < 0.12:
		return
	var foi := (Time.get_ticks_msec() - _vem_ms) / 1000.0
	var c: String = Net.correio.pela_metade(k)
	var l := Leve.Leitor.new()
	if c == "" or foi < 1.0 or not l.abre(c) or l.imagens.size() < l.fps * 2 or foi * (1.0 - q) / q * 1.4 > l.dura() * 0.9:
		return
	arquivo = c
	fase = "espera"
	Net.lobby_event_send("tv", ["tenho", k])
	if _antigos.has(k):
		_toca_ms = _antigos[k]
		_comeca()


## O que veio de um amigo fica também em "Recebidos", num AVI que o Windows abre.
func _guarda_avi(c: String) -> void:
	var d := Time.get_datetime_dict_from_system()
	var para: String = Settings.fotos.pasta_de("Recebidos").path_join("video_%04d-%02d-%02d_%02dh%02dm%02ds.avi" % [d.year, d.month, d.day, d.hour, d.minute, d.second])
	Leve.vira_avi(c, para, func(_ok: bool) -> void: Net.correio.joga_fora(c))


func _enviado(k: String, para: int, q: float) -> void:
	if k == chave and fase == "manda" and q >= 0.0:
		_parte[para] = q
		var s := 0.0
		for v in _parte.values():
			s += v
		progresso = s / maxi(1, _parte.size())


func _liga() -> void:
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	casa.clipe_na_tv(true)


func _comeca() -> void:
	leitor = Leve.Leitor.new() if arquivo.ends_with(".part") else Clipe.Leitor.new()
	if not leitor.abre(arquivo):
		_apaga("Não consegui abrir este vídeo.")
		return
	fase = "passa"
	_tex = null
	_pronta = [null, -1]
	_pedido = -1
	som.stream = leitor.som()
	var ja := (Time.get_ticks_msec() - _toca_ms) / 1000.0 if _toca_ms > 0 else 0.0
	if ja > leitor.dura():
		_apaga()
		return
	som.play(ja if ja > 0.3 else 0.0)
	_toca_ms = Time.get_ticks_msec() - int(ja * 1000.0)
	_liga()


func _apaga(motivo := "") -> void:
	if motivo != "":
		Net.toast(motivo, 4.0)
	if _tarefa != -1:
		WorkerThreadPool.wait_for_task_completion(_tarefa)
		_tarefa = -1
	if _dentro:
		_cospe()
		fita_fora = arquivo if fase in ["entra", "aperta", "manda", "espera", "passa"] and not arquivo.ends_with(".part") else ""
		if fita_fora == "":   # não tenho o vídeo: a fita volta para a caixa
			_tw.tween_interval(1.0)
			_tw.tween_callback(_some_fita)
	_rebob.stop()
	_visor.text = "--:--"
	som.stop()
	som.stream = null
	leitor = null
	fase = ""
	chave = ""
	_toca_ms = 0
	_faltam = {}
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	casa.clipe_na_tv(false)


func _exit_tree() -> void:
	if _tarefa != -1:
		WorkerThreadPool.wait_for_task_completion(_tarefa)


func _process(delta: float) -> void:
	if fase == "":
		return
	quadro.queue_redraw()
	var ja := Time.get_ticks_msec() >= _entra_ate
	var volta := ja and fase in ["aperta", "manda", "recebe", "espera"]
	if volta != _rebob.playing:
		_rebob.playing = volta
	var seg := (Time.get_ticks_msec() - _toca_ms) / 1000
	_visor.text = "PLAY %d:%02d" % [seg / 60, seg % 60] if fase == "passa" else ("LOAD" if not ja else "REW %d%%" % int(progresso * 100))
	if fase == "entra":
		if ja:
			_toca_ms = 0
			_comeca()
		return
	if fase in ["aperta", "manda", "recebe", "espera"]:
		_limite -= delta
		if fase == "manda":
			for id in _faltam.keys():   # saiu do salão: não espera por ele
				if not lobby.remotes.has(id):
					_faltam.erase(id)
			if ja and (_faltam.is_empty() or _limite <= 0.0):
				Net.lobby_event_send("tv", ["toca", chave])
				_toca_ms = 0
				_comeca()
		elif _limite <= 0.0:
			_apaga("O vídeo demorou demais para chegar.")
		return
	var t := (Time.get_ticks_msec() - _toca_ms) / 1000.0
	if som.playing:
		t = som.get_playback_position() + AudioServer.get_time_since_last_mix()
	if t >= leitor.dura():
		_apaga()
		return
	if _tarefa != -1 and WorkerThreadPool.is_task_completed(_tarefa):
		WorkerThreadPool.wait_for_task_completion(_tarefa)
		_tarefa = -1
		var img: Image = _pronta[0]
		if img != null:
			if _tex == null or _tex.get_size() != Vector2(img.get_size()):
				_tex = ImageTexture.create_from_image(img)
			else:
				_tex.update(img)
	if leitor is Leve.Leitor and leitor.imagens.size() < leitor.total:
		leitor.cresce()
	var i := clampi(int(t * leitor.fps), 0, leitor.imagens.size() - 1)
	if _tarefa == -1 and i != _pedido and lobby.camera.global_position.distance_to(onde) < 18.0:
		_pedido = i
		var l := leitor
		var p := _pronta
		_tarefa = WorkerThreadPool.add_task(func(): p[0] = l.quadro(i))


func _desenha() -> void:
	quadro.draw_rect(Rect2(Vector2.ZERO, TELA), Color.BLACK)
	if fase == "passa":
		if _tex != null:
			var e := minf(TELA.x / _tex.get_width(), TELA.y / _tex.get_height())
			var s := _tex.get_size() * e
			quadro.draw_texture_rect(_tex, Rect2((TELA - s) / 2, s), false)
		return
	var f := _fonte
	quadro.draw_rect(Rect2(Vector2.ZERO, TELA), Color(0.04, 0.09, 0.55))   # tela azul de videocassete
	if fase == "entra" or Time.get_ticks_msec() < _entra_ate:
		if Time.get_ticks_msec() % 900 < 600:
			quadro.draw_string(f, Vector2(60, 90), "PLAY  ►", HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color.WHITE)
		return
	quadro.draw_string(f, Vector2(60, 70), "REW  ◄◄", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color(1, 1, 1, 0.75))
	var a := {"aperta": "Rebobinando para todos", "manda": "Rebobinando para todos", "recebe": "Rebobinando a fita", "espera": "Pronto! Esperando os outros"}.get(fase, "") as String
	quadro.draw_string(f, Vector2(0, 200), tr(a), HORIZONTAL_ALIGNMENT_CENTER, TELA.x, 38, Color.WHITE)
	if nome != "" and fase == "recebe":
		quadro.draw_string(f, Vector2(0, 150), nome, HORIZONTAL_ALIGNMENT_CENTER, TELA.x, 30, UITema.GOLD)
	var q := 1.0 if fase == "espera" else progresso
	quadro.draw_rect(Rect2(177, 240, 500, 26), Color(1, 1, 1, 0.18))
	quadro.draw_rect(Rect2(177, 240, 500 * q, 26), UITema.GOLD)
	quadro.draw_string(f, Vector2(0, 316), "%d%%" % int(q * 100), HORIZONTAL_ALIGNMENT_CENTER, TELA.x, 30, Color.WHITE)
