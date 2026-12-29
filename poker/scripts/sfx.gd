## Sons do jogo: gravações de verdade e livres (CC0) em assets/sons (tools/gerar_sons.py, CREDITOS_SONS.md).
## Cada som tem várias versões (carta_0, carta_1...): o jogo sorteia uma e muda um pouquinho o tom, para não repetir igual.
extends RefCounted

const RATE := 22050


static func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clamp(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w


## "Blá" de desenho animado: sílaba curta de onda quadrada com vibrato (fala dos bichos).
static func blip(pitch: float) -> AudioStreamWAV:
	var n := int(RATE * 0.07)
	var s := PackedFloat32Array()
	s.resize(n)
	var f0 := 220.0 * pitch * randf_range(0.85, 1.2)
	var ph := 0.0
	for i in n:
		var t := float(i) / n
		var f := f0 * (1.0 + 0.25 * sin(t * PI)) * (1.0 + 0.03 * sin(TAU * 30.0 * t))
		ph += TAU * f / RATE
		var sq := 1.0 if sin(ph) > 0.0 else -1.0
		var env := minf(1.0, t * 12.0) * pow(1.0 - t, 1.5)
		s[i] = (sq * 0.25 + sin(ph * 2.0) * 0.15) * env
	return _wav(s)

static var _cartoon := {}

## Sons de desenho do salão (tombo, bonk, ricochete...). Vêm dentro do jogo, então todo mundo ouve.
## Quem quiser troca os seus: arquivos em sons/cartoon/<nome>.mp3 (ou .ogg/.wav) ao lado do jogo; só valem no PC da pessoa.
static func cartoon(name: String) -> AudioStream:
	if _cartoon.has(name):
		return _cartoon[name]
	var s: AudioStream = null
	var dirs := [OS.get_executable_path().get_base_dir().path_join("sons"),
		ProjectSettings.globalize_path("res://").path_join("../sons").simplify_path(),
		ProjectSettings.globalize_path("user://sons")]
	for d in dirs:
		for ext in ["mp3", "ogg", "wav"]:
			var p: String = d.path_join("cartoon/%s.%s" % [name, ext])
			if s == null and FileAccess.file_exists(p):
				match ext:
					"mp3": s = AudioStreamMP3.load_from_file(p)
					"ogg": s = AudioStreamOggVorbis.load_from_file(p)
					"wav": s = AudioStreamWAV.load_from_file(p)
	if s == null and name != "tiro":
		s = get_sound(name.trim_suffix("2"))
	_cartoon[name] = s
	return s


static var _recorded := {}


## No começo do jogo, em segundo plano: deixa todos os sons lidos, para o primeiro toque não engasgar.
static func aquece() -> void:
	_lendo = WorkerThreadPool.add_task(func():
		for f in ResourceLoader.list_directory("res://assets/sons"):
			if _chega:
				return
			if f.ends_with(".ogg"):
				_guardados.append(load("res://assets/sons/" + f)))


static var _guardados: Array = []
static var _lendo := -1
static var _chega := false


## O jogo está fechando: para de ler e espera a tarefa largar o arquivo (fechar com ela no meio derrubava o programa).
static func encerra() -> void:
	_chega = true
	if _lendo >= 0:
		WorkerThreadPool.wait_for_task_completion(_lendo)
		_lendo = -1


## Som gravado pelo nome, sorteando entre as versões. "vary" = quanto o tom pode mudar.
static func get_sound(name: String, vary := 1.06) -> AudioStream:
	if _recorded.has(name):
		return _recorded[name]
	var r := AudioStreamRandomizer.new()
	r.random_pitch = vary
	r.random_volume_offset_db = 1.0
	var k := 0
	while ResourceLoader.exists("res://assets/sons/%s_%d.ogg" % [name, k]):
		r.add_stream(-1, load("res://assets/sons/%s_%d.ogg" % [name, k]))
		k += 1
	_recorded[name] = r
	return r


## Som contínuo (bolinha rolando, ambiente do cassino).
static func get_loop(name: String) -> AudioStream:
	var s := load("res://assets/sons/%s_0.ogg" % name) as AudioStreamOggVorbis
	s.loop = true
	return s


static func card() -> AudioStream: return get_sound("carta")             # carta deslizando no pano
static func card_down() -> AudioStream: return get_sound("carta_mesa")   # carta batendo na mesa
static func card_away() -> AudioStream: return get_sound("carta_fora")   # largar as cartas (fold)
static func shuffle() -> AudioStream: return get_sound("embaralha")
static func chip() -> AudioStream: return get_sound("ficha")             # uma ficha
static func chips() -> AudioStream: return get_sound("fichas")           # pilha de fichas
static func chips_rake() -> AudioStream: return get_sound("fichas_puxa") # puxar o prêmio
static func turn() -> AudioStream: return get_sound("vez", 1.0)          # campainha: sua vez
static func win() -> AudioStream: return get_sound("palmas", 1.0)
static func tick() -> AudioStream: return get_sound("tique", 1.0)
static func glass() -> AudioStream: return get_sound("vidro", 1.12)
static func bang() -> AudioStream: return get_sound("tiro", 1.05)
static func domino() -> AudioStream: return get_sound("pedra")
static func domino_shuffle() -> AudioStream: return get_sound("embaralha_pedras")
