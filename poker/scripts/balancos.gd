## Balanços do quintal: quem senta vai pegando embalo sozinho; segurando W e S na hora certa vai mais alto. Vale para bichos e amigos.
## O corpo que se vê vai e volta em volta da barra; o lugar de verdade (rede, assento) fica parado.
extends Node

const Sfx := preload("res://scripts/sfx.gd")
const Teclas := preload("res://scripts/teclas.gd")
const ALTO := 2.08                    # altura da barra
const TOPO := 0.95                    # ângulo máximo
var lobby: Node3D
var lista: Array = []                 # {seat, no (assento + correntes), barra, a, v, toon, frente}


func poe(l: Node3D, seat: Dictionary, no: Node3D, barra: Vector3) -> void:
	lobby = l
	seat["balanco"] = lista.size()
	lista.append({"seat": seat, "no": no, "x0": no.transform, "barra": barra, "a": 0.0, "v": 0.0, "toon": null, "som": 0.0})


func _quem(b: Dictionary) -> Node3D:
	if lobby.my_seat == b.seat:
		return lobby.toon
	var p: Vector3 = b.seat.pos
	for n in lobby.npcs:
		if n.toon.sitting and n.global_position.distance_to(p) < 0.35:
			return n.toon
	for r in lobby.remotes.values():
		if r.get("toon") != null and r.toon.sitting and r.node.global_position.distance_to(p) < 0.35:
			return r.toon
	return null


func _volta(b: Dictionary) -> Transform3D:   # giro em volta da barra, no mundo
	var eixo := Vector3.UP.cross(_frente(b)).normalized()
	var g := Basis(eixo, -b.a)
	return Transform3D(g, b.barra - g * b.barra)


func _frente(b: Dictionary) -> Vector3:
	return Basis(Vector3.UP, b.seat.yaw) * Vector3(0, 0, -1)


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	for b in lista:
		var t := _quem(b)
		if t != b.toon:
			if b.toon != null and is_instance_valid(b.toon):   # levantou: o corpo volta ao lugar
				b.toon.position = Vector3.ZERO
				b.toon.rotation = Vector3(0, b.toon.rotation.y, 0)
			b.toon = t
			if t != null and absf(b.a) < 0.05:
				b.v += 0.5
		var forca := 0.0
		var freio := 0.42
		if t != null:
			freio = 0.05
			var quer := 0.42
			if t == lobby.toon:
				var w: bool = Teclas.segura(KEY_W)
				var s: bool = Teclas.segura(KEY_S)
				if w or s:   # embala de verdade: empurra a favor do movimento
					var certo: bool = (w and b.v > 0.0) or (s and b.v < 0.0)
					forca = signf(b.v) * (1.15 if certo else -0.5)
					quer = TOPO
			if forca == 0.0 and _altura(b) < quer:
				forca = signf(b.v) * 0.42
		var g := 9.8 / (ALTO - 0.44)
		b.v += (-g * sin(b.a) + forca - b.v * freio) * delta
		b.a += b.v * delta
		if absf(b.a) > TOPO:
			b.a = signf(b.a) * TOPO
			b.v *= -0.1
		if t == null and absf(b.a) < 0.004 and absf(b.v) < 0.01:
			b.a = 0.0
			b.v = 0.0
		var no: Node3D = b.no
		no.transform = no.get_parent().global_transform.affine_inverse() * _volta(b) * (no.get_parent().global_transform * b.x0)
		b.som -= delta
		if absf(b.v) > 0.8 and absf(b.a) < 0.12 and b.som <= 0.0 and _altura(b) > 0.3:   # rangido no meio do caminho
			b.som = 0.9
			lobby._play_at(Sfx.get_sound("balanco", randf_range(0.93, 1.07)), b.barra, 0.0, -14.0)
		if t != null:
			var pai := t.get_parent() as Node3D
			var x := _volta(b) * Transform3D(Basis(Vector3.UP, b.seat.yaw), b.seat.pos)
			t.global_position = x.origin + (pai.global_position - b.seat.pos)
			t.global_basis = x.basis.orthonormalized().scaled(Vector3.ONE * 1.25)
			if t == lobby.toon and not lobby.third:   # a câmera vai junto (de fora, ela fica parada)
				var gira := _volta(b)
				lobby.cam_pivot.global_position = gira * (Vector3(b.seat.pos) + Vector3(0, lobby.EYE, 0))
				lobby.cam_pivot.rotation = Vector3(lobby.pitch + b.a * 0.7 * cos(lobby.yaw - float(b.seat.yaw)), lobby.yaw, b.a * 0.5 * sin(lobby.yaw - float(b.seat.yaw)))


## Até onde este embalo chega (ângulo).
func _altura(b: Dictionary) -> float:
	var g := 9.8 / (ALTO - 0.44)
	return acos(clampf(cos(b.a) - b.v * b.v / (2.0 * g), -1.0, 1.0))
