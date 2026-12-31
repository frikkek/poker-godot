## Jeito de cada personagem ficar parado e andar (poses nossas, por código).
## O toon.gd dobra o corpo macio para chegar nelas; os pés ficam plantados no chão.
extends RefCounted

## Passo de cada um: [ginga do quadril, quique, balanço dos braços, corpo para a frente]
const ANDAR := {
	"tartaruga": [0.6, 0.5, 0.5, 0.3], "guaxinim": [1.2, 1.2, 0.9, 0.22], "coruja": [0.7, 0.6, 0.6, 0.0], "buldogue": [1.5, 0.8, 0.8, -0.08],
	"gata": [2.2, 0.7, 0.8, -0.05], "ziriguidum": [2.0, 1.4, 1.2, -0.12], "jonento": [1.5, 0.5, 0.6, 0.12], "jubisco": [1.7, 1.0, 0.9, -0.12], "cavalo": [1.4, 2.6, 1.7, 0.04], "loba": [2.3, 0.6, 0.75, -0.06],
	"coaxo": [1.0, 2.2, 1.1, 0.08], "porco": [1.6, 0.8, 0.7, -0.14], "galinha": [1.0, 1.5, 0.5, 0.12], "jacare": [1.3, 0.7, 0.9, 0.08],
	"capivara": [0.6, 0.4, 0.4, 0.0], "caramelo": [1.2, 2.4, 1.4, 0.1], "burro": [1.0, 1.2, 1.1, -0.08], "preguica": [1.3, 0.3, 0.3, 0.32],
	"tucano": [0.8, 1.0, 1.3, -0.12], "ovelha": [1.4, 1.3, 0.8, 0.1], "chihuahua": [1.0, 2.6, 1.2, 0.06], "macaco": [1.5, 1.6, 1.0, 0.07], "bruna": [0.9, 1.5, 0.9, 0.03],
	"coelho": [1.1, 2.8, 1.2, 0.05], "esquilo": [1.0, 2.7, 0.8, 0.14], "leopardo": [1.6, 0.8, 1.0, 0.04], "pato": [2.3, 0.8, 0.6, -0.1], "maca": [0.7, 0.6, 0.5, -0.04],
	"rato": [0.9, 1.7, 0.8, 0.2], "pantera": [1.7, 1.0, 1.25, -0.1]}


