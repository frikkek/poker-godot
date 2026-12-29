extends SceneTree
## Atualizador: download demorado, conexão que para e arquivo que não existe.
## Precisa do servidor de teste: python ferramentas/servidor_download_teste.py (porta 8765)
const Updater := preload("res://scripts/updater.gd")
const BASE := "http://127.0.0.1:8765"
var ok := 0
var falhas := 0


func _check(cond: bool, nome: String) -> void:
	if cond:
		ok += 1
	else:
		falhas += 1
	print(("  ok   " if cond else "  FALHA ") + nome)


func _um(caminho: String, parado: float) -> Dictionary:
	var u: Node = Updater.new()
	root.add_child(u)
	u.latest = "9.9.9"
	u.limite_parado = parado
	u.pausa = 0.3
	if caminho == "/parado":
		u.tentativas = 1
	var textos: Array = []
	u.status_changed.connect(func(t): textos.append(t))
	var arq := OS.get_temp_dir().path_join("porcaria_teste%s.bin" % caminho.replace("/", "_"))
	var t0 := Time.get_ticks_msec()
	var r: Array = await u._baixar(BASE + caminho, arq)
	var seg := (Time.get_ticks_msec() - t0) / 1000.0
	var tam := FileAccess.get_size(arq) if FileAccess.file_exists(arq) else -1
	u._fail("AVISO")
	await create_timer(1.0).timeout   # nada pode escrever por cima do aviso
	DirAccess.remove_absolute(arq)
	u.queue_free()
	return {"r": r, "seg": seg, "tam": tam, "ultimo": textos[-1]}


func _initialize() -> void:
	await process_frame
	var res := {}
	var faz := func(nome: String, parado: float) -> void:
		res[nome] = await _um(nome, parado)
	faz.call("/lento", 5.0)
	faz.call("/parado", 4.0)
	faz.call("/404", 5.0)
	faz.call("/grande", 5.0)
	faz.call("/cai", 5.0)
	while res.size() < 5:
		await create_timer(0.2).timeout
	print(res)
	_check(res["/lento"].r[0] == HTTPRequest.RESULT_SUCCESS and res["/lento"].r[1] == 200, "download lento termina")
	_check(res["/lento"].seg > 32.0, "e passou dos 30 s que cortavam antes")
	_check(res["/lento"].tam == 20000000, "arquivo inteiro no disco")
	_check(res["/grande"].r[0] == HTTPRequest.RESULT_SUCCESS and res["/grande"].tam == 1080000000, "arquivo do tamanho do jogo (1 GB) chega inteiro")
	_check(res["/parado"].r[0] == HTTPRequest.RESULT_TIMEOUT, "conexão parada: desiste")
	_check(res["/parado"].seg < 12.0, "desiste logo depois do limite")
	_check(res["/404"].r[1] == 404, "arquivo que não existe: código 404")
	_check(res["/cai"].r[0] == HTTPRequest.RESULT_SUCCESS and res["/cai"].tam == 120000000, "conexão caiu duas vezes: continuou de onde parou, tamanho certo")
	for n in res:
		_check(res[n].ultimo == "AVISO", "a porcentagem não cobre o aviso final (%s)" % n)
	print("%d ok, %d falhas" % [ok, falhas])
	quit(1 if falhas else 0)
