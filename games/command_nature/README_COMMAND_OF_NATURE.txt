# Command of Nature (Unstable Games) — Regras Oficiais & Especificação de Automação

> **Fonte:** Manual oficial completo (*Command of Nature Rulebook*, págs. 4 a 27).
> **Objetivo deste documento:** Consolidar todas as regras oficiais do jogo e fornecer uma arquitetura lógica estruturada para que uma IA ou desenvolvedor crie uma versão digital automatizada. A automação deve gerenciar **exclusivamente o estado do tabuleiro, baralhos, mercados, formação triangular, pontos de ação (AP), cálculo de combate, fichas, evolução de nível, avanço obrigatório de formação e condições de vitória**, sem tomar decisões estratégicas pelos jogadores.

---

## 1. Visão Geral do Jogo
- **Jogadores:** 2 jogadores (1x1) ou 4 jogadores (duplas 2x2).
- **Mecânicas principais:** Construção de Baralho (*Deck-Building*), Pontos de Ação (*Action Points*), Formação Tática em 3 Fileiras e Combate entre Facções.
- **Objetivo (Como Vencer):**
  - **2 jogadores:** Derrotar o **Sábio (*Sage*)** do oponente (*Master of the Elements*).
  - **4 jogadores:** Derrotar **ambos os Sábios** da equipe adversária (*Masters of the Elements*).

---

## 2. Composição Exata da Caixa (209 Cartas + Componentes)

### A. 4 Pacotes de Sábio / Facções (17 cartas cada = 68 cartas)
As 4 facções do jogo base são:
- **Pebble (*Gravel*):** Foco em defesa com geração de escudos.
- **Droplet (*Torrent*):** Foco em vantagem de cartas e manipulação de formação (equilíbrio entre ataque e defesa).
- **Twig (*Cedar*):** Foco em ofensiva com dano impulsionado (*boosts*).
- **Leaf (*Porella*):** Foco em manipulação de baralho e pilha de descarte (equilíbrio entre ataque e defesa).

Todas as cartas de um Pacote de Sábio possuem um **símbolo de Estrela (`★`)**. Cada pacote contém exatamente:
- **1** Carta de Sábio Elemental (*Elemental Sage*)
- **3** Cartas de Campeão Elemental (*Elemental Champions* — níveis **4, 6 e 8**)
- **4** Cartas de Elemental Básico (*Basic Elementals* — sem efeito especial)
- **3** Cartas de Guerreiro Elemental (*Elemental Warriors*)
- **6** Cartas de Comando (*Command cards* — inclui os 4 tipos de comando)

### B. Baralhos de Mercado (141 cartas)
Todas as cartas de mercado possuem um **símbolo de Moeda de Ouro** no canto inferior esquerdo indicando seu custo:
- **Baralho do Mercado Elemental (*Elemental Market deck*):** **56 cartas**
- **Baralho do Mercado de Comandos (*Command Market deck*):** **85 cartas**

### C. Tabuleiros e Fichas (*Tokens*)
- **4** Tabuleiros de Sábio (*Sage boards*) e **4** Marcadores de Nível (*Level tracker tokens*)
- **20** Fichas de Impulso (*Boost tokens*) — dupla face (`1` / `3`)
- **20** Fichas de Escudo (*Shield tokens*) — dupla face (`1` / `3`)
- **20** Contadores de Dano (*Damage counters*) — dupla face (`1` / `3`)
- **20** Moedas de Ouro (*Gold coins*) — dupla face (`1` / `3`)

---

## 3. Preparação (*Setup*)

1. **Escolha de Facção:** Cada jogador escolhe um Sábio e pega seu Tabuleiro de Sábio e Pacote de Sábio (17 cartas). Os pacotes e tabuleiros não escolhidos voltam para a caixa.
2. **Nível e Campeões:** Coloque o marcador de nível no **Nível 1** do tabuleiro. Coloque os **3 Campeões Elementais virados para baixo** nas áreas correspondentes do tabuleiro (**Nível 4, Nível 6 e Nível 8**).
3. **Montagem da Formação (3 Fileiras):**
   - **2 jogadores:** Fileira I (1 espaço), Fileira II (2 espaços), Fileira III (3 espaços), de frente para a formação do oponente.
   - **4 jogadores:** A equipe forma uma única formação combinada: Fileira I (2 espaços), Fileira II (4 espaços), Fileira III (6 espaços). Cada jogador monta a sua metade da formação.
   - **Posicionamento inicial (por jogador):**
     - Pegue **3 Elementais Básicos**: coloque **1 na Fileira I** e **2 na Fileira II**, virados para cima. Separe o 4º Elemental Básico.
     - Coloque seu **Sábio no centro da Fileira III**.
     - Escolha **2 Guerreiros Elementais** e coloque-os virados para cima **à esquerda e à direita do seu Sábio na Fileira III**.
