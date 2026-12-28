## Tudo que aparece na tela da arena (mata-mata e, depois, as ondas). Só mostra e avisa: não decide nada nem mexe no mouse.
## Gente (quem, vitima, linhas) = {id, nome, visual, time, bicho, eu}. Também aceita o id ou o nome de alguém da última sala de espera.
extends Control

signal escolheu_time(t: int)      # -1 sem time, 0 a 3
signal escolheu_arma(nome: String)
signal regra(nome: String, valor: Variant)
signal comeca
signal equilibra
signal sair
signal bicho(quantos: int)

const P := preload("res://scripts/arena/arena_tela_pecas.gd")
const UITheme := preload("res://scripts/ui/ui_theme.gd")
const Espera := preload("res://scripts/arena/arena_tela_espera.gd")
const Hud := preload("res://scripts/arena/arena_tela_hud.gd")
const Fim := preload("res://scripts/arena/arena_tela_fim.gd")

var dono: Variant
var principal := "costureira"     # arma marcada na tela de queda
var _espera: Espera
var _hud: Hud
var _fim: Fim
var _queda: Control
var _queda_armas: Control
var _conta: Label
var _volta := 0.0                 # segundos para voltar
var _morri_em := 0
var _tab: PanelContainer
var _tab_hash := 0
var _aviso: Label
var _aviso_tw: Tween
var _todos: Array = []
var _tempo := 0.0


func monta(quem: Variant) -> void:
	dono = quem
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = UITheme.build()
	_hud = Hud.new()
	add_child(_hud)
	_queda = Control.new()
	_queda.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_queda)
	_queda.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_tab = PanelContainer.new()
	_tab.mouse_filter = MOUSE_FILTER_IGNORE
	_tab.add_theme_stylebox_override("panel", P.caixa(Color(0.05, 0.045, 0.06, 0.88), 12, 14, 10))
	add_child(_tab)
	P.prende(_tab, 0.5, 0.5, 0, 0)
	_espera = Espera.new(self)
	add_child(_espera)
	_fim = Fim.new(self)
	add_child(_fim)
	_aviso = P.texto("", 19)
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.modulate.a = 0.0
	add_child(_aviso)
	P.prende(_aviso, 0.5, 0.0, 0, 112)
	for c: Control in [_hud, _queda, _tab, _espera, _fim]:
		c.visible = false
	for a: String in P.Armas.ARMAS.keys() + ["abacaxi"]:   # carrega já, para não engasgar no meio do tiroteio
		P.tex_arma(a)
	set_process(false)


func _so(qual: Control) -> void:
	for c: Control in [_hud, _espera, _fim]:
		c.visible = c == qual
	_queda.visible = false
	_tab.visible = false
	set_process(false)


# ---------------------------------------------------------------- sala de espera

func espera(d: Dictionary) -> void:
	_todos = d.get("jogadores", [])
	for j: Dictionary in _todos:
		if j.get("eu", false) and str(j.get("arma", "")) != "":
			principal = j.arma
	_espera.poe(d)
	if not _espera.visible:
		_so(_espera)


func _arma(a: String) -> void:
	principal = a
	escolheu_arma.emit(a)
	if _queda.visible:
		_poe_armas()


# ---------------------------------------------------------------- jogo

## Partida nova. `jogo` já percebe sozinho quando o relógio volta para cima; chamar isto é mais seguro.
func comecou() -> void:
	_hud.zera()
	_so(_hud)


func jogo(d: Dictionary) -> void:
	var t: float = d.get("tempo", 0.0)
	if not _hud.visible:
		if _fim.visible and t < _tempo + 5.0:
			return   # a partida acabou e o dono da cena ainda está mandando quadros
		comecou()
	_tempo = t
	if _queda.visible and d.get("vida", 0.0) > 0.0 and Time.get_ticks_msec() - _morri_em > 300:
		_queda.visible = false
		set_process(false)
	_hud.poe(d)


func acertei(cabeca: bool, matou: bool) -> void:
	_hud.mira.acertei(cabeca, matou)


