## Boneco cartoon (bicho ou humano) com "física de desenho animado":
## respira, pisca, estica e amassa, os olhos saltam, sai fumaça, estrelas giram...
## Montado só com formas simples + contorno preto (casca invertida), sombreado "toon".
extends Node3D

var look: Dictionary = {}
const Leve := preload("res://scripts/leve.gd")
var standing := false
var arm_pivots: Array[Node3D] = []   # [esquerdo, direito] (só em pé)
var leg_pivots: Array[Node3D] = []
var elbow_pivots: Array[Node3D] = []
var knee_pivots: Array[Node3D] = []
static var _parts := {}
const Dancas := preload("res://scripts/dancas.gd")
const Poses := preload("res://scripts/poses.gd")
var _de_traje := false               # vestindo o terno ou a farda modelados
static var _chibis := {}             # corpo inteiro do Blender (cena), por espécie
var esq: Skeleton3D                  # ossos do corpo macio (null = corpo antigo, de peças)
var chest: Node3D                    # peito: ombros, cabeça e enfeites acompanham a coluna
var peito := Vector3.ZERO            # curva da coluna agora
var _peito_v := Vector3.ZERO
var _peito_alvo := Vector3.ZERO
const BARRIGA_Y := 0.09              # altura das dobras da coluna
const PEITO_Y := 0.2
var _coluna: Array = [Transform3D.IDENTITY, Transform3D.IDENTITY]   # barriga e peito agora
var _pulso: Array = [Vector2.ZERO, Vector2.ZERO]     # punho mole: atrasa atrás da mão [dobra, lado]
var _pulso_v: Array = [Vector2.ZERO, Vector2.ZERO]
var _mao_antes: Array = [null, null]
var _mao_vel: Array = [Vector3.ZERO, Vector3.ZERO]
## Dedos: [indicador nó, meio, médio nó, meio, mindinho nó, meio, polegar por cima da palma, ponta do polegar, polegar para fora], em radianos.
const MAO := {"solta": [0.22, 0.35, 0.32, 0.45, 0.42, 0.55, 0.35, 0.2, 0.0], "aberta": [-0.05, 0.02, -0.05, 0.02, -0.05, 0.02, 0.0, 0.0, 0.25],
	"punho": [1.45, 1.8, 1.48, 1.83, 1.52, 1.85, 1.0, 0.8, -0.2], "aponta": [0.0, 0.05, 1.48, 1.83, 1.52, 1.85, 1.0, 0.8, -0.2],
	"dedo": [1.5, 1.6, 0.0, 0.0, 1.5, 1.6, 0.95, 0.8, -0.2],
	"joinha": [1.45, 1.8, 1.48, 1.83, 1.52, 1.85, 0.0, 0.0, 0.75], "segura": [0.75, 0.95, 0.78, 1.0, 0.82, 1.05, 0.85, 0.55, 0.0],
	"arma": [0.5, 0.9, 1.15, 1.35, 1.2, 1.4, 0.7, 0.4, 0.2], "tecla": [0.2, 0.55, 0.2, 0.57, 0.2, 0.6, 0.2, 0.3, 0.15], "fino": [0.95, 1.05, 1.0, 1.1, 1.05, 1.15, 0.7, 0.4, 0.0],
	"telha": [0.85, 0.75, 0.88, 0.78, 0.92, 0.8, 0.1, 0.35, 0.3], "taco": [1.05, 1.25, 1.08, 1.28, 1.12, 1.3, 0.75, 0.5, 0.1], "paz": [0.0, 0.03, 0.0, 0.03, 1.5, 1.6, 1.0, 0.8, -0.2], "rock": [0.0, 0.03, 1.5, 1.6, 0.0, 0.03, 1.0, 0.8, -0.2], "ok": [0.95, 0.95, 0.12, 0.12, 0.02, 0.06, 0.75, 0.55, 0.05],
	"ponte": [0.3, 0.62, 0.22, 0.5, 0.3, 0.6, 0.05, 0.1, 0.35],
	"tubo": [0.5, 0.7, 0.52, 0.72, 0.55, 0.75, 0.55, 0.3, 0.1], "mesa": [0.0, 0.03, 0.0, 0.03, 0.0, 0.04, -0.22, -0.16, 0.2], "cartas": [0.12, 0.2, 0.14, 0.24, 0.2, 0.3, 1.0, 0.45, 0.1], "concha": [0.28, 0.42, 0.3, 0.45, 0.34, 0.5, 0.35, 0.25, 0.25]}
var _dedos: Array = [MAO.solta.duplicate(), MAO.solta.duplicate()]
var _juntas: Array = [{}, {}]        # junta → posição de descanso, no espaço da mão
var _firme := [0.0, 0.0]              # 0 a 1: há quanto tempo a mão segura (1 = grudada no objeto)
var _agarra: Array = [null, null]    # o que a mão está segurando: {dedos, palma (direções no mundo), pose, t}
var _giro: Array = [Quaternion.IDENTITY, Quaternion.IDENTITY]   # punho virado para segurar direito
var _palma_g := 0.029                # do osso até a pele da palma
var _mao_x: Array = [Transform3D(), Transform3D()]              # mão agora (espaço do corpo)
var _mao_e := [1.0, 1.0]             # tamanho da mão agora
var _pe_rola: Array = [0.0, 0.0]     # tornozelo no passo (negativo = ponta para baixo)
var _pan := 0.0                      # barriga que balança
var _pan_v := 0.0
var _hip_y := 0.0
var _hip_v := 0.0
var _antes: Variant = null           # posição e velocidade no quadro anterior (inércia do corpo todo)
var _vel := Vector3.ZERO
var _giro_antes := 0.0
var _inercia := Vector3.ZERO         # empurrão que a coluna sente ao arrancar, frear e virar
var pose_idle := true                # pose parada própria (desliga na 1ª pessoa: a mão tapava a câmera)
var sem_braco := false               # some com o braço direito (na 1ª pessoa quem aparece é o braço da arma)
var _shoulder: Array = []            # ombros, quadris e cabeça em repouso
var _head0 := Vector3.ZERO
var _grosso := Vector3.ONE           # engrossa/estica o corpo
var _normal := true                  # corpo nas medidas de quem está em pé; na mesa também (só os modelos antigos têm o corpo de mesa desenhado à parte)
var _fino := 1.0                     # braços e pernas um pouco mais finos (os gordinhos não)
var _pernas: Array = []              # sentado: [quadril, joelho, pé] fixos
var _pe_nos: Array = []              # calçado no lugar do pé
var _joelhos: Array = []             # calça comprida de ave e boca de sino: bola de pano que fecha a dobra
var _barras: Array = []              # barra da calça comprida, uma em cada tornozelo
const Roupas := preload("res://scripts/roupas.gd")
static var _heads := {}              # cabeças do Blender (cenas), carregadas uma vez
var brows: Array = []                # sobrancelhas [esquerda, direita] (só modelos novos)
var ears: Array = []                 # orelhas que balançam (só modelos novos)
var girar: Array = []                # peças que rodam (hélice do boné)
var girar_z: Array = []              # corda de boneco
var asas: Array = []                 # [nó, lado]: asas batendo
var _humor := ""                     # "", "bravo", "triste", "susto", "feliz": sobrancelhas
var _humor_ate := 0.0
var _boca_y := 0.0
var _boca_z := 0.0
var _hide_mouth := false             # boca fechada some (o sorriso já é do modelo)
const Mov := preload("res://scripts/movimentos.gd")
const DANCES := ["samba", "forro", "frevo", "passinho", "ginga", "disco", "robo", "deslize", "galinha", "sapateado", "onda", "agachadinho"] + Mov.DANCAS
const DANCE_SECS := 16.0   # dança até cansar (ou até a pessoa andar)
var _beat0 := 0.0
var _prop: Node3D          # sombrinha do frevo
const CHIBI := 0.7      # em pé: tronco e membros mais curtos (cabeça grande, estilo chibi)
var body_y := 0.45   # malhas do corpo (Blender), carregadas uma vez
var hand_points: Array[Vector3] = []
var tail: Node3D                     # rabo (à parte: some da câmera de quem é o dono)
## Mão presa num ponto do mundo (taco, copo, corrimão...): Vector3 ou null. [esquerda, direita]
## Se ficar longe demais o braço estica, como em desenho antigo.
var hold: Array = [null, null]
var carry: Node3D                    # objeto na mão direita (garrafa, copo, dardo)
var carry_grip := 0.09               # onde a mão pega, a partir da base do objeto
var carry_tilt := 0.0
var carry_vira := 0.0                # inclina o que está na mão (martelada: negativo = para a frente)
const Pegada := preload("res://scripts/pegada.gd")
var _carga := {}                    # pegada em uso: pose dos dedos e onde o objeto fica na mão
var fingers: Array = [[], []]        # [indicador, polegar] de cada mão (apontar, joinha)
var lean := 0.0                      # curva o corpo para a frente (tacada de sinuca, bêbado...)
var bebado := 0.0                    # 0 sóbrio .. 1 trançando as pernas
var gesture := ""                    # gesto das mãos em andamento (vale sentado e em pé)
var _gest_t := 0.0
var _gest_secs := 1.0
var _gest_at: Variant = null         # ponto do mundo para "jogar" e "apontar"
var _arms: Array = []                # medidas de cada braço em repouso (para dobrar e esticar)
## Braços estilo Big Walk: 0 = solto, 1 = para cima, 2 = aberto para o lado. [esquerdo, direito]
var arm_pose := [0, 0]
var walk_speed := 0.0               # 0 parado; >0 andando (o lobby informa)
var arm_kick := 0.0                 # coice da pistola no braço direito (some sozinho)
var sitting := false                # em pé, mas sentado numa cadeira/sofá do salão (coxa para a frente, canela para baixo)
var _walk_phase := 0.0
signal pisou(pe: int, forca: float)  # o pé encostou no chão (som do passo)
var _veloc := Vector3.ZERO             # velocidade de verdade, medida, no espaço do boneco
var _estava := Vector3.INF
var _corre := 0.0                    # 0 andando, 1 correndo
var _apoio := 0.5                    # parte do passo com o pé no chão
var _larga := 0.1                    # meio passo, em metros do boneco
var _rumo := Vector3.FORWARD         # para onde anda, no espaço do boneco
var voando := false                  # pulando ou caindo (quem anda com o boneco avisa)
var _ar := 0.0
var _ar_t := 0.0
var _pouso := 0.0                    # acabou de cair no chão: os joelhos amortecem
var _anda_k := 0.0                   # 0 parado, 1 no meio da caminhada: o pé gruda no lugar certo
var _u_antes := [0.0, 0.0]
var _desliza: Tween                  # trocando de lugar (sentar, levantar) sem pular
var _lugar := Vector3.ZERO
var emote := ""                     # emote em andamento (roda do B)
var _emote_t := 0.0   # true = em pé (menu/personalização); false = sentado na mesa
var layer := 1
var body: Node3D        # tudo que estica/amassa (pivô no assento da cadeira)
var head: Node3D        # pescoço: o main.gd gira para olhar
var head_fx: Node3D     # efeitos por cima do olhar (tremer, girar, inclinar)
var eyes: Array = []    # nós dos olhos (piscar / saltar)
var pupils: Array = []  # pupilas
const Olhos := preload("res://scripts/olhos.gd")
const Olhoes := preload("res://scripts/olhoes.gd")
var _globos: Array = []      # olhos do Blender (olhos.gd)
var _foco := Vector3.INF     # ponto que a cena mandou olhar, e até quando
var _foco_ate := 0.0
var reto := false            # rosto virado para a frente, sem passear (selfie)
var _quem: Node3D            # boneco que ele está olhando por conta própria
var _tem_gente := false
var _distrai := false
var _gaze := Vector2.ZERO
var _wander := Vector2.ZERO
var _wander_t := 0.0
var mouth: MeshInstance3D
var _forma_boca := -1
var queixo: MeshInstance3D             # focinhudos: mandíbula de fantoche, gira na dobradiça (os de cara lisa só abrem a boquinha)
var _sorriso: Node3D           # risco do sorriso: some enquanto a boca está aberta
var _cabeca: Node3D
var sem_mortal := false        # jogo sério (Pavio Curto): ganhar é só um pulinho na cadeira
var _grito := 0.0              # microfone estourado: a boca abre um absurdo
var _abre := 0.0               # quanto a boca está aberta (0..1)
var _forma_lingua := -1
var _forma_chao := -1
var _lingua := Vector2.ZERO    # língua mole: (lado, frente)
var _lingua_v := Vector2.ZERO
var _lingua_antes: Variant = null
var _fios: ShaderMaterial             # bigodes: a ponta atrasa quando a cabeça mexe
var _fios_no: MeshInstance3D
var _fio := Vector3.ZERO
var _fio_v := Vector3.ZERO
var _fio_antes: Variant = null
var _fone: Node3D = null
var _rabo := Vector3.ZERO       # rabo mole: quanto a ponta saiu do lugar (lado, altura, trás)
var _rabo_v := Vector3.ZERO
var _rabo_antes: Variant = null
var rabo: Rabo = null
var panos: Array = []            # capa e saia do casaco (pano.gd)
var moles: Array = []            # capuz (mole_peca.gd)
var _susto_boca := 0.0         # segundos de queixo caído
var _fala_env := PackedByteArray()   # volume da fala gravada, 25 vezes por segundo
var _fala_t0 := 0.0
var _fala_ritmo := 25.0
## Ângulo da mandíbula [fechada, escancarada].
const INCLINA := {"tucano": 0.32, "galinha": 0.36, "jonento": 0.62, "ziriguidum": 0.56}   # quanto a cabeça levanta com a boca aberta (rad): o mesmo que o queixo desce
const CABECA_ABRE := 0.35   # fantoche: quem abre é o queixo, para baixo; a cabeça só ajuda um pouco (1 = o queixo fica parado e a cabeça levanta)
const QUEIXAO := {"jonento": 0.95, "ziriguidum": 0.7, "jacare": 0.68, "coaxo": 0.62, "caramelo": 0.6, "capivara": 0.5, "burro": 0.5, "porco": 0.5, "macaco": 0.5, "buldogue": 0.7, "cavalo": 0.45}   # queixo comprido: a cabeça ajuda mais, senão ele entra no peito
const DOBRA := Vector3(0, 0.1, -0.05)   # onde a boca dobra, a partir do pescoço
var _cabeca_pos := Vector3.INF
var face_quad: MeshInstance3D   # só humanos: o rosto desenhado pela pessoa
var mic_level := 0.0
var mouth_wide := 1.0          # boca mais larga (sapo, hipopótamo...)
var smoke_from := Vector3.ZERO  # ponta do cigarro (solta fumacinha)
var _fumaca: Node3D

var _t := 0.0
var _phase := 0.0
var _blink := 2.0
var _pisca_t := -1.0    # tempo da piscada em andamento
const PALPEBRA := {"guaxinim": Color(0.15, 0.15, 0.19)}   # quem tem outra cor em volta do olho


func _fecha_olhos(k: float) -> void:
	_pisca_k = k
	for g in _globos:
		Olhos.poe_cara(g, _cara_agora, k)


var expressao := 0       # cara que fica ligada (um bit para cada uma de Olhos.CARAS; dá para misturar)
var _cara_agora := [0.0, 0.0, 0.0, 1.0, 0.0, 0.0]
var _pisca_k := 0.0
var _cara_fala := 0      # cara que a fala pede, por um tempinho
var _cara_fala_ate := 0.0
const HUMOR_CARA := {"bravo": 1, "triste": 2, "desconfiado": 4, "susto": 16, "feliz": 32, "doido": 48}


## A escolhida pelo jogador manda; sem ela, vale a da fala ou a do humor. Vai mudando macio.
func _anda_cara(delta: float) -> void:
	if _globos.is_empty():
		return
	var m := expressao
	if m == 0 and _t < _cara_fala_ate:
		m = _cara_fala
	if m == 0 and gesture == "":
		m = HUMOR_CARA.get(_humor, 0)
	var alvo := Olhos.cara(m)
	var falta := 0.0
	var k := 1.0 - exp(-delta * 16.0)
	for i in 6:
		_cara_agora[i] = lerpf(_cara_agora[i], alvo[i], k)
		falta = maxf(falta, absf(_cara_agora[i] - alvo[i]))
	if falta < 0.004:
		if _cara_agora == alvo and _pisca_t < 0.0:
			return
		_cara_agora = alvo
	_fecha_olhos(_pisca_k)


## Olha o que a frase diz e faz a cara que combina (bichos e falas prontas).
const CARA_PALAVRAS := [[1, ["porra", "caralho", "desgraç", "vai se", "babaca", "idiota", "roubo", "ladrão", "te pego", "raiva", "cala a boca", "fuck", "asshole", "damn"]],
	[2, ["perdi", "triste", "saudade", "coitad", "chorar", "falid", "azar", "desculp", "que pena", "sorry", "i lost", "broke"]],
	[4, ["blef", "sei não", "desconfi", "duvido", "mentir", "hum", "será", "suspeit", "bluff", "liar"]],
	[8, ["sono", "dormir", "cansad", "bocej", "preguiça", "soneca", "sleep", "tired", "nap"]],
	[48, ["doido", "maluco", "loucura", "all-in", "all in", "crazy", "insane"]],
	[32, ["haha", "kkk", "ganhei", "parabéns", "delícia", "adoro", "amo ", "festa", "obrigad", "love", "i won", "thank"]]]


func cara_da_fala(texto: String, secs := 1.6) -> void:
	var s := texto.to_lower()
	for c in CARA_PALAVRAS:
		if (c[1] as Array).any(func(p): return s.contains(p)):
			_cara_fala = c[0]
			_cara_fala_ate = _t + secs + 0.6
			return


var _salto := Vector3.ZERO      # para onde, em volta do alvo, o olho está parado agora
var _salto_t := 0.0
var _busy := false
var _popping := false
var _talk_until := 0.0
var _outline: ShaderMaterial
var _contornos: Array = []           # cópias do contorno (camisa desenhada)
var cartas: Variant = null           # leque na mão esquerda: Transform3D no mundo (origem = pé do leque, y = cima, z = lado do rosto)
var armado := false                  # com arma na mão: o braço livre fica solto ao lado do corpo
var auto_olhos := false              # nos jogos de mesa: liga olhos() sozinho quando a câmera está na minha cabeça
var nos_olhos := false               # quem joga vê por estes olhos: some a cabeça, braço e contorno mais finos


var pintar_depois: Array = []       # [nó, cor]: enfeites com cor escolhida pela pessoa


var look_pedido := {}             # o visual como a pessoa escolheu (look já vem com o casaco vestido)

func setup(l: Dictionary, lyr: int) -> void:
	look_pedido = l
	look = Roupas.veste(l)
	if look.has("pele"):
		look = look.duplicate()
		look["skin0"] = look.get("skin", Color.WHITE)
		look["skin"] = Roupas.cor(look.pele)
	layer = lyr
	add_to_group("boneco")
	_phase = randf() * TAU
	_blink = randf_range(1.0, 4.0)
	_outline = ShaderMaterial.new()
	_outline.shader = preload("res://shaders/contorno.gdshader")
	_outline.next_pass = _cel()
	body = Node3D.new()
	_normal = standing or _chibi() != null
	body_y = (0.338 + SOBE if _chibi() != null else 0.3) if standing else (QUADRIL_MESA / EM_PE if _normal else 0.45)
	if _normal and not standing:
		scale = Vector3.ONE * EM_PE
	body.position = Vector3(0, body_y, 0)
	_fino = 0.93 if str(FORMA.get(species(), ["normal"])[0]) in ["fina", "normal", "forte", "pera"] else 1.0
	add_child(body)
	_build_body()
	head = Node3D.new()
	head.position = Vector3(0, 0.6 * CHIBI - 0.05 if _normal else 0.53, 0)   # cabeça encostada no tronco, sem pescoço
	body.add_child(head)
	head_fx = Node3D.new()
	head.add_child(head_fx)
	if _new_model():   # cabeça nova encaixa no pescoço da camisa
		head.position.y -= 0.045
	_head0 = head.position
	if not _head_model():
		_build_head()
		Roupas.chapeu(self, str(look.get("hat", "")), 0.31 if species() == "frog" else 0.38, 1.0)
		if species() == "human":
			Roupas.rosto(self, str(look.get("rosto", "")), [Vector3(-0.07, 0.24, -0.15), Vector3(0.07, 0.24, -0.15)], 0.05, Vector3(0, 0.13, -0.19), 1.0)
		else:
			Roupas.rosto(self, str(look.get("rosto", "")), [eyes[0].position, eyes[1].position], 0.058, mouth.position, 1.0)
	for par in pintar_depois:
		Roupas.tingir(par[0], par[1])
	_apply_layer(self)
	Leve.malhas(head_fx, 0.27)   # olho, pálpebra, sobrancelha, boca: sem sombra própria
	Leve.malhas(body, 0.12)      # joia, botão, fivela
	_ossos()


## Corpo macio de uma peça só (tools/blender_chibi.py). null = modelo clássico, de peças.
func _chibi() -> PackedScene:
	var id := str(look.get("id", ""))
	if id != "human" and not _new_model():
		return null
	if id == "human":
		var st := (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Settings")
		if st != null and st.bonecos_classicos:
			return null
	var sp := species()
	var veste := Roupas.tipo(look)
	if veste in ["terno", "farda", "padrao"]:   # corpo já vestido, feito em cima do próprio bicho
		var ch := ("roupa_" if veste == "padrao" else "terno_") + sp
		if ch == "roupa_wolf" and look.get("manguito", "") == "sem":
			ch += "_sem_manguito"
		elif ch == "roupa_wolf" and look.get("manguito", "") == "curto":
			ch += "_curto"
		if not _chibis.has(ch):
			var pt := "res://assets/models/%s.glb" % ch
			_chibis[ch] = load(pt) if ResourceLoader.exists(pt) else null
		if _chibis[ch] != null:
			_de_traje = true
			return _chibis[ch]
	if not _chibis.has(sp):
		var path := "res://assets/models/chibi_%s.glb" % sp
		_chibis[sp] = load(path) if ResourceLoader.exists(path) else null
	return _chibis[sp]


static func _eixo(at: Vector3, dir: Vector3) -> Transform3D:
	return Transform3D(Basis(_turn(Vector3.DOWN, dir)), at)   # -Y do osso aponta para "dir"


const L1 := 0.133
const L2 := 0.146
## Corpo padrão, igual para todos os bichos (os modelos têm braço e perna mais curtos; os ossos esticam aqui, sem refazer malha):
const ASSENTA := {"hippo": Vector3(0, 0.024, -0.02), "tortoise": Vector3(0, 0, -0.075), "lion": Vector3(0, 0.004, -0.015), "wolf": Vector3(0, 0, -0.02)}   # quem é mais fundo ou leva coisa nas costas senta mais à frente ou mais alto
const EM_PE := 1.25                  # escala de quem está em pé, em qualquer modo do jogo
const BRACO_K := 1.13                # braço mais comprido que o do modelo: a mão chega nas coisas sem virar borracha
const PERNA_K := 1.12
const QUADRIL_MESA := 0.54           # sentado na mesa de jogo: o ombro fica na altura certa para o tampo (a cadeira tem apoio para os pés)
const BRACO_SENTADO := 0.86          # sentado o tronco é um pouco maior que o de pé: o braço acompanha, sem passar disso
const ESTICA := 1.06                 # o braço quase não estica: quem chega mais perto é o corpo
const OSSO_PERNA := 0.16             # coxa (e canela) no modelo
const PERNA := OSSO_PERNA * PERNA_K
const SOBE := 2.0 * (PERNA - OSSO_PERNA)   # o quanto o quadril subiu com a perna nova
const TORNOZELO := 0.262 + SOBE      # do quadril ao tornozelo, em pé
## Largura e fundura do peito de cada corpo: os enfeites por cima acompanham.
const Silhueta := preload("res://scripts/silhueta.gd")
const Pernas := preload("res://scripts/pernas.gd")
const Rabo := preload("res://scripts/rabo.gd")
const Passada := preload("res://scripts/passada.gd")
const Bocas := preload("res://scripts/bocas.gd")
const PEITO := {"human": [0.98, 1.0], "tortoise": [1.05, 1.2], "raccoon": [0.98, 1.08], "owl": [1.24, 1.36], "bulldog": [1.28, 1.24], "cat": [0.86, 0.9],
	"lion": [1.18, 1.14], "hippo": [1.6, 1.95], "critter": [0.9, 0.94], "horse": [1.04, 1.06], "wolf": [0.92, 0.96], "frog": [1.08, 1.22], "pig": [1.3, 1.52], "chicken": [1.12, 1.32],
	"gator": [1.1, 1.15], "capybara": [1.25, 1.38], "dog": [1.0, 1.04], "donkey": [0.94, 1.1], "sloth": [1.06, 1.18], "toucan": [1.02, 1.14], "sheep": [1.16, 1.28], "chihuahua": [0.92, 0.96], "monkey": [0.96, 1.06], "dachshund": [0.98, 1.08], "rabbit": [0.98, 1.02], "squirrel": [0.98, 1.08], "snowleopard": [1.04, 1.14], "duck": [1.12, 1.32], "rat": [0.96, 1.08], "panther": [1.06, 1.04], "apple": [0.94, 1.02]}


## Monta a malha com ossos e pinta com as cores do personagem.
func _build_chibi(cols: Dictionary) -> void:
	var root := _chibi().instantiate()
	esq = root.find_children("*", "Skeleton3D", true, false)[0]
	var pecas := root.find_children("*", "MeshInstance3D", true, false)
	esq.get_parent().remove_child(esq)
	esq.owner = null
	for n in pecas:
		var q := n as MeshInstance3D
		if q.get_parent() != esq:
			q.get_parent().remove_child(q)
			esq.add_child(q)
		q.owner = null
		q.transform = Transform3D.IDENTITY
		q.skeleton = NodePath("..")
	root.queue_free()
	esq.transform = Transform3D.IDENTITY
	body.add_child(esq)
	for n in pecas:
		if str(n.name).begins_with("Farda") and not cols.get("_farda", false):   # enfeites só na farda de general
			n.queue_free()
		else:
			_vestir_malha(n as MeshInstance3D, cols)


## Separa a ponta dos polegares nos modelos de duas falanges já exportados.
## Os ossos do toon recebem poses absolutas. A cadeia é resolvida em _poe_dedos.
static var _pontas: Dictionary = {}
var rig_arena := false


func _articula_polegar(mi: MeshInstance3D, sk: Skin) -> void:
	var pontas := {}
	for i in 2:
		var lado := "_E" if i == 0 else "_D"
		var j: Dictionary = _juntas[i]
		if not j.has("polb") or not j.has("pola"):
			continue
		var b := esq.find_bone("polb" + lado)
		var nome := "polc" + lado
		for k in sk.get_bind_count():
			if sk.get_bind_name(k) != esq.get_bone_name(b) and (sk.get_bind_name(k) != &"" or sk.get_bind_bone(k) != b):
				continue
			var eixo := sk.get_bind_pose(k).affine_inverse()
			var v: Vector3 = j.polb - j.pola
			var trecho := Vector3(v.x, v.y * 1.18, v.z * 0.74).normalized() * v.length() * 0.48
			j.polc = j.polb + trecho
			var ponta := eixo.translated(eixo.basis * trecho)
			if esq.find_bone(nome) < 0:
				esq.add_bone(nome)
				esq.set_bone_rest(esq.find_bone(nome), ponta)
			pontas[k] = [sk.get_bind_count(), ponta.origin, (ponta.origin - eixo.origin).normalized()]
			sk.add_named_bind(nome, ponta.affine_inverse())
			break
	if pontas.is_empty():
		return
	var original := mi.mesh
	if _pontas.has(original):
		mi.mesh = _pontas[original]
		return
	var nova := ArrayMesh.new()
	var mudou := false
	for s in original.get_surface_count():
		var dados := original.surface_get_arrays(s)
		var vertices: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
		if dados[Mesh.ARRAY_BONES] != null:
			var ossos: PackedInt32Array = dados[Mesh.ARRAY_BONES]
			var pesos: PackedFloat32Array = dados[Mesh.ARRAY_WEIGHTS]
			var passo := ossos.size() / vertices.size()
			for k in ossos.size():
				if pesos[k] <= 0.0 or not pontas.has(ossos[k]):
					continue
				var p: Array = pontas[ossos[k]]
				var id := k / passo
				var f := smoothstep(-0.011, 0.011, (vertices[id] - p[1]).dot(p[2]))
				if f <= 0:
					continue
				var menor := k
				for l in range(id * passo, (id + 1) * passo):
					if pesos[l] < pesos[menor]:
						menor = l
				if f >= 0.999 or menor == k:
					if f > 0.5:
						ossos[k] = p[0]
				else:
					ossos[menor] = p[0]
					pesos[menor] += pesos[k] * f
					pesos[k] *= 1.0 - f
				mudou = true
			dados[Mesh.ARRAY_BONES] = ossos
			dados[Mesh.ARRAY_WEIGHTS] = pesos
		nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dados)
		nova.surface_set_material(s, original.surface_get_material(s))
	_pontas[original] = nova if mudou else original
	mi.mesh = _pontas[original]


func _vestir_malha(mi: MeshInstance3D, cols: Dictionary) -> void:
	var sk := mi.skin.duplicate() as Skin
	for i in sk.get_bind_count():   # cada osso deitado no rumo do membro: dá para esticar ao longo dele
		var nm := str(sk.get_bind_name(i))
		var b := sk.get_bind_bone(i) if nm == "" else esq.find_bone(nm)
		nm = esq.get_bone_name(b)
		var at := esq.get_bone_global_rest(b).origin
		var dir := Vector3.DOWN
		if nm.begins_with("ombro") or nm.begins_with("braco") or nm.begins_with("ante") or nm.begins_with("mao") or nm.begins_with("d0") or nm.begins_with("d1") or nm.begins_with("d2") or nm.begins_with("d3") or nm.begins_with("pol"):
			dir = Vector3(sin(deg_to_rad(48)) * (-1.0 if nm.ends_with("E") else 1.0), -cos(deg_to_rad(48)), 0)
		sk.set_bind_pose(i, _eixo(at, dir).affine_inverse())
		if nm.begins_with("d0") or nm.begins_with("d1") or nm.begins_with("d2") or nm.begins_with("d3") or nm.begins_with("pol"):
			_juntas[0 if nm.ends_with("E") else 1][nm.left(-2)] = _eixo(esq.get_bone_global_rest(esq.find_bone("mao" + nm.right(2))).origin, dir).affine_inverse() * at
	if rig_arena:
		_articula_polegar(mi, sk)
	mi.skin = sk
	mi.extra_cull_margin = 1.0
	for i in mi.mesh.get_surface_count():
		var sm := mi.mesh.surface_get_material(i) as BaseMaterial3D
		var key := sm.resource_name if sm != null else "pele"
		var pm := _mat(sm.albedo_color if key.begins_with("cor_") or key.begins_with("fita_") or key == "ouro" else cols.get(key, cols.pele))
		if key == "ouro":
			pm.specular_mode = BaseMaterial3D.SPECULAR_TOON
		if key.begins_with("tec_"):   # tecido estampado (tools/tecidos.py)
			pm.albedo_color = Color.WHITE
			pm.albedo_texture = load("res://assets/roupas/%s.png" % key.substr(4))
			pm.texture_repeat = true
		elif (key.begins_with("pele") or key in ["focinho", "barriga_pele"]) and species() != "cat":   # a malha da Gata não tem UV de pelo
			_pelucia(pm, 0.0)
		if key in ["camisa", "manga", "barriga"] and cols.get("_estampa", true):
			Roupas.estampar(pm, str(look.get("estampa", "")))
		if key in ["camisa", "barriga"] and look.has("desenho"):
			if _tinta == null:
				desenhar(Roupas.ler_desenho(look.desenho))
			var con := _outline.duplicate() as ShaderMaterial
			con.next_pass = _tinta
			_contornos.append(con)
			pm.next_pass = con
		if key == "cor_veu_manguito":
			var veu := ShaderMaterial.new()
			veu.shader = preload("res://shaders/veu.gdshader")
			veu.set_shader_parameter("curto", look.get("manguito", "") == "curto")
			veu.set_shader_parameter("pele", cols.get("pele", Color.GRAY))
			veu.next_pass = _outline
			mi.set_surface_override_material(i, veu)
			continue
		mi.set_surface_override_material(i, pm)


var _tinha_cartas := false
var mesa := {}                       # mesa onde está sentado: {y, a, b (raios do pano), topo (altura da borda), fora (quanto a borda sai), quadrada}
var _pousada := [false, false]       # mão descansando no tampo (é daqui, não de quem usa hold)
var _tinta: StandardMaterial3D      # desenho da camisa, por cima do pano


## Põe (ou troca ao vivo) o desenho da camisa.
func desenhar(px: PackedByteArray) -> void:
	if _tinta == null:
		_tinta = StandardMaterial3D.new()
		_tinta.next_pass = _cel()
		_tinta.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		_tinta.alpha_scissor_threshold = 0.5
		_tinta.texture_repeat = false
		_tinta.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_tinta.roughness = 0.9
		_tinta.grow = true
		_tinta.grow_amount = 0.0012
	_tinta.albedo_texture = ImageTexture.create_from_image(Roupas.imagem_desenho(px))


## Leva os ossos aos pivôs (que a animação move): o corpo inteiro dobra macio.
## Última hora: o corpo já parou de se mexer neste quadro (quadril, coluna, inclinada). Quem segura uma arma acerta o lugar dela
## pelo ombro de agora, e as mãos firmes fecham nela. Sem isto o corpo andava depois da mão e ela soltava do que segurava.
var na_ultima_hora: Callable


func _prende_bracos() -> void:
	if mole != null or _volta > 0.0 or _arms.size() < 2 or standing and emote != "":
		return
	if esq != null:
		_poe_ombros()
	if na_ultima_hora.is_valid():
		na_ultima_hora.call()
	for i in 2:
		if _firme_mesmo(i):
			_point_arm(i, -1.0 if i == 0 else 1.0, body.global_transform.affine_inverse() * (hold[i] as Vector3), _firme[i])


func _firme_mesmo(i: int) -> bool:
	return hold[i] != null and _agarra[i] != null and float(_firme[i]) > 0.0 and not (gesture == "beber" and i == 1)


## Pontos espalhados da malha de uma arma (no espaço dela), para a colisão com o corpo.
static func pontos_da_arma(modelo: Node3D, quantos := 44) -> PackedVector3Array:
	var todos := PackedVector3Array()
	for mi: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		var x := mi.transform
		var pai := mi.get_parent()
		while pai != modelo and pai is Node3D:
			x = (pai as Node3D).transform * x
			pai = pai.get_parent()
		var f := mi.mesh.get_faces()
		for k in range(0, f.size(), maxi(1, f.size() / 240)):
			todos.append(x * f[k])
	var z0 := INF
	var z1 := -INF
	for p in todos:
		z0 = minf(z0, p.z)
		z1 = maxf(z1, p.z)
	if z1 - z0 > 0.35:   # arma comprida: só a parte de trás chega perto do corpo; os pontos ficam todos nela
		var tras := PackedVector3Array()
		for p in todos:
			if p.z > lerpf(z0, z1, 0.22):
				tras.append(p)
		todos = tras
	var sai := PackedVector3Array()
	if todos.is_empty():
		return sai
	sai.append(todos[0])
	var perto := PackedFloat32Array()
	perto.resize(todos.size())
	perto.fill(INF)
	while sai.size() < mini(quantos, todos.size()):   # sempre o mais longe dos que já entraram: pega as pontas
		var melhor := 0
		for k in todos.size():
			perto[k] = minf(perto[k], todos[k].distance_squared_to(sai[-1]))
			if perto[k] > perto[melhor]:
				melhor = k
		sai.append(todos[melhor])
	return sai


## Quanto a arma tem que sair (no mundo) para nenhum ponto dela ficar dentro do tronco ou da cabeça.
## Parte do empurrão do quadro anterior (antes), um pouco afrouxado: assim ela acha o lugar em poucos quadros e não treme.
func tira_do_corpo(x: Transform3D, pontos: PackedVector3Array, antes: Vector3) -> Vector3:
	if esq == null:
		return Vector3.ZERO
	var bx := body.global_transform
	var inv := bx.affine_inverse()
	var y := inv * x
	var soma: Vector3 = inv.basis * antes * 0.96
	for volta in 2:
		var pior := Vector3.ZERO
		for p in pontos:
			var l: Vector3 = y * p + soma
			if l.z < -0.4:   # o cano, longe do corpo
				continue
			var d := fora_do_corpo(l, 0.01) - l
			if d.length_squared() > pior.length_squared():
				pior = d
		var fundo := pior.length()
		if fundo < 0.002:
			break
		if pior.z > 0.0:   # nunca foge para trás das costas
			pior.z = -pior.z
		soma += (pior + Vector3(fundo * 0.6, 0, -fundo * 0.5)) * 0.5   # e sempre um pouco para a frente, longe do peito
	return bx.basis * soma.limit_length(0.22)


