## Configurações do jogador, salvas em user://settings.cfg.
## Fica sempre carregado (autoload "Settings").
extends Node

const Chars := preload("res://scripts/characters.gd")
const VoiceCodec := preload("res://scripts/voice_codec.gd")

signal changed

const PATH := "user://settings.cfg"
const GUIAS_SINUCA := ["Completas", "Só a direção", "Sem guias"]
const JUKEBOX_FONTES := ["Minhas músicas (pasta \"musicas\")", "Músicas do jogo"]
var cor_celular := "d93542"
var recordes := {}          # joguinhos do celular
var instr_reverb := 0.3    # eco dos instrumentos (0 a 1)
var instr_delay := 0.0
var barra: Array = ["", "pistola", "escopeta", "celular", "instrumentos", "filmadora", "-", "-"]   # o que mora em cada número (mochila.gd)
var bolsa: Array = []
var marcadores := {}       # livro → onde parei (ui/leitor.gd)
var jukebox_fonte := 0     # 0 = as da pasta da pessoa, se tiver alguma
const LIMITES_FPS := ["Do monitor", "60", "120", "Sem limite"]
var limite_fps := 0
var mostra_fps := false
var pasta_fotos := ""      # vazio = "PorCaria - arquivos/Fotos", ao lado do jogo
var fotos: Node            # fotos.gd (F9 e a câmera do salão)
var _fps: Label
var anota_papo := false    # guarda num arquivo deste PC o que eu disse aos bichos e o que eles responderam (só texto)
var manda_papo := false    # amigo: manda o texto das minhas falas para o caderno de quem hospeda (cada um liga no seu PC)
var bichos_ouvem := true   # os bichos respondem ao que você fala no microfone
var ouvido: Node            # reconhecedor de voz (scripts/ouvido.gd)
var sinuca_guias := 0      # linhas de mira da sinuca; na mesa vale a escolha de quem criou (igual para todos)
const RESOLUTIONS := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]
const WINDOW_MODES := ["Janela", "Tela cheia (janela sem borda)", "Tela cheia exclusiva"]
const CARD_SKINS := ["Clássico", "4 cores", "Preto neon"]
const RETRO_SCALES := [1, 2, 3]   # 1 = desligado (padrão); 2 = leve; 3 = forte
const BACK_COLORS := ["Vermelho", "Azul"]

var master_volume := 0.8   # 0 a 1
var music_volume := 0.7
var sfx_volume := 0.8
var bichos_volume := 0.55  # voz dos bichos
var voice_volume := 0.8    # para o chat de voz (futuro)
const QUALITIES := ["Baixa (PC fraco)", "Média", "Alta"]
var quality := 2
var _applied_window := -1
var _applied_res := -1
var window_mode := 1   # abre em tela cheia sem borda; F11 alterna
var resolution := 0
var card_skin := 0
var back_color := 0
var pavio_regras := {}            # as últimas regras do Pavio Curto que esta pessoa escolheu
var retro_scale := 0      # índice em RETRO_SCALES (padrão: desligado, imagem nítida)
var retro_dither := false
var player_name := "Jogador"
var last_ip := ""
var mouse_sensitivity := 0.5   # 0 a 1
var invert_y := false
var output_device := "Default"   # fone/caixa de som
var input_device := "Default"    # microfone
var mic_gain := 1.0              # 1 = normal; até 3 = 300%
var mic_mouth := true      # a boca do seu boneco mexe com o microfone
const TALK_LEVELS := ["Calados", "Normal", "Tagarelas"]
const VOICE_MODES := ["Resmungo (sons)", "Voz do personagem", "Bichês (língua de bicho)", "Voz do personagem, exagerada"]
var hat := ""               # chapéu escolhido (Roupas.CHAPEUS)
var visual := {}           # resto do guarda-roupa: {rosto, pescoco, costas, roupa, estampa, camisa, calca, sapato}
var visuais: Array = []        # "Meus visuais": bonecos guardados no Personalizar [{nome, id, hat, visual, foto}]
var bonecos_classicos := false   # Opções: usar os modelos antigos dos bichos (só muda na sua tela)
signal nome_mudou             # trocou o nick (salão avisa os amigos)
signal look_changed           # trocou boneco/rosto/chapéu (atualiza na mesa)
var character := "human"   # seu boneco: "human" ou um bicho do clube (characters.gd)
var idioma := "pt" if OS.get_locale_language() == "pt" else "en"   # língua dos textos (idioma.gd)
var fala_no_chat := false # nada em cima da cabeça: a fala vai para o chat do canto e o nome aparece embaixo, para quem se olha
var mostra_nomes := true  # nome em cima da cabeça de cada um (tecla N)
var talk_level := 1        # quanto os bichos do clube falam
var bot_voice := 1         # 0 resmungo; 1 falada (TTS); 2 bichês (sílabas sintetizadas); 3 falada esquisita
var mira := {}             # a mira do centro da tela (mira_desenho.gd)
const FILTROS := ["Nenhum", "Cinema", "TV antiga", "Quadrinho", "Noir"]
var filtro_imagem := 1   # shader por cima do 3D (índice em FILTROS)
var pontilhado := 1   # dithering na imagem: 0 desligado, 1 leve, 2 forte
var filtro_pavio := true   # imagem escura e granulada no Pavio Curto
var palavroes := true      # bichos falam palavrão quando perdem, levam tiro...
# torneio contra o clube: vitórias, troféus (itens ganhos dos bichos) e mesas desbloqueadas
const FELT_NAMES := ["Verde clássico", "Vermelho cassino", "Azul noturno", "Roxo do clube"]
const FELT_COLORS := [Color(0.08, 0.38, 0.16), Color(0.5, 0.08, 0.1), Color(0.08, 0.2, 0.45), Color(0.3, 0.1, 0.42)]
var felt_color := 0
var wins := 0
var trophies: Array = []   # textos: "a dentadura de ouro (Vó Cida)"


