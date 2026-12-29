"""Desenha um ícone próprio (SVG) para cada emote da roda: poker/assets/icons/emote_<nome>.svg
  python tools/gerar_icones_emotes.py
Tudo em 64 x 64, contorno escuro e cores chapadas."""
import math, os
DEST = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "poker", "assets", "icons")
Y, R, B, G, W, V, O, K, S, P, M, C = "#ffc93c", "#f0483e", "#3fa7f5", "#4cc96a", "#fff5e1", "#9b6bf2", "#ff8a3c", "#2a1d2b", "#f6c89a", "#ff7eb6", "#a8623a", "#aab4c4"
E = 'stroke="%s" stroke-width="2.6" stroke-linejoin="round" stroke-linecap="round"' % K
def p(d, f): return '<path d="%s" fill="%s" %s/>' % (d, f, E)
def c(x, y, r, f): return '<circle cx="%s" cy="%s" r="%s" fill="%s" %s/>' % (x, y, r, f, E)
def e(x, y, a, b, f, g=0): return '<ellipse cx="%s" cy="%s" rx="%s" ry="%s" fill="%s" transform="rotate(%s %s %s)" %s/>' % (x, y, a, b, f, g, x, y, E)
def q(x, y, w, h, f, r=2, g=0): return '<rect x="%s" y="%s" width="%s" height="%s" rx="%s" fill="%s" transform="rotate(%s %s %s)" %s/>' % (x, y, w, h, r, f, g, x + w / 2, y + h / 2, E)
def l(d, f, w=4): return '<path d="%s" fill="none" stroke="%s" stroke-width="%s" stroke-linecap="round" stroke-linejoin="round"/><path d="%s" fill="none" stroke="%s" stroke-width="%s" stroke-linecap="round" stroke-linejoin="round"/>' % (d, K, w + 4.4, d, f, w)
def f(d, k, w=2.2): return '<path d="%s" fill="none" stroke="%s" stroke-width="%s" stroke-linecap="round" stroke-linejoin="round"/>' % (d, k, w)
def ch(d, k): return '<path d="%s" fill="%s"/>' % (d, k)
def b(x, y, r, k): return '<circle cx="%s" cy="%s" r="%s" fill="%s"/>' % (x, y, r, k)
def g(t, s): return '<g transform="%s">%s</g>' % (t, s)
def estrela(x, y, r, k, n=5, d=.45, gira=-90):
    return p("M" + "L".join("%.1f %.1f" % (x + math.cos(math.radians(gira + i * 180 / n)) * r * (1 if i % 2 == 0 else d), y + math.sin(math.radians(gira + i * 180 / n)) * r * (1 if i % 2 == 0 else d)) for i in range(2 * n)) + "Z", k)
MAO = l("M-9 2L-11 -13", S, 5) + l("M-3 0L-3.5 -18", S, 5) + l("M3.5 0L4.5 -17", S, 5) + l("M9 3L12.5 -11", S, 4.6) + p("M-12 0Q-13 16 -3 19H5Q13 17 12.5 3Q12 -2 0 -2Q-12 -4 -12 0Z", S) + l("M-10 9L-19 2", S, 5) + ch("M-10.5 1Q0 -3 11.3 3Q11 15 4 17.5H-3Q-9 15 -10.5 1Z", S)
NOTA = c(-6, 10, 5, "#000") + f("M-1.5 9V-12L10 -15V5", "#000", 4)
def nota(k, x, y, s=1): return g("translate(%s %s) scale(%s)" % (x, y, s), l("M0 8V-14L13 -17V4", k, 3.4) + c(-4, 9, 4.6, k) + c(9, 5, 4.6, k))

