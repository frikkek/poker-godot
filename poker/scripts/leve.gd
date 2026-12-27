## Alivia a placa de vídeo sem mudar o que se vê: coisa miúda não faz sombra (cada luz desenhava tudo de novo),
## miudeza some de longe e luz distante para de calcular sombra.
extends RefCounted


## Tira a sombra das malhas menores que "miudo" (metros). Se "some" > 0, as miúdas também somem a essa distância.
static func malhas(raiz: Node, miudo := 0.2, some := 0.0) -> void:
	for n in raiz.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if m.mesh == null or m.skin != null:
			continue
		var maior := (m.global_transform * m.get_aabb()).get_longest_axis_size() if m.is_inside_tree() else m.get_aabb().get_longest_axis_size()
		if maior < miudo:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if some > 0.0 and m.visibility_range_end == 0.0:
				m.visibility_range_end = some * clampf(maior / miudo, 0.45, 1.0)


## Sombras só de perto (a luz continua acesa).
static func luzes(raiz: Node, longe := 9.0) -> void:
	for n in raiz.find_children("*", "Light3D", true, false):
		if n is DirectionalLight3D or not (n as Light3D).shadow_enabled:
			continue
		n.distance_fade_enabled = true
		n.distance_fade_shadow = longe
		n.distance_fade_begin = 60.0
		n.distance_fade_length = 4.0
