## Representação das cartas.
## Cada carta é um código de 2 letras: valor + naipe.
## Valores: 2-9, T (10), J, Q, K, A. Naipes: c (paus), d (ouros), h (copas), s (espadas).
## Ex.: "As" = Ás de espadas, "Th" = 10 de copas, "2c" = 2 de paus.
extends RefCounted

const RANKS := "23456789TJQKA"
const SUITS := "cdhs"

const RANK_LABELS := {
	2: "2", 3: "3", 4: "4", 5: "5", 6: "6", 7: "7", 8: "8", 9: "9",
	10: "10", 11: "J", 12: "Q", 13: "K", 14: "A",
}
const SUIT_SYMBOLS := {"c": "♣", "d": "♦", "h": "♥", "s": "♠"}
const SUIT_NAMES := {"c": "paus", "d": "ouros", "h": "copas", "s": "espadas"}


## Converte "As" em {"rank": 14, "suit": "s"}. Retorna {} se o código for inválido.
static func parse(code: String) -> Dictionary:
	if code.length() != 2:
		return {}
	var r := RANKS.find(code[0].to_upper())
	var s := code[1].to_lower()
	if r == -1 or not SUITS.contains(s):
		return {}
	return {"rank": r + 2, "suit": s}


## As 52 cartas, em ordem.
static func full_deck() -> Array[String]:
	var out: Array[String] = []
	for s in SUITS:
		for r in RANKS:
			out.append(r + s)
	return out


## Texto curto da carta, ex.: "A♠".
static func short_label(code: String) -> String:
	var c := parse(code)
	if c.is_empty():
		return "?"
	return RANK_LABELS[c.rank] + SUIT_SYMBOLS[c.suit]


static func is_red(code: String) -> bool:
	var c := parse(code)
	return not c.is_empty() and (c.suit == "h" or c.suit == "d")