I = {
 "acenar": g("translate(30 38) rotate(14)", MAO) + f("M50 12Q56 18 56 26M47 19Q50 22 50 27", Y, 3.2) + f("M9 14Q5 20 6 27", Y, 3.2),
 "comemorar": p("M8 57L22 25L41 44Z", Y) + f("M14 45L22 52M18 35L32 47", R, 3.4) + e(31.5, 34.5, 13.5, 5.5, O, 45) + l("M38 26Q40 16 34 10", B, 3) + l("M42 32Q52 30 57 34", P, 3) + estrela(50, 13, 7, Y) + b(46, 22, 3, G) + b(27, 13, 3, R) + b(56, 24, 2.6, V) + b(54, 46, 3, G),
 "palmas": g("translate(25 42) rotate(-24) scale(.86)", MAO) + g("translate(41 42) rotate(24) scale(-.86 .86)", MAO) + f("M32 4V11M20 7L23 13M44 7L41 13", Y, 3.4),
 "joinha": q(8, 32, 11, 24, B, 3) + p("M19 34L29 22V11Q30 6 35 8Q40 11 38 20L37 26H50Q56 27 54 33Q57 37 53 41Q55 46 51 48Q51 54 45 54H26L19 51Z", S) + f("M44 34H52M44 41H51M43 48H49", K, 2),
 "pensar": p("M18 42Q6 41 7 30Q7 21 16 20Q19 8 32 9Q43 7 47 17Q58 17 58 29Q58 41 46 42Z", W) + b(22, 28, 3.4, V) + b(33, 28, 3.4, V) + b(44, 28, 3.4, V) + c(19, 50, 4.5, W) + c(11, 58, 2.8, W),
 "flexao": l("M16 32H48", C, 5) + q(11, 17, 9, 30, R, 3) + q(44, 17, 9, 30, R, 3) + q(5, 23, 7, 18, O, 3) + q(52, 23, 7, 18, O, 3) + f("M24 10L21 5M32 9V3M40 10L43 5", Y, 3),
 "magia": l("M9 56L34 30", K, 4) + l("M10 55L16 49", W, 4) + estrela(42, 22, 17, Y) + estrela(16, 18, 6, P, 4, .35) + estrela(54, 48, 6, B, 4, .35) + b(26, 11, 2, W),
 "empurrar": q(37, 6, 21, 52, R, 2) + f("M37 19H58M37 32H58M37 45H58M48 7V19M44 19V32M52 32V45M46 45V57", K, 2.2) + g("translate(21 34) rotate(4) scale(.9)", MAO) + f("M5 14H13M3 22H9", W, 3),
 "samba": c(32, 33, 24, M) + c(32, 33, 17, W) + "".join(e(32 + 20.5 * math.cos(a), 33 + 20.5 * math.sin(a), 5, 2.6, Y, math.degrees(a) + 90) for a in [i * math.pi / 3 + .3 for i in range(6)]) + f("M24 27Q28 23 33 23", "#e6d3b3", 3),
 "forro": p("M19 14L25 20V44L19 50ZM25 20L31 14V50L25 44ZM31 14L37 20V44L31 50ZM37 20L43 14V50L37 44Z", W) + q(5, 11, 15, 42, R, 4) + q(43, 11, 16, 42, R, 4) + f("M10 19V45M15 19V45", W, 2.6) + "".join(b(48 + (i % 2) * 6, 19 + i * 5.2, 2.1, Y) for i in range(6)),
 "frevo": l("M33 30L27 56Q25 61 21 57", C, 3) + p("M6 36Q8 8 34 8Q58 12 60 40Q54 32 47 38Q42 30 34 36Q26 28 20 35Q13 29 6 36Z", R) + p("M20 35Q22 14 34 8Q34 20 34 36Q26 28 20 35Z", Y) + p("M34 36Q34 20 34 8Q46 16 47 38Q42 30 34 36Z", B) + p("M47 38Q46 16 34 8Q58 12 60 40Q54 32 47 38Z", G) + c(34, 7, 2.6, Y),
 "passinho": p("M7 27Q14 31 21 22L27 24Q34 35 48 38Q58 40 58 48V51H7Z", R) + p("M6 49H59V53Q58 56 54 56H10Q6 56 6 53Z", W) + f("M27 30L33 26M32 34L38 30M37 37L42 33", W, 2.8) + p("M9 38Q18 46 30 45L7 47Z", Y) + f("M48 14L54 8M53 21L60 18M42 11L43 4", Y, 3),
 "ginga": l("M14 6Q60 26 49 58", M, 4) + f("M14 6L49 58", W, 2) + c(35, 42, 10, O) + e(39, 40, 5, 6, "#5a2f1c", 30) + l("M8 30L30 22", W, 2.4) + c(9, 44, 6, Y) + f("M6 41L12 47", K, 2),
 "lambada": p("M25 6H39L42 24H22Z", K) + p("M22 23H42Q58 38 60 50Q54 46 50 54Q44 48 39 56Q32 49 26 56Q20 48 14 54Q10 46 4 50Q8 36 22 23Z", R) + "".join(b(x, y, 2.5, W) for x, y in [(24, 32), (33, 30), (42, 33), (17, 42), (28, 42), (38, 42), (49, 44)]) + q(21, 20, 22, 6, Y, 2),
 "agachadinho": p("M13 8H51L56 38Q46 44 35 40L32 26L29 40Q18 44 8 38Z", B) + p("M12.5 8H51.5L52.5 15H11.5Z", Y) + f("M32 15V25", K, 2.2) + l("M22 47L32 54L42 47", W, 3.6) + f("M25 57L32 62L39 57", W, 3.2),
 "onda": p("M4 54V42Q8 14 32 10Q52 8 56 26Q48 18 42 24Q36 32 46 38Q54 41 60 40V54Z", B) + f("M12 47Q14 26 32 20M22 49Q22 36 30 32", W, 3) + b(52, 15, 2.6, W) + b(58, 20, 2, W) + b(44, 8, 2.2, W) + f("M35 48Q46 50 56 47", W, 2.8),
 "requebra": p("M33 4Q35 16 46 24Q56 34 52 46Q47 60 32 60Q16 60 12 46Q9 34 20 24Q21 32 26 33Q24 16 33 4Z", R) + p("M33 26Q35 34 41 39Q46 46 41 52Q37 57 32 57Q24 57 21 50Q19 42 25 38Q27 42 30 42Q29 33 33 26Z", Y),
 "passarinho": p("M50 26L62 30L50 35Z", O) + p("M12 36L2 28L5 44Z", G) + e(29, 40, 20, 16, G, 0) + c(42, 24, 12, G) + p("M16 36Q24 28 36 36Q32 50 20 47Q14 44 16 36Z", Y) + c(45, 22, 3.4, W) + b(46, 22, 1.6, K) + f("M25 56V61M33 56V61", O, 3) + f("M8 14Q12 10 16 14Q20 10 24 14", W, 2.6),
 "disco": f("M32 2V10", C, 3) + c(32, 34, 23, C) + f("M10 28H54M10 40H54M15 20H49M15 48H49M32 11V57M22 13Q14 34 22 55M42 13Q50 34 42 55", K, 1.8) + ch("M23 21H31V27H21Z", W) + ch("M33 29H43V39H33Z", P) + ch("M20 41H31V47H22Z", Y) + ch("M44 21H48L51 27H44Z", B) + estrela(54, 10, 7, W, 4, .3) + estrela(9, 52, 5.5, W, 4, .3),
 "twist": e(32, 12, 25, 7, C) + p("M11 18Q32 30 53 18Q50 27 44 30Q28 32 17 26Z", B) + p("M18 30Q32 38 45 32Q42 40 37 42Q26 43 22 38Z", C) + p("M24 42Q32 47 39 43Q36 51 30 52Q26 50 24 42Z", B) + p("M29 52Q33 54 35 52Q33 60 26 61Q29 57 29 52Z", C) + f("M16 12Q28 16 44 13", W, 2.4),
 "macarena": l("M22 58L30 36", M, 4) + l("M42 58L34 36", M, 4) + e(19, 22, 12, 15, R, -20) + e(45, 22, 12, 15, Y, 20) + f("M9 27Q19 32 30 23", W, 3) + f("M34 23Q45 32 55 27", R, 3) + b(15, 15, 2.4, W) + b(41, 15, 2.4, W),
 "charleston": p("M17 42L20 11Q32 5 44 11L47 42Z", "#6d5680") + p("M18.4 30H45.6L47 42H17Z", R) + e(32, 43, 27, 7, "#6d5680") + ch("M18.4 31H45.6L46.6 40Q32 43 17.4 40Z", R) + f("M25 14L23.6 26", "#a995b8", 3) + l("M12 60L52 53", W, 3),
 "salsa": p("M46 16Q54 24 50 38Q42 58 8 58Q30 50 30 32Q30 18 46 16Z", R) + p("M34 20Q44 9 54 20Q50 24 45 21Q40 26 34 20Z", G) + l("M45 15Q45 7 52 5", G, 3) + f("M44 28Q45 38 36 47", "#ffb0a4", 3) + f("M8 12Q12 16 8 21M17 8Q21 13 17 19", O, 3),
 "cossaco": q(8, 7, 48, 27, M, 11) + e(13, 41, 8, 14, M) + e(51, 41, 8, 14, M) + p("M15 27Q32 20 49 27L47 42Q32 35 17 42Z", "#c98352") + estrela(32, 20, 9, R) + f("M14 14Q18 10 24 11M41 10Q48 11 51 16", "#d59a68", 2.8),
 "egipcio": c(48, 16, 9, Y) + p("M2 56L26 14L50 56Z", O) + p("M26 14L50 56H34Z", "#c9622a") + p("M34 56L48 32L62 56Z", Y) + p("M48 32L62 56H53Z", O) + f("M14 45H31M19 36H29", K, 1.9),
 "sapateado": p("M8 24Q18 28 26 20Q32 32 46 35Q58 37 58 47V50H22L20 46H8Z", "#6d5680") + p("M7 46H20V56H7Z", C) + p("M36 50H59V55H40Z", C) + f("M27 27L33 24M31 31L37 28", W, 2.4) + f("M14 62L10 63M46 60V63M54 59L58 62", Y, 2.8) + g("translate(46 18) scale(.7)", nota(Y, 0, 0)),
 "deslize": p("M38 5Q14 12 16 34Q19 56 44 57Q56 56 60 48Q38 50 34 32Q31 16 38 5Z", Y) + estrela(48, 20, 8, W) + estrela(54, 36, 4.5, W, 4, .35) + b(24, 34, 3, O) + b(31, 47, 2.4, O) + f("M4 20H12M2 30H10M5 40H12", W, 3),
 "robo": l("M32 14V6", C, 3) + c(32, 6, 3.6, R) + q(3, 27, 8, 16, O, 3) + q(53, 27, 8, 16, O, 3) + q(10, 14, 44, 42, C, 8) + q(16, 22, 32, 14, K, 5) + b(25, 29, 4, "#5ff0ff") + b(39, 29, 4, "#5ff0ff") + q(20, 43, 24, 7, W, 2) + f("M26 43V50M32 43V50M38 43V50", K, 2),
 "galinha": p("M20 20Q14 8 24 9Q26 2 33 7Q42 3 42 12Q48 14 42 22Z", R) + p("M16 56Q14 14 32 14Q50 14 48 56Z", W) + p("M44 27L59 33L44 40Z", O) + e(43, 45, 5, 7.5, R) + c(38, 27, 4.2, "#ffffff") + b(39.4, 27, 2.2, K) + f("M20 50Q24 54 28 50", "#d9c6a6", 2.6),
 "caldeirao": p("M9 30Q4 56 24 57H40Q60 56 55 30Z", "#6d5680") + e(32, 29, 25, 7.5, "#87709a") + e(32, 29, 20, 5, G) + c(23, 20, 5, G) + c(38, 15, 6.5, G) + c(29, 8, 3.4, G) + f("M15 38Q14 47 21 51", "#a995b8", 3) + l("M16 58L13 62", K, 2) + l("M48 58L51 62", K, 2),
 "mergulho": l("M54 40V14Q54 6 47 6", O, 5) + q(5, 20, 46, 27, B, 11) + p("M12 26H26Q28 26 28 29L25 41H15Q11 41 11 35Z", "#bfeaff") + p("M30 26H44V35Q44 41 40 41H32L28 30Z", "#bfeaff") + f("M16 30L20 28M34 30L38 28", W, 2.6) + c(14, 56, 3.4, "#bfeaff") + c(24, 59, 2.4, "#bfeaff") + c(47, 57, 3, "#bfeaff"),
 "charme": f("M5 25H59", K, 5) + p("M6 24H29Q30 42 18 43Q7 42 6 24Z", "#6d5680") + p("M35 24H58Q57 42 46 43Q34 42 35 24Z", "#6d5680") + f("M12 29L19 37M41 29L48 37", "#a58fd0", 3) + f("M22 53Q32 60 42 51", W, 3.6) + estrela(54, 13, 7, Y, 4, .32),
 "corda": c(20, 17, 11, Y) + c(44, 17, 11, Y) + c(20, 17, 4.5, K) + c(44, 17, 4.5, K) + q(27, 14, 10, 34, Y, 2) + p("M23 47H41V58H23Z", O) + f("M50 40Q58 46 52 56M52 56L58 55M52 56L51 50", W, 2.8) + f("M14 40Q6 46 12 56", W, 2.8),
 "balanco": p("M23 7H41L52 57H12Z", M) + p("M18 38H46L49 50H15Z", "#7a4224") + l("M32 42L46 10", C, 2.6) + q(37, 19, 9, 8, Y, 2, 24) + f("M27 15H34M26 22H33M25 29H31", W, 2.2) + c(32, 43, 3.5, Y),
 "patinete": l("M47 48L38 10H29", C, 3.6) + l("M26 10H36", R, 4) + p("M8 44H44L48 50H10Z", G) + c(14, 53, 6.5, K) + c(49, 53, 6.5, K) + b(14, 53, 2.5, W) + b(49, 53, 2.5, W) + f("M2 22H14M5 30H18M2 37H11", W, 3),
 "breque": l("M16 16V7H48V16", C, 3) + q(4, 15, 56, 38, "#6d5680", 5) + c(17, 38, 10, C) + c(47, 38, 10, C) + b(17, 38, 4.5, K) + b(47, 38, 4.5, K) + q(26, 33, 12, 10, Y, 2) + "".join(b(12 + i * 8, 22, 2.2, [R, Y, G, B, P, W][i]) for i in range(6)),
 "chao": c(32, 32, 27, K) + c(32, 32, 26, "#6d5680") + f("M32 12A20 20 0 0 1 52 32M32 18A14 14 0 0 1 46 32M32 52A20 20 0 0 1 12 32M32 46A14 14 0 0 1 18 32", "#b7a5c4", 2.2) + c(32, 32, 9.5, R) + b(32, 32, 2.6, W),
 "mortal": l("M12 44Q8 14 32 11Q54 10 54 34", Y, 5) + p("M45 32H63L54 45Z", Y) + c(32, 34, 6, B) + l("M32 43Q42 46 38 54", B, 5) + l("M32 43L22 48", B, 4.4) + f("M8 58H56", W, 3),
 "estrela": estrela(32, 34, 28, Y, 5, .52) + b(25, 31, 3, K) + b(39, 31, 3, K) + f("M25 39Q32 47 39 39", K, 3) + f("M8 14L12 18M56 14L52 18", W, 3),
 "cambalhota": c(35, 33, 23, W) + p("M35 10Q24 22 26 33Q16 30 13 26Q19 11 35 10Z", R) + p("M35 10Q48 16 48 30Q55 32 58 34Q58 15 35 10Z", B) + p("M26 33Q28 48 35 56Q18 54 13 40Q18 34 26 33Z", G) + p("M48 30Q50 46 35 56Q56 54 58 34Q54 30 48 30Z", Y) + f("M2 50H10M2 58H18M3 42H7", W, 3),
 "moinho": l("M32 32V61", M, 4) + "".join(g("rotate(%d 32 28)" % (90 * i), p("M32 28L32 6Q48 6 46 20Z", k)) for i, k in enumerate((R, Y, G, B))) + c(32, 28, 4, W),
 "chute": p("M6 8H26L29 28Q36 34 48 35Q56 37 54 45H10Z", M) + p("M9 44H55V50H10Z", K) + p("M6 8H26.5L27.5 15H7Z", Y) + f("M18 24L26 22M20 30L28 27", W, 2.6) + estrela(52, 22, 11, Y, 8, .55) + f("M14 57H30M20 62H42", W, 3),
 "aviao": p("M4 32L60 7L46 54L30 41Z", W) + p("M60 7L30 41L27 57L21 38Z", C) + p("M30 41L27 57L36 46Z", "#7d879a") + f("M4 48Q10 44 15 49M6 58Q12 54 18 58", W, 2.8),
 "boxe": p("M16 42Q4 30 12 17Q22 4 40 9Q56 12 55 28Q54 38 47 43Z", R) + p("M12 30Q12 20 22 21L36 23Q42 26 38 31Q32 34 24 32Q24 40 17 42Q12 38 12 30Z", "#d2322b") + p("M17 42H47V56H18Z", W) + f("M18 49H47", R, 3) + f("M28 13Q38 12 45 17", "#ffb0a4", 3),
 "gargalhada": p("M6 12Q32 20 58 12Q62 44 32 61Q2 44 6 12Z", V) + f("M15 27L24 23L17 32M49 27L40 23L47 32", K, 3) + p("M16 37H48Q46 54 32 54Q18 54 16 37Z", K) + p("M18.5 38H45.5L44.5 43H19.5Z", "#ffffff") + e(32, 50, 8, 3.8, R),
 "rir": p("M5 20Q32 34 59 20Q56 54 32 56Q8 54 5 20Z", R) + p("M9 25Q32 37 55 25L52 35Q32 45 12 35Z", "#ffffff") + p("M14 45Q32 52 50 45Q44 53 32 53Q20 53 14 45Z", "#ffffff") + f("M20 30V38M28 32V41M36 32V41M44 30V38", K, 1.9) + f("M10 8L14 13M32 6V13M54 8L50 13", Y, 3),
 "facepalm": q(6, 10, 46, 48, G, 14) + e(9, 9, 6, 8, G, -30) + f("M12 22Q16 18 21 21", K, 3) + f("M22 50Q30 45 38 50", K, 3.2) + b(17, 29, 2.8, K) + g("translate(41 31) rotate(-42) scale(.92)", MAO),
 "chorar": p("M31 5Q50 28 48 41Q46 58 31 58Q15 58 14 41Q13 28 31 5Z", B) + f("M21 40Q22 50 30 52", W, 3.4) + b(26, 33, 2.8, K) + b(37, 33, 2.8, K) + f("M27 43Q32 38 37 43", K, 2.8) + p("M54 10Q61 20 57 24Q51 26 50 20Z", B) + p("M8 14Q13 22 10 25Q4 26 4 21Z", B),
 "bravo": c(29, 38, 21, "#6d5680") + q(33, 12, 12, 10, C, 2, 38) + l("M42 14Q48 4 55 11", M, 3) + estrela(56, 13, 8, Y, 7, .5) + f("M17 32L26 36M41 32L32 36", R, 3.4) + b(23, 40, 2.8, W) + b(35, 40, 2.8, W) + f("M23 50Q29 45 35 50", W, 3),
 "desmaiar": c(32, 42, 19, W) + f("M21 35L28 42M28 35L21 42M36 35L43 42M43 35L36 42", K, 3.2) + p("M28 49H37V54Q36 60 32.500 60Q28 59 28 54Z", P) + estrela(12, 20, 7.5, Y) + estrela(32, 10, 8, Y) + estrela(52, 20, 7.5, Y),
 "nadar": c(32, 30, 22, R) + "".join(g("rotate(%d 32 30)" % a, p("M26 8.800Q32 7.500 38 8.800L35 20.500Q32 20 29 20.500Z", W)) for a in (0, 90, 180, 270)) + c(32, 30, 9.5, "#1f5f9a") + l("M4 55Q11 49 18 55T32 55T46 55T60 55", B, 4),
 "sorrateiro": p("M4 24Q18 14 32 23Q46 14 60 24Q60 46 46 45Q38 44 32 36Q26 44 18 45Q4 46 4 24Z", "#6d5680") + e(19, 32, 7, 5, "#ffffff", 12) + e(45, 32, 7, 5, "#ffffff", -12) + b(21, 32, 2.6, K) + b(47, 32, 2.6, K) + f("M12 55H22M28 55H36M42 55H52", W, 3),
 "esteira": l("M50 48L56 14H42", C, 4) + q(40, 9, 16, 9, G, 2) + q(4, 47, 50, 10, "#6d5680", 5) + b(10, 52, 2.4, C) + b(48, 52, 2.4, C) + c(25, 12, 5.5, O) + l("M25 21L22 33L31 38L27 45M22 33L13 41M24 24L33 27M23 24L14 28", O, 3.6),
 "ragdoll": l("M20 34L7 46", Y, 5) + l("M44 34L58 40", Y, 5) + l("M26 52L20 61", B, 5) + l("M38 52L46 60", B, 5) + q(21, 32, 22, 22, R, 6) + c(32, 19, 15, S) + f("M24 14L30 20M30 14L24 20", K, 2.8) + c(39, 17, 3.4, B) + f("M26 26H38M29 24V28M33 24V28", K, 2) + f("M20 8Q24 1 30 5Q34 -1 40 5Q46 4 45 10", O, 4) + b(32, 40, 2, W) + b(32, 47, 2, W),
}

