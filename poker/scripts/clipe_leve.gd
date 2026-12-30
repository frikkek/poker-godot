## A cópia leve de um clipe, só para viajar até os amigos: 640x360 a 15 quadros em WebP e o som em QOA (uns 13 MB por minuto; o original tem uns 120).
## O som vai todo na frente: quem recebe pode começar a assistir antes de chegar o resto.
## Arquivo: "PCV1", largura, altura, quadros por segundo, quantos quadros, taxa do som, amostras, tamanho do som, som, e cada quadro [tamanho, WebP].
extends RefCounted

const Clipe := preload("res://scripts/clipe.gd")
const TAM := Vector2i(640, 360)
const FPS := 15
const QUALIDADE := 0.42
const TAXA := 22050
const PARTES := 4


## Faz a cópia (numa linha separada; chama de volta com o caminho, ou "" se não deu).
static func faz(origem: String, destino: String, pronto: Callable) -> void:
	WorkerThreadPool.add_task(func() -> void:
		var ok := _faz(origem, destino)
		pronto.call_deferred(destino if ok else ""), false, "copia leve")


static func _faz(origem: String, destino: String) -> bool:
	var l := Clipe.Leitor.new()
	if not l.abre(origem):
		return false
	var n := maxi(1, int(l.dura() * FPS))
	var saida: Array = []
	saida.resize(n)
	var linhas: Array[Thread] = []
	for p in PARTES:   # cada linha cuida de um trecho, com o próprio leitor
		var t := Thread.new()
		t.start(_trecho.bind(origem, saida, n * p / PARTES, n * (p + 1) / PARTES), Thread.PRIORITY_LOW)
		linhas.append(t)
	var som := _som(l)
	for t in linhas:
		t.wait_to_finish()
	var a := FileAccess.open(destino, FileAccess.WRITE)
	if a == null:
		return false
	a.store_buffer("PCV1".to_ascii_buffer())
	a.store_16(TAM.x)
	a.store_16(TAM.y)
	a.store_8(FPS)
	a.store_32(n)
	a.store_32(TAXA)
	a.store_32(som[1])
	a.store_32((som[0] as PackedByteArray).size())
	a.store_buffer(som[0])
	for b in saida:
		var q: PackedByteArray = b if b != null else PackedByteArray()
		a.store_32(q.size())
		if not q.is_empty():
			a.store_buffer(q)
	var bom := a.get_error() == OK
	a.close()
	return bom


static func _trecho(origem: String, saida: Array, de: int, ate: int) -> void:
	var l := Clipe.Leitor.new()
	if not l.abre(origem):
		return
	var antes := -1
	for i in range(de, ate):
		var k := mini(int(float(i) * l.fps / FPS), l.imagens.size() - 1)
		while k > 0 and int(l.imagens[k][1]) == 0:
			k -= 1
		if k == antes:
			continue   # quadro parado: vazio repete o anterior
		antes = k
		var img := l.quadro(k)
		if img == null:
			continue
		if img.get_size() != TAM:
			img.resize(TAM.x, TAM.y, Image.INTERPOLATE_LANCZOS)
		saida[i] = img.save_webp_to_buffer(true, QUALIDADE)


## O som inteiro em 22 kHz, comprimido pelo QOA do próprio Godot (5 vezes menor).
static func _som(l: RefCounted) -> Array:
	var de: PackedByteArray = l.som().data
	var passo := float(l.taxa) / TAXA
	var n := int(de.size() / 2 / passo)
	if n < 64:
		return [PackedByteArray(), 0]
	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	var fim := de.size() / 2 - 1
	var largo := maxi(1, int(passo))
	for i in n:
		var c := int(i * passo)
		var s := 0
		for k in largo:   # média: sem chiado metálico ao baixar a taxa
			s += de.decode_s16(mini(c + k, fim) * 2)
		pcm.encode_s16(i * 2, s / largo)
	var cab := StreamPeerBuffer.new()
	cab.put_data("RIFF".to_ascii_buffer())
	cab.put_u32(36 + pcm.size())
	cab.put_data("WAVEfmt ".to_ascii_buffer())
	for v in [16]:
		cab.put_u32(v)
	cab.put_u16(1)
	cab.put_u16(1)
	cab.put_u32(TAXA)
	cab.put_u32(TAXA * 2)
	cab.put_u16(2)
	cab.put_u16(16)
	cab.put_data("data".to_ascii_buffer())
	cab.put_u32(pcm.size())
	var w := AudioStreamWAV.load_from_buffer(cab.data_array + pcm, {"compress/mode": 2, "edit/trim": false, "edit/normalize": false})
	return [w.data, n]


