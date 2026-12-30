## Correio de arquivos entre amigos: fotos e clipes. Vai aos poucos, por um canal separado, para não travar a voz nem o jogo.
## O amigo manda para o host e o host repassa. Mora dentro do "Net" (autoload), então trocar de sala não interrompe.
## Nada do que chega é executado: só imagem .png/.jpg e vídeo leve do jogo (clipe_leve.gd), com nome escolhido por este PC e tamanho limitado.
extends Node

signal chegou(chave: String, arquivo: String, autor: int, tipo: String, dados: Array)
signal andou(chave: String, quanto: float)          # recebendo: 0 a 1
signal enviado(chave: String, para: int, quanto: float)
signal falhou(chave: String)

const PEDACO := 8000                                 # pequeno: a voz não fica esperando um pedação passar
const JANELA := 60                                   # no máximo tantos pedaços no ar antes de esperar o "recebi" (quem manda é o freio, em _recebi)
const DEMORA := 0.22                                 # se a volta demorar mais que isto além do normal, a internet encheu: manda menos
const RITMO := 3_000_000.0                           # bytes por segundo, somando todos os amigos
const TIPOS := {"foto": ["png", 25_000_000], "video": ["pcv", 60_000_000]}

var _indo: Array = []        # {chave, arq, tam, para, i, conf, n}
var _vindo := {}             # "de/chave" → {arq, caminho, tam, tem, tipo, autor, para, dados}
var _cota := 0.0
var _lixo: Array = []        # sobras para apagar quando ninguém mais estiver lendo
var _lixo_t := 0.0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(_tmp())
	for f in DirAccess.get_files_at(_tmp()):   # sobras de uma conexão que caiu
		if f.ends_with(".part") and Time.get_unix_time_from_system() - FileAccess.get_modified_time(_tmp().path_join(f)) > 86400:
			DirAccess.remove_absolute(_tmp().path_join(f))


static func _tmp() -> String:
	return ProjectSettings.globalize_path("user://correio")


func _eu() -> int:
	return multiplayer.get_unique_id()


## Manda um arquivo. para = ids dos amigos ([] = todos). Devolve a chave (vazia = não deu).
func manda(arquivo: String, para: Array, tipo: String, dados := []) -> String:
	if Net.mode == Net.Mode.SOLO or not TIPOS.has(tipo):
		return ""
	var a := FileAccess.open(arquivo, FileAccess.READ)
	if a == null or a.get_length() > TIPOS[tipo][1]:
		return ""
	var tam := a.get_length()
	a.close()
	var chave := "%d_%08x" % [_eu(), randi()]
	if Net.is_client():
		_envia(1, chave, arquivo, tam, tipo, para, _eu(), dados)
	else:
		for id in _destinos(para, _eu()):
			_envia(id, chave, arquivo, tam, tipo, para, _eu(), dados)
	return chave


func _destinos(para: Array, autor: int) -> Array:
	return Net.members.keys().filter(func(id): return id != autor and (para.is_empty() or id in para))


func _envia(id: int, chave: String, arquivo: String, tam: int, tipo: String, para: Array, autor: int, dados: Array) -> void:
	var a := FileAccess.open(arquivo, FileAccess.READ)
	if a == null:
		return
	_indo.append({"chave": chave, "arq": a, "tam": tam, "para": id, "i": 0, "conf": 0, "ms": Time.get_ticks_msec(), "n": ceili(float(tam) / PEDACO),
		"jan": 12.0, "mal": 0.0, "foi": {}, "base": INF})
	_oferta.rpc_id(id, chave, tam, tipo, para, autor, dados)


func mandando(chave := "") -> bool:
	return _indo.any(func(e): return chave == "" or e.chave == chave)


## Arquivo que ainda está chegando (para começar a ver antes do fim), ou "".
func pela_metade(chave: String) -> String:
	return _vindo[chave].caminho if _vindo.has(chave) else ""


func _process(delta: float) -> void:
	_lixo_t += delta
	if _lixo_t > 5.0:
		_lixo_t = 0.0
		for c in _lixo.duplicate():
			if not _indo.any(func(e): return e.arq.get_path_absolute() == c) and (not FileAccess.file_exists(c) or DirAccess.remove_absolute(c) == OK):
				_lixo.erase(c)
	if not _vindo.is_empty():   # quem mandava saiu no meio
		var ligados := multiplayer.get_peers() if Net.mode != Net.Mode.SOLO else PackedInt32Array()
		for k in _vindo.keys():
			if not ligados.has(_vindo[k].de) or Time.get_ticks_msec() - int(_vindo[k].ms) > 40000:
				_vindo[k].arq.close()
				_lixo.append(_vindo[k].caminho)
				_vindo.erase(k)
				_indo = _indo.filter(func(e): return e.chave != k)   # o que eu repassava pela metade também acaba
				falhou.emit(k)
	if _indo.is_empty():
		return
	if Net.mode == Net.Mode.SOLO:
		_indo.clear()
		return
	var vivos := multiplayer.get_peers()
	for e in _indo.duplicate():
		if e.conf >= e.n:
			_indo.erase(e)
		elif not vivos.has(e.para) or Time.get_ticks_msec() - int(e.ms) > 30000:   # o amigo saiu ou travou
			_indo.erase(e)
			enviado.emit(e.chave, e.para, -1.0)
	_cota = minf(_cota + RITMO * delta, RITMO * 0.1)
	var foi := true
	while _cota > 0.0 and foi:   # um pedaço para cada um, em rodízio
		foi = false
		for e in _indo:
			if e.i < e.n and e.i - e.conf < int(e.jan) and _cota > 0.0 and (not _vindo.has(e.chave) or e.i < int(_vindo[e.chave].i)):
				e.foi[e.i] = Time.get_ticks_msec()
				e.arq.seek(e.i * PEDACO)
				var b: PackedByteArray = e.arq.get_buffer(mini(PEDACO, e.tam - e.i * PEDACO))
				_pedaco.rpc_id(e.para, e.chave, e.i, b)
				e.i += 1
				_cota -= b.size()
				foi = true


