"""A discoteca do porão ("Toca do Grave"): cabine do DJ, caixas de som, globo, canhões de luz, treliça, sofá em U, mesa alta, balcão e queijo.
Uso: "G:/SteamLibrary/steamapps/common/Blender/blender.exe" -b --factory-startup -P tools/blender_disco.py [-- nome,nome]
Saída: poker/assets/models/disco_<nome>.glb. Base em z = 0; a frente é -Y (vira +Z no Godot).
Materiais que o jogo anima pelo nome (discoteca.gd): neon_a, neon_b, painel, tela, cone, lente, prato.
"""
import math
import os
import random
import sys
import bpy
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from blender_cabecas import ball, clear, join, lathe, mat, ring, tube
from blender_estofados import almofada, caixa, malha
from blender_mobilia import fio, grosso, suave
from blender_pavio import aceso, liso, metal
from blender_salao import exporta, novos

TAU = math.tau
PRETO, CROMO = (.045, .042, .055), (.85, .86, .9)


def pronto(nome):
    join(nome, novos(set()))
    exporta("disco_" + nome)


def disco_(m, r, prof, c, rot=(90, 0, 0), chanfro=.004, steps=40):
    lathe(m, [(0, 0), (r - chanfro, 0), (r, chanfro), (r, prof - chanfro), (r - chanfro, prof), (0, prof)], c, rot, steps=steps)


def _assenta(antes, x, y, z, k, ang=0.0):
    """Põe no lugar o que foi feito desde 'antes' em medidas reais: u = direita de quem toca, v = para longe dele. O DJ fica em +Y olhando para -Y."""
    bpy.context.view_layer.update()
    g = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.pi + math.radians(ang), 4, "Z") @ Matrix.Scale(k, 4)
    for o in novos(antes):
        o.matrix_world = g @ o.matrix_world


def _tintas():
    return {"corpo": liso("aparelho", (.035, .035, .042), .42), "preto": liso("fosco", (.08, .075, .09), .7), "brilho": liso("vidro_preto", (.008, .008, .012), .08), "cromo": metal("cromo", CROMO, .18),
            "tecla": liso("tecla", (.17, .17, .19), .5), "risco": liso("risco", (.75, .75, .8), .5), "verde": aceso("luz_verde", (.1, 1, .35), 1.7), "laranja": aceso("luz_laranja", (1, .42, .05), 1.7),
            "azul": aceso("luz_azul", (.1, .45, 1), 1.7), "rosa": aceso("luz_rosa", (1, .12, .45), 1.7), "branca": aceso("luz_branca", (.85, .92, 1), 1.2)}


def _botao(t, u, v, h, r=.0085, alt=.017, cor="preto", ang=30):
    """Botão de girar: saia larga, corpo com pega e o risco branco que mostra a posição."""
    lathe(t["preto"], [(0, 0), (r * 1.25, 0), (r * 1.2, .003), (r, .005), (r * .92, alt - .001), (r * .8, alt), (0, alt)], (u, v, h), steps=14)
    lathe(t[cor], [(r * .74, 0), (r * .7, .0012), (0, .0012)], (u, v, h + alt - .0004), steps=14)
    a = math.radians(ang)
    caixa(t["risco"], (.0016, r * .9, .0012), (u - math.sin(a) * r * .5, v + math.cos(a) * r * .5, h + alt + .0009), 0, 1, (0, 0, ang))


def _redondo(t, u, v, h, r, cor):
    """PLAY e CUE: botão de metal escovado com o aro aceso em volta."""
    lathe(t[cor], [(r * .82, 0), (r * .84, .004), (r, .004), (r * 1.03, 0)], (u, v, h), steps=28)
    lathe(t["cromo"], [(0, .0065), (r * .72, .0065), (r * .8, .005), (r * .82, 0)], (u, v, h), steps=28)


