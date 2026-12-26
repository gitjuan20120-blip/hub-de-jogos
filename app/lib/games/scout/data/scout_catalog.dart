import '../models/scout_models.dart';

class ScoutRulePage {
  final int pageNumber;
  final String titlePtBr;
  final String translatedTextPtBr;
  final String originalAssetPath;

  const ScoutRulePage({
    required this.pageNumber,
    required this.titlePtBr,
    required this.translatedTextPtBr,
    required this.originalAssetPath,
  });
}

class ScoutCatalog {
  static const String hubIconPath = 'assets/hub/icone_scout.png';
  static const String scoutChipPath = 'assets/games/scout/ficha_scout.png';
  static const String startingPlayerMarkerPath =
      'assets/games/scout/ficha_primeiro_jogador.png';
  static const String scoreChip1Path = 'assets/games/scout/ficha_01.png';
  static const String scoreChip2Path = 'assets/games/scout/ficha_02.png';
  static const String scoreChip5Path = 'assets/games/scout/ficha_05.png';
  static const String scoreChip10Path = 'assets/games/scout/ficha_10.png';
  static const String scoreChip20Path = 'assets/games/scout/ficha_20.png';

  /// Todas as 45 cartas oficiais do SCOUT (todas as combinações únicas de pares 1..10).
  /// `topValue` corresponde exatamente ao número superior em pé na arte original.
  static const List<ScoutCard> all45Cards = [
    ScoutCard(id: 'anthony_2_1', characterName: 'Anthony', topValue: 2, bottomValue: 1, assetPath: 'assets/games/scout/anthony_2_1.png'),
    ScoutCard(id: 'ashley_3_1', characterName: 'Ashley', topValue: 3, bottomValue: 1, assetPath: 'assets/games/scout/ashley_3_1.png'),
    ScoutCard(id: 'brian_4_1', characterName: 'Brian', topValue: 4, bottomValue: 1, assetPath: 'assets/games/scout/brian_4_1.png'),
    ScoutCard(id: 'barbara_5_1', characterName: 'Barbara', topValue: 5, bottomValue: 1, assetPath: 'assets/games/scout/barbara_5_1.png'),
    ScoutCard(id: 'charles_6_1', characterName: 'Charles', topValue: 6, bottomValue: 1, assetPath: 'assets/games/scout/charles_6_1.png'),
    ScoutCard(id: 'carol_7_1', characterName: 'Carol', topValue: 7, bottomValue: 1, assetPath: 'assets/games/scout/carol_7_1.png'),
    ScoutCard(id: 'daniel_8_1', characterName: 'Daniel', topValue: 8, bottomValue: 1, assetPath: 'assets/games/scout/daniel_8_1.png'),
    ScoutCard(id: 'donna_9_1', characterName: 'Donna', topValue: 9, bottomValue: 1, assetPath: 'assets/games/scout/donna_9_1.png'),
    ScoutCard(id: 'edward_10_1', characterName: 'Edward', topValue: 10, bottomValue: 1, assetPath: 'assets/games/scout/edward_10_1.png'),
    ScoutCard(id: 'elizabeth_3_2', characterName: 'Elizabeth', topValue: 3, bottomValue: 2, assetPath: 'assets/games/scout/elizabeth_3_2.png'),
    ScoutCard(id: 'frank_4_2', characterName: 'Frank', topValue: 4, bottomValue: 2, assetPath: 'assets/games/scout/frank_4_2.png'),
    ScoutCard(id: 'frances_5_2', characterName: 'Frances', topValue: 5, bottomValue: 2, assetPath: 'assets/games/scout/frances_5_2.png'),
    ScoutCard(id: 'george_6_2', characterName: 'George', topValue: 6, bottomValue: 2, assetPath: 'assets/games/scout/george_6_2.png'),
    ScoutCard(id: 'gloria_2_7', characterName: 'Gloria', topValue: 2, bottomValue: 7, assetPath: 'assets/games/scout/gloria_2_7.png'),
    ScoutCard(id: 'henry_2_8', characterName: 'Henry', topValue: 2, bottomValue: 8, assetPath: 'assets/games/scout/henry_2_8.png'),
    ScoutCard(id: 'helen_2_9', characterName: 'Helen', topValue: 2, bottomValue: 9, assetPath: 'assets/games/scout/helen_2_9.png'),
    ScoutCard(id: 'isabella_2_10', characterName: 'Isabella', topValue: 2, bottomValue: 10, assetPath: 'assets/games/scout/isabella_2_10.png'),
    ScoutCard(id: 'james_3_4', characterName: 'James', topValue: 3, bottomValue: 4, assetPath: 'assets/games/scout/james_3_4.png'),
    ScoutCard(id: 'jennifer_3_5', characterName: 'Jennifer', topValue: 3, bottomValue: 5, assetPath: 'assets/games/scout/jennifer_3_5.png'),
    ScoutCard(id: 'kenneth_3_6', characterName: 'Kenneth', topValue: 3, bottomValue: 6, assetPath: 'assets/games/scout/kenneth_3_6.png'),
    ScoutCard(id: 'kimberly_3_7', characterName: 'Kimberly', topValue: 3, bottomValue: 7, assetPath: 'assets/games/scout/kimberly_3_7.png'),
    ScoutCard(id: 'kajino_8_3', characterName: 'Kajino', topValue: 8, bottomValue: 3, assetPath: 'assets/games/scout/kajino_8_3.png'),
    ScoutCard(id: 'larry_9_3', characterName: 'Larry', topValue: 9, bottomValue: 3, assetPath: 'assets/games/scout/larry_9_3.png'),
    ScoutCard(id: 'lisa_10_3', characterName: 'Lisa', topValue: 10, bottomValue: 3, assetPath: 'assets/games/scout/lisa_10_3.png'),
    ScoutCard(id: 'michael_5_4', characterName: 'Michael', topValue: 5, bottomValue: 4, assetPath: 'assets/games/scout/michael_5_4.png'),
    ScoutCard(id: 'mary_6_4', characterName: 'Mary', topValue: 6, bottomValue: 4, assetPath: 'assets/games/scout/mary_6_4.png'),
    ScoutCard(id: 'nicholas_7_4', characterName: 'Nicholas', topValue: 7, bottomValue: 4, assetPath: 'assets/games/scout/nicholas_7_4.png'),
    ScoutCard(id: 'natalie_8_4', characterName: 'Natalie', topValue: 8, bottomValue: 4, assetPath: 'assets/games/scout/natalie_8_4.png'),
    ScoutCard(id: 'oliver_9_4', characterName: 'Oliver', topValue: 9, bottomValue: 4, assetPath: 'assets/games/scout/oliver_9_4.png'),
    ScoutCard(id: 'olivia_10_4', characterName: 'Olivia', topValue: 10, bottomValue: 4, assetPath: 'assets/games/scout/olivia_10_4.png'),
    ScoutCard(id: 'paul_6_5', characterName: 'Paul', topValue: 6, bottomValue: 5, assetPath: 'assets/games/scout/paul_6_5.png'),
    ScoutCard(id: 'patricia_7_5', characterName: 'Patricia', topValue: 7, bottomValue: 5, assetPath: 'assets/games/scout/patricia_7_5.png'),
    ScoutCard(id: 'quinn_8_5', characterName: 'Quinn', topValue: 8, bottomValue: 5, assetPath: 'assets/games/scout/quinn_8_5.png'),
    ScoutCard(id: 'robert_9_5', characterName: 'Robert', topValue: 9, bottomValue: 5, assetPath: 'assets/games/scout/robert_9_5.png'),
    ScoutCard(id: 'rebecca_10_5', characterName: 'Rebecca', topValue: 10, bottomValue: 5, assetPath: 'assets/games/scout/rebecca_10_5.png'),
    ScoutCard(id: 'steven_7_6', characterName: 'Steven', topValue: 7, bottomValue: 6, assetPath: 'assets/games/scout/steven_7_6.png'),
    ScoutCard(id: 'susan_8_6', characterName: 'Susan', topValue: 8, bottomValue: 6, assetPath: 'assets/games/scout/susan_8_6.png'),
    ScoutCard(id: 'thomas_6_9', characterName: 'Thomas', topValue: 6, bottomValue: 9, assetPath: 'assets/games/scout/thomas_6_9.png'),
    ScoutCard(id: 'teresa_6_10', characterName: 'Teresa', topValue: 6, bottomValue: 10, assetPath: 'assets/games/scout/teresa_6_10.png'),
    ScoutCard(id: 'vincent_7_8', characterName: 'Vincent', topValue: 7, bottomValue: 8, assetPath: 'assets/games/scout/vincent_7_8.png'),
    ScoutCard(id: 'victoria_9_7', characterName: 'Victoria', topValue: 9, bottomValue: 7, assetPath: 'assets/games/scout/victoria_9_7.png'),
    ScoutCard(id: 'william_7_10', characterName: 'William', topValue: 7, bottomValue: 10, assetPath: 'assets/games/scout/william_7_10.png'),
    ScoutCard(id: 'xavier_8_9', characterName: 'Xavier', topValue: 8, bottomValue: 9, assetPath: 'assets/games/scout/xavier_8_9.png'),
    ScoutCard(id: 'ximena_8_10', characterName: 'Ximena', topValue: 8, bottomValue: 10, assetPath: 'assets/games/scout/ximena_8_10.png'),
    ScoutCard(id: 'zachary_10_9', characterName: 'Zachary', topValue: 10, bottomValue: 9, assetPath: 'assets/games/scout/zachary_10_9.png'),
  ];

