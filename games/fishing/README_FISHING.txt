# Fishing (Friedemann Friese) — Regras & Especificação de Automação

> Objetivo deste documento: Explicar as regras completas do jogo de cartas Fishing (vaza + construção de baralho) e fornecer uma arquitetura lógica estruturada para que uma IA ou desenvolvedor crie uma versão digital automatizada. A automação deve gerenciar exclusivamente o estado do tabuleiro, validação de jogadas, resolução de vazas, efeitos e pontuação, sem tomar decisões estratégicas pelos jogadores.

---

## 1. Visão Geral do Jogo
- Jogadores: 3 a 5.
- Duração: 8 rodadas.
- Mecânicas principais: Vaza (trick-taking) e Construção de Baralho (deck-building).
- Objetivo: Acumular mais pontos ao final da 8ª rodada. Cada carta capturada em uma vaza vale 1 ponto no fim da rodada e passa a compor o baralho pessoal do jogador para as rodadas seguintes.

---

## 2. Preparação (Setup)

### Baralho Inicial (40 cartas no total: 4 cores, valores de 1 a 10)
As cartas iniciais variam conforme o número de jogadores:
- 3 jogadores: Remova todas as cartas de valor 1 e 2, além das cartas 3 azul e 3 vermelha. Embaralhe as 30 cartas restantes e distribua 10 cartas para cada jogador.
- 4 jogadores: Remova todas as cartas de valor 1. Embaralhe as 36 cartas restantes e distribua 9 cartas para cada jogador.
- 5 jogadores: Use todas as 40 cartas. Embaralhe e distribua 8 cartas para cada jogador.

### Baralho do Oceano (Ocean Stack)
Um monte separado contendo cartas mais fortes e efeitos especiais que entram em jogo gradualmente quando os jogadores precisam completar suas mãos:
- Cartas de cor mais altas: Valores de 11 a 18 nas 4 cores (Azul, Roxo, Vermelho e Amarelo).
- Cartas de Trunfo (Verde): Valores de 1 a 16. Trunfos sempre vencem cartas de cores comuns.
- Cartas de valor "0": Não vencem a vaza, mas permitem capturar outra carta da mesa.
- Cartas de Boia (Buoys): Podem ser jogadas independentemente do naipe e ativam efeitos imediatos ou na próxima vaza.
- Cartas "-3 pontos": Existem 2 no baralho do Oceano.

---

## 3. Como Jogar

### A. Fluxo de uma Vaza (Trick)
1. Início: O jogador inicial joga uma carta qualquer da mão. Essa cor define o naipe puxado (led color).
2. Seguir o naipe: Em sentido horário, os demais jogadores devem jogar uma carta da mesma cor, se tiverem. Caso não tenham, podem descartar qualquer carta (incluindo um Trunfo verde, se disponível).
   - Exceção: Cartas de Boia podem ser jogadas livremente, ignorando a regra de seguir o naipe.
3. Vencedor da vaza:
   - Se houver Trunfos (verde) na mesa, vence o maior Trunfo (a menos que um efeito de Boia inverta a regra para a menor carta).
   - Se não houver Trunfos, vence a carta de maior valor da cor puxada.
   - Como os valores de cada cor são únicos, sempre há um único vencedor.
4. Captura: O vencedor coloca todas as cartas da vaza viradas para baixo em seu Pescador (Rede) e inicia a próxima vaza.

### B. Efeitos Especiais do Baralho do Oceano
- Valor "0": Quem joga um 0 não vence a vaza, mas escolhe 1 outra carta da vaza para colocar em seu Pescador antes do vencedor levar o restante. Se houver vários 0 na mesma vaza, as escolhas ocorrem na ordem em que foram jogados.
- "-3 pontos": Se o jogador capturar essa carta e colocá-la em seu Pescador, anota -3 pontos imediatamente. No final da rodada, ela ainda conta como +1 ponto como qualquer outra carta.
- Roubar todas as cartas: Uma Boia específica permite capturar todas as outras cartas da vaza para o seu Pescador. (Se um 0 for jogado depois dessa Boia na mesma vaza, o 0 captura a própria Boia).
- Passar 1 carta à esquerda: Todos os jogadores escolhem simultaneamente 1 carta da mão e passam para o jogador à esquerda.
- Efeitos "Para a próxima vaza" (Boias):
  - Jogar a 1ª carta: O jogador da Boia começa a próxima vaza no lugar do vencedor.
  - Definir a cor: Escolhe a cor (ou trunfo) que todos (inclusive ele) deverão seguir na próxima vaza.
  - Menor carta vence: Na próxima vaza, vence o menor valor (ou menor trunfo, se houver).
  - Nota: Se uma Boia "para a próxima vaza" for jogada na última vaza da rodada, seu efeito é perdido.

