import '../models/flip7_models.dart';

class Flip7RulePage {
  final int pageNumber;
  final String titlePtBr;
  final String translatedTextPtBr;
  final String originalAssetPath;

  const Flip7RulePage({
    required this.pageNumber,
    required this.titlePtBr,
    required this.translatedTextPtBr,
    required this.originalAssetPath,
  });
}

class Flip7Catalog {
  static const String hubIconPath = 'assets/hub/icone_flip7.png';
  static const String cardBackPath = 'assets/games/flip7/verso.png';

  static String numberAssetPath(int value) {
    switch (value) {
      case 0:
        return 'assets/games/flip7/0_zero.png';
      case 1:
        return 'assets/games/flip7/01_one.png';
      case 2:
        return 'assets/games/flip7/02_two.png';
      case 3:
        return 'assets/games/flip7/03_three.png';
      case 4:
        return 'assets/games/flip7/04_four.png';
      case 5:
        return 'assets/games/flip7/05_five.png';
      case 6:
        return 'assets/games/flip7/06_six.png';
      case 7:
        return 'assets/games/flip7/07_seven.png';
      case 8:
        return 'assets/games/flip7/08_eight.png';
      case 9:
        return 'assets/games/flip7/09_nine.png';
      case 10:
        return 'assets/games/flip7/10_ten.png';
      case 11:
        return 'assets/games/flip7/11_eleven.png';
      case 12:
        return 'assets/games/flip7/12_twelve.png';
      default:
        return 'assets/games/flip7/0_zero.png';
    }
  }

  /// Gera exatamente o baralho oficial de 94 cartas do Flip 7:
  /// - 79 cartas de número: 12×12, 11×11, ..., 1×1, 1×0
  /// - 6 modificadores: +2, +4, +6, +8, +10, x2 (1 cópia de cada)
  /// - 9 cartas de ação: Freeze (×3), Flip Three (×3), Second Chance (×3)
  static List<Flip7Card> buildOfficial94Deck() {
    final cards = <Flip7Card>[];
    int seq = 0;

    // Número 0 (1 cópia)
    seq++;
    cards.add(Flip7Card(
      id: 'f7_${seq}_num_0',
      type: Flip7CardType.number,
      numberValue: 0,
      assetPath: numberAssetPath(0),
    ));

    // Números 1 a 12 (valor N possui N cópias)
    for (int value = 1; value <= 12; value++) {
      for (int copy = 1; copy <= value; copy++) {
        seq++;
        cards.add(Flip7Card(
          id: 'f7_${seq}_num_${value}_$copy',
          type: Flip7CardType.number,
          numberValue: value,
          assetPath: numberAssetPath(value),
        ));
      }
    }

    // 6 Modificadores (+2, +4, +6, +8, +10, x2)
    const plusBonuses = [2, 4, 6, 8, 10];
    for (final b in plusBonuses) {
      seq++;
      cards.add(Flip7Card(
        id: 'f7_${seq}_mod_plus_$b',
        type: Flip7CardType.modifier,
        bonusValue: b,
        assetPath: 'assets/games/flip7/mais_$b.png',
      ));
    }
    seq++;
    cards.add(Flip7Card(
      id: 'f7_${seq}_mod_x2',
      type: Flip7CardType.modifier,
      isDouble: true,
      assetPath: 'assets/games/flip7/vezes_2.png',
    ));

    // 9 Cartas de Ação (3 cópias de cada)
    for (int i = 1; i <= 3; i++) {
      seq++;
      cards.add(Flip7Card(
        id: 'f7_${seq}_act_freeze_$i',
        type: Flip7CardType.action,
        actionKind: Flip7ActionKind.freeze,
        assetPath: 'assets/games/flip7/freeze.png',
      ));
      seq++;
      cards.add(Flip7Card(
        id: 'f7_${seq}_act_flip3_$i',
        type: Flip7CardType.action,
        actionKind: Flip7ActionKind.flipThree,
        assetPath: 'assets/games/flip7/flip_three.png',
      ));
      seq++;
      cards.add(Flip7Card(
        id: 'f7_${seq}_act_sc_$i',
        type: Flip7CardType.action,
        actionKind: Flip7ActionKind.secondChance,
        assetPath: 'assets/games/flip7/second_chance.png',
      ));
    }

    return cards;
  }

