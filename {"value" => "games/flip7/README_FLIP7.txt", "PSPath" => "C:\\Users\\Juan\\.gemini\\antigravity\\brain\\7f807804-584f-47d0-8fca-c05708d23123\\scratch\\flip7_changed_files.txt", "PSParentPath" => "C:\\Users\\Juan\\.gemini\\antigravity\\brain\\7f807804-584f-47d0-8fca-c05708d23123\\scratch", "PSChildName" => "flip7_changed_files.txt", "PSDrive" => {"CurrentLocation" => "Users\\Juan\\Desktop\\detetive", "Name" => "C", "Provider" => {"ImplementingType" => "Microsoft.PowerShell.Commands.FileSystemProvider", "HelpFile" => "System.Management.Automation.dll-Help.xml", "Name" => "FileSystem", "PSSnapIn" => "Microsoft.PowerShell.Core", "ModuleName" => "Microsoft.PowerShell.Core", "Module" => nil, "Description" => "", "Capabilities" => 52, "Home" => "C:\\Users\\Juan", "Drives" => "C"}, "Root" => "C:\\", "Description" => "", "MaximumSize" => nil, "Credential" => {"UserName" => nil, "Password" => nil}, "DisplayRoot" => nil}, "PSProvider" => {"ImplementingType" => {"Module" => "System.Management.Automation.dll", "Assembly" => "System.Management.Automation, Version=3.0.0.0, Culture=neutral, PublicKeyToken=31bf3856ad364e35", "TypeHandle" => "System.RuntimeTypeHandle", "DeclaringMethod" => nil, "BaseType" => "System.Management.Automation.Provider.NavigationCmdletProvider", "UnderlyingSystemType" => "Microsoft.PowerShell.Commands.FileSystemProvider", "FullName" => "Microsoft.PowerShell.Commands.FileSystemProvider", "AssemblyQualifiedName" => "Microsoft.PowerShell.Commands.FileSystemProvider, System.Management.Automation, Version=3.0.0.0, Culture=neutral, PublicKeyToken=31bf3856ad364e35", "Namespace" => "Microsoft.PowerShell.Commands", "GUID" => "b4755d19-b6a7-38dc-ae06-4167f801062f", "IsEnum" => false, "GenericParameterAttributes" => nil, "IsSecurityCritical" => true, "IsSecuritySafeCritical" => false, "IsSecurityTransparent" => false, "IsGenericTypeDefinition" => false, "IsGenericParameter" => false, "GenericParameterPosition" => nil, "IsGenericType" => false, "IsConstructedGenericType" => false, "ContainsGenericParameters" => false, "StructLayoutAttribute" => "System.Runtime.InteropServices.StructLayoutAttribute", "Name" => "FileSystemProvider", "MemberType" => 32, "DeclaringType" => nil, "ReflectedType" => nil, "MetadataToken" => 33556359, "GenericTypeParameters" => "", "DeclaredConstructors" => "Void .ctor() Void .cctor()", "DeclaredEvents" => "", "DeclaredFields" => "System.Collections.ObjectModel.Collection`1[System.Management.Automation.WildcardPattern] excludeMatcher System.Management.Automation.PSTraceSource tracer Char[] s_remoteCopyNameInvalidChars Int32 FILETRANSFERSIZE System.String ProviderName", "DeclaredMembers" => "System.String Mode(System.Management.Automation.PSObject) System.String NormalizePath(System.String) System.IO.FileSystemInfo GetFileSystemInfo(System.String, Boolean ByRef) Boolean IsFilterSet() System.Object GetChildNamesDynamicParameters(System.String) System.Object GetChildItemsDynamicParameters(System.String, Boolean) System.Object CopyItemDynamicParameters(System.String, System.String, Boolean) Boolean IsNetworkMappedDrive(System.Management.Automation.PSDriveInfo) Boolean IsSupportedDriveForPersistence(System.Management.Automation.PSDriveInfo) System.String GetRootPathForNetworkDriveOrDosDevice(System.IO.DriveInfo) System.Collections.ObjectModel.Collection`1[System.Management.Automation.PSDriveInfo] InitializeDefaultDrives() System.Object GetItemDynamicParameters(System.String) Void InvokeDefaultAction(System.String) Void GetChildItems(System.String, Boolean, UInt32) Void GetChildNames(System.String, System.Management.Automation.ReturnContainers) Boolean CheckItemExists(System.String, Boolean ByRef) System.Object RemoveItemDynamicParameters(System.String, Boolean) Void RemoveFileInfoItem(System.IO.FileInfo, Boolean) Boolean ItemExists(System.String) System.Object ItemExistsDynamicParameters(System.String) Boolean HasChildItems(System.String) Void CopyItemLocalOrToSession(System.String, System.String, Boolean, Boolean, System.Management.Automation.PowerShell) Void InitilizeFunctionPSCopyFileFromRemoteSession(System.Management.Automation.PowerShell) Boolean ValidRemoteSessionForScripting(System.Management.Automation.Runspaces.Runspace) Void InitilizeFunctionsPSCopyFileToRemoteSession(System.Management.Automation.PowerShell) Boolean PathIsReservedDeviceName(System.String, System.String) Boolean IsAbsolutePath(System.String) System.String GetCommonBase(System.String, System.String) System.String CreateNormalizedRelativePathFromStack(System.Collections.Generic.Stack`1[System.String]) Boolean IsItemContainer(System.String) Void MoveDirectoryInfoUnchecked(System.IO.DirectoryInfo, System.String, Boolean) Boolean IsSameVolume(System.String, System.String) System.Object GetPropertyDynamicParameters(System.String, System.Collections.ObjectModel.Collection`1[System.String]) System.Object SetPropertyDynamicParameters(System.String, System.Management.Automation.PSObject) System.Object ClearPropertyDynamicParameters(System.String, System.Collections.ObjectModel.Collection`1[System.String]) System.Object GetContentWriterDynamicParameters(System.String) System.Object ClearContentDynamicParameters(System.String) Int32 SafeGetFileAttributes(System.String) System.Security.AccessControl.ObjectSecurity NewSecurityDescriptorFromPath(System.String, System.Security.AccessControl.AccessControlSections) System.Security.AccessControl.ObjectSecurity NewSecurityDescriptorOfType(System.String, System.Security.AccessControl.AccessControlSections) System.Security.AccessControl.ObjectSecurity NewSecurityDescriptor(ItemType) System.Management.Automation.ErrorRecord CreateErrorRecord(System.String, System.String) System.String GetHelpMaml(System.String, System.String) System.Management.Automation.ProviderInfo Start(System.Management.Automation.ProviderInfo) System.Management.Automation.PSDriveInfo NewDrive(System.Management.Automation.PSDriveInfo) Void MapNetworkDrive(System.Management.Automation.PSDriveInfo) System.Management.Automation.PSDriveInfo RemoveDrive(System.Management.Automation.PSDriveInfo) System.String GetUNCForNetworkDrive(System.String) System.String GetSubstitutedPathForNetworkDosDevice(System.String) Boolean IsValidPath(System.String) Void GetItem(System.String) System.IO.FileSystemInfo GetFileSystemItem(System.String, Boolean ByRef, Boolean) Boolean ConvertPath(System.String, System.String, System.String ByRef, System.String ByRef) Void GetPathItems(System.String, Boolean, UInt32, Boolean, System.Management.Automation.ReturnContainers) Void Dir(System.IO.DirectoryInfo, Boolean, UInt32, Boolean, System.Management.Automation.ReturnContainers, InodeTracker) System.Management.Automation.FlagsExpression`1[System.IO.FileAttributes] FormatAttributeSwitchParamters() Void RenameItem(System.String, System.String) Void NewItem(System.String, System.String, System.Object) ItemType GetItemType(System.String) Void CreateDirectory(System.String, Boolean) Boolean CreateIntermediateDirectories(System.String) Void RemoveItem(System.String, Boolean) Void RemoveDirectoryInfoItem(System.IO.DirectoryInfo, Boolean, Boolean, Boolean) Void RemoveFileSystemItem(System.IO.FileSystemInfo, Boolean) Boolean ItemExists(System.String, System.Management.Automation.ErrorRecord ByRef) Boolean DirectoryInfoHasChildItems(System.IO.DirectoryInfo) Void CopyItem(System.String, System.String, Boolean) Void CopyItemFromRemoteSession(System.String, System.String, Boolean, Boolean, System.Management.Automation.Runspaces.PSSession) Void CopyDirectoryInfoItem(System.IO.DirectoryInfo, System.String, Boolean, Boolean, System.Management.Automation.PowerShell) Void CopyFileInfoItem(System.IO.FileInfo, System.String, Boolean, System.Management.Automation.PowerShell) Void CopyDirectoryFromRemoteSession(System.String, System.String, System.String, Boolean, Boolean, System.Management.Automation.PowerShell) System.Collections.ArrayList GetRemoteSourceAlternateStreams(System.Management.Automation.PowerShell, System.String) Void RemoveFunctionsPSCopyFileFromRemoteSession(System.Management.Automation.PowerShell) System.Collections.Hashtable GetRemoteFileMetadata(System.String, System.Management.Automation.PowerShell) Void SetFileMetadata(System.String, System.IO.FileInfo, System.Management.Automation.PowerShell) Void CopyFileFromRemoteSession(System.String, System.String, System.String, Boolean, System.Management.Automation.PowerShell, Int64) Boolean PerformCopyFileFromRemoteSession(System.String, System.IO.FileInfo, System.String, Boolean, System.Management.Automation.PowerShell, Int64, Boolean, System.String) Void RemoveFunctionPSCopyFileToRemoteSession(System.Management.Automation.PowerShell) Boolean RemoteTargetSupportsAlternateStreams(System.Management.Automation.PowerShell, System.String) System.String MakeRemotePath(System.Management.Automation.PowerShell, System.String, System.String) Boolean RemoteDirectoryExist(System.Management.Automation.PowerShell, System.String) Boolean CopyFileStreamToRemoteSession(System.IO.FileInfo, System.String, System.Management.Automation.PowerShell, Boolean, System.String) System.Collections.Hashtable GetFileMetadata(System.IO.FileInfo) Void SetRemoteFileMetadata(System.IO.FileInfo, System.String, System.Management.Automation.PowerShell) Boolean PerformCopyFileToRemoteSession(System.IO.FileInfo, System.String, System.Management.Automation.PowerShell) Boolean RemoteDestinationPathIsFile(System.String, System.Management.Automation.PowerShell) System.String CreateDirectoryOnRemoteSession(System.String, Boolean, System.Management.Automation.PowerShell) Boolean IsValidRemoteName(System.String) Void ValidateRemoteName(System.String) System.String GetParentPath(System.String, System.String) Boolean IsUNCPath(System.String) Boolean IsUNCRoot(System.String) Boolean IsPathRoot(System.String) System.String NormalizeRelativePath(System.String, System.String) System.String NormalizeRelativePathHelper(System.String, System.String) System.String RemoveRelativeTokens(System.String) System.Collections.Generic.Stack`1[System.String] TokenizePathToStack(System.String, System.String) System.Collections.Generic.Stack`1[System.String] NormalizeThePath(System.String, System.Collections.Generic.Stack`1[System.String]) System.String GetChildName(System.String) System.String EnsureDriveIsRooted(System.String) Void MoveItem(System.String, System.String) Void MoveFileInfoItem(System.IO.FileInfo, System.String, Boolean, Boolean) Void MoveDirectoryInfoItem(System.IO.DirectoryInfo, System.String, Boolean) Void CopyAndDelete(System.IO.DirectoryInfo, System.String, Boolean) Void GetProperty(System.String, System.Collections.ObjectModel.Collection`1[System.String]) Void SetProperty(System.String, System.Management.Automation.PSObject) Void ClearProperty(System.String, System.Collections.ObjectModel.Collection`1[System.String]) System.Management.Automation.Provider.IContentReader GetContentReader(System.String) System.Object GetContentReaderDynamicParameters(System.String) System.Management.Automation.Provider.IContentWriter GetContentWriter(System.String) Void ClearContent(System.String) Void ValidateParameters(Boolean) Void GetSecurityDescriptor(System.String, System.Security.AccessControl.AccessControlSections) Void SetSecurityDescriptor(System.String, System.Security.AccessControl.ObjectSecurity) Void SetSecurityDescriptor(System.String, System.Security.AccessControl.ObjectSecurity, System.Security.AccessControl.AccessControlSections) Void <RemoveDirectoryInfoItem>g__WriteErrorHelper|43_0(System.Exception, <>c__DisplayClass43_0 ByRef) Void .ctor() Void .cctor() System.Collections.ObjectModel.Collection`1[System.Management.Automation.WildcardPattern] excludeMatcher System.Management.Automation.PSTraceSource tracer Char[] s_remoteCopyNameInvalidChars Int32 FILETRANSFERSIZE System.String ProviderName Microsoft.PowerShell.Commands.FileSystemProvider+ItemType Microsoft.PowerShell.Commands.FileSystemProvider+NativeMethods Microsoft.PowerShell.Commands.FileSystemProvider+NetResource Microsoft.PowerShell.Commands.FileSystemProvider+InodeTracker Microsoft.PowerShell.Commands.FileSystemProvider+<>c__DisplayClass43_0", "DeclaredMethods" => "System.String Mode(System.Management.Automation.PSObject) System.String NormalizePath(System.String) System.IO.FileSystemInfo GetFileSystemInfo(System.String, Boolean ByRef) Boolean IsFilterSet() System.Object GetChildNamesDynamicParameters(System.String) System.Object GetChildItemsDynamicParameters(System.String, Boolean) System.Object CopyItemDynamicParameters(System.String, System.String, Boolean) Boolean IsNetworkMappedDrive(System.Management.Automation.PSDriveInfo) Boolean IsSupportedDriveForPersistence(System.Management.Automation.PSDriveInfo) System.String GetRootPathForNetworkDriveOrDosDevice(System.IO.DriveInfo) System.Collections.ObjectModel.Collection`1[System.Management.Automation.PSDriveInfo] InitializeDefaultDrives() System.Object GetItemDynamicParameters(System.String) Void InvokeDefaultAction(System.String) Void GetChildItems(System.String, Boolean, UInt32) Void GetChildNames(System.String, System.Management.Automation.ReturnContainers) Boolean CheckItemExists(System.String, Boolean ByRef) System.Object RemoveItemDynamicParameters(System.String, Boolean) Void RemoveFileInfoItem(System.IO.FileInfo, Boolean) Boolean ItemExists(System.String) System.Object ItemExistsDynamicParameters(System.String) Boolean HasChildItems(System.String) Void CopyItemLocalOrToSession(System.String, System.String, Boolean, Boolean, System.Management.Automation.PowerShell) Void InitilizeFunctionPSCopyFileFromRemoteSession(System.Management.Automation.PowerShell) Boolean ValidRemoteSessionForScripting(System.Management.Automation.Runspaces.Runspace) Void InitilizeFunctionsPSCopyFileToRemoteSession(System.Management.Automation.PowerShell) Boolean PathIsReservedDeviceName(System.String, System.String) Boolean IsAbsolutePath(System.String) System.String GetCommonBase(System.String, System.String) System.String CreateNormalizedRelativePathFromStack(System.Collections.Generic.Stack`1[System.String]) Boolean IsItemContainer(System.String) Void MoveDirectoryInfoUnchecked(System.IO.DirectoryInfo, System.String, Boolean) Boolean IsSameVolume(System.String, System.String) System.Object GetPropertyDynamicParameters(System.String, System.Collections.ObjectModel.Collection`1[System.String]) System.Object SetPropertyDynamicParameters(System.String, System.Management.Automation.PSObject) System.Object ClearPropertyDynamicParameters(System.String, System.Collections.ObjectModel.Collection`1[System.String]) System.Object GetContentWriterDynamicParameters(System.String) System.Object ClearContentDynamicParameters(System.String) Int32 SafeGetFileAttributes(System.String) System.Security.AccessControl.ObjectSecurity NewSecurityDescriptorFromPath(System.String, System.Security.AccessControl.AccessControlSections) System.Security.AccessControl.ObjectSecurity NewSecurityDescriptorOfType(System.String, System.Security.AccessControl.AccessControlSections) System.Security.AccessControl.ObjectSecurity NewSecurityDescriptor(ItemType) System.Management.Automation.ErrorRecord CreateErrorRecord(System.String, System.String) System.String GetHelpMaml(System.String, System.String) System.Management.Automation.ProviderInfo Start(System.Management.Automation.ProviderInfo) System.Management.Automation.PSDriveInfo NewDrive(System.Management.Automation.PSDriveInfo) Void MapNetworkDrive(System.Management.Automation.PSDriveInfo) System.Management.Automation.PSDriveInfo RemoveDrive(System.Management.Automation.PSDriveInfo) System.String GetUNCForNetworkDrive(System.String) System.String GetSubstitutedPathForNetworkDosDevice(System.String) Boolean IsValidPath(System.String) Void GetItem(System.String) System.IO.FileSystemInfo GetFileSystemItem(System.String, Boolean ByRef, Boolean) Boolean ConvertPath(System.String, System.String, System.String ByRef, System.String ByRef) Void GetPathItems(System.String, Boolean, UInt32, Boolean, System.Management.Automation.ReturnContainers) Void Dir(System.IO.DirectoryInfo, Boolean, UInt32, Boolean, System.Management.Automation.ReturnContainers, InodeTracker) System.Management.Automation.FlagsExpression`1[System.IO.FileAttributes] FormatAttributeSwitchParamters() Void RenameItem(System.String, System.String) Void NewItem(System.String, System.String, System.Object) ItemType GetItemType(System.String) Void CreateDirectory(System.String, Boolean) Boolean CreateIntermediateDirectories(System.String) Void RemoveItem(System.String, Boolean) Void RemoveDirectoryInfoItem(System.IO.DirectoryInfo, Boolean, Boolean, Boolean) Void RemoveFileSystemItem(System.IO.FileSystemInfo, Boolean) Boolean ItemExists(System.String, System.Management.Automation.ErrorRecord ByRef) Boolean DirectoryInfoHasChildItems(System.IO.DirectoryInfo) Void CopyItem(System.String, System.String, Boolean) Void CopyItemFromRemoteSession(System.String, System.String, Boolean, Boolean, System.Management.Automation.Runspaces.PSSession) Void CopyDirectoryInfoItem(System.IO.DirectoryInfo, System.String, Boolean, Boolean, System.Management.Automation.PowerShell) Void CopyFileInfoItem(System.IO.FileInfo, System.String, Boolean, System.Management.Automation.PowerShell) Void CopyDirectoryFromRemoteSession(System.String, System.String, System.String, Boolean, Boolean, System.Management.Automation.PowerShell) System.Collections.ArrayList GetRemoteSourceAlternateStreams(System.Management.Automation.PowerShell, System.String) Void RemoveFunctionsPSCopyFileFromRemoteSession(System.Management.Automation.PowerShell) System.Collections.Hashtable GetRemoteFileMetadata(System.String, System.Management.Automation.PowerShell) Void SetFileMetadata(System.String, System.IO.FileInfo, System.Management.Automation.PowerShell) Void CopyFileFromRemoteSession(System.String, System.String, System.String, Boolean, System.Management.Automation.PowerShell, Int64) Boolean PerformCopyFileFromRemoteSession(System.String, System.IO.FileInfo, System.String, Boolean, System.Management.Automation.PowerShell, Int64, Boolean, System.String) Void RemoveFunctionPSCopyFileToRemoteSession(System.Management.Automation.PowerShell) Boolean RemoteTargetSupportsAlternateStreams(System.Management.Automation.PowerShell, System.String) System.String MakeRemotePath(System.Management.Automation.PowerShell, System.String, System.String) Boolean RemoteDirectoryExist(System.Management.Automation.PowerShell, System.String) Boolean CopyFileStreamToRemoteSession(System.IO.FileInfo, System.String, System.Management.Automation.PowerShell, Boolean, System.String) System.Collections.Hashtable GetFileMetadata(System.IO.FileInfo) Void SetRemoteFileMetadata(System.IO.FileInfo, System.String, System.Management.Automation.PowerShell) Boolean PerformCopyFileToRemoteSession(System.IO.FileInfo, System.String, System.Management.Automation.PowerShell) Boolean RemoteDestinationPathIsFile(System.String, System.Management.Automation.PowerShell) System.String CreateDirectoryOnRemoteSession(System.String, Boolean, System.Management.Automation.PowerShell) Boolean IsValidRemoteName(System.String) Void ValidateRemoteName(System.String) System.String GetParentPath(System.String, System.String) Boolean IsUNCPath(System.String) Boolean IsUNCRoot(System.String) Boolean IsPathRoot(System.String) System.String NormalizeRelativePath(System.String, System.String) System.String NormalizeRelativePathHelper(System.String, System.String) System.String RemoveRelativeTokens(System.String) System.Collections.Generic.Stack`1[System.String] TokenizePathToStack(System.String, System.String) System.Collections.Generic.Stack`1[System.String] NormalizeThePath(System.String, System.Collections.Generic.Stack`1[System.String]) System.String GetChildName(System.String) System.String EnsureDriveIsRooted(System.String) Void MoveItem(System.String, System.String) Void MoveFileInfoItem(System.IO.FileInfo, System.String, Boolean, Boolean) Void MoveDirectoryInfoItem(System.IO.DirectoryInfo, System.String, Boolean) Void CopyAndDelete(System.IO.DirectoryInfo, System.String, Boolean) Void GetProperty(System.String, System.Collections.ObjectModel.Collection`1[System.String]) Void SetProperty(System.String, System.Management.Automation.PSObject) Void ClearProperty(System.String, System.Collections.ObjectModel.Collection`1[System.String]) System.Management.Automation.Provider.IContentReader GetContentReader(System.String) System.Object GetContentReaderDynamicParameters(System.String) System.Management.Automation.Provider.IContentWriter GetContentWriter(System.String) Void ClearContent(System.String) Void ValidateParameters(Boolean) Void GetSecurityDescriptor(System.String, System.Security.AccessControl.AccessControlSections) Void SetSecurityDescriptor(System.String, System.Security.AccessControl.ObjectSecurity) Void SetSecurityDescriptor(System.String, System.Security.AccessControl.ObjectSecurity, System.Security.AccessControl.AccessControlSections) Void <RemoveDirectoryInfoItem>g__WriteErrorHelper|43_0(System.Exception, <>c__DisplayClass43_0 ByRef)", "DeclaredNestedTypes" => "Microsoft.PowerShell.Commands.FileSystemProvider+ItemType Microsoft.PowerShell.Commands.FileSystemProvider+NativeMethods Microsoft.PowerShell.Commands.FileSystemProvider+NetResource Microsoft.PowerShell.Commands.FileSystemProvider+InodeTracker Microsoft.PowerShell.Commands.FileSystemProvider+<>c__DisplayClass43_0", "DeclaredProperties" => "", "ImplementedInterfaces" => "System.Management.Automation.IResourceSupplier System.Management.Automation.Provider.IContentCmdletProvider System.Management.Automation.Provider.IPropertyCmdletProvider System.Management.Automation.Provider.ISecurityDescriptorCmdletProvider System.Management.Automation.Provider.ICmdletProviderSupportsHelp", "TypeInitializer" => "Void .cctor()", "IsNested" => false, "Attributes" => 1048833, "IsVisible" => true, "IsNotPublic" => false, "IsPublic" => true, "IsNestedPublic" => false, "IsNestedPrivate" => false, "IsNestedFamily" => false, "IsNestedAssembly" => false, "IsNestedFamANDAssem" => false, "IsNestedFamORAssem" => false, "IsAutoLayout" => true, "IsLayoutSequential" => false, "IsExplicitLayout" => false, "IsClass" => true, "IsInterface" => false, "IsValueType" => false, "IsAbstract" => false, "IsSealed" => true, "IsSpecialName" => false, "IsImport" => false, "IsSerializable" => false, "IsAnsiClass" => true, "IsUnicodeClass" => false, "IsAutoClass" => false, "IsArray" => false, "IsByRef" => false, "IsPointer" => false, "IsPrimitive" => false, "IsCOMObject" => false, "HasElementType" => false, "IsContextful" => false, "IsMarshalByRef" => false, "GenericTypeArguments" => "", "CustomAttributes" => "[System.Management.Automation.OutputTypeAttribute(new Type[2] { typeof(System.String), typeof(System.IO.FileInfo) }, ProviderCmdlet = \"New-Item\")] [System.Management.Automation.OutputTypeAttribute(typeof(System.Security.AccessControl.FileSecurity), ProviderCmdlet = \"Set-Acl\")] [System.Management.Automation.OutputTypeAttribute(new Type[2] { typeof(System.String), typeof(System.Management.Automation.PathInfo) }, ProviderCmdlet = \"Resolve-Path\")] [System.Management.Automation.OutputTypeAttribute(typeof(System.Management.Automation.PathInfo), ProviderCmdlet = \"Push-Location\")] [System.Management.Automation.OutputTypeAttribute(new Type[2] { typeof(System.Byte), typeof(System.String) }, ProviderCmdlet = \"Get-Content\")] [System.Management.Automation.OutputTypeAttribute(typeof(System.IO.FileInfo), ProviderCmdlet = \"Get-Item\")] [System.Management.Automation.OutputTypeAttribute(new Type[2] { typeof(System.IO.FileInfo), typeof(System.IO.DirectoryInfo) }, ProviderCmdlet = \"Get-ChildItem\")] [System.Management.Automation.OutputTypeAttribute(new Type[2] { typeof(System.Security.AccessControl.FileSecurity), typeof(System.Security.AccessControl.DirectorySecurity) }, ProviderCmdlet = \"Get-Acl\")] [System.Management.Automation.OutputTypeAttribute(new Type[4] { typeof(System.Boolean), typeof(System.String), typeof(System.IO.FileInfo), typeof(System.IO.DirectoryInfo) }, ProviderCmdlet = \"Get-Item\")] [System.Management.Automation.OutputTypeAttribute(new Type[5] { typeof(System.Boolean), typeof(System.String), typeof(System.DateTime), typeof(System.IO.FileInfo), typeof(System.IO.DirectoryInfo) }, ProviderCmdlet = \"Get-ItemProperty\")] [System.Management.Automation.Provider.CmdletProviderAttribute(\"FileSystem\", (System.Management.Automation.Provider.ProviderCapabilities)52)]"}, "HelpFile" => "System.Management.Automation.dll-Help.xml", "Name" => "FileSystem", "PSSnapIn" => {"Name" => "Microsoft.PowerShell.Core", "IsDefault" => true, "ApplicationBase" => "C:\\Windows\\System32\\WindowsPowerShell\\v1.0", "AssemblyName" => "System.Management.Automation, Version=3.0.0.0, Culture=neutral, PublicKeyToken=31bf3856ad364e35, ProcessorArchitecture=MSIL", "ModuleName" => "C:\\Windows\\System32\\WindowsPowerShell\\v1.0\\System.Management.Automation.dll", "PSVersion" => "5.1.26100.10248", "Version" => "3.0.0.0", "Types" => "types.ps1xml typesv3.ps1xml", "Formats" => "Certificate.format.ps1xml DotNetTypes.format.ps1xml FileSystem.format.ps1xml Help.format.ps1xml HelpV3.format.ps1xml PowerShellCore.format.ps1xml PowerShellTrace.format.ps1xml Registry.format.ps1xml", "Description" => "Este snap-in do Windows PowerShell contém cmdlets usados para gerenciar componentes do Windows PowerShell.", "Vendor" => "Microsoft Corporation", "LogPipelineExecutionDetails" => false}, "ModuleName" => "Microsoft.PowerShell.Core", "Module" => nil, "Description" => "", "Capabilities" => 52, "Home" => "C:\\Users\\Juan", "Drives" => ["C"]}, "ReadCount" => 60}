# Flip 7 (Eric Olsen) — Regras & Especificação de Automação