func felt_unlocked(i: int) -> bool:
	return i <= wins


# ---------------------------------------------------------------- fichas (carteira que vale em todos os jogos)
## Fichas de mentira, guardadas num arquivo só delas (user://fichas.cfg). Quem senta no poker, no blackjack
## ou na roleta leva as fichas para a mesa; o que ganhar ou perder lá volta para cá. Ganhar no dominó, na
## Cartada ou na sinuca dá um prêmio.
signal fichas_changed
const FICHAS_PATH := "user://fichas.cfg"
const FICHAS_INICIO := 2000
const FICHAS_MIN := 100          # abaixo disso o clube empresta
const FICHAS_EMPRESTIMO := 500
const PREMIO := {"domino": 200, "cartada": 200, "sinuca": 200, "pavio": 200, "donos": 300}
var fichas := FICHAS_INICIO
var fichas_recorde := FICHAS_INICIO
var salvar_fichas := true        # os testes desligam, para não mexer na carteira de verdade


## Tíquetes das maquininhas do salão (viram prêmio no balcão).
var tiquetes := 0


func set_tiquetes(v: int) -> void:
	tiquetes = clampi(v, 0, 999999)
	_grava_fichas()


func _grava_fichas() -> void:
	if salvar_fichas and not teste():
		var cfg := ConfigFile.new()
		cfg.set_value("fichas", "total", fichas)
		cfg.set_value("fichas", "recorde", fichas_recorde)
		cfg.set_value("fichas", "tiquetes", tiquetes)
		cfg.save(FICHAS_PATH)


func set_fichas(v: int) -> void:
	v = clampi(v, 0, 999999999)
	if v == fichas:
		return
	fichas = v
	fichas_recorde = maxi(fichas_recorde, v)
	_grava_fichas()
	fichas_changed.emit()


## Antes de sentar numa mesa de apostas: quem está sem nada pega um empréstimo do clube.
func fichas_para_jogar() -> int:
	if fichas < FICHAS_MIN:
		set_fichas(FICHAS_EMPRESTIMO)
	return fichas


## Prêmio por ganhar um jogo que não é de aposta. Devolve quanto ganhou.
func premio(jogo: String) -> int:
	var v := int(PREMIO.get(jogo, 0))
	set_fichas(fichas + v)
	return v


## A mesa mandou o estado dela: atualiza a carteira com o que é meu. "carteira" só tem quem a mesa confirmou
## ({cadeira: fichas fora da mesa}); mesa de versão antiga não manda nada e aí a carteira não muda.
func fichas_da_mesa(snap: Dictionary, seat: int, na_mesa: int) -> void:
	var c: Dictionary = snap.get("carteira", {})
	if seat >= 0 and c.has(seat):
		set_fichas(int(c[seat]) + na_mesa)


## 1234567 → "1.234.567"
static func fmt(v: int) -> String:
	var s := str(absi(v))
	var out := ""
	while s.length() > 3:
		out = "." + s.right(3) + out
		s = s.left(-3)
	return ("-" if v < 0 else "") + s + out

signal voice_chunk(data: PackedByteArray)   # pedaço da sua voz pronto para enviar (~40 ms)
var voice_chat := true     # mandar a sua voz para a mesa
const MODOS_MIC := ["Sempre aberto", "Apertar para falar"]
var corte_mic := 0.2     # 0 a 1: abaixo deste volume o microfone não abre
var eco_voz := true       # a voz ecoa conforme a sala (acustica.gd)
var modo_mic := 0          # 0 = aberto (a tecla liga e desliga o mudo), 1 = só enquanto segura a tecla
var mudo := false          # mutado pela tecla (não fica salvo)
var _segura_mic := false
var _mic_aviso: CanvasLayer
var mic_peak := 0.0        # volume bruto do microfone (medidor)
var talking := false       # está mandando voz agora
var voice_loopback := false  # teste: ouvir a própria voz (não fica salvo)
var voice_sent := 0           # pedaços de voz enviados (diagnóstico)
var _eco: Node              # ouvir a própria voz (teste nas Opções)
var _fake_voice := false     # teste interno: manda um tom no lugar do microfone
var _fake_t := 0.0
var player_volumes := {}   # nome do jogador → volume dele para VOCÊ (0..2); é só no seu PC
var player_muted := {}     # nome → true se você silenciou
var _voice_acc := PackedFloat32Array()
var _dec_phase := 1.0
var _h0 := 0.0             # as 4 últimas amostras do microfone (para mudar a taxa com curva suave)
var _h1 := 0.0
var _h2 := 0.0
var _h3 := 0.0
var _chiado := 0.004
var _voz_agora := false
const PRE_ROLL := 2880     # 0,12 s a 24 kHz
const OUVE_ANTES := 9600   # 0,4 s antes de a voz passar do chiado: para o reconhecedor não perder o começo do nome
var _antes := PackedFloat32Array()
var mic_clipe: Variant = null   # filmadora.gd põe aqui uma lista vazia para gravar também a minha voz
var _talk_hold := 0.0
var _falava := false
var mic_level := 0.0       # 0..1, volume atual do microfone (lido a cada quadro)
var _mic_capture: AudioEffectCapture
var _mic_player: AudioStreamPlayer

const FACE_PATH := "user://face.png"
const FACE_SIZE := 256


