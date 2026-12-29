## Filmadora: grava clipes de até 1 minuto em 854x480 a 30 quadros, com o som do jogo e a sua voz. Fica em "Videos", na pasta do jogo.
## Serve em qualquer mapa que tenha camera, player, toon, third, pitch, yaw, EYE, instr, remotes e _set_layer (o salão e os outros mapas).
extends Node

const Clipe := preload("res://scripts/clipe.gd")
const Instr := preload("res://scripts/instrumentos.gd")
const Sfx := preload("res://scripts/sfx.gd")
const Tema := preload("res://scripts/ui/ui_theme.gd")
const FORA := 1 << 10        # a lente não enxerga a própria filmadora
const MAX_SEG := 60.0
const ESCALA := 1.25
const SOMBRAS := 1024
const VISOR := Vector2i(320, 180)   # a telinha: imagem pequena e sem sombras, mas em todo quadro (lisa como a do celular)

var lobby: Node3D
var vista: Node3D            # a filmadora na 1ª pessoa
var vp: SubViewport          # a lente da fita: só trabalha gravando, na medida do vídeo
var cam: Camera3D
var olho: SubViewport        # a lente da telinha: só visual, não tem nada a ver com o que vai para a fita
var cam_olho: Camera3D
var visor: SubViewport       # telinha: imagem + REC
var tela: Control
var selfie := false
var zoom := 1.0
var _zoom_quer := 1.0       # onde o dedo mandou parar: o motor da lente vai até lá
const OTICO := 5.0          # até aqui é a lente: imagem nítida. Daqui em diante é zoom digital: recorta o meio do sensor e amplia (perde pontos)
const ZOOM_MAX := 15.0
const ABERTO := 58.0        # ângulo da lente em 1x


## Ângulo da câmera para ampliar "z" vezes. Quem encolhe é a janela (a tangente), não o ângulo: 58/z ampliava errado.
static func angulo(em_1x: float, z: float) -> float:
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(em_1x * 0.5)) / z))


## O sensor recortado: a imagem é feita com menos pontos e esticada, em degraus (mudar isto custa caro à placa).
static func recorta(v: Viewport, digital: float) -> void:
	var e := clampf(snappedf(1.0 / digital, 0.1), 0.3, 1.0)
	if absf(v.scaling_3d_scale - e) > 0.05:
		v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		v.scaling_3d_scale = e


var gravador: RefCounted     # Clipe.Gravador
var arquivo := ""
var tempo := 0.0             # segundos gravados
var ultimo := ""             # último clipe pronto
var _mandados := 0
var _acc := 0.0
var _rel := 0.0              # relógio da imagem
var _captura: AudioEffectCapture
var _perto := 0.0            # 0 = na mão, 1 = no olho (botão direito)
var _p := Vector3(0.2, -0.5, -0.4)
var _na_mao := {}            # dono → {no, luz, toon}
var _fecham: Array = []      # gravadores terminando de escrever
var _bip: AudioStreamPlayer
var _fonte: Font


func setup(l: Node3D) -> void:
	lobby = l
	_fonte = Tema.body_font()
	_bip = AudioStreamPlayer.new()
	_bip.bus = "SFX"
	add_child(_bip)


func gravando() -> bool:
	return gravador != null


func estado() -> String:
	return "filmadora#" + ("1" if gravando() else "0") + ("s" if selfie else "")


func dica() -> String:
	return "[Clique] Parar de gravar" if gravando() else "[Clique] Gravar   [Direito] Olhar no visor   [Rodinha] Zoom   [R] Virar para mim%s" % ("   [G] Tirar a fita" if ultimo != "" else "")


func mostra(on: bool) -> void:
	if on == (vista != null):
		return
	if not on:
		para()
		guarda(0)
		Instr.apaga(vista)
		vista = null
		vp.queue_free()
		vp = null
		olho.queue_free()
		olho = null
		visor.queue_free()
		visor = null
		selfie = false
		lobby.toon.reto = false
		return
	zoom = 1.0
	_zoom_quer = 1.0
	vp = _lente(Clipe.TAM, SOMBRAS, SubViewport.UPDATE_DISABLED)
	cam = vp.get_child(0)
	olho = _lente(VISOR, 0, SubViewport.UPDATE_ALWAYS)
	olho.mesh_lod_threshold = 8.0
	cam_olho = olho.get_child(0)
	cam_olho.far = 28.0
	if cam_olho.environment != null:
		cam_olho.environment.glow_enabled = false
	visor = SubViewport.new()
	visor.size = Vector2i(640, 360)
	visor.disable_3d = true
	visor.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(visor)
	tela = Control.new()
	tela.size = Vector2(640, 360)
	tela.draw.connect(_desenha)
	visor.add_child(tela)
	vista = Instr.modelo("filmadora")
	Instr._contorno(vista, 0.0011)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = visor.get_texture()
	Instr.por_cima(vista.find_child("Tela", true, false), m)
	lobby.camera.add_child(vista)
	lobby._set_layer(vista, FORA)
	_p = Vector3(0.12, -0.6, -0.4)
	vista.position = _p
	pega(0)