def _tocador(t, sorte):
    """CDJ de palco, 33 x 45 cm: tela grande inclinada no alto, 8 botões coloridos, roda com visor no meio, CUE e PLAY embaixo à esquerda, velocidade à direita."""
    ra = random.Random(sorte)
    U, V, H = .1645, .2265, .072
    malha(t["corpo"], [[(-U, v, z), (U, v, z)] if False else [(-U + e, v + (e if v < 0 else -e), z), (U - e, v + (e if v < 0 else -e), z)] for v, z, e in ((-V, .012, .004), (-V, H - .006, 0), (-V + .006, H, 0), (.098, H, 0), (.104, H + .002, 0), (V - .006, H + .042, 0), (V, H + .036, 0), (V, .012, .004))])
    for s in (-1, 1):   # laterais
        p = [(-V + .004, .012), (-V, H - .006), (-V + .006, H), (.098, H), (.104, H + .002), (V - .006, H + .042), (V, H + .036), (V - .004, .012)]
        malha(t["corpo"], [[(s * U, v, z) for v, z in p[:4]], [(s * U, v, z) for v, z in reversed(p[4:])]])
        for v in (-.19, .19):
            lathe(t["preto"], [(0, 0), (.017, 0), (.017, .014), (0, .014)], (s * .13, v, 0), steps=16)
    # tela: painel de vidro no plano inclinado
    ang = math.atan2(.040, .1165)
    def tela(u, q, h=0.0):   # q = metros subindo pelo plano da tela
        return (u, .104 + math.cos(ang) * q - math.sin(ang) * h, H + .002 + math.sin(ang) * q + math.cos(ang) * h)
    def chapa(m, u0, u1, q0, q1, h):
        malha(m, [[tela(u0, q0, h), tela(u1, q0, h)], [tela(u0, q1, h), tela(u1, q1, h)]])
    caixa(t["brilho"], (.232, .112, .006), tela(-.012, .062, .0015), .0015, 1, (math.degrees(ang), 0, 0))
    chapa(t["branca"], -.118, -.02, .104, .108, .005)
    chapa(t["azul"], .02, .09, .104, .108, .005)
    for i in range(54):   # onda da música, colorida, e a visão geral embaixo
        u = -.120 + i * .0040
        a = .004 + .017 * abs(math.sin(i * .55 + sorte)) * (.45 + .55 * ra.random())
        chapa(t["azul" if i % 9 > 3 else "rosa" if i % 9 > 1 else "branca"], u, u + .0026, .068 - a, .068 + a, .005)
        b = .002 + .005 * ra.random()
        chapa(t["azul"], u, u + .0030, .026, .026 + b, .005)
    chapa(t["rosa"], -.0135, -.0120, .044, .092, .0056)
    for k in range(5):
        chapa(t["tecla"], -.118 + k * .044, -.080 + k * .044, .010, .019, .005)
    p = tela(.134, .058, .001)
    lathe(t["preto"], [(0, 0), (.0165, 0), (.0165, .004), (.0145, .006), (.0135, .021), (.012, .022), (0, .022)], p, (math.degrees(ang), 0, 0), steps=24)
    lathe(t["cromo"], [(.0125, 0), (.0118, .0012), (0, .0012)], tela(.134, .058, .0228), (math.degrees(ang), 0, 0), steps=24)
    for q in (.022, .092):
        caixa(t["tecla"], (.022, .009, .004), tela(.134, q, .002), .001, 1, (math.degrees(ang), 0, 0))
    # 8 botões de marcação
    for k, c in enumerate(("verde", "laranja", "azul", "rosa", "verde", "azul", "laranja", "rosa")):
        caixa(t["preto"], (.0225, .0125, .003), (-.101 + k * .0262, .0835, H + .0012), .001, 1)
        caixa(t[c], (.0190, .0090, .0035), (-.101 + k * .0262, .0835, H + .0025), .001, 1)
    # roda: aro com covinhas para o dedo, prato liso e o visor aceso no meio
    c = (.006, -.052, H)
    lathe(t["preto"], [(.110, 0), (.110, .004), (.104, .006)], c, steps=64)
    lathe(t["corpo"], [(.103, .002), (.104, .012), (.101, .019), (.090, .0205), (.087, .0185)], c, steps=64)
    for k in range(30):
        a = TAU * k / 30
        lathe(t["tecla"], [(0, .0012), (.0048, .0008), (.0058, 0)], (c[0] + math.cos(a) * .0955, c[1] + math.sin(a) * .0955, H + .0198), steps=10)
    lathe(t["cromo"], [(.0872, .0183), (.0868, .0205), (.0850, .0207), (.0846, .019)], c, steps=64)
    lathe(t["brilho"], [(0, .0200), (.030, .0200), (.0848, .0196)], c, steps=64)
    lathe(t["azul"], [(.0235, .0203), (.0235, .0212), (.0285, .0212), (.0290, .0203)], c, steps=40)
    lathe(t["rosa"], [(0, .0212), (.0205, .0212), (.0215, .0203)], c, steps=40)
    caixa(t["branca"], (.0030, .0200, .0012), (c[0], c[1] + .0105, H + .0217), 0, 1)
    # coluna da esquerda
    _redondo(t, -.137, -.196, H, .0175, "verde")
    _redondo(t, -.137, -.152, H, .0175, "laranja")
    for v in (-.113, -.093):
        for u in (-.147, -.127):
            caixa(t["tecla"], (.0155, .0100, .005), (u, v, H + .002), .0015, 1)
    caixa(t["preto"], (.013, .024, .004), (-.139, -.058, H + .002), .001, 1)
    caixa(t["cromo"], (.007, .011, .010), (-.139, -.054, H + .006), .001, 1)
    for k, (u, q) in enumerate(((-.150, "laranja"), (-.129, "laranja"))):
        lathe(t[q], [(0, .004), (.0065, .004), (.0078, 0)], (u, .050, H), steps=18)
    caixa(t["tecla"], (.030, .009, .004), (-.139, .026, H + .002), .001, 1)
    caixa(t["azul"], (.012, .004, .0045), (-.139, .008, H + .002), .001, 1)
    # coluna da direita: velocidade
    caixa(t["preto"], (.030, .128, .0024), (.140, -.142, H + .0008), .001, 1)
    caixa(t["brilho"], (.0045, .116, .0030), (.140, -.142, H + .0012), 0, 1)
    for k in range(11):
        caixa(t["risco"], (.0050 if k % 5 else .0085, .0009, .0032), (.129, -.198 + k * .0112, H + .0008), 0, 1)
    pv = -.150 + .02 * (sorte - 1)
    caixa(t["tecla"], (.0235, .0120, .0120), (.140, pv, H + .008), .0025, 2)
    caixa(t["risco"], (.0235, .0014, .0010), (.140, pv, H + .0142), 0, 1)
    for k, q in enumerate(("azul", "verde", "tecla")):
        caixa(t[q], (.0150, .0060, .0040), (.146, -.058 + k * .017, H + .002), .001, 1)
    _botao(t, .144, .030, H, .0085, .016, "corpo", 40)
    caixa(t["azul"], (.0150, .0060, .0040), (.146, .056, H + .002), .001, 1)


