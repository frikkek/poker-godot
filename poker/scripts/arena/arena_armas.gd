## Armas da arena (mata-mata e, depois, as ondas de esqueletos): só dados. Dano de cartum, nomes nossos.
extends RefCounted


const DUPLAS := ["pistola", "grampeador"]


static func capacidade(tipo: String, pares: Array) -> int:
	return int(ARMAS[tipo].pente) * (2 if tipo in pares and tipo in DUPLAS else 1)


static func intervalo(tipo: String, pares: Array) -> float:
	return float(ARMAS[tipo].cad) * (0.65 if tipo in pares and tipo in DUPLAS else 1.0)


static func tempo_recarga(tipo: String, pente: int, reserva: int, pares: Array = []) -> float:
	if tipo in pares and tipo in DUPLAS:
		return float(ARMAS[tipo].recarga) * 1.35
	if tipo == "escopeta" and (pente == 1 or reserva == 1):
		return 1.0
	return float(ARMAS[tipo].recarga)


## dano no corpo; cabeca = vezes; cad = segundos entre tiros; pente/reserva; recarga em s; abre = desvio em graus (quadril, mirando);
## coice em graus; alcance em m (depois dele o dano cai até a metade); bagos por tiro; auto = segurar atira; zoom = fov mirando; peso = vezes a velocidade
const ARMAS := {
	"pistola": {"nome": "Revólver", "dano": 34, "cabeca": 2.0, "cad": 0.32, "pente": 6, "reserva": 36, "recarga": 2.1, "abre": [1.2, 0.1], "coice": 2.2, "alcance": 28.0, "bagos": 1, "auto": false, "zoom": 55.0, "peso": 1.0},
	"costureira": {"nome": "Costureira", "dano": 17, "cabeca": 1.5, "cad": 0.085, "pente": 32, "reserva": 128, "recarga": 2.0, "abre": [2.2, 0.45], "coice": 0.75, "alcance": 18.0, "bagos": 1, "auto": true, "zoom": 58.0, "peso": 0.97},
	"escopeta": {"nome": "Escopeta", "dano": 13, "cabeca": 1.3, "cad": 0.42, "pente": 2, "reserva": 24, "recarga": 1.5, "abre": [5.5, 4.0], "coice": 5.0, "alcance": 9.0, "bagos": 9, "auto": false, "zoom": 60.0, "peso": 0.94},
	"fuzil": {"nome": "Lenhador", "dano": 27, "cabeca": 1.8, "cad": 0.13, "pente": 24, "reserva": 96, "recarga": 2.7, "abre": [1.7, 0.12], "coice": 1.15, "alcance": 45.0, "bagos": 1, "auto": true, "zoom": 48.0, "peso": 0.93},
	"olheiro": {"nome": "Olheiro", "dano": 85, "cabeca": 2.0, "cad": 1.45, "pente": 5, "reserva": 20, "recarga": 3.6, "abre": [6.0, 0.0], "coice": 5.5, "alcance": 200.0, "bagos": 1, "auto": false, "zoom": 16.0, "peso": 0.88},
	"torradeira": {"nome": "Torradeira", "dano": 95, "cabeca": 1.5, "cad": 0.4, "pente": 2, "reserva": 28, "recarga": 2.2, "abre": [2.0, 0.3], "coice": 3.6, "alcance": 26.0, "bagos": 1, "auto": false, "zoom": 56.0, "peso": 0.95},
	"grampeador": {"nome": "Grampeador", "dano": 26, "cabeca": 1.7, "cad": 0.13, "pente": 34, "reserva": 136, "recarga": 2.3, "abre": [1.8, 0.25], "coice": 1.0, "alcance": 24.0, "bagos": 1, "auto": true, "zoom": 56.0, "peso": 0.98},
	"batedeira": {"nome": "Batedeira", "dano": 14, "cabeca": 1.4, "cad": 0.06, "pente": 70, "reserva": 280, "recarga": 2.6, "abre": [2.8, 1.1], "coice": 0.5, "alcance": 15.0, "bagos": 1, "auto": true, "zoom": 60.0, "peso": 0.92},
	"frigideira": {"nome": "Frigideira", "dano": 55, "cabeca": 1.0, "cad": 0.65, "pente": 0, "reserva": 0, "recarga": 0.0, "abre": [0.0, 0.0], "coice": 0.0, "alcance": 1.9, "bagos": 1, "auto": true, "zoom": 70.0, "peso": 1.06}}
