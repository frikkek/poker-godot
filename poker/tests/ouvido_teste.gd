## Voz → texto → assunto → resposta, de ponta a ponta. Uso: --headless --path poker res://tests/ouvido_teste.tscn
extends Node

const C := preload("res://scripts/conversa.gd")
var falhas := 0
var ouvidas: Array = []


func ok(cond: bool, nome: String) -> void:
	print("  OK  " if cond else "FALHOU ", nome)
	if not cond:
		falhas += 1


func _ready() -> void:
	for t in [["oi pessoal", "oi", ""], ["boa noite vó cida", "oi", "tartaruga"], ["tudo bem com você", "tudobem", ""], ["joga logo juca", "pressa", "guaxinim"],
			["me empresta uma ficha", "emprestimo", ""], ["conta uma piada aí", "piada", ""], ["você joga muito", "elogio", ""], ["vou te ganhar", "provoca", ""],
			["qual é o seu nome", "quem", ""], ["valeu demais", "obrigado", ""], ["bento", "", "buldogue"], ["a cadeira azul quebrou", "", ""], ["cala a boca", "xinga", ""], ["perdi tudo que azar", "azar", ""], ["ei galinha", "", "galinha"], ["fala cachorrinho", "", "caramelo,chihuahua"], ["o jacaré tá com fome", "fome", "jacare"],
			["seu burro", "", "burro"], ["meu time ganhou o jogo", "futebol", ""], ["ovelhinha que horas são", "horas", "ovelha"], ["roda o tambor da roleta russa", "russa", ""], ["macaquinho toca piano", "toca", "macaco"], ["me segue", "segue", ""], ["todo mundo me segue", "segue", "*"], ["galera fica parado aí", "fica", "*"], ["fica aqui bento", "fica", "buldogue"], ["vem comigo juca", "segue", "guaxinim"], ["senta aí", "senta", ""], ["dança comigo", "danca", ""], ["pode ir embora", "solta", ""], ["para de me seguir", "solta", ""], ["eu não fui na casa dele hoje cedo", "", ""]]:
		var e := C.entende(t[0])
		ok(e[0] == t[1] and e[1] == t[2], "“%s” → %s" % [t[0], str(e)])
	for c in C.Chars.LIST:
		ok(C.Banco.QUEM.has(c.id) and C.Banco.NOMES.has(c.id), "apresentação de " + c.id)
		for a in C.Banco.ASSUNTOS:
			if C.resposta(c.id, a[0]) == "":
				ok(false, "%s sem resposta para %s" % [c.id, a[0]])
	ok(C.eco("cadê a bolinha cadê fingiu que jogou", [[Time.get_ticks_msec() / 1000.0, "Cadê a bolinha? Cadê? Cê fingiu que jogou!"]]), "eco da caixa de som é ignorado")
	ok(not C.eco("boa noite pessoal", [[Time.get_ticks_msec() / 1000.0, "Cadê a bolinha? Cadê?"]]), "fala de verdade não é eco")
	if not Settings.ouvido.tem():
		print("(sem o reconhecedor neste computador: parte do áudio pulada)")
	else:   # usa uma fala gravada como se fosse o microfone
		Settings.ouvido.ouvi.connect(func(t): ouvidas.append(t))
		var s := load("res://assets/vozes/" + _uma()) as AudioStream
		print("fala: ", _uma(), " ", s.get_length(), " s")
		var amostras := _mono(s)
		Settings.ouvido.junta(amostras)
		Settings.ouvido.acabou(12000)
		var t0 := Time.get_ticks_msec()
		while ouvidas.is_empty() and Settings.ouvido.estado != "falhou" and Time.get_ticks_msec() - t0 < 25000:
			await get_tree().process_frame
		print("entendi: ", ouvidas, " em ", Time.get_ticks_msec() - t0, " ms")
		ok(not ouvidas.is_empty(), "o jogo entendeu o áudio")
		var pid: int = Settings.ouvido._proc.get("pid", 0)
		Settings.ouvido.desliga()
		ok(pid != 0 and not OS.is_process_running(pid), "o reconhecedor fecha junto")
	print("OUVIDO: %s" % ("tudo certo" if falhas == 0 else "%d falhas" % falhas))
	get_tree().quit(1 if falhas > 0 else 0)


## Uma fala gravada da Vó Cida.
func _uma() -> String:
	return "tartaruga/%s.ogg" % C.Chars.by_id("tartaruga").lines.greet[0].md5_text().substr(0, 12)


## Som do arquivo em mono, 12 kHz (como sai do microfone do jogo).
func _mono(s: AudioStream) -> PackedFloat32Array:
	var pb := s.instantiate_playback()
	pb.start()
	var hz := AudioServer.get_mix_rate()
	var q: PackedVector2Array = pb.mix_audio(1.0, int(s.get_length() * hz))
	var out := PackedFloat32Array()
	var n := int(q.size() * 12000.0 / hz)
	for i in n:
		var a := int(i * hz / 12000.0)
		var soma := 0.0
		for k in 3:
			soma += q[mini(a + k, q.size() - 1)].x
		out.append(soma / 3.0)
	return out
