## Vozes dos bichos. Quatro jeitos (Opções → "Voz dos bichos"):
##  0 Resmungo: pedaços de som / bipes (o antigo);
##  1 Voz do personagem: frases gravadas, cada bicho com a voz dele (nunca a voz do Windows);
##  2 Bichês: nossa "língua de bicho" — cada letra vira uma sílaba curtinha sintetizada aqui
##    (vogais com formantes, consoantes com chiado/estalo), rápida e aguda ou grave conforme o bicho;
##  3 Voz do personagem exagerada: a mesma gravação, bem mais aguda ou bem mais grave.
## Tudo gerado por código; nada de som de outro jogo.
extends RefCounted

const BotVoice := preload("res://scripts/bot_voice.gd")

const RATE := 22050
## Formantes (F1, F2) das vogais, em Hz.
const VOWELS := {
	"a": Vector2(800, 1250), "e": Vector2(480, 1950), "i": Vector2(300, 2350),
	"o": Vector2(500, 900), "u": Vector2(330, 760), "y": Vector2(300, 2350),
}
const NOISY := "sfxzjhç"      # consoantes de chiado
const PLOSIVE := "ptkbdgcq"    # consoantes de estalo

static var ditas: Array = []   # últimas falas [hora, texto]: o ouvido ignora se o microfone pegar a caixa de som
static var _cache := {}


# ---------------------------------------------------------------- falas gravadas
## Falas gravadas com o Piper e o Kokoro (vozes livres) por ferramentas/gravar_falas.py:
## res://assets/vozes/<bicho>/<md5 da frase>.ogg. Aqui só o tom de cada bicho (o ritmo já vem gravado).
const VOICE_PITCH := {
	"buldogue": 1.2, "tartaruga": 1.1, "guaxinim": 1.45, "coruja": 1.3, "gata": 1.25,
	"ziriguidum": 0.85, "jonento": 0.85, "jubisco": 1.3, "cavalo": 1.12, "loba": 1.15, "coaxo": 1.6, "porco": 1.0, "galinha": 1.45,
	"jacare": 0.82, "capivara": 0.92, "caramelo": 1.35, "burro": 1.05, "preguica": 0.95, "tucano": 1.12, "ovelha": 1.3, "chihuahua": 1.6, "macaco": 1.4, "bruna": 1.3, "coelho": 1.42, "esquilo": 1.55, "leopardo": 1.22, "rato": 1.48, "pantera": 0.94, "pato": 1.12, "maca": 0.92,
}


## Volume de cada fala gravada (feito por ferramentas/gravar_falas.py), para a boca abrir mais quando a voz é mais alta.
static var _bocas := {}


static func volume_da_fala(id: String, text: String) -> PackedByteArray:
	if not _bocas.has(id):
		var f := FileAccess.get_file_as_string("res://assets/vozes/%s/bocas.json" % id)
		_bocas[id] = JSON.parse_string(f) if f != "" else {}
	return str(_bocas[id].get(text.md5_text().substr(0, 12), "")).hex_decode()


static func recorded(who: String, text: String) -> AudioStream:
	var id := who.split("#")[0]
	if not VOICE_PITCH.has(id):
		return null
	var path := "res://assets/vozes/%s/%s.ogg" % [id, text.md5_text().substr(0, 12)]
	return load(path) if ResourceLoader.exists(path) else null


static func _play(host: Node, stream: AudioStream, at: Node3D, pitch_scale: float) -> void:
	var drunk := 0.0
	if at != null and at.get("toon") != null:
		drunk = float(at.toon.bebado)
	pitch_scale *= 1.0 - 0.14 * drunk
	if at != null:
		var p3 := AudioStreamPlayer3D.new()
		p3.unit_size = 3.2
		p3.max_distance = 22.0
		p3.add_to_group("abafa")
		p3.stream = stream
		p3.pitch_scale = pitch_scale
		p3.bus = "BebadoSFX" if drunk > 0.35 else "Bichos"
		at.add_child(p3)
		p3.position = Vector3(0, 1.4, 0)
		p3.finished.connect(p3.queue_free)
		p3.play()
	else:
		var p := AudioStreamPlayer.new()
		p.stream = stream
		p.pitch_scale = pitch_scale
		p.bus = str(host.get_meta("canal", "Bichos"))   # (no telefone, a voz sai fininha)
		host.add_child(p)
		p.finished.connect(p.queue_free)
		p.play()