  /// Filtra o baralho oficial conforme o número de jogadores (2 a 5).
  static List<ScoutCard> buildDeckForPlayers(int playerCount) {
    if (playerCount == 3) {
      // 3 jogadores: remover todas as 9 cartas que contêm o número 10 -> 36 cartas (12 cada)
      return all45Cards.where((c) => !c.hasValue(10)).toList();
    }
    if (playerCount == 2 || playerCount == 4) {
      // 2 ou 4 jogadores: remover apenas a carta 9/10 -> 44 cartas (11 cada; em 2P guarda 22 p/ rodada 2)
      return all45Cards.where((c) => !c.isPair(9, 10)).toList();
    }
    // 5 jogadores: todas as 45 cartas (9 cada)
    return List<ScoutCard>.from(all45Cards);
  }

  /// Tradução fiel das 8 páginas do livro de regras oficial do SCOUT (PT-BR).
  static const List<ScoutRulePage> rulePages = [
    ScoutRulePage(
      pageNumber: 1,
      titlePtBr: 'Introdução, Componentes, Objetivo e Preparação',
      originalAssetPath: 'assets/games/scout/regra1.png',
      translatedTextPtBr:
          'Você foi nomeado líder de um circo! Monte um espetáculo (Show) mais forte que o dos seus rivais usando os artistas da sua mão e recrute (Scout) talentos dos rivais para preencher lacunas.\n\n'
          '• Componentes: 45 cartas de dupla face (pares 1–10), 23 Fichas de Scout (+1 pt), 5 Fichas de Scout & Show, 30 Fichas de Pontuação (1, 2, 5, 10, 20) e 1 Marcador de Primeiro Jogador.\n'
          '• Objetivo: jogar conjuntos de cartas mais fortes que a mesa para somar pontos. Disputam-se tantas rodadas quanto o número de jogadores; quem tiver mais pontos ao final vence.\n'
          '• Baralho por jogadores:\n'
          '  – 3 jogadores: remova as 9 cartas com o número 10 (36 cartas = 12 cada).\n'
          '  – 2 ou 4 jogadores: remova apenas a carta 9/10 (44 cartas = 11 cada).\n'
          '  – 5 jogadores: use todas as 45 cartas (9 cada).',
    ),
    ScoutRulePage(
      pageNumber: 2,
      titlePtBr: 'Distribuição e a Regra de Ouro da Mão',
      originalAssetPath: 'assets/games/scout/regra2.png',
      translatedTextPtBr:
          '• Embaralhe tanto a ordem das cartas quanto a orientação (topo e base) de cada uma antes de distribuir igualmente.\n'
          '• O número grande no canto superior esquerdo de cada carta é o valor ativo na sua mão.\n'
          '• REGRA DE OURO: durante toda a rodada, você NÃO PODE reorganizar a ordem das cartas (esquerda/direita) nem girar cartas individuais!\n'
          '• Escolha Inicial: somente no início da rodada, logo após ver sua mão, você pode girar a MÃO INTEIRA em 180° de uma só vez (invertendo a ordem e trazendo os números de baixo para cima). Depois de confirmar, a orientação fica travada até o fim da rodada.',
    ),
    ScoutRulePage(
      pageNumber: 3,
      titlePtBr: 'Seu Turno e Ação A: Show (Regra 1 e Regra 2)',
      originalAssetPath: 'assets/games/scout/regra3.png',
      translatedTextPtBr:
          'Os turnos seguem no sentido horário a partir do Primeiro Jogador. Em cada turno escolha UMA ação: A) Show, B) Scout ou C) Scout & Show (1x por rodada).\n\n'
          '• Regra 1 (Cartas Adjacentes): para jogar 1 carta, escolha qualquer uma. Para jogar 2 ou mais cartas, elas precisam estar lado a lado na sua mão e formar:\n'
          '  – Sequência (números consecutivos em ordem crescente ou decrescente, ex.: 5-6, 4-3, 3-2-1); OU\n'
          '  – Iguais (mesmo número, ex.: 3-3, 8-8-8).\n'
          '  – Não é permitido pular cartas no meio da mão.\n'
          '• Regra 2 (Conjunto Ativo): se a mesa estiver vazia, jogue qualquer conjunto válido. Se já houver um Conjunto Ativo na mesa, seu Show precisa ser MAIS FORTE.',
    ),
    ScoutRulePage(
      pageNumber: 4,
      titlePtBr: 'Hierarquia de Força, Ação B (Scout) e Ação C (Scout & Show)',
      originalAssetPath: 'assets/games/scout/regra4.png',
      translatedTextPtBr:
          'Como saber qual conjunto é mais forte (ordem de prioridade):\n'
          '1. Quantidade de cartas: mais cartas sempre vence (ex.: 2-3-4 vence 8-8).\n'
          '2. Tipo do conjunto (mesma quantidade): Iguais sempre vencem Sequência (ex.: 2-2 vence 4-5; 4-5 NÃO vence 2-2).\n'
          '3. Valor numérico (mesma quantidade e tipo): maior número vence (ex.: 5-6 vence 4-5; empates não vencem).\n\n'
          '• Ao fazer Show: as cartas que estavam na mesa vão para a sua pilha de pontos capturados (+1 pt cada) e sua jogada vira o novo Conjunto Ativo.\n'
          '• B. Scout (Recrutar): pegue 1 carta de UMA DAS PONTAS (esquerda ou direita) do Conjunto Ativo, escolha qual dos dois lados (topo ou base) ficará para cima e insira em QUALQUER posição da sua mão. O dono do Conjunto Ativo recebe +1 Ficha de Scout (+1 pt).\n'
          '• C. Scout & Show (1x por rodada): gaste sua ficha para fazer um Scout seguido imediatamente de um Show no mesmo turno!',
    ),
    ScoutRulePage(
      pageNumber: 5,
      titlePtBr: '5. Fim da Rodada',
      originalAssetPath: 'assets/games/scout/regra5.png',
      translatedTextPtBr:
          'A rodada termina imediatamente quando qualquer jogador atingir uma das duas condições:\n\n'
          'i. Ficar sem cartas na mão após fazer um Show.\n'
          'ii. Após fazer um Show, todos os outros jogadores não puderam (ou optaram por não) fazer Show, realizando apenas Scout até a vez voltar para o dono do Conjunto Ativo.',
    ),
    ScoutRulePage(
      pageNumber: 6,
      titlePtBr: '6. Cálculo da Pontuação (Parte 1)',
      originalAssetPath: 'assets/games/scout/regra6.png',
      translatedTextPtBr:
          'Calcule a pontuação da rodada usando as fichas de pontuação:\n\n'
          '• +1 ponto por cada carta capturada na sua pilha de pontos.\n'
          '• +1 ponto por cada Ficha de Scout que você recebeu.\n'
          '• Exemplo (jogador que não encerrou a rodada): 2 capturadas + 1 Ficha de Scout − 5 cartas na mão = -2 pontos.',
    ),
    ScoutRulePage(
      pageNumber: 7,
      titlePtBr: '6. Pontuação (Parte 2) e 7. Fim do Jogo',
      originalAssetPath: 'assets/games/scout/regra7.png',
      translatedTextPtBr:
          '• Perca -1 ponto por cada carta restante na sua mão. PORÉM, o jogador que encerrou a rodada pela Condição (ii) (ninguém superou o Show dele) NÃO perde pontos pelas cartas na mão!\n'
          '• A ficha Scout & Show e as cartas do Conjunto Ativo na mesa não contam pontos.\n'
          '• Exemplos: Condição (i) = 3 capturadas + 2 Scout − 0 mão = +5 pts; Condição (ii) = 2 capturadas + 5 Scout − 0 (protegido!) = +7 pts.\n\n'
          '7. Fim do Jogo:\n'
          '• Passe o Marcador de Primeiro Jogador para o jogador à esquerda, devolva as fichas e inicie a próxima rodada.\n'
          '• Após disputar tantas rodadas quanto o número de jogadores, vence quem somar mais pontos (empates dividem a vitória!).',
    ),
    ScoutRulePage(
      pageNumber: 8,
      titlePtBr: 'Regras Oficiais para 2 Jogadores',
      originalAssetPath: 'assets/games/scout/regra8.png',
      translatedTextPtBr:
          'Na partida de 2 jogadores (2 rodadas no total, sem a carta 9/10):\n\n'
          '• Cada jogador começa a rodada com 3 Fichas de Scout. As fichas Scout & Show NÃO são usadas.\n'
          '• Distribua 11 cartas para cada jogador na 1ª rodada e reserve as 22 cartas restantes para a 2ª rodada.\n'
          '• No seu turno faça Show ou Scout. Ao fazer Scout, você gasta 1 das suas Fichas de Scout (coloca no centro da mesa); sem fichas você não pode fazer Scout.\n'
          '• Regra especial: ao fazer Scout em 2 jogadores, VOCÊ CONTINUA JOGANDO (mantém o turno para fazer outro Scout ou um Show!).\n'
          '• Fim da rodada: (i) esvaziar a mão após um Show, ou (ii) após seu Show, o adversário não conseguir fazer Show nem Scout (você fica protegido de perder pontos pelas cartas da mão).',
    ),
  ];
}
