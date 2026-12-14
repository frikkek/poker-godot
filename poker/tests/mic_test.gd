extends SceneTree
# Teste do microfone: liga o mic, captura 4 segundos e mostra o volume (fale algo!).
func _init() -> void:
	print("entrada: ", AudioServer.input_device, "  lista: ", AudioServer.get_input_device_list())
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, "MicT")
	AudioServer.set_bus_volume_db(idx, -80.0)
	var cap := AudioEffectCapture.new()
	AudioServer.add_bus_effect(idx, cap)
	var p := AudioStreamPlayer.new()
	p.stream = AudioStreamMicrophone.new()
	p.bus = "MicT"
	root.add_child.call_deferred(p)
	await process_frame
	p.play()
	var total := 0
	var peak := 0.0
	for i in 40:
		await create_timer(0.1).timeout
		var n := cap.get_frames_available()
		total += n
		if n > 0:
			for v in cap.get_buffer(n):
				peak = maxf(peak, absf(v.x))
	print("quadros captados: ", total, "  pico: ", peak, "  mix_rate: ", AudioServer.get_mix_rate())
	quit()