4. **Baralho Inicial e Mão:**
   - Pegue as **8 cartas restantes** do seu Pacote de Sábio (**1 Guerreiro Elemental** + **1 Elemental Básico** + **6 Comandos**), embaralhe e coloque viradas para baixo para formar seu **baralho pessoal** (com espaço ao lado para a **pilha de descarte**).
   - Compre **5 cartas** para formar sua mão inicial.
5. **Mercados e Fichas:**
   - Embaralhe o *Elemental Market deck* (56) e o *Command Market deck* (85) separadamente e revele as **3 cartas do topo** de cada um.
   - Separe os 4 tipos de fichas em pilhas no centro da mesa.
6. **Ordem de Turno e Ouro Inicial:**
   - **2 jogadores:** Quem tiver mais plantas em casa começa com **0 de ouro**; o 2º jogador começa com **3 de ouro**.
   - **4 jogadores:** A dupla com mais plantas em casa (somadas) começa com **0 de ouro**; a 2ª dupla começa com **4 de ouro**.

---

## 4. Fluxo do Turno (As 4 Fases)

### Fase I: Efeitos de Amanhecer (*Daybreak Effects*)
- Ative os efeitos marcados com o **símbolo de Sol (*Daybreak*)** nos Elementais da sua formação (incluindo seu Sábio), na ordem que desejar (1x por turno cada).
- **Regras:**
  - Só é possível ativar um efeito *Daybreak* se o Elemental **já estiver na fileira correspondente** àquele efeito no início do seu turno.
  - Se avançar para a Fase II sem usar um efeito *Daybreak*, você não poderá usá-lo mais tarde no mesmo turno.

### Fase II: Ações (Pontos de Ação / AP)
- **2 jogadores:** **4 AP** por turno.
- **4 jogadores:** **6 AP combinados** para a dupla por turno (colegas de equipe podem olhar a mão um do outro).
- *AP não gastos não acumulam para o próximo turno.*

**Ações Padrão (1 AP cada — em qualquer ordem, podem ser repetidas):**
1. **Invocar (*Summon*):** Jogue um Elemental da mão para a sua formação. Só é permitido se houver espaço vazio, e deve ser colocado obrigatoriamente na **fileira mais à frente que tiver um espaço vazio** (ex.: se houver espaço na Fileira II, não pode invocar na Fileira III).
2. **Jogar Comando (*Play a Command*):** Revele um Comando da mão, resolva seu efeito e coloque-o na sua pilha de descarte.
3. **Trocar (*Swap*):** Troque a posição de **2 Elementais conectados** na sua formação.
   - *Conexão:* 2 Elementais são conectados se não houver outros Elementais entre eles (podem estar em fileiras diferentes; ex.: Fileira I conecta com os 2 da Fileira II, mas não com a Fileira III).
4. **Comprar (*Draw*):** Compre 1 carta do seu baralho. Se o baralho estiver vazio, embaralhe sua pilha de descarte virada para baixo para formar um novo baralho e então compre.

**Ações de Facção (*Faction Actions* — 1 AP cada):**
- Desbloqueadas nos níveis **4, 6 e 8** do tabuleiro do Sábio.
- Limite de **1 Ação de Facção por turno**.

### Fase III: Mercados (Ouro)
- **Comprar (*Buy*):** Pague o custo em ouro da sua carteira para a pilha central. A carta comprada vai para a sua **pilha de descarte**.
  - *Invocação Direta:* Se comprar um Elemental, pode pagar **+2 de ouro extras** para colocá-lo diretamente em um espaço vazio da formação (obedecendo à regra da fileira mais à frente).
  - *Reposição Imediata:* Sempre deve haver **3 cartas disponíveis** em cada mercado; ao comprar uma carta, **reponha o espaço imediatamente** com o topo do respectivo baralho.
  - É permitido comprar Elementais de qualquer facção.