## Pose parada no instante t. peito = curva da coluna; hip/rot = quadril; head = cabeça;
## hands = [esq, dir] (x para fora, y altura, z negativo = frente); pole = cotovelos; feet = desvio dos pés.
static func parado(id: String, t: float) -> Dictionary:
	var resp := sin(t * 1.9)                    # respiração
	var troca := clampf(sin(t * 0.42) * 3.0, -1.0, 1.0)   # muda o peso de perna de vez em quando
	var hip := Vector3(0.012 * troca, 0, 0)
	var rot := Vector3(0, 0, 0.03 * troca)
	var peito := Vector3(resp * 0.015, 0, -0.05 * troca)
	var head := Vector3(resp * 0.02, sin(t * 0.37) * 0.3, 0.03 * troca)
	var hl := Vector3(0.24, 0.045, -0.04)
	var hr := Vector3(0.24, 0.045, -0.04)
	var pl := Vector3(0.7, -0.2, 0.7)
	var pr := Vector3(0.7, -0.2, 0.7)
	var fl := Vector3.ZERO
	var fr := Vector3.ZERO
	match id:
		"tartaruga":   # vó corcunda, mãozinhas juntas na frente
			peito = Vector3(-0.3 + resp * 0.02, 0, 0.02 * troca)
			hip.z = 0.03
			head = Vector3(0.12 + sin(t * 2.4) * 0.03, sin(t * 0.5) * 0.25, 0.04 * troca)
			hl = Vector3(0.03, 0.12 + resp * 0.004, -0.235)
			hr = Vector3(0.02, 0.135 + resp * 0.004, -0.245)
		"guaxinim":   # esfregando as mãos, tramando alguma
			peito = Vector3(-0.2, sin(t * 0.8) * 0.12, -0.06 * troca)
			hip.y = -0.018
			head = Vector3(0.1, sin(t * 0.9) * 0.45, 0.08 * sin(t * 0.7))
			var esf := sin(t * 7.0) * 0.022 * clampf(sin(t * 0.9) * 3.0 + 1.5, 0.0, 1.0)
			hl = Vector3(0.025, 0.2 + esf, -0.23)
			hr = Vector3(0.025, 0.215 - esf, -0.235)
			fl = Vector3(-0.02, 0, 0.02)
			fr = Vector3(0.02, 0, -0.02)
		"coruja":   # professor: uma mão nas costas, a outra no queixo
			peito = Vector3(0.06, 0.1, 0)
			head = Vector3(0.03, sin(t * 0.45) * 0.5, 0.12 * sin(t * 0.6))
			hl = Vector3(0.0, 0.1, 0.2)
			pl = Vector3(1, 0, 0.6)
			hr = Vector3(0.05, 0.285 + maxf(0.0, sin(t * 0.7) - 0.7) * 0.1, -0.225)
			pr = Vector3(0.4, -1, -0.1)
		"buldogue":   # pernas abertas, polegares no cinto
			hip.y = -0.012
			peito = Vector3(0.12 + resp * 0.02, 0, -0.03 * troca)
			hl = Vector3(0.175, 0.08, -0.095)
			hr = Vector3(0.175, 0.08, -0.095)
			pl = Vector3(1, 0.1, 0.35)
			pr = pl
			fl = Vector3(-0.045, 0, 0)
			fr = Vector3(0.045, 0, 0)
		"cavalo":   # inquieto: troca o peso de casco, ombro solto e de repente vira a cara para um lado (o focinho chega depois)
			var s := sin(t * 1.9)
			var vira := smoothstep(0.55, 0.75, sin(t * 0.63)) - smoothstep(0.6, 0.8, sin(t * 0.47 + 2.0))
			hip = Vector3(0.022 * s, -0.008 - absf(s) * 0.004, 0)
			rot = Vector3(0, 0.05 * s, 0.05 * s)
			peito = Vector3(0.09, 0.0, -0.06 * s)
			head = Vector3(0.05 + absf(sin(t * 3.8)) * 0.05, vira * 0.6, 0.14 * sin(t * 0.8))
			hl = Vector3(0.215, 0.0 + s * 0.006, -0.05)
			hr = Vector3(0.215, 0.0 - s * 0.006, -0.05)
			pl = Vector3(1, 0, 0.35)
			pr = pl
		"loba":   # diva no microfone: tronco alinhado, uma mão no quadril e a outra solta na saia
			var s := sin(t * 0.8)
			hip = Vector3(-0.008, -0.004, 0)
			rot = Vector3(0, -0.022, -0.018 - s * 0.006)
			peito = Vector3(0.012, 0.022, 0.018 + s * 0.006)
			head = Vector3(-0.05, sin(t * 0.42) * 0.20 + 0.04, -0.038)
			hl = Vector3(0.155, 0.07, -0.035)
			pl = Vector3(1, 0.2, 0.5)
			hr = Vector3(0.235, 0.02 + s * 0.006, -0.07)
			pr = Vector3(1, -0.1, 0.1)
		"gata":   # quadril jogado, mão na cintura e a outra patinha no ar
			var s := sin(t * 1.1)
			hip = Vector3(0.035, -0.004, 0)
			rot = Vector3(0, 0.12, 0.13 + s * 0.02)
			peito = Vector3(0.05, 0, -0.26 - s * 0.03)
			head = Vector3(0, sin(t * 0.5) * 0.3 - 0.1, 0.12)
			hr = Vector3(0.155, 0.07, -0.035)
			pr = Vector3(1, 0.2, 0.5)
			hl = Vector3(0.24, 0.27 + s * 0.012, -0.13)
			pl = Vector3(0.5, -1, 0.2)
			fl = Vector3(0.02, 0, -0.045)
		"ziriguidum":   # rei do samba: peito aberto, gingando no lugar
			var s := sin(t * 3.4)
			hip = Vector3(s * 0.028, -0.01 - absf(cos(t * 3.4)) * 0.012, 0)
			rot = Vector3(0, s * 0.1, -s * 0.09)
			peito = Vector3(0.14, -s * 0.14, s * 0.13)
			head = Vector3(-0.04, sin(t * 0.6) * 0.25, -s * 0.06)
			hl = Vector3(0.3, 0.13 + s * 0.03, -0.09)
			hr = Vector3(0.3, 0.13 - s * 0.03, -0.09)
			pl = Vector3(0.6, -0.8, 0.5)
			pr = pl
		"jonento":   # cochilando em pé, coçando a barriga
			var cochilo := pow(maxf(0.0, sin(t * 0.55)), 4.0)
			peito = Vector3(-0.1 - cochilo * 0.16, 0, sin(t * 0.8) * 0.05)
			rot = Vector3(0, 0, sin(t * 0.8) * 0.035)
			hip = Vector3(sin(t * 0.8) * 0.012, 0, 0.02)
			head = Vector3(-0.05 - cochilo * 0.3, 0.12 * sin(t * 0.3), 0.1)
			hr = Vector3(0.09 + sin(t * 5.0) * 0.012, 0.13 + cos(t * 5.0) * 0.012, -0.245)
			hl = Vector3(0.28, 0.03, -0.05)
			fl = Vector3(-0.02, 0, 0)
			fr = Vector3(0.02, 0, 0)
		"jubisco":   # detetive na esquina: mãos nos bolsos do sobretudo, ombros caídos e o peso ora numa perna, ora na outra
			hip = Vector3(0.018 * troca, 0, -0.012)
			rot = Vector3(0, 0, 0.045 * troca)
			peito = Vector3(-0.05 + resp * 0.015, 0, -0.07 * troca)
			head = Vector3(0.06, sin(t * 0.4) * 0.3, 0.04 * troca)
			hl = Vector3(0.1, 0.02, -0.04)
			hr = hl
			pl = Vector3(1, 0.0, 0.7)
			pr = pl
			fr = Vector3(0.02, 0, -0.03)
		"coaxo":   # DJ: mão no fone, balançando na batida
			var b := absf(sin(t * 3.6))
			hip = Vector3(0, -0.035 * b, 0)
			peito = Vector3(-0.12 * b, 0.16 * sin(t * 1.8), 0)
			head = Vector3(-0.16 * b, 0.12 * sin(t * 1.8), -0.12)
			hr = Vector3(0.235, 0.47 - 0.035 * b, -0.01)
			pr = Vector3(1, -0.3, 0.2)
			hl = Vector3(0.2, 0.17 + b * 0.05, -0.17)
			pl = Vector3(0.7, -0.8, 0.3)
			fl = Vector3(-0.035, 0, 0)
			fr = Vector3(0.035, 0, 0)
		"porco":   # barão: peito estufado, mão na lapela e a outra nas costas
			peito = Vector3(0.17 + resp * 0.02, 0.08, 0)
			hip.z = -0.012
			head = Vector3(0.12, sin(t * 0.4) * 0.35, 0.05)
			hr = Vector3(0.075, 0.225, -0.225)
			pr = Vector3(1, -0.3, 0.1)
			hl = Vector3(0.02, 0.09, 0.225)
			pl = Vector3(1, 0, 0.5)
		"galinha":   # mãos na cintura, batendo o pé
			hip = Vector3(-0.022, 0, 0)
			rot = Vector3(0, 0, -0.07)
			peito = Vector3(-0.07, 0, 0.12)
			head = Vector3(-0.04, snappedf(sin(t * 1.3), 0.5) * 0.45, snappedf(sin(t * 0.9), 1.0) * 0.12)
			hl = Vector3(0.175, 0.075, -0.05)
			hr = hl
			pl = Vector3(1, 0.15, 0.35)
			pr = pl
			fr = Vector3(0.03, maxf(0.0, sin(t * 9.0)) * 0.02 * clampf(sin(t * 0.8) * 4.0, 0.0, 1.0), -0.05)
		"jacare":   # braços cruzados, encarando
			peito = Vector3(0.09 + resp * 0.02, 0, -0.03 * troca)
			head = Vector3(-0.07, sin(t * 0.35) * 0.4, 0)
			hl = Vector3(-0.055, 0.195 + resp * 0.004, -0.2)
			hr = Vector3(-0.055, 0.225 + resp * 0.004, -0.225)
			pl = Vector3(1, -0.35, 0)
			pr = pl
			fl = Vector3(-0.035, 0, 0)
			fr = Vector3(0.035, 0, 0)
		"capivara":   # zen: palmas juntas, quase imóvel
			var z := sin(t * 0.9)
			hip = Vector3(sin(t * 0.45) * 0.008, 0, 0)
			rot = Vector3.ZERO
			peito = Vector3(0.02 + z * 0.02, 0, sin(t * 0.45) * 0.03)
			head = Vector3(-0.04 + z * 0.02, 0, sin(t * 0.45) * 0.04)
			hl = Vector3(0.012, 0.235 + z * 0.005, -0.235)
			hr = hl
			pl = Vector3(1, -0.35, 0)
			pr = pl
			fl = Vector3(0.015, 0, 0)
			fr = Vector3(-0.015, 0, 0)
		"caramelo":   # animado: patinhas no peito, pulinho, bunda rebolando com o rabo
			var p := absf(sin(t * 5.0)) * clampf(sin(t * 0.8) * 3.0 + 1.0, 0.25, 1.0)
			hip = Vector3(sin(t * 10.0) * 0.008, -0.03 + p * 0.03, 0)
			rot = Vector3(-0.05, sin(t * 10.0) * 0.07, 0)
			peito = Vector3(-0.12 + p * 0.06, -sin(t * 10.0) * 0.05, 0)
			head = Vector3(0.12, sin(t * 0.7) * 0.4, 0.18 * sin(t * 0.9))
			hl = Vector3(0.07, 0.215 + p * 0.02, -0.215)
			hr = hl
			pl = Vector3(0.6, -1, 0.1)
			pr = pl
		"burro":   # discursando: dedo para o alto, outra mão nas costas
			var fala := sin(t * 2.2) * clampf(sin(t * 0.7) * 3.0, 0.0, 1.0)
			peito = Vector3(0.1, 0.12, -0.04)
			head = Vector3(0.1, sin(t * 0.5) * 0.35, 0.07)
			hr = Vector3(0.2, 0.4 + fala * 0.025, -0.13 - fala * 0.02)
			pr = Vector3(0.7, -1, 0.1)
			hl = Vector3(0.01, 0.1, 0.17)
			pl = Vector3(1, 0, 0.6)
			fr = Vector3(0.015, 0, -0.035)
		"preguica":   # derretendo: braços pendurados, corpo pingando de um lado para o outro
			var s := sin(t * 0.7)
			hip = Vector3(s * 0.025, -0.02, 0.035)
			rot = Vector3(-0.05, 0, -s * 0.06)
			peito = Vector3(-0.42, 0, s * 0.13)
			head = Vector3(0.22, s * 0.15, s * 0.2)
			hl = Vector3(0.17 + s * 0.02, -0.005, -0.17)
			hr = Vector3(0.17 - s * 0.02, -0.005, -0.17)
		"tucano":   # comandante: continência de vez em quando, mão na cintura
			var sauda := clampf(sin(t * 0.6) * 6.0 - 1.5, 0.0, 1.0)
			peito = Vector3(0.12, 0, 0)
			head = Vector3(0.06, sin(t * 0.45) * 0.45 * (1.0 - sauda), 0)
			hr = Vector3(0.2, 0.09, -0.04).lerp(Vector3(0.175, 0.545, -0.1), sauda)
			pr = Vector3(1, 0.1, 0.25)
			hl = Vector3(0.165, 0.075, -0.04)
			pl = Vector3(1, 0.15, 0.4)
		"macaco":   # coça a cabeça e a barriga balançando nas pernas arqueadas; de vez em quando põe a mão em concha no orelhão
			var c := fmod(t, 9.0)
			var ouve := smoothstep(5.6, 6.1, c) * (1.0 - smoothstep(8.3, 8.8, c))
			var coca := (1.0 - ouve) * sin(t * 13.0) * 0.014 * clampf(sin(t * 0.8) * 3.0, 0.0, 1.0)
			hip = Vector3(sin(t * 1.6) * 0.02, -0.015, 0)
			rot = Vector3(0, 0.15 * ouve, sin(t * 1.6) * 0.05)
			peito = Vector3(0.1 - 0.1 * ouve, 0.1 * ouve, -sin(t * 1.6) * 0.05 + 0.1 * ouve)
			head = Vector3(0.02, 0.3 * ouve, 0.1 * sin(t * 0.8) + 0.12 * ouve)
			hl = Vector3(0.1, 0.505 + coca, 0.02).lerp(Vector3(0.31, 0.47, -0.02), ouve)
			pl = Vector3(1, 0.1, 0.2)
			hr = Vector3(0.12, 0.15 + coca, -0.17)
			pr = Vector3(1, 0.0, -0.2)
		"bruna":   # parada feito quem aprontou: patinhas juntas, corpo encolhido, só a cabeça vira devagar e volta num susto
			var c := fmod(t, 7.0)
			var espia := smoothstep(1.0, 3.4, c) * (1.0 - smoothstep(5.6, 5.85, c))
			hip = Vector3(-0.012 * espia, -0.012, 0)
			peito = Vector3(-0.06, -0.12 * espia, 0.03 * espia)
			head = Vector3(0.05 - 0.03 * espia, 0.42 * espia, 0.07 * espia)
			var mexe := sin(t * 5.0) * 0.006
			hl = Vector3(0.045, 0.2 + mexe, -0.2)   # a pose de sempre dela: não mexer (pedido de 29/12)
			pl = Vector3(1, -0.1, 0.3)
			hr = Vector3(0.045, 0.2 - mexe, -0.2)
			pr = Vector3(1, -0.1, 0.3)
		"coelho":   # de mágico: passa uma carta invisível de uma mão para a outra e bate o pé, impaciente
			var v := sin(t * 1.7)
			hl = Vector3(0.1 + 0.03 * v, 0.21 + 0.03 * v, -0.18)
			hr = Vector3(0.1 - 0.03 * v, 0.21 - 0.03 * v, -0.18)
			pl = Vector3(1, -0.3, 0.2)
			pr = pl
			peito = Vector3(0.05, 0.06 * v, 0)
			head = Vector3(0.02 + 0.04 * absf(v), 0.3 * v, 0.06 * v)
			fr = Vector3(0.01, 0.022 * maxf(0.0, sin(t * 15.0)) * smoothstep(0.55, 0.8, sin(t * 0.8)), 0)
		"rato":   # enrola fio entre as duas mãos, encurvado, e de repente para, levanta o focinho e fareja
			var c := fmod(t, 7.0)
			var fareja := smoothstep(4.3, 4.6, c) * (1.0 - smoothstep(6.3, 6.6, c))
			var g := t * 5.0
			var roda := 1.0 - fareja
			hip = Vector3(0.008 * sin(t * 1.2), -0.012, 0)
			peito = Vector3(-0.2 + 0.16 * fareja, 0.1 * sin(t * 0.9) * roda, 0)
			head = Vector3(-0.06 + 0.3 * fareja + 0.022 * sin(t * 22.0) * fareja, 0.45 * sin(t * 1.4) * fareja, 0.05 * sin(t * 0.8))
			hl = Vector3(0.098 + 0.014 * cos(g) * roda, 0.235 + 0.02 * sin(g) * roda, -0.19)
			hr = Vector3(0.098 - 0.014 * cos(g) * roda, 0.17 - 0.02 * sin(g) * roda, -0.2)
			pl = Vector3(0.8, -0.8, 0.2)
			pr = pl
		"pantera":   # antes da luta: base aberta, mãos no cinturão, estala o pescoço para um lado e para o outro e solta os ombros
			var c := fmod(t, 8.0)
			var estala := smoothstep(2.0, 2.25, c) * (1.0 - smoothstep(3.0, 3.3, c)) - smoothstep(3.5, 3.75, c) * (1.0 - smoothstep(4.5, 4.9, c))
			var solta := smoothstep(5.6, 5.9, c) * (1.0 - smoothstep(7.2, 7.6, c))
			hip = Vector3(0.016 * sin(t * 1.3), -0.006 + 0.006 * absf(sin(t * 5.5)) * solta, 0)
			rot = Vector3(0, 0, 0.03 * sin(t * 1.3))
			peito = Vector3(0.09 + 0.015 * resp, 0.12 * sin(t * 5.5) * solta, -0.03 * sin(t * 1.3))
			head = Vector3(0.02, 0.2 * sin(t * 0.5) * (1.0 - absf(estala)), 0.4 * estala)
			hl = Vector3(0.172, 0.085, -0.03)
			hr = Vector3(0.172, 0.085, -0.03)
			pl = Vector3(1, 0.1, 0.45)
			pr = pl
			fl = Vector3(-0.03, 0, 0)
			fr = Vector3(0.03, 0, 0)
		"esquilo":   # patinhas juntas roendo um pinhão invisível, olha para os lados aos trancos e treme de café
			var c := fmod(t, 5.0)
			var lado := 0.45 * (float(c > 1.2 and c < 2.0) - float(c > 3.1 and c < 3.8))
			var roi := 0.008 * sin(t * 24.0) * float(sin(t * 1.3) > 0.0)
			hip = Vector3(0.0015 * sin(t * 40.0), -0.01, 0)
			peito = Vector3(-0.1, 0.3 * lado, 0)
			head = Vector3(0.08 + 0.4 * roi, lado, 0.05 * lado)
			hl = Vector3(0.04, 0.26 + roi, -0.2)
			hr = Vector3(0.04, 0.26 - roi, -0.2)
			pl = Vector3(1, -0.1, 0.3)
			pr = pl
		"leopardo":   # dá tchau com a pata aberta de tempos em tempos; no resto se abana com a outra mão, de calor
			var c := fmod(t, 10.0)
			var tchau := smoothstep(1.0, 1.5, c) * (1.0 - smoothstep(4.2, 4.8, c))
			var abana := smoothstep(5.8, 6.3, c) * (1.0 - smoothstep(9.0, 9.6, c))
			hip = Vector3(sin(t * 1.1) * 0.015, 0, 0)
			rot = Vector3(0, 0, sin(t * 1.1) * 0.03)
			peito = Vector3(0.03, 0, -sin(t * 1.1) * 0.03)
			head = Vector3(-0.04 * abana, 0.12 * sin(t * 0.6), 0.12 * tchau + 0.05 * sin(t * 1.1))
			hr = Vector3(0.17, 0.09, -0.06).lerp(Vector3(0.3 + 0.035 * sin(t * 9.0) * tchau, 0.42, -0.11), tchau).lerp(Vector3(0.13, 0.36 + 0.02 * sin(t * 16.0), -0.2), abana)
			pr = Vector3(1, 0.1, 0.2).lerp(Vector3(0.7, -1, 0.15), tchau)   # tchau de gente: cotovelo embaixo, um pouco para fora; quem sobe é o antebraço
		"maca":   # de crupiê: mãos cruzadas na frente, cara de tédio e um suspiro de vez em quando
			var sus := smoothstep(0.75, 1.0, sin(t * 0.5))
			hl = Vector3(0.035, 0.13 + 0.012 * resp, -0.2)
			hr = Vector3(0.035, 0.145 + 0.012 * resp, -0.215)
			pl = Vector3(1, -0.2, 0.2)
			pr = pl
			peito = Vector3(0.03 - 0.07 * sus, 0, 0)
			head = Vector3(0.05 - 0.14 * sus, 0.32 * sin(t * 0.3), 0.05)
		"pato":   # mãos no quadril, barriga para a frente, balançando igual canoa
			var o := sin(t * 1.3)
			hip = Vector3(0.018 * o, 0, -0.01)
			rot = Vector3(0, 0, 0.05 * o)
			peito = Vector3(0.12, 0, -0.07 * o)
			head = Vector3(-0.03, 0.28 * sin(t * 0.45), 0.06 * o)
			hl = Vector3(0.17, 0.09, -0.05)
			hr = Vector3(0.17, 0.09, -0.05)
			pl = Vector3(1, 0.1, 0.5)
			pr = pl
		"chihuahua":   # treme inteiro e olha para todo lado num pulo, peito estufado de valentão
			var tr := sin(t * 34.0) * 0.004 * clampf(sin(t * 0.9) * 2.0 + 0.6, 0.0, 1.0)
			var vira := [0.0, 0.7, 0.7, -0.65, -0.2, 0.35, -0.7]
			var q := int(t * 1.1)
			var de: float = vira[q % 7]
			var pra: float = vira[(q + 1) % 7]
			var f := smoothstep(0.75, 0.9, fmod(t * 1.1, 1.0))
			hip = Vector3(tr, 0.0, 0)
			peito = Vector3(0.13, lerpf(de, pra, f) * 0.25, tr * 4.0)
			head = Vector3(0.1, lerpf(de, pra, f), 0.16 * signf(pra) * f)
			hl = Vector3(0.09 + tr, 0.2, -0.17)
			hr = Vector3(0.09 - tr, 0.2, -0.17)
			pl = Vector3(0.7, -1, 0.1)
			pr = pl
		"ovelha":   # morrendo de sono: a cabeça vai caindo devagar e volta num susto; mãos juntas na barriga
			var c := fmod(t, 6.5) / 6.5
			var sono := smoothstep(0.35, 0.9, c) * (1.0 - smoothstep(0.93, 0.96, c))
			var susto := smoothstep(0.93, 0.95, c) * (1.0 - smoothstep(0.96, 1.0, c))
			hip = Vector3(sin(t * 0.9) * 0.012, -0.012 * sono + 0.012 * susto, 0)
			rot = Vector3(0, 0, sin(t * 0.9) * 0.03)
			peito = Vector3(-0.05 - 0.16 * sono + 0.1 * susto, 0, 0.05 * sono)
			head = Vector3(-0.42 * sono + 0.16 * susto, sin(t * 0.6) * 0.3 * (1.0 - sono), 0.12 * sono)
			hl = Vector3(0.045, 0.13, -0.2)
			hr = Vector3(0.045, 0.135 + 0.03 * susto, -0.205)
			pl = Vector3(1, -0.4, 0.2)
			pr = pl
		_:   # pessoa: peso numa perna, mão na cintura
			hip = Vector3(0.022, 0, 0)
			rot = Vector3(0, 0, 0.06)
			peito = Vector3(0.03 + resp * 0.015, 0, -0.1)
			hr = Vector3(0.155, 0.07, -0.05)
			pr = Vector3(1, 0.1, 0.4)
	return {"hip": hip, "rot": rot, "peito": peito, "head": head, "hands": [hl, hr], "pole": [pl, pr], "feet": [fl, fr]}


