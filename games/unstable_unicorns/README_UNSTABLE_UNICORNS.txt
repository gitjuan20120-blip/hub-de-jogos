# Unstable Unicorns (2ª Edição - Unstable Games) — Regras & Especificação de Automação

> Objetivo deste documento: Explicar as regras completas do jogo de cartas Unstable Unicorns (2ª Edição) e fornecer uma arquitetura lógica estruturada para que uma IA ou desenvolvedor crie uma versão digital automatizada. A automação deve gerenciar exclusivamente os baralhos (Principal e Berçário), a validação das 4 fases do turno, a pilha de resolução de "Relinchar" (Neigh), o limite de mão, os gatilhos de início de turno e a condição de vitória, sem tomar decisões estratégicas pelos jogadores.

---

## 1. Visão Geral do Jogo
- Jogadores: 2 a 8 jogadores.
- Duração média: 30 a 45 minutos.
- Idade recomendada: 8+.
- Mecânica principal: Coleção de conjuntos (Set Collection), gestão de mão e interação direta ("take that").
- Objetivo: Ser o primeiro jogador a reunir **7 Unicórnios** no seu Estábulo (ou **6 Unicórnios** em uma partida de 6 a 8 jogadores).

---

## 2. Componentes e Tipos de Cartas (135 Cartas no Total)

### Divisão dos Baralhos
- **Baralho do Berçário (Nursery Deck):** Contém **13 cartas de Unicórnio Bebê** (Baby Unicorns). Ficam separadas da pilha principal.
- **Baralho Principal (Draw Deck):** Contém **122 cartas** (Unicórnios Básicos, Unicórnios Mágicos, Mágicas, Melhorias, Desvantagens e Instantâneas).

### Os 6 Tipos de Cartas
1. **Unicórnio Bebê (Baby Unicorn):** Começam no Berçário. Cada jogador inicia com 1 no seu Estábulo. Se for sacrificado, destruído ou devolvido à mão, **ele sempre volta para o Berçário** (nunca vai para a mão ou descarte).
2. **Unicórnio Básico (Basic Unicorn):** Não possuem efeitos especiais, apenas contam para a vitória e servem de alvo/sacrifício.
3. **Unicórnio Mágico (Magical Unicorn):** Possuem efeitos que podem ser ativados ao entrar no Estábulo, no início do turno ou em condições específicas.
4. **Mágica (Magic):** Efeitos de uso único. Você joga no centro, resolve o efeito e envia imediatamente para a pilha de descarte.
5. **Melhoria (Upgrade):** Ficam no seu Estábulo (não contam como Unicórnios) e concedem efeitos positivos contínuos.
6. **Desvantagem (Downgrade):** Você joga no Estábulo de um oponente (não contam como Unicórnios) para aplicar penalidades contínuas a ele.
7. **Instantânea / Relinchar (Instant / Neigh):** Podem ser jogadas a **qualquer momento** (inclusive no turno do oponente) para cancelar outra carta que está sendo jogada.

---

## 3. Preparação (Setup)
1. Separe todos os **13 Unicórnios Bebês** no **Berçário (Nursery)**. Cada jogador escolhe ou recebe 1 Unicórnio Bebê e o coloca no seu **Estábulo (Stable)**.
2. Embaralhe o restante do baralho principal.
   - *(Ajuste para 2 jogadores: remova as cartas de Unicórnio Básico e quaisquer cartas que mencionem "escolher um jogador" específicas, ou use a regra oficial de 2 jogadores da 2ª edição).*
3. Distribua **5 cartas** para cada jogador.
4. Coloque o Baralho Principal no centro da mesa e deixe espaço para a **Pilha de Descarte** ao lado.
5. Define-se o jogador inicial (quem estiver vestindo as cores mais vibrantes ou por sorteio).

---

## 4. Fluxo do Turno (As 4 Fases Obrigatórias)

Todo jogador executa exatamente estas 4 fases na ordem:

### Fase 1: Início do Turno (Beginning of Turn)
- Ative qualquer efeito de carta no seu Estábulo que diga *"Se esta carta estiver no seu Estábulo no início do seu turno..."*.
- Se houver mais de um efeito, o jogador ativo escolhe a ordem de resolução.

### Fase 2: Fase de Compra (Draw Phase)
- Compre **1 carta** do topo do Baralho Principal e adicione à sua mão.

### Fase 3: Fase de Ação (Action Phase)
Você deve executar **UMA** das duas ações abaixo:
- **Jogar 1 carta** da sua mão (Unicórnio, Mágica, Melhoria ou Desvantagem).
  - *Atenção:* Jogar uma carta abre uma janela para outros jogadores usarem cartas **Relinchar (Neigh)**.
- **OU Comprar 1 carta** adicional do Baralho Principal.

### Fase 4: Fim do Turno (End of Turn)
- Verifique o **limite de mão (7 cartas)**. Se você tiver mais de 7 cartas na mão, descarte o excesso até ficar exatamente com 7.
- A vez passa para o jogador à esquerda (sentido horário).

---

## 5. Regras Especiais e Pilha de "Relinchar" (Neigh)

### Como funciona a Pilha de Cancelamento (Neigh Chain)
Sempre que um jogador tenta jogar uma carta da mão:
1. A carta entra em estado **PENDENTE** na mesa.
2. Qualquer outro jogador pode jogar uma carta **Relinchar (Neigh)** para tentar cancelá-la.
3. Outro jogador (inclusive quem jogou a carta original) pode jogar outro **Relinchar (Neigh)** *sobre o Relinchar* para cancelar o cancelamento (e assim por diante, em pilha/LIFO).
4. **Resolução (LIFO - Último a entrar, primeiro a resolver):**
   - Se a pilha tiver um número **ímpar** de cartas *Neigh*, a carta original é **cancelada** e vai para o Descarte.
   - Se a pilha tiver um número **par** de cartas *Neigh* (ou zero), a carta original é **executada** normalmente.