## Rosto desenhado pelo jogador (ou um rosto padrão se nunca desenhou).
## Seu visual como chave de rede: "bicho" ou "bicho#chapéu".
func muda_nome(t: String) -> void:
	t = t.strip_edges().substr(0, 16)
	player_name = t if t != "" else "Jogador"
	save_settings()
	nome_mudou.emit()


func look_key() -> String:
	var v := visual.duplicate()
	v["id"] = character
	v["hat"] = hat
	return Chars.key_of(v)


func load_face() -> Image:
	if _meu_rosto == null:
		_meu_rosto = _le_rosto()
	return _meu_rosto.duplicate()


var _meu_rosto: Image
static var _rosto_padrao: Image
var _rostos := {}          # material pronto de cada rosto (redesenhar a cada aposta travava o jogo)


## Material do rosto: null = o meu; bytes PNG = o de um amigo; bytes vazios = o rosto padrão.
func rosto_mat(png: Variant) -> StandardMaterial3D:
	var chave: Variant = "eu" if png == null else hash(png)
	if _rostos.has(chave):
		return _rostos[chave]
	var img: Image = null
	if png == null:
		img = load_face()
	elif not (png as PackedByteArray).is_empty():
		img = Image.new()
		if img.load_png_from_buffer(png) != OK:
			img = null
	if img == null:
		img = default_face()
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.roughness = 1.0
	if _rostos.size() > 40:
		_rostos.clear()
	_rostos[chave] = m
	return m


func _le_rosto() -> Image:
	if FileAccess.file_exists(FACE_PATH):
		var img := Image.load_from_file(FACE_PATH)
		if img != null:
			return img
	return default_face()


func save_face(img: Image) -> void:
	_meu_rosto = img.duplicate()
	_rostos.erase("eu")
	if teste():
		return
	img.save_png(FACE_PATH)
	changed.emit()


## Rosto padrão: dois olhos e um sorriso.
static func default_face() -> Image:
	if _rosto_padrao == null:
		_rosto_padrao = _desenha_padrao()
	return _rosto_padrao.duplicate()


static func _desenha_padrao() -> Image:
	var img := Image.create(FACE_SIZE, FACE_SIZE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var ink := Color(0.1, 0.1, 0.1)
	for x in FACE_SIZE:
		for y in FACE_SIZE:
			var e1 := Vector2(x - 88, y - 100).length() < 14
			var e2 := Vector2(x - 168, y - 100).length() < 14
			var d := Vector2(x - 128, y - 130).length()
			var smile := d > 58 and d < 68 and y > 150
			if e1 or e2 or smile:
				img.set_pixel(x, y, ink)
	return img


func _exit_tree() -> void:
	preload("res://scripts/sfx.gd").encerra()


func _ready() -> void:
	get_tree().node_added.connect(func(n: Node):
		if n is Label3D and n.is_in_group("nomes"):
			n.layers = int(mostra_nomes and not fala_no_chat))
	fotos = preload("res://scripts/fotos.gd").new()
	add_child(fotos)
	get_tree().root.add_child.call_deferred(load("res://scripts/ui/chat.gd").new())
	for bus in ["Music", "SFX", "Voice", "Bichos"]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	for spec in [["Bebado", "Voice"], ["BebadoSFX", "Bichos"]]:   # voz enrolada de quem bebeu demais
		AudioServer.add_bus()
		var bi := AudioServer.bus_count - 1
		AudioServer.set_bus_name(bi, spec[0])
		AudioServer.set_bus_send(bi, spec[1])
		var ps := AudioEffectPitchShift.new()
		ps.pitch_scale = 0.84
		AudioServer.add_bus_effect(bi, ps)
		var ch := AudioEffectChorus.new()   # tom subindo e descendo, como fala arrastada
		ch.wet = 0.6
		ch.dry = 0.7
		for v in 2:
			ch.set_voice_rate_hz(v, 0.7 + v * 0.4)
			ch.set_voice_depth_ms(v, 6.0)
		AudioServer.add_bus_effect(bi, ch)
	var junta := AudioEffectCompressor.new()   # efeitos: segura os picos e levanta os baixinhos
	junta.threshold = -16.0
	junta.ratio = 2.5
	junta.attack_us = 2000.0
	junta.release_ms = 160.0
	junta.gain = 3.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("SFX"), junta)
	var teto := AudioEffectHardLimiter.new()   # por mais coisa que toque junto, a saída não estoura
	teto.ceiling_db = -1.0
	AudioServer.add_bus_effect(0, teto)
	load_settings()
	var li := OS.get_cmdline_user_args().find("--idioma")   # "-- --idioma en": testes e fotos
	if li != -1:
		idioma = OS.get_cmdline_user_args()[li + 1]
	muda_idioma(idioma)
	preload("res://scripts/sfx.gd").aquece()
	ouvido = preload("res://scripts/ouvido.gd").new()
	add_child(ouvido)
	_fake_voice = "--fake-voice" in OS.get_cmdline_user_args()
	_setup_mic()
	var th: Theme = preload("res://scripts/ui/ui_theme.gd").build()
	get_tree().root.theme = th
	# telas 3D (salão, mesas) têm interface dentro de CanvasLayer, que não herda o tema da janela:
	# põe o tema do jogo também como padrão global
	ThemeDB.get_default_theme().merge_with(th)
	ThemeDB.get_default_theme().default_font = th.default_font
	ThemeDB.get_default_theme().default_font_size = th.default_font_size
	get_tree().node_added.connect(_on_node_added)
	apply()


