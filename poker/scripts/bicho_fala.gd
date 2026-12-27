## Falas dos bichos nos jogos de mesa (dominó, blackjack, roleta, Cartada, sinuca).
## O host (ou o jogo solo) escolhe a fala com pick() e manda o texto junto com a reação
## (Net.broadcast_toon); todo mundo mostra com show(): balão em cima do boneco + voz gravada.
extends RefCounted

const Chars := preload("res://scripts/characters.gd")
const Fala := preload("res://scripts/fala.gd")

## reação do boneco → tipo de fala (as mesmas do poker, em characters.gd)
const EVENT := {
	"win": "win", "lose": "lose", "shock": "shock", "raise": "raise", "check": "check",
	"think": "idle", "greet": "greet", "call": "call", "fold": "fold", "allin": "allin", "bust": "bust",
}
## chance de falar em cada reação (vitória e derrota quase sempre; jogada comum às vezes)
const CHANCE := {"greet": 1.0, "win": 0.85, "lose": 0.75, "shock": 0.7, "bust": 1.0, "allin": 0.8}

static var _next_talk := 0.0


## Host/solo: fala do bicho para esta reação ("" = fica calado). Um bicho por vez.
static func pick(look: String, kind: String) -> String:
	if not EVENT.has(kind):
		return ""
	var now := Time.get_ticks_msec() / 1000.0
	if now < _next_talk or randf() > float(CHANCE.get(kind, 0.35)):
		return ""
	var text := Chars.line(look, EVENT[kind])
	if text != "":
		_next_talk = now + randf_range(2.5, 4.5)
	return text


## O que a mesa faz quando alguém ganha, perde ou aposta alto (chance de cada reação).
const PLATEIA := {
	"win": [["palmas", 0.4], ["nervoso", 0.15], ["olho", 0.15]],
	"lose": [["rir", 0.35], ["olho", 0.15]],
	"bust": [["rir", 0.3], ["olho", 0.4]],
	"shock": [["rir", 0.4], ["palmas", 0.1], ["olho", 0.15]],
	"raise": [["olho", 0.25], ["nervoso", 0.2]],
	"allin": [["olho", 0.45], ["nervoso", 0.4]],
}
static var _prox_plateia := 0.0


## Host/solo: os outros bichos da mesa reagem ao que aconteceu com "quem", cada um no seu tempo.
## faz = func(cadeira, reação), chamada para cada um que reagir.
static func plateia(host: Node, quem: int, kind: String, kinds: Array, faz: Callable) -> void:
	var agora := Time.get_ticks_msec() / 1000.0
	if not PLATEIA.has(kind) or agora < _prox_plateia or not host.is_inside_tree():
		return
	_prox_plateia = agora + 1.6
	for s in kinds.size():
		if s == quem or kinds[s] != "bot":
			continue
		var sorte := randf()
		for r in PLATEIA[kind]:
			sorte -= float(r[1])
			if sorte < 0.0:
				Net.after(host, randf_range(0.25, 1.0), faz.bind(s, r[0]))
				break


## Todos: balão 3D em cima do boneco e a voz (o som sai do próprio boneco).
static func show(host: Node, toon: Node3D, look: String, text: String) -> void:
	if toon == null or text == "":
		return
	var old: Variant = toon.get_meta("balao") if toon.has_meta("balao") else null   # (Variant: o balão antigo pode já ter sumido)
	if is_instance_valid(old):
		old.free()
	var secs := clampf(1.6 + text.length() * 0.055, 2.0, 4.5)
	var l := Label3D.new()
	l.name = "Balao"
	l.text = _wrap(preload("res://scripts/idioma.gd").t(text), 24)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.font_size = 48
	l.pixel_size = 0.0025
	l.add_to_group("rotulo")   # encolhe perto da câmera (settings.gd)
	l.outline_size = 12
	l.outline_modulate = Color(0.08, 0.05, 0.03)
	l.modulate = Color(1, 0.97, 0.88)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 5
	toon.set_meta("balao", l)
	host.add_child(l)   # (filho do boneco não aparece: o boneco esconde o que não é dele)
	l.global_position = toon.global_transform * Vector3(0, 0.5, -0.4)   # na frente do peito: não tapa o rosto de ninguém
	l.scale = Vector3.ONE * 0.3
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(secs)
	tw.tween_property(l, "modulate:a", 0.0, 0.3)
	tw.tween_callback(l.queue_free)
	var syll := clampi(text.length() / 4, 2, 10)
	if toon.has_method("talk"):
		toon.talk(syll * 0.11)
	var pitch: float = Chars.by_id(look).get("pitch", 1.0)
	Fala.speak(host, text, pitch, syll * 0.11, look, toon)


static func _wrap(t: String, width: int) -> String:
	var out := ""
	var line := ""
	for w in t.split(" "):
		if line.length() + w.length() + 1 > width and line != "":
			out += line + "\n"
			line = w
		else:
			line = w if line == "" else line + " " + w
	return out + line