func _lente(tam: Vector2i, sombras: int, modo: SubViewport.UpdateMode) -> SubViewport:
	var v := SubViewport.new()
	v.size = tam
	v.render_target_update_mode = modo
	v.msaa_3d = get_viewport().msaa_3d   # igual à da tela: diferente, a placa de vídeo teria que preparar tudo de novo (engasgo)
	v.positional_shadow_atlas_size = sombras
	add_child(v)
	v.world_3d = lobby.get_world_3d()
	var c := Camera3D.new()
	c.near = 0.05
	c.far = 45.0
	c.cull_mask = 0xFFFFF & ~FORA
	var mundo: Environment = v.world_3d.environment
	if mundo != null:   # a mesma luz, sem os enfeites caros
		var e: Environment = mundo.duplicate()
		e.ssao_enabled = false
		e.ssil_enabled = false
		e.ssr_enabled = false
		e.sdfgi_enabled = false
		e.volumetric_fog_enabled = false
		c.environment = e
	v.add_child(c)
	c.current = true
	return v


# ---------------------------------------------------------------- na mão de cada um

func recebe_item(dono: int, it: String) -> void:
	if not it.begins_with("filmadora#"):
		guarda(dono)
		return
	pega(dono)
	if _na_mao.has(dono):
		_na_mao[dono].luz = it.contains("1")
		_na_mao[dono].selfie = it.ends_with("s")


func pega(dono: int) -> void:
	var t: Node3D = lobby.instr._boneco(dono)
	if t == null or _na_mao.has(dono) and is_instance_valid(_na_mao[dono].no):
		return
	var n := Instr.modelo("filmadora")
	Instr._contorno(n)
	n.scale = Vector3.ONE * ESCALA
	t.body.add_child(n)
	if dono == 0:
		lobby._set_layer(n, 2)
	_na_mao[dono] = {"no": n, "toon": t, "luz": false, "selfie": false}


func guarda(dono: int) -> void:
	if not _na_mao.has(dono):
		return
	var d: Dictionary = _na_mao[dono]
	_na_mao.erase(dono)
	if is_instance_valid(d.no):
		Instr.apaga(d.no)
	if is_instance_valid(d.toon):
		d.toon.hold = [null, null]


func _acende(n: Node3D, on: bool) -> void:
	var l := n.find_child("Luz", true, false) as MeshInstance3D
	if l == null or l.has_meta("on") and l.get_meta("on") == on:
		return
	l.set_meta("on", on)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1, 0.1, 0.08) if on else Color(0.3, 0.03, 0.03)
	m.emission_enabled = on
	m.emission = Color(1, 0.08, 0.05)
	m.emission_energy_multiplier = 5.0
	Instr.por_cima(l, m)


func _segura(dono: int, d: Dictionary) -> void:
	var t: Node3D = lobby.instr._boneco(dono)
	if t == null or not is_instance_valid(d.no) or t != d.toon:
		_na_mao.erase(dono)
		return
	var n: Node3D = d.no
	if t.mole != null:
		t.hold = [null, null]
		n.visible = false
		return
	var eu := dono == 0
	var virada: bool = selfie if eu else d.selfie
	n.visible = not eu or lobby.third
	var giro := Basis(Vector3.UP, PI) if virada else Basis.IDENTITY
	n.transform = Transform3D(giro.scaled(Vector3.ONE * ESCALA), Vector3(0.16, 0.2, -0.3 * t._fundo(Vector3(0.05, 0.2, -0.2)) - (0.3 if virada else 0.12)))
	var acesa: bool = (gravando() if eu else d.luz) and Time.get_ticks_msec() % 1000 < 650
	_acende(n, acesa)
	var x := n.global_transform
	if eu and vista != null and vista.visible:
		x = vista.global_transform
		_acende(vista, acesa)
	var o := x.basis.orthonormalized()
	if virada:   # braço esticado: a mão por fora, do outro lado
		t.agarra(1, x * Vector3(-0.045, 0.04, 0.01), o * Vector3(0.1, 0.5, 1), o * Vector3(1, 0, 0), POSE)
	else:
		t.agarra(1, x * Vector3(0.052, 0.046, 0.012), o * Vector3(-0.1, 0.35, -1), o * Vector3(-1, 0.1, 0), POSE)