## angulo_rad: 0 = na minha frente, positivo = à minha direita, PI = atrás.
func levei(angulo_rad: float, dano: float) -> void:
	_hud.levei(angulo_rad, dano)


func _gente(q: Variant) -> Dictionary:
	if q is Dictionary:
		return q
	for j: Dictionary in _todos:
		if str(j.get("id", "")) == str(q) or str(j.get("nome", "")) == str(q):
			return j
	return {} if q == null or str(q) == "" else {"nome": str(q)}


func morte(quem: Variant, arma: String, vitima: Variant, cabeca: bool, meu: bool) -> void:
	_hud.queda(_gente(quem), arma, _gente(vitima), cabeca, meu)


## pontos: [{p: Vector3 ou Vector2 (x, z), cor, eu, giro (rotation.y, só o meu)}]. tam = ArenaMapa.TAM.
func radar(planta: Texture2D, tam: Rect2, pontos: Array, quem: Node3D = null) -> void:
	_hud.radar.visible = true
	_hud.radar.poe(planta, tam, pontos, quem)


# ---------------------------------------------------------------- queda

func morri(quem: Variant, arma: String, volta_em: float) -> void:
	_volta = volta_em
	if _queda.visible:
		return
	_morri_em = Time.get_ticks_msec()
	P.limpa(_queda)
	var v := P.coluna(12)
	_queda.add_child(v)
	P.prende(v, 0.5, 1.0, 0, -44)
	var q := _gente(quem)
	var h := P.linha(10)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	if not q.is_empty():
		var c := P.cor(int(q.get("time", -1)))
		h.add_child(P.cabeca(str(q.get("visual", "")), 48, c))
		var n := P.nome(q, 20, c.lightened(0.35))
		n.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		h.add_child(n)
	h.add_child(P.arma(arma, Vector2(34 if arma == "abacaxi" else 76, 30)))
	_conta = P.texto("", 34, UITheme.GOLD, true)
	_conta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_conta)
	_queda_armas = CenterContainer.new()
	_queda_armas.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_child(_queda_armas)
	_poe_armas()
	_queda.visible = true
	_process(0.0)
	set_process(true)


func _poe_armas() -> void:
	P.limpa(_queda_armas)
	_queda_armas.add_child(P.armas(principal, _arma, true))


func _process(dt: float) -> void:
	_volta = maxf(0.0, _volta - dt)
	var s := str(ceili(_volta))
	if _conta != null and _conta.text != s:
		_conta.text = s


func _input(e: InputEvent) -> void:
	if _queda == null or not _queda.visible or not is_visible_in_tree():
		return
	if e is InputEventKey and e.pressed and not e.echo:
		var i: int = e.physical_keycode - KEY_1
		if i >= 0 and i < P.Armas.PRINCIPAIS.size():
			get_viewport().set_input_as_handled()
			_arma(P.Armas.PRINCIPAIS[i])


# ---------------------------------------------------------------- placar, fim e aviso

## linhas: [{id, nome, visual, time, bicho, eu, abates, quedas, ajudas, ping}]
func placar(sim: bool, linhas: Array = []) -> void:
	if sim:
		var h := linhas.hash()
		if h != _tab_hash:
			_tab_hash = h
			P.limpa(_tab)
			var t := P.tabela(linhas)
			t.custom_minimum_size.x = 520
			_tab.add_child(t)
			_tab.reset_size()
			P.prende(_tab, 0.5, 0.5, 0, 0)
	if _tab.visible != sim:
		_tab.visible = sim


## d: {placar: [{nome, pontos, cor, eu, time (se for time) ou id}], linhas (como no placar), anfitriao}. "Jogar de novo" = sinal comeca.
func fim(d: Dictionary) -> void:
	_fim.poe(d)
	_so(_fim)


func aviso(texto: String) -> void:
	_aviso.text = texto
	_aviso.modulate.a = 1.0
	if _aviso_tw != null:
		_aviso_tw.kill()
	_aviso_tw = create_tween()
	_aviso_tw.tween_interval(2.0)
	_aviso_tw.tween_property(_aviso, "modulate:a", 0.0, 0.4)