def _mesa_som(t):
    """Mixer de palco de 4 canais, 41 x 46 cm: em cada canal ganho, 3 de tom, efeito, botão laranja do fone e a alavanca; medidores de luz; efeitos com telinha à direita."""
    H = .078
    caixa(t["corpo"], (.407, .458, H - .012), (0, 0, .012 + (H - .012) / 2), .004, 2)
    for s in (-1, 1):
        for v in (-.19, .19):
            lathe(t["preto"], [(0, 0), (.017, 0), (.017, .014), (0, .014)], (s * .165, v, 0), steps=16)
        caixa(t["preto"], (.0014, .430, .0010), (s * .128, 0, H + .0003), 0, 1)
    ra = random.Random(4)
    for i in range(4):
        u = -.096 + i * .054
        for v, r in ((.196, .0075), (.160, .0085), (.124, .0085), (.088, .0085), (.044, .0105)):
            _botao(t, u, v, H, r, .017, "tecla" if r < .01 else "azul", ra.choice((-60, -20, 0, 15, 45)))
        caixa(t["laranja"], (.0250, .0085, .0045), (u, .008, H + .002), .001, 1)
        n = (7, 9, 4, 0)[i]
        for q in range(11):
            caixa(t["tecla" if q >= n else "rosa" if q > 8 else "laranja" if q > 6 else "verde"], (.0060, .0055, .0026), (u + .0245, .072 + q * .0088, H + .0010), 0, 1)
        caixa(t["preto"], (.036, .118, .0020), (u, -.078, H + .0006), .001, 1)
        caixa(t["brilho"], (.0040, .104, .0028), (u, -.078, H + .0010), 0, 1)
        for q in range(9):
            caixa(t["risco"], (.0070 if q % 4 else .0120, .0008, .0028), (u - .0115, -.126 + q * .012, H + .0006), 0, 1)
        v = (-.042, -.036, -.098, -.124)[i]
        caixa(t["tecla"], (.0190, .0125, .0130), (u, v, H + .0085), .0025, 2)
        caixa(t["risco"], (.0190, .0014, .0010), (u, v, H + .0152), 0, 1)
    caixa(t["preto"], (.110, .034, .0020), (-.015, -.176, H + .0006), .001, 1)
    caixa(t["brilho"], (.092, .0040, .0028), (-.015, -.176, H + .0010), 0, 1)
    caixa(t["tecla"], (.0125, .0210, .0130), (-.032, -.176, H + .0085), .0025, 2)
    caixa(t["risco"], (.0014, .0210, .0010), (-.032, -.176, H + .0152), 0, 1)
    # esquerda: microfone e fone
    lathe(t["preto"], [(0, 0), (.0135, 0), (.0135, .003), (.0095, .004), (.0095, .001), (0, .001)], (-.165, .200, H), steps=22)
    for v, a in ((.160, 20), (.126, -30), (.088, 10), (-.088, 50), (-.128, -40), (-.168, 0)):
        _botao(t, -.165, v, H, .0080, .016, "corpo", a)
    for k in range(4):
        caixa(t["azul" if k % 3 == 0 else "tecla"], (.0260, .0095, .0045), (-.165, .050 - k * .024, H + .002), .001, 1)
    lathe(t["preto"], [(0, 0), (.0052, 0), (.0046, .118), (.0030, .122), (0, .122)], (-.186, .214, H - .004), (-9, 0, 0), steps=12)   # antena
    # direita: volume geral com medidor, telinha e efeitos
    for lado in (0, 1):
        for q in range(15):
            caixa(t["rosa" if q > 13 else "laranja" if q > 10 else "verde" if q < 10 else "tecla"], (.0058, .0052, .0026), (.1125 + lado * .0085, .074 + q * .0088, H + .0010), 0, 1)
    caixa(t["brilho"], (.056, .070, .0040), (.166, .170, H + .0016), .001, 1)
    caixa(t["azul"], (.044, .0100, .0008), (.166, .192, H + .0040), 0, 1)
    for k in range(9):
        a = .004 + .022 * abs(math.sin(k * .9))
        caixa(t["rosa" if k % 3 else "branca"], (.0032, a, .0008), (.149 + k * .0043, .150 + a / 2, H + .0040), 0, 1)
    caixa(t["tecla"], (.050, .0140, .0030), (.166, .116, H + .0012), .001, 1)
    for k in range(6):
        caixa(t["azul"], (.0050, .0080, .0010), (.147 + k * .0076, .116, H + .0030), 0, 1)
    for v, a in ((.078, -20), (.028, 35), (-.026, 0)):
        _botao(t, .166, v, H, .0105, .018, "corpo", a)
    for k in range(4):
        caixa(t["tecla"], (.0200, .0100, .0045), (.154 + (k % 2) * .024, -.070 - (k // 2) * .018, H + .002), .001, 1)
    _botao(t, .166, -.128, H, .0085, .017, "corpo", 20)
    _redondo(t, .166, -.182, H, .0185, "azul")


def _computador(t):
    """Notebook de 14 polegadas aberto: base fina de alumínio com teclas e touchpad, tela de borda preta com o programa de tocar."""
    al = metal("aluminio", (.62, .63, .67), .35)
    caixa(al, (.320, .222, .0135), (0, 0, .007), .006, 3)
    caixa(t["preto"], (.284, .102, .0010), (0, .036, .0138), .0004, 1)
    for r in range(5):
        for c in range(13):
            caixa(t["corpo"], (.0182, .0160, .0016), (-.1290 + c * .0215, .0740 - r * .0192, .0148), .0006, 1) if not (r == 4 and 3 < c < 9) else None
    caixa(t["corpo"], (.1040, .0160, .0016), (0, -.0028, .0148), .0006, 1)
    caixa(metal("aluminio_claro", (.74, .75, .79), .28), (.120, .070, .0008), (0, -.062, .0138), .0003, 1)
    a = math.radians(18)   # tela deitada 18 graus para trás
    b = Vector((0, .111, .013))
    P = lambda u, q, h: (u, b.y + math.sin(a) * q - math.cos(a) * h, b.z + math.cos(a) * q + math.sin(a) * h)
    tube(t["preto"], [(-.13, .111, .013), (.13, .111, .013)], .0055)
    caixa(al, (.320, .0060, .214), P(0, .109, 0), .0028, 2, (-18, 0, 0))
    caixa(t["brilho"], (.312, .0014, .206), P(0, .109, .0034), .0006, 1, (-18, 0, 0))
    def q_(m, u0, u1, q0, q1, h=.0046):
        malha(m, [[P(u0, q0, h), P(u1, q0, h)], [P(u0, q1, h), P(u1, q1, h)]])
    fundo = aceso("programa", (.030, .045, .085), 1.0)
    q_(fundo, -.147, .147, .016, .204, .0042)
    ra = random.Random(9)
    for k, cor in ((0, "azul"), (1, "rosa")):   # as duas músicas correndo
        z = .172 - k * .034
        for i in range(70):
            h = (.003 + .011 * abs(math.sin(i * .4 + k)) * (.4 + .6 * ra.random()))
            q_(t[cor], -.144 + i * .0041, -.144 + i * .0041 + .0027, z - h, z + h)
    q_(t["branca"], -.0008, .0008, .120, .192, .0050)
    for s, cor in ((-1, "azul"), (1, "rosa")):   # dois discos na tela
        malha(t[cor], [[P(s * .108 + math.cos(TAU * k / 24) * r, .092 + math.sin(TAU * k / 24) * r, .0046) for k in range(25)] for r in (.0125, .0155)])
        for k in range(4):
            q_(t[("verde", "laranja", "azul", "rosa")[k]], s * .058 - .026 + k * .0135, s * .058 - .026 + k * .0135 + .0105, .078, .086)
        q_(t["branca"], s * .058 - .026, s * .058 + .012, .096, .101)
    for r in range(6):   # lista de músicas
        q_(t["laranja"] if r == 1 else aceso("lista", (.10, .14, .22), 1.0), -.144, .144, .060 - r * .0072, .0655 - r * .0072)


def equipamento():
    """Tudo em escala de palco (1,18 do real, por causa das mãos dos bonecos), virado para o DJ: tocador, mixer, tocador; notebook no suporte e fone."""
    t = _tintas()
    K, Z = 1.18, .98
    for s in (-1, 1):
        antes = set(bpy.context.scene.objects)
        _tocador(t, 1 if s < 0 else 2)
        _assenta(antes, s * .455, .105, Z, K)
    antes = set(bpy.context.scene.objects)
    _mesa_som(t)
    _assenta(antes, 0, .105, Z, K)
    # suporte de metal e notebook, do lado, virado para o DJ
    antes = set(bpy.context.scene.objects)
    _computador(t)
    _assenta(antes, .925, .215, Z + .135, 1.12, 24)
    antes = set(bpy.context.scene.objects)
    for s in (-1, 1):
        tube(t["cromo"], [(s * .12, -.085, .004), (s * .12, .080, .004), (s * .12, .070, .060), (s * .12, .050, .116), (s * .12, -.085, .116), (s * .12, -.092, .126)], .0052)
    for y in (.080, -.040):
        tube(t["cromo"], [(-.12, y, .004 if y > 0 else .116), (.12, y, .004 if y > 0 else .116)], .0045)
    _assenta(antes, .925, .215, Z, 1.12, 24)
    # fone de DJ deitado na outra ponta
    antes = set(bpy.context.scene.objects)
    tube(t["corpo"], [(math.cos(a) * .078, math.sin(a) * .090 + .01, .022 + .010 * math.sin(a)) for a in [math.pi * i / 20 for i in range(21)]], .0085)
    for s in (-1, 1):
        lathe(t["preto"], [(0, 0), (.034, 0), (.040, .008), (.038, .020), (0, .021)], (s * .078, -.004, .040), (0, -78 * s, 0), steps=30)
        lathe(t["corpo"], [(.036, 0), (.037, .014), (.030, .020), (0, .021)], (s * .078, -.004, .040), (0, 102 * s, 0), steps=30)
        ring(t["rosa"], (s * .0985, -.004, .044), .022, .0022, (0, 102 * s, 0))
    _assenta(antes, -.93, .215, Z, 1.15, -28)
    # cabos atrás dos aparelhos
    for x in (-.455, -.10, .10, .455):
        tube(t["preto"], [(x, -.155, 1.03), (x * .95, -.185, 1.02), (x * .8, -.19, .985), (x * .6, -.185, .984)], .0055)


def cabine():
    """2,6 m de largura: frente facetada com vãos de painel de LED, tampo, dois CDJs, mixer, notebook e fone (equipamento). Tampo a 0,98."""
    clear()
    pr, esc = liso("laca", PRETO, .22), liso("fosco", (.08, .075, .09), .7)
    cr, na, nb, pa = metal("cromo", CROMO, .18), aceso("neon_a", (1, .1, .6), 2.2), aceso("neon_b", (.1, .75, 1), 2.2), aceso("painel", (.5, .1, .9), 1.0)
    W = 1.3
    frente = [(-W, .28), (-W * .62, -.2), (-W * .22, -.36), (W * .22, -.36), (W * .62, -.2), (W, .28)]
    tr = lambda e, z: [(x * (1 + e / W), y - e, z) for x, y in frente] + [(W * (1 + e / W), .42, z), (-W * (1 + e / W), .42, z)]
    malha(pr, [tr(0, .1), tr(0, .9)], True, True)
    malha(esc, [tr(-.05, 0), tr(-.05, .1)], True, True)   # rodapé recuado
    malha(pr, [tr(.05, .9), tr(.065, .912), tr(.065, .965), tr(.05, .98)], True, True)
    for q in (.905, .12):
        tube(na if q > .5 else nb, [(x, y - .006, q) for x, y in frente], .011)
    for (x0, y0), (x1, y1) in zip(frente, frente[1:]):   # um painel de LED por face, com moldura
        d = (x1 - x0, y1 - y0)
        c = math.hypot(*d)
        u, n = (d[0] / c, d[1] / c), (d[1] / c, -d[0] / c)
        g = math.degrees(math.atan2(d[1], d[0]))
        mx, my = (x0 + x1) / 2, (y0 + y1) / 2
        caixa(cr, (c - .05, .02, .7), (mx + n[0] * .004, my + n[1] * .004, .51), .006, 2, (0, 0, g))
        a, b = .05, c - .05
        P = lambda t, z: (x0 + u[0] * t + n[0] * .0165, y0 + u[1] * t + n[1] * .0165, z)
        malha(pa, [[P(a + (b - a) * i / 8, z) for i in range(9)] for z in (.19, .51, .83)])
    equipamento()
    pronto("cabine")


def caixa_som():
    """Pilha de som: dois graves embaixo e a cabeça com corneta em cima (0,84 x 0,66 x 2,05)."""
    clear()
    pr, tela = liso("caixa_preta", (.055, .052, .06), .6), liso("tela_metal", (.13, .13, .14), .5)
    cr, bo, na = metal("cromo", CROMO, .2), liso("borracha", (.03, .03, .035), .5), aceso("neon_a", (1, .1, .6), 2.0)
    co = liso("cone", (.1, .1, .115), .45)
    def alto(x, z, r, y):
        lathe(cr, [(r * 1.0, 0), (r * 1.1, .004), (r * 1.1, .014), (r * 1.02, .018)], (x, y, z), (90, 0, 0), steps=48)
        for k in range(8):
            a = TAU * k / 8 + .2
            ball(cr, (x + math.cos(a) * r * 1.05, y - .018, z + math.sin(a) * r * 1.05), (.006, .004, .006), seg=8)
        lathe(bo, [(r * 1.0, .006), (r * .94, .02), (r * .86, .02), (r * .82, .008)], (x, y, z), (90, 0, 0), steps=48)
        lathe(co, [(r * .83, .008), (r * .5, -.035), (r * .3, -.05), (r * .3, -.045), (r * .22, -.02), (0, -.012)], (x, y, z), (90, 0, 0), steps=48)
    for z0, h in ((.02, .72), (.75, .72)):
        caixa(pr, (.84, .62, h - .02), (0, .02, z0 + h / 2), .022, 3)
        ring(na, (0, -.3, z0 + h / 2), .305, .008, (90, 0, 0))
        alto(0, z0 + h / 2, .265, -.292)
        for s in (-1, 1):
            for w in (-1, 1):
                caixa(cr, (.07, .07, .07), (s * .392, -.262, z0 + h / 2 + w * (h / 2 - .048)), .02, 3)
            caixa(bo, (.02, .16, .06), (s * .42, .02, z0 + h * .7), .008, 2)
    caixa(pr, (.8, .5, .56), (0, .06, 1.76), .02, 3)
    for s in (-1, 1):
        alto(s * .25, 1.64, .115, -.192)
    L = []   # corneta
    for t in range(9):
        k = t / 8
        w, h, y = .04 + .3 * k ** 1.6, .02 + .085 * k ** 1.6, -.02 - .175 * k
        L.append([(math.copysign(abs(math.cos(a)) ** .35, math.cos(a)) * w, y, 1.9 + math.copysign(abs(math.sin(a)) ** .35, math.sin(a)) * h) for a in [TAU * i / 40 for i in range(40)]])
    malha(bo, L, True)
    tube(na, [(x, -.197, z) for x, _, z in L[-1]] + [(L[-1][0][0], -.197, L[-1][0][2])], .006)
    for i in range(2):
        caixa(cr, (.16, .004, .03), (0, -.192, 1.53), .002, 1)
    pronto("caixa_som")


def globo():
    """Globo espelhado de 0,8 m: cada espelhinho é uma face de verdade, virada um tiquinho para um lado. Centro na origem."""
    clear()
    random.seed(4)
    R, es = .4, metal("espelho", (.95, .95, 1), .06)
    ball(liso("miolo_globo", (.08, .08, .1), .5), (0, 0, 0), R * .985, seg=32)
    n = 26
    q = []
    for i in range(n):
        f0, f1 = math.pi * (i + .06) / n - math.pi / 2, math.pi * (i + .94) / n - math.pi / 2
        m = max(4, round(TAU * R * math.cos((f0 + f1) / 2) / (math.pi * R / n)))
        for k in range(m):
            a0, a1 = TAU * (k + .06) / m, TAU * (k + .94) / m
            e = [random.uniform(-.0035, .0035) for _ in range(2)]
            q.append([(math.cos(a) * math.cos(f) * (R + e[0] * s + e[1] * t), math.sin(a) * math.cos(f) * (R + e[0] * s + e[1] * t), math.sin(f) * (R + e[0] * s + e[1] * t)) for a, f, s, t in ((a0, f0, -1, -1), (a1, f0, 1, -1), (a1, f1, 1, 1), (a0, f1, -1, 1))])
    me = bpy.data.meshes.new("e")
    me.from_pydata([v for f in q for v in f], [], [tuple(range(i * 4, i * 4 + 4)) for i in range(len(q))])
    o = bpy.data.objects.new("e", me)
    bpy.context.collection.objects.link(o)
    me.materials.append(es)
    cr = metal("cromo", CROMO, .2)
    lathe(cr, [(0, .39), (.06, .392), (.062, .41), (.02, .43), (.012, .47), (0, .47)], steps=24)
    pronto("globo")


def canhao():
    """Cabeça móvel: a base e o garfo num modelo (canhao_base) e a cabeça noutro, com a lente em -Y e o eixo na origem."""
    clear()
    pr, cr = liso("canhao", (.07, .07, .085), .4), metal("cromo", CROMO, .2)
    caixa(pr, (.26, .26, .09), (0, 0, .3), .016, 3)
    caixa(aceso("tela", (.2, .5, 1), 1.0), (.09, .004, .03), (0, -.131, .3), .001, 1)
    lathe(cr, [(.1, .25), (.105, .238), (.095, .232), (0, .232)], steps=32)
    caixa(pr, (.27, .11, .04), (0, 0, .21), .014, 3)
    for s in (-1, 1):
        grosso(pr, [(s * .125, 0, .21), (s * .132, 0, .1), (s * .13, 0, 0)], [.03, .034, .032], 14)
        disco_(cr, .022, .012, (s * .158, 0, 0), (0, 90 * s, 0), .002, 20)
    pronto("canhao_base")
    clear()
    pr, cr = liso("canhao", (.07, .07, .085), .4), metal("cromo", CROMO, .2)
    lathe(pr, [(0, .15), (.05, .148), (.075, .13), (.085, .08), (.086, -.06), (.094, -.075), (.094, -.12), (.086, -.125), (.08, -.11), (.0, -.1)], rot=(-90, 0, 0), steps=40)
    for k in range(5):
        ring(liso("aleta", (.12, .12, .14), .5), (0, .03 + k * .02, 0), .086 - .002 * k, .0035, (90, 0, 0))
    lathe(aceso("lente", (1, 1, 1), 3.0), [(0, -.118), (.04, -.115), (.072, -.106), (.079, -.1)], rot=(-90, 0, 0), steps=32)
    ring(cr, (0, -.122, 0), .083, .005, (90, 0, 0))
    pronto("canhao")


def trelica():
    """Treliça quadrada de alumínio, 2 m (ao longo de X), centro na origem."""
    clear()
    cr, h = metal("aluminio", (.72, .73, .77), .3), .13
    for y in (-h, h):
        for z in (-h, h):
            tube(cr, [(-1, y, z), (1, y, z)], .02)
    n = 6
    for k in range(n):
        a, b = -1 + 2 * k / n, -1 + 2 * (k + 1) / n
        s = 1 if k % 2 else -1
        for f in (-h, h):
            tube(cr, [(a, f, -h * s), (b, f, h * s)], .009)
            tube(cr, [(a, -h * s, f), (b, h * s, f)], .009)
    for x in (-.985, .985):
        for y in (-h, h):
            tube(cr, [(x, y, -h), (x, y, h)], .012)
            tube(cr, [(x, -h, y), (x, h, y)], .012)
    pronto("trelica")


def sofa():
    """Sofá curvo de camarote (arco de 150 graus, raio 1,15 no assento), assento a 0,42; aberto para -Y."""
    clear()
    ve, vv, esc = mat("veludo", (.3, .06, .42)), mat("veludo_vivo", (.75, .2, .75)), liso("laca", PRETO, .3)
    na, A0, A1 = aceso("neon_b", (.1, .75, 1), 2.0), math.radians(15), math.radians(165)
    def arco(m, perfil, n=60, a0=A0, a1=A1, tampas=True):
        malha(m, [[(math.cos(a) * r, math.sin(a) * r, z) for r, z in perfil] for a in [a0 + (a1 - a0) * i / n for i in range(n + 1)]], True, tampas)
    arco(esc, [(.92, .03), (1.5, .03), (1.5, .26), (.92, .26)])
    arco(esc, [(1.36, .26), (1.52, .26), (1.55, .9), (1.44, .9)])
    tube(na, [(math.cos(a) * .905, math.sin(a) * .905, .07) for a in [A0 + (A1 - A0) * i / 60 for i in range(61)]], .012)
    tube(na, [(math.cos(a) * 1.5, math.sin(a) * 1.5, .925) for a in [A0 + (A1 - A0) * i / 60 for i in range(61)]], .01)
    N = 5
    for k in range(N):   # almofadas com gomos no encosto
        a0, a1 = A0 + (A1 - A0) * (k + .012) / N, A0 + (A1 - A0) * (k + .988) / N
        arco(ve, [(.88, .27), (.862, .33), (.872, .385), (.92, .418), (1.1, .43), (1.3, .422), (1.36, .4), (1.36, .27)], 14, a0, a1)
        tube(vv, [(math.cos(a) * .872, math.sin(a) * .872, .392) for a in [a0 + (a1 - a0) * i / 14 for i in range(15)]], .006)
        for g in range(4):
            b0, b1 = a0 + (a1 - a0) * (g + .03) / 4, a0 + (a1 - a0) * (g + .97) / 4
            L = []
            for i in range(9):
                t = i / 8
                fofo = .055 * (1 - (2 * t - 1) ** 4) ** .5
                a = b0 + (b1 - b0) * t
                L.append([(math.cos(a) * r, math.sin(a) * r, z) for r, z in ((1.38, .42), (1.335 - fofo, .47), (1.33 - fofo, .62), (1.355 - fofo, .78), (1.4 - fofo * .6, .87), (1.45, .895), (1.47, .85), (1.44, .43))])
            malha(ve, L, True, True)
    pronto("sofa")


def mesa_alta():
    """Mesinha redonda de balada com tampo aceso (0,62 de altura, raio 0,34)."""
    clear()
    cr, na = metal("cromo", CROMO, .18), aceso("neon_a", (1, .1, .6), 1.8)
    lathe(cr, [(0, 0), (.24, 0), (.25, .008), (.23, .02), (.05, .04), (.034, .07), (.03, .3), (.034, .53), (.09, .575), (0, .575)], steps=48)
    lathe(liso("laca", PRETO, .15), [(0, .575), (.33, .575), (.345, .585), (.345, .605), (.335, .618), (0, .62)], steps=64)
    ring(na, (0, 0, .595), .347, .007, (0, 0, 0))
    ring(na, (0, 0, .05), .06, .006, (0, 0, 0))
    pronto("mesa_alta")


def balcao():
    """Balcão da balada (2,4 m): frente em ripas acesas, tampo a 0,96 e a prateleira das garrafas atrás é outra peça."""
    clear()
    pr, na, nb, cr = liso("laca", PRETO, .18), aceso("neon_a", (1, .1, .6), 2.0), aceso("neon_b", (.1, .75, 1), 2.0), metal("cromo", CROMO, .18)
    caixa(pr, (2.4, .5, .86), (0, 0, .49), .02, 3)
    caixa(liso("fosco", (.08, .075, .09), .7), (2.3, .44, .08), (0, .01, .04), .005, 1)
    caixa(pr, (2.56, .66, .06), (0, -.02, .945), .02, 4)
    tube(na, [(-1.27, -.35, .945), (1.27, -.35, .945)], .009)
    for k in range(24):
        x = -1.15 + k * .1
        L = [[(x + dx, y, z) for dx, y in ((-.036, -.25), (-.02, -.285), (.02, -.285), (.036, -.25))] for z in (.12, .16, .82, .86)]
        malha(liso("ripa", (.13, .1, .17), .3), L)
        caixa(nb, (.008, .004, .66), (x + .05, -.252, .49), .001, 1)
    tube(cr, [(-1.2, -.42, .16), (1.2, -.42, .16)], .018)
    for x in (-1.0, 0, 1.0):
        tube(cr, [(x, -.27, .16), (x, -.42, .16)], .012)
    pronto("balcao")
    clear()   # prateleira de parede: três andares de acrílico aceso sobre espelho
    pr, na, nb, cr = liso("laca", PRETO, .18), aceso("neon_a", (1, .1, .6), 2.0), aceso("neon_b", (.1, .75, 1), 2.0), metal("cromo", CROMO, .18)
    caixa(pr, (2.4, .05, 1.5), (0, .02, .75), .01, 2)
    malha(metal("espelho", (.7, .72, .8), .08), [[(x, -.0065, z) for x in (-1.14, 1.14)] for z in (.06, 1.44)])
    for k, z in enumerate((.12, .58, 1.04)):
        caixa(nb if k % 2 else na, (2.24, .2, .022), (0, -.105, z), .004, 2)
    for x in (-1.15, 0, 1.15):
        caixa(cr, (.02, .2, 1.4), (x, -.105, .74), .004, 1)
    pronto("prateleira")


def queijo():
    """Palquinho redondo aceso para dançar em cima (raio 0,75, 0,3 de altura), com degrau e guarda-corpo baixo atrás."""
    clear()
    pr, cr, nb, na = liso("laca", PRETO, .2), metal("cromo", CROMO, .18), aceso("neon_b", (.1, .75, 1), 1.6), aceso("neon_a", (1, .1, .6), 2.0)
    lathe(pr, [(0, 0), (.72, 0), (.75, .02), (.75, .07), (.73, .08), (.73, .24), (.75, .25), (.75, .285), (.735, .3), (.66, .3)], steps=72)
    lathe(aceso("painel", (.5, .1, .9), 1.0), [(0, .3), (.66, .3)], steps=72)
    ring(cr, (0, 0, .3), .662, .008, (0, 0, 0))
    for k in range(40):
        a = TAU * k / 40
        ball(na if k % 2 else nb, (math.cos(a) * .733, math.sin(a) * .733, .16), (.022, .022, .022), seg=10)
    c = [(math.cos(a) * .69, math.sin(a) * .69) for a in [math.radians(20 + 140 * i / 24) for i in range(25)]]
    tube(cr, [(x, y, .98) for x, y in c], .02)
    tube(cr, [(x, y, .64) for x, y in c], .009)
    for i in (0, 8, 16, 24):
        tube(cr, [(c[i][0], c[i][1], .3), (c[i][0], c[i][1], .98)], .016)
    pronto("queijo")


def fumaca():
    """Máquina de fumaça de chão."""
    clear()
    pr, cr = liso("canhao", (.07, .07, .085), .4), metal("cromo", CROMO, .25)
    caixa(pr, (.22, .34, .17), (0, 0, .115), .016, 3)
    for k in range(6):
        caixa(liso("fosco", (.02, .02, .025), .7), (.15, .004, .006), (0, .171, .08 + k * .014), .001, 1)
    lathe(cr, [(.016, 0), (.026, .02), (.024, .05), (.013, .055), (.011, .0)], (0, -.17, .13), (90, 0, 0), steps=24)
    tube(cr, [(-.11, 0, .19), (-.1, 0, .27), (.1, 0, .27), (.11, 0, .19)], .009)
    for x in (-.08, .08):
        for y in (-.12, .12):
            disco_(pr, .018, .03, (x, y, 0), (0, 0, 0), .002, 14)
    pronto("fumaca")


TUDO = {f.__name__.rstrip("_"): f for f in (cabine, caixa_som, globo, canhao, trelica, sofa, mesa_alta, balcao, queijo, fumaca)}
if __name__ == "__main__":
    quais = " ".join(sys.argv[sys.argv.index("--") + 1:]).replace(",", " ").split() if "--" in sys.argv else []
    for k, f in TUDO.items():
        if not quais or k in quais:
            f()
