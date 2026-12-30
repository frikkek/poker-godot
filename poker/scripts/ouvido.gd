## Ouvido do jogo: transforma o que você fala no microfone em texto, para os bichos responderem.
## Tudo no seu computador (whisper.cpp, MIT, e Vosk, Apache 2.0): o áudio não vai para a internet nem para os outros.
## Dois reconhecedores ouvem juntos: o whisper entende qualquer frase e o Vosk confere com a lista do jogo (nomes e
## pedidos, ferramentas/ouvir/lista.py), que acerta mais nas bem curtas. melhor() escolhe. Ver ferramentas/ouvir/Ouvir.cs.
## O reconhecedor vem num .zip dentro do jogo; na primeira fala ele é aberto na pasta do jogador e ligado.
## Sem Windows ou sem o .zip (projeto recém-clonado) fica desligado e o resto do jogo segue igual.
extends Node

signal ouvi(texto: String)

const ZIP := "res://assets/ouvir/ouvir.zip"
const PASTA := "user://ouvido3"
const VELHA := "user://ouvido"   # versões até a 0.20.0
# dica do whisper: os nomes que ele vai ouvir
const DICA := {"pt": "Conversa com os bichos do jogo: Juca, Vó Cida, Jubisco, Dona Cocota, Valdir, Lindalva, Pitoco, Cartolino, DJ Coaxo, Jonento, Ziriguidum, Mestre Capi, Doutor Jumêncio, Méri Lã, Barão Toicinho, Madame Felina, Comandante Bicudo, Bento, Bruna, Zeca, Tião Gambiarra, Rosa Choque, Caramelo, Seu Lagoa, guaxinim. Macaco, me segue aí, por favor.",
	"en": "Talking to the animals in the game: Juca the raccoon, Granny Cida, Jubisco, Miss Cluck, Valdir, Lindalva the sloth, Tiny, Hatley Hopper, DJ Croak, Jonento the hippo, Ziriguidum, Master Capy, Doctor Donkey, Mary Wool, Baron Bacon, Madame Felina, Commander Bill, Bento, Bruna, Zeke, Sparky Ducttape, Rocky Knockout, Caramelo, Mr. Lagoon. Monkey, follow me, please."}
# o que o whisper inventa quando só há chiado
const INVENTA := ["se inscreva", "inscreva se", "obrigado por assistir", "legendas pela", "legenda por", "amara org", "thanks for watching", "thank you for watching", "subscribe", "subtitles by", "musica de fundo"]
const VERSAO := "4"
const Lista := preload("res://scripts/ouvido_lista.gd")
const TAXA := 16000

var estado := ""          # "", "ligando", "pronto", "falhou"
var ultimo := ""          # o que entendeu por último (aparece nas Opções)
var _acc := PackedFloat32Array()
var _fila: Array[PackedByteArray] = []
var _linha: Thread
var _proc := {}
var _n := 0
var _fechando := false
var _lingua := ""
var _espera := 0.0        # segundos até fechar a frase: uma pausa curta não parte ela no meio
var _parecidas := {}


static func tem() -> bool:
	return OS.get_name() == "Windows" and FileAccess.file_exists(ZIP)


## Pedaço de voz (mono, na taxa do chat) enquanto a pessoa fala.
func junta(buf: PackedFloat32Array) -> void:
	_acc.append_array(buf)
	_espera = 0.0
	if _acc.size() > 24000 * 12:   # falando sem parar (ou música no microfone): entende por partes em vez de jogar o resto fora
		acabou(24000)


## A pessoa calou: espera mais um pouco, porque pode ser só uma respirada.
func calou() -> void:
	if not _acc.is_empty():
		_espera = 0.4


func _process(delta: float) -> void:
	if _espera > 0.0:
		_espera -= delta
		if _espera <= 0.0:
			acabou(24000)


