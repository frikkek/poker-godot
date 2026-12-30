## Clipes de vídeo do jogo: AVI comum (quadros JPEG + som PCM), que o Windows e o VLC abrem direto. Grava e lê.
## A gravação roda numa linha separada: o jogo só entrega os quadros crus e o som.
extends RefCounted

const TAM := Vector2i(854, 480)
const FPS := 30
const QUALIDADE := 0.64     # com 0,78 um minuto passava de 120 MB e na TV ninguém via a diferença


class Gravador:
	var arq: FileAccess
	var tam := TAM
	var qualidade := QUALIDADE
	var taxa := 44100
	var quadros := 0            # quadros já escritos
	var amostras := 0           # amostras de som já escritas
	var erro := false
	var _fila: Array = []       # [bytes RGBA, vezes, som PCM]
	var _mutex := Mutex.new()
	var _sinal := Semaphore.new()
	var _linha := Thread.new()
	var _acaba := false
	var _indice := StreamPeerBuffer.new()
	var _movi := 0
	var _maior := 0
	var _voz := PackedFloat32Array()

	func abre(caminho: String, hz: int) -> bool:
		arq = FileAccess.open(caminho, FileAccess.WRITE)
		if arq == null:
			return false
		taxa = hz
		_cabeca()
		_linha.start(_roda)
		return true

	## Entrega um quadro ("vezes" = quantos quadros de 1/30 s ele cobre), o som do jogo e a voz do microfone nesse tempo.
	func quadro(rgba: PackedByteArray, vezes: int, som: PackedVector2Array, voz: PackedFloat32Array) -> void:
		_mutex.lock()
		_fila.append([rgba, vezes, som, voz])
		_mutex.unlock()
		_sinal.post()

	func repete(vezes: int) -> void:
		_mutex.lock()
		_fila.append([PackedByteArray(), vezes, PackedVector2Array(), PackedFloat32Array(), true])
		_mutex.unlock()
		_sinal.post()

	func atraso() -> int:
		_mutex.lock()
		var n := _fila.size()
		_mutex.unlock()
		return n

	func fecha() -> void:
		_acaba = true
		_sinal.post()

	func pronto() -> bool:
		return not _linha.is_alive()

	func junta() -> void:
		if _linha.is_started():
			_linha.wait_to_finish()

	func _roda() -> void:
		while true:
			_sinal.wait()
			_mutex.lock()
			var q: Variant = _fila.pop_front() if not _fila.is_empty() else null
			_mutex.unlock()
			if q == null:
				if _acaba:
					break
				continue
			var som: PackedVector2Array = q[2]
			if not som.is_empty():
				var pcm := PackedByteArray()
				pcm.resize(som.size() * 2)
				_voz.append_array(q[3])
				var tem := mini(_voz.size(), som.size())
				for i in som.size():
					var a := (som[i].x + som[i].y) * 0.5 + (_voz[i] if i < tem else 0.0)
					pcm.encode_s16(i * 2, int(clampf(a, -1.0, 1.0) * 32767.0))
				_voz = _voz.slice(maxi(tem, _voz.size() - taxa / 5))   # (a voz nunca fica mais de 0,2 s para trás)
				_pedaco("01wb", pcm)
				amostras += som.size()
			if q.size() > 4:   # quadro igual ao anterior
				for _i in int(q[1]):
					_pedaco("00dc", PackedByteArray())
					quadros += 1
			elif not (q[0] as PackedByteArray).is_empty():
				var img := Image.create_from_data(tam.x, tam.y, false, Image.FORMAT_RGBA8, q[0])
				img.convert(Image.FORMAT_RGB8)
				_pedaco("00dc", img.save_jpg_to_buffer(qualidade))
				quadros += 1
				for _i in int(q[1]) - 1:   # o jogo engasgou: o quadro anterior continua na tela
					_pedaco("00dc", PackedByteArray())
					quadros += 1
		_termina()

	func _pedaco(id: String, d: PackedByteArray) -> void:
		_indice.put_data(id.to_ascii_buffer())
		_indice.put_u32(0x10)
		_indice.put_u32(arq.get_position() - _movi)
		_indice.put_u32(d.size())
		_maior = maxi(_maior, d.size())
		arq.store_buffer(id.to_ascii_buffer())
		arq.store_32(d.size())
		if not d.is_empty():
			arq.store_buffer(d)
			if d.size() % 2 == 1:
				arq.store_8(0)
		if arq.get_error() != OK:
			erro = true

	func _cabeca() -> void:
		var b := StreamPeerBuffer.new()
		var t := func(s: String): b.put_data(s.to_ascii_buffer())
		var n := func(l: Array):
			for v in l: b.put_u32(v)
		t.call("RIFF"); n.call([arq.get_length()]); t.call("AVI LIST")
		n.call([4 + 64 + (12 + 64 + 48) + (12 + 64 + 24)]); t.call("hdrlavih")
		n.call([56, 1000000 / FPS, _maior * FPS, 0, 0x110, quadros, 0, 2, _maior, tam.x, tam.y, 0, 0, 0, 0])
		t.call("LIST"); n.call([4 + 64 + 48]); t.call("strlstrh"); n.call([56]); t.call("vidsMJPG")
		n.call([0, 0, 0, 1, FPS, 0, quadros, _maior, 0xFFFFFFFF, 0]); b.put_u16(0); b.put_u16(0); b.put_u16(tam.x); b.put_u16(tam.y)
		t.call("strf"); n.call([40, 40, tam.x, tam.y]); b.put_u16(1); b.put_u16(24); t.call("MJPG"); n.call([tam.x * tam.y * 3, 0, 0, 0, 0])
		t.call("LIST"); n.call([4 + 64 + 24]); t.call("strlstrh"); n.call([56]); t.call("auds")
		n.call([0, 0, 0, 0, 1, taxa, 0, amostras, taxa * 2, 0xFFFFFFFF, 2, 0, 0])
		t.call("strf"); n.call([16]); b.put_u16(1); b.put_u16(1); n.call([taxa, taxa * 2]); b.put_u16(2); b.put_u16(16)
		t.call("LIST"); n.call([0]); t.call("movi")
		arq.seek(0)
		arq.store_buffer(b.data_array)
		_movi = b.data_array.size() - 4

	func _termina() -> void:
		var fim := arq.get_position()
		arq.store_buffer("idx1".to_ascii_buffer())
		arq.store_32(_indice.data_array.size())
		arq.store_buffer(_indice.data_array)
		var total := arq.get_position()
		_cabeca()
		arq.seek(4)
		arq.store_32(total - 8)
		arq.seek(_movi - 4)
		arq.store_32(fim - _movi)
		erro = erro or arq.get_error() != OK
		arq.close()


