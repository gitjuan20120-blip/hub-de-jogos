# SCOUT (Kei Kajino) — Regras & Especificação de Automação

> Objetivo deste documento: Explicar as regras completas do jogo de cartas SCOUT (mecânica de escalada de combinações / ladder climbing com mão fixa) e fornecer uma arquitetura lógica estruturada para que uma IA ou desenvolvedor crie uma versão digital automatizada. A automação deve gerenciar exclusivamente o baralho, a orientação das cartas, a validação de jogadas adjacentes, as fichas de bônus e a pontuação, sem tomar decisões estratégicas pelos jogadores.

---

## 1. Visão Geral do Jogo
- Jogadores: 2 a 5 (com regras especiais para 2 jogadores; ideal de 3 a 5).
- Duração média: ~15 minutos.
- Mecânica principal: Escalada de combinações (Ladder Climbing) com **proibição de reorganizar a mão**.
- Rodadas: O jogo tem exatamente o mesmo número de rodadas que o número de jogadores (ex: 4 jogadores = 4 rodadas).
- Objetivo: Acumular mais pontos ao final da última rodada (cartas capturadas + fichas de Scout - cartas restantes na mão).

---

## 2. Composição Exata do Baralho (45 Cartas de Dupla Face / Valores Duplos)

Cada carta possui **dois números** (um no topo e outro de ponta-cabeça na base). Apenas o número que está **voltado para cima** na mão do jogador é o valor ativo daquela carta.

O baralho contém todas as **45 combinações únicas** de pares de números entre **1 e 10** ($\binom{10}{2} = 45$):
- Pares com 1: `1/2`, `1/3`, `1/4`, `1/5`, `1/6`, `1/7`, `1/8`, `1/9`, `1/10` (9 cartas)
- Pares com 2: `2/3`, `2/4`, `2/5`, `2/6`, `2/7`, `2/8`, `2/9`, `2/10` (8 cartas)
- Pares com 3: `3/4`, `3/5`, `3/6`, `3/7`, `3/8`, `3/9`, `3/10` (7 cartas)
- Pares com 4: `4/5`, `4/6`, `4/7`, `4/8`, `4/9`, `4/10` (6 cartas)
- Pares com 5: `5/6`, `5/7`, `5/8`, `5/9`, `5/10` (5 cartas)
- Pares com 6: `6/7`, `6/8`, `6/9`, `6/10` (4 cartas)
- Pares com 7: `7/8`, `7/9`, `7/10` (3 cartas)
- Pares com 8: `8/9`, `8/10` (2 cartas)
- Pares com 9: `9/10` (1 carta)

### Preparação do Baralho por Quantidade de Jogadores
- **3 jogadores:** Remova todas as **9 cartas que contêm o número 10** (`1/10` a `9/10`). Restam **36 cartas** → **12 cartas** por jogador.
- **4 jogadores:** Remova apenas **1 carta**: a **`9/10`**. Restam **44 cartas** → **11 cartas** por jogador.
- **5 jogadores:** Use todas as **45 cartas** → **9 cartas** por jogador.
- **2 jogadores (modo variante):** Usa 44 cartas (remove a `9/10`), divide em 2 rodadas com 11 cartas cada por jogador e regras específicas de fichas Scout.

### Fichas do Jogo
- **Fichas de Scout (1 ponto cada):** Entregues ao dono da jogada atual sempre que outro jogador faz a ação *Scout*.
- **Ficha "Scout & Show" (1 por jogador por rodada):** Permite realizar um *Scout* seguido imediatamente de um *Show* no mesmo turno.

---

## 3. Como Jogar

### A. Preparação (Setup) e Regra de Ouro da Mão
1. Embaralhe as cartas mantendo-as em orientações aleatórias.
2. Distribua todas as cartas igualmente entre os jogadores.
3. **REGRA DE OURO:** Você **NÃO PODE reorganizar** a ordem das cartas na sua mão durante toda a rodada.
4. **Escolha Inicial de Orientação:** Antes do primeiro turno da rodada, cada jogador olha sua mão e pode optar por **girar a mão INTEIRA em 180 graus** (trocando os valores de cima pelos de baixo de todas as cartas de uma vez). Depois de decidido, a orientação da mão fica travada até o fim da rodada.