- **Vender (*Sell*):** Mova qualquer quantidade de cartas da sua mão para a **caixa do jogo** (removidas da partida).
  - Ganhe ouro igual à **metade do custo da carta (arredondado para cima)**.
  - Cartas do seu Pacote de Sábio (`★`) rendem **1 de ouro**.
- **Teto de Ouro:**
  - **2 jogadores:** Máximo de **12 de ouro** (excedentes ao vender não são coletados).
  - **4 jogadores:** Máximo de **20 de ouro** compartilhado pela dupla (podem gastar livremente juntos, mas mantêm baralhos e descartes separados).
- **Atualizar (*Refresh*):** Gaste **1 de ouro** para mover todas as cartas disponíveis de um mercado para o **fundo** do baralho daquele mercado e revelar 3 novas cartas. Pode ser repetido enquanto houver ouro.

### Fase IV: Limpeza de Mão (*Clean Up*)
- Descarte quantas cartas quiser da sua mão e depois compre do seu baralho até ficar com **5 cartas na mão**.
- Se chegar à Fase IV com **mais de 5 cartas**, é obrigatório descartar até ficar com no máximo 5.
- Se o baralho acabar durante a compra, compre o que restar, embaralhe o descarte para formar um novo baralho e continue comprando até completar 5 cartas.

---

## 5. Tipos de Cartas, Fichas e Combate

### Elementais
- Possuem **Força (*STR*)**, **Vida (*HP*)**, **Facção** e (exceto Básicos) um **Efeito** ligado a **Fileiras Correspondentes** (I, II e/ou III).
- **Tipos de Efeito:** *Daybreak* (Sol — Fase I) e *Triggered* (setas circulares — ativados em resposta a eventos específicos).

### Os 4 Tipos de Comando (*Commands*)
1. **Comandos de Ataque (*Attack Commands*):**
   - **Corpo a Corpo (*Melee*):** Usa o Elemental da sua Fileira I para atacar o Elemental da Fileira I do oponente.
   - **À Distância (*Ranged*):** Usa um Elemental para atacar uma distância específica em fileiras (ex.: *"2 fileiras de distância"* permite que sua Fileira I ataque a Fileira II inimiga, OU sua Fileira II ataque a Fileira I inimiga).
   - **Limite:** **Cada Elemental só pode atacar 1 vez por turno.** (Em 4 jogadores, qualquer membro da dupla pode usar qualquer Elemental da formação da equipe para atacar, mas o mesmo Elemental não pode atacar duas vezes no mesmo turno).
2. **Comandos de Utilidade (*Utility Commands*):** Trocam posições, causam dano direto, etc.
   - **Regra crítica:** O dano causado por Comandos de Utilidade **NÃO pode ser reduzido** por Comandos Instantâneos do oponente.
3. **Comandos Instantâneos (*Instant Commands*):** Único tipo jogável **durante o turno do oponente**. **Não custam AP (`0 AP`).**
4. **Comandos de Ritual (*Ritual Commands*):** Exigem um número mínimo de **Elementais conectados da mesma facção** na sua formação.
   - *Nota:* Um Elemental usado para realizar um ritual **ainda pode atacar no mesmo turno**.

### Cálculo de Combate, Fichas e Derrota
Um Elemental pode acumular qualquer quantidade de impulsos (*boosts*) e escudos (*shields*).
1. Ao iniciar um combate com um Comando de Ataque, o oponente pode responder com **qualquer número de Comandos Instantâneos**.
2. **Fórmula de Dano:**
   $$\text{Dano Final} = \text{Dano do Comando} + \text{Impulsos do Atacante} - \text{Reduções de Instantâneos} - \text{Escudos do Alvo}$$
3. Se $\text{Dano Final} > 0$, adicione contadores de dano iguais ao dano causado no Elemental alvo.
4. **Remoção de Fichas:**
   - **Impulsos (*Boosts*):** Após atacar com um Elemental que possui impulsos, **remova todos os impulsos** dele.
   - **Escudos (*Shields*):** Após um Elemental com escudos sofrer **qualquer dano** (mesmo que o dano final seja reduzido a `0` pelos escudos), **remova todos os escudos** dele.
