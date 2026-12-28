## Som dos passos, no instante em que o pé encosta no chão (toon.pisou), com uma gravação para cada tipo de piso.
extends RefCounted

const Sfx := preload("res://scripts/sfx.gd")
const Pistola := preload("res://scripts/pistola.gd")
const LIGADO := false   # o dono pediu sem som de passos em todos os pisos (28/12)
const SONS := ["madeira", "tapete", "piso", "grama", "pedra", "areia", "agua"]


## piso = func(posição) -> nome do chão; vale = func() -> bool (no ar ou sentado não faz som). db = volume a mais (os meus passos são mais baixos).
static func liga(toon: Node3D, piso: Callable, vale := Callable(), db := 0.0) -> void:
	if not LIGADO or DisplayServer.get_name() == "headless":
		return
	toon.pisou.connect(func(_pe: int, forca: float):
		if not toon.is_inside_tree() or not toon.is_visible_in_tree() or vale.is_valid() and not vale.call():
			return
		var c := toon.get_viewport().get_camera_3d()
		if c == null or c.global_position.distance_to(toon.global_position) > 13.0:
			return
		var s := str(piso.call(toon.global_position))
		if s in SONS:
			Pistola.toca(toon.get_tree().current_scene, Sfx.get_sound("passo_" + s, 1.09), toon.global_position + Vector3(0, 0.05, 0), 0.0, db - 20.0 + 7.0 * clampf(forca, 0.0, 1.0)))
