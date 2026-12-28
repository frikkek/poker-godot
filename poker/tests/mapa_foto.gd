## Refaz a foto da casa vista de cima, usada no mapa (tecla M): res://tests/mapa_foto.tscn   (precisa de janela)
## Rodar de novo sempre que a casa mudar. Grava em assets/mapa_casa.jpg.
extends Node

const Mapa := preload("res://scripts/mapa_salao.gd")


func _ready() -> void:
	var l: Node3D = (load("res://scenes/lobby.tscn") as PackedScene).instantiate()
	add_child(l)
	await get_tree().create_timer(1.5).timeout
	for ui in l.find_children("*", "CanvasLayer", true, false):
		ui.visible = false
	for n in l.npcs:
		n.visible = false
	l.player.visible = false
	l.set_process(false)
	l.casa.set_process(false)
	for s in l.casa.salas:
		l.casa.salas[s].visible = true
	l.casa.discoteca.get_node("Teto").visible = false
	var v := SubViewport.new()
	v.size = Vector2i(Mapa.AREA.size * 30.0)
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = Mapa.AREA.size.y
	c.near = 0.05   # corta tudo o que está acima: tetos, vigas e luminárias
	c.far = 12.0
	v.add_child(c)
	var m := Mapa.AREA.get_center()
	c.position = Vector3(m.x, 2.6, m.y)
	c.rotation.x = -PI / 2
	c.make_current()
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	v.get_texture().get_image().save_jpg("res://assets/mapa_casa.jpg", 0.86)
	print("ok ", v.size)
	get_tree().quit()
