"""Lista de todos os sons do jogo (nome, o que é, quantas versões, duração) para o dono escolher o que trocar.
Uso: python tools/lista_sons.py   ->  LISTA_DE_SONS.md"""
import glob, os, re, struct
QUE = {
"Cartas e fichas": "carta:carta deslizando|carta_mesa:carta caindo na mesa|carta_fora:carta descartada|embaralha:embaralhar|leque:abrir o leque de cartas|ficha:uma ficha|fichas:fichas na aposta|fichas_batem:fichas batendo|fichas_puxa:puxar o monte|moedas:moedas|cassino:barulho de cassino ao fundo|embaralha_pedras:misturar o dominó|pedra:pedra de dominó ou peça na mesa|vez:aviso da sua vez|tique:relógio da vez|roleta_rolando:bolinha rodando|roleta_casa:bolinha batendo nas casas|roleta_parou:bolinha parou",
"Sinuca": "taco:tacada|bola:bola na bola|tabela:bola na tabela|cacapa:bola na caçapa",
"Pavio Curto": "algema:algema fechando|alcapao:alçapão abrindo|alcapao_fecha:alçapão fechando|bomba:bombear a espingarda|cartucho:cartucho entrando|capsula:cápsula caindo|chama:isqueiro aceso|isqueiro:riscar o isqueiro|tragada:tragada|comprimidos:vidro de remédio|controle_bip:controle|inversor:inversor|injecao:adrenalina|serra_metal:serrar o cano|telefone_voz:voz do telefone|clique:clique seco|plastico_quebra:plástico quebrando|porao_ruido:ruídos do porão|porao_zumbido:zumbido do porão|queda:corpo caindo no chão|levanta:levantar do chão|esquisito:som estranho|lata:lata amassando|lata_abre:abrir a lata|lata_cai:lata caindo",
"Armas": "sacar:sacar a arma|guardar:guardar a arma|abre_arma:abrir a arma|fecha_arma:fechar a arma|tambor:girar o tambor|sem_bala:sem bala|tiro:tiro da pistola|tiro_costureira:tiro da Costureira|tiro_fuzil:tiro do Lenhador|tiro_olheiro:tiro do Olheiro|escopeta:tiro de escopeta|ferrolho:ferrolho|ferrolho_olheiro:ferrolho do Olheiro|pente_sai:tirar o pente|pente_entra:pôr o pente|ricochete:bala ricocheteando|explosao:explosão|frigideira:girar a frigideira|panela:panelada|pancada:pancada|levei:levei um tiro|derrapa:derrapada|bate_madeira:bala na madeira|bate_metal:bala no metal|bate_pedra:bala na pedra|quebra_madeira:madeira quebrando",
"Esqueletos": "esqueleto:voz do esqueleto|esqueleto_morre:esqueleto morrendo|osso:osso batendo|osso_quebra:osso quebrando|ossos_caem:ossos caindo",
"Passos": "passo_madeira:na madeira|passo_tapete:no tapete|passo_piso:no piso|passo_grama:na grama|passo_pedra:na pedra|passo_areia:na areia|passo_agua:na água",
"Casa e objetos": "porta:abrir a porta|porta_fecha:fechar a porta|porta_bate:porta batendo|porta_range:porta rangendo|porta_mola:porta de mola|cadeira:arrastar a cadeira|geladeira:geladeira|torneira:torneira|chuveiro:chuveiro|descarga:descarga|fritura:fritura|lareira:fogo da lareira|gole:beber|mordida:comer|mordida_maca:morder a maçã|vidro:vidro|tinido:tinido de copo|splash:cair na água|madeira:madeira batendo|botao:botão|botao_controle:botão do controle|alavanca:alavanca|foto:máquina fotográfica|fita_entra:fita entrando|fita_sai:fita saindo|rebobina:rebobinar|tv:chiado da TV|abertura:abertura|grilos:grilos à noite",
"Parque e brincadeiras": "balanco:balanço rangendo|mola:mola|quique:bola quicando|bola_quica:bola quicando|dardo:dardo no alvo|sino:sino|gongo:gongo|palmas:palmas|bonk:pancada de desenho|grito:grito|ar:vento de movimento",
"Celular": "cel_toque:toque|cel_chamando:chamando|cel_fim:fim da ligação|cel_linha:linha|cel_perdeu:chamada perdida|cel_sms:mensagem|cel_tecla:teclas|cel_come:cobrinha comendo"}
def dura(p):
    b = open(p, 'rb').read(); i = b.find(b'\x01vorbis'); j = b.rfind(b'OggS')
    return struct.unpack('<q', b[j+6:j+14])[0] / struct.unpack('<I', b[i+12:i+16])[0] if i > 0 else 0
aqui = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
g = {}
for p in sorted(glob.glob(os.path.join(aqui, 'poker/assets/sons/*'))):
    n = os.path.basename(p)
    if n.endswith(('.ogg', '.wav', '.mp3')):
        g.setdefault(re.sub(r'(_\d+)?\.\w+$', '', n), []).append(p)
o = ['# Lista de sons do jogo', '', '%d sons diferentes, %d arquivos, em `poker/assets/sons`. Não entram aqui as vozes dos bichos, as músicas e os instrumentos.' % (len(g), sum(map(len, g.values()))), '',
     '**Para trocar um som:** me mande o arquivo (mp3, wav ou ogg) e diga o nome da primeira coluna. "Versões" é quantas gravações se alternam para não ficar repetitivo; pode mandar uma só. Como o jogo é público, o som precisa ser livre ou seu.', '']
feito = set()
for tit, l in QUE.items():
    o += ['## ' + tit, '', '| Nome | O que é | Versões | Duração |', '|---|---|---|---|']
    for q in l.split('|'):
        n, d = q.split(':')
        if n in g:
            feito.add(n); o.append('| `%s` | %s | %d | %.1f s |' % (n, d, len(g[n]), max(map(dura, g[n]))))
    o.append('')
resto = [n for n in g if n not in feito]
if resto:
    o += ['## Outros', '', ', '.join('`%s`' % n for n in resto), '']
open(os.path.join(aqui, 'LISTA_DE_SONS.md'), 'w', encoding='utf8').write('\n'.join(o))
print(len(g), 'sons; sem descrição:', resto)
