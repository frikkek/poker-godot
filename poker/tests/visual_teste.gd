## Chave do visual: cor livre, desenho da camisa e lixo vindo da rede. Uso: headless res://tests/visual_teste.tscn
extends Node
const Chars := preload("res://scripts/characters.gd")
const R := preload("res://scripts/roupas.gd")
var ok := 0
var ruim := 0


func _t(nome: String, c: bool) -> void:
	if c: ok += 1
	else:
		ruim += 1
		print("FALHOU: ", nome)


func _ready() -> void:
	var px := PackedByteArray()
	px.resize(R.LADO * R.LADO)
	_t("vazio vira texto vazio", R.gravar_desenho(px) == "")
	for i in px.size(): px[i] = (i / 7 + i / 48) % 16
	var d := R.gravar_desenho(px)
	_t("ida e volta", R.ler_desenho(d) == px)
	_t("cabe", d.length() <= R.MAX_DESENHO)
	var look := {"id": "gata", "camisa": "ff00aa", "calca": "azul", "pele": "00ff00", "cor_hat": "123456", "desenho": d}
	var k := Chars.key_of(look)
	var v := Chars.by_id(k)
	_t("chave volta inteira", Chars.sanitize(k) == k and v.camisa == "ff00aa" and v.desenho == d and v.pele == "00ff00")
	_t("cor ruim cai fora", not Chars.by_id("gata#########zzzzzz").has("camisa") and not Chars.by_id("gata#######zz00zz").has("camisa"))
	for lixo in ["AAAA", "====", "a", "%%%%", "QUJDRA==", d.substr(0, 40), d + "AAAA".repeat(500)]:
		_t("lixo: " + lixo.left(8), not R.valido("desenho", lixo) or R.ler_desenho(lixo).size() == R.LADO * R.LADO)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var pior := 0
	for i in px.size(): px[i] = rng.randi() % 16
	pior = R.gravar_desenho(px).length()
	_t("pior desenho cabe (%d)" % pior, pior <= R.MAX_DESENHO)
	for bicho in Chars.LIST:   # monta com tudo
		var l := {"id": bicho.id, "hat": "coroa", "rosto": "escuros", "pescoco": "medalha", "costas": "mochila", "camisa": "00aaff", "sapato": "ff0000", "pele": "aa55ff", "cor_hat": "00ff00", "cor_costas": "ff0000", "desenho": d}
		var t = load("res://scripts/toon.gd").new()
		t.standing = true
		t.setup(Chars.by_id(Chars.key_of(l)), 1)
		add_child(t)
		_t("tinta " + bicho.id, t._tinta != null and t.pintar_depois.size() >= 2)
		t.free()
	print("%d ok, %d falhas" % [ok, ruim])
	get_tree().quit()