> Objetivo deste documento: Explicar as regras completas do jogo de cartas Flip 7 (mecânica de forçar a sorte / push-your-luck) e fornecer uma arquitetura lógica estruturada para que uma IA ou desenvolvedor crie uma versão digital automatizada. A automação deve gerenciar exclusivamente o baralho, a distribuição de cartas, a detecção de estouro (bust), a resolução de efeitos de ação e a pontuação, sem tomar decisões estratégicas pelos jogadores.

---

## 1. Visão Geral do Jogo
- Jogadores: 3 ou mais (ideal de 3 a 18 com 1 baralho; acima de 18, recomenda-se adicionar um segundo baralho).
- Duração média: ~20 minutos.
- Mecânica principal: Forçar a sorte (Push-Your-Luck).
- Objetivo: Ser o jogador com a maior pontuação ao final da rodada em que alguém atingir 200 pontos ou mais.

---

## 2. Composição Exata do Baralho (94 Cartas no Total)

### A. Cartas de Número (79 cartas)
Quanto maior o número, mais cópias dele existem no baralho (o 0 é exceção e possui 1 cópia):
- Valor 12: 12 cópias
- Valor 11: 11 cópias
- Valor 10: 10 cópias
- Valor 9: 9 cópias
- Valor 8: 8 cópias
- Valor 7: 7 cópias
- Valor 6: 6 cópias
- Valor 5: 5 cópias
- Valor 4: 4 cópias
- Valor 3: 3 cópias
- Valor 2: 2 cópias
- Valor 1: 1 cópia
- Valor 0: 1 cópia (não soma pontos, mas conta como uma carta de número para completar o Flip 7).

