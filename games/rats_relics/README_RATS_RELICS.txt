# Rats & Relics (Alexander Mosin) — Regras & Especificação de Automação

> Objetivo deste documento: Traduzir integralmente as regras oficiais do jogo de cartas Rats & Relics para o português e fornecer uma arquitetura lógica estruturada para que uma IA ou desenvolvedor crie uma versão digital automatizada. A automação deve gerenciar exclusivamente os baralhos, a formação de pares Rato + Relíquia, a validação de condições de jogada, a ordem de resolução de efeitos, descartes e condições de vitória, sem tomar decisões estratégicas pelos jogadores.

---

## 1. Visão Geral e Componentes
- Jogadores: 2 a 3 jogadores (com ajustes específicos para 3 jogadores).
- Designer: Alexander Mosin.
- Objetivo do Jogo: Nas ruínas de uma ordem caída, clãs de ratos se erguem armados com artefatos antigos. O jogo gira em torno de combinar **Ratos** com **Relíquias** para construir sua força. Algumas relíquias podem **vencer o jogo (WIN)** imediatamente quando suas condições forem atendidas.

### Componentes
- **30 cartas de Rato** (Rat cards)
- **30 cartas de Relíquia** (Relic cards)
- **5 cartas extras para o Modo de 3 Jogadores**
- **1 Manual de Regras**

---

## 2. Preparação (Setup)
1. Embaralhe o **baralho de Ratos** separadamente.
2. Embaralhe o **baralho de Relíquias** separadamente.
3. Distribua para cada jogador **3 cartas de Rato** e **3 cartas de Relíquia** viradas para baixo.
4. Coloque os dois baralhos no centro da mesa.

---

## 3. Como Jogar

### Estrutura do Turno
Os jogadores se alternam em turnos (quem leu as regras começa). No seu turno, você deve escolher **UMA** das duas opções:
1. **Jogar um Rato com uma Relíquia (em par):** Coloque 1 carta de Rato e 1 carta de Relíquia juntas no seu lado da mesa.
   - **Condição de Jogada:** Alguns Ratos possuem uma condição de jogada indicada no topo da carta. **Você é obrigado a cumprir essa condição para jogar o rato.**
   - **Tipos de Relíquia:** As relíquias pertencem a 3 tipos: **TRINKET** (Berloque / T), **WEAPON** (Arma / W) e **ARCANE** (Arcana / A). Elas possuem diversos efeitos, incluindo condições de **VITÓRIA (WIN)**.
2. **Comprar 1 carta de cada baralho:** Compre 1 Rato e 1 Relíquia.
   - *Regra de Paridade:* Você sempre deve manter o **mesmo número de Ratos e Relíquias** (somando mão, baralhos e descarte).

### Limite de Mão e Descartes
- **Limite de mão:** **10 cartas** (5 Ratos e 5 Relíquias).
- **Pilhas de Descarte:** Quando ratos são descartados ou morrem, vão para **pilhas de descarte separadas** (uma para Ratos e outra para Relíquias). As pilhas de descarte são compartilhadas e abertas (visíveis) para todos os jogadores.
- **Fim do Baralho:** Se um baralho acabar e um jogador precisar comprar, embaralhe a respectiva pilha de descarte para formar um novo baralho.

---

## 4. Ordem de Resolução de Efeitos
1. **Múltiplos jogadores:** Se um evento disparar efeitos para vários jogadores, os efeitos são resolvidos primeiro para o **jogador ativo**, depois para o oponente, e assim por diante (ex.: *Rogue*, *Trapper* e *Priest* do oponente só resolvem se sobreviverem).
2. **Efeitos em cadeia no mesmo jogador:** Se um efeito disparar outro efeito para o mesmo jogador, esse jogador resolve **todos** os seus efeitos antes de passar a prioridade para o oponente.
3. **Auto-gatilho:** Um evento pode acionar a si mesmo (ex.: *Witch with a Scroll*).
4. **Escolha de ordem:** Se um único evento causar múltiplos efeitos para um mesmo jogador, esse jogador escolhe a ordem de resolução.
5. **Condições ativas:** Condições ativas (como descartar ou sacrificar) são resolvidas no mesmo momento em que o rato entra em jogo.