## Altura do alto da cabeça com chapéu e orelhas (na medida do pai): o nome fica acima disso.
func topo() -> float:
	if head == null:
		return 1.4 * scale.y
	var alto := 0.0
	for v: Node in head.find_children("*", "MeshInstance3D", true, false):
		var x := Transform3D.IDENTITY
		var n: Node = v
		while n != self and n is Node3D:
			x = (n as Node3D).transform * x
			n = n.get_parent()
		if (v as MeshInstance3D).mesh != null and (v as MeshInstance3D).visible:
			alto = maxf(alto, (x * (v as MeshInstance3D).get_aabb()).end.y)
	return alto * scale.y


## Ombro no mundo, já com a coluna dobrada: é nele que a coronha encosta.
func ombro_mundo(i: int) -> Vector3:
	if esq == null:
		return body.global_transform * (_shoulder[i] as Vector3)
	return body.global_transform * (chest.transform * ((_shoulder[i] as Vector3) - Vector3(0, PEITO_Y * _grosso.y, 0)))


## Para onde aponta o alto do peito (inclinado, a arma tomba junto).
func alto_do_peito() -> Vector3:
	return ((body.global_basis * chest.basis).y if esq != null else body.global_basis.y).normalized()


## Na minha visão, o que está na mão anda com a câmera: olhando para cima, o ombro gira junto em volta dos olhos, senão o braço
## não alcança e a mão fica na frente da coisa. Olhando para baixo o corpo aparece: o ombro fica no lugar.
var olho: Camera3D = null
var pega_fps := false   # Na arena a câmera guia a mão e os dedos junto com a arma.
func _ombro_do_olhar(p: Vector3) -> Vector3:
	var x := body.global_transform.affine_inverse() * olho.global_transform
	var f := -x.basis.orthonormalized().z
	var sobe := asin(clampf(f.y, -1.0, 1.0)) + 0.6
	if sobe <= 0.0:
		return p
	return x.origin + Basis(Vector3.RIGHT, sobe) * (p - x.origin)


func _poe_ombros() -> void:
	var b1 := Basis.from_euler(peito * 0.5)   # a curva se divide entre a cintura e o peito
	var cb := b1 * b1
	var p1 := Vector3(0, BARRIGA_Y * _grosso.y, 0)
	var rest := Vector3(0, PEITO_Y * _grosso.y, 0)
	var base := p1 + b1 * (rest - p1)
	chest.transform = Transform3D(cb, base)
	head.position = base + cb * (_head0 - rest)
	for i in 2:
		# clavícula: o ombro sobe com o braço erguido e vai um pouco para onde a mão vai
		var mt: Vector3 = arm_pivots[i].basis * ((_arms[i].elbow as Vector3).normalized())
		var om := Vector3(0, maxf(0.0, mt.y + 0.2) * 0.028, mt.z * 0.016) * _grosso.y
		var ob := base + cb * ((_shoulder[i] as Vector3) + om - rest)
		if nos_olhos and _agarra[i] != null and olho != null and is_instance_valid(olho):
			ob = _ombro_do_olhar(ob)
		if nos_olhos and armado and hold[i] != null and _agarra[i] != null:   # nos meus olhos o ombro não aparece: ele adianta o que faltar para a mão chegar na arma
			var ate: Vector3 = body.global_transform.affine_inverse() * (hold[i] as Vector3) - ob
			var pode: float = ((_arms[i].elbow as Vector3).length() + (_arms[i].hand as Vector3).length()) * 1.12
			if ate.length() > pode:
				ob += ate.normalized() * minf(ate.length() - pode, 0.24)
		(arm_pivots[i] as Node3D).position = ob


func _ossos() -> void:
	if esq == null:
		return
	var b1 := Basis.from_euler(peito * 0.5)   # a curva se divide entre a cintura e o peito
	var cb := b1 * b1
	var p1 := Vector3(0, BARRIGA_Y * _grosso.y, 0)
	var rest := Vector3(0, PEITO_Y * _grosso.y, 0)
	var base := p1 + b1 * (rest - p1)
	_osso("quadril", Transform3D(Basis.IDENTITY, Vector3.ZERO), _grosso)
	_osso("barriga", Transform3D(b1, p1), _grosso * Vector3(1.0 + _pan * 0.6, 1.0 - _pan, 1.0 + _pan * 0.9))
	var resp := 1.0 + sin(_t * 2.4 + _phase) * 0.018   # o peito enche de ar
	_osso("peito", Transform3D(cb, base), _grosso * Vector3(resp, 1, resp))
	var g := Vector3(_grosso.x, 1, _grosso.x)
	_poe_ombros()
	var certo: Array = [null, null]   # onde a mão firme tem que terminar, depois de todo ajuste
	for i in 2:
		if mole == null and _volta <= 0.0 and not (standing and emote != "") and _firme_mesmo(i) and float(_firme[i]) > 0.99:
			certo[i] = body.global_transform.affine_inverse() * (hold[i] as Vector3)
	# a animação segue do ponto dela (_cru); a colisão entra só no que aparece, suavizada: assim o braço não treme
	_cru = [arm_pivots[0].quaternion, elbow_pivots[0].quaternion, arm_pivots[1].quaternion, elbow_pivots[1].quaternion]
	if sem_colisao == false:
		_desclipar()
		var livre := [arm_pivots[0].quaternion, elbow_pivots[0].quaternion, arm_pivots[1].quaternion, elbow_pivots[1].quaternion]
		if _visto.size() == 4:
			for j in 4:
				var i := j / 2
				var no: Node3D = arm_pivots[i] if j % 2 == 0 else elbow_pivots[i]
				# o desvio da colisão muda devagar; o movimento da animação passa inteiro
				var desvio: Quaternion = (_cru[j] as Quaternion).inverse() * (livre[j] as Quaternion)
				_desvio[j] = (_desvio[j] as Quaternion).slerp(desvio, clampf(_passo_dt * (30.0 if hold[i] != null else (7.0 if _coreo() else 11.0)), 0.0, 1.0)).normalized()
				no.quaternion = ((_cru[j] as Quaternion) * (_desvio[j] as Quaternion)).normalized()
		_visto = livre
	for i in 2:
		if certo[i] == null:
			continue
		if pega_fps and nos_olhos and armado:
			# Ajusta o ombro oculto ao alcance real deste quadro, sem esticar a mão.
			var braco: Node3D = arm_pivots[i]
			var ate: Vector3 = certo[i] - braco.position
			var sup := (_arms[i].elbow as Vector3).length() * float(_arms[i].f)
			var inf := (_arms[i].hand as Vector3).length() * float(_arms[i].f)
			var alcance := clampf(ate.length(), absf(sup - inf) + 0.021, (sup + inf) * 0.997)
			braco.position = certo[i] - ate.normalized() * alcance
		if pega_fps and nos_olhos and armado and (_agarra[i].get("alinha", false) or _agarra[i].get("apoio", false)):
			# O punho segue o eixo da mão. Resolver o cotovelo antes do ombro oculto
			# evita concentrar toda a mudança de direção na costura da manga.
			var eixo_mao: Vector3 = body.global_basis.orthonormalized().inverse() * _agarra[i].dedos
			var lateral: Vector3 = body.global_basis.orthonormalized().inverse() * _agarra[i].palma
			var direcao := eixo_mao.normalized().rotated(lateral.normalized(), 0.29 if i == 0 else -0.29)
			if _agarra[i].get("apoio", false):
				var natural := (braco_pontos(i)[1] as Vector3).direction_to(certo[i])
				var arco := _turn(eixo_mao, natural)
				direcao = Quaternion.IDENTITY.slerp(arco, minf(1.0, (0.32 if i == 0 else 0.14) / maxf(arco.get_angle(), 0.001))) * eixo_mao
			var cot: Vector3 = certo[i] - direcao * (_arms[i].hand as Vector3).length() * float(_arms[i].f)
			var raiz: Node3D = arm_pivots[i]
			# Polo do cotovelo para baixo e para fora, estável ao mudar a mira.
			var camera_local := body.global_basis.orthonormalized().inverse() * olho.global_basis.orthonormalized()
			var polo := camera_local * Vector3(0.22 if i == 0 else -0.22, -1, -0.5)
			var plano := polo.slide(direcao)
			if plano.length_squared() < 0.001:
				plano = camera_local.z.slide(direcao)
			var dobra := clampf(raiz.position.direction_to(cot).angle_to(direcao), 0.24, 0.96)
			var cima := direcao * cos(dobra) + plano.normalized() * sin(dobra)
			raiz.position = cot - cima * (_arms[i].elbow as Vector3).length() * float(_arms[i].f)
			raiz.quaternion = _turn(_arms[i].elbow, cima)
			elbow_pivots[i].quaternion = _turn(_arms[i].hand, raiz.quaternion.inverse() * direcao)
		else:
			_mira_braco(i, certo[i], braco_pontos(i)[1], -1.0 if i == 0 else 1.0)   # o cotovelo fica onde a colisão pôs; a mão, no lugar exato
		var ag: Dictionary = _agarra[i]
		var inv := body.global_basis.orthonormalized().inverse()
		var dd: Vector3 = inv * (ag.dedos as Vector3)
		var xx: Vector3 = inv * (ag.palma as Vector3) * (1.0 if i == 0 else -1.0)
		var nat: Basis = arm_pivots[i].basis * elbow_pivots[i].basis * Basis(_turn(Vector3.DOWN, _arms[i].hand))
		var q := (nat.orthonormalized().inverse() * Basis(xx, -dd, xx.cross(-dd)).orthonormalized()).get_rotation_quaternion()
		_giro[i] = q if pega_fps and nos_olhos and armado else _pulso_real(q, i)
	for i in 2:
		var n: String = ["E", "D"][i]
		var ap: Node3D = arm_pivots[i]
		var m: Dictionary = _arms[i]
		var f: float = m.f
		var thin := g * Vector3(_fino / sqrt(f), 1, _fino / sqrt(f))
		if sem_braco and i == 1:
			thin = Vector3.ONE * 0.001
		elif nos_olhos and hold[i] != null:   # perto dos olhos o braço de desenho fica largo demais
			thin *= Vector3(0.9, 1, 0.9)
		var a: Vector3 = m.elbow
		var b: Vector3 = m.hand
		var eb: Basis = ap.basis * elbow_pivots[i].basis
		var el: Vector3 = ap.position + ap.basis * (a * f)
		var ax := Basis(_turn(Vector3.DOWN, a))
		var bx := Basis(_turn(Vector3.DOWN, b))
		# ombro: metade do caminho entre o descanso e o braço (a manga dobra em curva, sem rasgar na axila)
		var meio := (cb * _eixo(Vector3.ZERO, Vector3(sin(deg_to_rad(48)) * (-1.0 if i == 0 else 1.0), -cos(deg_to_rad(48)), 0)).basis).get_rotation_quaternion()
		_osso("ombro_" + n, Transform3D(Basis(meio.slerp((ap.basis * ax).get_rotation_quaternion(), 0.5)), ap.position), Vector3(lerpf(1.0, thin.x, 0.5), 1.0, lerpf(1.0, thin.z, 0.5)) if not (sem_braco and i == 1) else thin)
		_osso("braco_" + n, Transform3D(ap.basis * ax, ap.position), Vector3(thin.x, a.length() * f / L1 * minf(thin.y, 1.0), thin.z))
		var giro: Quaternion = _giro[i]
		var torce := Quaternion(0, giro.y, 0, giro.w).normalized() if absf(giro.w) + absf(giro.y) > 0.001 else Quaternion.IDENTITY   # rotação do antebraço separada da flexão do punho
		_osso("ante_" + n, Transform3D(eb * bx * Basis(Quaternion.IDENTITY.slerp(torce, 0.72 if rig_arena and armado and _agarra[i] != null else 0.5)), el), Vector3(thin.x, b.length() * f / L2 * minf(thin.y, 1.0), thin.z))
		var pu: Vector2 = _pulso[i]
		var mb := eb * bx * Basis(giro) * Basis.from_euler(Vector3(pu.x, 0, pu.y))
		var me := minf(thin.y, 1.0) * lerpf(1.0, _grosso.x, 0.6)
		var mp: Vector3 = el + eb * (b * f)
		_osso("mao_" + n, Transform3D(mb, mp), Vector3.ONE * me)
		_mao_x[i] = Transform3D(mb, mp)
		_mao_e[i] = me
		_poe_dedos(i, n, mb, mp, me * (0.3 if hold[i] != null and _agarra[i] != null and _agarra[i].get("bolso", false) else 1.0))   # no bolso ninguém vê os dedos: recolhidos, não furam o pano
		var pes: Transform3D
		if standing:
			var lp: Node3D = leg_pivots[i]
			var kb: Basis = lp.basis * knee_pivots[i].basis
			var kn: Vector3 = lp.position + lp.basis * knee_pivots[i].position
			var ft: Vector3 = kn + kb * Vector3(0, -PERNA, 0)
			_osso("coxa_" + n, Transform3D(lp.basis * Basis(_turn(Vector3.DOWN, knee_pivots[i].position)), lp.position), Vector3(_fino, PERNA_K, _fino))
			_osso("canela_" + n, Transform3D(kb, kn), Vector3(_fino, PERNA_K, _fino))
			# o tornozelo compensa: o pé tenta ficar paralelo ao chão
			pes = Transform3D(_tornozelo(i, kb, kn - ft, ft) * Basis(Vector3.RIGHT, _pe_rola[i]), ft)
		else:
			var q: Array = _pernas[i]
			_osso("coxa_" + n, _eixo(q[0], q[1] - q[0]), Vector3(g.x * _fino, (q[0] as Vector3).distance_to(q[1]) / OSSO_PERNA, g.z * _fino))
			_osso("canela_" + n, _eixo(q[1], q[2] - q[1]), Vector3(g.x * _fino, (q[1] as Vector3).distance_to(q[2]) / OSSO_PERNA, g.z))
			pes = Transform3D(Basis.IDENTITY, q[2])
		var pesc := Vector3.ONE if _pe_nos.is_empty() else Vector3.ONE * 0.18   # o pé some dentro do calçado
		_osso("pe_" + n, pes, pesc)
		# saindo do chão o calcanhar sobe e a ponta do pé fica: dobra nos dedos
		_osso("ponta_" + n, Transform3D(pes.basis * Basis(Vector3.RIGHT, maxf(0.0, -float(_pe_rola[i])) * 0.8), pes * (Vector3(0, -0.05, -0.07) * pesc)), pesc)
		if not _pe_nos.is_empty():
			(_pe_nos[i] as Node3D).transform = pes
		if not _barras.is_empty():   # acompanha a canela e quebra um pouco com o pé
			var cn: Basis = leg_pivots[i].basis * knee_pivots[i].basis if standing else _eixo(_pernas[i][1], _pernas[i][2] - _pernas[i][1]).basis
			(_barras[i] as Node3D).transform = Transform3D(Basis(cn.get_rotation_quaternion().slerp(pes.basis.get_rotation_quaternion(), 0.25)), pes.origin)
			if i < _joelhos.size():   # a perna do tubo vai certinha do tornozelo ao joelho, e a bola fecha a dobra
				var jp: Vector3 = leg_pivots[i].transform * knee_pivots[i].position if standing else _pernas[i][1]
				var cima := (jp - pes.origin).normalized()
				var lado := cn.x.normalized()
				lado = (lado - cima * lado.dot(cima)).normalized()
				var br: Node3D = _joelhos[i][1]
				(_barras[i] as Node3D).transform = Transform3D(Basis(lado, cima, lado.cross(cima)), pes.origin)
				br.scale.y = (pes.origin.distance_to(jp) - br.position.y) / 0.235
				(_joelhos[i][0] as Node3D).position = jp


## Para onde o pé aponta. No chão ele fica deitado, virado para onde o quadril olha; no ar acompanha a canela, com a ponta
## caída, como um pé de verdade. O tornozelo tem limite: nunca dobra para trás.
func _tornozelo(i: int, kb: Basis, canela: Vector3, ft: Vector3) -> Basis:
	if sitting:
		return kb
	var s := canela.normalized()
	var ex := Vector3.RIGHT.rotated(Vector3.UP, (0.13 if i == 0 else -0.13))
	var x := ex - s * ex.dot(s)
	x = x.normalized() if x.length() > 0.15 else kb.x.normalized()
	var solto := Basis(x, s, x.cross(s))
	var cima := body.basis.orthonormalized().inverse() * Vector3.UP
	var u := ex - cima * ex.dot(cima)
	if mole != null or u.length() < 0.2:
		return solto * Basis(Vector3.RIGHT, -0.35)
	u = u.normalized()
	var plano := Basis(u, cima, u.cross(cima))
	var alto := (body.transform * ft).y - (body_y - TORNOZELO)
	var pisa := 1.0 - smoothstep(0.03, 0.11, alto)
	pisa = maxf(pisa, 0.85 if walk_speed > 0.05 and _passo_livre() else 0.0) * smoothstep(-0.1, 0.35, s.dot(cima))
	var no_ar := (solto * Basis(Vector3.RIGHT, -0.45)).get_rotation_quaternion()
	var alvo := no_ar.slerp(plano.get_rotation_quaternion(), pisa)
	var sq := solto.get_rotation_quaternion()
	var ang := sq.angle_to(alvo)
	return Basis(sq.slerp(alvo, 1.15 / ang) if ang > 1.15 else alvo)


## Cada dedo fecha para o lado da palma (+X na esquerda, -X na direita); o polegar passa por cima dela.
func _poe_dedos(i: int, n: String, mb: Basis, mp: Vector3, me: float) -> void:
	var j: Dictionary = _juntas[i]
	var d: Array = _dedos[i]
	var sg := 1.0 if i == 0 else -1.0
	if j.has("d3a"):   # o anelar acompanha os vizinhos: fica entre o médio e o mindinho (as poses continuam com 9 números)
		d = d + [lerpf(float(d[2]), float(d[4]), 0.5), lerpf(float(d[3]), float(d[5]), 0.5)]
	for k in 4:
		var a := "d%da" % k
		if not j.has(a):
			continue
		var b := "d%db" % k
		var q: int = k * 2 if k < 3 else 9   # onde a dobra deste dedo está em d
		var leque := (1.0 - clampf(float(d[q]), 0.0, 1.0)) * float([0.12, 0.04, -0.13, -0.04][k])   # abertos, eles se afastam
		if k == 2:   # fechando, o mindinho se inclina para a base do polegar
			leque += 0.09 * smoothstep(0.6, 1.4, float(d[4]))
		var solto: Vector3 = (j[b] as Vector3) - (j[a] as Vector3)   # fechando, os dedos se juntam lado a lado (o leque do modelo some)
		var junta := atan2(solto.z, -solto.y) * smoothstep(0.2, 1.2, float(d[q]))
		var ba := mb * Basis(Vector3.RIGHT, leque) * Basis(Vector3.BACK, float(d[q]) * sg) * Basis(Vector3.RIGHT, junta)
		var pa := mp + mb * ((j[a] as Vector3) * me)
		# a ponta endireita ANTES de dobrar: na ordem trocada ela abria em leque com a mão fechada
		var bb := mb * Basis(Vector3.RIGHT, leque) * Basis(Vector3.BACK, (float(d[q]) + float(d[q + 1])) * sg) * Basis(Vector3.RIGHT, junta * 1.3)
		_osso(a + "_" + n, Transform3D(ba, pa), Vector3.ONE * me)
		var pb := pa + ba * (((j[b] as Vector3) - (j[a] as Vector3)) * me)
		_osso(b + "_" + n, Transform3D(bb, pb), Vector3.ONE * me)
		var c := "d%dc" % k
		if j.has(c):   # junta da ponta: só enrola de verdade quando a mão fecha (num punho: nó 85°, meio 105°, ponta 65°)
			var pt := 1.13 * smoothstep(1.0, 1.65, float(d[q + 1])) * smoothstep(0.7, 1.35, float(d[q]))
			var bc := mb * Basis(Vector3.RIGHT, leque) * Basis(Vector3.BACK, (float(d[q]) + float(d[q + 1]) + pt) * sg) * Basis(Vector3.RIGHT, junta * 1.3)
			_osso(c + "_" + n, Transform3D(bc, pb + bb * (((j[c] as Vector3) - (j[b] as Vector3)) * me)), Vector3.ONE * me)
	if j.has("pola"):
		var cruza := smoothstep(0.55, 0.75, float(d[7]))   # punho fechado: o polegar deita por cima dos dedos
		# joinha (índice 8 alto): a base gorda sobe inclinada, vindo do lado do pulso, e só a ponta curva para trás. Reto a 90 graus parecia quebrado
		var v: Vector3 = (j.polb as Vector3) - (j.pola as Vector3)
		var r1 := atan2(-v.z, -v.y)
		var pe := smoothstep(0.4, 0.6, float(d[8])) * (1.0 - cruza)
		var ab := lerpf(float(d[8]), PI / 2 - r1 - 0.42, pe)
		var reta := pe * 0.62
		var tam := me * lerpf(1.0, 1.06, pe)
		var ba := mb * Basis(Vector3.UP, -(float(d[6]) + 0.25 * cruza) * sg) * Basis(Vector3.RIGHT, ab)
		var pa := mp + mb * ((j.pola as Vector3) + Vector3(0.022 * cruza * sg, 0.013 * pe, 0.008 * pe)) * me
		var ponta := (ba * Basis(Vector3.UP, -float(d[7]) * sg) * Basis(Vector3.RIGHT, reta)).orthonormalized().slerp((mb * Basis(Vector3.UP, 0.12 * sg) * Basis(Vector3.RIGHT, -(r1 + 1.2))).orthonormalized(), cruza)
		if _agarra[i] != null and _agarra[i].get("alinha", false):
			# Oposição na base do polegar. A falange distal acompanha a lateral do cabo.
			pa += (mb.x * sg * 0.019 + mb.y * 0.009) * me
			var tangente := mb * Vector3(0.05 * sg, -1, 0.29).normalized()
			ponta = Basis(_turn(ponta * v, tangente)) * ponta
		# a barriga do polegar olha para os DEDOS, nunca para fora: ele gira no próprio eixo. No punho deita por cima deles, com a unha para fora
		var rola_p := lerpf(lerpf(0.5, 1.0, smoothstep(0.2, 0.7, float(d[6]))), 1.15, pe)
		rola_p = lerpf(rola_p, 2.8, cruza) * sg
		var eixo_p := v.normalized()
		_osso("pola_" + n, Transform3D(ba * Basis(eixo_p, rola_p * 0.5), pa), Vector3(1.0 + 0.22 * pe, 1.0, 1.0 + 0.34 * pe) * tam)
		if j.has("polc"):
			var meio := ponta * Basis(eixo_p, rola_p)
			var passo: Vector3 = j.polc - j.polb
			var fim := pa + ba * (v * tam) + meio * (passo * tam)
			var flex := 0.0
			if _agarra[i] != null:
				flex = 0.62 if _agarra[i].get("alinha", false) else 0.22
			var para := (meio * passo).normalized()
			var dentro := (-mb.x * sg).slide(para).normalized()
			var distal := Basis(_turn(para, para * cos(flex) + dentro * sin(flex))) * meio
			_osso("polc_" + n, Transform3D(distal, fim), Vector3.ONE * tam)
		_osso("polb_" + n, Transform3D(ponta * Basis(eixo_p, rola_p), pa + ba * (v * tam)), Vector3(1.0 + 0.12 * pe, 1.0, 1.0 + 0.12 * pe) * tam)


## Segura uma coisa de verdade: o meio da palma vai ao ponto, os dedos apontam para "dedos" e a palma olha para "palma"
## (direções no mundo). pose = nome em MAO ou os nove ângulos. Chame a cada quadro enquanto estiver segurando.
func agarra(i: int, ponto: Vector3, dedos: Vector3, palma: Vector3, pose: Variant = "segura", apoio := false) -> void:
	var d := dedos.normalized()
	var p := (palma - d * palma.dot(d)).normalized()
	_agarra[i] = {"dedos": d, "palma": p, "pose": MAO[pose] if pose is String else pose, "t": 3, "apoio": apoio}
	hold[i] = ponto - (d * 0.06 + p * _palma_g) * body.global_basis.get_scale().x
	_agarra[i].onde = hold[i]
	_agarra[i].ms = Time.get_ticks_msec()


## Mão numa arma: o indicador passa por fora, dobra e a ponta entra na frente do gatilho; os outros fecham no cabo.
## gat = frente do gatilho (no meio da arma), frente = para onde o dedo corre, lado = meia largura da arma ali.
func agarra_gatilho(i: int, gat: Vector3, frente: Vector3, palma: Vector3, lado: float, pose: Array, aperta := 0.0, alinha := false) -> void:
	var j: Dictionary = _juntas[i]
	if not j.has("d0a") or not j.has("d1a"):   # casco: só encosta
		agarra(i, gat - frente.normalized() * 0.05 - palma.normalized() * lado, frente, palma, pose)
		return
	var d := frente.normalized()
	var p := (palma - d * palma.dot(d)).normalized()
	var x := p * (1.0 if i == 0 else -1.0)
	var mb := Basis(x, -d, x.cross(-d))
	var e: float = float(_mao_e[i]) * body.global_basis.get_scale().x
	var l1: float = (j.d0b as Vector3).distance_to(j.d0a) * e
	var l2 := l1 * 0.92
	var a := asin(clampf((lado - l2 + 0.004 * e) / l1, 0.0, 0.85))
	var no := gat + d * (0.0145 * e - l1 * cos(a)) - p * (l1 * sin(a) + l2 - 0.004 * e)
	var q: Array = pose.duplicate()
	q[0] = a
	q[1] = PI / 2 - a + aperta
	_agarra[i] = {"dedos": d, "palma": p, "pose": q, "t": 3, "alinha": alinha}
	hold[i] = no - mb * ((j.d0a as Vector3) * e)
	_agarra[i].onde = hold[i]
	_agarra[i].ms = Time.get_ticks_msec()


## Onde fica (no espaço do corpo) uma coisa encostada na palma como a mão está AGORA. ponto, dedos e palma: no espaço da coisa.
func na_mao(i: int, ponto: Vector3, dedos: Vector3, palma: Vector3, tam: float) -> Transform3D:
	var d := dedos.normalized()
	var p := (palma - d * palma.dot(d)).normalized()
	var s := 1.0 if i == 0 else -1.0
	var m: Transform3D = _mao_x[i]
	var b := (m.basis.orthonormalized() * Basis(p * s, -d, (p * s).cross(-d)).transposed()).scaled_local(Vector3.ONE * tam)
	return Transform3D(b, m.origin + m.basis.orthonormalized() * (Vector3(_palma_g * s, -0.06, 0) * float(_mao_e[i])) - b * ponto)


func agarrando(i: int) -> bool:
	return _agarra[i] != null


## Altura do tampo (ou da borda) embaixo de um ponto do mundo; -INF = fora da mesa.
static func altura_mesa(m: Dictionary, p: Vector3) -> float:
	var x := absf(p.x)
	var z := absf(p.z)
	var a: float = m.a
	var b: float = m.b
	var f: float = m.fora
	if m.get("quadrada", false):
		if x > a + f or z > b + f:
			return -INF
		return m.y if x < a and z < b else m.y + m.topo
	if Vector2(x / (a + f), z / (b + f)).length() > 1.0:
		return -INF
	var tab: Array = m.get("tabuleiro", [])   # [meio lado, altura]: tabuleiro em cima do tampo
	if not tab.is_empty() and x < tab[0] and z < tab[0]:
		return m.y + tab[1]
	return m.y if Vector2(x / (a - m.dentro), z / (b - m.dentro)).length() < 1.0 else m.y + m.topo


## Gestos feitos com a mão virada de verdade (roda de gestos da mesa).
const GESTOS_MAO := ["joinha", "negativo", "ok", "paz", "rock", "apontar", "para", "vem", "xiu", "beijo", "dinheiro", "pirado", "degola", "dedo"]


const MAO_CASCO := [0.0, 0.0, 0.0, 0.0, 1.45, 1.5, 0.0, 0.0, 0.0]


func _mao_do_gesto() -> int:   # com a garrafa na direita, o gesto sai com a esquerda
	if _solta_gesto >= 0 and gesture in GESTOS_MAO:   # começou com uma, vai até o fim com ela (trocava a cada quadro)
		return _solta_gesto
	return 0 if (carry != null or _agarra[1] != null and not _pousada[1]) and cartas == null else 1


## Chegada de gesto: recua um tico, vai rápido, passa do ponto e assenta.
func _chega(t: float) -> float:
	if t < 0.08:
		return -0.12 * smoothstep(0.0, 0.08, t)
	if t < 0.24:
		return lerpf(-0.12, 1.12, smoothstep(0.08, 0.24, t))
	return lerpf(1.12, 1.0, smoothstep(0.24, 0.4, t))


## Mão levantada no salão (Q/E) apontando ou fazendo joinha: vira o pulso e fecha os dedos do jeito certo.
func _mao_levantada() -> void:
	for i in 2:
		if not int(arm_pose[i]) in [5, 6] or hold[i] == null or esq == null or mole != null:
			continue
		var g := body.global_basis.orthonormalized()
		var fora := g.x * (-1.0 if i == 0 else 1.0)
		var ponto: Vector3 = hold[i]
		var casco: bool = not (_juntas[i] as Dictionary).has("pola")
		if int(arm_pose[i]) == 6:
			agarra(i, ponto, g.y - g.z * 0.3 if casco else -g.z * 0.82 - fora * 0.57, -fora if casco else -fora * 0.82 + g.z * 0.57, MAO_CASCO if casco else MAO.joinha)
		else:
			agarra(i, ponto, ponto - ombro_mundo(i), -fora - g.y * 0.35, MAO_CASCO if casco else MAO.aponta)
		hold[i] = ponto   # quem manda no lugar é quem levantou a mão
		_agarra[i].onde = ponto


func _gesto_mao() -> void:
	if not gesture in GESTOS_MAO or _arms.size() < 2 or esq == null:
		return
	if gesture == "apontar" and _gest_at == null:
		return
	var i := _mao_do_gesto()
	if hold[i] != null and not _pousada[i] and _agarra[i] == null:   # a mão está presa em outra coisa
		return
	_pousada[i] = false
	var lado := -1.0 if i == 0 else 1.0
	var x := body.global_transform
	var o: Vector3 = arm_pivots[i].position
	var t := _gest_t
	var entra := smoothstep(0.0, 0.22, t)
	var g := x.basis.orthonormalized()
	var fora := g.x * lado
	var casco: bool = not (_juntas[i] as Dictionary).has("d1a")   # duas unhas e nenhum polegar: uma fica em pé, a outra dobra
	var bicudo := 0.055 if queixo != null else 0.0                 # focinho grande: a mão vai mais para o lado
	match gesture:
		"joinha":
			agarra(i, x * (o + Vector3((0.02 + bicudo) * lado, -0.02 + 0.12 * _chega(t) + 0.02 * sin(PI * clampf((t - 0.5) / 0.2, 0.0, 1.0)), -0.28)), g.y - g.z * 0.3 if casco else -g.z * 0.82 - fora * 0.57, -fora if casco else -fora * 0.82 + g.z * 0.57, MAO_CASCO if casco else (MAO.punho if t < 0.12 else MAO.joinha))   # o punho fecha primeiro, o polegar salta depois
		"negativo":   # polegar para baixo, desce duas vezes
			agarra(i, x * (o + Vector3((0.03 + bicudo) * lado, 0.1 * entra - absf(sin(minf(t, 1.0) * TAU)) * 0.03, -0.28)), -g.y + g.z * 0.2 if casco else -g.z - fora * 0.3, fora, MAO_CASCO if casco else MAO.joinha)
		"ok", "paz", "rock", "para":   # palma para quem está vendo
			var bal := {"paz": sin(t * 7.0) * 0.16, "rock": sin(t * 12.0) * 0.12, "ok": sin(t * 5.0) * 0.05}.get(gesture, 0.0) as float
			var pra_frente := (smoothstep(0.1, 0.24, t) * 0.07 if gesture == "para" else 0.0) + (absf(sin(t * 12.0)) * 0.02 if gesture == "rock" else 0.0)
			agarra(i, x * (o + Vector3((0.055 + bicudo) * lado, 0.05 + 0.12 * entra, -0.24 - pra_frente)), g.y - g.z * 0.12 + g.x * bal, -g.z, MAO.aberta if casco or gesture == "para" else MAO[gesture])
		"vem":   # palma para cima, os dedos chamam
			var f := 0.5 - 0.5 * cos(t * 9.0)
			agarra(i, x * (o + Vector3((0.0 + bicudo) * lado, 0.03 + 0.06 * entra, -0.27 + f * 0.03)), -g.z + g.y * (0.35 + f * 0.3), g.y + g.z * 0.6, [f * 1.1, f * 1.2, f * 1.15, f * 1.25, f * 1.2, f * 1.3, 0.1, 0.1, 0.2])
		"xiu":   # dedo em pé na frente da boca
			var bo: Vector3 = x.affine_inverse() * (mouth.global_position if mouth != null else head.global_position)
			agarra(i, x * (bo + Vector3(0.012 * lado, -0.045, -0.05 - 0.05 * (1.0 - entra))), g.y - fora * 0.1 + g.z * 0.1, -fora + g.z * 0.25, MAO_CASCO if casco else MAO.aponta)
		"beijo":   # encosta os dedos na boca e solta o beijo no ar
			var bo: Vector3 = x.affine_inverse() * (mouth.global_position if mouth != null else head.global_position)
			var sai := smoothstep(0.55, 0.95, t)
			var perto := bo + Vector3(0.02 * lado, -0.05, -0.045)
			agarra(i, x * perto.lerp(o + Vector3(0.03 * lado, 0.14, -0.31), sai), (g.y - fora * 0.25).lerp(-g.z + g.y * 0.35, sai), g.z.lerp(g.y, sai), [lerpf(0.45, 0.0, sai), lerpf(0.4, 0.05, sai), lerpf(0.45, 0.0, sai), lerpf(0.4, 0.05, sai), lerpf(0.45, 0.0, sai), lerpf(0.4, 0.05, sai), 0.3, 0.2, 0.1])
		"dinheiro":   # polegar esfrega nos dedos
			var f := sin(t * 14.0) * 0.16
			agarra(i, x * (o + Vector3((0.02 + bicudo) * lado, 0.06 + 0.09 * entra, -0.27)), g.y - g.z * 0.55 - fora * 0.2, g.z * 0.6 - fora * 0.6 + g.y * 0.3, [0.85 + f, 0.85, 0.9 + f, 0.85, 1.35, 1.4, 0.8 - f, 0.45, 0.0])
		"dedo":   # sobe de uma vez, treme de leve
			var pulo := entra + sin(clampf(t / 0.35, 0.0, 1.0) * PI) * 0.35
			agarra(i, x * (o + Vector3((0.01 + bicudo) * lado, 0.0 + 0.11 * pulo + sin(t * 13.0) * 0.006, -0.28)), g.y - g.z * 0.12, g.z, MAO_CASCO if casco else MAO.dedo)
		"apontar":
			var ombro := x * o
			var d := ((_gest_at as Vector3) - ombro).normalized()
			agarra(i, ombro + d * (0.24 + 0.09 * entra + sin(t * 10.0) * 0.012), d, Vector3.DOWN - fora * 0.35, "aponta")
		"degola":   # mão reta cruzando na frente do pescoço
			var p := smoothstep(0.28, 0.72, t)
			agarra(i, x * Vector3(lerpf(0.15, -0.13, p) * lado, _pescoco_y() + 0.005 - bicudo, -0.17 - bicudo - 0.03 * sin(p * PI)), -fora - g.z * 0.25, Vector3.DOWN, [0.05, 0.05, 0.05, 0.05, 0.05, 0.05, 0.3, 0.2, 0.1])
			if head_fx != null:
				head_fx.rotation.z = lerpf(head_fx.rotation.z, 0.22 * lado * p, 0.2)
		"pirado":   # o dedo gira do lado da cabeça
			var a := t * 10.0
			agarra(i, x * Vector3((_cabeca_x() + 0.075 + cos(a) * 0.022) * lado, _pescoco_y() + 0.24 + sin(a) * 0.028, -0.1), -fora * 0.9 + g.y * 0.55 + g.z * 0.1, -g.z * -0.4 - g.y - fora * 0.4, "aponta")
			if head_fx != null:
				head_fx.rotation.z = lerpf(head_fx.rotation.z, sin(t * 5.0) * 0.1, 0.2)