func load_settings() -> void:
	var args := OS.get_cmdline_user_args()
	if "--shot" in args or " ".join(OS.get_cmdline_args()).contains("res://tests/"):
		salvar_fichas = false
	var fc := ConfigFile.new()
	if fc.load(FICHAS_PATH) == OK:
		fichas = maxi(0, int(fc.get_value("fichas", "total", fichas)))
		fichas_recorde = maxi(fichas, int(fc.get_value("fichas", "recorde", fichas_recorde)))
		tiquetes = maxi(0, int(fc.get_value("fichas", "tiquetes", 0)))
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	master_volume = cfg.get_value("audio", "master", master_volume)
	music_volume = cfg.get_value("audio", "music", music_volume)
	sfx_volume = cfg.get_value("audio", "sfx", sfx_volume)
	voice_volume = cfg.get_value("audio", "voice", voice_volume)
	bichos_volume = cfg.get_value("audio", "bichos", bichos_volume)
	window_mode = cfg.get_value("video", "window_mode2", window_mode)
	quality = clampi(int(cfg.get_value("video", "quality", quality)), 0, 2)
	resolution = cfg.get_value("video", "resolution", resolution)
	card_skin = clampi(int(cfg.get_value("game", "card_skin2", card_skin)), 0, CARD_SKINS.size() - 1)
	back_color = cfg.get_value("game", "back_color", back_color)
	var pr: Variant = cfg.get_value("game", "pavio_regras", {})
	pavio_regras = pr if pr is Dictionary else {}
	retro_scale = cfg.get_value("video", "retro_px3", retro_scale)
	retro_dither = cfg.get_value("video", "retro_dith2", retro_dither)
	player_name = cfg.get_value("game", "player_name", player_name)
	last_ip = cfg.get_value("game", "last_ip", last_ip)
	mouse_sensitivity = cfg.get_value("controls", "mouse_sensitivity", mouse_sensitivity)
	invert_y = cfg.get_value("controls", "invert_y", invert_y)
	mic_mouth = cfg.get_value("controls", "mic_mouth", mic_mouth)
	talk_level = cfg.get_value("game", "talk_level", talk_level)
	fala_no_chat = bool(cfg.get_value("game", "fala_no_chat", fala_no_chat))
	mostra_nomes = bool(cfg.get_value("game", "mostra_nomes", mostra_nomes))
	preload("res://scripts/teclas.gd").le(cfg)
	idioma = "en" if str(cfg.get_value("game", "idioma", idioma)) == "en" else "pt"
	bot_voice = cfg.get_value("game", "bot_voice3", bot_voice)
	filtro_imagem = clampi(int(cfg.get_value("video", "filtro_imagem", filtro_imagem)), 0, FILTROS.size() - 1)
	pontilhado = clampi(int(cfg.get_value("video", "pontilhado", pontilhado)), 0, 2)
	filtro_pavio = cfg.get_value("video", "filtro_pavio", filtro_pavio)
	mira = preload("res://scripts/mira_desenho.gd").arruma(cfg.get_value("video", "mira", {}))
	palavroes = cfg.get_value("game", "palavroes", palavroes)
	character = str(cfg.get_value("player", "character", character))
	hat = str(cfg.get_value("player", "hat", hat))
	visual = cfg.get_value("player", "visual", visual)
	visuais = cfg.get_value("player", "visuais", visuais)
	bonecos_classicos = bool(cfg.get_value("player", "bonecos_classicos", bonecos_classicos))
	felt_color = cfg.get_value("game", "felt_color", felt_color)
	anota_papo = bool(cfg.get_value("audio", "anota_papo", anota_papo))
	manda_papo = bool(cfg.get_value("audio", "manda_papo", manda_papo))
	bichos_ouvem = bool(cfg.get_value("audio", "bichos_ouvem", bichos_ouvem))
	cor_celular = str(cfg.get_value("game", "cor_celular", cor_celular))
	var rec: Variant = cfg.get_value("game", "recordes", {})
	recordes = rec if rec is Dictionary else {}
	instr_reverb = clampf(float(cfg.get_value("audio", "instr_reverb", instr_reverb)), 0.0, 1.0)
	instr_delay = clampf(float(cfg.get_value("audio", "instr_delay", instr_delay)), 0.0, 1.0)
	pasta_fotos = str(cfg.get_value("game", "pasta_fotos", pasta_fotos))
	for q in ["barra", "bolsa"]:
		var l: Variant = cfg.get_value("game", q, "")
		if l is Array and l.all(func(x): return x is String):
			set(q, l)
	var mc: Variant = cfg.get_value("game", "marcadores", {})
	marcadores = mc if mc is Dictionary else {}
	jukebox_fonte = clampi(int(cfg.get_value("audio", "jukebox_fonte", jukebox_fonte)), 0, 1)
	sinuca_guias = clampi(int(cfg.get_value("game", "sinuca_guias", sinuca_guias)), 0, GUIAS_SINUCA.size() - 1)
	wins = cfg.get_value("club", "wins", wins)
	trophies = cfg.get_value("club", "trophies", trophies)
	output_device = cfg.get_value("audio", "output_device", output_device)
	input_device = cfg.get_value("audio", "input_device", input_device)
	mic_gain = cfg.get_value("audio", "mic_gain", mic_gain)
	voice_chat = cfg.get_value("audio", "voice_chat", voice_chat)
	corte_mic = clampf(float(cfg.get_value("audio", "corte_mic", corte_mic)), 0.0, 1.0)
	eco_voz = bool(cfg.get_value("audio", "eco_voz", eco_voz))
	modo_mic = clampi(int(cfg.get_value("audio", "modo_mic", modo_mic)), 0, 1)
	limite_fps = cfg.get_value("video", "limite_fps", limite_fps)
	mostra_fps = cfg.get_value("video", "mostra_fps", mostra_fps)
	player_volumes = cfg.get_value("audio", "player_volumes", player_volumes)
	player_muted = cfg.get_value("audio", "player_muted", player_muted)