@rpc("any_peer", "reliable", "call_remote", 3)
func _oferta(chave: String, tam: int, tipo: String, para: Array, autor: int, dados: Array) -> void:
	var de := multiplayer.get_remote_sender_id()
	if Net.is_host():
		if not Net.members.has(de):
			return
		autor = de   # ninguém manda em nome de outro
	elif de != 1:
		return
	if not TIPOS.has(tipo) or tam <= 0 or tam > TIPOS[tipo][1] or chave.length() > 24 or not chave.is_valid_filename() or para.size() > 12 or dados.size() > 4:
		return
	if _vindo.size() >= 6 or _vindo.has(chave):
		return
	var c := _tmp().path_join("%s_%d.part" % [chave, _eu()])
	var a := FileAccess.open(c, FileAccess.WRITE)
	if a == null:
		return
	_vindo[chave] = {"de": de, "arq": a, "caminho": c, "tam": tam, "tem": 0, "i": 0, "tipo": tipo, "autor": autor, "para": para, "dados": dados, "ms": Time.get_ticks_msec()}
	if Net.is_host():   # repassa enquanto recebe: não espera o arquivo inteiro para começar
		for id in _destinos(para, autor):
			_envia(id, chave, c, tam, tipo, para, autor, dados)


@rpc("any_peer", "reliable", "call_remote", 3)
func _pedaco(chave: String, i: int, b: PackedByteArray) -> void:
	var de := multiplayer.get_remote_sender_id()
	var v: Dictionary = _vindo.get(chave, {})
	if v.is_empty() or v.de != de or i != v.i or b.is_empty() or b.size() > PEDACO or v.tem + b.size() > v.tam:
		return
	v.arq.store_buffer(b)
	v.arq.flush()
	v.ms = Time.get_ticks_msec()
	v.i += 1
	v.tem += b.size()
	_recebi.rpc_id(de, chave, v.i)
	if v.i % 16 == 0:
		andou.emit(chave, float(v.tem) / v.tam)
	if v.tem >= v.tam:
		v.arq.close()
		_vindo.erase(chave)
		_completo(chave, v)


@rpc("any_peer", "reliable", "call_remote", 3)
func _recebi(chave: String, n: int) -> void:
	var de := multiplayer.get_remote_sender_id()
	for e in _indo:
		if e.chave == chave and e.para == de and n > e.conf and n <= e.i:
			e.conf = n
			e.ms = Time.get_ticks_msec()
			if e.foi.has(n - 1):   # freio: a volta demorou mais que o normal = a internet encheu, e a voz sofreria junto
				var volta := (Time.get_ticks_msec() - int(e.foi[n - 1])) / 1000.0
				e.foi.erase(n - 1)
				e.base = minf(e.base * 1.002, volta)
				e.mal = lerpf(e.mal, 1.0 if volta > e.base + DEMORA else 0.0, 0.06)   # um pacote perdido atrasa alguns; internet cheia atrasa todos
				e.jan = clampf(e.jan * 0.97 if e.mal > 0.75 else e.jan + 0.4, 6.0, JANELA)
			if n % 16 == 0 or n == e.n:
				enviado.emit(chave, de, float(n) / e.n)


func _completo(chave: String, v: Dictionary) -> void:
	var meu: bool = (v.para as Array).is_empty() or _eu() in v.para
	var final := ""
	if meu and v.tipo == "video":   # quem está vendo pode estar lendo: fica onde está, e o tv_clipes guarda um AVI na pasta
		final = v.caminho
	elif meu:
		final = Settings.fotos.pasta_de("Recebidos").path_join(_nome(v, chave))
		if DirAccess.copy_absolute(v.caminho, final) != OK:
			falhou.emit(chave)
			return
	if final != v.caminho:
		_lixo.append(v.caminho)
	if meu:
		chegou.emit(chave, final, v.autor, v.tipo, v.dados)


## Já não preciso deste arquivo temporário.
func joga_fora(c: String) -> void:
	if c.begins_with(_tmp()):
		_lixo.append(c)


func _nome(v: Dictionary, chave: String) -> String:
	var d := Time.get_datetime_dict_from_system()
	return "%s_%04d-%02d-%02d_%02dh%02dm%02ds_%s.%s" % ["foto", d.year, d.month, d.day, d.hour, d.minute, d.second, chave.right(4), "png"]