var _solta_gesto := -1
var _cara_boca := 0.0      # boca aberta pelo gesto (soma com a fala)
var _com_cara := false


## O rosto acompanha o gesto: [humor, olho esquerdo (largura e altura), olho direito, boca].
func _cara_do_gesto(delta: float) -> void:
	var t := _gest_t
	var ativo := gesture in GESTOS_MAO and mole == null and not _popping
	if not ativo and not _com_cara:
		return
	var e := Vector2.ONE
	var d := Vector2.ONE
	_cara_boca = 0.0
	if ativo:
		match gesture:
			"joinha":   # sorriso e uma piscadela
				_humor = "feliz"
				_cara_boca = 0.32
				d = Vector2(1.05, 0.08) if t > 0.45 and t < 0.85 else Vector2(1.0, 0.92)
				e = Vector2(1.06, 1.06)
			"negativo":
				_humor = "triste"
				e = Vector2(1.0, 0.62)
				d = e
				_cara_boca = 0.05
			"ok", "vem":
				_humor = "feliz"
				_cara_boca = 0.22
				e = Vector2(1.04, 1.04)
				d = Vector2(1.0, 0.8)
			"paz", "rock":
				_humor = "feliz"
				_cara_boca = 0.45 + (absf(sin(t * 12.0)) * 0.25 if gesture == "rock" else 0.0)
				e = Vector2(1.06, 0.5) if gesture == "rock" else Vector2(1.05, 1.05)
				d = e
			"para":
				_humor = "bravo"
				e = Vector2(1.08, 0.85)
				d = e
			"xiu":
				_humor = "desconfiado"
				_cara_boca = 0.04
				e = Vector2(1.05, 0.66)
				d = Vector2(1.05, 1.02)
			"beijo":   # olhos fechadinhos, bico, e abre quando manda
				_humor = "feliz"
				var s := smoothstep(0.55, 0.9, t)
				_cara_boca = 0.12 * (1.0 - s) + 0.3 * s
				e = Vector2(1.04, lerpf(0.1, 1.05, s))
				d = Vector2(1.04, lerpf(0.1, 0.12 if t < 1.3 else 1.0, s))
			"dinheiro":
				_humor = "desconfiado"
				_cara_boca = 0.28
				e = Vector2(1.05, 0.7)
				d = Vector2(1.1, 1.12)
			"dedo":   # olhos apertados, boca falando desaforo
				_humor = "bravo"
				e = Vector2(1.04, 0.58)
				d = e
				_cara_boca = 0.12 + maxf(0.0, sin(t * 15.0)) * 0.4
			"apontar":   # uma sobrancelha lá em cima
				_humor = "desconfiado"
				e = Vector2(1.08, 1.12)
				d = Vector2(1.0, 0.68)
				_cara_boca = 0.3 * smoothstep(0.1, 0.3, t)
			"degola":   # aperta os olhos e, na passada, põe a língua para fora
				_humor = "bravo"
				var p := smoothstep(0.28, 0.72, t)
				e = Vector2(1.05, lerpf(0.5, 0.3, p))
				d = Vector2(1.05, lerpf(0.5, 1.1, p))
				_cara_boca = 0.4 * smoothstep(0.55, 0.8, t)
			"pirado":   # um olho arregalado, o outro miúdo, os dois rodando, boca aberta
				_humor = "doido"
				var on := sin(t * 7.0) * 0.12
				e = Vector2.ONE * (1.24 + on)
				d = Vector2.ONE * (0.8 - on)
				_cara_boca = 0.55 + sin(t * 9.0) * 0.2
				var h := head_fx.global_transform
				olhar_para(h * Vector3(cos(t * 9.0) * 1.1, 0.25 + sin(t * 9.0) * 0.9, -1.2), 0.1)
		_humor_ate = _t + 0.25
	var k := clampf(delta * 16.0, 0.0, 1.0)
	var falta := 0.0
	for i in eyes.size():
		var alvo: Vector2 = e if (eyes[i].get_meta("base") as Vector3).x < 0.0 else d
		var q := Vector3(alvo.x, alvo.y, 1.0)
		eyes[i].scale = (eyes[i].scale as Vector3).lerp(q, k)
		falta = maxf(falta, (eyes[i].scale as Vector3).distance_to(Vector3.ONE))
	_com_cara = ativo or falta > 0.01
	if not _com_cara:
		for x in eyes:
			x.scale = Vector3.ONE


## Falando, as mãos ajudam: cada palavra puxa um gesto que combina com ela.
const GESTICULA := [
	["pirado", ["doido", "doida", "maluco", "maluca", "louco", "louca", "pirado", "juizo", "endoid"]],
	["degola", ["ja era", "acabou pra", "acabou para", "vou te", "despenar", "depenar", "pescoco", "seu fim", "adeus"]],
	["joinha", ["valeu", "beleza", "joia", "parabens", "tamo junto", "bem jogado", "isso ai", "show de", "mandou bem", "boa jogada", "combinado", "obrigad"]],
	["dinheiro", ["dinheiro", "grana", "ficha", "me deve", "paga ", "banca"]],
	["xiu", ["silencio", "fala baixo", "segredo", "nao conta"]],
	["para", ["para com isso", "nem vem", "calma", "opa opa", "chega"]],
	["vem", ["vem ca", "chega mais", "pode vir", "vem pra", "bora"]],
	["ombros", ["sei la", "fazer o que", "nao sei", "quem sabe", "tanto faz", "paciencia", "acontece"]],
	["pensar", ["hmm", "sera que", "deixa eu ver", "deixa eu pensar", "pensando", "acho que", "calma ai"]],
	["susto", ["socorro", "misericordia", "que isso", "eita", "vixe", "ai meu", "credo"]],
	["comemorar", ["ganhei", "e meu", "e nosso", "viva", "uhul", "campeao"]],
	["apontar", ["voce", "oce", " tu ", " seu ", "ei ", "olha so"]]]


func gesticula(texto: String, secs := 1.5) -> void:
	if gesture != "" or emote != "" or _busy or mole != null or esq == null or armado or walk_speed > 0.3 or bebado > 0.6 or carry != null:
		return
	if (hold[1] != null and not _pousada[1]) or int(arm_pose[1]) != 0:
		return
	var t := preload("res://scripts/conversa.gd").limpa(texto)
	for g in GESTICULA:
		if not (g[1] as Array).any(func(p): return t.contains(p)):
			continue
		if g[0] == "apontar":
			if _quem == null or not is_instance_valid(_quem) or randf() < 0.45:
				return
			gesto("apontar", clampf(secs, 1.0, 1.7), _quem.olhos_mundo() if _quem.has_method("olhos_mundo") else (_quem as Node3D).global_position)
		elif g[0] in GESTOS_MAO or g[0] in ["pensar", "ombros"] or hold[0] == null or _pousada[0]:   # estes usam uma mão só ou as duas livres
			if g[0] in ["ombros"] and hold[0] != null and not _pousada[0]:
				return
			gesto(g[0], clampf(secs, 1.1, 1.8))
		return


func _pescoco_y() -> float:
	return (body.global_transform.affine_inverse() * head.global_position).y if head != null else 0.36


