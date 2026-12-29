## Altura dos móveis do salão na medida dos bonecos (escala 1.25): sentado com o pé no chão, o assento fica a 0,26 m
## e o tampo da mesa a ~0,44 m, na altura do cotovelo. Só a altura muda; a largura do móvel é a do modelo.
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


static func fator(nome: String) -> float:
	return ALTURA.get(nome, 1.0)


## Altura nova de uma coisa que ficava a "y" metros do chão em cima do móvel (o tampo desce; o objeto não encolhe).
static func sobre(nome: String, y: float, tampo: float) -> float:
	return y - tampo * (1.0 - fator(nome))