### B. Cartas Modificadoras de Pontuação (6 cartas)
- +2: 1 cópia
- +4: 1 cópia
- +6: 1 cópia
- +8: 1 cópia
- +10: 1 cópia
- x2 (Dobra a soma das cartas de número): 1 cópia

### C. Cartas de Ação (9 cartas)
- Freeze (Congelar): 3 cópias
- Flip Three (Virar Três): 3 cópias
- Second Chance (Segunda Chance): 3 cópias

---

## 3. Como Jogar

### A. Preparação (Setup) e Distribuição Inicial
1. Embaralhe todas as 94 cartas em um único monte de compras.
2. Escolha o primeiro Distribuidor (Dealer). Ele também joga normalmente.
3. Em sentido horário (começando pela esquerda do Distribuidor), distribua 1 carta virada para cima para cada jogador (incluindo o Distribuidor).
4. Se uma Carta de Ação aparecer durante essa distribuição inicial, pause a distribuição imediatamente para resolver o efeito dela. Depois, continue distribuindo até todos receberem sua carta inicial.

### B. Fluxo do Turno (Hit ou Stay)
Na sua vez, cada jogador ativo escolhe uma das duas opções:
1. Hit (Comprar/Virar): Recebe 1 nova carta do topo do baralho virada para cima.
   - Se for uma Carta de Número e ela já existir na sua fileira, você ESTOUROU (Bust): sai da rodada imediatamente e marca 0 pontos nela (a menos que tenha uma carta Second Chance).
   - Se for uma Carta Modificadora, ela é colocada acima das suas cartas de número. Você nunca estoura com modificadores.
   - Se for uma Carta de Ação, ela é resolvida imediatamente.
