## Lobby do POR-CARIA: um salão para andar com as mesas dentro.
## WASD anda, mouse olha, Shift corre, V troca 1ª/3ª pessoa, E perto de uma mesa entra no jogo.
## Cenário: piso de madeira em chevron, cortinas vermelhas, bar com bebidas, poltronas,
## luminárias de pé, estátua, jukebox e luz volumétrica em cima das mesas.
extends Node3D
const Luz := preload("res://scripts/luz.gd")
const Relogio := preload("res://scripts/relogio_rede.gd")
const Teclas := preload("res://scripts/teclas.gd")

const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const Jukebox := preload("res://scripts/jukebox.gd")
const Moveis := preload("res://scripts/moveis.gd")
const OptionsMenu := preload("res://scripts/ui/options_menu.gd")
const Npc := preload("res://scripts/lobby_npc.gd")
const Mat := preload("res://scripts/materiais.gd")
const Fala := preload("res://scripts/fala.gd")
const Pistola := preload("res://scripts/pistola.gd")
const ArmaMao := preload("res://scripts/arma_mao.gd")
const ARMAS := ["pistola", "escopeta"]
const Bebida := preload("res://scripts/bebida.gd")
const Brinquedos := preload("res://scripts/brinquedos.gd")
const Casa := preload("res://scripts/casa.gd")
## Inventário: o que dá para segurar na mão (1 a 8; Tab abre a mochila: mochila.gd).
const ITEMS := [["", "✋", "Mãos", "Mãos livres."],
	["pistola", "🔫", "Pistola de pólvora", "Pinta o alvo de pólvora: ele cai e levanta em 3 s."],
	["escopeta", "💥", "Espingarda de 2 canos", "Dois tiros de pólvora que se espalham; recarrega sozinha (ou R)."],
	["celular", "📱", "Celular", "Liga e escreve para amigos e bichos. Tem câmera, Blocos e Cobrinha."],
	["instrumentos", "🎸", "Instrumentos", "Violão, keytar, bateria, sopros: segure e escolha na rodinha."],
	["filmadora", "🎥", "Filmadora", "Grava clipes de até 1 minuto, com som. Passe na televisão da sala de música para todos."]]
const RodaInstr := preload("res://scripts/roda_instr.gd")
const Celular := preload("res://scripts/celular.gd")
const Instrumentos := preload("res://scripts/instrumentos.gd")
const Sfx := preload("res://scripts/sfx.gd")
const RodaEmotes := preload("res://scripts/roda_emotes.gd")
const EMOTE_TABS := RodaEmotes.ABAS
const GAME_SCENE := "res://scenes/main.tscn"
const DOMINO_SCENE := "res://scenes/domino.tscn"

const ROOM := Vector2(30.0, 22.0)
const WALK := 2.6
const RUN := 5.0
const EYE := 1.1
const Medidas := preload("res://scripts/medidas.gd")
const TETO := 5.25                   # pé-direito do cassino (no tamanho antigo: 4,2 m de verdade)
const SUBIU := TETO / 4.2            # cortinas e colunas foram modeladas para 4,2
const SET := 0.8   # o cenário todo é construído em tamanho antigo e encolhido para a escala dos bonecos chibi

var player: CharacterBody3D
var toon: Node3D
var cam_pivot: Node3D
var camera: Camera3D
var spring: SpringArm3D
var third := false
var vista := 0            # 0 = nos olhos, 1 = ombro, 2 = centralizada
var _longe := 3.2         # distância da câmera de fora
var mirando := 0.0        # 0 a 1: arma no olho (botão direito)
var _abre_mira := 0.0
var _mira_foto := false
var cruz: Control
const FOV := 72.0
var yaw := 0.0
var pitch := -0.15
var _aponta_cd := 0
var garcons: Node3D             # garcons.gd
var camada: CanvasLayer         # onde ficam os painéis
var ordens: Control             # painel de pedidos aos bichos (tecla F)
var mapa: Control               # "Ir para..." (tecla M)
var tables: Array = []          # [{pos, game, name}]
var seats: Array = []           # assentos do salão: {pos (mundo, altura do boneco sentado), yaw, out (onde levanta), table, who}
var my_seat: Dictionary = {}     # onde eu estou sentado (vazio = em pé)
var hint: Label
var status: Label
var options: PanelContainer
var ambiente: Environment
var nome_baixo: Label
var pause_panel: PanelContainer
var npcs: Array = []
var held: Node3D = null            # garrafa/copo (meta "tipo", "goles") ou dardo (tipo -1) na mão direita
var bottles: Array = []            # garrafas da estante e copos do balcão (bebida.gd)
var toys: Node3D                   # brinquedos.gd
var armario: Control = null        # personalização aberta pelo guarda-roupa
var casa: Node3D                   # casa.gd: as outras salas
var cel: Node                      # celular.gd
var filma: Node                    # filmadora.gd
var russa: Node3D                # roleta_russa.gd
var estande: Node3D              # tiro_alvo.gd
var parque: Node3D               # parque.gd: maquininhas e balcão de prêmios
var coisas: Node3D               # coisas.gd: frutas, copos e pelúcias
var som: Node                    # acustica.gd: voz e barulho abafados por distância, porta e parede
var instr: Node3D                  # instrumentos.gd: piano e instrumentos
var _drink_cd := 0.0
var _reach := [0.62, 0.62]         # até onde cada mão livre está esticada (rodinha do mouse)
var _hand_l := Vector3.ZERO        # mãos livres suavizadas (posição a partir dos pés)
var _hand_r := Vector3.ZERO
var _clap_cd := 0.0
var _hic_t := 9.0
var _drunk_v := Vector3.ZERO
var item := ""                     # item na mão (ITEMS): "" = mãos livres
var arma: Node3D                   # pistola ou escopeta nas mãos do meu boneco (arma_mao.gd)
var _gun_cd := 0.0
var hotbar: HBoxContainer
var inv_panel: Control             # mochila.gd
var fita: Node                     # fita.gd
var livro: Node                    # livro.gd
var juke_tela: Control             # ui/jukebox_tela.gd
var roda_i: RodaInstr              # rodinha de instrumentos (segurar 5)
var wheel: RodaEmotes              # roda de emotes (segurar B)
const Passos := preload("res://scripts/passos.gd")
const SalasJogos := preload("res://scripts/casa_jogos.gd")
const BAR_AT := Vector3(-ROOM.x / 2 + 1.2, 0, -3.0)
# mundo em rede
var roster := {}          # host: {peer_id: [nome, visual]}
var npc_ids: Array = []
var eventos: Node                # coisas que acontecem do nada (bicho_eventos.gd)
var remotes := {}         # peer_id → {node, toon, target, yaw, emote}
var up_states := {}       # host: último estado de cada amigo
var _send_t := 0.0
var mic_icone: TextureRect
var _mic_silent := 0.0
var lobby_faces := {}      # peer_id → png do rosto desenhado (o host junta e manda para todos)
var stunned := false      # levou garrafada: caído no chão por uns segundos


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_environment()
	_room()
	_bar(BAR_AT)
	for t in [["poker", "Poker Texas Hold'em"], ["domino", "Dominó"], ["blackjack", "Blackjack (21)"], ["roulette", "Roleta"], ["cartada", "Cartada Maluca (até 8)"], ["sinuca", "Sinuca (1x1 ou 2x2)"], ["donos", "Donos da Praça (até 6)"], ["pavio", "Pavio Curto (até 4)"]]:
		_table_spot(SalasJogos.mesa(t[0]) / SET, t[0], t[1])   # cada jogo na sua sala (casa_jogos.gd)
	tables.append({"pos": SalasJogos.mesa("arena") / SET, "game": "arena", "name": "Mata-mata"})   # a entrada é a cripta da praça
	_decor()
	_shrink_scenery()
	for d in bottles:
		d.pos *= SET
	toys = Brinquedos.new()
	add_child(toys)
	toys.setup(self)
	casa = Casa.new()
	casa.name = "Casa"
	add_child(casa)
	_player()
	casa.setup(self)
	eventos = preload("res://scripts/bicho_eventos.gd").new()
	eventos.lobby = self
	add_child(eventos)
	som = preload("res://scripts/acustica.gd").new()
	add_child(som)
	som.setup(self)
	instr = Instrumentos.new()
	instr.process_priority = -10   # as mãos são decididas antes de os bonecos se mexerem
	add_child(instr)
	instr.setup(self)
	russa = preload("res://scripts/roleta_russa.gd").new()
	russa.process_priority = -8
	add_child(russa)
	russa.setup(self)
	estande = preload("res://scripts/tiro_alvo.gd").new()
	add_child(estande)
	estande.setup(self)
	coisas = preload("res://scripts/coisas.gd").new()
	add_child(coisas)
	coisas.setup(self)
	parque = preload("res://scripts/parque.gd").new()
	add_child(parque)
	parque.setup(self)
	cel = Celular.new()
	cel.process_priority = -9
	add_child(cel)
	cel.setup(self)
	garcons = preload("res://scripts/garcons.gd").new()
	add_child(garcons)
	garcons.setup(self)
	for c in casa.salas_jogos.rodas:   # as rodas do salão (casa_jogos.gd) e o sofá da direita
		garcons.mesas.append({"c": c, "y": 0.695 * Medidas.fator("rest_mesa") if absf(c.z) > 2.0 else 0.427 * Medidas.fator("mesinha"), "r": 0.34 if absf(c.z) > 2.0 else 0.27})
	garcons.mesas.append({"c": Vector3(ROOM.x / 2 - 3.0, 0, 0.5) * SET, "y": 0.427 * Medidas.fator("mesinha"), "r": 0.27, "ate": 1.7})
	filma = preload("res://scripts/filmadora.gd").new()
	filma.process_priority = -7   # antes do boneco: senão a mão corre atrás da filmadora com um quadro de atraso
	add_child(filma)
	filma.setup(self)
	fita = preload("res://scripts/fita.gd").new()
	add_child(fita)
	fita.setup(self)
	livro = preload("res://scripts/livro.gd").new()
	add_child(livro)
	var leve := preload("res://scripts/leve.gd")
	leve.malhas(self, 0.24, 22.0)
	leve.luzes(self)
	_hud()
	_net_setup()
	Net.after(self, 2.0, Net.adianta_cenas)
	var args := OS.get_cmdline_user_args()
	if args.has("--ask-table") and Net.is_client():   # teste: pede a mesa de poker
		await get_tree().create_timer(3.0).timeout
		Net.lobby_event_send("table", ["poker"])
		return
	var idx := args.find("--shot")
	if idx != -1 and idx + 1 < args.size():
		if args.has("--baixo"):   # teste: olhando para a própria barriga
			Net.after(self, 1.0, func(): pitch = float(args[args.find("--baixo") + 1]))
		if args.has("--third"):
			_poe_vista(1)
		if args.has("--centro"):
			_poe_vista(2)
		if args.has("--foto"):   # teste: --foto <pasta> [selfie]
			Settings.pasta_fotos = args[args.find("--foto") + 1]
			_equip("celular")
			cel._vai("camera")
			cel.foto.selfie = args.has("--selfie")
			Net.after(self, 1.8, cel.foto.clica)
		if args.has("--mapa"):
			mapa.abre()
		var at := args.find("--at")   # teste: --at x,z,yaw_graus
		if at != -1:
			var v := args[at + 1].split(",")
			player.position = Vector3(float(v[0]), 0.05, float(v[1]))
			yaw = deg_to_rad(float(v[2]))
			pitch = -0.1
			cam_pivot.rotation = Vector3(pitch, yaw, 0)
		if args.has("--sit"):   # teste: senta no assento mais perto e olha de volta para a câmera
			await get_tree().physics_frame
			_toggle_sit()
			print("SENTOU: ", not my_seat.is_empty())
			yaw = (my_seat.yaw if not my_seat.is_empty() else yaw) + PI / 2
			pitch = -0.3
			cam_pivot.rotation = Vector3(pitch, yaw, 0)
		if args.has("--emote"):   # teste: dança/emote antes da foto
			toon.play_emote(args[args.find("--emote") + 1])
		if args.has("--item"):
			_equip(args[args.find("--item") + 1])
			_mira_foto = args.has("--mira")
		if args.has("--cel"):   # teste: abre uma página do celular
			_equip("celular")
			await get_tree().create_timer(0.6).timeout
			match args[args.find("--cel") + 1]:
				"blocos": cel._novo_blocos()
				"cobrinha": cel._nova_cobra()
				"liga": cel.liga("capivara")
				"conversa":
					cel._vai("conversa")
					cel.com = "capivara"
					cel.escreve("capivara", "Oi, tudo bem?")
				var pg: cel._vai(pg)
		if args.has("--toca"):   # teste: notas apertadas (ex.: 48,60,64,67)
			for nt in args[args.find("--toca") + 1].split(","):
				instr.toca(0, instr.meu(), int(nt), 0.7)
		if args.has("--bicho-piano"):
			for g in casa.programas:
				if g.tipo == "piano":
					npcs[0].prog = g
					g["quem"] = npcs[0]
					npcs[0].intent = "casa"
					npcs[0]._arrived = true
					npcs[0]._usa_programa()
		if args.has("--juke"):
			juke_tela.abre()
		if args.has("--mochila"):
			_toggle_inventory()
		if args.has("--rodai"):   # teste: roda de instrumentos
			roda_i.abre()
			roda_i._vec = Vector2(80, 30)
			roda_i._pinta()
		if args.has("--wheel"):   # teste: roda aberta numa aba
			wheel.aba = int(args[args.find("--wheel") + 1])
			wheel.enche()
			wheel.abre()
		print("TTS voz: '", "gravada", "'")
		if args.has("--fxtest"):
			if args.has("--fx1"): _gun_fx(player.global_position + Vector3(0, 1, -1), player.global_position + Vector3(0, 1, -4), false)
			if args.has("--fx2"): npcs[0].toon.scorch(3.6)
			if args.has("--fx3"): Sfx.bang()
		if args.has("--icons"):
			await _make_icons()
		if args.has("--gunpeer"):   # teste em rede: atira no primeiro amigo
			_equip("pistola")
			for _k in 600:
				if not remotes.is_empty():
					break
				await get_tree().process_frame
			await get_tree().create_timer(2.0).timeout
			if not remotes.is_empty():
				var rn: Node3D = remotes.values()[0].node
				var to := rn.global_position + Vector3(0, 0.8, 0) - camera.global_position
				yaw = atan2(-to.x, -to.z)
				pitch = atan2(to.y, Vector2(to.x, to.z).length())
				cam_pivot.rotation = Vector3(pitch, yaw, 0)
				for _k in 3:
					await get_tree().physics_frame
				_fire()
				print("ATIREI NO AMIGO")
				await get_tree().create_timer(0.8).timeout
		if args.has("--gun"):   # teste: pega a pistola e atira no bicho mais perto
			_equip("pistola")
			if args.has("--draw"):
				await get_tree().create_timer(0.22).timeout
				get_viewport().get_texture().get_image().save_png("G:/jogos/GODOT/prints/saca.png")
			await get_tree().create_timer(1.0).timeout
			var best: Node3D = null
			for n in npcs:
				if best == null or n.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position):
					best = n
			if best != null:
				for n in npcs:
					n.set_physics_process(false)
					if n != best:
						n.global_position = Vector3(n.global_position.x, 0.05, 6.0)
				best.global_position = player.global_position + Vector3(-0.8, 0, -2.4)
				var to := best.global_position + Vector3(0, 0.8, 0) - camera.global_position
				yaw = atan2(-to.x, -to.z)
				pitch = atan2(to.y, Vector2(to.x, to.z).length())
				cam_pivot.rotation = Vector3(pitch, yaw, 0)
				for _k in 3:
					await get_tree().physics_frame
				_fire()
				await get_tree().create_timer(0.07).timeout
				get_viewport().get_texture().get_image().save_png("G:/jogos/GODOT/prints/coice.png")
				print("ATIROU em ", best.toon.look.get("name", "?"), " scorch=", not best.toon._scorched.is_empty(), " caiu=", best.down)
				await get_tree().create_timer(0.9).timeout
		if args.has("--biches"):   # teste: gera áudios da língua de bicho
			var t0 := Time.get_ticks_msec()
			var w := Fala.biches("Bora uma partidinha? Prometo não chorar dessa vez.", 1.45, "coaxo")
			print("BICHES %.2f s em %d ms" % [w.get_length(), Time.get_ticks_msec() - t0])
			w.save_to_wav("G:/jogos/GODOT/prints/biches_agudo.wav")
			Fala.biches("Eu não perco, eu só ganho devagar.", 0.6, "buldogue").save_to_wav("G:/jogos/GODOT/prints/biches_grave.wav")
		var frames := 150 if Net.is_client() else 30
		if args.has("--wait"):   # teste: deixa os bichos fazerem as coisas deles antes da foto
			frames = int(args[args.find("--wait") + 1]) * 60
		for _f in frames:
			await get_tree().process_frame
			if args.has("--wait") and _f % 300 == 0:
				var st: Array = []
				for n in npcs:
					st.append("%s=%s" % [n.toon.get_meta("id", n.name), n.intent])
				print("bichos: ", st)
		if args.has("--pause"):
			pause_panel.visible = true
			for _f in 5:
				await get_tree().process_frame
		if args.has("--emote"):
			toon.play_emote(args[args.find("--emote") + 1])
			for _f in 30:
				await get_tree().process_frame
		if args.has("--arms"):
			toon.arm_pose = [1, 2]
			set_physics_process(false)
			for _f in 30:
				await get_tree().process_frame
		if args.has("--drunk"):   # teste: bêbado
			Bebida.definir(float(args[args.find("--drunk") + 1]))
			for _f in 20:
				await get_tree().process_frame
		if args.has("--hold"):   # teste: segura uma garrafa (e --sip no meio do gole)
			_hold(Bebida.garrafa(int(args[args.find("--hold") + 1])))
			for _f in 40:
				await get_tree().process_frame
			if args.has("--sip"):
				_drink()
				for _f in 30:
					await get_tree().process_frame
		if args.has("--keys"):   # teste: teclas apertadas (ex.: Q,E)
			for kn in args[args.find("--keys") + 1].split(","):
				var ev := InputEventKey.new()
				ev.keycode = OS.find_keycode_from_string(kn)
				ev.physical_keycode = ev.keycode
				ev.pressed = true
				Input.parse_input_event(ev)
			for _f in 50:
				await get_tree().process_frame
		if args.has("--pega"):   # teste: segura um brinquedo
			toys.grab(int(args[args.find("--pega") + 1]))
			for _f in 40:
				await get_tree().process_frame
		if args.has("--perto"):   # teste: bicho na minha frente
			npcs[0].global_position = player.global_position - Basis(Vector3.UP, yaw).z * 0.95
			npcs[0].party(9.0)
			npcs[0].toon.stop_emote()
			npcs[0].toon.rotation.y = yaw + PI
			for _f in 25:
				await get_tree().process_frame
		if args.has("--botao"):
			toys.button_effect(int(args[args.find("--botao") + 1]))
			await get_tree().create_timer(2.4).timeout
		if args.has("--caca"):
			toys.spin(1, [0, 0, 0], true)
			await get_tree().create_timer(3.3).timeout
		if args.has("--hitme"):   # teste: eu levo uma garrafada
			_knock_me(Vector3(4, 0, -4))
			for _f in 40:
				await get_tree().process_frame
		if args.has("--throw") and not npcs.is_empty():   # teste: joga uma garrafa no bicho mais perto e fotografa a queda
			var n: Node3D = npcs[0]
			n.global_position = player.global_position + Vector3(0, 0, -3)
			_hold(Bebida.garrafa(3))
			player.global_position = n.global_position + Vector3(0, 0, 3)
			yaw = 0.0
			pitch = -0.2
			cam_pivot.rotation = Vector3(pitch, yaw, 0)
			await get_tree().physics_frame
			_throw_bottle()
			print("alvo ", n.name, " em ", n.global_position, " jogador ", player.global_position)
			for _f in 40:
				await get_tree().physics_frame
			print("caiu? ", n.down, " toon em ", n.toon.global_position)
		get_viewport().get_texture().get_image().save_png(args[idx + 1])
		get_tree().quit()


