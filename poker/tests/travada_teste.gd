## Mede travadas: entra em cada tela, joga sozinho um tempo e lista os quadros que demoraram demais.
## Uso (com janela): Godot --path poker res://tests/travada_teste.tscn -- roulette,blackjack [segundos]
extends Node
var ini := 0
var antes := 0
var tela := ""
var picos := []
var marca := ""
var comp := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _compila() -> int:
	return int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION))


func _process(_d: float) -> void:
	var t := Time.get_ticks_usec()
	var ms := (t - antes) / 1000.0
	antes = t
	var c := _compila()
	if ini > 0 and ms > 28.0:
		var g := get_tree().current_scene
		var fase := ""
		if g != null:
			for k in ["phase", "state"]:
				if k in g and typeof(g.get(k)) in [TYPE_STRING, TYPE_INT, TYPE_DICTIONARY]:
					var v = g.get(k)
					fase = str(v.get("phase", "")) if v is Dictionary else str(v)
		picos.append("%5.1fs %5.0f ms fase=%s sombreadores+%d" % [(t - ini) / 1e6, ms, fase, c - comp])
	comp = c


func _run() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	Net.leave()
	var a := OS.get_cmdline_user_args()
	var seg := float(a[1]) if a.size() > 1 else 25.0
	for c in a[0].split(","):
		picos.clear()
		ini = Time.get_ticks_usec()
		antes = ini
		if get_tree().current_scene != null and Net.has_method("vai"):
			Net.call("vai", "res://scenes/%s.tscn" % c)
		else:
			get_tree().change_scene_to_file("res://scenes/%s.tscn" % c)
		await get_tree().scene_changed
		print("== %s: entrou em %d ms" % [c, (Time.get_ticks_usec() - ini) / 1000])
		await get_tree().create_timer(seg).timeout
		print("   %d quadros lentos" % picos.size())
		for p in picos.slice(0, 40):
			print("   ", p)
	get_tree().quit()