## Foto ou teste automático: nunca mexe nas configurações, no rosto nem nas fichas de quem joga.
static func teste() -> bool:
	var a := OS.get_cmdline_user_args()
	return a.has("--shot") or "--teste" in OS.get_cmdline_args() or a.has("--teste") or "res://tests" in " ".join(OS.get_cmdline_args())


func save_settings() -> void:
	if teste():
		return
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("audio", "voice", voice_volume)
	cfg.set_value("audio", "bichos", bichos_volume)
	cfg.set_value("video", "window_mode2", window_mode)
	cfg.set_value("video", "quality", quality)
	cfg.set_value("video", "resolution", resolution)
	cfg.set_value("game", "card_skin2", card_skin)
	cfg.set_value("game", "back_color", back_color)
	cfg.set_value("game", "pavio_regras", pavio_regras)
	cfg.set_value("video", "retro_px3", retro_scale)
	cfg.set_value("video", "retro_dith2", retro_dither)
	cfg.set_value("game", "player_name", player_name)
	cfg.set_value("game", "last_ip", last_ip)
	cfg.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
	cfg.set_value("controls", "invert_y", invert_y)
	cfg.set_value("controls", "mic_mouth", mic_mouth)
	cfg.set_value("game", "talk_level", talk_level)
	cfg.set_value("game", "fala_no_chat", fala_no_chat)
	cfg.set_value("game", "mostra_nomes", mostra_nomes)
	cfg.set_value("game", "idioma", idioma)
	preload("res://scripts/teclas.gd").grava(cfg)
	cfg.set_value("game", "bot_voice3", bot_voice)
	cfg.set_value("video", "filtro_imagem", filtro_imagem)
	cfg.set_value("video", "pontilhado", pontilhado)
	cfg.set_value("video", "filtro_pavio", filtro_pavio)
	cfg.set_value("video", "mira", mira)
	cfg.set_value("game", "palavroes", palavroes)
	cfg.set_value("player", "character", character)
	cfg.set_value("player", "hat", hat)
	cfg.set_value("player", "visual", visual)
	cfg.set_value("player", "visuais", visuais)
	cfg.set_value("player", "bonecos_classicos", bonecos_classicos)
	cfg.set_value("game", "felt_color", felt_color)
	cfg.set_value("game", "sinuca_guias", sinuca_guias)
	cfg.set_value("audio", "jukebox_fonte", jukebox_fonte)
	cfg.set_value("game", "barra", barra)
	cfg.set_value("game", "bolsa", bolsa)
	cfg.set_value("game", "marcadores", marcadores)
	cfg.set_value("game", "pasta_fotos", pasta_fotos)
	cfg.set_value("game", "cor_celular", cor_celular)
	cfg.set_value("game", "recordes", recordes)
	cfg.set_value("audio", "instr_reverb", instr_reverb)
	cfg.set_value("audio", "instr_delay", instr_delay)
	cfg.set_value("audio", "anota_papo", anota_papo)
	cfg.set_value("audio", "manda_papo", manda_papo)
	cfg.set_value("audio", "bichos_ouvem", bichos_ouvem)
	cfg.set_value("club", "wins", wins)
	cfg.set_value("club", "trophies", trophies)
	cfg.set_value("audio", "output_device", output_device)
	cfg.set_value("audio", "input_device", input_device)
	cfg.set_value("audio", "mic_gain", mic_gain)
	cfg.set_value("audio", "voice_chat", voice_chat)
	cfg.set_value("audio", "corte_mic", corte_mic)
	cfg.set_value("audio", "eco_voz", eco_voz)
	cfg.set_value("audio", "modo_mic", modo_mic)
	cfg.set_value("video", "limite_fps", limite_fps)
	cfg.set_value("video", "mostra_fps", mostra_fps)
	cfg.set_value("audio", "player_volumes", player_volumes)
	cfg.set_value("audio", "player_muted", player_muted)
	cfg.save(PATH)


## Aplica volumes e tela, salva e avisa quem estiver ouvindo (ex.: a mesa redesenha as cartas).
## Troca a língua de todos os textos na hora.
func muda_idioma(l: String) -> void:
	idioma = l
	load("res://scripts/idioma.gd").usa(l)


func apply() -> void:
	_set_volume("Master", master_volume)
	_set_volume("Music", music_volume)
	_set_volume("SFX", sfx_volume)
	_set_volume("Voice", voice_volume)
	_set_volume("Bichos", bichos_volume)
	apply_devices()
	if DisplayServer.get_name() != "headless":
		var wm := window_mode
		if "--shot" in OS.get_cmdline_user_args():
			wm = 0   # prints de teste sempre em janela
		if wm != _applied_window or (wm == 0 and resolution != _applied_res):   # só mexe na janela se mudou
			_applied_window = wm
			_applied_res = resolution
			_set_window(wm)
	_apply_quality_all()
	_aplica_pontilhado()
	_aplica_fps()
	save_settings()
	changed.emit()