# ---------------------------------------------------------------- ambiente e luz

func _environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.015, 0.02)
	Luz.ambiente(env, Color(1.0, 0.89, 0.78), Color(0.56, 0.46, 0.39), Color(0.6, 0.47, 0.37), 1.0)
	env.volumetric_fog_enabled = true     # o "feixe" de luz em cima das mesas
	env.volumetric_fog_density = 0.025
	env.volumetric_fog_albedo = Color(1, 0.92, 0.8)
	env.volumetric_fog_length = 24.0
	Luz.cantos(env)
	we.environment = env
	ambiente = env
	add_child(we)
	for p in [Vector3(-8, 3.6, 4), Vector3(8, 3.6, 4), Vector3(0, 3.6, -7), Vector3(0, 3.6, 7), Vector3(-8, 3.6, -5), Vector3(8, 3.6, -5)]:   # luz geral fraca e quente
		var ol := OmniLight3D.new()
		ol.position = p
		ol.light_color = Color(1, 0.75, 0.55)
		ol.light_energy = 0.95
		ol.omni_range = 11.0
		ol.omni_attenuation = 0.7
		Luz.macia(ol, 0.05)
		ol.light_volumetric_fog_energy = 0.0
		add_child(ol)


func _mat(c: Color, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func _box(size: Vector3, pos: Vector3, m: Material, solid := false, rot := Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	add_child(mi)
	if solid:
		_collider(size, pos, rot)
	return mi


func _cyl(r: float, h: float, pos: Vector3, m: Material, top := -1.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = r if top < 0 else top
	mesh.bottom_radius = r
	mesh.height = h
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	add_child(mi)
	return mi


func _ball(r: float, pos: Vector3, m: Material, sc := Vector3.ONE) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.scale = sc
	add_child(mi)
	return mi


## Cortina com uma barreira que só a câmera de fora sente (camada 16): sem ela a câmera entrava no pano e a tela ficava vermelha.
func _cortina(onde: Vector3, giro: float, esc: Vector3) -> void:
	_model("cortina", onde, giro).scale = esc
	_collider(Vector3(4.0 * esc.x, 4.2 * SUBIU, 0.5) if giro != PI / 2 else Vector3(0.5, 4.2 * SUBIU, 4.0 * esc.x), onde + Vector3(0, 2.1 * SUBIU, 0)).collision_layer = 16


func _collider(size: Vector3, pos: Vector3, rot := Vector3.ZERO) -> StaticBody3D:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	body.add_child(cs)
	body.position = pos
	body.rotation_degrees = rot
	add_child(body)
	return body


## Material das texturas com relevo (tools/gerar_pisos.py), repetido em x e y.
func _relevo(nome: String, vezes: Vector2, rugoso: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/casa/%s.png" % nome)
	m.normal_enabled = true
	m.normal_texture = load("res://assets/casa/%s_n.png" % nome)
	m.uv1_scale = Vector3(vezes.x, vezes.y, 1)
	m.roughness = rugoso
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _chao(tam: Vector2, em: Vector3, m: Material, giro := 0.0) -> void:
	var p := PlaneMesh.new()
	p.size = tam
	var mi := MeshInstance3D.new()
	mi.mesh = p
	mi.material_override = m
	mi.position = em
	mi.rotation.y = giro
	add_child(mi)


func _room() -> void:
	# taco em espinha de peixe, encerado, com uma faixa de marchetaria correndo em volta
	var taco := _relevo("taco", ROOM / 2.5, 0.38)
	taco.clearcoat_enabled = true
	taco.clearcoat = 0.4
	taco.clearcoat_roughness = 0.22
	_chao(ROOM, Vector3.ZERO, taco)
	var fx := 0.62                                  # largura da faixa
	var dx := ROOM.x / 2 - 1.05
	var dz := ROOM.y / 2 - 1.05
	for lado in [[dx * 2, Vector3(0, 0.004, dz), 0.0], [dx * 2, Vector3(0, 0.004, -dz), PI], [dz * 2, Vector3(dx, 0.004, 0), PI / 2], [dz * 2, Vector3(-dx, 0.004, 0), -PI / 2]]:
		_chao(Vector2(lado[0] - fx, fx), lado[1], _relevo("faixa", Vector2(roundf((lado[0] - fx) / fx / 2.0), 1), 0.38), lado[2])
	for k in 4:
		_chao(Vector2(fx, fx), Vector3(dx if k % 2 == 0 else -dx, 0.004, dz if k < 2 else -dz), _relevo("canto", Vector2.ONE, 0.38))
	_collider(Vector3(ROOM.x, 0.2, ROOM.y), Vector3(0, -0.1, 0))
	# paredes escuras com cortinas vermelhas de veludo
	var wall := _mat(Color(0.12, 0.06, 0.06))
	var h := TETO
	var vao := Casa.PORTA_H / SET   # vãos das portas para as outras salas
	for lado in [[ROOM.y / 2, [[-7.5, 1.5], [7.5, 1.2], [99.0, 0.0]]], [-ROOM.y / 2, [[0.0, 3.4], [99.0, 0.0]]]]:   # frente: faroeste e porão; fundo: a praça dos jogos
		vao = (Casa.PORTA_H if lado[0] > 0.0 else Casa.ARCO_H) / SET
		var de := -ROOM.x / 2
		for v in lado[1]:
			var ate := minf((v[0] - v[1] / 2.0) / SET, ROOM.x / 2)
			_box(Vector3(ate - de, h, 0.2), Vector3((de + ate) / 2, h / 2, lado[0]), wall, true)
			if v[1] > 0.0:
				_box(Vector3(v[1] / SET, h - vao, 0.2), Vector3(v[0] / SET, (h + vao) / 2, lado[0]), wall)
			de = (v[0] + v[1] / 2.0) / SET
	vao = Casa.PORTA_H / SET
	_box(Vector3(0.2, h, ROOM.y), Vector3(-ROOM.x / 2, h / 2, 0), wall, true)
	var z0 := (3.52 - 0.75) / SET   # parede da direita: sala de música
	var z1 := (3.52 + 0.75) / SET
	_box(Vector3(0.2, h, z0 + ROOM.y / 2), Vector3(ROOM.x / 2, h / 2, (z0 - ROOM.y / 2) / 2), wall, true)
	_box(Vector3(0.2, h, ROOM.y / 2 - z1), Vector3(ROOM.x / 2, h / 2, (z1 + ROOM.y / 2) / 2), wall, true)
	_box(Vector3(0.2, h - vao, z1 - z0), Vector3(ROOM.x / 2, (h + vao) / 2, (z0 + z1) / 2), wall)
	_box(Vector3(ROOM.x, 0.2, ROOM.y), Vector3(0, h, 0), _mat(Color(0.06, 0.03, 0.03)))
	var forro := MeshInstance3D.new()   # caixotões de madeira com friso dourado
	var fq := QuadMesh.new()
	fq.size = ROOM
	forro.mesh = fq
	var fm := _relevo("teto_salao", Vector2(12, 10), 0.6)
	fm.emission_enabled = true          # a luz dos lustres rebatida
	fm.emission_texture = fm.albedo_texture
	fm.emission_energy_multiplier = 0.3
	forro.material_override = fm
	forro.position = Vector3(0, h - 0.102, 0)
	forro.rotation.x = PI / 2
	add_child(forro)
	# cortinas de veludo (modelo do Blender com dobras de pano), viradas para dentro do salão
	var nx := int(ROOM.x / 3.7)
	for k in nx:   # parede do fundo e da frente
		var x := -ROOM.x / 2 + ROOM.x / nx * (k + 0.5)
		if absf(x) > 3.0:   # no meio fica a passagem para a praça
			_cortina(Vector3(x, 0, -ROOM.y / 2 + 0.2), PI, Vector3(ROOM.x / nx / 4.0 * 1.06, SUBIU, 1))
		if k in [1, nx - 2]:   # aqui ficam as portas
			continue
		_cortina(Vector3(x, 0, ROOM.y / 2 - 0.2), 0.0, Vector3(ROOM.x / nx / 4.0 * 1.06, SUBIU, 1))
	var nz := int(ROOM.y / 4.0)
	for k in nz:   # parede da direita
		var z := -ROOM.y / 2 + ROOM.y / nz * (k + 0.5)
		if k == 3:
			continue
		_cortina(Vector3(ROOM.x / 2 - 0.2, 0, z), PI / 2, Vector3(ROOM.y / nz / 4.0 * 1.06, SUBIU, 1))
	# parede do bar (esquerda): lambri de madeira com filete de latão, em vez de cortina
	var panel := Mat.wood(Color(0.26, 0.11, 0.05))
	_box(Vector3(0.08, 1.2, ROOM.y), Vector3(-ROOM.x / 2 + 0.14, 0.6, 0), panel)
	_box(Vector3(0.05, 0.04, ROOM.y), Vector3(-ROOM.x / 2 + 0.2, 1.22, 0), Mat.brass(Color(0.85, 0.62, 0.25)))
	for k in int(ROOM.y / 1.4):   # almofadas do lambri
		_box(Vector3(0.04, 0.8, 1.1), Vector3(-ROOM.x / 2 + 0.19, 0.6, -ROOM.y / 2 + 0.7 + k * 1.4), panel)
	var damask := Mat.velvet(Color(0.3, 0.07, 0.07))   # parede de tecido acima do lambri
	_box(Vector3(0.04, h - 1.25, ROOM.y), Vector3(-ROOM.x / 2 + 0.12, 1.25 + (h - 1.25) / 2, 0), damask)
	# sanca dourada lá em cima e vigas de madeira no teto
	var crown := Mat.brass(Color(0.75, 0.55, 0.2))
	_box(Vector3(ROOM.x, 0.18, 0.18), Vector3(0, h - 0.1, -ROOM.y / 2 + 0.15), crown)
	_box(Vector3(ROOM.x, 0.18, 0.18), Vector3(0, h - 0.1, ROOM.y / 2 - 0.15), crown)
	_box(Vector3(0.18, 0.18, ROOM.y), Vector3(-ROOM.x / 2 + 0.15, h - 0.1, 0), crown)
	_box(Vector3(0.18, 0.18, ROOM.y), Vector3(ROOM.x / 2 - 0.15, h - 0.1, 0), crown)
	var beam := Mat.wood(Color(0.2, 0.09, 0.04))
	for k in range(1, int(ROOM.x / 5.0)):
		_box(Vector3(0.3, 0.25, ROOM.y), Vector3(-ROOM.x / 2 + k * 5.0, h - 0.13, 0), beam)
	for k in range(1, int(ROOM.y / 5.0) + 1):
		_box(Vector3(ROOM.x, 0.2, 0.25), Vector3(0, h - 0.11, -ROOM.y / 2 + k * ROOM.y / (int(ROOM.y / 5.0) + 1)), beam)	# rodapé dourado
	var gold := _mat(Color(0.75, 0.55, 0.2), 0.35, 0.8)
	for lado in [-1.0, 1.0]:
		_box(Vector3(5.6, 0.12, 0.05), Vector3(lado * 5.2, 0.06, -ROOM.y / 2 + 0.45), gold)
	_box(Vector3(16.0, 0.12, 0.05), Vector3(0, 0.06, ROOM.y / 2 - 0.45), gold)


## Modelo feito no Blender (tools/blender_mobilia.py), com sombra.
## Põe tudo o que foi construído até agora (sala, bar, mesas, enfeites) num nó encolhido.
func _shrink_scenery() -> void:
	var set_root := Node3D.new()
	set_root.name = "Cenario"
	set_root.scale = Vector3.ONE * SET
	var luzes_: Array = []
	for t in tables:   # cada mesa num nó só dela, para ir para a sala do jogo
		var j := Node3D.new()
		j.name = "Jogo_" + str(t.game)
		j.scale = Vector3.ONE * SET
		add_child(j)
	for c in get_children():
		if c is Node3D and not str(c.name).begins_with("Jogo_"):
			c.reparent(get_node("Jogo_" + str(c.get_meta("jogo"))) if c.has_meta("jogo") else set_root, false)
	add_child(set_root)
	for t in tables:
		luzes_.append_array(get_node("Jogo_" + str(t.game)).find_children("*", "Light3D", true, false))
	luzes_.append_array(set_root.find_children("*", "Light3D", true, false))
	for l in luzes_:   # luzes não encolhem sozinhas
		if l is OmniLight3D:
			l.omni_range *= SET
		elif l is SpotLight3D:
			l.spot_range *= SET


## Mesa de sinuca do salão (só enfeite + lugar para apertar F): feltro, tabelas, madeira e bolinhas.
func _pool_table(pos: Vector3) -> void:
	_model("sinuca_mesa", pos + Vector3(0, 0.6, 0))   # a mesma mesa do jogo (tools/blender_sinuca.py)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Moveis.leg(self, 0.385, 0.24, pos + Vector3(sx * 1.16, 0, sz * 0.6))
	_collider(Vector3(2.8, 0.68, 1.7), pos + Vector3(0, 0.34, 0))

	var cols := [Color(0.98, 0.8, 0.1), Color(0.1, 0.3, 0.85), Color(0.85, 0.12, 0.1), Color(0.05, 0.05, 0.06), Color(0.1, 0.55, 0.25), Color(0.98, 0.5, 0.1)]
	for k in cols.size():
		var s := SphereMesh.new()
		s.radius = 0.028
		s.height = 0.056
		var mi := MeshInstance3D.new()
		mi.mesh = s
		mi.material_override = _mat(cols[k])
		mi.position = Vector3(pos.x + 0.45 + (k % 3) * 0.05, 0.638, pos.z + (k / 3 - 0.5) * 0.06 + (k % 3) * 0.02)
		add_child(mi)
	var cue := SphereMesh.new()
	cue.radius = 0.028
	cue.height = 0.056
	var cb := MeshInstance3D.new()
	cb.mesh = cue
	cb.material_override = _mat(Color(0.97, 0.96, 0.9))
	cb.position = Vector3(pos.x - 0.55, 0.638, pos.z)
	add_child(cb)


## Textura de roda de roleta (fatias vermelhas e pretas) para o enfeite do salão.
func _roulette_tex() -> ImageTexture:
	var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
	for y in 128:
		for x in 128:
			var d := Vector2(x - 64, y - 64)
			var k := int(floor((d.angle() + PI) / TAU * 37.0))
			var c := Color(0.45, 0.25, 0.1)
			if d.length() < 22:
				c = Color(0.85, 0.65, 0.25)
			elif d.length() < 60:
				c = Color(0.1, 0.5, 0.2) if k == 0 else (Color(0.75, 0.08, 0.08) if k % 2 == 1 else Color(0.06, 0.06, 0.06))
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func _model(name: String, pos: Vector3, rot_y := 0.0, sc := 1.0) -> Node3D:
	var path := Medidas.arquivo(name)
	if not ResourceLoader.exists(path):
		return Node3D.new()
	var n: Node3D = (load(path) as PackedScene).instantiate()
	Mat.apply_to(n)   # feltro, madeira, veludo... com textura
	n.position = pos
	n.rotation.y = rot_y
	n.scale = Medidas.escala(name, sc)
	add_child(n)
	return n


func _bar(at: Vector3) -> void:
	_model("balcao", at + Vector3(0.8, 0, 0))
	_collider(Vector3(1.1, 0.9, 6.2), at + Vector3(0.8, 0.45, 0))
	# estante torneada com espelho, luz embutida e garrafas de verdade (tools/blender_bar.py); cada uma dá para pegar
	var est := _model("estante", at + Vector3(-0.56, 0, 0), -PI / 2)
	for mi in est.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).mesh
		for i in m.get_surface_count():
			var sm := m.surface_get_material(i) as BaseMaterial3D
			if sm == null:
				continue
			match sm.resource_name:
				"espelho":
					sm.metallic = 0.9
					sm.roughness = 0.12
				"luz":
					sm.emission_enabled = true
					sm.emission = sm.albedo_color
					sm.emission_energy_multiplier = 2.2
				"ouro":
					sm.metallic = 0.85
					sm.roughness = 0.25
	bottles = Bebida.estante(self, Transform3D(Basis(Vector3.UP, -PI / 2), at + Vector3(-0.56, 0, 0)))
	for spec in [[10, -2.1], [10, -1.85], [9, -0.55], [8, 0.5], [10, 1.5], [9, 1.75]]:   # copos servidos no balcão
		var g := Bebida.garrafa(spec[0])
		g.position = at + Vector3(0.95, Medidas.sobre("balcao", 1.13, 1.095), spec[1])
		g.scale = Vector3.ONE * 1.25
		g.rotation.y = PI / 2
		add_child(g)
		bottles.append({"pos": g.position, "tipo": spec[0], "node": g})
	var strip := OmniLight3D.new()
	strip.position = at + Vector3(-0.1, 2.3, 0)
	strip.light_color = Color(1.0, 0.6, 0.3)
	strip.light_energy = 1.5
	strip.omni_range = 4.5
	add_child(strip)
	for k in 5:
		_model("banqueta", at + Vector3(1.75, 0, -2.4 + k * 1.2))
		_collider(Vector3(0.36, 0.55, 0.36), at + Vector3(1.75, 0.275, -2.4 + k * 1.2))
		_seat(at + Vector3(1.75, 0, -2.4 + k * 1.2), -PI / 2, Vector3(0, 0, Medidas.FRENTE.banqueta / SET), true, "banqueta")


## Mesa com cadeiras, tapete redondo, pendente de vidro verde e feixe de luz volumétrico.
func _table_spot(pos: Vector3, game: String, title: String) -> void:
	var antes := get_child_count()
	if game != "pavio":
		_rug(pos, 2.1 if game == "domino" else 2.6)
	if game == "sinuca":
		_pool_table(pos)
	elif game == "domino":
		_model("mesa_domino", pos)
		_collider(Vector3(1.6, 0.6, 1.6), pos + Vector3(0, 0.3, 0))
	elif game == "blackjack":
		_model("mesa_blackjack", pos)
		_collider(Vector3(2.7, 0.6, 1.6), pos + Vector3(0, 0.3, 0.25))
	elif game == "roulette":
		var mr := Node3D.new()
		mr.position = pos
		mr.scale = Vector3(0.86, 0.86, 0.86)
		add_child(mr)
		preload("res://scripts/roulette/mesa.gd").monta(mr, Settings.FELT_COLORS[Settings.felt_color], true)
		_collider(Vector3(2.7, 0.6, 1.5), pos + Vector3(0, 0.3, 0))
	elif game == "cartada":
		_model("mesa_cartada", pos)
		_collider(Vector3(2.4, 0.6, 2.4), pos + Vector3(0, 0.3, 0))
	elif game == "donos":
		_model("donos_mesa", pos)
		_model("donos_tabuleiro", pos + Vector3(0, 0.76 * Medidas.fator("donos_mesa"), 0))
		_collider(Vector3(1.9, 0.6, 1.9), pos + Vector3(0, 0.3, 0))
	elif game == "pavio":
		_model("pavio_mesa", pos, 0.0, 1.12)
		_model("pavio_escopeta", pos + Vector3(-0.05, Medidas.sobre("pavio_mesa", 0.89, 0.854), 0), 0.7, 1.25)
		_collider(Vector3(1.9, 0.6, 1.9), pos + Vector3(0, 0.3, 0))
	else:
		_model("mesa_poker", pos)
		if false:   # (a roleta agora tem a roda no próprio modelo)
			var wh := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.42
			cm.bottom_radius = 0.36
			cm.height = 0.1
			wh.mesh = cm
			var wm := StandardMaterial3D.new()
			wm.albedo_texture = _roulette_tex()
			wm.roughness = 0.4
			wh.material_override = wm
			wh.position = pos + Vector3(0, 0.82, 0)
			add_child(wh)
		_collider(Vector3(2.8, 0.6, 2.2), pos + Vector3(0, 0.3, 0))
	var seats := 4 if game in ["domino", "pavio"] else (5 if game in ["blackjack", "roulette"] else (8 if game == "cartada" else (0 if game == "sinuca" else 6)))
	if game == "blackjack":   # o Seu Maçã, o mesmo dealer de dentro do jogo
		var maca: Node3D = preload("res://scripts/maca.gd").new()
		maca.position = pos + Vector3(0, 0, -1.12)
		maca.rotation.y = PI
		add_child(maca)
	elif game == "roulette":   # crupiê em pé do outro lado
		_dealer_em = pos + Vector3(0, 0.0, -1.1)
		_poe_dealer("gata")
	for k in seats:
		var a := TAU * k / seats + (PI / 4 if game == "domino" else PI / 6 if game == "donos" else 0.0)   # a do Pavio Curto é quadrada: uma cadeira por lado
		if game in ["blackjack", "roulette"]:   # cadeiras em arco, do lado dos jogadores
			a = PI / 2 + (2 - k) * 0.55
		var rx := 1.25 if game == "domino" else (1.5 if game in ["pavio", "donos"] else 1.85)
		var rz := 1.25 if game == "domino" else (1.5 if game in ["pavio", "donos"] else 1.45)
		var cp := pos + Vector3(cos(a) * rx, 0, sin(a) * rz)
		# cadeira de frente para a mesa (o encosto do modelo fica no -Z)
		var cr := atan2(cos(a), sin(a)) + PI
		cp += Vector3(cos(a), 0, sin(a)) * {"domino": 0.38, "cartada": 0.28}.get(game, 0.15)   # cadeira um pouco afastada: o joelho não entra na mesa
		_model("pavio_cadeira" if game == "pavio" else "cadeira", cp, cr, 1.0 / SET)   # na medida do boneco, não na do cenário
		_collider(Vector3(0.52, 0.65, 0.46), cp + Vector3(0, 0.325, 0))
		_seat(cp, cr, Vector3(0, Medidas.ASSENTO / SET, Medidas.FRENTE.cadeira / SET), true)
	if game == "pavio":   # a luz e o resto são do porão (pavio/porao.gd)
		tables.append({"pos": pos, "game": game, "name": title})
		for k in range(antes, get_child_count()):
			get_child(k).set_meta("jogo", game)
		return
	_model("luminaria_mesa", pos + Vector3(0, 2.35, 0))
	_box(Vector3(0.022, TETO - 4.0, 0.022), pos + Vector3(0, (TETO + 4.0) / 2, 0), Mat.brass(Color(0.7, 0.52, 0.22)))   # o resto do cabo, até o teto novo
	var spot := SpotLight3D.new()
	spot.position = pos + Vector3(0, 2.3, 0)
	spot.rotation_degrees = Vector3(-90, 0, 0)
	spot.spot_angle = 62
	spot.spot_angle_attenuation = 1.6   # borda do círculo de luz some aos poucos
	spot.spot_range = 5.0
	spot.light_energy = 4.2
	spot.light_specular = 0.0   # senão a lâmpada vira uma elipse branca na borda da mesa
	spot.light_color = Color(1, 0.88, 0.7)
	spot.light_volumetric_fog_energy = 1.5
	spot.light_size = 0.35              # lâmpada grande = sombra macia
	spot.shadow_enabled = true
	spot.shadow_opacity = 0.55          # embaixo da mesa fica penumbra, não buraco preto
	spot.shadow_blur = 2.0
	spot.shadow_bias = 0.05
	add_child(spot)
	var fill := OmniLight3D.new()       # luz rebatida do feltro/tapete: clareia embaixo da mesa
	fill.position = pos + Vector3(0, 0.35, 0)
	fill.omni_range = 2.6
	fill.light_energy = 0.6
	fill.light_color = Color(1, 0.75, 0.55)
	add_child(fill)
	# feixe: neblina só debaixo da lâmpada (cone)
	var fog := FogVolume.new()
	fog.shape = RenderingServer.FOG_VOLUME_SHAPE_CONE
	fog.size = Vector3(3.0, 2.3, 3.0)
	fog.position = pos + Vector3(0, 1.15, 0)
	var fm := FogMaterial.new()
	fm.density = 0.12
	fm.albedo = Color(1, 0.9, 0.75)
	fm.edge_fade = 0.6
	fog.material = fm
	add_child(fog)
	var sign: Node3D = preload("res://scripts/plaquinha.gd").nova(title, 0.07, true, 0.2)   # pendurada na luminária
	sign.position = pos + Vector3(0, 1.9, 0)
	add_child(sign)
	tables.append({"pos": pos, "game": game, "name": title})
	for k in range(antes, get_child_count()):
		get_child(k).set_meta("jogo", game)


## Guarda um lugar para sentar. at/rot_y = posição e giro do móvel (antes de encolher o cenário);
## local = (x, altura do assento, z) no móvel, cuja frente é +Z. table: levanta para trás (a mesa fica na frente).
func _seat(at: Vector3, rot_y: float, local: Vector3, table := false, movel := "cadeira") -> void:
	var b := Basis(Vector3.UP, rot_y)
	var fwd := b * Vector3(0, 0, 1)
	var p := (at + b * Vector3(local.x, 0, local.z)) * SET
	p.y = at.y * SET + Medidas.quadril(movel) - 0.4   # o quadril do boneco (escala 1.25) fica ~0.4 acima dos pés
	var out := p + fwd * (-0.55 if table else 0.6)
	out.y = Casa.chao(out) + 0.05
	seats.append({"pos": p, "yaw": atan2(-fwd.x, -fwd.z), "out": out, "table": table, "who": null, "movel": movel})


## Tapete redondo com borda e desenho (textura por código).
func _rug(pos: Vector3, r: float) -> void:
	var n := 512
	var img := Image.create(n, n, true, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x - n / 2.0, y - n / 2.0).length() / (n / 2.0)
			var a := atan2(y - n / 2.0, x - n / 2.0)
			var c := Color(0, 0, 0, 0)
			if d < 1.0:
				c = Color(0.35, 0.06, 0.08)
				if d > 0.86:
					c = Color(0.75, 0.55, 0.25)
				elif d > 0.8:
					c = Color(0.18, 0.04, 0.05)
				elif absf(sin(a * 8.0)) * 0.12 + 0.55 < d and d < 0.72:
					c = Color(0.85, 0.65, 0.3)
				elif d < 0.25:
					c = Color(0.2, 0.05, 0.06)
				c.a = 1.0
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	var plane := PlaneMesh.new()
	plane.size = Vector2(r * 2, r * 2)
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = m
	mi.position = pos + Vector3(0, 0.01, 0)
	add_child(mi)


func _decor() -> void:
	# jukebox no fundo, num nicho com luz própria
	var jb := Jukebox.new()
	jb.position = Vector3(6.6, 0, -ROOM.y / 2 + 0.8)
	jb.scale = Vector3.ONE * 1.4
	add_child(jb)
	_collider(Vector3(1.6, 2.6, 0.9), Vector3(6.6, 1.3, -ROOM.y / 2 + 0.8))
	# lustres de cristal: um no meio e dois nas laterais
	for lp in [Vector3(0, TETO - 1.1, 1.5), Vector3(-9.0, TETO - 1.1, 1.0), Vector3(9.0, TETO - 1.1, 1.0)]:
		_model("lustre", lp)
		var chand := OmniLight3D.new()
		chand.position = lp - Vector3(0, 0.2, 0)
		chand.light_color = Color(1, 0.82, 0.6)
		chand.light_energy = 3.2 if lp.x == 0 else 2.5
		chand.omni_range = 10.5
		chand.omni_attenuation = 0.8
		Luz.macia(chand)
		chand.shadow_enabled = lp.x == 0
		chand.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID   # 2 passadas em vez de 6
		add_child(chand)
		Luz.halo(self, chand.position, Color(1, 0.72, 0.42), 3.4, 0.22)
	# colunas de mármore com capitel dourado
	for cp in [Vector3(-10.5, 0, -6.5), Vector3(10.5, 0, -6.5), Vector3(-10.5, 0, 7.0), Vector3(10.5, 0, 7.0), Vector3(-3.2, 0, 2.4), Vector3(3.2, 0, 2.4)]:
		_model("coluna", cp).scale.y = SUBIU
		_collider(Vector3(0.8, TETO, 0.8), cp + Vector3(0, TETO / 2, 0))
	# canto de estar na parede da direita: sofá, poltronas, mesinha e tapete
	var lounge := Vector3(ROOM.x / 2 - 2.6, 0, 0.5)
	_rug(lounge + Vector3(-0.6, 0, 0), 2.4)
	_model("sofa", lounge + Vector3(1.2, 0, 0), -PI / 2)
	_collider(Vector3(0.86, 0.7, 2.75), lounge + Vector3(1.2, 0.35, 0))
	for sx in [-0.72, 0.0, 0.72]:
		_seat(lounge + Vector3(1.2, 0, 0), -PI / 2, Vector3(sx, 0, Medidas.FRENTE.sofa / SET), false, "sofa")
	_model("mesinha", lounge + Vector3(-0.4, 0, 0))
	_collider(Vector3(1.0, 0.38, 1.0), lounge + Vector3(-0.4, 0.19, 0))
	for p in [[lounge + Vector3(-1.9, 0, -1.0), PI * 0.35], [lounge + Vector3(-1.9, 0, 1.0), PI * 0.65], [Vector3(-ROOM.x / 2 + 3.0, 0, ROOM.y / 2 - 3.0), PI * 0.75]]:
		_model("poltrona", p[0], p[1])
		_collider(Vector3(1.0, 0.7, 0.86), p[0] + Vector3(0, 0.35, 0))
		_seat(p[0], p[1], Vector3(0, 0, Medidas.FRENTE.poltrona / SET), false, "poltrona")
	var lamps := [lounge + Vector3(1.3, 0, -1.6), lounge + Vector3(1.3, 0, 1.6), Vector3(ROOM.x / 2 - 1.0, 0, -ROOM.y / 2 + 1.0), Vector3(-ROOM.x / 2 + 1.5, 0, ROOM.y / 2 - 1.5)]
	for lp in lamps:
		_model("luminaria", lp)
	for lp in lamps:
		var p: Vector3 = lp + Vector3(0, 1.7, 0)
		var ol := OmniLight3D.new()
		ol.position = p
		ol.light_color = Color(1, 0.7, 0.45)
		ol.light_energy = 1.0
		ol.omni_range = 4.5
		Luz.macia(ol)
		add_child(ol)
	# plantas nos cantos
	for p in [Vector3(-ROOM.x / 2 + 0.8, 0, ROOM.y / 2 - 0.8), Vector3(ROOM.x / 2 - 0.8, 0, -ROOM.y / 2 + 2.2), Vector3(-3.0, 0, -ROOM.y / 2 + 0.8), Vector3(3.0, 0, -ROOM.y / 2 + 0.8),
			Vector3(-ROOM.x / 2 + 0.8, 0, -ROOM.y / 2 + 0.8), Vector3(ROOM.x / 2 - 0.8, 0, 6.6), Vector3(ROOM.x / 2 - 0.8, 0, -2.2)]:
		_model("vaso_planta", p, randf() * TAU, 1.3)
	# estátua de leão de mármore com luz de baixo
	var sp := Vector3(ROOM.x / 2 - 1.6, 0, ROOM.y / 2 - 1.6)
	_model("estatua", sp, -PI * 0.75)
	_collider(Vector3(0.9, 2.0, 0.9), sp + Vector3(0, 1.0, 0))
	var up := SpotLight3D.new()
	up.position = sp + Vector3(0.8, 0.1, -0.8)
	up.look_at_from_position(up.position, sp + Vector3(0, 1.5, 0))
	up.light_energy = 2.8
	up.spot_range = 4.0
	up.light_color = Color(1, 0.85, 0.65)
	add_child(up)

# ---------------------------------------------------------------- jogador

func _player() -> void:
	player = CharacterBody3D.new()
	player.position = Vector3(0, 0.05, 2.8)
	if Net.veio_de in SalasJogos.JOGOS:   # saiu de um jogo: volta para a sala dele
		player.position = SalasJogos.chegada(Net.veio_de) + Vector3(randf_range(-0.7, 0.7), 0, 0)
		yaw = SalasJogos.giro(Net.veio_de)
	Net.veio_de = ""
	add_child(player)
	var cs := CollisionShape3D.new()
	cs.name = "Corpo"
	var cap := CapsuleShape3D.new()
	cap.radius = 0.24
	cap.height = 1.45
	cs.shape = cap
	cs.position = Vector3(0, 0.725, 0)
	player.add_child(cs)
	player.floor_snap_length = 0.2
	player.safe_margin = 0.02
	_veste()
	cam_pivot = Node3D.new()
	cam_pivot.position = Vector3(0, EYE, 0)
	player.add_child(cam_pivot)
	spring = SpringArm3D.new()   # 3ª pessoa: a câmera não atravessa parede
	spring.spring_length = 0.0
	spring.margin = 0.2
	spring.collision_mask = 1 | 16
	spring.add_excluded_object(player.get_rid())
	cam_pivot.add_child(spring)
	camera = Camera3D.new()
	camera.fov = FOV
	camera.cull_mask = 0xFFFFF & ~2   # 1ª pessoa: não vê o próprio corpo
	spring.add_child(camera)
	camera.make_current()


func _set_layer(n: Node, layer: int) -> void:
	if n is VisualInstance3D:
		(n as VisualInstance3D).layers = layer
	for c in n.get_children():
		_set_layer(c, layer)


## Gesto com a mão no salão (a roda do B): a mão livre faz, mesmo segurando o celular na outra.
func _gesto_mao(t: Node3D, g: String) -> void:
	if t.emote != "":
		t.stop_emote()
	t.gesto(g, 2.6, t.to_global(Vector3(0, 1.1, -2.0)))


## Três câmeras (V): nos olhos, por cima do ombro e centralizada atrás do boneco. A rodinha aproxima e afasta.
func _toggle_view() -> void:
	_poe_vista((vista + 1) % 3)


func _poe_vista(v: int) -> void:
	vista = v
	third = v > 0
	camera.cull_mask = 0xFFFFF if third else (0xFFFFF & ~2)
	spring.spring_length = _longe if third else 0.0
	spring.position = _ombro() if third else Vector3.ZERO


func _ombro() -> Vector3:
	if mirando > 0.0:
		return Vector3(0.62, 0.28, 0)
	return Vector3(0.45, 0.25, 0) if vista == 1 else Vector3(0, 0.42, 0)


## Rodinha: longe → perto → olhos (e de volta, para a câmera centralizada).
## Quantas vezes a câmera na mão (filmadora ou celular) está ampliando: o mouse anda no ritmo da imagem dela.
func _aproxima() -> float:
	if filma != null and filma.vista != null and not filma.selfie:
		return maxf(1.0, filma.zoom)
	if cel != null and cel.foto != null and cel.foto.ligada and not cel.foto.selfie:
		return maxf(1.0, cel.foto.zoom)
	return 1.0


func _zoom(perto: bool) -> void:
	if not third:
		if not perto:
			_longe = 1.8
			_poe_vista(2)
		return
	_longe = _longe * (0.86 if perto else 1.16)
	if _longe < 1.35:
		_longe = 1.8
		_poe_vista(0)
	_longe = minf(_longe, 9.0)


## Botão direito com uma arma: leva a mira ao olho, aproxima a imagem e o tiro abre menos.
func _mirar(delta: float) -> void:
	var quer: bool = _mira_foto or (arma != null and held == null and toys.holding < 0 and not stunned and my_seat.is_empty() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and arma.pronta())
	mirando = move_toward(mirando, 1.0 if quer else 0.0, delta / 0.16)
	var k := smoothstep(0.0, 1.0, mirando)
	camera.fov = lerpf(FOV, 46.0 if item == "pistola" else 52.0, k)
	if arma != null:
		arma.mirando = k if not third else 0.0
	if third:
		spring.spring_length = lerpf(spring.spring_length, lerpf(_longe, 1.6, k), clampf(delta * 14.0, 0.0, 1.0))
		_sem_espaco()
		if _colada:
			spring.spring_length = 0.0
		if not _colada:
			spring.position = spring.position.lerp(_ombro(), clampf(delta * 14.0, 0.0, 1.0))
	if mirando > 0.0 and third:
		toon.rotation.y = lerp_angle(toon.rotation.y, yaw, clampf(delta * 14.0, 0.0, 1.0))
	_abre_mira = move_toward(_abre_mira, 0.0, delta * 3.0)
	cruz.queue_redraw()


## De costas para uma parede (ou sentado encostado nela) a câmera não tem para onde ir: vejo pelos olhos
## até abrir espaço, em vez de ver o boné por dentro.
var _colada := false
func _sem_espaco() -> void:
	var de := cam_pivot.global_transform * _ombro()
	var q := PhysicsRayQueryParameters3D.create(de, de + cam_pivot.global_basis.orthonormalized().z * 1.2, 1 | 16, [player.get_rid()])
	var bateu := get_world_3d().direct_space_state.intersect_ray(q)
	_colada = not bateu.is_empty() and de.distance_to(bateu.position) < (0.95 if _colada else 0.7)


## A mira fica no centro exato da tela, no mesmo ponto de onde sai o tiro.
func _desenha_mira() -> void:
	var c := (cruz.size / 2.0).round()
	var claro := Color(1, 1, 1, 0.95)
	var escuro := Color(0, 0, 0, 0.75)
	var armada := arma != null and arma.visible
	if armada and not (mirando > 0.6 and not third):
		var v := Vector2(player.velocity.x, player.velocity.z).length()
		var g := 7.0 + v * 1.2 + _abre_mira * 14.0 + (9.0 if item == "escopeta" else 0.0) * (1.0 - mirando * 0.5)
		var minha := preload("res://scripts/mira_desenho.gd")
		minha.desenha(cruz, c, minha.arruma(Settings.mira), g)   # a que a pessoa montou em Configurações > Mira
		return
	cruz.draw_rect(Rect2(c - Vector2.ONE * 2.0, Vector2.ONE * 4.0), escuro)
	cruz.draw_rect(Rect2(c - Vector2.ONE, Vector2.ONE * 2.0), claro)


func _unhandled_input(event: InputEvent) -> void:
	if armario != null:
		return
	if pause_panel != null and (pause_panel.visible or options.visible):
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE and pause_panel.visible:
			_close_pause()
		return
	if event is InputEventKey and not event.pressed and Teclas.de(event) == KEY_B:
		var em := wheel.fecha() if wheel != null else ""
		if em == "ragdoll":   # larga o corpo na direção em que estava indo
			var v := Vector3(player.velocity.x, 0, player.velocity.z)
			var lado := -Basis(Vector3.UP, yaw).z if v.length() < 0.5 else v.normalized()
			_knock_me(lado * (1.6 + v.length() * 1.4) + Vector3(0, 0.6, 0))
		elif em.begins_with("mao:"):
			_gesto_mao(toon, em.substr(4))
			Net.lobby_event_send("gesto", [em.substr(4)])
		elif em != "":
			toon.play_emote(em)
		return
	if wheel != null and wheel.evento(event):
		return
	if roda_i != null and roda_i.evento(event, KEY_1 + Settings.barra.find("instrumentos")):
		return
	if ordens != null and ordens.tecla(event):
		return
	if garcons != null and garcons.aberto():
		garcons.painel.tecla(event)
		return
	if casa == null:
		return
	if inv_panel != null and inv_panel.visible:
		if event is InputEventKey and event.pressed and not event.echo and inv_panel.tecla(int(event.keycode) if Teclas.de(event) != KEY_TAB else KEY_TAB):
			return
		if event is InputEventMouseButton and event.pressed:
			inv_panel.alterna(false)
			return
	if juke_tela.visible:
		if event is InputEventKey and event.pressed and Teclas.de(event) in [KEY_F, KEY_ESCAPE]:
			juke_tela.fecha()
		return
	if livro.aberto():
		return
	if casa.tv_clipes.aberto():
		if event is InputEventKey and event.pressed and Teclas.de(event) in [KEY_F, KEY_ESCAPE]:
			casa.tv_clipes.fecha()
		return
	if held == null and toys.holding < 0 and casa.controle.entrada(event):
		return
	if held == null and toys.holding < 0 and filma.entrada(event):
		return
	if mapa != null and mapa.visible:
		if event is InputEventKey and event.pressed and Teclas.de(event) in [KEY_M, KEY_ESCAPE]:
			mapa.fecha()
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sens := 0.003 * tan(deg_to_rad(camera.fov * 0.5)) / tan(deg_to_rad(FOV * 0.5))   # mirando, o mouse anda no ritmo da imagem
		sens /= _aproxima()
		yaw -= event.relative.x * sens
		if arma != null:
			arma.tremida = (arma.tremida + event.relative * 0.0012).limit_length(0.12)
		pitch = clampf(pitch - event.relative.y * sens, -1.35, 1.0)
	elif event is InputEventMouseButton and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and parque.clica(event):
		return
	elif event is InputEventMouseButton and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:   # estica ou encolhe a mão levantada
			for i in 2:
				if Teclas.segura([KEY_Q, KEY_E][i]):
					_reach[i] = clampf(_reach[i] + (0.09 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -0.09), 0.3, 1.15)
			if not Teclas.segura(KEY_Q) and not Teclas.segura(KEY_E):
				_zoom(event.button_index == MOUSE_BUTTON_WHEEL_UP)
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			_aponta()
		elif event.button_index == MOUSE_BUTTON_LEFT and toys.holding >= 0:
			var fwd := -camera.global_basis.z
			_throw_anim()
			toys.drop(fwd * 7.5 + Vector3(0, 2.4, 0) + player.velocity * 0.6)
		elif event.button_index == MOUSE_BUTTON_LEFT and held != null and not Teclas.segura(KEY_Q) and not Teclas.segura(KEY_E):
			_throw_bottle()
		elif event.button_index == MOUSE_BUTTON_RIGHT and held != null and not Teclas.segura(KEY_E):
			_drink()
		elif event.button_index == MOUSE_BUTTON_LEFT and held == null and livro.clica():
			pass
		elif event.button_index == MOUSE_BUTTON_LEFT and item == "livro" and held == null:
			livro.le()
		elif event.button_index == MOUSE_BUTTON_LEFT and item in ARMAS and held == null:
			_fire()
	elif event is InputEventKey and event.pressed and not event.echo:
		if parque.jogando() and Teclas.de(event) not in [KEY_F, KEY_ESCAPE]:
			return
		match Teclas.de(event):
			KEY_H:
				if is_instance_valid(arma): arma.inspeciona()
			KEY_V: _toggle_view()
			KEY_SPACE:
				if stunned:
					_levanta_me()
				else:
					_jump()
			KEY_C: _toggle_sit()
			KEY_R:
				if russa.minha_vez():
					russa.pede("gira")
				elif item == "escopeta" and arma != null:
					arma.recarrega()
				elif item == "pistola":
					estande.recarrega()
			KEY_F:   # interagir: mesa ou garrafa
				var op := _option()
				if op.has("act"):
					op.act.call()
			KEY_B: wheel.abre()
			KEY_M: mapa.abre()
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8:   # a mesma tecla de novo guarda
				var q: String = Settings.barra[int(event.keycode) - KEY_1]
				_equip("" if q == "-" or q == item else q)
			KEY_TAB, KEY_I: _toggle_inventory()
			KEY_ESCAPE:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				pause_panel.visible = true


## 1ª pessoa: os olhos ficam na frente do rosto, não no meio do pescoço. Quanto mais olha para baixo, mais o
## boneco se inclina: dá para ver a barriga e os pés. O corpo acompanha o olhar.
func _olhos(delta: float) -> void:
	_mirar(delta)
	if third and not _colada:
		return
	var f := lerpf(0.13, 0.25, smoothstep(-0.25, -1.05, pitch))
	if not my_seat.is_empty():
		f = minf(f, 0.24)
	var alvo := cam_pivot.basis.inverse() * (Basis(Vector3.UP, cam_pivot.rotation.y) * Vector3(0, 0, -f))
	spring.position = spring.position.lerp(alvo, clampf(delta * 18.0, 0.0, 1.0)) if spring.position.length() < 0.5 else alvo
	if my_seat.is_empty() and (toon.emote == "" or toon.walk_speed > 0.1 or cel.foto.selfie or filma.selfie) and not stunned:
		toon.rotation.y = lerp_angle(toon.rotation.y, yaw, clampf(delta * 14.0, 0.0, 1.0))


func _physics_process(delta: float) -> void:
	if player == null:
		return
	_olhos(delta)
	var input := Vector2.ZERO
	if not stunned and armario == null and not livro.aberto() and (pause_panel == null or not (pause_panel.visible or options.visible)):
		input = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down") if item != "celular" else Vector2.ZERO   # no celular, as setas são dele
		if cel.digitando or preload("res://scripts/ui/chat.gd").aberto:
			input = Vector2.ZERO
		elif instr.meu() == "":   # tocando, as letras são notas: anda nas setas
			if Teclas.segura(KEY_A): input.x -= 1
			if Teclas.segura(KEY_D): input.x += 1
			if Teclas.segura(KEY_W): input.y -= 1
			if Teclas.segura(KEY_S): input.y += 1
		elif my_seat.has("piano"):
			input = Vector2.ZERO
		if my_seat.has("balanco"):   # no balanço, W e S dão embalo (balancos.gd)
			input.y = 0.0
		if parque.jogando():
			input = Vector2.ZERO
		input = input.limit_length(1.0)
	if not my_seat.is_empty():   # sentado: andar levanta; senão fica parado no assento
		if input.length() > 0.5:
			_stand_up()
		else:
			cam_pivot.rotation = Vector3(pitch, yaw, _sway(delta))
			toon.walk_speed = 0.0
			_hands(delta)
			_net_tick(delta)
			_move_remotes(delta)
			hint.text = Teclas.dica(_held_hint())
			return
	var basis := Basis(Vector3.UP, yaw)
	var dir := basis * Vector3(input.x, 0, input.y)
	var speed := RUN if Teclas.segura(KEY_SHIFT) and mirando < 0.1 else WALK   # mirando, só anda
	if eventos.queimando():
		speed = RUN * 1.35
	var tipsy := Bebida.nivel()
	var roll := _sway(delta)
	if tipsy > 0.05:   # bêbado: mais devagar, demora para começar e parar e puxa para os lados
		dir = dir.rotated(Vector3.UP, sin(Time.get_ticks_msec() / 620.0) * 0.75 * tipsy)
		_drunk_v = _drunk_v.lerp(dir * speed * (1.0 - 0.5 * tipsy), clampf(delta * lerpf(14.0, 2.2, tipsy), 0.0, 1.0))
	else:   # arranca e para macio, sem perder a resposta
		_drunk_v = _drunk_v.lerp(dir * speed, clampf(delta * (16.0 if player.is_on_floor() else 5.0), 0.0, 1.0))
		if dir == Vector3.ZERO and _drunk_v.length() < 0.15:
			_drunk_v = Vector3.ZERO
	player.velocity.x = _drunk_v.x
	player.velocity.z = _drunk_v.z
	var fall := player.velocity.y
	if not player.is_on_floor():
		player.velocity.y -= (2.6 if toys.lunar > 0.0 else 9.8) * delta
	player.move_and_slide()
	if player.is_on_floor() and fall < -0.5:
		var up: float = toys.bounce(player.position, fall)
		if up > 0.0:
			player.velocity.y = up
	cam_pivot.rotation = Vector3(pitch, yaw, roll)
	if dir.length() > 0.1 and third:   # corpo vira para onde anda (com balancinho)
		toon.rotation.y = lerp_angle(toon.rotation.y, atan2(-dir.x, -dir.z), delta * 10.0)
	toon.walk_speed = Vector2(player.velocity.x, player.velocity.z).length()
	toon.voando = not player.is_on_floor() and absf(player.velocity.y) > 1.0
	_net_tick(delta)
	var aqui: String = Casa.sala_de(player.global_position)
	juke_tela.tocador.vai_para("" if aqui == "quintal" else "porao" if aqui in ["pavio", "deposito"] else "disco" if aqui in ["disco", "descida"] else ("sala" if aqui in ["musica", "corredor", "cozinha", "banheiro"] or aqui.begins_with("quarto") else "cassino"))
	_move_remotes(delta)
	_hands(delta)
	_gun_cd -= delta
	_anim_gun(delta)
	_nome_embaixo()
	# uma dica curta de cada vez
	var op := _option()
	hint.text = Teclas.dica(str(op.get("hint", "")))
	if hint.text == "":
		hint.text = Teclas.dica(_held_hint())
	if not _free_seat().is_empty() and held == null:
		hint.text += ("   " if hint.text != "" else "") + Teclas.dica("[C] Sentar")


## Com "Nomes e falas: no chat", o nome de quem está na sua frente aparece embaixo, em cima das opções.
func _nome_embaixo() -> void:
	var nome := ""
	if Settings.fala_no_chat and Settings.mostra_nomes and not ordens.visible:
		var q := _na_mira(6.0)
		if q in npcs:
			nome = str(Chars.by_id(q.look).get("name", ""))
		elif q != null:
			for id in remotes:
				if remotes[id].node == q:
					nome = str(remotes[id].name)
	nome_baixo.text = nome


func _held_hint() -> String:
	if stunned:
		return "[Espaço] Levantar" if _posso_levantar else ""
	var ru: String = russa.dica()
	if ru != "":
		return ru
	if toys.holding >= 0:
		return "Clique: jogar"
	if my_seat.has("balanco"):
		return "[W] e [S] Pegar embalo   [C] Descer"
	if item == "filmadora":
		return filma.dica()
	if item == "controle":
		return casa.controle.dica()
	if item == "livro":
		return "Clique: ler"
	if held == null:
		return ""
	if held.has_meta("parque"):
		return ""
	if held.has_meta("coisa"):
		return coisas.dica()
	if int(held.get_meta("tipo")) < 0:
		return "Clique: atirar o dardo"
	return "Direito: beber (%d)   Clique: arremessar" % int(held.get_meta("goles")) if int(held.get_meta("goles")) > 0 else "Vazio.   Clique: arremessar"


## O que a tecla F faz aqui: {hint, act}.
func _option() -> Dictionary:
	var tel: Dictionary = cel.opcao()
	if not tel.is_empty():
		return tel
	if my_seat.has("russa"):
		return russa.opcao()
	var pq: Dictionary = parque.opcao()
	if not pq.is_empty():
		return pq
	var quem := _na_mira(2.3)   # olhando bem para um bicho: conversa com ele
	if quem in npcs and not quem.down:
		return {"hint": "[F] Conversar" if Settings.fala_no_chat and Settings.mostra_nomes else "[F] Falar com %s" % str(Chars.by_id(quem.look).get("name", "")), "act": func(): ordens.abre(quem)}
	var lv: Dictionary = livro.opcao()
	if not lv.is_empty():
		return lv
	var near := _near_table()
	if not near.is_empty():
		return {"hint": "[F] Jogar %s" % near.name, "act": _enter_table}
	var b := _aimed_bottle()
	if not b.is_empty():
		return {"hint": "[F] %s" % Bebida.TIPOS[b.tipo][0], "act": _grab_bottle}
	var co: Dictionary = coisas.opcao()
	if not co.is_empty():
		return co
	if held != null and int(held.get_meta("tipo")) < 0:
		return {}
	var ta: Dictionary = estande.opcao()
	if not ta.is_empty():
		return ta
	var o: Dictionary = toys.option(player.position)
	if not o.is_empty():
		return o
	o = garcons.opcao()
	return o if not o.is_empty() else casa.opcao(player.position)


func _jump() -> void:
	if stunned:
		return
	if not my_seat.is_empty():
		_stand_up()
	elif player.is_on_floor():
		player.velocity.y = 3.3


## Balanço da cabeça de quem bebeu (e, de vez em quando, um soluço).
func _sway(delta: float) -> float:
	var f := Bebida.nivel()
	toon.bebado = f
	toon.expressao = RodaEmotes.cara
	if f < 0.05:
		return 0.0
	_hic_t -= delta * (0.4 + f)
	if _hic_t <= 0.0:
		_hic_t = randf_range(5.0, 11.0)
		toys.popup("hic!", player.global_position + Vector3(0, 1.75, 0) - toon.global_basis.z * (0.0 if third else 1.0), Color(0.75, 1, 0.7))
		pitch = clampf(pitch + 0.05 * f, -1.35, 1.0)
		if f > 0.8 and my_seat.is_empty() and randf() < 0.4 and Net.mode != Net.Mode.CLIENT:
			_knock_me(Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 1.6)   # tropeça nas próprias pernas
	var t := Time.get_ticks_msec() / 1000.0
	yaw += sin(t * 0.8) * 0.12 * f * f * delta
	return (sin(t * 1.1) * 0.1 + sin(t * 1.9) * 0.05) * f


# ---------------------------------------------------------------- mãos livres (estilo Big Walk)

## Ponto do mundo onde a mão levantada fica: à frente de onde estou olhando.
func hand_point(i: int, reach := -1.0, solta := false) -> Vector3:
	var b := Basis.from_euler(Vector3(pitch, yaw, 0)) if not (solta and third) else Basis(Vector3.UP, toon.rotation.y)   # de fora, só carregando: na frente do corpo
	var side := -1.0 if i == 0 else 1.0
	return player.global_position + Vector3(0, EYE + 0.02, 0) + b * Vector3(side * 0.17, -0.07, -(reach if reach > 0.0 else float(_reach[i])))


## Q e E levantam cada mão para onde você olha; rodinha estica; clique esquerdo aponta, direito faz joinha.
func _hands(delta: float) -> void:
	_drink_cd -= delta
	_clap_cd -= delta
	if instr.meu() != "":   # as mãos estão no instrumento
		if not third and my_seat.is_empty():
			toon.rotation.y = lerp_angle(toon.rotation.y, yaw, clampf(delta * 14.0, 0.0, 1.0))
		toon.arm_pose = [0, 0]
		return
	var keys := [KEY_Q, KEY_E]
	var busy: bool = stunned or (pause_panel != null and (pause_panel.visible or options.visible))
	for i in 2:
		if item in ["celular", "livro"] or item in ["filmadora", "fita", "controle"] and i == 1:
			toon.arm_pose[i] = 0
			if not third and my_seat.is_empty():
				toon.rotation.y = lerp_angle(toon.rotation.y, yaw, clampf(delta * 14.0, 0.0, 1.0))
			continue
		var dedo: bool = i == 1 and Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE) and held == null and toys.holding < 0 and my_seat.is_empty()
		var up: bool = (Teclas.segura(keys[i]) or dedo) and not busy
		var goal: Vector3 = parque.mao(i)
		if goal != Vector3.INF:
			up = false
		elif i == 1 and toys.holding >= 0:
			goal = hand_point(1, maxf(0.5, _reach[1]) if up else 0.5, not up) - Vector3(0, 0.1, 0)
		elif up:
			goal = hand_point(i)
		elif i == 1 and held != null:   # garrafa na frente do peito, no canto da tela
			var by := Basis(Vector3.UP, yaw if not third else toon.rotation.y)
			goal = player.global_position + Vector3(0, EYE - 0.3 + (minf(pitch, 0.3) * 0.25 if not third else 0.0), 0) + by * Vector3(0.24, 0, -0.5)
		if goal == Vector3.INF:
			toon.hold[i] = null
			toon.arm_pose[i] = 0
			if i == 0: _hand_l = Vector3.ZERO
			else: _hand_r = Vector3.ZERO
			continue
		if toon.emote != "":
			toon.stop_emote()
		if not third or up and my_seat.is_empty():   # o corpo acompanha o olhar, para o braço não atravessar o peito
			toon.rotation.y = lerp_angle(toon.rotation.y, yaw, clampf(delta * 14.0, 0.0, 1.0))
		var rel := goal - player.global_position
		var cur: Vector3 = _hand_l if i == 0 else _hand_r
		cur = rel if cur == Vector3.ZERO else cur.lerp(rel, clampf(delta * 16.0, 0.0, 1.0))
		if i == 0: _hand_l = cur
		else: _hand_r = cur
		toon.hold[i] = player.global_position + cur
		toon.arm_pose[i] = 0
		if up and (dedo or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)) and held == null:
			toon.arm_pose[i] = 5   # aponta
		elif up and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			toon.arm_pose[i] = 6   # joinha
		if up:
			_high_five(i)
	if hotbar != null:
		hotbar.modulate.a = 1.0 if inv_panel.visible or item != "" else 0.55


## Mão levantada encosta na de alguém: toca aqui! Bicho que está perto levanta a mão também.
func _high_five(i: int) -> void:
	var mine: Vector3 = toon.palm(i)
	var who: Array = []
	for r in remotes.values():
		who.append(r.toon)
	for n in npcs:
		if n.down or n.toon.sitting or n.toon.head.global_position.distance_to(mine) > 1.1:
			continue
		n.toon.hold[1] = mine
		n.give_hand = 0.4
		who.append(n.toon)
	if _clap_cd > 0.0:
		return
	for t in who:
		for h in 2:
			if t.hold[h] != null and t.palm(h).distance_to(mine) < 0.15:
				_clap_cd = 1.2
				Net.lobby_event_send("toca", [mine.x, mine.y, mine.z])
				_clap_fx(mine)
				t.react("win")
				return


func _clap_fx(at: Vector3) -> void:
	_play_at(Sfx.get_sound("fichas_batem"), at, 0.2, -4.0)
	_play_at(Sfx.cartoon("bonk"), at, 0.25, -8.0)
	toys.popup("TOCA AQUI!", at + Vector3(0, 0.25, 0), Color(1, 0.85, 0.35))
	toys.confetti(at, 10)


func _throw_anim() -> void:
	toon.gesto("jogar", 0.35, camera.global_position - camera.global_basis.z * 1.2)


# ---------------------------------------------------------------- bichos, garrafas e ragdoll

var _dealer: Node3D                # crupiê da roleta
var _dealer_id := ""
var _dealer_em := Vector3.ZERO

func _poe_dealer(id: String) -> void:
	if _dealer != null:
		if _dealer_id == id:
			return
		_dealer.queue_free()
	_dealer_id = id
	_dealer = Toon.new()
	_dealer.standing = true
	_dealer.setup(Chars.by_id(id), 1)
	_dealer.scale = Vector3.ONE * 1.25
	_dealer.position = _dealer_em
	_dealer.rotation.y = PI
	add_child(_dealer)


## Personagem que um jogador está usando não aparece também como bicho da casa. players = {id: [nome, visual]}.
func _sem_repetir(players: Dictionary) -> void:
	var usados: Array = players.values().map(func(p): return str(p[1]).get_slice("#", 0))
	if not Net.is_client():
		for i in npcs.size():
			if npcs[i].garcom or not str(npc_ids[i]).get_slice("#", 0) in usados:
				continue
			var c := Chars.sorteia_livre(npc_ids, usados + DA_CASA)
			if not c.is_empty():
				npc_ids[i] = c.id
	for i in mini(npcs.size(), npc_ids.size()):
		npcs[i].quer_ser = str(npc_ids[i])
	var fora: Array = usados + Chars.ids_de(npc_ids)
	_poe_dealer(Chars.substituto("gata", fora))
	casa.discoteca._poe_dj(Chars.substituto("coaxo", fora + [_dealer_id]))


const DA_CASA := ["maca", "coaxo", "gata", "human"]   # estes já trabalham aqui: blackjack, discoteca e roleta


func _spawn_npcs(ids: Array, puppet := false) -> void:
	npc_ids = ids
	for i in ids.size():
		var n := Npc.new()
		n.salao = self
		n.position = Vector3(randf_range(-7, 7), 0.05, randf_range(-1, 1))   # longe de onde você nasce
		add_child(n)
		n.puppet = puppet
		n.net_pos = n.position
		n.setup(ids[i], Vector2(ROOM.x / 2 - 3.5, ROOM.y / 2 - 2.5) * SET)
		npcs.append(n)
	# lugares interessantes para os bichos (mesas para assistir, balcão do bar) e quem pode conversar
	var centers: Array = []
	for t in tables:
		centers.append(Vector3(t.pos.x, 0, t.pos.z) * SET)
	for n in npcs:
		n.pois = {"tables": centers, "bar": Vector3(BAR_AT.x + 1.6, 0.05, BAR_AT.z) * SET, "seats": seats, "taken": _seat_taken, "casa": casa}
		n.others = npcs


## Garrafa ou copo do bar na direção da mira (até ~2,8 m).
func _aimed_bottle() -> Dictionary:
	if held != null or toys.holding >= 0 or (player.position.x > (BAR_AT.x + 3.0) * SET or absf(player.position.z - BAR_AT.z * SET) > 3.4 * SET) and not (player.position.y < -1.0 and Vector2(player.position.x - 19.9, player.position.z - 18.6).length() < 2.6):
		return {}
	var o := camera.global_position
	var f := -camera.global_basis.z
	var best := {}
	var ba := 0.17
	for d in bottles:
		if d.get("off", false):
			continue
		var to: Vector3 = d.pos + Vector3(0, 0.14, 0) - o
		if to.length() > 4.6:
			continue
		var a := f.angle_to(to)
		if a < ba:
			ba = a
			best = d
	return best


func _grab_bottle(d := {}) -> void:
	if d.is_empty():
		d = _aimed_bottle()
	if d.is_empty() or held != null:
		return
	d["off"] = true   # sai da prateleira e volta depois
	if d.has("node"):
		d.node.visible = false
	else:
		d.mm.set_instance_transform(d.i, (d.t as Transform3D).scaled_local(Vector3.ONE * 0.001))
	Net.after(self, 14.0, func():
		d["off"] = false
		if d.has("node"):
			d.node.visible = true
		else:
			d.mm.set_instance_transform(d.i, d.t))
	_play_at(Sfx.get_sound("tinido"), d.pos, 0.5, -8.0)
	_hold(Bebida.garrafa(d.tipo))


## Põe algo na minha mão direita (garrafa, copo ou dardo).
func _hold(n: Node3D) -> void:
	_equip("")
	if held != null:
		held.queue_free()
	held = n
	if not n.has_meta("tipo"):
		n.set_meta("tipo", -1)
	n.set_meta("goles", Bebida.GOLES)
	add_child(n)
	n.top_level = true
	toon.carry = n
	toon.carry_grip = 0.09 if int(n.get_meta("tipo")) >= 0 else 0.0


func take_dart() -> void:
	_hold(Brinquedos.model("dardo"))
	_play_at(Sfx.cartoon("guardar"), player.global_position + Vector3(0, 1, 0), 0.3, -8.0)


func _drink() -> void:
	if held.has_meta("coisa"):
		coisas.usa()
		return
	var k := int(held.get_meta("tipo"))
	var left := int(held.get_meta("goles"))
	if k < 0 or left <= 0 or _drink_cd > 0.0 or stunned:
		return
	_drink_cd = 1.5
	held.set_meta("goles", left - 1)
	Net.lobby_event_send("gole", [k])
	_sip(toon, k)
	Net.after(self, 0.8, func(): Bebida.beber(k))


## Gole de alguém (meu, de um amigo ou de um bicho): gesto, som e cara.
func _sip(t: Node3D, k: int) -> void:
	t.gesto("beber", 1.2)
	var at := t.global_position + Vector3(0, 1.0, 0)
	_play_at(Sfx.get_sound("tinido"), at, 0.4, -10.0)
	Net.after(t, 1.1, func():
		if k == Bebida.PIMENTA:
			t.fogo()
			_play_at(Sfx.cartoon("grito"), at, 1.2, -4.0)
		elif float(Bebida.TIPOS[k][1]) >= 0.2:   # forte: arrepia
			t.react("shock")
		else:
			t.humor("feliz", 2.0))


func _throw_bottle() -> void:
	if held.has_meta("coisa"):
		coisas.joga()
		return
	var mesh := held
	held = null
	toon.carry = null
	_throw_anim()
	var fwd := -camera.global_transform.basis.z
	var k := int(mesh.get_meta("tipo"))
	mesh.queue_free()
	var eye := player.global_position + Vector3(0, EYE + 0.1, 0)
	if k < 0:   # dardo
		var v := fwd * 11.0 + Vector3(0, 0.6, 0)
		var o := eye + fwd * 0.45
		if Bebida.nivel() > 0.2:   # mão tremendo
			v = v.rotated(Vector3.UP, randf_range(-0.15, 0.15) * Bebida.nivel())
		toys.throw_dart(o, v, true)
		Net.lobby_event_send("dardo", [o.x, o.y, o.z, v.x, v.y, v.z])
		return
	var origin := eye + fwd * 0.5
	var vel := fwd * 13.0 + Vector3(0, 2.0, 0)
	_spawn_bottle(origin, vel, k, true)
	Net.lobby_event_send("throw", [origin.x, origin.y, origin.z, vel.x, vel.y, vel.z, k])


## Bichos perto reagem juntos ("palmas" etc. é emote; o resto é reação).
func crowd(at: Vector3, moves: Array, reach := 6.5) -> void:
	for n in npcs:
		if n.down or n.toon.emote == "dormir" or n.global_position.distance_to(at) > reach:
			continue
		var m: String = moves.pick_random()
		var node: Node3D = n
		Net.after(n, randf_range(0.0, 0.5), func():
			if node.down:
				return
			if m in ["win", "shock", "lose"]:
				node.toon.react(m)
			else:
				node.toon.play_emote(m))


## Tiro: quem está perto e não tem nada com isso sai correndo.
func _assusta(onde: Vector3) -> void:
	if not Net.is_client() and Casa.sala_de(onde) != "faroeste":
		for n in npcs:
			n.assusta(onde)


func everyone_dance() -> void:
	if my_seat.is_empty() and not stunned:
		toon.play_emote(Toon.DANCES.pick_random())
	if not Net.is_client():
		for n in npcs:
			if not n.down and not n.toon.sitting:
				n.party(13.0)


func big_heads(secs: float) -> void:
	var all: Array = [toon]
	for r in remotes.values():
		all.append(r.toon)
	for n in npcs:
		all.append(n.toon)
	for t in all:
		var h: Node3D = t.head_fx
		var tw := h.create_tween()
		tw.tween_property(h, "scale", Vector3.ONE * 2.1, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		tw.tween_interval(secs)
		tw.tween_property(h, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK)


## Garrafa voando (a minha ou a de um amigo: cada PC simula a sua cópia).
func _spawn_bottle(origin: Vector3, vel: Vector3, kind: int, mine: bool) -> void:
	kind = clampi(kind, 0, Bebida.TIPOS.size() - 1)
	var mesh := Bebida.garrafa(kind)
	mesh.position.y = -0.13
	var rb := RigidBody3D.new()
	rb.mass = 0.6
	rb.contact_monitor = true
	rb.max_contacts_reported = 4
	rb.continuous_cd = true
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.05
	cap.height = 0.3
	cs.shape = cap
	rb.add_child(cs)
	rb.add_child(mesh)
	rb.collision_mask = 1 | 8
	add_child(rb)
	rb.global_position = origin
	if mine:
		rb.add_collision_exception_with(player)
	rb.linear_velocity = vel
	rb.angular_velocity = Vector3(randf_range(-12, 12), 0, randf_range(-12, 12))
	var dir := vel.normalized()
	rb.set_meta("live", true)   # só o primeiro impacto quebra/derruba (a velocidade já caiu quando o sinal chega)
	rb.body_entered.connect(func(other: Node):
		if not is_instance_valid(rb) or not rb.get_meta("live", false):
			return
		rb.set_meta("live", false)
		if other.has_method("knock"):
			if not Net.is_client():   # quem manda nos bichos é o host
				other.knock.call_deferred(dir * 9.0, rb.global_position)
				var i := npcs.find(other)
				if Net.is_host() and i != -1:
					Net.lobby_event_send("knock", [i, dir.x * 9.0, dir.y * 9.0, dir.z * 9.0] + _ponto(rb.global_position, other.global_position))
		elif other == player:   # quem levou a garrafada é quem decide e avisa os outros
			_knock_me(dir * 6.0, rb.global_position)
		_play_at(Sfx.glass(), rb.global_position)
		_shatter.call_deferred(rb.global_position, Bebida.caco(kind))
		rb.queue_free())
	Net.after(self, 8.0, func():
		if is_instance_valid(rb):
			rb.queue_free())


# ---------------------------------------------------------------- mundo em rede

func _net_setup() -> void:
	Net.hook(self, Settings.look_changed, _me_mudei.bind(true))
	Net.hook(self, Settings.nome_mudou, _me_mudei.bind(false))
	Settings.voice_chunk.connect(_on_my_voice)
	preload("res://scripts/conversa.gd").liga(self, func(de: int) -> Array:   # quem falou: eu (0) ou um amigo
		var onde: Node3D = player if de == 0 else (remotes[de].node if remotes.has(de) else null)
		var l: Array = []
		if onde != null:
			for n in npcs:
				var d: float = n.global_position.distance_to(onde.global_position)
				if d < 5.0 and not n.down:
					l.append([n, n.look, d])
			l.sort_custom(func(a, b): return a[2] < b[2])
		return l,
	func(n: Node3D, reac: String, texto: String):
		_responde(n, reac, texto)
		if Net.is_host():
			Net.lobby_event_send("resposta", [npcs.find(n), reac, texto]))
	Net.voice_received.connect(_play_voice)
	if Net.is_client():
		Net.lobby_states.connect(_on_states)
		Net.lobby_roster.connect(_on_roster)
		Net.lobby_event.connect(_on_event)
		Net.hook(self, Net.faces_received, func(f: Dictionary):
			lobby_faces = f
			_apply_remote_faces())
		if not Net.last_faces.is_empty():
			lobby_faces = Net.last_faces
		Net.hook(self, Net.disconnected, func(reason):
			status.text = "Desconectado: %s" % reason
			await get_tree().create_timer(2.0).timeout
			_back_to_menu())
		Net.lobby_event_send("ready", [])   # pede a lista de quem está no mundo
		return
	var ids: Array = []
	for c in Chars.LIST:
		if not c.id in DA_CASA and c.id != Settings.character:
			ids.append(c.id)
	ids.shuffle()
	var equipe: int = garcons.QUANTOS
	_spawn_npcs([] if Net.sem_bichos else ids.slice(0, 7) + ids.slice(7, 7 + equipe).map(garcons.farda))
	garcons.contrata(npcs.slice(7))
	_sem_repetir({1: [Settings.player_name, Settings.look_key()]})
	if Net.is_host():
		roster[1] = [Settings.player_name, Settings.look_key()]
		lobby_faces[1] = Settings.load_face().save_png_to_buffer()
		Net.hook(self, Net.peer_joined, func(id: int, pname: String, face: PackedByteArray, look: String):
			Net.send_welcome(id, 0)
			roster[id] = [pname, look]
			if not face.is_empty():
				lobby_faces[id] = face
			_send_roster()
			Net.broadcast_faces(lobby_faces))
		Net.hook(self, Net.peer_left, func(id: int):
			roster.erase(id)
			lobby_faces.erase(id)
			up_states.erase(id)
			toys.forget(id)
			coisas.esquece(id)
			parque.esquece(id)
			_send_roster())
		Net.hook(self, Net.lobby_up, func(id: int, st: Array): up_states[id] = st)
		Net.lobby_event.connect(_on_event)
		Net.hook(self, Net.voice_from_peer, func(id: int, data: PackedByteArray):
			_play_voice(id, data)
			Net.broadcast_voice(id, data, id))
		Net.hook(self, Net.look_from_peer, func(id: int, face: PackedByteArray, look: String):
			if roster.has(id):
				roster[id][1] = look
				if not face.is_empty():
					lobby_faces[id] = face
				_send_roster()
				Net.broadcast_faces(lobby_faces)
				_apply_remote_faces())


func _send_roster() -> void:
	Net.room_players = roster.size()
	_sem_repetir(roster)
	var payload := {"players": roster, "npcs": npc_ids, "casa": casa.pacote(), "coisas": coisas.pacote(), "musica": instr.pacote()}
	Net.lobby_send_roster(payload)
	_on_roster(payload)


func _my_state() -> Array:
	var it := item
	if held != null:
		it = parque.estado() if held.has_meta("parque") else coisas.estado() if held.has_meta("coisa") else "dardo" if int(held.get_meta("tipo")) < 0 else "g%d" % int(held.get_meta("tipo"))
	elif item == "celular":
		it = cel.estado()
	elif item == "filmadora":
		it = filma.estado()
	elif item == "livro":
		it = livro.estado()
	return [player.global_position.x, player.global_position.y, player.global_position.z, toon.rotation.y,
		toon.walk_speed, int(toon.arm_pose[0]), int(toon.arm_pose[1]), toon.emote, toon.sitting, it, Bebida.nivel(),
		_hand_l if toon.hold[0] != null else null, _hand_r if toon.hold[1] != null else null, RodaEmotes.cara]


var _vez_bichos := false


func _net_tick(delta: float) -> void:
	if Net.mode == Net.Mode.SOLO:
		return
	_send_t -= delta
	if _send_t > 0.0:
		return
	_send_t = 1.0 / 20.0
	if Net.is_client():
		Net.lobby_send(_my_state())
		return
	var p := {1: _my_state()}
	for id in up_states:
		p[id] = up_states[id]
	var n: Array = []
	for npc in npcs:
		if _vez_bichos:   # os bichos vão um pacote sim, um não: metade do peso para quem hospeda
			break
		n.append([npc.global_position.x, npc.global_position.z, npc.toon.rotation.y, npc.toon.walk_speed, npc.toon.emote, npc.talking, npc.global_position.y, npc.toon.sitting, npc.toon.bebado, npc.levando])
	_vez_bichos = not _vez_bichos
	Net.lobby_broadcast({"p": p, "n": n, "o": toys.pack()})
	_on_states({"p": p})


func _on_roster(payload: Dictionary) -> void:
	var players: Dictionary = payload.get("players", {})
	if Net.is_client():
		casa.recebe(payload.get("casa", {}))
		coisas.recebe(payload.get("coisas", {}))
	var me := multiplayer.get_unique_id()
	for id in remotes.keys():
		if not players.has(id):
			remotes[id].node.queue_free()
			remotes.erase(id)
			toys.forget(id)
			coisas.esquece(id)
			parque.esquece(id)
	for id in players:
		if id == me:
			continue
		var look := str(players[id][1])
		if remotes.has(id) and remotes[id].look == look:
			if remotes[id].name != str(players[id][0]):
				remotes[id].name = str(players[id][0])
				remotes[id].tag.text = remotes[id].name
			continue
		var pos := Vector3(0, 0.05, 2.8)
		if remotes.has(id):   # trocou de visual: refaz o boneco
			pos = remotes[id].node.global_position
			remotes[id].node.queue_free()
		remotes[id] = _make_remote(str(players[id][0]), look, pos)
	if npcs.is_empty() and Net.is_client():
		_spawn_npcs(payload.get("npcs", []), true)
		var mus: Array = payload.get("musica", [])
		if mus.size() == 3:
			instr.comeca(int(mus[0]), str(mus[1]), int(mus[2]))
	if Net.is_client():
		var ids: Array = payload.get("npcs", [])
		if ids.size() == npcs.size():
			npc_ids = ids
		_sem_repetir(players)
	_apply_remote_faces()


## Põe o rosto desenhado de cada amigo no boneco dele (só aparece no visual "Você", que tem rosto).
func _apply_remote_faces() -> void:
	for id in remotes:
		var t: Node3D = remotes[id].toon
		if t == null or t.face_quad == null or not lobby_faces.has(id):
			continue
		var img := Image.new()
		if img.load_png_from_buffer(lobby_faces[id]) != OK:
			continue
		var m := StandardMaterial3D.new()
		m.albedo_texture = ImageTexture.create_from_image(img)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.roughness = 1.0
		t.face_quad.material_override = m


func _make_remote(pname: String, look: String, pos: Vector3) -> Dictionary:
	var body := CharacterBody3D.new()   # tem colisão: garrafa acerta o amigo (camada 4: jogadores não se empurram)
	body.collision_layer = 8
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.24
	cap.height = 1.45
	cs.shape = cap
	cs.position = Vector3(0, 0.725, 0)
	body.add_child(cs)
	add_child(body)
	body.global_position = pos
	var t := Toon.new()
	t.standing = true
	t.setup(Chars.by_id(look), 1)
	t.scale = Vector3.ONE * 1.25
	body.add_child(t)
	Passos.liga(t, Casa.piso_em, func(): return not t.sitting, -2.0)
	var tag := Label3D.new()
	tag.text = pname
	tag.font_size = 40
	tag.pixel_size = 0.0027
	tag.outline_size = 8
	tag.modulate = Color(0.6, 1.0, 0.7)
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	var alto := clampf(t.topo() + 0.1, 1.45, 2.2)
	tag.position = Vector3(0, alto, 0)
	tag.add_to_group("rotulo")
	tag.add_to_group("nomes")
	body.add_child(tag)
	var vo: Node3D = preload("res://scripts/voice_out.gd").new()   # voz do amigo sai da cabeça dele
	vo.position = Vector3(0, 1.7, 0)
	body.add_child(vo)
	return {"node": body, "toon": t, "voice": vo, "tag": tag, "alto": alto, "name": pname, "look": look, "target": pos, "yaw": 0.0, "walk": 0.0, "emote": "", "ritmo": Relogio.new()}


func _on_states(states: Dictionary) -> void:
	var me := multiplayer.get_unique_id()
	var p: Dictionary = states.get("p", {})
	for id in p:
		if id == me or not remotes.has(id):
			continue
		var st: Array = p[id]
		var r: Dictionary = remotes[id]
		r.target = Vector3(st[0], st[1], st[2])
		r.yaw = float(st[3])
		r.ritmo.guarda(int(st[14]) if st.size() > 14 else Relogio.agora_ms(), Time.get_ticks_msec() / 1000.0, r.target, r.yaw)
		r.walk = float(st[4])
		r.toon.arm_pose = [int(st[5]), int(st[6])]
		r.toon.sitting = st.size() > 8 and bool(st[8])
		r.toon.voando = not r.toon.sitting and float(st[1]) - Casa.chao(r.target) > 0.18 and float(st[1]) < 1.6
		var it := str(st[9]) if st.size() > 9 else ""
		if it != str(r.get("item", "")):
			r["item"] = it
			if r.get("gun") != null and is_instance_valid(r.gun):
				r.gun.queue_free()
			r["gun"] = _gun_on_toon(r.toon, it) if it in ARMAS else null
			instr.guarda(id)
			instr.pega(id, it)
			cel.recebe_item(id, it)
			filma.recebe_item(id, it)
			fita.recebe_item(id, it)
			casa.controle.recebe_item(id, it)
			livro.recebe_item(id, it)
			if r.toon.carry != null and is_instance_valid(r.toon.carry):
				r.toon.carry.queue_free()
			r.toon.carry = null
			if it == "dardo" or it.begins_with("g") or it.begins_with("k:") or it.begins_with("m:"):   # garrafa, dardo ou coisa na mão do amigo
				var c: Node3D = parque.do_estado(it) if it[0] == "m" else coisas.do_estado(it) if it[0] == "k" else Brinquedos.model("dardo") if it == "dardo" else Bebida.garrafa(clampi(int(it.substr(1)), 0, Bebida.TIPOS.size() - 1))
				if c != null:
					r.node.add_child(c)
					c.top_level = true
					r.toon.carry = c
					r.toon.carry_grip = 0.09 if it.begins_with("g") else 0.0
		r.toon.bebado = float(st[10]) if st.size() > 10 else 0.0
		r.toon.expressao = int(st[13]) if st.size() > 13 else 0
		r.voice.drunk(r.toon.bebado > 0.3)
		r["hands"] = [st[11], st[12]] if st.size() > 12 else [null, null]
		var em := str(st[7])
		if em != r.emote:
			r.emote = em
			if em != "":
				r.toon.play_emote(em)
			else:
				r.toon.stop_emote()   # parou de dançar (ou saiu andando)
	var n: Array = states.get("n", [])
	if Net.is_client():
		for i in mini(n.size(), npcs.size()):
			npcs[i].net_pos = Vector3(n[i][0], 0.05, n[i][1])
			npcs[i].net_yaw = float(n[i][2])
			npcs[i].net_hora = int(states.get("t", 0))
			npcs[i].net_walk = float(n[i][3])
			if n[i].size() >= 6:
				npcs[i].net_emote = str(n[i][4])
				npcs[i].net_talk = bool(n[i][5])
			if n[i].size() >= 8:
				npcs[i].net_pos.y = float(n[i][6])
				npcs[i].toon.sitting = bool(n[i][7])
			if n[i].size() >= 10:
				npcs[i].toon.bebado = float(n[i][8])
				npcs[i].leva(int(n[i][9]))
		toys.unpack(states.get("o", []))


## Voz no mundo: cliente manda para o host; o host repassa para todos (o "assento" aqui é o id do amigo).
func _on_my_voice(data: PackedByteArray) -> void:
	if Net.is_client():
		Net.send_voice(data)
	elif Net.is_host():
		Net.broadcast_voice(1, data, 0)


func _play_voice(id: int, data: PackedByteArray) -> void:
	if remotes.has(id):
		cel.ouve_de_fora(id, data, Settings.player_volume(str(remotes[id].get("name", ""))) * 1.5)
	if remotes.has(id) and not cel.recebe_voz(id, data, Settings.player_volume(str(remotes[id].get("name", ""))) * 1.5):
		remotes[id].voice.push(data, Settings.player_volume(str(remotes[id].get("name", ""))) * 1.5)   # (o volume geral já está no canal "Voice")


## Indicador do microfone (canto de baixo): mostra se está captando e se está mandando a voz.
func _mic_tick(delta: float) -> void:
	if mic_icone == null:
		return
	toon.mic_level = Settings.mic_level   # a minha boca mexe também: aparece em 3ª pessoa e nas selfies
	_mic_silent = 0.0 if Settings.mic_peak > 0.002 else _mic_silent + delta
	var mudo := not Settings.mic_aberto() or _mic_silent > 6.0
	mic_icone.get_child(0).visible = mudo   # a barra cortando o ícone
	mic_icone.modulate = Color(1, 0.45, 0.38, 0.85) if mudo else (Color(0.5, 1, 0.6) if Settings.talking else Color(1, 1, 1, 0.5))
	for r in remotes.values():   # boca do amigo mexe com a voz dele
		if r.get("tag") != null:   # o nome acompanha a cabeça de quem saiu voando
			r.tag.global_position = r.toon.head.global_position + Vector3(0, 0.55, 0) if r.toon.mole != null else r.node.global_position + Vector3(0, r.alto, 0)
		r.toon.mic_level = r.voice.level
	if cel.em_ligacao() and remotes.has(cel._peer(cel.chamada.com)):
		var am: Dictionary = remotes[cel._peer(cel.chamada.com)]
		am.toon.mic_level = maxf(am.toon.mic_level, cel.voz.level)


## Eu levei uma garrafada: caio, mostro em 3ª pessoa e aviso os amigos.
func _knock_me(impulse: Vector3, onde := Vector3.INF) -> void:
	if stunned:
		return
	_stand_up()
	if toys.holding >= 0:
		toys.drop(impulse * 0.5)
	stunned = true
	_posso_levantar = false
	Net.after(self, 0.9, func(): _posso_levantar = true)
	var antes := vista
	if not third:
		_poe_vista(1)
		pitch = maxf(pitch, -0.4)   # olhando para o chão, a câmera de fora subia até o teto
	if Net.is_host() or Net.is_client():
		Net.lobby_event_send("pknock", [impulse.x, impulse.y, impulse.z] + _ponto(onde, player.global_position))
	_ragdoll(toon, player, impulse, onde, func():
		stunned = false
		if antes == 0 and third:
			_poe_vista(0))


## No chão eu fico até apertar Espaço (os bichos levantam sozinhos).
var _posso_levantar := false
func _levanta_me() -> void:
	if not _posso_levantar or toon.mole == null:
		return
	_posso_levantar = false
	_de_pe(toon, player)
	if Net.is_host() or Net.is_client():
		Net.lobby_event_send("plevanta", [])


func _de_pe(t: Node3D, holder: Node3D) -> void:
	if t.mole == null or not is_instance_valid(holder):
		return
	if holder == player:
		var fora: Array[RID] = [player.get_rid()]
		holder.global_position = lugar_livre(t.onde_caiu(), holder.global_position, fora)
	t.levanta()
	var pronto: Callable = t.get_meta("de_pe", Callable())
	if pronto.is_valid():
		Net.after(t, Toon.LEVANTA, pronto)


## O ponto do golpe viaja como distância até os pés (cada tela tem o boneco um pouquinho fora do lugar).
func _ponto(onde: Vector3, pes: Vector3) -> Array:
	var d := onde - pes if onde.is_finite() else Vector3(0, -99, 0)
	return [d.x, d.y, d.z]


func _do_ponto(data: Array, i: int, pes: Vector3) -> Vector3:
	var d := Vector3(data[i], data[i + 1], data[i + 2])
	return pes + d.limit_length(3.0) if d.y > -50.0 else Vector3.INF


## Corpo mole de qualquer boneco (toon.amolece): cai, rola, fica largado e levanta onde parou.
func _ragdoll(t: Node3D, holder: Node3D, impulse: Vector3, onde: Vector3, done: Callable) -> void:
	var fora: Array[RID] = []
	if holder is CollisionObject3D:
		fora.append(holder.get_rid())
	cai_mole(t, impulse, onde, fora, holder.global_position.y)
	if impulse.length() > 3.0 and not onde.is_finite():
		_play_at(Sfx.glass(), holder.global_position + Vector3(0, 1, 0))
	t.set_meta("de_pe", done)   # gente levanta quando quer: ver _levanta_me e o aviso "plevanta"


## Impulso → velocidade, com o som de cada parte batendo no chão. Os bichos (lobby_npc) usam também.
func cai_mole(t: Node3D, impulse: Vector3, onde: Vector3, fora: Array[RID], piso: float) -> void:
	for s in seats:   # estava num assento: o chão é o da frente dele, não o da almofada
		if (s.pos as Vector3).distance_to(Vector3(t.global_position.x, piso, t.global_position.z)) < 0.35:
			piso = s.out.y
			break
	t.amolece(impulse / 3.0 + Vector3(0, 1.1, 0), piso, Callable(), fora, onde)
	var ult := [0]
	var som := func(forca: float) -> void:
		var agora := Time.get_ticks_msec()
		if agora - int(ult[0]) > 170 and is_instance_valid(t):
			ult[0] = agora
			_play_at(Sfx.cartoon("bonk"), t.onde_caiu() + Vector3(0, 0.2, 0), 0.25, clampf(-26.0 + forca * 3.0, -26.0, -10.0))
	t.pancada.connect(som)
	Net.after(t, 2.5, func(): t.pancada.disconnect(som))


## Ponto livre para ficar em pé mais perto de "ate" (se caiu embaixo da mesa, volta um pouco na direção de onde estava).
func lugar_livre(ate: Vector3, de: Vector3, fora: Array[RID]) -> Vector3:
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.27
	cap.height = 1.0
	q.shape = cap
	q.exclude = fora
	q.collision_mask = 1
	for k in 11:
		var p := ate.lerp(de, k / 10.0)
		p.y = de.y
		q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 0.62, 0))
		if get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			return p
	return de


