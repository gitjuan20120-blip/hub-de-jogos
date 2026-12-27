# The Mind (Wolfgang Warsch) — Regras & Especificação de Automação

> Objetivo deste documento: Explicar as regras completas do jogo cooperativo The Mind (sincronia sem comunicação e jogo em tempo real sem turnos) e fornecer uma arquitetura lógica estruturada para que uma IA ou desenvolvedor crie uma versão digital automatizada. A automação deve gerenciar exclusivamente o baralho, a distribuição por nível, o controle de tempo real/ordem crescente, a validação imediata de erros, o uso da Estrela Ninja (Shuriken) e o sistema de vidas/recompensas, sem tomar decisões pelos jogadores.

---

## 1. Visão Geral do Jogo
- Jogadores: 2 a 12 (cooperativo).
- Duração média: ~15 minutos.
- Mecânica principal: Cooperativo em **tempo real** (não existem turnos), **comunicação zero** (não é permitido falar, gesticular ou dar dicas sobre os números da mão).
- Objetivo: Vencer todos os níveis juntos, jogando todas as cartas distribuídas no centro da mesa em **ordem estritamente crescente** (do menor para o maior número).

---

## 2. Composição Exata do Baralho (120 Cartas no Total)
- **Cartas de Número (100 cartas):** Numeradas de **1 a 100** (1 cópia de cada número).
- **Cartas de Nível (12 cartas):** Numeradas de **1 a 12** (mostram o nível atual e a recompensa ao vencê-lo).
- **Cartas de Vida (5 cartas):** Símbolo de coelho (representam as chances da equipe).
- **Cartas de Estrela Ninja / Shuriken (3 cartas):** Poder especial coletivo para descartar a menor carta de cada jogador.

---

## 3. Preparação (Setup) por Quantidade de Jogadores
A quantidade inicial de vidas, estrelas ninjas e níveis totais varia conforme o grupo:
- **2 jogadores:** **2 Vidas** | **1 Estrela Ninja** | **12 Níveis** para vencer.
- **3 jogadores:** **3 Vidas** | **1 Estrela Ninja** | **10 Níveis** para vencer.
- **4+ jogadores:** **4 Vidas** | **1 Estrela Ninja** | **8 Níveis** para vencer.

*Nota: Vidas extras e estrelas ninjas ganhas durante o jogo ficam em uma reserva comum ao lado da mesa. O limite máximo é de 5 vidas e 3 estrelas ninjas.*

---

## 4. Como Jogar

### A. Início do Nível (Sincronização)
1. Embaralhe todas as **100 cartas de número**.
2. Distribua uma quantidade de cartas igual ao **número do nível atual** para cada jogador (ex: Nível 1 = 1 carta por jogador; Nível 2 = 2 cartas; Nível 5 = 5 cartas).
3. Antes de começar, os jogadores devem colocar uma mão na mesa (no digital, clicar em um botão **"Pronto / Concentrar"**) para confirmar que estão sincronizados.

### B. Fluxo em Tempo Real (Sem Turnos)
- **Não há ordem de jogada.** Qualquer jogador pode jogar a sua **menor carta** da mão no centro da mesa a qualquer momento em que achar que chegou a hora.
- **Regra da Própria Mão:** Um jogador só pode jogar a **menor carta** que está atualmente em sua mão (não pode pular uma carta menor para jogar uma maior).
- **Comunicação Proibida:** É proibido falar números, fazer gestos ou dar qualquer pista sobre as cartas.

### C. Erros e Perda de Vida
Sempre que uma carta `X` é jogada na mesa, verifica-se imediatamente se algum jogador ainda possui na mão uma ou mais cartas **menores que `X`**:
1. O jogo **pausa imediatamente** (alerta sonoro/visual).
2. A equipe perde **1 Vida**.
3. Todos os jogadores que possuíam cartas menores que `X` **revelam e descartam** todas essas cartas menores (elas vão para o descarte e não precisam mais ser jogadas).
4. A carta `X` permanece no topo da pilha da mesa.
5. Se a equipe ainda tiver **1 ou mais Vidas**, os jogadores se reconcentram e continuam o nível de onde pararam.
6. Se as Vidas chegarem a **0**, a equipe **perde o jogo** imediatamente.

### D. Poder Especial: Estrela Ninja (Shuriken)
A qualquer momento durante um nível, qualquer jogador pode propor usar uma **Estrela Ninja** (no digital, apertar o botão **"Pedir Estrela"**):
1. O jogo pausa imediatamente para votação.
2. **Regra de Unanimidade:** Todos os jogadores devem concordar. Se apenas 1 jogador recusar, a estrela não é gasta e o jogo retoma.
3. Se todos aceitarem:
   - Gastar **1 Estrela Ninja**.
   - **Cada jogador** descarta automaticamente a sua **menor carta** da mão virada para cima (elas ficam visíveis para ajudar todos a se localizarem numericamente).
   - Se algum jogador não tiver mais cartas na mão, ele apenas não descarta nada.
   - O jogo retoma em seguida.

