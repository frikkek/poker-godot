## Teclas que a pessoa pode trocar (Configurações > Teclas). O jogo inteiro pergunta pela tecla de fábrica:
## Teclas.de(evento) devolve a tecla de fábrica da ação, e Teclas.segura(KEY_X) olha a tecla escolhida para ela.
## São dois grupos, porque a mesma letra faz coisas diferentes: "salao" (andando) e "mesa" (jogando).
extends RefCounted

const ACOES := {
	"salao": [[KEY_W, "andar para a frente"], [KEY_S, "andar para trás"], [KEY_A, "andar para a esquerda"], [KEY_D, "andar para a direita"],
		[KEY_SHIFT, "correr"], [KEY_SPACE, "pular"], [KEY_F, "mexer no que está perto"], [KEY_C, "sentar e levantar"], [KEY_V, "1ª ou 3ª pessoa"],
		[KEY_B, "roda de emotes (segurar)"], [KEY_Q, "levantar a mão esquerda  ·  cripta: espiar pela esquerda"], [KEY_E, "levantar a mão direita  ·  cripta: espiar pela direita"], [KEY_TAB, "mochila"],
		[KEY_M, "ir direto para um lugar"], [KEY_R, "recarregar"], [KEY_H, "inspecionar arma em primeira pessoa"], [KEY_X, "cripta: voltar para a arma anterior"], [KEY_ALT, "cripta: deitar e levantar"], [KEY_J, "próxima música (com Shift, a anterior)"], [KEY_K, "pausar a música"], [KEY_Z, "microfone: mutar ou falar (todos os modos)"], [KEY_N, "mostrar ou esconder os nomes"]],
	"mesa": [[KEY_Q, "gestos com a mão (segurar)"], [KEY_B, "emotes (segurar)"], [KEY_V, "trocar a câmera"], [KEY_F, "Poker: desistir"], [KEY_C, "Poker: pagar  ·  Cartada: comprar  ·  Donos da Praça: ver de cima"],
		[KEY_R, "Poker: aumentar"], [KEY_A, "Poker: all-in"], [KEY_H, "Blackjack: pedir carta"], [KEY_S, "Blackjack: parar"], [KEY_D, "Blackjack: dobrar"],
		[KEY_P, "Cartada: passar"], [KEY_U, "Cartada: gritar ÚLTIMA!"], [KEY_G, "Cartada: pegar no pulo"], [KEY_X, "Sinuca: tirar o efeito"], [KEY_SPACE, "Sinuca: força  ·  próxima mão"], [KEY_J, "próxima música (com Shift, a anterior)"], [KEY_K, "pausar a música"], [KEY_T, "levantar da cadeira"], [KEY_E, "dar um gole"], [KEY_L, "histórico"], [KEY_N, "mostrar ou esconder os nomes"]]}

static var trocas := {"salao": {}, "mesa": {}}   # grupo → {tecla de fábrica: tecla escolhida}


static func atual(k: int, g := "salao") -> int:
	return int(trocas[g].get(k, k))


static func _tem(k: int, g: String) -> bool:
	return ACOES[g].any(func(a): return a[0] == k)


## A tecla de fábrica da ação que este evento aperta (0 = a tecla foi dada a outra ação).
static func de(e: InputEventKey, g := "salao") -> int:
	var k := int(e.keycode)
	for f in trocas[g]:
		if int(trocas[g][f]) == k:
			return int(f)
	return 0 if trocas[g].has(k) else k


static func segura(k: int, g := "salao") -> bool:
	return not load("res://scripts/ui/chat.gd").aberto and Input.is_key_pressed(atual(k, g) as Key)


static func nome(k: int, g := "salao") -> String:
	var a := atual(k, g)
	return {KEY_SPACE: "Espaço", KEY_CTRL: "Ctrl", KEY_ALT: "Alt", KEY_TAB: "Tab"}.get(a, OS.get_keycode_string(a as Key))


## Dá uma tecla nova à ação; quem estava usando essa tecla fica com a antiga.
static func muda(f: int, nova: int, g: String) -> void:
	var antiga := atual(f, g)
	for a in ACOES[g]:
		if a[0] != f and atual(a[0], g) == nova:
			_poe(a[0], antiga, g)
	_poe(f, nova, g)


static func _poe(f: int, k: int, g: String) -> void:
	if f == k:
		trocas[g].erase(f)
	else:
		trocas[g][f] = k


static func padrao() -> void:
	trocas = {"salao": {}, "mesa": {}}


## "[F] Sentar" com a tecla que a pessoa escolheu (já na língua dela).
static func dica(s: String, g := "salao") -> String:
	s = preload("res://scripts/idioma.gd").t(s)
	for f in trocas[g]:
		var c := OS.get_keycode_string(int(f) as Key)
		s = s.replace("[%s]" % c, "[\u0001%d]" % int(f))
	for f in trocas[g]:
		s = s.replace("[\u0001%d]" % int(f), "[%s]" % nome(int(f), g))
	return s


static func grava(cfg: ConfigFile) -> void:
	cfg.set_value("game", "teclas", trocas)


static func le(cfg: ConfigFile) -> void:
	padrao()
	var d: Variant = cfg.get_value("game", "teclas", {})
	if not d is Dictionary:
		return
	for g in trocas:
		var m: Variant = d.get(g, {})
		if m is Dictionary:
			for f in m:
				if (f is int) and (m[f] is int) and _tem(f, g):
					trocas[g][f] = m[f]