func _move_remotes(delta: float) -> void:
	_mic_tick(delta)
	var k := clampf(delta * 12.0, 0.0, 1.0)
	for r in remotes.values():
		var node: Node3D = r.node
		var ja: Array = r.ritmo.onde(Time.get_ticks_msec() / 1000.0, delta)
		if ja.is_empty():
			ja = [r.target, r.yaw]
		node.global_position = ja[0] if node.global_position.distance_to(ja[0]) < 0.6 or r.get("down", false) else node.global_position.lerp(ja[0], k)
		if r.get("down", false):
			continue
		Npc.molda(r.node.get_child(0), r.toon)
		r.toon.rotation.y = lerp_angle(r.toon.rotation.y, ja[1], clampf(delta * 25.0, 0.0, 1.0))
		r.toon.walk_speed = r.walk
		if r.toon.emote == "":
			r.toon.mira_olhos(r.toon.olhos_mundo(), Basis.from_euler(Vector3(float(r.get("olhar", 0.0)), r.yaw, 0)) * Vector3.FORWARD)
		if instr.ocupado(r):
			continue
		var hands: Array = r.get("hands", [null, null])
		for i in 2:
			if cel.ocupa(remotes.find_key(r)) or (r.get("gun") != null and (i == 1 or str(r.get("item", "")) == "escopeta")):
				continue
			if hands[i] == null:
				r.toon.hold[i] = null
				continue
			var goal: Vector3 = node.global_position + (hands[i] as Vector3)
			r.toon.hold[i] = goal if r.toon.hold[i] == null else (r.toon.hold[i] as Vector3).lerp(goal, k)