---

## 5. Regras Adicionais e Glossário (Sintaxe)

### Regras Adicionais
- Se múltiplos ratos morrerem ao mesmo tempo, descarte-os em seus pares que estavam em jogo. **O jogador que causou a morte escolhe a ordem** do descarte.
- Se o evento **WIN (Vitória)** for resolvido com sucesso, o jogo termina imediatamente.
- Se um efeito obrigar uma ação, o jogador **deve** executá-la (exceção: cartas com a palavra *"você pode"* / *"you may"*).
- Se um efeito não puder ser totalmente resolvido, resolva o máximo possível. Se não puder ser resolvido de forma alguma, ignore-o.
- **Empate raro:** Em casos muito raros, um jogador pode acabar com uma mão de 5 ratos que não podem ser jogados. Nesse caso, ele revela a mão e o jogo termina em **empate**.

### Glossário / Sintaxe
- **Sacrificar (Sacrifice):** Matar o seu próprio rato em jogo.
- **Descartar (Discard):** Descartar cartas da sua mão.
- **Inimigo (Enemy):** Um rato com uma relíquia sob o controle do seu oponente.
- **Aliado (Ally):** Um rato com uma relíquia sob o seu controle.
- **Key (Chave):** O efeito permite apenas **jogar cartas da mão**, não comprar do baralho. Com uma *Key*, você pode jogar cartas durante o turno do seu oponente.
- **Amulet (Amuleto):** Coloca um inimigo ou um aliado (junto com sua relíquia) no topo dos respectivos baralhos, virados para baixo.

---

## 6. Esclarecimentos de Cartas Específicas

### Cartas de Rato (Rat Card Clarifications)
- **Rogue (Ladino):** É acionado quando *Rogues* **aliados e inimigos** entram em jogo.
- **King (Rei):** O segundo efeito é resolvido mesmo que o *King* morra por causa do primeiro efeito.
- **Priest / Merchant / Jester / Witch (Sacerdote / Mercador / Bobo da Corte / Bruxa):** Uma carta **não pode cumprir a própria condição de jogada** — você já deve controlar um rato diferente em jogo.

### Cartas de Relíquia (Relic Card Clarifications)
- **Crown / Scythe (Coroa / Foice):** Verifique o número de ratos **após** o efeito ser resolvido.
  - *Exemplo:* Se você tem 7 ratos (incluindo *Hermit with a Crown*) e um oponente o mata, você cai para 6 — você **não** vence.
- **Lute (Alaúde):** Criaturas trocadas de lado **não** "entram em jogo"; portanto, os efeitos de *Huntress* e *Merchant* **não** são acionados.
- **Bone / Bell (Osso / Sino):** As criaturas entram em jogo sob o controle do dono da relíquia; os efeitos de *Huntress* e *Merchant* **são** acionados. Ratos que entram dessa forma **ignoram condições de jogada**.
- **Axe / Sword (Machado / Espada):** Um rato segurando uma arma pode ser morto pelo efeito da própria arma.

---

## 7. Modo de 3 Jogadores (Three-Player Game)
- **Substituição de cartas:** Substitua as cartas **Axe (Machado)** e **Crown (Coroa)** pelas cartas **Dagger (Adaga)** e **Scepter (Cetro)**.
- **Ordem:** Os jogadores agem e resolvem efeitos em **sentido horário**.
- **Eliminação:** Se um jogador perder, o jogo continua para os jogadores restantes. O jogador derrotado descarta todas as cartas da mão e do tabuleiro (ele escolhe a ordem). **Esse descarte não aciona o *Trapper*.**
- **Vitória:** Se um jogador vencer, o jogo termina imediatamente.

---