2. Stay (Parar): Você sai da rodada voluntariamente e garante (trava) os pontos das cartas que já estão à sua frente.

### C. Regras das Cartas de Ação
- Freeze (Congelar): Quem compra escolhe qualquer jogador ativo (incluindo a si mesmo). O alvo é congelado imediatamente, sai da rodada e garante os pontos que já tem na mesa.
- Flip Three (Virar Três): Quem compra escolhe qualquer jogador ativo (incluindo a si mesmo). O alvo deve virar as próximas 3 cartas do baralho, uma de cada vez:
  - Se o alvo estourar antes da 3ª carta, para imediatamente (a menos que use uma Second Chance).
  - Se o alvo completar 7 números diferentes (Flip 7) antes da 3ª carta, a rodada acaba imediatamente para todos.
  - Se uma carta Second Chance sair no meio das 3, ela pode ser mantida e usada na hora para salvar de um estouro.
  - Se outra carta Freeze ou Flip Three sair no meio das 3, ela fica em espera até que as 3 cartas sejam viradas (e só é resolvida se o alvo não tiver estourado).
- Second Chance (Segunda Chance):
  - Funciona como um escudo. Se você comprar um número repetido, descarta automaticamente o número repetido + a Second Chance e continua na rodada.
  - Limite de 1 por jogador: Se você já tiver uma Second Chance e receber outra, é obrigado a entregá-la para outro jogador ativo que ainda não tenha uma. Se ninguém puder receber, ela é descartada.
  - Não protege contra a carta Freeze.
  - Se não for usada até o fim da rodada, é descartada.

