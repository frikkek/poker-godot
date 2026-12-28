## A própria casa do POR-CARIA como mapa do esconde-esconde. Mesmo contrato dos outros mapas (arena_mapa.gd), mas quem constrói é o
## casa_casco.gd (o cenário de sempre) e quem sabe os caminhos é a grade do casa.gd.
extends "res://scripts/arena/arena_mapa.gd"

const Casco := preload("res://scripts/arena/casa_casco.gd")
const SALAS_BOAS := ["cassino", "cassino", "cassino", "musica", "musica", "corredor", "quarto1", "quarto2", "banheiro", "cozinha", "cozinha", "faroeste", "fundos", "deposito", "disco", "quintal", "quintal", "jogos", "jogos", "jogos"]
var casco: Node3D


func _init() -> void:
	nome = "casa"
	tamanho = Rect2(-39, -42, 69, 64)   # o mesmo pedaço da foto do mapa (mapa_salao.gd)


func monta() -> void:
	casco = Casco.new()
	casco.arena = get_parent()
	add_child(casco)
	for p in [Vector3(0, 0, 3.4), Vector3(-1.4, 0, 3.4), Vector3(1.4, 0, 3.4), Vector3(0, 0, 4.6), Vector3(-1.4, 0, 4.6), Vector3(1.4, 0, 4.6)]:
		nascer.append({"p": p + Vector3(0, 0.05, 0), "giro": 0.0})


func pronto() -> bool:
	return casco != null and casco.casa != null and casco.casa._grade != null


func caminho(de: Vector3, ate: Vector3) -> PackedVector3Array:
	if not pronto():
		return PackedVector3Array()
	var r := PackedVector3Array(casco.casa.rota(de, casco.casa.solto(ate)))
	return r


func ponto_solto() -> Vector3:
	var s: String = SALAS_BOAS.pick_random()
	return casco.casa.solto(casco.casa.lugar(s)) if pronto() else (nascer.pick_random().p as Vector3)


func pontos_de_ronda() -> Array:
	if ronda.is_empty():
		for k in 46:
			ronda.append(ponto_solto())
		if not pronto():
			var r := ronda
			ronda = []
			return r
	return ronda


func planta() -> Texture2D:
	return load("res://assets/mapa_casa.jpg")