# gestos com a mão (roda do Q nas mesas e aba Mãos do salão): gesto_<nome>.svg
def mao(ind=0, med=0, ane=0, mi=0, pol=0):   # mão de frente; 1 = dedo em pé, 0 = fechado
    s = ""
    for x, em_pe, alto in ((-9, ind, 21), (-3, med, 24), (3, ane, 21), (9, mi, 17)):
        if em_pe: s += l("M%s 2L%s %s" % (x, x * 1.35, -alto), S, 5)
    s += p("M-13 0Q-14 17 -4 21H6Q14 18 13.5 2Q13 -4 0 -4Q-13 -4 -13 0Z", S) + (l("M-11 11L-21 1", S, 5.2) if pol else "")
    s += ch("M-11.5 1Q0 -2.5 12.2 2Q12 16 5 19.500H-3.500Q-11 16 -11.5 1Z", S)
    for x, em_pe in ((-9, ind), (-3, med), (3, ane), (9, mi)):
        if not em_pe: s += q(x - 3.3, -5, 6.6, 12, S, 3.2)
    return s + ("" if pol else l("M-9 12L2 10", S, 4.6))
def em(x, y, k, d, g_=0): return g("translate(%s %s) rotate(%s) scale(%s)" % (x, y, g_, k), d)
LABIOS = p("M8 33Q20 17 27 23Q32 27 37 23Q44 17 56 33Q45 51 32 51Q19 51 8 33Z", R) + f("M9 33Q20 32 27 34Q32 36 37 34Q44 32 55 33", K, 2.6) + f("M21 43Q31 47 41 43", "#ffb0a4", 2.8)
def coracao(x, y, k): return em(x, y, k, p("M0 7Q-11 -1 -7 -7Q-3 -11 0 -5Q3 -11 7 -7Q11 -1 0 7Z", P))
GESTOS = {
 "joinha": I["joinha"],
 "negativo": g("rotate(180 32 32)", I["joinha"].replace(B, R)),
 "ok": em(34, 41, 1.0, l("M-3 2L-2 -25", S, 5) + l("M3 2L7 -23", S, 5) + l("M9 3L15 -17", S, 5) + p("M-10 2Q-12 17 -3 20H6Q14 18 13 3Q11 -3 0 -3Q-9 -3 -10 2Z", S)) + l("M25 43Q10 38 12 28Q15 18 23 23Q28 28 24 38", S, 5) + f("M8 10L12 15M17 6V12", Y, 3.2),
 "paz": em(32, 40, 1.05, mao(ind=1, med=1)),
 "rock": em(32, 40, 1.05, mao(ind=1, mi=1, pol=1)) + f("M9 9L13 14M55 9L51 14M32 6V13", Y, 3.2),
 "beijo": LABIOS + coracao(52, 13, .95) + coracao(35, 10, .6),
 "vem": em(29, 44, .95, mao(ind=1, med=1, ane=1, mi=1, pol=1), 0) + l("M57 40Q60 20 48 9", Y, 3.6) + l("M57 8L47 8L48 18", Y, 3.6),
 "apontar": l("M34 28H57", S, 6.4) + p("M10 22Q22 17 36 22Q41 24 40 29V45Q38 50 30 50H18Q9 49 8 40Z", S) + f("M27 35H39M27 42H38", K, 2.2) + l("M22 24L31 15", S, 5.6) + q(3, 25, 9, 24, B, 3),
 "dinheiro": q(6, 26, 46, 27, G, 4, -8) + c(29, 39, 7.5, "#a8f0b8") + f("M29 34.500V43.500M32 36.500Q27 34.500 27 37.500Q31 39 31 41Q30 43 26 41.500", K, 1.9) + c(48, 17, 9.5, Y) + f("M48 12V22", O, 3) + f("M12 14L16 18M24 8V14", Y, 3),
 "xiu": LABIOS + l("M32 60V20", S, 7) + f("M30 22H34", "#ffe3c4", 3.4),
 "para": c(32, 32, 28, R) + em(33, 42, .92, mao(ind=1, med=1, ane=1, mi=1, pol=1)),
 "pirado": l("M33 33Q33 28 38 29Q45 32 41 40Q34 48 25 42Q17 32 25 21Q38 11 50 22Q58 34 50 47", V, 4.4) + estrela(12, 14, 6.5, Y) + estrela(13, 52, 5, Y),
 "degola": p("M32 5Q56 6 56 28Q56 38 47 42V50Q47 53 43 53H21Q17 53 17 50V42Q8 38 8 28Q8 6 32 5Z", W) + e(22, 29, 6, 7, K) + e(42, 29, 6, 7, K) + p("M32 35L28.500 41H35.500Z", K) + f("M26 46V53M32 46V53M38 46V53", K, 2.4) + l("M5 58L59 47", R, 4),
 "dedo": em(32, 41, 1.05, mao(med=1)),
}