func _aplica_fps() -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if limite_fps == 0 else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = [0, 60, 120, 0][limite_fps]
	if mostra_fps and _fps == null:
		var camada := CanvasLayer.new()
		camada.layer = 110
		add_child(camada)
		_fps = Label.new()
		_fps.position = Vector2(8, 4)
		_fps.add_theme_font_size_override("font_size", 15)
		_fps.add_theme_constant_override("outline_size", 5)
		_fps.mouse_filter = Control.MOUSE_FILTER_IGNORE
		camada.add_child(_fps)
		var t := Timer.new()
		t.wait_time = 0.5
		t.autostart = true
		t.timeout.connect(func(): _fps.text = "%d fps" % Engine.get_frames_per_second())
		camada.add_child(t)
	if _fps != null:
		_fps.visible = mostra_fps


func _set_window(wm: int) -> void:
	match wm:
		0:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_size(RESOLUTIONS[resolution])
		1:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		2:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)


## Dithering: um retângulo entre o 3D e a interface, em todas as telas.
var _ponto: ColorRect
var _sem_filtro := false


## No Pavio Curto a imagem é a de sempre: nem filtro, nem pontilhado.
func sem_filtro(on: bool) -> void:
	if on != _sem_filtro:
		_sem_filtro = on
		if _ponto != null:
			_ponto.visible = not on and pontilhado + filtro_imagem > 0

## Imagem 3D que vem de um SubViewportContainer (mesa de poker, menu): o filtro da tela não passa por ela, então vai nela mesma.
func pontilha(v: SubViewportContainer) -> void:
	v.add_to_group("vista3d")
	if pontilhado + filtro_imagem == 0 or DisplayServer.get_name() == "headless":
		v.material = null
		return
	if v.material == null:
		v.material = ShaderMaterial.new()
		v.material.shader = load("res://shaders/retro_janela.gdshader")
	_tons(v.material)


func _tons(m: ShaderMaterial) -> void:
	m.set_shader_parameter("tons", [0.0, 26.0, 12.0][pontilhado])
	m.set_shader_parameter("filtro", filtro_imagem)
	m.set_shader_parameter("forca", 1.0 if pontilhado == 2 else 0.0)


func _aplica_pontilhado() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for v in get_tree().get_nodes_in_group("vista3d"):
		pontilha(v)
	if _ponto == null and pontilhado + filtro_imagem > 0:
		var camada := CanvasLayer.new()
		camada.layer = -100
		add_child(camada)
		_ponto = ColorRect.new()
		_ponto.set_anchors_preset(Control.PRESET_FULL_RECT)
		_ponto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ponto.material = ShaderMaterial.new()
		_ponto.material.shader = load("res://shaders/retro.gdshader")
		camada.add_child(_ponto)
	if _ponto != null:
		_ponto.visible = not _sem_filtro and pontilhado + filtro_imagem > 0
		_tons(_ponto.material)


## Qualidade gráfica: ajusta luzes e efeitos de toda cena que aparece.
func _apply_quality_all() -> void:
	var root := get_tree().root
	root.scaling_3d_scale = 0.75 if quality == 0 else 1.0
	root.msaa_3d = Viewport.MSAA_DISABLED if quality == 0 else int(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d", 0)) as Viewport.MSAA
	for n in root.find_children("*", "WorldEnvironment", true, false):
		_quality_node(n)
	for n in root.find_children("*", "Light3D", true, false):
		_quality_node(n)


func _on_node_added(n: Node) -> void:
	if n is WorldEnvironment or n is Light3D:
		_quality_id.call_deferred(n.get_instance_id())   # depois de a cena terminar de configurar o nó


func _quality_id(id: int) -> void:   # o nó pode já ter ido embora até aqui
	var n := instance_from_id(id) as Node
	if n != null:
		_quality_node(n)


func _quality_node(n: Node) -> void:
	if n is WorldEnvironment and n.environment != null:
		var e: Environment = n.environment
		if not e.has_meta("q_fog"):   # lembra como a cena queria
			e.set_meta("q_fog", e.volumetric_fog_enabled)
			e.set_meta("q_ssao", e.ssao_enabled)
			e.set_meta("q_glow", e.glow_enabled)
			e.set_meta("q_ssil", e.ssil_enabled)
		e.volumetric_fog_enabled = bool(e.get_meta("q_fog")) and quality == 2
		e.ssao_enabled = bool(e.get_meta("q_ssao")) and quality >= 1
		e.glow_enabled = bool(e.get_meta("q_glow")) and quality >= 1
		e.ssil_enabled = bool(e.get_meta("q_ssil")) and quality == 2
	elif n is Light3D:
		var l: Light3D = n
		if not l.has_meta("q_shadow"):
			l.set_meta("q_shadow", l.shadow_enabled)
		# baixa: sem sombras; média: só a sombra das luzes direcionais/spots (omni são as mais caras)
		l.shadow_enabled = bool(l.get_meta("q_shadow")) and (quality == 2 or (quality == 1 and not l is OmniLight3D))


func _set_volume(bus: String, v: float) -> void:
	var idx := AudioServer.get_bus_index(bus)
	if idx == -1:
		return
	AudioServer.set_bus_mute(idx, v <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(max(v, 0.001)))


# ---------------------------------------------------------------- microfone (boca mexendo)

## Liga o microfone num canal de áudio "Mic" que você NÃO escuta (volume no mínimo);
## um efeito de captura lê o som antes do volume para medir o quanto você está falando.
func _setup_mic() -> void:
	var idx := AudioServer.get_bus_index("Mic")
	if idx == -1:
		AudioServer.add_bus()
		idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, "Mic")
	AudioServer.set_bus_volume_db(idx, -80.0)
	# limpeza do som, feita pelo próprio Godot antes de comprimir: tira o ronco (ventilador, mesa), aproxima quem fala
	# baixo de quem fala alto, corta o que os 24 kHz não aguentam e nunca deixa estourar
	var grave := AudioEffectHighPassFilter.new()
	grave.cutoff_hz = 85.0
	grave.db = AudioEffectFilter.FILTER_12DB
	AudioServer.add_bus_effect(idx, grave)
	var nivela := AudioEffectCompressor.new()
	nivela.threshold = -26.0
	nivela.ratio = 3.2
	nivela.attack_us = 3000.0
	nivela.release_ms = 220.0
	nivela.gain = 9.0
	AudioServer.add_bus_effect(idx, nivela)
	for _i in 2:
		var agudo := AudioEffectLowPassFilter.new()
		agudo.cutoff_hz = 10800.0
		agudo.db = AudioEffectFilter.FILTER_12DB
		AudioServer.add_bus_effect(idx, agudo)
	var teto := AudioEffectHardLimiter.new()
	teto.ceiling_db = -1.0
	AudioServer.add_bus_effect(idx, teto)
	_mic_capture = AudioEffectCapture.new()
	_mic_capture.buffer_length = 0.5   # uma travadinha do jogo não perde pedaço da fala
	AudioServer.add_bus_effect(idx, _mic_capture)
	_set_mic_on(mic_mouth or voice_chat)