## Jeito de sentar de cada um. Bacia para trás e coluna redonda em quem está à vontade; reta em quem se cuida; pernas nunca iguais.
const SENTA := {"coruja": "reto", "tucano": "reto", "burro": "reto", "gata": "fino", "loba": "fino", "bruna": "fino", "galinha": "fino", "maca": "fino",
	"jonento": "largado", "preguica": "largado", "ziriguidum": "largado", "guaxinim": "largado", "coaxo": "largado",
	"jacare": "joelhos", "jubisco": "joelhos", "macaco": "joelhos", "cavalo": "joelhos", "porco": "joelhos", "buldogue": "joelhos", "caramelo": "joelhos",
	"coelho": "timido", "chihuahua": "timido", "esquilo": "timido", "ovelha": "timido", "tartaruga": "timido", "leopardo": "apoio", "capivara": "apoio", "pato": "apoio", "rato": "joelhos", "pantera": "largado"}


## Sentado, no instante t. coxa = [abre esq, abre dir]; canela = quanto o pé vai à frente do joelho; maos e polo no espaço do corpo (x para fora).
static func sentado(id: String, t: float) -> Dictionary:
	var resp := sin(t * 1.9)
	var olha := sin(t * 0.37) * 0.3
	var troca := clampf(sin(t * 0.33) * 3.0, -1.0, 1.0)   # de vez em quando muda o peso de lado
	var r := {"peito": Vector3(resp * 0.015, 0, 0.03 * troca), "head": Vector3(resp * 0.02, olha, -0.03 * troca), "tomba": 0.0,
		"coxa": [0.02, 0.02], "canela": [0.1, 0.02], "maos": [Vector3(0.09, 0.15, -0.13), Vector3(0.09, 0.15, -0.13)], "polo": [Vector3(1, -0.1, 0.5), Vector3(1, -0.1, 0.5)]}
	match str(SENTA.get(id, "reto")):
		"fino":   # joelhos juntos caídos para um lado, uma mão sobre a outra
			r.coxa = [-0.05 - 0.1 * troca, -0.05 + 0.1 * troca]
			r.canela = [0.04, 0.12]
			r.maos = [Vector3(0.0, 0.155, -0.15), Vector3(0.035, 0.17, -0.155)]
			r.peito += Vector3(0.05, 0.08 * troca, 0)
		"largado":   # escorregado: bacia para a frente, tronco para trás, pernas abertas e esticadas
			r.tomba = 0.16
			r.peito += Vector3(-0.16, 0, 0)
			r.head += Vector3(-0.04, 0, 0.04)
			r.coxa = [0.24, 0.3]
			r.canela = [0.38, 0.2 + 0.08 * maxf(0.0, sin(t * 1.1))]
			r.maos = [Vector3(0.13, 0.15, -0.11), Vector3(0.1, 0.17, -0.1)]
		"joelhos":   # debruçado, mãos nos joelhos, pernas abertas
			r.tomba = -0.12
			r.peito += Vector3(-0.12, 0, 0)
			r.head += Vector3(0.18, 0, 0)
			r.coxa = [0.26, 0.2]
			r.canela = [0.02, 0.12]
			r.maos = [Vector3(0.14, 0.14, -0.17), Vector3(0.13, 0.14, -0.17)]
			r.polo = [Vector3(1, 0.3, 0.2), Vector3(1, 0.3, 0.2)]
		"timido":   # encolhido, pontas para dentro, mãos no colo e uma perna que não para
			r.peito += Vector3(-0.2, 0, 0)
			r.head += Vector3(0.12, 0, 0)
			r.coxa = [-0.06, -0.04]
			r.canela = [0.03, 0.05 + (0.06 * absf(sin(t * 13.0)) if sin(t * 0.7) > 0.2 else 0.0)]
			r.maos = [Vector3(0.022, 0.15, -0.16), Vector3(0.026, 0.155, -0.165)]
		"apoio":   # mãos apoiadas nas coxas, braço esticado, tronco para trás, balançando os pés
			r.tomba = 0.1
			r.coxa = [0.08, 0.05]
			r.canela = [0.16 + 0.14 * sin(t * 2.1), 0.16 - 0.14 * sin(t * 2.1)]
			r.maos = [Vector3(0.115, 0.075, -0.1), Vector3(0.115, 0.075, -0.1)]
			r.polo = [Vector3(1, 0.1, 0.8), Vector3(1, 0.1, 0.8)]
	return r