## 8. Arquitetura de Automação (Instruções para a IA)

Ao implementar *Rats & Relics* digitalmente, a IA/Engine deve atuar estritamente como **Gerenciador de Estado e Juiz de Regras**. Nenhuma decisão (qual par jogar, quais alvos sacrificar/matar, ordem de múltiplos efeitos ou escolha de compra vs. jogada) deve ser tomada pela IA.

### Modelo de Dados (Estado do Jogo)
```json
{
  "mode": "2P",
  "activePlayerIndex": 0,
  "phase": "PLAYER_TURN",
  "decks": {
    "rats": [],
    "relics": []
  },
  "discards": {
    "rats": [],
    "relics": []
  },
  "players": [
    {
      "id": "p1",
      "eliminated": false,
      "handRats": [],
      "handRelics": [],
      "boardPairs": [
        { "id": "pair_1", "rat": {}, "relic": {}, "ownerId": "p1" }
      ]
    }
  ],
  "effectQueue": []
}
```

### Máquina de Estados (Fases do Tabuleiro)
1. **`SETUP`**:
   - Se `mode === "3P"`, substituir `Axe` e `Crown` por `Dagger` e `Scepter`.
   - Embaralhar `decks.rats` e `decks.relics` separadamente.
   - Distribuir 3 ratos e 3 relíquias para cada jogador.

2. **`PLAYER_TURN`**:
   - Verificar **empate raro**: se o jogador ativo tiver 5 ratos na mão e nenhum cumprir sua condição de jogada, encerrar em `DRAW`.
   - Expor as ações legais ao jogador ativo:
     - `DRAW_PAIR`: permitido se `handRats.length < 5` e `handRelics.length < 5`. Comprar 1 de cada baralho (embaralhando o respectivo descarte se vazio).
     - `PLAY_PAIR(ratId, relicId)`: validar se `playCondition` do rato é cumprida **sem contar o próprio rato**. Se exigir sacrifício/descarte, resolver a condição simultaneamente à entrada em jogo.

3. **`EFFECT_RESOLUTION_QUEUE`**:
   - Enfileirar todos os efeitos disparados seguindo a ordem:
     1. Efeitos do `activePlayer` primeiro (e quaisquer efeitos em cadeia que eles gerem).
     2. Efeitos dos demais jogadores em sentido horário (apenas se o rato/jogador ainda estiver vivo em jogo).
   - Se um mesmo evento gerar múltiplos efeitos para um jogador, pausar e pedir ao jogador que escolha a ordem.
   - Para efeitos que exigem escolha (alvo de destruição, sacrifício, ordem de descarte de múltiplos ratos mortos), pausar em `WAITING_PLAYER_CHOICE`.

4. **`SPECIAL_RELIC_LOGIC`**:
   - **WIN check (`Crown`/`Scythe`):** Sempre reavaliar `boardPairs.length` **após** a resolução do efeito. Se a condição de vitória permanecer verdadeira, ir imediatamente para `GAME_OVER` (`WINNER`).
   - **`Lute`:** Trocar `ownerId` sem disparar gatilhos `ON_ENTER_PLAY`.
   - **`Bone`/`Bell`:** Criar `boardPair` ignorando `playCondition`, mas disparando gatilhos `ON_ENTER_PLAY`.
   - **`Amulet`:** Remover par do tabuleiro e fazer `unshift` (topo) em `decks.rats` e `decks.relics`.
   - **`Key`:** Permitir que o dono da *Key* execute `PLAY_PAIR` fora do seu turno (sem permitir `DRAW_PAIR`).

5. **`GAME_OVER`**:
   - Em 3P: se um jogador perder, marcar `eliminated = true`, pedir que ele escolha a ordem para descartar sua mão e tabuleiro (com flag `ignoreTrapperTrigger = true`) e continuar se houver 2+ jogadores vivos.
   - Se restar apenas 1 jogador vivo ou alguém resolver um efeito `WIN`, encerrar imediatamente e anunciar o vencedor.