  /// Tradução completa e fiel de todas as 11 páginas oficiais do Livro de Regras do Flip 7.
  static const List<Flip7RulePage> translatedRulebook = [
    Flip7RulePage(
      pageNumber: 1,
      titlePtBr: 'Página 1 • Objetivo',
      originalAssetPath: 'assets/games/flip7/regra1.png',
      translatedTextPtBr:
          'Neste jogo de forçar a sorte (push your luck), seja o primeiro jogador a atingir 200 pontos para vencer. Você marca pontos com base na soma total dos valores numéricos das cartas à sua frente.\n\n'
          'Quanto mais valiosa uma carta for, mais cópias dela existem no baralho. Se você conseguir virar 7 cartas de Número diferentes (Flip 7) na sua fileira, encerra automaticamente a rodada para todos e ganha +15 pontos de bônus.\n\n'
          'Porém, se em algum momento você comprar uma segunda carta com o mesmo número de outra que já está na sua fileira, você estoura (Bust), sai da rodada e marca 0 pontos.',
    ),
    Flip7RulePage(
      pageNumber: 2,
      titlePtBr: 'Página 2 • Um Baralho Especial (94 Cartas)',
      originalAssetPath: 'assets/games/flip7/regra2.png',
      translatedTextPtBr:
          'IMPORTANTE — Este é um baralho especial!\n\n'
          'Ele possui doze "12", onze "11", dez "10", nove "9", oito "8", sete "7", seis "6", cinco "5", quatro "4", três "3", dois "2", um "1" e até um "0" (79 cartas de Número no total). Também contém cartas de Ação (Flip Three, Freeze, Second Chance) e Modificadores de Pontuação. Ao jogar, mantenha em mente quantas cópias de cada número existem!\n\n'
          '• O ZERO (0) é uma carta de número que vale 0 pontos — porém, aumenta suas chances de conquistar o bônus de 7 cartas (Flip 7)!',
    ),
    Flip7RulePage(
      pageNumber: 3,
      titlePtBr: 'Página 3 • Modificadores, Ações e Preparação',
      originalAssetPath: 'assets/games/flip7/regra3.png',
      translatedTextPtBr:
          'CARTAS MODIFICADORAS DE PONTUAÇÃO (1 cópia de cada):\n'
          '• +2, +4, +6, +8, +10 e ×2.\n\n'
          'CARTAS DE AÇÃO (3 cópias de cada):\n'
          '• Freeze (Congelar) ×3\n'
          '• Flip Three (Virar Três) ×3\n'
          '• Second Chance (Segunda Chance) ×3\n\n'
          'Se estiver jogando com mais de 18 pessoas, recomenda-se adicionar um segundo baralho.\n\n'
          'COMO JOGAR:\n'
          'Embaralhe BEM o baralho e escolha um jogador para ser o Distribuidor (Dealer) da rodada.',
    ),
    Flip7RulePage(
      pageNumber: 4,
      titlePtBr: 'Página 4 • Distribuição Inicial e Turnos (Hit / Stay)',
      originalAssetPath: 'assets/games/flip7/regra4.png',
      translatedTextPtBr:
          'Em ordem de turno (sentido horário a partir da esquerda do Distribuidor), distribui-se 1 carta virada para cima para cada jogador, incluindo o Distribuidor. Se uma Carta de Ação aparecer durante a distribuição inicial, pause imediatamente para resolvê-la. Depois de resolvida, continue distribuindo até todos receberem 1 carta.\n\n'
          'IMPORTANTE: Nem todos terão uma carta de Número nesse momento. Alguns podem ter um Número ou Modificador, outros podem ficar sem cartas ou com 3 ou 4 cartas dependendo das Ações que saírem.\n\n'
          'Em seguida, cada jogador ativo escolhe na sua vez:\n'
          '• Pedir Carta (Hit): clicar no baralho para virar mais 1 carta.\n'
          '• Parar (Stay): sair da rodada e garantir seus pontos. Você pode escolher "Parar" desde que tenha pelo menos 1 carta à sua frente.',
    ),
    Flip7RulePage(
      pageNumber: 5,
      titlePtBr: 'Página 5 • Exemplo de Mesa e Bônus Flip 7',
      originalAssetPath: 'assets/games/flip7/regra5.png',
      translatedTextPtBr:
          'Exemplo: um jogador pediu carta 4 vezes e tem os números 11, 5 e 12 (soma = 28 pontos) mais o modificador +4 acima deles = 32 pontos. Ele pode Parar (Stay) e garantir os 32 pontos, ou forçar a sorte e arriscar tudo!\n\n'
          'LEMBRE-SE:\n'
          'Cartas de Ação e Modificadoras NÃO contam para o bônus de 7 cartas. A única maneira de alcançar o bônus Flip 7 (+15 pontos) é reunir 7 cartas de Número diferentes viradas para cima à sua frente.',
    ),
    Flip7RulePage(
      pageNumber: 6,
      titlePtBr: 'Página 6 • Cartas de Ação: Freeze e Flip Three',
      originalAssetPath: 'assets/games/flip7/regra6.png',
      translatedTextPtBr:
          'Cartas de Ação podem ser jogadas em QUALQUER jogador ativo, incluindo você mesmo. Se você for o único jogador ativo restante na rodada, você DEVE jogar a carta de Ação em si mesmo.\n'
          '(Jogador ativo = quem ainda não Estourou, não foi Congelado e não escolheu Parar.)\n\n'
          '• FREEZE! (Congelar): O jogador que recebe esta carta garante todos os pontos acumulados até agora e sai imediatamente da rodada.\n\n'
          '• FLIP THREE! (Virar Três): O jogador que recebe esta carta precisa aceitar as próximas 3 cartas, virando uma de cada vez. Independentemente de quantas cartas faltem, pare imediatamente se o jogador completar um Flip 7 ou estourar (Bust).',
    ),
    Flip7RulePage(
      pageNumber: 7,
      titlePtBr: 'Página 7 • Continuação do Flip Three e Second Chance',
      originalAssetPath: 'assets/games/flip7/regra7.png',
      translatedTextPtBr:
          'No Flip Three, todas as cartas (números, ações e modificadores) contam para as 3 cartas. Se uma Second Chance sair no meio das 3, ela pode ser guardada e usada imediatamente. Se outra carta Flip Three ou Freeze sair, ela fica em espera e só é resolvida DEPOIS de todas as 3 cartas serem viradas (e somente se o jogador não tiver estourado).\n\n'
          '• SECOND CHANCE! (Segunda Chance): Guarde esta carta como escudo. Se receber um número repetido, descarte a Second Chance junto com a carta repetida e continue na rodada!\n'
          'Cada jogador pode ter apenas 1 Second Chance por vez. Se receber outra, escolha outro jogador ativo sem escudo para entregá-la (ou descarte-a se ninguém puder receber). Todas as Second Chances não usadas são descartadas ao fim da rodada.',
    ),
    Flip7RulePage(
      pageNumber: 8,
      titlePtBr: 'Página 8 • Cartas Modificadoras de Pontuação',
      originalAssetPath: 'assets/games/flip7/regra8.png',
      translatedTextPtBr:
          'Modificadores não são cartas de Número e NÃO contam para o Flip 7. Você nunca estoura com modificadores. É possível encerrar a rodada apenas com uma carta Modificadora (sem números) e ainda marcar os pontos dela — exceto se for apenas o ×2 (pois 0 × 2 = 0).\n\n'
          '• Cartas +2 a +10: somam o valor indicado ao total das suas cartas de Número.\n'
          '• Carta ×2: dobra os pontos de todas as suas cartas de Número.\n\n'
          'ATENÇÃO: Primeiro multiplique a soma das suas cartas de Número por 2, e DEPOIS some as cartas de bônus (+2, +4, +6, +8, +10)!',
    ),
    Flip7RulePage(
      pageNumber: 9,
      titlePtBr: 'Página 9 • Fim de uma Rodada',
      originalAssetPath: 'assets/games/flip7/regra9.png',
      translatedTextPtBr:
          'A rodada continua até que uma de duas condições seja atingida:\n\n'
          '1. Não restar nenhum jogador ativo (todos estouraram, escolheram Parar ou foram Congelados).\n\n'
          '2. Um jogador conseguir virar 7 cartas de Número diferentes (Flip 7), encerrando a rodada imediatamente para todos e conquistando +15 pontos de bônus!',
    ),
    Flip7RulePage(
      pageNumber: 10,
      titlePtBr: 'Página 10 • Cálculo da Pontuação (Ordem Exata)',
      originalAssetPath: 'assets/games/flip7/regra10.png',
      translatedTextPtBr:
          'Calcule a pontuação de cada jogador que não estourou nesta ordem exata:\n\n'
          '1. Some o valor das Cartas de Número (ex.: 3 + 11 + 5 + 7 + 10 = 36).\n'
          '2. Se possuir o multiplicador ×2, dobre a soma dos números (ex.: 36 × 2 = 72).\n'
          '3. Some quaisquer modificadores de bônus +2 a +10 (ex.: 36 + 10 = 46).\n'
          '4. Se completou Flip 7 (7 números diferentes), some +15 pontos de bônus (ex.: 3 + 11 + 5 + 7 + 10 + 9 + 4 = 49 + 15 = 64).\n\n'
          'Quem estourou (Bust) marca 0 pontos na rodada.',
    ),
    Flip7RulePage(
      pageNumber: 11,
      titlePtBr: 'Página 11 • Próxima Rodada e Fim de Jogo',
      originalAssetPath: 'assets/games/flip7/regra11.png',
      translatedTextPtBr:
          'INICIANDO A PRÓXIMA RODADA:\n'
          'Coloque todas as cartas usadas na rodada na pilha de descarte (NÃO as embaralhe de volta no monte de compras). O papel de Distribuidor passa para o jogador à esquerda. Quando o baralho acabar, embaralhe todo o descarte para formar um novo monte. Se precisar reembaralhar no meio da rodada, mantenha intactas todas as cartas que já estão na frente dos jogadores (mesmo de quem estourou).\n\n'
          'FIM DE JOGO:\n'
          'Ao final da rodada em que pelo menos um jogador atingir 200 pontos ou mais, o jogador com a maior pontuação total vence! Que as cartas virem a seu favor!',
    ),
  ];

  static List<String> allAssetPaths() {
    final paths = <String>{
      hubIconPath,
      cardBackPath,
      ...buildOfficial94Deck().map((c) => c.assetPath),
      ...translatedRulebook.map((p) => p.originalAssetPath),
    };
    return paths.toList(growable: false);
  }
}