### B. Hierarquia de Combinações (Sets)
Um conjunto jogado (Show) deve ser composto por cartas **adjacentes** na sua mão e pode ser:
- **Carta Única:** 1 carta (ex: `7`).
- **Sequência (Run):** 2 ou mais cartas em ordem numérica consecutiva crescente ou decrescente (ex: `4-5-6` ou `6-5-4`).
- **Grupo / Iguais (Set of identical values):** 2 ou mais cartas com o mesmo número (ex: `3-3` ou `8-8-8`).

**Como vencer a jogada da mesa (da regra mais forte para a mais fraca):**
1. **Quantidade de cartas:** Um conjunto com **mais cartas** sempre vence um conjunto com menos cartas (ex: `1-2-3` vence `10-10`).
2. **Tipo de combinação (mesma quantidade):** **Iguais** sempre vencem **Sequência** (ex: `1-1-1` vence `8-9-10`).
3. **Valor numérico (mesma quantidade e mesmo tipo):** O conjunto de **maior valor** vence (em sequências, compara-se a maior carta; ex: `4-5-6` vence `3-4-5`).

### C. Ações no Turno
Se não houver cartas no centro da mesa, você é obrigado a fazer um **Show**. Caso já exista uma jogada na mesa, escolha UMA das 3 ações:

1. **SHOW (Apresentar / Bater a mesa):**
   - Jogue 1 ou mais cartas **adjacentes** da sua mão que formem uma combinação **mais forte** que a atual da mesa.
   - As cartas que estavam na mesa vão para a sua **pilha de pontos (capturadas)**, valendo +1 ponto cada no fim da rodada.
   - Suas novas cartas assumem o centro da mesa.

2. **SCOUT (Recrutar):**
   - Se você não puder ou não quiser fazer *Show*, escolha **uma das duas pontas** (a carta da esquerda OU a carta da direita) da combinação atual na mesa.
   - **Orientação:** Você pode colocar essa carta na sua mão com qualquer um dos dois valores voltado para cima.
   - **Posição:** Você pode inseri-la em **qualquer posição** da sua mão (não precisa ser nas pontas).
   - **Recompensa:** O dono da jogada que está na mesa recebe imediatamente **+1 ficha de Scout** (+1 ponto) do banco.
   - *Obs:* Se a jogada da mesa tinha apenas 1 carta e você a pegou, a mesa fica vazia e o próximo jogador joga livremente.

3. **SCOUT & SHOW (1x por rodada por jogador):**
   - Você gasta sua ficha especial *Scout & Show*.
   - Realiza a ação **SCOUT** (pega uma ponta da mesa, escolhe o lado e insere onde quiser na mão; o dono ganha +1 ficha de Scout).
   - No **mesmo turno**, realiza imediatamente um **SHOW** (a nova jogada precisa vencer as cartas que sobraram na mesa, se houver).

### D. Fim da Rodada e Pontuação
A rodada termina imediatamente quando uma das duas condições ocorrer:
1. **Mão vazia:** Um jogador joga sua última carta (fazendo um *Show*).
2. **Rodada trancada:** A vez volta para o jogador que fez a última jogada na mesa porque todos os outros jogadores escolheram apenas *Scout* (e ninguém bateu a jogada dele).

**Cálculo de Pontos da Rodada:**
- `+1 ponto` para cada **carta capturada** na sua pilha de pontos.
- `+1 ponto` para cada **ficha de Scout** recebida.
- `-1 ponto` para cada **carta restante na sua mão**.
  - *Exceção:* Se a rodada terminou porque ninguém bateu a jogada do jogador X (condição 2), o jogador X **NÃO perde pontos** pelas cartas que sobraram na mão dele!

O jogo termina ao final da rodada de número igual ao total de jogadores. Vence quem tiver a maior soma de pontos.

---

## 4. Arquitetura de Automação (Instruções para a IA)

Ao implementar este jogo digitalmente, a IA/Engine deve atuar estritamente como Motor de Regras e Gerenciador de Estado. Nenhuma decisão (girar a mão, quais cartas jogar, qual ponta pegar no Scout, onde inserir ou qual orientação usar) deve ser tomada pela IA.

### Modelo de Dados (Estado do Jogo)
{
  "round": 1,
  "maxRounds": 4,
  "currentPlayerIndex": 0,
  "table": {
    "ownerPlayerIndex": null,
    "cards": []
  },
  "players": [
    {
      "id": "p1",
      "totalScore": 0,
      "hand": [
        { "id": "c_3_7", "topValue": 3, "bottomValue": 7, "isFlipped": false }
      ],
      "capturedCards": [],
      "scoutTokens": 0,
      "hasScoutAndShowToken": true
    }
  ],
  "phase": "CHOOSE_INITIAL_ORIENTATION"
}

