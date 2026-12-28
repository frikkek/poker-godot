## Armas da arena (mata-mata e, depois, as ondas de esqueletos): só dados. Dano de cartum, nomes nossos.
extends RefCounted

## dano no corpo; cabeca = vezes; cad = segundos entre tiros; pente/reserva; recarga em s; abre = desvio em graus (quadril, mirando);
## coice em graus; alcance em m (depois dele o dano cai até a metade); bagos por tiro; auto = segurar atira; zoom = fov mirando; peso = vezes a velocidade
const ARMAS := {
	"pistola": {"nome": "Revólver", "dano": 34, "cabeca": 2.0, "cad": 0.32, "pente": 6, "reserva": 36, "recarga": 1.7, "abre": [1.6, 0.35], "coice": 2.2, "alcance": 28.0, "bagos": 1, "auto": false, "zoom": 55.0, "peso": 1.0},
	"costureira": {"nome": "Costureira", "dano": 17, "cabeca": 1.5, "cad": 0.085, "pente": 32, "reserva": 128, "recarga": 2.0, "abre": [3.2, 1.3], "coice": 0.75, "alcance": 18.0, "bagos": 1, "auto": true, "zoom": 58.0, "peso": 0.97},
	"escopeta": {"nome": "Escopeta", "dano": 13, "cabeca": 1.3, "cad": 0.42, "pente": 2, "reserva": 24, "recarga": 1.6, "abre": [5.5, 4.0], "coice": 5.0, "alcance": 9.0, "bagos": 9, "auto": false, "zoom": 60.0, "peso": 0.94},
	"fuzil": {"nome": "Lenhador", "dano": 27, "cabeca": 1.8, "cad": 0.13, "pente": 24, "reserva": 96, "recarga": 2.3, "abre": [2.6, 0.55], "coice": 1.15, "alcance": 45.0, "bagos": 1, "auto": true, "zoom": 48.0, "peso": 0.93},
	"olheiro": {"nome": "Olheiro", "dano": 85, "cabeca": 2.0, "cad": 1.25, "pente": 5, "reserva": 20, "recarga": 2.9, "abre": [6.0, 0.03], "coice": 5.5, "alcance": 200.0, "bagos": 1, "auto": false, "zoom": 16.0, "peso": 0.88},
	"frigideira": {"nome": "Frigideira", "dano": 55, "cabeca": 1.0, "cad": 0.65, "pente": 0, "reserva": 0, "recarga": 0.0, "abre": [0.0, 0.0], "coice": 0.0, "alcance": 1.9, "bagos": 1, "auto": true, "zoom": 70.0, "peso": 1.06}}
const ABACAXI := {"dano": 95, "raio": 4.6, "pavio": 2.4, "leva": 2}   # granada
## Todo mundo nasce com revólver, frigideira e 1 abacaxi, e escolhe uma arma principal:
const PRINCIPAIS := ["costureira", "escopeta", "fuzil", "olheiro"]
const VIDA := 100
const CURA_ESPERA := 5.0   # segundos sem levar tiro para começar a curar
const CURA := 22.0         # por segundo