const POSE := [0.3, 0.5, 0.35, 0.55, 0.4, 0.6, 0.55, 0.35, 0.1]


# ---------------------------------------------------------------- botões

## true = usei o evento.
func entrada(e: InputEvent) -> bool:
	if vista == null or lobby.stunned:
		return false
	if e is InputEventMouseButton and e.pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		match e.button_index:
			MOUSE_BUTTON_LEFT:
				if gravando():
					para()
				else:
					grava()
				return true
			MOUSE_BUTTON_WHEEL_UP:
				_zoom_quer = minf(_zoom_quer * 1.25, ZOOM_MAX)
				return true
			MOUSE_BUTTON_WHEEL_DOWN:
				_zoom_quer = maxf(_zoom_quer / 1.25, 1.0)
				return true
	elif e is InputEventKey and e.pressed and not e.echo and preload("res://scripts/teclas.gd").de(e) == KEY_R:
		selfie = not selfie
		return true
	elif e is InputEventKey and e.pressed and not e.echo and preload("res://scripts/teclas.gd").de(e) == KEY_G and ultimo != "" and not gravando():
		tira_fita()
		return true
	return false


## A portinha abre, a fita sobe para fora e vai para a mão.
func tira_fita() -> void:
	var a := ultimo
	ultimo = ""
	_toca("fita_sai", -9.0)
	var f := preload("res://scripts/fita.gd").modelo(a)
	vista.add_child(f)
	lobby._set_layer(f, FORA)
	f.position = Vector3(0.03, 0.052, 0.02)
	f.rotation = Vector3(0, PI / 2, 0)
	var tw := f.create_tween()
	tw.tween_interval(0.2)
	tw.tween_property(f, "position", Vector3(0.0, 0.17, 0.02), 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(f, "rotation:y", 0.0, 0.4)
	tw.tween_callback(func(): lobby.fita.da(a, f.global_transform))


func _toca(nome: String, db := -8.0) -> void:
	if not is_inside_tree():
		return
	_bip.stream = Sfx.get_sound(nome)
	_bip.volume_db = db
	_bip.play()


func grava() -> void:
	if gravando():
		return
	var d := Time.get_datetime_dict_from_system()
	arquivo = Settings.fotos.pasta_de("Videos").path_join("video_%04d-%02d-%02d_%02dh%02dm%02ds.avi" % [d.year, d.month, d.day, d.hour, d.minute, d.second])
	var g := Clipe.Gravador.new()
	if not g.abre(arquivo, int(AudioServer.get_mix_rate())):
		Net.toast("Não consegui gravar em %s" % arquivo.get_base_dir(), 5.0)
		return
	_toca("cel_tecla")
	vp.positional_shadow_atlas_size = SOMBRAS
	await get_tree().create_timer(0.12).timeout   # (o bipe não entra no vídeo)
	if vista == null:
		g.fecha()
		_fecham.append([g, ""])
		return
	gravador = g
	tempo = 0.0
	_mandados = 0
	_acc = 0.0
	_rel = 0.0
	_captura = AudioEffectCapture.new()
	_captura.buffer_length = 1.0
	AudioServer.add_bus_effect(0, _captura)
	Settings.mic_clipe = PackedFloat32Array()


func para() -> void:
	if not gravando():
		return
	var g := gravador
	gravador = null
	for i in range(AudioServer.get_bus_effect_count(0) - 1, -1, -1):
		if AudioServer.get_bus_effect(0, i) == _captura:
			AudioServer.remove_bus_effect(0, i)
	_captura = null
	Settings.mic_clipe = null
	g.set_meta("acaba", true)
	var onde := arquivo
	_toca("cel_fim")
	if is_inside_tree():
		await get_tree().create_timer(0.35).timeout   # os últimos quadros ainda estão voltando da placa de vídeo
	g.fecha()
	_fecham.append([g, onde if tempo > 0.4 else ""])
	if tempo <= 0.4:
		Net.toast("Vídeo curto demais: não foi salvo.", 3.0)


func _exit_tree() -> void:
	if gravando():
		var g := gravador
		var onde := arquivo
		para()
		g.fecha()
		g.junta()
		print("clipe salvo ao sair: ", onde)
	for f in _fecham:
		f[0].junta()


func _process(delta: float) -> void:
	for f in _fecham.duplicate():
		if f[0].pronto():
			f[0].junta()
			_fecham.erase(f)
			if f[0].erro or f[1] == "":
				if f[1] != "":
					Net.toast("O vídeo não coube no disco.", 5.0)
			else:
				ultimo = f[1]
				Net.toast("Vídeo salvo em Videos: %s" % f[1].get_file(), 4.0)
	if lobby == null or lobby.player == null:
		return
	if vista != null:
		_poe(delta)
		_filma(delta)
	for dono in _na_mao.keys():
		_segura(dono, _na_mao[dono])


func _poe(delta: float) -> void:
	var quer := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not selfie
	_perto = move_toward(_perto, 1.0 if quer or lobby._mira_foto else 0.0, delta * 5.0)
	var k := smoothstep(0.0, 1.0, _perto)
	# na mão: aparelho à direita, telinha legível; no olho: a telinha no meio da tela
	var alvo := Vector3(0.135, -0.165, -0.36).lerp(Vector3(0.1265, -0.0555, -0.2), k)
	if selfie:
		alvo = Vector3(0.12, -0.1, -0.5)
	_p = _p.lerp(alvo, clampf(delta * 12.0, 0.0, 1.0))
	vista.position = _p + lobby.balanco() * (0.7 - 0.5 * k)
	vista.rotation = Vector3(0.0, PI if selfie else 0.0, 0)
	vista.visible = not lobby.third and not lobby.stunned
	var painel := vista.find_child("Painel", true, false) as Node3D
	painel.rotation.y = lerp_angle(painel.rotation.y, PI if selfie else 0.0, clampf(delta * 8.0, 0.0, 1.0))   # vira a telinha para mim
	var t: Node3D = lobby.toon
	t.reto = selfie
	if selfie:
		var rosto: Vector3 = t.head.global_position + Vector3(0, 0.1, 0) if t.emote == "" else lobby.player.global_position + Vector3(0, lobby.EYE - 0.12, 0)
		var b := Basis.from_euler(Vector3(lobby.pitch * 0.35, lobby.yaw, 0))
		cam.global_position = rosto + b * Vector3(-0.3, 0.2, -0.95)
		cam.look_at(rosto + b * Vector3(0.02, -0.02, 0))
		t.olhar_para(cam.global_position, 0.3)
	else:
		var frente := Basis.from_euler(Vector3(lobby.pitch, lobby.yaw, 0))
		var de: Vector3 = lobby.player.global_position + Vector3(0, lobby.EYE, 0) if lobby.third else lobby.camera.global_position
		var bal: Vector3 = lobby.balanco() * 0.5 / sqrt(zoom)   # mão de gente: balança um pouquinho (o estabilizador segura parte do zoom)
		cam.global_transform = Transform3D(frente * Basis.from_euler(Vector3(bal.y * 0.6, bal.x * 0.6, 0)), de - frente.z * 0.4 + frente * bal)
	# motor da lente: anda sempre o mesmo tanto de VEZES por segundo e freia no fim
	var falta := log(_zoom_quer / zoom)
	zoom *= exp(clampf(falta * 7.0, -1.5, 1.5) * delta)
	if absf(falta) < 0.004:
		zoom = _zoom_quer
	cam.fov = angulo(ABERTO, 1.0 if selfie else zoom)
	cam.far = 45.0 * clampf(zoom, 1.0, 2.5)
	cam_olho.far = 28.0 * clampf(zoom, 1.0, 3.0)
	var digital := 1.0 if selfie else maxf(1.0, zoom / OTICO)
	recorta(vp, digital)
	recorta(olho, digital)
	cam_olho.global_transform = cam.global_transform
	cam_olho.fov = cam.fov
	var modo := SubViewport.UPDATE_ALWAYS if vista.visible else SubViewport.UPDATE_DISABLED   # em 3ª pessoa ninguém vê a telinha
	olho.render_target_update_mode = modo
	visor.render_target_update_mode = modo


## De quanto em quanto tempo a lente da fita faz uma imagem. Gravando num PC apertado ela faz menos: o jogo não pode engasgar.
func _passo() -> float:
	var q := Engine.get_frames_per_second()
	return 1.0 / Clipe.FPS if q >= 55.0 or q < 1.0 else (1.0 / 20.0 if q >= 40.0 else 1.0 / 15.0)


## Gravando: um quadro novo vai para o arquivo junto com o som desse pedaço. (A telinha anda sozinha.)
func _filma(delta: float) -> void:
	tela.queue_redraw()
	if not gravando():
		return
	_acc += delta
	_rel += delta
	var passo := _passo()
	if tempo > 1.0 and vp.positional_shadow_atlas_size > 0 and Engine.get_frames_per_second() < 52.0:
		vp.positional_shadow_atlas_size = 0   # PC apertado: a fita fica sem sombras e o jogo continua liso
	if _acc < passo:
		return
	_acc = fmod(_acc, passo) if _acc < 0.2 else 0.0
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var som := _captura.get_buffer(_captura.get_frames_available())
	var voz: PackedFloat32Array = Settings.mic_clipe
	Settings.mic_clipe = PackedFloat32Array()
	tempo += float(som.size()) / gravador.taxa
	if absf(_rel - tempo) > 0.2:   # o relógio do clipe é o som, que chega aos bocados: a imagem anda sozinha e só acerta se fugir
		_rel = tempo
	var n := int(_rel * Clipe.FPS) - _mandados
	_mandados += maxi(n, 0)
	gravador.quadro(PackedByteArray(), 0, som, voz)
	_pede(gravador, n)
	if tempo >= MAX_SEG:
		para()
		Net.toast("Acabou a fita: 1 minuto.", 3.0)


func _pede(g: RefCounted, n: int) -> void:
	if n <= 0:
		return
	if g.atraso() > 12:   # o disco não está dando conta: o próximo quadro cobre este
		_mandados -= n
		return
	await RenderingServer.frame_post_draw
	if vp == null:
		return
	var rd := RenderingServer.get_rendering_device()
	var tex := RenderingServer.texture_get_rd_texture(vp.get_texture().get_rid()) if rd != null else RID()
	if tex.is_valid():
		rd.texture_get_data_async(tex, 0, func(b: PackedByteArray):
			if b.size() == Clipe.TAM.x * Clipe.TAM.y * 4:
				g.quadro(b, n, PackedVector2Array(), PackedFloat32Array()))
	else:
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		g.quadro(img.get_data(), n, PackedVector2Array(), PackedFloat32Array())


func _desenha() -> void:
	if olho == null:
		return
	var r := Rect2(0, 0, 640, 360)
	if selfie:   # espelho, como em toda câmera virada para a gente
		tela.draw_set_transform(Vector2(640, 0), 0.0, Vector2(-1, 1))
	tela.draw_texture_rect(olho.get_texture(), r, false)
	tela.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var f := _fonte
	for q in [[18, 18, 1, 1], [622, 18, -1, 1], [18, 342, 1, -1], [622, 342, -1, -1]]:   # cantos do visor
		tela.draw_line(Vector2(q[0], q[1]), Vector2(q[0] + 46 * q[2], q[1]), Color(1, 1, 1, 0.8), 3.0)
		tela.draw_line(Vector2(q[0], q[1]), Vector2(q[0], q[1] + 34 * q[3]), Color(1, 1, 1, 0.8), 3.0)
	var esc := func(p: Vector2, s: String, c: Color):
		tela.draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 8, Color(0, 0, 0, 0.7))
		tela.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, c)
	if gravando():
		if Time.get_ticks_msec() % 1000 < 650:
			tela.draw_circle(Vector2(46, 48), 11, Color(1, 0.12, 0.1))
		esc.call(Vector2(66, 59), "REC", Color(1, 0.3, 0.25))
		esc.call(Vector2(524, 59), "%d:%02d" % [int(tempo) / 60, int(tempo) % 60], Color.WHITE)
		tela.draw_rect(Rect2(40, 316, 560, 7), Color(0, 0, 0, 0.5))   # quanto falta de fita
		tela.draw_rect(Rect2(40, 316, 560 * (1.0 - tempo / MAX_SEG), 7), Color(1, 0.85, 0.3))
	else:
		esc.call(Vector2(40, 59), tr("PRONTA"), Color.WHITE)
	if zoom > 1.02 or _zoom_quer > 1.02:   # régua W–T das filmadoras: branco = lente, amarelo = digital
		var x := func(z: float) -> float: return 74.0 + 190.0 * log(z) / log(ZOOM_MAX)
		tela.draw_rect(Rect2(70, 286, 198, 16), Color(0, 0, 0, 0.55))
		tela.draw_rect(Rect2(74, 291, x.call(OTICO) - 74.0, 6), Color(1, 1, 1, 0.75))
		tela.draw_rect(Rect2(x.call(OTICO) + 2.0, 291, 264.0 - x.call(OTICO) - 2.0, 6), Color(1, 0.8, 0.25, 0.75))
		tela.draw_rect(Rect2(x.call(zoom) - 4.0, 284, 8, 20), Color.WHITE)
		esc.call(Vector2(40, 304), "W", Color.WHITE)
		esc.call(Vector2(276, 304), "T", Color.WHITE)
		esc.call(Vector2(310, 304), "%.1fx" % zoom, Color(1, 0.8, 0.25) if zoom > OTICO else Color.WHITE)
