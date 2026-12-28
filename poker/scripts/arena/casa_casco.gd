## A casa do jogo (salão, praça, quintal e porão) sem o salão "vivo": só paredes, móveis, portas e luzes, para servir de mapa.
## Quem anda por ela são os corpos da arena: as portas abrem e as salas aparecem conforme eles e a câmera.
extends "res://scripts/lobby.gd"

var arena: Node3D


func _ready() -> void:
	set_process_unhandled_input(false)
	_environment()
	_room()
	_bar(BAR_AT)
	for t in ["poker", "domino", "blackjack", "roulette", "cartada", "sinuca", "donos", "pavio"]:
		_table_spot(SalasJogos.mesa(t) / SET, t, "")
	_decor()
	_shrink_scenery()
	player = CharacterBody3D.new()   # ninguém: o casa.gd só pergunta onde ele está
	player.collision_layer = 0
	player.collision_mask = 0
	player.position = Vector3(0, -40, 0)
	add_child(player)
	camera = get_viewport().get_camera_3d()
	casa = Casa.new()
	casa.name = "Casa"
	add_child(casa)
	casa.setup(self)
	var leve := preload("res://scripts/leve.gd")
	leve.malhas(self, 0.24, 22.0)
	leve.luzes(self)


func _process(_delta: float) -> void:
	camera = get_viewport().get_camera_3d()
	remotes.clear()
	if arena == null:
		return
	for id in arena.corpos:
		if arena.corpos[id].vivo:
			remotes[id] = {"node": arena.corpos[id]}


func _physics_process(_delta: float) -> void:
	pass


func _unhandled_input(_event: InputEvent) -> void:
	pass