func _set_mic_on(on: bool) -> void:
	if on and _mic_player == null:
		_mic_player = AudioStreamPlayer.new()
		_mic_player.stream = AudioStreamMicrophone.new()
		_mic_player.bus = "Mic"
		add_child(_mic_player)
		_mic_player.play()
	elif not on and _mic_player != null:
		_mic_player.queue_free()
		_mic_player = null
		mic_level = 0.0


## Textos que flutuam (nomes, balões): do tamanho feito quando estão longe, menores bem na frente da câmera.
func _rotulos() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	for l: Label3D in get_tree().get_nodes_in_group("rotulo"):
		if not l.has_meta("px"):
			l.set_meta("px", l.pixel_size)
		var perto := clampf(cam.global_position.distance_to(l.global_position) / 2.6, 0.2, 1.0)
		var quer: float = float(l.get_meta("px")) * perto
		if absf(l.pixel_size - quer) > quer * 0.02:
			l.pixel_size = quer


func _process(delta: float) -> void:
	_rotulos()
	_tecla_mic()
	if _fake_voice:
		_fake_voice_tick(delta)
		return
	if _mic_player == null or _mic_capture == null:
		return
	var frames := _mic_capture.get_frames_available()
	if frames <= 0:
		mic_level = move_toward(mic_level, 0.0, delta * 4.0)
		return
	var buf := _mic_capture.get_buffer(frames)
	var peak := 0.0
	var soma := 0.0
	for v in buf:
		var m := absf(v.x) if absf(v.x) > absf(v.y) else absf(v.y)
		if m > peak:
			peak = m
		soma += m * m
	mic_peak = peak * mic_gain
	var rms := sqrt(soma / buf.size()) * mic_gain
	# chiado da sala: desce rápido, sobe devagar. Só é voz o que passa bem dele
	_chiado = lerpf(_chiado, rms, clampf(delta * (4.0 if rms < _chiado else 0.12), 0.0, 1.0))
	_chiado = clampf(_chiado, 0.0008, 0.03)
	_voz_agora = rms > maxf(_chiado * 2.6, 0.002 * pow(40.0, corte_mic + 0.1))   # 0,2 = os 0,006 de sempre
	var target := volume_da_voz(rms) if _voz_agora else 0.0
	mic_level = lerpf(mic_level, target, 0.6 if target > mic_level else 0.3) if mic_mouth or voice_chat else 0.0
	_collect_voice(buf, delta)
	if mic_clipe != null:
		var v := PackedFloat32Array()
		v.resize(buf.size())
		if talking:
			for i in buf.size():
				v[i] = macio((buf[i].x + buf[i].y) * 0.5 * mic_gain)
		mic_clipe.append_array(v)


## Ganho alto não estoura: perto do teto a onda dobra em vez de ser cortada reta.
static func macio(x: float) -> float:
	var m := absf(x)
	return x if m <= 0.7 else signf(x) * (0.7 + 0.3 * tanh((m - 0.7) / 0.3))


## Volume (0..1) para a boca: sussurro mal abre, grito escancara.
static func volume_da_voz(rms: float) -> float:
	return clampf((linear_to_db(maxf(rms, 0.0001)) + 42.0) / 34.0, 0.0, 1.0)