### D. O Bônus "Flip 7"
- Se um jogador conseguir reunir exatamente 7 cartas de NÚMERO diferentes à sua frente (modificadores e ações não contam para as 7), ele realiza um **Flip 7**.
- A rodada termina IMEDIATAMENTE para todos os jogadores.
- Esse jogador recebe **+15 pontos de bônus**.

### E. Pontuação de Fim de Rodada (Ordem Exata de Cálculo)
A rodada termina quando todos os jogadores tiverem parado (Stay), sido congelados (Freeze), estourado (Bust) ou quando alguém fizer um Flip 7.
- Quem estourou (Bust): marca **0 pontos** na rodada.
- Quem NÃO estourou (Stay, Freeze ou ainda ativo no Flip 7):
  1. Soma o valor de todas as suas **Cartas de Número**.
  2. Se possuir a carta **x2**, multiplica essa soma por **2**. (Atenção: o x2 NÃO dobra as cartas de "+ pontos" nem o bônus de 15 do Flip 7).
  3. Soma os valores das cartas **+2, +4, +6, +8, +10** que possuir.
  4. Se tiver completado o **Flip 7**, soma **+15 pontos**.

### F. Nova Rodada e Fim de Jogo
- O papel de Distribuidor passa para o jogador à esquerda.
- Todas as cartas da mesa vão para a pilha de descarte (se o baralho de compras acabar, embaralhe o descarte para formar um novo monte).
- Se um ou mais jogadores atingirem **200 pontos ou mais** ao final da rodada, o jogo termina imediatamente e vence quem tiver a maior pontuação total.

