## Ouvido do jogo: transforma o que você fala no microfone em texto, para os bichos responderem.
## Tudo no seu computador (Vosk, Apache 2.0): o áudio não vai para a internet nem para os outros jogadores.
## O reconhecedor vem num .zip dentro do jogo; na primeira fala ele é aberto na pasta do jogador e ligado.
## Sem Windows ou sem o .zip (projeto recém-clonado) fica desligado e o resto do jogo segue igual.
extends Node

signal ouvi(texto: String)

const ZIP := "res://assets/ouvir/ouvir.zip"
const PASTA := "user://ouvido"
const VERSAO := "1"
const TAXA := 16000

var estado := ""          # "", "ligando", "pronto", "falhou"
var ultimo := ""          # o que entendeu por último (aparece nas Opções)
var _acc := PackedFloat32Array()
var _fila: Array[PackedByteArray] = []
var _linha: Thread
var _proc := {}
var _n := 0
var _fechando := false


static func tem() -> bool:
	return OS.get_name() == "Windows" and FileAccess.file_exists(ZIP)


## Pedaço de voz (mono, na taxa do chat) enquanto a pessoa fala.
func junta(buf: PackedFloat32Array) -> void:
	if _acc.size() < 24000 * 8:   # no máximo 8 segundos por fala
		_acc.append_array(buf)


## A pessoa parou de falar: manda a fala para o reconhecedor.
func acabou(taxa: int) -> void:
	var s := _acc
	_acc = PackedFloat32Array()
	if s.size() < taxa * 0.3 or estado == "falhou" or not tem():
		return
	if _fila.size() < 3:
		_fila.append(pcm(s, taxa))
	if estado == "":
		_liga()
	elif estado == "pronto":
		_manda()


## Para 16 kHz, 16 bits, com um silenciozinho nas pontas (o reconhecedor precisa dele).
static func pcm(s: PackedFloat32Array, taxa: int) -> PackedByteArray:
	var n := int(float(s.size()) * TAXA / taxa)
	var folga := TAXA / 4
	var out := PackedByteArray()
	out.resize((n + folga * 2) * 2)
	for i in n:
		var x := float(i) * taxa / TAXA
		var k := int(x)
		var v := lerpf(s[k], s[mini(k + 1, s.size() - 1)], x - k)
		out.encode_s16((i + folga) * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
	return out


func _manda() -> void:
	while not _fila.is_empty():
		_n = (_n + 1) % 8
		var arq := PASTA + "/fala%d.pcm" % _n
		var f := FileAccess.open(arq, FileAccess.WRITE)
		if f == null:
			_fila.clear()
			return
		f.store_buffer(_fila.pop_front())
		f.close()
		var io: FileAccess = _proc.stdio
		io.store_string(ProjectSettings.globalize_path(arq) + "\n")
		io.flush()


func _liga() -> void:
	estado = "ligando"
	_linha = Thread.new()
	_linha.start(_trabalha)


## Na thread: abre o .zip (só na primeira vez), liga o reconhecedor e fica lendo as respostas.
func _trabalha() -> void:
	if not _instala():
		_diz.call_deferred("ERRO|instalar")
		return
	var p := OS.execute_with_pipe(ProjectSettings.globalize_path(PASTA + "/ouvir.exe"), [])
	if p.is_empty():
		_diz.call_deferred("ERRO|abrir")
		return
	_proc = p
	var io: FileAccess = p.stdio
	while not _fechando:
		var l := io.get_line()
		if l != "":
			_diz.call_deferred(l)
		elif not OS.is_process_running(p.pid):
			break
		else:
			OS.delay_msec(20)
	if not _fechando:
		_diz.call_deferred("ERRO|fechou")


static func _instala() -> bool:
	var marca := PASTA + "/versao.txt"
	if FileAccess.get_file_as_string(marca).strip_edges() == VERSAO and FileAccess.file_exists(PASTA + "/ouvir.exe"):
		return true
	var z := ZIPReader.new()
	if z.open(ZIP) != OK:
		return false
	for nome in z.get_files():
		var alvo := PASTA + "/" + nome
		DirAccess.make_dir_recursive_absolute(alvo.get_base_dir())
		var f := FileAccess.open(alvo, FileAccess.WRITE)
		if f == null:
			return false
		f.store_buffer(z.read_file(nome))
		f.close()
	z.close()
	var m := FileAccess.open(marca, FileAccess.WRITE)
	if m == null:
		return false
	m.store_string(VERSAO)
	return true


func _diz(l: String) -> void:
	if l == "PRONTO":
		estado = "pronto"
		_manda()
	elif l.begins_with("OUVI|"):
		var t := l.trim_prefix("OUVI|").strip_edges()
		if t != "":
			ultimo = t
			ouvi.emit(t)
	elif l.begins_with("ERRO"):
		push_warning("Reconhecimento de voz desligado: " + l)
		estado = "falhou"
		_fila.clear()


func desliga() -> void:
	_fechando = true
	if _proc.has("pid") and OS.is_process_running(_proc.pid):
		OS.kill(_proc.pid)   # só o reconhecedor que este jogo abriu
	if _linha != null and _linha.is_started():
		_linha.wait_to_finish()
	_linha = null
	_proc = {}
	_fila.clear()
	_acc.clear()
	estado = ""
	_fechando = false


func _exit_tree() -> void:
	desliga()