## Voz: só envia enquanto você fala (e um pouquinho depois, para não cortar o fim das palavras).
func _collect_voice(buf: PackedVector2Array, delta: float) -> void:
	if not voice_chat:
		talking = false
		return
	if not mic_aberto():
		_talk_hold = 0.0   # mutado: nem o restinho da frase sai
	elif _voz_agora:
		_talk_hold = 0.45
	else:
		_talk_hold -= delta
	talking = _talk_hold > 0.0
	# mistura os 2 lados (mono), aplica o ganho e passa da taxa do som para 24 kHz (curva cúbica, sem chiado metálico)
	var passo: float = AudioServer.get_mix_rate() / VoiceCodec.RATE
	for v in buf:
		_h0 = _h1
		_h1 = _h2
		_h2 = _h3
		_h3 = (v.x + v.y) * 0.5
		_dec_phase -= 1.0
		while _dec_phase <= 0.0:
			var t := 1.0 + _dec_phase
			_dec_phase += passo
			var a := (_h3 - _h2 - _h0 + _h1)
			_voice_acc.append(macio((a * t * t * t + (_h0 - _h1 - a) * t * t + (_h2 - _h0) * t + _h1) * mic_gain))
	if not talking:   # calado: guarda só os últimos 0,12 s, para não cortar o começo da próxima palavra
		if _falava:
			_falava = false
			if bichos_ouvem:
				ouvido.calou()
		if _voice_acc.size() > PRE_ROLL:
			if bichos_ouvem:
				_antes.append_array(_voice_acc.slice(0, -PRE_ROLL))
				if _antes.size() > OUVE_ANTES:
					_antes = _antes.slice(-OUVE_ANTES)
			_voice_acc = _voice_acc.slice(-PRE_ROLL)
		return
	if not _falava:   # começou agora: entra suave
		if bichos_ouvem:
			ouvido.junta(_antes)
		_antes = PackedFloat32Array()
		for i in mini(240, _voice_acc.size()):
			_voice_acc[i] *= i / 240.0
	_falava = true
	while _voice_acc.size() >= VoiceCodec.ENTRADA:
		if bichos_ouvem:
			ouvido.junta(_voice_acc.slice(VoiceCodec.AQUECE, VoiceCodec.AQUECE + VoiceCodec.PEDACO))
		_send_chunk(VoiceCodec.encode(_voice_acc.slice(0, VoiceCodec.ENTRADA), voice_sent))
		_voice_acc = _voice_acc.slice(VoiceCodec.PEDACO)


func _send_chunk(data: PackedByteArray) -> void:
	voice_sent += 1
	voice_chunk.emit(data)
	if voice_loopback:
		if _eco == null:
			_eco = preload("res://scripts/voice_out.gd").new()
			_eco.plano = true
			add_child(_eco)
		_eco.push(data, 1.0)


## Teste interno ("-- --fake-voice"): um tom de 440 Hz no lugar do microfone, 40 ms por vez.
func _fake_voice_tick(delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if _fake_t == 0.0:
		_fake_t = now
	while now - _fake_t >= 0.04:
		_fake_t += 0.04
		var buf := PackedFloat32Array()
		buf.resize(VoiceCodec.ENTRADA)
		for i in VoiceCodec.ENTRADA:
			buf[i] = 0.3 * sin(TAU * 440.0 * (voice_sent * VoiceCodec.PEDACO + i) / VoiceCodec.RATE)
		talking = true
		_send_chunk(VoiceCodec.encode(buf, voice_sent))


func player_volume(name: String) -> float:
	if player_muted.get(name, false):
		return 0.0
	return float(player_volumes.get(name, 1.0))

## Escolhe o fone (saída) e o microfone (entrada). Se o aparelho salvo sumiu, volta ao padrão.
func apply_devices() -> void:
	var outs := AudioServer.get_output_device_list()
	var od: String = output_device if outs.has(output_device) else "Default"
	if AudioServer.output_device != od:   # trocar (mesmo pelo mesmo) reinicia o som e dá estalo
		AudioServer.output_device = od
	var ins := AudioServer.get_input_device_list()
	var idv: String = input_device if ins.has(input_device) else "Default"
	if AudioServer.input_device != idv:
		AudioServer.input_device = idv

## F11 (ou Alt+Enter) em qualquer tela: alterna janela ↔ tela cheia.
## Nome em cima da cabeça: liga e desliga na hora, no salão e nas mesas (camada 0 = nenhuma câmera desenha).
func nomes(on: bool) -> void:
	mostra_nomes = on
	for l in get_tree().get_nodes_in_group("nomes"):
		l.layers = int(on and not fala_no_chat)


## Nome e fala em cima da cabeça, ou no chat do canto e embaixo da tela.
func onde_fala(no_chat: bool) -> void:
	fala_no_chat = no_chat
	nomes(mostra_nomes)


func _teclas_mic() -> int:
	return preload("res://scripts/teclas.gd").atual(KEY_Z)


## O microfone pode mandar a voz agora?
func mic_aberto() -> bool:
	return voice_chat and (_segura_mic if modo_mic == 1 else not mudo)


func _tecla_mic() -> void:
	if _segura_mic and (not Input.is_key_pressed(_teclas_mic() as Key) or not get_window().has_focus()):
		_segura_mic = false
	var cena := get_tree().current_scene
	# o salão já tem o microfone dele no canto
	var mostra: bool = voice_chat and cena != null and not cena.scene_file_path.ends_with("lobby.tscn") and (Net.is_client() or Net.is_host() and not multiplayer.get_peers().is_empty())
	if _mic_aviso == null:
		if not mostra:
			return
		_mic_aviso = preload("res://scripts/ui/mic_aviso.gd").new()
		add_child(_mic_aviso)
	_mic_aviso.visible = mostra


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and voice_chat and int(event.keycode) == _teclas_mic() and not event.ctrl_pressed:
		if modo_mic == 1:
			_segura_mic = true
		else:
			mudo = not mudo
			Net.toast("Microfone mutado" if mudo else "Microfone aberto", 1.2)
		return
	if not event is InputEventKey or not event.pressed or event.echo or get_tree().get_first_node_in_group("nomes") == null:
		return
	var cena := get_tree().current_scene
	if preload("res://scripts/teclas.gd").de(event, "salao" if cena != null and cena.scene_file_path.ends_with("lobby.tscn") else "mesa") == KEY_N:
		nomes(not mostra_nomes)
		save_settings()
		Net.toast("Nomes ligados" if mostra_nomes else "Nomes escondidos", 1.4)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F11 or (event.keycode == KEY_ENTER and event.alt_pressed):
			window_mode = 0 if window_mode != 0 else 1
			apply()
			get_viewport().set_input_as_handled()