---

## 4. Arquitetura de Automação (Instruções para a IA)

Ao implementar este jogo digitalmente, a IA/Engine deve atuar estritamente como Motor de Regras e Gerenciador de Estado. Nenhuma decisão (escolher Hit/Stay ou escolher o alvo de uma carta de Ação) deve ser tomada pela IA.

### Modelo de Dados (Estado do Jogo)
{
  "round": 1,
  "targetScore": 200,
  "dealerIndex": 0,
  "currentPlayerIndex": 0,
  "deck": [],
  "discardPile": [],
  "players": [
    {
      "id": "p1",
      "totalScore": 0,
      "status": "ACTIVE",
      "numberCards": [],
      "modifierCards": [],
      "hasSecondChance": false,
      "flipThreeRemaining": 0
    }
  ],
  "pendingActionQueue": [],
  "phase": "INITIAL_DEAL"
}
- Valores possíveis para `player.status`: `"ACTIVE"`, `"STAYED"`, `"FROZEN"`, `"BUSTED"`.

### Máquina de Estados (Fases do Tabuleiro)
A engine deve transitar apenas entre estes estados, aguardando input humano sempre que houver escolha:

1. SETUP:
   - Gerar exatamente as 94 cartas conforme a Seção 2 (79 números, 6 modificadores, 9 ações).
   - Embaralhar `deck`, definir `dealerIndex = 0` e `round = 1`.