## Recuo: a bala sai reta, bem onde a mira está; quem mexe é a mira. Segurando o gatilho ela anda sempre pelo mesmo caminho
## (graus somados desde o primeiro tiro: lado, altura), e dá para aprender a segurar puxando o mouse ao contrário.
## Soltou, volta sozinha. "firma" = segundos sem atirar até começar a voltar.
const RECUO := {
	"pistola": {"firma": 0.2, "caminho": [Vector2(0.1, 2.3), Vector2(-0.3, 4.4), Vector2(0.4, 6.2), Vector2(-0.4, 7.6), Vector2(0.5, 8.6), Vector2(0, 9.3)]},
	"escopeta": {"firma": 0.16, "caminho": [Vector2(0.5, 5.2), Vector2(-0.5, 9.0)]},
	"torradeira": {"firma": 0.18, "caminho": [Vector2(0.3, 3.6), Vector2(-0.3, 6.4)]},
	"grampeador": {"firma": 0.13, "caminho": [Vector2(0.05, 0.5), Vector2(-0.1, 1.2), Vector2(0.15, 2.0), Vector2(-0.2, 2.7), Vector2(0.3, 3.3), Vector2(-0.35, 3.8), Vector2(0.45, 4.2), Vector2(-0.5, 4.5), Vector2(0.55, 4.7), Vector2(-0.55, 4.85), Vector2(0.55, 4.95), Vector2(-0.55, 5.0)]},
	"batedeira": {"firma": 0.12, "caminho": [Vector2(0.15, 0.2), Vector2(0.4, 0.5), Vector2(0.7, 0.9), Vector2(0.9, 1.4), Vector2(0.95, 1.9), Vector2(0.75, 2.4), Vector2(0.3, 2.7), Vector2(-0.3, 2.9), Vector2(-0.8, 2.8), Vector2(-1.1, 2.5), Vector2(-1.2, 2.1), Vector2(-1.0, 1.8), Vector2(-0.6, 1.65), Vector2(0.0, 1.7), Vector2(0.5, 1.9), Vector2(0.8, 2.2)]},
	"olheiro": {"firma": 0.1, "caminho": [Vector2(0.4, 6.0), Vector2(-0.4, 9.0)]},
	"costureira": {"firma": 0.1, "caminho": [Vector2(0, 0.35), Vector2(0.05, 0.8), Vector2(0.15, 1.35), Vector2(0.1, 1.95), Vector2(-0.1, 2.5), Vector2(-0.4, 3.0), Vector2(-0.8, 3.4), Vector2(-1.15, 3.7), Vector2(-1.3, 3.95), Vector2(-1.1, 4.15),
		Vector2(-0.7, 4.3), Vector2(-0.2, 4.4), Vector2(0.3, 4.5), Vector2(0.8, 4.55), Vector2(1.2, 4.6), Vector2(1.5, 4.65), Vector2(1.6, 4.7), Vector2(1.4, 4.75), Vector2(1.0, 4.8), Vector2(0.5, 4.8), Vector2(0, 4.85), Vector2(-0.5, 4.85), Vector2(-0.9, 4.9), Vector2(-1.2, 4.9)]},
	"fuzil": {"firma": 0.15, "caminho": [Vector2(0, 0.6), Vector2(-0.05, 1.5), Vector2(0.1, 2.7), Vector2(0.15, 4.0), Vector2(-0.05, 5.2), Vector2(-0.35, 6.2), Vector2(-0.2, 7.0), Vector2(0.5, 7.5), Vector2(1.3, 7.7), Vector2(1.8, 7.8),
		Vector2(1.5, 8.0), Vector2(0.7, 8.2), Vector2(-0.4, 8.3), Vector2(-1.5, 8.3), Vector2(-2.3, 8.2), Vector2(-2.7, 8.2), Vector2(-2.5, 8.4), Vector2(-2.6, 8.5), Vector2(-1.9, 8.6), Vector2(-0.9, 8.6), Vector2(0.2, 8.6), Vector2(1.0, 8.5), Vector2(1.5, 8.5), Vector2(1.2, 8.6)]}}


## Quanto a mira anda neste tiro (n = quantos já saíram na rajada). Acabou o caminho, repete a segunda metade (o vaivém).
static func recuo(tipo: String, n: int) -> Vector2:
	if not RECUO.has(tipo):
		return Vector2.ZERO
	var c: Array = RECUO[tipo].caminho
	if n >= c.size():
		var meio := c.size() / 2
		n = meio + (n - meio) % maxi(1, c.size() - meio)
		if n == meio:
			return (c[meio] as Vector2) - (c[-1] as Vector2) if c.size() > 6 else Vector2(0, 0.6)
	return (c[n] as Vector2) - (c[n - 1] as Vector2 if n > 0 else Vector2.ZERO)


const ABACAXI := {"dano": 95, "raio": 4.6, "pavio": 2.4, "leva": 2}   # granada
## Todo mundo nasce com revólver, frigideira e 1 abacaxi, e escolhe uma arma principal:
const PRINCIPAIS := ["costureira", "escopeta", "fuzil", "olheiro"]
const DA_SORTE := ["torradeira", "grampeador", "batedeira"]   # só saem do Caixão da sorte
const VIDA := 100
const VIDA_MATA := 220       # no mata-mata a vida dura mais: dá tempo de fugir, revidar e fazer graça
const CURA_ESPERA_MATA := 3.5
const CURA_MATA := 55.0
const FORTES := {"frigideira": 2.0, "abacaxi": 1.7}   # no mata-mata estes acompanham a vida maior
const CURA_ESPERA := 5.0   # segundos sem levar tiro para começar a curar
const CURA := 22.0         # por segundo


## Centro e dois anéis alternados. Só o giro e a abertura precisam viajar pela rede.
static func cone_escopeta(dir: Vector3, abre: float, giro: float) -> Array:
	var b := Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT)
	var raios := [dir]
	for i in 8:
		var ang := giro + i * TAU / 8.0
		var r := abre * (0.44 if i % 2 == 0 else 0.84)
		raios.append((dir + (b.x * cos(ang) + b.y * sin(ang)) * tan(r)).normalized())
	return raios