# ---------------------------------------------------------------- falar

## Fala a frase com o modo escolhido. pitch = tom do bicho (1 = normal). who = id do bicho.
## at = Node3D para o som sair do bicho no mundo (salão); sem ele, toca normal (mesa).
static func speak(host: Node, text: String, pitch: float, secs: float, who := "", at: Node3D = null) -> void:
	var de: Node = at.get("toon") if at != null and at.get("toon") != null else at
	if de != null and de.has_method("cara_da_fala"):
		de.cara_da_fala(text, secs)
	var mode: int = Settings.bot_voice
	var clean := text.strip_edges()
	for ch in ["*", "_", "~", "\""]:
		clean = clean.replace(ch, "")
	ditas.append([Time.get_ticks_msec() / 1000.0, clean])
	if ditas.size() > 8:
		ditas.pop_front()
	var quem: Object = at if at != null and at.has_method("gesticula") else (at.get("toon") if at != null else null)
	if quem != null and quem.has_method("gesticula"):
		quem.gesticula(clean, clean.length() * 0.06)
	if clean == "" or mode == 0:
		BotVoice.speak(host, pitch, secs)
		return
	if mode == 1 or mode == 3:   # fala gravada (Piper) do bicho, se existir
		var rec := recorded(who, clean)
		if rec != null:
			var id := who.split("#")[0]
			var ps: float = VOICE_PITCH.get(id, 1.0)
			if mode == 3:
				ps = clampf(pow(ps, 3.0) * (1.25 if ps >= 1.0 else 0.85), 0.45, 2.2)
			_play(host, rec, at, ps)
			var t: Object = at if at != null and at.has_method("boca_da_fala") else (at.get("toon") if at != null else null)
			if t != null:
				t.boca_da_fala(volume_da_fala(id, clean), ps)
			return
	if mode != 2 and not sem_gravacao.has(clean):   # (os testes conferem que esta lista fica vazia)
		sem_gravacao.append(clean)
		if who != "" and OS.has_feature("template"):   # no jogo dele: fica anotado quem resmungou e qual era a frase, para gravar
			var arq := "user://falas_sem_voz.txt"
			var f := FileAccess.open(arq, FileAccess.READ_WRITE if FileAccess.file_exists(arq) else FileAccess.WRITE)
			if f != null and f.get_length() < 100000:
				f.seek_end()
				f.store_line("%s | %s" % [who.split("#")[0], clean])
	babble(host, clean, pitch, who, at)


static var sem_gravacao: Array = []


## Bichês: toca a frase sintetizada.
static func babble(host: Node, text: String, pitch: float, who := "", at: Node3D = null) -> void:
	var caixa := [null]   # montar a frase leva uns 20 ms: faz numa tarefa, para não travar o jogo
	var tarefa := WorkerThreadPool.add_task(func(): caixa[0] = biches(text, pitch, who))
	while not WorkerThreadPool.is_task_completed(tarefa):
		await (Engine.get_main_loop() as SceneTree).process_frame
	WorkerThreadPool.wait_for_task_completion(tarefa)
	var dono: Node = at if at != null else host
	if not is_instance_valid(dono) or not dono.is_inside_tree():
		return
	_play(host, caixa[0], at, 1.0)