## A pessoa parou de falar: manda a fala para o reconhecedor.
func acabou(taxa: int) -> void:
	var s := _acc
	_acc = PackedFloat32Array()
	if _lingua != "" and _lingua != Settings.idioma:   # mudou a língua do jogo: liga o outro reconhecedor
		desliga()
	if s.size() < taxa * 0.3 or estado == "falhou" or not tem():
		return
	if _fila.size() < 6:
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
	_lingua = Settings.idioma
	_parecidas = Lista.PARECIDAS_EN if _lingua == "en" else Lista.PARECIDAS
	_linha = Thread.new()
	_linha.start(_trabalha)


## Na thread: abre o .zip (só na primeira vez), liga o reconhecedor e fica lendo as respostas.
func _trabalha() -> void:
	if not _instala():
		_diz.call_deferred("ERRO|instalar")
		return
	var p := OS.execute_with_pipe(ProjectSettings.globalize_path(PASTA + "/ouvir.exe"), ["en" if _lingua == "en" else "pt"])
	if p.is_empty():
		_diz.call_deferred("ERRO|abrir")
		return
	_proc = p
	var io: FileAccess = p.stdio
	io.store_string(JSON.stringify((Lista.EN if _lingua == "en" else Lista.PT).split("|")) + "\n" + DICA["en" if _lingua == "en" else "pt"] + "\n")
	io.flush()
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
	if OS.has_feature("template"):   # o jogo exportado joga fora o reconhecedor velho (uns 100 MB)
		_apaga(VELHA)
	return true


static func _apaga(pasta: String) -> void:
	for f in DirAccess.get_files_at(pasta):
		DirAccess.remove_absolute(pasta + "/" + f)
	for d in DirAccess.get_directories_at(pasta):
		_apaga(pasta + "/" + d)
	DirAccess.remove_absolute(pasta)


func _diz(l: String) -> void:
	if l.begins_with("PRONTO"):
		estado = "pronto"
		_manda()
	elif l.begins_with("OUVI|"):
		var t := melhor(l.trim_prefix("OUVI|"), _parecidas, _lingua)
		if t != "":
			ultimo = t
			ouvi.emit(t)
	elif l.begins_with("ERRO"):
		push_warning("Reconhecimento de voz desligado: " + l)
		estado = "falhou"
		_fila.clear()


## "frase|leitura com a lista (json)" → a melhor das duas: a que o jogo entende mais (nome do bicho e pedido).
static func melhor(l: String, parecidas: Dictionary, lingua: String) -> String:
	var Conversa: GDScript = load("res://scripts/conversa.gd")
	var k := l.find("|")
	var livre := (l if k < 0 else l.left(k)).strip_edges()
	var limpo: String = Conversa.limpa(livre)
	for x: String in INVENTA:
		if (" " + x) in limpo:
			return ""
	var j: Variant = JSON.parse_string(l.substr(k + 1)) if k >= 0 else null
	if not j is Dictionary:
		return livre
	var certas := PackedStringArray()
	var soma := 0.0
	for w in (j as Dictionary).get("result", []):
		if w.word != "[unk]" and float(w.conf) >= 0.4:
			certas.append(w.word)
			soma += float(w.conf)
	var n := limpo.split(" ", false).size()
	if certas.is_empty():   # uma ou duas palavras que o outro nem escutou: é chiado
		return livre if n > 2 else ""
	# uma frase comprida que a lista mal reconhece é conversa entre amigos, não pedido
	if n == 0 or soma / certas.size() < 0.6 or n > certas.size() + 2:
		return livre
	var lista := " " + " ".join(certas) + " "
	for p: String in parecidas:
		lista = lista.replace(" " + p + " ", " " + parecidas[p] + " ")
	var notas: Array = [livre, lista.strip_edges()].map(func(t):
		var e: Array = Conversa.entende(t, lingua)
		return int(e[0] != "") + int(e[1] != ""))
	return livre if notas[0] >= notas[1] else lista.strip_edges()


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
