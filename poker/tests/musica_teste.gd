## Trocar de música em qualquer tela: J, Shift+J e K, com teclado de verdade. Uso: --headless --path poker res://tests/musica_teste.tscn --teste [-- cenas,]
extends Node
const Musica := preload("res://scripts/musica.gd")
var falhas := 0


func _tecla(k: Key, sh := false) -> void:
	for ap in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = ap
		e.shift_pressed = sh
		Input.parse_input_event(e)
		await get_tree().process_frame
	await get_tree().create_timer(0.8).timeout


func _ok(c: bool, t: String) -> void:
	print("ok   " if c else "FALHA ", t)
	falhas += int(not c)


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	await get_tree().process_frame
	get_tree().current_scene = null   # sobrevive às trocas de cena
	for c in (a[0] if not a.is_empty() else "lobby,main,blackjack,roulette,domino,cartada,sinuca,donos,pavio,arena").split(",", false):
		get_tree().change_scene_to_file("res://scenes/%s.tscn" % c)
		await get_tree().create_timer(2.5).timeout
		var m := Musica.pega()
		var t0: String = m.titulo
		await _tecla(KEY_J)
		var t1: String = m.titulo
		_ok(t1 != t0 and t1 != "", "%s: J troca (%s → %s)" % [c, t0, t1])
		await _tecla(KEY_J)
		var t2: String = m.titulo
		await _tecla(KEY_J, true)
		_ok(m.titulo == t1 and t2 != t1, "%s: Shift+J volta" % c)
		await _tecla(KEY_K)
		_ok(m.stream_paused, "%s: K pausa" % c)
		await _tecla(KEY_K)
		_ok(not m.stream_paused, "%s: K continua" % c)
	print("MUSICA: %d falhas" % falhas)
	get_tree().quit(mini(falhas, 1))
