## Tecla do microfone: aberto/mutado e apertar para falar. res://tests/mic_teste.tscn -- --teste
extends Node

func _aperta(k: int, on: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k as Key
	e.physical_keycode = k as Key
	e.pressed = on
	Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().process_frame

func _fala() -> int:   # manda meio segundo de som alto e conta os pedaços que saíram
	var antes: int = Settings.voice_sent
	for k in 25:
		var b := PackedVector2Array()
		for i in 960:
			b.append(Vector2.ONE * sin(i * 0.06) * 0.4)
		Settings._voz_agora = true
		Settings._collect_voice(b, 0.02)
	return Settings.voice_sent - antes

func _ready() -> void:
	await get_tree().process_frame
	var ruim := 0
	Settings._set_mic_on(false)
	Settings.voice_chat = true
	var r := {}
	Settings.modo_mic = 0
	r["aberto manda"] = _fala() > 0
	await _aperta(KEY_Z, true)
	await _aperta(KEY_Z, false)
	r["Z muta"] = _fala() == 0 and not Settings.talking
	await _aperta(KEY_Z, true)
	await _aperta(KEY_Z, false)
	r["Z abre de novo"] = _fala() > 0
	Settings.modo_mic = 1
	r["apertar para falar: solto não manda"] = _fala() == 0
	await _aperta(KEY_Z, true)
	Settings._segura_mic = true   # sem janela não há foco
	r["segurando manda"] = _fala() > 0
	await _aperta(KEY_Z, false)
	r["soltou, parou"] = _fala() == 0
	for k in r:
		print("  ", "ok " if r[k] else "ERRO ", k)
		ruim += int(not r[k])
	var a := preload("res://scripts/ui/mic_aviso.gd").new()
	add_child(a)
	await get_tree().process_frame
	print("  aviso: ", a.texto.text)
	print("MICROFONE: ", "OK" if ruim == 0 else "FALHOU %d" % ruim)
	get_tree().quit(ruim)
