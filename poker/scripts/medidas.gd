## Altura dos móveis do salão na medida dos bonecos (escala 1.25): sentado com o pé no chão, o assento fica a 0,26 m
## e o tampo da mesa a ~0,44 m, na altura do cotovelo. Os de BAIXOS têm modelo próprio (<nome>_b.glb, tools/abaixa_moveis.py), em que só
## os pés encurtam; "fator" continua dizendo onde ficou o assento ou o tampo. Os outros são só um pouco achatados.
## Quem põe móvel pelo lobby._model ou casa._peca já sai com a altura certa; o que fica em cima usa sobre().
extends RefCounted

const ASSENTO := 0.262
const TAMPO := 0.44
const BANQUETA := 0.44               # assento da banqueta de balcão
const ALTURA := {
	"cadeira": 0.63, "pavio_cadeira": 0.63, "sofa": 0.585, "poltrona": 0.565, "casa_cadeira": 0.61, "rest_cadeira": 0.6,
	"casa_banco_piano": 0.62, "casa_piano": 0.74, "casa_privada": 0.72, "casa_tronco_banco": 0.62, "casa_espreguicadeira": 0.66,
	"banqueta": 0.64, "disco_sofa": 0.62, "disco_mesa_alta": 0.86, "balcao": 0.82, "disco_balcao": 0.76,
	"mesinha": 0.7, "mesa_poker": 0.66, "mesa_domino": 0.66, "mesa_blackjack": 0.66, "mesa_cartada": 0.66, "donos_mesa": 0.73, "pavio_mesa": 0.645,
	"rest_mesa": 0.64, "casa_mesa_jantar": 0.72, "casa_mesa_piquenique": 0.62, "casa_mesa_russa": 0.72, "casa_criado_mudo": 0.72,
}


## Quanto o boneco senta à frente do meio do móvel (m), para a canela descer por fora dele. Conferir com tests/canela_teste.tscn.
const FRENTE := {"cadeira": 0.085, "sofa": 0.125, "poltrona": 0.135, "casa_cadeira": 0.04, "rest_cadeira": 0.04, "casa_feno": 0.10, "casa_banco_praca": 0.11}


const BAIXOS := ["cadeira", "pavio_cadeira", "casa_cadeira", "rest_cadeira", "casa_banco_piano", "sofa", "poltrona", "casa_piano", "casa_espreguicadeira",
	"banqueta", "disco_sofa", "balcao", "mesinha", "mesa_poker", "mesa_domino", "mesa_blackjack", "mesa_cartada", "donos_mesa", "pavio_mesa", "rest_mesa",
	"casa_mesa_jantar", "casa_mesa_russa"]


## Arquivo do móvel no salão e quanto esticar a altura dele.
static func arquivo(nome: String) -> String:
	return "res://assets/models/%s%s.glb" % [nome, "_b" if nome in BAIXOS else ""]


static func estica(nome: String) -> float:
	return 1.0 if nome in BAIXOS else fator(nome)


## Escala do móvel inteiro: os que não têm modelo baixo encolhem um pouco também na largura e no fundo (só a altura deixava achatado).
static func escala(nome: String, e: float) -> Vector3:
	var y := estica(nome)
	var lado := lerpf(1.0, y, 0.55) if y < 1.0 and nome != "disco_balcao" else 1.0
	return Vector3(e * lado, e * y, e * lado)


static func fator(nome: String) -> float:
	return ALTURA.get(nome, 1.0)


## Altura nova de uma coisa que ficava a "y" metros do chão em cima do móvel (o tampo desce; o objeto não encolhe).
static func sobre(nome: String, y: float, tampo: float) -> float:
	return y - tampo * (1.0 - fator(nome))
