## Voz dos bichos: pedaços aleatórios do áudio "fala" (pasta sons/ ao lado do jogo),
## com o tom (pitch) de cada personagem. Sem o arquivo, cai nos bipes gerados por código.
## O áudio NÃO vai junto no GitHub (é de terceiros): cada um coloca o seu em sons/fala.mp3.
extends RefCounted

const Sfx := preload("res://scripts/sfx.gd")

static var _stream: AudioStream = null
static var _tried := false


static func sound_dirs() -> Array[String]:
	var out: Array[String] = []
	out.append(OS.get_executable_path().get_base_dir().path_join("sons"))
	out.append(ProjectSettings.globalize_path("res://").path_join("../sons").simplify_path())
	out.append(ProjectSettings.globalize_path("user://sons"))
	return out


static func stream() -> AudioStream:
	if _tried:
		return _stream
	_tried = true
	for d in sound_dirs():
		for n in ["fala.mp3", "fala.ogg", "fala.wav"]:
			var p := d.path_join(n)
			if not FileAccess.file_exists(p):
				continue
			if n.ends_with(".mp3"):
				_stream = AudioStreamMP3.load_from_file(p)
			elif n.ends_with(".ogg"):
				_stream = AudioStreamOggVorbis.load_from_file(p)
			else:
				_stream = AudioStreamWAV.load_from_file(p)
			if _stream != null:
				return _stream
	return null


## Fala por "secs" segundos com o tom do personagem. host = nó onde o som toca.
static func speak(host: Node, pitch: float, secs: float) -> void:
	var s := stream()
	var p := AudioStreamPlayer.new()
	p.bus = "SFX"
	p.volume_db = -9.0
	host.add_child(p)
	if s == null:   # sem arquivo: bipes
		var n := clampi(int(secs / 0.11), 2, 10)
		for k in n:
			host.get_tree().create_timer(k * 0.11).timeout.connect(func():
				if is_instance_valid(p):
					p.stream = Sfx.blip(pitch)
					p.play())
		host.get_tree().create_timer(n * 0.11 + 0.3).timeout.connect(p.queue_free)
		return
	p.stream = s
	p.pitch_scale = clampf(pitch, 0.5, 2.0)
	var total: float = s.get_length()
	var dur := clampf(secs, 0.4, 2.2)
	var start := randf_range(0.0, maxf(0.0, total - dur * p.pitch_scale - 0.05))
	p.play(start)
	var tw := p.create_tween()   # some suave no fim (sem estalo)
	tw.tween_interval(dur * 0.8)
	tw.tween_property(p, "volume_db", -40.0, dur * 0.2)
	tw.tween_callback(p.queue_free)