func _on_event(kind: String, data: Array, _from: int) -> void:
	for k in data.size():   # números estragados não entram na física
		if data[k] is float and not is_finite(data[k]):
			return
	match kind:
		"nome":   # um amigo trocou o nick
			if Net.is_host() and data.size() == 1 and data[0] is String and roster.has(_from):
				var nick := str(data[0]).strip_edges().substr(0, 16)
				if nick != "" and nick != str(roster[_from][0]):
					roster[_from][0] = nick
					_send_roster()
		"olhar":
			if data.size() == 1 and remotes.has(_from):
				remotes[_from]["olhar"] = clampf(float(data[0]), -1.3, 1.1)
		"coisa":
			coisas.evento(data, _from)
		"parque":
			parque.evento(data, _from)
		"throw":
			if data.size() == 7:
				_spawn_bottle(Vector3(data[0], data[1], data[2]), Vector3(data[3], data[4], data[5]), int(data[6]), false)
		"knock":
			var i := int(data[0]) if data.size() == 7 else -1
			if Net.is_client() and i >= 0 and i < npcs.size():
				npcs[i].knock(Vector3(data[1], data[2], data[3]), _do_ponto(data, 4, npcs[i].global_position))
		"pknock":   # um amigo levou garrafada: o boneco dele cai na minha tela também
			if remotes.has(_from) and data.size() == 6 and not remotes[_from].get("down", false):
				var r: Dictionary = remotes[_from]
				r["down"] = true
				_ragdoll(r.toon, r.node, Vector3(data[0], data[1], data[2]).limit_length(26.0), _do_ponto(data, 3, r.node.global_position), func(): r["down"] = false)
		"plevanta":
			if remotes.has(_from) and remotes[_from].get("down", false):
				_de_pe(remotes[_from].toon, remotes[_from].node)
		"gun":   # alguém atirou (os dados vêm de quem atirou)
			if data.size() == 9:   # [de, até, quem, qual, extra]: extra = outro bago do mesmo tiro (sem som)
				var from_pos := Vector3(data[0], data[1], data[2])
				var r: Dictionary = remotes.get(_from, {})
				var hit := Vector3(data[3], data[4], data[5])
				var g: Variant = r.get("gun")
				if int(data[8]) == 0:
					if g != null and is_instance_valid(g):
						from_pos = g.boca()
						g.dispara(hit)
					_gun_fx(from_pos, hit, true, str(r.get("item", "pistola")))
					_assusta(from_pos)
				_gun_hit(int(data[6]), int(data[7]), (hit - from_pos).normalized(), hit, str(r.get("item", "")) == "escopeta")
		"gole":
			if data.size() == 1 and remotes.has(_from):
				_sip(remotes[_from].toon, clampi(int(data[0]), 0, Bebida.TIPOS.size() - 1))
		"bicho_gole":   # host avisa: um bicho bebeu
			if data.size() == 2 and int(data[0]) >= 0 and int(data[0]) < npcs.size():
				_sip(npcs[int(data[0])].toon, clampi(int(data[1]), 0, Bebida.TIPOS.size() - 1))
		"resposta":   # host avisa: um bicho respondeu a alguém
			if Net.is_client() and data.size() == 3 and int(data[0]) >= 0 and int(data[0]) < npcs.size():
				_responde(npcs[int(data[0])], str(data[1]).left(20), str(data[2]).left(160))
		"papo":   # host avisa: dois bichos estão conversando
			if Net.is_client() and data.size() == 3 and int(data[0]) >= 0 and int(data[0]) < npcs.size():
				fala_dialogo(npcs[int(data[0])], int(data[1]), int(data[2]))
		"gesto":
			if data.size() == 1 and remotes.has(_from) and str(data[0]) in Toon.GESTOS_MAO:
				_gesto_mao(remotes[_from].toon, str(data[0]))
		"bicho_ev":
			eventos.recebe(data, _from)
		"toca":
			if data.size() == 3:
				_clap_fx(Vector3(data[0], data[1], data[2]))
		"foto":   # um amigo tirou foto: clarão e a turma dele faz pose
			if remotes.has(_from):
				var de_: Vector3 = remotes[_from].node.global_position + Vector3(0, 1.25, 0)
				_play_at(Sfx.get_sound("foto"), de_, 0.0, -2.0)
				var cl := OmniLight3D.new()
				cl.light_energy = 5.0
				cl.omni_range = 5.0
				add_child(cl)
				cl.global_position = de_ - remotes[_from].toon.global_basis.z * 0.5
				Net.after(self, 0.4, func(): create_tween().tween_property(cl, "light_energy", 0.0, 0.15).finished.connect(cl.queue_free))
				if Net.is_host():
					crowd(de_, ["joinha", "acenar", "palmas"], 4.0)
		"aponta":
			if data.size() == 2 and remotes.has(_from):
				if int(data[0]) == 2 and int(data[1]) == multiplayer.get_unique_id():
					Net.toast("%s apontou para você" % remotes[_from].name, 3.0)
					_play_at(Sfx.get_sound("clique"), player.global_position + Vector3(0, 1.2, 0), 0.0, -2.0)
				elif int(data[0]) == 1 and Net.is_host() and int(data[1]) >= 0 and int(data[1]) < npcs.size():
					_apontaram(npcs[int(data[1])], remotes[_from].node)
		"ordem":
			if data.size() == 2 and Net.is_host() and remotes.has(_from) and int(data[0]) >= 0 and int(data[0]) < npcs.size() and data[1] is String:
				if data[1] in preload("res://scripts/conversa.gd").Banco.ORDENS or data[1] in ["piada", "quem"]:
					_manda(npcs[int(data[0])], data[1], remotes[_from].node)
		"casa":
			casa.evento(data)
		"pede":
			garcons.evento(data, _from)
		"garcom":
			garcons.recebe_fala(data)
		"cel":
			cel.evento(data, _from)
		"tv":
			casa.tv_clipes.evento(data, _from)
		"cel_tela":
			cel.vizinho.chega(data, _from)
		"cel_som":
			cel.vizinho.chega_som(data, _from)
		"cel_linha":
			cel.linha(data, _from)
		"cel_fala":
			cel.fala_de_fora(data, _from)
		"cel_bicho":
			if data.size() == 2:
				cel._bicho_segura(int(data[0]), bool(data[1]))
		"rr":
			russa.evento(data, _from)
		"ta":
			estande.evento(data, _from)
		"nota", "pedal", "efeito", "musica", "licenca":
			instr.evento(kind, data, _from)
		"pega", "solta", "caca", "botao", "dardo":
			toys.event(kind, data, _from)
		"ready":
			if Net.is_host():
				_send_roster()
		"table":
			if Net.is_host() and data.size() == 1 and str(data[0]) in ["poker", "domino", "blackjack", "roulette", "cartada", "sinuca", "donos", "pavio", "arena"]:
				_start_table(str(data[0]))