# caras dos olhos (aba Olhos): olhos_<n>.svg; pálpebra de cima (altura, inclinação), de baixo e tamanho da pupila, como em Olhos.CARAS
def olho_cara(cima, inc, baixo, pup, sob):
    s = p("M4 34Q4 8 32 8Q60 8 60 34Q60 56 32 56Q4 56 4 34Z", Y)
    for d in (-1, 1):
        x = 32 + 13.5 * d
        cl = "k%d%d%d%d" % (d + 1, cima, baixo, inc + 50)
        s += '<clipPath id="%s"><ellipse cx="%s" cy="34" rx="12" ry="14.500"/></clipPath>' % (cl, x)
        t = b(x, 34, 16, "#ffffff") + b(x, 34 + (2 if cima > 12 else 0), 6 * pup, K) + b(x - 2, 31.500, 1.7 * pup, "#ffffff")
        if cima: t += g("rotate(%s %s %s)" % (-inc * d, x, 19.5 + cima), '<rect x="%s" y="0" width="60" height="%s" fill="#d99a1e" stroke="%s" stroke-width="2.4"/>' % (x - 30, 19.5 + cima, K))
        if baixo: t += '<ellipse cx="%s" cy="%s" rx="17" ry="14" fill="#d99a1e" stroke="%s" stroke-width="2.4"/>' % (x, 62.500 - baixo, K)
        s += '<g clip-path="url(#%s)">%s</g><ellipse cx="%s" cy="34" rx="12" ry="14.500" fill="none" stroke="%s" stroke-width="2.6"/>' % (cl, t, x, K)
        s += l("M%s %sL%s %s" % (x - 9 * d, 14 - sob[0], x + 9 * d, 14 - sob[1]), M, 3.4)
    return s