5. **Derrota de Elemental:** Se a qualquer momento $\text{Dano Acumulado} \ge \text{HP}$, o Elemental é derrotado:
   - Ele é **removido do jogo** (volta para a caixa, **não** vai para o descarte) e suas fichas voltam para as pilhas centrais.
   - **Subida de Nível:** Quem derrotou o Elemental inimigo sobe **+1 nível** no marcador (máximo nível 8).
     - *Em 4 jogadores:* **Apenas o jogador que realizou o ataque** sobe de nível (o colega não sobe, mesmo que o ataque tenha sido feito com um Elemental da metade dele).
   - Ao atingir os níveis **4, 6 ou 8**, o Campeão correspondente vai do tabuleiro do Sábio para o **topo da sua pilha de descarte**, revelando a Ação de Facção abaixo dele.
   - **Avanço Obrigatório da Formação (*Shift*):** Se um Elemental for derrotado na Fileira I e houver ao menos 1 Elemental na Fileira II, o dono **deve mover** um Elemental da Fileira II para a Fileira I. O mesmo vale da Fileira III para a Fileira II. Não podem existir espaços vazios nas fileiras frontais enquanto houver Elementais (incluindo o Sábio) nas fileiras traseiras.
   - **Sábio Derrotado em 4 Jogadores:** Se o seu Sábio for derrotado mas o do seu colega continuar vivo, você **continua jogando**, porém **não pode mais usar Ações de Facção nem subir de nível** pelo resto da partida.

---

## 6. Arquitetura de Automação (Instruções para a IA)

A IA/Engine deve atuar estritamente como **Motor de Regras e Gerenciador de Estado**. Nenhuma escolha estratégica (quais cartas jogar, quais alvos atacar, qual Elemental mover no *Shift*, o que comprar/vender/descartar ou se deve responder com *Instant*) deve ser tomada pela IA.

### Modelo de Dados (Estado do Jogo)
```json
{
  "mode": "2P",
  "activeTeamIndex": 0,
  "phase": "PHASE_I_DAYBREAK",
  "maxGold": 12,
  "apRemaining": 4,
  "factionActionUsedThisTurn": false,
  "markets": {
    "elementalDeck": [],
    "elementalOpen": [],
    "commandDeck": [],
    "commandOpen": []
  },
  "players": [
    {
      "id": "p1",
      "teamId": 0,
      "faction": "LEAF",
      "sageDefeated": false,
      "level": 1,
      "gold": 0,
      "deck": [],
      "hand": [],
      "discard": [],
      "championsOnBoard": { "4": {}, "6": {}, "8": {} }
    }
  ],
  "formations": {
    "team_0": {
      "row1": [null],
      "row2": [null, null],
      "row3": [null, null, null]
    }
  }
}
```
*Cada Elemental em campo armazena:* `{ id, cardData, ownerId, damage: 0, boosts: 0, shields: 0, attackedThisTurn: false }`.

### Máquina de Estados (Fases do Tabuleiro)

1. **`SETUP`**:
   - Configurar `maxGold = (mode === "4P") ? 20 : 12` e `apPerTurn = (mode === "4P") ? 6 : 4`.
   - Montar formação inicial por jogador: 1 Básico (Row I), 2 Básicos (Row II), Sábio (centro Row III), 2 Guerreiros (laterais Row III).
   - Montar `deck` inicial de 8 cartas (1 Guerreiro + 1 Básico + 6 Comandos), embaralhar e comprar 5 para `hand`.
   - Embaralhar `elementalDeck` (56) e `commandDeck` (85) e revelar 3 em `elementalOpen` e `commandOpen`.
   - Definir ouro inicial: `0` (1º) / `3` (2º) em 2P; `0` / `4` em 4P.

2. **`PHASE_I_DAYBREAK`**:
   - Filtrar Elementais na formação ativa que possuam efeito `DAYBREAK` **e** estejam em uma `correspondingRow` válida no início do turno.
   - Permitir ao jogador ativá-los em qualquer ordem (1x cada). Ao confirmar `END_PHASE_I`, bloquear efeitos *Daybreak* restantes, resetar `attackedThisTurn = false` em toda a formação, definir `apRemaining = apPerTurn`, `factionActionUsedThisTurn = false`, e ir para `PHASE_II_ACTIONS`.