## Sintetiza a frase em bichês. Cada bicho tem seu tom (f0), velocidade e "sotaque" (formantes deslocados).
static func biches(text: String, pitch: float, who := "") -> AudioStreamWAV:
	var key := "%s|%.2f|%s" % [text, pitch, who]
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var f0 := 150.0 * pow(pitch, 1.9)            # agudo/grave bem exagerado
	var spd := clampf(0.75 + (pitch - 1.0) * 0.6, 0.5, 1.1)   # bicho agudo fala mais rápido
	var accent := 1.0 + float(absi(hash(who)) % 7 - 3) * 0.05 # cada bicho com um timbre
	var out := PackedFloat32Array()
	var phase := 0.0
	var low := text.to_lower()
	var n := low.length()
	for i in n:
		var ch := low[i]
		ch = _plain(ch)
		if ch == " ":
			_silence(out, 0.035 * spd)
			continue
		if ch in [".", "!", "?", ",", ";", ":"]:
			_silence(out, (0.16 if ch != "," else 0.08) * spd)
			continue
		var end_q := low.find("?", i) != -1 and low.substr(i, 6).find(" ") == -1 and i > n - 8
		var tone := f0 * rng.randf_range(0.9, 1.14) * (1.25 if end_q else 1.0)
		if VOWELS.has(ch):
			phase = _vowel(out, VOWELS[ch] * accent, tone, 0.075 * spd, phase)
		elif NOISY.contains(ch):
			_noise(out, 0.04 * spd, 0.35, rng)
		elif PLOSIVE.contains(ch):
			_noise(out, 0.012 * spd, 0.7, rng)
			phase = _vowel(out, Vector2(450, 1500) * accent, tone, 0.022 * spd, phase)
		elif ch.is_valid_int():
			phase = _vowel(out, VOWELS["e"] * accent, tone, 0.06 * spd, phase)
		else:   # m, n, l, r, v, w...: nasal/sonora curtinha
			phase = _vowel(out, Vector2(300, 1300) * accent, tone * 0.95, 0.035 * spd, phase, 0.55)
	var lp := 0.0   # passa-baixa geral: tira o chiado agudo
	for k in out.size():
		lp = lerpf(lp, out[k], 0.45)
		out[k] = lp
	var data := PackedByteArray()
	data.resize(out.size() * 2)
	for k in out.size():
		data.encode_s16(k * 2, int(clampf(out[k] * 1.6, -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	if _cache.size() > 60:
		_cache.clear()
	_cache[key] = w
	return w


static func _plain(c: String) -> String:
	const FROM := "áàâãäéèêëíìîïóòôõöúùûü"
	const TO := "aaaaaeeeeiiiiooooouuuu"
	var k := FROM.find(c)
	return TO[k] if k != -1 else c


static func _silence(out: PackedFloat32Array, secs: float) -> void:
	var s := out.size()
	out.resize(s + int(secs * RATE))
	for k in range(s, out.size()):
		out[k] = 0.0


static func _noise(out: PackedFloat32Array, secs: float, amp: float, rng: RandomNumberGenerator) -> void:
	var n := int(secs * RATE)
	var prev := 0.0
	for k in n:
		var env := sin(PI * k / n)
		var x := rng.randf_range(-1.0, 1.0)
		prev = lerpf(prev, x, 0.35)   # chiado abafado (passa-baixa)
		out.append(prev * amp * 0.25 * env)


## Sílaba sonora: trem de pulsos no tom f0 passando por dois filtros de ressonância (formantes F1/F2),
## com o tom escorregando um pouco (fica "cantadinho").
static func _vowel(out: PackedFloat32Array, form: Vector2, f0: float, secs: float, phase: float, amp := 1.0) -> float:
	var n := int(secs * RATE)
	var b1 := _bandpass(form.x, 6.0)
	var b2 := _bandpass(form.y, 9.0)
	var z1 := [0.0, 0.0, 0.0, 0.0]
	var z2 := [0.0, 0.0, 0.0, 0.0]
	for k in n:
		var t := float(k) / n
		var f := f0 * (1.0 + 0.12 * (0.5 - t))
		phase = fmod(phase + f / RATE, 1.0)
		var src := (1.0 - 2.0 * phase) * 0.6 + (0.4 if phase < 0.08 else 0.0)   # serra + pulso
		var y1 := _biquad(b1, z1, src)
		var y2 := _biquad(b2, z2, src)
		var env := minf(1.0, t * 12.0) * minf(1.0, (1.0 - t) * 6.0)
		out.append((y1 * 0.9 + y2 * 0.55) * env * amp * 0.9)
	return phase


static func _bandpass(freq: float, q: float) -> Array:
	var w0 := TAU * minf(freq, RATE * 0.45) / RATE
	var alpha := sin(w0) / (2.0 * q)
	var a0 := 1.0 + alpha
	return [alpha / a0, 0.0, -alpha / a0, -2.0 * cos(w0) / a0, (1.0 - alpha) / a0]


static func _biquad(c: Array, z: Array, x: float) -> float:
	var y: float = c[0] * x + c[1] * z[0] + c[2] * z[1] - c[3] * z[2] - c[4] * z[3]
	z[1] = z[0]
	z[0] = x
	z[3] = z[2]
	z[2] = y
	return y