# ---------------------------------------------------------------- apontar e pedir

## Bicho ou amigo bem no meio da mira, até "longe" metros (null = ninguém).
func _na_mira(longe: float) -> Node3D:
	var o := camera.global_position
	var f := -camera.global_basis.z
	if third:
		longe += 3.2
	var res := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + f * longe, 1 | 8, [player.get_rid()]))
	if res.is_empty():
		return null
	if npcs.has(res.collider):
		return res.collider
	for id in remotes:
		if remotes[id].node == res.collider:
			return res.collider
	return null


## Botão do meio: aponta. O bicho responde; o amigo fica sabendo (e pode apontar de volta).
func _aponta() -> void:
	if stunned or held != null or _aponta_cd > Time.get_ticks_msec():
		return
	_aponta_cd = Time.get_ticks_msec() + 1500
	var n := _na_mira(12.0)
	if n == null:
		return
	if npcs.has(n):
		if Net.is_client():
			Net.lobby_event_send("aponta", [1, npcs.find(n)])
		else:
			_apontaram(n, player)
		return
	for id in remotes:
		if remotes[id].node == n:
			Net.lobby_event_send("aponta", [2, id])
			Net.toast("Você apontou para %s" % remotes[id].name, 1.6)


func _apontaram(n: Node3D, dono: Node3D) -> void:
	if n.down:
		return
	if not n.busy() and not n.toon.sitting and n.prog.is_empty():   # para e encara quem apontou
		n._larga_tudo("acenar", 3.5)
		n.target = n.global_position
		n._arrived = true
		n.face_to = dono.global_position
	_fala_de(n, ["shock", "raise", ""].pick_random(), preload("res://scripts/conversa.gd").resposta(n.look, "apontou"))