3. **`PHASE_II_ACTIONS`**:
   - Enquanto `apRemaining > 0`, aceitar:
     - `SUMMON(cardId, slot)`: validar que `slot` está na **fileira mais à frente com espaço vazio**. `apRemaining--`.
     - `SWAP(slotA, slotB)`: validar conectividade no grafo da formação triangular (sem Elementais entre eles). `apRemaining--`.
     - `DRAW(playerId)`: se `deck.length === 0`, embaralhar `discard` em `deck`. Comprar 1 carta. `apRemaining--`.
     - `FACTION_ACTION(playerId, actionId)`: validar `!factionActionUsedThisTurn`, `!player.sageDefeated` e `player.level >= unlockLevel`. `factionActionUsedThisTurn = true`, `apRemaining--`.
     - `PLAY_COMMAND(playerId, cardId, params)`:
       - `ATTACK`: validar `!attacker.attackedThisTurn`, alcance (`MELEE`: Row I -> Row I; `RANGED`: distância exata de fileiras). Marcar `attacker.attackedThisTurn = true` e abrir `INSTANT_WINDOW` para o oponente.
       - `UTILITY`: resolver efeito (dano marcado como `unreducibleByInstant = true`, mas ainda reduzido por escudos e removendo todos os escudos do alvo).
       - `RITUAL`: validar subgrafo conectado de `>= minCount` Elementais da mesma facção (não altera `attackedThisTurn`).
       - Mover Comando para `player.discard` e `apRemaining--`.
   - Permitir `END_PHASE_II` -> `PHASE_III_MARKETS`.

4. **`INSTANT_WINDOW` & `COMBAT_RESOLUTION`**:
   - Permitir que o time defensor jogue **qualquer número** de `INSTANT` (`0 AP`).
   - Calcular `finalDmg = Math.max(0, baseDmg + attacker.boosts - instantReduction - target.shields)`.
   - Aplicar `target.damage += finalDmg`.
   - Zerar `attacker.boosts = 0` e `target.shields = 0` (sempre que o alvo sofrer ataque/dano).
   - Se `target.damage >= target.hp`:
     - Remover `target` do jogo (sem enviar ao descarte) e zerar suas fichas.
     - Se `!attackerPlayer.sageDefeated` e `attackerPlayer.level < 8`: `attackerPlayer.level++`. Se atingir `4`, `6` ou `8`, mover Campeão para o **topo** de `attackerPlayer.discard`.
     - Se `target.isSage`: marcar `owner.sageDefeated = true`. Verificar condição de vitória (`GAME_OVER` se 2P ou se ambos os Sábios do time caíram em 4P).
     - Acionar **`MANDATORY_FORMATION_SHIFT`** se houver espaços vazios na Row I/II com Elementais em fileiras traseiras (pausar e pedir ao dono qual Elemental avançar até não haver espaços vazios à frente).

5. **`PHASE_III_MARKETS`**:
   - `BUY(marketType, index, directSummon)`: validar ouro (`cost + (directSummon ? 2 : 0)`). Se `directSummon`, exigir espaço vazio na fileira mais à frente; senão, adicionar a `player.discard`. **Imediatamente** repor o espaço do mercado com o topo do respectivo baralho.
   - `SELL(playerId, cardId)`: remover carta de `hand` (fora do jogo). `gain = card.isSagePack ? 1 : Math.ceil(card.cost / 2)`. Somar ao ouro respeitando `Math.min(gold + gain, maxGold)`.
   - `REFRESH(marketType)`: descontar `1` ouro, mover as 3 cartas abertas para o **fundo** do baralho e revelar 3 novas.
   - `END_PHASE_III` -> `PHASE_IV_CLEANUP`.

6. **`PHASE_IV_CLEANUP`**:
   - Permitir que cada jogador do time ativo descarte quantas cartas quiser (obrigatório descartar se `hand.length > 5` até ficar com 5).
   - Comprar cartas até `hand.length === 5` (reembaralhando `discard` se necessário).
   - Alternar `activeTeamIndex` e retornar para `PHASE_I_DAYBREAK`.

7. **`GAME_OVER`**:
   - Anunciar o vencedor (*Master of the Elements* / *Masters of the Elements*) e disponibilizar opção de resetar o estado para uma nova partida.