2. INITIAL_DEAL:
   - Em ordem horária a partir de `(dealerIndex + 1)`, comprar 1 carta para cada jogador.
   - Se a carta comprada for `ACTION`, pausar a distribuição e ir para `RESOLVE_ACTION`. Ao finalizar a ação, retomar a distribuição até todos terem recebido 1 carta inicial.
   - Após todos receberem, mudar para `PLAYER_TURN`.

3. PLAYER_TURN:
   - Localizar o próximo jogador com `status === "ACTIVE"`.
   - Se não houver nenhum jogador `ACTIVE`, ir para `ROUND_END`.
   - Expor ao jogador apenas as 2 ações legais: `HIT` ou `STAY`.
   - Se escolher `STAY`: definir `status = "STAYED"` e avançar para o próximo jogador ativo.
   - Se escolher `HIT`: executar `DRAW_CARD(currentPlayer)`.

4. DRAW_CARD(player):
   - Se `deck.length === 0`, embaralhar `discardPile` dentro de `deck`.
   - Comprar carta do topo e aplicar lógica conforme o tipo:
     - `MODIFIER`: adicionar a `player.modifierCards`.
     - `NUMBER`:
       - Verificar se já existe em `player.numberCards`:
         - Se SIM e `player.hasSecondChance === true`: descartar a Second Chance e o número repetido (`player.hasSecondChance = false`).
         - Se SIM e `player.hasSecondChance === false`: definir `player.status = "BUSTED"`.
         - Se NÃO: adicionar a `player.numberCards`. Se `player.numberCards.length === 7`, acionar `ROUND_END` (Flip 7!).
     - `ACTION`:
       - Se `player.flipThreeRemaining > 0` e a ação for `FREEZE` ou `FLIP_THREE`, enfileirar em `pendingActionQueue` (só resolver após o fim das 3 cartas).
       - Caso contrário, ir para `RESOLVE_ACTION`.

