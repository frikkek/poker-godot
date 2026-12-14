## Vozes faladas dos bichos: o próprio computador lê a frase do balão (voz do sistema, TTS),
## com tom e velocidade de cada personagem para ficar engraçado (rato fininho e rápido, buldogue grosso...).
## Cada um ouve no seu PC, com a voz em português que tiver instalada. Sem TTS, cai no resmungo antigo.
extends RefCounted

const BotVoice := preload("res://scripts/bot_voice.gd")

static var _voice := ""
static var _checked := false
static var _busy_until := 0.0


## Voz em português (Brasil se tiver), senão qualquer uma.
static func voice_id() -> String:
	if _checked:
		return _voice
	_checked = true
	if not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return ""
	var pt := DisplayServer.tts_get_voices_for_language("pt")
	for v in DisplayServer.tts_get_voices():
		if str(v.get("language", "")).to_lower().begins_with("pt_br") or str(v.get("language", "")).to_lower().begins_with("pt-br"):
			_voice = str(v.id)
			return _voice
	if not pt.is_empty():
		_voice = pt[0]
	elif not DisplayServer.tts_get_voices().is_empty():
		_voice = str(DisplayServer.tts_get_voices()[0].id)
	return _voice


static func available() -> bool:
	return Settings.bot_voice == 1 and voice_id() != ""


## Fala a frase. pitch = tom do personagem (1 = normal). Se não der, resmunga como antes.
static func speak(host: Node, text: String, pitch: float, secs: float, force := false) -> void:
	if text.strip_edges() == "" or not available():
		BotVoice.speak(host, pitch, secs)
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < _busy_until and not force:   # um de cada vez (senão vira bagunça)
		BotVoice.speak(host, pitch, secs)
		return
	var clean := text
	for ch in ["*", "_", "~", "\""]:
		clean = clean.replace(ch, "")
	var p := clampf(0.55 + (pitch - 1.0) * 1.6 + 0.45, 0.2, 2.0)   # exagera o tom do bicho
	var rate := clampf(1.15 + (pitch - 1.0) * 0.6, 0.8, 1.8)
	var vol := int(clampf(Settings.master_volume * Settings.voice_volume, 0.0, 1.0) * 100.0)
	DisplayServer.tts_speak(clean, voice_id(), vol, p, rate, 0, true)
	_busy_until = now + clampf(0.4 + clean.length() * 0.06 / rate, 0.8, 5.0)
