## Sons do jogo gerados por código (não precisa de arquivo de áudio).
## Cada som é uma onda curta montada aqui: carta deslizando, ficha batendo, aviso de vez, vitória.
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


## Carta: chiado curto que some rápido (papel deslizando).
static func card() -> AudioStreamWAV:
	var n := int(RATE * 0.09)
	var s := PackedFloat32Array()
	s.resize(n)
	var last := 0.0
	for i in n:
		var t := float(i) / n
		var noise := randf_range(-1.0, 1.0)
		last = lerp(last, noise, 0.35)   # filtro simples: tira o agudo demais
		s[i] = last * 0.6 * pow(1.0 - t, 2.0) * min(1.0, t * 20.0)
	return _wav(s)


## Ficha: dois "tecs" de plástico batendo.
static func chip() -> AudioStreamWAV:
	var n := int(RATE * 0.16)
	var s := PackedFloat32Array()
	s.resize(n)
	for hit: Array in [[0.0, 1.0], [0.055, 0.6]]:
		var start := int(float(hit[0]) * RATE)
		for i in range(start, n):
			var t := float(i - start) / RATE
			var env: float = exp(-t * 90.0) * float(hit[1])
			s[i] += env * (sin(TAU * 3100.0 * t) * 0.5 + sin(TAU * 5200.0 * t) * 0.3 + randf_range(-0.4, 0.4))
	return _wav(s)


## Sua vez: "dim-dom" suave.
static func turn() -> AudioStreamWAV:
	var n := int(RATE * 0.5)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var f: float = 880.0 if t < 0.16 else 660.0
		var tt: float = t if t < 0.16 else t - 0.16
		s[i] = sin(TAU * f * t) * exp(-tt * 9.0) * 0.45
	return _wav(s)


## Vitória: arpejo curto subindo.
static func win() -> AudioStreamWAV:
	var notes := [523.25, 659.25, 783.99, 1046.5]
	var step := 0.09
	var n := int(RATE * (step * notes.size() + 0.4))
	var s := PackedFloat32Array()
	s.resize(n)
	for k in notes.size():
		var start := int(k * step * RATE)
		for i in range(start, n):
			var t := float(i - start) / RATE
			s[i] += (sin(TAU * notes[k] * t) + 0.3 * sin(TAU * notes[k] * 2.0 * t)) * exp(-t * 5.0) * 0.22
	return _wav(s)


## Tique do relógio quando o tempo está acabando.
static func tick() -> AudioStreamWAV:
	var n := int(RATE * 0.05)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		s[i] = sin(TAU * 1800.0 * t) * exp(-t * 120.0) * 0.4
	return _wav(s)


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

## Vidro quebrando: estalo forte + vários tilintares agudos espalhados.
static func glass() -> AudioStreamWAV:
	var n := int(RATE * 0.9)
	var s := PackedFloat32Array()
	s.resize(n)
	var last := 0.0
	for i in n:   # estalo inicial (ruído agudo que some rápido)
		var t := float(i) / RATE
		var noise := randf_range(-1.0, 1.0)
		var hp := noise - last   # só o agudo
		last = noise
		s[i] = hp * 0.55 * exp(-t * 18.0)
	for k in 22:   # cacos tilintando
		var start := int(RATE * randf_range(0.01, 0.6))
		var f := randf_range(2500.0, 7500.0)
		var dur := int(RATE * randf_range(0.04, 0.15))
		var amp := randf_range(0.08, 0.25) * (1.0 - float(start) / n)
		for j in dur:
			if start + j >= n:
				break
			var tt := float(j) / RATE
			s[start + j] += sin(TAU * f * tt) * amp * exp(-tt * 40.0)
	return _wav(s)

## Tiro da pistola de pólvora: estouro grave com chiado que some (BUM cartoon) + "piu" no fim.
static func bang() -> AudioStreamWAV:
	var n := int(RATE * 0.55)
	var s := PackedFloat32Array()
	s.resize(n)
	var low := 0.0
	var ph := 0.0
	for i in n:
		var t := float(i) / n
		var noise := randf_range(-1.0, 1.0)
		low = lerp(low, noise, 0.08 + 0.3 * (1.0 - t))
		ph += (90.0 - 50.0 * t) / RATE
		var boom := sin(ph * TAU) * pow(1.0 - t, 3.0)
		s[i] = (low * 1.6 * pow(1.0 - t, 4.0) + boom * 0.9) * min(1.0, t * 200.0)
	return _wav(s)

static var _cartoon := {}

## Sons de desenho opcionais: arquivos em sons/cartoon/<nome>.mp3 (ou .ogg/.wav) ao lado do jogo.
## Não vão para o GitHub (são de terceiros); sem eles o jogo usa só os sons gerados aqui.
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
	_cartoon[name] = s
	return s