### Máquina de Estados (Fases do Tabuleiro)
A engine deve transitar apenas entre estes estados, aguardando input humano sempre que houver escolha:

1. SETUP:
   - Gerar as 45 cartas de dupla face com todos os pares únicos de 1 a 10.
   - Filtrar conforme `players.length`:
     - 3 jogadores: remover qualquer carta com `10`.
     - 4 jogadores: remover carta `9/10`.
     - 5 jogadores: manter todas as 45.
   - Embaralhar e distribuir igualmente. Randomizar `isFlipped` (true/false) para cada carta.
   - Resetar `hasScoutAndShowToken = true`, `scoutTokens = 0`, `capturedCards = []`.

2. CHOOSE_INITIAL_ORIENTATION:
   - Permitir que cada jogador visualize sua mão e escolha `KEEP` (manter) ou `FLIP_ALL` (inverter toda a lista `hand.reverse()` e inverter `isFlipped` de cada carta).
   - Quando todos confirmarem, travar a orientação e avançar para `PLAYER_TURN`.

3. PLAYER_TURN:
   - **Verificação de Fim de Rodada por Mesa Trancada:**
     - Se `table.ownerPlayerIndex === currentPlayerIndex` e `table.cards.length > 0`, acionar `ROUND_END` (com `protectedPlayerIndex = currentPlayerIndex`).
   - Expor as ações legais ao jogador da vez:
     - `SHOW`: permitido se existir pelo menos uma subsequência contígua na `hand` que vença `table.cards`.
     - `SCOUT`: permitido se `table.cards.length > 0`.
     - `SCOUT_AND_SHOW`: permitido se `table.cards.length > 0` e `hasScoutAndShowToken === true`.

4. VALIDAÇÃO DE COMBINAÇÃO (`isValidShow(selectedCards, tableCards)`):
   - **Regra de Adjacência:** verificar se os índices de `selectedCards` na `hand` do jogador são estritamente consecutivos (`i, i+1, i+2...`).
   - Extrair o valor ativo (`activeValue = isFlipped ? bottomValue : topValue`) de cada carta.
   - Determinar `type`:
     - Se tamanho == 1: `SINGLE`.
     - Se todos os valores são iguais: `SAME` (Iguais).
     - Se os valores ordenados ou na ordem da mão formam diferença absoluta de 1 entre vizinhos (crescente ou decrescente): `RUN` (Sequência).
     - Caso contrário: inválido.
   - Comparar contra `tableCards` (se `tableCards` não for vazio):
     - Se `selected.length > table.length`: válido.
     - Se `selected.length < table.length`: inválido.
     - Se tamanhos iguais:
       - `SAME` vence `RUN`.
       - Se mesmo tipo: `max(selectedValues) > max(tableValues)`.

5. EXECUÇÃO DAS AÇÕES:
   - **SHOW:** mover `table.cards` para `currentPlayer.capturedCards`, colocar `selectedCards` em `table.cards`, definir `table.ownerPlayerIndex = currentPlayerIndex`. Se `currentPlayer.hand.length === 0`, acionar `ROUND_END` imediatamente.
   - **SCOUT:** jogador escolhe `side` (`LEFT` ou `RIGHT` de `table.cards`), `insertIndex` (`0` até `hand.length`), e `flip` (`true` ou `false`). Remover carta da mesa, inserir em `hand[insertIndex]` com orientação escolhida, e incrementar `players[table.ownerPlayerIndex].scoutTokens++`.
   - **SCOUT_AND_SHOW:** definir `hasScoutAndShowToken = false`, executar lógica de `SCOUT` e manter `currentPlayerIndex` para executar imediatamente um `SHOW` obrigatório no mesmo turno.

6. ROUND_END:
   - Para cada jogador `i`:
     - `roundPoints = players[i].capturedCards.length + players[i].scoutTokens`.
     - Se `i !== protectedPlayerIndex`, subtrair `players[i].hand.length`.
     - `players[i].totalScore += roundPoints`.
   - Se `round === maxRounds`, ir para `GAME_OVER`.
   - Caso contrário, incrementar `round++` e reiniciar em `SETUP`.

7. GAME_OVER:
   - Exibir o placar final ordenado por `totalScore` decrescente.