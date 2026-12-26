## Vozes dos bichos. Quatro jeitos (Opções → "Voz dos bichos"):
##  0 Resmungo: pedaços de som / bipes (o antigo);
##  1 Falada: frases gravadas com vozes livres (Piper) e tom de cada bicho; sem gravação, a voz do Windows;
##  2 Bichês: nossa "língua de bicho" — cada letra vira uma sílaba curtinha sintetizada aqui
##    (vogais com formantes, consoantes com chiado/estalo), rápida e aguda ou grave conforme o bicho;
##  3 Falada esquisita: TTS bem exagerado (agudo e rápido / grave e lento), e cada bicho com uma voz
##    diferente das instaladas (até voz em inglês lendo português, com sotaque de gringo).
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

static var _voices: Array = []
static var _checked := false
static var _busy_until := 0.0
static var _cache := {}


# ---------------------------------------------------------------- vozes do sistema

static func _load_voices() -> void:
	if _checked:
		return
	_checked = true
	if not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return
	_voices = DisplayServer.tts_get_voices()


## Voz em português (Brasil se tiver), senão qualquer uma.
static func voice_id() -> String:
	_load_voices()
	for v in _voices:
		if str(v.get("language", "")).to_lower().replace("-", "_").begins_with("pt_br"):
			return str(v.id)
	for v in _voices:
		if str(v.get("language", "")).to_lower().begins_with("pt"):
			return str(v.id)
	return "" if _voices.is_empty() else str(_voices[0].id)


## Voz de um bicho: grave → voz masculina, agudo → feminina; no modo esquisito, qualquer voz instalada.
static func _voice_for(who: String, pitch: float, weird: bool) -> String:
	_load_voices()
	if _voices.is_empty():
		return ""
	var pt: Array = []
	for v in _voices:
		if str(v.get("language", "")).to_lower().begins_with("pt"):
			pt.append(v)
	var pool: Array = _voices if weird or pt.is_empty() else pt
	if weird:
		return str(pool[absi(hash(who)) % pool.size()].id)
	for v in pool:   # tenta casar o tom com o nome da voz
		var nm := str(v.get("name", "")).to_lower()
		var male := nm.contains("daniel") or nm.contains("david") or nm.contains("mark") or nm.contains("duarte")
		if male == (pitch < 0.95):
			return str(v.id)
	return str(pool[absi(hash(who)) % pool.size()].id)


static func tts_ok() -> bool:
	return voice_id() != ""


# ---------------------------------------------------------------- falas gravadas
## Falas gravadas com o Piper e o Kokoro (vozes livres) por ferramentas/gravar_falas.py:
## res://assets/vozes/<bicho>/<md5 da frase>.ogg. Aqui só o tom de cada bicho (o ritmo já vem gravado).
const VOICE_PITCH := {
	"buldogue": 1.2, "tartaruga": 1.1, "guaxinim": 1.45, "coruja": 1.3, "gata": 1.25,
	"ziriguidum": 0.85, "jonento": 0.85, "jubisco": 1.3, "coaxo": 1.6, "porco": 1.0, "galinha": 1.45,
	"jacare": 0.82, "capivara": 0.92, "caramelo": 1.35, "burro": 1.05, "preguica": 0.95, "tucano": 1.12,
}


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
		p3.unit_size = 4.0
		p3.max_distance = 18.0
		p3.stream = stream
		p3.pitch_scale = pitch_scale
		p3.bus = "BebadoSFX" if drunk > 0.35 else "SFX"
		at.add_child(p3)
		p3.position = Vector3(0, 1.4, 0)
		p3.finished.connect(p3.queue_free)
		p3.play()
	else:
		var p := AudioStreamPlayer.new()
		p.stream = stream
		p.pitch_scale = pitch_scale
		p.bus = "SFX"
		host.add_child(p)
		p.finished.connect(p.queue_free)
		p.play()


# ---------------------------------------------------------------- falar

## Fala a frase com o modo escolhido. pitch = tom do bicho (1 = normal). who = id do bicho.
## at = Node3D para o som sair do bicho no mundo (salão); sem ele, toca normal (mesa).
static func speak(host: Node, text: String, pitch: float, secs: float, who := "", at: Node3D = null) -> void:
	var mode: int = Settings.bot_voice
	var clean := text.strip_edges()
	for ch in ["*", "_", "~", "\""]:
		clean = clean.replace(ch, "")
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
			return
	if mode == 2 or not tts_ok():
		babble(host, clean, pitch, who, at)
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < _busy_until:   # a voz do sistema é uma só: quem chega depois fala em bichês
		babble(host, clean, pitch, who, at)
		return
	var weird := mode == 3
	var p: float
	var rate: float
	if weird:   # bem exagerado: bicho pequeno = esquilo acelerado; bicho grande = monstro lento
		p = clampf(1.0 + (pitch - 1.0) * 4.0, 0.05, 2.0)
		rate = clampf(1.45 + (pitch - 1.0) * 2.0, 0.75, 2.6)
	else:
		p = clampf(1.0 + (pitch - 1.0) * 0.9, 0.7, 1.45)     # dá para entender: varia pouco o tom
		rate = clampf(1.05 + (pitch - 1.0) * 0.3, 0.9, 1.25)
	var vol := int(clampf(Settings.master_volume * Settings.voice_volume, 0.0, 1.0) * 100.0)
	DisplayServer.tts_speak(clean, _voice_for(who, pitch, weird), vol, p, rate, 0, true)
	_busy_until = now + clampf(0.4 + clean.length() * 0.06 / rate, 0.8, 5.0)


## Bichês: toca a frase sintetizada. Devolve a duração (s).
static func babble(host: Node, text: String, pitch: float, who := "", at: Node3D = null) -> float:
	var wav := biches(text, pitch, who)
	if at != null:
		var p3 := AudioStreamPlayer3D.new()
		p3.unit_size = 4.0
		p3.max_distance = 18.0
		p3.volume_db = -4.0
		p3.stream = wav
		p3.bus = "SFX"
		at.add_child(p3)
		p3.position = Vector3(0, 1.4, 0)
		p3.play()
		p3.finished.connect(p3.queue_free)
	else:
		var p2 := AudioStreamPlayer.new()
		p2.volume_db = -6.0 + linear_to_db(maxf(Settings.voice_volume, 0.01))
		p2.stream = wav
		p2.bus = "SFX"
		host.add_child(p2)
		p2.play()
		p2.finished.connect(p2.queue_free)
	return wav.get_length()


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