## Lê a cópia leve, mesmo pela metade: cresce() procura o que chegou depois. Mesmas funções do Clipe.Leitor.
## O arquivo vem de outra pessoa: tudo é conferido.
class Leitor:
	var arq: FileAccess
	var caminho := ""
	var tam := TAM
	var fps := FPS
	var taxa := TAXA
	var total := 0
	var imagens: Array = []
	var _som := []           # [posição, bytes, amostras]
	var _onde := 0
	var _mutex := Mutex.new()

	func abre(c: String) -> bool:
		caminho = c
		arq = FileAccess.open(c, FileAccess.READ)
		if arq == null or arq.get_length() < 32 or arq.get_buffer(4).get_string_from_ascii() != "PCV1":
			return false
		tam = Vector2i(arq.get_16(), arq.get_16())
		fps = arq.get_8()
		total = arq.get_32()
		taxa = arq.get_32()
		var am := arq.get_32()
		var n := arq.get_32()
		if tam.x < 16 or tam.y < 16 or tam.x > 2048 or tam.y > 2048 or fps < 1 or fps > 60 or total < 1 or total > 20000 or taxa < 8000 or taxa > 48000 or n > 20_000_000 or am > 10_000_000:
			return false
		_som = [arq.get_position(), n, am]
		_onde = arq.get_position() + n
		if arq.get_length() < _onde:
			return false          # o som ainda não chegou inteiro
		cresce()
		return true

	func cresce() -> void:
		_mutex.lock()
		var tudo := arq.get_length()
		while imagens.size() < total and _onde + 4 <= tudo:
			arq.seek(_onde)
			var n := arq.get_32()
			if n > 2_000_000 or _onde + 4 + n > tudo:
				break
			imagens.append([_onde + 4, n])
			_onde += 4 + n
		_mutex.unlock()

	func dura() -> float:
		return total / float(fps)

	func quadro(i: int) -> Image:
		_mutex.lock()
		while i > 0 and int(imagens[i][1]) == 0:
			i -= 1
		var n: int = imagens[i][1]
		var b := PackedByteArray()
		if n > 0:
			arq.seek(imagens[i][0])
			b = arq.get_buffer(n)
		_mutex.unlock()
		var img := Image.new()
		if b.size() < 32 or img.load_webp_from_buffer(b) != OK or img.get_width() > 2048 or img.get_height() > 2048:
			return null
		return img

	func som() -> AudioStreamWAV:
		var w := AudioStreamWAV.new()
		w.format = AudioStreamWAV.FORMAT_QOA
		w.mix_rate = taxa
		if not _som.is_empty() and int(_som[1]) > 0:
			_mutex.lock()
			arq.seek(_som[0])
			w.data = arq.get_buffer(_som[1])
			_mutex.unlock()
		return w


## O que o amigo mandou vira um AVI comum na pasta "Recebidos", que o Windows abre. Devagar, numa linha separada.
static func vira_avi(origem: String, destino: String, pronto: Callable) -> void:
	WorkerThreadPool.add_task(func() -> void:
		var ok := _vira(origem, destino)
		pronto.call_deferred(ok), false, "clipe recebido")


static func _vira(origem: String, destino: String) -> bool:
	var l := Leitor.new()
	if not l.abre(origem) or l.imagens.is_empty():
		return false
	var g := Clipe.Gravador.new()
	g.tam = l.tam
	g.qualidade = 0.66
	if not g.abre(destino, l.taxa):
		return false
	var w := l.som()
	var pcm := PackedVector2Array()
	if not w.data.is_empty():   # descomprime tocando em silêncio, sem alto-falante
		var p := w.instantiate_playback()
		p.start()
		var quer := int(l._som[2])
		while pcm.size() < quer:
			var b := p.mix_audio(AudioServer.get_mix_rate() / l.taxa, mini(8192, quer - pcm.size()))
			if b.is_empty():
				break
			pcm.append_array(b)
	var por := maxi(1, int(round(float(Clipe.FPS) / l.fps)))
	for i in l.imagens.size():
		while g.atraso() > 6:
			OS.delay_msec(8)
		var img := l.quadro(i) if int(l.imagens[i][1]) > 0 else null
		var a := int(float(i) * pcm.size() / l.imagens.size())
		var z := int(float(i + 1) * pcm.size() / l.imagens.size())
		if img != null:
			img.convert(Image.FORMAT_RGBA8)
		g.quadro(img.get_data() if img != null else PackedByteArray(), por, pcm.slice(a, z), PackedFloat32Array())
		if img == null:
			g.repete(por)
	g.fecha()
	g.junta()
	return not g.erro
