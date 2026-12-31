"""Gera um índice navegável e localiza funções sem abrir o Godot."""
import re
import sys
import unicodedata
from pathlib import Path

raiz = Path(__file__).resolve().parents[1]
grupos = {
    "Conversa, vozes e idiomas": "conversa banco_falas banco_en characters falas fala papo ouvido ouvido_lista idioma idioma_en idioma_en_falas dialogos bicho_fala bocas ordens",
    "Mãos, armas, corpo e câmera": "arma_mao pegada toon poses movimentos pernas orbit_cam gestos_mesa arena_arma arena_armas arena_jogador arena_outro",
    "Conexão e voz online": "net rede_salao relogio_rede voice_out voice_codec sala chat",
    "Pavio Curto": "pavio_main pavio_game regras usos mira algema porao",
    "Noite dos Ossos": "arena_main arena_ondas ondas_regras arena_mapa_ossos arena_osso arena_ossada arena_tabuas ondas_tela",
    "Telas, menus e celular": "hud ui_theme options_menu main_menu arena_tela celular cel_fora cel_camera",
    "Salão e som": "lobby lobby_npc mapa_salao sfx musica acustica",
}


def simples(texto):
    return unicodedata.normalize("NFKD", texto.lower()).encode("ascii", "ignore").decode()


arquivos = sorted((raiz / "poker/scripts").rglob("*.gd"))
busca = simples(" ".join(sys.argv[1:]))
linhas = ["# Onde mexer no POR-CARIA", "",
          "Use Ctrl+F para achar um arquivo. Para achar uma função, rode `python ferramentas/mapa_codigo.py resposta`. Sem argumentos o comando atualiza este índice.", "",
          "## Atalhos por assunto", ""]
for tema, nomes in grupos.items():
    links = []
    for nome in nomes.split():
        arquivo, = [p for p in arquivos if p.stem == nome]
        links.append(f"[{nome}]({arquivo.relative_to(raiz).as_posix()})")
    linhas.extend([f"**{tema}**", " · ".join(links), ""])
linhas.extend(["[Testes](poker/tests) · [Gravar falas](ferramentas/gravar_falas.py) · [Conferir OGG](ferramentas/conferir_vozes.py)", "",
               f"## Todos os {len(arquivos)} scripts do jogo", "",
               "Arquivo | Funções | Teste com o mesmo nome", "---|---:|---"])
for arquivo in sorted(arquivos, key=lambda p: p.stem):
    caminho = arquivo.relative_to(raiz).as_posix()
    funcoes = []
    for numero, linha in enumerate(arquivo.read_text(encoding="utf-8").splitlines(), 1):
        funcao = re.match(r"^(?:static )?func (\w+)\(", linha)
        if funcao:
            funcoes.append((numero, funcao[1]))
    if busca:
        if busca in simples(arquivo.stem):
            print(caminho)
        for numero, nome in funcoes:
            if busca in simples(nome):
                print(f"{caminho}:{numero}  {nome}")
    teste = f"poker/tests/{arquivo.stem}_teste.gd"
    link = f"[abrir]({teste})" if (raiz / teste).exists() else ""
    linhas.append(f"[{arquivo.stem}]({caminho}) | {len(funcoes)} | {link}|")
if not busca:
    (raiz / "MAPA_CODIGO.md").write_text("\n".join(linhas) + "\n", encoding="utf-8")