## Lê um clipe gravado pelo jogo. Confere tudo: o arquivo pode ter vindo de outra pessoa.
class Leitor:
	var arq: FileAccess
	var taxa := 44100
	var fps := FPS
	var imagens: Array = []     # [posição, tamanho] de cada quadro (tamanho 0 = repete o anterior)
	var sons: Array = []        # [posição, tamanho, amostra em que começa]
	var amostras := 0

	func abre(caminho: String) -> bool:
		arq = FileAccess.open(caminho, FileAccess.READ)
		if arq == null or arq.get_length() < 300 or arq.get_length() > 600_000_000:
			return false
		var tudo := arq.get_length()
		if arq.get_buffer(4).get_string_from_ascii() != "RIFF":
			return false
		arq.seek(8)
		if arq.get_buffer(4).get_string_from_ascii() != "AVI ":
			return false
		var auds := false
		while arq.get_position() + 8 <= tudo:
			var id := arq.get_buffer(4).get_string_from_ascii()
			var n := arq.get_32()
			var p := arq.get_position()
			if p + n > tudo:
				break   # arquivo cortado no meio: fica o que deu para ler
			match id:
				"LIST":
					arq.seek(p + 4)   # entra na lista
					continue
				"strh":
					auds = arq.get_buffer(4).get_string_from_ascii() == "auds"
				"strf":
					if auds and n >= 16:
						if arq.get_16() != 1 or arq.get_16() != 1:
							return false
						taxa = clampi(arq.get_32(), 8000, 96000)
				"00dc":
					imagens.append([p, n])
				"01wb":
					sons.append([p, n, amostras])
					amostras += n / 2
				"idx1":
					break
			arq.seek(p + n + n % 2)
		return not imagens.is_empty()

	func dura() -> float:
		return imagens.size() / float(fps)

	func quadro(i: int) -> Image:
		while i > 0 and int(imagens[i][1]) == 0:
			i -= 1
		var n: int = imagens[i][1]
		if n <= 0 or n > 3_000_000:
			return null
		arq.seek(imagens[i][0])
		var img := Image.new()
		if img.load_jpg_from_buffer(arq.get_buffer(n)) != OK or img.get_width() > 2048 or img.get_height() > 2048:
			return null
		return img

	## Som inteiro (1 canal, 16 bits).
	func som() -> AudioStreamWAV:
		var b := PackedByteArray()
		for s in sons:
			arq.seek(s[0])
			b.append_array(arq.get_buffer(s[1]))
		var w := AudioStreamWAV.new()
		w.format = AudioStreamWAV.FORMAT_16_BITS
		w.mix_rate = taxa
		w.data = b
		return w