5. RESOLVE_ACTION (Aguarda escolha de alvo do jogador):
   - `FREEZE`: pausar e aguardar jogador escolher 1 alvo `ACTIVE`. Definir `target.status = "FROZEN"`.
   - `FLIP_THREE`: pausar e aguardar jogador escolher 1 alvo `ACTIVE`. Definir `target.flipThreeRemaining = 3` e executar um loop de `DRAW_CARD(target)` enquanto `flipThreeRemaining > 0` e o alvo continuar `ACTIVE` (e sem Flip 7). Ao final, resolver itens em `pendingActionQueue` caso o alvo não tenha estourado.
   - `SECOND_CHANCE`: se `target.hasSecondChance === false`, definir `true`. Se já possuir, pausar e obrigar a escolher outro jogador `ACTIVE` sem `Second Chance`; se não existir ninguém elegível, enviar para `discardPile`.

6. ROUND_END:
   - Para cada jogador:
     - Se `status !== "BUSTED"`:
       - `sumNumbers = sum(numberCards)`
       - `if (modifierCards.includes("x2")) sumNumbers *= 2`
       - `sumPlus = sum(modifierCards sem "x2")`
       - `bonusFlip7 = (numberCards.length === 7) ? 15 : 0`
       - `totalScore += (sumNumbers + sumPlus + bonusFlip7)`
     - Mover todas as cartas do jogador (`numberCards`, `modifierCards` e eventual `Second Chance`) para `discardPile`.
     - Resetar `status = "ACTIVE"`, `hasSecondChance = false`, `flipThreeRemaining = 0`.
   - Verificar condição de fim de jogo: se algum jogador tiver `totalScore >= 200`, ir para `GAME_OVER`.
   - Caso contrário, incrementar `round++`, avançar `dealerIndex = (dealerIndex + 1) % players.length` e voltar para `INITIAL_DEAL`.

7. GAME_OVER:
   - Exibir o placar final ordenado por `totalScore` decrescente.