## O host decide a fala e todo mundo ouve.
func _fala_de(n: Node3D, reac: String, texto: String) -> void:
	_responde(n, reac, texto)
	if Net.is_host():
		Net.lobby_event_send("resposta", [npcs.find(n), reac, texto])


## Uma fala de conversa entre dois bichos (dialogos.gd); devolve quanto ela dura. O anfitrião avisa os amigos.
func fala_dialogo(n: Node3D, i: int, k: int) -> float:
	var D := preload("res://scripts/dialogos.gd")
	if i < 0 or i >= D.LISTA.size() or k < 0 or k >= D.LISTA[i][2].size():
		return 0.0
	var texto: String = D.LISTA[i][2][k]
	var voz: AudioStream = preload("res://scripts/fala.gd").recorded(n.look, texto.replace("\"", ""))
	var secs := voz.get_length() if voz != null else clampf(texto.length() * 0.065, 1.4, 5.0)
	if not n.down:
		n.say(texto, secs)
	if Net.is_host():
		Net.lobby_event_send("papo", [npcs.find(n), i, k])
	return secs


## Pedido feito pelo painel (ou vindo de um amigo).
func pede(n: Node3D, pedido: String) -> void:
	if Net.is_client():
		Net.lobby_event_send("ordem", [npcs.find(n), pedido])
	else:
		_manda(n, pedido, player)


