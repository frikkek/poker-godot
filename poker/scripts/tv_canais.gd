## Canais de filme da televisão da sala de música: curtas mudos em domínio público (até 1930), com música nossa por cima.
## O canal roda em ciclo e todos veem o mesmo ponto: só o canal vai pela rede; quem chega depois recebe os segundos do ciclo.
## Filmes em assets/tv, preparados por tools/preparar_tv.py (a lista com ano, autor e origem está em CREDITOS_VISUAL.md).
extends Node

const UITema := preload("res://scripts/ui/ui_theme.gd")
const Musica := preload("res://scripts/musica.gd")
const TELA := Vector2(640, 480)
const CARTAZ := 3.4   # segundos do letreiro com o nome antes de cada filme
## estado "tv" da casa → [nome, ícone, música, filmes [arquivo, título, ano]]
const CANAIS := {
	5: ["Desenhos", "paint-brush", "res://assets/musicas/sala/Catchy Swing.ogg", [["fantas", "Fantasmagoria", "1908"], ["gato", "As Loucuras do Gato", "1919"], ["dino", "Gertie Passeia", "1921"]]],
	6: ["Cinema mudo", "film-reel-fill", "res://assets/musicas/sala/Puppydog Swing.ogg", [["cabeca", "O Homem da Cabeça de Borracha", "1901"], ["boxe", "Os Gatos Boxeadores", "1894"], ["porco", "O Porco Dançarino", "1907"],
		["regador", "O Regador Regado", "1895"]]],
	7: ["Comerciais antigos", "megaphone", "res://assets/musicas/sala/Taken Lightly.ogg", [["admiral", "Propaganda de 1897", "1897"], ["milagre", "O Milagre", "1922"], ["subida", "A Subida", "1926"]]],
}

var casa: Node3D
var lobby: Node3D
var vp: SubViewport
var video: VideoStreamPlayer
var letreiro: Control
var som: AudioStreamPlayer3D
var canal := 0
var _zero := 0            # quando o ciclo começou (ms)
var _qual := -1
var _fonte: Font
var _dura := {}           # arquivo → segundos


func setup(l: Node3D, c: Node3D, em: Vector3) -> void:
	lobby = l
	casa = c
	_fonte = UITema.title_font()
	vp = SubViewport.new()
	vp.size = Vector2i(TELA)
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	video = VideoStreamPlayer.new()
	video.expand = true
	video.size = TELA
	video.volume_db = -80.0
	vp.add_child(video)
	letreiro = Control.new()
	letreiro.size = TELA
	letreiro.draw.connect(_desenha)
	vp.add_child(letreiro)
	som = AudioStreamPlayer3D.new()
	som.bus = "SFX"
	som.unit_size = 3.0
	som.volume_db = -7.0
	som.max_distance = 22.0
	som.add_to_group("abafa")
	casa.salas["musica"].add_child(som)
	som.global_position = em


static func existe(c: int) -> bool:
	return CANAIS.has(c) and ResourceLoader.exists("res://assets/tv/%s.ogv" % CANAIS[c][3][0][0])


## Próximo do controle: desligada → filmes → chiado → desligada.
static func seguinte(c: int) -> int:
	return {0: 5, 5: 6, 6: 7, 7: 1}.get(c, 0)


func liga(c: int, seg := 0.0) -> void:
	canal = c if CANAIS.has(c) else 0
	_zero = Time.get_ticks_msec() - int(seg * 1000.0)
	_qual = -1
	video.stop()
	som.stop()
	Musica.pega().tv = canal > 0
	if canal == 0:
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	som.stream = load(CANAIS[canal][2])


func segundos() -> float:
	return (Time.get_ticks_msec() - _zero) / 1000.0


## Quem chegou no meio (ou se perdeu): vai para o mesmo ponto dos outros.
func acerta(seg: float) -> void:
	if canal > 0 and absf(fposmod(seg, ciclo()) - fposmod(segundos(), ciclo())) > 1.5:
		_zero = Time.get_ticks_msec() - int(seg * 1000.0)
		_qual = -1
		som.stop()


func dura(f: String) -> float:
	if not _dura.has(f):
		var d := FileAccess.get_file_as_string("res://assets/tv/duracao.json")
		_dura = JSON.parse_string(d)
	return float(_dura.get(f, 30.0))


func ciclo() -> float:
	var s := 0.0
	for f in CANAIS[canal][3]:
		s += CARTAZ + dura(f[0])
	return maxf(1.0, s)


## [qual filme, segundos dentro dele (negativo = letreiro)]
func agora() -> Array:
	var t := fposmod(segundos(), ciclo())
	var l: Array = CANAIS[canal][3]
	for i in l.size():
		var d := CARTAZ + dura(l[i][0])
		if t < d:
			return [i, t - CARTAZ]
		t -= d
	return [0, -CARTAZ]


func _process(_delta: float) -> void:
	if canal == 0:
		return
	var perto: bool = lobby.camera.global_position.distance_to(som.global_position) < 20.0 and not casa.tv_clipes.ocupada()
	if not perto:   # ninguém vendo daqui: não gasta com o vídeo
		if vp.render_target_update_mode != SubViewport.UPDATE_DISABLED:
			vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
			video.stop()
			som.stop()
			_qual = -1
		return
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if not som.playing and som.stream != null:
		som.play(fposmod(segundos(), maxf(1.0, som.stream.get_length())))
	var a := agora()
	if a[0] != _qual:
		_qual = a[0]
		video.stop()
		video.stream = load("res://assets/tv/%s.ogv" % CANAIS[canal][3][_qual][0])
	letreiro.visible = a[1] < 0.0
	video.visible = a[1] >= 0.0
	if a[1] < 0.0:
		letreiro.queue_redraw()
	elif not video.is_playing() and a[1] < dura(CANAIS[canal][3][_qual][0]) - 0.6:
		video.play()
		if a[1] > 1.0:
			video.stream_position = a[1]


func _desenha() -> void:   # letreiro de cinema mudo
	letreiro.draw_rect(Rect2(Vector2.ZERO, TELA), Color(0.05, 0.045, 0.04))
	if canal == 0 or _qual < 0:
		return
	var osso := Color(0.93, 0.89, 0.78)
	for q in [[22.0, 4.0], [32.0, 1.5]]:
		letreiro.draw_rect(Rect2(Vector2(q[0], q[0]), TELA - Vector2(q[0], q[0]) * 2.0), osso, false, q[1])
	for x in [40.0, TELA.x - 40.0]:
		for y in [40.0, TELA.y - 40.0]:
			letreiro.draw_circle(Vector2(x, y), 9.0, osso)
			letreiro.draw_circle(Vector2(x, y), 5.0, Color(0.05, 0.045, 0.04))
	var f: Array = CANAIS[canal][3][_qual]
	var t := tr(f[1])
	letreiro.draw_multiline_string(_fonte, Vector2(70, 210), t, HORIZONTAL_ALIGNMENT_CENTER, TELA.x - 140, 46, 3, osso)
	letreiro.draw_line(Vector2(260, 318), Vector2(380, 318), osso, 2.0)
	if f[1] != "Propaganda de 1897":
		letreiro.draw_string(_fonte, Vector2(70, 372), f[2], HORIZONTAL_ALIGNMENT_CENTER, TELA.x - 140, 34, osso)


func _exit_tree() -> void:
	Musica.pega().tv = false
