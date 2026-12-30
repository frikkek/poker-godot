## Altura dos móveis do salão na medida dos bonecos (escala 1.25): sentado com o pé no chão, o assento fica a 0,26 m
## e o tampo da mesa a ~0,50 m, na altura do cotovelo. Os de BAIXOS têm modelo próprio (<nome>_b.glb, tools/abaixa_moveis.py), em que só
## os pés encurtam; "fator" continua dizendo onde ficou o assento ou o tampo. Os outros são só um pouco achatados.
## Quem põe móvel pelo lobby._model ou casa._peca já sai com a altura certa; o que fica em cima usa sobre().
extends RefCounted

const ASSENTO := 0.262
const TAMPO := 0.50
const FOLGA := 0.038                # o quadril fica isto acima do topo da almofada: o corpo pousa nela em vez de entrar (tests/afunda_teste.tscn)
## Altura real do topo de cada assento no salão (m; tests/altura_assentos.tscn confere). As cadeiras novas são todas em ASSENTO.
const TOPO := {"banqueta": 0.438, "sofa": 0.252, "poltrona": 0.241, "disco_sofa": 0.258, "casa_banco_praca": 0.276, "casa_banco_piano": 0.265,
	"casa_feno": 0.428, "casa_tronco_banco": 0.244, "casa_mesa_piquenique": 0.290, "casa_balanco": 0.437, "casa_espreguicadeira": 0.251, "casa_privada": 0.262}
const BANQUETA := 0.44               # assento da banqueta de balcão
const ALTURA := {
	"cadeira": 0.63, "pavio_cadeira": 0.63, "sofa": 0.585, "poltrona": 0.565, "casa_cadeira": 0.61, "rest_cadeira": 0.6,
	"casa_banco_piano": 0.62, "casa_piano": 0.74, "casa_privada": 0.756, "casa_tronco_banco": 0.62, "casa_espreguicadeira": 0.66,
	"banqueta": 0.64, "disco_sofa": 0.62, "disco_mesa_alta": 0.929, "balcao": 0.902, "disco_balcao": 0.836,
	"mesinha": 0.77, "mesa_poker": 0.75, "mesa_domino": 0.75, "mesa_blackjack": 0.75, "mesa_cartada": 0.75, "donos_mesa": 0.83, "pavio_mesa": 0.733,
	"rest_mesa": 0.727, "casa_mesa_jantar": 0.818, "casa_mesa_piquenique": 0.694, "casa_mesa_russa": 0.818, "casa_criado_mudo": 0.828,
}


## Quanto o boneco senta à frente do meio do móvel (m), para a canela descer por fora dele. Conferir com tests/canela_teste.tscn.
const FRENTE := {"cadeira": 0.055, "pavio_cadeira": 0.055, "sofa": 0.148, "poltrona": 0.17, "casa_cadeira": 0.05, "rest_cadeira": 0.055, "banqueta": 0.05, "casa_feno": 0.10, "disco_sofa": 0.07, "casa_banco_praca": 0.135}


## Bancos e outros sem modelo baixo que ficavam pequenos para dois bonecos: [largura e fundo, altura].
const MAIOR := {"casa_banco_praca": [1.2, 1.0], "casa_tronco_banco": [1.4, 1.0], "casa_privada": [1.2, 1.0], "casa_mesa_piquenique": [1.15, 1.0]}
const BAIXOS := ["cadeira", "pavio_cadeira", "casa_cadeira", "rest_cadeira", "casa_banco_piano", "sofa", "poltrona", "casa_piano", "casa_espreguicadeira",
	"banqueta", "disco_sofa", "balcao", "mesinha", "mesa_poker", "mesa_domino", "mesa_blackjack", "mesa_cartada", "donos_mesa", "pavio_mesa", "rest_mesa",
	"casa_mesa_jantar", "casa_mesa_russa"]


## Altura do quadril de quem senta neste móvel.
static func quadril(nome: String) -> float:
	return float(TOPO.get(nome, ASSENTO)) + FOLGA


## Por onde o rabo sai: "vao" (cadeira de encosto aberto), "cheio" (estofado de encosto fechado) ou "banco" (sem encosto).
static func encosto(nome: String) -> String:
	if nome in ["", "cadeira", "pavio_cadeira", "casa_cadeira", "rest_cadeira"]:
		return "vao"
	return "cheio" if nome in ["sofa", "poltrona", "disco_sofa", "casa_banco_praca", "casa_privada"] else "banco"


## Arquivo do móvel no salão e quanto esticar a altura dele.
static func arquivo(nome: String) -> String:
	return "res://assets/models/%s%s.glb" % [nome, "_b" if nome in BAIXOS else ""]


static func estica(nome: String) -> float:
	return 1.0 if nome in BAIXOS else fator(nome)


## Escala do móvel inteiro: os que não têm modelo baixo encolhem um pouco também na largura e no fundo (só a altura deixava achatado).
static func escala(nome: String, e: float) -> Vector3:
	var y := estica(nome)
	var lado := lerpf(1.0, y, 0.55) if y < 1.0 and nome != "disco_balcao" else 1.0
	if MAIOR.has(nome):
		return Vector3(e * lado * MAIOR[nome][0], e * y * MAIOR[nome][1], e * lado * MAIOR[nome][0])
	return Vector3(e * lado, e * y, e * lado)


static func fator(nome: String) -> float:
	return ALTURA.get(nome, 1.0)


## Altura nova de uma coisa que ficava a "y" metros do chão em cima do móvel (o tampo desce; o objeto não encolhe).
static func sobre(nome: String, y: float, tampo: float) -> float:
	return y - tampo * (1.0 - fator(nome))
