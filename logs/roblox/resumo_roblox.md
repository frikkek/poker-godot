# Resumo do projeto — Poker Roblox

_Última atualização: 2026-12-13_

## Estado atual
Base do jogo iniciada: baralho e avaliador de mãos prontos e testados (21/21 testes OK). O place ainda não foi salvo: o usuário precisa salvar uma vez pelo menu do Studio.

## Estrutura no Studio
- `ReplicatedStorage.Poker.Cards` — cartas em código de 2 letras ("As", "Th", "2c"), valores 2..14, naipes c/d/h/s.
- `ServerScriptService.Poker.Deck` — baralho de 52 cartas, embaralhamento Fisher-Yates, draw/burn.
- `ServerScriptService.Poker.HandEvaluator` — 7 cartas → melhor de 5 (21 combinações); categoria 1..9 + vetor de desempate; `compare` lexicográfico; valida duplicadas/incompletas/inválidas.
- `ServerScriptService.Poker.HandEvaluatorTests` — checklist da seção 12 do PDF + exemplos A e C + baralho.

## Ambiente
- [x] Roblox Studio instalado (v0.750, com `StudioMCP.exe`)
- [x] MCP do Studio ativado ("Ativar o Studio como servidor MCP")
- [x] Conexão via `.mcp.json` do projeto (servidor `Roblox_Studio` → `%LOCALAPPDATA%\Roblox\mcp.bat`)
- [x] Place Baseplate aberto no Studio

## Decisões
- Modalidade: Texas Hold'em.
- Conexão com o Studio: MCP oficial embutido no Studio (o repositório `studio-rust-mcp-server` do GitHub foi descontinuado).
- Jogo só para teste pessoal no Studio, nunca publicar.
- Lógica no servidor; cliente só UI.
- Conta: pode usar a principal (MCP é ferramenta oficial; o risco é só o conteúdo publicado).

## Conformidade (decidido em 2026-12-13)
A seção 13 do PDF diz que o Roblox proíbe jogo de azar jogável mesmo simulado. **Decisão do usuário:** fazer o poker completo **apenas para teste pessoal no Studio, sem nunca publicar**.

Referências visuais e regras: ver `referencias/referencias.md`.

## Próximos passos
2. Turnos e apostas → pote e side pots.
3. Depois: mesa 3D e interface.