5. **Super Neigh:** Cancela uma carta e **não pode** ser cancelado por outros *Neigh*.

### Condição de Vitória e Fim de Jogo
- **2 a 5 jogadores:** Primeiro a ter **7 Unicórnios** no Estábulo.
- **6 a 8 jogadores:** Primeiro a ter **6 Unicórnios** no Estábulo.
- **Baralho Esgotado:** Se o Baralho Principal acabar durante a partida, o jogo termina imediatamente e vence quem tiver **mais Unicórnios** no Estábulo (em caso de empate, vence quem tiver a soma de letras nos nomes dos unicórnios no estábulo, conforme o manual).

---

## 6. Arquitetura de Automação (Instruções para a IA)

Ao implementar *Unstable Unicorns* digitalmente, a IA/Engine deve atuar estritamente como **Gerenciador de Estado e Juiz de Regras**. Nenhuma decisão (qual carta jogar, qual alvo escolher, se deve jogar *Neigh*, ou o que descartar/sacrificar) deve ser tomada pela IA.

### Modelo de Dados (Estado do Jogo)
```json
{
  "targetUnicornsToWin": 7,
  "activePlayerIndex": 0,
  "phase": "BEGINNING_OF_TURN",
  "nurseryDeck": [],
  "drawDeck": [],
  "discardPile": [],
  "neighStack": {
    "pendingPlay": null,
    "neighCards": [],
    "responsesReceived": []
  },
  "players": [
    {
      "id": "p1",
      "hand": [],
      "stable": {
        "unicorns": [],
        "upgrades": [],
        "downgrades": []
      }
    }
  ]
}
```

### Máquina de Estados (Fases do Tabuleiro)
1. **`SETUP`**:
   - Definir `targetUnicornsToWin = (players.length >= 6) ? 6 : 7`.
   - Mover 1 `Baby Unicorn` de `nurseryDeck` para `player.stable.unicorns` de cada jogador.
   - Embaralhar `drawDeck` e distribuir 5 cartas para cada `player.hand`.
   - Definir `activePlayerIndex = 0` e ir para `BEGINNING_OF_TURN`.

2. **`BEGINNING_OF_TURN`**:
   - Coletar todas as cartas em `activePlayer.stable` com gatilho `ON_TURN_START`.
   - Se houver mais de 1, pausar e pedir ao jogador que escolha a ordem.
   - Resolver efeitos e transitar para `DRAW_PHASE`.

3. **`DRAW_PHASE`**:
   - Verificar se `drawDeck.length === 0`. Se sim, ir para `GAME_OVER` (`DECK_EMPTY`).
   - Remover 1 carta de `drawDeck` e adicionar a `activePlayer.hand`.
   - Transitar para `ACTION_PHASE`.

4. **`ACTION_PHASE`**:
   - Expor duas opções ao jogador ativo:
     - `ACTION_DRAW`: comprar 1 carta (verificando `drawDeck.length === 0`) e ir para `END_OF_TURN`.
     - `ACTION_PLAY_CARD(cardId, targetId)`: colocar a carta em `neighStack.pendingPlay` e transitar para `NEIGH_WINDOW`.

5. **`NEIGH_WINDOW` (Pilha LIFO)**:
   - Notificar todos os jogadores (exceto o dono da última carta na pilha) que possuam cartas `INSTANT` (`Neigh` ou `Super Neigh`) na mão.
   - Aguardar resposta de todos (`PASS` ou `PLAY_NEIGH(cardId)`):
     - Se alguém jogar `Super Neigh`, encerrar a janela imediatamente e cancelar a carta anterior.
     - Se alguém jogar `Neigh`, adicionar a `neighStack.neighCards`, resetar `responsesReceived` e reabrir a janela.
     - Quando todos derem `PASS`, resolver a pilha:
       - `isCanceled = (neighStack.neighCards.length % 2 === 1)`.
       - Se `isCanceled`: mover `pendingPlay` e todos os `neighCards` para `discardPile`.
       - Se não cancelado: aplicar efeito da carta no `stable` ou `discardPile` (se for `MAGIC`).
   - **Verificação de Vitória:** após a carta entrar no Estábulo, checar se `player.stable.unicorns.length >= targetUnicornsToWin`. Se verdadeiro, acionar `GAME_OVER`.
   - Transitar para `END_OF_TURN`.

6. **`REGLA_BABY_UNICORN` (Gatilho Global de Movimento)**:
   - Interceptar qualquer evento de `DESTROY`, `SACRIFICE` ou `RETURN_TO_HAND` direcionado a um `Baby Unicorn`.
   - Redirecionar automaticamente o destino para `nurseryDeck` (nunca para `discardPile` ou `hand`).

7. **`END_OF_TURN`**:
   - Enquanto `activePlayer.hand.length > 7`, pausar e exigir que o jogador escolha cartas para mover para `discardPile`.
   - Avançar `activePlayerIndex = (activePlayerIndex + 1) % players.length` e retornar para `BEGINNING_OF_TURN`.

8. **`GAME_OVER`**:
   - Exibir o vencedor (quem atingiu `targetUnicornsToWin` ou quem tem mais unicórnios caso o `drawDeck` tenha acabado).