## Tradutor do jogo. Os textos continuam em português no código (e na rede); cada tela traduz o que mostra.
## O Godot já pergunta a tradução de todo Label, botão, dica e Label3D: aqui ele recebe a frase pronta em inglês,
## mesmo quando ela tem nome ou número no meio ("Vez de %s..."). Assim cada amigo joga na sua língua na mesma mesa.
extends Translation

const En := preload("res://scripts/idioma_en.gd")
const Falas := preload("res://scripts/idioma_en_falas.gd")
const LINGUAS := [["pt", "Português"], ["en", "English"]]

static var _eu: Translation
static var faltam := {}          # (teste) frases que ninguém traduziu

var _certas := {}
var _moldes: Array = []          # [regex, inglês, começo fixo], do mais específico ao mais solto
var _pronto := {}


static func usa(lingua: String) -> void:
	if lingua == "en":
		if _eu == null:
			_eu = new()
			_eu.locale = "en"
			_eu._le()
		TranslationServer.add_translation(_eu)
	elif _eu != null:
		TranslationServer.remove_translation(_eu)
	TranslationServer.set_locale(lingua)


static func ligado() -> bool:
	return TranslationServer.get_locale().begins_with("en") and _eu != null


## Para texto desenhado à mão (telas do celular, painéis).
static func t(s: String) -> String:
	return _eu._traduz(s) if ligado() else s


func _le() -> void:
	for bloco in [En.UI, Falas.TXT]:
		for l: String in (bloco as String).split("\n"):
			var k := l.find(" => ")
			if k < 1:
				continue
			var pt := l.substr(0, k).c_unescape()
			var en := l.substr(k + 4).c_unescape()
			if "%s" in pt or "%d" in pt:
				_molda(pt, en)
			else:
				_certas[pt] = en
	for pt: String in _certas.keys():   # os mesmos em maiúsculas e com a primeira letra grande
		var en: String = _certas[pt]
		for par in [[pt.to_upper(), en.to_upper()], [pt[0].to_upper() + pt.substr(1), en[0].to_upper() + en.substr(1)]]:
			if not _certas.has(par[0]):
				_certas[par[0]] = par[1]
	_moldes.sort_custom(func(a, b): return a[3] > b[3])


func _molda(pt: String, en: String) -> void:
	var exp := "^"
	var fixo := ""
	var peso := 0
	var i := 0
	while i < pt.length():
		var d := pt.substr(i, 2)
		if d == "%s" or d == "%d":
			if exp == "^":
				fixo = ""
			exp += "([\\s\\S]+?)" if d == "%s" else "([+-]?[\\d.]+)"
			peso += 0 if d == "%s" else 1
			i += 2
			continue
		if d == "%%":
			i += 1
		var c := pt[i]
		exp += ("\\" + c) if c in "\\^$.|?*+()[]{}/" else c
		peso += 2
		i += 1
	var p := pt.find("%")
	fixo = pt.substr(0, p)
	var r := RegEx.new()
	if r.compile(exp + "$") == OK:
		_moldes.append([r, en, fixo, peso, "\n" in pt])


func _get_message(src: StringName, _contexto: StringName) -> StringName:
	return StringName(_traduz(String(src)))


func _traduz(s: String) -> String:
	if s.length() < 2:
		return s
	if _pronto.has(s):
		return _pronto[s]
	var r := _acha(s, 0)
	if _pronto.size() > 4000:   # relógios e contadores não enchem a memória
		_pronto.clear()
	_pronto[s] = r
	if r == s and Settings.teste() and not faltam.has(s):
		faltam[s] = true
	return r


func _acha(s: String, fundo: int) -> String:
	if _certas.has(s):
		return _certas[s]
	if fundo > 4 or not _tem_letra(s):
		return s
	var linhas := "\n" in s
	for m in _moldes:
		if not s.begins_with(m[2]) or linhas != m[4]:   # texto de várias linhas só combina com molde de várias linhas
			continue
		var g: RegExMatch = (m[0] as RegEx).search(s)
		if g != null:
			return _encaixa(m[1], g, fundo)
	for sep in ["\n", "  •  ", "   •   ", " — ", "   ", " • "]:   # frases coladas: uma de cada vez
		if sep in s:
			var l: Array = []
			for q in s.split(sep):
				l.append(_acha(q, fundo + 1))
			return sep.join(l)
	var limpo := s.strip_edges()   # espaços e pontuação em volta
	var fim := ""
	while limpo.length() > 2 and limpo[-1] in "!.:?▶ " :
		fim = limpo[-1] + fim
		limpo = limpo.substr(0, limpo.length() - 1)
	if limpo != s and limpo != "" and _certas.has(limpo):
		return s.substr(0, s.find(limpo)) + _certas[limpo] + s.substr(s.find(limpo) + limpo.length())
	return s


func _encaixa(en: String, g: RegExMatch, fundo: int) -> String:
	var o := ""
	var vez := 1
	var i := 0
	while i < en.length():
		var d := en.substr(i, 2)
		if d == "%s" or d == "%d":
			o += _acha(g.get_string(vez), fundo + 1)
			vez += 1
			i += 2
		elif d == "%%":
			o += "%"
			i += 2
		elif en[i] == "{" and i + 2 < en.length() and en[i + 2] == "}":
			o += _acha(g.get_string(int(en[i + 1])), fundo + 1)
			i += 3
		else:
			o += en[i]
			i += 1
	return o


func _tem_letra(s: String) -> bool:
	for c in s:
		if c.to_upper() != c.to_lower():
			return true
	return false