OLHO = {"0": (11, 22, 0, .95, (-5, 2)), "1": (9, -22, 0, 1.15, (4, -4)), "2": (13, 0, 11, .9, (0, 0)), "3": (17, 0, 0, 1, (-1, -3)), "4": (0, 0, 0, .5, (5, 6)), "5": (0, 0, 13, 1.25, (3, 1)), "x": (0, 0, 0, 1, (1, 0))}
for n, v in OLHO.items():
    open(os.path.join(DEST, "olhos_%s.svg" % n), "w", encoding="utf8", newline="\n").write('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="160" height="160">%s</svg>\n' % olho_cara(*v))
# olhos esbugalhados (aba Olhões): carinha amarela de lado, no susto de cada jeito
def careta(extra, boca=True):
    s = p("M6 32Q6 10 26 10Q44 10 44 32Q44 56 26 56Q6 56 6 32Z", Y)
    if boca: s += p("M24 38Q34 36 38 40Q38 52 30 52Q22 50 24 38Z", R)
    return s + extra
OLHOES = {
 "salta": careta(b(24, 24, 12, "#ffffff") + b(27, 24, 4, K) + b(43, 23, 12, "#ffffff") + b(47, 23, 4, K)),
 "cone": careta(p("M22 15L60 8L62 12L24 31Q16 24 22 15Z", "#ffffff") + p("M30 22L61 15L62 20L33 35Q26 30 30 22Z", "#ffffff") + b(60, 10, 2.6, K) + b(60.5, 17.5, 2.6, K)),
 "funil": careta(p("M24 20L46 6V38L24 28Z", "#ffb980") + '<ellipse cx="47" cy="21" rx="6" ry="17" fill="#ffffff" stroke="%s" stroke-width="2.4"/><ellipse cx="55" cy="21" rx="6" ry="17" fill="#ffffff" stroke="%s" stroke-width="2.4"/>' % (K, K) + b(48.5, 21, 2.2, K) + b(56.5, 21, 2.2, K)),
 "fila": careta("".join('<ellipse cx="%s" cy="%s" rx="%s" ry="%s" fill="#ffffff" stroke="%s" stroke-width="2.2"/><ellipse cx="%s" cy="%s" rx="%s" ry="%s" fill="%s"/>' % (x, 24, r, r * 2.1, K, x + .6, 24, r * .42, r * 1.1, K) for x, r in ((23, 3.6), (32, 4.8), (43, 6), (55.5, 7.4)))),
 "soltos": careta(b(33, 20, 5, "#ffffff") + b(34.5, 20, 2, K) + b(43, 14, 6.4, "#ffffff") + b(45, 14, 2.6, K) + b(55, 22, 8, "#ffffff") + b(57.5, 22, 3.4, K)),
 "amor": careta("".join(b(x, 25, 11, "#ffffff") + p("M%s 33Q%s 25 %s 21Q%s 17 %s 21Q%s 17 %s 21Q%s 25 %s 33Z" % (x, x - 9, x - 6, x - 2, x, x + 2, x + 6, x + 9, x), R) for x in (18, 38)), False) + f("M17 44Q26 52 36 44", K, 3),
}
for n, s in OLHOES.items():
    open(os.path.join(DEST, "emote_olho_%s.svg" % n), "w", encoding="utf8", newline="\n").write('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="160" height="160">%s</svg>\n' % s)
for n, s in I.items():
    open(os.path.join(DEST, "emote_%s.svg" % n), "w", encoding="utf8", newline="\n").write('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="160" height="160">%s</svg>\n' % s)
print(len(I))
for nome, d in GESTOS.items():
    open(os.path.join(DEST, "gesto_%s.svg" % nome), "w", encoding="utf8", newline="\n").write('<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 64 64">%s</svg>\n' % d)
