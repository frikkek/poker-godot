## Regras da Noite dos Ossos (ondas de esqueletos), sem cena nem rede: quantos vêm, quanto aguentam, quem aparece e quanto custa.
extends RefCounted

const PRIMEIRO := -1000           # número dos esqueletos na rede: daqui para baixo
const JUNTOS := 22                # no máximo tantos de pé ao mesmo tempo
const POR_RODADA := [6, 8, 10, 13, 15, 18, 20, 22, 24, 26]   # quantos vêm para uma pessoa só; depois, mais 2 por rodada até 40
const PAUSA := 9.0                # segundos entre uma onda e outra
const SOCORRO := 35.0             # caído: tempo que os amigos têm
const LEVANTA := 2.4              # segundos segurando E
const CABECA := 1.5               # a mais no tiro na cabeça, além do que a arma já dá
const FORJA := 2.2                # vezes o dano depois da forja
const ESPECIAL := 7               # de tantas em tantas ondas, só Canelas
const CHEFE := 5
## vida = vezes a da onda; veloc = vezes a da onda; esc = tamanho; dentes = o que solta; desde = primeira onda em que aparece; peso = quanto aparece
const TIPOS := {
	"osso": {"vida": 1.0, "veloc": 1.0, "dano": 34.0, "esc": 1.0, "desde": 1, "peso": 10.0, "cor": Color(1, 1, 1), "olho": Color(1, 0.5, 0.1), "chapeus": ["", "", "palha", "cauboi", "touca", "bone", "festa", "chapeu"]},
	"rasteja": {"vida": 0.6, "veloc": 0.7, "dano": 26.0, "esc": 1.0, "desde": 2, "peso": 2.5, "cor": Color(0.8, 0.95, 0.75), "olho": Color(0.4, 1, 0.3), "chapeus": [""]},
	"canela": {"vida": 0.65, "veloc": 1.75, "dano": 26.0, "esc": 0.92, "desde": 3, "peso": 3.0, "cor": Color(0.85, 0.95, 1.05), "olho": Color(0.3, 0.8, 1), "chapeus": ["helice"]},
	"cozinheiro": {"vida": 0.9, "veloc": 0.85, "dano": 20.0, "esc": 1.05, "desde": 4, "peso": 2.0, "cor": Color(1, 0.97, 0.9), "olho": Color(1, 0.9, 0.2), "chapeus": ["cozinheiro"]},
	"pavio": {"vida": 0.7, "veloc": 1.3, "dano": 60.0, "esc": 1.0, "desde": 6, "peso": 1.8, "cor": Color(1, 0.72, 0.6), "olho": Color(1, 0.12, 0.05), "chapeus": ["obra"]},
	"durao": {"vida": 4.5, "veloc": 0.72, "dano": 50.0, "esc": 1.3, "desde": 8, "peso": 1.2, "cor": Color(0.72, 0.72, 0.8), "olho": Color(1, 0.15, 0.4), "chapeus": ["viking"]},
	"rei": {"vida": 22.0, "veloc": 0.85, "dano": 60.0, "esc": 1.85, "desde": 5, "peso": 0.0, "cor": Color(1.1, 0.85, 0.42), "olho": Color(0.8, 0.3, 1), "chapeus": ["coroa"]}}
const NOMES := ["osso", "rasteja", "canela", "cozinheiro", "pavio", "durao", "rei"]   # o número do tipo na rede
const GANHA := {"acerto": 10, "corpo": 60, "cabeca": 130, "frigideira": 150, "chefe": 1000, "socorro": 100, "tabua": 10}
const PREGA_PAGA := 25            # tábuas pagas por onda para cada um
## O que se compra: [nome, preço, ícone]
const VENDE := {"costureira": ["Costureira", 1000], "escopeta": ["Escopeta", 800], "fuzil": ["Lenhador", 1500], "olheiro": ["Olheiro", 1300], "municao": ["Munição", 500], "caixao": ["Caixão da sorte", 950], "forja": ["Forja", 3500],
	"ferro": ["Caldo de Ferro", 2500], "cafe": ["Café Coado", 2000], "pimenta": ["Pimenta", 2200], "fermento": ["Fermento", 3000]}
const POCOES := ["ferro", "cafe", "pimenta", "fermento"]
const EFEITO := {"ferro": "Vida em dobro", "cafe": "Corre mais", "pimenta": "Recarrega rápido", "fermento": "Mais dano"}
const PREMIOS := ["municao", "mortal", "dobro", "bomba"]
const DURA_PREMIO := 20.0


## Quanto o esqueleto descansa entre uma tábua e outra: menos a cada onda.
static func folga_da_tabua(onda: int) -> float:
	return maxf(0.45, 1.5 - onda * 0.07)


static func quantos(onda: int, gente: int) -> int:
	var n: int = POR_RODADA[clampi(onda, 1, POR_RODADA.size()) - 1] if onda <= POR_RODADA.size() else mini(26 + (onda - 10) * 2, 40)
	return mini(roundi(n * (0.7 + 0.3 * clampi(gente, 1, 12))), 100)


## De pé ao mesmo tempo: poucos nas primeiras rodadas.
static func juntos(onda: int, gente: int) -> int:
	return mini(4 + onda + gente, JUNTOS)


## Força do golpe: nas primeiras rodadas dói pouco e vai crescendo.
static func forca(onda: int) -> float:
	return lerpf(0.35, 1.0, clampf((onda - 1) / 14.0, 0.0, 1.0)) + 0.5 * clampf((onda - 15) / 15.0, 0.0, 1.0)


static func vida(onda: int) -> float:
	return 30.0 + 20.0 * (mini(onda, 9) - 1) if onda <= 9 else (30.0 + 20.0 * 8.0) * pow(1.09, onda - 9)


static func veloc(onda: int) -> float:
	return minf(1.25 + 0.2 * onda, 3.5)


static func especial(onda: int) -> bool:
	return onda % ESPECIAL == 0


## Quem vem agora. "sorte" de 0 a 1.
static func sorteia(onda: int, sorte: float) -> String:
	if especial(onda):
		return "canela"
	var total := 0.0
	for t in TIPOS:
		total += peso(t, onda)
	var x := sorte * total
	for t in TIPOS:
		x -= peso(t, onda)
		if x < 0.0:
			return t
	return "osso"


static func peso(t: String, onda: int) -> float:
	var d: Dictionary = TIPOS[t]
	return 0.0 if onda < int(d.desde) else float(d.peso) * minf(1.0 + (onda - int(d.desde)) * 0.12, 2.5) if t != "osso" else float(d.peso)


## Quantos chefes nesta onda.
static func chefes(onda: int, gente: int) -> int:
	return 0 if onda % CHEFE != 0 or especial(onda) else 1 + (1 if gente > 5 and onda >= 10 else 0)


static func preco(o_que: String, tem_ja: bool) -> int:
	var p: int = VENDE[o_que][1]
	return p / 2 if tem_ja and o_que in ["costureira", "escopeta", "fuzil", "olheiro"] else p