### C. Fim de Rodada e Transição (Deck-Building)
Quando todas as cartas da mão forem jogadas:
1. Pontuação: Cada jogador conta quantas cartas estão em seu Pescador e soma +1 ponto por carta ao seu placar total.
2. Transferência para o Barco (Estoque): Cada jogador embaralha suas cartas recém-capturadas e as coloca viradas para baixo ABAIXO das cartas antigas (caso ainda sobrem cartas no seu Barco).
3. Compra da nova mão: Para a rodada seguinte, cada jogador compra o número inicial de cartas (10 para 3j, 9 para 4j, 8 para 5j) do topo do seu próprio Barco.
4. Reposição pelo Oceano: Se o Barco do jogador esvaziar antes de completar a mão, ele compra as cartas que faltam do Baralho do Oceano.

### D. Fim de Jogo
- O jogo termina após a 8ª rodada.
- Exceção rara (Pesca Predatória / Overfishing): Se no início de uma rodada não houver cartas suficientes no Baralho do Oceano para que todos completem suas mãos, o jogo termina imediatamente.
- Em ambos os casos, vence quem tiver a maior pontuação.

---

## 4. Arquitetura de Automação (Instruções para a IA)

Ao implementar este jogo digitalmente, a IA/Engine deve atuar estritamente como Motor de Regras e Gerenciador de Estado. Nenhuma decisão (qual carta jogar, qual carta pegar com o 0, qual carta passar) deve ser tomada pela IA.

### Modelo de Dados (Estado do Jogo)
{
  "round": 1,
  "maxRounds": 8,
  "players": [
    {
      "id": "p1",
      "score": 0,
      "hand": [],
      "fisher_net": [],
      "boat_stock": []
    }
  ],
  "ocean_stack": [],
  "current_trick": {
    "lead_player_id": "p1",
    "led_color": null,
    "plays": [],
    "modifiers_for_this_trick": {
      "lowest_wins": false,
      "forced_color": null
    },
    "modifiers_for_next_trick": {
      "override_leader_id": null,
      "lowest_wins": false,
      "forced_color": null
    }
  },
  "phase": "TRICK_PLAY"
}

### Máquina de Estados (Fases do Tabuleiro)
A engine deve transitar apenas entre estes estados, aguardando input humano sempre que houver escolha:

1. SETUP:
   - Filtrar o baralho inicial conforme players.length (3, 4 ou 5).
   - Embaralhar e distribuir hand_size (10, 9 ou 8) para cada jogador.
   - Preparar o ocean_stack e definir round = 1.

2. TRICK_PLAY:
   - Calcular as cartas legais na mão do jogador da vez:
     - Se modifiers_for_this_trick.forced_color existir e for o 1º a jogar: exigir essa cor (se o jogador tiver).
     - Se led_color existir e o jogador tiver cartas dela: permitir apenas cartas da led_color + cartas do tipo BUOY (Boia).
     - Caso contrário: permitir qualquer carta da mão.
   - Bloquear qualquer tentativa de jogada ilegal pela UI/API.
   - Registrar a jogada em current_trick.plays.

3. TRICK_RESOLUTION (executada automaticamente quando todos jogarem):
   - Passo 1 (Efeitos imediatos / escolhas pendentes):
     - Verificar se há cartas 0 ou a Boia de "roubar tudo".
     - Ordená-las pela ordem em que foram jogadas.
     - Se houver carta 0, pausar o estado (WAITING_PLAYER_CHOICE) e solicitar ao dono da carta que escolha 1 carta da mesa para seu fisher_net.
   - Passo 2 (Definição do vencedor):
     - Ignorar cartas 0 e Boias sem valor numérico.
     - Se houver cartas GREEN (Trunfo), comparar apenas elas. Senão, comparar apenas cartas da led_color.
     - Se lowest_wins === true, selecionar o menor valor; caso contrário, o maior valor.
   - Passo 3 (Coleta e Penalidade):
     - Mover as cartas restantes da vaza para o fisher_net do vencedor (ou do dono da Boia de roubo).
     - Se qualquer carta com tag -3_POINTS entrar em um fisher_net, subtrair imediatamente 3 do score daquele jogador.
   - Passo 4 (Modificadores):
     - Se a vaza ativou "Passar 1 carta à esquerda", pausar em PASS_CARD_PHASE e aguardar todos enviarem 1 carta simultaneamente.
     - Aplicar modifiers_for_next_trick (se não for a última vaza da rodada) e definir o próximo lead_player_id.

4. ROUND_END (quando todas as mãos estiverem vazias):
   - Somar +fisher_net.length ao score de cada jogador.
   - Para cada jogador: embaralhar fisher_net e anexar ao final (push/concat) de boat_stock (mantendo cartas antigas no topo).
   - Esvaziar fisher_net.
   - Se round === 8, ir para GAME_OVER.

5. REFILL_HANDS:
   - Para cada jogador, tentar comprar hand_size cartas do topo de boat_stock.
   - Calcular deficit = hand_size - hand.length.
   - Se a soma de todos os deficit for maior que ocean_stack.length, acionar GAME_OVER (Overfishing).
   - Caso contrário, completar cada mão comprando do ocean_stack, incrementar round++ e retornar para TRICK_PLAY.

6. GAME_OVER:
   - Exibir o placar final ordenado por score decrescente.