func _manda(n: Node3D, pedido: String, dono: Node3D, fala := true) -> void:
	var C := preload("res://scripts/conversa.gd")
	if not is_instance_valid(n) or not is_instance_valid(dono) or not n.pode_ouvir():
		return
	var deu := true
	if pedido in C.Banco.ORDENS:
		deu = n.obedece(pedido, dono)
		if deu and pedido != "solta":   # cumpre olhando para quem pediu
			n.ouvindo = dono
			n._ouve = 16.0
	if fala:
		_fala_de(n, C.reacao(pedido) if deu else "lose", C.resposta(n.look, pedido if deu else "ocupado" if pedido == "toca" else "hein"))


## Pedido por voz (conversa.gd). quem: "" = o que estou olhando, "*" = todos, ou os ids chamados pelo nome.
## Devolve o id de quem cumpriu ("" = ninguém ou todos): é com ele que a conversa continua.
func ordem(lista: Array, quem: String, pedido: String, de: int) -> String:
	var dono: Node3D = player if de == 0 else (remotes[de].node if remotes.has(de) else null)
	if dono == null:
		return ""
	if quem == "*":
		for k in lista.size():
			_manda(lista[k][0], pedido, dono, k < 2)
		return ""
	var ids := quem.split(",", false)
	var frente: Vector3 = -(Basis(Vector3.UP, yaw).z if de == 0 else remotes[de].toon.global_basis.z)
	var melhor: Node3D = null
	var nota := INF
	for b in lista:
		var n: Node3D = b[0]
		if not ids.is_empty() and not str(b[1]) in ids:
			continue
		var d: Vector3 = n.global_position - dono.global_position
		d.y = 0
		var v := d.length() + (1.0 - frente.dot(d.normalized())) * 3.0
		if pedido in ["fica", "solta"] and n.lider == dono:   # quem já está me seguindo
			v -= 6.0
		if pedido == "para" and (n.lider == dono or n.toon.emote != "" or n.prog.get("tipo", "") == "piano"):   # quem está fazendo alguma coisa
			v -= 4.0
		if v < nota:
			nota = v
			melhor = n
	if melhor == null:
		return ""
	_manda(melhor, pedido, dono)
	return str(melhor.look)


## Um jogador falou com este bicho: ele para e olha para a pessoa (conversa.gd).
func atende(n: Node3D, de: int) -> void:
	var dono: Node3D = player if de == 0 else (remotes[de].node if remotes.has(de) else null)
	if is_instance_valid(n) and dono != null:
		n.atende(dono)


## O bicho vira para quem está mais perto, faz a cara e fala.
func _responde(n: Node3D, reac: String, texto: String) -> void:
	if not is_instance_valid(n) or n.down:
		return
	if reac != "":
		n.toon.react(reac)
	n.say(texto, 3.2)


func _start_table(game: String) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var err: String = await Net.start_group(game)
	if err != "":
		status.text = "Não deu para abrir a mesa: " + err


func _back_to_menu() -> void:
	Net.leave()
	Net.world = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Net.vai("res://scenes/menu.tscn")

func _play_at(stream: AudioStream, at: Vector3, max_secs := 0.0, vol_db := 0.0) -> void:
	Pistola.toca(self, stream, at, max_secs, vol_db)


# ---------------------------------------------------------------- roda de emotes (segurar B)

func _build_wheel(layer: CanvasLayer) -> void:
	juke_tela = preload("res://scripts/ui/jukebox_tela.gd").new()
	layer.add_child(juke_tela)
	wheel = RodaEmotes.new()
	layer.add_child(wheel)
	roda_i = RodaInstr.new()
	layer.add_child(roda_i)
	roda_i.escolheu.connect(_equip)


## Garrafa quebrando: cacos de vidro que voam e somem.
func _shatter(at: Vector3, m: Material) -> void:
	for i in 10:
		var shard := RigidBody3D.new()
		shard.mass = 0.05
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.03, 0.01, 0.03)
		cs.shape = bs
		shard.add_child(cs)
		var mi := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.05, 0.05, 0.01)
		mi.mesh = pm
		mi.material_override = m
		shard.add_child(mi)
		add_child(shard)
		shard.global_position = at + Vector3(randf_range(-0.05, 0.05), 0.05, randf_range(-0.05, 0.05))
		shard.linear_velocity = Vector3(randf_range(-2.5, 2.5), randf_range(1, 3.5), randf_range(-2.5, 2.5))
		shard.angular_velocity = Vector3(randf(), randf(), randf()) * 15.0
		var tw := shard.create_tween()
		tw.tween_interval(2.0)
		tw.tween_property(mi, "scale", Vector3.ZERO, 0.5)
		tw.tween_callback(shard.queue_free)


# ---------------------------------------------------------------- ícones (gerados pelo próprio jogo: --icons)

func _icon(name: String) -> Texture2D:
	var p := "res://assets/icons/%s.png" % name
	return load(p) if ResourceLoader.exists(p) else null


## Gera os ícones: silhueta do boneco em cada pose de emote e foto do modelo da pistola.
## Roda uma vez no desenvolvimento ("-- --icons") e os PNGs ficam em assets/icons/.
func _make_icons() -> void:
	var dir := ProjectSettings.globalize_path("res://assets/icons")
	DirAccess.make_dir_recursive_absolute(dir)
	var vp := SubViewport.new()
	vp.size = Vector2i(160, 160)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var cam := Camera3D.new()
	cam.fov = 40
	vp.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 40, 0)
	vp.add_child(sun)
	var t := Toon.new()
	t.standing = true
	t.setup(Chars.by_id("human"), 1)
	vp.add_child(t)
	cam.position = Vector3(0.35, 0.85, 2.7)
	cam.look_at(Vector3(0, 0.75, 0))
	var ids: Array = ["acenar"]
	for k in ids.size():
		var id: String = ids[k]
		t.stop_emote()
		t.body.rotation = Vector3.ZERO
		t.body.scale = Vector3.ONE
		await get_tree().create_timer(0.5).timeout
		t.play_emote(id)
		await get_tree().create_timer(0.55).timeout
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		for y in img.get_height():
			for x in img.get_width():
				img.set_pixel(x, y, Color(1, 1, 1, 1) if img.get_pixel(x, y).a > 0.35 else Color(0, 0, 0, 0))
		var used := img.get_used_rect().grow(6)   # recorta só o boneco e deixa quadrado
		var side := maxi(used.size.x, used.size.y)
		var sq := Image.create(side, side, false, Image.FORMAT_RGBA8)
		sq.blit_rect(img, used, Vector2i((side - used.size.x) / 2, (side - used.size.y) / 2))
		sq.resize(128, 128, Image.INTERPOLATE_LANCZOS)
		sq.save_png(dir.path_join(("item_maos") + ".png"))
	t.queue_free()
	# pistola: foto de lado, colorida
	var g := Pistola.make()
	vp.add_child(g)
	g.rotation_degrees = Vector3(0, 0, -8)
	cam.fov = 30
	cam.position = Vector3(0.75, 0.05, -0.07)
	cam.look_at(Vector3(0, 0.0, -0.07))
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	var gi := vp.get_texture().get_image()
	gi.convert(Image.FORMAT_RGBA8)
	var gu := gi.get_used_rect().grow(4)
	var gs := maxi(gu.size.x, gu.size.y)
	var gq := Image.create(gs, gs, false, Image.FORMAT_RGBA8)
	gq.blit_rect(gi, gu, Vector2i((gs - gu.size.x) / 2, (gs - gu.size.y) / 2))
	gq.resize(128, 128, Image.INTERPOLATE_LANCZOS)
	gq.save_png(dir.path_join("item_pistola.png"))
	g.queue_free()
	g = Instrumentos.modelo("filmadora")
	vp.add_child(g)
	g.position = Vector3(0.02, -0.05, 0)
	cam.position = Vector3(0.62, 0.22, -0.5)
	cam.look_at(Vector3(0, 0.0, 0))
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	gi = vp.get_texture().get_image()
	gi.convert(Image.FORMAT_RGBA8)
	gu = gi.get_used_rect().grow(4)
	gs = maxi(gu.size.x, gu.size.y)
	gq = Image.create(gs, gs, false, Image.FORMAT_RGBA8)
	gq.blit_rect(gi, gu, Vector2i((gs - gu.size.x) / 2, (gs - gu.size.y) / 2))
	gq.resize(128, 128, Image.INTERPOLATE_LANCZOS)
	gq.save_png(dir.path_join("item_filmadora.png"))
	g.queue_free()
	g = preload("res://scripts/fita.gd").modelo()
	vp.add_child(g)
	g.position = Vector3(0, 0, -0.4)
	g.rotation_degrees = Vector3(-14, 24, -8)
	cam.position = Vector3.ZERO
	cam.rotation = Vector3.ZERO
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	gi = vp.get_texture().get_image()
	gi.convert(Image.FORMAT_RGBA8)
	gu = gi.get_used_rect().grow(4)
	gs = maxi(gu.size.x, gu.size.y)
	gq = Image.create(gs, gs, false, Image.FORMAT_RGBA8)
	gq.blit_rect(gi, gu, Vector2i((gs - gu.size.x) / 2, (gs - gu.size.y) / 2))
	gq.resize(128, 128, Image.INTERPOLATE_LANCZOS)
	gq.save_png(dir.path_join("item_fita.png"))
	vp.queue_free()
	print("ICONES PRONTOS: ", ids.size() + 1)


# ---------------------------------------------------------------- inventário e pistola de pólvora

func _build_inventory(layer: CanvasLayer) -> void:
	hotbar = HBoxContainer.new()
	hotbar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hotbar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hotbar.position.y = -64
	hotbar.add_theme_constant_override("separation", 6)
	hotbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hotbar)
	var cat := {}
	for q in ITEMS:
		cat[q[0]] = [q[2], q[3], _icon("item_" + str({"": "maos", "instrumentos": "roda"}.get(q[0], q[0])))]
	for q in RodaInstr.LISTA:
		cat[q[0]] = [q[1], "Toca de verdade com o teclado do computador.", _icon("item_" + str(q[0]))]
	cat["fita"] = ["Fita", "O vídeo que você tirou da filmadora. Coloque no videocassete da sala de música.", _icon("item_fita")]
	cat["controle"] = ["Controle da TV", "Aponte para a televisão da sala de música: clique troca o canal, direito liga e desliga, rodinha muda o volume.", _icon("item_controle")]
	cat["livro"] = ["Livro", "Da estante da sala de música. Clique para abrir e ler onde quiser.", _icon("item_livro")]
	inv_panel = preload("res://scripts/mochila.gd").new()
	layer.add_child(inv_panel)
	inv_panel.monta(cat, hotbar)
	inv_panel.pegou.connect(_equip)
	livro.setup(self, layer)
	_update_hotbar()


func _toggle_inventory() -> void:
	inv_panel.alterna(not inv_panel.visible)


func _update_hotbar() -> void:
	inv_panel.na_mao = item
	inv_panel._pinta()


func _equip(id: String) -> void:
	if id == "instrumentos":
		roda_i.abre()
		return
	if id == item:
		return
	if id != "" and toys.holding >= 0:
		toys.drop(Vector3.ZERO)
	if id != "" and held != null:   # larga a garrafa (ela some)
		held.queue_free()
		held = null
		toon.carry = null
	item = id
	instr.guarda(0)
	instr.pega(0, id)
	cel.mostra(id == "celular")
	filma.mostra(id == "filmadora")
	fita.mostra(id == "fita")
	casa.controle.mostra(id == "controle")
	livro.mostra(id == "livro")
	if arma != null:
		arma.queue_free()
		arma = null
	if id in ARMAS:
		arma = ArmaMao.nova(toon, id, camera)
	_update_hotbar()


var _pitch_mandei := 0.0
var _passo_t := 0.0
var _passo_a := 0.0
var _olho_t := 0.0


## Balanço do passo para o que está nas mãos na 1ª pessoa.
func balanco() -> Vector3:
	return Vector3(cos(_passo_t * 0.5) * 0.013, -absf(sin(_passo_t * 0.5)) * 0.017, 0) * _passo_a + Vector3(0, sin(Time.get_ticks_msec() * 0.0017) * 0.003, 0)


var _atirei := 0.0


## A minha arma segue a câmera (1ª pessoa) ou o corpo (3ª).
func _anim_gun(delta: float) -> void:
	var v := Vector2(player.velocity.x, player.velocity.z).length()
	_passo_t += delta * (4.0 + v * 2.4)
	_passo_a = lerpf(_passo_a, clampf(v / 5.0, 0.0, 1.0), clampf(delta * 8.0, 0.0, 1.0))
	if filma.selfie:
		toon.mira_olhos(toon.olhos_mundo(), (filma.cam.global_position - toon.olhos_mundo()).normalized())
	elif cel != null and cel.foto.selfie:   # selfie: olha para a lente
		toon.mira_olhos(toon.olhos_mundo(), (cel.foto.cam.global_position - toon.olhos_mundo()).normalized())
	else:
		toon.mira_olhos(camera.global_position if not third else toon.olhos_mundo(), -camera.global_basis.z)
	_olho_t -= delta
	if _olho_t <= 0.0 and Net.mode != Net.Mode.SOLO:   # os amigos veem para onde eu olho
		_olho_t = 0.2
		if absf(pitch - _pitch_mandei) > 0.03:
			_pitch_mandei = pitch
			Net.lobby_event_send("olhar", [pitch])
	toon.pose_idle = third
	toon.olhos(not third or _colada)
	if third:
		camera.cull_mask = 0xFFFFF & ~2 if _colada else 0xFFFFF
	toon.olho = camera
	if arma == null:
		return
	arma.olhos = not third
	arma.veloc = Vector2(player.velocity.x, player.velocity.z).length()
	_atirei = maxf(0.0, _atirei - delta)
	if third and (_atirei > 0.0 or mirando > 0.0):   # de fora, só mirando ou atirando: o corpo vira junto. Passeando, a arma segue o corpo
		toon.rotation.y = lerp_angle(toon.rotation.y, yaw, clampf(delta * 16.0, 0.0, 1.0))
		arma.mira = -camera.global_transform.basis.z
		arma._mira_t = 0.2
	if not russa.ocupa(0):
		arma.passo(delta)