var _cab_x := 0.0
func _cabeca_x() -> float:   # meia largura da cabeça na altura dos olhos
	if _cab_x <= 0.0 and head != null:
		_cab_x = 0.17
		for m in head.find_children("*", "MeshInstance3D", true, false):
			var cx: AABB = head.global_transform.affine_inverse() * (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
			if cx.size.x > 0.2 and cx.size.x < 0.6:
				_cab_x = maxf(_cab_x, minf(cx.end.x, 0.26))
	return _cab_x


func _gesto_usa(i: int) -> bool:
	if gesture == "":
		return false
	if gesture in GESTOS_MAO and esq != null:
		return i == _mao_do_gesto()
	var h: Variant = hold[i]
	hold[i] = null
	var usa := _hand_goal(i, -1.0 if i == 0 else 1.0) != null
	hold[i] = h
	return usa


## Sentado e sem fazer nada: a palma descansa em cima do tampo (nunca dentro dele).
func _pousa_maos() -> void:
	var esc := body.global_basis.get_scale().x
	var fr := -global_basis.orthonormalized().z
	var dir := global_basis.orthonormalized().x
	for i in 2:
		var livre: bool = not _gesto_usa(i) and emote == "" and not _busy and mole == null and int(arm_pose[i]) == 0
		if i == 0 and cartas != null or i == 1 and carry != null:
			livre = false
		if not livre or (hold[i] != null and not _pousada[i]):
			if _pousada[i]:
				_pousada[i] = false
				if not (i == 0 and cartas != null):
					hold[i] = null
			continue
		var d := (fr + dir * (0.22 if i == 0 else -0.22)).normalized()
		var w: Vector3 = body.global_transform * (arm_pivots[i].position + hand_points[i]) + dir * (-1.0 if i == 0 else 1.0) * float(mesa.get("abre", 0.0))
		var h := -INF
		for q in [-0.03, 0.0, 0.04, 0.08, 0.12]:
			h = maxf(h, altura_mesa(mesa, w + d * q * esc))
		if h == -INF:
			continue
		_pousada[i] = true
		w.y = h + 0.014
		agarra(i, w + d * 0.052 * esc, d, Vector3.DOWN, "mesa")


## Meio da palma agora (mundo).
func centro_mao(i: int) -> Vector3:
	var x: Transform3D = _mao_x[i]
	return body.global_transform * (x * Vector3(_palma_g if i == 0 else -_palma_g, -0.052, 0))


## A mão certa para o que estou carregando; no gole (ou na mordida) mão e objeto viram juntos para a boca.
func _pegada() -> Dictionary:
	var p: Dictionary = carry.get_meta("pega", {})
	if p.is_empty():
		p = Pegada.item(str(carry.get_meta("coisa", "")))
		if p.is_empty():
			p = Pegada.auto(carry, carry_grip)
		carry.set_meta("pega", p)
	var b := global_basis.orthonormalized()
	var m := Pegada.mao(p, -b.z, b.x)
	var d: Vector3 = m[0]
	var x: Vector3 = -(m[1] as Vector3 - d * d.dot(m[1])).normalized()
	_carga = Pegada.pega(p, _juntas[1], _palma_g, float(_mao_e[1]) * body.global_basis.get_scale().x, b.inverse() * Basis(x, -d, x.cross(-d)), Vector3.FORWARD, -1.0)
	var vira := Basis(b.x, carry_tilt * (0.8 if p.jeito == "lado" else 0.45))
	return {"dedos": vira * d, "palma": vira * -x, "pose": _carga.pose, "t": 3}


func _punhos(dt: float) -> void:
	for i in 2:
		var alvo := Quaternion(Vector3.UP, _neutro(i))   # mão livre: polegar do lado de dentro do cotovelo, como gente
		var pose: Array = MAO.solta
		var preso: bool = hold[i] != null
		var ag: Variant = _agarra[i]
		if ag == null and i == 1 and carry != null and is_instance_valid(carry) and esq != null:   # coisa na mão: a pegada de cada formato (pegada.gd)
			ag = _pegada()
		if ag != null:
			pose = ag.pose
			var inv := body.global_basis.orthonormalized().inverse()
			var d: Vector3 = inv * (ag.dedos as Vector3)
			var x: Vector3 = inv * (ag.palma as Vector3) * (1.0 if i == 0 else -1.0)
			var g := Basis(x, -d, x.cross(-d)).orthonormalized()
			var nat: Basis = arm_pivots[i].basis * elbow_pivots[i].basis * Basis(_turn(Vector3.DOWN, _arms[i].hand))
			alvo = _pulso_real((nat.orthonormalized().inverse() * g).get_rotation_quaternion(), i)
			if _agarra[i] != null:
				_agarra[i].t -= 1
				var longe: bool = hold[i] != null and (body.global_transform.affine_inverse() * (hold[i] as Vector3)).distance_to(arm_pivots[i].position) > 0.85
				if (_agarra[i].t <= 0 and Time.get_ticks_msec() - int(_agarra[i].ms) > 120) or longe:   # ninguém segura mais: o braço volta junto (ficava esticado até o piano)
					if hold[i] != null and (hold[i] as Vector3).is_equal_approx(_agarra[i].onde):
						hold[i] = null
					_agarra[i] = null
		else:
			var ap := int(arm_pose[i])
			if (ap == 5 or (gesture == "apontar" and i == 1)): pose = MAO.aponta
			elif ap == 6 or (emote == "joinha" and i == 1): pose = MAO.joinha
			elif ap == 4: pose = MAO.arma
			elif emote in ["flexao", "bravo", "boxe"] or gesture == "soco": pose = MAO.punho
			elif _corre > 0.4 and emote == "" and ap == 0 and not preso and not (carry != null and i == 1) and gesture == "": pose = MAO.punho   # correndo: mão fechada
			elif ap in [1, 2] or emote in ["acenar", "comemorar", "palmas", "facepalm", "empurrar"] or emote.begins_with("olho_") or gesture in ["palmas", "comemorar", "susto", "rosto", "facepalm", "ombros"]: pose = MAO.aberta
			elif preso or carry != null and i == 1: pose = MAO.segura
		var pressa := 16.0 + 40.0 * clampf(((_giro[i] as Quaternion).angle_to(alvo) - 0.6) / 0.8, 0.0, 1.0)   # ficou para trás do cotovelo: corre, senão o polegar passa invertido
		_giro[i] = (_giro[i] as Quaternion).slerp(alvo, lerpf(clampf(dt * pressa, 0.0, 1.0), 1.0, _firme[i])).normalized()
		var ds: Array = _dedos[i]
		var solta := pose == MAO.solta
		for q in 9:
			var v := float(pose[q])
			if solta:   # cada dedo respira no próprio tempo
				v += sin(_t * (0.8 + q * 0.07) + i * 2.0 + q * 0.5 + _phase) * 0.07
			elif gesture == "tamborilar" and i == 1 and q % 2 == 0 and q < 6:
				v = 0.25 + maxf(0.0, sin(_t * 18.0 - q * 0.9)) * 0.4
			ds[q] = lerpf(float(ds[q]), v, clampf(dt * (22.0 if ag != null else 11.0), 0.0, 1.0))


var _cru: Array = []
var _visto: Array = []
var _desvio: Array = [Quaternion.IDENTITY, Quaternion.IDENTITY, Quaternion.IDENTITY, Quaternion.IDENTITY]
var _passo_dt := 0.016
var sem_colisao := false   # só para o teste comparar


## Pontos do braço no espaço do corpo: [ombro, cotovelo, pulso, ponta da mão].
func braco_pontos(i: int) -> Array:
	var ap: Node3D = arm_pivots[i]
	var f: float = _arms[i].f
	var e: Vector3 = ap.position + ap.basis * ((_arms[i].elbow as Vector3) * f)
	var b: Vector3 = ap.basis * (elbow_pivots[i].basis * ((_arms[i].hand as Vector3) * f))
	return [ap.position, e, e + b, e + b + b.normalized() * 0.075]


## Focinho, bico ou tromba: [centro, raios] no espaço da cabeça (medidos nos modelos do Blender).
const FOCINHO := {
	"tartaruga": [Vector3(0, 0.14, -0.12), Vector3(0.1, 0.08, 0.1)], "guaxinim": [Vector3(0, 0.13, -0.17), Vector3(0.065, 0.055, 0.105)],
	"coruja": [Vector3(0, 0.15, -0.17), Vector3(0.04, 0.06, 0.09)], "buldogue": [Vector3(0, 0.11, -0.13), Vector3(0.13, 0.09, 0.11)],
	"gata": [Vector3(0, 0.11, -0.12), Vector3(0.08, 0.06, 0.09)], "ziriguidum": [Vector3(0, 0.12, -0.12), Vector3(0.11, 0.08, 0.1)],
	"jonento": [Vector3(0, 0.11, -0.13), Vector3(0.16, 0.13, 0.15)], "jubisco": [Vector3(0, 0.14, -0.17), Vector3(0.07, 0.06, 0.13)], "cavalo": [Vector3(0, 0.13, -0.22), Vector3(0.07, 0.07, 0.14)], "loba": [Vector3(0, 0.14, -0.15), Vector3(0.065, 0.06, 0.12)],
	"coaxo": [Vector3(0, 0.1, -0.1), Vector3(0.15, 0.1, 0.12)], "porco": [Vector3(0, 0.17, -0.15), Vector3(0.09, 0.075, 0.105)],
	"galinha": [Vector3(0, 0.15, -0.17), Vector3(0.045, 0.04, 0.09)], "jacare": [Vector3(0, 0.14, -0.2), Vector3(0.12, 0.09, 0.185)],
	"capivara": [Vector3(0, 0.14, -0.13), Vector3(0.125, 0.11, 0.12)], "caramelo": [Vector3(0, 0.15, -0.17), Vector3(0.075, 0.08, 0.105)],
	"burro": [Vector3(0, 0.11, -0.14), Vector3(0.115, 0.1, 0.125)], "preguica": [Vector3(0, 0.14, -0.11), Vector3(0.09, 0.08, 0.1)],
	"tucano": [Vector3(0, 0.19, -0.24), Vector3(0.055, 0.085, 0.19)], "ovelha": [Vector3(0, 0.13, -0.12), Vector3(0.085, 0.07, 0.09)],
	"chihuahua": [Vector3(0, 0.15, -0.15), Vector3(0.06, 0.05, 0.095)], "macaco": [Vector3(0, 0.12, -0.12), Vector3(0.13, 0.09, 0.11)], "bruna": [Vector3(0, 0.13, -0.16), Vector3(0.1, 0.075, 0.11)],
	"esquilo": [Vector3(0, 0.14, -0.13), Vector3(0.1, 0.07, 0.09)], "leopardo": [Vector3(0, 0.14, -0.13), Vector3(0.1, 0.075, 0.095)],
	"coelho": [Vector3(0, 0.14, -0.12), Vector3(0.09, 0.07, 0.085)], "rato": [Vector3(0, 0.145, -0.2), Vector3(0.06, 0.055, 0.12)], "pantera": [Vector3(0, 0.14, -0.13), Vector3(0.1, 0.08, 0.105)], "pato": [Vector3(0, 0.151, -0.19), Vector3(0.078, 0.045, 0.11)], "maca": [Vector3(0, 0.18, 0), Vector3(0.21, 0.18, 0.205)]}


## Tira o ponto (com raio r) de dentro do tronco, da cabeça e do focinho. Espaço do corpo.
func fora_do_corpo(p: Vector3, r: float) -> Vector3:
	var q := chest.transform.affine_inverse() * p + Vector3(0, PEITO_Y * _grosso.y, 0)
	var y := q.y / _grosso.y
	if y > -0.05 and y < 0.35:
		var m := Silhueta.em(species(), y)   # a silhueta de verdade deste bicho nesta altura
		var rx := m.x * _grosso.x + r
		var rz := (m.y if q.z < 0.0 else m.z) * _grosso.z + r
		var d := Vector2(q.x / rx, q.z / rz)
		if d.length() < 1.0:
			d = d.normalized() if d.length() > 0.01 else Vector2(0, -1)
			q.x = d.x * rx
			q.z = d.y * rz
	p = chest.transform * (q - Vector3(0, PEITO_Y * _grosso.y, 0))
	var c := head.position + Vector3(0, 0.21, 0)
	var rh := Vector3(0.175, 0.165, 0.17) + Vector3.ONE * r
	var h := (p - c) / rh
	if h.length() < 1.0:
		p = c + (h.normalized() if h.length() > 0.01 else Vector3.FORWARD) * rh
	var f: Array = FOCINHO.get(str(look.get("id", "")), []) if not _globos.is_empty() else []
	if not f.is_empty():   # o focinho vira junto com a cabeça
		var x := head.transform * head_fx.transform
		var rf: Vector3 = f[1] + Vector3.ONE * r
		var l: Vector3 = (x.affine_inverse() * p - f[0]) / rf
		if l.length() < 1.0:
			if (f[0] as Vector3).z < -0.05:   # a mão foge para baixo e para a frente, nunca por dentro da cabeça (aos poucos: ligar de uma vez fazia tremer; a maçã não tem focinho)
				l += Vector3(0, -0.35, -0.15) * (1.0 - smoothstep(0.2, 0.5, l.y))
			p = x * ((l.normalized() if l.length() > 0.01 else Vector3.DOWN) * rf + f[0])
	return p


## Colisão do próprio corpo: depois da animação, tira cotovelo, antebraço e mão de dentro do tronco e da cabeça,
## e separa um braço do outro. Mão presa em alguma coisa (carta, taco, copo) fica onde está.
func _desclipar() -> void:
	var fat := maxf(1.0, absf((_shoulder[0] as Vector3).x) / 0.16)
	var dir_ab := Vector3.INF
	for volta in 8:
		var mexeu := false
		for i in 2:
			var side := -1.0 if i == 0 else 1.0
			var pt := braco_pontos(i)
			var e := fora_do_corpo(pt[1], 0.034 * fat)
			var h: Vector3 = pt[2]
			if hold[i] == null:
				h = fora_do_corpo(h, 0.04)
				h += fora_do_corpo(pt[3], 0.036) - (pt[3] as Vector3)
				var meio := (e + h) * 0.5
				h += (fora_do_corpo(meio, 0.034 * fat) - meio) * 1.5
			if e.distance_to(pt[1]) + h.distance_to(pt[2]) > 0.002:
				mexeu = true
				if e.distance_to(pt[1]) > 0.004:   # cotovelo dentro: gira em volta do eixo ombro-mão até achar lugar livre
					var eixo := (h - (pt[0] as Vector3)).normalized()
					var raio: Vector3 = (pt[1] as Vector3) - (pt[0] as Vector3)
					raio -= eixo * raio.dot(eixo)
					var meio0: Vector3 = (pt[1] as Vector3) - raio
					var melhor := 1e9
					for g in 13:
						var ang := (g - 6) * 0.35
						var cand := meio0 + raio.rotated(eixo, ang)
						var custo := cand.distance_to(fora_do_corpo(cand, 0.034 * fat)) + absf(ang) * 0.0035
						if custo < melhor:
							melhor = custo
							e = cand
					if melhor > 0.004 and hold[i] == null:   # braço esticado raspando no corpo: traz a mão para fora e dobra mais
						var sai := fora_do_corpo(e, 0.034 * fat) - e
						h += sai * 1.6
						h = h.lerp((pt[0] as Vector3) + Vector3(0.02 * side, -0.03, -0.2), 0.12) if h.z < 0.02 else h.lerp((pt[0] as Vector3) + Vector3(0.12 * side, -0.12, 0.02), 0.2)
						e += sai
				_mira_braco(i, h, e, side)
		if hold[0] != null and hold[1] != null:
			continue
		var a := braco_pontos(0)
		var b := braco_pontos(1)
		var perto := Geometry3D.get_closest_points_between_segments(a[1], a[3], b[1], b[3])
		var v := perto[1] - perto[0]
		var falta := 0.076 * sqrt(fat) - v.length()
		if falta <= 0.002:
			if not mexeu:
				return
		else:
			# cruzando os braços: um passa por fora do outro; juntando as mãos: cada uma para o seu lado
			var cruzou: bool = (a[2] as Vector3).x > (b[2] as Vector3).x
			var dir := (Vector3(0, 0.35, -1) if cruzou else Vector3(1, 0, 0)).normalized()
			if v.length() > 0.02 and v.dot(dir) > 0.0:
				dir = v.normalized()
			if volta >= 3:   # não coube de lado (a barriga empurra de volta): um braço passa na frente do outro
				if dir_ab == Vector3.INF:
					dir_ab = (dir + Vector3(0, 0.25, -1.2)).normalized()
				dir = dir_ab
			var qa := 0.0 if hold[0] != null else (1.0 if hold[1] != null else 0.5)
			_mira_braco(0, (a[2] as Vector3) - dir * falta * qa * 1.4, (a[1] as Vector3) - dir * falta * qa * 0.5, -1.0)
			_mira_braco(1, (b[2] as Vector3) + dir * falta * (1.0 - qa) * 1.4, (b[1] as Vector3) + dir * falta * (1.0 - qa) * 0.5, 1.0)


func _mira_braco(i: int, mao: Vector3, cotovelo: Vector3, side: float) -> void:
	var f: float = _arms[i].f
	var ap: Node3D = arm_pivots[i]
	_reach(ap, elbow_pivots[i], (_arms[i].elbow as Vector3) * f, (_arms[i].hand as Vector3) * f, mao, cotovelo - ap.position + Vector3(0.02 * side, 0, 0), 1.0)


func _osso(nome: String, x: Transform3D, esc: Vector3) -> void:
	var b := esq.find_bone(nome)
	esq.set_bone_pose_position(b, x.origin)
	esq.set_bone_pose_rotation(b, x.basis.get_rotation_quaternion())
	esq.set_bone_pose_scale(b, esc)


## Coluna com molinha: o peito chega atrasado e passa um pouco do ponto (nada fica duro).
func _mola(delta: float) -> void:
	var dt := clampf(delta, 0.001, 0.033)
	# inércia do corpo todo: arrancou, freou ou virou → a coluna fica para trás e depois passa do ponto
	var emp := Vector3.ZERO
	var pos := global_position if is_inside_tree() else Vector3.ZERO
	var giro := global_rotation.y if is_inside_tree() else 0.0
	if _antes != null and pos.distance_to(_antes) < 1.0:
		var v := (pos - (_antes as Vector3)) / maxf(delta, 0.001)
		var ac := ((v - _vel) / maxf(delta, 0.001)).limit_length(30.0)
		_vel = _vel.lerp(v, 0.4)
		var lo := global_basis.orthonormalized().inverse() * ac
		emp = Vector3(lo.z * 0.012, clampf(angle_difference(_giro_antes, giro) / maxf(delta, 0.001), -8, 8) * -0.05, lo.x * -0.012)
	_antes = pos
	_giro_antes = giro
	_inercia = _inercia.lerp(emp, clampf(dt * 9.0, 0.0, 1.0))
	var antes_v := _peito_v
	# arma longa: o tronco fica de perfil, com o ombro esquerdo na frente, e o braço alcança a telha sem esticar
	_perfil = move_toward(_perfil, 1.0 if de_perfil or armado and _agarra[0] != null and _agarra[1] != null and not nos_olhos else 0.0, dt * 6.0)
	_peito_alvo.y = lerpf(_peito_alvo.y, -PERFIL, _perfil)
	_peito_v += ((_peito_alvo + _inercia - peito) * 120.0 - _peito_v * 11.0) * dt
	peito = (peito + _peito_v * dt).clamp(Vector3(-0.75, -0.95, -0.75), Vector3(0.75, 0.95, 0.75))
	# barriga: chacoalha com o quique do quadril; os gordinhos muito mais
	var gordo := clampf((float(PEITO[species()][1]) - 0.9) * 1.6, 0.25, 1.5)
	var hy := body.position.y
	var ay := clampf((hy - _hip_y) / dt - _hip_v, -1.5, 1.5)
	_hip_v = (hy - _hip_y) / dt
	_hip_y = hy
	_pan_v += (-_pan * 260.0 - _pan_v * 9.0) * dt + ay * 0.55 * gordo + (_peito_v - antes_v).x * 0.05 * gordo
	_pan = clampf(_pan + _pan_v * dt, -0.1 * gordo, 0.1 * gordo)
	_prende_bracos()
	# punhos e dedos moles: seguem a mão com atraso
	for i in 2:
		var pt := braco_pontos(i)
		var m: Vector3 = pt[2]
		if _mao_antes[i] == null:
			_mao_antes[i] = m
		var v := ((m - (_mao_antes[i] as Vector3)) / dt).limit_length(4.0)
		_mao_antes[i] = m
		var eb: Basis = arm_pivots[i].basis * elbow_pivots[i].basis * Basis(_turn(Vector3.DOWN, _arms[i].hand))
		var l := eb.inverse() * v
		var preso: bool = hold[i] != null or (i == 1 and carry != null) or int(arm_pose[i]) in [4, 5]
		var alvo := Vector2.ZERO if preso else Vector2(l.z, -l.x) * 0.42
		var pv: Vector2 = _pulso_v[i]
		pv += ((alvo - (_pulso[i] as Vector2)) * 190.0 - pv * 13.0) * dt
		_pulso_v[i] = pv
		_pulso[i] = ((_pulso[i] as Vector2) + pv * dt).limit_length(0.75)
	_punhos(dt)


## Cabeça modelada no Blender (tools/blender_cabecas.py): olhos, sobrancelhas, orelhas e chapéu são peças separadas.
## Topo da cabeça e largura de cada um: para o chapéu escolhido encaixar.
const HEAD_FIT := {
	"tartaruga": [0.4, 0.95], "guaxinim": [0.385, 1.0], "coruja": [0.385, 1.08], "buldogue": [0.365, 1.02], "gata": [0.385, 1.0],
	"ziriguidum": [0.375, 1.0], "jonento": [0.4, 0.85], "jubisco": [0.385, 0.95], "cavalo": [0.355, 0.88], "loba": [0.385, 1.0], "coaxo": [0.45, 0.85, 0.02], "porco": [0.385, 1.05],
	"galinha": [0.335, 0.82], "jacare": [0.44, 0.8, 0.05], "capivara": [0.37, 0.85], "caramelo": [0.39, 0.95], "burro": [0.4, 0.8],
	"preguica": [0.395, 1.0], "tucano": [0.37, 0.85], "ovelha": [0.44, 1.05], "chihuahua": [0.405, 1.0], "macaco": [0.39, 1.0], "bruna": [0.4, 1.0], "coelho": [0.39, 1.0], "esquilo": [0.395, 0.95], "leopardo": [0.4, 1.1], "rato": [0.375, 0.92], "pantera": [0.4, 1.0], "pato": [0.361, 0.95], "maca": [0.4, 1.1]}


static func _head_scene(id: String) -> PackedScene:
	if not _heads.has(id):
		var path := "res://assets/models/cabeca_%s.glb" % id
		_heads[id] = load(path) if ResourceLoader.exists(path) else null
	return _heads[id]


## Usa o modelo novo? (Opções → Modelo dos personagens; bicho que só existe no novo sempre usa o novo)
func _new_model() -> bool:
	var id := str(look.get("id", ""))
	if _head_scene(id) == null:
		return false
	var st := get_node_or_null("/root/Settings") if is_inside_tree() else (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Settings")
	return st == null or not st.bonecos_classicos or not look.get("classico", true)


func _head_model() -> bool:
	if not _new_model():
		return false
	var id := str(look.id)
	var modelo := "loba_dupla" if id == "loba" and look.get("cabelo", "") == "dupla" else id
	var root := _head_scene(modelo).instantiate() as Node3D
	head_fx.add_child(root)
	var na_boca := str(look.get("boca", ""))
	if species() == "critter" and na_boca == "":   # cigarro aceso no canto da boca
		smoke_from = Vector3(-0.134, 0.155, -0.33)
	for m in root.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.name.begins_with("Fios"):   # bigodes
			_fios = ShaderMaterial.new()
			_fios.shader = preload("res://shaders/fios.gdshader")
			_fios.set_shader_parameter("cor", (mi.mesh.surface_get_material(0) as BaseMaterial3D).albedo_color)
			mi.set_surface_override_material(0, _fios)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 7.0   # de longe um fio desses só cintila
			_fios_no = mi
			continue
		var small := mi.name.begins_with("Pupila")
		for i in mi.mesh.get_surface_count():
			var sm := mi.mesh.surface_get_material(i) as BaseMaterial3D
			var key := sm.resource_name if sm != null else ""
			var hc := sm.albedo_color if sm != null else Color.WHITE
			if (key.begins_with("pele") or key == "maca") and look.has("pele"):   # outra cor de pele/pelo: os tons acompanham
				hc = Color.from_hsv((look.skin as Color).h, (look.skin as Color).s, clampf((look.skin as Color).v * hc.v / maxf((look.skin0 as Color).v, 0.1), 0.0, 1.0))
			if key == "pele_labio":
				hc = (look.skin as Color).darkened(0.42)
			if key == "maca":   # casca pintada (a cor continua sendo a da pele: dá para fazer maçã verde)
				var ca := preload("res://scripts/maca.gd").casca(look.skin, 0.8, 0.055)
				ca.next_pass = _outline
				ca.set_meta("olho", false)
				mi.set_surface_override_material(i, ca)
				continue
			var mt := _mat(hc, not small and key not in ["preto", "olho"])
			if na_boca != "" and species() == "critter" and key in ["filtro", "papel", "brasa"]:   # trocou o cigarro por outra coisa
				mt = StandardMaterial3D.new()
				mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				mt.albedo_color.a = 0.0
			mt.set_meta("olho", small or key in ["olho", "preto"])
			if key in ["ouro", "joia", "joia2"]:
				mt.metallic = 0.4
				mt.roughness = 0.25
			if not small and key not in ["olho", "preto", "ouro", "joia", "joia2", "dente", "metal", "perola", "maca", "brasa", "arminho"]:
				_pelucia(mt, 1.0 if key in ["boca", "boca_ceu", "goela", "lingua"] else 0.0)
			mi.set_surface_override_material(i, mt)
	var er := 0.055
	for s in ["E", "D"]:
		var e := root.find_child("Olho_" + s, true, false) as MeshInstance3D
		e.set_meta("base", e.position)
		eyes.append(e)
		er = maxf(e.mesh.get_aabb().size.y * 0.42, 0.04)
		var p := e.find_child("Pupila_" + s, true, false) as Node3D
		p.set_meta("range", e.mesh.get_aabb().size.x * 0.13)
		pupils.append(p)
		var globo := Olhos.montar(e, p, _mat.bind(false), PALPEBRA.get(str(look.get("id", "")), look.skin), str(look.get("id", "")) == "loba")
		if not globo.is_empty():
			_globos.append(globo)
			if str(look.get("id", "")) in ["coaxo", "jacare"]:   # olho saindo da cabeça: a pálpebra também leva o contorno
				var fio := _outline.duplicate() as ShaderMaterial
				for par in ["grosso", "recua"]:   # a pálpebra é uma esfera de raio 1 encolhida: o traço vai na medida do olho
					fio.set_shader_parameter(par, {"grosso": 0.0068, "recua": 0.009}[par] / float(globo.meio.y))
				for tp: Node3D in globo.tampas:
					((tp.get_child(0) as MeshInstance3D).material_override as BaseMaterial3D).next_pass = fio
		for pair in [["Sobr_", brows], ["Orelha_", ears]]:
			var n := root.find_child(pair[0] + s, true, false) as Node3D
			if n != null:
				n.set_meta("base", n.position)
				n.set_meta("rot", n.rotation)
				pair[1].append(n)
	var b := root.find_child("Boca", true, false) as Node3D
	_boca_no = b
	mouth_wide = b.scale.x
	_hide_mouth = true
	_mouth(b.position + Vector3(0, 0, 0.012))
	queixo = root.find_child("Cabeca", true, false) as MeshInstance3D
	_forma_boca = queixo.find_blend_shape_by_name("abre") if queixo != null else -1
	_forma_chao = queixo.find_blend_shape_by_name("chao") if queixo != null else -1
	_forma_lingua = queixo.find_blend_shape_by_name("lingua_lado") if queixo != null else -1
	if _forma_boca < 0:
		queixo = null
	_sorriso = root.find_child("Sorriso", true, false) as Node3D
	_cabeca = root
	var lg := MeshInstance3D.new()   # linguinha no fundo da boca
	lg.mesh = mouth.mesh
	lg.material_override = _mat(Color(0.95, 0.42, 0.48), false)
	lg.scale = Vector3(0.62, 0.42, 0.7)
	lg.position = Vector3(0, -0.026, -0.018)
	mouth.add_child(lg)
	var fit: Array = HEAD_FIT.get(id, [0.38, 1.0])
	var hat := str(look.get("hat", ""))
	var own := root.find_child("Chapeu", true, false) as Node3D
	if own != null:
		own.visible = hat == ""
		if hat == "":
			Roupas._tinta_depois(self, own, "cor_hat")
	Roupas.chapeu(self, hat, fit[0], fit[1], fit[2] if fit.size() > 2 else 0.0, root.find_child("Cabeca", true, false) as MeshInstance3D, maxf(eyes[0].position.y, eyes[1].position.y) + er * 1.1)
	Roupas.rosto(self, str(look.get("rosto", "")), [eyes[0].position, eyes[1].position], er, b.position, fit[1], root.find_child("Cabeca", true, false) as MeshInstance3D)
	Roupas.na_boca(self, na_boca, root.find_child("Cabeca", true, false) as MeshInstance3D, b.position, _meia_boca(b))
	return true


## Metade da largura do sorriso (ou da boca, se o bicho não tem um desenhado).
func _meia_boca(b: Node3D) -> float:
	var s := _sorriso as MeshInstance3D
	return clampf(s.mesh.get_aabb().size.x * 0.5, 0.03, 0.09) if s != null else clampf(0.05 * b.scale.x, 0.03, 0.08)


func species() -> String:
	return str(look.get("species", "human"))


# ---------------------------------------------------------------- formas

## A sombra de desenho (shaders/cel.gdshader): uma só para todos os bonecos.
static var _cel_m: ShaderMaterial

static func _cel() -> ShaderMaterial:
	if _cel_m == null:
		_cel_m = ShaderMaterial.new()
		_cel_m.shader = preload("res://shaders/cel.gdshader")
	return _cel_m


func _mat(c: Color, outline := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED   # brilho só no que brilha: na pele clara virava mancha branca
	m.roughness = 0.95   # as lâmpadas só dão a cor, bem espalhadas: quem desenha a sombra é o shaders/cel.gdshader
	m.metallic_specular = 0.35
	m.rim_enabled = true
	m.rim = 0.25
	if outline:
		m.next_pass = _outline
	return m


## Pelinho de boneco de pano: textura bem clara que só tira um tico de luz (feltro = 1: o avesso da boca, mais marcado).
func _pelucia(m: StandardMaterial3D, feltro: float) -> void:
	m.albedo_texture = preload("res://assets/roupas/feltro.png") if feltro > 0.5 else preload("res://assets/roupas/pelucia.png")
	m.texture_repeat = true


func _put(parent: Node3D, mesh: Mesh, c: Color, pos: Vector3, sc := Vector3.ONE, rot := Vector3.ZERO, outline := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(c, outline)
	mi.position = pos
	mi.scale = sc
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


func _ball(parent: Node3D, r: float, c: Color, pos: Vector3, sc := Vector3.ONE, outline := true) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2
	s.radial_segments = 18
	s.rings = 9
	return _put(parent, s, c, pos, sc, Vector3.ZERO, outline)


func _cone(parent: Node3D, r: float, h: float, c: Color, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = 0.0
	m.bottom_radius = r
	m.height = h
	m.radial_segments = 12
	return _put(parent, m, c, pos, Vector3.ONE, rot)


func _cyl(parent: Node3D, r: float, h: float, c: Color, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = h
	m.radial_segments = 20
	return _put(parent, m, c, pos, Vector3.ONE, rot)


func _ring(parent: Node3D, r: float, c: Color, pos: Vector3) -> MeshInstance3D:
	var m := TorusMesh.new()
	m.inner_radius = r - 0.008
	m.outer_radius = r
	m.rings = 20
	m.ring_segments = 6
	return _put(parent, m, c, pos, Vector3.ONE, Vector3(90, 0, 0), false)


## Cápsula de "a" até "b" (braços, pernas, rabo).
func _limb(parent: Node3D, a: Vector3, b: Vector3, r: float, c: Color) -> MeshInstance3D:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = a.distance_to(b) + r * 2
	m.radial_segments = 12
	m.rings = 4
	var mi := _put(parent, m, c, Vector3.ZERO)
	var y := (b - a).normalized()
	var x := y.cross(Vector3(0, 0, 1))
	if x.length() < 0.01:
		x = y.cross(Vector3(1, 0, 0))
	x = x.normalized()
	mi.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2)
	return mi


## Peça do corpo feita no Blender. Com "b": estica de "a" até "b" (a malha mede "length" para baixo).
func _pinta_peca(mi: MeshInstance3D, cols: Dictionary) -> void:
	var mesh := mi.mesh
	for i in mesh.get_surface_count():
		var sm := mesh.surface_get_material(i)
		var key := sm.resource_name if sm != null else "pele"
		var c: Color = (sm as BaseMaterial3D).albedo_color if key.begins_with("cor_") else cols.get(key, cols.get("pele", Color.WHITE))   # cor_*: cor própria do modelo
		var pm := _mat(c, key != "botao")
		if key in ["camisa", "manga"]:
			Roupas.estampar(pm, str(look.get("estampa", "")))
		mi.set_surface_override_material(i, pm)


func _part(parent: Node3D, name: String, cols: Dictionary, a: Vector3, b := Vector3.INF, length := -1.0) -> MeshInstance3D:
	if not _parts.has(name):
		var ps: PackedScene = load("res://assets/models/corpo_%s.glb" % name)
		var inst := ps.instantiate()
		var found := inst.find_children("*", "MeshInstance3D", true, false)
		_parts[name] = (found[0] as MeshInstance3D).mesh
		inst.free()
	var mesh: Mesh = _parts[name]
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	_pinta_peca(mi, cols)
	parent.add_child(mi)
	if b == Vector3.INF:
		mi.position = a
		return mi
	var full: float = {"braco_sup": 0.22, "braco_inf": 0.2, "coxa": 0.26, "canela": 0.26, "canela_ave": 0.26}.get(name, 0.2) if length < 0 else length
	var y := (a - b).normalized()
	var x := y.cross(Vector3(0, 0, 1))
	if x.length() < 0.01:
		x = y.cross(Vector3(1, 0, 0))
	x = x.normalized()
	var stretch := a.distance_to(b) / full if length < 0 else 1.0
	mi.transform = Transform3D(Basis(x, y * stretch, x.cross(y)), a)
	return mi


static var _canelas := {}

## Material do pano que cobre a canela, medido "alto" acima do tornozelo (null = pele de fora: sem calça ali).
func _pano_da_canela(alto: float) -> Material:
	var pecas := esq.find_children("*", "MeshInstance3D", false, false)
	var qual: String = _chibi().resource_path
	if not _canelas.has(qual):
		var o := esq.get_bone_global_rest(esq.find_bone("pe_E")).origin
		var melhor := [-1, -1, 0.0]
		var raio := 0.0
		for i in pecas.size():
			var m: Mesh = (pecas[i] as MeshInstance3D).mesh
			for s in m.get_surface_count():
				var soma := 0.0
				var n := 0
				for v: Vector3 in m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
					var p := v - o
					if p.y > alto and p.y < alto + 0.035 and Vector2(p.x, p.z).length() < 0.075:
						soma += Vector2(p.x, p.z).length()
						n += 1
				if n > 12 and soma / n > raio:
					raio = soma / n
					melhor = [i, s, raio]
		_canelas[qual] = melhor
	var q: Array = _canelas[qual]
	if q[0] < 0 or q[0] >= pecas.size():
		return null
	var mi: MeshInstance3D = pecas[q[0]]
	var nome := str(mi.mesh.surface_get_material(q[1]).resource_name)
	if nome.begins_with("pele") or nome == "cor_pe":
		return null
	return mi.get_active_material(q[1])


## 1ª pessoa: a câmera (que não desenha a camada 2) vê o corpo e os braços, menos a cabeça e o rabo.
func olhos(sim: bool) -> void:
	if sim == nos_olhos:
		return
	nos_olhos = sim
	for c in [_outline] + _contornos:
		c.set_shader_parameter("grosso", 0.0045 if sim else 0.0068)
	if not sim:
		_apply_layer(self)
		return
	var antes := layer
	layer = 1
	_apply_layer(self)
	layer = 2
	_apply_layer(head)
	if tail != null:
		_apply_layer(tail)
	layer = antes


func _apply_layer(n: Node) -> void:
	if n is VisualInstance3D:
		(n as VisualInstance3D).layers = layer
	for c in n.get_children():
		_apply_layer(c)


# ---------------------------------------------------------------- corpo e cabeça

## Corpo de cada bicho nos modelos novos (tools/blender_corpos.py): formato do tronco, mão e pé.
const FORMA := {
	"tortoise": ["pera", "pata", "pata"], "raccoon": ["normal", "pata", "pata"], "owl": ["pera", "pena", "ave"], "bulldog": ["forte", "pata", ""],
	"cat": ["fina", "pata", "pata"], "lion": ["forte", "pata", "pata"], "hippo": ["gordo", "pata", "pata"], "critter": ["fina", "pata", "pata"], "horse": ["normal", "casco", "casco"], "wolf": ["fina", "pata", "pata"],
	"frog": ["pera", "ra", "ra"], "pig": ["redondo", "casco", "casco"], "chicken": ["pera", "pena", "ave"], "gator": ["forte", "escama", "garra"],
	"capybara": ["redondo", "pata", "pata"], "dog": ["normal", "pata", "pata"], "donkey": ["fina", "casco", "casco"], "sloth": ["pera", "garra", "garra"],
	"toucan": ["fina", "pena", "ave"], "sheep": ["redondo", "casco", "casco"], "chihuahua": ["fina", "pata", "pata"], "monkey": ["normal", "pata", "pata"], "dachshund": ["normal", "pata", "pata"], "rabbit": ["fina", "pata", "pata"], "squirrel": ["fina", "pata", "pata"], "snowleopard": ["normal", "pata", "pata"], "duck": ["pera", "pena", "ave"], "rat": ["fina", "pata", "pata"], "panther": ["normal", "pata", "pata"], "apple": ["normal", "", ""]}
## Formato → [escala da roupa por cima, largura dos ombros, grossura dos braços e pernas]
const MEDIDA := {"gordo": [Vector3(1.5, 1, 1.62), 1.34, 1.42], "redondo": [Vector3(1.22, 1, 1.36), 1.14, 1.16], "pera": [Vector3(1.08, 1, 1.08), 0.98, 1.0], "forte": [Vector3(1.14, 1, 1.18), 1.16, 1.24],
	"fina": [Vector3(0.94, 1, 0.95), 0.95, 0.9], "normal": [Vector3(1.03, 1, 1.05), 1.0, 1.04]}

func _pe_cols(cols: Dictionary, sp: String) -> Dictionary:
	if sp != "frog":
		return cols
	var c := cols.duplicate()
	c["pele"] = Color(1.0, 0.45, 0.1)
	return c


func _build_body() -> void:
	var skin: Color = look.get("skin", Color.WHITE)
	var shirt: Color = look.get("shirt", Color.GRAY)
	var sp := species()
	var dressed := look.has("camisa") or look.has("roupa") or look.has("estampa") or look.has("desenho")   # a pessoa escolheu a roupa
	if look.has("camisa"):
		shirt = Roupas.cor(look.camisa)
	var kind := Roupas.tipo(look)
	if kind == "sem":
		shirt = skin
	if kind in ["terno", "farda"]:
		shirt = Roupas.cor_traje(look)
	var arm: Color = skin if sp != "human" or dressed else shirt
	var naked: bool = (sp in ["frog", "chihuahua"] and not dressed and kind == "") or (kind == "nu" and sp != "human")   # ao natural: só pelo, com a barriga mais clara
	if naked:
		shirt = skin
	# corpo modelado no Blender (tools/blender_corpo.py): cada material recebe a cor do personagem
	var pants := shirt.darkened(0.5) if kind != "sem" else Color(0.2, 0.28, 0.5)
	var bird: bool = sp in ["chicken", "toucan", "duck"]
	var shoe := Color(1.0, 0.45, 0.1) if sp == "frog" or bird else Color(0.42, 0.17, 0.06) if sp == "apple" else Color(0.12, 0.08, 0.06)   # o do Seu Maçã é o mesmo de quando ele trabalha
	if look.has("calca"):
		pants = Roupas.cor(look.calca)
	if look.has("sapato"):
		shoe = Roupas.cor(look.sapato)
	var forma: Array = FORMA.get(sp, []) if _new_model() else []
	var med: Array = MEDIDA[forma[0]] if not forma.is_empty() else [Vector3.ONE, 1.0, 1.0]
	var calcado := Roupas.calcado(look)
	if calcado != "" and not look.has("sapato"):
		shoe = Roupas.COR_CALCADO[calcado]
	var pe := str(forma[2]) if not forma.is_empty() and not look.has("sapato") else ""   # escolheu sapato: põe o sapato
	var cols := {"gola": shirt.darkened(0.22), "camisa": shirt, "calca": pants, "cinto": Color(0.1, 0.07, 0.05), "botao": Color(0.95, 0.85, 0.5),
		"manga": shirt, "pele": arm, "luva": Color(0.98, 0.98, 0.96), "sapato": shoe, "sola": shoe.darkened(0.45)}
	if naked and not look.has("calca"):   # sapo pelado: só uma bermudinha
		cols["calca"] = skin
	if naked and not look.has("sapato") and not bird and sp != "frog":
		cols["sapato"] = skin.darkened(0.12)
		cols["sola"] = skin.darkened(0.45)
	if kind == "regata":
		cols["manga"] = arm
	var arm_cols := cols.duplicate()
	if kind in ["longa", "terno", "farda", "padrao"]:
		arm_cols["pele"] = shirt
	var leg_cols := cols.duplicate()
	if kind == "saia":
		leg_cols["calca"] = skin
	var trunk: Node3D = body
	var soft := _chibi() != null
	if soft:
		cols["barriga"] = skin.lerp(Color(1, 0.96, 0.86), 0.6) if kind == "sem" and sp != "human" else shirt
		cols["_estampa"] = kind != "sem" and not naked
		cols["pele"] = look.get("pata", skin) if not look.has("pele") else skin   # patas de outra cor
		cols["braco"] = shirt if kind in ["longa", "terno", "farda"] else arm
		cols["perna"] = skin if kind == "saia" or (naked and not look.has("calca")) else cols["calca"]
		if naked:
			cols["barriga"] = {"frog": Color(0.86, 0.92, 0.55), "chihuahua": Color(0.98, 0.94, 0.88), "toucan": Color(1, 0.97, 0.85), "gator": Color(0.85, 0.9, 0.55), "tortoise": Color(0.85, 0.83, 0.5),
				"rabbit": Color(1, 0.99, 0.98), "squirrel": Color(1, 0.93, 0.8), "snowleopard": Color(0.99, 0.98, 0.95), "rat": Color(0.85, 0.79, 0.76), "panther": Color(1.0, 0.83, 0.89), "duck": Color(0.92, 0.9, 0.86), "monkey": Color(0.96, 0.78, 0.58), "bulldog": Color(0.96, 0.88, 0.74), "sheep": Color(0.99, 0.95, 0.88)}.get(sp, skin.lerp(Color(1, 0.96, 0.86), 0.55))
			cols["gola"] = skin
			cols["camisa"] = skin
			cols["manga"] = skin
		if kind == "sem":
			cols["gola"] = skin
		if _de_traje:
			var farda := kind == "farda"
			cols.merge({"_farda": farda, "calca": Roupas.cor(look.calca) if look.has("calca") else shirt.darkened(0.12), "lapela": shirt.darkened(0.22 if not farda else 0.12),
				"social": Color(0.97, 0.97, 0.96), "gola": Color(0.97, 0.97, 0.96), "braco": Color(0.97, 0.97, 0.96), "lenco": Color(0.97, 0.97, 0.96) if not farda else shirt,
				"gravata": Roupas.cor(look.cor_pescoco) if look.has("cor_pescoco") else Color(0.08, 0.08, 0.1) if not Roupas.mafioso(look) else Color(0.86, 0.1, 0.14), "botao": Color(0.12, 0.12, 0.14) if not farda else shirt}, true)
			cols["perna"] = cols["calca"]
			if Roupas.mafioso(look):
				cols["lenco"] = Color(0.86, 0.1, 0.14)
				cols["lapela"] = Color(0.075, 0.075, 0.1)
		if not _normal:
			_grosso = Vector3(1.14, 1.4, 1.14)
		_build_chibi(cols)
		chest = Node3D.new()
		chest.position.y = PEITO_Y * _grosso.y
		body.add_child(chest)
		trunk = Node3D.new()
		trunk.position.y = -chest.position.y
		trunk.scale = Vector3(0.95, CHIBI, 0.95) if _normal else Vector3(1.08, 0.97, 1.08)
		chest.add_child(trunk)
		med = [Vector3(PEITO[sp][0], 1, PEITO[sp][1]), 1.0, 1.0]
	elif standing:
		trunk = Node3D.new()
		trunk.scale = Vector3(0.95, CHIBI, 0.95)
		body.add_child(trunk)
	var torso: Node3D = null if soft else _part(trunk, "tronco" if forma.is_empty() else "tronco_" + str(forma[0]), cols, Vector3.ZERO)
	var over := Node3D.new()   # roupa por cima acompanha o formato do corpo
	over.scale = med[0]
	trunk.add_child(over)
	Roupas.corpo(self, over, look, shirt, pants)
	if not soft and kind == "sem" and sp not in ["human", "frog"]:   # sem camisa: barriga clarinha
		_ball(over, 0.12, skin.lerp(Color(1, 0.96, 0.86), 0.6), Vector3(0, 0.27, -0.058), Vector3(0.95, 1.35, 0.68), false)
	if not soft and forma.is_empty() and sp == "hippo":   # um pouco mais largo, mas sem virar bola
		torso.scale = Vector3(1.12, 1.0, 1.1)
	if naked and not soft and sp == "frog":
		_ball(over, 0.13, Color(0.86, 0.92, 0.55), Vector3(0, 0.3, -0.06), Vector3(0.95, 1.3, 0.62), false)   # barriga clara
		for k in 7:   # pintinhas nas costas
			var a := k * 1.7
			_ball(over, 0.016, skin.darkened(0.3), Vector3(sin(a) * 0.12, 0.22 + k * 0.045, 0.115), Vector3.ONE, false)
	if sp == "lion" and not dressed and not _new_model():   # casaco de pele e correntão de ouro
		for k in 9:
			var a := PI * (0.15 + 0.7 * k / 8.0)
			_ball(over, 0.065, Color(0.45, 0.32, 0.22), Vector3(cos(a) * 0.17, 0.5 - sin(a) * 0.02, -0.03 - sin(a) * 0.1))
		for k in 9:
			var a := PI * (0.2 + 0.6 * k / 8.0)
			_ball(over, 0.016, Color(1.0, 0.8, 0.2), Vector3(cos(a) * 0.1, 0.47 - sin(a) * 0.12, -0.13), Vector3.ONE, false)
		_ball(over, 0.032, Color(1.0, 0.82, 0.25), Vector3(0, 0.34, -0.14))
	if sp == "tortoise" and str(look.get("costas", "")) == "" and not forma.is_empty():
		_part(over, "casco", {}, Vector3.ZERO)
	elif sp == "tortoise" and str(look.get("costas", "")) == "":   # casco nas costas
		_ball(trunk, 0.24, Color(0.4, 0.3, 0.15), Vector3(0, 0.32, 0.12), Vector3(1.0, 1.15, 0.65))
		_ball(trunk, 0.19, Color(0.55, 0.42, 0.2), Vector3(0, 0.33, 0.17), Vector3(0.95, 1.1, 0.5))
	for s in [-1.0, 1.0]:
		var shoulder := Vector3(0.148 * s, 0.43, 0)
		var elbow := Vector3(0.26 * s, 0.28, -0.14)
		var hand := Vector3(0.17 * s, 0.4, -0.36)
		var ap: Node3D = body        # pai do braço
		var o := Vector3.ZERO        # origem do pai
		if _normal:   # pivô no ombro (balança, levanta com Q/E) e no cotovelo (dobra)
			shoulder = Vector3(0.125 * s, 0.43 * CHIBI, 0)
			elbow = Vector3(0.2 * s, 0.18, -0.01)
			hand = Vector3(0.21 * s, 0.04, -0.04)
		shoulder.x *= med[1]   # corpo largo: braços mais para fora
		elbow.x += (float(med[1]) - 1.0) * 0.2 * s
		hand.x += (float(med[1]) - 1.0) * 0.23 * s
		if soft and not _normal:   # sentado: o mesmo braço do boneco em pé (o desenho antigo saía 30% mais comprido)
			var se := (elbow - shoulder) * BRACO_SENTADO
			hand = shoulder + se + (hand - elbow) * BRACO_SENTADO
			elbow = shoulder + se
		if soft:   # juntas no lugar dos ossos do modelo
			var omb := absf(esq.get_bone_global_rest(esq.find_bone("braco_E")).origin.x)
			if _normal:
				shoulder.x = omb * s
				elbow = shoulder + Vector3(0.38 * omb * s, -0.12, -0.01) * BRACO_K
				hand = elbow + Vector3((0.01 + (omb - 0.145) * 0.4) * s, -0.14, -0.035) * BRACO_K
			else:
				shoulder.x = omb * 1.1 * s
				hand.x += shoulder.x + 0.1 * BRACO_SENTADO * s - elbow.x
				elbow.x = shoulder.x + 0.1 * BRACO_SENTADO * s
			_shoulder.append(shoulder)
		ap = Node3D.new()
		ap.position = shoulder
		body.add_child(ap)
		o = shoulder
		arm_pivots.append(ap)
		var sup: Node3D = Node3D.new() if soft else _part(ap, "braco_sup", arm_cols, Vector3.ZERO, elbow - o)
		if soft:
			ap.add_child(sup)
		var fat := Vector3(med[2], 1, med[2])
		_palma_g = 0.029 * maxf(1.0, sqrt(float(med[2])))
		sup.basis = sup.basis.scaled_local(fat)
		var hp := Node3D.new()       # antebraço e mão
		hp.position = elbow - o
		ap.add_child(hp)
		var ho := elbow
		elbow_pivots.append(hp)
		var inf: Node3D = Node3D.new() if soft else _part(hp, "braco_inf", arm_cols, Vector3.ZERO, hand - ho)
		if soft:
			hp.add_child(inf)
		inf.basis = inf.basis.scaled_local(fat)
		if soft:
			pass   # a mão já é da mesma malha
		elif not forma.is_empty():   # mão do bicho
			var mc := cols.duplicate()
			if sp == "frog": mc["pele"] = Color(1.0, 0.45, 0.1)
			var mh := _part(hp, "mao_" + str(forma[1]), mc, hand - ho, hand - ho + (hand - elbow).normalized() * 0.1, 0.1)
			mh.basis = mh.basis.scaled_local(Vector3.ONE * lerpf(1.0, med[2], 0.6))
		elif sp == "frog":   # mão laranja com dedos de bolinha
			var orange := Color(1.0, 0.45, 0.1)
			_ball(hp, 0.045, orange, hand - ho, Vector3(1.0, 0.7, 1.1))
			for k in 4:
				var fa := deg_to_rad(-60.0 + k * 40.0)
				var tip := hand + Vector3(sin(fa) * 0.065 * s, 0.0, -cos(fa) * 0.065)
				_limb(hp, hand - ho, tip - ho, 0.011, orange)
				_ball(hp, 0.018, orange, tip - ho, Vector3.ONE, false)
		else:
			_part(hp, "luva", cols, hand - ho, hand - ho + (hand - elbow).normalized() * 0.1, 0.1)
		var fd := (hand - elbow).normalized()   # dedos que aparecem só quando aponta ou faz joinha
		var fi := 0 if s < 0 else 1
		fingers[fi] = [_limb(hp, hand - ho + fd * 0.07, hand - ho + fd * 0.155, 0.016, arm if sp != "frog" else Color(1.0, 0.45, 0.1)),
			_limb(hp, hand - ho + fd * 0.045 + Vector3(0, 0, -0.03), hand - ho + fd * 0.045 + Vector3(0, 0, -0.115), 0.019, arm if sp != "frog" else Color(1.0, 0.45, 0.1))]
		for f in fingers[fi]:
			f.visible = false
		hand_points.append(hand - o if standing or not _normal else Vector3(0.03 * s, -0.17, -0.3))   # na mesa: onde a mão descansa, na borda do tampo
		var kids: Array = []
		for c in hp.get_children():
			if c != inf:
				kids.append([c, (c as Node3D).position])
		_arms.append({"sup": sup, "sup_b": sup.basis, "inf": inf, "inf_b": inf.basis, "kids": kids, "elbow": elbow - o, "hand": hand - ho, "f": 1.0})
		# pernas e sapatões
		var hip := Vector3(0.085 * s * lerpf(1.0, med[1], 0.75), 0.08 * (CHIBI if _normal else 1.0), 0)
		if soft:
			var hr := esq.get_bone_global_rest(esq.find_bone("coxa_" + ("E" if s < 0 else "D"))).origin
			hip = hr
			if standing:
				var lp := Node3D.new()
				lp.position = hip
				body.add_child(lp)
				leg_pivots.append(lp)
				var kp := Node3D.new()
				kp.position = Vector3(0.005 * s, -PERNA, 0)
				lp.add_child(kp)
				knee_pivots.append(kp)
			else:
				_pernas.append([hip, hip + Vector3(0.012 * s, -0.012, -PERNA), hip + Vector3(0.016 * s, -0.012 - PERNA, -PERNA - 0.012)] if _normal else [Vector3(hip.x * 1.1, 0.075, 0), Vector3(hip.x * 1.2, 0.06, -0.32), Vector3(hip.x * 1.2, -0.31, -0.35)])
			var perna: Array = Pernas.T.get(sp, Pernas.T.monkey)
			var gr: float = float(perna[0][7])   # grossura da canela em cima do tornozelo
			if calcado != "":
				var pn := Node3D.new()
				body.add_child(pn)
				var tinta := cols.duplicate()
				tinta.merge({"sapato": shoe, "sola": Color(0.93, 0.91, 0.86) if calcado == "tenis" else shoe.darkened(0.5)}, true)
				var sh := _part(pn, "sapato_" + calcado, tinta, Vector3.ZERO)
				var kx := clampf(gr / 0.036, 0.95, 1.4)
				sh.scale = Vector3(kx, ((perna[2] as Vector3).y - (perna[1] as Vector3).y) / 0.078, lerpf(1.0, kx, 0.5))
				sh.rotation.y = -0.13 * s   # ponta um pouco para fora, como o pé
				_pe_nos.append(pn)
			if str(look.get("barra", "")) in ["comprida", "sino"] and kind != "saia" and (calcado != "bota" or bird or sp == "owl" or str(look.barra) == "sino") and not (kind == "padrao" and sp in Roupas.SEM_BARRA) and not (naked and not look.has("calca")):
				var sino := str(look.barra) == "sino"
				var longa: bool = bird or sp == "owl" or sino
				var pano_: Material = _pano_da_canela(0.185 if bird or sp == "owl" else 0.056)
				if pano_ != null:
					var bn := Node3D.new()
					body.add_child(bn)
					var br := _part(bn, "barra_sino" if sino else "barra_longa" if longa else "barra", cols, Vector3.ZERO)
					br.set_surface_override_material(0, pano_)
					var kb2 := clampf(float(_canelas[_chibi().resource_path][2]) / 0.0355, 0.8, 1.7)   # rente à calça, sem degrau em cima
					br.scale = Vector3(kb2, 1.0, kb2)
					if calcado != "":   # pousa no colarinho do sapato, em vez de furar a lateral dele
						br.scale = Vector3(minf(kb2, 1.15 * _pe_nos[-1].get_child(0).scale.x), 1.0, minf(kb2, 1.15 * _pe_nos[-1].get_child(0).scale.x))
						br.position.y = 0.034 if calcado != "bota" else 0.0
					if longa:
						var jo := MeshInstance3D.new()
						var es := SphereMesh.new()
						es.radius = 0.0392 * br.scale.x
						es.height = es.radius * 2.0
						es.radial_segments = 24
						es.rings = 12
						jo.mesh = es
						jo.material_override = pano_
						body.add_child(jo)
						_joelhos.append([jo, br])
					_barras.append(bn)
		elif standing:   # pivô no quadril e no joelho
			var lp := Node3D.new()
			lp.position = hip
			body.add_child(lp)
			leg_pivots.append(lp)
			var cx := _part(lp, "coxa", leg_cols, Vector3.ZERO, Vector3(0.005 * s, -0.16, 0))
			cx.basis = cx.basis.scaled_local(Vector3(lerpf(1.0, med[2], 0.6), 1, lerpf(1.0, med[2], 0.6)))
			var kp := Node3D.new()
			kp.position = Vector3(0.005 * s, -0.16, 0)
			lp.add_child(kp)
			knee_pivots.append(kp)
			_part(kp, "canela_ave" if pe == "ave" else "canela", leg_cols, Vector3.ZERO, Vector3(0, -0.16, 0), -1.0)
			var sh := _part(kp, "sapato" if pe == "" else "pe_" + pe, _pe_cols(cols, sp), Vector3(0, -0.17, 0))
			if pe != "":
				sh.scale = Vector3.ONE * 1.08
			elif sp == "frog":
				sh.scale = Vector3(1.25, 0.6, 1.1)
		else:   # sentado: coxa para a frente, canela para baixo
			var knee := Vector3(0.1 * s, 0.06, -0.32)
			var foot := Vector3(0.1 * s, -0.34, -0.36)
			_part(body, "coxa", leg_cols, hip, knee)
			_part(body, "canela_ave" if pe == "ave" else "canela", leg_cols, knee, foot)
			_part(body, "sapato" if pe == "" else "pe_" + pe, _pe_cols(cols, sp), foot + Vector3(0, -0.01, 0))
	# rabos
	tail = Node3D.new()
	body.add_child(tail)
	if soft:
		Roupas.panos(self, body, body)
	if not forma.is_empty():   # rabo liso modelado no Blender
		if ResourceLoader.exists("res://assets/models/corpo_rabo_%s.glb" % sp):
			if look.has("pata"):   # o rabo é da cor do corpo, não das patas
				cols = cols.duplicate()
				cols["pele"] = look.get("skin", Color.WHITE)
			if Rabo.TIPOS.has(sp):   # rabo com ossos: corrente de vértebras com física própria (rabo.gd)
				var cena := (load("res://assets/models/corpo_rabo_%s.glb" % sp) as PackedScene).instantiate()
				for m in cena.find_children("*", "MeshInstance3D", true, false):
					_pinta_peca(m, cols)
				rabo = Rabo.new()
				tail.add_child(rabo)
				rabo.add_child(cena)
				rabo.monta(cena, self, sp, Silhueta.em(sp, 0.06).z * _grosso.z - 0.115)   # a raiz encosta no fim da coluna deste corpo
			else:   # penas e pompom: peça dura, só balança
				var rb := _part(tail, "rabo_" + sp, cols, Vector3.ZERO)
				rb.position = Vector3(0, 0.0 if _normal else 0.02, maxf(0.0, Silhueta.em(sp, 0.1).z * _grosso.z - 0.13))
			if Roupas.peca(look, "costas") in ["manto", "capa"] and (rabo == null or sp in Rabo.SOB_A_CAPA and sp != "wolf"):   # cheio demais: fica guardado embaixo do pano
				tail.visible = false
				rabo = null
		return
	if sp == "raccoon":
		for k in 6:
			var f := k / 5.0
			var col := Color(0.15, 0.15, 0.17) if k % 2 == 0 else skin
			_ball(tail, 0.075 - f * 0.015, col, Vector3(0.18 + f * 0.2, 0.05 + f * 0.25 + sin(f * 3.0) * 0.05, 0.15 + f * 0.08))
	elif sp == "cat":
		for k in 7:
			var f := k / 6.0
			_ball(tail, 0.04, skin, Vector3(0.2 + f * 0.12, 0.05 + f * 0.4, 0.15 + sin(f * 4.0) * 0.08))
	elif sp == "critter" and _new_model():   # rabão de raposa
		for k in 7:
			var f := k / 6.0
			_ball(tail, 0.045 + sin(f * PI) * 0.055, skin if k < 5 else Color(1, 0.9, 0.76), Vector3(0.05 + f * 0.24, 0.06 + f * f * 0.3, 0.14 + sin(f * 2.4) * 0.13))
	elif sp in ["lion", "donkey"] and _new_model():   # rabo fino com tufo
		for k in 7:
			var f := k / 6.0
			_ball(tail, 0.02 if k < 6 else 0.05, skin if k < 6 else Color(0.35, 0.17, 0.08), Vector3(0.03 + f * 0.17, 0.08 + sin(f * 3.0) * 0.1, 0.14 + f * 0.17))
	elif sp == "gator":   # rabão com espinhos
		for k in 9:
			var f := k / 8.0
			_ball(tail, 0.1 * (1.0 - f * 0.82), skin, Vector3(sin(f * 2.2) * 0.16, 0.08 - f * 0.04, 0.12 + f * 0.36))
			_cone(tail, 0.02 * (1.2 - f), 0.05, skin.darkened(0.3), Vector3(sin(f * 2.2) * 0.16, 0.08 - f * 0.04 + 0.1 * (1.0 - f * 0.8), 0.12 + f * 0.36))
	elif sp == "pig":   # rabinho enrolado
		for k in 12:
			var f := k / 11.0
			_ball(tail, 0.013, skin, Vector3(cos(f * TAU * 1.6) * 0.035, 0.13 + sin(f * TAU * 1.6) * 0.035, 0.13 + f * 0.08), Vector3.ONE, k % 3 == 0)
	elif sp == "dog":
		for k in 6:
			var f := k / 5.0
			_ball(tail, 0.034 - f * 0.012, skin, Vector3(0.02 + sin(f * 2.0) * 0.05, 0.12 + f * 0.24, 0.14 + sin(f * 2.6) * 0.08))
	elif bird:   # penas do rabo
		for k in 5:
			_ball(tail, 0.05, skin if sp == "chicken" else [Color(0.12, 0.12, 0.16), Color(0.85, 0.15, 0.15)][k % 2], Vector3((k - 2) * 0.05, 0.16 + (0.12 if sp == "chicken" else -0.06) - absf(k - 2) * 0.02, 0.19), Vector3(0.6, 1.9, 0.5))


func _build_head() -> void:
	var skin: Color = look.get("skin", Color.WHITE)
	var sp := species()
	var hs := Vector3.ONE
	match sp:
		"tortoise": hs = Vector3(0.9, 0.95, 1.05)
		"owl": hs = Vector3(1.12, 1.0, 1.0)
		"bulldog": hs = Vector3(1.25, 0.95, 1.0)
		"frog": hs = Vector3(1.3, 0.78, 1.05)
		"hippo": hs = Vector3(1.2, 1.05, 1.1)
		"lion": hs = Vector3(1.05, 1.0, 1.0)
		"critter": hs = Vector3(0.95, 1.12, 1.0)
	_ball(head_fx, 0.19, skin, Vector3(0, 0.2, 0), hs)

	if sp == "human":
		var quad := QuadMesh.new()
		quad.size = Vector2(0.3, 0.3)
		face_quad = MeshInstance3D.new()
		face_quad.mesh = quad
		face_quad.position = Vector3(0, 0.2, -0.193)
		face_quad.rotation_degrees = Vector3(0, 180, 0)
		head_fx.add_child(face_quad)
		_mouth(Vector3(0, 0.13, -0.19))
		mouth.visible = false
		return

	# olhos grandes de desenho animado
	var er := 0.058
	var ex := 0.072
	var ey := 0.25
	var iris := Color(0.05, 0.05, 0.05)
	match sp:
		"owl":
			er = 0.08
			ex = 0.088
			iris = Color(1.0, 0.6, 0.1)
		"bulldog":
			er = 0.05
			ex = 0.085
			ey = 0.26
		"cat":
			iris = Color(0.3, 0.85, 0.3)
		"tortoise":
			er = 0.052
		"frog":
			er = 0.085
			ex = 0.11
			ey = 0.36
			iris = Color(0.95, 0.3, 0.05)
		"hippo":
			er = 0.047
			ex = 0.085
			ey = 0.32
		"critter":
			er = 0.064
			ex = 0.066
			ey = 0.27
			iris = Color(0.2, 0.6, 0.25)
	for s in [-1.0, 1.0]:
		var eye := Node3D.new()
		eye.position = Vector3(ex * s, ey, -0.15)
		eye.set_meta("base", eye.position)
		head_fx.add_child(eye)
		_ball(eye, er, Color(1, 1, 1), Vector3.ZERO, Vector3(1.0, 1.18, 0.7))
		var pupil := Node3D.new()   # íris + pupila + brilho: anda dentro do olho seguindo quem está olhando
		eye.add_child(pupil)
		pupil.set_meta("range", er * (0.18 if sp == "frog" else 0.32))
		pupils.append(pupil)
		if iris != Color(0.05, 0.05, 0.05):
			_ball(pupil, er * 0.55, iris, Vector3(0, 0, -er * 0.55), Vector3(1, 1, 0.5), false)
		if sp == "frog":   # olho vermelho grande, pupila horizontal e pálpebra verde por cima
			_ball(pupil, er * 0.82, iris, Vector3(0, 0, -er * 0.3), Vector3(1, 1, 0.6), false)
			_ball(pupil, er * 0.3, Color(0.03, 0.03, 0.03), Vector3(0, 0, -er * 0.72), Vector3(1.6, 0.8, 0.5), false)
			_ball(eye, er * 1.06, skin, Vector3(0, er * 0.52, 0.01), Vector3(1.0, 0.55, 0.8))
		else:
			_ball(pupil, er * 0.35, Color(0.03, 0.03, 0.03), Vector3(0, 0, -er * 0.7), Vector3(1, 1.2, 0.5), false)
		_ball(pupil, er * 0.12, Color(1, 1, 1), Vector3(er * 0.15, er * 0.2, -er * 0.82), Vector3.ONE, false)
		eyes.append(eye)

	match sp:
		"tortoise":
			_mouth(Vector3(0, 0.12, -0.175))
			_ball(head_fx, 0.08, Color(0.85, 0.85, 0.88), Vector3(0, 0.37, 0.06))   # coque de vó
			_glasses(ex, ey, er)
		"raccoon":
			_ball(head_fx, 0.192, Color(0.12, 0.12, 0.14), Vector3(0, 0.25, -0.005), Vector3(1.03, 0.36, 0.92), false)  # máscara
			_ball(head_fx, 0.075, Color(0.95, 0.95, 0.95), Vector3(0, 0.15, -0.17), Vector3(1.0, 0.75, 1.2))
			_ball(head_fx, 0.028, Color(0.05, 0.05, 0.05), Vector3(0, 0.18, -0.255))
			_mouth(Vector3(0, 0.1, -0.2))
			for s in [-1.0, 1.0]:
				_cone(head_fx, 0.065, 0.13, skin, Vector3(0.12 * s, 0.37, 0.02), Vector3(0, 0, -25 * s))
			# boné virado pra frente
			_ball(head_fx, 0.2, Color(0.85, 0.2, 0.18), Vector3(0, 0.29, 0.0), Vector3(1.0, 0.6, 1.0))
			var brim := BoxMesh.new()
			brim.size = Vector3(0.24, 0.018, 0.16)
			_put(head_fx, brim, Color(0.85, 0.2, 0.18), Vector3(0, 0.32, -0.21), Vector3.ONE, Vector3(-8, 0, 0))
		"owl":
			_cone(head_fx, 0.035, 0.1, Color(1.0, 0.65, 0.15), Vector3(0, 0.16, -0.2), Vector3(-150, 0, 0))
			_mouth(Vector3(0, 0.09, -0.17))
			for s in [-1.0, 1.0]:
				_cone(head_fx, 0.045, 0.12, skin.darkened(0.25), Vector3(0.14 * s, 0.38, 0), Vector3(0, 0, -30 * s))
			_glasses(ex, ey, er)
			# gravata borboleta: no colarinho, logo abaixo do queixo (o tronco em pé é mais curto que o sentado)
			var tie := Node3D.new()
			tie.position = Vector3(0, 0.455 * (CHIBI if _normal else 1.0), -0.118)
			tie.rotation.x = 0.35   # acompanha a curva do peito
			body.add_child(tie)
			for s in [-1.0, 1.0]:
				var wing := _cone(tie, 0.038, 0.066, Color(0.85, 0.15, 0.2), Vector3(0.034 * s, 0, 0), Vector3(0, 0, 90 * s))
				wing.scale = Vector3(1, 1, 0.45)
			_ball(tie, 0.015, Color(0.62, 0.08, 0.13), Vector3(0, 0, -0.006), Vector3(1, 1.15, 0.9))
		"bulldog":
			for s in [-1.0, 1.0]:
				_ball(head_fx, 0.085, skin.lightened(0.15), Vector3(0.075 * s, 0.11, -0.14))   # bochechas
				_ball(head_fx, 0.075, Color(0.35, 0.22, 0.12), Vector3(0.22 * s, 0.24, 0.0), Vector3(0.5, 1.2, 0.9))  # orelhas
				var tooth := BoxMesh.new()
				tooth.size = Vector3(0.022, 0.035, 0.015)
				_put(head_fx, tooth, Color(1, 1, 0.95), Vector3(0.04 * s, 0.1, -0.215))
			_ball(head_fx, 0.04, Color(0.05, 0.05, 0.05), Vector3(0, 0.18, -0.21), Vector3(1.4, 0.8, 1.0))
			_mouth(Vector3(0, 0.06, -0.19))
			# chapéu de caubói
			_cyl(head_fx, 0.31, 0.015, Color(0.45, 0.28, 0.12), Vector3(0, 0.36, 0))
			_cyl(head_fx, 0.14, 0.13, Color(0.45, 0.28, 0.12), Vector3(0, 0.43, 0))
			_cyl(head_fx, 0.142, 0.03, Color(0.15, 0.1, 0.05), Vector3(0, 0.38, 0))
		"cat":
			_ball(head_fx, 0.022, Color(1.0, 0.55, 0.65), Vector3(0, 0.18, -0.19))
			_mouth(Vector3(0, 0.12, -0.18))
			for s in [-1.0, 1.0]:
				_cone(head_fx, 0.07, 0.15, skin, Vector3(0.15 * s, 0.37, 0.02), Vector3(0, 0, -32 * s))
				for k in 3:
					var a := Vector3(0.05 * s, 0.16, -0.18)
					var b := Vector3(0.2 * s, 0.13 + k * 0.03, -0.16)
					var w := _limb(head_fx, a, b, 0.004, Color(0.95, 0.95, 0.95))
					w.material_override.next_pass = null
			# turbante com joia
			_ball(head_fx, 0.19, Color(0.1, 0.6, 0.58), Vector3(0, 0.33, 0.0), Vector3(1.05, 0.55, 1.05))
			_ball(head_fx, 0.035, Color(0.9, 0.1, 0.2), Vector3(0, 0.36, -0.2))
		"frog":
			mouth_wide = 2.4
			_mouth(Vector3(0, 0.12, -0.2))
			_ball(head_fx, 0.15, Color(0.86, 0.92, 0.55), Vector3(0, 0.08, -0.06), Vector3(1.2, 0.6, 1.0))   # papo claro
			for k in 8:   # pintinhas na cabeça
				var a := k * 0.8 - 2.8
				_ball(head_fx, 0.014, skin.darkened(0.28), Vector3(sin(a) * 0.2, 0.3 + cos(k * 2.1) * 0.03, 0.06 + cos(a) * 0.1), Vector3.ONE, false)
			# fone de DJ: arco por cima da cabeça e conchas nos lados
			for k in 9:
				var a := PI * k / 8.0
				_ball(head_fx, 0.022, Color(0.12, 0.12, 0.13), Vector3(cos(a) * 0.25, 0.22 + sin(a) * 0.24, 0.03), Vector3.ONE, false)
			for s in [-1.0, 1.0]:
				_cyl(head_fx, 0.075, 0.06, Color(0.85, 0.85, 0.82), Vector3(0.25 * s, 0.2, 0.03), Vector3(0, 0, 90))
				_cyl(head_fx, 0.055, 0.065, Color(0.3, 0.3, 0.32), Vector3(0.25 * s, 0.2, 0.03), Vector3(0, 0, 90))
		"hippo":
			_ball(head_fx, 0.17, skin.lightened(0.12), Vector3(0, 0.1, -0.12), Vector3(1.35, 0.85, 1.05))   # focinho largo
			for s in [-1.0, 1.0]:
				_ball(head_fx, 0.022, Color(0.2, 0.12, 0.15), Vector3(0.06 * s, 0.2, -0.26), Vector3(1, 0.7, 1), false)   # narinas
				_ball(head_fx, 0.045, skin.darkened(0.15), Vector3(0.14 * s, 0.38, 0.03))   # orelhinhas
				var tooth := BoxMesh.new()
				tooth.size = Vector3(0.03, 0.04, 0.02)
				_put(head_fx, tooth, Color(1, 1, 0.95), Vector3(0.07 * s, 0.035, -0.27))
			_ball(head_fx, 0.03, Color(1.0, 0.6, 0.65), Vector3(0.16, 0.12, -0.2), Vector3(1, 0.6, 0.5), false)
			_ball(head_fx, 0.03, Color(1.0, 0.6, 0.65), Vector3(-0.16, 0.12, -0.2), Vector3(1, 0.6, 0.5), false)
			mouth_wide = 2.0
			_mouth(Vector3(0, 0.04, -0.24))
		"lion":
			var mane := Color(0.8, 0.78, 0.74)
			for k in 14:   # juba grisalha comprida
				var a := TAU * k / 14.0
				_ball(head_fx, 0.1, mane, Vector3(cos(a) * 0.2, 0.18 + sin(a) * 0.2, 0.06), Vector3(1, 1.2, 0.8))
			for k in 5:    # barbona
				_ball(head_fx, 0.07, mane.lightened(0.1), Vector3((k - 2) * 0.05, 0.02 - absf(k - 2) * -0.02, -0.12))
			_ball(head_fx, 0.07, skin.lightened(0.2), Vector3(0, 0.14, -0.16), Vector3(1.2, 0.8, 1.0))
			_ball(head_fx, 0.03, Color(0.3, 0.15, 0.12), Vector3(0, 0.19, -0.23), Vector3(1.4, 0.9, 1))
			_mouth(Vector3(0, 0.09, -0.2))
			for k in 4:    # dentes de diamante
				var tooth := BoxMesh.new()
				tooth.size = Vector3(0.018, 0.02, 0.01)
				var dm := _put(head_fx, tooth, Color(0.85, 0.95, 1.0), Vector3((k - 1.5) * 0.02, 0.1, -0.215), Vector3.ONE, Vector3.ZERO, false)
				var dmm := dm.material_override as StandardMaterial3D
				dmm.metallic = 0.8
				dmm.emission_enabled = true
				dmm.emission = Color(0.6, 0.8, 1.0)
			_glasses(ex, ey, er)
			# coroa de ouro com joias
			var gold := Color(1.0, 0.78, 0.2)
			_cyl(head_fx, 0.15, 0.07, gold, Vector3(0, 0.39, 0.0))
			for k in 6:
				var a := TAU * k / 6.0
				_cone(head_fx, 0.03, 0.08, gold, Vector3(cos(a) * 0.13, 0.46, sin(a) * 0.13))
				_ball(head_fx, 0.016, Color(0.2, 0.35, 1.0) if k % 2 == 0 else Color(0.9, 0.1, 0.2), Vector3(cos(a) * 0.152, 0.39, sin(a) * 0.152), Vector3.ONE, false)
		"critter":
			for s in [-1.0, 1.0]:   # orelhonas pontudas
				_cone(head_fx, 0.07, 0.2, skin, Vector3(0.17 * s, 0.36, 0.02), Vector3(0, 0, -40 * s))
			_ball(head_fx, 0.12, Color(0.95, 0.8, 0.65), Vector3(0, 0.12, -0.12), Vector3(1.3, 0.75, 1.0))   # focinho claro
			_ball(head_fx, 0.03, Color(0.1, 0.05, 0.08), Vector3(0, 0.17, -0.24), Vector3(1.4, 1.0, 1.0))
			mouth_wide = 2.2
			_mouth(Vector3(0, 0.08, -0.22))
			# fedora cinza com fita preta
			_cyl(head_fx, 0.25, 0.014, Color(0.3, 0.3, 0.33), Vector3(0, 0.37, 0.02), Vector3(-8, 0, 0))
			_cyl(head_fx, 0.13, 0.11, Color(0.3, 0.3, 0.33), Vector3(0, 0.43, 0.02))
			_cyl(head_fx, 0.132, 0.03, Color(0.06, 0.06, 0.07), Vector3(0, 0.395, 0.02))
			# cigarro no canto da boca com a ponta acesa
			var cig := _cyl(head_fx, 0.009, 0.1, Color(0.97, 0.97, 0.95), Vector3(0.09, 0.07, -0.25), Vector3(80, -30, 0))
			cig.material_override.next_pass = null
			var tip := _ball(head_fx, 0.011, Color(1.0, 0.35, 0.1), Vector3(0.115, 0.07, -0.3), Vector3.ONE, false)
			var tm := tip.material_override as StandardMaterial3D
			tm.emission_enabled = true
			tm.emission = Color(1.0, 0.3, 0.05)
			smoke_from = Vector3(0.115, 0.08, -0.3)


func _mouth(pos: Vector3) -> void:
	var s := SphereMesh.new()
	s.radius = 0.05
	s.height = 0.1
	mouth = MeshInstance3D.new()
	mouth.mesh = s
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.25, 0.03, 0.06)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mouth.material_override = m
	mouth.position = pos
	_boca_y = pos.y
	_boca_z = pos.z
	mouth.scale = Vector3(mouth_wide, 0.06, 0.4)
	head_fx.add_child(mouth)


func _glasses(ex: float, ey: float, er: float) -> void:
	for s in [-1.0, 1.0]:
		_ring(head_fx, er + 0.012, Color(0.1, 0.1, 0.1), Vector3(ex * s, ey, -0.2))
	var bridge := BoxMesh.new()
	bridge.size = Vector3(ex * 2 - (er + 0.012) * 2 + 0.01, 0.008, 0.008)
	_put(head_fx, bridge, Color(0.1, 0.1, 0.1), Vector3(0, ey, -0.2), Vector3.ONE, Vector3.ZERO, false)


# ---------------------------------------------------------------- vida (respirar, piscar, boca)

## Correndo em pânico: braços para o alto, boca aberta e, se for o caso, fogo na bunda com fumaça atrás.
var _panico := 0.0


func panico(secs: float, com_fogo := false) -> void:
	_panico = secs
	if emote != "":
		stop_emote()
	humor("susto", secs)
	_pop_eyes(minf(secs, 1.6))
	if not com_fogo:
		return
	var tras := Node3D.new()
	body.add_child(tras)
	tras.position = Vector3(0, 0.22, 0.17)
	for k in 3:   # labaredas iguais às da fogueira
		var q := QuadMesh.new()
		var alto: float = [0.42, 0.3, 0.27][k]
		q.size = Vector2(alto * 0.68, alto)
		q.center_offset = Vector3(0, alto / 2, 0)
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/chama.gdshader")
		m.set_shader_parameter("semente", k * 0.37)
		m.set_shader_parameter("ritmo", 1.3 + k * 0.1)
		var f := MeshInstance3D.new()
		f.mesh = q
		f.material_override = m
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.position = Vector3([0.0, -0.09, 0.1][k], -0.05, [0.03, 0.0, 0.01][k])
		tras.add_child(f)
		Net.after(f, secs, f.queue_free)
	var p := CPUParticles3D.new()   # fumacinha
	p.amount = 12
	p.lifetime = 1.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.05
	p.direction = Vector3(0, 1, 0.5)
	p.spread = 14.0
	p.gravity = Vector3(0, 0.5, 0)
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.7
	var c := Curve.new()
	c.add_point(Vector2(0, 0.35))
	c.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = c
	var g := Gradient.new()
	g.set_color(0, Color(0.07, 0.06, 0.06, 0.55))
	g.set_color(1, Color(0.12, 0.12, 0.12, 0.0))
	p.color_ramp = g
	var bola := _sphere_mesh(0.06)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.vertex_color_use_as_albedo = true
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bola.material = mt
	p.mesh = bola
	p.position.y = 0.25
	tras.add_child(p)
	Net.after(p, secs + 0.8, func(): p.emitting = false)
	var l := OmniLight3D.new()
	l.light_color = Color(1, 0.5, 0.15)
	l.light_energy = 0.35
	l.omni_range = 1.6
	l.position = Vector3(0, 0.1, 0.35)
	tras.add_child(l)
	Net.after(l, secs, l.queue_free)
	Net.after(tras, secs + 2.2, tras.queue_free)


var _tarefa := -1                # conta dos panos rodando em outro núcleo
var _na_conta: Array = []

## Panos: a conta vai para outro núcleo e volta logo antes de desenhar (_volta_panos). Em teste ou sem tela, tudo na hora.
func _passa_panos(delta: float) -> void:
	if panos.is_empty():
		return
	_volta_panos()
	if not is_processing() or DisplayServer.get_name() == "headless":
		for q in panos:
			q.passo(delta)
		return
	for q in panos:
		if q.prepara(delta):
			_na_conta.append(q)
	if _na_conta.is_empty():
		return
	_tarefa = WorkerThreadPool.add_task(_conta_panos.bind(_na_conta), true, "panos")
	if not RenderingServer.frame_pre_draw.is_connected(_volta_panos):
		RenderingServer.frame_pre_draw.connect(_volta_panos)


static func _conta_panos(lista: Array) -> void:   # em ordem: o pano de cima precisa do de baixo pronto
	for q in lista:
		q.conta()


func _volta_panos() -> void:
	if _tarefa < 0:
		return
	WorkerThreadPool.wait_for_task_completion(_tarefa)
	_tarefa = -1
	for q in _na_conta:
		if is_instance_valid(q):
			q.aplica()
	_na_conta.clear()


var _dorme_dt := randf() * 0.03   # cada bicho cai num quadro diferente
static var pula_longe := true   # só os testes de peso desligam

## O corpo não precisa ser refeito em todo quadro. Pertinho, sempre. Dali em diante há um tempo mínimo entre uma pose e outra (segundos):
## parado na tela, umas 60 poses por segundo até 7 m e menos conforme a distância; fora da tela, menos ainda (espelho e sombra continuam vivos).
## Andando, o pé tem que acompanhar o chão: só começa a pular longe.
func _descansa() -> bool:
	if not pula_longe or not is_processing() or mole != null or not is_inside_tree():
		return false
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return false
	var d2 := global_position.distance_squared_to(cam.global_position)
	if d2 < 9.0:
		return false
	var anda := walk_speed > 0.05
	var espera := (0.0 if d2 < 81.0 else 0.015 if d2 < 256.0 else 0.03) if anda else (0.015 if d2 < 49.0 else 0.028 if d2 < 196.0 else 0.045)
	var meio := global_position + Vector3(0, 0.8, 0)
	for pl in cam.get_frustum():
		if (pl as Plane).distance_to(meio) > 1.6:
			espera = 0.028 if d2 < 64.0 else 0.06
			break
	return _dorme_dt < espera


func _process(delta: float) -> void:
	_dorme_dt += delta
	if _dorme_dt < 0.06 and _descansa():
		return
	delta = _dorme_dt
	_dorme_dt = 0.0
	_t += delta
	_mede_passo(delta)
	if _panico > 0.0:
		_panico -= delta
		for i in 2:
			if mole != null or carry != null and i == 1 or cartas != null:
				continue
			var lado := -1.0 if i == 0 else 1.0
			hold[i] = to_global(Vector3(lado * (0.33 + 0.07 * sin(_t * 17.0 + i * 2.0)), 0.97 + 0.07 * cos(_t * 21.0 + i), -0.12)) if _panico > 0.0 else null
	if cartas != null and not _busy and mole == null:   # dedos atrás das cartas, polegar na frente
		var f: Transform3D = cartas
		agarra(0, f.origin - f.basis.y * 0.026 - f.basis.x * 0.006 - f.basis.z * 0.011, f.basis.y + f.basis.x * 0.5, f.basis.z, "cartas")   # a mão pega só o pé do leque: o polegar não tapa os números
		_tinha_cartas = true
	elif _tinha_cartas:
		_tinha_cartas = false
		hold[0] = null
	_largou = move_toward(_largou, 1.0 if duble != null else 0.0, delta * 5.0)
	if not mesa.is_empty():
		_pousa_maos()
	if auto_olhos:
		var cam := get_viewport().get_camera_3d()
		olhos(cam != null and cam.cull_mask & 2 == 0 and cam.global_position.distance_to(head.global_position) < 0.75)
	if emote == "dormir":   # deitado de costas: os pés ficam no ponto do boneco
		rotation.x = move_toward(rotation.x, PI / 2, delta * 4.5)
		_deitou = true
	elif _deitou:
		rotation.x = move_toward(rotation.x, 0.0, delta * 5.5)
		_deitou = rotation.x != 0.0
	_passo_dt = delta
	if _cru.size() == 4:   # volta ao ponto da animação (sem o desvio da colisão)
		for i in 2:
			arm_pivots[i].quaternion = _cru[i * 2]
			elbow_pivots[i].quaternion = _cru[i * 2 + 1]
	_cara_do_gesto(delta)
	_move_pupils(delta)
	if gesture != "":
		_gest_t += delta
		if _gest_t >= _gest_secs:
			gesture = ""
			if _agarra[1] != null or _agarra[0] != null:   # solta a mão do gesto
				for i in 2:
					if _solta_gesto == i:
						hold[i] = null
						_agarra[i] = null
			_solta_gesto = -1
		elif gesture in GESTOS_MAO and mole == null:
			_solta_gesto = _mao_do_gesto()
			_gesto_mao()
	_mao_levantada()
	_emote_mao()
	if mole != null:
		_cai_mole(delta)
	else:
		if _volta > 0.0:   # levantando: a animação corre limpa por baixo e o corpo sai do chão devagar até ela
			_poe_pose(_limpa)
		if standing:
			_animate_standing(delta)
		else:
			_animate_seated(delta)
		if _volta > 0.0:
			_limpa = _tira_pose()
			_volta = maxf(0.0, _volta - delta / LEVANTA)
			_poe_pose(_mistura(_caida, _limpa, smoothstep(0.0, 1.0, 1.0 - _volta)))
	for i in 2:
		if fingers[i].size() == 2:
			fingers[i][0].visible = esq == null and int(arm_pose[i]) == 5 or (esq == null and gesture == "apontar" and i == 1)
			fingers[i][1].visible = esq == null and int(arm_pose[i]) == 6 or (esq == null and emote == "joinha" and i == 1)
	if tail != null:   # rabo abana devagar
		if rabo != null:
			rabo.passo(delta)
		else:
			_balanca_rabo(delta)
	_passa_panos(delta)
	for q in moles:
		q.passo(delta)
	if not _busy:
		var b := 1.0 if pega_fps and nos_olhos and armado else 1.0 + sin(_t * 2.4 + _phase) * 0.025
		body.scale = Vector3(1.0 + (1.0 - b) * 0.6, b, 1.0 + (1.0 - b) * 0.6)
	_blink -= delta
	if _blink <= 0.0:
		_blink = randf_range(1.8, 4.5) if randf() > 0.18 else 0.28   # de vez em quando, duas seguidas
		if not _popping and not _globos.is_empty():
			_pisca_t = 0.0
		elif not _popping and not eyes.is_empty():
			for e in eyes:
				var tw := create_tween()
				tw.tween_property(e, "scale:y", 0.1, 0.05)
				tw.tween_property(e, "scale:y", 1.0, 0.07)
	_anda_cara(delta)
	if _olhao != null and not _olhao.passo(delta):
		_olhao = null
		_popping = false
	if _pisca_t >= 0.0:   # fecha rápido (70 ms), segura um tiquinho e abre mais devagar (130 ms)
		_pisca_t += delta
		_fecha_olhos(smoothstep(0.0, 0.07, _pisca_t) - smoothstep(0.1, 0.23, _pisca_t))
		if _pisca_t > 0.24:
			_pisca_t = -1.0
	if mouth != null:
		var level := mic_level
		var agora := Time.get_ticks_msec() / 1000.0
		var k := int((agora - _fala_t0) * _fala_ritmo)
		if not _fala_env.is_empty() and k >= 0 and k < _fala_env.size():   # fala gravada: a boca segue o volume de verdade
			level = maxf(level, _fala_env[k] / 255.0)
		elif agora < _talk_until:
			level = maxf(level, absf(sin(_t * 17.0)) * (0.45 + 0.3 * sin(_t * 5.3)))
		level = maxf(level, _cara_boca)
		_susto_boca = maxf(0.0, _susto_boca - delta)
		if _susto_boca > 0.0:
			level = 1.0
		if _fios_no != null:
			_balanca_fios(delta)
		var berra := smoothstep(0.86, 0.99, mic_level)
		_grito = lerpf(_grito, berra, clampf(delta * (16.0 if berra > _grito else 7.0), 0.0, 1.0))
		_abre = lerpf(_abre, level, clampf(delta * (26.0 if level > _abre else 18.0), 0.0, 1.0))
		if queixo != null:
			if _forma_lingua >= 0:
				_balanca_lingua(delta)
			mouth.visible = false
			_aplica_boca()
		else:
			mouth.scale.y = 0.06 + _abre * (0.72 if _hide_mouth else 1.05) * (1.0 + _grito * 1.3)
			if _hide_mouth:   # cara lisa: abre para baixo a partir da linha do sorriso
				mouth.scale.x = mouth_wide * (1.0 - 0.3 * _abre)
				mouth.position.y = _boca_y - 0.05 * mouth.scale.y * 0.6
				mouth.rotation.x = -0.5   # acompanha o queixo, que recua
				mouth.scale.z = 0.24
				mouth.position.z = _boca_z + 0.016 * _abre
				_cabeca.rotation.x = _abre * 0.07
			if face_quad != null or _hide_mouth:
				mouth.visible = mouth.scale.y > 0.13
		if _sorriso != null:
			_sorriso.visible = maxf(_abre, _bote_boca) < 0.04
	_animate_extras(delta)
	if esq != null:
		_mola(delta)
		_ossos()
	else:
		_prende_bracos()
	if carry != null and is_instance_valid(carry):   # garrafa em pé na mão; no gole ela vira para a boca
		var sip := sin(PI * clampf(_gest_t / _gest_secs, 0.0, 1.0)) if gesture == "beber" else 0.0
		carry_tilt = lerpf(carry_tilt, sip * 2.0 + carry_vira, clampf(delta * (14.0 if carry_vira > -0.5 else 26.0), 0.0, 1.0))
		if esq != null and _carga.has("x"):
			var mx: Transform3D = body.global_transform * (_mao_x[1] as Transform3D)
			carry.global_transform = Transform3D(mx.basis.orthonormalized(), mx.origin) * (_carga.x as Transform3D)
			if str(carry.get_meta("pega", {}).get("jeito", "")) == "bandeja":   # bandeja nunca entorna
				carry.global_basis = Basis(Vector3.UP, global_rotation.y).scaled(carry.global_basis.get_scale())
		var b3 := global_basis.orthonormalized() * Basis(Vector3.RIGHT, carry_tilt)
		if esq == null: carry.global_transform = Transform3D(b3.scaled(Vector3.ONE * 1.15), palm(1) - b3.y * carry_grip * 1.15)
	if smoke_from != Vector3.ZERO and body.visible:
		if _fumaca == null:
			_fumaca = preload("res://scripts/fumaca.gd").new()
			head_fx.add_child(_fumaca)
		_fumaca.position = smoke_from
		_fumaca.mostra(not nos_olhos and mole == null, layer)   # nos meus olhos a fumaça tapava a tela


## A fala gravada que começou agora: "env" é o volume dela (0..255, 25 por segundo no tom normal).
func boca_da_fala(env: PackedByteArray, ritmo := 1.0) -> void:
	_fala_env = env
	_fala_t0 = Time.get_ticks_msec() / 1000.0
	_fala_ritmo = 25.0 * ritmo


## Sobrancelhas acompanham o humor, orelhas balançam, hélice gira, asas batem.
func _animate_extras(delta: float) -> void:
	if _humor != "" and _t > _humor_ate:
		_humor = ""
	var k := clampf(delta * 12.0, 0.0, 1.0)
	for i in brows.size():
		var side := -1.0 if i == 0 else 1.0
		var up := sin(_t * 0.7 + _phase + i * 1.3) * 0.004 + (0.012 if Time.get_ticks_msec() / 1000.0 < _talk_until and sin(_t * 6.0) > 0.0 else 0.0)
		var tilt := 0.0
		match _humor:   # tilt > 0: ponta de dentro para baixo (bravo)
			"bravo":
				up = -0.016
				tilt = 0.5
			"triste":
				up = 0.014
				tilt = -0.5
			"susto": up = 0.055
			"feliz": up = 0.03
			"desconfiado":
				up = 0.045 if i == 0 else -0.012
				tilt = -0.15 if i == 0 else 0.35
			"doido":
				up = 0.05 if i == 0 else 0.005
				tilt = -0.35
		if _humor == "" and not _globos.is_empty():
			up += _cara_agora[4]
			tilt += _cara_agora[5]
		var b: Node3D = brows[i]
		b.position = b.position.lerp((b.get_meta("base") as Vector3) + Vector3(0, up, 0), k)
		b.rotation.z = lerpf(b.rotation.z, (b.get_meta("rot") as Vector3).z + tilt * side, k)
	for i in ears.size():
		var side := -1.0 if i == 0 else 1.0
		var e: Node3D = ears[i]
		var flick := maxf(0.0, sin(_t * 0.9 + _phase + i * 2.1) - 0.96) * 8.0   # tremidinha de vez em quando
		var droop := {"triste": 0.5, "bravo": 0.25, "susto": -0.25}.get(_humor, 0.0) as float
		e.rotation.z = lerpf(e.rotation.z, (e.get_meta("rot") as Vector3).z - side * (droop + flick * sin(_t * 40.0) * 0.4 + sin(_walk_phase * 2.0) * 0.08 * clampf(walk_speed / 3.0, 0.0, 1.0)), k)
	for n in girar:
		(n as Node3D).rotation.y += delta * (3.0 + walk_speed * 6.0)
	for n in girar_z:
		(n as Node3D).rotation.z += delta * 2.0
	for a in asas:
		(a[0] as Node3D).rotation.y = -float(a[1]) * (0.5 + sin(_t * (2.2 + walk_speed * 4.0)) * 0.28)


## Humor das sobrancelhas e orelhas: "bravo", "triste", "susto" ou "feliz".
func humor(name: String, secs := 2.0) -> void:
	_humor = name
	_humor_ate = _t + secs


# ---------------------------------------------------------------- corpo mole (mole.gd)

const Mole := preload("res://scripts/mole.gd")
const LEVANTA := 0.9      # segundos para sair do chão
var mole: Mole = null
var _volta := 0.0         # 1 → 0 enquanto levanta
var _limpa: Array = []
var _caida: Array = []
var _mole_fora: Array[RID] = []
signal pancada(forca: float)


## Larga o corpo: vel = velocidade do golpe (m/s); onde = ponto do mundo que levou o golpe. "limite" segura quem cai em cena sem colisão (ver mole.gd).
func amolece(vel: Vector3, piso := 0.0, limite := Callable(), fora: Array[RID] = [], onde := Vector3.INF) -> void:
	if mole != null:
		mole.empurra(vel, onde)
		return
	var g := body.global_transform.orthonormalized()
	var esc := global_basis.get_scale().x
	var pt := PackedVector3Array()
	pt.resize(15)
	var poe := func(i: int, v: Vector3) -> void: pt[i] = g.origin + g.basis * (v * esc)
	poe.call(Mole.QUADRIL, Vector3.ZERO)
	poe.call(Mole.PEITO, Vector3(0, 0.3, 0))
	poe.call(Mole.CABECA, head.position + Vector3(0, 0.2, 0))
	for i in 2:
		var ap: Node3D = arm_pivots[i]
		var cot: Vector3 = ap.position + ap.basis.orthonormalized() * (_arms[i].elbow as Vector3)
		poe.call(Mole.OMB_E + i, ap.position)
		poe.call(Mole.COT_E + i, cot)
		poe.call(Mole.MAO_E + i, cot + ap.basis.orthonormalized() * elbow_pivots[i].basis.orthonormalized() * (_arms[i].hand as Vector3))
		if leg_pivots.size() == 2:
			var lp: Node3D = leg_pivots[i]
			var jo: Vector3 = lp.position + lp.basis.orthonormalized() * (knee_pivots[i] as Node3D).position
			poe.call(Mole.COXA_E + i, lp.position)
			poe.call(Mole.JOE_E + i, jo)
			poe.call(Mole.PE_E + i, jo + lp.basis.orthonormalized() * knee_pivots[i].basis.orthonormalized() * Vector3(0, -0.16, 0))
	if emote != "":   # só depois de anotar onde está cada parte: quem dormia despenca deitado
		stop_emote()
	gesture = ""
	_limpa = _tira_pose()
	mole = Mole.new()
	mole.limite = limite
	mole.comeca(pt, esc, vel, piso, onde)
	_mole_fora = fora
	_volta = 0.0
	humor("susto", 3.0)
	_pop_eyes(1.0)


## Onde o corpo caído está (chão embaixo do quadril).
func onde_caiu() -> Vector3:
	return Vector3(mole.p[0].x, mole.chao, mole.p[0].z) if mole != null else global_position


## Fim da queda. Antes de chamar, ponha o boneco (o nó) onde ele vai ficar em pé.
func levanta() -> void:
	if mole == null:
		return
	_poe_mole()   # o nó pode ter mudado de lugar: recalcula o corpo a partir dele
	mole = null
	_caida = _tira_pose()
	_volta = 1.0


func _tira_pose() -> Array:
	var l: Array = [body.position, body.quaternion]
	for n in [head_fx] + arm_pivots + elbow_pivots + leg_pivots + knee_pivots:
		l.append((n as Node3D).quaternion.normalized())
	return l


func _poe_pose(l: Array) -> void:
	if l.is_empty():
		return
	body.position = l[0]
	body.quaternion = l[1]
	var k := 2
	for n in [head_fx] + arm_pivots + elbow_pivots + leg_pivots + knee_pivots:
		(n as Node3D).quaternion = l[k]
		k += 1


func _mistura(x: Array, y: Array, f: float) -> Array:
	var l: Array = [(x[0] as Vector3).lerp(y[0], f)]
	for i in range(1, x.size()):
		l.append((x[i] as Quaternion).slerp(y[i], f))
	return l


func _cai_mole(delta: float) -> void:
	mole.anda(delta, get_world_3d() if is_inside_tree() else null, _mole_fora)
	if mole.bateu > 1.5:
		pancada.emit(mole.bateu)
	_poe_mole()


func _poe_mole() -> void:
	var gb := mole.corpo_base()
	var pai := body.get_parent_node_3d().global_transform
	body.position = pai.affine_inverse() * mole.p[Mole.QUADRIL]
	body.quaternion = (pai.basis.orthonormalized().inverse() * gb).get_rotation_quaternion()
	var inv := gb.inverse()
	var dir := func(i: int, j: int) -> Vector3: return (inv * (mole.p[j] - mole.p[i])).normalized()
	var mb := Quaternion.from_euler(peito)
	head_fx.quaternion = mb.inverse() * _turn(Vector3.UP, dir.call(Mole.PEITO, Mole.CABECA))
	_peito_alvo = Vector3.ZERO
	for i in 2:
		var q1 := _turn(_arms[i].elbow, dir.call(Mole.OMB_E + i, Mole.COT_E + i))
		arm_pivots[i].quaternion = q1
		elbow_pivots[i].quaternion = _turn(_arms[i].hand, q1.inverse() * (dir.call(Mole.COT_E + i, Mole.MAO_E + i) as Vector3))
		if leg_pivots.size() == 2:
			var q2 := _turn((knee_pivots[i] as Node3D).position, dir.call(Mole.COXA_E + i, Mole.JOE_E + i))
			leg_pivots[i].quaternion = q2
			knee_pivots[i].quaternion = _turn(Vector3.DOWN, q2.inverse() * (dir.call(Mole.JOE_E + i, Mole.PE_E + i) as Vector3))


var para_ao_andar := false   # os bichos param o emote para andar; gente dança andando
var _pernas_dt := 0.0


## Dá para dar passos agora? Nas acrobacias e no chão as pernas são do emote.
func _passo_livre() -> bool:
	return emote == "" or not emote in ["bravo", "desmaiar", "mortal", "flexao", "estrela", "cambalhota", "moinho", "chute", "aviao", "nadar", "breque", "chao", "dormir", "mergulho"] and body.transform.basis.y.y > 0.8


var _deitou := false


## Mede a velocidade do próprio corpo e acerta o passo a ela: o pé que está no chão fica parado no lugar enquanto o corpo passa
## por cima, em qualquer velocidade e direção. Correndo, os dois pés saem do chão.
func _mede_passo(delta: float) -> void:
	if not is_inside_tree() or delta <= 0.0:
		return
	var p := global_position
	if _estava != Vector3.INF:
		var v := (p - _estava) / delta
		v.y = 0.0
		if v.length() < 12.0:   # mais que isso é teletransporte
			_veloc = _veloc.lerp(global_basis.inverse() * v, clampf(delta * 14.0, 0.0, 1.0))
	_estava = p
	_ar = move_toward(_ar, 1.0 if voando else 0.0, delta * 9.0)
	_pouso = maxf(0.0, _pouso - delta * 3.4)
	if voando:
		_ar_t += delta
	elif _ar_t > 0.0:
		if _ar_t > 0.16:
			_pouso = 1.0
			pisou.emit(0, 1.0)
		_ar_t = 0.0
	if walk_speed <= 0.1:
		_anda_k = 0.0
		_corre = move_toward(_corre, 0.0, delta * 5.0)
		_u_antes = [0.0, 0.0]
		return
	_anda_k = minf(1.0, _anda_k + delta * 7.0)
	var q := Vector3(_veloc.x, 0, _veloc.z)
	var pede := walk_speed / maxf(global_basis.x.length(), 0.01)
	if q.length() < pede * 0.3:   # parado no lugar (fotos, menu) ou começando agora
		q = Vector3.FORWARD * pede
	_rumo = _rumo.lerp(q.normalized(), clampf(delta * 12.0, 0.0, 1.0)).normalized() if _rumo.dot(q.normalized()) > -0.7 else q.normalized()
	var r := q.length()
	_apoio = clampf(0.6 * pow(maxf(r, 0.2), -0.75), 0.24, 0.6)
	_corre = smoothstep(0.42, 0.28, _apoio) * _anda_k
	_larga = lerpf(lerpf(0.05, 0.14, clampf(r / 1.1, 0.0, 1.0)), 0.2, clampf((r - 1.1) / 2.0, 0.0, 1.0)) * lerpf(1.0, 0.62, absf(_rumo.x))
	_walk_phase += delta * TAU * r * _apoio / (2.0 * _larga) * (1.0 - _ar)


## Mudou de lugar de uma vez (sentou, levantou, deitou): o corpo vai do lugar antigo ao novo num movimento só. "de" = onde estava.
func desliza(de: Transform3D, gira := true, secs := 0.34) -> void:
	if _desliza != null and _desliza.is_valid():
		_desliza.kill()
		position = _lugar
	var pai := get_parent_node_3d()
	if pai == null or not is_inside_tree():
		return
	_lugar = Vector3.ZERO   # o lugar do boneco é o do corpo (o balanço e a cama mexem nele)
	var a := pai.global_transform.affine_inverse() * de.origin
	if a.distance_to(_lugar) > 2.6 or a.distance_to(_lugar) < 0.01:
		return
	var y1 := rotation.y
	var y0 := (pai.global_basis.orthonormalized().inverse() * de.basis.orthonormalized()).get_euler().y
	position = a
	if gira:
		rotation.y = y0
	_estava = Vector3.INF
	_desliza = create_tween()
	_desliza.tween_method(func(u: float):
		var s := smoothstep(0.0, 1.0, u)
		position = a.lerp(_lugar, s) + Vector3(0, sin(PI * u) * 0.05, 0)
		_estava = Vector3.INF
		if mole == null:   # sentar e levantar: primeiro o tronco vai à frente, depois o quadril muda de lugar
			_debruca = 0.6 * sin(PI * minf(1.0, u * 1.08))
		if gira:
			rotation.y = lerp_angle(y0, y1, s), 0.0, 1.0, secs)
	_desliza.tween_callback(func(): _peito_v.x -= 2.2)   # pousou: o peito dá uma molinha


## Quanto a ponta do pé desce quando o calcanhar sobe. Descalço ela dobra; casco e calçado são duros e giram inteiros.
func _ponta_do_pe() -> float:
	if not str(look.get("calcado", "")) in ["", "descalco"] and preload("res://scripts/pernas.gd").T.has(species()):
		var p: Array = preload("res://scripts/pernas.gd").T[species()]
		return maxf(p[2].z - p[1].z, 0.215) + 0.015   # o calçado é maior que os pés curtos
	return 0.135 if species() in ["pig", "horse", "donkey", "sheep"] else 0.085


## Um pé no passo: pisa de calcanhar, fica no chão, rola na ponta e volta por cima.
func _pisa(i: int, amp: float, k: float) -> void:
	var side := -1.0 if i == 0 else 1.0
	var leg := leg_pivots[i]
	var u := fposmod(_walk_phase / TAU + _apoio * 0.5 + (0.0 if i == 0 else 0.5), 1.0)   # fase 0 = o pé esquerdo embaixo do corpo
	if u < 0.3 and float(_u_antes[i]) > 0.7 and not voando:
		pisou.emit(i, amp)
	_u_antes[i] = u
	var larga := _larga
	var corre := _corre * clampf(-_rumo.z, 0.0, 1.0)
	var forca := lerpf(0.5, 1.0, clampf(_larga / 0.14, 0.0, 1.0))   # devagarzinho o pé mal sai do chão
	var pz: float
	var py := 0.0
	var rola := 0.0
	if u < _apoio:   # no chão, indo para trás
		var w := u / _apoio
		pz = lerpf(-larga, larga, w)
		rola = Passada.chao(w, corre)
	else:   # no ar, voltando para a frente
		var w := (u - _apoio) / (1.0 - _apoio)
		pz = -larga * Passada.mistura("frente", w, corre)
		py = Passada.mistura("sobe", w, corre) * 2.0 * PERNA * forca
		rola = Passada.mistura("ponta", w, corre)
	py = maxf(py, sin(maxf(0.0, -rola * forca)) * _ponta_do_pe())   # com o calcanhar no alto, a ponta do pé encosta no chão em vez de entrar nele
	var lugar := Vector3(leg.position.x * lerpf(1.0, 0.7, amp), body_y - TORNOZELO + py, 0) - _rumo * pz
	lugar.x = side * maxf(lugar.x * side, -0.055 * absf(_rumo.x))   # de lado, uma perna passa pela frente da outra, sem atravessar
	lugar.z += side * 0.055 * absf(_rumo.x)
	rola *= clampf(-_rumo.z, -0.5, 1.0)
	if _ar > 0.0:   # no ar: pernas recolhidas, uma um pouco à frente da outra
		lugar = lugar.lerp(Vector3(leg.position.x * 1.15, body_y - (0.17 if i == 0 else 0.2), -0.09 if i == 0 else 0.07), _ar)
		rola = lerpf(rola, -0.45, _ar)
	var pisa: Vector3 = body.transform.affine_inverse() * lugar
	_reach(leg, knee_pivots[i], knee_pivots[i].position, Vector3(0, -PERNA, 0), pisa, Vector3(0.12 * side, 0, -1), k)
	_pe_rola[i] = rola * forca


## Em pé: anda balançando braços e pernas, ginga o corpo; parado respira e olha em volta;
## braços levantados pelo jogador (Q/E) e emotes por cima.
func _animate_standing(delta: float) -> void:
	if arm_pivots.size() < 2 or leg_pivots.size() < 2:
		return
	arm_kick = move_toward(arm_kick, 0.0, delta * 3.0)
	var moving := walk_speed > 0.1 or _ar > 0.0 or _pouso > 0.0
	if walk_speed > 0.1 and para_ao_andar and emote != "":
		stop_emote()
	var amp := clampf(walk_speed / 3.0, 0.0, 1.0)
	if _coreo():
		if sitting:
			stop_emote()
		else:   # dançando e andando: o corpo dança, as pernas dão os passos
			_emote_t += delta
			_dance(delta)
			_pernas_dt = move_toward(_pernas_dt, 1.0 if moving and _passo_livre() else 0.0, delta * 6.0)
			if _pernas_dt > 0.0 and esq != null and not _busy:
				for i in 2:
					_pisa(i, amp, _pernas_dt)
			return
	var sw := sin(_walk_phase)
	var ciclo := _walk_phase + PI * _apoio   # 0 = o pé esquerdo acabou de pisar
	if esq != null and moving:
		sw = -cos(ciclo)
	var k := clampf(delta * 12.0, 0.0, 1.0)
	var passo: Array = Poses.ANDAR.get(str(look.get("id", "")), [1.0, 1.0, 1.0, 0.05]) if esq != null else [1.0, 1.0, 1.0, 0.0]
	var pose := {}
	var assento := {}
	if esq != null:
		if not moving and not sitting and emote == "" and not _busy and absf(lean) < 0.05 and _debruca < 0.05:
			pose = Poses.parado(str(look.get("id", "")), _t + _phase)
			if not pose_idle:
				pose.hands = [null, null]
			_peito_alvo = pose.peito
			if str(look.get("id", "")) == "coaxo" and pose.hands[1] != null:
				_mao_no_fone()
			if pose.hands[0] != null and MAOS_JUNTAS.has(str(look.get("id", ""))):
				_maos_juntas(MAOS_JUNTAS[str(look.id)], pose.hands)
			if pose.hands[0] != null and MAOS_POUSADAS.has(str(look.get("id", ""))):
				for i in 2:
					_mao_pousada(i, str(MAOS_POUSADAS[str(look.id)][i]), pose.hands[i])
			var pk := clampf(delta * 7.0, 0.0, 1.0)
			body.position = body.position.lerp(Vector3(0, body_y, 0) + pose.hip, pk)
			body.quaternion = body.quaternion.slerp(Quaternion.from_euler((pose.rot as Vector3) + Vector3(sin(_t * 1.2) * 0.7, 0, sin(_t * 1.7 + _phase)) * bebado * 0.17), pk)
			if head_fx != null:
				head_fx.rotation = head_fx.rotation.lerp((pose.head as Vector3) + Vector3(0, 0, sin(_t * 1.1) * 0.35 * bebado), pk)
		elif sitting and emote == "" and not _busy:   # sentado: cada um do seu jeito (poses.gd)
			assento = Poses.sentado(str(look.get("id", "")), _t + _phase)
			_peito_alvo = assento.peito
			if head_fx != null and bebado < 0.05:
				head_fx.rotation = head_fx.rotation.lerp(assento.head, clampf(delta * 5.0, 0.0, 1.0))
		else:   # andando: ombros giram contra o quadril; parando: a coluna volta com molinha
			_peito_alvo = Vector3(-float(passo[3]) * minf(amp * 2.0, 1.0), -sw * (0.36 + 0.24 * _corre) * amp * float(passo[2]), cos(_walk_phase) * 0.12 * amp * float(passo[0]))
			if emote != "":
				_peito_alvo = Vector3(sin(_emote_t * 5.0) * 0.06, sin(_emote_t * 3.0) * 0.1, sin(_emote_t * 4.0) * 0.08)
			if head_fx != null and emote == "" and bebado < 0.05:
				head_fx.rotation.x = lerpf(head_fx.rotation.x, float(passo[3]) * 0.6 * amp + _corre * 0.16 + (maxf(0.0, lean) + _debruca) * 0.75, k)   # debruçado, os olhos seguem para a frente
				head_fx.rotation.z = lerpf(head_fx.rotation.z, sw * 0.05 * amp * float(passo[0]), k)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var leg := leg_pivots[i]
		_pe_rola[i] = lerpf(_pe_rola[i], 0.0, k)
		if esq != null and moving and not sitting and _passo_livre():   # passo: o pé pisa de calcanhar, fica no chão, rola na ponta e volta por cima
			_pisa(i, amp, lerpf(clampf(delta * 22.0, 0.0, 1.0), 1.0, _anda_k if walk_speed > 0.1 else maxf(_ar, _pouso) * 0.6))
		if not pose.is_empty():   # parado: pé plantado, joelho dobra sozinho quando o quadril mexe
			var alvo: Vector3 = body.transform.affine_inverse() * (Vector3(leg.position.x * 1.06, body_y - TORNOZELO, 0) + (pose.feet[i] as Vector3))
			_reach(leg, knee_pivots[i], knee_pivots[i].position, Vector3(0, -PERNA, 0), alvo, Vector3(0.2 * side, 0, -1), k)
			if _hand_goal(i, side) == null and int(arm_pose[i]) == 0 and pose.hands[i] != null and not armado and arm_kick <= 0.0:
				var h: Vector3 = pose.hands[i]
				var po: Vector3 = pose.pole[i]
				_set_stretch(i, lerpf(_arms[i].f, 1.0, k))
				_reach(arm_pivots[i], elbow_pivots[i], _arms[i].elbow, _arms[i].hand, chest.transform * (Vector3((h.x + _largo(h)) * side, h.y, h.z * _fundo(h)) - Vector3(0, PEITO_Y, 0)),
					Vector3(po.x * side, po.y, po.z), clampf(delta * 9.0, 0.0, 1.0))
				continue
		if pose.is_empty() and not (esq != null and moving and not sitting and _passo_livre()):
			leg.rotation.y = lerpf(leg.rotation.y, 0.0, k)
		if not pose.is_empty() or (esq != null and moving and not sitting and _passo_livre()):
			pass
		elif _dobrado(moving):   # debruçado (taco, porta, balcão): dobra só a cintura; os pés continuam plantados no chão
			var chao: Vector3 = body.transform.affine_inverse() * Vector3(leg.position.x * 1.25, body_y - TORNOZELO, 0.05 if i == 0 else -0.05)
			_reach(leg, knee_pivots[i], knee_pivots[i].position, Vector3(0, -PERNA, 0), chao, Vector3(0.25 * side, 0, -1), k)
		elif sitting:   # sentado: coxa na horizontal, canela para baixo, pés balançando de leve
			var abre: float = assento.coxa[i] if not assento.is_empty() else -0.08
			var estica: float = assento.canela[i] if not assento.is_empty() else sin(_t * 1.3 + i * 2.0) * 0.08
			leg.rotation.x = lerpf(leg.rotation.x, PI / 2 - body.rotation.x, k)   # o tronco tomba, a coxa continua no assento
			leg.rotation.z = lerpf(leg.rotation.z, side * abre, k)
			if knee_pivots.size() == 2:
				if esq != null:
					knee_pivots[i].rotation = knee_pivots[i].rotation.lerp(Vector3(-PI / 2 + estica, 0, 0), k)
				else:
					knee_pivots[i].rotation = knee_pivots[i].rotation.lerp(Vector3(-PI / 2 + estica, 0, 0), k)
		elif emote in ["bravo", "desmaiar", "mortal"]:
			var lg := _emote_leg(i, side)
			leg.rotation.x = lerpf(leg.rotation.x, lg.x, k)
			leg.rotation.z = lerpf(leg.rotation.z, lg.z, k)
			if knee_pivots.size() == 2:
				knee_pivots[i].rotation = knee_pivots[i].rotation.lerp(Vector3(lg.y, 0, 0), k)
		else:
			leg.rotation.x = lerpf(leg.rotation.x, sw * 0.7 * amp * side, k)
			leg.rotation.z = lerpf(leg.rotation.z, 0.0, k)
			if knee_pivots.size() == 2:   # joelho dobra quando a perna volta (passo de verdade)
				knee_pivots[i].rotation = knee_pivots[i].rotation.lerp(Vector3(-maxf(0.0, cos(_walk_phase) * side) * 1.1 * amp, 0, 0), k)
		var solto := sin(_walk_phase - 0.75)   # o antebraço chega depois do braço
		var bend := 0.18 + 0.1 * sin(_t * 1.3 + i) if not moving else (0.35 + maxf(0.0, -sw * side) * 0.5 if esq == null else 0.3 + amp * 0.35 - solto * side * 0.5 * amp)
		if sitting:
			bend = 0.8
		var goal: Variant = _hand_goal(i, side)
		if goal != null and (emote == "" or _agarra[i] != null and (emote in ["acenar", "joinha", "palmas"] or emote.begins_with("olho_"))):   # mão no taco, no copo, fazendo um gesto...
			_firme[i] = move_toward(_firme[i], 1.0 if _agarra[i] != null else 0.0, delta * 5.0)
			_point_arm(i, side, goal, lerpf(clampf(delta * 16.0, 0.0, 1.0), 1.0, _firme[i]))
			continue
		if not assento.is_empty() and goal == null and int(arm_pose[i]) == 0 and pose_idle and not armado and arm_kick <= 0.0:
			var h: Vector3 = assento.maos[i]
			var po: Vector3 = assento.polo[i]
			for w in panos:
				if w.no_colo > 0.0:   # a mão pousa por cima do vestido ou do casaco
					h.y = maxf(h.y, w.no_colo + 0.055)
			_set_stretch(i, lerpf(_arms[i].f, 1.0, k))
			_reach(arm_pivots[i], elbow_pivots[i], _arms[i].elbow, _arms[i].hand, fora_do_corpo(Vector3(h.x * side, h.y, h.z), 0.03), Vector3(po.x * side, po.y, po.z), clampf(delta * 9.0, 0.0, 1.0))
			continue
		_set_stretch(i, lerpf(_arms[i].f, 1.0, k))
		if int(arm_pose[i]) in [1, 2, 3, 4] or emote != "":
			bend = 0.05
		if emote == "palmas":
			bend = 1.15
		elif emote == "pensar" or emote == "facepalm":
			bend = 1.75 if i == 1 else 1.2
		elif emote == "chorar":
			bend = 1.6
		elif emote == "olho_amor":
			bend = 1.95
		elif emote.begins_with("olho_"):
			bend = 0.45
		elif emote == "flexao":
			bend = 1.9 if fmod(_emote_t, 0.6) < 0.3 else 1.3
		var bk := k
		if moving and emote == "" and int(arm_pose[i]) == 0:   # correndo: cotovelo a ~90°, fecha na frente e abre atrás
			if esq != null:
				bend = lerpf(0.36 + 0.24 * cos(ciclo - 0.6) * side, 1.5 + 0.14 * cos(ciclo) * side, _corre)   # andando o antebraço pende e chega atrasado
			else:
				bend = lerpf(bend, 1.5 - sw * side * 0.35, _corre)
			bk = clampf(delta * 24.0, 0.0, 1.0)
		if elbow_pivots.size() == 2:
			elbow_pivots[i].quaternion = elbow_pivots[i].quaternion.slerp(Quaternion(Vector3.RIGHT, bend), bk)
		var arm := arm_pivots[i]
		# nas poses abaixo x negativo = braço para a FRENTE (-1,5 = reto, na altura do ombro)
		var target := Vector3(sw * 0.7 * amp * side * float(passo[2]), 0, side * 0.12 * amp if esq != null else 0.0)   # andando: braço contrário à perna do mesmo lado
		if moving and esq != null:   # correndo: o braço puxa bem para trás, colado no corpo
			var vai := cos(ciclo) * side   # + = braço à frente (a perna do outro lado é que está na frente)
			var solta := clampf(_larga / 0.14, 0.0, 1.0)
			target = Vector3(-(vai * 0.62 * lerpf(1.0, float(passo[2]), 0.6) * solta - 0.24), 0, side * 0.14 * solta).lerp(Vector3(-(vai * 0.74 - 0.52), 0, side * 0.16), _corre)
		if not moving:   # parado: braços pendurados com um balanço leve
			target = Vector3(sin(_t * 1.6 + i) * 0.05, 0, side * (0.06 + sin(_t * 1.1) * 0.03))
		target.z += side * 0.75 * _ar   # no ar os braços abrem
		if sitting and int(arm_pose[i]) == 0:   # sentado: mãos no colo
			target = Vector3(-0.3, 0, side * 0.08)
		match int(arm_pose[i]):
			1: target = Vector3(-2.9, 0, side * 0.3)      # para cima
			2: target = Vector3(-0.2, 0, side * 1.45)        # aberto para o lado
			3: target = Vector3(-1.25, 0, side * -0.3)       # para a frente (segurando o taco)
			4: target = Vector3(-1.5, 0, side * -0.12)       # mirando a pistola
		if emote != "":
			target = _emote_arm(i, side, target)
		if i == 1 and arm_kick > 0.0:
			target.x -= arm_kick
		target.x = -target.x   # no Godot, girar +x é que leva para a frente (sem isto todo gesto ia para as costas)
		arm.quaternion = arm.quaternion.slerp(Quaternion.from_euler(target), bk if arm_kick < 0.05 else minf(1.0, k * 2.5))
	# ginga do corpo e da cabeça
	if not _busy:
		var bob := absf(sw) * 0.06 * amp * float(passo[1])
		if not pose.is_empty():
			return
		var qd := Vector3.ZERO
		if esq != null:   # quadril desce no impacto, sobe no meio do passo e joga para o pé de apoio
			var corre := _corre   # correndo é ao contrário: afunda no apoio e voa entre um pé e outro
			var anda := clampf(_larga / 0.14, 0.0, 1.0)
			# o quadril passa por cima da perna esticada: alto no meio do passo, baixo logo depois de pisar
			bob = lerpf((0.026 + 0.014 * cos(_walk_phase * 2.0 - 0.4) * minf(float(passo[1]), 1.5)) * anda, 0.012 - 0.046 * cos(_walk_phase * 2.0) * clampf(float(passo[1]), 0.7, 1.3), corre) * _anda_k - sin(PI * _pouso) * 0.075
			qd = Vector3(-cos(_walk_phase) * lerpf(0.017 * anda, 0.01, corre) * float(passo[0]), 0, 0)
		if _dobrado(moving):   # o quadril vai para trás e equilibra o peso
			qd = Vector3(0, -0.02, 0.16) * minf(maxf(0.0, lean) + _debruca, 1.0)
		body.position = body.position.lerp(Vector3(0, body_y + bob - (SOBE if sitting else 0.0), 0) + (ASSENTA.get(species(), Vector3.ZERO) if sitting else Vector3.ZERO) + qd, k if not moving else clampf(delta * 26.0, 0.0, 1.0))   # sentado, o quadril fica no assento de sempre
		var tonto := Vector2(sin(_t * 1.7 + _phase) + sin(_t * 2.9) * 0.4, sin(_t * 1.2) * 0.7) * bebado * 0.17
		body.rotation.y = lerpf(body.rotation.y, 0.0 if esq == null else sw * 0.2 * maxf(amp, 0.6 * clampf(_larga / 0.14, 0.0, 1.0)) * float(passo[2]), k)
		body.rotation.z = lerpf(body.rotation.z, (sw if esq == null else -cos(_walk_phase)) * (0.07 * float(passo[0]) + bebado * 0.16) * maxf(amp, 0.0 if esq == null else 0.7 * clampf(_larga / 0.14, 0.0, 1.0) * (1.0 - _corre)) + tonto.x, k)
		body.rotation.x = lerpf(body.rotation.x, -0.08 * amp - 0.17 * _corre * clampf(-_rumo.z, -0.4, 1.0) - lean - _debruca + tonto.y + (float(assento.tomba) * (0.4 if nos_olhos else 1.0) if not assento.is_empty() else 0.0), k)
		if head_fx != null and bebado > 0.05 and emote == "":
			head_fx.rotation.z = lerpf(head_fx.rotation.z, sin(_t * 1.1 + 1.0) * 0.4 * bebado, delta * 3.0)
		if head_fx != null and emote == "":
			head_fx.rotation.y = lerpf(head_fx.rotation.y, 0.0 if moving or reto else sin(_t * 0.4 + _phase) * 0.35, delta * 2.0)
	if not _busy:
		_debruca = lerpf(_debruca, _alcance if emote == "" and pose.is_empty() else 0.0, clampf(delta * 8.0, 0.0, 1.0))
		_alcance = 0.0
	if emote != "":
		_emote_t += delta
		_emote_body()


func _dobrado(anda: bool) -> bool:
	return esq != null and not sitting and not anda and emote == "" and maxf(0.0, lean) + _debruca > 0.05


## O quanto o corpo fica para o lado do taco de sinuca: a barriga não pode encostar nele.
func vao_do_taco() -> float:
	return maxf(0.2, (0.139 * float(PEITO[species()][0]) + 0.03) * scale.x)


## Pose da mão desenhada para o corpo magro: nos gordinhos a mão sai para fora da barriga em vez de entrar.
func _largo(h: Vector3) -> float:
	return (float(PEITO[species()][0]) - 1.0) * (0.1 if absf(h.z) < 0.17 and h.x > 0.1 else 0.0) + maxf(0.0, absf(_shoulder[0].x) - 0.145) * (1.0 if h.x > 0.1 else 0.0)


func _fundo(h: Vector3) -> float:
	return lerpf(1.0, float(PEITO[species()][1]), 0.45) if absf(h.x) < 0.17 and h.y < 0.3 else 1.0


## Sentado na mesa: mãos em repouso, ou presas em algo, ou fazendo um gesto.
func _animate_seated(delta: float) -> void:
	if _arms.size() < 2:
		return
	var k := clampf(delta * 13.0, 0.0, 1.0)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var goal: Variant = _hand_goal(i, side)
		_firme[i] = move_toward(_firme[i], 1.0 if _agarra[i] != null else 0.0, delta * 5.0)
		if goal != null:
			_point_arm(i, side, goal, lerpf(k, 1.0, _firme[i]))   # segurando algo a mão vai junto, sem atraso
			continue
		_set_stretch(i, lerpf(_arms[i].f, 1.0, k))
		var idle := Quaternion.from_euler(Vector3(sin(_t * 1.5 + i * 2.0 + _phase) * 0.03, 0, 0))   # respira com as mãos
		arm_pivots[i].quaternion = arm_pivots[i].quaternion.slerp(idle, k)
		elbow_pivots[i].quaternion = elbow_pivots[i].quaternion.slerp(Quaternion.IDENTITY, k)
	if esq != null:   # tronco vivo: respira, balança e gira de leve; cada um no seu ritmo
		_peito_alvo = Vector3(sin(_t * 1.5 + _phase) * 0.02 - lean * 0.5, sin(_t * 0.43 + _phase) * 0.07, sin(_t * 0.61 + _phase * 2.0) * 0.05)
	if not _busy:
		body.rotation.z = lerpf(body.rotation.z, (sin(_t * 1.5 + _phase) + sin(_t * 2.6) * 0.4) * bebado * 0.14, k)
		_debruca = lerpf(_debruca, _alcance, clampf(delta * 8.0, 0.0, 1.0))
		_alcance = 0.0
		var foi := _adianta
		_adianta = lerpf(_adianta, minf(_falta * 1.25, 0.2), clampf(delta * 8.0, 0.0, 1.0))
		_falta = 0.0
		body.position += Vector3(0, (_adianta - foi) * 0.35, foi - _adianta)
		body.rotation.x = lerpf(body.rotation.x, -lean - _debruca, k)


## Onde a mão deve estar agora, no espaço do corpo (ou null = solta).
func _hand_goal(i: int, side: float) -> Variant:
	if hold[i] != null and not (gesture == "beber" and i == 1):
		return body.global_transform.affine_inverse() * (hold[i] as Vector3)
	if gesture == "":
		return null
	var t := _gest_t
	var o := Vector3.INF   # a partir do ombro; x positivo = para fora
	match gesture:
		"palmas":
			o = Vector3(-0.115 + absf(sin(t * 13.0)) * 0.09, 0.02, -0.24)
		"comemorar":
			o = Vector3(0.07 + sin(t * 11.0) * 0.03, 0.27 + absf(sin(t * 11.0)) * 0.07, -0.05)
		"susto":   # mãos para o alto, tremendo
			o = Vector3(0.1 + sin(t * 40.0) * 0.008, 0.24, -0.1)
		"rosto":   # mãos na cara (perdeu feio)
			o = Vector3(-0.07, 0.24 + sin(t * 9.0) * 0.01, -0.25)
		"facepalm":
			if i == 1:
				o = Vector3(-0.12, 0.33, -0.24)
		"pensar":
			o = Vector3(-0.11, 0.12, -0.25) if i == 1 else Vector3(-0.1, -0.06, -0.24)
		"roer":   # nervoso, roendo as unhas
			o = Vector3(-0.1 + sin(t * 23.0) * 0.006, 0.2 + sin(t * 31.0) * 0.008, -0.27)
		"soco":   # soca a mesa
			o = Vector3(0.02, 0.02 + absf(sin(t * 9.0 + i * 1.5)) * 0.18, -0.3)
		"tamborilar":
			if i == 1:
				o = hand_points[i] * Vector3(side, 1, 1) + Vector3(0, maxf(0.0, sin(t * 16.0)) * 0.035, 0)
		"ombros":   # "fazer o quê?"
			o = Vector3(0.17, 0.04 + sin(minf(t * 4.0, PI)) * 0.05, -0.15)
		"beber":   # leva à boca, inclina e volta
			if i == 1:
				o = Vector3(-0.115, 0.17, -0.3)
		"jogar", "apontar":
			if i == 1 and _gest_at != null:
				var to: Vector3 = body.global_transform.affine_inverse() * (_gest_at as Vector3)
				var from: Vector3 = arm_pivots[i].position + hand_points[i]
				if gesture == "apontar":
					var sh: Vector3 = arm_pivots[i].position
					return sh + (to - sh).normalized() * 0.3
				return from.lerp(to, sin(PI * clampf(t / _gest_secs, 0.0, 1.0)))
	if o == Vector3.INF:
		return null
	return arm_pivots[i].position + Vector3(o.x * side, o.y, o.z)


## Faz um gesto com as mãos: palmas, comemorar, susto, rosto, facepalm, pensar, roer, soco, tamborilar,
## ombros, beber, jogar (leva a mão até "at") e apontar.
func gesto(name: String, secs := 1.4, at: Variant = null) -> void:
	gesture = name
	_gest_t = 0.0
	_gest_secs = secs
	_gest_at = at


## Leva a mão ao ponto (espaço do corpo). Longe demais: o braço estica (até 3x) e afina.
var _alcance := 0.0      # quanto o corpo se inclina para a mão chegar longe (some sozinho)
var _debruca := 0.0
var _falta := 0.0        # o que falta mesmo debruçado...
var _adianta := 0.0      # ...o quadril sai da cadeira e adianta (metros do corpo)
const PERFIL := 0.92
const ESTICA_ARMA := 1.16    # com arma longa na barriga dos gordinhos falta um tico de braço
var _vez_arma := randi() % 3
var _quer_arma := Vector3.INF
var _passo_folga := 0.0
var mais_braco := 0.0        # bicho largo com arma longa: o braço de desenho estica mais um pouco (folga_braco)
var _perfil := 0.0
var de_perfil := false       # segurando espingarda com as duas mãos (Pavio Curto)


func _point_arm(i: int, side: float, goal: Vector3, k: float) -> void:
	var a: Vector3 = _arms[i].elbow
	var b: Vector3 = _arms[i].hand
	if not mesa.is_empty() and _agarra[i] == null:   # gesto em cima da mesa: a mão não entra no tampo
		var w: Vector3 = body.global_transform * goal
		var fr := -global_basis.orthonormalized().z
		w.y = maxf(w.y, maxf(altura_mesa(mesa, w), maxf(altura_mesa(mesa, w + fr * 0.06), altura_mesa(mesa, w + fr * 0.12))) + (0.05 if gesture == "jogar" else 0.09))
		goal = body.global_transform.affine_inverse() * w
	var need := (goal - arm_pivots[i].position).length() / ((a.length() + b.length()) * 0.98)
	# o que está à frente se alcança dobrando a cintura; o que está em cima ou atrás, não
	if not armado and (need > 1.0 or _debruca > 0.005):   # a arma anda junto com o ombro: inclinar não aproxima
		var alvo := Basis(Vector3.RIGHT, -_debruca) * goal + Vector3(0, 0, -_adianta)
		var braco := (a.length() + b.length()) * 0.98
		var curva := _curva_para(alvo, arm_pivots[i].position, braco, 0.8 if not mesa.is_empty() else 0.45)
		_alcance = maxf(_alcance, curva)
		if not standing and curva > 0.5:   # no meio da mesa: levanta um pouco da cadeira e vai para a frente
			_falta = maxf(_falta, clampf((Basis(Vector3.RIGHT, curva) * alvo).distance_to(arm_pivots[i].position) - braco, 0.0, 0.2))
	var folga := 1.0
	if _agarra[i] != null:
		folga = float(_agarra[i].get("estica", 1.0))
		need = maxf(need, folga)
	_set_stretch(i, lerpf(_arms[i].f, clampf(need, 1.0, 1.35 if nos_olhos else ESTICA_ARMA + mais_braco if armado or de_perfil else maxf(ESTICA, folga)), k))
	var f: float = _arms[i].f
	var polo := Vector3(0.9 * side, -0.8, 0.25)
	if not mesa.is_empty():   # mão no tampo: cotovelo para o lado; mão no alto (cartas): cotovelo caído
		var alto := smoothstep(0.08, 0.2, (body.global_transform * goal).y - float(mesa.y))
		polo = Vector3(0.9 * side, 0.05, 0.3).lerp(Vector3(0.75 * side, -0.9, 0.1), alto)
	if _agarra[i] != null and _agarra[i].has("polo"):
		polo = _agarra[i].polo
	elif _agarra[i] != null and not nos_olhos and not _agarra[i].get("mole", false):   # o antebraço chega na linha dos dedos: quem se ajeita é o cotovelo, não o pulso
		var om: Vector3 = arm_pivots[i].position
		var ded: Vector3 = (body.global_basis.orthonormalized().inverse() * (_agarra[i].dedos as Vector3)).normalized()
		var eixo := (goal - om).normalized()
		var quer := goal - ded * b.length() * f - om
		quer -= eixo * quer.dot(eixo)
		var pe := polo - eixo * polo.dot(eixo)
		if quer.length() > 0.01 and pe.length() > 0.01:
			polo = quer.normalized() * minf(quer.length() / 0.05, 1.0) * 1.6 + pe.normalized() * 0.5
			polo.x = maxf(polo.x * side, 0.02) * side   # o cotovelo não entra na barriga
	_reach(arm_pivots[i], elbow_pivots[i], a * f, b * f, goal, polo, k)   # na mesa o cotovelo abre para o lado


## A menor inclinação da cintura com que a mão alcança o ponto (0 = já alcança reto). alvo e ombro no espaço do corpo SEM inclinar:
## a conta não depende de quanto ele já está curvado, senão ele ficava preso lá embaixo.
static func _curva_para(alvo: Vector3, ombro: Vector3, braco: float, ate: float) -> float:
	var melhor := 0.0
	var falta := alvo.distance_to(ombro) - braco
	if falta <= 0.0:
		return 0.0
	var antes := falta
	for k in 10:
		var d := ate * (k + 1) / 10.0
		var f := (Basis(Vector3.RIGHT, d) * alvo).distance_to(ombro) - braco
		if f <= 0.0:
			return ate * (k + antes / (antes - f)) / 10.0
		if f < falta - 0.004:
			falta = f
			melhor = d
		antes = f
	return melhor


func _set_stretch(i: int, f: float) -> void:
	var m: Dictionary = _arms[i]
	if absf(float(m.f) - f) < 0.0005:
		return
	m.f = f
	var thin := 1.0 / sqrt(f)
	for part in ["sup", "inf"]:
		var b: Basis = m[part + "_b"]
		(m[part] as Node3D).basis = Basis(b.x * thin, b.y * f, b.z * thin)
	elbow_pivots[i].position = (m.elbow as Vector3) * f
	for kd in m.kids:
		(kd[0] as Node3D).position = (kd[1] as Vector3) + (m.hand as Vector3) * (f - 1.0)


## Quanto a arma precisa chegar mais perto para o braço i alcançar a pega sem esticar (vetor no mundo; zero = alcança).
func falta_braco(i: int) -> Vector3:
	if hold[i] == null or _agarra[i] == null or _arms.size() < 2:
		return Vector3.ZERO
	var v: Vector3 = (hold[i] as Vector3) - ombro_mundo(i)
	var ate: float = ((_arms[i].elbow as Vector3).length() + (_arms[i].hand as Vector3).length()) * 0.98 * (ESTICA_ARMA + mais_braco) * body.global_basis.get_scale().x - 0.004
	return -v.normalized() * maxf(0.0, v.length() - ate)


## Onde a arma cabe: fora do corpo E ao alcance das mãos. As duas contas se revezam, partindo do lugar do quadro anterior
## (senão ela pula de um lado para o outro), e o resultado anda poucos milímetros por quadro. Tudo na medida do corpo.
func acha_lugar(x: Transform3D, mt: Transform3D, pontos: PackedVector3Array, antes: Vector3, maos: Callable, duas: bool) -> Vector3:
	_vez_arma += 1
	if _vez_arma % 3 != 0 and _quer_arma.is_finite():   # a conta cara é feita um quadro sim, dois não: o caminho até lá já é suave
		mais_braco = clampf(mais_braco + _passo_folga, 0.0, 0.24)
		return antes + ((_quer_arma - antes) * 0.12).limit_length(0.0024)
	var bb := body.global_basis
	var y := Transform3D(x.basis, x.origin + bb * antes * 0.985)
	var resto := 0.0
	for k in 5:
		var sai := tira_do_corpo(y * mt, pontos, Vector3.ZERO)
		resto = sai.length()
		y.origin += sai
		maos.call(y)
		var f := falta_braco(1) + (falta_braco(0) if duas else Vector3.ZERO)
		y.origin += f
		if resto < 0.004 and f.length() < 0.002:
			break
	folga_braco(resto)
	_quer_arma = (bb.inverse() * (y.origin - x.origin)).limit_length(0.24)
	return antes + ((_quer_arma - antes) * 0.12).limit_length(0.0024)


## A arma ainda está "resto" metros dentro do corpo: o braço ganha folga aos poucos, e devolve mais devagar (sem tremer).
func folga_braco(resto: float) -> void:
	# O cálculo de alcance roda a cada três quadros. Distribui a correção entre eles.
	_passo_folga = 0.004 if resto > 0.012 else (-0.001 if resto < 0.004 else 0.0)
	mais_braco = clampf(mais_braco + _passo_folga, 0.0, 0.24)


## Fantoche de mão: o queixo (o polegar) desce e a parte de cima levanta só um pouco, dobrando no canto da boca.
## O queixo só desce até onde não entra no pescoço nem na roupa (bocas.gd); o que faltar, a cabeça levanta.
func _aplica_boca() -> void:
	if not _cabeca_pos.is_finite():
		_cabeca_pos = _cabeca.position
	var id := str(look.get("id", ""))
	var solta := 0.42 if id == "cavalo" else 0.0   # máscara: a boca nunca fecha de todo
	var q := lerpf(solta, 1.0, maxf(_abre, _bote_boca)) * (1.0 + _grito * 0.28)
	var lim: float = Bocas.LIMITE.get(id, 9.0)
	var chao: float = _olhao.queixo if _olhao != null and is_instance_valid(_olhao) else 0.0   # susto: o queixo cai até o chão
	queixo.set_blend_shape_value(_forma_boca, minf(q, lim))
	if _forma_chao >= 0:
		queixo.set_blend_shape_value(_forma_chao, chao)
	var sobe := minf(_quanto_sobe() + maxf(0.0, q - lim) * 0.5, 0.8) * (1.0 - 0.8 * clampf(chao * 3.0, 0.0, 1.0))
	_cabeca.rotation.x = sobe
	_cabeca.position = _cabeca_pos + DOBRA - Basis(Vector3.RIGHT, sobe) * DOBRA


var _bote := -1.0        # sapo: tempo do bote da língua (-1 = guardada)
var _bote_boca := 0.0
var _bote_em := 4.0

## Língua de sapo: guardada dobrada; de tempos em tempos (ou no meio do grito) dá o bote: abre a boca, estica num estalo, gruda e volta.
func _lingua_sapo(delta: float) -> void:
	if _bote < 0.0:
		_bote_em -= delta * (3.0 if _grito > 0.5 else 1.0)
		if _bote_em <= 0.0:
			_bote = 0.0
	var fora := 0.0
	if _bote >= 0.0:
		_bote += delta
		fora = smoothstep(0.1, 0.16, _bote) - smoothstep(0.3, 0.46, _bote)   # 60 ms para sair, volta mais devagar
		_bote_boca = 0.62 * (smoothstep(0.0, 0.1, _bote) - smoothstep(0.44, 0.6, _bote))
		if _bote > 0.62:
			_bote = -1.0
			_bote_boca = 0.0
			_bote_em = randf_range(9.0, 24.0)
	var treme := sin(_t * 55.0) * 0.35 * fora * (1.0 - fora * 0.4)
	queixo.set_blend_shape_value(_forma_lingua, treme + sin(_t * 9.0) * 0.12 * _abre)
	queixo.set_blend_shape_value(_forma_lingua + 1, maxf(fora, _abre * (0.03 + 0.03 * sin(_t * 12.0))))


## Fantoche: quanto a parte de cima da cabeça levanta com a boca aberta.
func _quanto_sobe() -> float:
	var id := str(look.get("id", ""))
	return _abre * float(INCLINA.get(id, 0.46)) * lerpf(float(QUEIXAO.get(id, CABECA_ABRE)), 0.85, _grito * (0.9 if QUEIXAO.has(id) else 0.3)) * (1.0 + _grito * (0.75 + sin(_t * 47.0) * 0.09))


## Bigode: molinha leve; mexe com a cabeça, treme um pouco quando o focinho fala.
func _balanca_fios(delta: float) -> void:
	var g := _fios_no.global_transform
	var p := g * Vector3(0, 0.13, -0.2)
	if _fio_antes == null or delta <= 0.0 or p.distance_to(_fio_antes) > 0.6:
		_fio_antes = p
		return
	var v := (g.basis.orthonormalized().inverse() * ((p - (_fio_antes as Vector3)) / delta)).limit_length(4.0)
	_fio_antes = p
	var dt := minf(delta, 0.03)
	var alvo := -v * 0.02 + Vector3(0, _abre * 0.006, 0)
	_fio_v += ((alvo - _fio) * 260.0 - _fio_v * 13.0) * dt
	_fio = (_fio + _fio_v * dt).limit_length(0.035)
	_fios.set_shader_parameter("dobra", _fio)


## Língua para fora é mole: fica para trás quando a cabeça mexe, passa do ponto e cai para o lado de baixo quando a cabeça tomba.
func _balanca_lingua(delta: float) -> void:
	if str(look.get("id", "")) == "coaxo":
		_lingua_sapo(delta)
		return
	var g := queixo.global_transform
	var b := g.basis.orthonormalized()
	var p := g * Vector3(0, 0.08, -0.2)
	if _lingua_antes == null or delta <= 0.0 or (p - (_lingua_antes as Vector3)).length() > 0.6:
		_lingua_antes = p
		return
	var v := (b.inverse() * ((p - (_lingua_antes as Vector3)) / delta)).limit_length(5.0)
	_lingua_antes = p
	var cai := b.inverse() * Vector3.DOWN
	var fala := _abre * (0.35 + 0.35 * sin(_t * 11.0) + _grito * 0.5)   # falando, a ponta bate no céu da boca; no grito ela sobe
	var alvo := Vector2(-(cai.x * 1.5 - v.x * 0.9), fala + clampf(-cai.z, -0.1, 1.0) * 1.3 + maxf(0.0, -v.y) * 0.7 + maxf(0.0, v.z) * 0.3)
	var dt := minf(delta, 0.03)
	if str(look.get("id", "")) == "cavalo":   # cabeça de borracha: o focinho inteiro é a mola, mais lerda e com mais sobra
		alvo = Vector2(-(cai.x * 0.9 - v.x * 1.6), clampf(-cai.z, -0.5, 1.0) * 0.7 - v.y * 0.9 + maxf(0.0, v.z) * 0.4 + _abre * 0.25 * sin(_t * 13.0))
		_lingua_v += ((alvo - _lingua) * 72.0 - _lingua_v * 2.4) * dt
		_lingua = (_lingua + _lingua_v * dt).clamp(Vector2(-1.35, -0.8), Vector2(1.35, 1.25))
	else:
		_lingua_v += ((alvo - _lingua) * 150.0 - _lingua_v * 7.5) * dt
		_lingua = (_lingua + _lingua_v * dt).clamp(Vector2(-1.1, -0.06), Vector2(1.1, 1.2))
	if _olhao != null and is_instance_valid(_olhao):   # olho para fora, língua para fora
		_lingua.y = maxf(_lingua.y, 1.15 * float(_olhao.lingua))
	queixo.set_blend_shape_value(_forma_lingua, _lingua.x)
	queixo.set_blend_shape_value(_forma_lingua + 1, _lingua.y)


## Quem fica parado com as mãos juntas: cada mão tem o seu lugar, para uma não atravessar a outra.
## cruza = braços cruzados, cada mão no braço oposto; palmas = uma palma contra a outra; sobre = uma pousada nas costas da outra; patas = lado a lado no peito, molinhas.
const MAOS_JUNTAS := {"guaxinim": "palmas", "capivara": "reza", "tartaruga": "sobre", "maca": "sobre", "ovelha": "sobre",
	"caramelo": "patas", "esquilo": "patas", "chihuahua": "patas", "jacare": "cruza", "coelho": "patas"}


func _maos_juntas(tipo: String, maos: Array) -> void:
	if armado or carry != null or gesture != "" or emote != "" or arm_kick > 0.0:
		return
	for i in 2:   # uma mão ocupada (copo, telefone...) desmancha a pose inteira
		if int(arm_pose[i]) != 0 or (hold[i] != null and (_agarra[i] == null or str(_agarra[i].get("quem", "")) != "juntas")):
			return
	var g := body.global_transform
	var b := g.basis.orthonormalized()
	var meio: Vector3 = ((maos[0] as Vector3) + (maos[1] as Vector3)) * 0.5
	for i in 2:
		var lado := -1.0 if i == 0 else 1.0
		var h: Vector3 = maos[i]
		var ponto: Vector3
		var dedos: Vector3
		var palma: Vector3
		var dobra := [0.0, 0.05, 0.0, 0.05, 0.0, 0.05, 0.0, 0.05, 0.0]
		match tipo:
			"palmas", "reza":
				dedos = Vector3(0, 0.5, -0.85) if tipo == "palmas" else Vector3(0, 0.95, -0.3)
				palma = Vector3(-lado, 0, 0)
				ponto = Vector3(lado * 0.003, meio.y, meio.z - 0.012) + dedos * ((h.y - meio.y) * 1.2 if tipo == "palmas" else 0.0)
			"sobre":
				dedos = Vector3(-lado, -0.3, 0)
				palma = Vector3(0, 0, 1)
				ponto = fora_do_corpo(Vector3(0, meio.y, -0.05), 0.02) + Vector3(lado * 0.012, lado * 0.006, -_palma_g * 2.15 if i == 1 else 0.0)
				dobra = [0.18, 0.2, 0.2, 0.22, 0.24, 0.25, 0.15, 0.2, 0.0] if i == 1 else [0.08, 0.1, 0.08, 0.1, 0.08, 0.1, 0.0, 0.1, 0.0]
			"cruza":
				# antebraços deitados e empilhados, colados no peito: a esquerda some entre as costelas e o braço direito; a direita pousa no braço esquerdo
				palma = Vector3(0, 0, 1)
				if i == 0:
					var mm := Silhueta.em(species(), 0.17)
					ponto = fora_do_corpo(Vector3(mm.x * 0.8, h.y - 0.03, -mm.y * 0.62), 0.024)
					dedos = Vector3(1, 0.05, 0.85)
					dobra = [0.05, 0.1, 0.05, 0.1, 0.05, 0.1, -0.5, 0.2, 0.0]
				else:
					var o := braco_pontos(0)
					var fat := maxf(1.0, absf((_shoulder[0] as Vector3).x) / 0.16)
					ponto = (o[0] as Vector3).lerp(o[1], 0.78) + Vector3(-0.35, 0.05, -1).normalized() * (0.04 * fat + 0.016)
					dedos = Vector3(-1, 0.1, 0.6)
					palma = Vector3(0.3, 0, 1)
					dobra = [0.3, 0.35, 0.3, 0.35, 0.3, 0.35, -0.45, 0.25, 0.0]
			_:
				dedos = Vector3(lado * 0.1, -0.35, -0.95)
				palma = Vector3(0, -0.95, 0.35)
				ponto = Vector3(lado * maxf(h.x, 0.092), h.y, h.z - 0.02)
				dobra = [0.3, 0.45, 0.32, 0.48, 0.36, 0.5, 0.2, 0.3, 0.0]
		agarra(i, g * ponto, b * dedos, b * palma, dobra)
		_agarra[i].quem = "juntas"
		if tipo == "cruza":   # braço um tico mais comprido, para dobrar de verdade, e cotovelo caído junto das costelas
			_agarra[i].estica = 1.36
			_agarra[i].polo = Vector3(0.75 * lado, -1, -0.1)
		_agarra[i].mole = tipo == "patas"   # patinha pendurada: o cotovelo fica embaixo e quem cai é o pulso


## Quem fica parado com a mão encostada no próprio corpo: [esquerda, direita]. cintura = punho no quadril, dedos para a frente;
## costas = dorso da mão na lombar; queixo = dedos dobrados embaixo do queixo; bolso = mão dentro do bolso; lapela = palma no peito.
const MAOS_POUSADAS := {"loba": ["cintura", ""], "coruja": ["costas", "queixo"], "porco": ["costas", "lapela"], "burro": ["costas", ""], "galinha": ["cintura", "cintura"],
	"pato": ["cintura", "cintura"], "tucano": ["cintura", "cintura"], "macaco": ["", "barriga"], "jonento": ["", "barriga"], "jubisco": ["bolso", "bolso"]}


func _mao_pousada(i: int, tipo: String, h: Vector3) -> void:
	if tipo == "" or armado or carry != null or gesture != "" or emote != "" or arm_kick > 0.0 or int(arm_pose[i]) != 0:
		return
	if hold[i] != null and (_agarra[i] == null or str(_agarra[i].get("quem", "")) != "pousada"):
		return
	if tipo == "cintura" and h.y > 0.2:   # a mão subiu (continência): solta
		return
	var lado := -1.0 if i == 0 else 1.0
	var ponto: Vector3
	var dedos: Vector3
	var palma: Vector3
	var polo: Vector3
	var dobra := [0.15, 0.25, 0.15, 0.25, 0.2, 0.3, 0.1, 0.2, 0.0]
	match tipo:
		"cintura":
			ponto = fora_do_corpo(Vector3(lado * 0.09, 0.075, -0.03), 0.014)
			dedos = Vector3(-lado * 0.35, -0.45, -1)
			palma = Vector3(-lado, 0, -0.1)
			polo = Vector3(lado, -0.1, 0.45)
			dobra = [0.3, 0.35, 0.3, 0.35, 0.3, 0.35, 0.35, 0.1, 0.0]
		"costas":
			ponto = fora_do_corpo(Vector3(lado * 0.02, 0.12, 0.05), 0.045)
			dedos = Vector3(-lado, 0.25, 0.05)
			palma = Vector3(0, 0, 1)
			polo = Vector3(lado, -0.5, 0.3)
		"bolso":   # a mão some dentro do pano, de lado e esticada (dobrada, os dedos apareciam na abertura da frente); fica de fora só o punho da manga
			ponto = Vector3(lado * 0.064, -0.03, 0.012)
			dedos = Vector3(-lado * 0.06, -1, 0.12)
			palma = Vector3(-lado, 0, 0.25)
			polo = Vector3(lado, 0.05, 0.75)
			dobra = [0.1, 0.12, 0.1, 0.12, 0.1, 0.12, 0.15, 0.1, 0.0]
		"queixo":
			ponto = fora_do_corpo(Vector3(lado * 0.03, 0.27, -0.12), 0.03) + Vector3(0, 0, 0.012)
			dedos = Vector3(-lado * 0.45, 1, 0.1)
			palma = Vector3(-lado * 0.2, 0.1, 1)
			polo = Vector3(lado * 0.6, -1, -0.2)
			dobra = [0.35, 0.5, 0.9, 1.0, 1.0, 1.1, 0.4, 0.1, 0.0]
		"lapela":
			ponto = fora_do_corpo(Vector3(lado * 0.035, 0.215, -0.05), 0.016)
			dedos = Vector3(-lado, 0.35, 0.1)
			palma = Vector3(0, 0, 1)
			polo = Vector3(lado, -0.6, 0.1)
		"barriga":
			ponto = fora_do_corpo(Vector3(h.x * lado, h.y, -0.05), 0.016)
			dedos = Vector3(-lado, -0.25, 0.1)
			palma = Vector3(0, 0, 1)
			polo = Vector3(lado, -0.6, 0.15)
	var g := body.global_transform
	var b := g.basis.orthonormalized()
	agarra(i, g * ponto, b * dedos, b * palma, dobra)
	_agarra[i].quem = "pousada"
	_agarra[i].bolso = tipo == "bolso"
	_agarra[i].polo = polo
	_agarra[i].estica = 1.1


## DJ Coaxo parado: a palma encosta na concha do fone por fora, dedos para cima abraçando a borda e polegar por baixo, na frente.
func _mao_no_fone() -> void:
	if _fone == null:
		_fone = head_fx.find_child("Chapeu", true, false) as Node3D
	if _fone == null or not _fone.is_visible_in_tree() or armado or carry != null or gesture != "" or emote != "" or int(arm_pose[1]) != 0 or arm_kick > 0.0 or (hold[1] != null and _agarra[1] == null):
		return
	if _agarra[1] != null and _agarra[1].get("quem", "") != "fone":
		return
	var b := _fone.global_basis.orthonormalized()
	agarra(1, _fone.global_transform * Vector3(0.338, -0.135, 0.01), b.y + b.z * 0.12, -b.x, [0.22, 0.42, 0.24, 0.45, 0.28, 0.5, 0.15, 0.3, 0.0])
	_agarra[1].quem = "fone"


## Rabo com física: a ponta fica para trás quando o corpo anda, gira ou pula, passa do ponto e volta; parado, abana devagar.
func _balanca_rabo(delta: float) -> void:
	var g := body.global_transform
	var b := g.basis.orthonormalized()
	var e := g.basis.get_scale().x
	var p := g * Vector3(0, 0.15, 0.32)
	if _rabo_antes == null or delta <= 0.0 or (p - (_rabo_antes as Vector3)).length() > 0.8:
		_rabo_antes = p
		return
	var v := (b.inverse() * ((p - (_rabo_antes as Vector3)) / delta / e)).limit_length(7.0)
	_rabo_antes = p
	var abana := sin(_t * 1.9 + _phase)
	var alvo := Vector3(-v.x * 0.16 + abana * 0.22, -v.y * 0.12 + sin(_t * 1.3 + _phase) * 0.05, -v.z * 0.13)
	var dt := minf(delta, 0.03)
	_rabo_v += ((alvo - _rabo) * 95.0 - _rabo_v * 6.0) * dt
	_rabo = (_rabo + _rabo_v * dt).clamp(Vector3(-1, -0.7, -0.12), Vector3(1, 0.7, 0.8))   # para a frente é o corpo: quase não entra
	tail.rotation = Vector3(0, _rabo.x * 0.3, 0)


## Limites do pulso de verdade: gira junto com o antebraço (uns 100° contando o ombro), dobra 65° para frente e para trás
## e só uns 25° para os lados. O que passar disso não aparece: quem tem que resolver é o braço.
func _pulso_real(q: Quaternion, i: int) -> Quaternion:
	var c := _neutro(i)
	if q.w < 0.0:
		q = -q
	var gira := Quaternion(0, q.y, 0, q.w).normalized() if absf(q.y) + absf(q.w) > 0.001 else Quaternion.IDENTITY
	var dobra := (gira.inverse() * q).normalized()
	if dobra.w < 0.0:
		dobra = -dobra
	var a := dobra.get_angle()
	var v := dobra.get_axis() * a if a > 0.001 else Vector3.ZERO
	v = Vector3(clampf(v.x, -0.45, 0.45), v.y, clampf(v.z, -1.15, 1.15))
	var g := 2.0 * atan2(gira.y, gira.w)
	var lim := TORCE if gesture != "" or emote != "" else 2.3   # segurando coisa o ombro ajuda: a mão tem que ficar no lugar
	gira = Quaternion(Vector3.UP, c + clampf(wrapf(g - c, -PI, PI), -lim, lim))
	return (gira * Quaternion(v.normalized(), v.length()) if v.length() > 0.001 else gira).normalized()


const TORCE := 1.6   # uns 92° para cada lado do neutro (punho de gente: 80 a 90)

## Quanto o punho gira, a partir do desenho, para o polegar ficar do lado de dentro do cotovelo (o lado para onde o braço dobra).
## É o descanso do antebraço de verdade. Braço quase reto não tem "dentro": vai voltando para o giro zero.
func _neutro(i: int) -> float:
	if _arms.size() < 2 or _juntas[i].is_empty() or not _juntas[i].has("pola"):
		return 0.0
	var eb: Basis = elbow_pivots[i].basis
	var sobe: Vector3 = eb.inverse() * -(_arms[i].elbow as Vector3)      # do cotovelo para o ombro, no espaço do antebraço
	var m: Vector3 = (Basis(_turn(Vector3.DOWN, _arms[i].hand)).inverse() * sobe) / sobe.length()
	m.y = 0.0
	var k := smoothstep(0.12, 0.42, m.length())
	if k <= 0.0:
		return 0.0
	var pol := signf((_juntas[i].pola as Vector3).z)
	return atan2(m.x * pol, m.z * pol) * k


## Ponto do mundo onde está a palma da mão.
func palm(i: int) -> Vector3:
	if _arms.size() < 2:
		return global_position
	return elbow_pivots[i].global_transform * ((_arms[i].hand as Vector3) * float(_arms[i].f))


func play_emote(name: String) -> void:
	stop_emote()
	if name == "ragdoll":   # corpo mole: cai largado, fica um pouco no chão e levanta
		if standing and mole == null:
			var g := global_basis.orthonormalized()
			amolece(g * Vector3(randf_range(-0.8, 0.8), 1.4, randf_range(0.6, 1.5)), chao_mole if is_finite(chao_mole) else global_position.y)
			Net.after(self, 2.1, levanta)
		return
	emote = name
	_emote_t = 0.0
	if name.begins_with("olho_"):
		if name == "olho_salta":
			_pop_eyes(0.99)
		else:
			esbugalha(name.substr(5))
	if Dancas.BPM.has(name):   # entra na batida: quem dança junto fica no mesmo tempo
		_beat0 = fposmod(Time.get_ticks_msec() / 1000.0 * Dancas.BPM[name] / 60.0, 1.0)
		if name == "frevo":
			_umbrella()
	var dura := 2.4
	if name == "dormir":   # deitado até levantar
		return
	if name in DANCES or Mov.tem(name):
		dura = DANCE_SECS if name in DANCES or Mov.repete(name) else maxf(Mov.duracao(name), 2.05)
	Net.after(self, dura, func():
		if emote == name and _emote_t > 2.0:
			stop_emote())


func _coreo() -> bool:
	return emote != "" and (emote in DANCES or Mov.tem(emote))


func stop_emote() -> void:
	if emote == "":
		return
	var was_dance := _coreo()
	emote = ""
	if _prop != null:
		_prop.queue_free()
		_prop = null
	body.scale = Vector3.ONE
	if head_fx != null:
		head_fx.position = Vector3.ZERO
	if not was_dance:   # (a dança volta sozinha, suave)
		body.rotation = Vector3.ZERO
		body.position.y = body_y
		if head_fx != null:
			head_fx.rotation = Vector3.ZERO


# ---------------------------------------------------------------- danças (coreografias em dancas.gd)

func _dance(delta: float) -> void:
	if _busy:
		return
	if Mov.tem(emote):
		_movimento(delta)
		return
	var p := Dancas.pose(emote, _beat0 + _emote_t * Dancas.BPM[emote] / 60.0)
	var k := clampf(delta * lerpf(8.0, 26.0, clampf(_emote_t * 2.0, 0.0, 1.0)), 0.0, 1.0)   # começa macio, depois firme na batida
	body.position = body.position.lerp(Vector3(0, body_y, 0) + p.hip, k)
	body.quaternion = body.quaternion.slerp(Quaternion.from_euler(p.rot), k)
	if head_fx != null:
		head_fx.quaternion = head_fx.quaternion.slerp(Quaternion.from_euler(p.head), k)
	_peito_alvo = Vector3((p.rot as Vector3).x * 0.7, -(p.rot as Vector3).y * 0.6, -(p.rot as Vector3).z * 0.9)   # quadril para um lado, ombros para o outro
	var to_body := body.transform.affine_inverse()
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		# perna: o pé fica no chão (espaço do boneco), o joelho dobra para a frente
		var foot: Vector3 = to_body * (Vector3(0.09 * side, body_y - TORNOZELO, 0) + p.feet[i])
		foot.x = side * maxf(foot.x * side, 0.05)   # uma perna não atravessa a outra
		_reach(leg_pivots[i], knee_pivots[i], Vector3(0.005 * side, -0.16, 0), Vector3(0, -0.16, 0), foot, Vector3(0.12 * side, 0, -1), k)
		# braço: a mão vai ao ponto pedido, o cotovelo aponta para "pole"
		var h: Vector3 = p.hands[i]
		var po: Vector3 = p.pole
		if esq != null:   # dança desenhada no corpo magro: nos largos a mão acompanha o ombro
			h.x += maxf(0.0, absf((_shoulder[i] as Vector3).x) - 0.145) * (1.3 if h.x > 0.05 else 0.4)
			h.z *= _fundo(h) if h.z < 0.0 else 1.0
		_set_stretch(i, 1.0)
		_reach(arm_pivots[i], elbow_pivots[i], _arms[i].elbow, _arms[i].hand,
			Vector3(h.x * side, h.y, h.z), Vector3(po.x * side, po.y, po.z), k)


## Movimento capturado (movimentos.gd): mesma ideia da dança, com o corpo inteiro podendo girar e sair do chão.
func _movimento(delta: float) -> void:
	var t := _emote_t
	if Mov.repete(emote):
		t += _beat0 * 2.0
	var p := Mov.pose(emote, t)
	if p.is_empty():
		return
	var k := clampf(delta * lerpf(9.0, 34.0, clampf(_emote_t * 3.0, 0.0, 1.0)), 0.0, 1.0)
	body.position = body.position.lerp(Vector3(0, body_y, 0) + p.hip, k)
	body.quaternion = body.quaternion.slerp(p.rot, k)
	if head_fx != null:
		head_fx.quaternion = head_fx.quaternion.slerp(p.head, k)
	_peito_alvo = Vector3(0, clampf(p.giro, -0.5, 0.5), 0)
	var to_body := body.transform.affine_inverse()
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var foot: Vector3 = to_body * (Vector3(0.09 * side, body_y - TORNOZELO, 0) + p.feet[i])
		foot.x = side * maxf(foot.x * side, -0.01 if absf(foot.z) > 0.06 else 0.04)
		_reach(leg_pivots[i], knee_pivots[i], Vector3(0.005 * side, -0.16, 0), Vector3(0, -0.16, 0), foot, Vector3(0.2 * side, 0, -1), k)
		var h: Vector3 = p.hands[i]
		var po: Vector3 = p.poles[i]
		if esq != null:
			h.x += maxf(0.0, absf((_shoulder[i] as Vector3).x) - 0.145) * (1.3 if h.x > 0.05 else 0.4)
			h.z *= _fundo(h) if h.z < 0.0 else 1.0
		_set_stretch(i, 1.0)
		_reach(arm_pivots[i], elbow_pivots[i], _arms[i].elbow, _arms[i].hand,
			Vector3(h.x * side, h.y, h.z), Vector3(po.x * side, po.y, po.z), k)


## Dobra um membro de duas partes (a, b = ossos em repouso) para a ponta chegar em "target" (no espaço do corpo).
func _reach(root: Node3D, mid: Node3D, a: Vector3, b: Vector3, target: Vector3, pole: Vector3, k: float) -> void:
	var la := a.length()
	var lb := b.length()
	var d := target - root.position
	var dist := clampf(d.length(), absf(la - lb) + 0.02, (la + lb) * 0.998)
	d = d.normalized() if d.length() > 0.001 else Vector3.DOWN
	var perp := pole - d * pole.dot(d)
	perp = perp.normalized() if perp.length() > 0.001 else d.cross(Vector3.RIGHT).normalized()
	var x := (la * la - lb * lb + dist * dist) / (2.0 * dist)
	var elbow := d * x + perp * sqrt(maxf(la * la - x * x, 0.0))
	var q1 := _turn(a, elbow)
	root.quaternion = root.quaternion.slerp(q1, k)
	mid.quaternion = mid.quaternion.slerp(_turn(b, q1.inverse() * (d * dist - elbow)), k)


static func _turn(from: Vector3, to: Vector3) -> Quaternion:
	var f := from.normalized()
	var t := to.normalized()
	if f.dot(t) < -0.9999:
		# A meia-volta exige eixo perpendicular ao osso. Completa o ângulo residual.
		var eixo := Vector3.BACK.slide(f)
		if eixo.length_squared() < 0.0001:
			eixo = Vector3.RIGHT.slide(f)
		return (Quaternion(-f, t) * Quaternion(eixo.normalized(), PI)).normalized()
	return Quaternion(f, t)


## Sombrinha colorida do frevo na mão direita.
func _umbrella() -> void:
	_prop = Node3D.new()
	elbow_pivots[1].add_child(_prop)
	_prop.position = hand_points[1] - elbow_pivots[1].position
	_prop.rotation.x = PI
	_cyl(_prop, 0.006, 0.2, Color(0.9, 0.9, 0.9), Vector3(0, 0.1, 0))
	var cols := [Color(0.9, 0.12, 0.15), Color(1, 0.8, 0.05), Color(0.1, 0.6, 0.25), Color(0.1, 0.35, 0.85)]
	for c in 4:   # cúpula em gomos
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for g in [c, c + 4]:
			var a0: float = g * TAU / 8.0
			var a1: float = (g + 1) * TAU / 8.0
			for v in [Vector3(0, 0.25, 0), Vector3(cos(a0) * 0.17, 0.17, sin(a0) * 0.17), Vector3(cos(a1) * 0.17, 0.17, sin(a1) * 0.17)]:
				st.add_vertex(v)
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var m := StandardMaterial3D.new()
		m.albedo_color = cols[c]
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.6
		mi.material_override = m
		_prop.add_child(mi)
	_apply_layer(_prop)


## Emotes de mão feitos com o pulso certo: a palma olha para quem vê e o cotovelo quase não anda.
func _emote_mao() -> void:
	if esq == null or not standing or mole != null or not (emote in ["acenar", "joinha", "palmas"] or emote.begins_with("olho_")):
		return
	var t := _emote_t
	var x := body.global_transform
	var g := x.basis.orthonormalized()
	for i in 2:
		if i == 0 and not (emote == "palmas" or emote.begins_with("olho_")):
			continue
		var fora := g.x * (-1.0 if i == 0 else 1.0)
		var lado := -1.0 if i == 0 else 1.0
		var o: Vector3 = arm_pivots[i].position
		var casco: bool = not (_juntas[i] as Dictionary).has("d1a")
		var bicudo := 0.055 if queixo != null else 0.0
		match emote:
			"acenar":
				agarra(i, x * (o + Vector3((0.15 + bicudo + sin(t * 12.0) * 0.025) * lado, 0.05 + 0.17 * _chega(t), -0.15)), g.y + g.x * 0.38 * sin(t * 12.0 - 0.4), -g.z, MAO.aberta)
			"joinha":
				agarra(i, x * (o + Vector3((0.02 + bicudo) * lado, -0.02 + 0.12 * _chega(t), -0.28)), g.y - g.z * 0.3 if casco else -g.z * 0.82 - fora * 0.57, -fora if casco else -fora * 0.82 + g.z * 0.57, MAO_CASCO if casco else (MAO.punho if t < 0.12 else MAO.joinha))
			"olho_amor":   # uma mão em cima da outra no coração, dedos para dentro
				agarra(i, x * Vector3(0.03 * lado, o.y - 0.085 - 0.03 * i, -0.17 * _fundo(Vector3(0, o.y - 0.13, -0.2)) - 0.035 - 0.035 * i + sin(t * 7.0) * 0.008), -fora + g.y * 0.35, g.z, MAO.solta)
			"olho_salta", "olho_cone", "olho_funil", "olho_fila", "olho_soltos", "olho_queixo":   # susto de desenho: cotovelo dobrado, palma para a frente, dedos abertos para cima
				var sobe := _chega(t) * (1.0 - smoothstep(1.9, 2.15, t))
				if t > 2.1:
					continue
				var treme := Vector3(sin(t * 44.0 + i), cos(t * 39.0 + i), 0) * 0.006
				if emote in ["olho_salta", "olho_soltos"]:   # braços em "L": cotovelo na altura do ombro, antebraço em pé, polegar para dentro
					var longe := maxf(0.21, _cabeca_x() + 0.1 - absf(o.x))   # fora da cabeça, qualquer que seja a largura dela
					agarra(i, x * (o + treme + Vector3(lerpf(0.1, longe, sobe) * lado, -0.1 + 0.23 * sobe, -0.07)), g.y + fora * 0.12, -g.z + fora * 0.1, MAO.aberta)
					_agarra[i].polo = Vector3(lado, -0.55, 0.15)
				else:   # mãos espalmadas ao lado do quadril, dedos para cima, cotovelo colado para trás
					agarra(i, x * (o + treme + Vector3((0.06 + 0.13 * sobe) * lado, -0.23 + 0.03 * sobe, -0.17)), g.y + fora * 0.65 - g.z * 0.25, -g.z + g.y * 0.2, MAO.aberta)
					_agarra[i].polo = Vector3(0.35 * lado, -0.5, 1.0)
			"palmas":
				var abre := pow(absf(sin(t * 13.5)), 0.7) * 0.075
				agarra(i, x * Vector3((0.004 + abre) * lado, o.y + 0.0, -0.26 - bicudo), g.y * 0.7 - g.z * 0.7, -fora, [0.08, 0.12, 0.08, 0.12, 0.1, 0.15, 0.0, 0.0, 0.25])


func _emote_arm(i: int, side: float, cur: Vector3) -> Vector3:
	var t := _emote_t
	match emote:
		"acenar":   # tchau com a mão direita
			if i == 1:
				return Vector3(-2.7, 0, 0.55 + sin(t * 14.0) * 0.4)
		"comemorar":
			return Vector3(-2.9 + sin(t * 12.0) * 0.2, 0, side * 0.35)
		"palmas":
			return Vector3(-0.7, side * (0.42 + sin(t * 18.0) * 0.28), 0)   # palma na frente do peito
		"joinha":
			if i == 1:
				return Vector3(-1.3, 0, -0.2)
		"facepalm":
			if i == 1:
				return Vector3(-1.35, 0.55, 0)   # mão na testa
		"flexao":   # mostra os músculos
			return Vector3(-1.2, 0, side * 1.5) if fmod(t, 0.6) < 0.3 else Vector3(-1.6, 0, side * 1.2)
		"pensar":
			if i == 1:
				return Vector3(-0.85, 0.6, 0)   # mão no queixo
		"chorar":   # mãos no rosto
			return Vector3(-1.35, side * 0.42, 0)
		"bravo":   # braços duros para baixo, punhos tremendo
			return Vector3(0.2 + sin(t * 30.0) * 0.08, 0, side * 0.3)
		"desmaiar":
			return Vector3(-0.3, 0, side * 1.2)
		"olho_amor":   # mãos no coração
			return Vector3(-0.75, side * 0.62, 0)
		"olho_salta", "olho_cone", "olho_funil", "olho_fila", "olho_soltos", "olho_queixo":   # braços jogados para o alto, tremendo
			var sobe := smoothstep(0.04, 0.2, t) * (1.0 - smoothstep(1.9, 2.15, t))
			return Vector3(-0.3 * sobe + sin(t * 44.0 + i) * 0.05, 0, side * lerpf(0.1, 2.05, sobe))
		"mortal":   # agacha com braços para trás, abraça os joelhos no ar, pousa com ta-dá
			if t < 0.25:
				return Vector3(0.9, 0, side * 0.2)
			if t < 1.05:
				return Vector3(-1.3, 0, side * -0.2)
			return Vector3(-2.8, 0, side * -0.55)
	return cur


## Pernas nas danças: x = coxa (frente/trás), y = joelho, z = abrir para o lado.
func _emote_leg(i: int, side: float) -> Vector3:
	var t := _emote_t
	match emote:
		"bravo":   # bate o pé
			return Vector3(0.6 if i == 1 and fmod(t, 0.5) < 0.25 else 0.0, 0, 0)
		"desmaiar":
			return Vector3(0.3, -0.2, side * -0.2)
		"mortal":
			if t < 0.25 or (t > 1.05 and t < 1.25):   # agachado (impulso / pouso)
				return Vector3(0.9, -1.6, side * -0.12)
			if t < 1.05:   # encolhido no ar
				return Vector3(1.4, -2.0, side * -0.1)
			return Vector3(0, 0, side * -0.18)
	return Vector3.ZERO


func _emote_body() -> void:
	var t := _emote_t
	match emote:
		"olho_amor":   # derretido: balança de um lado para o outro
			if head_fx != null:
				head_fx.rotation.z = sin(t * 3.6) * 0.16
		"olho_salta", "olho_cone", "olho_funil", "olho_fila", "olho_soltos", "olho_queixo":   # encolhe e espicha no estalo
			var e := smoothstep(0.08, 0.16, t) * (1.0 - smoothstep(1.9, 2.15, t))
			var c := sin(PI * clampf(t / 0.12, 0.0, 1.0)) * 0.1
			body.scale = Vector3(1.0 + c - 0.05 * e, 1.0 - c + 0.07 * e, 1.0 + c - 0.05 * e)
			if head_fx != null:
				head_fx.rotation.x = 0.0 if emote == "olho_queixo" else 0.12 * e   # queixo no chão: cabeça no prumo
		"comemorar":
			body.position.y = body_y + absf(sin(t * 7.0)) * 0.18
		"chorar":
			if head_fx != null:
				head_fx.rotation.x = 0.4 + sin(t * 14.0) * 0.06
			body.scale = Vector3.ONE * (1.0 + sin(t * 14.0) * 0.02)
		"bravo":
			if head_fx != null:
				head_fx.rotation.z = sin(t * 30.0) * 0.06
			body.scale = Vector3(1.05, 0.95, 1.05)
		"mortal":   # mortal para trás: agacha, pula, gira 360° no ar e pousa amassando
			if t < 0.25:
				body.position.y = body_y - t / 0.25 * 0.12
				body.scale = Vector3(1.1, 0.9, 1.1)
			elif t < 1.05:
				var u := (t - 0.25) / 0.8
				body.position.y = body_y + sin(PI * u) * 0.75
				body.rotation.x = TAU * (u * u * (3.0 - 2.0 * u))
				body.scale = Vector3(0.95, 1.08, 0.95)
			elif t < 1.25:
				body.rotation.x = 0.0
				body.position.y = body_y - 0.1
				body.scale = Vector3(1.2, 0.82, 1.2)
			else:
				body.position.y = lerpf(body.position.y, body_y, 0.3)
				body.scale = body.scale.lerp(Vector3.ONE, 0.25)
		"desmaiar":   # cai de costas devagar e volta num pulo
			body.rotation.x = -minf(t * 1.4, 1.3) if t < 1.9 else lerpf(-1.3, 0.0, minf((t - 1.9) * 4.0, 1.0))
		"facepalm", "pensar":
			if head_fx != null:
				head_fx.rotation.x = 0.3
		"rir":
			if head_fx != null:
				head_fx.rotation.x = -0.3 + sin(t * 20.0) * 0.08
			body.scale = Vector3.ONE * (1.0 + sin(t * 20.0) * 0.04)
			talk(0.1)


## Para onde os olhos vão. A cena pode mandar (olhar_para); senão o boneco escolhe sozinho: quem está falando,
## quem está mais perto na frente dele ou, sem mais ninguém, a câmera.
func olhar_para(ponto: Vector3, secs := 0.4) -> void:
	_foco = ponto
	_foco_ate = _t + secs


## Meio dos olhos no mundo (é para cá que os outros olham).
## Pescoço parado (sem respiração nem emote), no espaço do pai da cabeça.
func descanso_cabeca() -> Vector3:
	return _head0 if _head0 != Vector3.ZERO else head.position


## Meio dos olhos a partir do pescoço.
func descanso_olhos() -> Vector3:
	if eyes.size() < 2:
		return Vector3(0, 0.24, -0.1)
	return Vector3(0, (eyes[0].get_meta("base", eyes[0].position).y + eyes[1].get_meta("base", eyes[1].position).y) / 2.0, -0.1)


func olhos_mundo() -> Vector3:
	return head_fx.global_transform * Vector3(0, 0.24, -0.1)


## Rosto de quem está jogando neste computador: o boneco dele na 3ª pessoa, a câmera na 1ª.
static func rosto_jogador(no: Node) -> Vector3:
	var cam := no.get_viewport().get_camera_3d()
	for b in no.get_tree().get_nodes_in_group("boneco"):
		if b.layer == 2 and b.head_fx != null and (cam == null or b.olhos_mundo().distance_to(cam.global_position) > 0.6):
			return b.olhos_mundo()
	return cam.global_position if cam != null else Vector3.INF


func _falando() -> bool:
	return mic_level > 0.12 or Time.get_ticks_msec() / 1000.0 < _talk_until


## Escolhe um rosto interessante (de vez em quando troca).
func _acha_foco() -> void:
	_quem = null
	var frente := -head_fx.global_basis.z.normalized()
	var de := olhos_mundo()
	var melhor := 0.0
	for b in get_tree().get_nodes_in_group("boneco"):
		if b == self or not b.is_visible_in_tree() or b.head_fx == null:
			continue
		var d: Vector3 = b.olhos_mundo() - de
		var dist := d.length()
		if dist > 7.0 or dist < 0.05 or d.dot(frente) < dist * 0.35:
			continue
		var nota := (d.dot(frente) / dist) / (0.8 + dist) * randf_range(0.6, 1.4) * (3.0 if b._falando() else 1.0)
		if nota > melhor:
			melhor = nota
			_quem = b
	_tem_gente = _quem != null or get_tree().get_nodes_in_group("boneco").size() > 1


## Jogador de verdade: os olhos vão para onde a pessoa está olhando; se tem um rosto perto da mira, vão nele.
func mira_olhos(de: Vector3, dir: Vector3) -> void:
	var alvo := de + dir * 4.0
	var melhor := 0.955
	for b in get_tree().get_nodes_in_group("boneco"):
		if b == self or not b.is_visible_in_tree() or b.head_fx == null:
			continue
		var d: Vector3 = b.olhos_mundo() - de
		if d.length() < 7.0 and d.normalized().dot(dir) > melhor:
			melhor = d.normalized().dot(dir)
			alvo = b.olhos_mundo()
	olhar_para(alvo, 0.3)


var olhos_loucos := 0.0      # segundos girando (levou tiro tocando piano)


## Os olhos vão até o alvo aos saltinhos, como olho de verdade, cada um com a sua conta (de perto ficam vesguinhos).
func _move_pupils(delta: float) -> void:
	if (pupils.is_empty() and face_quad == null) or not is_inside_tree():
		return
	_wander_t -= delta
	if _wander_t <= 0.0:
		_wander_t = randf_range(1.2, 3.2)
		_wander = Vector2(randf_range(-0.6, 0.6), randf_range(-0.3, 0.25))
		_distrai = randf() < 0.15   # olhadinha para o nada
		if _distrai:
			_wander_t = randf_range(0.35, 0.8)
		_acha_foco()
	var alvo := Vector3.INF
	if _foco != Vector3.INF and _t < _foco_ate:
		alvo = _foco
	elif _quem != null and is_instance_valid(_quem) and _quem.is_inside_tree():
		alvo = _quem.olhos_mundo()
	elif not _tem_gente:
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			alvo = cam.global_position
	# o olho salta e para (30 a 60 ms por salto), e quem olha um rosto passeia entre os olhos e a boca
	var k := 1.0 - exp(-delta * 48.0)
	_salto_t -= delta
	if _salto_t <= 0.0:
		_salto_t = randf_range(0.4, 1.5)
		_salto = Vector3(randf_range(-0.05, 0.05), randf_range(-0.07, 0.03), 0)
	if alvo != Vector3.INF:
		alvo += head_fx.global_basis.orthonormalized() * _salto
	var inv := head_fx.global_transform.affine_inverse()
	var local := inv * alvo - Vector3(0, 0.24, 0) if alvo != Vector3.INF else Vector3(0, 0, 1)
	var ve := not _distrai and local.length() > 0.1 and local.normalized().z < -0.25   # está na frente do rosto?
	for i in _globos.size():
		var o: Dictionary = _globos[i]
		var u: Vector2 = _wander + o.torto   # à toa, cada bicho fica com a vesguice dele
		if ve:
			u = Olhos.ponto(o, (inv * alvo - head_fx.to_local((o.olho as Node3D).get_parent().global_transform * (o.olho.get_meta("base") as Vector3))).normalized())
		if olhos_loucos > 0.0:   # cada olho gira para um lado
			u = Vector2.from_angle(_t * 13.0 * (1.0 if i == 0 else -1.0)) * 0.8
		if i == 0 and (o.u as Vector2).distance_to(u) > 0.75 and _blink > 0.5 and randf() < 0.4:
			_blink = 0.0   # virada grande de olho costuma vir com uma piscada
		Olhos.mira(o, u, k)
	olhos_loucos = maxf(0.0, olhos_loucos - delta)
	if not _globos.is_empty():
		return
	var goal := _wander
	if ve:
		var dir := local.normalized()
		goal = Vector2(dir.x, dir.y) / maxf(0.35, -dir.z) * 0.9
	_gaze = _gaze.lerp(goal.limit_length(1.0), k)
	if face_quad != null:   # rosto desenhado: o desenho escorrega de leve para onde a pessoa olha
		face_quad.position = Vector3(_gaze.x * 0.02, 0.2 + _gaze.y * 0.014, -0.193)
	for p in pupils:
		var r: float = p.get_meta("range", 0.02)
		p.position = Vector3(_gaze.x * r, _gaze.y * r, 0)


## Mexe a boca como se estivesse falando por "secs" segundos.
func talk(secs: float) -> void:
	_talk_until = Time.get_ticks_msec() / 1000.0 + secs


# ---------------------------------------------------------------- reações (física de desenho)

func react(kind: String) -> void:
	if kind.begins_with("mao:") or kind.begins_with("emo:"):   # gesto da roda: quem mostra é o gestos_mesa.gd
		return
	match kind:
		"win", "palmas", "rir", "tell_good": humor("feliz", 2.6)
		"lose": humor(["triste", "bravo"].pick_random(), 2.6)
		"bust", "tell_bad", "fold", "nervoso": humor("triste", 2.2)
		"shock", "olho": humor("susto", 1.4)
		"raise", "allin": humor("bravo", 1.8)
	if kind == "ultima":   # "ÚLTIMA CARTA!": braço para cima e berro
		gesto("comemorar", 1.6)
		_hop(0.12, 1.18)
	elif (hold[0] == null or _pousada[0] or _tinha_cartas) and (hold[1] == null or _pousada[1]):   # as mãos acompanham
		match kind:
			"win": gesto("comemorar", 2.4)
			"lose": gesto(["rosto", "facepalm", "soco"].pick_random(), 1.8)
			"shock": gesto("susto", 1.1)
			"think": gesto("pensar", 1.6)
			"fold": gesto("ombros", 1.1)
			"allin": gesto("soco", 0.9)
			"check": gesto("tamborilar", 0.7)
	match kind:
		"palmas":
			gesto("palmas", 1.8)
			_nod(0.1)
		"nervoso":
			gesto("roer", 2.2)
			_fidget()
		"rir":
			gesto("facepalm" if randf() < 0.3 else "soco", 1.5)
			_laugh()
		"olho":
			_pop_eyes(0.8)
		"raise": _hop(0.12, 1.18)
		"call": _nod(0.25)
		"tell_good": _smug()      # tell: gostou das cartas (queixo pra cima, estufa o peito)
		"tell_bad": _fidget()     # tell: não gostou (balança a cabeça, inquieto)
		"check":
			_nod(0.15)
		"allin":
			_hop(0.35, 1.35, true)
			_pop_eyes(1.0)
		"fold": _deflate()
		"win": _victory()
		"lose": _lose_species()
		"shock": _shock_species()
		"think": _think()
		"bust": _bust()


## Gargalhada: cabeça para trás e barriga pulando.
func _laugh() -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(head_fx, "rotation:x", -0.35, 0.15)
	for k in 6:
		tw.tween_property(body, "scale", Vector3(1.05, 0.94, 1.05), 0.09)
		tw.tween_property(body, "scale", Vector3(0.97, 1.04, 0.97), 0.09)
	tw.tween_property(head_fx, "rotation:x", 0.0, 0.25)
	tw.parallel().tween_property(body, "scale", Vector3.ONE, 0.2)
	talk(1.2)


func _squash_to(tw: Tween, sy: float, t: float) -> void:
	var sx := 1.0 / sqrt(maxf(sy, 0.05))
	tw.tween_property(body, "scale", Vector3(sx, sy, sx), t)


func _hop(height: float, stretch: float, spin := false) -> void:
	_busy = true
	var tw := create_tween().set_trans(Tween.TRANS_QUAD)
	_squash_to(tw, 0.75, 0.08)   # agacha antes de pular
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(body, "position:y", body_y + height, 0.16)
	tw.parallel().tween_property(body, "scale", Vector3(1.0 / sqrt(stretch), stretch, 1.0 / sqrt(stretch)), 0.16)
	if spin:
		tw.parallel().tween_property(head_fx, "rotation:y", TAU, 0.45).from(0.0)
	tw.set_ease(Tween.EASE_IN)
	tw.tween_property(body, "position:y", body_y, 0.14)
	_squash_to(tw, 0.7, 0.06)    # amassa ao cair
	tw.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(body, "scale", Vector3.ONE, 0.45)
	tw.tween_callback(func():
		_busy = false
		head_fx.rotation.y = 0.0)


func _smug() -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(head_fx, "rotation:x", -0.2, 0.18)
	tw.parallel().tween_property(body, "scale", Vector3(1.05, 1.05, 1.05), 0.18)
	tw.tween_interval(0.6)
	tw.tween_property(head_fx, "rotation:x", 0.0, 0.3)
	tw.parallel().tween_property(body, "scale", Vector3.ONE, 0.3)


func _fidget() -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	for k in 3:
		tw.tween_property(head_fx, "rotation:y", 0.14, 0.09)
		tw.tween_property(head_fx, "rotation:y", -0.14, 0.09)
	tw.tween_property(head_fx, "rotation:y", 0.0, 0.1)


func _nod(amount: float) -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(head_fx, "rotation:x", amount, 0.12)
	tw.tween_property(head_fx, "rotation:x", 0.0, 0.2)


var _boca_no: Node3D = null     # meio da boca, no espaço da cabeça
var _olhao: Node3D = null       # esbugalhado de desenho antigo em cena (olhoes.gd)


## Esbugalhado grande: funil, cone, fila, amor ou soltos.
func esbugalha(jeito: String) -> void:
	if eyes.size() < 2 or mole != null:
		return
	if jeito == "queixo" and (_boca_no == null or species() in ["apple"]):   # sem boca de abrir não tem queixo para cair
		jeito = "cone"
	if _olhao != null and is_instance_valid(_olhao):
		_olhao.acaba()
	_olhao = Olhoes.new()
	(eyes[0] as Node3D).get_parent().add_child(_olhao)
	_olhao.monta(self, jeito)
	_popping = true
	if jeito != "amor":
		_susto_boca = Olhoes.DURA - 0.25   # queixo cai


func _pop_eyes(t: float) -> void:
	if eyes.is_empty() or _olhao != null:
		return
	if t >= 1.0 and randf() < 0.4:   # susto grande: às vezes vem um dos exagerados
		esbugalha(["funil", "cone", "fila", "soltos"].pick_random())
		return
	_popping = true
	for e in eyes:
		var base: Vector3 = e.get_meta("base")
		var tw := create_tween().set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(e, "scale", Vector3(2.0, 2.0, 2.0), 0.35)
		tw.parallel().tween_property(e, "position", base + Vector3(0, 0.03, -0.12), 0.35)
		tw.tween_interval(t * 0.5)
		tw.set_trans(Tween.TRANS_BACK)
		tw.tween_property(e, "scale", Vector3.ONE, 0.25)
		tw.parallel().tween_property(e, "position", base, 0.25)
	_susto_boca = t * 0.6 + 0.15   # queixo cai
	Net.after(self, t + 0.4, func(): _popping = _olhao != null)


func _deflate() -> void:
	_busy = true
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	_squash_to(tw, 0.72, 0.35)
	tw.parallel().tween_property(head_fx, "rotation:x", 0.45, 0.35)
	tw.tween_interval(0.7)
	tw.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(body, "scale", Vector3.ONE, 0.6)
	tw.parallel().tween_property(head_fx, "rotation:x", 0.0, 0.6)
	tw.tween_callback(func(): _busy = false)
	_drop(Color(0.5, 0.8, 1.0), Vector3(0.13, 0.4, -0.08))   # gota de suor


## Vitória: pula em cima da mesa, dá um mortal para trás de verdade, dança um pouco e volta para a cadeira.
## O boneco sentado tem as pernas dobradas na cadeira; por isso quem sobe é um dublê igualzinho, em pé.
func _victory() -> void:
	if sem_mortal or standing or not body.visible or get_parent() == null:
		_win()
		return
	_busy = true
	var d: Node3D = (get_script() as GDScript).new()
	d.standing = true
	d.setup(look, layer)
	get_parent().add_child(d)
	var casa := position + basis * Vector3(0, 0.2, 0)
	var topo := position + basis * Vector3(0, MESA_Y, -0.62)
	d.position = casa
	d.rotation = rotation
	d.mic_level = 0.0
	body.visible = false
	var pula := func(de: Vector3, ate: Vector3, alto: float) -> Callable:
		return func(f: float) -> void:
			d.position = de.lerp(ate, f) + Vector3(0, sin(f * PI) * alto, 0)
	var tw := d.create_tween()
	_estica(tw, d, 0.72, 0.1)
	tw.tween_method(pula.call(casa, topo, 0.45), 0.0, 1.0, 0.42)
	tw.parallel().tween_property(d, "scale", scale * Vector3(0.88, 1.15, 0.88), 0.2)
	_estica(tw, d, 0.74, 0.07)
	_estica(tw, d, 1.0, 0.14)
	tw.tween_callback(func():
		d.play_emote("mortal")
		d._pop_eyes(1.2))
	tw.tween_interval(Mov.duracao("mortal") * 0.82)
	tw.tween_callback(d._confetti)
	_estica(tw, d, 0.78, 0.07)
	_estica(tw, d, 1.0, 0.2)
	tw.tween_callback(func(): d.play_emote(["comemorar", "flexao", "twist", "requebra", "agachadinho", "cossaco"].pick_random()))
	tw.tween_interval(1.7)
	tw.tween_callback(d.stop_emote)
	_estica(tw, d, 0.78, 0.1)
	tw.tween_method(pula.call(topo, casa, 0.3), 0.0, 1.0, 0.36)
	tw.tween_callback(func():
		body.visible = true
		_busy = false
		d.queue_free())
	# saiu da mesa no meio da festa: o boneco sentado reaparece mesmo assim
	d.tree_exiting.connect(func():
		if is_instance_valid(self) and body != null:
			body.visible = true
			_busy = false)


## Emote na mesa de jogo: sobe na própria cadeira (dublê em pé), faz o emote e senta de novo. As cartas esperam na mesa.
var duble: Node3D
var chao_mole := INF    # chão de quem está em cima da cadeira (emote ragdoll)
var _largou := 0.0      # 0 = cartas na mão, 1 = cartas deitadas na mesa


func emote_na_mesa(nome: String) -> void:
	if standing:
		play_emote(nome)
		return
	if _busy or duble != null or not body.visible or get_parent() == null or mole != null:
		return
	_busy = true
	gesture = ""
	var d: Node3D = (get_script() as GDScript).new()
	d.standing = true
	d.setup(look, layer)
	get_parent().add_child(d)
	duble = d
	d.scale = scale
	d.rotation = rotation
	var casa := position + basis * Vector3(0, 0.2, 0)
	var topo := position + basis * Vector3(0, ASSENTO_Y, 0.02)
	d.position = casa
	d.chao_mole = global_position.y
	body.visible = false
	var tw := d.create_tween()
	_estica(tw, d, 0.76, 0.09)
	tw.tween_method(func(f: float): d.position = casa.lerp(topo, f) + Vector3(0, sin(f * PI) * 0.22, 0), 0.0, 1.0, 0.26)
	tw.parallel().tween_property(d, "scale", scale, 0.2)
	tw.tween_callback(d.play_emote.bind(nome))
	tw.tween_interval(3.2 if nome == "ragdoll" else 4.2 if nome in DANCES or Mov.repete(nome) else (maxf(Mov.duracao(nome), 1.6) if Mov.tem(nome) else 2.3))
	tw.tween_callback(d.stop_emote)
	_estica(tw, d, 0.8, 0.12)
	tw.tween_method(func(f: float): d.position = topo.lerp(casa, f) + Vector3(0, sin(f * PI) * 0.1, 0), 0.0, 1.0, 0.2)
	tw.tween_callback(d.queue_free)
	d.tree_exiting.connect(func():
		if is_instance_valid(self) and body != null:
			duble = null
			body.visible = true
			_busy = false)


const TOMBO := 2.75       # segundos do tombo inteiro, até sentar de novo


## Levou o tiro sentado: o corpo mole voa da cadeira para trás, bate no chão, fica largado, levanta e volta para o lugar.
## dir = para onde o tiro empurra; limite = o que segura o corpo na cena (mesa, paredes: ver mole.gd). Devolve o dublê que caiu.
func tomba(dir: Vector3, limite := Callable(), forca := 2.3, fica := false) -> Node3D:
	if standing or duble != null or not body.visible or get_parent() == null or mole != null:
		return null
	_busy = true
	gesture = ""
	hold = [null, null]
	var d: Node3D = (get_script() as GDScript).new()
	d.standing = true
	d.setup(look, layer)
	get_parent().add_child(d)
	duble = d
	d.scale = scale
	d.rotation = rotation
	var casa := position + basis * Vector3(0, 0.2, 0)
	d.position = casa
	for i in d.leg_pivots.size():   # sai da cadeira ainda na posição de sentado
		(d.leg_pivots[i] as Node3D).rotation.x = 1.35
		(d.knee_pivots[i] as Node3D).rotation.x = -1.35
	if nos_olhos:
		d.olhos(true)
	body.visible = false
	var piso := global_position.y
	dir = Vector3(dir.x, 0, dir.z).normalized()
	d.set_meta("tombo", true)
	d.amolece(dir * forca + Vector3(0, 0.9 + forca * 0.28, 0), piso, limite)
	d.tree_exiting.connect(func():
		if is_instance_valid(self) and body != null:
			duble = null
			body.visible = true
			_busy = false)
	if fica:   # morreu: quem chamou solta o dublê quando for a hora
		return d
	var tw := d.create_tween()
	tw.tween_interval(1.35)
	tw.tween_callback(func():
		var em: Vector3 = d.onde_caiu()
		d.global_position = Vector3(em.x, piso, em.z)
		d.levanta())
	tw.tween_interval(LEVANTA + 0.02)
	tw.tween_callback(func(): d.set_meta("de", d.position))
	tw.tween_method(func(f: float): d.position = (d.get_meta("de", casa) as Vector3).lerp(casa, f) + Vector3(0, sin(f * PI) * 0.34, 0), 0.0, 1.0, 0.36)
	tw.tween_callback(d.queue_free)
	return d


## Pé do leque: enquanto a pessoa dança, as cartas ficam deitadas (viradas para baixo) na mesa, na frente dela.
func pe_das_cartas(base: Transform3D, tampo: float) -> Transform3D:
	if _largou <= 0.0:
		return base
	var g := global_basis.orthonormalized()
	var em := global_position + g * Vector3(-0.05, 0, -0.5)
	em.y = tampo + 0.03
	return base.interpolate_with(Transform3D(g * Basis(Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN), em), smoothstep(0.0, 1.0, _largou))


const ASSENTO_Y := 0.4
const MESA_Y := 0.66   # altura do tampo em relação ao boneco sentado


## Amassa ou estica o dublê inteiro, a partir dos pés.
func _estica(tw: Tween, d: Node3D, y: float, secs: float) -> void:
	tw.tween_property(d, "scale", scale * Vector3(1.0 / sqrt(y), y, 1.0 / sqrt(y)), secs)


func _confetti() -> void:
	for i in 18:
		var c := Color.from_hsv(randf(), 0.8, 1.0)
		var bx := BoxMesh.new()
		bx.size = Vector3(0.03, 0.03, 0.005)
		var p := _fx_mesh(bx, c, Vector3(0, 0.45, 0))
		var dir := Vector3(randf_range(-1, 1), randf_range(0.8, 1.6), randf_range(-1, 1)).normalized() * randf_range(0.4, 0.7)
		var ct := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		ct.tween_property(p, "position", p.position + dir, 0.5)
		ct.parallel().tween_property(p, "rotation", Vector3(randf() * 9, randf() * 9, randf() * 9), 1.1)
		ct.set_ease(Tween.EASE_IN)
		ct.tween_property(p, "position:y", p.position.y + dir.y - 0.6, 0.6)
		ct.tween_callback(p.queue_free)


func _win() -> void:
	_busy = true
	var tw := create_tween().set_trans(Tween.TRANS_QUAD)
	for k in 2:
		_squash_to(tw, 0.75, 0.07)
		tw.set_ease(Tween.EASE_OUT)
		tw.tween_property(body, "position:y", body_y + 0.3, 0.18)
		tw.parallel().tween_property(body, "scale", Vector3(0.85, 1.3, 0.85), 0.18)
		if k == 1:
			tw.parallel().tween_property(body, "rotation:y", TAU, 0.36).from(0.0)
		tw.set_ease(Tween.EASE_IN)
		tw.tween_property(body, "position:y", body_y, 0.16)
	_squash_to(tw, 0.7, 0.06)
	tw.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(body, "scale", Vector3.ONE, 0.5)
	tw.tween_callback(func():
		_busy = false
		body.rotation.y = 0.0)
	# confete
	for i in 14:
		var c := Color.from_hsv(randf(), 0.8, 1.0)
		var bx := BoxMesh.new()
		bx.size = Vector3(0.03, 0.03, 0.005)
		var p := _fx_mesh(bx, c, Vector3(0, 0.45, 0))
		var dir := Vector3(randf_range(-1, 1), randf_range(0.8, 1.6), randf_range(-1, 0.3)).normalized() * randf_range(0.35, 0.6)
		var ct := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		ct.tween_property(p, "position", p.position + dir, 0.5)
		ct.parallel().tween_property(p, "rotation", Vector3(randf() * 9, randf() * 9, randf() * 9), 1.1)
		ct.set_ease(Tween.EASE_IN)
		ct.tween_property(p, "position:y", p.position.y + dir.y - 0.5, 0.6)
		ct.tween_callback(p.queue_free)


func _lose() -> void:
	_busy = true
	var tw := create_tween()
	_squash_to(tw, 0.85, 0.1)
	for k in 8:   # treme de raiva
		tw.tween_property(head_fx, "position:x", 0.02 if k % 2 == 0 else -0.02, 0.04)
	tw.tween_property(head_fx, "position:x", 0.0, 0.04)
	tw.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(body, "scale", Vector3.ONE, 0.4)
	tw.tween_callback(func(): _busy = false)
	# fumaça saindo pelas orelhas
	for i in 6:
		for s in [-1.0, 1.0]:
			var p := _fx_mesh(_sphere_mesh(0.03), Color(0.95, 0.95, 0.95), Vector3(0.2 * s, 0.25, 0))
			p.scale = Vector3.ZERO
			var st := create_tween()
			st.tween_interval(i * 0.12)
			st.tween_property(p, "scale", Vector3.ONE * 1.6, 0.4)
			st.parallel().tween_property(p, "position", Vector3(0.32 * s, 0.5, 0), 0.4)
			st.tween_property(p, "scale", Vector3.ZERO, 0.2)
			st.tween_callback(p.queue_free)


func _wobble() -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	for k in 4:
		tw.tween_property(body, "scale", Vector3(1.15, 0.88, 1.15), 0.1)
		tw.tween_property(body, "scale", Vector3(0.9, 1.1, 0.9), 0.1)
	tw.tween_property(body, "scale", Vector3.ONE, 0.15)


func _tears() -> void:
	for i in 8:
		for s in [-1.0, 1.0]:
			var d := _fx_mesh(_sphere_mesh(0.018), Color(0.4, 0.7, 1.0), Vector3(0.08 * s, 0.6, -0.18))
			d.scale = Vector3.ZERO
			var st := create_tween()
			st.tween_interval(i * 0.15)
			st.tween_property(d, "scale", Vector3.ONE, 0.05)
			st.tween_property(d, "position", Vector3(0.16 * s, 0.2, -0.2), 0.4).set_ease(Tween.EASE_IN)
			st.tween_callback(d.queue_free)


## Perder a mão: cada bicho do seu jeito.
func _lose_species() -> void:
	var tw := create_tween().set_trans(Tween.TRANS_BACK)
	match species():
		"tortoise":   # se esconde no casco
			_busy = true
			tw.tween_property(head_fx, "scale", Vector3(0.35, 0.35, 0.35), 0.25)
			tw.parallel().tween_property(head_fx, "position:y", -0.2, 0.25).as_relative()
			tw.tween_interval(1.2)
			tw.tween_property(head_fx, "scale", Vector3.ONE, 0.35)
			tw.parallel().tween_property(head_fx, "position:y", 0.2, 0.35).as_relative()
			tw.tween_callback(func(): _busy = false)
		"owl":   # cabeça girando, tonta
			tw.set_trans(Tween.TRANS_SINE)
			tw.tween_property(head_fx, "rotation:y", TAU * 2.0, 1.2).from(0.0)
			tw.tween_callback(func(): head_fx.rotation.y = 0.0)
		"frog":   # derrete numa poça
			_busy = true
			tw.tween_property(body, "scale", Vector3(1.6, 0.35, 1.6), 0.4)
			tw.tween_interval(1.0)
			tw.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(body, "scale", Vector3.ONE, 0.7)
			tw.tween_callback(func(): _busy = false)
		"bulldog", "hippo", "lion":   # murcha e chora
			tw.set_trans(Tween.TRANS_SINE)
			tw.tween_property(head_fx, "rotation:x", 0.45, 0.3)
			tw.tween_interval(1.3)
			tw.tween_property(head_fx, "rotation:x", 0.0, 0.4)
			_tears()
		"critter":   # chapéu voa e ele balança a cabeça
			tw.set_trans(Tween.TRANS_SINE)
			for k in 6:
				tw.tween_property(head_fx, "rotation:y", 0.4 if k % 2 == 0 else -0.4, 0.09)
			tw.tween_property(head_fx, "rotation:y", 0.0, 0.1)
			_hop(0.06, 1.1)
		_:
			tw.kill()
			_lose()


## Susto: cada bicho do seu jeito.
func _shock_species() -> void:
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	match species():
		"owl":   # cabeça vira 180°
			tw.tween_property(head_fx, "rotation:y", PI, 0.2)
			tw.tween_interval(0.6)
			tw.tween_property(head_fx, "rotation:y", 0.0, 0.3)
		"tortoise":   # pescoço estica
			tw.tween_property(head_fx, "position:y", 0.18, 0.2).as_relative()
			tw.tween_interval(0.7)
			tw.tween_property(head_fx, "position:y", -0.18, 0.3).as_relative()
			_pop_eyes(0.8)
		"frog":   # olhos gigantes
			tw.kill()
			_pop_eyes(1.8)
			for e in eyes:
				var et := create_tween().set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
				et.tween_property(e, "scale", Vector3(3.0, 3.0, 3.0), 0.4)
		"hippo":   # cai para trás
			tw.tween_property(body, "rotation:x", -0.9, 0.25)
			tw.tween_interval(0.8)
			tw.set_trans(Tween.TRANS_ELASTIC)
			tw.tween_property(body, "rotation:x", 0.0, 0.6)
		"cat":   # pulo de gato assustado
			tw.kill()
			_hop(0.45, 1.5)
			_pop_eyes(1.0)
		"bulldog":   # bochechas tremendo
			tw.set_trans(Tween.TRANS_SINE)
			for k in 10:
				tw.tween_property(head_fx, "rotation:z", 0.15 if k % 2 == 0 else -0.15, 0.04)
			tw.tween_property(head_fx, "rotation:z", 0.0, 0.05)
		"lion":   # juba arrepia
			tw.tween_property(head_fx, "scale", Vector3(1.3, 1.3, 1.3), 0.15)
			tw.tween_interval(0.6)
			tw.tween_property(head_fx, "scale", Vector3.ONE, 0.3)
			_pop_eyes(0.8)
		"critter":   # gira no lugar
			tw.kill()
			_hop(0.2, 1.3, true)
		_:
			tw.kill()
			_pop_eyes(1.2)
			_hop(0.08, 1.25)


func _think() -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(head_fx, "rotation:z", 0.25, 0.3)
	tw.tween_interval(0.5)
	tw.tween_property(head_fx, "rotation:z", 0.0, 0.3)


## Eliminado: estrelinhas girando na cabeça, depois some numa nuvem ("puf!").
func _bust() -> void:
	_busy = true
	var orbit := Node3D.new()
	orbit.position = Vector3(0, 0.45, 0)
	head_fx.add_child(orbit)
	for k in 5:
		var star := BoxMesh.new()
		star.size = Vector3(0.05, 0.05, 0.05)
		var a := TAU * k / 5.0
		var mi := MeshInstance3D.new()
		mi.mesh = star
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1, 0.9, 0.2)
		mi.material_override = m
		mi.position = Vector3(cos(a) * 0.2, 0, sin(a) * 0.2)
		mi.rotation_degrees = Vector3(45, 0, 45)
		mi.layers = layer
		orbit.add_child(mi)
	var tw := create_tween()
	tw.tween_property(orbit, "rotation:y", TAU * 4, 2.2)
	tw.parallel().tween_property(head_fx, "rotation:z", 0.3, 0.3)
	tw.tween_callback(orbit.queue_free)
	tw.tween_callback(func():
		for i in 10:   # nuvem de fumaça
			var p := _fx_mesh(_sphere_mesh(0.09), Color(0.85, 0.85, 0.85), Vector3(randf_range(-0.2, 0.2), randf_range(-0.4, 0.1), randf_range(-0.1, 0.1)))
			p.scale = Vector3.ZERO
			var pt := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			pt.tween_property(p, "scale", Vector3.ONE * randf_range(1.2, 2.0), 0.25)
			pt.tween_property(p, "scale", Vector3.ZERO, 0.4)
			pt.tween_callback(p.queue_free))
	tw.tween_property(body, "scale", Vector3(1.4, 0.02, 1.4), 0.2)
	tw.tween_callback(func(): body.visible = false)


## Volta ao normal (depois de ser eliminado e receber fichas de novo).
func revive() -> void:
	body.visible = true
	body.scale = Vector3.ONE
	head_fx.rotation = Vector3.ZERO
	_busy = false


func _drop(c: Color, pos: Vector3) -> void:
	var p := _fx_mesh(_sphere_mesh(0.025), c, pos)
	p.scale = Vector3(1, 1.4, 1)
	var tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(p, "position:y", pos.y - 0.3, 0.7)
	tw.tween_callback(p.queue_free)


func _sphere_mesh(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2
	s.radial_segments = 10
	s.rings = 5
	return s


## Efeito solto (fumaça, confete...) preso à cabeça.
func _fx_mesh(mesh: Mesh, c: Color, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	mi.material_override = m
	mi.position = pos
	mi.layers = layer
	head_fx.add_child(mi)
	return mi


# ---------------------------------------------------------------- pólvora (levou tiro da pistola)

var _scorched := {}   # material → cor original

## Fica todo preto de pólvora, só o branco dos olhos aparece; solta fumacinha. Volta ao normal depois de secs.
## (cada boneco tem os próprios materiais: só escurece a cor deles e depois devolve)
const SUJA := false   # ninguém mais fica preto de pólvora (pedido dele, 28/12)

func scorch(secs := 3.6) -> void:
	if not SUJA or not _scorched.is_empty():
		return
	var keep := {}
	for p in pupils:   # pupila e brilhinho continuam
		for m in (p as Node).find_children("*", "MeshInstance3D", true, false):
			keep[m] = true
	for e in eyes:   # branco do olho continua branco
		for c in (e as Node).get_children():
			if c is MeshInstance3D:
				keep[c] = true
				break
	for m in find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var mats: Array = [mi.material_override]
		if mi.mesh != null:
			for i in mi.get_surface_override_material_count():   # peças do Blender: uma cor por superfície
				mats.append(mi.get_surface_override_material(i))
		for x in mats:
			var mat := x as BaseMaterial3D
			if mat == null or mat == _outline or _scorched.has(mat) or (keep.has(m) and mat == mi.material_override) or mat.get_meta("olho", false):
				continue
			_scorched[mat] = mat.albedo_color
			mat.albedo_color = Color(0.05, 0.04, 0.035, mat.albedo_color.a)
			mat.rim = 0.1
	for k in 6:   # fumaça saindo da cabeça
		Net.after(self, k * 0.35, _soot_puff)
	Net.after(self, secs, func():
		for mat in _scorched:
			(mat as BaseMaterial3D).albedo_color = _scorched[mat]
			(mat as BaseMaterial3D).rim = 0.35
		_scorched.clear())

func _soot_puff() -> void:
	if head == null or not is_inside_tree():
		return
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.06
	sm.height = 0.12
	mi.mesh = sm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.25, 0.25, 0.25, 0.8)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = m
	mi.layers = layer
	get_tree().current_scene.add_child(mi)
	mi.global_position = head.global_position + Vector3(randf_range(-0.1, 0.1), 0.25, randf_range(-0.1, 0.1))
	var tw := mi.create_tween().set_parallel()
	tw.tween_property(mi, "global_position", mi.global_position + Vector3(randf_range(-0.2, 0.2), 0.7, 0), 1.2)
	tw.tween_property(mi, "scale", Vector3.ONE * 2.5, 1.2)
	tw.tween_property(m, "albedo_color:a", 0.0, 1.2)
	tw.chain().tween_callback(mi.queue_free)


## Cospe fogo (pimenta).
func fogo(secs := 1.6) -> void:
	humor("susto", secs + 0.6)
	_pop_eyes(secs)
	var p := CPUParticles3D.new()
	p.amount = 46
	p.lifetime = 0.55
	p.direction = Vector3(0, 0.05, -1)
	p.spread = 14.0
	p.gravity = Vector3(0, 1.4, 0)
	p.initial_velocity_min = 2.2
	p.initial_velocity_max = 3.4
	p.scale_amount_min = 0.5
	var c := Curve.new()
	c.add_point(Vector2(0, 0.4))
	c.add_point(Vector2(0.5, 1.0))
	c.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = c
	var g := Gradient.new()
	g.set_color(0, Color(1, 0.95, 0.5))
	g.set_color(1, Color(0.9, 0.15, 0.02))
	p.color_ramp = g
	var m := _sphere_mesh(0.075)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.vertex_color_use_as_albedo = true
	m.material = mt
	p.mesh = m
	head_fx.add_child(p)
	p.position = (mouth.position if mouth != null else Vector3(0, 0.12, -0.2)) + Vector3(0, 0, -0.03)
	Net.after(p, secs, func(): p.emitting = false)
	Net.after(p, secs + 0.7, p.queue_free)
