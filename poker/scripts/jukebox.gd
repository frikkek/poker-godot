## Jukebox de vinil gigante (estilo anos 50, desenho próprio). As luzes pulsam com a batida.
## Aqui é só o móvel: o disco, as luzes e o nome. Quem toca é musica.gd, que não morre ao trocar de cena.
## Tecla J = próxima música (só para quem apertou). F na frente dela abre a tela de escolher (ui/jukebox_tela.gd).
extends Node3D
const Teclas := preload("res://scripts/teclas.gd")

const Musica := preload("res://scripts/musica.gd")
const Moveis := preload("res://scripts/moveis.gd")
const H := 1.76
const TUBE_COLORS := [Color(1, 0.25, 0.2), Color(1, 0.75, 0.15), Color(0.2, 0.9, 0.5), Color(0.25, 0.6, 1), Color(0.85, 0.3, 1)]

var player: AudioStreamPlayer
var record: Node3D
var tubes: Array[StandardMaterial3D] = []
var glow: OmniLight3D
var label: Label3D
var _spectrum: AudioEffectSpectrumAnalyzerInstance
var _beat := 0.0
var _t := 0.0


func _ready() -> void:
	_build()
	_setup_spectrum()
	player = Musica.pega()
	player.vai_para("cassino")
	Net.hook(self, player.trocou, _set_title)
	if player.titulo != "":
		_set_title(player.titulo)


func _set_title(t: String) -> void:
	label.text = "" if t == "" else "♪ " + (t if t.length() < 30 else t.left(28).strip_edges() + "…")


func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and Teclas.de(e) == KEY_J:
		player.proxima()


func _setup_spectrum() -> void:
	var bus := AudioServer.get_bus_index("Music")
	if bus == -1:
		return
	var fx := -1
	for i in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, i) is AudioEffectSpectrumAnalyzer:
			fx = i
	if fx == -1:
		AudioServer.add_bus_effect(bus, AudioEffectSpectrumAnalyzer.new())
		fx = AudioServer.get_bus_effect_count(bus) - 1
	_spectrum = AudioServer.get_bus_effect_instance(bus, fx) as AudioEffectSpectrumAnalyzerInstance


func _process(delta: float) -> void:
	_t += delta
	var level := 0.0
	if _spectrum != null and player.playing:
		var m := _spectrum.get_magnitude_for_frequency_range(30, 180)
		level = clampf((linear_to_db(maxf(m.x, m.y)) + 42.0) / 30.0, 0.0, 1.0)
	_beat = maxf(level, _beat - delta * 3.0)
	if player.playing and player.lugar == "cassino":
		record.rotate_object_local(Vector3.UP, -delta * 3.5)   # 33 rpm, mais ou menos
	for i in tubes.size():
		var c: Color = TUBE_COLORS[(i + int(_t * 1.5)) % TUBE_COLORS.size()]
		tubes[i].emission = c
		tubes[i].albedo_color = c.darkened(0.6)
		tubes[i].emission_energy_multiplier = 0.75 + _beat * 0.9
	glow.light_energy = 0.4 + _beat * 0.9
	glow.light_color = TUBE_COLORS[int(_t * 1.5) % TUBE_COLORS.size()]


# ---------------------------------------------------------------- modelo 3D

## O móvel vem do Blender (tools/blender_salao.py). As peças acesas são achadas pelo nome do material.
func _build() -> void:
	var m := Moveis.model("jukebox")
	m.rotation.y = PI
	add_child(m)
	record = m.find_child("Disco", true, false) as Node3D
	tubes.resize(3)
	var joias := StandardMaterial3D.new()
	joias.albedo_color = Color(0.5, 0.1, 0.08)
	joias.roughness = 0.1
	joias.emission_enabled = true
	joias.emission = TUBE_COLORS[0]
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var velho := mi.mesh.surface_get_material(i) as BaseMaterial3D
			var nome: String = velho.resource_name if velho != null else ""
			if nome.begins_with("neon"):
				var t := StandardMaterial3D.new()   # plástico colorido com luz por dentro
				t.albedo_color = TUBE_COLORS[int(nome.right(1))].darkened(0.55)
				t.roughness = 0.12
				t.emission_enabled = true
				t.rim_enabled = true
				t.rim = 0.6
				tubes[int(nome.right(1))] = t
				mi.set_surface_override_material(i, t)
			elif nome == "joia":
				mi.set_surface_override_material(i, joias)
			elif nome == "vidro":
				var v := StandardMaterial3D.new()
				v.albedo_color = Color(0.85, 0.93, 1, 0.07)
				v.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				v.roughness = 0.03
				v.metallic_specular = 0.9
				mi.set_surface_override_material(i, v)
	tubes.append(joias)
	var dentro := OmniLight3D.new()   # lâmpada do toca-discos
	dentro.position = Vector3(0, 1.42, 0.2)
	dentro.light_color = Color(1, 0.8, 0.5)
	dentro.light_energy = 0.7
	dentro.omni_range = 0.7
	add_child(dentro)
	# luz colorida que pinta a parede e o chão
	glow = OmniLight3D.new()
	glow.position = Vector3(0, 1.0, 0.8)
	glow.omni_range = 3.5
	glow.light_energy = 1.0
	# sem sombra: esta luz é enfeite e redesenhava a sala inteira 6 vezes por quadro
	add_child(glow)
	# letreiro em cima, com o nome da música
	var placa: Node3D = preload("res://scripts/plaquinha.gd").nova(" ", 0.055, false, 0.0, Color(1, 0.9, 0.6), 0.86)
	placa.position = Vector3(0, H + 0.2, 0.1)
	add_child(placa)
	label = placa.get_node("Texto")
	label.font = null
	label.width = 0.82 / label.pixel_size
