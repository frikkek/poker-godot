## O que chega pela internet chega fora de ritmo. Cada posição viaja com a hora em que foi tirada; aqui essa hora vira hora
## deste PC, e quem desenha mostra o passado bem recente ("atraso"), sempre com duas posições para ligar. Com conexão boa o
## atraso é pequeno; se a conexão treme ele cresce sozinho, e volta a diminuir devagar quando ela melhora.
extends RefCounted

const MIN := 0.07
const MAX := 0.35
const PREVE := 0.12          # sem notícia, segue em frente este tanto (segundos) antes de parar

var atraso := 0.1
var passo := 0.06            # de quanto em quanto tempo chega notícia
var _ult := -1               # última hora dele (ms, sem dar a volta)
var _dif := INF              # diferença entre o meu relógio e o dele, na viagem mais rápida
var _treme := 0.0
var _fila: Array = []        # [hora daqui, posição, giro]


static func agora_ms() -> int:
	return Time.get_ticks_msec() & 65535


## Hora daqui em que a notícia foi tirada, ou -1.0 se é repetida ou velha.
func hora(ms: int, agora: float) -> float:
	if _ult < 0:
		_ult = ms
	else:
		var d := wrapi(ms - _ult, -32768, 32768)
		if d <= 0 and d > -2000:
			return -1.0
		if d < 0 or d > 3000:     # recomeçou, ou ficou muito tempo calado
			_dif = INF
			_fila.clear()
		else:
			passo = lerpf(passo, clampf(d / 1000.0, 0.02, 0.2), 0.05)
		_ult += d
	var dif := agora - _ult / 1000.0
	if dif < _dif:
		_dif = dif
	else:
		_dif += minf(dif - _dif, 0.0004)     # os relógios dos dois PCs não andam iguais
	var tarde := minf(dif - _dif, 0.4)
	_treme = tarde if tarde > _treme else lerpf(_treme, tarde, 0.012)
	return _ult / 1000.0 + _dif


func anda(delta: float) -> void:
	var quer := clampf(passo * 1.15 + _treme + 0.012, MIN, MAX)
	atraso = move_toward(atraso, quer, delta * (0.25 if quer > atraso else 0.03))


func limpa() -> void:
	_fila.clear()


# ------------------------------------------------ posição e giro (salão); a arena tem a fila dela

func guarda(ms: int, agora: float, p: Vector3, giro: float) -> void:
	var h := hora(ms, agora)
	if h < 0.0:
		return
	if not _fila.is_empty() and (_fila[-1][1] as Vector3).distance_to(p) > 3.0:   # foi levado para outro lugar: não atravessa a casa voando
		_fila.clear()
	_fila.append([h, p, giro])
	if _fila.size() > 24:
		_fila.pop_front()


## [posição, giro] para desenhar agora; vazio se ainda não chegou nada.
func onde(agora: float, delta: float) -> Array:
	anda(delta)
	if _fila.is_empty():
		return []
	var h := agora - atraso
	while _fila.size() > 2 and float(_fila[1][0]) <= h:
		_fila.pop_front()
	var a: Array = _fila[0]
	if _fila.size() == 1:
		return [a[1], a[2]]
	var b: Array = _fila[1]
	var f := (h - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.001)
	return [(a[1] as Vector3).lerp(b[1], limita(f, a[0], b[0])), lerp_angle(a[2], b[2], clampf(f, 0.0, 1.0))]


## Passou da última notícia: segue no mesmo rumo só um pouquinho.
static func limita(f: float, ha: float, hb: float) -> float:
	return clampf(f, 0.0, 1.0 + PREVE / maxf(hb - ha, 0.02) if hb - ha < 0.25 else 1.0)