## Arma na mão de outro boneco (amigo ou bicho).
func _gun_on_toon(t: Node3D, qual := "pistola") -> Node3D:
	return ArmaMao.nova(t, qual)


## Atira: raio do centro da tela (a escopeta solta sete, espalhados). Bicho: o host decide a queda; amigo: ele mesmo cai.
func _fire() -> void:
	if _gun_cd > 0.0 or stunned or not my_seat.is_empty() or arma == null or not arma.pronta():
		return
	var duas := item == "escopeta"
	if not duas and not estande.pode_atirar():
		return
	_gun_cd = 0.4 if duas else (0.32 if estande.jogando() else 0.9)
	_atirei = 0.8
	if third:   # o corpo já sai virado para o tiro
		toon.rotation.y = yaw
		arma.mira = -camera.global_transform.basis.z
		arma._mira_t = 0.2
		arma.passo(0.0)
	var from: Vector3 = arma.boca()
	var o := camera.global_position
	var cb := camera.global_transform.basis
	if third:   # o tiro começa na altura do boneco: nada entre a câmera e as costas dele atrapalha
		o += -cb.z * maxf(0.0, (cam_pivot.global_position - o).dot(-cb.z))
	var abre := lerpf(1.0, 0.5, mirando)
	var feitos := {}
	var primeiro := true
	for k in (7 if duas else 1):
		var dir := -cb.z
		if k > 0:
			var an := k * TAU / 6.0 + randf() * 0.6
			dir = (dir + (cb.x * cos(an) + cb.y * sin(an)) * randf_range(0.03, 0.085) * abre).normalized()
		var res := _mira_em(o, dir, 160.0)
		var hit: Vector3 = res.position if not res.is_empty() else o + dir * 160.0
		var kind := 0
		var idx := -1
		if not res.is_empty():
			if npcs.has(res.collider):
				kind = 1
				idx = npcs.find(res.collider)
			else:
				for id in remotes:
					if remotes[id].node == res.collider:
						kind = 2
						idx = id
		if primeiro:
			_gun_fx(from, hit, false, item)
		else:
			Pistola.bala(self, from, hit, 0.7)
			if not res.is_empty():
				_smoke(hit, 0.03, Color(0.2, 0.2, 0.2, 0.8), Vector3(0, 0.15, 0))
		if kind == 0 and not estande.tiro(o, dir, hit, primeiro and not duas) and primeiro and not res.is_empty():
			_play_at(Sfx.cartoon(["ricochete", "ricochete2"].pick_random()), hit, 1.0, -4.0)
		if primeiro or (kind != 0 and not feitos.has([kind, idx])):   # cada um cai uma vez só
			_gun_hit(kind, idx, (hit - from).normalized(), hit, duas)
			if Net.is_host() or Net.is_client():
				Net.lobby_event_send("gun", [from.x, from.y, from.z, hit.x, hit.y, hit.z, kind, idx, 0 if primeiro else 1])
		feitos[[kind, idx]] = true
		primeiro = false
	_assusta(from)   # depois do tiro: quem dormia leva o tiro deitado, não já fugindo
	arma.dispara()
	_abre_mira = 1.0
	if duas:   # empurra quem atirou
		player.velocity += cb.z * Vector3(1, 0, 1) * 2.4


## O que o tiro acerta. Encosto e braço de assento são caixas maiores que o desenho: quem está logo atrás deles leva o tiro.
func _mira_em(o: Vector3, dir: Vector3, longe: float) -> Dictionary:
	var esp := get_world_3d().direct_space_state
	var res := esp.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + dir * longe, 1 | 8, [player.get_rid()]))
	if res.is_empty() or not res.collider is StaticBody3D:
		return res
	var atras := esp.intersect_ray(PhysicsRayQueryParameters3D.create(res.position, res.position + dir * 0.75, 8, [player.get_rid()]))
	if atras.is_empty():
		return res
	var no: Object = (res.collider as StaticBody3D).shape_owner_get_owner((res.collider as StaticBody3D).shape_find_owner(res.shape))
	var alto := 9.0
	if no is CollisionShape3D and (no as CollisionShape3D).shape is BoxShape3D:
		alto = ((no as CollisionShape3D).shape as BoxShape3D).size.y
	elif no is CollisionShape3D and (no as CollisionShape3D).shape is CylinderShape3D:
		alto = ((no as CollisionShape3D).shape as CylinderShape3D).height
	return atras if alto < 1.45 else res   # parede não: só móvel


## Efeito do tiro: clarão, BANG!, fumaça na boca do cano e um POF onde acertou.
func _gun_fx(from: Vector3, hit: Vector3, remote: bool, qual := "pistola") -> void:
	Pistola.efeito(self, from, hit, remote, camera, func() -> Variant:
		return null if remote or arma == null else arma.boca(), qual)


func _smoke(at: Vector3, r: float, c: Color, drift: Vector3) -> void:
	Pistola.fumaca(self, at, r, c, drift)


## Acertou: fica preto de pólvora e cai estabanado. Bicho: o host derruba e avisa. Amigo: só ele se derruba.
func _gun_hit(kind: int, idx: int, dir: Vector3, onde := Vector3.INF, forte := false) -> void:
	var push := Vector3(dir.x, dir.y * 0.5 + (0.3 if forte else 0.12), dir.z).normalized() * (25.0 if forte else 9.0)   # a escopeta joga longe
	var target: Node3D = null
	if kind == 1 and idx >= 0 and idx < npcs.size() and instr.enlouquece(idx):   # tiro no pianista: ele pira no piano
		var p: Node3D = npcs[idx]
		p.toon.scorch(11.0)
		p.toon.humor("susto", 11.0)
		Net.after(p, 0.5, func(): p.say(Chars.line(p.look, "tiro"), 2.2))
		return
	if kind == 1 and idx >= 0 and idx < npcs.size() and not npcs[idx].down:
		target = npcs[idx]
	elif kind == 2:
		if Net.mode != Net.Mode.SOLO and idx == multiplayer.get_unique_id():
			target = player
		elif remotes.has(idx):
			target = remotes[idx].node
	if target != null:   # BONK, grito, escorregão e, depois, levanta
		var at := target.global_position + Vector3(0, 1.0, 0)
		_play_at(Sfx.cartoon("bonk"), at, 0.6)
		Net.after(self, 3.3, func():
			if is_instance_valid(target):
				_play_at(Sfx.cartoon("levanta"), target.global_position + Vector3(0, 0.5, 0), 0.9, -20.0))
	if kind == 1 and idx >= 0 and idx < npcs.size():
		var n: Node3D = npcs[idx]
		if n.down:
			return
		n.toon.scorch(3.6)
		Net.after(n, 0.5, func(): n.say(Chars.line(n.look, "tiro"), 1.8))
		if not Net.is_client():
			n.knock(push, onde)
			if Net.is_host():
				Net.lobby_event_send("knock", [idx, push.x, push.y, push.z] + _ponto(onde, n.global_position))
	elif kind == 2:
		if Net.mode != Net.Mode.SOLO and idx == multiplayer.get_unique_id():
			print("LEVEI TIRO DE POLVORA")
			toon.scorch(3.6)
			_knock_me(push, onde)
		elif remotes.has(idx):
			remotes[idx].toon.scorch(3.6)


## Um amigo (ou, no PC de um amigo, um bicho) já está sentado aqui?
func _seat_taken(s: Dictionary) -> bool:
	for r in remotes.values():
		if r.toon.sitting and (r.target as Vector3).distance_to(s.pos) < 0.35:
			return true
	for n in npcs:
		if n.puppet and n.toon.sitting and n.net_pos.distance_to(s.pos) < 0.35:
			return true
	return false


## Assento livre mais perto (até 1,1 m).
func _free_seat() -> Dictionary:
	var best := {}
	var bd := 1.1
	for s in seats:
		if s.who != null or _seat_taken(s):
			continue
		var p: Vector3 = s.pos
		var d := Vector2(player.position.x - p.x, player.position.z - p.z).length()
		if d < bd and (d < 0.55 or de_frente(p, 0.0)):
			bd = d
			best = s
	return best


var _cam_tw: Tween


func _toggle_sit(s := {}) -> void:
	if not my_seat.is_empty():
		_stand_up()
		return
	if s.is_empty():
		s = _free_seat()
	if s.is_empty() or held != null or stunned or toys.holding >= 0:
		return
	if s.has("piano"):
		_equip("")
	s.who = player
	my_seat = s
	player.get_node("Corpo").disabled = true   # sem colisão enquanto sentado (encaixa na cadeira)
	player.velocity = Vector3.ZERO
	var de := toon.global_transform
	var olho := cam_pivot.global_position
	player.global_position = s.pos
	toon.rotation.y = s.yaw
	toon.desliza(de)
	_play_at(Sfx.get_sound("cadeira"), s.pos + Vector3(0, 0.4, 0), 0.6, -10.0)
	if s.has("deita"):
		toon.play_emote("dormir")
		cam_pivot.position = Vector3(0, 0.3, 0) + Basis(Vector3.UP, s.yaw) * Vector3(0, 0, 1.2)
		pitch = 0.6
	else:
		toon.sitting = true
	yaw = s.yaw
	_cam_vem(olho)


func _stand_up() -> void:
	if my_seat.is_empty():
		return
	var de := toon.global_transform
	var olho := cam_pivot.global_position
	player.global_position = my_seat.out
	toon.desliza(de, false)
	my_seat.who = null
	my_seat = {}
	toon.sitting = false
	if toon.emote == "dormir":
		toon.stop_emote()
	cam_pivot.position = Vector3(0, EYE, 0)
	_cam_vem(olho)
	player.get_node("Corpo").disabled = false


## A vista vai do lugar antigo ao novo num movimento só (sentar e levantar).
func _cam_vem(de: Vector3) -> void:
	if _cam_tw != null and _cam_tw.is_valid():
		_cam_tw.kill()
	var fim := cam_pivot.position
	var ini := cam_pivot.get_parent_node_3d().to_local(de)
	if ini.distance_to(fim) > 2.6:
		return
	cam_pivot.position = ini
	_cam_tw = create_tween()
	_cam_tw.tween_property(cam_pivot, "position", fim, 0.34).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Estou olhando para este ponto? (só a direção no chão; "quanto": 1 = bem no meio, 0 = de lado)
func de_frente(p: Vector3, quanto := 0.35) -> bool:
	var d := Vector2(p.x - player.position.x, p.z - player.position.z)
	var f := -Basis(Vector3.UP, yaw).z
	return d.length() < 0.3 or Vector2(f.x, f.z).dot(d.normalized()) > quanto


func _near_table() -> Dictionary:
	for t in tables:
		var p: Vector3 = t.pos * SET
		if Vector2(player.position.x - p.x, player.position.z - p.z).length() < 2.2 and de_frente(p, 0.6):
			return t
	return {}


## Entra na mesa: hospeda a partida (os amigos entram pelo menu, como antes).
func _enter_table() -> void:
	var t := _near_table()
	if t.is_empty():
		return
	if Net.is_client():   # quem abre a mesa é o host; todo mundo do mundo vai junto
		Net.lobby_event_send("table", [t.game])
		status.text = "Chamando todo mundo para a mesa..."
		return
	_start_table(t.game)

# ---------------------------------------------------------------- HUD

const UITema := preload("res://scripts/ui/ui_theme.gd")


func _hud() -> void:
	Bebida.tela(self)
	var layer := CanvasLayer.new()
	camada = layer
	add_child(layer)
	hint = Label.new()
	hint.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # já vem na língua e com a tecla da pessoa
	hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.position.y = -92
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.82))
	hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.45))
	hint.add_theme_constant_override("outline_size", 4)
	layer.add_child(hint)
	nome_baixo = hint.duplicate()
	nome_baixo.position.y = -122
	nome_baixo.add_theme_font_size_override("font_size", 21)
	nome_baixo.add_theme_color_override("font_color", Color(1.0, 0.84, 0.5))
	nome_baixo.add_theme_constant_override("outline_size", 6)
	layer.add_child(nome_baixo)
	status = Label.new()
	status.position = Vector2(16, 40)
	status.add_theme_color_override("font_color", Color(1, 0.5, 0.4))
	layer.add_child(status)
	cruz = Control.new()
	cruz.set_anchors_preset(Control.PRESET_FULL_RECT)
	cruz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cruz.draw.connect(_desenha_mira)
	layer.add_child(cruz)
	mic_icone = UITema.figura("microphone", 22)
	mic_icone.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	mic_icone.position = Vector2(16, -38)
	mic_icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var barra := Line2D.new()   # cortado = não está captando (ou a voz está desligada)
	barra.points = PackedVector2Array([Vector2(1, 1), Vector2(21, 21)])
	barra.width = 3.0
	barra.begin_cap_mode = Line2D.LINE_CAP_ROUND
	barra.end_cap_mode = Line2D.LINE_CAP_ROUND
	mic_icone.add_child(barra)
	mic_icone.visible = false   # agora aparece na linha do chat (ui/chat.gd)
	layer.add_child(mic_icone)
	# suas fichas, no canto (as mesmas em todos os jogos)
	var cart := HBoxContainer.new()
	cart.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	cart.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	cart.position = Vector2(-18, 14)
	cart.modulate.a = 0.85
	layer.add_child(cart)
	cart.add_child(UITema.figura("poker-chip", 24, UITema.GOLD))
	var fic := Label.new()
	fic.add_theme_font_override("font", UITema.title_font())
	fic.add_theme_font_size_override("font_size", 20)
	fic.add_theme_color_override("font_color", UITema.GOLD)
	fic.add_theme_constant_override("outline_size", 6)
	fic.text = Settings.fmt(Settings.fichas)
	Net.hook(self, Settings.fichas_changed, func(): fic.text = Settings.fmt(Settings.fichas))
	cart.add_child(fic)
	parque.monta_tela(layer)
	_build_wheel(layer)
	_build_inventory(layer)
	mapa = preload("res://scripts/mapa_salao.gd").new()
	layer.add_child(mapa)
	mapa.monta(self)
	ordens = preload("res://scripts/ordens.gd").new()
	layer.add_child(ordens)
	ordens.monta(self)
	instr.monta_tela(layer)
	# Esc: pausa com os controles, Opções e Voltar ao menu (nada fica escrito na tela durante o jogo)
	pause_panel = PanelContainer.new()
	pause_panel.set_anchors_preset(Control.PRESET_CENTER)
	pause_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pause_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	pause_panel.visible = false
	layer.add_child(pause_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.custom_minimum_size = Vector2(300, 0)
	pause_panel.add_child(box)
	var title := Label.new()
	title.text = "Pausa"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	for spec in [["Continuar", "check", UITema.GREEN, _close_pause], ["Ir para... (M)", "house", UITema.RED, func():
			pause_panel.visible = false
			mapa.abre()], ["Configurações", "gear", UITema.BTN, func():
			pause_panel.visible = false
			options.visible = true], ["Teclas", "keyboard", UITema.BLUE, func():
			pause_panel.visible = false
			options.aba = 7
			options.visible = true], ["Voltar ao menu", "sign-out", Color(0.27, 0.25, 0.29), func():
			preload("res://scripts/ui/sair.gd").pede(self, _back_to_menu, "Quer voltar ao menu?", "Se o mundo é seu, ele fecha para os amigos também." if Net.is_host() else "")]]:
		var b := UITema.botao(spec[0], spec[1], spec[2], 18)
		b.custom_minimum_size = Vector2(0, 42)
		b.pressed.connect(spec[3])
		box.add_child(b)
	options = OptionsMenu.new()
	options.visible = false
	options.closed.connect(func(): pause_panel.visible = true)
	layer.add_child(options)


## Quem criou o mundo tira ou traz os bichos: o mundo abre de novo e os amigos vêm junto.
func tira_bichos(tira: bool) -> void:
	if Net.is_client() or tira == Net.sem_bichos:
		return
	Net.sem_bichos = tira
	Net.veio_de = ""
	Net.start_group("lobby")


## O meu boneco com o visual de agora. Trocar de roupa no guarda-roupa refaz ele na hora.
func _veste() -> void:
	var antes := toon
	var na_mao := item
	if antes != null:   # o boneco velho não pode sumir segurando coisa: a filmadora, o celular e a arma iam junto e o jogo fechava
		_equip("")
		if held != null:
			held.queue_free()
			held = null
			antes.carry = null
	toon = Toon.new()
	toon.standing = true
	toon.setup(Chars.by_id(Settings.look_key()), 2)
	toon.scale = Vector3.ONE * 1.25
	player.add_child(toon)
	Passos.liga(toon, Casa.piso_em, func(): return not toon.sitting, -4.0)
	if toon.face_quad != null:
		var m := StandardMaterial3D.new()
		m.albedo_texture = ImageTexture.create_from_image(Settings.load_face())
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		toon.face_quad.material_override = m
	_set_layer(toon, 1)          # 1ª pessoa: vê o próprio corpo olhando para baixo...
	_set_layer(toon.head, 2)     # ...menos a cabeça (a câmera fica dentro dela)
	_set_layer(toon.tail, 2)     # ...e o rabo, que balançava na frente dos olhos
	if antes != null:
		toon.rotation = antes.rotation
		player.remove_child(antes)
		antes.queue_free()
		if na_mao != "" and na_mao != "instrumentos":
			_equip(na_mao)


## Mudei a roupa ou o nick: o meu boneco troca já; os amigos recebem quando eu paro de clicar (meio segundo).
var _aviso_n := 0
func _me_mudei(roupa: bool) -> void:
	if roupa and toon.mole == null and Chars.key_of(toon.look_pedido) != Chars.key_of(Chars.by_id(Settings.look_key())):
		_veste()
	if Net.mode == Net.Mode.SOLO:
		_sem_repetir({1: [Settings.player_name, Settings.look_key()]})
		return
	_aviso_n += 1
	var n := _aviso_n
	await get_tree().create_timer(0.5).timeout
	if n != _aviso_n or not is_inside_tree():
		return
	if Net.is_client():
		Net.send_look()
		Net.lobby_event_send("nome", [Settings.player_name])
	elif roster.has(1):
		roster[1] = [Settings.player_name, Settings.look_key()]
		lobby_faces[1] = Settings.load_face().save_png_to_buffer()
		_send_roster()
		Net.broadcast_faces(lobby_faces)


## Guarda-roupa dos quartos: abre a personalização ali mesmo.
func abre_armario() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_equip("")
	var ed: Control = preload("res://scripts/ui/customize.gd").new()
	armario = ed
	ed.closed.connect(func():
		armario = null
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED)
	hint.get_parent().add_child(ed)


func _close_pause() -> void:
	pause_panel.visible = false
	options.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