### E. Recompensas ao Vencer um Nível
Quando todas as cartas das mãos de todos os jogadores forem jogadas (ou descartadas), o nível é concluído! Antes de iniciar o próximo nível, a equipe recebe a recompensa indicada na carta do nível concluído:
- **Nível 2:** `+1 Estrela Ninja`
- **Nível 3:** `+1 Vida`
- **Nível 5:** `+1 Estrela Ninja`
- **Nível 6:** `+1 Vida`
- **Nível 8:** `+1 Estrela Ninja`
- **Nível 9:** `+1 Vida`
- *(Os níveis 1, 4, 7, 10, 11 e 12 não concedem recompensa).*
- **Atenção ao Limite:** A equipe nunca pode ultrapassar **5 Vidas** ou **3 Estrelas Ninjas**.

### F. Fim de Jogo
- **Vitória:** Completar o último nível da partida (12 para 2j, 10 para 3j, 8 para 4j) com pelo menos 1 vida restante.
- **Derrota:** Chegar a 0 vidas em qualquer momento.

---

## 5. Arquitetura de Automação (Instruções para a IA)

Ao implementar este jogo digitalmente, a IA/Engine deve atuar estritamente como **Juiz em Tempo Real e Gerenciador de Estado**. A engine não deve dar dicas de tempo nem jogar pelos jogadores.

### Modelo de Dados (Estado do Jogo)
{
  "currentLevel": 1,
  "maxLevel": 12,
  "lives": 2,
  "maxLives": 5,
  "shurikens": 1,
  "maxShurikens": 3,
  "tablePile": [],
  "discardPile": [],
  "players": [
    {
      "id": "p1",
      "hand": [14],
      "isReady": false,
      "shurikenVote": null
    }
  ],
  "phase": "SYNC_CHECK"
}

### Máquina de Estados (Fases do Tabuleiro)
A engine deve transitar entre estes estados em tempo real:

1. SETUP:
   - Definir `lives`, `shurikens` e `maxLevel` conforme `players.length`:
     - 2 jogadores: `lives=2, shurikens=1, maxLevel=12`.
     - 3 jogadores: `lives=3, shurikens=1, maxLevel=10`.
     - 4 jogadores: `lives=4, shurikens=1, maxLevel=8`.
   - Definir `currentLevel = 1` e ir para `DEAL_LEVEL`.

2. DEAL_LEVEL:
   - Gerar array com inteiros de `1` a `100` e embaralhar.
   - Esvaziar `tablePile` e `discardPile`.
   - Para cada jogador: distribuir exatamente `currentLevel` cartas e ordenar `hand` em ordem crescente (facilitando a visualização sem dar vantagem).
   - Resetar `isReady = false` para todos e ir para `SYNC_CHECK`.

3. SYNC_CHECK (Concentração):
   - Aguardar que **todos** os jogadores com cartas na mão enviem `SET_READY(true)`.
   - Assim que todos estiverem prontos, transitar para `REALTIME_PLAY`.

4. REALTIME_PLAY (Sem Turnos):
   - Aceitar **concorrentemente** dois tipos de eventos de qualquer jogador:
     - **`PLAY_LOWEST_CARD(playerId)`**:
       - Validar se o jogador tem cartas na mão. Usar **lock/mutex** para processar uma jogada por vez em caso de cliques simultâneos.
       - Remover `card = player.hand.shift()` (sempre a menor carta da mão do jogador) e adicionar ao topo de `tablePile`.
       - **Verificação de Erro Imediata:**
         - Procurar em todas as mãos (`players`) por quaisquer cartas `< card`.
         - Se encontrar pelo menos 1 carta menor:
           - Decrementar `lives--`.
           - Remover todas as cartas `< card` de todos os jogadores e movê-las para `discardPile` (exibindo alerta visual para o grupo).
           - Se `lives === 0`, acionar `GAME_OVER` (`DEFEAT`).
           - Caso contrário, voltar para `SYNC_CHECK` (resetar `isReady = false`).
       - **Verificação de Fim de Nível:**
         - Se a soma de `hand.length` de todos os jogadores for `0`, acionar `LEVEL_CLEAR`.
     - **`REQUEST_SHURIKEN(playerId)`**:
       - Só permitir se `shurikens > 0`.
       - Pausar imediatamente e transitar para `SHURIKEN_VOTE`.

5. SHURIKEN_VOTE:
   - Definir `shurikenVote = true` para quem solicitou e `null` para os demais.
   - Aguardar resposta (`true` ou `false`) de todos os jogadores:
     - Se qualquer jogador votar `false`: cancelar o uso, limpar votos e voltar para `SYNC_CHECK`.
     - Se todos votarem `true`:
       - Decrementar `shurikens--`.
       - Para cada jogador com `hand.length > 0`: remover `player.hand.shift()` e mover para `discardPile` (deixar visível no log da partida).
       - Se todas as mãos ficarem vazias após o descarte, acionar `LEVEL_CLEAR`.
       - Caso contrário, voltar para `SYNC_CHECK`.

6. LEVEL_CLEAR:
   - Se `currentLevel === maxLevel`, acionar `GAME_OVER` (`VICTORY`).
   - Aplicar recompensa de nível (respeitando limites `maxLives=5` e `maxShurikens=3`):
     - Se `currentLevel` for `2`, `5` ou `8`: `shurikens = Math.min(shurikens + 1, 3)`.
     - Se `currentLevel` for `3`, `6` ou `9`: `lives = Math.min(lives + 1, 5)`.
   - Incrementar `currentLevel++` e ir para `DEAL_LEVEL`.

7. GAME_OVER:
   - Exibir resultado final (`VICTORY` ou `DEFEAT`), o nível alcançado e o histórico de cartas da última rodada.